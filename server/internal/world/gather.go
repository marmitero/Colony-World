package world

import (
	"colony.world/server/internal/auth"
	_ "embed"
	"encoding/json"
	"errors"
	"math"
	"time"
)

//go:embed resources.json
var resourceData []byte
var ErrGather = errors.New("gather unavailable")

const GatherRange = 2.8
const GatherLease = 2 * time.Second
const GatherLimit = 15 * time.Minute

type Resource struct {
	ID         string  `json:"id"`
	Name       string  `json:"name"`
	Item       string  `json:"item"`
	Tool       string  `json:"tool"`
	X          float64 `json:"x"`
	Z          float64 `json:"z"`
	Tier       int     `json:"tier"`
	Capacity   int     `json:"capacity"`
	IntervalMS int     `json:"interval_ms"`
	RespawnMS  int     `json:"respawn_ms"`
}
type resourceNode struct {
	Resource
	Charges int
	ready   time.Time
	owner   string
}
type gatherSession struct {
	node, token         string
	continuous          bool
	started, last, next time.Time
	hurt                int
}
type ResourceView struct {
	Resource
	Charges   int   `json:"charges"`
	RespawnMS int64 `json:"remaining_ms"`
	Reserved  bool  `json:"reserved"`
}
type GatherView struct {
	Nodes       []ResourceView `json:"nodes,omitempty"`
	Active      string         `json:"active"`
	Continuous  bool           `json:"continuous"`
	RemainingMS int64          `json:"remaining_ms"`
	Level       int            `json:"level"`
	XP          int            `json:"xp"`
	XPNext      int            `json:"xp_next"`
	Event       int            `json:"event"`
	Item        string         `json:"item"`
	Quantity    int            `json:"quantity"`
	RewardXP    int            `json:"reward_xp"`
	Notice      string         `json:"notice"`

	NodesComplete bool `json:"nodes_complete,omitempty"`
}
type gatherEvent struct {
	event, quantity, xp int
	item, notice        string
}
type Gather struct {
	nodes    []*resourceNode
	byID     map[string]*resourceNode
	sessions map[string]gatherSession
	events   map[string]gatherEvent
	now      func() time.Time
	movement *Service
}

// Shared node reservation/respawn in this process. All calls under transport worldMu.
func NewGather(m *Service) *Gather {
	var list []Resource
	if err := json.Unmarshal(resourceData, &list); err != nil {
		panic(err)
	}
	g := &Gather{byID: map[string]*resourceNode{}, sessions: map[string]gatherSession{}, events: map[string]gatherEvent{}, now: time.Now, movement: m}
	for _, r := range list {
		n := &resourceNode{Resource: r, Charges: r.Capacity}
		g.nodes = append(g.nodes, n)
		g.byID[n.ID] = n
	}
	return g
}
func (g *Gather) sweep() {
	now := g.now()
	for id, s := range g.sessions {
		if now.Sub(s.last) > GatherLease || now.Sub(s.started) >= GatherLimit {
			g.Stop(id, "Coleta encerrada.")
		}
	}
	for _, n := range g.nodes {
		if n.Charges == 0 && !now.Before(n.ready) {
			n.Charges = n.Capacity
			n.ready = time.Time{}
		}
	}
}
func (g *Gather) Stop(id, notice string) {
	s, ok := g.sessions[id]
	if !ok {
		return
	}
	if n := g.byID[s.node]; n != nil && n.owner == id {
		n.owner = ""
	}
	delete(g.sessions, id)
	ev := g.events[id]
	ev.notice = notice
	g.events[id] = ev
}
func (g *Gather) valid(ch auth.Character, pos Position, n *resourceNode, dead bool) bool {
	if dead || (pos.Map == "bravamar" || pos.Instance != "") || g.movement.Region(n.X, n.Z) != pos.Map || math.Hypot(pos.X-n.X, pos.Z-n.Z) > GatherRange || !ch.HasGatherTier(n.Tool, n.Tier) || !ch.CanAdd(n.Item) || n.Charges <= 0 {
		return false
	}
	// Resource center is solid for trees/rocks: validate path only up to its approach radius.
	d := math.Hypot(pos.X-n.X, pos.Z-n.Z)
	for l := .3; l < d-1.2; l += .3 {
		if !g.movement.Walkable(pos.X+(n.X-pos.X)*l/d, pos.Z+(n.Z-pos.Z)*l/d) {
			return false
		}
	}
	return true
}
func (g *Gather) Start(ch auth.Character, pos Position, cv CombatView, token, id string, continuous bool) error {
	g.sweep()
	if old, ok := g.sessions[ch.ID]; ok && old.node == id && old.token == token {
		return nil
	}
	g.Stop(ch.ID, "")
	n := g.byID[id]
	if n == nil || n.owner != "" || !g.valid(ch, pos, n, cv.Dead) {
		return ErrGather
	}
	now := g.now()
	n.owner = ch.ID
	g.sessions[ch.ID] = gatherSession{node: id, token: token, continuous: continuous, started: now, last: now, next: now.Add(time.Duration(math.Round(float64(n.IntervalMS)/ch.GatherPower(n.Tool))) * time.Millisecond), hurt: cv.HurtEvent}
	ev := g.events[ch.ID]
	ev.notice = ""
	g.events[ch.ID] = ev
	return nil
}
func (g *Gather) Step(ch auth.Character, pos Position, cv CombatView, token string, moving bool, award func(Resource, bool) (auth.GatherResult, error)) (auth.Character, error) {
	g.sweep()
	s, ok := g.sessions[ch.ID]
	if !ok {
		return ch, nil
	}
	n := g.byID[s.node]
	if s.token != token || moving || cv.HurtEvent != s.hurt || n == nil || !g.valid(ch, pos, n, cv.Dead) {
		g.Stop(ch.ID, "Coleta interrompida.")
		return ch, nil
	}
	now := g.now()
	s.last = now
	g.sessions[ch.ID] = s
	if now.Before(s.next) {
		return ch, nil
	}
	oldReady := n.ready
	n.Charges--
	if n.Charges == 0 {
		n.ready = now.Add(time.Duration(n.RespawnMS) * time.Millisecond)
	}
	result, err := award(n.Resource, s.continuous)
	if err != nil {
		n.Charges++
		n.ready = oldReady
		g.Stop(ch.ID, "Coleta interrompida: bolsa ou ferramenta.")
		return ch, err
	}
	ch = result.Character
	ev := g.events[ch.ID]
	ev.event++
	ev.quantity = result.Quantity
	ev.xp = result.XP
	ev.item = n.Item
	ev.notice = ""
	g.events[ch.ID] = ev
	if n.Charges == 0 {
		n.ready = now.Add(time.Duration(n.RespawnMS) * time.Millisecond)
		g.Stop(ch.ID, "Recurso esgotado.")
	} else if !s.continuous {
		g.Stop(ch.ID, "Carga concluída.")
	} else if !ch.CanAdd(n.Item) {
		g.Stop(ch.ID, "Bolsa cheia.")
	} else {
		s.next = now.Add(time.Duration(math.Round(float64(n.IntervalMS)/ch.GatherPower(n.Tool))) * time.Millisecond)
		g.sessions[ch.ID] = s
	}
	return ch, nil
}
func (g *Gather) View(ch auth.Character, token string) GatherView {
	g.sweep()
	if s, ok := g.sessions[ch.ID]; ok && s.token != token {
		g.Stop(ch.ID, "Sessão anterior encerrada.")
	}
	p := ch.Collector()
	ev := g.events[ch.ID]
	v := GatherView{Nodes: []ResourceView{}, Level: p.Level, XP: p.XP, XPNext: auth.XPRequired(p.Level), Event: ev.event, Item: ev.item, Quantity: ev.quantity, RewardXP: ev.xp, Notice: ev.notice}
	for _, n := range g.nodes {
		v.Nodes = append(v.Nodes, ResourceView{Resource: n.Resource, Charges: n.Charges, RespawnMS: max(0, n.ready.Sub(g.now()).Milliseconds()), Reserved: n.owner != "" && n.owner != ch.ID})
	}
	if s, ok := g.sessions[ch.ID]; ok {
		v.Active = s.node
		v.Continuous = s.continuous
		v.RemainingMS = max(0, s.next.Sub(g.now()).Milliseconds())
	}
	return v
}

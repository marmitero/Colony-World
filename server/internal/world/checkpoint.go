package world

import (
	"encoding/json"
	"errors"
	"math"
	"time"
)

type savedPlayer struct {
	Position   Position  `json:"position"`
	HP         float64   `json:"hp"`
	MaxHP      int       `json:"max_hp"`
	Energy     float64   `json:"energy"`
	DeadAt     time.Time `json:"dead_at"`
	NextAttack time.Time `json:"next_attack"`
	NextSkill  time.Time `json:"next_skill"`
	ArenaFight time.Time `json:"arena_fight"`
}
type savedMob struct {
	ID     string    `json:"id"`
	DeadAt time.Time `json:"dead_at"`
}
type savedNode struct {
	ID      string    `json:"id"`
	Charges int       `json:"charges"`
	Ready   time.Time `json:"ready"`
}
type checkpoint struct {
	Version  int                    `json:"version"`
	Players  map[string]savedPlayer `json:"players"`
	DeadMobs []savedMob             `json:"dead_mobs"`
	Nodes    []savedNode            `json:"nodes"`
}

// Only durable facts are saved. Presence, aggro, leases, transient events and patrol goals are rebuilt.
func (c *Combat) Checkpoint(g *Gather) []byte {
	d := checkpoint{Version: 1, Players: map[string]savedPlayer{}, DeadMobs: []savedMob{}, Nodes: []savedNode{}}
	for id, e := range c.players {
		d.Players[id] = savedPlayer{c.movement.DurablePosition(id), e.hp, e.maxHP, e.energy, e.deadAt, e.nextAttack, e.nextSkill, e.arenaFight}
	}
	for _, m := range c.mobs {
		if m.HP <= 0 {
			d.DeadMobs = append(d.DeadMobs, savedMob{m.ID, m.deadAt})
		}
	}
	for _, n := range g.nodes {
		if n.Charges != n.Capacity {
			d.Nodes = append(d.Nodes, savedNode{n.ID, n.Charges, n.ready})
		}
	}
	b, err := json.Marshal(d)
	if err != nil {
		panic(err)
	}
	return b
}
func (c *Combat) Restore(g *Gather, data []byte) error {
	if len(data) == 0 {
		return nil
	}
	var d checkpoint
	if json.Unmarshal(data, &d) != nil || d.Version != 1 || d.Players == nil {
		return errors.New("invalid world checkpoint")
	}
	now := c.now()
	for id, p := range d.Players {
		if id == "" || p.Position.CharacterID != id || p.MaxHP < 1 || p.HP < 0 || p.HP > float64(p.MaxHP) || p.Energy < 0 || math.IsNaN(p.HP) || !c.movement.Walkable(p.Position.X, p.Position.Z) || c.movement.Region(p.Position.X, p.Position.Z) != p.Position.Map {
			return errors.New("invalid saved player")
		}
		c.movement.classify(&p.Position)
		c.movement.states[id] = entry{Position: p.Position, last: now}
		c.players[id] = &encounter{hp: p.HP, maxHP: p.MaxHP, energy: p.Energy, deadAt: p.DeadAt, nextAttack: p.NextAttack, nextSkill: p.NextSkill, last: now, lastFight: now, arenaFight: p.ArenaFight}
	}
	c.initMobs()
	seen := map[string]bool{}
	for _, v := range d.DeadMobs {
		found := false
		for i := range c.mobs {
			m := &c.mobs[i]
			if m.ID == v.ID {
				if seen[v.ID] || v.DeadAt.IsZero() {
					return errors.New("invalid mob checkpoint")
				}
				seen[v.ID] = true
				found = true
				if now.Sub(v.DeadAt) < time.Duration(30+5*m.Level)*time.Second {
					m.HP = 0
					m.deadAt = v.DeadAt
					m.State = "dead"
				}
				break
			}
		}
		if !found {
			return errors.New("unknown mob checkpoint")
		}
	}
	seen = map[string]bool{}
	for _, v := range d.Nodes {
		n := g.byID[v.ID]
		if n == nil || seen[v.ID] || v.Charges < 0 || v.Charges > n.Capacity || (v.Charges == 0 && v.Ready.IsZero()) {
			return errors.New("invalid node checkpoint")
		}
		seen[v.ID] = true
		if v.Charges == 0 && !now.Before(v.Ready) {
			continue
		}
		n.Charges = v.Charges
		n.ready = v.Ready
	}
	return nil
}

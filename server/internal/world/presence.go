package world

import (
	"colony.world/server/internal/auth"
	"math"
	"sort"
	"time"
)

const PresenceLease = 3 * time.Second
const InterestRadius = 65.0

// Peer contains solely public avatar state, never credentials, inventory or account identity.
type Peer struct {
	CharacterID string          `json:"character_id"`
	Name        string          `json:"name"`
	Appearance  auth.Appearance `json:"appearance"`
	Level       int             `json:"level"`
	X           float64         `json:"x"`
	Z           float64         `json:"z"`
	Heading     float64         `json:"heading"`
	Motion      string          `json:"motion"`
	Dead        bool            `json:"dead"`
	AttackEvent int             `json:"attack_event"`
}
type participant struct {
	ch      auth.Character
	pos     Position
	seen    time.Time
	heading float64
	motion  string
}

func (c *Combat) touch(ch auth.Character, p Position, moving, run bool) {
	q, ok := c.active[ch.ID]
	if !ok {
		q.motion = "idle"
	}
	if moving {
		dx, dz := p.X-q.pos.X, p.Z-q.pos.Z
		if ok && math.Hypot(dx, dz) > .001 {
			q.heading = math.Atan2(dx, dz)
			q.motion = "walk"
			if run {
				q.motion = "run"
			}
		} else {
			q.motion = "idle"
		}
	} else if ok && p != q.pos {
		q.motion = "idle"
	}
	q.ch = ch
	q.pos = p
	q.seen = c.now()
	c.active[ch.ID] = q
}
func (c *Combat) expire(now time.Time) {
	for id, q := range c.active {
		if now.Sub(q.seen) >= PresenceLease {
			delete(c.active, id)
		}
	}
}
func (c *Combat) Leave(id string) { delete(c.active, id) }
func (c *Combat) peers(id string, p Position) []Peer {
	c.expire(c.now())
	out := []Peer{}
	for other, q := range c.active {
		if other == id || p.Instance != q.pos.Instance || distance(p.X, p.Z, q.pos.X, q.pos.Z) > InterestRadius {
			continue
		}
		e := c.players[other]
		out = append(out, Peer{other, q.ch.Name, q.ch.Appearance, q.ch.Level, q.pos.X, q.pos.Z, q.heading, q.motion, e.hp <= 0, e.attackEvent})
	}
	sort.Slice(out, func(i, j int) bool { return out[i].CharacterID < out[j].CharacterID })
	return out
}

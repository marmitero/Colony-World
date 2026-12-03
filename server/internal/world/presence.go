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
	Boat        string          `json:"boat_id,omitempty"`
	Seat        int             `json:"boat_seat,omitempty"`
	CharacterID string          `json:"character_id"`
	Name        string          `json:"name"`
	Appearance  auth.Appearance `json:"appearance"`
	Level       int             `json:"level"`
	X           float64         `json:"x"`
	Z           float64         `json:"z"`
	Heading     float64         `json:"heading"`
	Motion      string          `json:"motion"`
	Dead        bool            `json:"dead"`
	Arena       bool            `json:"arena,omitempty"`
	PvP         bool            `json:"pvp,omitempty"`
	HP          int             `json:"hp,omitempty"`
	MaxHP       int             `json:"max_hp,omitempty"`
	HurtEvent   int             `json:"hurt_event"`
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
	localArea := c.movement.pvpArea(p)
	for other, q := range c.active {
		if other == id {
			continue
		}
		at := c.movement.State(other)
		if p.Instance != at.Instance || distance(p.X, p.Z, at.X, at.Z) > InterestRadius {
			continue
		}
		e := c.players[other]
		peer := Peer{Boat: at.Boat, Seat: at.Seat, CharacterID: other, Name: q.ch.Name, Appearance: q.ch.Appearance, Level: q.ch.Level, X: at.X, Z: at.Z, Heading: q.heading, Motion: q.motion, Dead: e.hp <= 0, AttackEvent: e.attackEvent, HurtEvent: e.hurtEvent}
		if localArea != "" && localArea == c.movement.pvpArea(at) {
			peer.Arena = localArea == "arena"
			peer.PvP, peer.HP, peer.MaxHP = true, int(math.Ceil(e.hp)), e.maxHP
		}
		out = append(out, peer)
	}
	sort.Slice(out, func(i, j int) bool { return out[i].CharacterID < out[j].CharacterID })
	return out
}

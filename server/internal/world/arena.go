package world

import (
	"colony.world/server/internal/auth"
	"math"
	"math/rand/v2"
	"time"
)

const arenaExitDelay = 8 * time.Second

func (s *Service) arenaContains(x, z float64) bool {
	return distance(x, z, s.geom.Arena.Center[0], s.geom.Arena.Center[1]) <= s.geom.Arena.Radius
}

func (s *Service) inArena(p Position) bool {
	return p.Map == "bravamar" && p.Instance == "" && s.arenaContains(p.X, p.Z)
}

func arenaExitRemaining(e *encounter, now time.Time) time.Duration {
	return max(0, e.arenaFight.Add(arenaExitDelay).Sub(now))
}

func (c *Combat) recordAttack(id string, e *encounter, kind string, now time.Time, dx, dz float64) {
	e.attackEvent++
	q := c.active[id]
	q.heading = math.Atan2(dx, dz)
	q.motion = "idle"
	c.active[id] = q
	e.lastFight = now
	e.nextAttack = now.Add(900 * time.Millisecond)
	if kind == "cut" {
		e.energy -= 12
		e.nextSkill = now.Add(5 * time.Second)
	}
}

func (c *Combat) attackPlayer(ch auth.Character, pos Position, e *encounter, target string, kind string, coef float64, now time.Time) (Snapshot, error) {
	q, online := c.active[target]
	if target == ch.ID || !online || !c.movement.inArena(pos) {
		return c.view(ch, pos, e), ErrCombat
	}
	other := c.players[target]
	// Read the target's current server position, including changes by travel endpoints.
	p := c.movement.State(target)
	if other == nil || other.hp <= 0 || !c.movement.inArena(p) ||
		distance(pos.X, pos.Z, p.X, p.Z) > 2.1 || !c.clear(pos.X, pos.Z, p.X, p.Z) {
		return c.view(ch, pos, e), ErrCombat
	}
	raw := .65 * ch.SwordPower() * ch.AttackFactor(now) * coef * (.95 + .1*rand.Float64())
	hit := damage(raw, q.ch.Defense(), ch.Level, rand.Float64() < ch.CritChance())
	other.hp = math.Max(0, other.hp-float64(hit))
	other.hurtEvent++
	other.damage = hit
	other.lastFight = now
	other.arenaFight = now
	if other.hp == 0 {
		other.deadAt = now
	}
	e.arenaFight = now
	c.recordAttack(ch.ID, e, kind, now, p.X-pos.X, p.Z-pos.Z)
	return c.view(ch, pos, e), nil
}

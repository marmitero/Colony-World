package world

import (
	"math"
	"time"
)

const stormPulseRadius = 3.6
const stormChargeDuration = 1300 * time.Millisecond
const stormRecovery = 700 * time.Millisecond
const stormCooldown = 2400 * time.Millisecond

func (c *Combat) advanceStormWarden(m *Mob, target Position, ids []string, now time.Time, dt float64) {
	if !m.chargeUntil.IsZero() {
		if now.Before(m.chargeUntil) {
			m.State = "charge"
			return
		}
		m.chargeUntil = time.Time{}
		m.nextAttack = now.Add(stormCooldown)
		m.State = "attack"
		m.Event++
		m.Hit = 0
		region := c.movement.Region(m.homeX, m.homeZ)
		for _, id := range ids {
			peer := c.active[id]
			e := c.players[id]
			p := peer.pos
			if e.hp <= 0 || p.Map != region || p.Boat != "" || p.Instance != "" ||
				distance(m.X, m.Z, p.X, p.Z) > stormPulseRadius || !c.clear(m.X, m.Z, p.X, p.Z) {
				continue
			}
			hit := damage((10+2.2*float64(m.Level))*1.65, peer.ch.Defense(), m.Level, false)
			e.hp = math.Max(0, e.hp-float64(hit))
			e.hurtEvent++
			e.damage = hit
			e.lastFight = now
			if e.hp == 0 {
				e.deadAt = now
			}
		}
		return
	}

	if m.State == "attack" && now.Before(m.nextAttack.Add(stormRecovery-stormCooldown)) {
		return
	}

	d := distance(m.X, m.Z, target.X, target.Z)
	if d > .05 {
		m.Heading = math.Atan2(target.X-m.X, target.Z-m.Z)
	}
	if d > 2.8 || !c.clear(m.X, m.Z, target.X, target.Z) {
		m.State = "chase"
		c.stepMob(m, target.X, target.Z, 2.65*dt, 1.7)
		return
	}
	if !now.Before(m.nextAttack) {
		m.State = "charge"
		m.chargeUntil = now.Add(stormChargeDuration)
	} else {
		m.State = "idle"
	}
}

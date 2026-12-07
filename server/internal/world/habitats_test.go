package world

import (
	"colony.world/server/internal/auth"
	"encoding/json"
	"fmt"
	"testing"
	"time"
)

func TestHabitatRespawnIsSharedAndDurable(t *testing.T) {
	s := New()
	c := NewCombat(s)
	g := NewGather(s)
	now := time.Unix(1000, 0)
	c.now = func() time.Time { return now }
	s.now = c.now
	c.initMobs()
	m := &c.mobs[0]
	if m.ID != "creature_004" || m.habitat == nil {
		t.Fatal("missing starter habitat")
	}
	group := m.habitat
	original := m.nest
	m.HP, m.State, m.deadAt = 0, "dead", now

	// The two participants see the same ID and deadline, even before the
	// normal transport filter narrows the snapshot to their surroundings.
	players := []auth.Character{{ID: "solo", Level: 1}, {ID: "guest", Level: 1}}
	for _, ch := range players {
		s.states[ch.ID] = entry{Position: Position{CharacterID: ch.ID, Map: group.Region, X: -65, Z: 12}}
		view := c.State(ch).Combat.Mobs[0]
		if view.ID != m.ID || view.State != "dead" || view.HP != 0 {
			t.Fatal("participants received different death state", view)
		}
	}
	now = now.Add(m.respawnDelay() - time.Millisecond)
	c.advance(now)
	if m.HP != 0 {
		t.Fatal("mob respawned before its deadline")
	}

	// Simulate a restart after the timer ran out. Every candidate is
	// occupied on first update, so the game must keep the slot dead.
	data := c.Checkpoint(g)
	now = now.Add(time.Millisecond)
	s = New()
	c = NewCombat(s)
	s.now = func() time.Time { return now }
	c.now = s.now
	if err := c.Restore(NewGather(s), data); err != nil {
		t.Fatal(err)
	}
	m = &c.mobs[0]
	if m.nest != original || m.HP != 0 {
		t.Fatal("restart changed the pending respawn")
	}
	for i, point := range group.Points {
		ch := auth.Character{ID: fmt.Sprintf("blocker-%d", i), Level: 1}
		c.get(ch)
		c.touch(ch, Position{CharacterID: ch.ID, Map: group.Region, X: point.X, Z: point.Z}, false, false)
	}
	c.advance(now)
	if m.HP != 0 || !m.nextRespawnCheck.After(now) {
		t.Fatal("occupied habitat should retry later")
	}
	available := len(group.Members)
	c.Leave(fmt.Sprintf("blocker-%d", available))
	now = now.Add(time.Second)
	c.advance(now)
	if m.HP != m.MaxHP || m.nest != available || m.X != group.Points[available].X || m.Z != group.Points[available].Z || m.Event != 1 {
		t.Fatal("expected exactly one respawn at the available point", m)
	}
	for range players {
		c.advance(now)
	}
	if m.Event != 1 {
		t.Fatal("duplicate respawn on concurrent observations")
	}
}

func TestHabitatLimitsAndPatrolSleep(t *testing.T) {
	c := NewCombat(New())
	c.initMobs()
	counts := map[string]int{}
	var elite int
	for i := range c.mobs {
		m := &c.mobs[i]
		if m.Species == "storm_warden" {
			elite++
			if m.habitat != nil || m.respawnDelay() != 280*time.Second {
				t.Fatal("the Regente should be an unchanged control")
			}
		}
		if m.habitat != nil {
			counts[m.habitat.Region]++
		}
	}
	if elite != 1 || counts["bosque"] != 13 || counts["baixio"] != 10 || counts["ponta_tempestade"] != 6 {
		t.Fatal("unexpected pilot population", elite, counts)
	}
	m := &c.mobs[0]
	now := c.now().Add(8 * time.Second)
	c.advance(now)
	if m.patrolling || m.X != m.homeX || m.Z != m.homeZ {
		t.Fatal("unobserved habitat mob should not start a patrol")
	}
	if c.stepMob(m, m.homeX+30, m.homeZ, 30, 0) {
		t.Fatal("mob left its permitted territory")
	}
	ch := auth.Character{ID: "nearby", Level: 1}
	e := c.get(ch)
	c.touch(ch, Position{Map: "bosque", X: m.X + 2, Z: m.Z}, false, false)
	now = c.now()
	c.advance(now)
	if !m.aggro || m.target != ch.ID || e.hp <= 0 {
		t.Fatal("approach did not activate the habitat")
	}
	c.touch(ch, Position{Map: "bosque", X: m.homeX + m.leash() + 2, Z: m.Z}, false, false)
	now = now.Add(100 * time.Millisecond)
	c.advance(now)
	if m.aggro || m.target != "" {
		t.Fatal("mob kept aggro past the nest's leash")
	}
}

func BenchmarkHabitatPilot(b *testing.B) {
	for _, pilot := range []bool{false, true} {
		b.Run(fmt.Sprintf("pilot=%t", pilot), func(b *testing.B) {
			s := New()
			c := NewCombat(s)
			if !pilot {
				c.spawns, c.habitats = nil, nil
				if err := json.Unmarshal(mobData, &c.spawns); err != nil {
					b.Fatal(err)
				}
			}
			now := time.Unix(1000, 0)
			c.now = func() time.Time { return now }
			c.initMobs()
			ch := auth.Character{ID: "observer", Level: 1}
			c.get(ch)
			p := Position{Map: "bosque", X: -65, Z: 21}
			b.ReportAllocs()
			b.ResetTimer()
			for i := 0; i < b.N; i++ {
				now = now.Add(100 * time.Millisecond)
				c.touch(ch, p, false, false)
				c.advance(now)
			}
		})
	}
}

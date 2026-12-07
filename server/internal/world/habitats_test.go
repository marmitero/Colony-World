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
	now := time.Unix(1000, 0)
	c.now = func() time.Time { return now }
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
	if elite != 1 || counts["bosque"] != 48 || counts["baixio"] != 56 || counts["ponta_tempestade"] != 21 {
		t.Fatal("unexpected pilot population", elite, counts)
	}
	m := &c.mobs[0]
	now = now.Add(8 * time.Second)
	c.advance(now)
	if m.patrolling || m.X != m.homeX || m.Z != m.homeZ {
		t.Fatal("unobserved habitat mob should not start a patrol")
	}
	if c.stepMob(m, m.homeX+30, m.homeZ, 30, 0) {
		t.Fatal("mob left its permitted territory")
	}
	ch := auth.Character{ID: "nearby", Level: 1, Inventory: []auth.ItemStack{{ItemID: "weapon_wood_sword", Quantity: 1}}}
	c.movement.states[ch.ID] = entry{Position: Position{CharacterID: ch.ID, Map: "bosque", X: m.X + 1.7, Z: m.Z}}
	now = now.Add(worldStepInterval)
	if _, err := c.Attack(ch, m.ID, "basic", func(int, string) (auth.KillResult, error) {
		t.Fatal("fixture should survive the hit")
		return auth.KillResult{}, nil
	}); err != nil || !m.aggro || m.target != ch.ID {
		t.Fatal("attack did not provoke the habitat mob", err)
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

func TestLowLevelCreaturesFightOnlyWhenAttacked(t *testing.T) {
	s := New()
	c := NewCombat(s)
	now := time.Unix(1000, 0)
	c.now = func() time.Time { return now }
	s.now = c.now
	c.initMobs()
	mob := c.mobs[0]
	mob.HP, mob.MaxHP = 1000, 1000
	c.mobs = []Mob{mob, mob, mob}
	for i := range c.mobs {
		c.mobs[i].ID = fmt.Sprintf("fixture-%d", i)
	}
	ch := auth.Character{ID: "hunter", Level: 1, Inventory: []auth.ItemStack{{ItemID: "weapon_wood_sword", Quantity: 1}}}
	c.mobs[1].Level = 10
	p := Position{CharacterID: ch.ID, Map: "bosque", X: mob.X + 1.7, Z: mob.Z}
	s.states[ch.ID] = entry{Position: p}
	c.State(ch)

	for _, m := range c.mobs {
		if m.aggro || m.target != "" {
			t.Fatalf("unprovoked level %d creature started a fight", m.Level)
		}
	}
	for i := 0; i < 2; i++ {
		if _, err := c.Attack(ch, c.mobs[i].ID, "basic", func(int, string) (auth.KillResult, error) {
			t.Fatal("fixture should survive the hit")
			return auth.KillResult{}, nil
		}); err != nil {
			t.Fatal(err)
		}
		now = now.Add(900 * time.Millisecond)
	}
	c.State(ch)
	for i := 0; i < 2; i++ {
		if !c.mobs[i].aggro || c.mobs[i].target != ch.ID {
			t.Fatalf("provoked level %d creature lost its target", c.mobs[i].Level)
		}
	}
	if c.mobs[2].aggro {
		t.Fatal("an unprovoked neighbor joined the fight")
	}

	c.mobs[2].Level = 11
	now = now.Add(worldStepInterval)
	c.State(ch)
	if !c.mobs[2].aggro || c.mobs[2].target != ch.ID {
		t.Fatal("the hostile level 11 creature should react to proximity")
	}
}

func TestHabitatSustainedHunting(t *testing.T) {
	c := NewCombat(New())
	now := time.Unix(1000, 0)
	c.now = func() time.Time { return now }
	c.initMobs()
	fight := map[string]int{"bosque": 15, "baixio": 25, "ponta_tempestade": 40}
	total := map[string]int{}
	next := make([]int, len(c.mobs))
	count := 0
	for i := range c.mobs {
		m := &c.mobs[i]
		if m.habitat == nil {
			continue
		}
		if m.respawnDelay() != 15*time.Second {
			t.Fatalf("unexpected ordinary respawn for %s", m.ID)
		}
		next[i] = (count * 11) % (fight[m.habitat.Region] + 15)
		count++
	}
	for second := 0; second < 720; second++ {
		now = time.Unix(1000+int64(second), 0)
		c.advance(now)
		for i := range c.mobs {
			m := &c.mobs[i]
			if m.habitat == nil || m.HP <= 0 {
				continue
			}
			if next[i] < 0 {
				next[i] = second + fight[m.habitat.Region]
			}
			if next[i] == second {
				m.HP, m.State, m.deadAt = 0, "dead", now
				next[i] = -1
				if second >= 120 {
					total[m.habitat.Region]++
				}
			}
		}
	}
	t.Logf("kills in 10 steady-state minutes: %v", total)
	if total["bosque"] < 800 || total["baixio"] < 800 {
		t.Fatal("starter hunting regions fell below 80 simulated kills per minute", total)
	}
}

func BenchmarkHabitatCrowd(b *testing.B) {
	c := NewCombat(New())
	now := time.Unix(1000, 0)
	c.now = func() time.Time { return now }
	c.initMobs()
	positions := map[string][]Position{}
	for _, spawn := range c.spawns {
		if slot, ok := c.habitats[spawn.ID]; ok {
			region := slot.group.Region
			positions[region] = append(positions[region], Position{Map: region, X: spawn.X, Z: spawn.Z})
		}
	}
	characters := make([]auth.Character, 100)
	claims := make([]Position, 100)
	for i := range characters {
		region := "ponta_tempestade"
		switch {
		case i < 40:
			region = "bosque"
		case i < 75:
			region = "baixio"
		}
		at := positions[region][i%len(positions[region])]
		characters[i] = auth.Character{ID: fmt.Sprintf("observer-%d", i), Level: 50}
		claims[i] = at
		c.get(characters[i])
	}
	b.ReportAllocs()
	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		now = now.Add(worldStepInterval)
		for j, ch := range characters {
			c.touch(ch, claims[j], false, false)
		}
		c.advance(now)
	}
}

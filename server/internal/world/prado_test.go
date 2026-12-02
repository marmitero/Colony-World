package world

import (
	"colony.world/server/internal/auth"
	"math"
	"testing"
	"time"
)

func TestContinuousPradoCrossing(t *testing.T) {
	s := New()
	now := time.Now()
	s.now = func() time.Time { return now }
	start := s.initial("prado-walker")
	start.X, start.Z = -138, -3
	s.classify(&start.Position)
	s.states[start.CharacterID] = start
	if start.Map != "bosque" {
		t.Fatal(start)
	}
	p := start.Position
	for _, dx := range []float64{-1, 1} {
		for i := 0; i < 28; i++ {
			before := p
			now = now.Add(100 * time.Millisecond)
			var err error
			p, err = s.Move(p.CharacterID, Input{DX: dx})
			if err != nil || math.Abs(p.X-before.X-.45*dx) > .001 || p.Zone != "safe" || p.Instance != "" {
				t.Fatal("blocked seam, coordinate jump or zone change", before, p, err)
			}
		}
		if dx < 0 && p.Map != "prado" || dx > 0 && p.Map != "bosque" {
			t.Fatal("unexpected region", p)
		}
	}
}

func TestPradoMobsAndGathering(t *testing.T) {
	m := New()
	c := NewCombat(m)
	g := NewGather(m)
	counts := map[string]int{}
	for _, mob := range c.spawns {
		if m.Region(mob.X, mob.Z) != "prado" {
			continue
		}
		if mob.Level < 5 || mob.Level > 9 || !m.Walkable(mob.X, mob.Z) {
			t.Fatalf("invalid mob spawn: %+v", mob)
		}
		counts[mob.Species]++
	}
	for _, species := range []string{"pig", "bee", "rust_raider"} {
		if counts[species] != 4 {
			t.Fatal(species, counts)
		}
	}

	nodes := map[string]int{}
	ch := auth.Character{ID: "collector", Level: 1, Inventory: []auth.ItemStack{{ItemID: "tool_wood_pickaxe", Quantity: 1}}}
	for _, n := range g.nodes {
		if m.Region(n.X, n.Z) != "prado" {
			continue
		}
		def, ok := auth.ItemByID(n.Item)
		if !ok || def.Tier != n.Tier {
			t.Fatal("invalid resource catalog entry", n.Resource)
		}
		reachable := false
		for i := 0; i < 8; i++ {
			angle := float64(i) * math.Pi / 4
			pos := Position{Map: "prado", Zone: "safe", X: n.X + math.Cos(angle)*1.3, Z: n.Z + math.Sin(angle)*1.3}
			if m.Walkable(pos.X, pos.Z) && g.valid(ch, pos, n, false) {
				reachable = true
				break
			}
		}
		if !reachable {
			t.Fatal("resource without walkable approach", n.Resource)
		}
		nodes[n.Item]++
	}
	if nodes["wheat"] != 3 || nodes["meadow_fiber"] != 7 || nodes["meadow_clay"] != 5 {
		t.Fatal("missing resource kinds", nodes)
	}
}

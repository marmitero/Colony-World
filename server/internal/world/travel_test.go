package world

import (
	"math"
	"testing"
	"time"
)

func TestContinuousWorld(t *testing.T) {
	s := New()
	now := time.Now()
	s.now = func() time.Time { return now }
	// Region boundary is not a gate: several different routes are walkable.
	open := 0
	for z := -30.0; z <= 20; z += 2 {
		if s.Walkable(-47.6, z) && s.Walkable(-47.4, z) {
			open++
		}
	}
	if open < 10 {
		t.Fatalf("seam too restricted: %d", open)
	}
	v := s.initial("a")
	v.X = -42
	v.Z = -3
	s.states["a"] = v
	p := s.State("a")
	for i := 0; i < 40; i++ {
		before := p
		now = now.Add(time.Millisecond * 100)
		var e error
		p, e = s.Move("a", Input{DX: -1})
		if e != nil || math.Hypot(p.X-before.X, p.Z-before.Z) > .451 {
			t.Fatal(p, e)
		}
	}
	if p.Map != "bosque" || p.X >= -55 || p.Zone != "safe" {
		t.Fatal(p)
	}
	n, _ := NPCByID("maia")
	if s.NearNPC("a", n) {
		t.Fatal("cross-region NPC")
	}
	if s.State("b").Map != "bravamar" {
		t.Fatal("map leak")
	}
	if s.Walkable(-117.5, 19) || s.Walkable(-95, 46) || s.Walkable(-403, -3) {
		t.Fatal("forest bounds")
	}
	for i := 0; i < 40; i++ {
		before := p
		now = now.Add(time.Millisecond * 100)
		var e error
		p, e = s.Move("a", Input{DX: 1})
		if e != nil || math.Hypot(p.X-before.X, p.Z-before.Z) > .451 {
			t.Fatal(p, e)
		}
	}
	if p.Map != "bravamar" || math.Abs(p.X+42) > .02 || math.Abs(p.Z+3) > .02 {
		t.Fatal(p)
	}
}

func TestEasternRoute(t *testing.T) {
	s := New()
	now := time.Now()
	s.now = func() time.Time { return now }
	v := s.initial("east")
	v.X = 45
	v.Z = -3
	s.states["east"] = v
	var p Position
	p = s.State("east")
	visited := map[string]bool{}
	for i := 0; i < 915; i++ {
		previous := p
		now = now.Add(100 * time.Millisecond)
		var e error
		p, e = s.Move("east", Input{DX: 1})
		if e != nil || math.Abs(p.X-previous.X-.45) > .001 || p.Zone != "safe" {
			t.Fatalf("interrupted on eastern route at %+v: %v", p, e)
		}
		visited[p.Map] = true
	}
	if p.Map != "ferrugem" || p.X < 455 || !visited["recanto"] {
		t.Fatal(p, visited)
	}
	if s.Region(447.5, -3) != "ferrugem" || !s.Walkable(447.5, -3) {
		t.Fatal("the midpoint of the seam must be walkable")
	}
	for i := 0; i < 915; i++ {
		now = now.Add(100 * time.Millisecond)
		var e error
		p, e = s.Move("east", Input{DX: -1})
		if e != nil {
			t.Fatal(e)
		}
	}
	if p.Map != "bravamar" || math.Abs(p.X-45) > .02 {
		t.Fatal("return route", p)
	}
	v = s.initial("frontier")
	v.X = s.regions.FuturePVX
	v.Z = -3
	s.states["frontier"] = v
	now = now.Add(100 * time.Millisecond)
	p, e := s.Move("frontier", Input{})
	if e != nil || p.Zone != "pvp_future" {
		t.Fatal(p, e)
	}
	if s.Walkable(545, -3) || s.Walkable(250, -204) {
		t.Fatal("east boundary")
	}
}

func TestRecantoContent(t *testing.T) {
	s := New()
	npc, ok := NPCByID("recanto_prospectora")
	if !ok || s.Region(npc.X, npc.Z) != "recanto" || !s.Walkable(npc.X, npc.Z+1) {
		t.Fatal("prospector inaccessible", npc)
	}
	g := NewGather(s)
	for _, id := range []string{"recanto_copper_ore_00", "recanto_meadow_clay_00"} {
		n := g.byID[id]
		if n == nil || n.Tool != "pickaxe" || s.Region(n.X, n.Z) != "recanto" || !s.Walkable(n.X, n.Z+1) {
			t.Fatal("missing or inaccessible resource", id)
		}
	}
	for _, m := range NewCombat(s).mobs {
		if s.Region(m.X, m.Z) == "recanto" && (m.Level < 5 || m.Level > 9 || math.Abs(m.Z+3) < 24) {
			t.Fatal("incorrect level or creature too close to the civil road", m.ID)
		}
	}
	if n := g.byID["rust_resource_029"]; n == nil || n.X != 464 || s.Region(n.X, n.Z) != "ferrugem" {
		t.Fatal("Ferrugem resource did not move with its existing ID")
	}
}

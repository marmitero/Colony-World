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

func TestRustSeam(t *testing.T) {
	s := New()
	now := time.Now()
	s.now = func() time.Time { return now }
	v := s.initial("east")
	v.X = 45
	v.Z = -3
	s.states["east"] = v
	var p Position
	for i := 0; i < 30; i++ {
		now = now.Add(100 * time.Millisecond)
		var e error
		p, e = s.Move("east", Input{DX: 1})
		if e != nil {
			t.Fatal(e)
		}
	}
	if p.Map != "ferrugem" || p.X < 55 || p.Zone != "safe" {
		t.Fatal(p)
	}
	v = s.initial("frontier")
	v.X = 123
	v.Z = -3
	s.states["frontier"] = v
	now = now.Add(100 * time.Millisecond)
	p, e := s.Move("frontier", Input{})
	if e != nil || p.Zone != "pvp_future" {
		t.Fatal(p, e)
	}
	if s.Walkable(145, -3) {
		t.Fatal("east boundary")
	}
}

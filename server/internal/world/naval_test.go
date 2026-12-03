package world

import (
	"testing"
	"time"

	"colony.world/server/internal/auth"
)

func TestCoastalPilotCrewAndRecovery(t *testing.T) {
	s := New()
	now := time.Now()
	s.now = func() time.Time { return now }
	c, g := NewCombat(s), NewGather(s)
	if !s.Walkable(boatBerthX, boatPierZ) || s.Walkable(boatBerthX, boatBerthZ) || !s.boatWater(boatBerthX, boatBerthZ) {
		t.Fatal("quay, berth and walking boundaries disagree")
	}
	for _, id := range []string{"captain", "crew", "guest", "outside"} {
		s.states[id] = entry{Position: Position{X: boatBerthX, Z: boatPierZ, Map: "porto_junco", Zone: "safe", CharacterID: id}, last: now}
		_ = c.State(auth.Character{ID: id, Level: 1})
	}
	must := func(id, op string, allowed bool) {
		t.Helper()
		if err := s.BoatAction(id, op); (err == nil) != allowed {
			t.Fatalf("%s %s: %v", id, op, err)
		}
	}
	must("captain", "commission", true)
	must("crew", "board", false)
	must("captain", "permissions", true)
	must("captain", "board", true)
	must("crew", "board", true)
	must("guest", "board", true)
	must("outside", "board", false)
	must("crew", "depart", false)
	must("captain", "depart", true)
	must("crew", "disembark", false)
	must("crew", "cargo", false)
	if p := s.EnterResidence("captain", "x"); p.Instance != "" {
		t.Fatal("entered residence while afloat")
	}
	for i := 0; i < 110; i++ {
		now = now.Add(150 * time.Millisecond)
		if _, err := s.Move("captain", Input{DZ: 1}); err != nil {
			t.Fatal(err)
		}
	}
	p := s.State("captain")
	if p.Z > 1095 || p.Z < 1094 || s.State("crew").Z != p.Z || s.boat.Condition >= 100 {
		t.Fatal("bounded navigation, crew or wear", p, s.boat)
	}
	if pos, _ := s.Move("crew", Input{DZ: -1}); pos.Z != p.Z {
		t.Fatal("passenger moved boat")
	}
	must("captain", "moor", false)
	s.RefreshBoat("captain")
	if s.State("captain").Boat != "captain" {
		t.Fatal("reconnection lost the seat")
	}
	restored := New()
	if err := NewCombat(restored).Restore(NewGather(restored), c.Checkpoint(g)); err != nil {
		t.Fatal(err)
	}
	if at := restored.State("crew"); at.Boat != "" || at.Z != boatPierZ || !restored.boat.Moored || restored.boat.Owner != "captain" || restored.boat.Condition != s.boat.Condition {
		t.Fatal("restart recovery", at, restored.boat)
	}
	now = now.Add(31 * time.Second)
	s.RefreshBoat("crew")
	if !s.boat.Moored || s.State("captain").Boat != "" || s.State("crew").Z != boatBerthZ {
		t.Fatal("captain timeout recovery", s.boat)
	}
	must("crew", "disembark", true)
	must("captain", "repair", true)
	must("captain", "stow", true)
}

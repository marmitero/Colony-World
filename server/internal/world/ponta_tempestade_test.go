package world

import (
	"testing"
	"time"

	"colony.world/server/internal/auth"
)

func TestPontaDaTempestadeRoutesAndCoast(t *testing.T) {
	s := New()
	routes := [][][2]float64{
		{{2128, -896}, {2120, -901}, {2113, -905}, {2104, -907}, {2095, -922}, {2084, -936}, {2067, -949}, {2052, -952}, {2037, -965}, {2022, -980}, {2008, -984}, {1992, -992}},
		{{2052, -952}, {2040, -945}, {2027, -953}, {2015, -963}, {2005, -973}, {1992, -992}},
	}
	for _, route := range routes {
		for i := 1; i < len(route); i++ {
			a, b := route[i-1], route[i]
			for j := 0; j <= 40; j++ {
				f := float64(j) / 40
				x, z := a[0]+(b[0]-a[0])*f, a[1]+(b[1]-a[1])*f
				want := "ponta_tempestade"
				if x >= 2104 {
					want = "vale_abismo"
				}
				if !s.Walkable(x, z) || s.Region(x, z) != want || s.boatWater(x, z) {
					t.Fatalf("blocked trail at %.2f, %.2f in %s", x, z, s.Region(x, z))
				}
			}
		}
	}
	for _, p := range [][2]float64{{1953, -1000}, {2020, -1042}, {2090, -913}, {2182, -1000}} {
		if !s.boatWater(p[0], p[1]) || s.Walkable(p[0], p[1]) {
			t.Fatal("open sea blocked", p)
		}
	}
	p := s.initial("pilot")
	p.X, p.Z = 2014, -978
	s.classify(&p.Position)
	s.states["pilot"] = p
	if p.Zone != "pvp" {
		t.Fatal("PvP must be active at the headland", p)
	}
	if r := s.respawn("pilot", &auth.TutorialProgress{IslandDiscovered: true}); r.Map != "farol_vigilia" || r.Zone != "safe" {
		t.Fatal("registered player lost safe respawn", r)
	}
	for _, mob := range NewCombat(s).spawns {
		if mob.ID == "ponta_tempestade_elite" && (!hostile(mob.Species) || !s.Walkable(mob.X, mob.Z) || s.Region(mob.X, mob.Z) != "ponta_tempestade") {
			t.Fatal("inaccessible elite", mob)
		}
	}
}

func TestStormWardenTelegraphAndPulse(t *testing.T) {
	cs := NewCombat(New())
	now := time.Date(2026, time.December, 5, 10, 0, 0, 0, time.UTC)
	cs.now = func() time.Time { return now }
	newPlayer := func(id string, dx float64) auth.Character {
		ch := auth.Character{ID: id, Level: 50}
		cs.get(ch)
		cs.touch(ch, Position{X: 2005 + dx, Z: -987.2, Map: "ponta_tempestade"}, false, false)
		return ch
	}
	staying := newPlayer("staying", 2)
	dodging := newPlayer("dodging", 2.2)
	near := newPlayer("near", -2)
	cs.advance(now)
	var warden *Mob
	for i := range cs.mobs {
		if cs.mobs[i].Species == "storm_warden" {
			warden = &cs.mobs[i]
			break
		}
	}
	if warden == nil || warden.State != "charge" {
		t.Fatal("missing charge warning")
	}
	now = now.Add(900 * time.Millisecond)
	cs.touch(dodging, Position{X: 2009.5, Z: -987.2, Map: "ponta_tempestade"}, true, true)
	cs.advance(now)
	if cs.players[staying.ID].hurtEvent != 0 || warden.State != "charge" {
		t.Fatal("pulse hit before the warning expired")
	}
	now = now.Add(450 * time.Millisecond)
	cs.advance(now)
	if cs.players[staying.ID].hurtEvent != 1 || cs.players[near.ID].hurtEvent != 1 ||
		cs.players[dodging.ID].hurtEvent != 0 || warden.State != "attack" || !warden.chargeUntil.IsZero() {
		t.Fatal("pulse should hit each player who stayed in the circle and spare who dodged")
	}
	now = now.Add(200 * time.Millisecond)
	cs.touch(staying, Position{X: 2009.8, Z: -987.2, Map: "ponta_tempestade"}, true, true)
	cs.advance(now)
	if warden.State != "attack" {
		t.Fatal("pulse animation must survive the target retreating")
	}
	if cs.players[staying.ID].hurtEvent != 1 {
		t.Fatal("pulse hit twice")
	}
}

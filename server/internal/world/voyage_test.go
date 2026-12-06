package world

import (
	"math"
	"testing"
	"time"

	"colony.world/server/internal/auth"
)

func TestExpeditionSailsToIslandAndBack(t *testing.T) {
	s := New()
	now := time.Now()
	s.now = func() time.Time { return now }
	junco, island := voyage.Piers[0], voyage.Piers[1]
	for _, dock := range voyage.Piers {
		if !s.Walkable(dock.Quay[0], dock.Quay[1]) || s.Walkable(dock.Berth[0], dock.Berth[1]) || !s.boatWater(dock.Berth[0], dock.Berth[1]) {
			t.Fatalf("invalid quay/berth %s walk=%v water=%v", dock.ID, s.Walkable(dock.Quay[0], dock.Quay[1]), s.boatWater(dock.Berth[0], dock.Berth[1]))
		}
	}
	for z := -448.0; z <= -389.0; z += .5 {
		if !s.Walkable(1970, z) {
			t.Fatalf("island ramp blocks at %.2f", z)
		}
	}
	for _, id := range []string{"pilot", "guest"} {
		s.states[id] = entry{Position: boatLanding(id, junco), last: now}
	}
	check := func(id, op string, license, allow bool) {
		t.Helper()
		if err := s.BoatAction(id, op, license); (err == nil) != allow {
			t.Fatalf("%s %s: %v", id, op, err)
		}
	}
	check("pilot", "commission", false, true)
	check("pilot", "outfit", false, false)
	check("pilot", "outfit", true, true)
	check("pilot", "permissions", true, true)
	check("guest", "board", false, false)
	check("guest", "board", true, true)
	check("pilot", "board", true, true)
	check("pilot", "depart", true, true)
	follow := func(route [][2]float64) {
		t.Helper()
		for _, point := range route {
			for steps := 0; ; steps++ {
				p := s.State("pilot")
				dx, dz := point[0]-p.X, point[1]-p.Z
				d := math.Hypot(dx, dz)
				if d < .65 {
					break
				}
				if steps >= 2000 {
					t.Fatalf("ship stuck at %.1f %.1f approaching %v", p.X, p.Z, point)
				}
				now = now.Add(150 * time.Millisecond)
				weight := math.Min(1, d/(19.5*.15))
				if _, err := s.Move("pilot", Input{DX: dx / d * weight, DZ: dz / d * weight}); err != nil {
					t.Fatal(err)
				}
				g, err := s.Move("guest", Input{})
				if err != nil || (s.boat.Seats[1] == "guest" && (g.Boat == "" || g.X != s.boat.X || g.Z != s.boat.Z)) {
					t.Fatal("passenger separated")
				}
			}
		}
	}
	// Approach the back of the island before circling to its quay.
	follow([][2]float64{{-375, 1180}, {2380, 1180}, {2380, -1060},
		{1615, -1060}, {1615, -370}, {1970, -370}, island.Berth})
	check("pilot", "moor", true, true)
	if s.boat.Dock != island.ID || s.DurablePosition("pilot").Map != island.Region {
		t.Fatal("did not establish the new recovery quay")
	}
	c, g := NewCombat(s), NewGather(s)
	_ = c.State(auth.Character{ID: "pilot", Level: 1})
	reopened := New()
	if err := NewCombat(reopened).Restore(NewGather(reopened), c.Checkpoint(g)); err != nil {
		t.Fatal(err)
	}
	if reopened.boat.Dock != island.ID || reopened.State("pilot").Map != island.Region || reopened.State("pilot").Boat != "" {
		t.Fatal("restart moved the last safe berth")
	}
	check("guest", "disembark", true, true)
	check("pilot", "disembark", true, true)
	if p := s.State("pilot"); p.X != island.Quay[0] || p.Z != island.Quay[1] || p.Map != island.Region {
		t.Fatal("not ashore", p)
	}
	if at := s.Respawn("pilot"); at.Map == island.Region {
		t.Fatal("island became a checkpoint without the arrival mission")
	}
	s.states["pilot"] = entry{Position: boatLanding("pilot", island), last: now}
	if at := s.respawn("pilot", &auth.TutorialProgress{IslandDiscovered: true}); at.Map != island.Region || !s.Walkable(at.X, at.Z) {
		t.Fatal("island checkpoint failed")
	}
	s.states["pilot"] = entry{Position: boatLanding("pilot", island), last: now}
	check("pilot", "board", true, true)
	check("pilot", "depart", true, true)
	// Return across the north and west of the continent by a different route.
	follow([][2]float64{{1615, -365}, {1615, -775}, {-1335, -775},
		{-1335, 1200}, {-375, 1200}, junco.Berth})
	check("pilot", "moor", true, true)
	check("pilot", "disembark", true, true)
	if s.State("pilot").Map != junco.Region {
		t.Fatal("could not return to the mainland")
	}
}

func TestOpenWaterRespectsLandAndChartEdges(t *testing.T) {
	s := New()
	for _, test := range []struct {
		x, z  float64
		water bool
	}{
		{-1370, -750, true}, // west of the mainland
		{1450, -770, true},  // north of the mainland
		{2290, -560, true},  // east of the island
		{-375, 1310, true},  // beyond the former southern corridor
		{-250, 224.4, true}, // inside the tidal channel
		{64, 226, true},     // Várzea channel near its eastern mouth
		{-189, 224, false},  // bridge across the channel
		{-250, 212, false},  // bank
		{0, 0, false},       // mainland
		{1970, -449, false}, // Farol da Vigília
		{1970, -388, false}, // the pier deck
		{2500, 1400, false}, // beyond the chart
	} {
		if s.boatWater(test.x, test.z) != test.water {
			t.Errorf("navigation at (%v, %v): want water=%v", test.x, test.z, test.water)
		}
	}
}

func TestOpenMouthConnectsChannelToSea(t *testing.T) {
	s := New()
	for x := 62.0; x <= 90; x += .25 {
		if !s.boatWater(x, 225) {
			t.Fatalf("barrier across the eastern mouth at x=%v", x)
		}
	}
	for x := -365.0; x <= -325; x += .25 {
		if !s.boatWater(x, 222.7) {
			t.Fatalf("barrier across the western mouth at x=%v", x)
		}
	}
}

func TestBoatCannotCrossLowBridgeInOneInput(t *testing.T) {
	s := New()
	s.boat = CoastalBoat{Owner: "pilot", Seats: [3]string{"pilot"}, Expedition: true, Condition: 100, X: -196, Z: 224}
	v := entry{Position: Position{CharacterID: "pilot", Boat: "pilot", X: -196, Z: 224}}
	s.sail(&v, 1, 0, 1.0)
	if v.X <= -196 || v.X >= -192 || s.boat.X != v.X {
		t.Fatalf("boat crossed the bridge or failed to advance to it: %+v", v.Position)
	}
}

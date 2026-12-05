package world

import (
	"testing"

	"colony.world/server/internal/auth"
)

func TestRuinasVigiaFootLoopAndCoast(t *testing.T) {
	world := New()
	path := [][2]float64{{1990, -533}, {1997, -553}, {2000, -574}, {2001, -594}, {2000, -608}, {2003, -618},
		{2005, -628}, {2005, -637}, {2010, -644}, {2017, -652}, {2021, -665}, {2026, -676}, {2025, -689}, {2024, -700}}
	for i := 1; i < len(path); i++ {
		a, b := path[i-1], path[i]
		for j := 0; j <= 35; j++ {
			u := float64(j) / 35
			x, z := a[0]+u*(b[0]-a[0]), a[1]+u*(b[1]-a[1])
			if !world.Walkable(x, z) || world.boatWater(x, z) {
				t.Fatalf("loop blocked at %.2f,%.2f", x, z)
			}
			want := "ruinas_vigia"
			if z >= -593 {
				want = "farol_vigilia"
			} else if z <= -660 {
				want = "coroa_ilha"
			}
			if got := world.Region(x, z); got != want {
				t.Fatalf("at %.2f,%.2f got %s, want %s", x, z, got, want)
			}
		}
	}
	for _, p := range [][2]float64{{1940, -634}, {2090, -634}, {2059, -685}} {
		if !world.boatWater(p[0], p[1]) || world.Walkable(p[0], p[1]) {
			t.Fatal("open coast blocked", p)
		}
	}
	if world.Walkable(2001, -625) || !world.Walkable(2005, -625) {
		t.Fatal("gate opening and stone piers disagree")
	}
	safe := Position{X: 2002, Z: -592.9}
	unsafe := Position{X: 2002, Z: -593.3}
	world.classify(&safe)
	world.classify(&unsafe)
	if safe.Zone != "safe" || unsafe.Zone != "pvp" || world.samePvPArea(safe, unsafe) {
		t.Fatal("Farol must remain protected at the northern boundary", safe, unsafe)
	}
	// Beach ownership must also preserve the city rule outside the road.
	for x := 1965.0; x <= 2053; x += .5 {
		if world.Walkable(x, -592.6) && world.Region(x, -592.6) != "farol_vigilia" {
			t.Fatal("coastal fallback moved a safe point into PvP", x)
		}
	}
	entry := world.initial("pilot")
	entry.X, entry.Z = 2005, -636
	world.classify(&entry.Position)
	world.states["pilot"] = entry
	if p := world.respawn("pilot", &auth.TutorialProgress{IslandDiscovered: true}); p.Map != "farol_vigilia" || p.Zone != "safe" {
		t.Fatal("registered player did not recover at Farol", p)
	}
}

func TestRuinasVigiaGatherPointsAreReachable(t *testing.T) {
	world := New()
	count := 0
	for _, node := range NewGather(world).nodes {
		if node.Item != "watch_fragment" {
			continue
		}
		count++
		if !world.Walkable(node.X+1.2, node.Z) && !world.Walkable(node.X-1.2, node.Z) {
			t.Fatal("stone fragment is enclosed by terrain or walls", node.ID)
		}
	}
	if count != 7 {
		t.Fatal("missing fragment points", count)
	}
}

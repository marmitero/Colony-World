package world

import (
	"testing"

	"colony.world/server/internal/auth"
)

func TestFalesiasRidgeAndNavigation(t *testing.T) {
	s := New()
	path := [][2]float64{{2267, -705}, {2274, -726}, {2280, -746}, {2280, -769}, {2280, -787},
		{2283, -806}, {2290, -824}, {2294, -844}, {2296, -863}, {2298, -883}, {2303, -905}, {2300, -927}, {2302, -941}}
	for i := 1; i < len(path); i++ {
		a, b := path[i-1], path[i]
		for j := 0; j <= 48; j++ {
			f := float64(j) / 48
			x, z := a[0]+(b[0]-a[0])*f, a[1]+(b[1]-a[1])*f
			want := "falesias_trovao"
			if z >= -785 {
				want = "jardim_coral"
			}
			if !s.Walkable(x, z) || s.Region(x, z) != want || s.boatWater(x, z) {
				t.Fatalf("ridge at %.2f,%.2f does not belong to %s or is blocked", x, z, want)
			}
		}
	}
	for _, at := range [][2]float64{{2271, -842}, {2334, -878}, {2295, -850}, {2300, -900}} {
		if !s.Walkable(at[0], at[1]) {
			t.Fatal("trail or arch opening blocked", at)
		}
	}
	if s.Walkable(2299.68, -849.84) {
		t.Fatal("arch footing must be solid")
	}
	for z := -969.0; z <= -765; z += .5 {
		if !s.boatWater(2380, z) || s.Walkable(2380, z) {
			t.Fatalf("eastern sea blocked at z=%.2f", z)
		}
	}
	for x := 2238.0; x <= 2374; x += .5 {
		if !s.boatWater(x, -971) {
			t.Fatalf("north sea blocked at x=%.2f", x)
		}
	}
	p := s.initial("pilot")
	p.X, p.Z = 2295, -850
	s.classify(&p.Position)
	s.states["pilot"] = p
	if p.Zone != "pvp" {
		t.Fatal("expected PvP", p)
	}
	if got := s.respawn("pilot", &auth.TutorialProgress{IslandDiscovered: true}); got.Map != "farol_vigilia" || got.Zone != "safe" {
		t.Fatal("licensed visitor must recover at Farol da Vigília", got)
	}
}

func TestFalesiasDepositsAndCreatures(t *testing.T) {
	s := New()
	deposits := 0
	for _, node := range NewGather(s).nodes {
		if node.Item != "charged_quartz" {
			continue
		}
		deposits++
		if node.Tier != 2 || node.Tool != "pickaxe" || s.Region(node.X, node.Z) != "falesias_trovao" ||
			(!s.Walkable(node.X+1.3, node.Z) && !s.Walkable(node.X-1.3, node.Z)) {
			t.Fatal("invalid charged-quartz deposit", node.ID)
		}
	}
	if deposits != 8 {
		t.Fatal("unexpected number of quartz deposits", deposits)
	}
	creatures := 0
	for _, mob := range NewCombat(s).spawns {
		if mob.Species != "storm_tern" && mob.Species != "storm_golem" {
			continue
		}
		creatures++
		if !hostile(mob.Species) || !s.Walkable(mob.X, mob.Z) || s.Region(mob.X, mob.Z) != "falesias_trovao" {
			t.Fatal("invalid cliff creature spawn", mob)
		}
	}
	if creatures != 12 {
		t.Fatal("unexpected number of cliff creatures", creatures)
	}
}

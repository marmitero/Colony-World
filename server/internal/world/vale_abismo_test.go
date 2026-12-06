package world

import (
	"testing"

	"colony.world/server/internal/auth"
)

func TestValeDoAbismoRoutesAndCoast(t *testing.T) {
	s := New()
	routes := [][][2]float64{
		{{2303, -905}, {2281, -907}, {2264, -910}, {2247, -906}, {2232, -899}, {2217, -899}, {2197, -891}, {2178, -894}, {2159, -895}, {2143, -903}, {2128, -896}},
		{{2217, -899}, {2208, -881}, {2193, -870}, {2179, -864}, {2161, -870}, {2143, -884}, {2143, -903}},
		{{2197, -891}, {2188, -910}, {2171, -917}, {2158, -912}, {2143, -903}},
	}
	for _, route := range routes {
		for i := 1; i < len(route); i++ {
			a, b := route[i-1], route[i]
			for j := 0; j <= 40; j++ {
				f := float64(j) / 40
				x, z := a[0]+(b[0]-a[0])*f, a[1]+(b[1]-a[1])*f
				want := "vale_abismo"
				if x >= 2248 {
					want = "falesias_trovao"
				}
				if !s.Walkable(x, z) || s.Region(x, z) != want || s.boatWater(x, z) {
					t.Fatalf("trail blocked at %.2f,%.2f in %s", x, z, want)
				}
			}
		}
	}
	for _, p := range [][2]float64{{2090, -913}, {2182, -970}, {2190, -820}, {2340, -975}} {
		if !s.boatWater(p[0], p[1]) || s.Walkable(p[0], p[1]) {
			t.Fatal("open sea blocked", p)
		}
	}
	if s.Walkable(2200, -883) {
		t.Fatal("basalt spire has no collision")
	}
	p := s.initial("pilot")
	p.X, p.Z = 2197, -891
	s.classify(&p.Position)
	s.states["pilot"] = p
	if p.Zone != "pvp" {
		t.Fatal("valley must enable PvP", p)
	}
	if r := s.respawn("pilot", &auth.TutorialProgress{IslandDiscovered: true}); r.Map != "farol_vigilia" || r.Zone != "safe" {
		t.Fatal("registered character lost safe respawn", r)
	}
}

func TestValeDoAbismoDepositsAndCreatures(t *testing.T) {
	s := New()
	deposits := 0
	for _, node := range NewGather(s).nodes {
		if node.Item != "deep_obsidian" {
			continue
		}
		deposits++
		if s.Region(node.X, node.Z) != "vale_abismo" || node.Tier != 2 || node.Tool != "pickaxe" ||
			(!s.Walkable(node.X+1.3, node.Z) && !s.Walkable(node.X-1.3, node.Z)) {
			t.Fatal("obsidian deposit is unusable", node.ID)
		}
	}
	if deposits != 8 {
		t.Fatal("unexpected obsidian deposit count", deposits)
	}
	creatures := 0
	for _, mob := range NewCombat(s).spawns {
		if mob.Species != "abyss_hound" && mob.Species != "abyss_sentinel" {
			continue
		}
		creatures++
		if !hostile(mob.Species) || !s.Walkable(mob.X, mob.Z) || s.Region(mob.X, mob.Z) != "vale_abismo" {
			t.Fatal("invalid valley creature spawn", mob)
		}
	}
	if creatures != 12 {
		t.Fatal("unexpected valley creature count", creatures)
	}
}

package world

import (
	"testing"

	"colony.world/server/internal/auth"
)

func TestCostaCortanteFootRouteAndSailing(t *testing.T) {
	s := New()
	for z := -551.0; z >= -589; z -= .25 {
		want := "ancoradouro_nevoa"
		if z < -568 {
			want = "costa_cortante"
		}
		if !s.Walkable(1777, z) || s.Region(1777, z) != want || s.boatWater(1777, z) {
			t.Fatalf("ridge join at z=%.2f must be a walkable part of %s", z, want)
		}
	}
	for z := -753.0; z <= -575; z += .5 {
		if !s.boatWater(1649, z) || !s.boatWater(1830, z) {
			t.Fatalf("open sea beside I02 is blocked at z=%.2f", z)
		}
	}
	for _, p := range [][2]float64{{1754, -720}, {1702, -659}, {1796, -630}, {1745, -671}} {
		if !s.Walkable(p[0], p[1]) || s.Region(p[0], p[1]) != "costa_cortante" {
			t.Fatal("blocked I02 landmark or trail", p)
		}
	}
	if s.Walkable(1649, -713) {
		t.Fatal("open sea must not be walkable")
	}

	pos := s.initial("pilot")
	pos.X, pos.Z = 1764, -680
	s.classify(&pos.Position)
	s.states["pilot"] = pos
	if pos.Zone != "pvp" {
		t.Fatal("I02 must enable PvP", pos)
	}
	if got := s.respawn("pilot", &auth.TutorialProgress{IslandDiscovered: true}); got.Map != "farol_vigilia" || got.Zone != "safe" {
		t.Fatal("registered character must respawn in the safe city", got)
	}

	combat := NewCombat(s)
	for _, m := range combat.mobs {
		if m.Species == "cliff_gull" && (!s.Walkable(m.X, m.Z) || !hostile(m.Species)) {
			t.Fatal("the gull must spawn on walkable land as a hostile creature", m)
		}
	}
}

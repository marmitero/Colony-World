package world

import (
	"testing"

	"colony.world/server/internal/auth"
)

func TestEscarpaJoinTowerAndSea(t *testing.T) {
	s := New()
	for z := -737.0; z >= -772; z -= .25 {
		want := "costa_cortante"
		if z < -750 {
			want = "escarpa_vento"
		}
		if !s.Walkable(1753, z) || s.Region(1753, z) != want || s.boatWater(1753, z) {
			t.Fatalf("join at z=%.2f must be walkable on %s", z, want)
		}
	}
	for x := 1849.0; x <= 1865; x += .25 {
		if !s.Walkable(x, -884) {
			t.Fatalf("tower's west breach is blocked at x=%.2f", x)
		}
	}
	if s.Walkable(1872.4, -883) || s.boatWater(1866, -883) {
		t.Fatal("intact tower wall or summit fails to block passage")
	}
	for x := 1660.0; x < 1945; x += .5 {
		if !s.boatWater(x, -942) || s.Walkable(x, -942) {
			t.Fatalf("open sea north of the Escarpa blocked at x=%.2f", x)
		}
	}

	entry := s.initial("pilot")
	entry.X, entry.Z = 1802, -876
	s.classify(&entry.Position)
	s.states["pilot"] = entry
	if entry.Zone != "pvp" {
		t.Fatal("Escarpa must enable PvP", entry)
	}
	if got := s.respawn("pilot", &auth.TutorialProgress{IslandDiscovered: true}); got.Map != "farol_vigilia" || got.Zone != "safe" {
		t.Fatal("registered player must recover at the Farol", got)
	}

	creatures := 0
	for _, m := range NewCombat(s).spawns {
		if m.Species != "ridge_cat" && m.Species != "ridge_harpy" {
			continue
		}
		creatures++
		if !s.Walkable(m.X, m.Z) || !hostile(m.Species) || s.Region(m.X, m.Z) != "escarpa_vento" {
			t.Fatal("invalid Escarpa creature spawn", m)
		}
	}
	if creatures != 12 {
		t.Fatalf("expected 12 Escarpa creatures, got %d", creatures)
	}
}

func TestEscarpaRestoresPreviousCostaPosition(t *testing.T) {
	s := New()
	c := NewCombat(s)
	checkpoint := []byte(`{"version":1,"geography_revision":3,"architecture_revision":3,"players":{"pilot":{"position":{"character_id":"pilot","map":"costa_cortante","zone":"pvp","x":1753,"z":-751},"hp":117,"max_hp":200,"energy":90}}}`)
	if err := c.Restore(NewGather(s), checkpoint); err != nil {
		t.Fatal(err)
	}
	if got := s.State("pilot"); got.Map != "escarpa_vento" || got.Zone != "pvp" || got.X != 1753 || got.Z != -751 || c.players["pilot"].hp != 117 {
		t.Fatal("restored player lost position or health", got)
	}
}

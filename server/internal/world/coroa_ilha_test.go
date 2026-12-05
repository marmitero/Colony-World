package world

import (
	"testing"

	"colony.world/server/internal/auth"
)

func TestCoroaRoutesAndShore(t *testing.T) {
	s := New()
	for x := 1885.0; x <= 1920; x += .25 {
		want := "escarpa_vento"
		if x >= 1900 {
			want = "coroa_ilha"
		}
		if !s.Walkable(x, -894) || s.Region(x, -894) != want || s.boatWater(x, -894) {
			t.Fatalf("western pass at x=%.2f must be walkable in %s", x, want)
		}
	}
	for _, p := range [][2]float64{{1990, -829}, {1988, -825}, {2024, -700}, {2027, -705}, {2095, -770}} {
		if !s.Walkable(p[0], p[1]) || s.Region(p[0], p[1]) != "coroa_ilha" {
			t.Fatalf("Coroa landmark is unreachable at %v", p)
		}
	}
	if s.Walkable(1994, -829) {
		t.Fatal("the monument must stop players at its base")
	}
	for _, p := range [][2]float64{{1970, -943}, {2145, -800}, {1937, -640}, {2070, -647}} {
		if !s.boatWater(p[0], p[1]) || s.Walkable(p[0], p[1]) {
			t.Fatalf("open sea is blocked at %v", p)
		}
	}

	player := s.initial("pilot")
	player.X, player.Z = 1990, -829
	s.classify(&player.Position)
	s.states["pilot"] = player
	if player.Zone != "pvp" {
		t.Fatal("summit must allow PvP", player)
	}
	if got := s.respawn("pilot", &auth.TutorialProgress{IslandDiscovered: true}); got.Map != "farol_vigilia" || got.Zone != "safe" {
		t.Fatal("registered player must recover at Farol da Vigília", got)
	}
}

func TestCoroaMigrationKeepsOldEscarpaPosition(t *testing.T) {
	s := New()
	c := NewCombat(s)
	snapshot := []byte(`{"version":1,"geography_revision":4,"architecture_revision":3,"players":{"pilot":{"position":{"character_id":"pilot","map":"escarpa_vento","zone":"pvp","x":1901,"z":-894},"hp":121,"max_hp":200,"energy":90}}}`)
	if err := c.Restore(NewGather(s), snapshot); err != nil {
		t.Fatal(err)
	}
	if got := s.State("pilot"); got.Map != "coroa_ilha" || got.Zone != "pvp" || got.X != 1901 || got.Z != -894 || c.players["pilot"].hp != 121 {
		t.Fatal("old character position or health was lost", got)
	}
}

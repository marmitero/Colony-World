package world

import "testing"

func TestPublicBanksUseDryShoreInsteadOfOldRectangles(t *testing.T) {
	s := New()
	for _, p := range []struct {
		id   string
		x, z float64
	}{
		{"bravamar", -.5, 27}, {"bosque", -76, 45.5}, {"prado", -203, 49}, {"corredor", -267, 23},
		{"baixio", -319, -466}, {"forjaponte", -367, -81}, {"recanto", 266, -207.5}, {"encosta", -644, -245.5},
		{"muralha", -1000, -246}, {"varzea", 65, 158}, {"charco", -475.5, 674}, {"porto_junco", -359, 1008},
		{"costa_mares", -622, 1060}, {"mata_sal", 793, 306}, {"vigilia_alta", 1063, 365},
		{"passagem_cedros", 1390, 606}, {"farol_vigilia", 1993, -585},
	} {
		original, origin := s.regionSurface(s.inlandRegion(p.x, p.z))
		if original.Walkable(p.x-origin[0], p.z-origin[1]) || !s.Walkable(p.x, p.z) || s.Region(p.x, p.z) != p.id {
			t.Errorf("%s shore at %.2f %.2f was not opened", p.id, p.x, p.z)
		}
	}
	for _, point := range [][2]float64{{0, 37}, {90, 158}, {-319, -489}, {-622, 1080}, {1993, -604}, {-118, 409}} {
		if s.Walkable(point[0], point[1]) {
			t.Errorf("sea or natural pool is walkable: %v", point)
		}
	}
	for _, p := range [][2][2]float64{
		{{-126, 19.1}, {-117.5, 19.1}},
		{{-314.8, -50}, {-312, -50}},
		{{-209, 218.8}, {-209, 225}},
		{{-417, 669.4}, {-417, 684}},
	} {
		if !s.Walkable(p[0][0], p[0][1]) || s.Walkable(p[1][0], p[1][1]) {
			t.Errorf("freshwater bank or blocked water diverged: %v", p)
		}
	}
}

func TestCheckpointMovesOldPondBankPositionOntoDryGround(t *testing.T) {
	s := New()
	c := NewCombat(s)
	data := []byte(`{"version":1,"geography_revision":1,"architecture_revision":3,"players":{"saved":{"position":{"character_id":"saved","map":"bosque","zone":"safe","x":-124.4,"z":18.7},"hp":109,"max_hp":200}}}`)
	if s.Walkable(-124.4, 18.7) {
		t.Fatal("legacy point must now be in the pond")
	}
	if err := c.Restore(NewGather(s), data); err != nil {
		t.Fatal(err)
	}
	p := s.State("saved")
	if p.Map != "bosque" || !s.Walkable(p.X, p.Z) || distance(p.X, p.Z, -124.4, 18.7) > 3 {
		t.Fatal("legacy point did not reach the nearby bank", p)
	}
}

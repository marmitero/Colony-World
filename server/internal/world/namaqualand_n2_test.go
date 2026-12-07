package world

import (
	"strings"
	"testing"
)

func TestNamaqualandN2ObstaclesLeaveRoomToWalk(t *testing.T) {
	world := New()
	tested := 0
	for _, district := range world.regions.Districts {
		geometry := world.districts[district.ID]
		for _, box := range geometry.Boxes {
			if !strings.Contains(box.ID, "_nama_n2_") {
				continue
			}
			tested++
			x, z := district.Origin[0]+box.X, district.Origin[1]+box.Z
			if world.Region(x, z) != district.ID || world.Walkable(x, z) {
				t.Errorf("%s: colisão ausente em %.2f %.2f", box.ID, x, z)
			}
			for _, delta := range [][2]float64{{-1.65, 0}, {1.65, 0}, {0, -1.65}, {0, 1.65}} {
				if !world.Walkable(x+delta[0], z+delta[1]) {
					t.Errorf("%s: passagem lateral bloqueada em %.2f %.2f", box.ID, x+delta[0], z+delta[1])
				}
			}
		}
	}
	if tested != 14 {
		t.Fatalf("esperava 14 colisores, verificados %d", tested)
	}
}

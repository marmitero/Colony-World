package world

import (
	"math"
	"strings"
	"testing"
)

func TestNamaqualandN4FallenTrunksKeepLateralPassage(t *testing.T) {
	world := New()
	count := 0
	for _, district := range world.regions.Districts {
		for _, trunk := range world.districts[district.ID].Boxes {
			if !strings.Contains(trunk.ID, "_nama_n4_") {
				continue
			}
			count++
			x, z := district.Origin[0]+trunk.X, district.Origin[1]+trunk.Z
			if world.Walkable(x, z) || world.boatWater(x, z) {
				t.Errorf("%s: núcleo deve bloquear em terra", trunk.ID)
			}
			clearance := math.Hypot(trunk.HX, trunk.HZ) + 1
			for _, offset := range [][2]float64{{clearance, 0}, {-clearance, 0}, {0, clearance}, {0, -clearance}} {
				if !world.Walkable(x+offset[0], z+offset[1]) {
					t.Errorf("%s: passagem lateral bloqueada", trunk.ID)
				}
			}
		}
	}
	if count != 6 {
		t.Fatalf("esperava seis troncos com colisor, verificados %d", count)
	}
}

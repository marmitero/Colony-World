package world

import (
	"math"
	"strings"
	"testing"
)

func TestNamaqualandN3RocksStayOnLandAndLeavePassage(t *testing.T) {
	world := New()
	count := 0
	for _, district := range world.regions.Districts {
		for _, rock := range world.districts[district.ID].Boxes {
			if !strings.Contains(rock.ID, "_nama_n3_") {
				continue
			}
			count++
			x, z := district.Origin[0]+rock.X, district.Origin[1]+rock.Z
			if !publicShore.containsLand(x, z) || world.Walkable(x, z) || world.boatWater(x, z) {
				t.Errorf("%s: colisor deve bloquear em terra", rock.ID)
			}
			clearance := math.Hypot(rock.HX, rock.HZ) + .95
			for _, delta := range [][2]float64{{clearance, 0}, {-clearance, 0}, {0, clearance}, {0, -clearance}} {
				if !world.Walkable(x+delta[0], z+delta[1]) {
					t.Errorf("%s: passagem lateral bloqueada", rock.ID)
				}
			}
		}
	}
	if count != 36 {
		t.Fatalf("esperava 36 colisores, verificados %d", count)
	}
	for _, point := range [][2]float64{{1700, -940}, {2190, -820}, {2182, -970}, {2340, -975}} {
		if !world.boatWater(point[0], point[1]) {
			t.Errorf("corredor de navegação bloqueado em %v", point)
		}
	}
}

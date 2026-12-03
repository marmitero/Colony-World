package world

import (
	"math"
	"testing"
	"time"
)

func TestVarzeaCoastalPathConnectsToCharco(t *testing.T) {
	s := New()
	if s.Walkable(-118, 409) || s.Walkable(76, 380) {
		t.Fatal("the sheltered pool and open sea must block foot traffic")
	}
	route := [][2]float64{{20, 333}, {30, 348}, {33, 370}, {21, 394}, {-3, 418}, {-31, 440}, {-62, 464}, {-95, 487}, {-129, 502}, {-159, 503}, {-178, 491}}
	now := time.Now()
	s.now = func() time.Time { return now }
	s.states["walker"] = entry{Position: Position{Map: "varzea", Zone: "safe", X: 20, Z: 333, CharacterID: "walker"}, last: now}
	for _, target := range route[1:] {
		for tick := 0; ; tick++ {
			p := s.State("walker")
			dx, dz := target[0]-p.X, target[1]-p.Z
			dist := math.Hypot(dx, dz)
			if dist < .28 {
				break
			}
			if tick > 130 {
				t.Fatalf("blocked coast at %.2f %.2f toward %v", p.X, p.Z, target)
			}
			now = now.Add(150 * time.Millisecond)
			rate := math.Min(1, dist/.675)
			if _, err := s.Move("walker", Input{DX: dx / dist * rate, DZ: dz / dist * rate}); err != nil {
				t.Fatal(err)
			}
		}
	}
	p := s.State("walker")
	if p.Map != "charco" || p.Zone == "pvp" {
		t.Fatal("did not reach the Charco bank", p)
	}
}

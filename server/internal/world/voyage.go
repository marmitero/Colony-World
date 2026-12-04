package world

import (
	_ "embed"
	"encoding/json"
	"math"
)

//go:embed voyage.json
var voyageData []byte

type berth struct {
	ID      string     `json:"id"`
	Region  string     `json:"region"`
	Name    string     `json:"name"`
	Quay    [2]float64 `json:"quay"`
	Berth   [2]float64 `json:"berth"`
	Heading float64    `json:"heading"`
}

var voyage = func() (v struct {
	Bounds [4]float64 `json:"bounds"`
	Piers  []berth    `json:"piers"`
}) {
	if err := json.Unmarshal(voyageData, &v); err != nil {
		panic(err)
	}
	return
}()

func berthByID(id string) berth {
	for _, b := range voyage.Piers {
		if b.ID == id {
			return b
		}
	}
	return voyage.Piers[0]
}

func nearestQuay(p Position) (berth, bool) {
	for _, b := range voyage.Piers {
		if distance(p.X, p.Z, b.Quay[0], b.Quay[1]) <= boatBoardReach {
			return b, true
		}
	}
	return berth{}, false
}

func nearestBerth(x, z float64, exp bool) (berth, bool) {
	for i, b := range voyage.Piers {
		if i > 0 && !exp {
			break
		}
		if distance(x, z, b.Berth[0], b.Berth[1]) <= 6 {
			return b, true
		}
	}
	return berth{}, false
}

func segmentDistance(x, z float64, a, b [2]float64) float64 {
	dx, dz := b[0]-a[0], b[1]-a[1]
	t := math.Min(1, math.Max(0, ((x-a[0])*dx+(z-a[1])*dz)/(dx*dx+dz*dz)))
	return distance(x, z, a[0]+dx*t, a[1]+dz*t)
}

func polygonPosition(x, z float64, outline [][2]float64) (bool, float64) {
	inside := false
	clearance := math.Inf(1)
	for i, a := range outline {
		b := outline[(i+1)%len(outline)]
		if (a[1] > z) != (b[1] > z) && x < (b[0]-a[0])*(z-a[1])/(b[1]-a[1])+a[0] {
			inside = !inside
		}
		clearance = math.Min(clearance, segmentDistance(x, z, a, b))
	}
	return inside, clearance
}

const hullClearance = 1.35

// The chart covers the continental coast and the archipelago on every side.
func (s *Service) boatWater(x, z float64) bool {
	if !withinRegionBounds(voyage.Bounds, x, z) {
		return false
	}
	for _, offset := range [][2]float64{{0, 0}, {hullClearance, 0}, {-hullClearance, 0}, {0, hullClearance}, {0, -hullClearance}} {
		if !s.waterAt(x+offset[0], z+offset[1]) {
			return false
		}
	}
	return true
}

func (s *Service) waterAt(x, z float64) bool {
	if !publicShore.containsLand(x, z) {
		// Piers can be walkable even where they extend past the shoreline.
		return !s.Walkable(x, z)
	}
	// A tidal mouth can extend outside its district before it joins the
	// ocean. Read its world placement instead of relying on region ownership.
	for _, district := range s.regions.Districts {
		for _, water := range s.districts[district.ID].Waters {
			if water.Tidal && water.blocks(x-district.Origin[0], z-district.Origin[1], 0) {
				return true
			}
		}
	}
	return false
}

func boatLanding(id string, b berth) Position {
	return Position{X: b.Quay[0], Z: b.Quay[1], Map: b.Region, Zone: "safe", CharacterID: id}
}

func (b *CoastalBoat) dockedAt(target berth) {
	b.Dock = target.ID
	b.X, b.Z, b.Heading, b.Moored = target.Berth[0], target.Berth[1], target.Heading, true
}

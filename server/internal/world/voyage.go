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
	Waypoints [][2]float64 `json:"waypoints"`
	HalfWidth float64      `json:"half_width"`
	Island    string       `json:"island"`
	Piers     []berth      `json:"piers"`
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

func (s *Service) voyageWater(x, z float64) bool {
	if x < -470 || (x < 1700 && z < 1123) {
		if z >= 1100 && x >= -475 && x <= -275 {
			// Seam between the authored coastal shelf and open water.
		} else if z >= 1092 && z < 1100 && x >= -471 && x <= -275 {
			return true
		} else {
			return s.boatWater(x, z)
		}
	}
	for _, d := range s.regions.Districts {
		if d.ID != voyage.Island {
			continue
		}
		if x >= d.Bounds[0]-16 && x <= d.Bounds[1]+16 && z >= d.Bounds[2]-16 && z <= d.Bounds[3]+16 {
			inside, clearance := polygonPosition(x-d.Origin[0], z-d.Origin[1], s.districts[d.ID].Boundary)
			if inside || clearance < 9 {
				return false
			}
		}
	}
	if x > 1960 && x < 1980 && z < -383.1 {
		return false
	}
	for i, a := range voyage.Waypoints[:len(voyage.Waypoints)-1] {
		if segmentDistance(x, z, a, voyage.Waypoints[i+1]) <= voyage.HalfWidth {
			return true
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

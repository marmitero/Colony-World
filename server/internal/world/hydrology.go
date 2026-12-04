package world

import (
	"math"
	"sort"
)

// A cross section is station, lateral center (shoreline for sea), width, and depth.
type WaterProfile struct {
	Axis      string       `json:"axis"`
	Mode      string       `json:"mode"`
	Tidal     bool         `json:"tidal"`
	Sections  [][4]float64 `json:"sections"`
	Crossings [][]float64  `json:"crossings"`
}

func (w WaterProfile) blocks(x, z, radius float64) bool {
	s, lateral := x, z
	if w.Axis == "z" {
		s, lateral = z, x
	}
	if len(w.Sections) < 2 || s < w.Sections[0][0] || s > w.Sections[len(w.Sections)-1][0] {
		return false
	}
	i := sort.Search(len(w.Sections)-1, func(i int) bool { return w.Sections[i+1][0] >= s })
	a, b := w.Sections[i], w.Sections[i+1]
	f := (s - a[0]) / (b[0] - a[0])
	width := a[2] + (b[2]-a[2])*f
	center := a[1] + (b[1]-a[1])*f
	for _, crossing := range w.Crossings {
		if len(crossing) >= 2 && s >= crossing[0]+radius && s <= crossing[1]-radius &&
			(w.Mode != "sea" || (len(crossing) == 3 && lateral <= crossing[2]-radius)) {
			return false
		}
	}
	if w.Mode == "sea" {
		return lateral >= center-radius && lateral <= center+width+radius
	}
	return width > 0.05 && math.Abs(lateral-center) <= width+radius
}

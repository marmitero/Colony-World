package world

import (
	"bytes"
	"compress/zlib"
	_ "embed"
	"encoding/json"
	"io"
	"math"
)

//go:embed shore_access.json
var shoreData []byte

const shoreRow = 8.0

type shoreAccess struct {
	Origin [2]float64 `json:"origin"`
	Cell   float64    `json:"cell"`
	Width  int        `json:"width"`
	Height int        `json:"height"`
	IDs    []string   `json:"ids"`
	grid   []byte
	rows   map[int][][2][2]float64
}

// The raster selects the adjacent district. The shoreline polygons decide
// the actual land/water boundary independently of the raster resolution.
var publicShore = loadShoreAccess()

func loadShoreAccess() shoreAccess {
	var s shoreAccess
	var data struct {
		*shoreAccess
		Rings   [][][2]float64 `json:"rings"`
		Deflate []byte         `json:"deflate"`
	}
	data.shoreAccess = &s
	if err := json.Unmarshal(shoreData, &data); err != nil {
		panic(err)
	}
	reader, err := zlib.NewReader(bytes.NewReader(data.Deflate))
	if err != nil {
		panic(err)
	}
	defer reader.Close()
	s.grid, err = io.ReadAll(reader)
	if err != nil || len(s.grid) != s.Width*s.Height {
		panic("invalid coastal ownership grid")
	}
	s.rows = make(map[int][][2][2]float64)
	for _, ring := range data.Rings {
		for i, a := range ring {
			b := ring[(i+1)%len(ring)]
			if a[1] == b[1] {
				continue
			}
			for y := int(math.Floor(math.Min(a[1], b[1]) / shoreRow)); y <= int(math.Floor(math.Max(a[1], b[1])/shoreRow)); y++ {
				s.rows[y] = append(s.rows[y], [2][2]float64{a, b})
			}
		}
	}
	return s
}

func (s shoreAccess) area(x, z float64) string {
	col, row := int(math.Floor((x-s.Origin[0])/s.Cell)), int(math.Floor((z-s.Origin[1])/s.Cell))
	if col < 0 || row < 0 || col >= s.Width || row >= s.Height {
		return ""
	}
	id := int(s.grid[row*s.Width+col])
	if id == 0 || id > len(s.IDs) {
		return ""
	}
	if !s.containsLand(x, z) {
		return ""
	}
	return s.IDs[id-1]
}

func (s shoreAccess) containsLand(x, z float64) bool {
	inside := false
	for _, edge := range s.rows[int(math.Floor(z/shoreRow))] {
		a, b := edge[0], edge[1]
		if (a[1] > z) != (b[1] > z) && x < a[0]+(b[0]-a[0])*(z-a[1])/(b[1]-a[1]) {
			inside = !inside
		}
	}
	return inside
}

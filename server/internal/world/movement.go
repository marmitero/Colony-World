package world

import (
	"colony.world/server/internal/auth"
	"embed"
	"encoding/json"
	"errors"
	"math"
	"sync"
	"time"
)

//go:embed collision.json
var collisionData []byte

//go:embed forest_collision.json
var forestData []byte

//go:embed rust_collision.json
var rustData []byte

//go:embed prado_collision.json
var pradoData []byte

//go:embed *_collision.json
var districtCollisions embed.FS

type District struct {
	CoastalLand   [][2]float64 `json:"coastal_land,omitempty"`
	CoastalBounds [4]float64   `json:"coastal_bounds,omitempty"`
	PvP           bool         `json:"pvp,omitempty"`
	ID            string       `json:"id"`
	Origin        [2]float64   `json:"origin"`
	Bounds        [4]float64   `json:"bounds"`
	Extensions    [][4]float64 `json:"extensions,omitempty"`
}

//go:embed regions.json
var regionData []byte

type Regions struct {
	Districts      []District `json:"districts"`
	PradoOffset    [2]float64 `json:"prado_offset"`
	PradoBoundaryX float64    `json:"prado_boundary_x"`
	ForestOffset   [2]float64 `json:"forest_offset"`
	RustOffset     [2]float64 `json:"rust_offset"`
	RustBoundaryX  float64    `json:"rust_boundary_x"`
	FuturePVX      float64    `json:"future_pvp_x"`
	BoundaryX      float64    `json:"boundary_x"`
}

type Box struct {
	ID     string  `json:"id"`
	X      float64 `json:"x"`
	Z      float64 `json:"z"`
	HX     float64 `json:"hx"`
	HZ     float64 `json:"hz"`
	Height float64 `json:"height"`
	Rot    float64 `json:"rot"`
}
type Geometry struct {
	Boundary [][2]float64 `json:"boundary,omitempty"`
	MaxZ     float64      `json:"max_z"`
	Version  int          `json:"version"`
	Spawn    [2]float64   `json:"spawn"`
	Bounds   [3]float64   `json:"bounds"`
	Radius   float64      `json:"radius"`
	Arena    struct {
		Center [2]float64 `json:"center"`
		Radius float64    `json:"radius"`
	} `json:"arena"`
	Waters []WaterProfile `json:"waters,omitempty"`
	Piers  []Box          `json:"piers"`
	Boxes  []Box          `json:"boxes"`
}
type Position struct {
	Boat        string  `json:"boat_id,omitempty"`
	Seat        int     `json:"boat_seat,omitempty"`
	Instance    string  `json:"instance,omitempty"`
	Map         string  `json:"map"`
	X           float64 `json:"x"`
	Z           float64 `json:"z"`
	Zone        string  `json:"zone"`
	CharacterID string  `json:"character_id"`
}

const MaxInputMS = 400.0

type MoveStep struct {
	DX  float64 `json:"dx"`
	DZ  float64 `json:"dz"`
	Run bool    `json:"run"`
	MS  float64 `json:"ms"`
}
type Input struct {
	Steps   []MoveStep `json:"steps,omitempty"`
	Compact bool       `json:"compact,omitempty"`
	DX      float64    `json:"dx"`
	DZ      float64    `json:"dz"`
	Run     bool       `json:"run"`
}
type entry struct {
	Position
	last           time.Time
	credit         float64
	returnPosition *Position
}
type Service struct {
	boat               CoastalBoat
	boatActivity       time.Time
	mu                 sync.Mutex
	geom               Geometry
	prado              Geometry
	forest             Geometry
	rust               Geometry
	regions            Regions
	districts          map[string]Geometry
	states             map[string]entry
	residenceBuildings map[string][]auth.Building
	now                func() time.Time
}

var ErrInput = errors.New("invalid movement input")

func New() *Service {
	var g Geometry
	if e := json.Unmarshal(collisionData, &g); e != nil {
		panic(e)
	}
	var forest Geometry
	if e := json.Unmarshal(forestData, &forest); e != nil {
		panic(e)
	}
	var rust Geometry
	if e := json.Unmarshal(rustData, &rust); e != nil {
		panic(e)
	}
	var prado Geometry
	if e := json.Unmarshal(pradoData, &prado); e != nil {
		panic(e)
	}
	var regions Regions
	if e := json.Unmarshal(regionData, &regions); e != nil {
		panic(e)
	}
	districts := map[string]Geometry{}
	for _, region := range regions.Districts {
		data, err := districtCollisions.ReadFile(region.ID + "_collision.json")
		if err != nil {
			panic(err)
		}
		var geometry Geometry
		if err := json.Unmarshal(data, &geometry); err != nil {
			panic(err)
		}
		districts[region.ID] = geometry
	}
	return &Service{districts: districts, geom: g, prado: prado, forest: forest, rust: rust, regions: regions, states: map[string]entry{}, residenceBuildings: map[string][]auth.Building{}, now: time.Now}
}
func (s *Service) initial(id string) entry {
	return entry{Position: Position{Map: "bravamar", X: s.geom.Spawn[0], Z: s.geom.Spawn[1], Zone: "safe", CharacterID: id}, last: s.now()}
}
func (s *Service) State(id string) Position {
	s.mu.Lock()
	defer s.mu.Unlock()
	v, ok := s.states[id]
	if !ok {
		v = s.initial(id)
		s.states[id] = v
	}
	return v.Position
}
func (s *Service) Move(id string, in Input) (Position, error) {
	return s.moveWithFactor(id, in, 1)
}
func (in Input) Moving() bool {
	if in.DX != 0 || in.DZ != 0 {
		return true
	}
	for _, v := range in.Steps {
		if v.DX != 0 || v.DZ != 0 {
			return true
		}
	}
	return false
}
func validDirection(dx, dz float64) bool {
	return !math.IsNaN(dx) && !math.IsNaN(dz) && !math.IsInf(dx, 0) && !math.IsInf(dz, 0) && math.Hypot(dx, dz) <= 1.01
}
func (s *Service) moveWithFactor(id string, in Input, factor float64) (Position, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if !validDirection(in.DX, in.DZ) || len(in.Steps) > 32 {
		return Position{}, ErrInput
	}
	total := 0.0
	for _, step := range in.Steps {
		if !validDirection(step.DX, step.DZ) || math.IsNaN(step.MS) || math.IsInf(step.MS, 0) || step.MS <= 0 || step.MS > MaxInputMS {
			return Position{}, ErrInput
		}
		total += step.MS
	}
	if total > MaxInputMS+.001 {
		return Position{}, ErrInput
	}
	v, ok := s.states[id]
	if !ok {
		v = s.initial(id)
	}
	now := s.now()
	elapsed := math.Max(0, now.Sub(v.last).Seconds())
	v.last = now
	if in.Steps == nil {
		// Legacy v1 requests preserve the original bounded movement semantics.
		v.credit = 0
		s.applyMotion(&v, in.DX, in.DZ, in.Run, math.Min(.16, elapsed), factor)
	} else {
		// Client provides intentions, never coordinates. Server time caps total movement;
		// at most 60 ms unused credit absorbs request jitter, no offline catch-up.
		available := math.Min(MaxInputMS/1000, elapsed+v.credit)
		for _, step := range in.Steps {
			dt := math.Min(available, step.MS/1000)
			s.applyMotion(&v, step.DX, step.DZ, step.Run, dt, factor)
			available -= dt
		}
		v.credit = math.Min(.06, math.Max(0, available))
	}
	if v.Instance != "" || v.Boat != "" {
		s.states[id] = v
		return v.Position, nil
	}
	s.classify(&v.Position)
	s.states[id] = v
	return v.Position, nil
}

func (s *Service) classify(v *Position) {
	v.Map = s.Region(v.X, v.Z)
	v.Zone = "safe"
	if v.Map == "ferrugem" && v.X >= s.regions.FuturePVX {
		v.Zone = "pvp_future"
	}
	switch s.pvpArea(*v) {
	case "":
	case "arena":
		v.Zone = "arena"
	default:
		v.Zone = "pvp"
	}
}
func (s *Service) applyMotion(v *entry, dx, dz float64, run bool, dt, factor float64) {
	if v.Boat != "" {
		s.sail(v, dx, dz, dt)
		return
	}
	if dt <= 0 || dx == 0 && dz == 0 {
		return
	}
	if n := math.Hypot(dx, dz); n > 1 {
		dx /= n
		dz /= n
	}
	speed := 4.5
	if run {
		speed = 6
	}
	speed *= factor
	dx *= dt * speed
	dz *= dt * speed
	steps := max(1, int(math.Ceil(math.Hypot(dx, dz)/.12)))
	for i := 0; i < steps; i++ {
		nx, nz := v.X+dx/float64(steps), v.Z+dz/float64(steps)
		walkable := s.Walkable
		if v.Instance != "" {
			walkable = func(x, z float64) bool { return s.residenceWalkable(v.Instance, x, z) }
		}
		if walkable(nx, nz) {
			v.X, v.Z = nx, nz
			continue
		}
		if walkable(nx, v.Z) {
			v.X = nx
		}
		if walkable(v.X, nz) {
			v.Z = nz
		}
	}
}
func (g Geometry) Walkable(x, z float64) bool {
	r := g.Radius
	if x < g.Bounds[0] || x > g.Bounds[1] || z < g.Bounds[2] {
		return false
	}
	if g.MaxZ > 0 && z > g.MaxZ {
		return false
	}
	if len(g.Boundary) > 2 {
		inside, clearance := polygonPosition(x, z, g.Boundary)
		for _, p := range g.Piers {
			if math.Abs(x-p.X) <= p.HX-r && math.Abs(z-p.Z) <= p.HZ-r {
				inside, clearance = true, r
				break
			}
		}
		if !inside || clearance < r {
			return false
		}
	}
	shore := 26.5 + 1.8*math.Sin(x*.12) + .9*math.Sin(x*.26+1.2)
	if g.MaxZ == 0 && z > shore-r {
		onPier := false
		for _, p := range g.Piers {
			if math.Abs(x-p.X) <= p.HX-r && math.Abs(z-p.Z) <= p.HZ-r {
				onPier = true
			}
		}
		if !onPier {
			return false
		}
	}
	return g.clearSurface(x, z, false)
}

func (g Geometry) clearSurface(x, z float64, shore bool) bool {
	r := g.Radius
	for _, water := range g.Waters {
		if (!shore || water.Mode != "sea") && water.blocks(x, z, r) {
			return false
		}
	}
	for _, b := range g.Boxes {
		dx, dz := x-b.X, z-b.Z
		if math.Abs(dx) > b.HX+b.HZ+r || math.Abs(dz) > b.HX+b.HZ+r {
			continue
		}
		a := b.Rot * math.Pi / 180
		lx, lz := dx*math.Cos(a)-dz*math.Sin(a), dx*math.Sin(a)+dz*math.Cos(a)
		ox, oz := math.Max(0, math.Abs(lx)-b.HX), math.Max(0, math.Abs(lz)-b.HZ)
		if ox*ox+oz*oz < r*r {
			return false
		}
	}
	return true
}

func withinRegionBounds(b [4]float64, x, z float64) bool {
	return x >= b[0] && x < b[1] && z >= b[2] && z <= b[3]
}

// Region is descriptive only; movement never changes coordinates on crossing.
func (s *Service) inlandRegion(x, z float64) string {
	for _, region := range s.regions.Districts {
		if withinRegionBounds(region.Bounds, x, z) {
			return region.ID
		}
		for _, bounds := range region.Extensions {
			if withinRegionBounds(bounds, x, z) {
				return region.ID
			}
		}
	}
	for _, region := range s.regions.Districts {
		if len(region.CoastalLand) > 2 && withinRegionBounds(region.CoastalBounds, x, z) {
			if inside, _ := polygonPosition(x, z, region.CoastalLand); inside {
				return region.ID
			}
		}
	}
	if x < s.regions.PradoBoundaryX {
		return "prado"
	}
	if x < s.regions.BoundaryX {
		return "bosque"
	}
	if x >= s.regions.RustBoundaryX {
		return "ferrugem"
	}
	return "bravamar"
}
func (s *Service) regionSurface(id string) (Geometry, [2]float64) {
	if geometry, ok := s.districts[id]; ok {
		for _, region := range s.regions.Districts {
			if region.ID == id {
				return geometry, region.Origin
			}
		}
	}
	switch id {
	case "prado":
		return s.prado, s.regions.PradoOffset
	case "bosque":
		return s.forest, s.regions.ForestOffset
	case "ferrugem":
		return s.rust, s.regions.RustOffset
	}
	return s.geom, [2]float64{}
}

func (s *Service) coastalRegion(x, z float64) string {
	id := publicShore.area(x, z)
	if id == "" {
		return ""
	}
	geometry, origin := s.regionSurface(id)
	if geometry.clearSurface(x-origin[0], z-origin[1], true) {
		return id
	}
	return ""
}

func (s *Service) Region(x, z float64) string {
	id := s.inlandRegion(x, z)
	if publicShore.area(x, z) == "" {
		return id
	}
	geometry, origin := s.regionSurface(id)
	if geometry.Walkable(x-origin[0], z-origin[1]) {
		return id
	}
	if shore := s.coastalRegion(x, z); shore != "" {
		return shore
	}
	return id
}

func (s *Service) Walkable(x, z float64) bool {
	g, origin := s.regionSurface(s.inlandRegion(x, z))
	return g.Walkable(x-origin[0], z-origin[1]) || s.coastalRegion(x, z) != ""
}

// A saved position at a formerly square pond or river bank can be moved a
// short distance inland during restore after its water outline is revised.
func (s *Service) onFreshwater(p Position) bool {
	g, origin := s.regionSurface(p.Map)
	for _, water := range g.Waters {
		if water.Mode != "sea" && water.blocks(p.X-origin[0], p.Z-origin[1], g.Radius) {
			return true
		}
	}
	return false
}

// Defeat recovery is not regional travel.
func (s *Service) Respawn(id string) Position {
	return s.respawn(id, nil)
}
func (s *Service) respawn(id string, tutorial *auth.TutorialProgress) Position {
	s.mu.Lock()
	defer s.mu.Unlock()
	if current := s.states[id]; current.Boat != "" {
		s.landSailor(id)
	}
	v := s.initial(id)
	if tutorial == nil {
		tutorial = &auth.TutorialProgress{}
	}
	destination := ""
	switch s.states[id].Map {
	case "farol_vigilia", "ancoradouro_nevoa", "costa_cortante", "escarpa_vento", "coroa_ilha", "ruinas_vigia", "jardim_coral", "falesias_trovao", "vale_abismo", "ponta_tempestade":
		if tutorial.IslandDiscovered {
			destination = "farol_vigilia"
		} else if tutorial.PortoDiscovered {
			destination = "porto_junco"
		}
	case "forjaponte", "baixio", "encosta", "muralha":
		if tutorial.ForgeRoute >= 4 {
			destination = "forjaponte"
		}
	case "varzea", "charco", "porto_junco", "costa_mares":
		if tutorial.PortoDiscovered {
			destination = "porto_junco"
		}
	case "mata_sal", "vigilia_alta", "passagem_cedros":
		if tutorial.VigiliaDiscovered {
			destination = "vigilia_alta"
		}
	}
	for _, region := range s.regions.Districts {
		if region.ID == destination {
			g := s.districts[region.ID]
			v.X, v.Z = region.Origin[0]+g.Spawn[0], region.Origin[1]+g.Spawn[1]
			s.classify(&v.Position)
			break
		}
	}
	s.states[id] = v
	return v.Position
}

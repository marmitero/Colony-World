package auth

import (
	_ "embed"
	"encoding/json"
	"errors"
	"math"
)

const BuildLimit = 64

var ErrBuilding = errors.New("construction unavailable")

type BuildingRecipe struct {
	Connection string      `json:"connection,omitempty"`
	ID         string      `json:"id"`
	Name       string      `json:"name"`
	Tier       int         `json:"tier"`
	Level      int         `json:"level"`
	Width      int         `json:"width"`
	Depth      int         `json:"depth"`
	Asset      string      `json:"asset"`
	XP         int         `json:"xp"`
	Inputs     []ItemStack `json:"inputs"`
}
type Building struct {
	Creative bool   `json:"creative,omitempty"`
	ID       int    `json:"id"`
	Recipe   string `json:"recipe"`
	X        int    `json:"x"`
	Z        int    `json:"z"`
	Rotation int    `json:"rotation"`
}

//go:embed buildings.json
var buildingData []byte
var buildingRecipes = func() map[string]BuildingRecipe {
	var list []BuildingRecipe
	if json.Unmarshal(buildingData, &list) != nil {
		panic("building recipes")
	}
	out := map[string]BuildingRecipe{}
	for _, r := range list {
		if r.ID == "" || r.Width < 1 || r.Depth < 1 || r.Level < 1 || r.XP < 1 || len(r.Inputs) == 0 {
			panic("building recipe")
		}
		for _, i := range r.Inputs {
			if _, ok := ItemByID(i.ItemID); !ok || i.Quantity < 1 {
				panic("building material")
			}
		}
		out[r.ID] = r
	}
	return out
}()

func BuildingRecipeByID(id string) (BuildingRecipe, bool) { r, ok := buildingRecipes[id]; return r, ok }
func (b Building) HalfExtents() (float64, float64) {
	r := buildingRecipes[b.Recipe]
	if b.Rotation%180 == 90 {
		return float64(r.Depth) / 2, float64(r.Width) / 2
	}
	return float64(r.Width) / 2, float64(r.Depth) / 2
}
func (b Building) Contains(x, z, margin float64) bool {
	if buildingRecipes[b.Recipe].Connection == "floor" {
		return false
	}
	hx, hz := b.HalfExtents()
	return math.Abs(x-float64(b.X)) < hx+margin && math.Abs(z-float64(b.Z)) < hz+margin
}
func overlaps(a, b Building) bool {
	ar, br := buildingRecipes[a.Recipe], buildingRecipes[b.Recipe]
	if (ar.Connection == "floor") != (br.Connection == "floor") {
		return false
	}
	margin := .2
	if ar.Connection != "" && ar.Connection == br.Connection {
		margin = 0
	}
	ax, az := a.HalfExtents()
	bx, bz := b.HalfExtents()
	return math.Abs(float64(a.X-b.X)) < ax+bx+margin && math.Abs(float64(a.Z-b.Z)) < az+bz+margin
}
func validPlacement(b Building, others []Building) bool {
	if _, ok := buildingRecipes[b.Recipe]; !ok || b.Rotation < 0 || b.Rotation >= 360 || b.Rotation%90 != 0 || b.X < -16 || b.X > 16 || b.Z < -16 || b.Z > 16 {
		return false
	}
	hx, hz := b.HalfExtents()
	if math.Abs(float64(b.X))+hx > 15 || math.Abs(float64(b.Z))+hz > 15 {
		return false
	}
	// Reserve the entrance corridor: x +/-2, z 8..16.
	if buildingRecipes[b.Recipe].Connection != "floor" && math.Abs(float64(b.X)) < hx+2.5 && float64(b.Z)+hz > 8 {
		return false
	}
	for _, o := range others {
		if overlaps(b, o) {
			return false
		}
	}
	return true
}
func validBuildings(r *Residence) bool {
	if len(r.Buildings) > BuildLimit || r.NextBuildingID < 0 {
		return false
	}
	seen := map[int]bool{}
	for i, b := range r.Buildings {
		if b.ID <= 0 || b.ID > r.NextBuildingID || seen[b.ID] || !validPlacement(b, r.Buildings[:i]) {
			return false
		}
		seen[b.ID] = true
	}
	return true
}
func (s *Service) ResidenceBuildings(guest, owner string) []Building {
	s.mu.Lock()
	defer s.mu.Unlock()
	c, _, _ := s.residenceCharacter(owner)
	if c == nil || c.Residence == nil || (guest != owner && !hasID(c.Residence.Guests, guest)) {
		return []Building{}
	}
	return append([]Building{}, c.Residence.Buildings...)
}
func (s *Service) Build(token, id string, b Building, creative ...bool) (Character, error) {
	free := len(creative) > 0 && creative[0]
	b.Creative = free
	return s.mutateProgress(token, id, func(c *Character, _ *Progression) error {
		if c.Residence == nil || len(c.Residence.Buildings) >= BuildLimit || !validPlacement(b, c.Residence.Buildings) {
			return ErrBuilding
		}
		recipe := buildingRecipes[b.Recipe]
		p := c.Career("builder")
		if !free && p.Level < recipe.Level {
			return ErrBuilding
		}
		if !free {
			for _, i := range recipe.Inputs {
				if !c.remove(i.ItemID, i.Quantity) {
					return ErrBuilding
				}
			}
		}
		r := *c.Residence
		r.NextBuildingID++
		b.ID = r.NextBuildingID
		r.Buildings = append(append([]Building{}, r.Buildings...), b)
		c.Residence = &r
		if !free && p.Level < 50 {
			p.XP += recipe.XP
			for p.Level < 50 && p.XP >= XPRequired(p.Level) {
				p.XP -= XPRequired(p.Level)
				p.Level++
			}
			if p.Level == 50 {
				p.XP = 0
			}
			c.Careers["builder"] = p
		}
		return nil
	})
}
func (s *Service) Dismantle(token, id string, building int) (Character, error) {
	return s.mutateProgress(token, id, func(c *Character, _ *Progression) error {
		if c.Residence == nil {
			return ErrBuilding
		}
		r := *c.Residence
		for _, f := range r.Farm {
			if f.BuildingID == building {
				return ErrBuilding
			}
		}
		r.Buildings = append([]Building{}, r.Buildings...)
		for i, b := range r.Buildings {
			if b.ID != building {
				continue
			}
			recipe := buildingRecipes[b.Recipe]
			// Return half of each ingredient rounded down, no XP; reject if bag cannot fit.
			for _, in := range recipe.Inputs {
				n := in.Quantity / 2
				if b.Creative {
					n = 0
				}
				if n > 0 && c.add(in.ItemID, n) != n {
					return ErrBuilding
				}
			}
			r.Buildings = append(r.Buildings[:i], r.Buildings[i+1:]...)
			c.Residence = &r
			return nil
		}
		return ErrBuilding
	})
}

// Relocate an existing structure without changing its identity, recipe, origin,
// materials or profession XP. Only the requested transform is accepted.
func (s *Service) EditBuilding(token, id string, change Building) (Character, error) {
	return s.mutateProgress(token, id, func(c *Character, _ *Progression) error {
		if c.Residence == nil {
			return ErrBuilding
		}
		r := *c.Residence
		r.Buildings = append([]Building{}, r.Buildings...)
		for i, old := range r.Buildings {
			if old.ID != change.ID {
				continue
			}
			next := old
			next.X, next.Z, next.Rotation = change.X, change.Z, change.Rotation
			others := append([]Building{}, r.Buildings[:i]...)
			others = append(others, r.Buildings[i+1:]...)
			if !validPlacement(next, others) {
				return ErrBuilding
			}
			r.Buildings[i] = next
			c.Residence = &r
			return nil
		}
		return ErrBuilding
	})
}

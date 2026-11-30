package auth

import (
	"errors"
	"time"
)

var ErrFarm = errors.New("farm unavailable")

type FarmSlot struct {
	BuildingID int       `json:"building_id"`
	Kind       string    `json:"kind"`
	Product    string    `json:"product"`
	Status     string    `json:"status"`
	StartedAt  time.Time `json:"started_at,omitempty"`
	ReadyAt    time.Time `json:"ready_at,omitempty"`
	Fertilized bool      `json:"fertilized,omitempty"`
	Creative   bool      `json:"creative,omitempty"`
}
type FarmView struct {
	FarmSlot
	RemainingMS int64 `json:"remaining_ms"`
	Stage       int   `json:"stage"`
}
type CropRecipe struct {
	Seed                string
	Output              string
	Level, Quantity, XP int
	Seconds             int
}

var crops = map[string]CropRecipe{
	"wheat":   {"wheat_seed", "wheat", 1, 4, 25, 60},
	"pumpkin": {"pumpkin_seed", "pumpkin", 10, 3, 60, 120},
}

func farmKind(b Building) string {
	switch b.Recipe {
	case "crop_bed":
		return "crop"
	case "pig_pen", "animal_shelter":
		return "animal"
	}
	return ""
}
func validFarm(r *Residence) bool {
	seen := map[int]bool{}
	for _, f := range r.Farm {
		if seen[f.BuildingID] {
			return false
		}
		seen[f.BuildingID] = true
		kind := ""
		for _, b := range r.Buildings {
			if b.ID == f.BuildingID {
				kind = farmKind(b)
				break
			}
		}
		if kind == "" || kind != f.Kind {
			return false
		}
		if f.Kind == "crop" {
			if _, ok := crops[f.Product]; !ok || !oneOf(f.Status, "planted", "growing") {
				return false
			}
		} else if f.Product != "pig" || !oneOf(f.Status, "hungry", "fed") {
			return false
		}
		if (f.Status == "growing" || f.Status == "fed") && (f.StartedAt.IsZero() || f.ReadyAt.Before(f.StartedAt)) {
			return false
		}
	}
	return true
}
func (s *Service) ResidenceFarm(guest, owner string) []FarmView {
	s.mu.Lock()
	defer s.mu.Unlock()
	v := []FarmView{}
	c, _, _ := s.residenceCharacter(owner)
	if c == nil || c.Residence == nil || (guest != owner && !hasID(c.Residence.Guests, guest)) {
		return v
	}
	now := s.now()
	for _, f := range c.Residence.Farm {
		remaining := max(0, f.ReadyAt.Sub(now).Milliseconds())
		stage := 0
		if f.Status == "growing" || f.Status == "fed" {
			stage = 1
			if remaining == 0 {
				stage = 3
			} else if now.Sub(f.StartedAt)*2 > f.ReadyAt.Sub(f.StartedAt) {
				stage = 2
			}
		}
		v = append(v, FarmView{f, remaining, stage})
	}
	return v
}
func awardFarmer(c *Character, xp int) {
	p := c.Career("farmer")
	if p.Level >= 50 {
		return
	}
	p.XP += xp
	for p.Level < 50 && p.XP >= XPRequired(p.Level) {
		p.XP -= XPRequired(p.Level)
		p.Level++
	}
	if p.Level == 50 {
		p.XP = 0
	}
	c.Careers["farmer"] = p
}
func (s *Service) FarmAction(token, id, op, product string, building int, creative bool) (Character, error) {
	return s.mutateProgress(token, id, func(c *Character, _ *Progression) error {
		if c.Residence == nil {
			return ErrFarm
		}
		r := *c.Residence
		r.Farm = append([]FarmSlot{}, r.Farm...)
		var b Building
		for _, v := range r.Buildings {
			if v.ID == building {
				b = v
				break
			}
		}
		kind := farmKind(b)
		if kind == "" {
			return ErrFarm
		}
		index := -1
		var slot FarmSlot
		for i, v := range r.Farm {
			if v.BuildingID == building {
				index = i
				slot = v
				break
			}
		}
		now := s.now()
		free := creative
		if !free && (b.Creative || slot.Creative) && op != "clear" {
			return ErrFarm
		}
		// A creative structure/operation can demonstrate cycles but never produce real resources.
		originalFree := b.Creative || slot.Creative || free
		consume := func(item string, n int) bool { return free || c.remove(item, n) }
		start := func(seconds int) {
			if free {
				seconds = 5
			}
			slot.StartedAt = now
			slot.ReadyAt = now.Add(time.Duration(seconds) * time.Second)
		}
		switch op {
		case "plant":
			recipe, ok := crops[product]
			if kind != "crop" || index != -1 || !ok || (!free && c.Career("farmer").Level < recipe.Level) || !consume(recipe.Seed, 1) {
				return ErrFarm
			}
			slot = FarmSlot{BuildingID: building, Kind: kind, Product: product, Status: "planted", Creative: originalFree}
		case "water":
			if index < 0 || kind != "crop" || slot.Status != "planted" || !consume("water", 1) {
				return ErrFarm
			}
			slot.Status = "growing"
			slot.Creative = originalFree
			start(crops[slot.Product].Seconds)
		case "fertilize":
			if index < 0 || kind != "crop" || slot.Status != "growing" || slot.Fertilized || !now.Before(slot.ReadyAt) || !consume("manure", 1) {
				return ErrFarm
			}
			slot.Creative = originalFree
			slot.Fertilized = true
			slot.ReadyAt = now.Add(slot.ReadyAt.Sub(now) * 3 / 4)
		case "harvest":
			if index < 0 || kind != "crop" || slot.Status != "growing" || now.Before(slot.ReadyAt) {
				return ErrFarm
			}
			if !originalFree {
				recipe := crops[slot.Product]
				if c.add(recipe.Output, recipe.Quantity) != recipe.Quantity || c.add(recipe.Seed, 1) != 1 {
					return ErrFarm
				}
				awardFarmer(c, recipe.XP)
			}
			r.Farm = append(r.Farm[:index], r.Farm[index+1:]...)
			c.Residence = &r
			return nil
		case "adopt":
			if index != -1 || kind != "animal" || product != "pig" || !consume("piglet", 1) {
				return ErrFarm
			}
			slot = FarmSlot{BuildingID: building, Kind: kind, Product: "pig", Status: "hungry", Creative: originalFree}
		case "feed":
			if index < 0 || kind != "animal" || slot.Status != "hungry" || !consume("wheat", 2) {
				return ErrFarm
			}
			slot.Status = "fed"
			slot.Creative = originalFree
			start(90)
		case "collect":
			if index < 0 || kind != "animal" || slot.Status != "fed" || now.Before(slot.ReadyAt) {
				return ErrFarm
			}
			if !originalFree {
				if c.add("manure", 1) != 1 || c.add("truffle", 1) != 1 {
					return ErrFarm
				}
				awardFarmer(c, 35)
			}
			slot.Status = "hungry"
			slot.StartedAt = time.Time{}
			slot.ReadyAt = time.Time{}
		case "clear":
			if index < 0 {
				return ErrFarm
			}
			r.Farm = append(r.Farm[:index], r.Farm[index+1:]...)
			c.Residence = &r
			return nil
		default:
			return ErrFarm
		}
		if index < 0 {
			r.Farm = append(r.Farm, slot)
		} else {
			r.Farm[index] = slot
		}
		c.Residence = &r
		return nil
	})
}

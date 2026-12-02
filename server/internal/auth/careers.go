package auth

import (
	_ "embed"
	"encoding/json"
	"errors"
	"math"
	"time"
)

var ErrRecipe = errors.New("recipe unavailable")

const Preparer = "preparer"
const Collector = "collector"

var civilCareers = []string{Preparer, "builder", "merchant", "farmer"}

func (c Character) Career(id string) Profession {
	if id == "hunter" {
		return Profession{Level: c.Level, XP: c.Progress().XP}
	}
	if id == "collector" {
		return c.Collector()
	}
	if v, ok := c.Careers[id]; ok {
		return v
	}
	return Profession{Level: 1}
}
func validCareers(c *Character) bool {
	for key, v := range c.Careers {
		allowed := false
		for _, id := range civilCareers {
			if key == id {
				allowed = true
			}
		}
		if !allowed || v.Level < 1 || v.Level > 50 || v.XP < 0 || (v.Level == 50 && v.XP != 0) || (v.Level < 50 && v.XP >= XPRequired(v.Level)) {
			return false
		}
	}
	return true
}
func (c Character) CareerSnapshot() map[string]Profession {
	out := map[string]Profession{"hunter": c.Career("hunter"), "collector": c.Collector()}
	for _, id := range civilCareers {
		out[id] = c.Career(id)
	}
	return out
}

type Recipe struct {
	ID         string      `json:"id"`
	Name       string      `json:"name"`
	Profession string      `json:"profession"`
	Level      int         `json:"level"`
	Tier       int         `json:"tier"`
	NPC        string      `json:"npc"`
	Station    string      `json:"station"`
	DurationMS int         `json:"duration_ms"`
	Inputs     []ItemStack `json:"inputs"`
	Output     ItemStack   `json:"output"`
	XP         int         `json:"xp"`
	CooldownMS int         `json:"cooldown_ms"`
}

//go:embed recipes.json
var recipeData []byte
var recipes = func() map[string]Recipe {
	var list []Recipe
	if err := json.Unmarshal(recipeData, &list); err != nil {
		panic(err)
	}
	out := map[string]Recipe{}
	for _, r := range list {
		if r.ID == "" || (r.Profession != Preparer && r.Profession != Collector) || r.Level < 1 || r.XP < 1 || r.CooldownMS < 0 || r.DurationMS < 0 || r.Output.Quantity < 1 {
			panic("invalid recipe")
		}
		st, ok := StationByID(r.Station)
		if !ok || st.NPC != r.NPC || st.Profession != r.Profession || st.Tier < r.Tier || len(r.Inputs) == 0 || (r.Profession == Collector && r.DurationMS <= 0) {
			panic("invalid station recipe")
		}
		if _, ok := ItemByID(r.Output.ItemID); !ok {
			panic("unknown recipe output")
		}
		for _, i := range r.Inputs {
			if _, ok := ItemByID(i.ItemID); !ok || i.Quantity < 1 {
				panic("invalid ingredient")
			}
		}
		if _, ok := out[r.ID]; ok {
			panic("duplicate recipe")
		}
		out[r.ID] = r
	}
	return out
}()

func RecipeByID(id string) (Recipe, bool) { r, ok := recipes[id]; return r, ok }

// Preview uses a copy, so missing ingredients or capacity never consume a partial batch.
func (c Character) CanCraft(r Recipe, now time.Time) bool {
	if c.Career(r.Profession).Level < r.Level || c.CraftCooldown(now) > 0 {
		return false
	}
	c.Inventory = append([]ItemStack{}, c.Inventory...)
	return c.consumeRecipe(r)
}
func (c *Character) consumeRecipe(r Recipe) bool {
	for _, i := range r.Inputs {
		if !c.remove(i.ItemID, i.Quantity) {
			return false
		}
	}
	return c.add(r.Output.ItemID, r.Output.Quantity) == r.Output.Quantity
}
func (r Recipe) EffectiveXP(p Profession) int {
	if p.Level >= 50 {
		return 0
	}
	if r.Profession == Collector {
		return int(math.Round(float64(r.XP) * math.Max(.1, 1-.22*float64(max(0, 1+p.Level/10-r.Tier)))))
	}
	return r.XP
}
func (s *Service) Craft(token, id, recipe string) (Character, error) {
	r, ok := RecipeByID(recipe)
	if !ok {
		return Character{}, ErrRecipe
	}
	return s.mutateProgress(token, id, func(c *Character, _ *Progression) error {
		p := c.Career(r.Profession)
		if p.Level < r.Level || c.CraftCooldown(s.now()) > 0 || !c.consumeRecipe(r) {
			return ErrRecipe
		}
		p.XP += c.economyRecipeXP(r.ID, r.EffectiveXP(p))
		if r.ID == "travel_bread" {
			c.advanceEconomy(economyBakeBread)
		}
		for p.Level < 50 && p.XP >= XPRequired(p.Level) {
			p.XP -= XPRequired(p.Level)
			p.Level++
		}
		if p.Level == 50 {
			p.XP = 0
		}
		if r.Profession == Collector {
			c.Gatherer = &p
		} else {
			c.Careers[r.Profession] = p
		}
		ready := s.now().Add(time.Duration(r.CooldownMS) * time.Millisecond)
		c.CraftReadyAt = &ready
		return nil
	})
}
func (c Character) CraftCooldown(now time.Time) int64 {
	if c.CraftReadyAt == nil {
		return 0
	}
	return max(0, c.CraftReadyAt.Sub(now).Milliseconds())
}

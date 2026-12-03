package auth

import "time"

type Buff struct {
	Item      string    `json:"item"`
	ExpiresAt time.Time `json:"expires_at"`
}
type BuffView struct {
	Item        string `json:"item"`
	Group       string `json:"group"`
	RemainingMS int64  `json:"remaining_ms"`
}
type BuffRecipe struct {
	Group          string
	Duration       time.Duration
	Attack, Energy float64
}

var buffRecipes = map[string]BuffRecipe{
	"fish_broth":     {"meal", 120 * time.Second, 1.07, 1},
	"travel_bread":   {"meal", 120 * time.Second, 1.07, 1},
	"honey_infusion": {"drink", 210 * time.Second, 1, 1.35},
	"wheat_stew":     {"meal", 180 * time.Second, 1.10, 1},
	"pumpkin_stew":   {"meal", 240 * time.Second, 1.18, 1},
	"herbal_tea":     {"drink", 180 * time.Second, 1, 1.25},
	"honey_tonic":    {"drink", 240 * time.Second, 1, 1.50},
}

func validBuffs(c *Character) bool {
	if len(c.Buffs) > 2 {
		return false
	}
	for group, b := range c.Buffs {
		r, ok := buffRecipes[b.Item]
		if !ok || r.Group != group || b.ExpiresAt.IsZero() {
			return false
		}
	}
	return true
}
func (c Character) BuffSnapshot(now time.Time) []BuffView {
	out := []BuffView{}
	for _, group := range []string{"meal", "drink"} {
		b, ok := c.Buffs[group]
		if ok && now.Before(b.ExpiresAt) {
			out = append(out, BuffView{b.Item, group, max(0, b.ExpiresAt.Sub(now).Milliseconds())})
		}
	}
	return out
}
func (c Character) AttackFactor(now time.Time) float64 {
	b := c.Buffs["meal"]
	if now.Before(b.ExpiresAt) {
		return buffRecipes[b.Item].Attack
	}
	return 1
}
func (c Character) EnergyFactor(now time.Time) float64 {
	b := c.Buffs["drink"]
	if now.Before(b.ExpiresAt) {
		return buffRecipes[b.Item].Energy
	}
	return 1
}
func (s *Service) ConsumeBuff(token, id, item string) (Character, error) {
	r, ok := buffRecipes[item]
	if !ok {
		return Character{}, ErrInventory
	}
	return s.mutateProgress(token, id, func(c *Character, _ *Progression) error {
		if !c.remove(item, 1) {
			return ErrInventory
		}
		next := map[string]Buff{}
		for k, v := range c.Buffs {
			if s.now().Before(v.ExpiresAt) {
				next[k] = v
			}
		}
		next[r.Group] = Buff{item, s.now().Add(r.Duration)}
		c.Buffs = next
		if item == "travel_bread" {
			c.advanceEconomy(economyEatBread)
		}
		return nil
	})
}
func PotionHealing(item string) (fraction, flat float64, ok bool) {
	switch item {
	case "", "potion_health":
		return .2, 20, true
	case "potion_health_t2":
		return .35, 35, true
	}
	return 0, 0, false
}

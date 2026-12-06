package auth

import (
	_ "embed"
	"encoding/json"
	"errors"
	"math"
	"math/rand/v2"
	"time"
)

//go:embed items.json
var itemData []byte

type Item struct {
	ID           string         `json:"id"`
	Name         string         `json:"name"`
	Kind         string         `json:"kind"`
	Rarity       string         `json:"rarity"`
	Tier         int            `json:"tier"`
	Weight       int            `json:"weight_g"`
	Stack        int            `json:"stack"`
	Description  string         `json:"description"`
	Slot         string         `json:"slot"`
	Power        float64        `json:"power"`
	Armor        float64        `json:"armor"`
	Resistance   float64        `json:"resistance"`
	Requirements map[string]int `json:"requirements"`
	Price        int            `json:"price"`
	Vendor       string         `json:"vendor"`
	Bound        bool           `json:"bound"`
	Icon         string         `json:"icon"`
	Durability   int            `json:"durability"`
}

var catalog = func() map[string]Item {
	var list []Item
	if err := json.Unmarshal(itemData, &list); err != nil {
		panic(err)
	}
	m := map[string]Item{}
	for _, i := range list {
		m[i.ID] = i
	}
	return m
}()

func ItemByID(id string) (Item, bool) { i, ok := catalog[id]; return i, ok }

var ErrInventory = errors.New("inventory action unavailable")

const BagSlots = 40
const BagGrams = 80000

type Equipment struct {
	Weapon  string `json:"weapon"`
	Chest   string `json:"chest"`
	Pickaxe string `json:"pickaxe"`
	Axe     string `json:"axe"`
}

func (c Character) Equipped() Equipment {
	if c.Equipment != nil {
		return *c.Equipment
	}
	e := Equipment{}
	if c.Quantity("weapon_wood_sword") > 0 {
		e.Weapon = "weapon_wood_sword"
	}
	if c.Quantity("tool_wood_pickaxe") > 0 {
		e.Pickaxe = "tool_wood_pickaxe"
	}
	if c.Quantity("tool_wood_axe") > 0 {
		e.Axe = "tool_wood_axe"
	}
	return e
}
func (c Character) Quantity(id string) int {
	n := 0
	for _, s := range c.Inventory {
		if s.ItemID == id {
			n += s.Quantity
		}
	}
	return n
}
func (c Character) Weight() int {
	n := 0
	for _, s := range c.Inventory {
		i, ok := ItemByID(s.ItemID)
		if ok {
			n += s.Quantity * i.Weight
		}
	}
	return n
}
func (c Character) MoveFactor() float64 {
	if c.Weight() >= BagGrams*8/10 {
		return .85
	}
	return 1
}
func (c Character) Meets(i Item) bool {
	a := c.Progress().Attributes
	vals := map[string]int{"strength": a.Strength, "agility": a.Agility, "intelligence": a.Intelligence, "vitality": a.Vitality, "spirit": a.Spirit}
	for k, v := range i.Requirements {
		if vals[k] < v {
			return false
		}
	}
	return true
}
func (c Character) Weapon() (Item, bool) {
	id := c.Equipped().Weapon
	i, ok := ItemByID(id)
	return i, ok && i.Slot == "weapon" && c.Quantity(id) > 0 && c.Meets(i)
}
func (c Character) ArmorItem() Item { i, _ := ItemByID(c.Equipped().Chest); return i }
func (c Character) MaxEnergy() int {
	if c.Equipped().Chest == "armor_metal" {
		return 101
	}
	return 100
}
func (c Character) PotionCooldown(now time.Time) int64 {
	if c.PotionReadyAt == nil {
		return 0
	}
	return max(0, c.PotionReadyAt.Sub(now).Milliseconds())
}

// All mutations copy the inventory before editing; failed writes never change the stored roster.
func (c *Character) add(id string, n int) int {
	i, ok := ItemByID(id)
	if !ok || n <= 0 {
		return 0
	}
	if i.Weight > 0 {
		n = min(n, max(0, (BagGrams-c.Weight())/i.Weight))
	}
	left := n
	for j := range c.Inventory {
		v := &c.Inventory[j]
		if v.ItemID == id && v.Quantity < i.Stack {
			add := min(left, i.Stack-v.Quantity)
			v.Quantity += add
			left -= add
			if left == 0 {
				return n
			}
		}
	}
	for left > 0 && len(c.Inventory) < BagSlots {
		add := min(left, i.Stack)
		c.Inventory = append(c.Inventory, ItemStack{id, add})
		left -= add
	}
	return n - left
}
func (c *Character) remove(id string, n int) bool {
	if n <= 0 || c.Quantity(id) < n {
		return false
	}
	for j := 0; j < len(c.Inventory) && n > 0; {
		v := &c.Inventory[j]
		if v.ItemID != id {
			j++
			continue
		}
		take := min(n, v.Quantity)
		v.Quantity -= take
		n -= take
		if v.Quantity == 0 {
			c.Inventory = append(c.Inventory[:j], c.Inventory[j+1:]...)
		} else {
			j++
		}
	}
	return true
}
func (s *Service) Equip(token, id, item, slot string) (Character, error) {
	return s.mutateProgress(token, id, func(c *Character, _ *Progression) error {
		e := c.Equipped()
		var p *string
		switch slot {
		case "weapon":
			p = &e.Weapon
		case "chest":
			p = &e.Chest
		case "pickaxe":
			p = &e.Pickaxe
		case "axe":
			p = &e.Axe
		default:
			return ErrInventory
		}
		if item != "" {
			i, ok := ItemByID(item)
			if !ok || i.Slot != slot || c.Quantity(item) <= 0 || !c.Meets(i) {
				return ErrInventory
			}
		}
		*p = item
		c.Equipment = &e
		return nil
	})
}
func (s *Service) Buy(token, id, npc, item string) (Character, error) {
	return s.mutateProgress(token, id, func(c *Character, _ *Progression) error {
		i, ok := ItemByID(item)
		if npc == "porto_boticaria" && i.Vendor == "nilo" {
			npc = "nilo"
		}
		if !ok || i.Vendor != npc || i.Price <= 0 || c.Gold < i.Price {
			return ErrInventory
		}
		if c.add(item, 1) != 1 {
			return ErrInventory
		}
		c.Gold -= i.Price
		return nil
	})
}
func (s *Service) ConsumeHealth(token, id string, checkpoint ...[]byte) (Character, error) {
	return s.ConsumeHealthItem(token, id, "potion_health", checkpoint...)
}
func (s *Service) ConsumeHealthItem(token, id, item string, checkpoint ...[]byte) (Character, error) {
	if item == "" {
		item = "potion_health"
	}
	if _, _, ok := PotionHealing(item); !ok {
		return Character{}, ErrInventory
	}
	return s.mutateProgress(token, id, func(c *Character, _ *Progression) error {
		now := s.now()
		if c.PotionReadyAt != nil && now.Before(*c.PotionReadyAt) {
			return ErrInventory
		}
		if !c.remove(item, 1) {
			return ErrInventory
		}
		ready := now.Add(45 * time.Second)
		c.PotionReadyAt = &ready
		return nil
	}, checkpoint...)
}

type KillResult struct {
	Character Character
	Loot      []ItemStack
	Gold      int
	Lost      int
}

// Material and gold reward is generated once, in the same roster write as XP.
func (s *Service) AwardKillLoot(token, id string, level int, species string, checkpoint ...[]byte) (KillResult, error) {
	result := KillResult{Loot: []ItemStack{}}
	c, e := s.mutateProgress(token, id, func(c *Character, p *Progression) error {
		beforeLevel := c.Level
		awardXP(c, p, level)
		var main, extra string
		switch species {
		case "slime":
			main = "slime_essence"
			extra = "resin"
		case "deer", "ridge_cat", "abyss_hound":
			main = "hide"
			extra = "bone"
		case "pig", "cliff_gull", "ridge_harpy", "storm_tern":
			main = "meat"
			extra = "bone"
		case "bee":
			main = "honey"
			extra = "wax"
		case "rust_raider", "watch_sentinel":
			main = "rust_scrap"
			extra = "bone"
		case "tide_elemental":
			main = "rock_salt"
			extra = "essence"
		case "watch_wraith":
			main = "essence"
			extra = "bone"
		case "cave_bat":
			main = "bat_wing"
			extra = "bone"
		case "rock_crab", "tide_crab":
			main = "rock_shell"
			extra = "rust_stone"
		case "storm_warden":
			main = "storm_signature"
			extra = "charged_quartz"
		case "storm_golem", "abyss_sentinel":
			main = "stone_core"
			extra = "raw_quartz"
		case "stone_cyclops", "crown_guardian":
			main = "stone_core"
			extra = "iron_ore"
		default:
			return ErrInventory
		}
		add := func(item string, n int) {
			got := c.add(item, n)
			if got > 0 {
				result.Loot = append(result.Loot, ItemStack{item, got})
			}
			result.Lost += n - got
		}
		n := 1
		if species != "storm_warden" && rand.Float64() < .35 {
			n++
		}
		add(main, n)
		if rand.Float64() < .15 {
			add("essence", 1)
		}
		if rand.Float64() < .05 {
			add(extra, 1)
		}
		if rand.Float64() < .7 {
			g := max(1, int(math.Round(1+.1*float64(level))))
			if beforeLevel-level >= 15 {
				g = int(math.Floor(float64(g) * .2))
			}
			c.Gold += g
			result.Gold = g
		}
		return nil
	}, checkpoint...)
	result.Character = c
	return result, e
}
func validInventory(c *Character) bool {
	if c.Gold < 0 || len(c.Inventory) > BagSlots || c.Weight() > BagGrams {
		return false
	}
	for _, s := range c.Inventory {
		i, ok := ItemByID(s.ItemID)
		if !ok || s.Quantity <= 0 || s.Quantity > i.Stack {
			return false
		}
	}
	e := c.Equipped()
	for slot, id := range map[string]string{"weapon": e.Weapon, "chest": e.Chest, "pickaxe": e.Pickaxe, "axe": e.Axe} {
		if id == "" {
			continue
		}
		i, ok := ItemByID(id)
		if !ok || i.Slot != slot || c.Quantity(id) < 1 || !c.Meets(i) {
			return false
		}
	}
	return true
}

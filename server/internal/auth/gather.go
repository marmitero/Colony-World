package auth

import "math/rand/v2"

type Profession struct {
	Level int `json:"level"`
	XP    int `json:"xp"`
}

func (c Character) Collector() Profession {
	if c.Gatherer == nil {
		return Profession{Level: 1}
	}
	return *c.Gatherer
}
func (c Character) CanAdd(id string) bool {
	i, ok := ItemByID(id)
	if !ok || c.Weight()+i.Weight > BagGrams {
		return false
	}
	if len(c.Inventory) < BagSlots {
		return true
	}
	for _, st := range c.Inventory {
		if st.ItemID == id && st.Quantity < i.Stack {
			return true
		}
	}
	return false
}
func (c Character) HasGatherTool(slot string) bool {
	if slot == "hand" {
		return true
	}
	e := c.Equipped()
	id := ""
	if slot == "axe" {
		id = e.Axe
	} else if slot == "pickaxe" {
		id = e.Pickaxe
	} else {
		return false
	}
	i, ok := ItemByID(id)
	return ok && i.Slot == slot && i.Tier >= 1 && c.Quantity(id) > 0 && c.Meets(i)
}

type GatherResult struct {
	Character    Character
	Quantity, XP int
}

func (s *Service) AwardGather(token, id, item, tool string, continuous bool) (GatherResult, error) {
	result := GatherResult{}
	c, e := s.mutateProgress(token, id, func(c *Character, _ *Progression) error {
		// Caller picks item/tool from authoritative node definitions, never client values.
		if !c.HasGatherTool(tool) || !c.CanAdd(item) {
			return ErrInventory
		}
		n := 1 + rand.IntN(2)
		got := c.add(item, n)
		if got <= 0 {
			return ErrInventory
		}
		p := c.Collector()
		xp := 8
		if continuous {
			xp = 6
		}
		if p.Level >= 50 {
			xp = 0
		}
		p.XP += xp
		for p.Level < 50 && p.XP >= XPRequired(p.Level) {
			p.XP -= XPRequired(p.Level)
			p.Level++
		}
		if p.Level >= 50 {
			p.XP = 0
		}
		c.Gatherer = &p
		result.Quantity = got
		result.XP = xp
		return nil
	})
	result.Character = c
	return result, e
}
func validGatherer(c *Character) bool {
	p := c.Collector()
	if p.Level < 1 || p.Level > 50 || p.XP < 0 {
		return false
	}
	if p.Level == 50 {
		return p.XP == 0
	}
	return p.XP < XPRequired(p.Level)
}

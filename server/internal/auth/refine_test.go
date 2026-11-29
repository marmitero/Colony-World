package auth

import (
	"errors"
	"testing"
	"time"
)

func TestRefineRecipesAndTier(t *testing.T) {
	dir := t.TempDir()
	s, e := Open(dir)
	if e != nil {
		t.Fatal(e)
	}
	pass := "fixture-only-password-123"
	if _, e = s.Register("refine@example.test", pass); e != nil {
		t.Fatal(e)
	}
	l, e := s.Login("refine@example.test", pass)
	if e != nil {
		t.Fatal(e)
	}
	roster, e := s.CreateCharacter(l.Token, CharacterInput{1, "Refiner", Appearance{Body: "standard", Outfit: "earth"}})
	if e != nil {
		t.Fatal(e)
	}
	id := roster.Slots[0].ID
	if _, e = s.ChangeCharacter(l.Token, id, "select"); e != nil {
		t.Fatal(e)
	}
	c, e := s.mutateProgress(l.Token, id, func(c *Character, _ *Progression) error {
		c.add("pine_log", 5)
		c.add("copper_ore", 3)
		c.add("iron_ore", 3)
		return nil
	})
	if e != nil {
		t.Fatal(e)
	}
	for _, q := range []struct {
		id, item string
		xp       int
	}{{"pine_plank_t1", "pine_plank", 8}, {"charcoal_t1", "charcoal", 16}, {"copper_ingot_t1", "copper_ingot", 24}} {
		c, e = s.Craft(l.Token, id, q.id)
		if e != nil || c.Quantity(q.item) != 2 || c.Collector().XP != q.xp || c.Gold != 0 || c.Level != 1 || c.Career(Preparer).XP != 0 {
			t.Fatal(q, c, e)
		}
	}
	if c.Quantity("pine_log") != 0 || c.Quantity("copper_ore") != 0 || c.Quantity("charcoal") != 1 {
		t.Fatal("conservation", c)
	}
	if _, e = s.Craft(l.Token, id, "iron_ingot_t2"); !errors.Is(e, ErrRecipe) {
		t.Fatal("tier lock", e)
	}
	c, e = s.Selected(l.Token)
	if e != nil || c.Quantity("iron_ore") != 3 || c.Quantity("charcoal") != 1 {
		t.Fatal("lock consumed", c, e)
	}
	if _, e = s.mutateProgress(l.Token, id, func(c *Character, _ *Progression) error { c.Gatherer = &Profession{Level: 10}; return nil }); e != nil {
		t.Fatal(e)
	}
	c, e = s.Craft(l.Token, id, "iron_ingot_t2")
	if e != nil || c.Quantity("iron_ingot") != 2 || c.Quantity("iron_ore") != 0 || c.Quantity("charcoal") != 0 || c.Collector().XP != 16 || c.Collector().Level != 10 {
		t.Fatal(c, e)
	}
	s, e = Open(dir)
	if e != nil {
		t.Fatal(e)
	}
	c, e = s.Selected(l.Token)
	if e != nil || c.Quantity("iron_ingot") != 2 || c.Collector().XP != 16 {
		t.Fatal("persist", c, e)
	}
}

func TestRefineCapacityPreviewDoesNotConsume(t *testing.T) {
	c := Character{Level: 1, Inventory: []ItemStack{{"pine_log", 4}}}
	// Fill remaining slots with zero-weight starter kit stacks; a defensive test fixture only.
	for len(c.Inventory) < BagSlots {
		c.Inventory = append(c.Inventory, ItemStack{"tool_wood_pickaxe", 1})
	}
	recipe, _ := RecipeByID("pine_plank_t1")
	if c.CanCraft(recipe, time.Now()) || c.Quantity("pine_log") != 4 || c.Quantity("pine_plank") != 0 {
		t.Fatal("capacity check consumed inventory")
	}
}

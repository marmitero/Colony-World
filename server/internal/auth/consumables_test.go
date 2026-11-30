package auth

import (
	"errors"
	"testing"
	"time"
)

func TestPreparationsAndBuffs(t *testing.T) {
	dir := t.TempDir()
	s, e := Open(dir)
	if e != nil {
		t.Fatal(e)
	}
	now := time.Now()
	s.now = func() time.Time { return now }
	_, e = s.Register("prep@example.test", "fixture-only-password-123")
	if e != nil {
		t.Fatal(e)
	}
	l, e := s.Login("prep@example.test", "fixture-only-password-123")
	if e != nil {
		t.Fatal(e)
	}
	r, e := s.CreateCharacter(l.Token, CharacterInput{1, "Cook", Appearance{Body: "standard", Outfit: "earth"}})
	if e != nil {
		t.Fatal(e)
	}
	id := r.Slots[0].ID
	_, e = s.ChangeCharacter(l.Token, id, "select")
	if e != nil {
		t.Fatal(e)
	}
	_, e = s.mutateProgress(l.Token, id, func(c *Character, _ *Progression) error {
		for _, i := range []ItemStack{{"wheat", 2}, {"meat", 2}, {"water", 5}, {"dew_herb", 5}, {"honey", 3}, {"pumpkin", 2}, {"truffle", 2}, {"slime_essence", 2}, {"essence", 1}, {"empty_vial", 1}} {
			c.add(i.ItemID, i.Quantity)
		}
		return nil
	})
	if e != nil {
		t.Fatal(e)
	}
	if _, e = s.Craft(l.Token, id, "pumpkin_stew"); !errors.Is(e, ErrRecipe) {
		t.Fatal(e)
	}
	c, e := s.Craft(l.Token, id, "wheat_stew")
	if e != nil || c.Quantity("wheat") != 0 || c.Quantity("wheat_stew") != 2 || c.Career(Preparer).XP != 24 {
		t.Fatal(c, e)
	}
	if _, e = s.Craft(l.Token, id, "herbal_tea"); !errors.Is(e, ErrRecipe) {
		t.Fatal("cooldown", e)
	}
	now = now.Add(4 * time.Second)
	c, e = s.Craft(l.Token, id, "herbal_tea")
	if e != nil || c.Quantity("herbal_tea") != 2 {
		t.Fatal(c, e)
	}
	c, e = s.ConsumeBuff(l.Token, id, "wheat_stew")
	if e != nil || c.AttackFactor(now) != 1.1 || c.Quantity("wheat_stew") != 1 {
		t.Fatal(c, e)
	}
	c, e = s.ConsumeBuff(l.Token, id, "herbal_tea")
	if e != nil || c.EnergyFactor(now) != 1.25 || len(c.BuffSnapshot(now)) != 2 {
		t.Fatal(c, e)
	}
	_, e = s.mutateProgress(l.Token, id, func(c *Character, _ *Progression) error { c.Careers[Preparer] = Profession{Level: 10}; return nil })
	if e != nil {
		t.Fatal(e)
	}
	for _, recipe := range []string{"pumpkin_stew", "honey_tonic", "potion_health_t2"} {
		now = now.Add(4 * time.Second)
		c, e = s.Craft(l.Token, id, recipe)
		if e != nil || c.Quantity(recipe) != 2 {
			t.Fatal(recipe, c, e)
		}
	}
	c, e = s.ConsumeBuff(l.Token, id, "pumpkin_stew")
	if e != nil || c.AttackFactor(now) != 1.18 || len(c.BuffSnapshot(now)) != 2 {
		t.Fatal(c, e)
	}
	c, e = s.ConsumeBuff(l.Token, id, "honey_tonic")
	if e != nil || c.EnergyFactor(now) != 1.5 || len(c.BuffSnapshot(now)) != 2 {
		t.Fatal(c, e)
	}
	c, e = s.ConsumeHealthItem(l.Token, id, "potion_health_t2")
	if e != nil || c.Quantity("potion_health_t2") != 1 {
		t.Fatal(c, e)
	}
	if _, e = s.ConsumeHealth(l.Token, id); !errors.Is(e, ErrInventory) {
		t.Fatal("shared cooldown", e)
	}
	s, e = Open(dir)
	if e != nil {
		t.Fatal(e)
	}
	s.now = func() time.Time { return now }
	c, e = s.Selected(l.Token)
	if e != nil || len(c.BuffSnapshot(now)) != 2 || c.AttackFactor(now) != 1.18 {
		t.Fatal(c, e)
	}
	now = now.Add(241 * time.Second)
	if len(c.BuffSnapshot(now)) != 0 || c.AttackFactor(now) != 1 || c.EnergyFactor(now) != 1 || c.PotionCooldown(now) != 0 {
		t.Fatal("expiry")
	}
}

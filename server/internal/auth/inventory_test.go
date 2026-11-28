package auth

import (
	"errors"
	"testing"
	"time"
)

func TestInventoryLifecycle(t *testing.T) {
	dir := t.TempDir()
	s, e := Open(dir)
	if e != nil {
		t.Fatal(e)
	}
	now := time.Now()
	s.now = func() time.Time { return now }
	pass := "fixture-only-password-123"
	if _, e = s.Register("inventory@example.test", pass); e != nil {
		t.Fatal(e)
	}
	l, e := s.Login("inventory@example.test", pass)
	if e != nil {
		t.Fatal(e)
	}
	r, e := s.CreateCharacter(l.Token, CharacterInput{1, "Inventor", Appearance{Body: "standard", Outfit: "earth"}})
	if e != nil {
		t.Fatal(e)
	}
	id := r.Slots[0].ID
	if _, e = s.ChangeCharacter(l.Token, id, "select"); e != nil {
		t.Fatal(e)
	}
	c, e := s.Selected(l.Token)
	if e != nil || c.Weight() != 600 || c.Equipped().Weapon != "weapon_wood_sword" {
		t.Fatal(c, e)
	}
	c, e = s.Equip(l.Token, id, "", "weapon")
	if e != nil || c.SwordPower() != 0 {
		t.Fatal(c, e)
	}
	c, e = s.Equip(l.Token, id, "weapon_wood_sword", "weapon")
	if e != nil || c.SwordPower() != 26 {
		t.Fatal(c, e)
	}
	if _, e = s.Equip(l.Token, id, "weapon_iron_sword", "weapon"); !errors.Is(e, ErrInventory) {
		t.Fatal(e)
	}
	if _, e = s.Buy(l.Token, id, "nilo", "potion_health"); !errors.Is(e, ErrInventory) {
		t.Fatal(e)
	}
	c, e = s.ConsumeHealth(l.Token, id)
	if e != nil || c.Quantity("potion_health") != 1 || c.PotionCooldown(now) != 45000 {
		t.Fatal(c, e)
	}
	if _, e = s.ConsumeHealth(l.Token, id); !errors.Is(e, ErrInventory) {
		t.Fatal(e)
	}
	for i := 0; i < 3; i++ {
		k, e := s.AwardKillLoot(l.Token, id, 1, "slime")
		if e != nil || k.Character.Quantity("slime_essence") < i+1 {
			t.Fatal(k, e)
		}
		c = k.Character
	}
	if c.Level != 2 || c.Progress().Points != 5 || c.Quantity("slime_essence") < 3 {
		t.Fatal(c)
	}
	// Controlled fixture gold and purchase; no public client setter.
	c, e = s.mutateProgress(l.Token, id, func(c *Character, _ *Progression) error { c.Gold = 20; return nil })
	if e != nil {
		t.Fatal(e)
	}
	c, e = s.Buy(l.Token, id, "tovan", "weapon_iron_sword")
	if e != nil || c.Gold != 12 || c.Quantity("weapon_iron_sword") != 1 {
		t.Fatal(c, e)
	}
	if _, e = s.Equip(l.Token, id, "weapon_iron_sword", "weapon"); !errors.Is(e, ErrInventory) {
		t.Fatal(e)
	}
	for i := 0; i < 2; i++ {
		c, e = s.Allocate(l.Token, id, "strength")
		if e != nil {
			t.Fatal(e)
		}
	}
	c, e = s.Equip(l.Token, id, "weapon_iron_sword", "weapon")
	if e != nil || c.SwordPower() <= 29 {
		t.Fatal(c, e)
	}
	c, e = s.Buy(l.Token, id, "elara", "armor_leather")
	if e != nil {
		t.Fatal(e)
	}
	c, e = s.Equip(l.Token, id, "armor_leather", "chest")
	if e != nil || c.Defense() <= 8 || c.MaxMana() <= 103 {
		t.Fatal(c, e)
	}
	s, e = Open(dir)
	if e != nil {
		t.Fatal(e)
	}
	s.now = func() time.Time { return now }
	l, e = s.Login("inventory@example.test", pass)
	if e != nil {
		t.Fatal(e)
	}
	c, e = s.Selected(l.Token)
	if e != nil || c.Equipped().Weapon != "weapon_iron_sword" || c.Equipped().Chest != "armor_leather" || c.Quantity("potion_health") != 1 || c.PotionCooldown(now) != 45000 {
		t.Fatal(c, e)
	}
	now = now.Add(45 * time.Second)
	c, e = s.ConsumeHealth(l.Token, id)
	if e != nil || c.Quantity("potion_health") != 0 {
		t.Fatal(c, e)
	}
}
func TestBagLimits(t *testing.T) {
	c := Character{Level: 1}
	if c.add("hide", 100) != 80 || c.Weight() != 80000 || c.MoveFactor() != .85 {
		t.Fatal(c)
	}
	if c.add("meat", 1) != 0 {
		t.Fatal("excess weight")
	}
	c.Inventory = nil
	if c.add("wax", 100) != 100 || len(c.Inventory) != 2 || c.Inventory[0].Quantity != 99 || c.Inventory[1].Quantity != 1 {
		t.Fatal(c)
	}
	c.Inventory = nil
	if c.add("tool_wood_axe", 41) != 40 || len(c.Inventory) != 40 {
		t.Fatal(c)
	}
}

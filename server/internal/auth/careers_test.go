package auth

import (
	"errors"
	"testing"
	"time"
)

func TestCraftTransactionAndCareers(t *testing.T) {
	dir := t.TempDir()
	s, e := Open(dir)
	if e != nil {
		t.Fatal(e)
	}
	now := time.Now()
	s.now = func() time.Time { return now }
	p := "fixture-only-password-123"
	if _, e = s.Register("craft@example.test", p); e != nil {
		t.Fatal(e)
	}
	l, e := s.Login("craft@example.test", p)
	if e != nil {
		t.Fatal(e)
	}
	r, e := s.CreateCharacter(l.Token, CharacterInput{1, "Crafter", Appearance{Body: "standard", Outfit: "earth"}})
	if e != nil {
		t.Fatal(e)
	}
	id := r.Slots[0].ID
	if _, e = s.ChangeCharacter(l.Token, id, "select"); e != nil {
		t.Fatal(e)
	}
	if _, e = s.Craft(l.Token, id, "health_potion_t1"); !errors.Is(e, ErrRecipe) {
		t.Fatal(e)
	}
	c, e := s.Selected(l.Token)
	if e != nil || len(c.CareerSnapshot()) != 6 || c.Career(Preparer).Level != 1 {
		t.Fatal(c, e)
	}
	if _, e = s.mutateProgress(l.Token, id, func(c *Character, _ *Progression) error {
		c.Gold = 8
		c.add("dew_herb", 8)
		c.add("slime_essence", 4)
		return nil
	}); e != nil {
		t.Fatal(e)
	}
	if _, e = s.Craft(l.Token, id, "health_potion_t1"); !errors.Is(e, ErrRecipe) {
		t.Fatal("partial ingredient rejection", e)
	}
	c, e = s.Selected(l.Token)
	if e != nil || c.Quantity("dew_herb") != 8 || c.Quantity("slime_essence") != 4 || c.Career(Preparer).XP != 0 {
		t.Fatal("partial consumption", c, e)
	}
	for i := 0; i < 4; i++ {
		if _, e = s.Buy(l.Token, id, "nilo", "water"); e != nil {
			t.Fatal(e)
		}
		if _, e = s.Buy(l.Token, id, "nilo", "empty_vial"); e != nil {
			t.Fatal(e)
		}
	}
	for i := 0; i < 4; i++ {
		c, e = s.Craft(l.Token, id, "health_potion_t1")
		if e != nil {
			t.Fatal(e)
		}
		if c.Quantity("potion_health") != 2+2*(i+1) || c.Quantity("dew_herb") != 8-2*(i+1) || c.Quantity("slime_essence") != 4-(i+1) {
			t.Fatal("conservation", c)
		}
		if _, e = s.Craft(l.Token, id, "health_potion_t1"); !errors.Is(e, ErrRecipe) {
			t.Fatal("cooldown", e)
		}
		now = now.Add(4 * time.Second)
	}
	c, e = s.Selected(l.Token)
	if e != nil || c.Career(Preparer).Level != 2 || c.Career(Preparer).XP != 10 || c.Level != 1 || c.Collector().XP != 0 || c.Career("builder").XP != 0 || c.Gold != 0 {
		t.Fatal(c, e)
	}
	s, e = Open(dir)
	if e != nil {
		t.Fatal(e)
	}
	c, e = s.Selected(l.Token)
	if e != nil || c.Career(Preparer).Level != 2 || c.Quantity("potion_health") != 10 {
		t.Fatal("persisted", c, e)
	}
}

package auth

import (
	"errors"
	"testing"
	"time"
)

func TestBuildTierAndAtomicMaterials(t *testing.T) {
	s, e := Open(t.TempDir())
	if e != nil {
		t.Fatal(e)
	}
	password := "fixture-only-password-123"
	_, e = s.Register("builder@example.test", password)
	if e != nil {
		t.Fatal(e)
	}
	l, e := s.Login("builder@example.test", password)
	if e != nil {
		t.Fatal(e)
	}
	r, e := s.CreateCharacter(l.Token, CharacterInput{1, "Builder", Appearance{Body: "standard", Outfit: "earth"}})
	if e != nil {
		t.Fatal(e)
	}
	id := r.Slots[0].ID
	_, e = s.ChangeCharacter(l.Token, id, "select")
	if e != nil {
		t.Fatal(e)
	}
	_, e = s.mutateProgress(l.Token, id, func(c *Character, _ *Progression) error {
		c.Residence = &Residence{AcquiredAt: time.Now()}
		c.add("pine_plank", 12)
		c.add("iron_ingot", 4)
		c.add("rust_stone", 4)
		return nil
	})
	if e != nil {
		t.Fatal(e)
	}
	b := Building{Recipe: "reinforced_house", X: 5, Z: -5, Rotation: 90}
	if _, e = s.Build(l.Token, id, b); !errors.Is(e, ErrBuilding) {
		t.Fatal(e)
	}
	c, _ := s.Selected(l.Token)
	if c.Quantity("pine_plank") != 12 || len(c.Residence.Buildings) != 0 {
		t.Fatal("blocked purchase consumed")
	}
	_, e = s.mutateProgress(l.Token, id, func(c *Character, _ *Progression) error { c.Careers["builder"] = Profession{Level: 10}; return nil })
	if e != nil {
		t.Fatal(e)
	}
	c, e = s.Build(l.Token, id, b)
	if e != nil {
		t.Fatal(e)
	}
	if c.Quantity("pine_plank") != 0 || c.Quantity("iron_ingot") != 0 || c.Quantity("rust_stone") != 0 || c.Career("builder").XP != 420 || len(c.Residence.Buildings) != 1 || c.Level != 1 {
		t.Fatal(c)
	}
	c, e = s.Dismantle(l.Token, id, c.Residence.Buildings[0].ID)
	if e != nil {
		t.Fatal(e)
	}
	if c.Quantity("pine_plank") != 6 || c.Quantity("iron_ingot") != 2 || c.Quantity("rust_stone") != 2 || c.Career("builder").XP != 420 || len(c.Residence.Buildings) != 0 {
		t.Fatal(c)
	}
}

package auth

import (
	"errors"
	"testing"
	"time"
)

func TestFarmCyclesAndPersistence(t *testing.T) {
	dir := t.TempDir()
	s, e := Open(dir)
	if e != nil {
		t.Fatal(e)
	}
	now := time.Now()
	s.now = func() time.Time { return now }
	_, e = s.Register("farm@example.test", "fixture-only-password-123")
	if e != nil {
		t.Fatal(e)
	}
	l, e := s.Login("farm@example.test", "fixture-only-password-123")
	if e != nil {
		t.Fatal(e)
	}
	r, e := s.CreateCharacter(l.Token, CharacterInput{1, "Farmer", Appearance{Body: "standard", Outfit: "earth"}})
	if e != nil {
		t.Fatal(e)
	}
	id := r.Slots[0].ID
	_, e = s.ChangeCharacter(l.Token, id, "select")
	if e != nil {
		t.Fatal(e)
	}
	_, e = s.mutateProgress(l.Token, id, func(c *Character, _ *Progression) error {
		c.Residence = &Residence{AcquiredAt: now, NextBuildingID: 3, Buildings: []Building{{ID: 1, Recipe: "crop_bed", X: -5, Z: 0}, {ID: 2, Recipe: "pig_pen", X: 5, Z: 0}, {ID: 3, Recipe: "crop_bed", X: -5, Z: -5, Creative: true}}}
		for _, i := range []ItemStack{{"wheat_seed", 1}, {"pumpkin_seed", 1}, {"water", 2}, {"piglet", 1}} {
			c.add(i.ItemID, i.Quantity)
		}
		return nil
	})
	if e != nil {
		t.Fatal(e)
	}
	action := func(op, product string, building int, free bool) Character {
		t.Helper()
		c, e := s.FarmAction(l.Token, id, op, product, building, free)
		if e != nil {
			t.Fatal(op, e)
		}
		return c
	}
	if _, e = s.FarmAction(l.Token, id, "plant", "pumpkin", 1, false); !errors.Is(e, ErrFarm) {
		t.Fatal("T2 requirement", e)
	}
	action("plant", "wheat", 1, false)
	if _, e = s.Dismantle(l.Token, id, 1); !errors.Is(e, ErrBuilding) {
		t.Fatal("dismantle occupied", e)
	}
	action("water", "", 1, false)
	if _, e = s.FarmAction(l.Token, id, "harvest", "", 1, false); !errors.Is(e, ErrFarm) {
		t.Fatal("early harvest", e)
	}
	now = now.Add(61 * time.Second)
	c := action("harvest", "", 1, false)
	if c.Quantity("wheat") != 4 || c.Quantity("wheat_seed") != 1 || c.Career("farmer").XP != 25 {
		t.Fatal(c)
	}
	action("adopt", "pig", 2, false)
	action("feed", "", 2, false)
	now = now.Add(91 * time.Second)
	c = action("collect", "", 2, false)
	if c.Quantity("wheat") != 2 || c.Quantity("manure") != 1 || c.Quantity("truffle") != 1 || c.Career("farmer").XP != 60 {
		t.Fatal(c)
	}
	action("plant", "wheat", 1, false)
	action("water", "", 1, false)
	action("fertilize", "", 1, false)
	f := s.ResidenceFarm(id, id)
	if len(f) != 2 {
		t.Fatal(f)
	}
	now = now.Add(46 * time.Second)
	c = action("harvest", "", 1, false)
	if c.Career("farmer").Level != 2 || c.Quantity("manure") != 0 {
		t.Fatal(c)
	}
	action("plant", "pumpkin", 3, true)
	action("water", "", 3, true)
	now = now.Add(6 * time.Second)
	c = action("harvest", "", 3, true)
	if c.Quantity("pumpkin") != 0 || c.Career("farmer").XP != 15 {
		t.Fatal("creative yielded resources", c)
	}
	s, e = Open(dir)
	if e != nil {
		t.Fatal(e)
	}
	s.now = func() time.Time { return now }
	c, e = s.Selected(l.Token)
	if e != nil || c.Quantity("truffle") != 1 || len(c.Residence.Farm) != 1 || c.Residence.Farm[0].Status != "hungry" {
		t.Fatal(c, e)
	}
	_, e = s.mutateProgress(l.Token, id, func(c *Character, _ *Progression) error {
		c.Careers["farmer"] = Profession{Level: 10}
		c.add("water", 1)
		return nil
	})
	if e != nil {
		t.Fatal(e)
	}
	action("plant", "pumpkin", 1, false)
	action("water", "", 1, false)
	c, e = s.EditBuilding(l.Token, id, Building{ID: 1, X: -8, Z: 0, Rotation: 90})
	if e != nil || len(c.Residence.Farm) != 2 {
		t.Fatal(c, e)
	}
	now = now.Add(121 * time.Second)
	c = action("harvest", "", 1, false)
	if c.Quantity("pumpkin") != 3 || c.Quantity("pumpkin_seed") != 1 || c.Career("farmer").XP != 60 {
		t.Fatal(c)
	}

}

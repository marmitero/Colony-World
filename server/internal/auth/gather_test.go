package auth

import (
	"errors"
	"testing"
)

func TestGatherProgress(t *testing.T) {
	dir := t.TempDir()
	s, e := Open(dir)
	if e != nil {
		t.Fatal(e)
	}
	pass := "fixture-only-password-123"
	if _, e = s.Register("gather@example.test", pass); e != nil {
		t.Fatal(e)
	}
	l, e := s.Login("gather@example.test", pass)
	if e != nil {
		t.Fatal(e)
	}
	r, e := s.CreateCharacter(l.Token, CharacterInput{1, "Gatherer", Appearance{Body: "standard", Outfit: "earth"}})
	if e != nil {
		t.Fatal(e)
	}
	id := r.Slots[0].ID
	if _, e = s.ChangeCharacter(l.Token, id, "select"); e != nil {
		t.Fatal(e)
	}
	for i := 0; i < 9; i++ {
		g, e := s.AwardGather(l.Token, id, "pine_log", "axe", false)
		if e != nil || g.XP != 8 || g.Quantity < 1 || g.Quantity > 2 {
			t.Fatal(g, e)
		}
	}
	c, e := s.Selected(l.Token)
	if e != nil || c.Level != 1 || c.Collector().Level != 2 || c.Collector().XP != 2 || c.Quantity("pine_log") < 9 {
		t.Fatal(c, e)
	}
	g, e := s.AwardGather(l.Token, id, "dew_herb", "hand", true)
	if e != nil || g.XP != 6 || g.Character.Collector().XP != 8 {
		t.Fatal(g, e)
	}
	if _, e = s.Equip(l.Token, id, "", "axe"); e != nil {
		t.Fatal(e)
	}
	if _, e = s.AwardGather(l.Token, id, "pine_log", "axe", false); !errors.Is(e, ErrInventory) {
		t.Fatal(e)
	}
	s, e = Open(dir)
	if e != nil {
		t.Fatal(e)
	}
	l, e = s.Login("gather@example.test", pass)
	if e != nil {
		t.Fatal(e)
	}
	c, e = s.Selected(l.Token)
	if e != nil || c.Collector().Level != 2 || c.Collector().XP != 8 || c.Level != 1 || c.Quantity("pine_log") < 9 {
		t.Fatal(c, e)
	}
}

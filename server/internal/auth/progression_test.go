package auth

import (
	"errors"
	"testing"
)

func TestProgression(t *testing.T) {
	dir := t.TempDir()
	s, e := Open(dir)
	if e != nil {
		t.Fatal(e)
	}
	pass := "fixture-only-password-123"
	_, e = s.Register("progress@example.test", pass)
	if e != nil {
		t.Fatal(e)
	}
	l, e := s.Login("progress@example.test", pass)
	if e != nil {
		t.Fatal(e)
	}
	r, e := s.CreateCharacter(l.Token, CharacterInput{1, "Progressor", Appearance{Body: "standard", Outfit: "earth"}})
	if e != nil {
		t.Fatal(e)
	}
	id := r.Slots[0].ID
	_, e = s.ChangeCharacter(l.Token, id, "select")
	if e != nil {
		t.Fatal(e)
	}
	c, e := s.Selected(l.Token)
	if e != nil || c.MaxHP() != 200 || c.Progress().Attributes.Strength != 10 || XPRequired(1) != 70 {
		t.Fatal(c, e)
	}
	if _, e = s.Allocate(l.Token, id, "strength"); !errors.Is(e, ErrAttribute) {
		t.Fatal(e)
	}
	for i := 0; i < 3; i++ {
		c, e = s.AwardKill(l.Token, id, 1)
		if e != nil {
			t.Fatal(e)
		}
	}
	if c.Level != 2 || c.Progress().XP != 2 || c.Progress().Points != 5 {
		t.Fatal(c)
	}
	if _, e = s.Allocate(l.Token, id, "wrong"); !errors.Is(e, ErrAttribute) {
		t.Fatal(e)
	}
	c, e = s.Allocate(l.Token, id, "strength")
	if e != nil || c.Progress().Attributes.Strength != 11 || c.Progress().Points != 4 {
		t.Fatal(c, e)
	}
	s, e = Open(dir)
	if e != nil {
		t.Fatal(e)
	}
	l, e = s.Login("progress@example.test", pass)
	if e != nil {
		t.Fatal(e)
	}
	c, e = s.Selected(l.Token)
	if e != nil || c.Level != 2 || c.Progress().Attributes.Strength != 11 || c.Progress().XP != 2 {
		t.Fatal(c, e)
	}
}

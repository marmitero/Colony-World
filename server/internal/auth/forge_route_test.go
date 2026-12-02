package auth

import (
	"errors"
	"testing"
)

func TestForgeRouteDeliveryAndPersistence(t *testing.T) {
	dir := t.TempDir()
	s, err := Open(dir)
	if err != nil {
		t.Fatal(err)
	}
	const email, pass = "forja@example.test", "fixture-only-password-123"
	if _, err := s.Register(email, pass); err != nil {
		t.Fatal(err)
	}
	login, err := s.Login(email, pass)
	if err != nil {
		t.Fatal(err)
	}
	roster, err := s.CreateCharacter(login.Token, CharacterInput{1, "Caravaneira", Appearance{Body: "standard", Outfit: "earth"}})
	if err != nil {
		t.Fatal(err)
	}
	id := roster.Slots[0].ID
	if _, err := s.ChangeCharacter(login.Token, id, "select"); err != nil {
		t.Fatal(err)
	}
	step := func(npc, action string, stage int) {
		t.Helper()
		out, err := s.InteractTutorial(login.Token, id, npc, action)
		if err != nil || out.Quest.Progress.ForgeRoute != stage || out.Quest.Progress.Phase != "not_started" {
			t.Fatalf("%s %s: %#v %v", npc, action, out, err)
		}
	}
	step("forja_cartografo", "talk", 0)
	step("corredor_capataz", "talk", 1)
	step("baixio_guarda", "talk", 2)
	step("forja_corretor", "forge_deliver", 2)
	if _, err := s.mutateProgress(login.Token, id, func(c *Character, _ *Progression) error { c.add("wheat", 3); return nil }); err != nil {
		t.Fatal(err)
	}
	step("forja_corretor", "forge_deliver", 3)
	if _, err := s.InteractTutorial(login.Token, id, "forja_corretor", "forge_deliver"); !errors.Is(err, ErrTutorialAction) {
		t.Fatal("delivery replay", err)
	}
	step("forja_cartografo", "talk", 4)
	step("forja_mestra", "talk", 5)
	s, err = Open(dir)
	if err != nil {
		t.Fatal(err)
	}
	login, err = s.Login(email, pass)
	if err != nil {
		t.Fatal(err)
	}
	ch, err := s.Selected(login.Token)
	if err != nil || ch.Tutorial == nil || ch.Tutorial.ForgeRoute != 5 || ch.Quantity("wheat") != 1 {
		t.Fatal("journey or wheat did not persist", ch, err)
	}
}

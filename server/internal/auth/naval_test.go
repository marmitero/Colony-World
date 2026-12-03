package auth

import "testing"

func TestBoatCargoPersistsAndTransfersAtomically(t *testing.T) {
	dir := t.TempDir()
	s, err := Open(dir)
	if err != nil {
		t.Fatal(err)
	}
	const email = "crew@example.test"
	const password = "coastal-fixture-password"
	if _, err = s.Register(email, password); err != nil {
		t.Fatal(err)
	}
	login, err := s.Login(email, password)
	if err != nil {
		t.Fatal(err)
	}
	roster, err := s.CreateCharacter(login.Token, CharacterInput{1, "Marinheira", Appearance{Body: "standard", Outfit: "ocean"}})
	if err != nil {
		t.Fatal(err)
	}
	id := roster.Slots[0].ID
	if _, err = s.ChangeCharacter(login.Token, id, "select"); err != nil {
		t.Fatal(err)
	}
	if _, err = s.mutateProgress(login.Token, id, func(c *Character, _ *Progression) error { c.add("pine_log", 8); return nil }); err != nil {
		t.Fatal(err)
	}
	if _, err = s.TransferBoatCargo(login.Token, id, "pine_log", 9, true); err != ErrInventory {
		t.Fatal(err)
	}
	if _, err = s.TransferBoatCargo(login.Token, id, "pine_log", 5, true); err != nil {
		t.Fatal(err)
	}
	s, err = Open(dir)
	if err != nil {
		t.Fatal(err)
	}
	login, err = s.Login(email, password)
	if err != nil {
		t.Fatal(err)
	}
	ch, err := s.TransferBoatCargo(login.Token, id, "pine_log", 3, false)
	if err != nil || ch.Quantity("pine_log") != 6 || len(ch.BoatCargo) != 1 || ch.BoatCargo[0].Quantity != 2 {
		t.Fatal(ch, err)
	}
}

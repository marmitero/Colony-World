package auth

import (
	"errors"
	"testing"
)

func TestSalvageJournalAndRequirements(t *testing.T) {
	dir := t.TempDir()
	if _, err := SeedVoyageFixture(dir); err != nil {
		t.Fatal(err)
	}
	s, err := Open(dir)
	if err != nil {
		t.Fatal(err)
	}
	login, err := s.Login("piloto@local.test", "Travessia-P32-local")
	if err != nil {
		t.Fatal(err)
	}
	ch, err := s.Selected(login.Token)
	if err != nil {
		t.Fatal(err)
	}
	const npc = "ancoradouro_nevoa_resgatador"
	d, err := s.InteractTutorial(login.Token, ch.ID, npc, "salvage_start")
	if err != nil || d.Quest.SalvageObjective == "" {
		t.Fatal("rescue task failed to start", err)
	}
	if _, err := s.InteractTutorial(login.Token, ch.ID, npc, "salvage_report"); !errors.Is(err, ErrTutorialAction) {
		t.Fatal("accepted report without timber", err)
	}
	if _, err := s.mutateProgress(login.Token, ch.ID, func(c *Character, _ *Progression) error {
		if c.add("pine_log", salvageLogs) != salvageLogs {
			return ErrInvalid
		}
		return nil
	}); err != nil {
		t.Fatal(err)
	}
	if _, err := s.InteractTutorial(login.Token, ch.ID, npc, "salvage_report"); err != nil {
		t.Fatal(err)
	}
	q, err := s.Tutorial(login.Token)
	if err != nil || q.Progress.SalvageStage != salvageDone {
		t.Fatal("completion not recorded", err)
	}
	ch, err = s.Selected(login.Token)
	if err != nil || ch.Quantity("pine_log") != salvageLogs {
		t.Fatal("inspection removed the player's timber", err)
	}
}

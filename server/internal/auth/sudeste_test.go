package auth

import (
	"errors"
	"testing"
)

func TestCedarSurveyRefiningAndFloor(t *testing.T) {
	dir := t.TempDir()
	s, err := Open(dir)
	if err != nil {
		t.Fatal(err)
	}
	const email, password = "cedros@example.test", "fixture-only-password-123"
	if _, err = s.Register(email, password); err != nil {
		t.Fatal(err)
	}
	login, err := s.Login(email, password)
	if err != nil {
		t.Fatal(err)
	}
	roster, err := s.CreateCharacter(login.Token, CharacterInput{1, "Viajante-Cedros", Appearance{Body: "standard", Outfit: "earth"}})
	if err != nil {
		t.Fatal(err)
	}
	token, id := login.Token, roster.Slots[0].ID
	if _, err = s.ChangeCharacter(token, id, "select"); err != nil {
		t.Fatal(err)
	}
	step := func(npc, action string, stage int) {
		t.Helper()
		dialog, err := s.InteractTutorial(token, id, npc, action)
		if err != nil || dialog.Quest.Progress.CedarSurvey != stage || (stage > 0 && dialog.Quest.CedarObjective == "") {
			t.Fatalf("%s %s: %+v %v", npc, action, dialog, err)
		}
	}
	step("vigilia_intendente", "vigilia_register", 0)
	step("mata_guarda", "cedar_survey_accept", cedarSurveyActive)
	if _, err = s.InteractTutorial(token, id, "vigilia_expedicao", "cedar_survey_report"); !errors.Is(err, ErrTutorialAction) {
		t.Fatal("reported before visiting observatory", err)
	}
	step("cedros_pesquisadora", "cedar_survey_observe", cedarSurveyObserved)
	step("vigilia_expedicao", "cedar_survey_report", cedarSurveyDone)
	if _, err = s.InteractTutorial(token, id, "vigilia_expedicao", "cedar_survey_report"); !errors.Is(err, ErrTutorialAction) {
		t.Fatal("replayed report", err)
	}
	if _, err = s.PrepareResidenceTest(token, id); err != nil {
		t.Fatal(err)
	}
	if _, err = s.PurchaseResidence(token, id); err != nil {
		t.Fatal(err)
	}
	if _, err = s.mutateProgress(token, id, func(c *Character, _ *Progression) error {
		c.Gatherer = &Profession{Level: 10}
		c.Careers["builder"] = Profession{Level: 10}
		c.add("raw_quartz", 2)
		c.add("rust_stone", 1)
		c.add("cedar_log", 1)
		return nil
	}); err != nil {
		t.Fatal(err)
	}
	ch, err := s.Craft(token, id, "polished_quartz_t2")
	if err != nil || ch.Quantity("polished_quartz") != 2 || ch.Quantity("raw_quartz") != 0 || ch.Quantity("rust_stone") != 0 {
		t.Fatal("lapidary transaction", ch.Inventory, err)
	}
	ch, err = s.Build(token, id, Building{Recipe: "quartz_floor", X: 5, Z: 5})
	if err != nil || ch.Quantity("polished_quartz") != 0 || ch.Quantity("cedar_log") != 0 {
		t.Fatal("floor transaction", ch.Inventory, err)
	}
	s, err = Open(dir)
	if err != nil {
		t.Fatal(err)
	}
	ch, err = s.Selected(token)
	if err != nil || !ch.Tutorial.VigiliaDiscovered || ch.Tutorial.CedarSurvey != cedarSurveyDone {
		t.Fatal("regional progress did not persist", err)
	}
	built := s.ResidenceBuildings(id, id)
	if len(built) != 1 || built[0].Recipe != "quartz_floor" || built[0].Contains(5, 5, .32) {
		t.Fatal("floor unavailable or solid", built)
	}
}

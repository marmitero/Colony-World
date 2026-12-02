package auth

import (
	"errors"
	"testing"
	"time"
)

func TestEconomyTutorialProductionAndPersistence(t *testing.T) {
	dir := t.TempDir()
	s, err := Open(dir)
	if err != nil {
		t.Fatal(err)
	}
	now := time.Now()
	s.now = func() time.Time { return now }
	const password = "fixture-only-password-123"
	if _, err = s.Register("economia@example.test", password); err != nil {
		t.Fatal(err)
	}
	login, err := s.Login("economia@example.test", password)
	if err != nil {
		t.Fatal(err)
	}
	roster, err := s.CreateCharacter(login.Token, CharacterInput{1, "Padeira", Appearance{Body: "standard", Outfit: "earth"}})
	if err != nil {
		t.Fatal(err)
	}
	id := roster.Slots[0].ID
	if _, err = s.ChangeCharacter(login.Token, id, "select"); err != nil {
		t.Fatal(err)
	}
	interact := func(npc, action string) (TutorialDialogue, error) {
		return s.InteractTutorial(login.Token, id, npc, action)
	}
	craft := func(recipe string) Character {
		t.Helper()
		c, err := s.Craft(login.Token, id, recipe)
		if err != nil {
			t.Fatalf("%s: %v", recipe, err)
		}
		return c
	}
	if _, err := interact("forja_mestra", "economy_focus_bread"); !errors.Is(err, ErrTutorialAction) {
		t.Fatal("specialization before route completion", err)
	}
	if _, err := s.mutateProgress(login.Token, id, func(c *Character, _ *Progression) error {
		p := initialTutorial(c.Tutorial)
		p.ForgeRoute = 5
		c.Tutorial = &p
		for item, qty := range map[string]int{"meadow_fiber": 2, "wheat": 4, "water": 3, "meadow_clay": 2, "charcoal": 1, "dew_herb": 1, "honey": 1} {
			c.add(item, qty)
		}
		return nil
	}); err != nil {
		t.Fatal(err)
	}
	d, err := interact("forja_mestra", "talk")
	if err != nil || len(d.Choices) != 2 || d.Quest.EconomyObjective == "" {
		t.Fatal(d, err)
	}
	d, err = interact("forja_mestra", "economy_focus_bread")
	if err != nil || d.Quest.Progress.EconomyStep != economyBakeBread || d.Quest.EconomyFocus != "Panificação" {
		t.Fatal(d, err)
	}
	if _, err := s.Craft(login.Token, id, "travel_bread"); !errors.Is(err, ErrRecipe) {
		t.Fatal("bread without wrapping", err)
	}
	if c := craft("fiber_wrap"); c.Quantity("meadow_fiber") != 0 || c.Quantity("fiber_wrap") != 2 {
		t.Fatal("fiber balance", c.Inventory)
	}
	c := craft("travel_bread")
	if c.Quantity("travel_bread") != 2 || c.Quantity("wheat") != 2 || c.Quantity("fiber_wrap") != 1 || c.Tutorial.EconomyStep != economyEatBread || c.Career(Preparer).XP != 22 {
		t.Fatal("bread batch", c.Inventory, c.Tutorial, c.Career(Preparer))
	}
	c, err = s.ConsumeBuff(login.Token, id, "travel_bread")
	if err != nil || c.Quantity("travel_bread") != 1 || c.Tutorial.EconomyStep != economyDone || c.AttackFactor(now) != 1.07 {
		t.Fatal("meal and completion", c.Tutorial, err)
	}
	now = now.Add(4 * time.Second)
	if _, err := s.Craft(login.Token, id, "clay_flask"); !errors.Is(err, ErrRecipe) {
		t.Fatal("T2 without collector level", err)
	}
	d, err = interact("forja_mestra", "economy_focus_infusion")
	if err != nil || d.Quest.Progress.EconomyStep != economyDone || d.Quest.EconomyFocus != "Infusões" {
		t.Fatal("switch without resetting lesson", d, err)
	}
	if _, err := s.mutateProgress(login.Token, id, func(c *Character, _ *Progression) error {
		c.Gatherer = &Profession{Level: 10}
		c.Careers[Preparer] = Profession{Level: 10}
		return nil
	}); err != nil {
		t.Fatal(err)
	}
	if c := craft("clay_flask"); c.Quantity("meadow_clay") != 0 || c.Quantity("clay_flask") != 2 {
		t.Fatal("clay balance", c.Inventory)
	}
	c = craft("honey_infusion")
	if c.Quantity("honey_infusion") != 2 || c.Quantity("clay_flask") != 1 || c.Career(Preparer).XP != 44 {
		t.Fatal("infusion batch", c.Inventory, c.Career(Preparer))
	}
	c, err = s.ConsumeBuff(login.Token, id, "honey_infusion")
	if err != nil || len(c.BuffSnapshot(now)) != 2 || c.EnergyFactor(now) != 1.35 || c.EnergyFactor(now.Add(210*time.Second)) != 1 {
		t.Fatal("drink effect, coexistence and expiration", c.Buffs, err)
	}
	s, err = Open(dir)
	if err != nil {
		t.Fatal(err)
	}
	q, err := s.Tutorial(login.Token)
	if err != nil || q.Progress.EconomyStep != economyDone || q.EconomyFocus != "Infusões" {
		t.Fatal("persisted tutorial", q, err)
	}
}

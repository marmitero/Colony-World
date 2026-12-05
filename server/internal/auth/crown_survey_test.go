package auth

import (
	"errors"
	"slices"
	"testing"
)

func TestCrownSurveyAndRefining(t *testing.T) {
	c := Character{Level: VoyageLevel, Tutorial: &TutorialProgress{PortoDiscovered: true, CoastSupplies: coastSuppliesDone, VoyageStage: 3}}
	p := *c.Tutorial
	var dialogue TutorialDialogue
	if err := interactCrown(&c, &p, &dialogue, "crown_start"); err != nil || view(p).CrownObjective == "" {
		t.Fatal("Alda did not start the survey", err)
	}
	if err := interactCrown(&c, &p, &dialogue, "crown_report"); !errors.Is(err, ErrTutorialAction) {
		t.Fatal("report without samples accepted", err)
	}
	if c.add("crown_ore", crownSamples) != crownSamples {
		t.Fatal("could not seed Crown ore")
	}
	if err := interactCrown(&c, &p, &dialogue, "crown_report"); err != nil || p.CrownSurvey != crownDone {
		t.Fatal("Alda did not record the survey", err)
	}
	if c.Quantity("crown_ore") != crownSamples {
		t.Fatal("survey consumed ore")
	}
	regular, ok := RecipeByID("iron_ingot_t2")
	ridge, found := RecipeByID("crown_iron_t2")
	if !ok || !found {
		t.Fatal("missing iron recipe")
	}
	inputs := slices.Clone(regular.Inputs)
	inputs[0].ItemID = "crown_ore"
	if !slices.Equal(inputs, ridge.Inputs) || ridge.Output != regular.Output || ridge.DurationMS != regular.DurationMS ||
		ridge.Level != regular.Level || ridge.XP != regular.XP || ridge.Station != regular.Station {
		t.Fatal("Crown refining must match the existing iron batch", regular, ridge)
	}
}

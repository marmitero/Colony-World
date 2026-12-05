package auth

import (
	"errors"
	"testing"
)

func TestCoralSurveyAndLantern(t *testing.T) {
	c := Character{Level: VoyageLevel, Tutorial: &TutorialProgress{PortoDiscovered: true, CoastSupplies: coastSuppliesDone, VoyageStage: 3}}
	p := *c.Tutorial
	var dialogue TutorialDialogue
	if err := interactCoralSurvey(&c, &p, &dialogue, "coral_start"); err != nil || view(p).CoralObjective == "" {
		t.Fatal("survey failed to start", err)
	}
	if err := interactCoralSurvey(&c, &p, &dialogue, "coral_report"); !errors.Is(err, ErrTutorialAction) {
		t.Fatal("report allowed without samples", err)
	}
	if c.add("coral_fossil", coralSamples) != coralSamples {
		t.Fatal("could not add sample item")
	}
	if err := interactCoralSurvey(&c, &p, &dialogue, "coral_report"); err != nil || p.CoralSurvey != coralSurveyDone || c.Quantity("coral_fossil") != coralSamples {
		t.Fatal("report failed or consumed samples", err)
	}
	recipe, ok := BuildingRecipeByID("coral_lantern")
	if !ok || recipe.Tier != 2 || recipe.Level != 10 || recipe.Inputs[0].ItemID != "coral_fossil" || recipe.Inputs[0].Quantity != coralSamples {
		t.Fatal("lantern cannot be built from the survey's fossil material", recipe)
	}
}

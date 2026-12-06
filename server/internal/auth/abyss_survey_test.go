package auth

import (
	"errors"
	"testing"
)

func TestAbyssSurveyAndObsidianFloor(t *testing.T) {
	c := Character{Level: VoyageLevel, Tutorial: &TutorialProgress{PortoDiscovered: true, CoastSupplies: coastSuppliesDone, VoyageStage: 3}}
	p := *c.Tutorial
	var d TutorialDialogue
	if err := interactAbyssSurvey(&c, &p, &d, abyssScout, "abyss_start"); !errors.Is(err, ErrTutorialAction) {
		t.Fatal("a scout must not start the survey", err)
	}
	if err := interactAbyssSurvey(&c, &p, &d, abyssGuide, "abyss_start"); err != nil || view(p).AbyssObjective == "" {
		t.Fatal("guide did not start the survey", err)
	}
	if err := interactAbyssSurvey(&c, &p, &d, abyssScout, "abyss_report"); !errors.Is(err, ErrTutorialAction) {
		t.Fatal("accepted report without obsidian", err)
	}
	if c.add("deep_obsidian", abyssSamples) != abyssSamples {
		t.Fatal("obsidian item missing")
	}
	if err := interactAbyssSurvey(&c, &p, &d, abyssGuide, "abyss_report"); !errors.Is(err, ErrTutorialAction) {
		t.Fatal("accepted report outside the western survey post", err)
	}
	if err := interactAbyssSurvey(&c, &p, &d, abyssScout, "abyss_report"); err != nil || p.AbyssSurvey != abyssSurveyDone ||
		c.Quantity("deep_obsidian") != abyssSamples {
		t.Fatal("report failed or consumed the collected samples", err)
	}
	recipe, ok := BuildingRecipeByID("obsidian_floor")
	if !ok || recipe.Connection != "floor" || recipe.Level != 10 || recipe.Inputs[0].ItemID != "deep_obsidian" || recipe.Inputs[0].Quantity != abyssSamples {
		t.Fatal("floor recipe does not match the region's material", recipe)
	}
}

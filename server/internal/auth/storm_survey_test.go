package auth

import (
	"errors"
	"slices"
	"testing"
)

func TestStormSurveyAndChargedQuartzRecipe(t *testing.T) {
	c := Character{Level: VoyageLevel, Tutorial: &TutorialProgress{PortoDiscovered: true, CoastSupplies: coastSuppliesDone, VoyageStage: 3}}
	p := *c.Tutorial
	var dialogue TutorialDialogue
	if err := interactStormSurvey(&c, &p, &dialogue, "storm_start"); err != nil || view(p).StormObjective == "" {
		t.Fatal("survey failed to start", err)
	}
	if err := interactStormSurvey(&c, &p, &dialogue, "storm_report"); !errors.Is(err, ErrTutorialAction) {
		t.Fatal("accepted report without samples", err)
	}
	if c.add("charged_quartz", stormSamples) != stormSamples {
		t.Fatal("could not add quartz")
	}
	if err := interactStormSurvey(&c, &p, &dialogue, "storm_report"); err != nil || p.StormSurvey != stormSurveyDone || c.Quantity("charged_quartz") != stormSamples {
		t.Fatal("survey failed or removed samples", err)
	}
	base, found := RecipeByID("polished_quartz_t2")
	charged, ok := RecipeByID("charged_quartz_t2")
	if !ok || !found {
		t.Fatal("missing quartz recipe")
	}
	inputs := slices.Clone(base.Inputs)
	inputs[0].ItemID = "charged_quartz"
	if !slices.Equal(inputs, charged.Inputs) || base.Output != charged.Output || base.DurationMS != charged.DurationMS ||
		base.Station != charged.Station || base.Level != charged.Level || base.XP != charged.XP {
		t.Fatal("new lapidary recipe must preserve the quartz batch", base, charged)
	}
}

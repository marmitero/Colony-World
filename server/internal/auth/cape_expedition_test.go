package auth

import (
	"errors"
	"testing"
)

func TestCapeExpeditionAndVigilLantern(t *testing.T) {
	c := Character{Level: VoyageLevel, Tutorial: &TutorialProgress{PortoDiscovered: true, CoastSupplies: coastSuppliesDone, VoyageStage: 3}}
	p := *c.Tutorial
	var d TutorialDialogue
	if err := interactCapeExpedition(&c, &p, &d, "cape_start"); err != nil || view(p).CapeObjective == "" {
		t.Fatal("survivor did not start the expedition", err)
	}
	if err := interactCapeExpedition(&c, &p, &d, "cape_report"); !errors.Is(err, ErrTutorialAction) {
		t.Fatal("accepted report without the signature", err)
	}
	if c.add("storm_signature", 1) != 1 {
		t.Fatal("elite material missing")
	}
	if err := interactCapeExpedition(&c, &p, &d, "cape_report"); err != nil || p.CapeExpedition != capeRecorded || c.Quantity("storm_signature") != 1 {
		t.Fatal("expedition did not resolve or consumed the component", err)
	}
	if err := interactCapeExpedition(&c, &p, &d, "cape_report"); !errors.Is(err, ErrTutorialAction) {
		t.Fatal("accepted duplicate report", err)
	}
	recipe, ok := BuildingRecipeByID("vigil_lantern")
	if !ok || recipe.Level != 10 || len(recipe.Inputs) != 3 || recipe.Inputs[0] != (ItemStack{"storm_signature", 1}) {
		t.Fatal("missing decorative prestige recipe", recipe)
	}
}

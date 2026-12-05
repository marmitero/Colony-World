package auth

import (
	"errors"
	"testing"
)

func TestWatchArchiveAndRelief(t *testing.T) {
	c := Character{Level: VoyageLevel, Tutorial: &TutorialProgress{PortoDiscovered: true, CoastSupplies: coastSuppliesDone, VoyageStage: 3}}
	p := *c.Tutorial
	var d TutorialDialogue
	if err := interactWatchArchive(&c, &p, &d, "watch_start"); err != nil || view(p).WatchObjective == "" {
		t.Fatal("archive did not start", err)
	}
	if err := interactWatchArchive(&c, &p, &d, "watch_report"); !errors.Is(err, ErrTutorialAction) {
		t.Fatal("report without fragments accepted", err)
	}
	if c.add("watch_fragment", watchFragments) != watchFragments {
		t.Fatal("missing fragment item")
	}
	if err := interactWatchArchive(&c, &p, &d, "watch_report"); err != nil || p.WatchArchive != watchArchiveDone || c.Quantity("watch_fragment") != watchFragments {
		t.Fatal("report did not preserve fragments", err)
	}
	if r, ok := BuildingRecipeByID("watch_relief"); !ok || r.Inputs[0].ItemID != "watch_fragment" || r.Inputs[0].Quantity != watchFragments {
		t.Fatal("the relief must use fragments", r)
	}
}

package auth

import (
	"errors"
	"testing"
)

func TestRidgeRouteGuideAndScout(t *testing.T) {
	c := Character{Level: VoyageLevel, Tutorial: &TutorialProgress{PortoDiscovered: true, CoastSupplies: coastSuppliesDone, VoyageStage: 3}}
	p := *c.Tutorial
	var d TutorialDialogue

	if err := interactRidge(&c, &p, &d, ridgeScout, "ridge_start"); !errors.Is(err, ErrTutorialAction) {
		t.Fatal("Bento must not start the ascent", err)
	}
	if err := interactRidge(&c, &p, &d, ridgeGuide, "ridge_start"); err != nil || view(p).RidgeObjective == "" {
		t.Fatal("Celina did not start the ascent", err)
	}
	if err := interactRidge(&c, &p, &d, ridgeScout, "ridge_report"); !errors.Is(err, ErrTutorialAction) {
		t.Fatal("report without fibers accepted", err)
	}
	if c.add("meadow_fiber", ridgeSamples) != ridgeSamples {
		t.Fatal("could not seed fibers")
	}
	if err := interactRidge(&c, &p, &d, ridgeGuide, "ridge_report"); !errors.Is(err, ErrTutorialAction) {
		t.Fatal("report to the wrong NPC accepted", err)
	}
	if err := interactRidge(&c, &p, &d, ridgeScout, "ridge_report"); err != nil || p.RidgeRoute != ridgeDone {
		t.Fatal("Bento did not record the visit", err)
	}
	if c.Quantity("meadow_fiber") != ridgeSamples {
		t.Fatal("report consumed fibers")
	}
}

package auth

import "testing"

func TestAshRouteNPCAndOrder(t *testing.T) {
	p := initialTutorial(nil)
	d := TutorialDialogue{}
	if err := interactAshRoute(&p, &d, "encosta_vigia", "encosta_route_report"); err != ErrTutorialAction {
		t.Fatal("reported before accepting", err)
	}
	if err := interactAshRoute(&p, &d, "encosta_inspetora", "talk"); err != nil || len(d.Choices) != 1 {
		t.Fatal("mission choice missing", d, err)
	}
	if err := interactAshRoute(&p, &d, "encosta_inspetora", "encosta_route_accept"); err != nil ||
		p.AshRoute != ashRouteActive || view(p).AshObjective == "" {
		t.Fatal("mission not recorded in journal", p, err)
	}
	if err := interactAshRoute(&p, &d, "encosta_inspetora", "encosta_route_report"); err != ErrTutorialAction {
		t.Fatal("reported to wrong NPC", err)
	}
	if err := interactAshRoute(&p, &d, "encosta_vigia", "encosta_route_report"); err != nil ||
		p.AshRoute != ashRouteDone || view(p).AshObjective == "" {
		t.Fatal("mission not completed", p, err)
	}
	if err := interactAshRoute(&p, &d, "encosta_vigia", "encosta_route_report"); err != ErrTutorialAction {
		t.Fatal("mission completed twice", err)
	}
}

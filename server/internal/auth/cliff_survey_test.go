package auth

import (
	"errors"
	"testing"
)

func TestCliffSurveyRecordsSamplesAndPreservesSalt(t *testing.T) {
	c := Character{Level: VoyageLevel, Tutorial: &TutorialProgress{PortoDiscovered: true, CoastSupplies: coastSuppliesDone, VoyageStage: 3}}
	p := *c.Tutorial
	var d TutorialDialogue

	if err := interactCliffSurvey(&c, &p, &d, "cliff_survey_start"); err != nil || view(p).CliffObjective == "" {
		t.Fatal("survey failed to start", err)
	}
	if err := interactCliffSurvey(&c, &p, &d, "cliff_survey_report"); !errors.Is(err, ErrTutorialAction) {
		t.Fatal("report without samples accepted", err)
	}
	if c.add("rock_salt", cliffSamples) != cliffSamples {
		t.Fatal("could not seed salt")
	}
	if err := interactCliffSurvey(&c, &p, &d, "cliff_survey_report"); err != nil || p.CliffSurvey != cliffSurveyDone {
		t.Fatal("report not recorded", err)
	}
	if c.Quantity("rock_salt") != cliffSamples {
		t.Fatal("survey consumed samples")
	}
}

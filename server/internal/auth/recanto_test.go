package auth

import (
	"errors"
	"testing"
)

func TestRecantoSurvey(t *testing.T) {
	c := Character{}
	progress := initialTutorial(nil)
	reply := TutorialDialogue{}
	if err := interactRecanto(&c, &progress, &reply, "recanto_survey_show"); !errors.Is(err, ErrTutorialAction) {
		t.Fatal("accepted samples before accepting the quest", err)
	}
	if err := interactRecanto(&c, &progress, &reply, "recanto_survey_accept"); err != nil ||
		progress.RecantoSurvey != recantoSurveyActive || view(progress).RecantoObjective == "" {
		t.Fatal(progress, err)
	}
	if err := interactRecanto(&c, &progress, &reply, "recanto_survey_show"); err != nil ||
		progress.RecantoSurvey != recantoSurveyActive {
		t.Fatal("completed without samples", progress, err)
	}
	c.add("copper_ore", 1)
	c.add("meadow_clay", 1)
	if err := interactRecanto(&c, &progress, &reply, "recanto_survey_show"); err != nil ||
		progress.RecantoSurvey != recantoSurveyDone ||
		c.Quantity("copper_ore") != 1 || c.Quantity("meadow_clay") != 1 {
		t.Fatal("inspection must complete without consuming samples", progress, err)
	}
}

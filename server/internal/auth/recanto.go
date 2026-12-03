package auth

const (
	recantoSurveyActive = 1
	recantoSurveyDone   = 2
)

func interactRecanto(c *Character, progress *TutorialProgress, reply *TutorialDialogue, action string) error {
	switch action {
	case "talk":
	case "recanto_survey_accept":
		if progress.RecantoSurvey != 0 {
			return ErrTutorialAction
		}
		progress.RecantoSurvey = recantoSurveyActive
	case "recanto_survey_show":
		if progress.RecantoSurvey != recantoSurveyActive {
			return ErrTutorialAction
		}
		if c.Quantity("copper_ore") > 0 && c.Quantity("meadow_clay") > 0 {
			progress.RecantoSurvey = recantoSurveyDone
		}
	default:
		return ErrTutorialAction
	}
	switch progress.RecantoSurvey {
	case recantoSurveyActive:
		reply.Text = "Traga uma amostra de cobre e uma de argila para eu conferir. Você fica com as amostras."
		reply.Choices = append(reply.Choices, Choice{"recanto_survey_show", "Mostrar cobre e argila"})
	case recantoSurveyDone:
		reply.Text = "Amostras registradas. O cobre segue para as forjas, e a argila serve para produzir frascos com Bruna."
	default:
		reply.Text = "Posso ensinar você a reconhecer os materiais da nossa região."
		reply.Choices = append(reply.Choices, Choice{"recanto_survey_accept", "Aceitar Amostras do Recanto"})
	}
	return nil
}

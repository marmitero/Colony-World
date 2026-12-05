package auth

const (
	cliffSurveyActive = 1
	cliffSurveyDone   = 2
	cliffSamples      = 2
)

func interactCliffSurvey(c *Character, p *TutorialProgress, d *TutorialDialogue, action string) error {
	if !c.VoyageLicensed() {
		if action != "talk" {
			return ErrTutorialAction
		}
		d.Text = "Faço o registro de amostras das tripulações com Carta de Alto-Mar."
		return nil
	}
	switch action {
	case "talk":
		switch p.CliffSurvey {
		case 0:
			d.Text = "A água baixa deixa sal nos veios da enseada. Você pode conferir se os cristais voltaram a aparecer?"
			d.Choices = append(d.Choices, Choice{"cliff_survey_start", "Investigar os Veios da Maré"})
		case cliffSurveyActive:
			d.Text = "Desça pela trilha leste. É preciso uma picareta de ferro e Coletor no nível 10."
			if c.Quantity("rock_salt") >= cliffSamples {
				d.Choices = append(d.Choices, Choice{"cliff_survey_report", "Mostrar as duas amostras"})
			}
		case cliffSurveyDone:
			d.Text = "As amostras estão registradas. Se seguir os estandartes ao norte, Celina das Cordas conhece a subida da Escarpa."
		}
	case "cliff_survey_start":
		if p.CliffSurvey != 0 {
			return ErrTutorialAction
		}
		p.CliffSurvey = cliffSurveyActive
		d.Text = "Traga dois sais-gema para eu conferir. Os veios ficam na margem leste, onde os siris descem até a água."
	case "cliff_survey_report":
		if p.CliffSurvey != cliffSurveyActive || c.Quantity("rock_salt") < cliffSamples {
			return ErrTutorialAction
		}
		p.CliffSurvey = cliffSurveyDone
		d.Text = "O veio voltou a cristalizar. Vou registrar a localização. Pode ficar com o sal para a sua oficina."
	default:
		return ErrTutorialAction
	}
	return nil
}

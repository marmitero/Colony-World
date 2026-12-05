package auth

const (
	coralSurveyActive = 1
	coralSurveyDone   = 2
	coralSamples      = 3
)

func interactCoralSurvey(c *Character, p *TutorialProgress, d *TutorialDialogue, action string) error {
	if !c.VoyageLicensed() {
		if action != "talk" {
			return ErrTutorialAction
		}
		d.Text = "Registro as coletas das expedições com Carta de Alto-Mar."
		return nil
	}
	switch action {
	case "talk":
		switch p.CoralSurvey {
		case 0:
			d.Text = "Quero marcar onde o recife antigo virou pedra. As jazidas claras ficam nas prateleiras secas, acima das colônias cor-de-rosa."
			d.Choices = append(d.Choices, Choice{"coral_start", "Ajudar a mapear os terraços"})
		case coralSurveyActive:
			d.Text = "Preciso de três amostras. Use uma picareta de ferro com Coletor nível 10. No terraço abaixo do mirante há uma jazida fácil de alcançar."
			if c.Quantity("coral_fossil") >= coralSamples {
				d.Choices = append(d.Choices, Choice{"coral_report", "Mostrar as três amostras"})
			}
		case coralSurveyDone:
			d.Text = "O recife está no caderno. As amostras fossilizadas podem virar uma Lanterna de Coral para sua residência."
		}
	case "coral_start":
		if p.CoralSurvey != 0 {
			return ErrTutorialAction
		}
		p.CoralSurvey = coralSurveyActive
		d.Text = "Desça pela trilha leste e procure os depósitos claros, em terra firme."
	case "coral_report":
		if p.CoralSurvey != coralSurveyActive || c.Quantity("coral_fossil") < coralSamples {
			return ErrTutorialAction
		}
		p.CoralSurvey = coralSurveyDone
		d.Text = "As camadas confirmam que a maré alcançava esta altura. Marquei três jazidas no caderno. Pode ficar com suas amostras."
	default:
		return ErrTutorialAction
	}
	return nil
}

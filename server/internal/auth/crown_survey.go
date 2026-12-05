package auth

const (
	crownActive  = 1
	crownDone    = 2
	crownSamples = 2
)

func interactCrown(c *Character, p *TutorialProgress, d *TutorialDialogue, action string) error {
	if !c.VoyageLicensed() {
		if action != "talk" {
			return ErrTutorialAction
		}
		d.Text = "Só registro as amostras das expedições com Carta de Alto-Mar."
		return nil
	}

	switch action {
	case "talk":
		switch p.CrownSurvey {
		case 0:
			d.Text = "Os veios da encosta leste apareceram depois do último deslizamento. Preciso comparar as amostras com as marcas gravadas nas pedras do cume."
			d.Choices = append(d.Choices, Choice{"crown_start", "Investigar os Veios do Coração"})
		case crownActive:
			d.Text = "Os cristais ocres ficam no caminho do mirante leste. Use uma picareta de ferro com Coletor nível 10."
			if c.Quantity("crown_ore") >= crownSamples {
				d.Choices = append(d.Choices, Choice{"crown_report", "Mostrar as duas amostras"})
			}
		case crownDone:
			d.Text = "Os veios estão registrados. O minério ainda rende ferro na forja de Tovan. A trilha sul desce até o Pouso da Vigia."
		}
	case "crown_start":
		if p.CrownSurvey != 0 {
			return ErrTutorialAction
		}
		p.CrownSurvey = crownActive
		d.Text = "Mostre duas amostras do minério quando voltar ao Marco do Cume. Cuidado com os guardiões entre os veios."
	case "crown_report":
		if p.CrownSurvey != crownActive || c.Quantity("crown_ore") < crownSamples {
			return ErrTutorialAction
		}
		p.CrownSurvey = crownDone
		d.Text = "A cor confere com as anotações gravadas aqui. Registrei sua passagem. Pode levar o minério para a forja."
	default:
		return ErrTutorialAction
	}
	return nil
}

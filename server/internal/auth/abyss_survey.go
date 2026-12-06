package auth

const (
	abyssGuide        = "vale_abismo_tomas"
	abyssScout        = "vale_abismo_lia"
	abyssSurveyActive = 1
	abyssSurveyDone   = 2
	abyssSamples      = 3
)

func interactAbyssSurvey(c *Character, p *TutorialProgress, d *TutorialDialogue, npc, action string) error {
	if !c.VoyageLicensed() {
		if action != "talk" {
			return ErrTutorialAction
		}
		d.Text = "A equipe de sondagem credencia exploradores com Carta de Alto-Mar."
		return nil
	}

	switch action {
	case "talk":
		if p.AbyssSurvey == abyssSurveyDone {
			d.Text = "A sondagem está registrada. O trecho entre as estacas continua acessível pelos dois lados da caldeira."
		} else if npc == abyssGuide && p.AbyssSurvey == 0 {
			d.Text = "Lia levou a sonda até a outra ponta. Precisamos de amostras dos veios profundos para comparar com o material que ela encontrou."
			d.Choices = append(d.Choices, Choice{"abyss_start", "Aceitar a sondagem do vale"})
		} else if npc == abyssGuide {
			d.Text = "Use uma picareta de ferro e Coletor nível 10. Leve três amostras até Lia, na Última Sonda."
		} else if p.AbyssSurvey == abyssSurveyActive {
			d.Text = "Com três amostras das outras fraturas, posso confirmar de onde vem a obsidiana."
			if c.Quantity("deep_obsidian") >= abyssSamples {
				d.Choices = append(d.Choices, Choice{"abyss_report", "Mostrar as três amostras a Lia"})
			}
		} else {
			d.Text = "Tomás coordena a sondagem no Abrigo da Descida."
		}
	case "abyss_start":
		if npc != abyssGuide || p.AbyssSurvey != 0 {
			return ErrTutorialAction
		}
		p.AbyssSurvey = abyssSurveyActive
		d.Text = "A trilha principal segue pelo fundo da caldeira. Procure os cristais escuros e encontre Lia no marco a oeste."
	case "abyss_report":
		if npc != abyssScout || p.AbyssSurvey != abyssSurveyActive || c.Quantity("deep_obsidian") < abyssSamples {
			return ErrTutorialAction
		}
		p.AbyssSurvey = abyssSurveyDone
		d.Text = "As amostras conferem. Registrei sua passagem. Pode levar a obsidiana para revestir o piso da sua residência."
	default:
		return ErrTutorialAction
	}
	return nil
}

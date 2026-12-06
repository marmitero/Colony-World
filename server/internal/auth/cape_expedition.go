package auth

const (
	capeSurvivor  = "ponta_tempestade_ines"
	capeSearching = 1
	capeRecorded  = 2
)

func interactCapeExpedition(c *Character, p *TutorialProgress, d *TutorialDialogue, action string) error {
	if !c.VoyageLicensed() {
		if action != "talk" {
			return ErrTutorialAction
		}
		d.Text = "Preciso que a próxima expedição leve a Carta de Alto-Mar. Já perdemos um navio nestas águas."
		return nil
	}

	switch action {
	case "talk":
		switch p.CapeExpedition {
		case 0:
			d.Text = "A última lanterna se partiu. O Regente guarda a peça que gravamos antes da partida. Traga a assinatura e saberei quem chegou ao farol."
			d.Choices = append(d.Choices, Choice{"cape_start", "Procurar a expedição no farol"})
		case capeSearching:
			d.Text = "Quando o chão acender, saia do círculo antes da descarga. Traga a assinatura daquele que guarda o farol."
			if c.Quantity("storm_signature") > 0 {
				d.Choices = append(d.Choices, Choice{"cape_report", "Mostrar a assinatura a Inês"})
			}
		case capeRecorded:
			d.Text = "Reconheço a gravação de cada tripulante. Agora seus nomes podem voltar à costa."
		}
	case "cape_start":
		if p.CapeExpedition != 0 {
			return ErrTutorialAction
		}
		p.CapeExpedition = capeSearching
		d.Text = "O Beiral das Velas contorna o pátio. Você pode usá-lo para observar o Regente junto ao Farol Quebrado."
	case "cape_report":
		if p.CapeExpedition != capeSearching || c.Quantity("storm_signature") < 1 {
			return ErrTutorialAction
		}
		p.CapeExpedition = capeRecorded
		d.Text = "É a nossa assinatura. Vou enviar o relato ao Farol da Vigília. Fique com a peça: ainda pode acender uma lanterna."
	default:
		return ErrTutorialAction
	}
	return nil
}

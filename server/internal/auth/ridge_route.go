package auth

const (
	ridgeGuide   = "escarpa_vento_celina"
	ridgeScout   = "escarpa_vento_bento"
	ridgeActive  = 1
	ridgeDone    = 2
	ridgeSamples = 3
)

func interactRidge(c *Character, p *TutorialProgress, d *TutorialDialogue, npc, action string) error {
	if !c.VoyageLicensed() {
		if action != "talk" {
			return ErrTutorialAction
		}
		d.Text = "Só posso registrar batedores com Carta de Alto-Mar."
		return nil
	}

	switch action {
	case "talk":
		if p.RidgeRoute == ridgeDone {
			d.Text = "A trilha está registrada. O caminho da crista passa pelo lado sul da torre."
		} else if npc == ridgeGuide && p.RidgeRoute == 0 {
			d.Text = "As rajadas arrancaram as cordas da subida. Quero saber se as fibras da escarpa prestam para substituí-las."
			d.Choices = append(d.Choices, Choice{"ridge_start", "Ajudar Celina a preparar a subida"})
		} else if npc == ridgeGuide {
			d.Text = "A trilha à direita leva aos terraços. Colha três fibras à mão e mostre-as a Bento na Torre Caída."
		} else if p.RidgeRoute == ridgeActive {
			d.Text = "A entrada pela brecha ainda está firme. Posso registrar a subida assim que vir as três amostras de fibra."
			if c.Quantity("meadow_fiber") >= ridgeSamples {
				d.Choices = append(d.Choices, Choice{"ridge_report", "Mostrar as três fibras a Bento"})
			}
		} else {
			d.Text = "Celina organiza a subida a partir do Abrigo das Cordas, na base da escarpa."
		}
	case "ridge_start":
		if npc != ridgeGuide || p.RidgeRoute != 0 {
			return ErrTutorialAction
		}
		p.RidgeRoute = ridgeActive
		d.Text = "Encontre três fibras nos terraços. Bento está depois da brecha oeste da Torre Caída."
	case "ridge_report":
		if npc != ridgeScout || p.RidgeRoute != ridgeActive || c.Quantity("meadow_fiber") < ridgeSamples {
			return ErrTutorialAction
		}
		p.RidgeRoute = ridgeDone
		d.Text = "As fibras aguentam. Vou anotar as amostras e sua chegada à torre. Pode levar o material para a oficina."
	default:
		return ErrTutorialAction
	}
	return nil
}

package auth

const (
	salvageActive = 1
	salvageDone   = 2
	salvageLogs   = 3
)

func interactSalvage(c *Character, p *TutorialProgress, d *TutorialDialogue, action string) error {
	if !c.VoyageLicensed() {
		if action != "talk" {
			return ErrTutorialAction
		}
		d.Text = "As buscas pelos destroços ficam a cargo de tripulações com Carta de Alto-Mar."
		return nil
	}
	switch action {
	case "talk":
		switch p.SalvageStage {
		case 0:
			d.Text = "Preciso saber quanta madeira aproveitável a maré trouxe. Os melhores destroços estão na enseada sul."
			d.Choices = append(d.Choices, Choice{"salvage_start", "Ajudar no resgate"})
		case salvageActive:
			d.Text = "Mostre-me três troncos. Procure as balsas encalhadas ao sul e esteja atento aos outros exploradores."
			if c.Quantity("pine_log") >= salvageLogs {
				d.Choices = append(d.Choices, Choice{"salvage_report", "Mostrar os três troncos"})
			}
		case salvageDone:
			d.Text = "Seu nome está no registro do abrigo. A vigia dos destroços, a oeste, enxerga a enseada inteira."
		}
	case "salvage_start":
		if p.SalvageStage != 0 {
			return ErrTutorialAction
		}
		p.SalvageStage = salvageActive
		d.Text = "Procure madeira de naufrágio ao redor das balsas. Você pode usar um machado comum."
	case "salvage_report":
		if p.SalvageStage != salvageActive || c.Quantity("pine_log") < salvageLogs {
			return ErrTutorialAction
		}
		p.SalvageStage = salvageDone
		d.Text = "Madeira firme. Vou registrar onde a maré deixou as balsas. Pode levar os troncos para a sua oficina."
	default:
		return ErrTutorialAction
	}
	return nil
}

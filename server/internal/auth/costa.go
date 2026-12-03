package auth

const (
	coastSuppliesActive = 1
	coastSuppliesDone   = 2
)

func interactCoast(c *Character, p *TutorialProgress, d *TutorialDialogue, npc, action string) error {
	switch action {
	case "talk":
		switch {
		case npc == "porto_intendente" && !p.PortoDiscovered:
			d.Choices = append(d.Choices, Choice{"porto_register", "Registrar Porto Junco"})
		case npc == "varzea_barqueiro" && p.CoastSupplies == 0:
			d.Choices = append(d.Choices, Choice{"coast_supplies_accept", "Aceitar Provisões do Junco"})
		case npc == "porto_cozinheiro" && p.CoastSupplies == coastSuppliesActive:
			d.Choices = append(d.Choices, Choice{"coast_supplies_show", "Mostrar as provisões"})
		}
	case "porto_register":
		if npc != "porto_intendente" || p.PortoDiscovered {
			return ErrTutorialAction
		}
		p.PortoDiscovered = true
		d.Text = "Chegada registrada. Se cair durante a expedição pelo sudoeste, você poderá renascer na praça de Porto Junco."
	case "coast_supplies_accept":
		if npc != "varzea_barqueiro" || p.CoastSupplies != 0 {
			return ErrTutorialAction
		}
		p.CoastSupplies = coastSuppliesActive
		d.Text = "Lauro precisa conhecer os produtos da Várzea. Leve dois peixes e duas ervas até a Cozinha do Cais."
	case "coast_supplies_show":
		if npc != "porto_cozinheiro" || p.CoastSupplies != coastSuppliesActive {
			return ErrTutorialAction
		}
		if c.Quantity("tide_fish") < 2 || c.Quantity("dew_herb") < 2 {
			d.Text = "Traga dois peixes e duas ervas do orvalho. Você pode usar os peixes para preparar caldo nesta cozinha."
			d.Choices = append(d.Choices, Choice{"coast_supplies_show", "Mostrar as provisões"})
			return nil
		}
		p.CoastSupplies = coastSuppliesDone
		d.Text = "Provisões conferidas. Fique com elas. Para cada caldo, a cozinha usa um peixe e uma porção de água."
	default:
		return ErrTutorialAction
	}
	return nil
}

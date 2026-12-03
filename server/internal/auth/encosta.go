package auth

const (
	ashRouteActive = 1
	ashRouteDone   = 2
)

func interactAshRoute(p *TutorialProgress, d *TutorialDialogue, npc, action string) error {
	switch action {
	case "talk":
		if npc == "encosta_inspetora" && p.AshRoute == 0 {
			d.Text = "Siga a estrada da Encosta até a vigia e confirme com Narael se há movimentação no portão."
			d.Choices = append(d.Choices, Choice{"encosta_route_accept", "Aceitar Ronda das Brasas"})
		}
		if npc == "encosta_vigia" && p.AshRoute == ashRouteActive {
			d.Choices = append(d.Choices, Choice{"encosta_route_report", "Registrar a ronda"})
		}
	case "encosta_route_accept":
		if npc != "encosta_inspetora" || p.AshRoute != 0 {
			return ErrTutorialAction
		}
		p.AshRoute = ashRouteActive
		d.Text = "Narael está na vigia a oeste, deste lado do arco."
	case "encosta_route_report":
		if npc != "encosta_vigia" || p.AshRoute != ashRouteActive {
			return ErrTutorialAction
		}
		p.AshRoute = ashRouteDone
		d.Text = "Ronda registrada. O combate entre jogadores começa do outro lado da divisa."
	default:
		return ErrTutorialAction
	}
	return nil
}

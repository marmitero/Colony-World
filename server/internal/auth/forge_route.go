package auth

func isForgeRouteNPC(id string) bool {
	switch id {
	case "corredor_capataz", "baixio_guarda", "forja_corretor", "forja_cartografo", "forja_mestra":
		return true
	}
	return false
}

func forgeObjective(stage int) string {
	switch stage {
	case 1:
		return "Encontre Rute no Baixio e reconheça a ponte."
	case 2:
		return "Entregue 2 unidades de trigo a Caio, no mercado de Forjaponte."
	case 3:
		return "Registre sua chegada com Dário, o cartógrafo."
	case 4:
		return "Converse com Bruna para conhecer o refino da cidade."
	case 5:
		return "Estrada da Ferraria concluída. O retorno seguro de Forjaponte está registrado."
	}
	return "Converse com Bento no Corredor do Prado."
}

func interactForgeRoute(c *Character, p *TutorialProgress, d *TutorialDialogue, npc, action string) error {
	if action == "forge_deliver" {
		if npc != "forja_corretor" || p.ForgeRoute != 2 {
			return ErrTutorialAction
		}
		if !c.remove("wheat", 2) {
			d.Text = "Traga duas unidades de trigo. A fazenda do Prado tem pontos de coleta."
			d.Choices = append(d.Choices, Choice{"forge_deliver", "Entregar 2 trigos"})
			return nil
		}
		p.ForgeRoute = 3
		d.Text = "Provisões entregues. Dário pode registrar sua chegada."
		return nil
	}
	if npc == "forja_mestra" && p.ForgeRoute >= 5 {
		return interactEconomy(p, d, action)
	}
	if action != "talk" {
		return ErrTutorialAction
	}
	switch {
	case p.ForgeRoute == 0 && npc == "corredor_capataz":
		p.ForgeRoute = 1
	case p.ForgeRoute == 1 && npc == "baixio_guarda":
		p.ForgeRoute = 2
	case p.ForgeRoute == 2 && npc == "forja_corretor":
		d.Choices = append(d.Choices, Choice{"forge_deliver", "Entregar 2 trigos"})
	case p.ForgeRoute == 3 && npc == "forja_cartografo":
		p.ForgeRoute = 4
	case p.ForgeRoute == 4 && npc == "forja_mestra":
		p.ForgeRoute = 5
		return interactEconomy(p, d, action)
	}
	d.Text = forgeObjective(p.ForgeRoute)
	if npc == "forja_corretor" && p.ForgeRoute >= 5 {
		d.Text = "As ordens daqui também aparecem no mercado de Oren, em Bravamar. Anuncie embalagens, frascos ou provisões. Nas compras, retire o pedido na seção Custódia."
	}
	return nil
}

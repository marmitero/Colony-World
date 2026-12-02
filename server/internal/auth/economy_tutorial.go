package auth

const (
	economyBakeBread = 1
	economyEatBread  = 2
	economyDone      = 3
)

func economyObjective(p TutorialProgress) string {
	switch p.EconomyStep {
	case economyBakeBread:
		return "Colha trigo e fibra no Prado. Faça embalagens com Bruna ou compre no mercado de Caio ou Oren. Depois prepare pão de viagem com Nilo em Bravamar."
	case economyEatBread:
		return "Use um pão de viagem no inventário para concluir a lição."
	case economyDone:
		return "Lição concluída. No nível 10 de Coleta, Bruna produz frascos de argila. No nível 10 de Preparo, Nilo usa esses frascos na infusão de mel."
	}
	return "Converse com Bruna em Forjaponte após concluir a Estrada da Ferraria."
}

func economyFocusLabel(focus string) string {
	switch focus {
	case "bread":
		return "Panificação"
	case "infusion":
		return "Infusões"
	}
	return ""
}

func interactEconomy(p *TutorialProgress, d *TutorialDialogue, action string) error {
	if p.ForgeRoute < 5 {
		return ErrTutorialAction
	}
	switch action {
	case "economy_focus_bread":
		p.EconomyFocus = "bread"
	case "economy_focus_infusion":
		p.EconomyFocus = "infusion"
	case "talk":
	default:
		return ErrTutorialAction
	}
	if action != "talk" && p.EconomyStep == 0 {
		p.EconomyStep = economyBakeBread
	}
	d.Text = "Escolha uma especialização de Preparo. Ela dá +10% de XP na receita correspondente e pode ser trocada aqui."
	if label := economyFocusLabel(p.EconomyFocus); label != "" {
		d.Text += " Especialização ativa: " + label + ". " + economyObjective(*p)
	}
	if p.EconomyFocus != "bread" {
		d.Choices = append(d.Choices, Choice{"economy_focus_bread", "Panificação · +10% XP em pão de viagem"})
	}
	if p.EconomyFocus != "infusion" {
		d.Choices = append(d.Choices, Choice{"economy_focus_infusion", "Infusões · +10% XP em infusão de mel"})
	}
	return nil
}

func (c *Character) advanceEconomy(expected int) {
	if c.Tutorial == nil || c.Tutorial.EconomyStep != expected {
		return
	}
	p := initialTutorial(c.Tutorial)
	p.EconomyStep++
	c.Tutorial = &p
}

func (c Character) economyRecipeXP(recipe string, xp int) int {
	if c.Tutorial == nil {
		return xp
	}
	focus := c.Tutorial.EconomyFocus
	if (focus == "bread" && recipe == "travel_bread") || (focus == "infusion" && recipe == "honey_infusion") {
		return xp + xp/10
	}
	return xp
}

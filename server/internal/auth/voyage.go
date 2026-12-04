package auth

const VoyageLevel = 45

func (c Character) VoyageLicensed() bool {
	return c.Level >= VoyageLevel && c.Tutorial != nil && c.Tutorial.VoyageStage == 3 && c.Tutorial.PortoDiscovered && c.Tutorial.CoastSupplies == coastSuppliesDone
}

// PrepareVoyageTest is used by the opt-in local development command and QA fixtures.
func (s *Service) PrepareVoyageTest(token, id string) (Character, error) {
	return s.mutateProgress(token, id, func(c *Character, p *Progression) error {
		if c.Level < VoyageLevel {
			p.Points += 5 * (VoyageLevel - c.Level)
			c.Level = VoyageLevel
		}
		progress := initialTutorial(c.Tutorial)
		progress.PortoDiscovered = true
		progress.CoastSupplies = coastSuppliesDone
		progress.VoyageStage = 3
		c.Tutorial = &progress
		return nil
	})
}

func interactVoyage(c *Character, p *TutorialProgress, d *TutorialDialogue, npc, action string) error {
	if npc == "farol_mestre" {
		if !c.VoyageLicensed() {
			return ErrTutorialAction
		}
		if action == "talk" {
			if !p.IslandDiscovered {
				d.Choices = append(d.Choices, Choice{"voyage_arrival", "Registrar chegada ao Farol"})
			}
			return nil
		}
		if action != "voyage_arrival" || p.IslandDiscovered {
			return ErrTutorialAction
		}
		p.IslandDiscovered = true
		d.Text = "Seu nome entrou no livro do Farol. A praça do porto agora é seu ponto de retorno nesta ilha."
		return nil
	}
	if c.Level < VoyageLevel || !p.PortoDiscovered || p.CoastSupplies != coastSuppliesDone {
		if action != "talk" {
			return ErrTutorialAction
		}
		if npc == "porto_estaleira" {
			d.Text = "O bote costeiro continua à disposição no cais. A carta de alto-mar exige nível 45, o registro de Porto Junco e a missão Provisões do Junco concluída."
		}
		return nil
	}
	npcForStage := [3]string{"porto_estaleira", "costa_guia", "porto_estaleira"}
	actionForStage := [3]string{"voyage_start", "voyage_tides", "voyage_permit"}
	labelForStage := [3]string{"Aceitar Carta de Alto-Mar", "Conferir as marcas de maré", "Receber a licença naval"}
	textForStage := [3]string{"Délia, na Costa das Marés, conhece os canais seguros. Leve a carta a ela.", "Marquei as águas profundas e o acesso ao farol. Volte a Mélia com a carta.", "A licença está registrada. No cais, reserve o barco e aparelhe-o para a travessia."}
	stage := p.VoyageStage
	if stage < 0 || stage > 3 {
		return ErrTutorialAction
	}
	if action == "talk" {
		if stage < 3 && npc == npcForStage[stage] {
			d.Choices = append(d.Choices, Choice{actionForStage[stage], labelForStage[stage]})
		}
		return nil
	}
	if stage >= 3 || npc != npcForStage[stage] || action != actionForStage[stage] {
		return ErrTutorialAction
	}
	p.VoyageStage++
	d.Text = textForStage[stage]
	return nil
}

package auth

const (
	cedarSurveyActive = iota + 1
	cedarSurveyObserved
	cedarSurveyDone
)

func interactSoutheast(p *TutorialProgress, d *TutorialDialogue, npc, action string) error {
	switch action {
	case "talk":
		switch {
		case npc == "mata_guarda" && p.CedarSurvey == 0:
			d.Choices = append(d.Choices, Choice{"cedar_survey_accept", "Aceitar Marcos da Vigília"})
		case npc == "vigilia_intendente" && !p.VigiliaDiscovered:
			d.Choices = append(d.Choices, Choice{"vigilia_register", "Registrar Vigília Alta"})
		case npc == "cedros_pesquisadora" && p.CedarSurvey == cedarSurveyActive:
			d.Choices = append(d.Choices, Choice{"cedar_survey_observe", "Registrar a observação"})
		case npc == "vigilia_expedicao" && p.CedarSurvey == cedarSurveyObserved:
			d.Choices = append(d.Choices, Choice{"cedar_survey_report", "Entregar o relato de Íris"})
		}
	case "vigilia_register":
		if npc != "vigilia_intendente" || p.VigiliaDiscovered {
			return ErrTutorialAction
		}
		p.VigiliaDiscovered = true
		d.Text = "Chegada registrada. Se cair no sudeste, seu ponto de retorno será a praça de Vigília Alta."
	case "cedar_survey_accept":
		if npc != "mata_guarda" || p.CedarSurvey != 0 {
			return ErrTutorialAction
		}
		p.CedarSurvey = cedarSurveyActive
		d.Text = "Procure Íris no observatório e confirme se ela voltou a enxergar os marcos da estrada."
	case "cedar_survey_observe":
		if npc != "cedros_pesquisadora" || p.CedarSurvey != cedarSurveyActive {
			return ErrTutorialAction
		}
		p.CedarSurvey = cedarSurveyObserved
		d.Text = "Os marcos estão visíveis do observatório. Leve a confirmação a Rui, no Posto de Expedições."
	case "cedar_survey_report":
		if npc != "vigilia_expedicao" || p.CedarSurvey != cedarSurveyObserved {
			return ErrTutorialAction
		}
		p.CedarSurvey = cedarSurveyDone
		d.Text = "Relato arquivado. Agora podemos orientar as próximas equipes pelo caminho dos Cedros."
	default:
		return ErrTutorialAction
	}
	return nil
}

package auth

const (
	stormSurveyActive = 1
	stormSurveyDone   = 2
	stormSamples      = 3
)

func interactStormSurvey(c *Character, p *TutorialProgress, d *TutorialDialogue, action string) error {
	if !c.VoyageLicensed() {
		if action != "talk" {
			return ErrTutorialAction
		}
		d.Text = "As inspeções são registradas no nome de uma expedição com Carta de Alto-Mar."
		return nil
	}
	switch action {
	case "talk":
		switch p.StormSurvey {
		case 0:
			d.Text = "A última trovoada abriu fendas nas prateleiras. Preciso comparar o quartzo das fraturas antes de refazer a sinalização."
			d.Choices = append(d.Choices, Choice{"storm_start", "Ajudar na inspeção dos arcos"})
		case stormSurveyActive:
			d.Text = "Traga três amostras tiradas dos veios lilases nas falésias. Use uma picareta de ferro com Coletor nível 10."
			if c.Quantity("charged_quartz") >= stormSamples {
				d.Choices = append(d.Choices, Choice{"storm_report", "Mostrar as três amostras"})
			}
		case stormSurveyDone:
			d.Text = "As fraturas estão no relatório. Ester, em Vigília Alta, sabe lapidar as amostras que você trouxe."
		}
	case "storm_start":
		if p.StormSurvey != 0 {
			return ErrTutorialAction
		}
		p.StormSurvey = stormSurveyActive
		d.Text = "Procure o primeiro veio no lado leste da subida. Outros aparecem perto do arco e na prateleira oeste."
	case "storm_report":
		if p.StormSurvey != stormSurveyActive || c.Quantity("charged_quartz") < stormSamples {
			return ErrTutorialAction
		}
		p.StormSurvey = stormSurveyDone
		d.Text = "A cor segue a direção da fratura. Registrei suas observações. Pode levar o quartzo para a lapidária."
	default:
		return ErrTutorialAction
	}
	return nil
}

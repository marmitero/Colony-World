package auth

const (
	watchArchiveActive = 1
	watchArchiveDone   = 2
	watchFragments     = 3
)

func interactWatchArchive(c *Character, p *TutorialProgress, d *TutorialDialogue, action string) error {
	if !c.VoyageLicensed() {
		if action != "talk" {
			return ErrTutorialAction
		}
		d.Text = "As escavações estão abertas às expedições com Carta de Alto-Mar."
		return nil
	}
	switch action {
	case "talk":
		switch p.WatchArchive {
		case 0:
			d.Text = "A fortificação antiga avisava o cais quando uma embarcação cruzava as falésias. Encontrei parte do relato gravado nas pedras."
			d.Choices = append(d.Choices, Choice{"watch_start", "Pesquisar o relato da vigia"})
		case watchArchiveActive:
			d.Text = "As pedras com inscrições claras podem ser recolhidas à mão. Procure três fragmentos no pátio ou na galeria leste."
			if c.Quantity("watch_fragment") >= watchFragments {
				d.Choices = append(d.Choices, Choice{"watch_report", "Mostrar os três fragmentos"})
			}
		case watchArchiveDone:
			d.Text = "O texto fala dos sinais do sino. Seus fragmentos servem para montar uma estela na residência. Pela brecha norte, a trilha sobe à Coroa."
		}
	case "watch_start":
		if p.WatchArchive != 0 {
			return ErrTutorialAction
		}
		p.WatchArchive = watchArchiveActive
		d.Text = "Cruze a entrada do pátio. As sentinelas ainda rondam os muros, e os espectros aparecem perto das inscrições."
	case "watch_report":
		if p.WatchArchive != watchArchiveActive || c.Quantity("watch_fragment") < watchFragments {
			return ErrTutorialAction
		}
		p.WatchArchive = watchArchiveDone
		d.Text = "Três partes do mesmo aviso. Vou copiar as inscrições para o arquivo do Farol. Você pode ficar com os fragmentos."
	default:
		return ErrTutorialAction
	}
	return nil
}

package auth

import (
	"errors"
	"reflect"
	"slices"
)

var ErrTutorialAction = errors.New("invalid tutorial action")

type TutorialProgress struct {
	CapeExpedition    int      `json:"cape_expedition,omitempty"`
	AbyssSurvey       int      `json:"abyss_survey,omitempty"`
	StormSurvey       int      `json:"storm_survey,omitempty"`
	CoralSurvey       int      `json:"coral_survey,omitempty"`
	WatchArchive      int      `json:"watch_archive,omitempty"`
	CrownSurvey       int      `json:"crown_survey,omitempty"`
	RidgeRoute        int      `json:"ridge_route,omitempty"`
	CliffSurvey       int      `json:"cliff_survey,omitempty`
	SalvageStage      int      `json:"salvage_stage,omitempty"`
	VoyageStage       int      `json:"voyage_stage,omitempty"`
	IslandDiscovered  bool     `json:"island_discovered,omitempty"`
	VigiliaDiscovered bool     `json:"vigilia_discovered,omitempty"`
	CedarSurvey       int      `json:"cedar_survey,omitempty"`
	PortoDiscovered   bool     `json:"porto_discovered,omitempty"`
	CoastSupplies     int      `json:"coast_supplies,omitempty"`
	AshRoute          int      `json:"ash_route,omitempty"`
	RecantoSurvey     int      `json:"recanto_survey,omitempty"`
	EconomyFocus      string   `json:"economy_focus,omitempty"`
	EconomyStep       int      `json:"economy_step,omitempty"`
	ForgeRoute        int      `json:"forge_route,omitempty"`
	Phase             string   `json:"phase"`
	ResumePhase       string   `json:"resume_phase,omitempty"`
	Visits            []string `json:"visits"`
	LandDeedUnlocked  bool     `json:"land_deed_unlocked"`
}
type QuestView struct {
	CapeObjective    string           `json:"cape_objective,omitempty"`
	AbyssObjective   string           `json:"abyss_objective,omitempty"`
	StormObjective   string           `json:"storm_objective,omitempty"`
	CoralObjective   string           `json:"coral_objective,omitempty"`
	WatchObjective   string           `json:"watch_objective,omitempty"`
	CrownObjective   string           `json:"crown_objective,omitempty"`
	RidgeObjective   string           `json:"ridge_objective,omitempty"`
	CliffObjective   string           `json:"cliff_objective,omitempty`
	SalvageObjective string           `json:"salvage_objective,omitempty"`
	VoyageObjective  string           `json:"voyage_objective,omitempty"`
	CedarObjective   string           `json:"cedar_objective,omitempty"`
	CoastObjective   string           `json:"coast_objective,omitempty"`
	AshObjective     string           `json:"ash_objective,omitempty"`
	RecantoObjective string           `json:"recanto_objective,omitempty"`
	EconomyObjective string           `json:"economy_objective,omitempty"`
	EconomyFocus     string           `json:"economy_focus,omitempty"`
	ForgeObjective   string           `json:"forge_objective,omitempty"`
	Progress         TutorialProgress `json:"progress"`
	Title            string           `json:"title"`
	Objective        string           `json:"objective"`
	Targets          []string         `json:"targets"`
	Completed        int              `json:"completed"`
	Total            int              `json:"total"`
}
type Choice struct {
	Action string `json:"action"`
	Label  string `json:"label"`
}
type TutorialDialogue struct {
	Quest   QuestView `json:"quest"`
	Text    string    `json:"text"`
	Choices []Choice  `json:"choices"`
}

var professions = []string{"kael", "dara", "nilo", "tovan", "oren", "nara"}

func initialTutorial(p *TutorialProgress) TutorialProgress {
	if p == nil {
		return TutorialProgress{Phase: "not_started", Visits: []string{}}
	}
	v := *p
	v.Visits = append([]string{}, p.Visits...)
	return v
}
func view(p TutorialProgress) QuestView {
	q := QuestView{Progress: p, Targets: []string{}, Total: 3}
	switch p.Phase {
	case "not_started":
		q.Title = "Chegada a Bravamar"
		q.Objective = "Converse com Maia, no pavilhão ao norte da praça."
		q.Targets = []string{"maia"}
	case "arrival_visit":
		q.Title = "Chegada a Bravamar"
		q.Objective = "Converse com Oren, no mercado."
		q.Targets = []string{"oren"}
	case "arrival_return":
		q.Title = "Chegada a Bravamar"
		q.Objective = "Volte a Maia para registrar sua chegada."
		q.Targets = []string{"maia"}
	case "orientation_offer":
		q.Completed = 1
		q.Title = "Os seis caminhos"
		q.Objective = "Converse com Maia para aceitar a apresentação dos ofícios."
		q.Targets = []string{"maia"}
	case "orientation_visits":
		q.Completed = 1
		q.Title = "Os seis caminhos"
		q.Objective = "Conheça Kael, Dara, Nilo, Tovan, Oren e Nara (em qualquer ordem)."
		for _, id := range professions {
			if !slices.Contains(p.Visits, id) {
				q.Targets = append(q.Targets, id)
			}
		}
	case "orientation_return":
		q.Completed = 1
		q.Title = "Os seis caminhos"
		q.Objective = "Retorne a Maia após conhecer os seis ofícios."
		q.Targets = []string{"maia"}
	case "routes_offer":
		q.Completed = 2
		q.Title = "Além dos portões"
		q.Objective = "Converse com Maia para aceitar a orientação de viagem."
		q.Targets = []string{"maia"}
	case "routes_visit":
		q.Completed = 2
		q.Title = "Além dos portões"
		q.Objective = "Converse com Varo, na casa de viagens."
		q.Targets = []string{"varo"}
	case "routes_return":
		q.Completed = 2
		q.Title = "Além dos portões"
		q.Objective = "Volte a Maia para concluir a orientação."
		q.Targets = []string{"maia"}
	case "complete":
		q.Completed = 3
		q.Title = "Tutorial concluído"
		q.Objective = "Você está livre para explorar Bravamar. Próximas regiões serão liberadas depois."
	case "paused":
		q.Title = "Tutorial pausado"
		q.Objective = "Explore livremente. Converse com Maia para retomar."
		q.Targets = []string{"maia"}
		if p.ResumePhase != "paused" {
			q.Completed = view(TutorialProgress{Phase: p.ResumePhase, Visits: p.Visits}).Completed
		}
	}
	if p.ForgeRoute > 0 {
		q.ForgeObjective = forgeObjective(p.ForgeRoute)
	}
	if p.ForgeRoute >= 5 {
		q.EconomyObjective = economyObjective(p)
		q.EconomyFocus = economyFocusLabel(p.EconomyFocus)
	}
	switch p.RecantoSurvey {
	case recantoSurveyActive:
		q.RecantoObjective = "Mostre a Iria uma amostra de cobre e uma de argila. A Mina Rasa fica ao norte, e o Barreiro ao sul."
	case recantoSurveyDone:
		q.RecantoObjective = "Iria registrou as amostras de cobre e argila."
	}
	switch p.AshRoute {
	case ashRouteActive:
		q.AshObjective = "Siga pela estrada da Encosta e fale com Narael na vigia, antes da Muralha Rubra."
	case ashRouteDone:
		q.AshObjective = "Narael registrou a ronda na fronteira."
	}
	switch p.CoastSupplies {
	case coastSuppliesActive:
		q.CoastObjective = "Mostre a Lauro, em Porto Junco, dois peixes das marés e duas ervas do orvalho."
	case coastSuppliesDone:
		q.CoastObjective = "Lauro registrou as provisões e apresentou a Cozinha do Cais."
	}
	switch p.CedarSurvey {
	case cedarSurveyActive:
		q.CedarObjective = "Siga a estrada de Vigília Alta até o Observatório dos Cedros e procure Íris."
	case cedarSurveyObserved:
		q.CedarObjective = "Leve o relato de Íris a Rui, no Posto de Expedições de Vigília Alta."
	case cedarSurveyDone:
		q.CedarObjective = "Rui arquivou o relato da pesquisadora."
	}
	switch p.CapeExpedition {
	case capeSearching:
		q.CapeObjective = "Derrote o Regente junto ao Farol Quebrado e apresente a Assinatura da Tempestade a Inês."
	case capeRecorded:
		q.CapeObjective = "Inês confirmou o destino da expedição. A assinatura pode ser usada em Lanternas da Vigília."
	}
	switch p.AbyssSurvey {
	case abyssSurveyActive:
		q.AbyssObjective = "Extraia três amostras de obsidiana profunda e apresente-as a Lia na Última Sonda, no extremo oeste do vale."
	case abyssSurveyDone:
		q.AbyssObjective = "Lia registrou a sondagem e confirmou o cinturão de obsidiana da caldeira."
	}
	switch p.StormSurvey {
	case stormSurveyActive:
		q.StormObjective = "Extraia três amostras de quartzo carregado nas prateleiras rochosas e mostre-as a Dora no Posto dos Arcos."
	case stormSurveyDone:
		q.StormObjective = "Dora comparou as amostras e registrou as fraturas dos arcos após a trovoada."
	}
	switch p.CoralSurvey {
	case coralSurveyActive:
		q.CoralObjective = "Extraia três amostras de coral fossilizado nas prateleiras secas e mostre-as a Nina no Mirante da Água Clara."
	case coralSurveyDone:
		q.CoralObjective = "Nina registrou os terraços, o recife vivo e as jazidas fossilizadas no caderno de campo."
	}
	switch p.WatchArchive {
	case watchArchiveActive:
		q.WatchObjective = "Recolha três fragmentos no Pátio do Sino Partido ou na Galeria das Inscrições e mostre-os a Isadora."
	case watchArchiveDone:
		q.WatchObjective = "Isadora registrou o relato sobre a antiga vigia do cais."
	}
	switch p.CrownSurvey {
	case crownActive:
		q.CrownObjective = "Procure os Veios do Coração na encosta leste e mostre duas amostras do minério a Alda no Marco do Cume."
	case crownDone:
		q.CrownObjective = "Alda registrou sua passagem pelo cume e identificou o minério da Coroa."
	}
	switch p.RidgeRoute {
	case ridgeActive:
		q.RidgeObjective = "Colha três fibras de escarpa nos terraços e encontre Bento na Torre Caída."
	case ridgeDone:
		q.RidgeObjective = "Bento registrou as amostras e confirmou a subida à Torre Caída."
	}
	switch p.CliffSurvey {
	case cliffSurveyActive:
		q.CliffObjective = "Mostre dois sais-gema a Lídia. Procure o sal cristalino nos Veios da Maré, pela trilha leste."
	case cliffSurveyDone:
		q.CliffObjective = "Lídia registrou os veios de sal da Costa Cortante."
	}
	switch p.SalvageStage {
	case salvageActive:
		q.SalvageObjective = "Mostre três troncos de pinho a Tadeu do Resgate. Procure a madeira de naufrágio perto das balsas encalhadas."
	case salvageDone:
		q.SalvageObjective = "Tadeu do Resgate conferiu a madeira e registrou a tripulação no Ancoradouro."
	}
	switch p.VoyageStage {
	case 1:
		q.VoyageObjective = "Carta de Alto-Mar · leve a carta a Délia, na Costa das Marés."
	case 2:
		q.VoyageObjective = "Carta de Alto-Mar · entregue a carta conferida a Mélia."
	case 3:
		if !p.IslandDiscovered {
			q.VoyageObjective = "Carta de Alto-Mar · aparelhe a embarcação, navegue até o Farol da Vigília e apresente-se a Maitê."
		}
	}
	return q
}
func (s *Service) Tutorial(token string) (QuestView, error) {
	c, e := s.Selected(token)
	if e != nil {
		return QuestView{}, e
	}
	return view(initialTutorial(c.Tutorial)), nil
}
func (s *Service) InteractTutorial(token, character, npc, action string) (TutorialDialogue, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	a, e := s.meLocked(token)
	if e != nil {
		return TutorialDialogue{}, e
	}
	if e = s.expireRosters(); e != nil {
		return TutorialDialogue{}, e
	}
	r := s.characters[a.ID]
	if r.SelectedID != character {
		return TutorialDialogue{}, ErrCharacterMissing
	}
	index := -1
	var c *Character
	for i, v := range r.Slots {
		if v != nil && v.ID == character && v.DeleteAt == nil {
			index = i
			c = v
			break
		}
	}
	if index < 0 {
		return TutorialDialogue{}, ErrCharacterMissing
	}
	before := initialTutorial(c.Tutorial)
	p := initialTutorial(c.Tutorial)
	d := TutorialDialogue{Choices: []Choice{}}
	updated := *c
	if isForgeRouteNPC(npc) {
		updated.Inventory = append([]ItemStack{}, c.Inventory...)
		if err := interactForgeRoute(&updated, &p, &d, npc, action); err != nil {
			return TutorialDialogue{}, err
		}
	} else if npc == "recanto_prospectora" {
		if err := interactRecanto(c, &p, &d, action); err != nil {
			return TutorialDialogue{}, err
		}
	} else if npc == "encosta_inspetora" || npc == "encosta_vigia" {
		if err := interactAshRoute(&p, &d, npc, action); err != nil {
			return TutorialDialogue{}, err
		}
	} else if npc == capeSurvivor {
		if err := interactCapeExpedition(c, &p, &d, action); err != nil {
			return TutorialDialogue{}, err
		}
	} else if npc == abyssGuide || npc == abyssScout {
		if err := interactAbyssSurvey(c, &p, &d, npc, action); err != nil {
			return TutorialDialogue{}, err
		}
	} else if npc == "falesias_trovao_dora" {
		if err := interactStormSurvey(c, &p, &d, action); err != nil {
			return TutorialDialogue{}, err
		}
	} else if npc == "jardim_coral_nina" {
		if err := interactCoralSurvey(c, &p, &d, action); err != nil {
			return TutorialDialogue{}, err
		}
	} else if npc == "ruinas_vigia_isadora" {
		if err := interactWatchArchive(c, &p, &d, action); err != nil {
			return TutorialDialogue{}, err
		}
	} else if npc == "coroa_ilha_alda" {
		if err := interactCrown(c, &p, &d, action); err != nil {
			return TutorialDialogue{}, err
		}
	} else if npc == ridgeGuide || npc == ridgeScout {
		if err := interactRidge(c, &p, &d, npc, action); err != nil {
			return TutorialDialogue{}, err
		}
	} else if npc == "costa_cortante_vigia_lidia" {
		if err := interactCliffSurvey(c, &p, &d, action); err != nil {
			return TutorialDialogue{}, err
		}
	} else if npc == "ancoradouro_nevoa_resgatador" {
		if err := interactSalvage(c, &p, &d, action); err != nil {
			return TutorialDialogue{}, err
		}
	} else if npc == "porto_estaleira" || npc == "costa_guia" || npc == "farol_mestre" {
		if err := interactVoyage(c, &p, &d, npc, action); err != nil {
			return TutorialDialogue{}, err
		}
	} else if npc == "varzea_barqueiro" || npc == "porto_intendente" || npc == "porto_cozinheiro" {
		if err := interactCoast(c, &p, &d, npc, action); err != nil {
			return TutorialDialogue{}, err
		}
	} else if npc == "mata_guarda" || npc == "vigilia_intendente" || npc == "cedros_pesquisadora" || npc == "vigilia_expedicao" {
		if err := interactSoutheast(&p, &d, npc, action); err != nil {
			return TutorialDialogue{}, err
		}
	} else if action == "talk" {
		switch p.Phase {
		case "arrival_visit":
			if npc == "oren" {
				p.Phase = "arrival_return"
				d.Text = "Maia vai querer saber que você conheceu o mercado."
			}
		case "orientation_visits":
			if slices.Contains(professions, npc) && !slices.Contains(p.Visits, npc) {
				p.Visits = append(p.Visits, npc)
				d.Text = "Ofício conhecido. Continue sua visita pela cidade."
				if len(p.Visits) == len(professions) {
					p.Phase = "orientation_return"
					d.Text = "Você conheceu todos os ofícios. Volte a Maia."
				}
			}
		case "routes_visit":
			if npc == "varo" {
				p.Phase = "routes_return"
				d.Text = "Agora você conhece as duas rotas. Volte a Maia."
			}
		}
	} else {
		if npc != "maia" {
			return TutorialDialogue{}, ErrTutorialAction
		}
		switch action {
		case "accept":
			switch p.Phase {
			case "not_started":
				p.Phase = "arrival_visit"
			case "orientation_offer":
				p.Phase = "orientation_visits"
			case "routes_offer":
				p.Phase = "routes_visit"
			default:
				return TutorialDialogue{}, ErrTutorialAction
			}
		case "complete":
			switch p.Phase {
			case "arrival_return":
				p.Phase = "orientation_offer"
				p.LandDeedUnlocked = true
				d.Text = "Sua chegada está registrada. A elegibilidade à escritura foi liberada; procure Sela para adquirir seu terreno por 10.000 gold."
			case "orientation_return":
				p.Phase = "routes_offer"
				d.Text = "Você conhece os seis caminhos. Não precisa escolher uma profissão fixa."
			case "routes_return":
				p.Phase = "complete"
				d.Text = "Bravamar agora é sua casa de partida. Escolha seu próprio caminho."
			default:
				return TutorialDialogue{}, ErrTutorialAction
			}
		case "pause":
			if p.Phase == "complete" || p.Phase == "paused" {
				return TutorialDialogue{}, ErrTutorialAction
			}
			p.ResumePhase = p.Phase
			p.Phase = "paused"
			d.Text = "Explore com calma. Estarei aqui quando quiser retomar."
		case "resume":
			if p.Phase != "paused" {
				return TutorialDialogue{}, ErrTutorialAction
			}
			p.Phase = p.ResumePhase
			p.ResumePhase = ""
		default:
			return TutorialDialogue{}, ErrTutorialAction
		}
	}
	if npc == "maia" {
		if d.Text == "" {
			d.Text = view(p).Objective
		}
		switch p.Phase {
		case "not_started", "orientation_offer", "routes_offer":
			d.Choices = append(d.Choices, Choice{"accept", "Aceitar missão"})
		case "arrival_return", "orientation_return", "routes_return":
			d.Choices = append(d.Choices, Choice{"complete", "Concluir missão"})
		case "paused":
			d.Choices = append(d.Choices, Choice{"resume", "Retomar tutorial"})
		}
		if p.Phase != "complete" && p.Phase != "paused" {
			d.Choices = append(d.Choices, Choice{"pause", "Explorar sem tutorial"})
		}
	}
	if !reflect.DeepEqual(before, p) {
		v := updated
		v.Tutorial = &p
		r.Slots[index] = &v
		m := s.copyRosters()
		m[a.ID] = r
		if e = s.writeRosters(m); e != nil {
			return TutorialDialogue{}, e
		}
	}
	d.Quest = view(p)
	return d, nil
}

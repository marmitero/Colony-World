package world

import (
	"colony.world/server/internal/auth"
	"time"
)

const RefineLease = 2 * time.Second

type refineJob struct {
	recipe         auth.Recipe
	token          string
	deadline, last time.Time
	hurt           int
}
type RefineView struct {
	Active      string `json:"active"`
	RemainingMS int64  `json:"remaining_ms"`
	Event       int    `json:"event"`
	Item        string `json:"item"`
	Quantity    int    `json:"quantity"`
	XP          int    `json:"xp"`
	Notice      string `json:"notice"`
}
type Refiner struct {
	movement *Service
	jobs     map[string]refineJob
	events   map[string]RefineView
	now      func() time.Time
}

func NewRefiner(m *Service) *Refiner {
	return &Refiner{m, map[string]refineJob{}, map[string]RefineView{}, time.Now}
}
func (r *Refiner) Stop(id, notice string) {
	if _, ok := r.jobs[id]; !ok {
		return
	}
	delete(r.jobs, id)
	v := r.events[id]
	v.Notice = notice
	r.events[id] = v
}
func (r *Refiner) clearExpired() {
	for id, j := range r.jobs {
		if r.now().Sub(j.last) > RefineLease {
			r.Stop(id, "Refino interrompido por desconexão.")
		}
	}
}
func (r *Refiner) valid(c auth.Character, cv CombatView, recipe auth.Recipe) bool {
	n, ok := NPCByID(recipe.NPC)
	return ok && !cv.Dead && r.movement.NearNPC(c.ID, n) && c.CanCraft(recipe, r.now())
}
func (r *Refiner) Start(c auth.Character, cv CombatView, token string, recipe auth.Recipe) error {
	r.clearExpired()
	if _, ok := r.jobs[c.ID]; ok || recipe.Profession != auth.Collector || recipe.DurationMS <= 0 || !r.valid(c, cv, recipe) {
		return auth.ErrRecipe
	}
	now := r.now()
	r.jobs[c.ID] = refineJob{recipe, token, now.Add(time.Duration(recipe.DurationMS) * time.Millisecond), now, cv.HurtEvent}
	v := r.events[c.ID]
	v.Notice = ""
	r.events[c.ID] = v
	return nil
}
func (r *Refiner) Step(c auth.Character, cv CombatView, token string, moving bool, award func(string) (auth.Character, error)) (auth.Character, bool) {
	r.clearExpired()
	j, ok := r.jobs[c.ID]
	if !ok {
		return c, false
	}
	if moving || j.token != token || cv.HurtEvent != j.hurt || !r.valid(c, cv, j.recipe) {
		r.Stop(c.ID, "Refino cancelado; materiais preservados.")
		return c, false
	}
	now := r.now()
	j.last = now
	r.jobs[c.ID] = j
	if now.Before(j.deadline) {
		return c, false
	}
	xp := j.recipe.EffectiveXP(c.Collector())
	next, err := award(j.recipe.ID)
	if err != nil {
		r.Stop(c.ID, "Refino não concluído; confira bolsa e insumos.")
		return c, false
	}
	delete(r.jobs, c.ID)
	v := r.events[c.ID]
	v.Event++
	v.Item = j.recipe.Output.ItemID
	v.Quantity = j.recipe.Output.Quantity
	v.XP = xp
	v.Notice = "Refino concluído."
	r.events[c.ID] = v
	return next, true
}
func (r *Refiner) View(id, token string) RefineView {
	r.clearExpired()
	v := r.events[id]
	if j, ok := r.jobs[id]; ok {
		if j.token != token {
			r.Stop(id, "Sessão anterior encerrada.")
			return r.events[id]
		}
		v.Active = j.recipe.ID
		v.RemainingMS = max(0, j.deadline.Sub(r.now()).Milliseconds())
	}
	return v
}

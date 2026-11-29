package world

import (
	"colony.world/server/internal/auth"
	"testing"
	"time"
)

func TestRefineChannel(t *testing.T) {
	m := New()
	r := NewRefiner(m)
	now := time.Now()
	r.now = func() time.Time { return now }
	c := auth.Character{ID: "fixture", Level: 1, Inventory: []auth.ItemStack{{ItemID: "pine_log", Quantity: 3}}}
	rec, _ := auth.RecipeByID("pine_plank_t1")
	cv := CombatView{HP: 200}
	if r.Start(c, cv, "a", rec) != auth.ErrRecipe {
		t.Fatal("remote station")
	}
	npc, _ := NPCByID("dara")
	p := m.initial(c.ID)
	p.X = npc.X
	p.Z = npc.Z
	m.states[c.ID] = p
	if err := r.Start(c, cv, "a", rec); err != nil {
		t.Fatal(err)
	}
	if r.Start(c, cv, "a", rec) != auth.ErrRecipe {
		t.Fatal("duplicate start")
	}
	count := 0
	award := func(string) (auth.Character, error) { count++; return c, nil }
	now = now.Add(time.Second)
	r.Step(c, cv, "a", true, award)
	if r.View(c.ID, "a").Active != "" || count != 0 {
		t.Fatal("move cancellation")
	}
	if err := r.Start(c, cv, "a", rec); err != nil {
		t.Fatal(err)
	}
	now = now.Add(3 * time.Second)
	r.Step(c, cv, "a", false, award)
	if r.View(c.ID, "a").Active != "" || count != 0 {
		t.Fatal("lease")
	}
	if err := r.Start(c, cv, "a", rec); err != nil {
		t.Fatal(err)
	}
	for i := 0; i < 11; i++ {
		now = now.Add(time.Second)
		r.Step(c, cv, "a", false, award)
	}
	if count != 0 || r.View(c.ID, "a").RemainingMS != 1000 {
		t.Fatal("early commit")
	}
	now = now.Add(time.Second)
	_, done := r.Step(c, cv, "a", false, award)
	if !done || count != 1 || r.View(c.ID, "a").Event != 1 {
		t.Fatal("completion")
	}
	now = now.Add(time.Second)
	r.Step(c, cv, "a", false, award)
	if count != 1 {
		t.Fatal("duplicate")
	}
}

package transport

import (
	"colony.world/server/internal/auth"
	"colony.world/server/internal/world"
	"encoding/json"
	"testing"
	"time"
)

func TestCompactCadence(t *testing.T) {
	m := world.New()
	c := world.NewCombat(m)
	g := world.NewGather(m)
	ch := auth.Character{ID: "fixture"}
	st := c.State(ch)
	gr := g.View(ch, "fixture")
	st.Gather = &gr
	full, _ := json.Marshal(st)
	limitWorldInterest(&st)
	cad := compactCadence{}
	now := time.Now()
	total := 0
	for i := 0; i < 10; i++ {
		v := cad.view("fixture", st, now.Add(time.Duration(i)*100*time.Millisecond), false)
		if (v.Inventory != nil) != (i%5 == 0) {
			t.Fatal("details cadence", i)
		}
		if i%2 != 0 && len(v.Combat.Mobs) != 0 {
			t.Fatal("mob cadence", i)
		}
		for _, mob := range v.Combat.Mobs {
			if mob.X-st.X > 70 || st.X-mob.X > 70 {
				t.Fatal("range")
			}
		}
		b, _ := json.Marshal(v)
		total += len(b)
	}
	forced := cad.view("fixture", st, now.Add(910*time.Millisecond), true)
	if forced.Inventory == nil || len(forced.Gather.Nodes) != len(st.Gather.Nodes) {
		t.Fatal("force details")
	}
	if total >= len(full)*10 {
		t.Fatal("no reduction")
	}
	t.Logf("full=%d B/10 snapshots compact=%d B/10 snapshots reduction=%.1f%%", len(full)*10, total, 100*(1-float64(total)/float64(len(full)*10)))
}

func TestWorldInterestCompletenessAndBoundary(t *testing.T) {
	state := world.Snapshot{
		Position: world.Position{Map: "bravamar", X: -47, Z: -3},
		Combat: world.CombatView{Mobs: []world.Mob{
			{Spawn: world.Spawn{ID: "across-border", X: -50, Z: -3}},
			{Spawn: world.Spawn{ID: "far-diagonal", X: -100, Z: 50}},
		}},
		Gather: &world.GatherView{Nodes: []world.ResourceView{
			{Resource: world.Resource{ID: "near", X: -55, Z: -3}},
			{Resource: world.Resource{ID: "far", X: -130, Z: -3}},
		}},
	}
	limitWorldInterest(&state)
	if !state.Combat.MobsComplete || len(state.Combat.Mobs) != 1 || state.Combat.Mobs[0].ID != "across-border" ||
		!state.Gather.NodesComplete || len(state.Gather.Nodes) != 1 || state.Gather.Nodes[0].ID != "near" {
		t.Fatal("unexpected local snapshot", state)
	}
	now := time.Now()
	c := compactCadence{}
	c.view("fixture", state, now, false)
	v := c.view("fixture", state, now.Add(time.Millisecond), false)
	if v.Combat.MobsComplete || v.Gather.NodesComplete {
		t.Fatal("skipped cadence flagged as complete")
	}
	state.Map = "bosque"
	v = c.view("fixture", state, now.Add(2*time.Millisecond), false)
	if !v.Combat.MobsComplete || !v.Gather.NodesComplete {
		t.Fatal("region crossing did not refresh immediately")
	}
	state.Instance = "private"
	limitWorldInterest(&state)
	v = c.view("fixture", state, now.Add(3*time.Millisecond), false)
	if !v.Combat.MobsComplete || !v.Gather.NodesComplete || len(v.Combat.Mobs) != 0 || len(v.Gather.Nodes) != 0 {
		t.Fatal("residence must receive an empty complete view")
	}
}

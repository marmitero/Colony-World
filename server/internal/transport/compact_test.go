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
	if forced.Inventory == nil || len(forced.Gather.Nodes) != len(gr.Nodes) {
		t.Fatal("force details")
	}
	if total >= len(full)*10 {
		t.Fatal("no reduction")
	}
	t.Logf("full=%d B/10 snapshots compact=%d B/10 snapshots reduction=%.1f%%", len(full)*10, total, 100*(1-float64(total)/float64(len(full)*10)))
}

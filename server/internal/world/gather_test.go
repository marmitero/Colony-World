package world

import (
	"colony.world/server/internal/auth"
	"testing"
	"time"
)

func TestGatherLifecycle(t *testing.T) {
	m := New()
	g := NewGather(m)
	now := time.Now()
	g.now = func() time.Time { return now }
	if len(g.nodes) < 62 {
		t.Fatal("legacy nodes missing", len(g.nodes))
	}
	n := g.byID["resource_023"]
	ch := auth.Character{ID: "one", Level: 1, Inventory: []auth.ItemStack{{ItemID: "tool_wood_axe", Quantity: 1}}}
	other := ch
	other.ID = "two"
	pos := Position{Map: "bosque", X: n.X + 1.6, Z: n.Z, CharacterID: ch.ID}
	cv := CombatView{HP: 200}
	if !m.Walkable(pos.X, pos.Z) {
		t.Fatal("fixture blocked")
	}
	if err := g.Start(ch, Position{Map: "bravamar"}, cv, "a", n.ID, true); err != ErrGather {
		t.Fatal("city", err)
	}
	noTool := ch
	noTool.Inventory = nil
	if err := g.Start(noTool, pos, cv, "a", n.ID, true); err != ErrGather {
		t.Fatal("tool", err)
	}
	if err := g.Start(ch, pos, cv, "a", n.ID, true); err != nil {
		t.Fatal(err)
	}
	if err := g.Start(other, pos, cv, "b", n.ID, true); err != ErrGather {
		t.Fatal("reservation", err)
	}
	count := 0
	award := func(r Resource, continuous bool) (auth.GatherResult, error) {
		count++
		return auth.GatherResult{Character: ch, Quantity: 1, XP: 6}, nil
	}
	for i := 0; i < 5; i++ {
		now = now.Add(time.Second)
		g.Step(ch, pos, cv, "a", false, award)
	}
	if count != 0 {
		t.Fatal("early reward")
	}
	now = now.Add(time.Second)
	g.Step(ch, pos, cv, "a", false, award)
	if count != 1 || n.Charges != 5 {
		t.Fatal("charge", count, n.Charges)
	}
	// Movement, damage, session timeouts and duplicate start never yield free loads.
	g.Step(ch, pos, cv, "a", true, award)
	if g.View(ch, "a").Active != "" || n.owner != "" {
		t.Fatal("movement")
	}
	if err := g.Start(ch, pos, cv, "a", n.ID, true); err != nil {
		t.Fatal(err)
	}
	cv.HurtEvent++
	g.Step(ch, pos, cv, "a", false, award)
	if n.owner != "" {
		t.Fatal("damage")
	}
	if err := g.Start(ch, pos, cv, "a", n.ID, true); err != nil {
		t.Fatal(err)
	}
	now = now.Add(3 * time.Second)
	g.Step(ch, pos, cv, "a", false, award)
	if n.owner != "" || count != 1 {
		t.Fatal("disconnected reward")
	}
	if err := g.Start(other, pos, cv, "b", n.ID, true); err != nil {
		t.Fatal(err)
	}
	for i := 0; i < 30; i++ {
		now = now.Add(time.Second)
		g.Step(other, pos, cv, "b", false, func(r Resource, continuous bool) (auth.GatherResult, error) {
			count++
			return auth.GatherResult{Character: other, Quantity: 1, XP: 6}, nil
		})
	}
	if n.Charges != 0 || count != 6 || n.owner != "" {
		t.Fatal("depletion", count, n.Charges)
	}
	if err := g.Start(ch, pos, cv, "a", n.ID, true); err != ErrGather {
		t.Fatal("empty", err)
	}
	now = now.Add(119 * time.Second)
	g.View(ch, "a")
	if n.Charges != 0 {
		t.Fatal("early respawn")
	}
	now = now.Add(time.Second)
	g.View(ch, "a")
	if n.Charges != 6 {
		t.Fatal("respawn")
	}
	if err := g.Start(ch, pos, cv, "a", n.ID, false); err != nil {
		t.Fatal(err)
	}
	for i := 0; i < 6; i++ {
		now = now.Add(time.Second)
		g.Step(ch, pos, cv, "a", false, award)
	}
	if n.Charges != 5 || n.owner != "" {
		t.Fatal("single")
	}
}

package world

import (
	"colony.world/server/internal/auth"
	"encoding/json"
	"errors"
	"testing"
	"time"
)

func TestCheckpointAndAtomicRewards(t *testing.T) {
	dir := t.TempDir()
	store, err := auth.Open(dir)
	if err != nil {
		t.Fatal(err)
	}
	pass := "fixture-only-password-123"
	if _, err = store.Register("persist@example.test", pass); err != nil {
		t.Fatal(err)
	}
	login, err := store.Login("persist@example.test", pass)
	if err != nil {
		t.Fatal(err)
	}
	roster, err := store.CreateCharacter(login.Token, auth.CharacterInput{Slot: 1, Name: "Persist", Appearance: auth.Appearance{Body: "standard", Outfit: "earth"}})
	if err != nil {
		t.Fatal(err)
	}
	ch := *roster.Slots[0]
	if _, err = store.ChangeCharacter(login.Token, ch.ID, "select"); err != nil {
		t.Fatal(err)
	}
	m := New()
	c := NewCombat(m)
	g := NewGather(m)
	now := time.Now()
	m.now = func() time.Time { return now }
	c.now = m.now
	g.now = m.now
	c.State(ch)
	mob := &c.mobs[0]
	p := m.initial(ch.ID)
	p.Map = "bosque"
	p.X = mob.X + 1.6
	p.Z = mob.Z
	m.states[ch.ID] = p
	mob.HP = 1
	failure := errors.New("fixture write failure")
	if _, err = c.Attack(ch, mob.ID, "basic", func(int, string) (auth.KillResult, error) { return auth.KillResult{}, failure }); err != failure || mob.HP != 1 {
		t.Fatal("kill rollback", err, mob.HP)
	}
	if _, err = c.Attack(ch, mob.ID, "basic", func(level int, species string) (auth.KillResult, error) {
		return store.AwardKillLoot(login.Token, ch.ID, level, species, c.Checkpoint(g))
	}); err != nil {
		t.Fatal(err)
	}
	deadID := mob.ID
	ch, err = store.Selected(login.Token)
	if err != nil {
		t.Fatal(err)
	}
	n := g.byID["resource_023"]
	p.X = n.X + 1.6
	p.Z = n.Z
	m.states[ch.ID] = p
	cv := CombatView{HP: 200}
	if err = g.Start(ch, p.Position, cv, login.Token, n.ID, true); err != nil {
		t.Fatal(err)
	}
	for i := 0; i < 6; i++ {
		now = now.Add(time.Second)
		_, err = g.Step(ch, p.Position, cv, login.Token, false, func(Resource, bool) (auth.GatherResult, error) { return auth.GatherResult{}, failure })
	}
	if err != failure || n.Charges != n.Capacity {
		t.Fatal("gather rollback", err, n.Charges)
	}
	if err = g.Start(ch, p.Position, cv, login.Token, n.ID, true); err != nil {
		t.Fatal(err)
	}
	for i := 0; i < 6; i++ {
		now = now.Add(time.Second)
		ch, err = g.Step(ch, p.Position, cv, login.Token, false, func(r Resource, continuous bool) (auth.GatherResult, error) {
			return store.AwardGather(login.Token, ch.ID, r.Item, r.Tool, continuous, c.Checkpoint(g))
		})
		if err != nil {
			t.Fatal(err)
		}
	}
	// Reopen immediately, no graceful save; both reward and world change are durable.
	store, err = auth.Open(dir)
	if err != nil {
		t.Fatal(err)
	}
	ch, err = store.Selected(login.Token)
	if err != nil || ch.Quantity("pine_log") < 1 || ch.Quantity("slime_essence") < 1 {
		t.Fatal("reward persistence", ch, err)
	}
	m2 := New()
	c2 := NewCombat(m2)
	g2 := NewGather(m2)
	m2.now = m.now
	c2.now = m.now
	g2.now = m.now
	if err = c2.Restore(g2, store.WorldCheckpoint()); err != nil {
		t.Fatal(err)
	}
	if m2.State(ch.ID).X != p.X || g2.byID[n.ID].Charges != n.Capacity-1 || len(g2.sessions) != 0 || len(c2.active) != 0 {
		t.Fatal("checkpoint mismatch")
	}
	for _, v := range c2.mobs {
		if v.ID == deadID && v.HP != 0 {
			t.Fatal("dead mob recreated early")
		}
	}
	if _, err = c2.Attack(ch, deadID, "basic", func(int, string) (auth.KillResult, error) { t.Fatal("duplicate reward"); return auth.KillResult{}, nil }); err != ErrCombat {
		t.Fatal(err)
	}
}
func TestRejectInvalidCheckpoint(t *testing.T) {
	m := New()
	c := NewCombat(m)
	g := NewGather(m)
	if c.Restore(g, []byte(`{"version":999,"players":{}}`)) == nil {
		t.Fatal("accepted invalid version")
	}
}

func TestRestoreLegacyFerrugemGeographyOnce(t *testing.T) {
	now := time.Now()
	fixture := checkpoint{
		Version: 1, ArchitectureRevision: 3,
		Players: map[string]savedPlayer{
			"east": {Position: Position{CharacterID: "east", Map: "ferrugem", X: 56, Z: -3}, HP: 49, MaxHP: 100, Energy: 22},
			"west": {Position: Position{CharacterID: "west", Map: "bravamar", X: 2, Z: 6}, HP: 75, MaxHP: 100},
		},
		DeadMobs: []savedMob{{ID: "rust_creature_010", DeadAt: now}},
		Nodes:    []savedNode{{ID: "rust_resource_029", Charges: 3, Ready: now.Add(time.Minute)}},
	}
	data, err := json.Marshal(fixture)
	if err != nil {
		t.Fatal(err)
	}
	s := New()
	c, g := NewCombat(s), NewGather(s)
	if err := c.Restore(g, data); err != nil {
		t.Fatal(err)
	}
	p := s.State("east")
	if p.X != 456 || p.Z != -3 || p.Map != "ferrugem" || s.State("west").X != 2 ||
		c.players["east"].hp != 49 || g.byID["rust_resource_029"].Charges != 3 {
		t.Fatal("world migration lost state", p)
	}
	deadPreserved := false
	for _, m := range c.mobs {
		if m.ID == "rust_creature_010" {
			deadPreserved = m.HP == 0 && m.X >= 447.5
		}
	}
	if !deadPreserved {
		t.Fatal("dead Ferrugem creature was not restored")
	}
	next := New()
	if err := NewCombat(next).Restore(NewGather(next), c.Checkpoint(g)); err != nil || next.State("east") != p {
		t.Fatal("position shifted again on restart", err, next.State("east"))
	}
}

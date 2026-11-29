package world

import (
	"colony.world/server/internal/auth"
	"testing"
	"time"
)

func TestSharedWorldAndPresence(t *testing.T) {
	m := New()
	c := NewCombat(m)
	now := time.Now()
	m.now = func() time.Time { return now }
	c.now = m.now
	a := auth.Character{ID: "a", Name: "Alice", Level: 1, Inventory: []auth.ItemStack{{ItemID: "weapon_wood_sword", Quantity: 1}}}
	b := auth.Character{ID: "b", Name: "Beto", Level: 1, Inventory: []auth.ItemStack{{ItemID: "weapon_wood_sword", Quantity: 1}}}
	c.State(a)
	sb := c.State(b)
	if len(sb.Peers) != 1 || sb.Peers[0].Name != "Alice" || len(c.State(a).Peers) != 1 {
		t.Fatal("presence")
	}
	now = now.Add(100 * time.Millisecond)
	ma, err := c.Move(a, Input{DX: 1})
	if err != nil {
		t.Fatal(err)
	}
	sb = c.State(b)
	if sb.Peers[0].X != ma.X || sb.Peers[0].Motion != "walk" {
		t.Fatal("movement mismatch", sb.Peers, ma.X)
	}
	c.Move(a, Input{})
	if c.State(b).Peers[0].Motion != "idle" {
		t.Fatal("idle")
	}
	mob := &c.mobs[0]
	p := m.initial(a.ID)
	p.Map = "bosque"
	p.X = mob.X + 1.6
	p.Z = mob.Z
	m.states[a.ID] = p
	p.CharacterID = b.ID
	m.states[b.ID] = p
	c.State(a)
	c.State(b)
	awards := 0
	award := func(int, string) (auth.KillResult, error) { awards++; return auth.KillResult{Character: a}, nil }
	mob.HP = 1
	if _, err = c.Attack(a, mob.ID, "basic", award); err != nil {
		t.Fatal(err)
	}
	if c.State(b).Combat.Mobs[0].HP != 0 {
		t.Fatal("shared death")
	}
	if _, err = c.Attack(b, mob.ID, "basic", award); err != ErrCombat || awards != 1 {
		t.Fatal("duplicate award", err, awards)
	}
	c.Leave(a.ID)
	if len(c.State(b).Peers) != 0 {
		t.Fatal("leave")
	}
	c.State(a)
	now = now.Add(PresenceLease)
	if len(c.State(b).Peers) != 0 {
		t.Fatal("lease")
	}
	now = now.Add(40 * time.Second)
	if c.State(b).Combat.Mobs[0].HP != mob.MaxHP {
		t.Fatal("shared respawn")
	}
}

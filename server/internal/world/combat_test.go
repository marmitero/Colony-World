package world

import (
	"colony.world/server/internal/auth"
	"testing"
	"time"
)

func TestCombatLifecycle(t *testing.T) {
	m := New()
	c := NewCombat(m)
	now := time.Now()
	m.now = func() time.Time { return now }
	c.now = m.now
	ch := auth.Character{ID: "a", Level: 1, Inventory: []auth.ItemStack{{ItemID: "weapon_wood_sword", Quantity: 1}}}
	awardCount := 0
	award := func(level int) (auth.Character, error) { awardCount++; return ch, nil }
	if _, e := c.Attack(ch, c.spawns[0].ID, "basic", award); e != ErrCombat {
		t.Fatal("city attack", e)
	}
	e := c.get(ch)
	mob := &e.mobs[0]
	p := m.initial(ch.ID)
	p.Map = "bosque"
	p.X = mob.X + 1.6
	p.Z = mob.Z
	m.states[ch.ID] = p
	if !m.Walkable(p.X, p.Z) {
		t.Fatal("test position blocked")
	}
	// one attack accepted and immediate repetition rejected.
	s, err := c.Attack(ch, mob.ID, "cut", award)
	if err != nil || s.Combat.AttackEvent != 1 || s.Combat.Energy >= 100 || mob.HP >= mob.MaxHP {
		t.Fatal(s, err)
	}
	if _, err = c.Attack(ch, mob.ID, "basic", award); err != ErrCombat {
		t.Fatal("cooldown", err)
	}
	for i := 0; i < 15 && mob.HP > 0; i++ {
		now = now.Add(900 * time.Millisecond)
		_, err = c.Attack(ch, mob.ID, "basic", award)
		if err != nil {
			t.Fatal(err)
		}
	}
	if mob.HP != 0 || awardCount != 1 {
		t.Fatal("kill", mob.HP, awardCount)
	}
	now = now.Add(time.Second)
	if _, err = c.Attack(ch, mob.ID, "basic", award); err != ErrCombat {
		t.Fatal("duplicate reward", err)
	}
	now = now.Add(35 * time.Second)
	c.State(ch)
	if mob.HP != mob.MaxHP {
		t.Fatal("respawn")
	}
	// Different character gets a fresh instance.
	other := auth.Character{ID: "b", Level: 1}
	if c.State(other).Combat.Mobs[0].HP != mob.MaxHP {
		t.Fatal("instance isolation")
	}
	e.hp = 0
	e.deadAt = now
	before := m.State(ch.ID)
	now = now.Add(time.Second)
	s, err = c.Move(ch, Input{DX: 1})
	if err != nil || s.X != before.X || !s.Combat.Dead {
		t.Fatal("dead movement", err)
	}
	if _, err = c.Respawn(ch); err != ErrCombat {
		t.Fatal("early respawn", err)
	}
	now = now.Add(3 * time.Second)
	s, err = c.Respawn(ch)
	if err != nil || s.Map != "bravamar" || s.Combat.HP != 200 || s.Combat.Dead {
		t.Fatal("respawn", err)
	}
}

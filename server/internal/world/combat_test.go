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
	award := func(level int, species string) (auth.KillResult, error) {
		awardCount++
		return auth.KillResult{Character: ch}, nil
	}
	if _, e := c.Attack(ch, c.spawns[0].ID, "basic", award); e != ErrCombat {
		t.Fatal("city attack", e)
	}
	e := c.get(ch)
	mob := &c.mobs[0]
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
	now = now.Add(mob.respawnDelay())
	c.State(ch)
	if mob.HP != mob.MaxHP {
		t.Fatal("respawn")
	}
	// Different character sees the same respawned monster.
	other := auth.Character{ID: "b", Level: 1}
	if c.State(other).Combat.Mobs[0].HP != mob.MaxHP {
		t.Fatal("shared respawn")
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

func TestPatrolAndSlimeTiming(t *testing.T) {
	m := New()
	c := NewCombat(m)
	now := time.Now()
	m.now = func() time.Time { return now }
	c.now = m.now
	ch := auth.Character{ID: "patrol", Level: 1, Inventory: []auth.ItemStack{{ItemID: "weapon_wood_sword", Quantity: 1}}}
	e := c.get(ch)
	for i := range c.mobs {
		mob := &c.mobs[i]
		mob.nextPatrol = now
	}
	moved := map[string]bool{}
	for i := 0; i < 100; i++ {
		now = now.Add(100 * time.Millisecond)
		c.State(ch)
		for _, mob := range c.mobs {
			if !m.Walkable(mob.X, mob.Z) || distance(mob.homeX, mob.homeZ, mob.X, mob.Z) > 4.5 {
				t.Fatal("patrol invalid", mob)
			}
			if distance(mob.homeX, mob.homeZ, mob.X, mob.Z) > .3 {
				moved[mob.Species] = true
			}
		}
	}
	for _, spawn := range c.mobs {
		if !moved[spawn.Species] {
			t.Fatal("species not roaming", spawn.Species)
		}
	}
	c.mobs = c.mobs[:1]
	mob := &c.mobs[0]
	mob.X = mob.homeX
	mob.Z = mob.homeZ
	mob.nextAttack = time.Time{}
	p := m.initial(ch.ID)
	p.Map = "bosque"
	p.X = mob.X + 1.3
	p.Z = mob.Z
	m.states[ch.ID] = p
	if _, err := c.Attack(ch, mob.ID, "basic", func(int, string) (auth.KillResult, error) {
		t.Fatal("fixture should survive the hit")
		return auth.KillResult{}, nil
	}); err != nil {
		t.Fatal(err)
	}
	now = now.Add(worldStepInterval)
	c.State(ch)
	if mob.State != "attack" || mob.nextAttack.Sub(now) != 1467*time.Millisecond {
		t.Fatal("slime timing", mob.State, mob.nextAttack.Sub(now))
	}
	if mob.Heading < 1.56 || mob.Heading > 1.58 {
		t.Fatal("slime heading", mob.Heading)
	}
	hurt := e.hurtEvent
	now = now.Add(1400 * time.Millisecond)
	c.State(ch)
	if e.hurtEvent != hurt {
		t.Fatal("early attack")
	}
	now = now.Add(70 * time.Millisecond)
	c.State(ch)
	if e.hurtEvent <= hurt {
		t.Fatal("slime did not attack again")
	}
}

func TestPotionValidation(t *testing.T) {
	m := New()
	c := NewCombat(m)
	now := time.Now()
	c.now = func() time.Time { return now }
	m.now = c.now
	ch := auth.Character{ID: "heal", Level: 1}
	calls := 0
	consume := func() (auth.Character, error) { calls++; return ch, nil }
	if _, e := c.Potion(ch, consume); e != ErrCombat || calls != 0 {
		t.Fatal("full hp")
	}
	enc := c.get(ch)
	enc.hp = 80
	got, e := c.Potion(ch, consume)
	if e != nil || got.Combat.HP != 140 || got.Combat.Heal != 60 || calls != 1 {
		t.Fatal(got, e)
	}
	enc.hp = 0
	if _, e = c.Potion(ch, consume); e != ErrCombat || calls != 1 {
		t.Fatal("dead")
	}
}

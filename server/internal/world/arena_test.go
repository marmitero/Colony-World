package world

import (
	"colony.world/server/internal/auth"
	"math"
	"testing"
	"time"
)

func TestArenaCombatBoundaryAndRespawn(t *testing.T) {
	m := New()
	c := NewCombat(m)
	now := time.Now()
	m.now = func() time.Time { return now }
	c.now = m.now
	a := auth.Character{ID: "a", Level: 1, Inventory: []auth.ItemStack{{ItemID: "weapon_wood_sword", Quantity: 1}}}
	b := a
	b.ID = "b"
	center := m.geom.Arena.Center
	edge := center[1] + m.geom.Arena.Radius
	place := func(ch auth.Character, x, z float64) {
		v := m.initial(ch.ID)
		v.X, v.Z = x, z
		m.classify(&v.Position)
		m.states[ch.ID] = v
		c.State(ch)
	}
	award := func(int, string) (auth.KillResult, error) {
		t.Fatal("arena must not award experience or loot")
		return auth.KillResult{}, nil
	}
	attack := func(ch auth.Character, target, kind string, expected error) Snapshot {
		t.Helper()
		st, err := c.Attack(ch, "player:"+target, kind, award)
		if err != expected {
			t.Fatalf("attack %s -> %s: got %v want %v", ch.ID, target, err, expected)
		}
		return st
	}
	place(a, center[0], edge-.3)
	place(b, center[0], edge+.3)
	attack(a, b.ID, "cut", ErrCombat)
	attack(b, a.ID, "basic", ErrCombat)
	attack(a, a.ID, "basic", ErrCombat)
	place(b, center[0]+3, center[1])
	attack(a, b.ID, "basic", ErrCombat)
	place(b, center[0]+1, edge-.5)
	c.Leave(b.ID)
	attack(a, b.ID, "basic", ErrCombat)
	c.State(b)
	c.get(b).hp = 1
	s := attack(a, b.ID, "cut", nil)
	if s.Combat.ArenaExitMS != 8000 || s.Combat.BasicCD != 900 || s.Combat.CutCD != 5000 || s.Combat.KillEvent != 0 ||
		len(s.Peers) != 1 || !s.Peers[0].Arena || !s.Peers[0].Dead || s.Peers[0].HP != 0 {
		t.Fatalf("unexpected PvP result: %+v, peers: %+v", s.Combat, s.Peers)
	}
	attack(b, a.ID, "basic", ErrCombat)
	now = now.Add(time.Second)
	if s, _ := c.Move(a, Input{DZ: 1}); s.Zone != "arena" || s.Z > edge {
		t.Fatalf("left while in combat: %+v", s.Position)
	}
	if _, err := c.Respawn(b); err != ErrCombat {
		t.Fatal("early respawn", err)
	}
	now = now.Add(3 * time.Second)
	if s, err := c.Respawn(b); err != nil || s.Zone != "safe" || s.Combat.Dead || s.Combat.ArenaExitMS != 0 ||
		s.Combat.HP != s.Combat.MaxHP || s.Combat.Energy != s.Combat.MaxEnergy || len(s.Inventory.Items) != 1 {
		t.Fatalf("unsafe or penalized respawn: %+v, %v", s, err)
	}
	saved := c.Checkpoint(NewGather(m))
	restartedMovement := New()
	restartedMovement.now = m.now
	restarted := NewCombat(restartedMovement)
	restarted.now = m.now
	if err := restarted.Restore(NewGather(restartedMovement), saved); err != nil {
		t.Fatal(err)
	}
	if s := restarted.State(a); s.Zone != "arena" || s.Combat.ArenaExitMS != 4000 {
		t.Fatal("arena cooldown lost after restart", s.Position, s.Combat.ArenaExitMS)
	}
	now = now.Add(4 * time.Second)
	if s, _ := c.Move(a, Input{DZ: 1}); s.Zone != "safe" || s.Z <= edge {
		t.Fatalf("south exit did not open: %+v", s.Position)
	}
}

func TestArenaPotionModifierAndDesignatedExit(t *testing.T) {
	m := New()
	c := NewCombat(m)
	now := time.Now()
	m.now = func() time.Time { return now }
	c.now = m.now
	ch := auth.Character{ID: "a", Level: 1}
	p := m.initial(ch.ID)
	p.X, p.Z = m.geom.Arena.Center[0]+m.geom.Arena.Radius-.15, m.geom.Arena.Center[1]
	m.classify(&p.Position)
	m.states[ch.ID] = p
	e := c.get(ch)
	e.hp, e.lastFight = 10, now
	fraction, flat, _ := auth.PotionHealing("potion_health")
	s, err := c.Potion(ch, func() (auth.Character, error) { return ch, nil })
	if err != nil || s.Combat.Heal != int(math.Round(.75*(float64(e.maxHP)*fraction+flat))) {
		t.Fatal("arena potion modifier", s.Combat.Heal, err)
	}
	now = now.Add(time.Second)
	if s, _ := c.Move(ch, Input{DX: 1}); s.Zone != "arena" {
		t.Fatal("escaped through east edge", s.Position)
	}
}

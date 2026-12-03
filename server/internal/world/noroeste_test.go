package world

import (
	"testing"
	"time"

	"colony.world/server/internal/auth"
)

func TestNorthwestRoadAcrossBothBoundaries(t *testing.T) {
	w := New()
	now := time.Now()
	w.now = func() time.Time { return now }
	p := w.initial("traveler")
	p.X, p.Z = -398, -40
	w.classify(&p.Position)
	if p.Map != "forjaponte" {
		t.Fatal(p.Position)
	}
	w.states[p.CharacterID] = p
	walk := func(direction, destination float64) {
		t.Helper()
		prev := w.State(p.CharacterID)
		for i := 0; i < 2000 && (destination-prev.X)*direction > 0; i++ {
			now = now.Add(100 * time.Millisecond)
			at, err := w.Move(p.CharacterID, Input{DX: direction})
			if err != nil || (at.X-prev.X)*direction <= 0 || distance(prev.X, prev.Z, at.X, at.Z) > 1 {
				t.Fatalf("road interrupted: %+v -> %+v (%v)", prev, at, err)
			}
			prev = at
		}
		if (destination-prev.X)*direction > 0 {
			t.Fatal("destination not reached", prev)
		}
	}
	for _, stop := range []struct {
		direction, x float64
		region, zone string
	}{
		{-1, -412, "encosta", "safe"},
		{-1, -820, "muralha", "pvp"},
		{1, -798, "encosta", "safe"},
		{1, -399, "forjaponte", "safe"},
	} {
		walk(stop.direction, stop.x)
		if pos := w.State(p.CharacterID); pos.Map != stop.region || pos.Zone != stop.zone {
			t.Fatalf("wrong region at %v: %+v", stop.x, pos)
		}
	}
}

func TestMuralhaPvPWithSafeBorderAndRespawn(t *testing.T) {
	w := New()
	c := NewCombat(w)
	now := time.Now()
	w.now = func() time.Time { return now }
	c.now = w.now
	a := auth.Character{ID: "a", Level: 15, Inventory: []auth.ItemStack{{ItemID: "weapon_wood_sword", Quantity: 1}}}
	b := auth.Character{ID: "b", Level: 15, Tutorial: &auth.TutorialProgress{ForgeRoute: 4}}
	place := func(ch auth.Character, x float64) {
		p := w.initial(ch.ID)
		p.X, p.Z = x, -40
		w.classify(&p.Position)
		w.states[ch.ID] = p
	}
	attack := func(ch auth.Character, target string, expected error) Snapshot {
		t.Helper()
		snapshot, err := c.Attack(ch, "player:"+target, "basic", func(int, string) (auth.KillResult, error) {
			t.Fatal("killing a player must not grant loot or XP")
			return auth.KillResult{}, nil
		})
		if err != expected {
			t.Fatalf("%s attacking %s: %v, expected %v", ch.ID, target, err, expected)
		}
		return snapshot
	}
	place(a, -802.3)
	place(b, -801.8)
	c.State(a)
	c.State(b)
	attack(a, b.ID, ErrCombat)
	attack(b, a.ID, ErrCombat)
	place(b, -803.2)
	health := c.get(b).hp
	first := attack(a, b.ID, nil)
	if len(first.Peers) != 1 || !first.Peers[0].PvP || first.Peers[0].Arena || c.get(b).hp >= health ||
		c.State(b).Combat.HurtEvent != first.Peers[0].HurtEvent {
		t.Fatal("damage reaction or continental PvP peer state absent", first.Peers)
	}
	now = now.Add(time.Second)
	// Change the authoritative position without first replacing presence.
	place(b, -801.8)
	protected := attack(a, b.ID, ErrCombat)
	if len(protected.Peers) != 1 || protected.Peers[0].PvP || protected.Peers[0].MaxHP != 0 {
		t.Fatal("safe peer still targetable", protected.Peers)
	}
	place(b, -803.2)
	c.get(b).hp = 1
	dead := attack(a, b.ID, nil)
	if len(dead.Peers) != 1 || !dead.Peers[0].Dead || dead.Combat.KillEvent != 0 {
		t.Fatal("missing death or PvE kill event granted")
	}
	if _, err := c.Respawn(b); err != ErrCombat {
		t.Fatal("early respawn", err)
	}
	now = now.Add(3 * time.Second)
	if s, err := c.Respawn(b); err != nil || s.Map != "forjaponte" || s.Zone != "safe" || s.Combat.Dead {
		t.Fatalf("expected safe Forjaponte respawn: %+v (%v)", s, err)
	}
	place(a, -803.2)
	c.get(a).hp = 0
	c.get(a).deadAt = now.Add(-3 * time.Second)
	if s, err := c.Respawn(a); err != nil || s.Map != "bravamar" || s.Zone != "safe" {
		t.Fatalf("expected Bravamar fallback: %+v (%v)", s, err)
	}
}

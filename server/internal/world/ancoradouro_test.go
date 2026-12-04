package world

import (
	"colony.world/server/internal/auth"
	"errors"
	"testing"
	"time"
)

func TestAncoradouroSeamAndCombat(t *testing.T) {
	s := New()
	combat := NewCombat(s)
	now := time.Now()
	s.now = func() time.Time { return now }
	combat.now = s.now
	for x := 1920.0; x >= 1860; x -= .25 {
		if !s.Walkable(x, -485) {
			t.Fatalf("west trail blocks at %.2f", x)
		}
	}
	for _, point := range [][2]float64{{1851, -475}, {1796, -432}, {1736, -498}, {1780, -428}} {
		if !s.Walkable(point[0], point[1]) || s.Region(point[0], point[1]) != "ancoradouro_nevoa" {
			t.Fatal("blocked I01 landmark or route", point)
		}
	}
	if s.boatWater(1796, -433) || !s.boatWater(1680, -450) {
		t.Fatal("shared shore allows navigation on land or blocks open water")
	}
	pilot := auth.Character{ID: "pilot", Level: auth.VoyageLevel, Inventory: []auth.ItemStack{{ItemID: "weapon_wood_sword", Quantity: 1}}}
	peer := pilot
	peer.ID = "peer"
	place := func(ch auth.Character, x float64) {
		v := s.initial(ch.ID)
		v.X, v.Z = x, -485
		s.classify(&v.Position)
		s.states[ch.ID] = v
		combat.State(ch)
	}
	place(pilot, 1907.4)
	place(peer, 1906.1)
	if s.State(pilot.ID).Zone != "safe" || s.State(peer.ID).Zone != "pvp" {
		t.Fatal("wrong C5/I01 classification")
	}
	if _, err := combat.Attack(pilot, "player:"+peer.ID, "basic", nil); !errors.Is(err, ErrCombat) {
		t.Fatal("attack across protected boundary allowed", err)
	}
	now = now.Add(150 * time.Millisecond)
	if p, err := combat.Move(pilot, Input{DX: -1}); err != nil || p.Zone != "pvp" {
		t.Fatal("west exit did not enter PvP", p.Position, err)
	}
	before := combat.get(peer).hp
	if _, err := combat.Attack(pilot, "player:"+peer.ID, "basic", nil); err != nil || combat.get(peer).hp >= before {
		t.Fatal("legal attack failed", err)
	}
	now = now.Add(150 * time.Millisecond)
	if p, err := combat.Move(pilot, Input{DX: 1}); err != nil || p.Zone != "safe" {
		t.Fatal("could not return to safe city", p.Position, err)
	}
	place(peer, 1896)
	if p := s.respawn(peer.ID, &auth.TutorialProgress{IslandDiscovered: true}); p.Map != "farol_vigilia" || p.Zone != "safe" {
		t.Fatal("I01 defeat must return to the registered city", p)
	}
}

func TestAncoradouroMigratesOldSafeLogout(t *testing.T) {
	s := New()
	c := NewCombat(s)
	d := []byte(`{"version":1,"geography_revision":1,"architecture_revision":3,"players":{"pilot":{"position":{"character_id":"pilot","map":"farol_vigilia","zone":"safe","x":1899,"z":-485},"hp":117,"max_hp":200,"energy":90}}}`)
	if err := c.Restore(NewGather(s), d); err != nil {
		t.Fatal(err)
	}
	if p := s.State("pilot"); p.Map != "farol_vigilia" || p.Zone != "safe" || p.X < 1907 || c.players["pilot"].hp != 117 {
		t.Fatal("safe logout or HP lost", p)
	}
}

package world

import (
	"encoding/json"
	"math"
	"testing"
)

func TestArchitectureKeepsNPCApproachesWalkable(t *testing.T) {
	s := New()
	for _, npc := range npcCatalog {
		reachable := false
		for radius := 1.0; radius < InteractionDistance && !reachable; radius += .2 {
			for i := 0; i < 32; i++ {
				angle := float64(i) * math.Pi / 16
				if s.Walkable(npc.X+radius*math.Cos(angle), npc.Z+radius*math.Sin(angle)) {
					reachable = true
					break
				}
			}
		}
		if !reachable {
			t.Errorf("NPC %s has no walkable approach", npc.ID)
		}
	}
}

func TestRegistrarShortcutFollowsNewLocation(t *testing.T) {
	s := New()
	npc, ok := NPCByID("sela")
	if !ok {
		t.Fatal("registrar missing")
	}
	pos := s.MoveToResidenceRegistrar("fixture")
	if !s.Walkable(pos.X, pos.Z) || !s.NearNPC("fixture", npc) {
		t.Fatal("invalid registrar approach", pos)
	}
}

func TestArchitectureRestoresLegacyPositionAtExpandedWall(t *testing.T) {
	m := New()
	c := NewCombat(m)
	start := Position{Map: "bravamar", Zone: "safe", CharacterID: "fixture"}
	for _, box := range m.geom.Boxes {
		if box.ID == "guild" {
			start.X, start.Z = box.X+box.HX-.1, box.Z
			break
		}
	}
	if m.Walkable(start.X, start.Z) {
		t.Fatal("fixture must overlap expanded architecture")
	}
	data, err := json.Marshal(checkpoint{Version: 1, Players: map[string]savedPlayer{
		start.CharacterID: {Position: start, HP: 60, MaxHP: 200},
	}})
	if err != nil {
		t.Fatal(err)
	}
	if err := c.Restore(NewGather(m), data); err != nil {
		t.Fatal(err)
	}
	p := m.State(start.CharacterID)
	if p.Map != start.Map || !m.Walkable(p.X, p.Z) || distance(start.X, start.Z, p.X, p.Z) > 2 || c.players[start.CharacterID].hp != 60 {
		t.Fatal("legacy position or combat state lost", p)
	}
}

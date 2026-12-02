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

func TestTownServicesReachableFromSpawn(t *testing.T) {
	s := New()
	start := s.State("walker")
	const step = .4
	type cell struct{ x, z int }
	queue := []cell{{}}
	seen := map[cell]bool{{}: true}
	reached := map[string]bool{}
	for i := 0; i < len(queue); i++ {
		p := queue[i]
		x, z := start.X+float64(p.x)*step, start.Z+float64(p.z)*step
		for id, npc := range npcCatalog {
			if npc.Region == "" && distance(x, z, npc.X, npc.Z) < InteractionDistance-.2 {
				reached[id] = true
			}
		}
		for _, direction := range []cell{{1, 0}, {-1, 0}, {0, 1}, {0, -1}} {
			next := cell{p.x + direction.x, p.z + direction.z}
			if seen[next] {
				continue
			}
			seen[next] = true
			nx, nz := start.X+float64(next.x)*step, start.Z+float64(next.z)*step
			if s.Region(nx, nz) == "bravamar" && s.Walkable(nx, nz) && s.Walkable((x+nx)/2, (z+nz)/2) {
				queue = append(queue, next)
			}
		}
	}
	for id, npc := range npcCatalog {
		if npc.Region == "" && !reached[id] {
			t.Errorf("NPC %s disconnected from Bravamar spawn", id)
		}
	}
}

func TestOpenStructuresLeaveClearPassages(t *testing.T) {
	s := New()
	// The gazebo interior and the mine arch opening must be walkable at ground level.
	if !s.Walkable(0, -18.6) {
		t.Error("gazebo center blocked")
	}
	if !s.Walkable(s.regions.RustOffset[0]-3, s.regions.RustOffset[1]-34) {
		t.Error("mine arch center blocked")
	}
}

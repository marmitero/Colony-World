package world

import (
	_ "embed"
	"encoding/json"
	"math"
)

//go:embed npcs.json
var npcData []byte

type NPC struct {
	Region string  `json:"region,omitempty"`
	ID     string  `json:"id"`
	Name   string  `json:"name"`
	Role   string  `json:"role"`
	X      float64 `json:"x"`
	Z      float64 `json:"z"`
	Color  string  `json:"color"`
	Bio    string  `json:"bio"`
	Dialog string  `json:"dialog"`
	Asset  string  `json:"asset"`
}

const InteractionDistance = 2.8

var npcCatalog = func() map[string]NPC {
	var list []NPC
	if err := json.Unmarshal(npcData, &list); err != nil {
		panic(err)
	}
	out := map[string]NPC{}
	for _, n := range list {
		out[n.ID] = n
	}
	return out
}()

func NPCByID(id string) (NPC, bool) { n, ok := npcCatalog[id]; return n, ok }
func (s *Service) NearNPC(character string, n NPC) bool {
	p := s.State(character)
	region := n.Region
	if region == "" {
		region = "bravamar"
	}
	return p.Boat == "" && p.Instance == "" && p.Map == region && math.Hypot(p.X-n.X, p.Z-n.Z) <= InteractionDistance
}

func (s *Service) NearAnyNPC(character string, ids ...string) bool {
	for _, id := range ids {
		if npc, ok := NPCByID(id); ok && s.NearNPC(character, npc) {
			return true
		}
	}
	return false
}
func (s *Service) NearRecipeNPC(character string, recipeNPC string) bool {
	if recipeNPC == "tovan" {
		return s.NearAnyNPC(character, recipeNPC, "forja_mestra")
	}
	return s.NearAnyNPC(character, recipeNPC)
}

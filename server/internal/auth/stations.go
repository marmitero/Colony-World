package auth

import (
	_ "embed"
	"encoding/json"
)

type Station struct {
	ID         string `json:"id"`
	Name       string `json:"name"`
	NPC        string `json:"npc"`
	Profession string `json:"profession"`
	Tier       int    `json:"tier"`
}

//go:embed stations.json
var stationData []byte
var stations = func() map[string]Station {
	var list []Station
	if err := json.Unmarshal(stationData, &list); err != nil {
		panic(err)
	}
	out := map[string]Station{}
	for _, s := range list {
		if s.ID == "" || s.NPC == "" || s.Tier < 1 {
			panic("invalid station")
		}
		if _, ok := out[s.ID]; ok {
			panic("duplicate station")
		}
		out[s.ID] = s
	}
	return out
}()

func StationByID(id string) (Station, bool) { s, ok := stations[id]; return s, ok }

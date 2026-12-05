// voyage_fixture creates two licensed local QA characters in a new temporary directory.
package main

import (
	"colony.world/server/internal/auth"
	"colony.world/server/internal/world"
	"encoding/json"
	"flag"
	"fmt"
	"log"
	"os"
)

func main() {
	farol := flag.Bool("farol", false, "start the local test characters at the Farol da Vigília quay")
	coroa := flag.Bool("coroa", false, "start the local test characters near the western entrance to Coroa da Ilha")
	flag.Parse()
	if *farol && *coroa {
		log.Fatal("choose either -farol or -coroa")
	}

	dir, err := os.MkdirTemp("", "colony-voyage-")
	if err != nil {
		log.Fatal(err)
	}
	seed := auth.SeedVoyageFixture
	if *coroa {
		seed = auth.SeedCoroaFixture
	}
	players, err := seed(dir)
	if err != nil {
		log.Fatal(err)
	}
	type entry struct {
		Position world.Position `json:"position"`
		HP       int            `json:"hp"`
		MaxHP    int            `json:"max_hp"`
		Energy   int            `json:"energy"`
	}
	saved := map[string]entry{}
	for i, ch := range players {
		position := world.Position{X: -375 + float64(i), Z: 1016.2, Map: "porto_junco", Zone: "safe", CharacterID: ch.ID}
		if *coroa {
			position.X, position.Z, position.Map, position.Zone = 1892+float64(i), -894, "escarpa_vento", "pvp"
		} else if *farol {
			position.X, position.Z, position.Map = 1970+float64(i), -420, "farol_vigilia"
		}
		saved[ch.ID] = entry{position, ch.MaxHP(), ch.MaxHP(), ch.MaxEnergy()}
	}
	data, err := json.Marshal(map[string]any{"version": 1, "architecture_revision": 3, "geography_revision": 5, "players": saved})
	if err != nil {
		log.Fatal(err)
	}
	s, err := auth.Open(dir)
	if err != nil {
		log.Fatal(err)
	}
	if err = s.SaveWorld(data); err != nil {
		log.Fatal(err)
	}
	fmt.Println(dir)
}

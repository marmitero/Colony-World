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
	costa := flag.Bool("costa", false, "start at the northern trail of Ancoradouro da Névoa with Costa Cortante test equipment")
	flag.Parse()
	if *farol && *costa {
		log.Fatal("choose either -farol or -costa")
	}

	dir, err := os.MkdirTemp("", "colony-voyage-")
	if err != nil {
		log.Fatal(err)
	}
	seed := auth.SeedVoyageFixture
	if *costa {
		seed = auth.SeedCostaFixture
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
		if *costa {
			position.X, position.Z, position.Map, position.Zone = 1778+float64(i), -548, "ancoradouro_nevoa", "pvp"
		} else if *farol {
			position.X, position.Z, position.Map = 1970+float64(i), -420, "farol_vigilia"
		}
		saved[ch.ID] = entry{position, ch.MaxHP(), ch.MaxHP(), ch.MaxEnergy()}
	}
	data, err := json.Marshal(map[string]any{"version": 1, "architecture_revision": 3, "geography_revision": 3, "players": saved})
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

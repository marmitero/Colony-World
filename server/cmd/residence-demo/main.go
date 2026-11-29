// Creates a disposable P1.3 demonstration in an exclusively new directory.
// Not linked into the gameplay server. No modifications to an existing save.
package main

import (
	"colony.world/server/internal/auth"
	"colony.world/server/internal/world"
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
)

func must(err error) {
	if err != nil {
		panic(err)
	}
}
func main() {
	if len(os.Args) != 2 {
		fmt.Fprintln(os.Stderr, "usage: residence-demo <new-directory>")
		os.Exit(2)
	}
	dir := os.Args[1]
	must(os.Mkdir(dir, 0700))
	s, e := auth.Open(dir)
	must(e)
	m := world.New()
	combat := world.NewCombat(m)
	gather := world.NewGather(m)
	for _, v := range []struct{ email, name string }{{"residencia@demo.test", "Terranova"}, {"visitante@demo.test", "Visitante"}} {
		_, e = s.Register(v.email, "ColonyDemo2026!")
		must(e)
		l, e := s.Login(v.email, "ColonyDemo2026!")
		must(e)
		r, e := s.CreateCharacter(l.Token, auth.CharacterInput{Slot: 1, Name: v.name, Appearance: auth.Appearance{Body: "standard", Outfit: "earth"}})
		must(e)
		_, e = s.ChangeCharacter(l.Token, r.Slots[0].ID, "select")
		must(e)
		combat.State(*r.Slots[0])
	}
	must(s.SaveWorld(combat.Checkpoint(gather)))
	f := filepath.Join(dir, "characters-v1.json")
	b, e := os.ReadFile(f)
	must(e)
	var data map[string]any
	must(json.Unmarshal(b, &data))
	for _, r := range data["rosters"].(map[string]any) {
		c := r.(map[string]any)["slots"].([]any)[0].(map[string]any)
		c["gold"] = 10000
		c["tutorial"] = map[string]any{"phase": "orientation_offer", "visits": []string{}, "land_deed_unlocked": true}
		p := data["world"].(map[string]any)["players"].(map[string]any)[c["id"].(string)].(map[string]any)["position"].(map[string]any)
		p["x"] = 13
		p["z"] = -13.5
	}
	b, e = json.MarshalIndent(data, "", "  ")
	must(e)
	must(os.WriteFile(f, b, 0600))
	fmt.Println("P1.3 demonstration created in", dir)
}

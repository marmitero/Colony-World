package auth

import (
	"os"
)

// SeedVoyageFixture is called only by the standalone local QA command, which
// owns a newly created temporary directory. It does not start a web server.
func SeedVoyageFixture(dir string) ([]Character, error) {
	return seedVoyageFixture(dir, false)
}

// SeedTempestadeFixture outfits the two local QA characters for the northern headland route.
func SeedTempestadeFixture(dir string) ([]Character, error) {
	return seedVoyageFixture(dir, true)
}

func seedVoyageFixture(dir string, tempestade bool) ([]Character, error) {
	if entries, err := os.ReadDir(dir); err != nil || len(entries) != 0 {
		return nil, ErrInvalid
	}
	s, err := Open(dir)
	if err != nil {
		return nil, err
	}
	const password = "Travessia-P32-local"
	var characters []Character
	for _, person := range [][2]string{{"piloto@local.test", "Piloto"}, {"tripulante@local.test", "Tripulante"}} {
		if _, err := s.Register(person[0], password); err != nil {
			return nil, err
		}
		login, err := s.Login(person[0], password)
		if err != nil {
			return nil, err
		}
		roster, err := s.CreateCharacter(login.Token, CharacterInput{Slot: 1, Name: person[1], Appearance: Appearance{Body: "standard", Outfit: "ocean"}})
		if err != nil {
			return nil, err
		}
		id := roster.Slots[0].ID
		if _, err := s.ChangeCharacter(login.Token, id, "select"); err != nil {
			return nil, err
		}
		ch, err := s.PrepareVoyageTest(login.Token, id)
		if err != nil {
			return nil, err
		}
		if tempestade {
			ch, err = s.mutateProgress(login.Token, id, func(c *Character, p *Progression) error {
				if c.add("weapon_steel_sword", 1) != 1 || c.add("armor_metal", 1) != 1 || c.add("potion_health", 4) != 4 || c.add("tool_iron_pickaxe", 1) != 1 {
					return ErrInventory
				}
				p.Points += (50-c.Level)*5 - 215
				c.Level = 50
				p.Attributes.Strength += 110
				p.Attributes.Agility += 20
				p.Attributes.Vitality += 85
				c.Gatherer = &Profession{Level: 10}
				progress := initialTutorial(c.Tutorial)
				progress.IslandDiscovered = true
				c.Tutorial = &progress
				equipment := c.Equipped()
				equipment.Weapon = "weapon_steel_sword"
				equipment.Chest = "armor_metal"
				equipment.Pickaxe = "tool_iron_pickaxe"
				c.Equipment = &equipment
				return nil
			})
			if err != nil {
				return nil, err
			}
		}
		characters = append(characters, ch)
	}
	return characters, nil
}

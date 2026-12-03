package auth

import (
	"os"
)

// SeedVoyageFixture is called only by the standalone local QA command, which
// owns a newly created temporary directory. It does not start a web server.
func SeedVoyageFixture(dir string) ([]Character, error) {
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
		ch, err := s.mutateProgress(login.Token, id, func(c *Character, p *Progression) error {
			c.Level = VoyageLevel
			p.Points = 5 * (VoyageLevel - 1)
			c.Tutorial = &TutorialProgress{Phase: "not_started", Visits: []string{}, VoyageStage: 3, PortoDiscovered: true, CoastSupplies: coastSuppliesDone}
			return nil
		})
		if err != nil {
			return nil, err
		}
		characters = append(characters, ch)
	}
	return characters, nil
}

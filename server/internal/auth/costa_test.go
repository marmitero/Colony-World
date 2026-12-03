package auth

import (
	"errors"
	"testing"
)

func TestCoastSuppliesDiscoveryAndCooking(t *testing.T) {
	save := t.TempDir()
	s, err := Open(save)
	if err != nil {
		t.Fatal(err)
	}
	const email, password = "coast@example.test", "fixture-only-password-123"
	if _, err := s.Register(email, password); err != nil {
		t.Fatal(err)
	}
	login, err := s.Login(email, password)
	if err != nil {
		t.Fatal(err)
	}
	roster, err := s.CreateCharacter(login.Token, CharacterInput{1, "ViajanteDasMares", Appearance{Body: "standard", Outfit: "earth"}})
	if err != nil {
		t.Fatal(err)
	}
	id := roster.Slots[0].ID
	if _, err := s.ChangeCharacter(login.Token, id, "select"); err != nil {
		t.Fatal(err)
	}
	token := login.Token
	if _, err = s.InteractTutorial(token, id, "porto_intendente", "coast_supplies_accept"); !errors.Is(err, ErrTutorialAction) {
		t.Fatal("accepted at wrong NPC", err)
	}
	if _, err = s.InteractTutorial(token, id, "varzea_barqueiro", "coast_supplies_accept"); err != nil {
		t.Fatal(err)
	}
	d, err := s.InteractTutorial(token, id, "porto_cozinheiro", "coast_supplies_show")
	if err != nil || d.Quest.Progress.CoastSupplies != coastSuppliesActive {
		t.Fatal("completed without supplies", d, err)
	}
	if _, err = s.InteractTutorial(token, id, "porto_intendente", "porto_register"); err != nil {
		t.Fatal(err)
	}
	if _, err = s.PrepareResidenceTest(token, id); err != nil {
		t.Fatal(err)
	}
	if _, err = s.Buy(token, id, "porto_boticaria", "water"); err != nil {
		t.Fatal("cannot buy water at the local botica", err)
	}
	if _, err = s.Buy(token, id, "porto_boticaria", "weapon_iron_sword"); !errors.Is(err, ErrInventory) {
		t.Fatal("sold an unrelated vendor's item", err)
	}
	for _, item := range []string{"tide_fish", "dew_herb"} {
		for i := 0; i < 2; i++ {
			if _, err = s.AwardGather(token, id, item, "hand", false); err != nil {
				t.Fatal(item, err)
			}
		}
	}
	d, err = s.InteractTutorial(token, id, "porto_cozinheiro", "coast_supplies_show")
	if err != nil || d.Quest.Progress.CoastSupplies != coastSuppliesDone || !d.Quest.Progress.PortoDiscovered {
		t.Fatal("supplies or discovery not recorded", d, err)
	}
	ch, err := s.Craft(token, id, "fish_broth")
	if err != nil || ch.Quantity("fish_broth") != 1 || ch.Quantity("water") != 0 || ch.Quantity("tide_fish") < 1 {
		t.Fatal("bad broth transaction", ch.Inventory, err)
	}
	ch, err = s.ConsumeBuff(token, id, "fish_broth")
	if err != nil || ch.Quantity("fish_broth") != 0 || ch.AttackFactor(s.now()) != 1.07 {
		t.Fatal("broth effect or consumption missing", ch.Buffs, err)
	}
	s, err = Open(save)
	if err != nil {
		t.Fatal(err)
	}
	login, err = s.Login(email, password)
	if err != nil {
		t.Fatal(err)
	}
	q, err := s.Tutorial(login.Token)
	if err != nil || !q.Progress.PortoDiscovered || q.Progress.CoastSupplies != coastSuppliesDone {
		t.Fatal("coastal progress did not survive restart", q, err)
	}
}

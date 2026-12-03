package auth

import (
	"errors"
	"fmt"
	"testing"
	"time"
)

func TestP113EconomySimulation(t *testing.T) {
	dir := t.TempDir()
	s, err := Open(dir)
	if err != nil {
		t.Fatal(err)
	}
	now := time.Now().UTC()
	s.now = func() time.Time { return now }
	const startingGold = 1000
	const password = "fixture-only-password-123"
	type actor struct{ token, id, email string }
	create := func(name string) actor {
		t.Helper()
		email := name + "@example.test"
		if _, e := s.Register(email, password); e != nil {
			t.Fatal(e)
		}
		login, e := s.Login(email, password)
		if e != nil {
			t.Fatal(e)
		}
		roster, e := s.CreateCharacter(login.Token, CharacterInput{1, name, Appearance{Body: "standard", Outfit: "earth"}})
		if e != nil {
			t.Fatal(e)
		}
		a := actor{login.Token, roster.Slots[0].ID, email}
		if _, e = s.ChangeCharacter(a.token, a.id, "select"); e != nil {
			t.Fatal(e)
		}
		if _, e = s.mutateProgress(a.token, a.id, func(c *Character, _ *Progression) error {
			c.Gold = startingGold
			c.Gatherer = &Profession{Level: 10}
			c.Careers[Preparer] = Profession{Level: 10}
			return nil
		}); e != nil {
			t.Fatal(e)
		}
		return a
	}
	refiner, preparer, buyer := create("Refiner"), create("Preparer"), create("Buyer")
	seed := func(a actor, item string, quantity int) {
		t.Helper()
		if _, e := s.mutateProgress(a.token, a.id, func(c *Character, _ *Progression) error {
			if c.add(item, quantity) != quantity {
				return ErrInventory
			}
			return nil
		}); e != nil {
			t.Fatal(item, e)
		}
	}
	craft := func(a actor, recipe string, count int) {
		t.Helper()
		for i := 0; i < count; i++ {
			if _, e := s.Craft(a.token, a.id, recipe); e != nil {
				t.Fatal(recipe, e)
			}
			now = now.Add(time.Minute)
		}
	}
	market := func(a actor, in MarketInput) {
		t.Helper()
		if _, e := s.MarketAction(a.token, a.id, in); e != nil {
			t.Fatal(in, e)
		}
	}
	claim := func(a actor, item string) { market(a, MarketInput{Op: "claim", Item: item}) }
	trade := func(from, to actor, item string, price, quantity int) {
		t.Helper()
		market(from, MarketInput{Op: "place", Side: "sell", Item: item, Price: price, Quantity: quantity})
		market(to, MarketInput{Op: "place", Side: "buy", Item: item, Price: price, Quantity: quantity})
		claim(from, "gold")
		claim(to, item)
	}
	contract := func(a actor, in ContractInput) {
		t.Helper()
		if _, e := s.ContractAction(a.token, a.id, in); e != nil {
			t.Fatal(in, e)
		}
	}
	contractID := func(status string) int {
		t.Helper()
		for _, item := range s.ContractView(buyer.id).Entries {
			if item.Mine && item.Status == status {
				return item.ID
			}
		}
		t.Fatal("missing contract", status)
		return 0
	}
	check := func(wantGold int) {
		t.Helper()
		total := 0
		for _, a := range []actor{refiner, preparer, buyer} {
			c, e := s.Selected(a.token)
			if e != nil {
				t.Fatal(e)
			}
			total += c.Gold
			if c.Market.Gold != 0 || len(c.Market.Items) != 0 || len(s.MarketView(a.id).Orders) != 0 {
				t.Fatal("unsettled market or custody", c.Name)
			}
			for _, item := range []string{"meadow_fiber", "meadow_clay", "charcoal", "wheat", "water", "honey", "dew_herb", "fiber_wrap", "clay_flask", "travel_bread", "honey_infusion"} {
				if c.Quantity(item) != 0 {
					t.Fatal("unexpected balance", c.Name, item, c.Quantity(item))
				}
			}
		}
		if total != wantGold {
			t.Fatalf("gold = %d; expected %d", total, wantGold)
		}
	}
	const cycles = 8
	for cycle := 0; cycle < cycles; cycle++ {
		seed(refiner, "meadow_fiber", 2)
		seed(refiner, "meadow_clay", 2)
		seed(refiner, "charcoal", 1)
		seed(preparer, "wheat", 4)
		seed(preparer, "honey", 2)
		seed(preparer, "dew_herb", 2)
		for i := 0; i < 4; i++ {
			if _, e := s.Buy(preparer.token, preparer.id, "nilo", "water"); e != nil {
				t.Fatal(e)
			}
		}
		request := ContractInput{Op: "create", Item: "travel_bread", Quantity: 4, Reward: 25, Hours: 1, RequestID: fmt.Sprintf("p113-bread-%02d", cycle)}
		contract(buyer, request)
		contract(buyer, request)
		id := contractID("open")
		contract(preparer, ContractInput{Op: "accept", ID: id})
		delivery := ContractInput{Op: "deliver", ID: id}
		if _, e := s.ContractAction(preparer.token, preparer.id, delivery); !errors.Is(e, ErrContract) {
			t.Fatal("delivery without supplies", e)
		}

		craft(refiner, "fiber_wrap", 1)
		craft(refiner, "clay_flask", 1)
		trade(refiner, preparer, "fiber_wrap", 10, 2)
		trade(refiner, preparer, "clay_flask", 10, 2)
		craft(preparer, "travel_bread", 2)
		craft(preparer, "honey_infusion", 2)
		contract(preparer, delivery)
		if _, e := s.ContractAction(preparer.token, preparer.id, delivery); !errors.Is(e, ErrContract) {
			t.Fatal("repeated delivery", e)
		}
		claim(preparer, "gold")
		claim(buyer, "travel_bread")
		trade(preparer, buyer, "honey_infusion", 15, 4)
		for _, item := range []string{"travel_bread", "honey_infusion"} {
			for i := 0; i < 4; i++ {
				if _, e := s.ConsumeBuff(buyer.token, buyer.id, item); e != nil {
					t.Fatal(item, e)
				}
			}
		}
		// Water 4 G, contract 1 G, two input trades 3 G each, infusion trade 7 G.
		check(3*startingGold - (cycle+1)*18)
	}
	contract(buyer, ContractInput{Op: "create", Item: "travel_bread", Quantity: 4, Reward: 25, Hours: 1, RequestID: "p113-expiry"})
	refresh := func(a *actor) {
		t.Helper()
		l, e := s.Login(a.email, password)
		if e != nil {
			t.Fatal(e)
		}
		a.token = l.Token
	}
	now = now.Add(2 * time.Hour)
	refresh(&buyer)
	contract(buyer, ContractInput{Op: "inspect"})
	claim(buyer, "gold")
	s, err = Open(dir)
	if err != nil {
		t.Fatal(err)
	}
	s.now = func() time.Time { return now }
	refresh(&refiner)
	refresh(&preparer)
	refresh(&buyer)
	check(3*startingGold - cycles*18 - 1)
	t.Logf("%d cycles, %d consumables used, %d G in confirmed sinks including expiry", cycles, cycles*8, cycles*18+1)
}

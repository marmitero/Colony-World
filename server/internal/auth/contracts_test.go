package auth

import (
	"errors"
	"testing"
	"time"
)

func TestContractsEscrowLifecycle(t *testing.T) {
	dir := t.TempDir()
	s, e := Open(dir)
	if e != nil {
		t.Fatal(e)
	}
	now := time.Now().UTC()
	s.now = func() time.Time { return now }
	create := func(mail, name string) (string, string) {
		t.Helper()
		if _, e := s.Register(mail, "fixture-only-password-123"); e != nil {
			t.Fatal(e)
		}
		l, e := s.Login(mail, "fixture-only-password-123")
		if e != nil {
			t.Fatal(e)
		}
		r, e := s.CreateCharacter(l.Token, CharacterInput{1, name, Appearance{Body: "standard", Outfit: "earth"}})
		if e != nil {
			t.Fatal(e)
		}
		id := r.Slots[0].ID
		if _, e = s.ChangeCharacter(l.Token, id, "select"); e != nil {
			t.Fatal(e)
		}
		if _, e = s.mutateProgress(l.Token, id, func(c *Character, _ *Progression) error { c.Gold = 100; c.add("pine_log", 8); return nil }); e != nil {
			t.Fatal(e)
		}
		return l.Token, id
	}
	ta, a := create("contract-owner@example.test", "Owner")
	tb, b := create("contract-worker@example.test", "Worker")
	tc, c := create("contract-other@example.test", "Other")
	act := func(token, id string, in ContractInput) Character {
		t.Helper()
		v, e := s.ContractAction(token, id, in)
		if e != nil {
			t.Fatal(in, e)
		}
		return v
	}
	bad := func(token, id string, in ContractInput) {
		t.Helper()
		if _, e := s.ContractAction(token, id, in); !errors.Is(e, ErrContract) {
			t.Fatalf("expected refusal: %+v %v", in, e)
		}
	}
	in := ContractInput{Op: "create", Item: "pine_log", Quantity: 5, Reward: 50, Hours: 1, RequestID: "fixture-create-1"}
	if v := act(ta, a, in); v.Gold != 49 {
		t.Fatal(v.Gold)
	}
	if v := act(ta, a, in); v.Gold != 49 || len(s.ContractView(a).Entries) != 1 {
		t.Fatal("duplicate create")
	}
	id := s.ContractView(a).Entries[0].ID
	bad(ta, a, ContractInput{Op: "accept", ID: id})
	alt, e := s.CreateCharacter(ta, CharacterInput{2, "OwnerAlt", Appearance{Body: "standard", Outfit: "earth"}})
	if e != nil {
		t.Fatal(e)
	}
	altID := alt.Slots[1].ID
	if _, e = s.ChangeCharacter(ta, altID, "select"); e != nil {
		t.Fatal(e)
	}
	bad(ta, altID, ContractInput{Op: "accept", ID: id})
	if _, e = s.ChangeCharacter(ta, a, "select"); e != nil {
		t.Fatal(e)
	}

	act(tb, b, ContractInput{Op: "accept", ID: id})
	bad(tc, c, ContractInput{Op: "accept", ID: id})
	bad(ta, a, ContractInput{Op: "cancel", ID: id})
	bad(tc, c, ContractInput{Op: "deliver", ID: id})
	if _, e = s.ChangeCharacter(tb, b, "delete"); !errors.Is(e, ErrMarket) {
		t.Fatal("delete with accepted contract", e)
	}
	act(tb, b, ContractInput{Op: "abandon", ID: id})
	act(tc, c, ContractInput{Op: "accept", ID: id})
	v := act(tc, c, ContractInput{Op: "deliver", ID: id})
	if v.Quantity("pine_log") != 3 || v.Market.Gold != 50 || v.Career("merchant").XP != 5 {
		t.Fatal(v)
	}
	bad(tc, c, ContractInput{Op: "deliver", ID: id})
	owner, _ := s.Selected(ta)
	if owner.Market.Items["pine_log"] != 5 || owner.Gold != 49 {
		t.Fatal(owner)
	}
	in.RequestID = "fixture-create-2"
	in.Reward = 20
	in.Quantity = 10
	act(ta, a, in)
	id = s.ContractView(a).Entries[1].ID
	act(tb, b, ContractInput{Op: "accept", ID: id})
	bad(tb, b, ContractInput{Op: "deliver", ID: id})
	v, _ = s.Selected(tb)
	if v.Quantity("pine_log") != 8 || v.Market.Gold != 0 {
		t.Fatal("failed delivery mutated")
	}
	now = now.Add(2 * time.Hour)
	la, e := s.Login("contract-owner@example.test", "fixture-only-password-123")
	if e != nil {
		t.Fatal(e)
	}
	lb, e := s.Login("contract-worker@example.test", "fixture-only-password-123")
	if e != nil {
		t.Fatal(e)
	}
	ta, tb = la.Token, lb.Token
	bad(tb, b, ContractInput{Op: "deliver", ID: id})
	owner, _ = s.Selected(ta)
	if owner.Market.Gold != 20 || s.ContractView(a).Entries[1].Status != "expired" {
		t.Fatal(owner)
	}
	in.RequestID = "fixture-create-3"
	in.Reward = 10
	in.Quantity = 1
	act(ta, a, in)
	id = s.ContractView(a).Entries[2].ID
	act(ta, a, ContractInput{Op: "cancel", ID: id})
	bad(ta, a, ContractInput{Op: "cancel", ID: id})
	owner, _ = s.Selected(ta)
	if owner.Market.Gold != 30 || owner.Gold != 17 || owner.Market.Items["pine_log"] != 5 {
		t.Fatal(owner)
	}
	reopened, e := Open(dir)
	if e != nil {
		t.Fatal(e)
	}
	view := reopened.ContractView(a)
	if len(view.Entries) != 3 || view.Wallet.Gold != 30 || view.Wallet.Items["pine_log"] != 5 {
		t.Fatal(view)
	}
	if reopened.ContractView(c).Wallet.Gold != 50 {
		t.Fatal("lost payout")
	}
}

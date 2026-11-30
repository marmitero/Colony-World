package auth

import (
	"errors"
	"testing"
	"time"
)

func TestMarketAtomicMatching(t *testing.T) {
	dir := t.TempDir()
	s, e := Open(dir)
	if e != nil {
		t.Fatal(e)
	}
	now := time.Now()
	s.now = func() time.Time { return now }
	create := func(email, name string) (string, string) {
		t.Helper()
		_, err := s.Register(email, "fixture-only-password-123")
		if err != nil {
			t.Fatal(err)
		}
		l, err := s.Login(email, "fixture-only-password-123")
		if err != nil {
			t.Fatal(err)
		}
		r, err := s.CreateCharacter(l.Token, CharacterInput{1, name, Appearance{Body: "standard", Outfit: "earth"}})
		if err != nil {
			t.Fatal(err)
		}
		id := r.Slots[0].ID
		_, err = s.ChangeCharacter(l.Token, id, "select")
		if err != nil {
			t.Fatal(err)
		}
		_, err = s.mutateProgress(l.Token, id, func(c *Character, _ *Progression) error { c.Gold = 100; c.add("pine_log", 8); return nil })
		if err != nil {
			t.Fatal(err)
		}
		return l.Token, id
	}
	ta, a := create("seller@example.test", "Seller")
	tb, b := create("buyer@example.test", "Buyer")
	act := func(token, id string, in MarketInput) Character {
		t.Helper()
		c, e := s.MarketAction(token, id, in)
		if e != nil {
			t.Fatal(in, e)
		}
		return c
	}
	c := act(ta, a, MarketInput{Op: "place", Side: "sell", Item: "pine_log", Price: 10, Quantity: 5})
	if c.Gold != 99 || c.Quantity("pine_log") != 3 {
		t.Fatal(c)
	}
	if _, e = s.MarketAction(tb, b, MarketInput{Op: "place", Side: "buy", Item: "pine_log", Price: 100, Quantity: 100}); !errors.Is(e, ErrMarket) {
		t.Fatal(e)
	}
	c, _ = s.Selected(tb)
	if c.Gold != 100 {
		t.Fatal("failed order charged")
	}
	c = act(tb, b, MarketInput{Op: "place", Side: "buy", Item: "pine_log", Price: 12, Quantity: 3})
	if c.Gold != 63 || c.Market.Gold != 6 || c.Market.Items["pine_log"] != 3 || c.Career("merchant").XP != 3 {
		t.Fatal(c)
	}
	c, _ = s.Selected(ta)
	if c.Market.Gold != 28 || c.Career("merchant").XP != 3 {
		t.Fatal(c)
	}
	v := s.MarketView(a)
	if len(v.Orders) != 1 || v.Orders[0].Remaining != 2 || !v.Orders[0].Mine {
		t.Fatal(v)
	}
	if _, e = s.ChangeCharacter(ta, a, "delete"); !errors.Is(e, ErrMarket) {
		t.Fatal("delete with escrow", e)
	}
	if _, e = s.MarketAction(tb, b, MarketInput{Op: "cancel", OrderID: v.Orders[0].ID}); !errors.Is(e, ErrMarket) {
		t.Fatal("cancel other", e)
	}
	c = act(ta, a, MarketInput{Op: "cancel", OrderID: v.Orders[0].ID})
	if c.Market.Items["pine_log"] != 2 || len(s.MarketView(a).Orders) != 0 {
		t.Fatal(c)
	}
	c = act(ta, a, MarketInput{Op: "claim", Item: "gold"})
	if c.Gold != 127 {
		t.Fatal(c)
	}
	c = act(ta, a, MarketInput{Op: "claim", Item: "pine_log"})
	if c.Quantity("pine_log") != 5 {
		t.Fatal(c)
	}
	c = act(tb, b, MarketInput{Op: "claim", Item: "gold"})
	if c.Gold != 69 {
		t.Fatal(c)
	}
	c = act(tb, b, MarketInput{Op: "claim", Item: "pine_log"})
	if c.Quantity("pine_log") != 11 {
		t.Fatal(c)
	}
	// Crossed orders belonging to one account remain distinct (no own-account fills).
	act(ta, a, MarketInput{Op: "place", Side: "sell", Item: "pine_log", Price: 5, Quantity: 1})
	rr, e := s.CreateCharacter(ta, CharacterInput{2, "SellerAlt", Appearance{Body: "standard", Outfit: "earth"}})
	if e != nil {
		t.Fatal(e)
	}
	alt := rr.Slots[1].ID
	_, e = s.ChangeCharacter(ta, alt, "select")
	if e != nil {
		t.Fatal(e)
	}
	_, e = s.mutateProgress(ta, alt, func(c *Character, _ *Progression) error { c.Gold = 100; return nil })
	if e != nil {
		t.Fatal(e)
	}
	c = act(ta, alt, MarketInput{Op: "place", Side: "buy", Item: "pine_log", Price: 10, Quantity: 1})
	if len(s.MarketView(alt).Orders) != 2 || len(c.Market.Items) != 0 || c.Career("merchant").XP != 0 {
		t.Fatal("same-account match", c)
	}
	s, e = Open(dir)
	if e != nil {
		t.Fatal(e)
	}
	s.now = func() time.Time { return now }
	if len(s.MarketView(alt).Orders) != 2 {
		t.Fatal("book persisted")
	}
	c, e = s.Selected(tb)
	if e != nil || c.Gold != 69 || c.Quantity("pine_log") != 11 || c.Career("merchant").XP != 3 {
		t.Fatal(c, e)
	}
}

func TestMarketPriceTimePriorityAndBuyEscrow(t *testing.T) {
	s, e := Open(t.TempDir())
	if e != nil {
		t.Fatal(e)
	}
	create := func(n string) (string, string) {
		t.Helper()
		email := n + "@example.test"
		_, err := s.Register(email, "fixture-only-password-123")
		if err != nil {
			t.Fatal(err)
		}
		l, err := s.Login(email, "fixture-only-password-123")
		if err != nil {
			t.Fatal(err)
		}
		r, err := s.CreateCharacter(l.Token, CharacterInput{1, n, Appearance{Body: "standard", Outfit: "earth"}})
		if err != nil {
			t.Fatal(err)
		}
		id := r.Slots[0].ID
		_, err = s.ChangeCharacter(l.Token, id, "select")
		if err != nil {
			t.Fatal(err)
		}
		_, err = s.mutateProgress(l.Token, id, func(c *Character, _ *Progression) error { c.Gold = 1000; c.add("pine_log", 10); return nil })
		if err != nil {
			t.Fatal(err)
		}
		return l.Token, id
	}
	t1, a := create("First")
	t2, b := create("Second")
	t3, c := create("Third")
	act := func(tok, id string, i MarketInput) Character {
		t.Helper()
		v, e := s.MarketAction(tok, id, i)
		if e != nil {
			t.Fatal(i, e)
		}
		return v
	}
	act(t1, a, MarketInput{Op: "place", Side: "buy", Item: "pine_log", Price: 10, Quantity: 2})
	act(t2, b, MarketInput{Op: "place", Side: "buy", Item: "pine_log", Price: 10, Quantity: 3})
	act(t2, b, MarketInput{Op: "place", Side: "buy", Item: "pine_log", Price: 12, Quantity: 1})
	seller := act(t3, c, MarketInput{Op: "place", Side: "sell", Item: "pine_log", Price: 8, Quantity: 4})
	v := s.MarketView(c)
	if len(v.Orders) != 1 || v.Orders[0].Remaining != 2 || v.Orders[0].Price != 10 {
		t.Fatal(v)
	}
	av := s.MarketView(a)
	bv := s.MarketView(b)
	if av.Wallet.Items["pine_log"] != 2 || bv.Wallet.Items["pine_log"] != 2 || seller.Market.Gold != 39 {
		t.Fatal(av, bv, seller.Market)
	}
	// Buy escrow remaining is 20; cancellation refunds only unmatched principal.
	after := act(t2, b, MarketInput{Op: "cancel", OrderID: v.Orders[0].ID})
	if after.Market.Gold != 20 {
		t.Fatal(after.Market)
	}
}

func TestInstantPurchaseExactOffer(t *testing.T) {
	s, e := Open(t.TempDir())
	if e != nil {
		t.Fatal(e)
	}
	makePlayer := func(name string) (string, string) {
		t.Helper()
		email := name + "@example.test"
		_, e := s.Register(email, "fixture-only-password-123")
		if e != nil {
			t.Fatal(e)
		}
		l, e := s.Login(email, "fixture-only-password-123")
		if e != nil {
			t.Fatal(e)
		}
		r, e := s.CreateCharacter(l.Token, CharacterInput{1, name, Appearance{Body: "standard", Outfit: "earth"}})
		if e != nil {
			t.Fatal(e)
		}
		id := r.Slots[0].ID
		_, e = s.ChangeCharacter(l.Token, id, "select")
		if e != nil {
			t.Fatal(e)
		}
		_, e = s.mutateProgress(l.Token, id, func(c *Character, _ *Progression) error { c.Gold = 100; return nil })
		if e != nil {
			t.Fatal(e)
		}
		return l.Token, id
	}
	ta, a := makePlayer("Seller")
	tb, b := makePlayer("Buyer")
	if _, e = s.MarketAction(ta, a, MarketInput{Op: "place", Side: "sell", Item: "pine_log", Price: 10, Quantity: 3}); !errors.Is(e, ErrMarket) {
		t.Fatal("absent inventory", e)
	}
	c, _ := s.Selected(ta)
	if c.Gold != 100 {
		t.Fatal("charged rejected sale")
	}
	_, e = s.mutateProgress(ta, a, func(c *Character, _ *Progression) error { c.add("pine_log", 3); return nil })
	if e != nil {
		t.Fatal(e)
	}
	_, e = s.MarketAction(ta, a, MarketInput{Op: "place", Side: "sell", Item: "pine_log", Price: 10, Quantity: 3})
	if e != nil {
		t.Fatal(e)
	}
	o := s.MarketView(b).Orders[0]
	for _, in := range []MarketInput{
		{Op: "take", OrderID: o.ID, Item: "pine_log", Price: 11, Quantity: 2},
		{Op: "take", OrderID: o.ID, Item: "pine_log", Price: 10, Quantity: 4},
	} {
		if _, e = s.MarketAction(tb, b, in); !errors.Is(e, ErrMarket) {
			t.Fatal("stale offer", e)
		}
	}
	c, _ = s.Selected(tb)
	if c.Gold != 100 || len(s.MarketView(b).Orders) != 1 {
		t.Fatal("rejected purchase changed state")
	}
	c, e = s.MarketAction(tb, b, MarketInput{Op: "take", OrderID: o.ID, Item: "pine_log", Price: 10, Quantity: 2})
	if e != nil || c.Gold != 80 || c.Market.Items["pine_log"] != 2 || len(s.MarketView(b).Orders) != 1 {
		t.Fatal(c, e)
	}
	if _, e = s.MarketAction(tb, b, MarketInput{Op: "take", OrderID: o.ID, Item: "pine_log", Price: 10, Quantity: 2}); !errors.Is(e, ErrMarket) {
		t.Fatal("remaining quantity", e)
	}
}

package auth

import (
	"errors"
	"sort"
	"time"
)

var ErrMarket = errors.New("market unavailable")

const MarketOrderLimit = 20
const MarketBookLimit = 1000
const MarketMaxQuantity = 100
const MarketMaxPrice = 100000
const MarketMaxCredit = 1000000000

type MarketOrder struct {
	ID        int    `json:"id"`
	Owner     string `json:"owner"`
	Side      string `json:"side"`
	Item      string `json:"item"`
	Price     int    `json:"price"`
	Remaining int    `json:"remaining"`
}
type MarketBook struct {
	NextID int           `json:"next_id"`
	Orders []MarketOrder `json:"orders"`
}
type MarketReceipt struct {
	Side     string    `json:"side"`
	Item     string    `json:"item"`
	Quantity int       `json:"quantity"`
	Price    int       `json:"price"`
	Tax      int       `json:"tax"`
	At       time.Time `json:"at"`
}
type MarketWallet struct {
	Gold    int             `json:"gold"`
	Items   map[string]int  `json:"items,omitempty"`
	History []MarketReceipt `json:"history,omitempty"`
	XPDay   string          `json:"xp_day,omitempty"`
	XPToday int             `json:"xp_today,omitempty"`
}
type MarketInput struct {
	Op       string `json:"op"`
	Side     string `json:"side"`
	Item     string `json:"item"`
	Price    int    `json:"price"`
	Quantity int    `json:"quantity"`
	OrderID  int    `json:"order_id"`
}
type MarketOrderView struct {
	ID        int    `json:"id"`
	Side      string `json:"side"`
	Item      string `json:"item"`
	Price     int    `json:"price"`
	Remaining int    `json:"remaining"`
	Mine      bool   `json:"mine"`
}
type MarketView struct {
	Orders []MarketOrderView `json:"orders"`
	Wallet MarketWallet      `json:"wallet"`
}

func marketTradable(id string) bool {
	i, ok := ItemByID(id)
	return ok && !i.Bound
}
func validMarketWallet(c *Character) bool {
	w := c.Market
	if w.Gold < 0 || w.Gold > MarketMaxCredit || w.XPToday < 0 || w.XPToday > 100 || len(w.History) > 20 {
		return false
	}
	for _, receipt := range w.History {
		if !oneOf(receipt.Side, "buy", "sell") || !marketTradable(receipt.Item) || receipt.Quantity < 1 || receipt.Quantity > MarketMaxQuantity || receipt.Price < 1 || receipt.Price > MarketMaxPrice || receipt.Tax < 0 || receipt.Tax > receipt.Price*receipt.Quantity || receipt.At.IsZero() {
			return false
		}
	}
	for item, n := range w.Items {
		if !marketTradable(item) || n <= 0 || n > MarketMaxCredit {
			return false
		}
	}
	return true
}
func marketLocate(m map[string]Roster, id string) (*Character, string, int) {
	for account, r := range m {
		for i, c := range r.Slots {
			if c != nil && c.ID == id && c.DeleteAt == nil {
				return c, account, i
			}
		}
	}
	return nil, "", 0
}
func validMarketBook(b MarketBook, m map[string]Roster) bool {
	if b.NextID < 0 || len(b.Orders) > MarketBookLimit {
		return false
	}
	ids := map[int]bool{}
	counts := map[string]int{}
	for _, o := range b.Orders {
		c, _, _ := marketLocate(m, o.Owner)
		if c == nil || o.ID <= 0 || o.ID > b.NextID || ids[o.ID] || !oneOf(o.Side, "buy", "sell") || !marketTradable(o.Item) || o.Price < 1 || o.Price > MarketMaxPrice || o.Remaining < 1 || o.Remaining > MarketMaxQuantity {
			return false
		}
		ids[o.ID] = true
		counts[o.Owner]++
		if counts[o.Owner] > MarketOrderLimit {
			return false
		}
	}
	return true
}
func (s *Service) MarketView(id string) MarketView {
	s.mu.Lock()
	defer s.mu.Unlock()
	view := MarketView{Orders: []MarketOrderView{}}
	if c, _, _ := marketLocate(s.characters, id); c != nil {
		view.Wallet = cloneMarketWallet(c.Market)
	}
	for _, o := range s.market.Orders {
		view.Orders = append(view.Orders, MarketOrderView{o.ID, o.Side, o.Item, o.Price, o.Remaining, o.Owner == id})
	}
	return view
}
func cloneMarketWallet(w MarketWallet) MarketWallet {
	n := w
	n.Items = map[string]int{}
	for k, v := range w.Items {
		n.Items[k] = v
	}
	n.History = append([]MarketReceipt{}, w.History...)
	return n
}
func marketClone(m map[string]Roster, id string) (*Character, string) {
	c, account, i := marketLocate(m, id)
	if c == nil {
		return nil, ""
	}
	next := *c
	next.Inventory = append([]ItemStack{}, c.Inventory...)
	next.Careers = map[string]Profession{}
	for k, v := range c.Careers {
		next.Careers[k] = v
	}
	next.Market = cloneMarketWallet(c.Market)
	r := m[account]
	r.Slots[i] = &next
	m[account] = r
	return &next, account
}
func MarketListingFee(total int) int { return max(1, (total*2+99)/100) }
func marketTax(total int) int        { return min(total-1, (total*5+99)/100) }
func creditGold(c *Character, n int) bool {
	if n < 0 || c.Market.Gold > MarketMaxCredit-n {
		return false
	}
	c.Market.Gold += n
	return true
}
func creditItem(c *Character, item string, n int) bool {
	if n < 0 || c.Market.Items[item] > MarketMaxCredit-n {
		return false
	}
	c.Market.Items[item] += n
	return true
}
func marketXP(c *Character, total, tax int, now time.Time) {
	if tax <= 0 || total < 10 {
		return
	}
	day := now.UTC().Format("2006-01-02")
	if c.Market.XPDay != day {
		c.Market.XPDay = day
		c.Market.XPToday = 0
	}
	gain := min(100-c.Market.XPToday, min(10, total/10))
	p := c.Career("merchant")
	if gain <= 0 || p.Level >= 50 {
		return
	}
	c.Market.XPToday += gain
	p.XP += gain
	for p.Level < 50 && p.XP >= XPRequired(p.Level) {
		p.XP -= XPRequired(p.Level)
		p.Level++
	}
	if p.Level == 50 {
		p.XP = 0
	}
	c.Careers["merchant"] = p
}
func marketReceipt(c *Character, r MarketReceipt) {
	c.Market.History = append([]MarketReceipt{r}, c.Market.History...)
	if len(c.Market.History) > 20 {
		c.Market.History = c.Market.History[:20]
	}
}
func (s *Service) hasMarketAssets(id string) bool {
	c, _, _ := marketLocate(s.characters, id)
	if c != nil && (c.Market.Gold > 0 || len(c.Market.Items) > 0) {
		return true
	}
	for _, o := range s.market.Orders {
		if o.Owner == id {
			return true
		}
	}
	return false
}

// MarketAction commits both rosters, book and mailboxes using the existing single
// atomic file replacement. Candidate copies are discarded if any check fails.
func (s *Service) MarketAction(token, id string, in MarketInput) (Character, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	a, e := s.meLocked(token)
	if e != nil {
		return Character{}, e
	}
	if s.characters[a.ID].SelectedID != id {
		return Character{}, ErrCharacterMissing
	}
	m := s.copyRosters()
	actor, actorAccount := marketClone(m, id)
	if actor == nil {
		return Character{}, ErrCharacterMissing
	}
	book := MarketBook{s.market.NextID, append([]MarketOrder{}, s.market.Orders...)}
	now := s.now()
	switch in.Op {
	case "place":
		if !oneOf(in.Side, "buy", "sell") || !marketTradable(in.Item) || in.Price < 1 || in.Price > MarketMaxPrice || in.Quantity < 1 || in.Quantity > MarketMaxQuantity {
			return Character{}, ErrMarket
		}
		n := 0
		for _, o := range book.Orders {
			if o.Owner == id {
				n++
			}
		}
		if n >= MarketOrderLimit || len(book.Orders) >= MarketBookLimit {
			return Character{}, ErrMarket
		}
		total := in.Price * in.Quantity
		fee := MarketListingFee(total)
		if actor.Gold < fee {
			return Character{}, ErrMarket
		}
		actor.Gold -= fee
		if in.Side == "buy" {
			if actor.Gold < total {
				return Character{}, ErrMarket
			}
			actor.Gold -= total
		} else {
			eq := actor.Equipped()
			if in.Item == eq.Weapon || in.Item == eq.Chest || in.Item == eq.Pickaxe || in.Item == eq.Axe || !actor.remove(in.Item, in.Quantity) {
				return Character{}, ErrMarket
			}
		}
		book.NextID++
		incoming := MarketOrder{book.NextID, id, in.Side, in.Item, in.Price, in.Quantity}
		// Match the best price, then oldest ID. The resting order sets price.
		candidates := []int{}
		for i, o := range book.Orders {
			if o.Side == incoming.Side || o.Item != incoming.Item {
				continue
			}
			_, account, _ := marketLocate(m, o.Owner)
			if account == "" || account == actorAccount {
				continue
			}
			if incoming.Side == "buy" && o.Price <= incoming.Price || incoming.Side == "sell" && o.Price >= incoming.Price {
				candidates = append(candidates, i)
			}
		}
		sort.Slice(candidates, func(i, j int) bool {
			a, b := book.Orders[candidates[i]], book.Orders[candidates[j]]
			if a.Price == b.Price {
				return a.ID < b.ID
			}
			if incoming.Side == "buy" {
				return a.Price < b.Price
			}
			return a.Price > b.Price
		})
		for _, i := range candidates {
			if incoming.Remaining == 0 {
				break
			}
			resting := &book.Orders[i]
			counter, _ := marketClone(m, resting.Owner)
			if counter == nil {
				return Character{}, ErrMarket
			}
			qty := min(resting.Remaining, incoming.Remaining)
			gross := qty * resting.Price
			tax := marketTax(gross)
			buyer, seller := actor, counter
			buyPrice := incoming.Price
			if incoming.Side == "sell" {
				buyer, seller = counter, actor
				buyPrice = resting.Price
			}
			if !creditItem(buyer, incoming.Item, qty) || !creditGold(buyer, qty*(buyPrice-resting.Price)) || !creditGold(seller, gross-tax) {
				return Character{}, ErrMarket
			}
			marketReceipt(buyer, MarketReceipt{"buy", incoming.Item, qty, resting.Price, 0, now})
			marketReceipt(seller, MarketReceipt{"sell", incoming.Item, qty, resting.Price, tax, now})
			marketXP(buyer, gross, tax, now)
			marketXP(seller, gross, tax, now)
			resting.Remaining -= qty
			incoming.Remaining -= qty
		}
		kept := []MarketOrder{}
		for _, o := range book.Orders {
			if o.Remaining > 0 {
				kept = append(kept, o)
			}
		}
		if incoming.Remaining > 0 {
			kept = append(kept, incoming)
		}
		book.Orders = kept
	case "take":
		// An instant purchase is bound to the offer and confirmed unit price;
		// stale or partially depleted offers never produce a different order.
		found := false
		for i, o := range book.Orders {
			if o.ID != in.OrderID {
				continue
			}
			seller, account := marketClone(m, o.Owner)
			if seller == nil || account == actorAccount || o.Side != "sell" || o.Item != in.Item || o.Price != in.Price || in.Quantity < 1 || in.Quantity > o.Remaining {
				return Character{}, ErrMarket
			}
			gross := o.Price * in.Quantity
			if actor.Gold < gross {
				return Character{}, ErrMarket
			}
			tax := marketTax(gross)
			actor.Gold -= gross
			if !creditItem(actor, o.Item, in.Quantity) || !creditGold(seller, gross-tax) {
				return Character{}, ErrMarket
			}
			marketReceipt(actor, MarketReceipt{"buy", o.Item, in.Quantity, o.Price, 0, now})
			marketReceipt(seller, MarketReceipt{"sell", o.Item, in.Quantity, o.Price, tax, now})
			marketXP(actor, gross, tax, now)
			marketXP(seller, gross, tax, now)
			book.Orders[i].Remaining -= in.Quantity
			if book.Orders[i].Remaining == 0 {
				book.Orders = append(book.Orders[:i], book.Orders[i+1:]...)
			}
			found = true
			break
		}
		if !found {
			return Character{}, ErrMarket
		}
	case "cancel":
		found := false
		for i, o := range book.Orders {
			if o.ID != in.OrderID || o.Owner != id {
				continue
			}
			ok := false
			if o.Side == "buy" {
				ok = creditGold(actor, o.Price*o.Remaining)
			} else {
				ok = creditItem(actor, o.Item, o.Remaining)
			}
			if !ok {
				return Character{}, ErrMarket
			}
			book.Orders = append(book.Orders[:i], book.Orders[i+1:]...)
			found = true
			break
		}
		if !found {
			return Character{}, ErrMarket
		}
	case "claim":
		if in.Item == "gold" {
			if actor.Market.Gold <= 0 || actor.Gold > MarketMaxCredit-actor.Market.Gold {
				return Character{}, ErrMarket
			}
			actor.Gold += actor.Market.Gold
			actor.Market.Gold = 0
		} else {
			n := actor.Market.Items[in.Item]
			if n <= 0 {
				return Character{}, ErrMarket
			}
			added := actor.add(in.Item, n)
			if added <= 0 {
				return Character{}, ErrMarket
			}
			if added == n {
				delete(actor.Market.Items, in.Item)
			} else {
				actor.Market.Items[in.Item] -= added
			}
		}
	default:
		return Character{}, ErrMarket
	}
	previous := s.market
	s.market = book
	if e = s.writeRosters(m); e != nil {
		s.market = previous
		return Character{}, e
	}
	return *actor, nil
}

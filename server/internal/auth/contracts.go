package auth

import (
	"errors"
	"sort"
	"time"
)

var ErrContract = errors.New("contract unavailable")

const ContractBookLimit = 500
const ContractOwnerLimit = 10
const ContractWorkerLimit = 5
const ContractMaxReward = 100000

type Contract struct {
	ID         int       `json:"id"`
	Owner      string    `json:"owner"`
	Worker     string    `json:"worker,omitempty"`
	OwnerName  string    `json:"owner_name"`
	WorkerName string    `json:"worker_name,omitempty"`
	Item       string    `json:"item"`
	Quantity   int       `json:"quantity"`
	Reward     int       `json:"reward"`
	Deadline   time.Time `json:"deadline"`
	Status     string    `json:"status"`
	RequestID  string    `json:"request_id,omitempty"`
	Hours      int       `json:"hours"`
}
type ContractBook struct {
	NextID  int        `json:"next_id"`
	Entries []Contract `json:"entries"`
}
type ContractInput struct {
	Op        string `json:"op"`
	ID        int    `json:"id"`
	Item      string `json:"item"`
	Quantity  int    `json:"quantity"`
	Reward    int    `json:"reward"`
	Hours     int    `json:"hours"`
	RequestID string `json:"request_id"`
}
type ContractViewEntry struct {
	ID         int    `json:"id"`
	OwnerName  string `json:"owner_name"`
	WorkerName string `json:"worker_name"`
	Item       string `json:"item"`
	Category   string `json:"category"`
	Quantity   int    `json:"quantity"`
	Reward     int    `json:"reward"`
	Deadline   int64  `json:"deadline"`
	Status     string `json:"status"`
	Mine       bool   `json:"mine"`
	Working    bool   `json:"working"`
	CanAccept  bool   `json:"can_accept"`
}
type ContractCatalogEntry struct {
	Item     string `json:"item"`
	Category string `json:"category"`
}
type ContractView struct {
	Entries []ContractViewEntry    `json:"entries"`
	Catalog []ContractCatalogEntry `json:"catalog"`
	Now     int64                  `json:"now"`
	Wallet  MarketWallet           `json:"wallet"`
}

func contractCategory(id string) string {
	if !marketTradable(id) {
		return ""
	}
	switch id {
	case "slime_essence", "hide", "meat", "bone", "essence", "bat_wing", "rock_shell", "stone_core", "rust_scrap":
		return "hunt"
	case "pine_log", "copper_ore", "dew_herb", "wild_mushroom", "resin", "iron_ore", "rust_stone", "rock_salt", "meadow_fiber", "meadow_clay":
		return "gather"
	case "pine_plank", "charcoal", "copper_ingot", "iron_ingot", "fiber_wrap", "clay_flask":
		return "refine"
	case "wheat", "pumpkin", "manure", "truffle", "honey", "wax":
		return "farm"
	case "potion_health", "potion_health_t2", "wheat_stew", "pumpkin_stew", "herbal_tea", "honey_tonic", "travel_bread", "honey_infusion":
		return "prepare"
	default:
		return "supply"
	}
}
func contractActive(c Contract) bool { return c.Status == "open" || c.Status == "accepted" }
func ContractFee(reward int) int     { return max(1, (reward+99)/100) }
func validContractBook(b ContractBook, m map[string]Roster) bool {
	if b.NextID < 0 || len(b.Entries) > ContractBookLimit {
		return false
	}
	ids := map[int]bool{}
	owners := map[string]int{}
	workers := map[string]int{}
	requests := map[string]bool{}
	for _, c := range b.Entries {
		if c.ID <= 0 || c.ID > b.NextID || ids[c.ID] || c.Owner == "" || !validName(c.OwnerName) || contractCategory(c.Item) == "" ||
			c.Quantity < 1 || c.Quantity > 100 || c.Reward < 1 || c.Reward > ContractMaxReward || c.Hours < 1 || c.Hours > 72 || c.Deadline.IsZero() ||
			len(c.RequestID) < 8 || len(c.RequestID) > 80 || !oneOf(c.Status, "open", "accepted", "completed", "cancelled", "expired") {
			return false
		}
		ids[c.ID] = true
		key := c.Owner + ":" + c.RequestID
		if requests[key] {
			return false
		}
		requests[key] = true
		if c.Status == "open" && c.Worker != "" {
			return false
		}
		if c.Status == "accepted" || c.Status == "completed" {
			if c.Worker == "" || c.Worker == c.Owner || !validName(c.WorkerName) {
				return false
			}
		}
		if contractActive(c) {
			o, oa, _ := marketLocate(m, c.Owner)
			if o == nil {
				return false
			}
			owners[c.Owner]++
			if owners[c.Owner] > ContractOwnerLimit {
				return false
			}
			if c.Worker != "" {
				w, wa, _ := marketLocate(m, c.Worker)
				if w == nil || oa == wa {
					return false
				}
				workers[c.Worker]++
				if workers[c.Worker] > ContractWorkerLimit {
					return false
				}
			}
		}
	}
	return true
}
func (s *Service) hasContractAssets(id string) bool {
	for _, c := range s.contracts.Entries {
		if contractActive(c) && (c.Owner == id || c.Worker == id) {
			return true
		}
	}
	return false
}
func (s *Service) ContractView(id string) ContractView {
	s.mu.Lock()
	defer s.mu.Unlock()
	now := s.now()
	view := ContractView{Entries: []ContractViewEntry{}, Catalog: []ContractCatalogEntry{}, Now: now.Unix()}
	actor, account, _ := marketLocate(s.characters, id)
	if actor != nil {
		view.Wallet = cloneMarketWallet(actor.Market)
	}
	for item := range catalog {
		if cat := contractCategory(item); cat != "" {
			view.Catalog = append(view.Catalog, ContractCatalogEntry{item, cat})
		}
	}
	sort.Slice(view.Catalog, func(i, j int) bool { return view.Catalog[i].Item < view.Catalog[j].Item })
	for _, c := range s.contracts.Entries {
		mine, working := c.Owner == id, c.Worker == id
		if !mine && !working && (c.Status != "open" || !now.Before(c.Deadline)) {
			continue
		}
		_, ownerAccount, _ := marketLocate(s.characters, c.Owner)
		view.Entries = append(view.Entries, ContractViewEntry{c.ID, c.OwnerName, c.WorkerName, c.Item, contractCategory(c.Item), c.Quantity, c.Reward, c.Deadline.Unix(), c.Status, mine, working, c.Status == "open" && now.Before(c.Deadline) && account != "" && account != ownerAccount})
	}
	return view
}

// A single atomic roster/book commit; expiry is committed independently of a
// subsequent invalid request so a late delivery cannot hold escrow hostage.
func (s *Service) expireContractsLocked(now time.Time) error {
	b := ContractBook{s.contracts.NextID, append([]Contract{}, s.contracts.Entries...)}
	m := s.copyRosters()
	changed := false
	for i := range b.Entries {
		c := &b.Entries[i]
		if !contractActive(*c) || now.Before(c.Deadline) {
			continue
		}
		o, _ := marketClone(m, c.Owner)
		if o == nil {
			return ErrContract
		}
		if !creditGold(o, c.Reward) {
			continue
		} // still locked, retry after custody withdrawal
		c.Status = "expired"
		changed = true
	}
	if !changed {
		return nil
	}
	old := s.contracts
	s.contracts = b
	if e := s.writeRosters(m); e != nil {
		s.contracts = old
		return e
	}
	return nil
}
func (s *Service) ContractAction(token, id string, in ContractInput) (Character, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	a, e := s.meLocked(token)
	if e != nil {
		return Character{}, e
	}
	if s.characters[a.ID].SelectedID != id {
		return Character{}, ErrCharacterMissing
	}
	now := s.now()
	if e = s.expireContractsLocked(now); e != nil {
		return Character{}, e
	}
	m := s.copyRosters()
	actor, account := marketClone(m, id)
	if actor == nil {
		return Character{}, ErrCharacterMissing
	}
	if in.Op == "inspect" {
		return *actor, nil
	}
	b := ContractBook{s.contracts.NextID, append([]Contract{}, s.contracts.Entries...)}
	if in.Op == "create" {
		if contractCategory(in.Item) == "" || in.Quantity < 1 || in.Quantity > 100 || in.Reward < 1 || in.Reward > ContractMaxReward || in.Hours < 1 || in.Hours > 72 || len(in.RequestID) < 8 || len(in.RequestID) > 80 {
			return Character{}, ErrContract
		}
		n := 0
		for _, c := range b.Entries {
			if c.Owner == id && c.RequestID == in.RequestID {
				if c.Item == in.Item && c.Quantity == in.Quantity && c.Reward == in.Reward && c.Hours == in.Hours {
					return *actor, nil
				}
				return Character{}, ErrContract
			}
			if c.Owner == id && contractActive(c) {
				n++
			}
		}
		if n >= ContractOwnerLimit || actor.Gold < in.Reward+ContractFee(in.Reward) {
			return Character{}, ErrContract
		}
		if len(b.Entries) >= ContractBookLimit {
			pruned := false
			for i, c := range b.Entries {
				if !contractActive(c) {
					b.Entries = append(b.Entries[:i], b.Entries[i+1:]...)
					pruned = true
					break
				}
			}
			if !pruned {
				return Character{}, ErrContract
			}
		}
		actor.Gold -= in.Reward + ContractFee(in.Reward)
		b.NextID++
		b.Entries = append(b.Entries, Contract{ID: b.NextID, Owner: id, OwnerName: actor.Name, Item: in.Item, Quantity: in.Quantity, Reward: in.Reward, Deadline: now.Add(time.Duration(in.Hours) * time.Hour).UTC(), Status: "open", RequestID: in.RequestID, Hours: in.Hours})
	} else {
		var c *Contract
		for i := range b.Entries {
			if b.Entries[i].ID == in.ID {
				c = &b.Entries[i]
				break
			}
		}
		if c == nil || !contractActive(*c) || !now.Before(c.Deadline) {
			return Character{}, ErrContract
		}
		switch in.Op {
		case "accept":
			_, oa, _ := marketLocate(m, c.Owner)
			if c.Status != "open" || oa == "" || oa == account {
				return Character{}, ErrContract
			}
			n := 0
			for _, x := range b.Entries {
				if x.Status == "accepted" && x.Worker == id {
					n++
				}
			}
			if n >= ContractWorkerLimit {
				return Character{}, ErrContract
			}
			c.Worker = id
			c.WorkerName = actor.Name
			c.Status = "accepted"
		case "abandon":
			if c.Status != "accepted" || c.Worker != id {
				return Character{}, ErrContract
			}
			c.Worker = ""
			c.WorkerName = ""
			c.Status = "open"
		case "cancel":
			if c.Status != "open" || c.Owner != id || !creditGold(actor, c.Reward) {
				return Character{}, ErrContract
			}
			c.Status = "cancelled"
		case "deliver":
			if c.Status != "accepted" || c.Worker != id {
				return Character{}, ErrContract
			}
			o, oa := marketClone(m, c.Owner)
			if o == nil || oa == account {
				return Character{}, ErrContract
			}
			eq := actor.Equipped()
			if c.Item == eq.Weapon || c.Item == eq.Chest || c.Item == eq.Pickaxe || c.Item == eq.Axe || !actor.remove(c.Item, c.Quantity) {
				return Character{}, ErrContract
			}
			if !creditItem(o, c.Item, c.Quantity) || !creditGold(actor, c.Reward) {
				return Character{}, ErrContract
			}
			marketXP(actor, c.Reward, ContractFee(c.Reward), now)
			c.Status = "completed"
		default:
			return Character{}, ErrContract
		}
	}
	old := s.contracts
	s.contracts = b
	if e = s.writeRosters(m); e != nil {
		s.contracts = old
		return Character{}, e
	}
	return *actor, nil
}

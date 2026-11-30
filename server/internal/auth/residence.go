package auth

import (
	"errors"
	"strings"
	"time"
)

const DeedPrice = 10000
const ResidenceLimit = 32

var ErrResidence = errors.New("residence unavailable")

type Residence struct {
	Farm           []FarmSlot `json:"farm,omitempty"`
	Buildings      []Building `json:"buildings,omitempty"`
	NextBuildingID int        `json:"next_building_id,omitempty"`
	AcquiredAt     time.Time  `json:"acquired_at"`
	Guests         []string   `json:"guests"`
	Requests       []string   `json:"requests"`
}
type Resident struct {
	ID   string `json:"id"`
	Name string `json:"name"`
}
type ResidenceView struct {
	Price    int        `json:"price"`
	Gold     int        `json:"gold"`
	Eligible bool       `json:"eligible"`
	Owned    bool       `json:"owned"`
	Guests   []Resident `json:"guests"`
	Requests []Resident `json:"requests"`
	Access   []Resident `json:"access"`
}

func hasID(ids []string, id string) bool {
	for _, v := range ids {
		if v == id {
			return true
		}
	}
	return false
}
func withoutID(ids []string, id string) []string {
	out := []string{}
	for _, v := range ids {
		if v != id {
			out = append(out, v)
		}
	}
	return out
}
func validResidence(c *Character) bool {
	if c.Residence == nil {
		return true
	}
	r := c.Residence
	if !validFarm(r) || !validBuildings(r) || r.AcquiredAt.IsZero() || len(r.Guests) > ResidenceLimit || len(r.Requests) > ResidenceLimit {
		return false
	}
	seen := map[string]bool{c.ID: true}
	for _, ids := range [][]string{r.Guests, r.Requests} {
		for _, id := range ids {
			if id == "" || seen[id] {
				return false
			}
			seen[id] = true
		}
	}
	return true
}
func (s *Service) PurchaseResidence(token, id string) (Character, error) {
	return s.mutateProgress(token, id, func(c *Character, _ *Progression) error {
		if c.Residence != nil || c.Gold < DeedPrice || c.Tutorial == nil || !c.Tutorial.LandDeedUnlocked {
			return ErrResidence
		}
		c.Gold -= DeedPrice
		c.Residence = &Residence{AcquiredAt: s.now(), Guests: []string{}, Requests: []string{}}
		return nil
	})
}
func (s *Service) residenceCharacter(id string) (*Character, string, int) {
	for owner, r := range s.characters {
		for i, c := range r.Slots {
			if c != nil && c.ID == id && c.DeleteAt == nil {
				return c, owner, i
			}
		}
	}
	return nil, "", 0
}
func (s *Service) residenceNamed(name string) *Character {
	for _, r := range s.characters {
		for _, c := range r.Slots {
			if c != nil && c.DeleteAt == nil && strings.EqualFold(c.Name, strings.TrimSpace(name)) {
				return c
			}
		}
	}
	return nil
}
func (s *Service) ResidenceAccess(guest, owner string) bool {
	s.mu.Lock()
	defer s.mu.Unlock()
	c, _, _ := s.residenceCharacter(owner)
	return c != nil && c.Residence != nil && (guest == owner || hasID(c.Residence.Guests, guest))
}
func (s *Service) ResidenceOwner(name string) string {
	s.mu.Lock()
	defer s.mu.Unlock()
	c := s.residenceNamed(name)
	if c == nil || c.Residence == nil {
		return ""
	}
	return c.ID
}
func (s *Service) ResidenceView(id string) ResidenceView {
	s.mu.Lock()
	defer s.mu.Unlock()
	v := ResidenceView{Price: DeedPrice, Guests: []Resident{}, Requests: []Resident{}, Access: []Resident{}}
	c, _, _ := s.residenceCharacter(id)
	if c == nil {
		return v
	}
	v.Gold = c.Gold
	v.Eligible = c.Tutorial != nil && c.Tutorial.LandDeedUnlocked
	v.Owned = c.Residence != nil
	if c.Residence != nil {
		for _, gid := range c.Residence.Guests {
			if g, _, _ := s.residenceCharacter(gid); g != nil {
				v.Guests = append(v.Guests, Resident{g.ID, g.Name})
			}
		}
		for _, gid := range c.Residence.Requests {
			if g, _, _ := s.residenceCharacter(gid); g != nil {
				v.Requests = append(v.Requests, Resident{g.ID, g.Name})
			}
		}
	}
	for _, roster := range s.characters {
		for _, o := range roster.Slots {
			if o != nil && o.DeleteAt == nil && o.Residence != nil && (o.ID == id || hasID(o.Residence.Guests, id)) {
				v.Access = append(v.Access, Resident{o.ID, o.Name})
			}
		}
	}
	return v
}

// Durable permission changes are tied to the current selected character.
func (s *Service) ResidencePermission(token, id, op, name string) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	a, e := s.meLocked(token)
	if e != nil {
		return e
	}
	if s.characters[a.ID].SelectedID != id {
		return ErrCharacterMissing
	}
	actor, _, _ := s.residenceCharacter(id)
	target := s.residenceNamed(name)
	if actor == nil || target == nil || target.ID == id {
		return ErrResidence
	}
	owner := actor
	guest := target
	if op == "request" {
		owner, guest = target, actor
	}
	if owner.Residence == nil {
		return ErrResidence
	}
	_, account, index := s.residenceCharacter(owner.ID)
	next := *owner
	r := *owner.Residence
	// Remove stale permissions for deleted characters before checking capacity.
	r.Guests = []string{}
	r.Requests = []string{}
	for _, gid := range owner.Residence.Guests {
		if c, _, _ := s.residenceCharacter(gid); c != nil {
			r.Guests = append(r.Guests, gid)
		}
	}
	for _, gid := range owner.Residence.Requests {
		if c, _, _ := s.residenceCharacter(gid); c != nil {
			r.Requests = append(r.Requests, gid)
		}
	}
	switch op {
	case "request":
		if hasID(r.Guests, guest.ID) || hasID(r.Requests, guest.ID) || len(r.Requests) >= ResidenceLimit {
			return ErrResidence
		}
		r.Requests = append(r.Requests, guest.ID)
	case "invite", "approve":
		if op == "approve" && !hasID(r.Requests, guest.ID) {
			return ErrResidence
		}
		if hasID(r.Guests, guest.ID) || len(r.Guests) >= ResidenceLimit {
			return ErrResidence
		}
		r.Guests = append(r.Guests, guest.ID)
		r.Requests = withoutID(r.Requests, guest.ID)
	case "deny":
		r.Requests = withoutID(r.Requests, guest.ID)
	case "revoke":
		r.Guests = withoutID(r.Guests, guest.ID)
	default:
		return ErrResidence
	}
	next.Residence = &r
	m := s.copyRosters()
	roster := m[account]
	roster.Slots[index] = &next
	m[account] = roster
	return s.writeRosters(m)
}

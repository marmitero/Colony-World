package world

import (
	"errors"
	"math"
	"time"

	"colony.world/server/internal/auth"
)

const (
	BoatSpeed      = 5.2
	boatBerthX     = -375.0
	boatBerthZ     = 1023.0
	boatPierZ      = 1017.8
	boatBoardReach = 2.6
)

var ErrNaval = errors.New("manobra indisponível no cais ou para esta tripulação")

type CoastalBoat struct {
	Dock       string    `json:"dock,omitempty"`
	Expedition bool      `json:"expedition,omitempty"`
	Owner      string    `json:"owner"`
	X          float64   `json:"x"`
	Z          float64   `json:"z"`
	Heading    float64   `json:"heading"`
	Moored     bool      `json:"moored"`
	Open       bool      `json:"open"`
	Condition  float64   `json:"condition"`
	Seats      [3]string `json:"seats"`
}

type NavalView struct {
	Quay      string           `json:"quay,omitempty"`
	NearQuay  bool             `json:"near_quay"`
	CanMoor   bool             `json:"can_moor"`
	Licensed  bool             `json:"licensed"`
	Boat      *CoastalBoat     `json:"boat,omitempty"`
	Available bool             `json:"available"`
	Cargo     []auth.ItemStack `json:"cargo"`
}

func (s *Service) NavalView(ch auth.Character, p Position) *NavalView {
	s.mu.Lock()
	defer s.mu.Unlock()
	if p.Instance != "" || (p.Boat == "" && p.Map != "farol_vigilia" && distance(p.X, p.Z, boatBerthX, boatPierZ) > 165 &&
		(s.boat.Owner == "" || distance(p.X, p.Z, s.boat.X, s.boat.Z) > InterestRadius)) {
		return nil
	}
	quay, near := nearestQuay(p)
	_, moor := nearestBerth(s.boat.X, s.boat.Z, s.boat.Expedition)
	v := &NavalView{Cargo: ch.BoatCargo, Available: s.canCommission(), NearQuay: near && p.Boat == "", Quay: quay.ID, CanMoor: moor, Licensed: ch.VoyageLicensed()}
	if s.boat.Owner != "" && (p.Boat != "" || distance(p.X, p.Z, s.boat.X, s.boat.Z) <= 185) {
		b := s.boat
		v.Boat = &b
	}
	return v
}

// A brief timeout preserves a reconnecting captain's seat. After the grace
// period, the boat and anyone still aboard are recovered to the quay.
func (s *Service) canCommission() bool {
	return s.boat.Owner == "" || (s.boat.Moored && s.boat.Seats == [3]string{} && s.now().Sub(s.boatActivity) >= 2*time.Minute)
}

func (s *Service) RefreshBoat(id string) {
	s.mu.Lock()
	defer s.mu.Unlock()
	b := &s.boat
	if id == b.Owner {
		s.boatActivity = s.now()
	}
	for seat, sailor := range b.Seats {
		if sailor == "" || sailor == id || s.now().Sub(s.states[sailor].last) < 30*time.Second {
			continue
		}
		if seat == 0 && !b.Moored {
			s.moorBoat(berthByID(b.Dock))
		}
		s.landSailor(sailor)
	}
}

func (s *Service) BoatAction(id, op string, license ...bool) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	v, ok := s.states[id]
	if !ok || v.Instance != "" {
		return ErrNaval
	}
	b := &s.boat
	quay, near := nearestQuay(v.Position)
	atPier := v.Boat == "" && near
	sameDock := atPier && quay.ID == berthByID(b.Dock).ID
	qualified := len(license) > 0 && license[0]
	owner := b.Owner == id
	switch op {
	case "commission":
		if !atPier || (quay.ID != "junco" && !qualified) || !s.canCommission() {
			return ErrNaval
		}
		*b = CoastalBoat{Owner: id, X: boatBerthX, Z: boatBerthZ, Moored: true, Condition: 100}
		b.dockedAt(quay)
		b.Expedition = quay.ID != "junco"
		s.boatActivity = s.now()
	case "outfit":
		if !owner || !sameDock || quay.ID != "junco" || !b.Moored || b.Seats != [3]string{} || b.Expedition || !qualified {
			return ErrNaval
		}
		b.Expedition = true
	case "board":
		if !sameDock || !b.Moored || (b.Expedition && !qualified) || (!owner && (!b.Open || b.Owner == "")) {
			return ErrNaval
		}
		seat := 0
		if !owner {
			for seat = 1; seat < len(b.Seats) && b.Seats[seat] != ""; seat++ {
			}
		}
		if seat == len(b.Seats) {
			return ErrNaval
		}
		b.Seats[seat] = id
		v.Boat, v.Seat = b.Owner, seat
		v.X, v.Z, v.Map, v.Zone = b.X, b.Z, quay.Region, "safe"
		v.last, v.credit = s.now(), 0
		s.states[id] = v
	case "disembark":
		if v.Boat == "" || !b.Moored {
			return ErrNaval
		}
		s.landSailor(id)
	case "depart":
		if !owner || !b.Moored || b.Seats[0] != id || b.Condition < 15 {
			return ErrNaval
		}
		b.Moored = false
		b.Heading = berthByID(b.Dock).Heading
	case "moor":
		dock, close := nearestBerth(b.X, b.Z, b.Expedition)
		if !owner || b.Moored || b.Seats[0] != id || !close {
			return ErrNaval
		}
		s.moorBoat(dock)
	case "permissions":
		if !owner || !sameDock || !b.Moored {
			return ErrNaval
		}
		b.Open = !b.Open
	case "repair":
		if !owner || !sameDock || !b.Moored || b.Condition >= 100 {
			return ErrNaval
		}
		b.Condition = 100
	case "cargo":
		if !owner || !sameDock || !b.Moored {
			return ErrNaval
		}
	case "stow":
		if !owner || !sameDock || !b.Moored || b.Seats != [3]string{} {
			return ErrNaval
		}
		*b = CoastalBoat{}
	case "recover":
		if !owner || v.Boat != id || b.Moored {
			return ErrNaval
		}
		s.moorBoat(berthByID(b.Dock))
	default:
		return ErrNaval
	}
	return nil
}

// MoveToVoyageQuay places a local test character at Porto Junco's boarding point.
func (s *Service) MoveToVoyageQuay(id string) {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.states[id] = entry{Position: boatLanding(id, berthByID("junco")), last: s.now()}
}

func (s *Service) landSailor(id string) {
	v := s.states[id]
	if v.Boat == "" {
		return
	}
	if s.boat.Seats[v.Seat] == id {
		s.boat.Seats[v.Seat] = ""
	}
	v.Position = boatLanding(id, berthByID(s.boat.Dock))
	v.last, v.credit = s.now(), 0
	s.states[id] = v
}

func (s *Service) LeaveBoat(id string) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if s.states[id].Boat == "" {
		return
	}
	if s.boat.Owner == id && !s.boat.Moored {
		s.moorBoat(berthByID(s.boat.Dock))
	}
	s.landSailor(id)
}

func (s *Service) moorBoat(target berth) {
	b := &s.boat
	b.dockedAt(target)
	for _, id := range b.Seats {
		if id == "" {
			continue
		}
		v := s.states[id]
		v.X, v.Z, v.Map = b.X, b.Z, target.Region
		v.credit = 0
		s.states[id] = v
	}
}

// The berth aligns with the existing Porto Junco quay. The basin is a subset
// of the authored sea profile, with hull clearance from coast and quay.
func (s *Service) boatWater(x, z float64) bool {
	if x < -471 || x > -275 || z < boatBerthZ || z > 1095 {
		return false
	}
	g := s.districts["porto_junco"]
	for _, d := range s.regions.Districts {
		if d.ID != "porto_junco" {
			continue
		}
		for _, w := range g.Waters {
			if w.Mode == "sea" {
				// Test landward of the stern, including the local quay corridor.
				return w.blocks(x-d.Origin[0], z-d.Origin[1]-3.3, 0)
			}
		}
	}
	return false
}

func (s *Service) sail(v *entry, dx, dz, dt float64) {
	b := &s.boat
	if b.Moored || b.Seats[0] != v.CharacterID || dt <= 0 || (dx == 0 && dz == 0) {
		return
	}
	n := math.Max(1, math.Hypot(dx, dz))
	speed := BoatSpeed
	if b.Expedition {
		speed = 19.5
		for _, dock := range voyage.Piers {
			if distance(b.X, b.Z, dock.Berth[0], dock.Berth[1]) < 34 {
				speed = BoatSpeed
				break
			}
		}
	}
	if b.Condition < 15 {
		speed *= .55
	}
	x, z := b.X+dx*dt*speed/n, b.Z+dz*dt*speed/n
	if publicShore.area(x, z) != "" || (b.Expedition && !s.voyageWater(x, z)) || (!b.Expedition && !s.boatWater(x, z)) {
		return
	}
	b.Condition = math.Max(0, b.Condition-distance(b.X, b.Z, x, z)*mapWear(b.Expedition))
	b.X, b.Z, b.Heading = x, z, math.Atan2(dx, dz)
	v.X, v.Z = x, z
	if b.Expedition {
		v.Map = "alto_mar"
	}
	for _, id := range b.Seats[1:] {
		if id == "" {
			continue
		}
		crew := s.states[id]
		crew.X, crew.Z, crew.Map = x, z, v.Map
		s.states[id] = crew
	}
}

func mapWear(expedition bool) float64 {
	if expedition {
		return .008
	}
	return .022
}

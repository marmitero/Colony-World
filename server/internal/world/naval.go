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
	Owner     string    `json:"owner"`
	X         float64   `json:"x"`
	Z         float64   `json:"z"`
	Heading   float64   `json:"heading"`
	Moored    bool      `json:"moored"`
	Open      bool      `json:"open"`
	Condition float64   `json:"condition"`
	Seats     [3]string `json:"seats"`
}

type NavalView struct {
	Boat      *CoastalBoat     `json:"boat,omitempty"`
	Available bool             `json:"available"`
	Cargo     []auth.ItemStack `json:"cargo"`
}

func (s *Service) NavalView(ch auth.Character, p Position) *NavalView {
	s.mu.Lock()
	defer s.mu.Unlock()
	if p.Instance != "" || distance(p.X, p.Z, boatBerthX, boatPierZ) > 165 {
		return nil
	}
	v := &NavalView{Cargo: ch.BoatCargo, Available: s.canCommission()}
	if s.boat.Owner != "" {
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
			s.moorBoat()
		}
		s.landSailor(sailor)
	}
}

func (s *Service) BoatAction(id, op string) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	v, ok := s.states[id]
	if !ok || v.Instance != "" {
		return ErrNaval
	}
	b := &s.boat
	atPier := v.Boat == "" && distance(v.X, v.Z, boatBerthX, boatPierZ) <= boatBoardReach
	owner := b.Owner == id
	switch op {
	case "commission":
		if !atPier || !s.canCommission() {
			return ErrNaval
		}
		*b = CoastalBoat{Owner: id, X: boatBerthX, Z: boatBerthZ, Moored: true, Condition: 100}
		s.boatActivity = s.now()
	case "board":
		if !atPier || !b.Moored || (!owner && (!b.Open || b.Owner == "")) {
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
		v.X, v.Z, v.Map, v.Zone = b.X, b.Z, "porto_junco", "safe"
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
		b.Heading = 0
	case "moor":
		if !owner || b.Moored || b.Seats[0] != id || distance(b.X, b.Z, boatBerthX, boatBerthZ) > 6 {
			return ErrNaval
		}
		s.moorBoat()
	case "permissions":
		if !owner || !atPier || !b.Moored {
			return ErrNaval
		}
		b.Open = !b.Open
	case "repair":
		if !owner || !atPier || !b.Moored || b.Condition >= 100 {
			return ErrNaval
		}
		b.Condition = 100
	case "cargo":
		if !owner || !atPier || !b.Moored {
			return ErrNaval
		}
	case "stow":
		if !owner || !atPier || !b.Moored || b.Seats != [3]string{} {
			return ErrNaval
		}
		*b = CoastalBoat{}
	case "recover":
		if !owner || v.Boat != id || b.Moored {
			return ErrNaval
		}
		s.moorBoat()
	default:
		return ErrNaval
	}
	return nil
}

func (s *Service) landSailor(id string) {
	v := s.states[id]
	if v.Boat == "" {
		return
	}
	if s.boat.Seats[v.Seat] == id {
		s.boat.Seats[v.Seat] = ""
	}
	v.Position = Position{X: boatBerthX, Z: boatPierZ, Map: "porto_junco", Zone: "safe", CharacterID: id}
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
		s.moorBoat()
	}
	s.landSailor(id)
}

func (s *Service) moorBoat() {
	b := &s.boat
	b.X, b.Z, b.Heading, b.Moored = boatBerthX, boatBerthZ, 0, true
	for _, id := range b.Seats {
		if id == "" {
			continue
		}
		v := s.states[id]
		v.X, v.Z = b.X, b.Z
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
	if b.Condition < 15 {
		speed *= .55
	}
	x, z := b.X+dx*dt*speed/n, b.Z+dz*dt*speed/n
	if !s.boatWater(x, z) {
		return
	}
	b.Condition = math.Max(0, b.Condition-distance(b.X, b.Z, x, z)*.022)
	b.X, b.Z, b.Heading = x, z, math.Atan2(dx, dz)
	v.X, v.Z = x, z
	for _, id := range b.Seats[1:] {
		if id == "" {
			continue
		}
		crew := s.states[id]
		crew.X, crew.Z = x, z
		s.states[id] = crew
	}
}

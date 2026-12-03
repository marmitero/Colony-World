package world

const ResidenceX = 1000.0
const ResidenceHalf = 16.0

func ResidenceWalkable(x, z float64) bool {
	return x >= ResidenceX-ResidenceHalf+.35 && x <= ResidenceX+ResidenceHalf-.35 && z >= -ResidenceHalf+.35 && z <= ResidenceHalf-.35
}
func (s *Service) EnterResidence(id, owner string) Position {
	s.mu.Lock()
	defer s.mu.Unlock()
	v, ok := s.states[id]
	if !ok {
		v = s.initial(id)
	}
	if v.Instance != "" || v.Boat != "" {
		return v.Position
	}
	previous := v.Position
	p := Position{Map: "residence", Instance: owner, X: ResidenceX, Z: 11, Zone: "safe", CharacterID: id}
	s.states[id] = entry{Position: p, last: s.now(), returnPosition: &previous}
	return p
}
func (s *Service) ExitResidence(id string) Position {
	s.mu.Lock()
	defer s.mu.Unlock()
	v, ok := s.states[id]
	if !ok {
		v = s.initial(id)
	}
	if v.returnPosition != nil {
		v = entry{Position: *v.returnPosition, last: s.now()}
	}
	s.states[id] = v
	return v.Position
}
func (s *Service) DurablePosition(id string) Position {
	s.mu.Lock()
	defer s.mu.Unlock()
	v, ok := s.states[id]
	if !ok {
		v = s.initial(id)
	}
	if v.Boat != "" {
		return Position{X: boatBerthX, Z: boatPierZ, Map: "porto_junco", Zone: "safe", CharacterID: id}
	}
	if v.returnPosition != nil {
		return *v.returnPosition
	}
	return v.Position
}

// Eject revoked visitors; presence is removed immediately. The next heartbeat
// supplies their public position, and cannot continue within the private instance.
func (c *Combat) EjectGuests(owner string, allowed func(string) bool) {
	for id, q := range c.active {
		if q.pos.Instance == owner && !allowed(id) {
			delete(c.active, id)
		}
	}
}

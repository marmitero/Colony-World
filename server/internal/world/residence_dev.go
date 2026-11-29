package world

// MoveToResidenceRegistrar is a fixed development-only destination, not a
// client-selected teleport. Reset movement budget and discard private position.
func (s *Service) MoveToResidenceRegistrar(id string) Position {
	s.mu.Lock()
	defer s.mu.Unlock()
	p := Position{Map: "bravamar", Zone: "safe", CharacterID: id, X: 13, Z: -13.5}
	s.states[id] = entry{Position: p, last: s.now()}
	return p
}


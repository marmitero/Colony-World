package world

// MoveToResidenceRegistrar is a fixed development-only destination, not a
// client-selected teleport. Reset movement budget and discard private position.
func (s *Service) MoveToResidenceRegistrar(id string) Position {
	s.mu.Lock()
	defer s.mu.Unlock()
	registrar, _ := NPCByID("sela")
	p := Position{Map: "bravamar", Zone: "safe", CharacterID: id, X: registrar.X, Z: registrar.Z}
	if !s.relocateAfterResize(&p) {
		p = s.initial(id).Position
	}
	s.states[id] = entry{Position: p, last: s.now()}
	return p
}

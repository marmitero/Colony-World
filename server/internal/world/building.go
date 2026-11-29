package world

import "colony.world/server/internal/auth"

func (s *Service) SetResidenceBuildings(owner string, buildings []auth.Building) {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.residenceBuildings[owner] = buildings
}
func (s *Service) residenceWalkable(owner string, x, z float64) bool {
	if !ResidenceWalkable(x, z) {
		return false
	}
	for _, b := range s.residenceBuildings[owner] {
		if b.Contains(x-ResidenceX, z, .35) {
			return false
		}
	}
	return true
}
func (c *Combat) BuildingOccupied(owner string, b auth.Building) bool {
	c.expire(c.now())
	for _, p := range c.active {
		if p.pos.Instance == owner && b.Contains(p.pos.X-ResidenceX, p.pos.Z, .45) {
			return true
		}
	}
	return false
}

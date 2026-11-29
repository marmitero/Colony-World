package auth

// PrepareResidenceTest is only called by the opt-in local development handler.
// Top up rather than add repeatedly; never charge or grant an already-owned deed.
func (s *Service) PrepareResidenceTest(token, id string) (Character, error) {
	return s.mutateProgress(token, id, func(c *Character, _ *Progression) error {
		if c.Residence != nil {
			return nil
		}
		p := initialTutorial(c.Tutorial)
		p.LandDeedUnlocked = true
		c.Tutorial = &p
		if c.Gold < DeedPrice {
			c.Gold = DeedPrice
		}
		return nil
	})
}


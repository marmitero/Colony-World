package auth

import (
	"errors"
	"math"
)

var ErrAttribute = errors.New("invalid attribute or no available points")

type Attributes struct {
	Strength     int `json:"strength"`
	Agility      int `json:"agility"`
	Intelligence int `json:"intelligence"`
	Vitality     int `json:"vitality"`
	Spirit       int `json:"spirit"`
}
type Progression struct {
	XP         int        `json:"xp"`
	Points     int        `json:"points"`
	Attributes Attributes `json:"attributes"`
}

func BaseProgression() Progression { return Progression{Attributes: Attributes{10, 10, 10, 10, 10}} }
func (c Character) Progress() Progression {
	if c.Progression == nil {
		return BaseProgression()
	}
	return *c.Progression
}
func XPRequired(level int) int {
	if level >= 50 {
		return 0
	}
	k := .35
	if level >= 35 {
		k = 1
	} else if level >= 20 {
		k = .75
	} else if level >= 10 {
		k = .5
	}
	return int(math.Round((90*math.Pow(float64(level), 1.43) + 110) * k))
}
func (c Character) MaxHP() int { return 100 + 12*(c.Level-1) + 10*c.Progress().Attributes.Vitality }
func (c Character) MaxMana() int {
	base := 40 + 3*(c.Level-1) + 6*c.Progress().Attributes.Spirit
	if c.Equipped().Chest == "armor_leather" {
		return int(math.Round(float64(base) * 1.02))
	}
	return base
}
func (c Character) Defense() float64 {
	return .8*float64(c.Progress().Attributes.Vitality) + c.ArmorItem().Armor
}
func (c Character) SwordPower() float64 {
	weapon, ok := c.Weapon()
	if !ok {
		return 0
	}
	return weapon.Power + 1.6*float64(c.Progress().Attributes.Strength)
}
func (c Character) CritChance() float64 {
	return math.Min(.25, .05+.0012*float64(c.Progress().Attributes.Agility-10))
}
func (c Character) KillXP(mobLevel int) int {
	tier := max(1, 1+c.Level/10)
	mobTier := 1
	if mobLevel >= 10 {
		mobTier = 2
	}
	factor := math.Max(.1, 1-.22*float64(max(0, tier-mobTier))) * math.Max(.1, 1-.08*float64(max(0, c.Level-mobLevel)))
	return max(1, int(math.Round(24*float64(mobTier)*factor)))
}

// Mutations are atomic with roster writes; only the server can award XP.
func (s *Service) mutateProgress(token, id string, fn func(*Character, *Progression) error, checkpoint ...[]byte) (Character, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	a, e := s.meLocked(token)
	if e != nil {
		return Character{}, e
	}
	if e = s.expireRosters(); e != nil {
		return Character{}, e
	}
	r := s.characters[a.ID]
	if r.SelectedID != id {
		return Character{}, ErrCharacterMissing
	}
	for i, c := range r.Slots {
		if c == nil || c.ID != id || c.DeleteAt != nil {
			continue
		}
		next := *c
		next.Inventory = append([]ItemStack{}, c.Inventory...)
		next.Careers = make(map[string]Profession, len(c.Careers))
		for k, v := range c.Careers {
			next.Careers[k] = v
		}
		p := c.Progress()
		if e = fn(&next, &p); e != nil {
			return Character{}, e
		}
		next.Progression = &p
		r.Slots[i] = &next
		m := s.copyRosters()
		m[a.ID] = r
		oldWorld := s.world
		if len(checkpoint) > 0 {
			s.world = append([]byte(nil), checkpoint[0]...)
		}
		if e = s.writeRosters(m); e != nil {
			s.world = oldWorld
			return Character{}, e
		}
		return next, nil
	}
	return Character{}, ErrCharacterMissing
}
func awardXP(c *Character, p *Progression, level int) {
	if c.Level >= 50 {
		return
	}
	p.XP += c.KillXP(level)
	for c.Level < 50 && p.XP >= XPRequired(c.Level) {
		p.XP -= XPRequired(c.Level)
		c.Level++
		p.Points += 5
	}
	if c.Level == 50 {
		p.XP = 0
	}
}
func (s *Service) AwardKill(token, id string, mobLevel int) (Character, error) {
	return s.mutateProgress(token, id, func(c *Character, p *Progression) error { awardXP(c, p, mobLevel); return nil })
}
func (s *Service) Allocate(token, id, attribute string) (Character, error) {
	return s.mutateProgress(token, id, func(c *Character, p *Progression) error {
		if p.Points <= 0 {
			return ErrAttribute
		}
		var v *int
		switch attribute {
		case "strength":
			v = &p.Attributes.Strength
		case "agility":
			v = &p.Attributes.Agility
		case "intelligence":
			v = &p.Attributes.Intelligence
		case "vitality":
			v = &p.Attributes.Vitality
		case "spirit":
			v = &p.Attributes.Spirit
		default:
			return ErrAttribute
		}
		if *v >= 120 {
			return ErrAttribute
		}
		*v++
		p.Points--
		return nil
	})
}

func validProgression(c *Character) bool {
	if c.Level < 1 || c.Level > 50 {
		return false
	}
	p := c.Progress()
	a := p.Attributes
	total := 0
	for _, v := range []int{a.Strength, a.Agility, a.Intelligence, a.Vitality, a.Spirit} {
		if v < 10 || v > 120 {
			return false
		}
		total += v - 10
	}
	if p.Points < 0 || total+p.Points != 5*(c.Level-1) || p.XP < 0 {
		return false
	}
	if c.Level == 50 {
		return p.XP == 0
	}
	return p.XP < XPRequired(c.Level)
}

package world

import (
	"encoding/json"
	"errors"
	"math"
	"time"
)

type savedPlayer struct {
	Position   Position  `json:"position"`
	HP         float64   `json:"hp"`
	MaxHP      int       `json:"max_hp"`
	Energy     float64   `json:"energy"`
	DeadAt     time.Time `json:"dead_at"`
	NextAttack time.Time `json:"next_attack"`
	NextSkill  time.Time `json:"next_skill"`
}
type savedMob struct {
	ID     string    `json:"id"`
	DeadAt time.Time `json:"dead_at"`
	Nest   *int      `json:"nest,omitempty"`
}
type savedNode struct {
	ID      string    `json:"id"`
	Charges int       `json:"charges"`
	Ready   time.Time `json:"ready"`
}

const currentGeographyRevision = 7
const legacyRustOriginX = 95.0

type checkpoint struct {
	Boat                 CoastalBoat            `json:"boat"`
	GeographyRevision    int                    `json:"geography_revision,omitempty"`
	Version              int                    `json:"version"`
	ArchitectureRevision int                    `json:"architecture_revision,omitempty"`
	Players              map[string]savedPlayer `json:"players"`
	DeadMobs             []savedMob             `json:"dead_mobs"`
	Nodes                []savedNode            `json:"nodes"`
}

// Only durable facts are saved. Presence, aggro, leases, transient events and patrol goals are rebuilt.
func (c *Combat) Checkpoint(g *Gather) []byte {
	d := checkpoint{Version: 1, ArchitectureRevision: 3, GeographyRevision: currentGeographyRevision, Players: map[string]savedPlayer{}, DeadMobs: []savedMob{}, Nodes: []savedNode{}}
	c.movement.mu.Lock()
	d.Boat = c.movement.boat
	c.movement.mu.Unlock()
	d.Boat.Seats = [3]string{}
	if d.Boat.Owner != "" {
		d.Boat.dockedAt(berthByID(d.Boat.Dock))
	}
	for id, e := range c.players {
		d.Players[id] = savedPlayer{c.movement.DurablePosition(id), e.hp, e.maxHP, e.energy, e.deadAt, e.nextAttack, e.nextSkill}
	}
	for _, m := range c.mobs {
		if m.HP <= 0 {
			saved := savedMob{ID: m.ID, DeadAt: m.deadAt}
			if m.habitat != nil {
				nest := m.nest
				saved.Nest = &nest
			}
			d.DeadMobs = append(d.DeadMobs, saved)
		}
	}
	for _, n := range g.nodes {
		if n.Charges != n.Capacity {
			d.Nodes = append(d.Nodes, savedNode{n.ID, n.Charges, n.ready})
		}
	}
	b, err := json.Marshal(d)
	if err != nil {
		panic(err)
	}
	return b
}
func (c *Combat) Restore(g *Gather, data []byte) error {
	if len(data) == 0 {
		return nil
	}
	var d checkpoint
	if json.Unmarshal(data, &d) != nil || d.Version != 1 || d.GeographyRevision < 0 || d.GeographyRevision > currentGeographyRevision || d.Players == nil {
		return errors.New("invalid world checkpoint")
	}
	if d.Boat.Owner != "" {
		if d.Boat.Condition < 0 || d.Boat.Condition > 100 {
			return errors.New("invalid boat condition")
		}
		d.Boat.dockedAt(berthByID(d.Boat.Dock))
		d.Boat.Seats = [3]string{}
	}
	c.movement.boat = d.Boat
	c.movement.boatActivity = c.movement.now()
	now := c.now()
	for id, p := range d.Players {
		if d.GeographyRevision == 0 {
			// Only the old Ferrugem moved. Preserve the local coordinates,
			// and leave the existing global coordinates of other maps intact.
			if p.Position.Map == "ferrugem" {
				if p.Position.X <= legacyRustOriginX-47.5 || p.Position.X > legacyRustOriginX+47.5 {
					return errors.New("invalid legacy Ferrugem position")
				}
				p.Position.X += c.movement.regions.RustOffset[0] - legacyRustOriginX
			} else if p.Position.Map == "bravamar" && p.Position.X == legacyRustOriginX-47.5 {
				p.Position.X = math.Nextafter(p.Position.X, 0)
			}
		}
		if d.GeographyRevision < 2 && p.Position.Map == "farol_vigilia" &&
			c.movement.Region(p.Position.X, p.Position.Z) == "ancoradouro_nevoa" {
			// A safe logout on the old western slope must not reopen in PvP.
			g, origin := c.movement.regionSurface("farol_vigilia")
			p.Position.X, p.Position.Z = origin[0]+g.Spawn[0], origin[1]+g.Spawn[1]
			c.movement.classify(&p.Position)
		}
		if d.GeographyRevision < 3 && p.Position.Map == "ancoradouro_nevoa" &&
			c.movement.Region(p.Position.X, p.Position.Z) == "costa_cortante" {
			c.movement.classify(&p.Position)
		}
		if d.GeographyRevision < 4 && p.Position.Map == "costa_cortante" &&
			c.movement.Region(p.Position.X, p.Position.Z) == "escarpa_vento" {
			c.movement.classify(&p.Position)
		}
		if d.GeographyRevision < 5 && p.Position.Map == "escarpa_vento" &&
			c.movement.Region(p.Position.X, p.Position.Z) == "coroa_ilha" {
			c.movement.classify(&p.Position)
		}
		if d.GeographyRevision < 6 && p.Position.Map == "coroa_ilha" &&
			c.movement.Region(p.Position.X, p.Position.Z) == "jardim_coral" {
			c.movement.classify(&p.Position)
		}
		if d.GeographyRevision < 7 && p.Position.Map == "jardim_coral" &&
			c.movement.Region(p.Position.X, p.Position.Z) == "falesias_trovao" {
			c.movement.classify(&p.Position)
		}
		if id == "" || p.Position.CharacterID != id || p.MaxHP < 1 || p.HP < 0 || p.HP > float64(p.MaxHP) || p.Energy < 0 || math.IsNaN(p.HP) || c.movement.Region(p.Position.X, p.Position.Z) != p.Position.Map {
			return errors.New("invalid saved player")
		}
		if math.IsNaN(p.Position.X) || math.IsNaN(p.Position.Z) || math.IsInf(p.Position.X, 0) || math.IsInf(p.Position.Z, 0) {
			return errors.New("invalid saved coordinates")
		}
		if !c.movement.Walkable(p.Position.X, p.Position.Z) {
			if (d.ArchitectureRevision >= 3 && !c.movement.onFreshwater(p.Position)) || !c.movement.relocateAfterResize(&p.Position) {
				return errors.New("invalid saved player position")
			}
		}
		c.movement.classify(&p.Position)
		c.movement.states[id] = entry{Position: p.Position, last: now}
		c.players[id] = &encounter{hp: p.HP, maxHP: p.MaxHP, energy: p.Energy, deadAt: p.DeadAt, nextAttack: p.NextAttack, nextSkill: p.NextSkill, last: now, lastFight: now}
	}
	c.initMobs()
	seen := map[string]bool{}
	for _, v := range d.DeadMobs {
		found := false
		for i := range c.mobs {
			m := &c.mobs[i]
			if m.ID == v.ID {
				if seen[v.ID] || v.DeadAt.IsZero() {
					return errors.New("invalid mob checkpoint")
				}
				seen[v.ID] = true
				found = true
				if v.Nest != nil && m.habitat != nil {
					if *v.Nest < 0 || *v.Nest >= len(m.habitat.Points) {
						return errors.New("invalid habitat checkpoint")
					}
					m.nest = *v.Nest
					site := m.habitat.Points[m.nest]
					m.X, m.Z, m.homeX, m.homeZ = site.X, site.Z, site.X, site.Z
				}
				// Pilot respawns check occupancy after the first presence update.
				if m.habitat != nil || now.Sub(v.DeadAt) < m.respawnDelay() {
					m.HP = 0
					m.deadAt = v.DeadAt
					m.State = "dead"
				}
				break
			}
		}
		if !found {
			return errors.New("unknown mob checkpoint")
		}
	}
	seen = map[string]bool{}
	for _, v := range d.Nodes {
		n := g.byID[v.ID]
		if n == nil || seen[v.ID] || v.Charges < 0 || v.Charges > n.Capacity || (v.Charges == 0 && v.Ready.IsZero()) {
			return errors.New("invalid node checkpoint")
		}
		seen[v.ID] = true
		if v.Charges == 0 && !now.Before(v.Ready) {
			continue
		}
		n.Charges = v.Charges
		n.ready = v.Ready
	}
	return nil
}

// Move legacy checkpoints that now intersect an expanded footprint to nearby
// ground in the same region, retaining HP, inventory and progression.
func (s *Service) relocateAfterResize(p *Position) bool {
	for radius := .25; radius <= 8; radius += .25 {
		for i := 0; i < 32; i++ {
			a := float64(i) * math.Pi / 16
			x, z := p.X+radius*math.Cos(a), p.Z+radius*math.Sin(a)
			if s.Region(x, z) == p.Map && s.Walkable(x, z) {
				p.X, p.Z = x, z
				return true
			}
		}
	}
	return false
}

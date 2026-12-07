package world

import (
	_ "embed"
	"encoding/json"
	"fmt"
	"math"
	"time"
)

//go:embed habitats.json
var habitatData []byte

const spawnClearance = 3.0

type habitatPoint struct {
	X     float64 `json:"x"`
	Z     float64 `json:"z"`
	Leash float64 `json:"leash"`
}

type habitat struct {
	ID       string         `json:"id"`
	Region   string         `json:"region"`
	Template string         `json:"template,omitempty"`
	Members  []string       `json:"members"`
	Points   []habitatPoint `json:"points"`
	Respawn  int            `json:"respawn_seconds"`
	Patrol   float64        `json:"patrol_radius"`
	Speed    float64        `json:"patrol_speed"`
	Alert    float64        `json:"alert_radius"`
	Pursuit  float64        `json:"chase_speed"`
	Pause    int            `json:"pause_seconds"`
}

type habitatSlot struct {
	group *habitat
	start int
}

// Existing IDs retain their level, name and rewards. Extra slots use the
// species and level of the first existing member of the same habitat.
func loadHabitats(s *Service, spawns []Spawn) ([]Spawn, map[string]habitatSlot) {
	var groups []habitat
	if err := json.Unmarshal(habitatData, &groups); err != nil {
		panic(err)
	}
	index := make(map[string]int, len(spawns))
	for i, spawn := range spawns {
		index[spawn.ID] = i
	}
	slots := make(map[string]habitatSlot)
	groupsSeen := make(map[string]bool)
	for i := range groups {
		group := &groups[i]
		if group.ID == "" || groupsSeen[group.ID] || len(group.Members) < 3 || len(group.Points) <= len(group.Members) ||
			group.Respawn <= 0 || group.Patrol <= 1.5 || group.Speed <= 0 || group.Alert <= 0 || group.Pursuit <= 0 || group.Pause <= 0 {
			panic(fmt.Sprintf("invalid habitat configuration: %s", group.ID))
		}
		groupsSeen[group.ID] = true
		templateID := group.Template
		if templateID == "" {
			templateID = group.Members[0]
		}
		template, ok := index[templateID]
		if !ok {
			panic(fmt.Sprintf("missing habitat species template: %s", group.ID))
		}
		for k, point := range group.Points {
			if point.Leash < group.Patrol || point.Leash > 13 ||
				s.inlandRegion(point.X, point.Z) != group.Region || !s.Walkable(point.X, point.Z) {
				panic(fmt.Sprintf("invalid spawn point %s[%d] at %.1f, %.1f", group.ID, k, point.X, point.Z))
			}
			for _, previous := range group.Points[:k] {
				if distance(point.X, point.Z, previous.X, previous.Z) < spawnClearance {
					panic(fmt.Sprintf("overlapping points in habitat %s", group.ID))
				}
			}
		}
		for start, id := range group.Members {
			if _, exists := slots[id]; exists || id == "" {
				panic(fmt.Sprintf("duplicate habitat member: %s", id))
			}
			at, exists := index[id]
			if !exists {
				spawn := spawns[template]
				spawn.ID = id
				at = len(spawns)
				spawns = append(spawns, spawn)
				index[id] = at
			}
			if spawns[at].Species != spawns[template].Species || spawns[at].Level != spawns[template].Level {
				panic(fmt.Sprintf("habitat species or level mismatch: %s", id))
			}
			spawns[at].X, spawns[at].Z = group.Points[start].X, group.Points[start].Z
			slots[id] = habitatSlot{group: group, start: start}
		}
	}
	return spawns, slots
}

func (m *Mob) respawnDelay() time.Duration {
	if m.habitat != nil {
		return time.Duration(m.habitat.Respawn) * time.Second
	}
	return time.Duration(30+5*m.Level) * time.Second
}

func (m *Mob) leash() float64 {
	if m.habitat != nil {
		return m.habitat.Points[m.nest].Leash
	}
	return 13
}

func (c *Combat) nearHabitat(m *Mob, ids []string) bool {
	for _, id := range ids {
		p := c.active[id].pos
		// An observer can also be on the other side of a regional boundary.
		if p.Instance == "" && distance(m.homeX, m.homeZ, p.X, p.Z) <= InterestRadius+m.leash()+5 {
			return true
		}
	}
	return false
}

func (c *Combat) habitatSpawn(m *Mob, now time.Time) bool {
	if now.Before(m.nextRespawnCheck) {
		return false
	}
	points := m.habitat.Points
	for offset := 1; offset <= len(points); offset++ {
		nest := (m.nest + offset) % len(points)
		point := points[nest]
		if !c.spawnFree(m, point) {
			continue
		}
		m.nest = nest
		m.homeX, m.homeZ = point.X, point.Z
		m.nextRespawnCheck = time.Time{}
		return true
	}
	m.nextRespawnCheck = now.Add(time.Second)
	return false
}

func (c *Combat) spawnFree(m *Mob, p habitatPoint) bool {
	for id, q := range c.active {
		if q.pos.Instance == "" && c.players[id].hp > 0 && distance(p.X, p.Z, q.pos.X, q.pos.Z) < spawnClearance {
			return false
		}
	}
	for i := range c.mobs {
		other := &c.mobs[i]
		if other != m && other.HP > 0 &&
			(distance(p.X, p.Z, other.X, other.Z) < spawnClearance ||
				other.habitat == m.habitat && other.nest >= 0 && distance(p.X, p.Z, other.homeX, other.homeZ) < spawnClearance) {
			return false
		}
	}
	return true
}

// Only pilot habitats use this guard. Each step remains connected to the
// current nest, so giving up a chase can always take the direct way home.
func (c *Combat) mobPathAllowed(m *Mob, x, z float64) bool {
	if m.habitat == nil {
		return c.movement.Region(x, z) == c.movement.Region(m.homeX, m.homeZ)
	}
	if c.movement.inlandRegion(x, z) != m.habitat.Region {
		return false
	}
	d := distance(m.homeX, m.homeZ, x, z)
	n := int(math.Ceil(d / .45))
	for i := 1; i < n; i++ {
		f := float64(i) / float64(n)
		px, pz := m.homeX+(x-m.homeX)*f, m.homeZ+(z-m.homeZ)*f
		if c.movement.inlandRegion(px, pz) != m.habitat.Region || !c.movement.Walkable(px, pz) {
			return false
		}
	}
	return true
}

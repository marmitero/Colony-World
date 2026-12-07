package world

import (
	"colony.world/server/internal/auth"
	_ "embed"
	"encoding/json"
	"errors"
	"math"
	"math/rand/v2"
	"sort"
	"strings"
	"time"
)

//go:embed mobs.json
var mobData []byte
var ErrCombat = errors.New("combat action unavailable")

const lowLevelAggroMaxLevel = 10
const lowLevelAlertRadius = 2.4
const worldStepInterval = 50 * time.Millisecond

type Spawn struct {
	ID      string  `json:"id"`
	Species string  `json:"species"`
	Name    string  `json:"name"`
	Level   int     `json:"level"`
	X       float64 `json:"x"`
	Z       float64 `json:"z"`
}
type Mob struct {
	Spawn
	HP                    int     `json:"hp"`
	MaxHP                 int     `json:"max_hp"`
	State                 string  `json:"state"`
	Event                 int     `json:"event"`
	Hit                   int     `json:"hit"`
	Heading               float64 `json:"heading"`
	patrolX, patrolZ      float64
	nextPatrol            time.Time
	patrolling, returning bool
	homeX, homeZ          float64
	aggro                 bool
	target                string
	nextAttack, deadAt    time.Time
	chargeUntil           time.Time
	habitat               *habitat
	nest                  int
	nextRespawnCheck      time.Time
}
type CombatView struct {
	Buffs       []auth.BuffView  `json:"buffs"`
	Level       int              `json:"level"`
	XP          int              `json:"xp"`
	XPNext      int              `json:"xp_next"`
	Points      int              `json:"points"`
	Attributes  auth.Attributes  `json:"attributes"`
	HP          int              `json:"hp"`
	MaxHP       int              `json:"max_hp"`
	Mana        int              `json:"mana"`
	Energy      int              `json:"energy"`
	MaxEnergy   int              `json:"max_energy"`
	Attack      int              `json:"attack"`
	Armor       int              `json:"armor"`
	Crit        float64          `json:"crit"`
	Dead        bool             `json:"dead"`
	AttackEvent int              `json:"attack_event"`
	HurtEvent   int              `json:"hurt_event"`
	Damage      int              `json:"damage"`
	KillEvent   int              `json:"kill_event"`
	Reward      int              `json:"reward"`
	Mobs        []Mob            `json:"mobs,omitempty"`
	BasicCD     int64            `json:"basic_cd_ms"`
	CutCD       int64            `json:"cut_cd_ms"`
	Loot        []auth.ItemStack `json:"loot"`
	LootGold    int              `json:"loot_gold"`
	LootLost    int              `json:"loot_lost"`
	HealEvent   int              `json:"heal_event"`
	Heal        int              `json:"heal"`
	RespawnMS   int64            `json:"respawn_ms"`

	MobsComplete bool `json:"mobs_complete,omitempty"`
}
type InventoryView struct {
	Items      []auth.ItemStack `json:"items"`
	Equipment  auth.Equipment   `json:"equipment"`
	Gold       int              `json:"gold"`
	Weight     int              `json:"weight_g"`
	MaxWeight  int              `json:"max_weight_g"`
	Slots      int              `json:"slots"`
	MaxSlots   int              `json:"max_slots"`
	MoveFactor float64          `json:"move_factor"`
	PotionCD   int64            `json:"potion_cd_ms"`
}
type Snapshot struct {
	ServerTimeMS int64            `json:"server_time_ms,omitempty"`
	Naval        *NavalView       `json:"naval,omitempty"`
	Farm         *[]auth.FarmView `json:"farm,omitempty"`
	Creative     bool             `json:"creative"`
	Buildings    *[]auth.Building `json:"buildings,omitempty"`
	Position
	Combat    CombatView                 `json:"combat"`
	Inventory InventoryView              `json:"inventory"`
	Gather    *GatherView                `json:"gather,omitempty"`
	Peers     []Peer                     `json:"peers"`
	Careers   map[string]auth.Profession `json:"careers"`
	Refine    *RefineView                `json:"refine,omitempty"`
	CraftCD   int64                      `json:"craft_cd_ms"`
}
type encounter struct {
	loot                                              []auth.ItemStack
	lootGold, lootLost, healEvent, heal               int
	hp                                                float64
	maxHP                                             int
	energy                                            float64
	last, lastFight, nextAttack, nextSkill, deadAt    time.Time
	attackEvent, hurtEvent, damage, killEvent, reward int
}
type Combat struct {
	movement  *Service
	spawns    []Spawn
	habitats  map[string]habitatSlot
	players   map[string]*encounter
	now       func() time.Time
	mobs      []Mob
	active    map[string]participant
	lastWorld time.Time
}

// Calls serialized by transport world mutex; one shared encounter population.
func NewCombat(m *Service) *Combat {
	var list []Spawn
	if e := json.Unmarshal(mobData, &list); e != nil {
		panic(e)
	}
	list, habitats := loadHabitats(m, list)
	return &Combat{movement: m, spawns: list, habitats: habitats, players: map[string]*encounter{}, active: map[string]participant{}, now: time.Now}
}
func mobHP(s Spawn) int {
	n := float64(s.Level)
	factor := 1.0
	if s.Species == "bee" || s.Species == "cave_bat" || s.Species == "ridge_harpy" || s.Species == "watch_wraith" || s.Species == "storm_tern" {
		factor = .65
	}
	if s.Species == "crown_guardian" || s.Species == "storm_golem" || s.Species == "abyss_sentinel" {
		factor = 1.22
	}
	if s.Species == "ridge_cat" || s.Species == "tide_elemental" || s.Species == "abyss_hound" {
		factor = .82
	}
	if s.Species == "storm_warden" {
		factor = 1.62
	}
	if s.Species == "pig" || s.Species == "stone_cyclops" {
		factor = 1.5
	}
	return int(math.Round((120 + 25*n + 1.7*n*n) * factor))
}
func (c *Combat) initMobs() {
	if c.mobs == nil {
		for _, s := range c.spawns {
			hp := mobHP(s)
			slot := c.habitats[s.ID]
			c.mobs = append(c.mobs, Mob{Spawn: s, habitat: slot.group, nest: slot.start, HP: hp, MaxHP: hp, State: "idle", homeX: s.X, homeZ: s.Z, nextPatrol: c.now().Add(time.Duration(1+rand.IntN(4)) * time.Second)})
		}
	}
}
func (c *Combat) get(ch auth.Character) *encounter {
	c.initMobs()
	e := c.players[ch.ID]
	if e == nil {
		e = &encounter{hp: float64(ch.MaxHP()), maxHP: ch.MaxHP(), energy: float64(ch.MaxEnergy()), last: c.now()}

		c.players[ch.ID] = e
	}
	if ch.MaxHP() != e.maxHP {
		if e.hp > 0 {
			e.hp = math.Max(1, math.Min(float64(ch.MaxHP()), e.hp+float64(ch.MaxHP()-e.maxHP)))
		}
		e.maxHP = ch.MaxHP()
	}
	return e
}
func distance(x, z, a, b float64) float64 { return math.Hypot(x-a, z-b) }
func damage(raw, def float64, level int, crit bool) int {
	m := math.Min(.65, def/(def+100+4*float64(level)))
	if crit {
		raw *= 1.5
	}
	return max(1, int(math.Round(raw*(1-m))))
}
func (c *Combat) clear(x, z, a, b float64) bool {
	n := max(1, int(math.Ceil(distance(x, z, a, b)/.3)))
	for i := 1; i < n; i++ {
		f := float64(i) / float64(n)
		if !c.movement.Walkable(x+(a-x)*f, z+(b-z)*f) {
			return false
		}
	}
	return true
}
func (c *Combat) tick(ch auth.Character, pos Position) *encounter {
	e := c.get(ch)
	now := c.now()
	dt := math.Max(0, math.Min(.16, now.Sub(e.last).Seconds()))
	e.last = now
	if e.hp > 0 {
		e.energy = math.Min(float64(ch.MaxEnergy()), e.energy+12*dt*ch.EnergyFactor(now))
		if now.Sub(e.lastFight) > 8*time.Second {
			e.hp = math.Min(float64(e.maxHP), e.hp+float64(e.maxHP)*.01*dt)
		}
	}
	c.touch(ch, pos, false, false)
	c.advance(now)
	return e
}
func hostile(species string) bool {
	switch species {
	case "slime", "bee", "rust_raider", "cave_bat", "rock_crab", "stone_cyclops", "cliff_gull", "ridge_harpy", "ridge_cat", "crown_guardian", "watch_sentinel", "watch_wraith", "tide_crab", "tide_elemental", "storm_tern", "storm_golem", "abyss_hound", "abyss_sentinel", "storm_warden":
		return true
	}
	return false
}
func (c *Combat) advance(now time.Time) {
	dt := 0.0
	if !c.lastWorld.IsZero() {
		elapsed := now.Sub(c.lastWorld)
		if elapsed < worldStepInterval {
			return
		}
		dt = math.Min(.16, elapsed.Seconds())
	}
	c.lastWorld = now
	c.expire(now)
	ids := make([]string, 0, len(c.active))
	for id := range c.active {
		ids = append(ids, id)
	}
	sort.Strings(ids)
	// Provoked mobs still defend themselves. Count them before granting
	// any new proximity-based target so more mobs do not join the fight.
	lowLevelAttackers := make(map[string]int)
	for i := range c.mobs {
		m := &c.mobs[i]
		if m.Level <= lowLevelAggroMaxLevel && m.HP > 0 && m.aggro {
			lowLevelAttackers[m.target]++
		}
	}
	for i := range c.mobs {
		m := &c.mobs[i]
		if m.HP <= 0 {
			if now.Sub(m.deadAt) >= m.respawnDelay() && (m.habitat == nil || c.habitatSpawn(m, now)) {
				m.HP = m.MaxHP
				m.X = m.homeX
				m.Z = m.homeZ
				m.State = "idle"
				m.aggro = false
				m.target = ""
				m.returning = false
				m.patrolling = false
				m.nextPatrol = now.Add(2 * time.Second)
				m.nextAttack = time.Time{}
				m.chargeUntil = time.Time{}
				m.Event++
				m.Hit = 0
			}
			continue
		}
		if m.habitat != nil && !m.aggro && !m.returning && !c.nearHabitat(m, ids) {
			continue
		}
		homeRegion, leash := "", 12.0
		if m.habitat != nil {
			homeRegion, leash = m.habitat.Region, m.leash()
		} else {
			homeRegion = c.movement.Region(m.homeX, m.homeZ)
		}
		valid := func(id string) bool {
			q, ok := c.active[id]
			return ok && c.players[id].hp > 0 && q.pos.Map == homeRegion &&
				(m.habitat == nil && m.Species != "storm_warden" || q.pos.Boat == "" && q.pos.Instance == "") &&
				distance(m.homeX, m.homeZ, q.pos.X, q.pos.Z) <= leash
		}
		if m.aggro && !valid(m.target) {
			if m.Level <= lowLevelAggroMaxLevel {
				lowLevelAttackers[m.target]--
			}
			m.aggro = false
			m.target = ""
			m.returning = true
			m.patrolling = false
			m.chargeUntil = time.Time{}
		}
		if !m.aggro && !m.returning && (hostile(m.Species) || ((homeRegion == "prado" || homeRegion == "corredor") && m.Species == "pig")) {
			best := 4.2
			switch m.Species {
			case "ridge_harpy", "storm_tern", "abyss_hound":
				best = 6.0
			case "storm_warden":
				best = 6.8
			case "tide_elemental":
				best = 5.7
			case "watch_wraith":
				best = 5.5
			case "ridge_cat":
				best = 5.2
			}
			if m.habitat != nil {
				best = m.habitat.Alert
			}
			if m.Level <= lowLevelAggroMaxLevel {
				best = math.Min(best, lowLevelAlertRadius)
			}
			for _, id := range ids {
				if m.Level <= lowLevelAggroMaxLevel && lowLevelAttackers[id] > 0 {
					continue
				}
				if !valid(id) {
					continue
				}
				q := c.active[id]
				d := distance(m.X, m.Z, q.pos.X, q.pos.Z)
				if d < best && c.clear(m.X, m.Z, q.pos.X, q.pos.Z) {
					best = d
					m.target = id
				}
			}
			if m.target != "" {
				m.aggro = true
				if m.Level <= lowLevelAggroMaxLevel {
					lowLevelAttackers[m.target]++
				}
			}
		}
		if m.aggro {
			q := c.active[m.target]
			pos := q.pos
			ch := q.ch
			e := c.players[m.target]
			d := distance(m.X, m.Z, pos.X, pos.Z)
			m.returning = false
			m.patrolling = false
			if m.Species == "storm_warden" {
				c.advanceStormWarden(m, pos, ids, now, dt)
				continue
			}
			if d > .05 {
				m.Heading = math.Atan2(pos.X-m.X, pos.Z-m.Z)
			}
			e.lastFight = now
			if d > 1.65 {
				m.State = "chase"
				speed := 2.5
				switch m.Species {
				case "crown_guardian", "storm_golem", "abyss_sentinel":
					speed = 1.95
				case "tide_elemental":
					speed = 2.95
				case "tide_crab":
					speed = 2.15
				case "watch_wraith":
					speed = 3.35
				case "ridge_harpy", "storm_tern", "abyss_hound":
					speed = 3.65
				case "ridge_cat":
					speed = 3.15
				}
				if m.habitat != nil {
					speed = m.habitat.Pursuit
				}
				if !c.stepMob(m, pos.X, pos.Z, speed*dt, 1.5) && m.habitat != nil && dt > 0 {
					if m.Level <= lowLevelAggroMaxLevel {
						lowLevelAttackers[m.target]--
					}
					m.aggro, m.returning, m.target = false, true, ""
				}
			} else if !now.Before(m.nextAttack) && c.clear(m.X, m.Z, pos.X, pos.Z) {
				raw := 10 + 2.2*float64(m.Level)
				cd := 2200 * time.Millisecond
				if m.Species == "slime" {
					cd = 1467 * time.Millisecond
				}
				if m.Species == "bee" || m.Species == "cave_bat" {
					raw *= .8
					cd = 1650 * time.Millisecond
				}
				switch m.Species {
				case "abyss_hound":
					raw *= .86
					cd = 1550 * time.Millisecond
				case "abyss_sentinel":
					raw *= 1.33
					cd = 3000 * time.Millisecond
				case "storm_tern":
					raw *= .88
					cd = 1750 * time.Millisecond
				case "storm_golem":
					raw *= 1.33
					cd = 3150 * time.Millisecond
				case "tide_crab":
					raw *= 1.08
					cd = 2450 * time.Millisecond
				case "tide_elemental":
					raw *= .94
					cd = 1900 * time.Millisecond
				case "watch_sentinel":
					raw *= 1.10
					cd = 2350 * time.Millisecond
				case "watch_wraith":
					raw *= .78
					cd = 1600 * time.Millisecond
				case "crown_guardian":
					raw *= 1.28
					cd = 3100 * time.Millisecond
				case "ridge_harpy":
					raw *= 1.12
					cd = 2700 * time.Millisecond
				case "ridge_cat":
					raw *= .89
					cd = 1800 * time.Millisecond
				}
				if m.Species == "pig" || m.Species == "stone_cyclops" {
					raw *= .85
				}
				hit := damage(raw, ch.Defense(), m.Level, false)
				e.hp = math.Max(0, e.hp-float64(hit))
				e.hurtEvent++
				e.damage = hit
				m.nextAttack = now.Add(cd)
				m.State = "attack"
				m.Event++
				if e.hp <= 0 {
					e.deadAt = now
					if m.Level <= lowLevelAggroMaxLevel {
						lowLevelAttackers[m.target]--
					}
					m.aggro = false
					m.target = ""
					m.returning = true
				}
			} else if m.State != "attack" || now.Sub(m.nextAttack) > -time.Second {
				m.State = "idle"
			}
		} else if m.returning {
			m.State = "return"
			m.HP = m.MaxHP
			if distance(m.X, m.Z, m.homeX, m.homeZ) <= .12 {
				m.returning = false
				m.nextPatrol = now.Add(2 * time.Second)
				m.State = "idle"
			} else {
				c.stepMob(m, m.homeX, m.homeZ, 3.5*dt, 0)
			}
		} else {
			m.HP = m.MaxHP
			c.patrol(m, now, dt)
		}

	}
}
func (c *Combat) view(ch auth.Character, pos Position, e *encounter) Snapshot {
	p := ch.Progress()
	if q, ok := c.active[ch.ID]; ok {
		q.ch = ch
		c.active[ch.ID] = q
	}
	now := c.now()
	respawn := int64(0)
	if e.hp <= 0 {
		respawn = max(0, e.deadAt.Add(3*time.Second).Sub(now).Milliseconds())
	}
	return Snapshot{now.UnixMilli(), c.movement.NavalView(ch, pos), nil, false, nil, pos, CombatView{Buffs: ch.BuffSnapshot(now), Level: ch.Level, XP: p.XP, XPNext: auth.XPRequired(ch.Level), Points: p.Points, Attributes: p.Attributes, HP: int(math.Ceil(e.hp)), MaxHP: e.maxHP, Mana: ch.MaxMana(), Energy: int(e.energy), MaxEnergy: ch.MaxEnergy(), Attack: int(math.Round(ch.SwordPower() * ch.AttackFactor(now))), Armor: int(math.Round(ch.Defense())), Crit: ch.CritChance(), Dead: e.hp <= 0, AttackEvent: e.attackEvent, HurtEvent: e.hurtEvent, Damage: e.damage, KillEvent: e.killEvent, Reward: e.reward, Mobs: append([]Mob{}, c.mobs...), BasicCD: max(0, e.nextAttack.Sub(now).Milliseconds()), CutCD: max(0, e.nextSkill.Sub(now).Milliseconds()), RespawnMS: respawn, Loot: append([]auth.ItemStack{}, e.loot...), LootGold: e.lootGold, LootLost: e.lootLost, HealEvent: e.healEvent, Heal: e.heal}, InventoryView{Items: append([]auth.ItemStack{}, ch.Inventory...), Equipment: ch.Equipped(), Gold: ch.Gold, Weight: ch.Weight(), MaxWeight: auth.BagGrams, Slots: len(ch.Inventory), MaxSlots: auth.BagSlots, MoveFactor: ch.MoveFactor(), PotionCD: ch.PotionCooldown(now)}, nil, c.peers(ch.ID, pos), ch.CareerSnapshot(), nil, ch.CraftCooldown(now)}
}
func (c *Combat) State(ch auth.Character) Snapshot {
	c.movement.RefreshBoat(ch.ID)
	p := c.movement.State(ch.ID)
	return c.view(ch, p, c.tick(ch, p))
}
func (c *Combat) Move(ch auth.Character, in Input) (Snapshot, error) {
	c.movement.RefreshBoat(ch.ID)
	p := c.movement.State(ch.ID)
	e := c.tick(ch, p)
	if e.hp <= 0 {
		in = Input{}
	}
	p, err := c.movement.moveWithFactor(ch.ID, in, ch.MoveFactor())
	if err != nil {
		return Snapshot{}, err
	}
	c.touch(ch, p, in.Moving(), in.Run)
	if in.DX == 0 && in.DZ == 0 {
		q := c.active[ch.ID]
		q.motion = "idle"
		c.active[ch.ID] = q
	}
	return c.view(ch, p, e), nil
}
func (c *Combat) Attack(ch auth.Character, id, kind string, award func(int, string) (auth.KillResult, error)) (Snapshot, error) {
	pos := c.movement.State(ch.ID)
	e := c.tick(ch, pos)
	now := c.now()
	if e.hp <= 0 || pos.Instance != "" || pos.Boat != "" || now.Before(e.nextAttack) {
		return c.view(ch, pos, e), ErrCombat
	}
	coef := 1.0
	switch kind {
	case "basic":
	case "cut":
		if now.Before(e.nextSkill) || e.energy < 12 {
			return c.view(ch, pos, e), ErrCombat
		}
		coef = 1.5
	default:
		return c.view(ch, pos, e), ErrCombat
	}
	if _, ok := ch.Weapon(); !ok {
		return c.view(ch, pos, e), ErrCombat
	}
	if target, player := strings.CutPrefix(id, "player:"); player {
		return c.attackPlayer(ch, pos, e, target, kind, coef, now)
	}
	if pos.Map == "bravamar" {
		return c.view(ch, pos, e), ErrCombat
	}
	for i := range c.mobs {
		m := &c.mobs[i]
		if m.ID != id {
			continue
		}
		if c.movement.Region(m.homeX, m.homeZ) != pos.Map || m.HP <= 0 || distance(pos.X, pos.Z, m.X, m.Z) > 2.1 || !c.clear(pos.X, pos.Z, m.X, m.Z) {
			return c.view(ch, pos, e), ErrCombat
		}
		hit := damage(ch.SwordPower()*ch.AttackFactor(now)*coef*(.95+.1*rand.Float64()), 4+2*float64(m.Level), ch.Level, rand.Float64() < ch.CritChance())
		if hit >= m.HP {
			reward := ch.KillXP(m.Level)
			if ch.Level >= 50 {
				reward = 0
			}
			previous := *m
			m.HP = 0
			m.deadAt = now
			m.State = "dead"
			m.aggro = false
			m.target = ""
			next, err := award(m.Level, m.Species)
			if err != nil {
				*m = previous
				return c.view(ch, pos, e), err
			}
			ch = next.Character
			e.loot = next.Loot
			e.lootGold = next.Gold
			e.lootLost = next.Lost
			e.killEvent++
			e.reward = reward

		} else {
			m.HP -= hit
			m.aggro = true
			if m.chargeUntil.IsZero() {
				m.target = ch.ID
				m.State = "hit"
			}
			m.returning = false
		}
		m.Event++
		m.Hit = hit
		c.recordAttack(ch.ID, e, kind, now, m.X-pos.X, m.Z-pos.Z)
		e = c.get(ch)
		return c.view(ch, pos, e), nil
	}
	return c.view(ch, pos, e), ErrCombat
}
func (c *Combat) Respawn(ch auth.Character) (Snapshot, error) {
	e := c.get(ch)
	now := c.now()
	if e.hp > 0 || now.Sub(e.deadAt) < 3*time.Second {
		return c.view(ch, c.movement.State(ch.ID), e), ErrCombat
	}
	p := c.movement.respawn(ch.ID, ch.Tutorial)
	e.hp = float64(e.maxHP)
	e.energy = float64(ch.MaxEnergy())
	e.last = now
	e.lastFight = time.Time{}
	e.nextAttack = now
	e.nextSkill = now
	c.touch(ch, p, false, false)
	return c.view(ch, p, e), nil
}

// Collision-aware local steering. Roam only within the forest; never jump across scenery.
func (c *Combat) stepMob(m *Mob, x, z, step, stop float64) bool {
	d := distance(m.X, m.Z, x, z)
	if d <= stop+.04 || step <= 0 {
		return false
	}
	step = math.Min(step, d-stop)
	heading := math.Atan2(x-m.X, z-m.Z)
	for _, offset := range []float64{0, .45, -.45, .9, -.9, 1.35, -1.35} {
		a := heading + offset
		nx, nz := m.X+math.Sin(a)*step, m.Z+math.Cos(a)*step
		if distance(nx, nz, m.homeX, m.homeZ) <= m.leash() && c.movement.Walkable(nx, nz) && c.mobPathAllowed(m, nx, nz) {
			m.X = nx
			m.Z = nz
			m.Heading = a
			return true
		}
	}
	return false
}
func (c *Combat) patrol(m *Mob, now time.Time, dt float64) {
	if !m.patrolling {
		m.State = "idle"
		if now.Before(m.nextPatrol) {
			return
		}
		radius := 3.0
		if m.Species == "deer" || m.Species == "bee" || m.Species == "cave_bat" {
			radius = 4
		}
		if m.habitat != nil {
			radius = m.habitat.Patrol
		}
		for i := 0; i < 10; i++ {
			angle := rand.Float64() * 2 * math.Pi
			r := 1.5 + rand.Float64()*(radius-1.5)
			x, z := m.homeX+math.Sin(angle)*r, m.homeZ+math.Cos(angle)*r
			if c.movement.Region(x, z) == c.movement.Region(m.homeX, m.homeZ) && c.movement.Walkable(x, z) && c.clear(m.X, m.Z, x, z) {
				m.patrolX = x
				m.patrolZ = z
				m.patrolling = true
				break
			}
		}
		m.nextPatrol = now.Add(m.patrolPause())
	}
	if !m.patrolling {
		return
	}
	if distance(m.X, m.Z, m.patrolX, m.patrolZ) < .12 {
		m.patrolling = false
		m.State = "idle"
		m.nextPatrol = now.Add(m.patrolPause())
		return
	}
	speed := .9
	if m.Species == "deer" {
		speed = 1.2
	}
	if m.Species == "bee" || m.Species == "cave_bat" {
		speed = 1.35
	}
	if m.habitat != nil {
		speed = m.habitat.Speed
	}
	m.State = "patrol"
	if dt > 0 && !c.stepMob(m, m.patrolX, m.patrolZ, speed*dt, 0) {
		m.patrolling = false
		m.State = "idle"
		m.nextPatrol = now.Add(2 * time.Second)
	}
}

func (m *Mob) patrolPause() time.Duration {
	if m.habitat != nil {
		return time.Duration(m.habitat.Pause+rand.IntN(3)) * time.Second
	}
	return time.Duration(2+rand.IntN(5)) * time.Second
}

func (c *Combat) Potion(ch auth.Character, consume func() (auth.Character, error)) (Snapshot, error) {
	return c.PotionItem(ch, "potion_health", consume)
}
func (c *Combat) PotionItem(ch auth.Character, item string, consume func() (auth.Character, error)) (Snapshot, error) {
	pos := c.movement.State(ch.ID)
	e := c.tick(ch, pos)
	fraction, flat, ok := auth.PotionHealing(item)
	if !ok || e.hp <= 0 || e.hp >= float64(e.maxHP) || ch.PotionCooldown(c.now()) > 0 {
		return c.view(ch, pos, e), ErrCombat
	}
	old := e.hp
	healing := float64(e.maxHP)*fraction + flat
	if c.movement.inArena(pos) {
		healing *= .75
	}
	e.hp = math.Min(float64(e.maxHP), e.hp+healing)
	next, err := consume()
	if err != nil {
		e.hp = old
		return c.view(ch, pos, e), err
	}
	e.heal = int(math.Round(e.hp - old))
	e.healEvent++
	return c.view(next, pos, e), nil
}

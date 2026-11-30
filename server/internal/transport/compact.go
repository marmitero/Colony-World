package transport

import (
	"colony.world/server/internal/auth"
	"colony.world/server/internal/world"
	"math"
	"time"
)

// Per-session cadence, no client-provided revision accepted. Full state/action replies
// always refresh the whole view; compact move replies never omit the player's own stats.
type cadence struct{ mobs, details, last time.Time }
type compactView struct {
	Farm      *[]auth.FarmView `json:"farm,omitempty"`
	Creative  bool             `json:"creative"`
	Buildings *[]auth.Building `json:"buildings,omitempty"`
	world.Position
	Combat    world.CombatView     `json:"combat"`
	Inventory *world.InventoryView `json:"inventory,omitempty"`
	Gather    *world.GatherView    `json:"gather,omitempty"`
	Peers     []world.Peer         `json:"peers"`
	Careers   any                  `json:"careers"`
	Refine    *world.RefineView    `json:"refine,omitempty"`
	CraftCD   int64                `json:"craft_cd_ms"`
	Compact   bool                 `json:"compact"`
}
type compactCadence map[string]cadence

func (c compactCadence) view(key string, st world.Snapshot, now time.Time, force bool) compactView {
	for k, v := range c {
		if now.Sub(v.last) > time.Minute {
			delete(c, k)
		}
	}
	prev := c[key]
	prev.last = now
	result := compactView{nil, st.Creative, nil, st.Position, st.Combat, nil, st.Gather, st.Peers, st.Careers, st.Refine, st.CraftCD, true}
	if force || now.Sub(prev.mobs) >= 200*time.Millisecond {
		mobs := make([]world.Mob, 0, len(st.Combat.Mobs))
		for _, m := range st.Combat.Mobs {
			if math.Hypot(m.X-st.X, m.Z-st.Z) <= 70 {
				mobs = append(mobs, m)
			}
		}
		result.Combat.Mobs = mobs
		prev.mobs = now
	} else {
		result.Combat.Mobs = nil
	}
	if force || now.Sub(prev.details) >= 500*time.Millisecond {
		result.Buildings = st.Buildings
		result.Farm = st.Farm
		inv := st.Inventory
		result.Inventory = &inv
		prev.details = now
	} else if st.Gather != nil {
		g := *st.Gather
		g.Nodes = nil
		result.Gather = &g
	}
	c[key] = prev
	return result
}

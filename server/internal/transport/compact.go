package transport

import (
	"colony.world/server/internal/auth"
	"colony.world/server/internal/world"
	"time"
)

// Per-session cadence, no client-provided revision accepted. Full state/action replies
// always refresh the whole view; compact move replies never omit the player's own stats.
type cadence struct {
	mobs, details, last time.Time
	region, instance    string
}
type compactView struct {
	ServerTimeMS int64            `json:"server_time_ms,omitempty"`
	Naval        *world.NavalView `json:"naval,omitempty"`
	Farm         *[]auth.FarmView `json:"farm,omitempty"`
	Creative     bool             `json:"creative"`
	Buildings    *[]auth.Building `json:"buildings,omitempty"`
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
	force = force || st.Map != prev.region || st.Instance != prev.instance
	prev.last = now
	prev.region, prev.instance = st.Map, st.Instance
	result := compactView{st.ServerTimeMS, st.Naval, nil, st.Creative, nil, st.Position, st.Combat, nil, st.Gather, st.Peers, st.Careers, st.Refine, st.CraftCD, true}
	if force || now.Sub(prev.mobs) >= 200*time.Millisecond {
		prev.mobs = now
	} else {
		result.Combat.Mobs = nil
		result.Combat.MobsComplete = false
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
		g.NodesComplete = false
		result.Gather = &g
	}
	c[key] = prev
	return result
}

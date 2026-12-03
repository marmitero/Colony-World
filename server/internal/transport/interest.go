package transport

import (
	"colony.world/server/internal/world"
	"math"
	"slices"
)

// Each transmitted list describes the whole nearby set. Empty lists still
// carry the completion flag so clients can clear entities that left range.
func limitWorldInterest(st *world.Snapshot) {
	const radius = 70.0
	outside := func(x, z float64) bool {
		return st.Instance != "" || math.Hypot(x-st.X, z-st.Z) > radius
	}
	st.Combat.Mobs = slices.DeleteFunc(st.Combat.Mobs, func(m world.Mob) bool {
		return outside(m.X, m.Z)
	})
	st.Combat.MobsComplete = true
	if st.Gather != nil {
		st.Gather.Nodes = slices.DeleteFunc(st.Gather.Nodes, func(r world.ResourceView) bool {
			return outside(r.X, r.Z)
		})
		st.Gather.NodesComplete = true
	}
}

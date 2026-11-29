package world

import (
	"colony.world/server/internal/auth"
	"testing"
	"time"
)

func TestResidenceStructureCollision(t *testing.T) {
	m := New()
	now := time.Now()
	m.now = func() time.Time { return now }
	m.EnterResidence("a", "owner")
	m.EnterResidence("b", "other")
	m.SetResidenceBuildings("owner", []auth.Building{{ID: 1, Recipe: "fence", X: 5, Z: 11, Rotation: 90}})
	for i := 0; i < 20; i++ {
		now = now.Add(100 * time.Millisecond)
		m.Move("a", Input{DX: 1})
		m.Move("b", Input{DX: 1})
	}
	a, b := m.State("a"), m.State("b")
	if a.X >= 1004.15 || b.X < 1008 {
		t.Fatal(a, b)
	}
}

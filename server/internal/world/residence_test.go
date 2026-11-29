package world

import (
	"testing"
	"time"
)

func TestResidenceMovementAndReturn(t *testing.T) {
	m := New()
	now := time.Now()
	m.now = func() time.Time { return now }
	start := m.State("fixture")
	p := m.EnterResidence("fixture", "owner")
	if p.Instance != "owner" || p.Map != "residence" || p.Zone != "safe" || !ResidenceWalkable(p.X, p.Z) {
		t.Fatal(p)
	}
	for i := 0; i < 50; i++ {
		now = now.Add(400 * time.Millisecond)
		next, e := m.Move("fixture", Input{DX: 1, Steps: []MoveStep{{DX: 1, MS: 400}}})
		if e != nil || next.Instance != "owner" || !ResidenceWalkable(next.X, next.Z) {
			t.Fatal(next, e)
		}
		p = next
	}
	if p.X < 1015.3 || p.X > 1015.65 {
		t.Fatal("boundary", p)
	}
	if m.DurablePosition("fixture") != start {
		t.Fatal("private location saved")
	}
	if m.ExitResidence("fixture") != start {
		t.Fatal("return position")
	}
}

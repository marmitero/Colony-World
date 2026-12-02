package world

import (
	"math"
	"testing"
	"time"
)

func TestPradoFromBravamarSpawn(t *testing.T) {
	s := New()
	now := time.Now()
	s.now = func() time.Time { return now }
	initial := s.State("route")
	// 100 ms of authoritative walking at normal speed equals one grid step.
	const stride = .45
	type cell struct{ x, z int }
	dirs := []cell{{-1, 0}, {0, -1}, {0, 1}, {1, 0}}
	origin := cell{}
	queue := []cell{origin}
	parent := map[cell]cell{origin: origin}
	goal := origin
	found := false
	for cursor := 0; cursor < len(queue); cursor++ {
		here := queue[cursor]
		x, z := initial.X+float64(here.x)*stride, initial.Z+float64(here.z)*stride
		if x < -148 && math.Abs(z+3) < 1 {
			goal = here
			found = true
			break
		}
		for _, d := range dirs {
			next := cell{here.x + d.x, here.z + d.z}
			if _, seen := parent[next]; seen {
				continue
			}
			if x+float64(d.x)*stride > 5 || z+float64(d.z)*stride < -26 || z+float64(d.z)*stride > 22 {
				continue
			}
			clear := true
			for i := 1; i <= 4; i++ {
				f := float64(i) * stride / 4
				if !s.Walkable(x+float64(d.x)*f, z+float64(d.z)*f) {
					clear = false
					break
				}
			}
			if !clear {
				continue
			}
			parent[next] = here
			queue = append(queue, next)
		}
	}
	if !found {
		t.Fatal("Prado is not reachable on foot from Bravamar")
	}
	var route []cell
	for v := goal; v != origin; v = parent[v] {
		route = append(route, v)
	}
	pos := initial
	seenBosque := false
	for i := len(route) - 1; i >= 0; i-- {
		to, from := route[i], parent[route[i]]
		now = now.Add(100 * time.Millisecond)
		next, err := s.Move(initial.CharacterID, Input{DX: float64(to.x - from.x), DZ: float64(to.z - from.z)})
		if err != nil || next.Instance != "" || math.Abs(distance(pos.X, pos.Z, next.X, next.Z)-stride) > .001 {
			t.Fatalf("walking interrupted at %+v -> %+v: %v", pos, next, err)
		}
		if next.Map == "bosque" {
			seenBosque = true
		}
		pos = next
	}
	if !seenBosque || pos.Map != "prado" || pos.Zone != "safe" {
		t.Fatalf("unexpected route destination: %+v", pos)
	}
	t.Logf("Bravamar spawn -> Bosque -> Prado: %d walk steps, arrival %.2f, %.2f", len(route), pos.X, pos.Z)
}

package world

import (
	"math"
	"testing"
	"time"

	"colony.world/server/internal/auth"
)

func TestPradoFromBravamarSpawn(t *testing.T) {
	testRouteFromBravamar(t, "prado", func(x, z float64) bool { return x < -148 && math.Abs(z+3) < 1 })
}

func TestForjaponteFromBravamarSpawnAndBack(t *testing.T) {
	testRouteFromBravamar(t, "forjaponte", func(x, z float64) bool { return x < -365 && math.Abs(z+39) < 1 })
}

func testRouteFromBravamar(t *testing.T, destination string, reaches func(x, z float64) bool) {
	t.Helper()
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
		if s.Region(x, z) == destination && reaches(x, z) {
			goal = here
			found = true
			break
		}
		for _, d := range dirs {
			next := cell{here.x + d.x, here.z + d.z}
			if _, seen := parent[next]; seen {
				continue
			}
			if x+float64(d.x)*stride > 5 || z+float64(d.z)*stride < -70 || z+float64(d.z)*stride > 22 {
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
		t.Fatalf("%s is not reachable on foot from Bravamar", destination)
	}
	var route []cell
	for v := goal; v != origin; v = parent[v] {
		route = append(route, v)
	}
	pos := initial
	regions := map[string]bool{}
	walk := func(from, to cell) {
		now = now.Add(100 * time.Millisecond)
		next, err := s.Move(initial.CharacterID, Input{DX: float64(to.x - from.x), DZ: float64(to.z - from.z)})
		if err != nil || next.Zone != "safe" || next.Instance != "" || math.Abs(distance(pos.X, pos.Z, next.X, next.Z)-stride) > .001 {
			t.Fatalf("walking interrupted at %+v -> %+v: %v", pos, next, err)
		}
		regions[next.Map] = true
		pos = next
	}
	for i := len(route) - 1; i >= 0; i-- {
		walk(parent[route[i]], route[i])
	}
	if pos.Map != destination || !regions["bosque"] || !regions["prado"] || (destination == "forjaponte" && (!regions["corredor"] || !regions["baixio"])) {
		t.Fatalf("unexpected traversal: %+v through %v", pos, regions)
	}
	if destination == "forjaponte" {
		saved := NewCombat(s)
		saved.players[initial.CharacterID] = &encounter{hp: 50, maxHP: 100}
		restored := NewCombat(New())
		if err := restored.Restore(NewGather(restored.movement), saved.Checkpoint(NewGather(s))); err != nil || restored.movement.State(initial.CharacterID) != pos {
			t.Fatal("checkpoint did not preserve continuous position", err)
		}
	}
	for _, point := range route {
		walk(point, parent[point])
	}
	if pos.Map != "bravamar" || distance(pos.X, pos.Z, initial.X, initial.Z) > .001 {
		t.Fatal("return path failed", pos)
	}
	t.Logf("Bravamar → %s → Bravamar: %d continuous walking steps", destination, 2*len(route))
}

func TestForjaponteServicesAndReturn(t *testing.T) {
	s := New()
	const id = "visitor"
	if s.NearAnyNPC(id, "forja_corretor") || s.NearRecipeNPC(id, "tovan") {
		t.Fatal("remote service accessible from Bravamar spawn")
	}
	for _, npcID := range []string{"forja_corretor", "forja_mestra", "forja_cartografo", "forja_curandeira", "forja_guarda", "corredor_capataz", "baixio_guarda"} {
		n, _ := NPCByID(npcID)
		approachFound := false
		for i := 0; i < 24; i++ {
			angle := float64(i) * math.Pi / 12
			x, z := n.X+1.5*math.Cos(angle), n.Z+1.5*math.Sin(angle)
			if !s.Walkable(x, z) {
				continue
			}
			v := s.initial(id)
			v.X, v.Z = x, z
			s.classify(&v.Position)
			s.states[id] = v
			if s.NearAnyNPC(id, npcID) {
				if npcID == "forja_mestra" && !s.NearRecipeNPC(id, "tovan") {
					t.Fatal("alternate forge not available")
				}
				approachFound = true
				break
			}
		}
		if !approachFound {
			t.Fatal("NPC no approach", npcID)
		}
	}
	if p := s.respawn(id, &auth.TutorialProgress{ForgeRoute: 4}); p.Map != "forjaponte" || !s.Walkable(p.X, p.Z) {
		t.Fatal("discovered respawn", p)
	}
	if p := s.respawn(id, nil); p.Map != "bravamar" {
		t.Fatal("undiscovered respawn", p)
	}
}

func TestBaixioExpandedBanksAndCrossings(t *testing.T) {
	s := New()
	for _, z := range []float64{-73, -25, 16} {
		for x := -330.0; x <= -300; x += .25 {
			if s.Region(x, z) != "baixio" || !s.Walkable(x, z) {
				t.Fatalf("crossing blocked at %.2f, %.2f", x, z)
			}
		}
	}
	for _, x := range []float64{-330, -300} {
		for z := -98.0; z <= 36; z += .25 {
			if s.Region(x, z) != "baixio" || !s.Walkable(x, z) {
				t.Fatalf("bank blocked at %.2f, %.2f", x, z)
			}
		}
	}
	for _, z := range []float64{-90, -50, -10, 30} {
		if s.Walkable(-312, z) {
			t.Fatalf("creek walkable outside the bridges at z=%.2f", z)
		}
	}
	for _, z := range []float64{-463.1, 37.1} {
		if s.Region(-330, z) == "baixio" || s.Walkable(-330, z) {
			t.Fatalf("outer edge open at z=%.2f", z)
		}
	}
}

func TestBaixioNorthernExpansion(t *testing.T) {
	s := New()
	for z := -90.0; z >= -462; z -= .25 {
		if s.Region(-300, z) != "baixio" || !s.Walkable(-300, z) {
			t.Fatalf("north passage blocked at z=%.2f", z)
		}
	}
	for _, x := range []float64{-489, -91} {
		if s.Region(x, -320) != "baixio" || !s.Walkable(x, -320) {
			t.Fatalf("expanded bank blocked at x=%.2f", x)
		}
	}
	for _, p := range [][2]float64{{-491, -320}, {-89, -320}, {-410, -120}, {-300, -464}} {
		if s.Region(p[0], p[1]) == "baixio" || s.Walkable(p[0], p[1]) {
			t.Fatalf("point outside silhouette is walkable: %v", p)
		}
	}
	for _, p := range []struct {
		x, z   float64
		region string
	}{{-345, -31, "forjaponte"}, {-285, -16, "corredor"}} {
		if got := s.Region(p.x, p.z); got != p.region {
			t.Fatalf("neighbor overwritten: got %s, want %s", got, p.region)
		}
	}
}

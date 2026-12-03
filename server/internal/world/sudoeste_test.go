package world

import (
	"math"
	"testing"
	"time"

	"colony.world/server/internal/auth"
)

func TestSouthwestWalkToTheCoastAndBack(t *testing.T) {
	w := New()
	now := time.Now()
	w.now = func() time.Time { return now }
	const id = "southwest"
	start := w.initial(id)
	start.X, start.Z = -108.5, -5
	w.classify(&start.Position)
	w.states[id] = start
	waypoints := [][2]float64{
		{-108.5, -5}, {-108.5, 52}, {-106, 62}, {-106, 105}, {-155, 148}, {-189, 198}, {-189, 272},
		{-215, 334}, {-215, 498}, {-242, 553}, {-270, 589}, {-270, 643},
		{-315, 696}, {-360, 751}, {-375, 800}, {-375, 947},
		{-550, 947}, {-610, 956}, {-668, 982}, {-719, 990}, {-748, 991},
	}
	var regions []string
	walk := func(goal [2]float64) {
		t.Helper()
		for p := w.State(id); distance(p.X, p.Z, goal[0], goal[1]) > 1e-7; {
			dx, dz := goal[0]-p.X, goal[1]-p.Z
			divisor := math.Max(.6, math.Hypot(dx, dz))
			now = now.Add(100 * time.Millisecond)
			next, err := w.Move(id, Input{DX: dx / divisor, DZ: dz / divisor, Run: true})
			if err != nil || next.Zone != "safe" ||
				math.Abs(next.X-p.X-dx/divisor*.6) > .02 || math.Abs(next.Z-p.Z-dz/divisor*.6) > .02 ||
				distance(next.X, next.Z, goal[0], goal[1]) >= distance(p.X, p.Z, goal[0], goal[1]) {
				t.Fatalf("route blocked from %+v toward %v: %+v, %v", p, goal, next, err)
			}
			if len(regions) == 0 || next.Map != regions[len(regions)-1] {
				regions = append(regions, next.Map)
			}
			p = next
		}
	}
	for _, goal := range waypoints[1:] {
		walk(goal)
	}
	for i := len(waypoints) - 2; i >= 0; i-- {
		walk(waypoints[i])
	}
	want := []string{"bosque", "varzea", "charco", "porto_junco", "costa_mares", "porto_junco", "charco", "varzea", "bosque"}
	if len(regions) != len(want) {
		t.Fatalf("unexpected regions: %v", regions)
	}
	for i, region := range regions {
		if region != want[i] {
			t.Fatalf("unexpected regions: %v", regions)
		}
	}
}

func TestSouthwestWaterAndHarborServices(t *testing.T) {
	w := New()
	for _, pair := range [][2][2]float64{
		{{-189, 224}, {-204, 224}}, {{-270, 616}, {-277, 616}}, {{-375, 1014}, {-375, 1022}},
		{{-622, 1049}, {-622, 1060}},
	} {
		walk, blocked := pair[0], pair[1]
		if !w.Walkable(walk[0], walk[1]) || w.Walkable(blocked[0], blocked[1]) {
			t.Fatalf("incorrect water boundary: shore %v and water %v", walk, blocked)
		}
	}
	const id = "harbor"
	for _, npcID := range []string{"varzea_barqueiro", "charco_boticaria", "porto_intendente", "porto_corretor",
		"porto_boticaria", "porto_cozinheiro", "porto_estaleira", "costa_guia"} {
		npc, ok := NPCByID(npcID)
		if !ok || w.NearNPC(id, npc) {
			t.Fatal("invalid or available remotely", npcID)
		}
		p := w.initial(id)
		p.X, p.Z = npc.X+1.1, npc.Z
		w.classify(&p.Position)
		w.states[id] = p
		if !w.Walkable(p.X, p.Z) || !w.NearNPC(id, npc) || w.pvpArea(p.Position) != "" {
			t.Fatal("local safe approach missing", npcID, p.Position)
		}
		delete(w.states, id)
	}
	for _, discovered := range []bool{false, true} {
		p := w.initial(id)
		p.X, p.Z = -700, 990
		w.classify(&p.Position)
		w.states[id] = p
		at := w.respawn(id, &auth.TutorialProgress{ForgeRoute: 4, PortoDiscovered: discovered})
		want := "bravamar"
		if discovered {
			want = "porto_junco"
		}
		if at.Map != want || at.Zone != "safe" || !w.Walkable(at.X, at.Z) {
			t.Fatal("incorrect southwest respawn", at)
		}
	}
}

package world

import (
	"math"
	"slices"
	"testing"
	"time"

	"colony.world/server/internal/auth"
)

func TestSoutheastWalkAndReturn(t *testing.T) {
	w := New()
	now := time.Now()
	w.now = func() time.Time { return now }
	const id = "southeast"
	start := w.initial(id)
	start.X, start.Z = 475, -3
	w.classify(&start.Position)
	w.states[id] = start
	waypoints := [][2]float64{
		{475, -3}, {515, -3}, {542.5, -3}, {601, -3}, {642, 23}, {685, 55},
		{735, 94}, {768, 144}, {811, 185}, {861, 221}, {905, 247}, {990, 247},
		{1034, 247}, {1082, 260}, {1190, 260}, {1240, 288}, {1285, 322},
		{1338, 357}, {1378, 395}, {1405, 424}, {1457, 441}, {1512, 460},
	}
	regions := []string{start.Map}
	walk := func(goal [2]float64) {
		t.Helper()
		for p := w.State(id); distance(p.X, p.Z, goal[0], goal[1]) > 1e-7; {
			dx, dz := goal[0]-p.X, goal[1]-p.Z
			speed := math.Max(.6, math.Hypot(dx, dz))
			now = now.Add(100 * time.Millisecond)
			next, err := w.Move(id, Input{DX: dx / speed, DZ: dz / speed, Run: true})
			if err != nil || w.pvpArea(next) != "" || math.Abs(next.X-p.X-dx/speed*.6) > .02 ||
				math.Abs(next.Z-p.Z-dz/speed*.6) > .02 || distance(next.X, next.Z, goal[0], goal[1]) >= distance(p.X, p.Z, goal[0], goal[1]) {
				t.Fatalf("road interrupted from %+v to %v, got %+v (%v)", p, goal, next, err)
			}
			if next.Map != regions[len(regions)-1] {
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
	if !slices.Equal(regions, []string{"ferrugem", "mata_sal", "vigilia_alta", "passagem_cedros", "vigilia_alta", "mata_sal", "ferrugem"}) {
		t.Fatal(regions)
	}
}

func TestSoutheastServicesAndRespawn(t *testing.T) {
	w := New()
	const id = "southeast"
	for _, npcID := range []string{"mata_guarda", "vigilia_intendente", "vigilia_lapidaria", "vigilia_corretor",
		"vigilia_expedicao", "vigilia_instrutora", "cedros_pesquisadora"} {
		npc, ok := NPCByID(npcID)
		if !ok || w.NearNPC(id, npc) {
			t.Fatal("missing or remotely accessible NPC", npcID)
		}
		pos := w.initial(id)
		pos.X, pos.Z = npc.X+1.25, npc.Z
		w.classify(&pos.Position)
		w.states[id] = pos
		if !w.Walkable(pos.X, pos.Z) || !w.NearNPC(id, npc) || pos.Zone != "safe" {
			t.Fatal("inaccessible approach", npcID, pos.Position)
		}
		delete(w.states, id)
	}
	gather := NewGather(w)
	for _, id := range []string{"passagem_cedros_raw_quartz_00", "passagem_cedros_cedar_log_00", "mata_sal_resin_00"} {
		node := gather.byID[id]
		if node == nil || !w.Walkable(node.X+1, node.Z) {
			t.Fatal("missing or inaccessible resource", id)
		}
	}
	pos := w.initial(id)
	pos.X, pos.Z = 1495, 450
	w.classify(&pos.Position)
	want := "bravamar"
	for _, discovered := range []bool{false, true} {
		if discovered {
			want = "vigilia_alta"
		}
		w.states[id] = pos
		at := w.respawn(id, &auth.TutorialProgress{PortoDiscovered: true, VigiliaDiscovered: discovered})
		if at.Map != want || at.Zone != "safe" || !w.Walkable(at.X, at.Z) {
			t.Fatal("incorrect southeast respawn", at)
		}
	}
}

func TestVigiliaLapidationRequiresLocalStationAndElapsedBatch(t *testing.T) {
	movement := New()
	refiner := NewRefiner(movement)
	now := time.Now()
	refiner.now = func() time.Time { return now }
	ch := auth.Character{ID: "lapidary", Inventory: []auth.ItemStack{
		{ItemID: "raw_quartz", Quantity: 2}, {ItemID: "rust_stone", Quantity: 1},
	}}
	recipe, ok := auth.RecipeByID("polished_quartz_t2")
	if !ok {
		t.Fatal("missing quartz recipe")
	}
	living := CombatView{HP: 100}
	ch.Gatherer = &auth.Profession{Level: 10}
	if refiner.Start(ch, living, "fixture", recipe) != auth.ErrRecipe {
		t.Fatal("remote lapidation")
	}
	npc, _ := NPCByID("vigilia_lapidaria")
	pos := movement.initial(ch.ID)
	pos.X, pos.Z = npc.X+1.25, npc.Z
	movement.classify(&pos.Position)
	movement.states[ch.ID] = pos
	ch.Gatherer.Level = 9
	if refiner.Start(ch, living, "fixture", recipe) != auth.ErrRecipe {
		t.Fatal("lapidation below required level")
	}
	ch.Gatherer.Level = 10
	if err := refiner.Start(ch, living, "fixture", recipe); err != nil {
		t.Fatal(err)
	}
	awards := 0
	award := func(id string) (auth.Character, error) {
		if id != recipe.ID {
			t.Fatal("wrong batch", id)
		}
		awards++
		return ch, nil
	}
	for i := 1; i <= 18; i++ {
		now = now.Add(time.Second)
		_, done := refiner.Step(ch, living, "fixture", false, award)
		if done != (i == 18) {
			t.Fatal("incorrect completion time", i)
		}
	}
	now = now.Add(time.Second)
	refiner.Step(ch, living, "fixture", false, award)
	if awards != 1 {
		t.Fatal("batch must complete once", awards)
	}
}

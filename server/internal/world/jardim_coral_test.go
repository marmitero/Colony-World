package world

import (
	"testing"

	"colony.world/server/internal/auth"
)

func TestJardimCoralPathsAndInlet(t *testing.T) {
	s := New()
	route := [][2]float64{{2094, -770}, {2108, -768}, {2128, -755}, {2147, -741}, {2164, -726}, {2182, -716},
		{2205, -720}, {2227, -726}, {2248, -717}, {2267, -705}, {2292, -700}}
	for i := 1; i < len(route); i++ {
		a, b := route[i-1], route[i]
		for j := 0; j <= 40; j++ {
			f := float64(j) / 40
			x, z := a[0]+(b[0]-a[0])*f, a[1]+(b[1]-a[1])*f
			want := "jardim_coral"
			if x < 2100 {
				want = "coroa_ilha"
			}
			if !s.Walkable(x, z) || s.Region(x, z) != want || s.boatWater(x, z) {
				t.Fatalf("trail blocked at %.2f,%.2f in %s", x, z, want)
			}
		}
	}
	for _, p := range [][2]float64{{2185, -655}, {2255, -697}, {2284, -677}, {2181, -775}} {
		if !s.Walkable(p[0], p[1]) || s.Region(p[0], p[1]) != "jardim_coral" {
			t.Fatal("terrace branch did not reach", p)
		}
	}
	for _, p := range [][2]float64{{2230, -687}, {2230, -651}, {2340, -700}, {2190, -808}} {
		if !s.boatWater(p[0], p[1]) || s.Walkable(p[0], p[1]) {
			t.Fatal("water along the channel or coast is blocked", p)
		}
	}
	entry := s.initial("pilot")
	entry.X, entry.Z = 2147, -741
	s.classify(&entry.Position)
	s.states["pilot"] = entry
	if entry.Zone != "pvp" {
		t.Fatal("Jardim must be a PvP zone", entry)
	}
	if p := s.respawn("pilot", &auth.TutorialProgress{IslandDiscovered: true}); p.Map != "farol_vigilia" || p.Zone != "safe" {
		t.Fatal("licensed visitor's respawn is not safe", p)
	}
}

func TestJardimRestoreAndCoralDeposits(t *testing.T) {
	s := New()
	c := NewCombat(s)
	checkpoint := []byte(`{"version":1,"geography_revision":5,"architecture_revision":3,"players":{"pilot":{"position":{"character_id":"pilot","map":"coroa_ilha","zone":"pvp","x":2104,"z":-770},"hp":121,"max_hp":200,"energy":90}}}`)
	if err := c.Restore(NewGather(s), checkpoint); err != nil {
		t.Fatal(err)
	}
	if p := s.State("pilot"); p.Map != "jardim_coral" || p.Zone != "pvp" || p.X != 2104 || p.Z != -770 || c.players["pilot"].hp != 121 {
		t.Fatal("old lookout position or health was lost", p)
	}
	count := 0
	for _, node := range NewGather(s).nodes {
		if node.Item != "coral_fossil" {
			continue
		}
		count++
		if node.Tool != "pickaxe" || node.Tier != 2 || !s.Walkable(node.X+1.3, node.Z) || s.Region(node.X, node.Z) != "jardim_coral" {
			t.Fatal("deposit geometry or requirements do not match", node.ID)
		}
	}
	if count != 8 {
		t.Fatal("unexpected number of fossil deposits", count)
	}
}

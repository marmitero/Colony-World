package auth

import "testing"

func TestVoyageLicenseRequiresLevelProvisionsAndOrderedMissions(t *testing.T) {
	p := TutorialProgress{PortoDiscovered: true, CoastSupplies: coastSuppliesDone}
	c := Character{Level: VoyageLevel - 1, Tutorial: &p}
	d := TutorialDialogue{}
	if err := interactVoyage(&c, &p, &d, "porto_estaleira", "voyage_start"); err != ErrTutorialAction {
		t.Fatal(err)
	}
	c.Level = VoyageLevel
	if err := interactVoyage(&c, &p, &d, "costa_guia", "voyage_tides"); err != ErrTutorialAction {
		t.Fatal(err)
	}
	for _, step := range [][2]string{{"porto_estaleira", "voyage_start"}, {"costa_guia", "voyage_tides"}, {"porto_estaleira", "voyage_permit"}, {"farol_mestre", "voyage_arrival"}} {
		if err := interactVoyage(&c, &p, &d, step[0], step[1]); err != nil {
			t.Fatal(step, err)
		}
	}
	if !c.VoyageLicensed() || !p.IslandDiscovered {
		t.Fatal(p)
	}
	p.CoastSupplies = 1
	if c.VoyageLicensed() {
		t.Fatal("missing coastal prerequisites")
	}
}

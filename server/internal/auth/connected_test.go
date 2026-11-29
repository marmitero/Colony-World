package auth

import "testing"

func TestConnectedPieces(t *testing.T) {
	a := Building{Recipe: "fence", X: 0, Z: 0}
	b := Building{Recipe: "fence", X: 3, Z: 0}
	if !validPlacement(b, []Building{a}) {
		t.Fatal("straight fence join")
	}
	b = Building{Recipe: "fence", X: 2, Z: 1, Rotation: 90}
	if !validPlacement(b, []Building{a}) {
		t.Fatal("corner fence join")
	}
	b = Building{Recipe: "fence", X: 2, Z: 0}
	if validPlacement(b, []Building{a}) {
		t.Fatal("overlapping fence")
	}
	floor := Building{Recipe: "wood_floor", X: 0, Z: 0}
	if !validPlacement(floor, []Building{a}) || floor.Contains(0, 0, .35) {
		t.Fatal("floor layer")
	}
	if !validPlacement(Building{Recipe: "wood_floor", X: 2, Z: 0}, []Building{floor}) {
		t.Fatal("floor join")
	}
	if validPlacement(Building{Recipe: "wood_floor", X: 1, Z: 0}, []Building{floor}) {
		t.Fatal("floor overlap")
	}
}

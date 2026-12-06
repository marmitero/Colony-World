package transport

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"colony.world/server/internal/auth"
	"colony.world/server/internal/world"
)

func TestNavalHTTPFullAndCompactState(t *testing.T) {
	s, err := auth.Open(t.TempDir())
	if err != nil {
		t.Fatal(err)
	}
	email, password := "naval@example.test", "naval-fixture-password"
	if _, err = s.Register(email, password); err != nil {
		t.Fatal(err)
	}
	login, err := s.Login(email, password)
	if err != nil {
		t.Fatal(err)
	}
	r, err := s.CreateCharacter(login.Token, auth.CharacterInput{Slot: 1, Name: "Estaleira", Appearance: auth.Appearance{Body: "standard", Outfit: "ocean"}})
	if err != nil {
		t.Fatal(err)
	}
	id := r.Slots[0].ID
	if _, err = s.ChangeCharacter(login.Token, id, "select"); err != nil {
		t.Fatal(err)
	}
	if err = s.SaveWorld([]byte(`{"version":1,"architecture_revision":3,"geography_revision":1,"players":{"` + id + `":{"position":{"map":"porto_junco","x":-375,"z":1017.8,"zone":"safe","character_id":"` + id + `"},"max_hp":200,"hp":200,"energy":100}}}`)); err != nil {
		t.Fatal(err)
	}
	handler := NewHandler(s)
	call := func(method, path, body, token string, want int) *httptest.ResponseRecorder {
		t.Helper()
		req := httptest.NewRequest(method, path, strings.NewReader(body))
		req.Header.Set("Content-Type", "application/json")
		if token != "" {
			req.Header.Set("Authorization", "Bearer "+token)
		}
		w := httptest.NewRecorder()
		handler.ServeHTTP(w, req)
		if w.Code != want {
			t.Fatalf("%s %d %s", path, w.Code, w.Body)
		}
		return w
	}
	const path = "/v1/world/naval"
	call("POST", path, `{"op":"commission"}`, "", 401)
	call("POST", path, `{"op":"commission"}`, login.Token, 200)
	w := call("POST", path, `{"op":"board"}`, login.Token, 200)
	var full world.Snapshot
	if json.Unmarshal(w.Body.Bytes(), &full) != nil || full.Boat != id || full.Naval == nil || full.Naval.Boat.Seats[0] != id {
		t.Fatal(w.Body)
	}
	w = call("POST", "/v1/world/move", `{"compact":true,"dx":0,"dz":1}`, login.Token, 200)
	var compact compactView
	if json.Unmarshal(w.Body.Bytes(), &compact) != nil || compact.Boat != id || compact.Naval == nil || !compact.Naval.Boat.Moored {
		t.Fatal(w.Body)
	}
	if full.ServerTimeMS <= 0 || compact.ServerTimeMS < full.ServerTimeMS {
		t.Fatalf("invalid synchronized clock in full and compact views: %d, %d", full.ServerTimeMS, compact.ServerTimeMS)
	}
	call("POST", path, `{"op":"depart"}`, login.Token, 200)
	call("POST", path, `{"op":"disembark"}`, login.Token, 409)
	call("POST", "/v1/world/leave", "", login.Token, 204)
	w = call("GET", "/v1/world/state", "", login.Token, 200)
	full = world.Snapshot{}
	if json.Unmarshal(w.Body.Bytes(), &full) != nil || full.Boat != "" || full.Z != 1017.8 || full.Naval == nil || !full.Naval.Boat.Moored {
		t.Fatal(w.Body)
	}
}

func TestLocalBoatCommandPreparesLicensedCharacterAtQuay(t *testing.T) {
	s, err := auth.Open(t.TempDir())
	if err != nil {
		t.Fatal(err)
	}
	const email, password = "boat-dev@example.test", "boat-dev-fixture-password"
	if _, err := s.Register(email, password); err != nil {
		t.Fatal(err)
	}
	login, err := s.Login(email, password)
	if err != nil {
		t.Fatal(err)
	}
	roster, err := s.CreateCharacter(login.Token, auth.CharacterInput{
		Slot: 1, Name: "Junqueiro", Appearance: auth.Appearance{Body: "standard", Outfit: "ocean"},
	})
	if err != nil {
		t.Fatal(err)
	}
	id := roster.Slots[0].ID
	if _, err := s.ChangeCharacter(login.Token, id, "select"); err != nil {
		t.Fatal(err)
	}

	call := func(h http.Handler, path, body, token string, status int) world.Snapshot {
		t.Helper()
		req := httptest.NewRequest(http.MethodPost, path, strings.NewReader(body))
		req.Header.Set("Content-Type", "application/json")
		if token != "" {
			req.Header.Set("Authorization", "Bearer "+token)
		}
		w := httptest.NewRecorder()
		h.ServeHTTP(w, req)
		if w.Code != status {
			t.Fatalf("%s: got %d, want %d: %s", path, w.Code, status, w.Body)
		}
		var state world.Snapshot
		if status == http.StatusOK {
			if err := json.Unmarshal(w.Body.Bytes(), &state); err != nil {
				t.Fatal(err)
			}
		}
		return state
	}

	const command = "/v1/world/dev/boat"
	const naval = "/v1/world/naval"
	call(NewHandler(s), command, "{}", login.Token, http.StatusConflict)
	h, err := OpenHandler(s, true)
	if err != nil {
		t.Fatal(err)
	}
	call(h, command, "{}", "", http.StatusUnauthorized)
	state := call(h, command, "{}", login.Token, http.StatusOK)
	if state.Map != "porto_junco" || state.Zone != "safe" || state.Boat != "" ||
		state.Combat.Level != auth.VoyageLevel || state.Naval == nil ||
		!state.Naval.Licensed || !state.Naval.NearQuay || state.Naval.Quay != "junco" {
		t.Fatalf("unexpected state after command: %+v", state)
	}
	repeat := call(h, command, "{}", login.Token, http.StatusOK)
	if repeat.Combat.Points != state.Combat.Points || repeat.Position != state.Position {
		t.Fatal("repeating the command changed progression or destination")
	}
	call(h, naval, `{"op":"commission"}`, login.Token, http.StatusOK)
	call(h, naval, `{"op":"outfit"}`, login.Token, http.StatusOK)
	call(h, naval, `{"op":"board"}`, login.Token, http.StatusOK)
	call(h, command, "{}", login.Token, http.StatusConflict)
	call(h, naval, `{"op":"depart"}`, login.Token, http.StatusOK)
	call(h, naval, `{"op":"moor"}`, login.Token, http.StatusOK)
	landed := call(h, naval, `{"op":"disembark"}`, login.Token, http.StatusOK)
	if landed.Position != state.Position {
		t.Fatal("expected to disembark at the original quay")
	}
}

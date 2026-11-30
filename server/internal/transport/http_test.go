package transport

import (
	"colony.world/server/internal/auth"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

func TestAPILifecycle(t *testing.T) {
	s, e := auth.Open(t.TempDir())
	if e != nil {
		t.Fatal(e)
	}
	h := NewHandler(s)
	call := func(method, path, body, token string, status int) *httptest.ResponseRecorder {
		t.Helper()
		r := httptest.NewRequest(method, path, strings.NewReader(body))
		r.Header.Set("Content-Type", "application/json")
		if token != "" {
			r.Header.Set("Authorization", "Bearer "+token)
		}
		w := httptest.NewRecorder()
		h.ServeHTTP(w, r)
		if w.Code != status {
			t.Fatalf("%s %s: %d %s", method, path, w.Code, w.Body.String())
		}
		return w
	}
	w := call("GET", "/healthz", "", "", 200)
	var health Health
	if json.Unmarshal(w.Body.Bytes(), &health) != nil || health.Database != "local_file" || health.Phase != "P1.7.2" {
		t.Fatal(w.Body.String())
	}
	call("GET", "/v1/hello", "", "", 200)
	cred := `{"email":"fixture@example.test","password":"fixture-only-1234"}`
	call("POST", "/v1/auth/register", cred, "", 201)
	call("POST", "/v1/auth/register", cred, "", 409)
	call("POST", "/v1/auth/login", `{"email":"fixture@example.test","password":"wrong-password-123"}`, "", 400)
	w = call("POST", "/v1/auth/login", cred, "", 200)
	var l auth.Login
	if json.Unmarshal(w.Body.Bytes(), &l) != nil || l.Token == "" {
		t.Fatal("login")
	}
	call("GET", "/v1/auth/me", "", l.Token, 200)
	call("POST", "/v1/auth/logout", "", l.Token, 204)
	call("GET", "/v1/auth/me", "", l.Token, 401)
	call("POST", "/v1/auth/login", `{"email":"x","password":"x","extra":true}`, "", 400)
	call("GET", "/missing", "", "", 404)
	call("POST", "/healthz", "", "", 405)
	r := httptest.NewRequest(http.MethodPost, "/v1/auth/login", strings.NewReader(cred))
	r.Header.Set("Origin", "https://example.test")
	w = httptest.NewRecorder()
	h.ServeHTTP(w, r)
	if w.Code != 403 {
		t.Fatal(w.Code)
	}
}

func TestWorldRequiresSelectedCharacter(t *testing.T) {
	s, e := auth.Open(t.TempDir())
	if e != nil {
		t.Fatal(e)
	}
	h := NewHandler(s)
	call := func(method, path, body, token string, status int) *httptest.ResponseRecorder {
		t.Helper()
		r := httptest.NewRequest(method, path, strings.NewReader(body))
		r.Header.Set("Content-Type", "application/json")
		if token != "" {
			r.Header.Set("Authorization", "Bearer "+token)
		}
		w := httptest.NewRecorder()
		h.ServeHTTP(w, r)
		if w.Code != status {
			t.Fatalf("%s %d %s", path, w.Code, w.Body.String())
		}
		return w
	}
	call("GET", "/v1/world/state", "", "", 401)
	call("GET", "/v1/world/quests", "", "", 401)
	cred := `{"email":"world@example.test","password":"fixture-only-1234"}`
	call("POST", "/v1/auth/register", cred, "", 201)
	w := call("POST", "/v1/auth/login", cred, "", 200)
	var login auth.Login
	if json.Unmarshal(w.Body.Bytes(), &login) != nil {
		t.Fatal("login")
	}
	call("GET", "/v1/world/state", "", login.Token, 404)
	call("GET", "/v1/world/quests", "", login.Token, 404)
	w = call("POST", "/v1/characters", `{"slot":1,"name":"WorldFixture","appearance":{"body":"standard","outfit":"earth","face":"oval","skin":"natural","hair":"short","hair_color":"brown"}}`, login.Token, 201)
	var roster auth.Roster
	if json.Unmarshal(w.Body.Bytes(), &roster) != nil || roster.Slots[0] == nil {
		t.Fatal("create")
	}
	id := roster.Slots[0].ID
	call("POST", "/v1/characters/"+id+"/select", "", login.Token, 200)
	call("GET", "/v1/world/state", "", login.Token, 200)
	call("GET", "/v1/world/quests", "", login.Token, 200)
	call("POST", "/v1/world/attack", `{"target":"creature_004","kind":"basic"}`, login.Token, 409)
	call("POST", "/v1/world/attributes", `{"attribute":"strength"}`, login.Token, 409)
	call("POST", "/v1/world/respawn", "{}", login.Token, 409)
	call("POST", "/v1/world/potion", "{}", login.Token, 409)
	call("POST", "/v1/world/equipment", `{"slot":"weapon","item":"weapon_iron_sword"}`, login.Token, 409)
	call("POST", "/v1/world/buy", `{"npc":"tovan","item":"weapon_iron_sword"}`, login.Token, 409)
	call("POST", "/v1/world/gather", `{"node":"resource_023","continuous":true}`, login.Token, 409)
	call("POST", "/v1/world/craft", `{"recipe":"health_potion_t1"}`, login.Token, 409)
	call("POST", "/v1/world/gather_stop", "{}", login.Token, 200)
	call("POST", "/v1/world/travel", `{"destination":"bosque"}`, login.Token, 410)
	call("POST", "/v1/world/interact", `{"npc_id":"maia","action":"accept"}`, login.Token, 409)
	call("POST", "/v1/world/interact", `{"npc_id":"unknown","action":"talk"}`, login.Token, 404)
	call("POST", "/v1/world/move", `{"dx":0,"dz":-1,"run":false}`, login.Token, 200)
	call("POST", "/v1/world/move", `{"dx":2,"dz":0,"run":false}`, login.Token, 400)
	call("POST", "/v1/characters/"+id+"/appearance", `{"body":"sturdy","outfit":"ocean","face":"angular","skin":"deep","hair":"swept","hair_color":"copper"}`, login.Token, 200)
}

func TestMultiplayerSessionPrivacyAndLeave(t *testing.T) {
	s, e := auth.Open(t.TempDir())
	if e != nil {
		t.Fatal(e)
	}
	h := NewHandler(s)
	call := func(method, path, body, token string, status int) map[string]any {
		t.Helper()
		r := httptest.NewRequest(method, path, strings.NewReader(body))
		r.Header.Set("Content-Type", "application/json")
		if token != "" {
			r.Header.Set("Authorization", "Bearer "+token)
		}
		w := httptest.NewRecorder()
		h.ServeHTTP(w, r)
		if w.Code != status {
			t.Fatalf("%s: %d %s", path, w.Code, w.Body.String())
		}
		out := map[string]any{}
		if w.Body.Len() > 0 {
			if err := json.Unmarshal(w.Body.Bytes(), &out); err != nil {
				t.Fatal(err)
			}
		}
		return out
	}
	newPlayer := func(name string) (string, string) {
		cred := `{"email":"` + name + `@example.test","password":"fixture-only-1234"}`
		call("POST", "/v1/auth/register", cred, "", 201)
		token := call("POST", "/v1/auth/login", cred, "", 200)["token"].(string)
		roster := call("POST", "/v1/characters", `{"slot":1,"name":"`+name+`","appearance":{"body":"standard","outfit":"forest"}}`, token, 201)
		id := roster["slots"].([]any)[0].(map[string]any)["id"].(string)
		call("POST", "/v1/characters/"+id+"/select", "{}", token, 200)
		return token, id
	}
	a, aid := newPlayer("Alice")
	b, bid := newPlayer("Beto")
	call("GET", "/v1/world/state", "", a, 200)
	state := call("GET", "/v1/world/state", "", b, 200)
	peers := state["peers"].([]any)
	if len(peers) != 1 {
		t.Fatal(peers)
	}
	peer := peers[0].(map[string]any)
	if peer["character_id"] != aid || peer["name"] != "Alice" {
		t.Fatal(peer)
	}
	for _, key := range []string{"email", "account", "token", "inventory", "gold", "progression", "equipment"} {
		if _, ok := peer[key]; ok {
			t.Fatal("private field", key)
		}
	}
	state = call("GET", "/v1/world/state", "", a, 200)
	if state["peers"].([]any)[0].(map[string]any)["character_id"] != bid {
		t.Fatal("mutual")
	}
	call("POST", "/v1/world/leave", "{}", a, 204)
	state = call("POST", "/v1/world/move", `{"dx":0,"dz":0,"run":false}`, b, 200)
	if len(state["peers"].([]any)) != 0 {
		t.Fatal("leave")
	}
	call("GET", "/v1/world/state", "", a, 200)
	call("POST", "/v1/auth/logout", "{}", a, 204)
	state = call("POST", "/v1/world/move", `{"dx":0,"dz":0,"run":false}`, b, 200)
	if len(state["peers"].([]any)) != 0 {
		t.Fatal("logout")
	}
	call("POST", "/v1/world/leave", "{}", a, 401)
}

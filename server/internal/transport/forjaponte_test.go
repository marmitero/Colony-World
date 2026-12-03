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

func TestMarketAcrossCities(t *testing.T) {
	for city, broker := range map[string]string{"forjaponte": "forja_corretor", "porto_junco": "porto_corretor", "vigilia_alta": "vigilia_corretor"} {
		t.Run(city, func(t *testing.T) { testMarketAcrossCities(t, city, broker) })
	}
}

func testMarketAcrossCities(t *testing.T, sellerCity, broker string) {
	t.Helper()
	s, err := auth.Open(t.TempDir())
	if err != nil {
		t.Fatal(err)
	}
	create := func(name string) (string, string) {
		t.Helper()
		email := name + "@example.test"
		const password = "fixture-only-password-123"
		if _, err := s.Register(email, password); err != nil {
			t.Fatal(err)
		}
		login, err := s.Login(email, password)
		if err != nil {
			t.Fatal(err)
		}
		r, err := s.CreateCharacter(login.Token, auth.CharacterInput{Slot: 1, Name: name, Appearance: auth.Appearance{Body: "standard", Outfit: "forest"}})
		if err != nil {
			t.Fatal(err)
		}
		id := r.Slots[0].ID
		if _, err = s.ChangeCharacter(login.Token, id, "select"); err != nil {
			t.Fatal(err)
		}
		if _, err = s.PrepareResidenceTest(login.Token, id); err != nil {
			t.Fatal(err)
		}
		return login.Token, id
	}
	seller, aid := create("PonteVendedora")
	buyer, bid := create("VilaComprador")
	n, _ := world.NPCByID(broker)
	o, _ := world.NPCByID("oren")
	fixture := map[string]any{"version": 1, "players": map[string]any{
		aid: map[string]any{"position": world.Position{CharacterID: aid, Map: sellerCity, Zone: "safe", X: n.X + 1.5, Z: n.Z}, "hp": 200, "max_hp": 200},
		bid: map[string]any{"position": world.Position{CharacterID: bid, Map: "bravamar", Zone: "safe", X: o.X + 1, Z: o.Z}, "hp": 200, "max_hp": 200},
	}}
	raw, _ := json.Marshal(fixture)
	if err = s.SaveWorld(raw); err != nil {
		t.Fatal(err)
	}
	h := NewHandler(s)
	market := func(token, body string) auth.MarketView {
		t.Helper()
		request := httptest.NewRequest(http.MethodPost, "/v1/world/market", strings.NewReader(body))
		request.Header.Set("Authorization", "Bearer "+token)
		request.Header.Set("Content-Type", "application/json")
		response := httptest.NewRecorder()
		h.ServeHTTP(response, request)
		var out struct {
			Market auth.MarketView `json:"market"`
		}
		if response.Code != 200 || json.Unmarshal(response.Body.Bytes(), &out) != nil {
			t.Fatalf("%d %s", response.Code, response.Body.String())
		}
		return out.Market
	}
	book := market(seller, `{"op":"place","side":"sell","item":"potion_health","price":1,"quantity":1}`)
	if len(book.Orders) != 1 {
		t.Fatal(book)
	}
	book = market(buyer, `{"op":"inspect"}`)
	if len(book.Orders) != 1 || book.Orders[0].Mine {
		t.Fatal("Bravamar did not see the regional order", book)
	}
	order := book.Orders[0]
	payload, _ := json.Marshal(auth.MarketInput{Op: "take", Item: order.Item, OrderID: order.ID, Price: order.Price, Quantity: 1})
	book = market(buyer, string(payload))
	if len(book.Orders) != 0 || book.Wallet.Items["potion_health"] != 1 {
		t.Fatal("cross-town purchase failed", book)
	}
}

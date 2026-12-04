package transport

import (
	"colony.world/server/internal/auth"
	"colony.world/server/internal/world"
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"strings"
	"sync"
	"time"
)

const ProtocolVersion = 1
const Phase = "P3.2.2"

type Health struct {
	Service         string `json:"service"`
	Status          string `json:"status"`
	Phase           string `json:"phase"`
	ProtocolVersion int    `json:"protocol_version"`
	Database        string `json:"database"`
}
type credentials struct {
	Email    string `json:"email"`
	Password string `json:"password"`
}

func NewHandler(s *auth.Service) http.Handler {
	h, err := OpenHandler(s)
	if err != nil {
		panic(err)
	}
	return h
}
func OpenHandler(s *auth.Service, development ...bool) (http.Handler, error) {
	localDevelopment := len(development) > 0 && development[0]
	creative := map[string]string{}
	mux := http.NewServeMux()
	movement := world.New()
	combat := world.NewCombat(movement)
	var worldMu sync.Mutex
	gather := world.NewGather(movement)
	refiner := world.NewRefiner(movement)
	cadence := compactCadence{}
	if err := combat.Restore(gather, s.WorldCheckpoint()); err != nil {
		return nil, err
	}
	var lastSave time.Time
	save := func(force bool) error {
		if !force && time.Since(lastSave) < 2*time.Second {
			return nil
		}
		if e := s.SaveWorld(combat.Checkpoint(gather)); e != nil {
			return e
		}
		lastSave = time.Now()
		return nil
	}
	writeState := func(w http.ResponseWriter, r *http.Request, st world.Snapshot, compact ...bool) {
		ch, err := s.Selected(bearer(r))
		if err != nil {
			authError(w, err)
			return
		}
		st.Creative = localDevelopment && creative[bearer(r)] == ch.ID
		v := gather.View(ch, bearer(r))
		st.Gather = &v
		rv := refiner.View(ch.ID, bearer(r))
		st.Refine = &rv
		if st.Instance != "" {
			buildings := s.ResidenceBuildings(ch.ID, st.Instance)
			st.Buildings = &buildings
			farm := s.ResidenceFarm(ch.ID, st.Instance)
			st.Farm = &farm
			movement.SetResidenceBuildings(st.Instance, buildings)
		}
		limitWorldInterest(&st)
		if err := save(r.URL.Path != "/v1/world/move"); err != nil {
			authError(w, err)
			return
		}
		if len(compact) > 0 && compact[0] {
			force := len(compact) > 1 && compact[1]
			write(w, 200, cadence.view(ch.ID, st, time.Now(), force))
		} else {
			delete(cadence, ch.ID)
			if r.URL.Path == "/v1/world/market" {
				write(w, 200, struct {
					world.Snapshot
					Market auth.MarketView `json:"market"`
				}{st, s.MarketView(ch.ID)})
			} else if r.URL.Path == "/v1/world/contracts" {
				write(w, 200, struct {
					world.Snapshot
					Contracts auth.ContractView `json:"contracts"`
				}{st, s.ContractView(ch.ID)})
			} else if r.URL.Path == "/v1/world/residence" {
				write(w, 200, struct {
					world.Snapshot
					Residence auth.ResidenceView `json:"residence"`
				}{st, s.ResidenceView(ch.ID)})
			} else {
				write(w, 200, st)
			}
		}
	}
	mux.HandleFunc("POST /v1/world/market", func(w http.ResponseWriter, r *http.Request) {
		var in auth.MarketInput
		if !decode(w, r, &in) {
			return
		}
		worldMu.Lock()
		defer worldMu.Unlock()
		c, e := s.Selected(bearer(r))
		if e != nil {
			authError(w, e)
			return
		}
		reject := func() { write(w, 409, map[string]any{"error": "market_unavailable", "market": s.MarketView(c.ID)}) }
		if !movement.NearAnyNPC(c.ID, "oren", "forja_corretor", "porto_corretor", "vigilia_corretor") || combat.State(c).Combat.Dead {
			write(w, 409, map[string]string{"error": "market_unavailable"})
			return
		}
		if in.Op != "inspect" {
			next, e := s.MarketAction(bearer(r), c.ID, in)
			if e != nil {
				if errors.Is(e, auth.ErrMarket) {
					reject()
					return
				}
				authError(w, e)
				return
			}
			c = next
		}
		writeState(w, r, combat.State(c))
	})
	mux.HandleFunc("POST /v1/world/contracts", func(w http.ResponseWriter, r *http.Request) {
		var in auth.ContractInput
		if !decode(w, r, &in) {
			return
		}
		worldMu.Lock()
		defer worldMu.Unlock()
		c, e := s.Selected(bearer(r))
		if e != nil {
			authError(w, e)
			return
		}
		oren, _ := world.NPCByID("oren")
		if !movement.NearNPC(c.ID, oren) || combat.State(c).Combat.Dead {
			write(w, 409, map[string]string{"error": "contract_unavailable"})
			return
		}
		next, e := s.ContractAction(bearer(r), c.ID, in)
		if e != nil {
			if errors.Is(e, auth.ErrContract) {
				write(w, 409, map[string]any{"error": "contract_unavailable", "contracts": s.ContractView(c.ID)})
				return
			}
			authError(w, e)
			return
		}
		writeState(w, r, combat.State(next))
	})
	mux.HandleFunc("POST /v1/world/farm", func(w http.ResponseWriter, r *http.Request) {
		var in struct {
			Op         string `json:"op"`
			Product    string `json:"product"`
			BuildingID int    `json:"building_id"`
		}
		if !decode(w, r, &in) {
			return
		}
		worldMu.Lock()
		defer worldMu.Unlock()
		c, e := s.Selected(bearer(r))
		if e != nil {
			authError(w, e)
			return
		}
		p := movement.State(c.ID)
		reject := func() { write(w, 409, map[string]string{"error": "farm_unavailable"}) }
		if p.Instance != c.ID || c.Residence == nil || combat.State(c).Combat.Dead {
			reject()
			return
		}
		next, e := s.FarmAction(bearer(r), c.ID, in.Op, in.Product, in.BuildingID, localDevelopment && creative[bearer(r)] == c.ID)
		if e != nil {
			if errors.Is(e, auth.ErrFarm) {
				reject()
				return
			}
			authError(w, e)
			return
		}
		writeState(w, r, combat.State(next))
	})
	mux.HandleFunc("POST /v1/world/building", func(w http.ResponseWriter, r *http.Request) {
		var in struct {
			Op       string        `json:"op"`
			Building auth.Building `json:"building"`
		}
		if !decode(w, r, &in) {
			return
		}
		worldMu.Lock()
		defer worldMu.Unlock()
		c, e := s.Selected(bearer(r))
		if e != nil {
			authError(w, e)
			return
		}
		p := movement.State(c.ID)
		reject := func() { write(w, 409, map[string]string{"error": "building_unavailable"}) }
		if p.Instance != c.ID || c.Residence == nil || combat.State(c).Combat.Dead {
			reject()
			return
		}
		var next auth.Character
		switch in.Op {
		case "place":
			if combat.BuildingOccupied(p.Instance, in.Building) {
				reject()
				return
			}
			next, e = s.Build(bearer(r), c.ID, in.Building, localDevelopment && creative[bearer(r)] == c.ID)
		case "edit":
			// Look up the real recipe; never trust a replacement recipe from the client.
			found := false
			for _, old := range c.Residence.Buildings {
				if old.ID != in.Building.ID {
					continue
				}
				in.Building.Recipe = old.Recipe
				found = true
				break
			}
			if !found || combat.BuildingOccupied(p.Instance, in.Building) {
				reject()
				return
			}
			next, e = s.EditBuilding(bearer(r), c.ID, in.Building)
		case "dismantle":
			next, e = s.Dismantle(bearer(r), c.ID, in.Building.ID)
		default:
			reject()
			return
		}
		if e != nil {
			if errors.Is(e, auth.ErrBuilding) {
				reject()
				return
			}
			authError(w, e)
			return
		}
		writeState(w, r, combat.State(next))
	})
	mux.HandleFunc("POST /v1/world/dev/creative", func(w http.ResponseWriter, r *http.Request) {
		var in struct{}
		if !decode(w, r, &in) {
			return
		}
		worldMu.Lock()
		defer worldMu.Unlock()
		c, e := s.Selected(bearer(r))
		if e != nil {
			authError(w, e)
			return
		}
		if !localDevelopment {
			write(w, 409, map[string]string{"error": "development_disabled"})
			return
		}
		token := bearer(r)
		if creative[token] == c.ID {
			delete(creative, token)
		} else {
			creative[token] = c.ID
		}
		writeState(w, r, combat.State(c))
	})
	// Temporary local residential testing, enabled explicitly by the local launcher.
	mux.HandleFunc("POST /v1/world/dev/residence", func(w http.ResponseWriter, r *http.Request) {
		var in struct{}
		if !decode(w, r, &in) {
			return
		}
		worldMu.Lock()
		defer worldMu.Unlock()
		c, e := s.Selected(bearer(r))
		if e != nil {
			authError(w, e)
			return
		}
		if !localDevelopment {
			write(w, 409, map[string]string{"error": "development_disabled"})
			return
		}
		state := combat.State(c)
		if state.Combat.Dead || state.Zone == "arena" {
			write(w, 409, map[string]string{"error": "travel_unavailable"})
			return
		}
		next, e := s.PrepareResidenceTest(bearer(r), c.ID)
		if e != nil {
			authError(w, e)
			return
		}
		gather.Stop(c.ID, "Coleta encerrada.")
		refiner.Stop(c.ID, "Refino encerrado.")
		combat.Leave(c.ID)
		movement.LeaveBoat(c.ID)
		movement.MoveToResidenceRegistrar(c.ID)
		writeState(w, r, combat.State(next))
	})
	mux.HandleFunc("POST /v1/world/dev/boat", func(w http.ResponseWriter, r *http.Request) {
		var in struct{}
		if !decode(w, r, &in) {
			return
		}
		worldMu.Lock()
		defer worldMu.Unlock()
		c, e := s.Selected(bearer(r))
		if e != nil {
			authError(w, e)
			return
		}
		if !localDevelopment {
			write(w, 409, map[string]string{"error": "development_disabled"})
			return
		}
		state := combat.State(c)
		if state.Combat.Dead || state.Zone == "arena" || state.Zone == "pvp" || state.Boat != "" {
			write(w, 409, map[string]string{"error": "travel_unavailable"})
			return
		}
		next, e := s.PrepareVoyageTest(bearer(r), c.ID)
		if e != nil {
			authError(w, e)
			return
		}
		gather.Stop(c.ID, "Coleta encerrada.")
		refiner.Stop(c.ID, "Refino encerrado.")
		combat.Leave(c.ID)
		movement.MoveToVoyageQuay(c.ID)
		writeState(w, r, combat.State(next))
	})
	mux.HandleFunc("POST /v1/world/residence", func(w http.ResponseWriter, r *http.Request) {
		var in struct {
			Op   string `json:"op"`
			Name string `json:"name"`
		}
		if !decode(w, r, &in) {
			return
		}
		worldMu.Lock()
		defer worldMu.Unlock()
		c, e := s.Selected(bearer(r))
		if e != nil {
			authError(w, e)
			return
		}
		p := movement.State(c.ID)
		if p.Instance != "" && !s.ResidenceAccess(c.ID, p.Instance) {
			movement.ExitResidence(c.ID)
			p = movement.State(c.ID)
		}
		st := combat.State(c)
		reject := func(code string) { write(w, 409, map[string]any{"error": code, "residence": s.ResidenceView(c.ID)}) }
		sela, _ := world.NPCByID("sela")
		near := movement.NearNPC(c.ID, sela)
		switch in.Op {
		case "inspect":
		case "buy":
			if !near || st.Combat.Dead {
				reject("residence_sela")
				return
			}
			next, e := s.PurchaseResidence(bearer(r), c.ID)
			if e != nil {
				if errors.Is(e, auth.ErrResidence) {
					reject("residence_purchase")
					return
				}
				authError(w, e)
				return
			}
			c = next
		case "enter":
			if !near || st.Combat.Dead {
				reject("residence_sela")
				return
			}
			owner := c.ID
			if in.Name != "" {
				owner = s.ResidenceOwner(in.Name)
			}
			if owner == "" || !s.ResidenceAccess(c.ID, owner) {
				reject("residence_access")
				return
			}
			gather.Stop(c.ID, "Coleta encerrada.")
			refiner.Stop(c.ID, "Refino encerrado.")
			movement.EnterResidence(c.ID, owner)
		case "exit":
			if p.Instance == "" {
				reject("residence_access")
				return
			}
			movement.ExitResidence(c.ID)
		case "request", "invite", "approve", "deny", "revoke":
			if e = s.ResidencePermission(bearer(r), c.ID, in.Op, in.Name); e != nil {
				if errors.Is(e, auth.ErrResidence) {
					reject("residence_permission")
					return
				}
				authError(w, e)
				return
			}
			if in.Op == "revoke" {
				combat.EjectGuests(c.ID, func(id string) bool { return s.ResidenceAccess(id, c.ID) })
			}
		default:
			reject("residence_action")
			return
		}
		writeState(w, r, combat.State(c))
	})
	mux.HandleFunc("GET /healthz", func(w http.ResponseWriter, r *http.Request) {
		write(w, 200, Health{"colony-world", "ok", Phase, ProtocolVersion, "local_file"})
	})
	mux.HandleFunc("GET /v1/hello", func(w http.ResponseWriter, r *http.Request) {
		write(w, 200, map[string]any{"service": "colony-world", "phase": Phase, "protocol_version": ProtocolVersion, "world": "Bravamar", "mode": "persistence", "gameplay": true})
	})
	mux.HandleFunc("POST /v1/auth/register", func(w http.ResponseWriter, r *http.Request) {
		var c credentials
		if !decode(w, r, &c) {
			return
		}
		a, err := s.Register(c.Email, c.Password)
		if err != nil {
			authError(w, err)
			return
		}
		write(w, 201, a)
	})
	mux.HandleFunc("POST /v1/auth/login", func(w http.ResponseWriter, r *http.Request) {
		var c credentials
		if !decode(w, r, &c) {
			return
		}
		a, err := s.Login(c.Email, c.Password)
		if err != nil {
			authError(w, err)
			return
		}
		write(w, 200, a)
	})
	mux.HandleFunc("GET /v1/auth/me", func(w http.ResponseWriter, r *http.Request) {
		a, err := s.Me(bearer(r))
		if err != nil {
			authError(w, err)
			return
		}
		write(w, 200, a)
	})
	mux.HandleFunc("POST /v1/auth/logout", func(w http.ResponseWriter, r *http.Request) {
		worldMu.Lock()
		defer worldMu.Unlock()
		if c, err := s.Selected(bearer(r)); err == nil {
			gather.Stop(c.ID, "Sessão encerrada.")
			refiner.Stop(c.ID, "Refino cancelado; materiais preservados.")
			delete(creative, bearer(r))
			combat.Leave(c.ID)
			movement.LeaveBoat(c.ID)
			movement.ExitResidence(c.ID)
			if err := save(true); err != nil {
				authError(w, err)
				return
			}
		}
		if err := s.Logout(bearer(r)); err != nil {
			authError(w, err)
			return
		}
		w.WriteHeader(204)
	})
	mux.HandleFunc("GET /v1/characters", func(w http.ResponseWriter, r *http.Request) {
		roster, e := s.Characters(bearer(r))
		if e != nil {
			authError(w, e)
			return
		}
		write(w, 200, roster)
	})
	mux.HandleFunc("POST /v1/characters", func(w http.ResponseWriter, r *http.Request) {
		var input auth.CharacterInput
		if !decode(w, r, &input) {
			return
		}
		roster, e := s.CreateCharacter(bearer(r), input)
		if e != nil {
			authError(w, e)
			return
		}
		write(w, 201, roster)
	})
	for _, action := range []string{"select", "delete", "cancel_delete"} {
		mux.HandleFunc("POST /v1/characters/{id}/"+action, func(w http.ResponseWriter, r *http.Request) {
			worldMu.Lock()
			defer worldMu.Unlock()
			delete(creative, bearer(r))
			if c, err := s.Selected(bearer(r)); err == nil {
				gather.Stop(c.ID, "Sessão encerrada.")
				refiner.Stop(c.ID, "Refino cancelado; materiais preservados.")
				combat.Leave(c.ID)
				movement.LeaveBoat(c.ID)
				movement.ExitResidence(c.ID)
				if err := save(true); err != nil {
					authError(w, err)
					return
				}
			}
			roster, e := s.ChangeCharacter(bearer(r), r.PathValue("id"), action)
			if e != nil {
				authError(w, e)
				return
			}
			write(w, 200, roster)
		})
	}
	mux.HandleFunc("POST /v1/characters/{id}/appearance", func(w http.ResponseWriter, r *http.Request) {
		var input auth.Appearance
		if !decode(w, r, &input) {
			return
		}
		roster, e := s.UpdateAppearance(bearer(r), r.PathValue("id"), input)
		if e != nil {
			authError(w, e)
			return
		}
		write(w, 200, roster)
	})
	mux.HandleFunc("POST /v1/world/leave", func(w http.ResponseWriter, r *http.Request) {
		worldMu.Lock()
		defer worldMu.Unlock()
		c, e := s.Selected(bearer(r))
		if e != nil {
			authError(w, e)
			return
		}
		gather.Stop(c.ID, "Sessão encerrada.")
		refiner.Stop(c.ID, "Refino cancelado; materiais preservados.")
		delete(creative, bearer(r))
		combat.Leave(c.ID)
		movement.LeaveBoat(c.ID)
		movement.ExitResidence(c.ID)
		if err := save(true); err != nil {
			authError(w, err)
			return
		}
		w.WriteHeader(204)
	})
	mux.HandleFunc("GET /v1/world/state", func(w http.ResponseWriter, r *http.Request) {
		c, e := s.Selected(bearer(r))
		if e != nil {
			authError(w, e)
			return
		}
		worldMu.Lock()
		defer worldMu.Unlock()
		c, e = s.Selected(bearer(r))
		if e != nil {
			authError(w, e)
			return
		}
		gather.Stop(c.ID, "Sessão encerrada.")
		refiner.Stop(c.ID, "Refino cancelado; materiais preservados.")
		if p := movement.State(c.ID); p.Instance != "" && !s.ResidenceAccess(c.ID, p.Instance) {
			movement.ExitResidence(c.ID)
		}
		writeState(w, r, combat.State(c))
	})
	mux.HandleFunc("POST /v1/world/move", func(w http.ResponseWriter, r *http.Request) {
		c, e := s.Selected(bearer(r))
		if e != nil {
			authError(w, e)
			return
		}
		var input world.Input
		if !decode(w, r, &input) {
			return
		}
		worldMu.Lock()
		defer worldMu.Unlock()
		c, e = s.Selected(bearer(r))
		if e != nil {
			authError(w, e)
			return
		}
		if p := movement.State(c.ID); p.Instance != "" && !s.ResidenceAccess(c.ID, p.Instance) {
			movement.ExitResidence(c.ID)
			writeState(w, r, combat.State(c))
			return
		}
		if p := movement.State(c.ID); p.Instance != "" {
			movement.SetResidenceBuildings(p.Instance, s.ResidenceBuildings(c.ID, p.Instance))
		}
		pos, e := combat.Move(c, input)
		if e != nil {
			write(w, 400, map[string]string{"error": "invalid_movement"})
			return
		}
		next, err := gather.Step(c, pos.Position, pos.Combat, bearer(r), input.Moving(), func(n world.Resource, continuous bool) (auth.GatherResult, error) {
			return s.AwardGather(bearer(r), c.ID, n.Item, n.Tool, continuous, combat.Checkpoint(gather))
		})
		if err != nil {
			gather.Stop(c.ID, "Coleta interrompida.")
			refiner.Stop(c.ID, "Refino cancelado; materiais preservados.")
		}
		rewarded := err == nil && next.Gatherer != c.Gatherer
		if rewarded {
			pos = combat.State(next)
			c = next
		}
		next, done := refiner.Step(c, pos.Combat, bearer(r), input.Moving(), func(recipe string) (auth.Character, error) { return s.Craft(bearer(r), c.ID, recipe) })
		if done {
			pos = combat.State(next)
		}
		writeState(w, r, pos, input.Compact, rewarded || done)
	})
	mux.HandleFunc("POST /v1/world/naval", func(w http.ResponseWriter, r *http.Request) {
		var input struct {
			Op       string `json:"op"`
			Item     string `json:"item"`
			Quantity int    `json:"quantity"`
		}
		if !decode(w, r, &input) {
			return
		}
		worldMu.Lock()
		defer worldMu.Unlock()
		c, err := s.Selected(bearer(r))
		if err != nil {
			authError(w, err)
			return
		}
		fail := func() { write(w, 409, map[string]string{"error": "naval_unavailable"}) }
		if combat.State(c).Combat.Dead {
			fail()
			return
		}
		if input.Op == "load" || input.Op == "unload" {
			if movement.BoatAction(c.ID, "cargo") != nil {
				fail()
				return
			}
			c, err = s.TransferBoatCargo(bearer(r), c.ID, input.Item, input.Quantity, input.Op == "load")
			if err != nil {
				if errors.Is(err, auth.ErrInventory) {
					fail()
				} else {
					authError(w, err)
				}
				return
			}
		} else if movement.BoatAction(c.ID, input.Op, c.VoyageLicensed()) != nil || input.Op == "cargo" {
			fail()
			return
		}
		gather.Stop(c.ID, "Coleta encerrada no cais.")
		refiner.Stop(c.ID, "Refino cancelado; materiais preservados.")
		writeState(w, r, combat.State(c))
	})
	mux.HandleFunc("POST /v1/world/attack", func(w http.ResponseWriter, r *http.Request) {
		var input struct {
			Target string `json:"target"`
			Kind   string `json:"kind"`
		}
		if !decode(w, r, &input) {
			return
		}
		worldMu.Lock()
		defer worldMu.Unlock()
		c, e := s.Selected(bearer(r))
		if e != nil {
			authError(w, e)
			return
		}
		gather.Stop(c.ID, "Coleta interrompida.")
		refiner.Stop(c.ID, "Refino cancelado; materiais preservados.")
		state, e := combat.Attack(c, input.Target, input.Kind, func(level int, species string) (auth.KillResult, error) {
			return s.AwardKillLoot(bearer(r), c.ID, level, species, combat.Checkpoint(gather))
		})
		if e != nil {
			if errors.Is(e, world.ErrCombat) {
				write(w, 409, map[string]any{"error": "combat_unavailable", "state": state})
				return
			}
			authError(w, e)
			return
		}
		writeState(w, r, state)
	})
	mux.HandleFunc("POST /v1/world/attributes", func(w http.ResponseWriter, r *http.Request) {
		var input struct {
			Attribute string `json:"attribute"`
		}
		if !decode(w, r, &input) {
			return
		}
		worldMu.Lock()
		defer worldMu.Unlock()
		c, e := s.Selected(bearer(r))
		if e != nil {
			authError(w, e)
			return
		}
		if combat.State(c).Combat.Dead {
			write(w, 409, map[string]string{"error": "combat_unavailable"})
			return
		}
		gather.Stop(c.ID, "Coleta interrompida.")
		refiner.Stop(c.ID, "Refino cancelado; materiais preservados.")
		c, e = s.Allocate(bearer(r), c.ID, input.Attribute)
		if e != nil {
			authError(w, e)
			return
		}
		writeState(w, r, combat.State(c))
	})
	mux.HandleFunc("POST /v1/world/equipment", func(w http.ResponseWriter, r *http.Request) {
		var input struct {
			Slot string `json:"slot"`
			Item string `json:"item"`
		}
		if !decode(w, r, &input) {
			return
		}
		worldMu.Lock()
		defer worldMu.Unlock()
		c, e := s.Selected(bearer(r))
		if e != nil {
			authError(w, e)
			return
		}
		if combat.State(c).Combat.Dead {
			authError(w, auth.ErrInventory)
			return
		}
		gather.Stop(c.ID, "Coleta interrompida.")
		refiner.Stop(c.ID, "Refino cancelado; materiais preservados.")
		c, e = s.Equip(bearer(r), c.ID, input.Item, input.Slot)
		if e != nil {
			authError(w, e)
			return
		}
		writeState(w, r, combat.State(c))
	})
	mux.HandleFunc("POST /v1/world/potion", func(w http.ResponseWriter, r *http.Request) {
		var input struct {
			Item string `json:"item"`
		}
		if !decode(w, r, &input) {
			return
		}
		worldMu.Lock()
		defer worldMu.Unlock()
		c, e := s.Selected(bearer(r))
		if e != nil {
			authError(w, e)
			return
		}
		gather.Stop(c.ID, "Coleta interrompida.")
		refiner.Stop(c.ID, "Refino cancelado; materiais preservados.")
		state, e := combat.PotionItem(c, input.Item, func() (auth.Character, error) {
			return s.ConsumeHealthItem(bearer(r), c.ID, input.Item, combat.Checkpoint(gather))
		})
		if e != nil {
			if errors.Is(e, world.ErrCombat) {
				write(w, 409, map[string]any{"error": "potion_unavailable", "state": state})
				return
			}
			authError(w, e)
			return
		}
		writeState(w, r, state)
	})
	mux.HandleFunc("POST /v1/world/consume", func(w http.ResponseWriter, r *http.Request) {
		var in struct {
			Item string `json:"item"`
		}
		if !decode(w, r, &in) {
			return
		}
		worldMu.Lock()
		defer worldMu.Unlock()
		c, e := s.Selected(bearer(r))
		if e != nil {
			authError(w, e)
			return
		}
		if combat.State(c).Combat.Dead {
			authError(w, auth.ErrInventory)
			return
		}
		next, e := s.ConsumeBuff(bearer(r), c.ID, in.Item)
		if e != nil {
			authError(w, e)
			return
		}
		gather.Stop(c.ID, "Coleta interrompida.")
		refiner.Stop(c.ID, "Refino encerrado.")
		writeState(w, r, combat.State(next))
	})
	mux.HandleFunc("POST /v1/world/buy", func(w http.ResponseWriter, r *http.Request) {
		var input struct {
			NPC  string `json:"npc"`
			Item string `json:"item"`
		}
		if !decode(w, r, &input) {
			return
		}
		worldMu.Lock()
		defer worldMu.Unlock()
		c, e := s.Selected(bearer(r))
		if e != nil {
			authError(w, e)
			return
		}
		n, ok := world.NPCByID(input.NPC)
		if !ok || !movement.NearNPC(c.ID, n) || combat.State(c).Combat.Dead {
			authError(w, auth.ErrInventory)
			return
		}
		c, e = s.Buy(bearer(r), c.ID, input.NPC, input.Item)
		if e != nil {
			authError(w, e)
			return
		}
		writeState(w, r, combat.State(c))
	})
	mux.HandleFunc("POST /v1/world/respawn", func(w http.ResponseWriter, r *http.Request) {
		worldMu.Lock()
		defer worldMu.Unlock()
		c, e := s.Selected(bearer(r))
		if e != nil {
			authError(w, e)
			return
		}
		gather.Stop(c.ID, "Coleta interrompida.")
		refiner.Stop(c.ID, "Refino cancelado; materiais preservados.")
		state, e := combat.Respawn(c)
		if e != nil {
			write(w, 409, map[string]string{"error": "combat_unavailable"})
			return
		}
		writeState(w, r, state)
	})
	mux.HandleFunc("POST /v1/world/craft", func(w http.ResponseWriter, r *http.Request) {
		var input struct {
			Recipe string `json:"recipe"`
		}
		if !decode(w, r, &input) {
			return
		}
		worldMu.Lock()
		defer worldMu.Unlock()
		c, e := s.Selected(bearer(r))
		if e != nil {
			authError(w, e)
			return
		}
		recipe, ok := auth.RecipeByID(input.Recipe)
		if !ok {
			authError(w, auth.ErrRecipe)
			return
		}
		if !movement.NearRecipeNPC(c.ID, recipe.NPC) || combat.State(c).Combat.Dead {
			authError(w, auth.ErrRecipe)
			return
		}
		gather.Stop(c.ID, "Coleta interrompida.")
		if recipe.Profession == auth.Collector {
			st := combat.State(c)
			if e = refiner.Start(c, st.Combat, bearer(r), recipe); e != nil {
				authError(w, e)
				return
			}
			writeState(w, r, st)
			return
		}
		refiner.Stop(c.ID, "Refino cancelado; materiais preservados.")
		c, e = s.Craft(bearer(r), c.ID, input.Recipe)
		if e != nil {
			authError(w, e)
			return
		}
		writeState(w, r, combat.State(c))
	})
	mux.HandleFunc("POST /v1/world/refine_stop", func(w http.ResponseWriter, r *http.Request) {
		var input struct{}
		if !decode(w, r, &input) {
			return
		}
		worldMu.Lock()
		defer worldMu.Unlock()
		c, e := s.Selected(bearer(r))
		if e != nil {
			authError(w, e)
			return
		}
		refiner.Stop(c.ID, "Refino cancelado; materiais preservados.")
		writeState(w, r, combat.State(c))
	})
	mux.HandleFunc("POST /v1/world/gather", func(w http.ResponseWriter, r *http.Request) {
		var input struct {
			Node       string `json:"node"`
			Continuous bool   `json:"continuous"`
		}
		if !decode(w, r, &input) {
			return
		}
		worldMu.Lock()
		defer worldMu.Unlock()
		c, e := s.Selected(bearer(r))
		if e != nil {
			authError(w, e)
			return
		}
		refiner.Stop(c.ID, "Refino cancelado; materiais preservados.")
		st := combat.State(c)
		if e = gather.Start(c, st.Position, st.Combat, bearer(r), input.Node, input.Continuous); e != nil {
			v := gather.View(c, bearer(r))
			st.Gather = &v
			write(w, 409, map[string]any{"error": "gather_unavailable", "state": st})
			return
		}
		writeState(w, r, st)
	})
	mux.HandleFunc("POST /v1/world/gather_stop", func(w http.ResponseWriter, r *http.Request) {
		var input struct{}
		if !decode(w, r, &input) {
			return
		}
		worldMu.Lock()
		defer worldMu.Unlock()
		c, e := s.Selected(bearer(r))
		if e != nil {
			authError(w, e)
			return
		}
		gather.Stop(c.ID, "Coleta interrompida.")
		refiner.Stop(c.ID, "Refino cancelado; materiais preservados.")
		writeState(w, r, combat.State(c))
	})
	mux.HandleFunc("POST /v1/world/travel", func(w http.ResponseWriter, r *http.Request) {
		write(w, 410, map[string]string{"error": "walk_between_regions"})
	})
	mux.HandleFunc("GET /v1/world/quests", func(w http.ResponseWriter, r *http.Request) {
		q, e := s.Tutorial(bearer(r))
		if e != nil {
			authError(w, e)
			return
		}
		write(w, 200, q)
	})
	mux.HandleFunc("POST /v1/world/interact", func(w http.ResponseWriter, r *http.Request) {
		worldMu.Lock()
		defer worldMu.Unlock()
		c, e := s.Selected(bearer(r))
		if e != nil {
			authError(w, e)
			return
		}
		var input struct {
			NPCID  string `json:"npc_id"`
			Action string `json:"action"`
		}
		if !decode(w, r, &input) {
			return
		}
		n, ok := world.NPCByID(input.NPCID)
		if !ok {
			write(w, 404, map[string]string{"error": "npc_missing"})
			return
		}
		if !movement.NearNPC(c.ID, n) || (n.Region != "" && combat.State(c).Combat.Dead) {
			write(w, 409, map[string]string{"error": "npc_too_far"})
			return
		}
		d, e := s.InteractTutorial(bearer(r), c.ID, n.ID, input.Action)
		if e != nil {
			authError(w, e)
			return
		}
		write(w, 200, map[string]any{"npc": n, "quest": d.Quest, "text": d.Text, "choices": d.Choices})
	})
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("X-Content-Type-Options", "nosniff")
		w.Header().Set("Cache-Control", "no-store")
		// Native local client only; reject browser-originated requests.
		if r.Header.Get("Origin") != "" {
			write(w, 403, map[string]string{"error": "forbidden_origin"})
			return
		}
		mux.ServeHTTP(w, r)
	}), nil
}
func decode(w http.ResponseWriter, r *http.Request, out any) bool {
	if !strings.HasPrefix(strings.ToLower(r.Header.Get("Content-Type")), "application/json") {
		write(w, 415, map[string]string{"error": "invalid_content_type"})
		return false
	}
	r.Body = http.MaxBytesReader(w, r.Body, 4096)
	d := json.NewDecoder(r.Body)
	d.DisallowUnknownFields()
	if d.Decode(out) != nil || d.Decode(new(any)) != io.EOF {
		write(w, 400, map[string]string{"error": "invalid_request"})
		return false
	}
	return true
}
func bearer(r *http.Request) string {
	t, ok := strings.CutPrefix(r.Header.Get("Authorization"), "Bearer ")
	if !ok || len(t) != 43 {
		return ""
	}
	return t
}
func authError(w http.ResponseWriter, err error) {
	status, code := 500, "internal_error"
	switch {
	case errors.Is(err, auth.ErrInvalid):
		status, code = 400, "invalid_credentials"
	case errors.Is(err, auth.ErrDuplicate):
		status, code = 409, "account_unavailable"
	case errors.Is(err, auth.ErrUnauthorized):
		status, code = 401, "session_expired"
	case errors.Is(err, auth.ErrCharacterInvalid):
		status, code = 400, "invalid_character"
	case errors.Is(err, auth.ErrSlotOccupied):
		status, code = 409, "slot_occupied"
	case errors.Is(err, auth.ErrNameTaken):
		status, code = 409, "name_taken"
	case errors.Is(err, auth.ErrCharacterMissing):
		status, code = 404, "character_missing"
	case errors.Is(err, auth.ErrDeletionPending):
		status, code = 409, "deletion_pending"
	case errors.Is(err, auth.ErrMarket):
		status, code = 409, "market_unavailable"
	case errors.Is(err, auth.ErrRecipe):
		status, code = 409, "recipe_unavailable"
	case errors.Is(err, auth.ErrInventory):
		status, code = 409, "inventory_unavailable"
	case errors.Is(err, auth.ErrAttribute):
		status, code = 409, "attribute_unavailable"
	case errors.Is(err, auth.ErrTutorialAction):
		status, code = 409, "invalid_tutorial_action"
	case errors.Is(err, auth.ErrLimited):
		status, code = 429, "rate_limited"
	}
	write(w, status, map[string]string{"error": code})
}
func write(w http.ResponseWriter, status int, body any) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(body)
}

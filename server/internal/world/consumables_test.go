package world

import (
	"colony.world/server/internal/auth"
	"math"
	"testing"
	"time"
)

func TestFoodEffectsAndPotionT2(t *testing.T) {
	m := New()
	c := NewCombat(m)
	now := time.Now()
	c.now = func() time.Time { return now }
	ch := auth.Character{ID: "cook", Level: 1, Inventory: []auth.ItemStack{{ItemID: "weapon_wood_sword", Quantity: 1}}, Buffs: map[string]auth.Buff{"meal": {Item: "pumpkin_stew", ExpiresAt: now.Add(time.Minute)}, "drink": {Item: "honey_tonic", ExpiresAt: now.Add(time.Minute)}}}
	st := c.State(ch)
	if st.Combat.Attack != int(math.Round(ch.SwordPower()*1.18)) || len(st.Combat.Buffs) != 2 {
		t.Fatal(st.Combat)
	}
	e := c.players[ch.ID]
	e.energy = 20
	e.hp = 50
	e.lastFight = now
	now = now.Add(100 * time.Millisecond)
	c.State(ch)
	if math.Abs(e.energy-21.8) > .001 {
		t.Fatal(e.energy)
	}
	st, err := c.PotionItem(ch, "potion_health_t2", func() (auth.Character, error) { return ch, nil })
	if err != nil || st.Combat.HP != 155 {
		t.Fatal(st.Combat, err)
	}
	now = now.Add(time.Minute)
	st = c.State(ch)
	if st.Combat.Attack != int(math.Round(ch.SwordPower())) || len(st.Combat.Buffs) != 0 {
		t.Fatal("buff expiry", st.Combat)
	}
}

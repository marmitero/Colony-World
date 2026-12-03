package auth

const BoatCargoLimit = 30

// The owner's cargo and inventory are committed as a single roster update.
func (s *Service) TransferBoatCargo(token, id, itemID string, quantity int, load bool) (Character, error) {
	return s.mutateProgress(token, id, func(c *Character, _ *Progression) error {
		item, ok := ItemByID(itemID)
		if !ok || item.Bound || item.Kind != "material" || quantity < 1 || quantity > BoatCargoLimit {
			return ErrInventory
		}
		storage := Character{Inventory: append([]ItemStack(nil), c.BoatCargo...)}
		if load {
			total := 0
			for _, stack := range storage.Inventory {
				total += stack.Quantity
			}
			if total+quantity > BoatCargoLimit || !c.remove(itemID, quantity) || storage.add(itemID, quantity) != quantity {
				return ErrInventory
			}
		} else if !storage.remove(itemID, quantity) || c.add(itemID, quantity) != quantity {
			return ErrInventory
		}
		c.BoatCargo = storage.Inventory
		return nil
	})
}

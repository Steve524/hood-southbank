extends NpcStationaryGroup

# Cinders standing on a corner. HOOD's own groups only know its two families.
func crowd_kind() -> StringName:
	return &"mafia"

func crowd_faction() -> StringName:
	return &"southbank_cinders"

func shares_alert() -> bool:
	return true

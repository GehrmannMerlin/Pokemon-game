extends RefCounted
## Only a completed first cast commits sunlight. The cooldown lives in Fighter.cooldowns:
## neither time nor a weather change can fire or discard a stored shot.
const MOVE_ID := 76
const BLADE_ID := 669
var slot := -1


func active() -> bool:
	return slot >= 0


func allows(candidate: int) -> bool:
	return not active() or candidate == slot


func needs_charge(move: Dictionary, weather: String) -> bool:
	return move.get("official_move_id") in [MOVE_ID, BLADE_ID] and not active() and weather != "sun"


func store(used_slot: int) -> void:
	slot = used_slot


func clear() -> void:
	slot = -1

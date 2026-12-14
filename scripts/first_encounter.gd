extends RefCounted

const FIELD := "first_encounter"


static func get_record(individual: Dictionary) -> Dictionary:
	var entry: Variant = individual.get(FIELD)
	if entry is Dictionary:
		return entry
	return {}


## Write once on the individual so the story save can serialize it with the other fields.
static func record(individual: Dictionary, level: int, map_id: String, place: String,
		local_position: Variant = null) -> bool:
	var clean_map := map_id.strip_edges()
	var clean_place := place.strip_edges()
	if not get_record(individual).is_empty() or level < 1 or level > 100:
		return false
	if clean_map.is_empty() or clean_place.is_empty():
		return false

	var entry := {"level": level, "map_id": clean_map, "place": clean_place}
	# Store map-local coordinates as JSON-compatible numbers.
	if local_position is Vector2 and local_position.is_finite():
		entry["position"] = [local_position.x, local_position.y]
	elif local_position is Vector3 and local_position.is_finite():
		entry["position"] = [local_position.x, local_position.y, local_position.z]
	elif local_position != null:
		return false

	individual[FIELD] = entry
	return true

extends RefCounted
## Loads and validates normalized Emerald map resources by stable map ID.

const MAP_ROOT := "res://assets/maps/emerald/maps"
const RESOURCE_ROOT := "res://assets/maps/emerald"
const ATLAS_COLUMNS := 16

static var _cache: Dictionary = {}
static var _tile_indexes: Dictionary = {}


# Shared read-only lookup for map animation and the F3 inspector.
static func metatile_index(tilesets: Dictionary) -> Dictionary:
	var path := resolve_resource_path(String(tilesets.get("tile_id_map", "")))
	if _tile_indexes.has(path):
		return _tile_indexes[path]
	if path.is_empty() or not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		return {}
	var index := {}
	for record: Variant in parsed.get("metatiles", []):
		if record is Dictionary:
			index[int(record.get("global_metatile_id", -1))] = record
	_tile_indexes[path] = index
	return index


static func load_map(map_id: StringName) -> Dictionary:
	var id := String(map_id)
	if not _is_safe_id(id):
		push_error("Invalid map ID: %s" % id)
		return {}
	if _cache.has(id):
		return (_cache[id] as Dictionary).duplicate(true)
	var path := MAP_ROOT.path_join(id + ".json")
	if not FileAccess.file_exists(path):
		push_error("Map resource does not exist: %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		push_error("Map resource is not a JSON object: %s" % path)
		return {}
	var map_data: Dictionary = parsed
	var validation_error := validate_map_data(map_data, id)
	if not validation_error.is_empty():
		push_error("Invalid map %s: %s" % [id, validation_error])
		return {}
	map_data["runtime_resource_path"] = path
	_cache[id] = map_data.duplicate(true)
	return map_data.duplicate(true)


static func list_map_ids() -> PackedStringArray:
	var result := PackedStringArray()
	var directory := DirAccess.open(MAP_ROOT)
	if directory == null:
		return result
	directory.list_dir_begin()
	var entry := directory.get_next()
	while not entry.is_empty():
		if not directory.current_is_dir() and entry.get_extension().to_lower() == "json" and not entry.begins_with("_"):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MAP_ROOT.path_join(entry)))
			if parsed is Dictionary and bool(parsed.get("playable", false)):
				result.append(entry.get_basename())
		entry = directory.get_next()
	directory.list_dir_end()
	result.sort()
	return result


static func resolve_resource_path(relative_path: String) -> String:
	if relative_path.is_empty() or relative_path.begins_with("/") or relative_path.contains(".."):
		return ""
	return RESOURCE_ROOT.path_join(relative_path)


static func validate_map_data(map_data: Dictionary, expected_id: String = "") -> String:
	var map_id := expected_id if not expected_id.is_empty() else String(map_data.get("id", ""))
	if not _is_safe_id(map_id):
		return "map ID is empty or unsafe"
	return _validate_map(map_data, map_id)


static func cached_map_count() -> int:
	return _cache.size()


static func clear_cache() -> void:
	_cache.clear()
	_tile_indexes.clear()


static func _is_safe_id(id: String) -> bool:
	if id.is_empty() or id.begins_with("_") or id.contains("..") or id.contains("/") or id.contains("\\"):
		return false
	for index in id.length():
		var codepoint := id.unicode_at(index)
		var is_letter := (codepoint >= 65 and codepoint <= 90) or (codepoint >= 97 and codepoint <= 122)
		var is_digit := codepoint >= 48 and codepoint <= 57
		if not (is_letter or is_digit or codepoint == 95 or codepoint == 45):
			return false
	return true


static func _validate_map(map_data: Dictionary, expected_id: String) -> String:
	if int(map_data.get("schema_version", 0)) != 1:
		return "unsupported schema_version"
	if String(map_data.get("id", "")) != expected_id:
		return "embedded ID does not match requested ID"
	var width := int(map_data.get("width", 0))
	var height := int(map_data.get("height", 0))
	if width <= 0 or height <= 0 or int(map_data.get("metatile_size", 0)) != 16:
		return "invalid dimensions or metatile_size"
	var grid: Variant = map_data.get("grid", null)
	if not grid is Array or grid.size() != height:
		return "grid height does not match map height"
	for row_index in height:
		if not grid[row_index] is Array or grid[row_index].size() != width:
			return "grid row %d width does not match map width" % row_index
		for cell: Variant in grid[row_index]:
			if not cell is Dictionary or int(cell.get("metatile_id", -1)) < 0 or int(cell.get("metatile_id", -1)) >= 1024:
				return "grid row %d contains an invalid metatile" % row_index
	var tilesets: Variant = map_data.get("tilesets", null)
	if not tilesets is Dictionary or String(tilesets.get("bundle_id", "")).is_empty():
		return "tileset bundle reference is missing"
	var tile_set_path := resolve_resource_path(String(tilesets.get("tile_set", "")))
	if tile_set_path.is_empty() or not ResourceLoader.exists(tile_set_path):
		return "tileset resource is missing"
	return ""

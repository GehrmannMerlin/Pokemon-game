extends SceneTree
## Converts selected pokeemerald map tileset pairs into indexed, palette-correct Godot atlases.

const TILE_SIZE := 8
const METATILE_SIZE := 16
const PRIMARY_TILE_BASE := 512
const ATLAS_COLUMNS := 16

var _source_root := ""
var _output_root := ""
var _map_output_relative_root := "maps"
var _requested_maps: PackedStringArray = []
var _audit_only := false
var _issues: Array[String] = []


func _initialize() -> void:
	if not _parse_arguments(OS.get_cmdline_user_args()):
		push_error("Usage: --source <directory> --output <directory> [--map-output <relative-directory>] --maps <map-folder,...> [--audit-only]")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_output_root)
	var revision: Dictionary = _read_source_revision()
	var layouts: Dictionary = _read_json("data/layouts/layouts.json")
	var graphics_text := _read_text("src/graphics.c") + "\n" + _read_text("src/data/tilesets/graphics.h")
	var metatiles_text := _read_text("src/data/tilesets/metatiles.h")
	var headers_text := _read_text("src/data/tilesets/headers.h")
	var animation_source_text := _read_text("src/tileset_anims.c")
	var fieldmap_text := _read_text("include/fieldmap.h")
	var map_format_text := _read_text("include/global.fieldmap.h")
	var constants := _read_source_constants(fieldmap_text, map_format_text)
	constants["behavior_names"] = _parse_behavior_names(_read_text("include/constants/metatile_behaviors.h"))
	if constants["behavior_names"].is_empty():
		_issues.append("include/constants/metatile_behaviors.h has no parseable MB_* enum")
	var layout_by_id := _layouts_by_id(layouts)
	var pair_requests := _resolve_map_requests(layout_by_id, graphics_text, metatiles_text, headers_text)
	var bundles: Array[Dictionary] = []
	for pair_request: Dictionary in pair_requests:
		var bundle := _decode_bundle(pair_request, graphics_text, constants, animation_source_text)
		bundles.append(bundle)
	var source_maps: Array[Dictionary] = []
	for map_folder: String in _requested_maps:
		source_maps.append(_decode_source_map(map_folder, layout_by_id, bundles, constants))
	if _issues.is_empty() and not _audit_only:
		for bundle: Dictionary in bundles:
			_export_bundle(bundle, constants)
		for source_map: Dictionary in source_maps:
			if _issues.is_empty():
				_export_source_map(source_map, bundles)
	var report := {
		"schema_version": 1,
		"source_revision": revision,
		"source_root": _source_root,
		"requested_maps": _requested_maps,
		"tile_size": TILE_SIZE,
		"metatile_size": METATILE_SIZE,
		"tilesets": _public_bundles(bundles),
		"maps": _public_map_summaries(source_maps),
		"issues": _issues,
	}
	if not _write_json(_output_root.path_join("import_report.json"), report):
		quit(1)
		return
	if _issues.is_empty():
		print("Imported %d tileset bundle(s) for %d map(s) into %s" % [bundles.size(), _requested_maps.size(), _output_root])
		quit(0)
	else:
		for issue: String in _issues:
			push_error(issue)
		push_error("Emerald map import found %d issue(s). See import_report.json." % _issues.size())
		quit(1)


func _parse_arguments(args: PackedStringArray) -> bool:
	var index := 0
	while index < args.size():
		match args[index]:
			"--source":
				index += 1
				if index >= args.size():
					return false
				_source_root = args[index].simplify_path()
			"--output":
				index += 1
				if index >= args.size():
					return false
				_output_root = args[index].simplify_path()
			"--map-output":
				index += 1
				if index >= args.size():
					return false
				_map_output_relative_root = args[index].simplify_path().trim_prefix("/").trim_prefix("\\")
				if _map_output_relative_root.is_empty() or _map_output_relative_root == "." or _map_output_relative_root.contains("..") or _map_output_relative_root.is_absolute_path():
					return false
			"--maps":
				index += 1
				if index >= args.size():
					return false
				_requested_maps = PackedStringArray(args[index].split(",", false))
			"--audit-only":
				_audit_only = true
			_:
				return false
		index += 1
	return not _source_root.is_empty() and not _output_root.is_empty() and not _requested_maps.is_empty() and DirAccess.dir_exists_absolute(_source_root)


func _read_source_revision() -> Dictionary:
	var revision := _read_json("source_revision.json")
	if revision.is_empty():
		_issues.append("missing source revision file: source_revision.json")
	return revision


func _read_source_constants(fieldmap_text: String, map_format_text: String) -> Dictionary:
	var names := [
		"NUM_TILES_IN_PRIMARY", "NUM_TILES_TOTAL", "NUM_METATILES_IN_PRIMARY",
		"NUM_METATILES_TOTAL", "NUM_PALS_IN_PRIMARY", "NUM_PALS_TOTAL", "NUM_TILES_PER_METATILE",
	]
	var constants: Dictionary = {}
	for constant_name: String in names:
		var value := _define_value(fieldmap_text, constant_name)
		if value < 0:
			_issues.append("include/fieldmap.h is missing required constant %s" % constant_name)
		else:
			constants[constant_name] = value
	if not constants.has("NUM_TILES_PER_METATILE") or constants.get("NUM_TILES_PER_METATILE", 0) != 8:
		_issues.append("source NUM_TILES_PER_METATILE must be 8 for the Emerald 16px metatile format")
	var map_names := [
		"MAPGRID_METATILE_ID_MASK", "MAPGRID_COLLISION_MASK", "MAPGRID_ELEVATION_MASK",
		"MAPGRID_METATILE_ID_SHIFT", "MAPGRID_COLLISION_SHIFT", "MAPGRID_ELEVATION_SHIFT",
	]
	for constant_name: String in map_names:
		var value := _define_value(map_format_text, constant_name)
		if value < 0:
			_issues.append("include/global.fieldmap.h is missing map-grid constant %s" % constant_name)
		else:
			constants[constant_name] = value
	return constants


func _define_value(source_text: String, name: String) -> int:
	var regex := RegEx.new()
	regex.compile("(?m)^\\s*#define\\s+%s\\s+(0x[0-9A-Fa-f]+|[0-9]+)" % name)
	var result := regex.search(source_text)
	if result == null:
		return -1
	var value := result.get_string(1)
	return value.hex_to_int() if value.begins_with("0x") else value.to_int()


func _parse_behavior_names(source_text: String) -> Dictionary:
	var result: Dictionary = {}
	var enum_started := false
	var next_value := 0
	var regex := RegEx.new()
	regex.compile("^\\s*(MB_[A-Z0-9_]+)(?:\\s*=\\s*(0x[0-9A-Fa-f]+|[0-9]+))?\\s*,?")
	for line: String in source_text.split("\n"):
		if not enum_started:
			if line.contains("enum") and line.contains("{"):
				enum_started = true
			continue
		var clean_line := line.split("//", false)[0]
		if clean_line.contains("}"):
			break
		var match_result := regex.search(clean_line)
		if match_result == null:
			continue
		var behavior_name := match_result.get_string(1)
		var explicit_value := match_result.get_string(2)
		if not explicit_value.is_empty():
			next_value = explicit_value.hex_to_int() if explicit_value.begins_with("0x") else explicit_value.to_int()
		result[next_value] = behavior_name
		next_value += 1
	return result


func _layouts_by_id(layouts_data: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	var layouts: Variant = layouts_data.get("layouts", [])
	if not layouts is Array:
		_issues.append("data/layouts/layouts.json must contain a layouts array")
		return result
	for layout: Variant in layouts:
		if layout is Dictionary:
			result[String(layout.get("id", ""))] = layout
	return result


func _resolve_map_requests(layout_by_id: Dictionary, graphics_text: String, metatiles_text: String, headers_text: String) -> Array[Dictionary]:
	var requests: Array[Dictionary] = []
	var seen_pairs: Dictionary = {}
	for map_folder: String in _requested_maps:
		var map_path := "data/maps".path_join(map_folder).path_join("map.json")
		var map_data := _read_json(map_path)
		if map_data.is_empty():
			_issues.append("map %s is missing or invalid at %s" % [map_folder, map_path])
			continue
		var layout_id := String(map_data.get("layout", ""))
		var layout: Dictionary = layout_by_id.get(layout_id, {})
		if layout.is_empty():
			_issues.append("map %s references missing layout %s" % [map_folder, layout_id])
			continue
		var primary_symbol := String(layout.get("primary_tileset", ""))
		var secondary_symbol := String(layout.get("secondary_tileset", ""))
		if primary_symbol.is_empty() or secondary_symbol.is_empty():
			_issues.append("layout %s is missing a primary or secondary tileset symbol" % layout_id)
			continue
		var pair_id := _bundle_id(primary_symbol, secondary_symbol)
		if seen_pairs.has(pair_id):
			requests[int(seen_pairs[pair_id])]["maps"].append(map_folder)
			continue
		var primary_info := _resolve_tileset(primary_symbol, false, graphics_text, metatiles_text, headers_text)
		var secondary_info := _resolve_tileset(secondary_symbol, true, graphics_text, metatiles_text, headers_text)
		if primary_info.is_empty() or secondary_info.is_empty():
			continue
		var request := {
			"id": pair_id,
			"primary_symbol": primary_symbol,
			"secondary_symbol": secondary_symbol,
			"primary": primary_info,
			"secondary": secondary_info,
			"maps": [map_folder],
			"layouts": [layout_id],
		}
		seen_pairs[pair_id] = requests.size()
		requests.append(request)
	return requests


func _bundle_id(primary_symbol: String, secondary_symbol: String) -> String:
	return primary_symbol.trim_prefix("gTileset_") + "__" + secondary_symbol.trim_prefix("gTileset_")


func _resolve_tileset(symbol: String, expect_secondary: bool, graphics_text: String, metatiles_text: String, headers_text: String) -> Dictionary:
	if not symbol.begins_with("gTileset_"):
		_issues.append("tileset reference is not a known gTileset symbol: %s" % symbol)
		return {}
	var suffix := symbol.trim_prefix("gTileset_")
	var resource_symbols := _tileset_resource_symbols(headers_text, symbol, suffix)
	var tile_definition := _find_tile_definition(graphics_text, String(resource_symbols["tiles"]))
	var metatile_path := _find_single_definition_path(metatiles_text, String(resource_symbols["metatiles"]))
	var attributes_path := _find_single_definition_path(metatiles_text, String(resource_symbols["attributes"]))
	var palette_paths := _find_palette_paths(graphics_text, String(resource_symbols["palettes"]))
	var secondary_state := _tileset_secondary_flag(headers_text, symbol)
	if tile_definition.is_empty() or metatile_path.is_empty() or attributes_path.is_empty() or palette_paths.is_empty() or secondary_state < 0:
		_issues.append("could not resolve tileset %s resources from headers.h symbols %s" % [symbol, JSON.stringify(resource_symbols)])
		return {}
	if (secondary_state == 1) != expect_secondary:
		_issues.append("tileset role mismatch for %s: layout expects %s but headers.h marks %s" % [symbol, "secondary" if expect_secondary else "primary", "secondary" if secondary_state == 1 else "primary"])
		return {}
	var result := {
		"symbol": symbol,
		"suffix": suffix,
		"is_secondary": expect_secondary,
		"tiles_png": tile_definition.get("path", ""),
		"declared_tile_count": int(tile_definition.get("tile_count", -1)),
		"metatiles_bin": metatile_path,
		"attributes_bin": attributes_path,
		"palette_paths": palette_paths,
	}
	for key: String in ["tiles_png", "metatiles_bin", "attributes_bin"]:
		if not _source_file_exists(String(result[key])):
			_issues.append("tileset %s references missing source file %s" % [symbol, result[key]])
	for palette_id in [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]:
		if palette_id < palette_paths.size() and not _source_file_exists(String(palette_paths[palette_id])):
			_issues.append("tileset %s palette file is missing: %s" % [symbol, palette_paths[palette_id]])
	return result


func _tileset_resource_symbols(headers_text: String, symbol: String, suffix: String) -> Dictionary:
	var resources := {
		"tiles": "gTilesetTiles_" + suffix,
		"palettes": "gTilesetPalettes_" + suffix,
		"metatiles": "gMetatiles_" + suffix,
		"attributes": "gMetatileAttributes_" + suffix,
	}
	var start := headers_text.find("const struct Tileset " + symbol)
	if start < 0:
		return resources
	var end := headers_text.find("};", start)
	if end < 0:
		return resources
	var declaration := headers_text.substr(start, end - start)
	var fields := {
		"tiles": "tiles",
		"palettes": "palettes",
		"metatiles": "metatiles",
		"attributes": "metatileAttributes",
	}
	for resource_key: String in fields:
		var regex := RegEx.new()
		regex.compile("\\.%s\\s*=\\s*([A-Za-z_][A-Za-z0-9_]*)" % fields[resource_key])
		var match_result := regex.search(declaration)
		if match_result != null:
			resources[resource_key] = match_result.get_string(1)
	return resources


func _find_tile_definition(graphics_text: String, symbol: String) -> Dictionary:
	var regex := RegEx.new()
	regex.compile("(?m)%s\\s*\\[\\]\\s*=\\s*INCGFX_U32\\(\\s*\\\"([^\\\"]+)\\\"[^\\n]*" % symbol)
	var result := regex.search(graphics_text)
	if result == null:
		return {}
	var declaration_start := result.get_start()
	var line_end := graphics_text.find("\n", declaration_start)
	var declaration_line := graphics_text.substr(declaration_start, line_end - declaration_start if line_end >= 0 else -1)
	var count_regex := RegEx.new()
	count_regex.compile("-num_tiles\\s+(\\d+)")
	var count_result := count_regex.search(declaration_line)
	return {"path": result.get_string(1), "tile_count": count_result.get_string(1).to_int() if count_result != null else -1}


func _find_single_definition_path(graphics_text: String, symbol: String) -> String:
	var regex := RegEx.new()
	regex.compile("(?m)%s\\s*\\[\\]\\s*=\\s*INCBIN_U16\\(\\s*\\\"([^\\\"]+)\\\"" % symbol)
	var result := regex.search(graphics_text)
	return result.get_string(1) if result != null else ""


func _find_palette_paths(graphics_text: String, symbol: String) -> Array[String]:
	var start := graphics_text.find(symbol)
	if start < 0:
		return []
	var open_brace := graphics_text.find("{", start)
	var close_brace := graphics_text.find("};", open_brace)
	if open_brace < 0 or close_brace < 0:
		return []
	var block := graphics_text.substr(open_brace, close_brace - open_brace)
	var regex := RegEx.new()
	regex.compile("\\\"([^\\\"]+\\.pal)\\\"")
	var paths: Array[String] = []
	for result: RegExMatch in regex.search_all(block):
		paths.append(result.get_string(1))
	return paths


func _tileset_secondary_flag(headers_text: String, symbol: String) -> int:
	var start := headers_text.find("const struct Tileset " + symbol)
	if start < 0:
		return -1
	var end := headers_text.find("};", start)
	if end < 0:
		return -1
	var declaration := headers_text.substr(start, end - start)
	var regex := RegEx.new()
	regex.compile("\\.isSecondary\\s*=\\s*(TRUE|FALSE)")
	var result := regex.search(declaration)
	if result == null:
		return -1
	return 1 if result.get_string(1) == "TRUE" else 0


func _decode_bundle(request: Dictionary, graphics_text: String, constants: Dictionary, animation_source_text: String) -> Dictionary:
	var primary := _load_tileset_data(request.get("primary", {}), constants)
	var secondary := _load_tileset_data(request.get("secondary", {}), constants)
	var palettes := _load_palette_set(primary, secondary, constants)
	var records: Array[Dictionary] = []
	if not primary.is_empty():
		records.append_array(_decode_metatiles(primary, false, primary, secondary, palettes, constants))
	if not secondary.is_empty():
		records.append_array(_decode_metatiles(secondary, true, primary, secondary, palettes, constants))
	var animations := _collect_animations(primary, animation_source_text, constants)
	animations.append_array(_collect_animations(secondary, animation_source_text, constants))
	_annotate_animation_palettes(animations, records)
	var reserved_tile_references: Array[Dictionary] = []
	for meta: Dictionary in records:
		for entry_index in meta["tile_entries"].size():
			var entry: Dictionary = meta["tile_entries"][entry_index]
			if String(entry.get("source_tile_state", "")) == "reserved_secondary_slot":
				reserved_tile_references.append({"metatile_id": meta["id"], "sub_tile": entry_index, "tile_id": entry["tile_id"], "palette_id": entry["palette"]})
	return {
		"id": request.get("id", ""),
		"primary_symbol": request.get("primary_symbol", ""),
		"secondary_symbol": request.get("secondary_symbol", ""),
		"maps": request.get("maps", []),
		"layouts": request.get("layouts", []),
		"primary_data": primary,
		"secondary_data": secondary,
		"palettes": palettes,
		"metatiles": records,
		"reserved_tile_references": reserved_tile_references,
		"animations": animations,
		"atlas_files": {},
		"tile_set": "",
		"id_map": "",
	}


func _decode_source_map(map_folder: String, layout_by_id: Dictionary, bundles: Array[Dictionary], constants: Dictionary) -> Dictionary:
	var map_relative := "data/maps".path_join(map_folder).path_join("map.json")
	var source_map := _read_json(map_relative)
	if source_map.is_empty():
		_issues.append("selected map is missing or invalid: %s" % map_relative)
		return {}
	var layout_id := String(source_map.get("layout", ""))
	var layout: Dictionary = layout_by_id.get(layout_id, {})
	if layout.is_empty():
		_issues.append("map %s references missing layout %s" % [map_folder, layout_id])
		return {}
	var width := int(layout.get("width", 0))
	var height := int(layout.get("height", 0))
	if width <= 0 or height <= 0:
		_issues.append("layout %s has invalid dimensions %dx%d" % [layout_id, width, height])
		return {}
	var primary_symbol := String(layout.get("primary_tileset", ""))
	var secondary_symbol := String(layout.get("secondary_tileset", ""))
	var bundle_id := _bundle_id(primary_symbol, secondary_symbol)
	var bundle: Dictionary = {}
	for candidate: Dictionary in bundles:
		if String(candidate.get("id", "")) == bundle_id:
			bundle = candidate
			break
	if bundle.is_empty():
		_issues.append("no imported tileset bundle for source map %s (%s)" % [map_folder, bundle_id])
		return {}
	var map_binary_path := String(layout.get("blockdata_filepath", ""))
	var border_binary_path := String(layout.get("border_filepath", ""))
	if map_binary_path.is_empty() or border_binary_path.is_empty():
		_issues.append("layout %s is missing its map.bin or border.bin path" % layout_id)
		return {}
	var map_bytes := _read_source_bytes(map_binary_path)
	var border_bytes := _read_source_bytes(border_binary_path)
	if map_bytes.size() != width * height * 2:
		_issues.append("layout %s map.bin has %d bytes; expected %d for %dx%d" % [layout_id, map_bytes.size(), width * height * 2, width, height])
		return {}
	if border_bytes.is_empty() or border_bytes.size() % 2 != 0:
		_issues.append("layout %s border.bin is empty or has an incomplete u16" % layout_id)
		return {}
	var border_cell_count := int(border_bytes.size() / 2)
	var border_side := roundi(sqrt(float(border_cell_count)))
	if border_side * border_side != border_cell_count:
		_issues.append("layout %s border.bin does not form a square metatile grid" % layout_id)
		return {}
	var meta_by_id: Dictionary = {}
	for meta: Dictionary in bundle.get("metatiles", []):
		meta_by_id[int(meta.get("id", -1))] = meta
	var grid: Array[Array] = []
	var metatile_mask := int(constants.get("MAPGRID_METATILE_ID_MASK", 0x03FF))
	var collision_mask := int(constants.get("MAPGRID_COLLISION_MASK", 0x0C00))
	var elevation_mask := int(constants.get("MAPGRID_ELEVATION_MASK", 0xF000))
	var metatile_shift := int(constants.get("MAPGRID_METATILE_ID_SHIFT", 0))
	var collision_shift := int(constants.get("MAPGRID_COLLISION_SHIFT", 10))
	var elevation_shift := int(constants.get("MAPGRID_ELEVATION_SHIFT", 12))
	for y in height:
		var row: Array[Dictionary] = []
		for x in width:
			var byte_offset := (y * width + x) * 2
			var raw := _read_u16_le(map_bytes, byte_offset)
			var metatile_id := (raw & metatile_mask) >> metatile_shift
			var collision := (raw & collision_mask) >> collision_shift
			var elevation := (raw & elevation_mask) >> elevation_shift
			var meta: Dictionary = meta_by_id.get(metatile_id, {})
			if meta.is_empty():
				_issues.append("map %s cell %d,%d references unknown metatile %d" % [map_folder, x, y, metatile_id])
			row.append({
				"raw": raw,
				"metatile_id": metatile_id,
				"source_tileset": meta.get("source_tileset", ""),
				"local_metatile_id": meta.get("local_id", -1),
				"collision": collision,
				"collision_blocked": collision != 0,
				"elevation": elevation,
				"behavior": meta.get("behavior", -1),
				"behavior_name": meta.get("behavior_name", ""),
				"layer_type": meta.get("layer_type", -1),
				"upper_layer": "behind_entities" if int(meta.get("layer_type", -1)) == 1 else "foreground",
			})
		grid.append(row)
	var border_grid: Array[Array] = []
	for y in border_side:
		var row: Array[int] = []
		for x in border_side:
			var raw := _read_u16_le(border_bytes, (y * border_side + x) * 2)
			row.append((raw & metatile_mask) >> metatile_shift)
		border_grid.append(row)
	var npc_events := _normalize_event_array(_source_event_array(source_map, "object_events"), "npc")
	var warp_events := _normalize_event_array(_source_event_array(source_map, "warp_events"), "warp")
	var coord_events := _normalize_event_array(_source_event_array(source_map, "coord_events"), "coord")
	var bg_events := _normalize_event_array(_source_event_array(source_map, "bg_events"), "background")
	var events: Array[Dictionary] = []
	events.append_array(npc_events)
	events.append_array(warp_events)
	events.append_array(coord_events)
	events.append_array(bg_events)
	var connections: Array[Dictionary] = []
	var source_connections: Variant = source_map.get("connections", [])
	if source_connections is Array:
		for connection: Variant in source_connections:
			if connection is Dictionary:
				connections.append({"map": connection.get("map", ""), "direction": connection.get("direction", ""), "offset": connection.get("offset", 0)})
	var encounter_zones: Variant = source_map.get("encounter_zones", source_map.get("wild_encounters", []))
	var encounter_status := "source_map_data" if source_map.has("encounter_zones") or source_map.has("wild_encounters") else "not_present_in_source_map_data"
	if not encounter_zones is Array:
		encounter_zones = []
	var spawn := _find_validation_spawn(grid, npc_events, warp_events, width, height)
	if spawn.is_empty():
		_issues.append("map %s has no collision-free validation spawn" % map_folder)
	return {
		"schema_version": 1,
		"id": map_folder,
		"source_id": source_map.get("id", ""),
		"name": source_map.get("name", map_folder),
		"map_type": source_map.get("map_type", ""),
		"width": width,
		"height": height,
		"tile_size": TILE_SIZE,
		"metatile_size": METATILE_SIZE,
		"layout_id": layout_id,
		"tilesets": {
			"bundle_id": bundle_id,
			"primary": primary_symbol,
			"secondary": secondary_symbol,
			"tile_set": "tilesets".path_join(bundle_id).path_join("tileset.tres"),
			"tile_id_map": "tilesets".path_join(bundle_id).path_join("tile_id_map.json"),
			"atlas_files": {
				"ground": "tilesets".path_join(bundle_id).path_join("ground.png"),
				"behind_entities": "tilesets".path_join(bundle_id).path_join("behind_entities.png"),
				"foreground": "tilesets".path_join(bundle_id).path_join("foreground.png"),
			},
		},
		"layer_order": ["ground", "behind_entities", "entities", "foreground", "animated"],
		"grid": grid,
		"border_grid": border_grid,
		"spawn_points": [spawn] if not spawn.is_empty() else [],
		"connections": connections,
		"npc_events": npc_events,
		"warp_events": warp_events,
		"coord_events": coord_events,
		"bg_events": bg_events,
		"events": events,
		"encounter_zones": encounter_zones,
		"encounter_source_status": encounter_status,
		"animation_refs": bundle.get("animations", []),
		"music": source_map.get("music", ""),
		"weather": source_map.get("weather", ""),
		"source_files": {
			"map_json": map_relative,
			"layout_id": layout_id,
			"map_bin": map_binary_path,
			"border_bin": border_binary_path,
		},
	}


func _source_event_array(source_map: Dictionary, key: String) -> Array:
	var value: Variant = source_map.get(key, [])
	return value if value is Array else []


func _normalize_event_array(source_events: Array, event_type: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for source_index in source_events.size():
		var source_event: Variant = source_events[source_index]
		if not source_event is Dictionary:
			continue
		var event: Dictionary = {
			"id": "%s_%d" % [event_type, source_index],
			"event_index": str(source_index),
			"type": event_type,
			"cell": {"x": int(source_event.get("x", 0)), "y": int(source_event.get("y", 0))},
			"elevation": int(source_event.get("elevation", 0)),
			"source": source_event,
		}
		match event_type:
			"npc":
				event["graphics_id"] = source_event.get("graphics_id", "")
				event["movement_type"] = source_event.get("movement_type", "")
				event["movement_range"] = {"x": int(source_event.get("movement_range_x", 0)), "y": int(source_event.get("movement_range_y", 0))}
				event["script_ref"] = source_event.get("script", "")
				event["flag"] = source_event.get("flag", "")
			"warp":
				event["target_map"] = source_event.get("dest_map", "")
				event["target_warp_id"] = source_event.get("dest_warp_id", "")
				if source_event.has("dest_x"):
					event["target_cell"] = {"x": int(source_event.get("dest_x", 0)), "y": int(source_event.get("dest_y", 0))}
			"coord":
				event["script_ref"] = source_event.get("script", "")
				event["trigger_variable"] = source_event.get("trigger_var", "")
			"background":
				event["background_type"] = source_event.get("type", "")
				event["script_ref"] = source_event.get("script", "")
		result.append(event)
	return result


func _find_validation_spawn(grid: Array[Array], npc_events: Array[Dictionary], warp_events: Array[Dictionary], width: int, height: int) -> Dictionary:
	var occupied: Dictionary = {}
	for event: Dictionary in npc_events + warp_events:
		var cell: Dictionary = event.get("cell", {})
		occupied[Vector2i(int(cell.get("x", -1)), int(cell.get("y", -1)))] = true
	var center := Vector2i(width / 2, height / 2)
	var candidates: Array[Dictionary] = []
	for y in height:
		for x in width:
			candidates.append({"x": x, "y": y, "distance": absi(x - center.x) + absi(y - center.y)})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["distance"]) == int(b["distance"]):
			if int(a["y"]) == int(b["y"]):
				return int(a["x"]) < int(b["x"])
			return int(a["y"]) < int(b["y"])
		return int(a["distance"]) < int(b["distance"])
	)
	for candidate: Dictionary in candidates:
		var cell_position := Vector2i(int(candidate["x"]), int(candidate["y"]))
		var cell: Dictionary = grid[cell_position.y][cell_position.x]
		if int(cell.get("collision", 1)) == 0 and not occupied.has(cell_position):
			return {"id": "validation_spawn", "cell": {"x": cell_position.x, "y": cell_position.y}, "facing": "down", "source": "derived_collision_free_cell"}
	return {}


func _load_tileset_data(info: Dictionary, constants: Dictionary) -> Dictionary:
	if info.is_empty():
		return {}
	var tile_png := _load_indexed_png(String(info.get("tiles_png", "")), String(info.get("symbol", "")))
	var metatile_bytes := _read_source_bytes(String(info.get("metatiles_bin", "")))
	var attribute_bytes := _read_source_bytes(String(info.get("attributes_bin", "")))
	var tiles_per_meta := int(constants.get("NUM_TILES_PER_METATILE", 8))
	var metatile_count := int(metatile_bytes.size() / (tiles_per_meta * 2)) if tiles_per_meta > 0 else 0
	var attribute_count := int(attribute_bytes.size() / 2)
	if metatile_bytes.size() % (tiles_per_meta * 2) != 0:
		_issues.append("metatiles file length is not a whole %d-word metatile: %s" % [tiles_per_meta, info.get("metatiles_bin", "")])
	if attribute_bytes.size() % 2 != 0:
		_issues.append("metatile attribute file has an incomplete u16: %s" % info.get("attributes_bin", ""))
	if metatile_count != attribute_count:
		_issues.append("metatile and attribute counts differ for %s (%d vs %d)" % [info.get("symbol", ""), metatile_count, attribute_count])
	if tile_png.is_empty() or metatile_bytes.is_empty() or attribute_bytes.is_empty():
		return {}
	var declared_tile_count := int(info.get("declared_tile_count", -1))
	var grid_tile_count := int(tile_png.get("grid_tile_count", -2))
	if declared_tile_count > grid_tile_count:
		_issues.append("tileset %s declares more tiles than fit its source PNG" % info.get("symbol", ""))
	var tile_count := grid_tile_count if declared_tile_count < 0 else declared_tile_count
	if tile_count > int(constants.get("NUM_TILES_IN_PRIMARY", 512)):
		_issues.append("tileset %s declares more tiles than a single GBA tile region supports" % info.get("symbol", ""))
	return {
		"symbol": info.get("symbol", ""),
		"suffix": info.get("suffix", ""),
		"is_secondary": info.get("is_secondary", false),
		"tile_count": tile_count,
		"tile_png_path": info.get("tiles_png", ""),
		"tile_pixels": tile_png.get("pixels", PackedByteArray()),
		"image_width": tile_png.get("width", 0),
		"image_height": tile_png.get("height", 0),
		"metatile_bytes": metatile_bytes,
		"attribute_bytes": attribute_bytes,
		"metatile_count": metatile_count,
		"palette_paths": info.get("palette_paths", []),
	}


func _load_indexed_png(relative_path: String, owner_symbol: String) -> Dictionary:
	var full_path := _source_path(relative_path)
	if not FileAccess.file_exists(full_path):
		_issues.append("tileset %s references missing PNG %s" % [owner_symbol, relative_path])
		return {}
	var file := FileAccess.open(full_path, FileAccess.READ)
	if file == null:
		_issues.append("cannot read indexed PNG %s" % relative_path)
		return {}
	var bytes := file.get_buffer(file.get_length())
	file.close()
	if bytes.size() < 33 or bytes.slice(0, 8) != PackedByteArray([137, 80, 78, 71, 13, 10, 26, 10]):
		_issues.append("invalid PNG signature: %s" % relative_path)
		return {}
	var width := 0
	var height := 0
	var bit_depth := 0
	var color_type := -1
	var palette_entry_count := 0
	var compressed := PackedByteArray()
	var position := 8
	while position + 12 <= bytes.size():
		var chunk_length := _read_u32_be(bytes, position)
		var chunk_type := bytes.slice(position + 4, position + 8).get_string_from_ascii()
		var chunk_data_start := position + 8
		var chunk_data_end := chunk_data_start + chunk_length
		if chunk_data_end + 4 > bytes.size():
			_issues.append("truncated PNG chunk in %s" % relative_path)
			return {}
		match chunk_type:
			"IHDR":
				if chunk_length != 13:
					_issues.append("invalid PNG IHDR length in %s" % relative_path)
					return {}
				width = _read_u32_be(bytes, chunk_data_start)
				height = _read_u32_be(bytes, chunk_data_start + 4)
				bit_depth = int(bytes[chunk_data_start + 8])
				color_type = int(bytes[chunk_data_start + 9])
			"PLTE":
				palette_entry_count = chunk_length / 3
			"IDAT":
				compressed.append_array(bytes.slice(chunk_data_start, chunk_data_end))
			"IEND":
				break
		position = chunk_data_end + 4
	if bit_depth != 4 or color_type != 3 or palette_entry_count != 16:
		_issues.append("tileset source PNG must be indexed 4bpp with 16 PLTE entries: %s" % relative_path)
		return {}
	if width <= 0 or height <= 0 or width % TILE_SIZE != 0 or height % TILE_SIZE != 0 or width % 2 != 0:
		_issues.append("tileset source PNG dimensions must be positive multiples of 8: %s (%dx%d)" % [relative_path, width, height])
		return {}
	var row_bytes := width / 2
	var expected_size := (row_bytes + 1) * height
	var raw := compressed.decompress(expected_size, FileAccess.COMPRESSION_DEFLATE)
	if raw.size() != expected_size:
		_issues.append("could not inflate indexed PNG pixel data: %s" % relative_path)
		return {}
	var unfiltered := PackedByteArray()
	unfiltered.resize(row_bytes * height)
	var raw_position := 0
	for y in height:
		var filter_type := int(raw[raw_position])
		raw_position += 1
		for x in row_bytes:
			var filtered_value := int(raw[raw_position + x])
			var left := int(unfiltered[y * row_bytes + x - 1]) if x > 0 else 0
			var above := int(unfiltered[(y - 1) * row_bytes + x]) if y > 0 else 0
			var upper_left := int(unfiltered[(y - 1) * row_bytes + x - 1]) if x > 0 and y > 0 else 0
			var predictor := 0
			match filter_type:
				0:
					predictor = 0
				1:
					predictor = left
				2:
					predictor = above
				3:
					predictor = floori((left + above) / 2.0)
				4:
					predictor = _paeth_predictor(left, above, upper_left)
				_:
					_issues.append("unsupported PNG filter %d in %s" % [filter_type, relative_path])
					return {}
			unfiltered[y * row_bytes + x] = (filtered_value + predictor) & 0xFF
		raw_position += row_bytes
	var pixel_indices := PackedByteArray()
	pixel_indices.resize(width * height)
	for y in height:
		for byte_x in row_bytes:
			var value := int(unfiltered[y * row_bytes + byte_x])
			pixel_indices[y * width + byte_x * 2] = (value >> 4) & 0x0F
			pixel_indices[y * width + byte_x * 2 + 1] = value & 0x0F
	var decoded_image := Image.new()
	if decoded_image.load(full_path) != OK or decoded_image.get_width() != width or decoded_image.get_height() != height:
		_issues.append("Godot could not independently decode PNG %s" % relative_path)
		return {}
	return {
		"width": width,
		"height": height,
		"pixels": pixel_indices,
		"grid_tile_count": int(width / TILE_SIZE * (height / TILE_SIZE)),
		"source_bit_depth": bit_depth,
		"source_color_type": color_type,
		"plte_entries": palette_entry_count,
	}


func _paeth_predictor(left: int, above: int, upper_left: int) -> int:
	var p := left + above - upper_left
	var distance_left := absi(p - left)
	var distance_above := absi(p - above)
	var distance_upper_left := absi(p - upper_left)
	if distance_left <= distance_above and distance_left <= distance_upper_left:
		return left
	if distance_above <= distance_upper_left:
		return above
	return upper_left


func _read_source_bytes(relative_path: String) -> PackedByteArray:
	var full_path := _source_path(relative_path)
	if not FileAccess.file_exists(full_path):
		_issues.append("missing binary source file: %s" % relative_path)
		return PackedByteArray()
	var file := FileAccess.open(full_path, FileAccess.READ)
	if file == null:
		_issues.append("cannot read binary source file: %s" % relative_path)
		return PackedByteArray()
	var result := file.get_buffer(file.get_length())
	file.close()
	return result


func _load_palette_set(primary: Dictionary, secondary: Dictionary, constants: Dictionary) -> Dictionary:
	var palettes: Dictionary = {}
	var primary_count := int(constants.get("NUM_PALS_IN_PRIMARY", 6))
	for palette_id in 16:
		var owner: Dictionary = primary if palette_id < primary_count else secondary
		var paths: Array = owner.get("palette_paths", [])
		if palette_id >= paths.size():
			_issues.append("palette index %d has no source palette definition for %s" % [palette_id, owner.get("symbol", "tileset")])
			continue
		var palette_path := String(paths[palette_id])
		var palette := _read_jasc_palette(palette_path)
		if palette.is_empty():
			continue
		palettes[palette_id] = palette
	if palettes.has(0):
		palettes[0][0] = Color.BLACK
	return palettes


func _read_jasc_palette(relative_path: String) -> Array[Color]:
	var full_path := _source_path(relative_path)
	if not FileAccess.file_exists(full_path):
		_issues.append("missing JASC palette file: %s" % relative_path)
		return []
	var lines := FileAccess.get_file_as_string(full_path).split("\n", false)
	if lines.size() < 19 or lines[0].strip_edges() != "JASC-PAL" or lines[1].strip_edges() != "0100" or lines[2].strip_edges().to_int() != 16:
		_issues.append("invalid 16-color JASC-PAL source: %s" % relative_path)
		return []
	var colors: Array[Color] = []
	for index in 16:
		var channels := lines[index + 3].strip_edges().split(" ", false)
		if channels.size() != 3:
			_issues.append("invalid RGB palette row %d in %s" % [index, relative_path])
			return []
		var r := channels[0].to_int()
		var g := channels[1].to_int()
		var b := channels[2].to_int()
		if r < 0 or r > 255 or g < 0 or g > 255 or b < 0 or b > 255:
			_issues.append("RGB palette component out of range in %s" % relative_path)
			return []
		colors.append(Color(r / 255.0, g / 255.0, b / 255.0, 1.0))
	return colors


func _decode_metatiles(info: Dictionary, is_secondary: bool, primary: Dictionary, secondary: Dictionary, palettes: Dictionary, constants: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var bytes: PackedByteArray = info.get("metatile_bytes", PackedByteArray())
	var attributes: PackedByteArray = info.get("attribute_bytes", PackedByteArray())
	var tile_data: PackedByteArray = info.get("tile_pixels", PackedByteArray())
	var tile_width := int(info.get("image_width", 0))
	var tiles_per_meta := int(constants.get("NUM_TILES_PER_METATILE", 8))
	var meta_base := int(constants.get("NUM_METATILES_IN_PRIMARY", 512)) if is_secondary else 0
	var tile_base := int(constants.get("NUM_TILES_IN_PRIMARY", PRIMARY_TILE_BASE))
	for local_id in int(info.get("metatile_count", 0)):
		var global_id := meta_base + local_id
		var attribute_word := _read_u16_le(attributes, local_id * 2)
		var layer_type := (attribute_word >> 12) & 0x0F
		if layer_type > 2:
			_issues.append("metatile %s:%d has unsupported layer type %d" % [info.get("symbol", ""), local_id, layer_type])
		var tile_entries: Array[Dictionary] = []
		var entry_offset := local_id * tiles_per_meta * 2
		for entry_index in tiles_per_meta:
			var raw_word := _read_u16_le(bytes, entry_offset + entry_index * 2)
			var tile_id := raw_word & 0x03FF
			var palette_id := (raw_word >> 12) & 0x0F
			var source_data: Dictionary
			var local_tile_id := tile_id
			if tile_id < tile_base:
				source_data = primary
			else:
				local_tile_id = tile_id - tile_base
				source_data = secondary
			var tile_source_symbol := String(source_data.get("symbol", ""))
			var static_tile_present := not source_data.is_empty() and local_tile_id < int(source_data.get("tile_count", 0))
			var reserved_secondary_slot := is_secondary and tile_id >= tile_base and not static_tile_present
			var invalid_tile_reference := source_data.is_empty()
			if not is_secondary and tile_id >= tile_base:
				invalid_tile_reference = true
			elif tile_id < tile_base and not static_tile_present:
				invalid_tile_reference = true
			if invalid_tile_reference:
				_issues.append("metatile %s:%d sub-tile %d references invalid tile ID %d" % [info.get("symbol", ""), local_id, entry_index, tile_id])
			if palette_id >= 16 or not palettes.has(palette_id):
				_issues.append("metatile %s:%d sub-tile %d references invalid palette index %d" % [info.get("symbol", ""), local_id, entry_index, palette_id])
			tile_entries.append({
				"raw": raw_word,
				"tile_id": tile_id,
				"source_tileset": tile_source_symbol,
				"local_tile_id": local_tile_id,
				"palette": palette_id,
				"palette_in_static_engine_range": palette_id < int(constants.get("NUM_PALS_TOTAL", 13)),
				"flip_h": (raw_word & 0x0400) != 0,
				"flip_v": (raw_word & 0x0800) != 0,
				"static_tile_present": static_tile_present,
				"source_tile_state": "static" if static_tile_present else "reserved_secondary_slot" if reserved_secondary_slot else "invalid",
			})
		result.append({
			"id": global_id,
			"local_id": local_id,
			"source_tileset": info.get("symbol", ""),
			"behavior": attribute_word & 0x00FF,
			"behavior_name": constants.get("behavior_names", {}).get(attribute_word & 0x00FF, ""),
			"layer_type": layer_type,
			"attribute_raw": attribute_word,
			"tile_entries": tile_entries,
		})
	return result
func _collect_animations(info: Dictionary, animation_source_text: String, constants: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if info.is_empty():
		return result
	var animation_root := String(info.get("tile_png_path", "")).get_base_dir().path_join("anim")
	var animation_abs := _source_path(animation_root)
	if not DirAccess.dir_exists_absolute(animation_abs):
		return result
	var frame_records: Array[Dictionary] = []
	_collect_animation_files(animation_abs, animation_root, frame_records)
	frame_records.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if String(a["name"]) == String(b["name"]):
			return int(a["index"]) < int(b["index"])
		return String(a["name"]) < String(b["name"])
	)
	var group_by_name: Dictionary = {}
	for frame: Dictionary in frame_records:
		var name := String(frame["name"])
		if not group_by_name.has(name):
			group_by_name[name] = {"name": name, "tileset": info.get("symbol", ""), "frames": []}
		group_by_name[name]["frames"].append(frame)
	for name: String in group_by_name.keys():
		var animation: Dictionary = group_by_name[name]
		animation.merge(_read_animation_playback(info, name, animation_source_text, constants), true)
		result.append(animation)
	return result


func _read_animation_playback(info: Dictionary, animation_name: String, source_text: String, constants: Dictionary) -> Dictionary:
	if source_text.is_empty():
		return {"playback_status": "source_schedule_not_present"}
	var tileset_name := String(info.get("symbol", "")).trim_prefix("gTileset_")
	var group_name := _pascal_case(animation_name)
	var sequence_regex := RegEx.new()
	sequence_regex.compile("(?s)gTilesetAnims_%s_%s\\[\\]\\s*=\\s*\\{(.*?)\\};" % [tileset_name, group_name])
	var sequence_match := sequence_regex.search(source_text)
	if sequence_match == null:
		return {"playback_status": "source_sequence_not_found"}
	var frame_regex := RegEx.new()
	frame_regex.compile("gTilesetAnims_%s_%s_Frame([0-9]+)" % [tileset_name, group_name])
	var frame_sequence: Array[int] = []
	for frame_match: RegExMatch in frame_regex.search_all(sequence_match.get_string(1)):
		frame_sequence.append(frame_match.get_string(1).to_int())
	if frame_sequence.is_empty():
		return {"playback_status": "source_sequence_empty"}
	var queue_regex := RegEx.new()
	queue_regex.compile("(?s)static void QueueAnimTiles_%s_%s\\([^)]*\\)\\s*\\{(.*?)\\n\\}" % [tileset_name, group_name])
	var queue_match := queue_regex.search(source_text)
	if queue_match == null:
		return {"playback_status": "source_upload_not_found", "frame_sequence": frame_sequence}
	var upload_body := queue_match.get_string(1)
	var target_regex := RegEx.new()
	target_regex.compile("TILE_OFFSET_4BPP\\(\\s*(NUM_TILES_IN_PRIMARY\\s*\\+\\s*)?([0-9]+)\\s*\\)")
	var target_match := target_regex.search(upload_body)
	var count_regex := RegEx.new()
	count_regex.compile(",\\s*([0-9]+)\\s*\\*\\s*TILE_SIZE_4BPP")
	var count_match := count_regex.search(upload_body)
	if target_match == null or count_match == null:
		return {"playback_status": "source_upload_range_unresolved", "frame_sequence": frame_sequence}
	var tile_start := target_match.get_string(2).to_int()
	if not target_match.get_string(1).is_empty():
		tile_start += int(constants.get("NUM_TILES_IN_PRIMARY", PRIMARY_TILE_BASE))
	var callback_regex := RegEx.new()
	callback_regex.compile("(?s)static void TilesetAnim_%s\\(u16 timer\\)\\s*\\{(.*?)\\n\\}" % tileset_name)
	var callback_match := callback_regex.search(source_text)
	if callback_match == null:
		return {"playback_status": "source_callback_not_found", "frame_sequence": frame_sequence, "tile_start": tile_start, "tile_count": count_match.get_string(1).to_int()}
	var timing_lines := callback_match.get_string(1).split("\n")
	var modulo_regex := RegEx.new()
	modulo_regex.compile("timer\\s*%\\s*([0-9]+)\\s*==\\s*([0-9]+)")
	var divisor_regex := RegEx.new()
	divisor_regex.compile("timer\\s*/\\s*([0-9]+)")
	var timing_period := -1
	var phase_offset := -1
	var frame_duration := -1
	var queue_symbol := "QueueAnimTiles_%s_%s" % [tileset_name, group_name]
	for line: String in timing_lines:
		if line.contains("timer") and line.contains("%") and line.contains("=="):
			var modulo_match := modulo_regex.search(line)
			if modulo_match != null:
				timing_period = modulo_match.get_string(1).to_int()
				phase_offset = modulo_match.get_string(2).to_int()
		if line.contains(queue_symbol) and timing_period > 0:
			var divisor_match := divisor_regex.search(line)
			if divisor_match != null:
				frame_duration = divisor_match.get_string(1).to_int()
				break
	if timing_period <= 0 or phase_offset < 0 or frame_duration <= 0:
		return {"playback_status": "source_timing_not_found", "frame_sequence": frame_sequence, "tile_start": tile_start, "tile_count": count_match.get_string(1).to_int()}
	return {
		"playback_status": "resolved",
		"frame_sequence": frame_sequence,
		"frame_duration_frames": frame_duration,
		"phase_offset_frames": phase_offset,
		"tile_start": tile_start,
		"tile_count": count_match.get_string(1).to_int(),
		"timing_period_frames": timing_period,
		"timing_source": "src/tileset_anims.c",
	}


func _pascal_case(value: String) -> String:
	var result := ""
	for part: String in value.split("_", false):
		if not part.is_empty():
			result += part.left(1).to_upper() + part.substr(1)
	return result


func _annotate_animation_palettes(animations: Array[Dictionary], metatiles: Array[Dictionary]) -> void:
	for animation: Dictionary in animations:
		var tile_start := int(animation.get("tile_start", -1))
		var tile_count := int(animation.get("tile_count", 0))
		if tile_start < 0 or tile_count <= 0:
			animation["palette_ids"] = []
			continue
		var used: Dictionary = {}
		for metatile: Dictionary in metatiles:
			for entry: Dictionary in metatile.get("tile_entries", []):
				var tile_id := int(entry.get("tile_id", -1))
				if tile_id >= tile_start and tile_id < tile_start + tile_count:
					used[int(entry.get("palette", 0))] = true
		var palette_ids: Array[int] = []
		for palette_id: Variant in used.keys():
			palette_ids.append(int(palette_id))
		palette_ids.sort()
		animation["palette_ids"] = palette_ids


func _collect_animation_files(directory_path: String, animation_root: String, output: Array[Dictionary]) -> void:
	var directory := DirAccess.open(directory_path)
	if directory == null:
		_issues.append("cannot read animation directory %s" % directory_path)
		return
	directory.list_dir_begin()
	var children: Array[String] = []
	var child := directory.get_next()
	while not child.is_empty():
		if child != "." and child != "..":
			children.append(child)
		child = directory.get_next()
	directory.list_dir_end()
	children.sort()
	for name: String in children:
		var full_path := directory_path.path_join(name)
		if DirAccess.dir_exists_absolute(full_path):
			_collect_animation_files(full_path, animation_root, output)
		elif name.get_extension().to_lower() == "png":
			var relative := full_path.substr(_source_root.length()).trim_prefix("/").trim_prefix("\\").replace("\\", "/")
			var animation_relative := relative.substr(animation_root.length() + 1)
			var parts := animation_relative.split("/")
			if parts.size() < 2:
				_issues.append("animation PNG path must be anim/<name>/<frame>.png: %s" % relative)
				continue
			var frame_index := parts[parts.size() - 1].get_basename().to_int()
			var image := _load_indexed_png(relative, "animation")
			if image.is_empty():
				continue
			output.append({
				"name": parts[0],
				"index": frame_index,
				"source": relative,
				"sha256": FileAccess.get_sha256(full_path),
				"width": image.get("width", 0),
				"height": image.get("height", 0),
				"_pixel_indices": image.get("pixels", PackedByteArray()),
			})


func _export_source_map(map_data: Dictionary, bundles: Array[Dictionary]) -> void:
	var map_id := String(map_data.get("id", ""))
	var resource_path := _map_output_relative_root.path_join("%s.json" % map_id)
	map_data["resource_path"] = resource_path
	if map_id == "LittlerootTown":
		var validation_root := _map_output_relative_root.path_join("_validation")
		var preview_relative := validation_root.path_join("littleroot_sample.png")
		var preview := _render_map_preview(map_data, bundles)
		if preview.is_empty():
			_issues.append("could not render the LittlerootTown source validation preview")
			return
		var preview_path := _output_root.path_join(preview_relative)
		DirAccess.make_dir_recursive_absolute(preview_path.get_base_dir())
		var preview_error := preview.save_png(preview_path)
		if preview_error != OK:
			_issues.append("could not save LittlerootTown validation preview: %s" % error_string(preview_error))
			return
		map_data["validation_render"] = {"path": preview_relative, "width": preview.get_width(), "height": preview.get_height(), "source": "decoded original layout and imported GBA metatile atlases"}
		var preview_copy_path := _output_root.path_join("previews/maps/littleroot_original_reference.png")
		DirAccess.make_dir_recursive_absolute(preview_copy_path.get_base_dir())
		var preview_copy_error := preview.save_png(preview_copy_path)
		if preview_copy_error != OK:
			_issues.append("could not save LittlerootTown reference preview copy: %s" % error_string(preview_copy_error))
			return
	if not _write_json(_output_root.path_join(resource_path), map_data):
		return
	if map_id == "LittlerootTown":
		if not _write_json(_output_root.path_join(_map_output_relative_root).path_join("_validation/littleroot_sample.json"), map_data):
			return


func _render_map_preview(map_data: Dictionary, bundles: Array[Dictionary]) -> Image:
	var tilesets: Dictionary = map_data.get("tilesets", {})
	var bundle_id := String(tilesets.get("bundle_id", ""))
	var bundle: Dictionary = {}
	for candidate: Dictionary in bundles:
		if String(candidate.get("id", "")) == bundle_id:
			bundle = candidate
			break
	if bundle.is_empty():
		return Image.new()
	var atlas_files: Dictionary = bundle.get("atlas_files", {})
	var ground := _load_output_image(String(atlas_files.get("ground", "")))
	var behind := _load_output_image(String(atlas_files.get("behind_entities", "")))
	var foreground := _load_output_image(String(atlas_files.get("foreground", "")))
	if ground.is_empty() or behind.is_empty() or foreground.is_empty():
		return Image.new()
	var width := int(map_data.get("width", 0))
	var height := int(map_data.get("height", 0))
	var preview := Image.create(width * METATILE_SIZE, height * METATILE_SIZE, false, Image.FORMAT_RGBA8)
	preview.fill(Color.BLACK)
	var grid: Array = map_data.get("grid", [])
	for y in height:
		for x in width:
			var cell: Dictionary = grid[y][x]
			var metatile_id := int(cell.get("metatile_id", 0))
			var source_rect := Rect2i((metatile_id % ATLAS_COLUMNS) * METATILE_SIZE, int(metatile_id / ATLAS_COLUMNS) * METATILE_SIZE, METATILE_SIZE, METATILE_SIZE)
			var target_position := Vector2i(x * METATILE_SIZE, y * METATILE_SIZE)
			preview.blend_rect(ground, source_rect, target_position)
			var upper: Image = behind if int(cell.get("layer_type", 0)) == 1 else foreground
			preview.blend_rect(upper, source_rect, target_position)
	return preview


func _load_output_image(relative_path: String) -> Image:
	var path := _output_root.path_join(relative_path)
	var image := Image.new()
	if relative_path.is_empty() or not FileAccess.file_exists(path) or image.load(path) != OK:
		return Image.new()
	return image


func _public_map_summaries(source_maps: Array[Dictionary]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for map_data: Dictionary in source_maps:
		result.append({
			"id": map_data.get("id", ""),
			"name": map_data.get("name", ""),
			"width": map_data.get("width", 0),
			"height": map_data.get("height", 0),
			"tileset_bundle_id": map_data.get("tilesets", {}).get("bundle_id", ""),
			"resource_path": map_data.get("resource_path", ""),
			"validation_render": map_data.get("validation_render", {}),
			"event_counts": {
				"npc": map_data.get("npc_events", []).size(),
				"warp": map_data.get("warp_events", []).size(),
				"coord": map_data.get("coord_events", []).size(),
				"background": map_data.get("bg_events", []).size(),
			},
		})
	return result


func _export_bundle(bundle: Dictionary, constants: Dictionary) -> void:
	var pair_root_relative := "tilesets".path_join(String(bundle["id"]))
	var pair_root := _output_root.path_join(pair_root_relative)
	DirAccess.make_dir_recursive_absolute(pair_root)
	var atlas_width := ATLAS_COLUMNS * METATILE_SIZE
	var total_metatiles := int(constants.get("NUM_METATILES_TOTAL", 1024))
	var atlas_height := ceili(float(total_metatiles) / ATLAS_COLUMNS) * METATILE_SIZE
	var ground := Image.create(atlas_width, atlas_height, false, Image.FORMAT_RGBA8)
	var behind := Image.create(atlas_width, atlas_height, false, Image.FORMAT_RGBA8)
	var foreground := Image.create(atlas_width, atlas_height, false, Image.FORMAT_RGBA8)
	ground.fill(Color.TRANSPARENT)
	behind.fill(Color.TRANSPARENT)
	foreground.fill(Color.TRANSPARENT)
	for meta: Dictionary in bundle["metatiles"]:
		var meta_position := Vector2i(int(meta["id"]) % ATLAS_COLUMNS, int(meta["id"]) / ATLAS_COLUMNS) * METATILE_SIZE
		var entries: Array = meta["tile_entries"]
		for entry_index in 4:
			_render_subtile(ground, meta_position, entry_index, entries[entry_index], bundle)
		for entry_index in range(4, 8):
			var target: Image = behind if int(meta["layer_type"]) == 1 else foreground
			_render_subtile(target, meta_position, entry_index - 4, entries[entry_index], bundle)
	var atlas_files := {
		"ground": pair_root_relative.path_join("ground.png"),
		"behind_entities": pair_root_relative.path_join("behind_entities.png"),
		"foreground": pair_root_relative.path_join("foreground.png"),
	}
	for key: String in atlas_files:
		var image: Image = ground if key == "ground" else behind if key == "behind_entities" else foreground
		var error := image.save_png(_output_root.path_join(String(atlas_files[key])))
		if error != OK:
			_issues.append("could not save %s atlas for %s: %s" % [key, bundle["id"], error_string(error)])
	if not _issues.is_empty():
		return
	bundle["atlas_files"] = atlas_files
	var id_map_path := pair_root_relative.path_join("tile_id_map.json")
	var id_map := _tile_id_map(bundle)
	if not _write_json(_output_root.path_join(id_map_path), id_map):
		_issues.append("could not save tile ID map for %s" % bundle["id"])
		return
	bundle["id_map"] = id_map_path
	var tile_set_path := pair_root_relative.path_join("tileset.tres")
	if not _save_tile_set(bundle, ground, behind, foreground, _output_root.path_join(tile_set_path), constants):
		return
	bundle["tile_set"] = tile_set_path
	for animation: Dictionary in bundle["animations"]:
		for frame: Dictionary in animation["frames"]:
			var output_relative := pair_root_relative.path_join("animations").path_join(String(animation["tileset"]).trim_prefix("gTileset_")).path_join(String(animation["name"])).path_join("%d.png" % int(frame["index"]))
			var source_bytes := _read_source_bytes(String(frame["source"]))
			var output_path := _output_root.path_join(output_relative)
			DirAccess.make_dir_recursive_absolute(output_path.get_base_dir())
			var output_file := FileAccess.open(output_path, FileAccess.WRITE)
			if output_file == null:
				_issues.append("could not export animation frame %s" % frame["source"])
				continue
			output_file.store_buffer(source_bytes)
			output_file.close()
			frame["output"] = output_relative
			var palette_outputs: Dictionary = {}
			var pixel_indices: PackedByteArray = frame.get("_pixel_indices", PackedByteArray())
			for palette_id_value: Variant in animation.get("palette_ids", []):
				var palette_id := int(palette_id_value)
				if not bundle["palettes"].has(palette_id) or pixel_indices.size() != int(frame.get("width", 0)) * int(frame.get("height", 0)):
					_issues.append("animation %s frame %d cannot resolve palette %d or pixel indices" % [animation.get("name", ""), frame.get("index", -1), palette_id])
					continue
				var colored_relative := pair_root_relative.path_join("animations").path_join(String(animation["tileset"]).trim_prefix("gTileset_")).path_join(String(animation["name"])).path_join("%d_palette_%d.png" % [int(frame["index"]), palette_id])
				var colored := _colorize_animation_frame(frame, pixel_indices, bundle["palettes"][palette_id])
				var colored_error := colored.save_png(_output_root.path_join(colored_relative))
				if colored_error != OK:
					_issues.append("could not save palette-colored animation frame %s" % colored_relative)
				else:
					palette_outputs[str(palette_id)] = colored_relative
			frame["palette_outputs"] = palette_outputs
			frame.erase("_pixel_indices")


func _colorize_animation_frame(frame: Dictionary, pixel_indices: PackedByteArray, palette: Array) -> Image:
	var width := int(frame.get("width", 0))
	var height := int(frame.get("height", 0))
	var image := Image.create(width, height, false, Image.FORMAT_RGBA8)
	for y in height:
		for x in width:
			var palette_index := int(pixel_indices[y * width + x])
			if palette_index >= palette.size():
				continue
			var color: Color = palette[palette_index]
			if palette_index == 0:
				color.a = 0.0
			image.set_pixel(x, y, color)
	return image


func _render_subtile(target: Image, metatile_origin: Vector2i, entry_position: int, entry: Dictionary, bundle: Dictionary) -> void:
	var tile_id := int(entry.get("tile_id", 0))
	var source_data: Dictionary = bundle["primary_data"] if tile_id < PRIMARY_TILE_BASE else bundle["secondary_data"]
	var local_tile_id := tile_id if tile_id < PRIMARY_TILE_BASE else tile_id - PRIMARY_TILE_BASE
	var pixels: PackedByteArray = source_data.get("tile_pixels", PackedByteArray())
	var image_width := int(source_data.get("image_width", 0))
	if image_width <= 0 or local_tile_id < 0 or local_tile_id >= int(source_data.get("tile_count", 0)):
		return
	var tile_columns := image_width / TILE_SIZE
	var tile_origin := Vector2i(local_tile_id % tile_columns, local_tile_id / tile_columns) * TILE_SIZE
	var sub_origin := metatile_origin + Vector2i(entry_position % 2, entry_position / 2) * TILE_SIZE
	var palette_id := int(entry.get("palette", 0))
	var palettes: Dictionary = bundle["palettes"]
	if not palettes.has(palette_id):
		return
	var palette: Array = palettes[palette_id]
	for y in TILE_SIZE:
		for x in TILE_SIZE:
			var source_x := TILE_SIZE - 1 - x if bool(entry.get("flip_h", false)) else x
			var source_y := TILE_SIZE - 1 - y if bool(entry.get("flip_v", false)) else y
			var pixel_index := int(pixels[(tile_origin.y + source_y) * image_width + tile_origin.x + source_x])
			if pixel_index >= palette.size():
				continue
			var color: Color = palette[pixel_index]
			if pixel_index == 0:
				color.a = 0.0
			target.set_pixel(sub_origin.x + x, sub_origin.y + y, color)


func _tile_id_map(bundle: Dictionary) -> Dictionary:
	var records: Array[Dictionary] = []
	for meta: Dictionary in bundle["metatiles"]:
		records.append({
			"source_tileset": meta["source_tileset"],
			"source_local_metatile_id": meta["local_id"],
			"global_metatile_id": meta["id"],
			"atlas_coordinate": {"x": int(meta["id"]) % ATLAS_COLUMNS, "y": int(meta["id"]) / ATLAS_COLUMNS},
			"behavior": meta["behavior"],
			"behavior_name": meta["behavior_name"],
			"layer_type": meta["layer_type"],
			"tile_entries": meta["tile_entries"],
		})
	return {"schema_version": 1, "tile_size": TILE_SIZE, "metatile_size": METATILE_SIZE, "tileset_bundle": bundle["id"], "metatiles": records}


func _save_tile_set(bundle: Dictionary, ground: Image, behind: Image, foreground: Image, path: String, constants: Dictionary) -> bool:
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(METATILE_SIZE, METATILE_SIZE)
	tile_set.add_custom_data_layer(-1)
	tile_set.set_custom_data_layer_name(0, "metatile_id")
	tile_set.set_custom_data_layer_type(0, TYPE_INT)
	tile_set.add_custom_data_layer(-1)
	tile_set.set_custom_data_layer_name(1, "behavior")
	tile_set.set_custom_data_layer_type(1, TYPE_INT)
	tile_set.add_custom_data_layer(-1)
	tile_set.set_custom_data_layer_name(2, "layer_type")
	tile_set.set_custom_data_layer_type(2, TYPE_INT)
	var layer_images := [ground, behind, foreground]
	var source_id := 0
	for layer_index in 3:
		var atlas := TileSetAtlasSource.new()
		atlas.texture = ImageTexture.create_from_image(layer_images[layer_index])
		atlas.texture_region_size = Vector2i(METATILE_SIZE, METATILE_SIZE)
		tile_set.add_source(atlas, source_id)
		for meta: Dictionary in bundle["metatiles"]:
			var meta_layer := int(meta["layer_type"])
			if layer_index == 1 and meta_layer != 1:
				continue
			if layer_index == 2 and meta_layer == 1:
				continue
			var meta_id := int(meta["id"])
			var atlas_coords := Vector2i(meta_id % ATLAS_COLUMNS, meta_id / ATLAS_COLUMNS)
			atlas.create_tile(atlas_coords)
			var tile_data := atlas.get_tile_data(atlas_coords, 0)
			tile_data.set_custom_data("metatile_id", meta_id)
			tile_data.set_custom_data("behavior", int(meta["behavior"]))
			tile_data.set_custom_data("layer_type", meta_layer)
		source_id += 1
	var save_error := ResourceSaver.save(tile_set, path)
	if save_error != OK:
		_issues.append("could not save Godot TileSet %s: %s" % [path, error_string(save_error)])
		return false
	return true


func _export_bundle_animations(bundle: Dictionary) -> void:
	pass


func _public_bundles(bundles: Array[Dictionary]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for bundle: Dictionary in bundles:
		result.append({
			"id": bundle.get("id", ""),
			"maps": bundle.get("maps", []),
			"layouts": bundle.get("layouts", []),
			"primary_symbol": bundle.get("primary_symbol", ""),
			"secondary_symbol": bundle.get("secondary_symbol", ""),
			"tile_size": TILE_SIZE,
			"metatile_size": METATILE_SIZE,
			"primary_tile_count": bundle.get("primary_data", {}).get("tile_count", 0),
			"secondary_tile_count": bundle.get("secondary_data", {}).get("tile_count", 0),
			"primary_metatile_count": bundle.get("primary_data", {}).get("metatile_count", 0),
			"secondary_metatile_count": bundle.get("secondary_data", {}).get("metatile_count", 0),
			"atlas_files": bundle.get("atlas_files", {}),
			"tile_set": bundle.get("tile_set", ""),
			"id_map": bundle.get("id_map", ""),
			"metatiles": bundle.get("metatiles", []),
			"reserved_tile_references": bundle.get("reserved_tile_references", []),
			"palette_encoding": {
				"index_bits": 4,
				"source_palette_files": 16,
				"palette_index_min": 0,
				"palette_index_max": 15,
				"primary_palette_count": 6,
				"engine_static_palette_count": 13,
			},
			"palette_sources": _public_palette_sources(bundle),
			"animations": bundle.get("animations", []),
		})
	return result


func _public_palette_sources(bundle: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var primary_paths: Array = bundle.get("primary_data", {}).get("palette_paths", [])
	var secondary_paths: Array = bundle.get("secondary_data", {}).get("palette_paths", [])
	for palette_id in int(bundle.get("palettes", {}).size()):
		var paths := primary_paths if palette_id < 6 else secondary_paths
		if palette_id < paths.size():
			result.append({"global_palette_id": palette_id, "source": paths[palette_id]})
	return result


func _read_json(relative_path: String) -> Dictionary:
	var full_path := _source_path(relative_path)
	if not FileAccess.file_exists(full_path):
		return {}
	var value: Variant = JSON.parse_string(FileAccess.get_file_as_string(full_path))
	return value if value is Dictionary else {}


func _read_text(relative_path: String) -> String:
	var full_path := _source_path(relative_path)
	return FileAccess.get_file_as_string(full_path) if FileAccess.file_exists(full_path) else ""


func _source_path(relative_path: String) -> String:
	return _source_root.path_join(relative_path)


func _source_file_exists(relative_path: String) -> bool:
	return not relative_path.is_empty() and FileAccess.file_exists(_source_path(relative_path))


func _write_json(path: String, value: Dictionary) -> bool:
	var error := DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if error != OK:
		_issues.append("cannot create output directory for %s: %s" % [path, error_string(error)])
		return false
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_issues.append("cannot write JSON output %s" % path)
		return false
	file.store_string(JSON.stringify(value, "\t"))
	file.close()
	return true


func _read_u16_le(bytes: PackedByteArray, offset: int) -> int:
	return int(bytes[offset]) | (int(bytes[offset + 1]) << 8)


func _read_u32_be(bytes: PackedByteArray, offset: int) -> int:
	return (int(bytes[offset]) << 24) | (int(bytes[offset + 1]) << 16) | (int(bytes[offset + 2]) << 8) | int(bytes[offset + 3])

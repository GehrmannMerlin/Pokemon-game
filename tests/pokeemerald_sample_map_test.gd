extends SceneTree
## Validates original map.bin/map.json decoding using the 20x20 LittlerootTown source sample.

const IMPORTER_SCRIPT := "res://scripts/tools/import_pokeemerald_maps.gd"
const DataMap := preload("res://scenes/story/data_map.gd")
const MAP_ID := "LittlerootTown"


func _initialize() -> void:
	var failures: Array[String] = []
	var fixture_root := ProjectSettings.globalize_path("user://emerald-map-sample-test")
	var source_root := ProjectSettings.globalize_path("res://third_party/pokeemerald_source")
	var output_root := fixture_root.path_join("output")
	var project_root := ProjectSettings.globalize_path("res://")
	var importer_path := ProjectSettings.globalize_path(IMPORTER_SCRIPT)
	_remove_tree(fixture_root)

	var child_output: Array[String] = []
	var arguments := PackedStringArray([
		"--headless", "--path", project_root, "--script", importer_path, "--",
		"--source", source_root, "--output", output_root, "--maps", MAP_ID,
	])
	var importer_exit := OS.execute(OS.get_executable_path(), arguments, child_output, true)
	if importer_exit != 0:
		failures.append("LittlerootTown source import should succeed: %s" % "\n".join(child_output))
	else:
		await _check_normalized_map(source_root, output_root, failures)

	_remove_tree(fixture_root)
	if failures.is_empty():
		print("Pokémon Emerald sample map checks passed.")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)


func _check_normalized_map(source_root: String, output_root: String, failures: Array[String]) -> void:
	var map_path := output_root.path_join("maps/LittlerootTown.json")
	if not FileAccess.file_exists(map_path):
		failures.append("importer did not write maps/LittlerootTown.json")
		return
	var normalized: Variant = JSON.parse_string(FileAccess.get_file_as_string(map_path))
	if not (normalized is Dictionary):
		failures.append("normalized LittlerootTown map is not a JSON object")
		return
	if normalized.get("id", "") != MAP_ID or normalized.get("width", 0) != 20 or normalized.get("height", 0) != 20 or normalized.get("metatile_size", 0) != 16:
		failures.append("normalized source layout should remain 20x20 metatiles at 16px")
	var grid: Array = normalized.get("grid", [])
	if grid.size() != 20:
		failures.append("normalized map grid does not have 20 rows")
		return
	for row_index in grid.size():
		if not grid[row_index] is Array or grid[row_index].size() != 20:
			failures.append("normalized map row %d does not have 20 cells" % row_index)
			return
	var source_map: Dictionary = _read_json(source_root.path_join("data/maps/LittlerootTown/map.json"))
	var layout_data: Dictionary = _read_json(source_root.path_join("data/layouts/layouts.json"))
	var layout: Dictionary = _find_layout(layout_data, String(source_map.get("layout", "")))
	var source_map_bytes := _read_bytes(source_root.path_join(String(layout.get("blockdata_filepath", ""))))
	if source_map_bytes.size() < 2:
		failures.append("source LittlerootTown map.bin could not be read")
	else:
		var first_raw := int(source_map_bytes[0]) | (int(source_map_bytes[1]) << 8)
		var first_cell: Dictionary = grid[0][0]
		if first_cell.get("raw", -1) != first_raw or first_cell.get("metatile_id", -1) != (first_raw & 0x03FF):
			failures.append("first map cell metatile ID differs from the little-endian source map.bin")
		if first_cell.get("collision", -1) != ((first_raw & 0x0C00) >> 10) or first_cell.get("elevation", -1) != ((first_raw & 0xF000) >> 12):
			failures.append("map-grid collision/elevation bitfields were not decoded from the source u16")
		if String(first_cell.get("behavior_name", "")).is_empty():
			failures.append("map cell did not resolve metatile behavior through source constants")
	for y in grid.size():
		for x in grid[y].size():
			var cell: Dictionary = grid[y][x]
			var metatile_id := int(cell.get("metatile_id", -1))
			var local_id := int(cell.get("local_metatile_id", -1))
			var source_name := String(cell.get("source_tileset", ""))
			if metatile_id < 512 and (source_name != "gTileset_General" or local_id != metatile_id):
				failures.append("primary metatile source mapping is wrong at %d,%d" % [x, y])
				return
			if metatile_id >= 512 and (source_name != "gTileset_Petalburg" or local_id != metatile_id - 512):
				failures.append("secondary metatile source mapping is wrong at %d,%d" % [x, y])
				return
			if cell.get("layer_type", -1) < 0 or cell.get("behavior", -1) < 0:
				failures.append("map cell omitted metatile behavior or render layer at %d,%d" % [x, y])
				return
	var border: Array = normalized.get("border_grid", [])
	if border.size() != 2 or border[0].size() != 2 or border[1].size() != 2:
		failures.append("source 8-byte border.bin should decode as a 2x2 metatile grid")
	var connections: Array = normalized.get("connections", [])
	if connections.size() != source_map.get("connections", []).size() or connections.is_empty() or connections[0].get("map", "") != "MAP_ROUTE101":
		failures.append("normalized LittlerootTown connection does not point north to MAP_ROUTE101")
	for pair in [
		["object_events", "npc_events"],
		["warp_events", "warp_events"],
		["coord_events", "coord_events"],
		["bg_events", "bg_events"],
	]:
		var source_events: Array = source_map.get(pair[0], []) if source_map.get(pair[0], []) is Array else []
		var normalized_events: Array = normalized.get(pair[1], [])
		if normalized_events.size() != source_events.size():
			failures.append("normalized %s count differs from map.json" % pair[0])
	var source_warps: Array = source_map.get("warp_events", [])
	var normalized_warps: Array = normalized.get("warp_events", [])
	if not source_warps.is_empty() and not normalized_warps.is_empty():
		var source_warp: Dictionary = source_warps[0]
		var normalized_warp: Dictionary = normalized_warps[0]
		if normalized_warp.get("cell", {}).get("x", -1) != source_warp.get("x", -2) or normalized_warp.get("cell", {}).get("y", -1) != source_warp.get("y", -2) or normalized_warp.get("target_map", "") != source_warp.get("dest_map", ""):
			failures.append("normalized warp coordinates or target differ from map.json")
		if normalized_warp.get("event_index", "") != "0" or normalized_warp.get("id", "") != "warp_0":
			failures.append("normalized warp should retain a stable ID and source array index")
	var spawns: Array = normalized.get("spawn_points", [])
	if spawns.is_empty():
		failures.append("source sample has no explicit validation player spawn")
	else:
		var spawn_cell: Dictionary = spawns[0].get("cell", {})
		var spawn_x := int(spawn_cell.get("x", -1))
		var spawn_y := int(spawn_cell.get("y", -1))
		if spawn_x < 0 or spawn_y < 0 or spawn_x >= 20 or spawn_y >= 20 or grid[spawn_y][spawn_x].get("collision", 1) != 0:
			failures.append("validation player spawn is outside the grid or on a colliding cell")
	var bundle: Dictionary = normalized.get("tilesets", {})
	if bundle.get("bundle_id", "") != "General__Petalburg":
		failures.append("sample map did not retain its General/Petalburg atlas pair")
	if String(bundle.get("tile_id_map", "")).is_empty():
		failures.append("sample map omitted the tile metadata reference used by dynamic rendering")
	if normalized.get("encounter_zones", null) is not Array:
		failures.append("normalized map omitted its data-driven encounter_zones field")
	var sample_view := DataMap.new()
	sample_view.name = "OriginalLittlerootValidation"
	sample_view.build(normalized)
	root.add_child(sample_view)
	await process_frame
	var sample_ground := sample_view.get_node_or_null("Ground") as TileMapLayer
	if not sample_view.is_built() or sample_ground == null or sample_ground.get_used_cells().size() != 400:
		failures.append("the original 20x20 sample should render 400 metatiles through the native TileMapLayer renderer")
	if sample_view.get_animated_tile_count() <= 0:
		failures.append("the original source sample should load its referenced animated metatiles")
	sample_view.queue_free()
	await process_frame
	var preview_path := output_root.path_join("maps/_validation/littleroot_sample.png")
	if not FileAccess.file_exists(preview_path):
		failures.append("importer did not write the 320x320 original-layout validation render")
	else:
		var preview := Image.new()
		if preview.load(preview_path) != OK or preview.get_width() != 320 or preview.get_height() != 320:
			failures.append("Littleroot source preview is not a 320x320 image")
		else:
			var visible_colors := 0
			for y in range(0, 320, 4):
				for x in range(0, 320, 4):
					var color := preview.get_pixel(x, y)
					if color.r > 0.04 or color.g > 0.04 or color.b > 0.04:
						visible_colors += 1
			if visible_colors < 100:
				failures.append("Littleroot source preview is empty or did not render the atlas layers")


func _read_json(path: String) -> Dictionary:
	var value: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return value if value is Dictionary else {}


func _read_bytes(path: String) -> PackedByteArray:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return PackedByteArray()
	var result := file.get_buffer(file.get_length())
	file.close()
	return result


func _find_layout(layout_data: Dictionary, layout_id: String) -> Dictionary:
	for layout: Variant in layout_data.get("layouts", []):
		if layout is Dictionary and layout.get("id", "") == layout_id:
			return layout
	return {}


func _remove_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	var directory := DirAccess.open(path)
	if directory == null:
		return
	directory.list_dir_begin()
	var child := directory.get_next()
	while not child.is_empty():
		if child != "." and child != "..":
			var child_path := path.path_join(child)
			if directory.current_is_dir():
				_remove_tree(child_path)
			else:
				DirAccess.remove_absolute(child_path)
		child = directory.get_next()
	directory.list_dir_end()
	DirAccess.remove_absolute(path)

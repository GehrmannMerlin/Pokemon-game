extends SceneTree
## Opens each playable Emerald map in the native runtime and saves real viewport captures.

const MapCatalog := preload("res://scripts/maps/map_catalog.gd")
const MapManager := preload("res://scripts/maps/map_manager.gd")
const MAPS := [
	{"id": &"starter_town", "file": "emerald_starter_town.png"},
	{"id": &"route_01", "file": "emerald_route_01.png"},
	{"id": &"market_town", "file": "emerald_market_town.png"},
	{"id": &"route_102", "file": "emerald_route_102.png"},
	{"id": &"route_103", "file": "emerald_route_103.png"},
	{"id": &"petalburg_city", "file": "emerald_petalburg_city.png"},
	{"id": &"route_104", "file": "emerald_route_104.png"},
	{"id": &"player_home", "file": "emerald_player_home.png"},
	{"id": &"lab", "file": "emerald_lab.png"},
	{"id": &"center", "file": "emerald_center.png"},
	{"id": &"mart", "file": "emerald_mart.png"},
	{"id": &"forest_or_cave", "file": "emerald_forest_or_cave.png"},
]


func _initialize() -> void:
	call_deferred("_capture_all")


func _capture_all() -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_size(Vector2i(896, 640))
	var output_root := ProjectSettings.globalize_path("res://previews/maps")
	DirAccess.make_dir_recursive_absolute(output_root)
	var manager := MapManager.new()
	manager.configure_player(&"female", "地图检查")
	root.add_child(manager)
	await process_frame
	var failures: Array[String] = []
	for capture: Dictionary in MAPS:
		var map_id: StringName = capture["id"]
		var map_data := MapCatalog.load_map(map_id)
		var cell := Vector2i(10, 16) if map_id == &"starter_town" else _capture_cell(map_data)
		if cell.x < 0 or not await manager.open_map_at_cell(map_id, cell, Vector2i.DOWN):
			failures.append("could not open map %s at a legal capture cell" % map_id)
			continue
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var screenshot := root.get_viewport().get_texture().get_image()
		var output_path := output_root.path_join(String(capture["file"]))
		var save_error := screenshot.save_png(output_path)
		if save_error != OK:
			failures.append("could not save %s: %s" % [output_path, error_string(save_error)])
		else:
			print("Captured %s at %s (%dx%d)" % [map_id, output_path, screenshot.get_width(), screenshot.get_height()])
	var forest := MapCatalog.load_map(&"forest_or_cave")
	var forest_cell := _capture_cell(forest)
	if not forest_cell.x < 0 and await manager.open_map_at_cell(&"forest_or_cave", forest_cell, Vector2i.DOWN):
		var camera := manager.player.get_node("MapCamera") as Camera2D
		camera.limit_enabled = false
		camera.zoom = Vector2.ONE * minf(1.0, root.get_visible_rect().size.y / (float(forest.height) * 16))
		manager.player.position = Vector2(int(forest["width"]) * 8, int(forest["height"]) * 8)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var overview := root.get_viewport().get_texture().get_image()
		var overview_path := output_root.path_join("emerald_forest_overview.png")
		var overview_error := overview.save_png(overview_path)
		if overview_error != OK:
			failures.append("could not save forest overview: %s" % error_string(overview_error))
		else:
			print("Captured full forest overview at %s" % overview_path)
	else:
		failures.append("could not open the forest for an overview capture")
	var source_map_path := "res://assets/maps/emerald/source_maps/LittlerootTown.json"
	var source_map: Variant = JSON.parse_string(FileAccess.get_file_as_string(source_map_path)) if FileAccess.file_exists(source_map_path) else null
	if source_map is Dictionary and not source_map.get("spawn_points", []).is_empty():
		var source_spawn: Dictionary = source_map["spawn_points"][0].get("cell", {})
		var source_cell := Vector2i(int(source_spawn.get("x", -1)), int(source_spawn.get("y", -1)))
		var source_opened: bool = await manager.call("_open_map_data", source_map, source_cell, Vector2i.DOWN)
		if source_opened:
			await process_frame
			await process_frame
			await RenderingServer.frame_post_draw
			var source_screenshot := root.get_viewport().get_texture().get_image()
			var source_output_path := output_root.path_join("emerald_original_littleroot.png")
			var source_save_error := source_screenshot.save_png(source_output_path)
			if source_save_error != OK:
				failures.append("could not save original source map capture: %s" % error_string(source_save_error))
			else:
				print("Captured imported original LittlerootTown at %s" % source_output_path)
		else:
			failures.append("could not render the imported original LittlerootTown through MapManager")
	else:
		failures.append("imported original LittlerootTown map or its validation spawn is missing")
	manager.queue_free()
	if failures.is_empty():
		print("Captured all %d playable Emerald maps from the Godot runtime." % MAPS.size())
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)


func _capture_cell(map_data: Dictionary) -> Vector2i:
	if map_data.is_empty():
		return Vector2i(-1, -1)
	var width := int(map_data.get("width", 0))
	var height := int(map_data.get("height", 0))
	var center := Vector2(width - 1, height - 1) * 0.5
	var occupied: Dictionary = {}
	for npc: Variant in map_data.get("npc_events", []):
		if npc is Dictionary:
			var npc_cell: Dictionary = npc.get("cell", {})
			occupied[Vector2i(int(npc_cell.get("x", -1)), int(npc_cell.get("y", -1)))] = true
	for warp: Variant in map_data.get("warp_events", []):
		if warp is Dictionary:
			var warp_cell: Dictionary = warp.get("cell", {})
			occupied[Vector2i(int(warp_cell.get("x", -1)), int(warp_cell.get("y", -1)))] = true
	var best := Vector2i(-1, -1)
	var best_distance := INF
	for y in height:
		for x in width:
			var candidate := Vector2i(x, y)
			if occupied.has(candidate) or not MapManager.is_legal_spawn(map_data, candidate):
				continue
			var distance := Vector2(candidate).distance_squared_to(center)
			if distance < best_distance:
				best = candidate
				best_distance = distance
	return best

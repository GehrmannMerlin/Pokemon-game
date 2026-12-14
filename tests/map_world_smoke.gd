extends SceneTree
## Validates the authored Emerald world, logical content, and all world transitions.

const MapCatalog := preload("res://scripts/maps/map_catalog.gd")
const MapManager := preload("res://scripts/maps/map_manager.gd")

const EXPECTED_MAPS := [
	"center", "forest_or_cave", "lab", "market_town", "mart",
	"petalburg_city", "player_home", "route_01", "route_102", "route_103", "route_104", "starter_town",
]


func _initialize() -> void:
	var failures: Array[String] = []
	_check_map_catalog(failures)
	_check_world_data(failures)
	await _check_runtime_travel(failures)
	if failures.is_empty():
		print("Emerald authored world checks passed (12 maps, 4 doors, 6 connections, forest passages).")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)


func _check_map_catalog(failures: Array[String]) -> void:
	var map_ids := MapCatalog.list_map_ids()
	var expected := PackedStringArray(EXPECTED_MAPS)
	if map_ids != expected:
		failures.append("catalog should expose only the twelve playable playable maps; got %s" % [map_ids])
	for map_id: String in EXPECTED_MAPS:
		var map_data := MapCatalog.load_map(StringName(map_id))
		if map_data.is_empty():
			failures.append("authored map %s should load through MapCatalog" % map_id)
			continue
		var tilesets: Dictionary = map_data.get("tilesets", {})
		var tile_set_path := MapCatalog.resolve_resource_path(String(tilesets.get("tile_set", "")))
		if tile_set_path.is_empty() or ResourceLoader.load(tile_set_path, "TileSet") == null:
			failures.append("authored map %s should load its referenced Emerald TileSet" % map_id)


func _check_world_data(failures: Array[String]) -> void:
	var maps: Dictionary = {}
	for map_id: String in EXPECTED_MAPS:
		maps[map_id] = MapCatalog.load_map(StringName(map_id))
	for map_id: String in EXPECTED_MAPS:
		var map_data: Dictionary = maps[map_id]
		if map_data.is_empty():
			continue
		var width := int(map_data.get("width", 0))
		var height := int(map_data.get("height", 0))
		for spawn: Variant in map_data.get("spawn_points", []):
			if not spawn is Dictionary or not MapManager.is_legal_spawn(map_data, _event_cell(spawn)):
				failures.append("map %s has an illegal authored player spawn" % map_id)
		for event: Variant in map_data.get("npc_events", []):
			if not event is Dictionary or not _cell_is_legal(map_data, _event_cell(event)):
				failures.append("map %s has an NPC on an illegal terrain cell" % map_id)
			elif event.get("dialogue", null) == null:
				failures.append("NPC on %s is missing data-driven dialogue" % map_id)
		for event_group: String in ["warp_events", "bg_events", "coord_events"]:
			for event: Variant in map_data.get(event_group, []):
				if not event is Dictionary:
					failures.append("map %s contains a malformed %s event" % [map_id, event_group])
					continue
				var cell := _event_cell(event)
				if cell.x < 0 or cell.y < 0 or cell.x >= width or cell.y >= height:
					failures.append("map %s has an out-of-bounds %s cell" % [map_id, event_group])
		for warp: Variant in map_data.get("warp_events", []):
			if not warp is Dictionary:
				continue
			var target_id := String(warp.get("target_map", ""))
			var target: Dictionary = maps.get(target_id, {})
			if target.is_empty():
				failures.append("map %s warp references missing target map %s" % [map_id, target_id])
				continue
			var target_warp := MapManager.find_warp_spawn(target, StringName(warp.get("target_warp_id", "")))
			if target_warp.is_empty() or not MapManager.is_legal_spawn(target, target_warp.get("cell", Vector2i(-1, -1))):
				failures.append("map %s warp %s does not lead to a legal paired arrival cell" % [map_id, warp.get("id", "")])
			elif not _warp_returns_to(target, map_data, warp):
				failures.append("map %s warp %s has no reciprocal destination" % [map_id, warp.get("id", "")])
		for connection: Variant in map_data.get("connections", []):
			if not connection is Dictionary or not maps.has(String(connection.get("map", ""))):
				failures.append("map %s has a missing edge connection target" % map_id)
				continue
			if not _has_reciprocal_connection(map_data, maps[String(connection["map"])], connection):
				failures.append("map %s has a non-reciprocal edge connection" % map_id)
	var player_home: Dictionary = maps["player_home"]
	var center: Dictionary = maps["center"]
	var mart: Dictionary = maps["mart"]
	var starter: Dictionary = maps["starter_town"]
	var route: Dictionary = maps["route_01"]
	var forest: Dictionary = maps["forest_or_cave"]
	if player_home.get("map_role", "") != "interior" or center.get("map_role", "") != "interior" or mart.get("map_role", "") != "interior" or maps["lab"].get("map_role", "") != "interior":
		failures.append("the four required building scenes should be independent interior maps")
	if starter.get("npc_events", []).is_empty() or starter.get("bg_events", []).is_empty() or maps["market_town"].get("npc_events", []).is_empty():
		failures.append("towns should contain data-driven residents and readable signs")
	if route.get("wild_encounters", []).is_empty() or forest.get("wild_encounters", []).is_empty():
		failures.append("the route and forest should each define encounter zones")
	if MapManager.is_legal_spawn(maps["route_104"], Vector2i(23, 18)):
		failures.append("the Route 104 pond must not be accepted as a legal player spawn")
	if maps["route_104"].get("animation_refs", []).is_empty():
		failures.append("the Route 104 source bundle should retain its water/plant animation metadata")
	var has_jump := false
	for row: Array in forest.get("grid", []):
		for cell: Dictionary in row:
			if String(cell.get("behavior_name", "")).begins_with("MB_JUMP_"):
				has_jump = true
	if not has_jump:
		failures.append("the forest should retain original one-way jump terrain")
	if forest.width != 48 or forest.height != 44 or forest.name != "橙华森林":
		failures.append("Petalburg Woods should retain the imported layout")
	if starter.name != "未白镇" or route.name != "101公路" or maps.market_town.name != "古玫镇":
		failures.append("unexpected early Hoenn place names")
	if starter.connections.size() != 1 or starter.connections[0].direction != "up":
		failures.append("Littleroot should only exit north")
	for row in starter.grid.slice(-2):
		for tile in row:
			if not tile.collision_blocked or int(tile.metatile_id) not in [468, 469, 470, 471, 476, 477]:
				failures.append("southern trees must form an unbroken barrier")


func _check_runtime_travel(failures: Array[String]) -> void:
	var manager := MapManager.new()
	manager.configure_player(&"male", "World Tester")
	root.add_child(manager)
	await process_frame
	var passages := [
		[&"starter_town", Vector2i(10, 0), Vector2i.UP, &"route_01", Vector2i(10, 19)],
		[&"route_01", Vector2i(10, 0), Vector2i.UP, &"market_town", Vector2i(10, 19)],
		[&"market_town", Vector2i(10, 0), Vector2i.UP, &"route_103", Vector2i(10, 21)],
		[&"market_town", Vector2i(0, 10), Vector2i.LEFT, &"route_102", Vector2i(49, 10)],
		[&"route_102", Vector2i(0, 7), Vector2i.LEFT, &"petalburg_city", Vector2i(29, 17)],
		[&"petalburg_city", Vector2i(0, 12), Vector2i.LEFT, &"route_104", Vector2i(39, 62)],
		[&"route_104", Vector2i(10, 39), Vector2i.UP, &"forest_or_cave", Vector2i(16, 37)],
		[&"route_104", Vector2i(10, 29), Vector2i.DOWN, &"forest_or_cave", Vector2i(14, 6)],
		[&"route_104", Vector2i(32, 43), Vector2i.UP, &"forest_or_cave", Vector2i(36, 37)],
	]
	for path: Array in passages:
		if not await manager.open_map_at_cell(path[0], path[1], path[2]):
			failures.append("cannot stand at %s %s" % [path[0], path[1]])
			continue
		var walker := manager.player
		var camera := walker.get_node("MapCamera") as Camera2D
		var start := walker.global_position
		var connected: bool = path[0] != &"route_104"
		if camera.limit_enabled or manager.has_node("TransitionLayer"):
			failures.append("camera limits and black overlay must stay disabled")
		manager.player.try_move(path[2])
		if connected:
			walker.advance(0.025)
			var progress := walker.global_position.distance_to(start)
			if progress <= 0.0 or progress >= 16.0 or not walker.is_moving:
				failures.append("edge step should interpolate without teleporting")
		await _wait_for_map(manager, path[3])
		if manager.current_map_id != path[3] or manager.get_current_cell() != path[4]:
			failures.append("failed crossing %s to %s" % [path[0], path[3]])
			continue
		if connected:
			if manager.player != walker or camera != manager.get_viewport().get_camera_2d():
				failures.append("edge must preserve camera and player")
			if walker.global_position != start + Vector2(path[2]) * 16.0:
				failures.append("seam must measure exactly one tile")
			if not camera.get_screen_center_position().is_equal_approx(walker.global_position):
				failures.append("camera should stay centered after crossing")
		manager.player.try_move(-path[2], true)
		if connected:
			walker.advance(0.025)
			var run_distance := walker.global_position.distance_to(start + Vector2(path[2]) * 16.0)
			if not is_equal_approx(run_distance, walker.run_speed * 0.025):
				failures.append("running should keep full speed across the return seam")
		await _wait_for_map(manager, path[0])
		if manager.current_map_id != path[0] or manager.get_current_cell() != path[1]:
			failures.append("failed return to %s from %s" % [path[0], path[3]])
	await _check_door_pair(manager, &"starter_town", Vector2i(5, 9), &"player_home", Vector2i(8, 7), failures)
	await _check_door_pair(manager, &"starter_town", Vector2i(7, 17), &"lab", Vector2i(6, 11), failures)
	await _check_door_pair(manager, &"market_town", Vector2i(6, 17), &"center", Vector2i(6, 7), failures)
	await _check_door_pair(manager, &"market_town", Vector2i(14, 7), &"mart", Vector2i(3, 6), failures)

	manager.queue_free()
	await create_timer(0.5).timeout


func _check_door_pair(manager: MapManager, exterior_id: StringName, exterior_cell: Vector2i, interior_id: StringName, interior_cell: Vector2i, failures: Array[String]) -> void:
	var exterior := MapCatalog.load_map(exterior_id)
	if not await manager.open_map_at_cell(exterior_id, exterior_cell, Vector2i.UP):
		failures.append("runtime should stand at %s exterior door approach" % exterior_id)
		return
	if manager.player.try_move(Vector2i.UP):
		failures.append("a mapped entrance door should stay logically blocked while activating its warp")
	await _wait_for_map(manager, interior_id)
	if manager.current_map_id != interior_id or manager.get_current_cell() != interior_cell:
		failures.append("door from %s should arrive at the expected legal cell inside %s" % [exterior_id, interior_id])
		return
	manager.player.try_move(Vector2i.DOWN)
	await _wait_for_map(manager, exterior_id)
	if manager.current_map_id != exterior_id or manager.get_current_cell() != exterior_cell:
		failures.append("the %s exit should return to its own exterior porch" % interior_id)
	if not MapManager.is_legal_spawn(exterior, exterior_cell):
		failures.append("the %s return porch must be legally walkable" % exterior_id)


func _wait_for_map(manager: MapManager, wanted: StringName) -> void:
	for _frame in 120:
		if manager.current_map_id == wanted and not manager.is_transitioning():
			await process_frame
			return
		await process_frame


func _warp_returns_to(target: Dictionary, source: Dictionary, source_warp: Dictionary) -> bool:
	var requested_id := String(source_warp.get("target_warp_id", ""))
	for warp: Variant in target.get("warp_events", []):
		if not warp is Dictionary or String(warp.get("id", "")) != requested_id:
			continue
		if String(warp.get("target_map", "")) != String(source.get("id", "")):
			return false
		return not MapManager.find_warp_spawn(source, StringName(warp.get("target_warp_id", ""))).is_empty()
	return false


func _has_reciprocal_connection(source: Dictionary, target: Dictionary, connection: Dictionary) -> bool:
	var reverse: String = {"up": "down", "down": "up", "left": "right", "right": "left"}.get(String(connection.get("direction", "")), "")
	for candidate: Variant in target.get("connections", []):
		if candidate is Dictionary and String(candidate.get("direction", "")) == reverse and String(candidate.get("map", "")) == String(source.get("id", "")):
			return true
	return false


func _cell_is_legal(map_data: Dictionary, cell: Vector2i) -> bool:
	if not MapManager.is_legal_spawn(map_data, cell):
		return false
	var grid: Array = map_data.get("grid", [])
	return not String(grid[cell.y][cell.x].get("behavior_name", "")).contains("DEEP_WATER")


func _event_cell(event: Dictionary) -> Vector2i:
	var data: Dictionary = event.get("cell", {})
	return Vector2i(int(data.get("x", -1)), int(data.get("y", -1)))

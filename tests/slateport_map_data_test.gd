extends SceneTree
const StoryTestLauncher = preload("res://tests/story_test_launcher.gd")
## Logic-only QA for original Slateport and Route 110 geography and arrivals.
## Run: godot --headless --path . --script tests/slateport_map_data_test.gd

const Catalog := preload("res://scripts/maps/map_catalog.gd")
const Game := preload("res://scenes/story/startup.tscn")
const ROUTE := &"route_110"
const STATIONS := [&"route_110_cycling_north", &"route_110_cycling_south"]
const MAPS := [
	ROUTE, STATIONS[0], STATIONS[1], &"slateport_city", &"slateport_center", &"slateport_center_2f",
	&"slateport_mart", &"slateport_name_rater", &"slateport_house", &"slateport_fan_club",
	&"slateport_battle_tent_lobby", &"slateport_harbor", &"slateport_museum_1f", &"slateport_museum_2f",
	&"slateport_shipyard_1f", &"slateport_shipyard_2f",
]
var _failures := 0
var _checked_warps := 0
var _textures := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() != "headless":
		push_error("Run this logic-only check with --headless.")
		quit(2)
		return
	var game := Game.instantiate()
	StoryTestLauncher.prepare(game)
	root.add_child(game)
	StoryTestLauncher.launch_to_story(game)
	var manager := game.get_node("EmeraldWorld") as MapManager
	for _frame in 180:
		if manager.current_map_id == &"starter_town":
			break
		await process_frame
	_check(manager.current_map_id == &"starter_town", "Normal Story startup")
	manager.set_physics_process(false)
	var map_ids := Catalog.list_map_ids()
	var gfx_index := _read_json("res://assets/maps/emerald/characters/index.json")
	var graphics: Dictionary = gfx_index.get("objects", {})
	for id: StringName in MAPS:
		await _review_map(id, map_ids, graphics, manager)
	_check(_checked_warps == 40, "All 40 supported original warps were checked")
	for path: String in _textures:
		_check(ResourceLoader.exists(path) and load(path) is Texture2D, "Load texture: " + path)
	await _review_foot_access(manager)
	game.queue_free()
	await process_frame
	print("Slateport / Route 110: %d maps, %d original warps, %d textures, %d failures." %
		[MAPS.size(), _checked_warps, _textures.size(), _failures])
	quit(0 if _failures == 0 else 1)


func _review_map(id: StringName, map_ids: PackedStringArray, graphics: Dictionary, manager: MapManager) -> void:
	var data := Catalog.load_map(id)
	_check(map_ids.has(String(id)) and not data.is_empty(), "Story map is playable: " + String(id))
	if data.is_empty():
		return
	var src_name := String(data.source_files.map_json).get_base_dir().get_file()
	var original := _read_json("res://assets/maps/emerald/source_maps/" + src_name + ".json")
	_check(not original.is_empty(), "Imported original exists: " + src_name)
	if original.is_empty():
		return
	_check(data.grid == original.grid and data.tilesets == original.tilesets and
		data.animation_refs == original.animation_refs, "Preserve source terrain and art: " + String(id))
	for png: String in data.tilesets.atlas_files.values():
		_require_texture(png)
	for animation: Dictionary in data.animation_refs:
		for frame: Dictionary in animation.frames:
			_require_texture(frame.output)
			for palette_png: String in frame.palette_outputs.values():
				_require_texture(palette_png)
	for npc: Dictionary in data.npc_events:
		var art: Dictionary = graphics.get(npc.graphics_id, {})
		_check(not art.is_empty(), "Original NPC art exists: " + npc.graphics_id)
		if not art.is_empty():
			_require_texture(art.actor_idle)
			_require_texture(art.actor_walk)
	for door: Dictionary in data.warp_events:
		await _review_door(id, door, original, manager)


func _review_door(id: StringName, door: Dictionary, original: Dictionary, manager: MapManager) -> void:
	_checked_warps += 1
	var label := "%s:%s" % [id, door.event_index]
	var matching: Array = original.warp_events.filter(func(w: Dictionary) -> bool: return w.event_index == door.event_index)
	_check(matching.size() == 1, "Door exists in original: " + label)
	if matching.size() != 1:
		return
	var source_door: Dictionary = matching[0]
	var target := Catalog.load_map(door.target_map)
	_check(door.cell == source_door.cell and door.target_warp_id == source_door.target_warp_id and
		target.get("source_id", "") == source_door.target_map, "Original trigger and destination match: " + label)
	var arrival := MapManager.find_warp_spawn(target, door.target_warp_id)
	_check(not arrival.is_empty(), "Reciprocal warp: " + label)
	if arrival.is_empty():
		return
	var from := Vector2i(door.cell.x, door.cell.y)
	var stand := Vector2i(door.arrival_cell.x, door.arrival_cell.y)
	var opened := await manager.open_map_at_cell(id, stand, from - stand)
	_check(opened, "Stand in front of door: " + label)
	if not opened:
		return
	manager._return_stack.clear()
	# Same event call as E at the original door, without replacing the mover.
	_check(manager._event_runtime.interact(), "Interact at original door: " + label)
	await process_frame
	_check(String(manager.current_map_id) == door.target_map and manager.get_current_cell() == arrival.cell,
		"Land via original portal: " + label)
	_check(manager._return_stack.is_empty(), "No fallback return point: " + label)


func _review_foot_access(manager: MapManager) -> void:
	var north := Vector2i(15, 0)
	var south := Vector2i(18, 99)
	for ends: Array in [[north, south], [south, north]]:
		var start: Vector2i = ends[0]
		var finish: Vector2i = ends[1]
		var opened := await manager.open_map_at_cell(ROUTE, start, Vector2i.DOWN)
		_check(opened, "Open Route 110 seam at %s" % start)
		if not opened:
			continue
		var actor := manager.player
		var visited := _walkable_cells(actor, start)
		var by_elevation := {}
		for cell: Vector2i in visited:
			var level := int(actor.map_data.grid[cell.y][cell.x].elevation)
			by_elevation[level] = int(by_elevation.get(level, 0)) + 1
		print("Route 110 foot path %s → %s: %s" % [start, finish, by_elevation])
		_check(visited.has(finish), "Original foot path connects both seams")
		_check(not by_elevation.has(1) and not by_elevation.has(4), "No walking on water or cycling deck")
	for station: StringName in STATIONS:
		var opened := await manager.open_map(station)
		_check(opened, "Enter cycling station from walking side: " + String(station))
		if opened:
			var visited := _walkable_cells(manager.player, manager.player.cell)
			_check(not visited.has(Vector2i(12, 4)), "Foyer does not bypass bicycle gate: " + String(station))


func _walkable_cells(actor: GridActor, start: Vector2i) -> Dictionary:
	var visited := {start: true}
	var pending: Array[Vector2i] = [start]
	while not pending.is_empty():
		var current := pending.pop_back() as Vector2i
		for step in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
			var destination: Vector2i = current + step
			if not visited.has(destination) and actor.can_enter(current, destination):
				visited[destination] = true
				pending.append(destination)
	return visited


func _read_json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _require_texture(path: String) -> void:
	_textures[Catalog.resolve_resource_path(path)] = true


func _check(ok: bool, detail: String) -> void:
	if not ok:
		_failures += 1
		push_error(detail)

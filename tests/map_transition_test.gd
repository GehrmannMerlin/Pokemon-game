extends SceneTree
## Verifies map edge coordinate transforms and reciprocal warp resolution.

const MapManager := preload("res://scripts/maps/map_manager.gd")


func _initialize() -> void:
	var failures: Array[String] = []
	_check_connection_transforms(failures)
	_check_warp_resolution(failures)
	await _check_runtime_map_open(failures)
	if failures.is_empty():
		print("Emerald map transition checks passed.")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)


func _check_connection_transforms(failures: Array[String]) -> void:
	var north := MapManager.connection_target_cell("up", Vector2i(5, 0), Vector2i(6, 8), 2)
	var south := MapManager.connection_target_cell("down", Vector2i(1, 4), Vector2i(6, 8), -1)
	var west := MapManager.connection_target_cell("left", Vector2i(0, 5), Vector2i(6, 8), 1)
	var east := MapManager.connection_target_cell("right", Vector2i(3, 2), Vector2i(6, 8), -1)
	if north != Vector2i(3, 7) or south != Vector2i(2, 0) or west != Vector2i(5, 4) or east != Vector2i(0, 3):
		failures.append("map connection target cells should preserve coordinates with source offsets")
	if MapManager.connection_target_cell("up", Vector2i(1, 0), Vector2i(6, 8), 3) != Vector2i(-2, 7):
		failures.append("invalid offset should remain out of bounds for the map manager to reject")


func _check_warp_resolution(failures: Array[String]) -> void:
	var target_map := {
		"id": "player_home",
		"width": 8,
		"height": 6,
		"warp_events": [
			{"id": "door_from_town", "cell": {"x": 4, "y": 4}, "facing": "up"},
			{"id": "door_from_room", "cell": {"x": 4, "y": 1}, "facing": "down"},
		],
	}
	var resolved := MapManager.find_warp_spawn(target_map, &"door_from_town")
	if resolved.get("cell", Vector2i(-1, -1)) != Vector2i(4, 4) or resolved.get("facing", Vector2i.ZERO) != Vector2i.UP:
		failures.append("warp destination should resolve to its reciprocal door cell and facing")
	if not MapManager.find_warp_spawn(target_map, &"missing_door").is_empty():
		failures.append("unknown destination warp should not select an unrelated spawn")


func _check_runtime_map_open(failures: Array[String]) -> void:
	var manager := MapManager.new()
	var started: Array[bool] = []
	var finished: Array[StringName] = []
	manager.transition_started.connect(func(_from_map: StringName, _to_map: StringName) -> void: started.append(true))
	manager.transition_finished.connect(func(map_id: StringName) -> void: finished.append(map_id))
	manager.configure_player(&"male", "Map Tester")
	root.add_child(manager)
	await process_frame
	var opened: bool = await manager.open_map(&"starter_town", &"town_arrival", Vector2i.DOWN)
	if not opened:
		failures.append("MapManager should load an authored Emerald map and its TileSet")
	elif manager.current_map_id != &"starter_town" or manager.player == null or manager.get_current_cell() != Vector2i(10, 16):
		failures.append("MapManager should preserve selected map ID and explicit spawn cell")
	if started.size() != 1 or finished != [&"starter_town"] or manager.is_transitioning():
		failures.append("map transition should emit start/finish signals around the map change and finish in an idle state")
	var unknown_spawn_opened: bool = await manager.open_map(&"starter_town", &"missing_spawn", Vector2i.DOWN)
	if unknown_spawn_opened or started.size() != 1:
		failures.append("unknown named spawn IDs must be rejected without silently choosing another legal cell")
	manager.queue_free()
	await process_frame

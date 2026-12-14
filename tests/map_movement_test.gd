extends SceneTree
## Verifies grid movement against logical map properties rather than tile pixels.

const GridActor := preload("res://scenes/story/grid_actor.gd")
const MAP_SIZE := Vector2i(6, 6)


func _initialize() -> void:
	var failures: Array[String] = []
	var map_data := _make_map()
	var actor := GridActor.new()
	actor.name = "Player"
	root.add_child(actor)
	if not actor.configure(map_data, Vector2i(2, 2), Vector2i.DOWN, &"male"):
		failures.append("GridActor should accept a legal player spawn")
	else:
		var idle_texture: Texture2D = actor._idle
		var walk_texture: Texture2D = actor._walk
		if idle_texture == null or walk_texture == null or idle_texture.get_width() != 1024 or idle_texture.get_height() != 512:
			failures.append("player animation frames should load from the imported 128px Emerald actor atlas")
		_check_directions_and_smoothing(actor, failures)
		_check_logical_blockers(actor, map_data, failures)
		await _check_entity_collision(actor, map_data, failures)
		_check_elevation_and_one_way_jump(actor, map_data, failures)
		_check_grass_cover(actor, failures)
	actor.queue_free()
	await process_frame
	if failures.is_empty():
		print("Emerald grid movement checks passed.")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)


func _check_directions_and_smoothing(actor: Node, failures: Array[String]) -> void:
	for direction in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		var from: Vector2i = actor.cell
		var target: Vector2i = from + Vector2i(direction)
		if not actor.try_move(direction, false):
			failures.append("walk input should begin a valid move in direction %s" % direction)
			return
		actor.advance(0.04)
		if actor.cell != from or actor.position.distance_to(actor.cell_to_world(from)) <= 0.1:
			failures.append("tile movement should interpolate smoothly before cell commitment")
			return
		actor.advance(0.3)
		if actor.cell != target or actor.position.distance_to(actor.cell_to_world(target)) > 0.1:
			failures.append("walk should finish at the adjacent grid cell")
			return
	var run_start: Vector2i = actor.cell
	if not actor.try_move(Vector2i.UP, true):
		failures.append("run input should begin a valid move")
		return
	actor.advance(0.04)
	var run_distance: float = actor.position.distance_to(actor.cell_to_world(run_start))
	if run_distance <= 7.0 or run_distance >= 16.0:
		failures.append("run should move farther than walking in the same elapsed time without skipping a cell")
	actor.advance(0.3)


func _check_logical_blockers(actor: Node, map_data: Dictionary, failures: Array[String]) -> void:
	var current: Vector2i = actor.cell
	var blocked_cell := current + Vector2i.RIGHT
	_set_cell(map_data, blocked_cell, 1, 3, "MB_NORMAL")
	actor.set_map_data(map_data)
	if actor.try_move(Vector2i.RIGHT):
		failures.append("a nonzero map collision value must block movement")
	_set_cell(map_data, blocked_cell, 0, 3, "MB_DEEP_WATER")
	actor.set_map_data(map_data)
	if actor.try_move(Vector2i.RIGHT):
		failures.append("deep water must block an actor without surf capability")
	if not GridActor.is_water_behavior("MB_POND_WATER") or not GridActor.is_water_behavior("MB_OCEAN_WATER"):
		failures.append("all Emerald water behavior families should share the spawn and movement restriction")
	_set_cell(map_data, blocked_cell, 0, 3, "MB_NORMAL")
	actor.set_occupied_cells({blocked_cell: true})
	if actor.try_move(Vector2i.RIGHT):
		failures.append("occupied NPC/entity cells must block movement")
	actor.set_occupied_cells({})
	if actor.can_enter(actor.cell, Vector2i(-1, actor.cell.y)):
		failures.append("movement must stop at the map boundary")


func _check_elevation_and_one_way_jump(actor: Node, map_data: Dictionary, failures: Array[String]) -> void:
	var from: Vector2i = actor.cell
	var target := from + Vector2i.DOWN
	_set_cell(map_data, target, 0, 4, "MB_NORMAL")
	actor.set_map_data(map_data)
	if actor.can_enter(from, target):
		failures.append("a normal step must reject an incompatible elevation")
	_set_cell(map_data, target, 0, 15, "MB_NORMAL")
	actor.set_map_data(map_data)
	if not actor.can_enter(from, target):
		failures.append("multi-level elevation should allow a connecting step")
	var jump_cell := from + Vector2i.UP
	_set_cell(map_data, jump_cell, 1, 0, "MB_JUMP_NORTH")
	actor.set_map_data(map_data)
	if not actor.can_enter(from, jump_cell):
		failures.append("a collision-marked ledge should allow movement in its declared jump direction")
	_set_cell(map_data, jump_cell, 1, 0, "MB_JUMP_SOUTH")
	actor.set_map_data(map_data)
	if actor.can_enter(from, jump_cell):
		failures.append("a collision-marked ledge should reject movement against its jump direction")


func _check_entity_collision(actor: GridActor, map_data: Dictionary, failures: Array[String]) -> void:
	var target_cell: Vector2i = actor.cell + Vector2i.RIGHT
	var npc := GridActor.new()
	npc.name = "TestNpc"
	root.add_child(npc)
	if not npc.configure_entity(map_data, target_cell, Vector2i.DOWN, actor._idle, actor._walk):
		failures.append("NPC actors should use the shared grid entity configuration")
	elif actor.try_move(Vector2i.RIGHT):
		failures.append("a live NPC actor should reserve its cell and block player movement")
	npc.queue_free()
	await process_frame


func _make_map() -> Dictionary:
	var rows: Array = []
	for y in MAP_SIZE.y:
		var row: Array = []
		for x in MAP_SIZE.x:
			row.append({"collision": 0, "elevation": 3, "behavior": 0, "behavior_name": "MB_NORMAL"})
		rows.append(row)
	return {"id": "MovementFixture", "width": MAP_SIZE.x, "height": MAP_SIZE.y, "metatile_size": 16, "grid": rows}


func _set_cell(map_data: Dictionary, cell: Vector2i, collision: int, elevation: int, behavior_name: String) -> void:
	map_data.grid[cell.y][cell.x] = {
		"collision": collision,
		"elevation": elevation,
		"behavior": 0,
		"behavior_name": behavior_name,
	}


func _check_grass_cover(actor: GridActor, failures: Array[String]) -> void:
	var data := _make_map()
	_set_cell(data, Vector2i(3, 2), 0, 3, "MB_TALL_GRASS")
	actor.set_map_data(data)
	actor.snap_to_cell(Vector2i(2, 2), Vector2i.RIGHT)
	if actor._sprite.material != null or not actor.try_move(Vector2i.RIGHT):
		failures.append("ordinary ground should leave the full actor visible")
		return
	actor.advance(8.0 / actor.walk_speed)
	var mat := actor._sprite.material as ShaderMaterial
	if mat == null or not is_equal_approx(float(mat.get_shader_parameter("progress")), 0.5):
		failures.append("cover must follow the step into grass")
		return
	actor.advance(1.0)
	for direction in GridActor.FACINGS:
		actor.set_facing(direction)
		var height := float(mat.get_shader_parameter("height_from"))
		if actor._sprite.material != mat or height < 4.0 or height > 6.0:
			failures.append("grass should cover legs only in every facing")
	if not actor.try_move(Vector2i.LEFT, true):
		failures.append("grass must allow a running exit")
	actor.advance(1.0)
	if actor._sprite.material != null:
		failures.append("grass cover must clear when the actor leaves the patch")

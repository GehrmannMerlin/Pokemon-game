extends SceneTree
const StoryTestLauncher = preload("res://tests/story_test_launcher.gd")
## Real map events: three outdoor maps share a camera, four doors round-trip,
## and the Pokémon Center's stair event works both ways.
const MapManager := preload("res://scripts/maps/map_manager.gd")
const Startup := preload("res://scenes/story/startup.tscn")
const TOWN := &"starter_town"
const ROUTE := &"route_01"
const OLDALE := &"market_town"
const INTERIOR := "res://scenes/story/oldale_interior.gd"
const EXTERIOR := "res://scenes/story/oldale_town.gd"
var game: Node
var manager: Node
var failures: Array[String] = []
var capture := ""
var graphical := DisplayServer.get_name() != "headless"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		capture = OS.get_cmdline_user_args()[0]
	game = Startup.instantiate()
	StoryTestLauncher.prepare(game)
	root.add_child(game)
	StoryTestLauncher.launch_to_story(game)
	manager = game.get_node("EmeraldWorld")
	await _wait_map(TOWN)
	if manager.current_map_id != TOWN:
		quit(1)
		return
	manager.set_physics_process(false)
	await _walk_edge(Vector2i(10, 0), Vector2i.UP, ROUTE, Vector2i(10, 19))
	await _walk_edge(Vector2i(9, 0), Vector2i.UP, OLDALE, Vector2i(9, 19))
	await _walk_edge(Vector2i(9, 19), Vector2i.DOWN, ROUTE, Vector2i(9, 0))
	await _walk_edge(Vector2i(10, 0), Vector2i.UP, OLDALE, Vector2i(10, 19))
	if graphical:
		var view: CanvasLayer = manager._town_scene
		var oldale := view.get("linked_oldale") as CanvasLayer if view != null else null
		_check(oldale != null and oldale.get_script().resource_path == EXTERIOR,
			"Oldale uses its own live 3D terrain")
		if oldale != null:
			_check(oldale.camera == view.camera and oldale.world == view.world, "One camera and world across all three maps")
	for pos in [[Vector2i(10, 12), "town-south"], [Vector2i(10, 7), "town-north"], [Vector2i(14, 10), "town-mart"], [Vector2i(8, 15), "town-center"]]:
		manager.player.snap_to_cell(pos[0], Vector2i.UP)
		await _shot(pos[1])
	# Door tiles block walking and dispatch the authored MapEvents warp.
	await _door(Vector2i(5, 8), &"oldale_house_1", Vector2i(3, 7), "house-1")
	await _door(Vector2i(15, 17), &"oldale_house_2", Vector2i(3, 6), "house-2")
	await _door(Vector2i(14, 7), &"mart", Vector2i(3, 6), "mart")
	await _enter(Vector2i(6, 17), &"center", Vector2i(6, 7))
	if manager.current_map_id == &"center":
		await _shot("center-1f")
		manager.player.snap_to_cell(Vector2i(1, 7), Vector2i.UP)
		_step(Vector2i.UP)
		await _wait_map(&"oldale_center_2f")
		_check(manager.get_current_cell() == Vector2i(1, 7), "Stairs arrive next to the 2F trigger")
		_check_interior()
		if manager.current_map_id == &"oldale_center_2f":
			await _shot("center-2f")
			_step(Vector2i.UP)
			await _wait_map(&"center")
			_check(manager.get_current_cell() == Vector2i(1, 7), "Stairs return next to the 1F trigger")
		if manager.current_map_id == &"center":
			# Check interaction with an existing walk-up NPC and leave via actual floor mat.
			manager.player.snap_to_cell(Vector2i(10, 7), Vector2i.UP)
			_check(manager._event_runtime.interact(), "Center NPC keeps its original dialogue")
			manager.player.snap_to_cell(Vector2i(6, 7), Vector2i.DOWN)
			_step(Vector2i.DOWN)
			await _wait_map(OLDALE)
			_check(manager.get_current_cell() == Vector2i(6, 17), "Center exit returns to its own porch")
	if manager.current_map_id == OLDALE:
		await _walk_edge(Vector2i(10, 19), Vector2i.DOWN, ROUTE, Vector2i(10, 0))
		await _walk_edge(Vector2i(10, 19), Vector2i.DOWN, TOWN, Vector2i(10, 0))
	game.queue_free()
	await process_frame
	# A fresh manager restores a save in Oldale, where the connected
	# world starts at a different 2D origin than the normal title flow.
	manager = MapManager.new()
	root.add_child(manager)
	manager.set_physics_process(false)
	if await manager.open_map_at_cell(OLDALE, Vector2i(10, 19), Vector2i.DOWN):
		await _walk_edge(Vector2i(10, 19), Vector2i.DOWN, ROUTE, Vector2i(10, 0))
	else:
		_check(false, "A saved cell in Oldale opens directly")
	manager.queue_free()
	await process_frame
	var result := failures.size()
	for msg in failures:
		push_error(msg)
	print("Oldale story: %d failures (%s)" % [result, DisplayServer.get_name()])
	quit(0 if result == 0 else 1)

func _walk_edge(source: Vector2i, direction: Vector2i, destination: StringName, landing: Vector2i) -> void:
	var hero: Node2D = manager.player
	hero.set_process(false)
	hero.snap_to_cell(source, direction)
	await process_frame
	await process_frame
	var old_scene: CanvasLayer = manager._town_scene
	var old_camera: Camera3D = old_scene.get("camera") as Camera3D if old_scene != null else null
	var old_body: Node3D = old_scene.actors.get(hero) if old_camera != null else null
	var pixel := old_camera.unproject_position(old_body.global_position) if old_body != null else Vector2.ZERO
	var starting: Vector2 = hero.global_position
	_check(hero.try_move(direction), "Walk through the map edge to %s" % destination)
	for i in range(1, 9):
		hero.advance(2.0 / hero.walk_speed if i < 8 else 1.0)
		await process_frame
		var current: CanvasLayer = manager._town_scene
		if graphical:
			var same: bool = current != null and current == old_scene and current.camera == old_camera and current.actors.get(hero) == old_body
			_check(same, "No camera, viewport or hero mesh swap on edge to %s" % destination)
			_check(manager._view_hold_layer == null or not manager._view_hold_layer.visible, "No hold frame on edge to %s" % destination)
			if same and is_instance_valid(old_body):
				_check(old_camera.unproject_position(old_body.global_position).distance_to(pixel) < .01,
					"Hero remains screen-anchored on edge to %s" % destination)
		_check(hero.global_position.is_equal_approx(starting + Vector2(direction) * (2.0 * i)),
			"Global walk remains continuous to %s" % destination)
	_check(manager.current_map_id == destination and manager.get_current_cell() == landing,
		"Correct edge landing in %s" % destination)
	hero.set_process(true)

func _enter(porch: Vector2i, interior: StringName, landing: Vector2i) -> void:
	if manager.current_map_id != OLDALE:
		# Continue the remaining door checks after an individual failure.
		await manager.open_map_at_cell(OLDALE, porch, Vector2i.UP)
	manager.player.snap_to_cell(porch, Vector2i.UP)
	_check(not manager.player.try_move(Vector2i.UP), "%s retains its authored blocked entrance" % interior)
	await _wait_map(interior)
	_check(manager.get_current_cell() == landing, "%s lands inside, not on its return trigger" % interior)
	_check_interior()

func _door(porch: Vector2i, interior: StringName, landing: Vector2i, label: String) -> void:
	await _enter(porch, interior, landing)
	if manager.current_map_id != interior:
		return
	await _shot(label)
	_step(Vector2i.DOWN)
	await _wait_map(OLDALE)
	_check(manager.get_current_cell() == porch, "%s returns to its own porch" % interior)

func _step(direction: Vector2i) -> void:
	var walker: Node = manager.player
	if walker.try_move(direction) and is_instance_valid(walker):
		walker.advance(1.0)

func _check_interior() -> void:
	if graphical:
		var view: CanvasLayer = manager._town_scene
		_check(view != null and view.get_script().resource_path == INTERIOR,
			"Indoor 3D renderer loaded in %s" % manager.current_map_id)

func _wait_map(id: StringName) -> void:
	for _i in 24:
		if manager.current_map_id == id and not manager.is_transitioning():
			await process_frame
			await process_frame
			return
		await process_frame
	_check(false, "Expected %s, found %s" % [id, manager.current_map_id])

func _shot(id: String) -> void:
	if not graphical or capture.is_empty():
		return
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(capture.path_join(id + ".png")) == OK,
		"Captured scene: " + id)

func _check(condition: bool, msg: String) -> void:
	if not condition and not failures.has(msg):
		failures.append(msg)

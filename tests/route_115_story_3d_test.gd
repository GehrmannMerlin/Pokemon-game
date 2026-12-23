extends SceneTree
const StoryTestLauncher = preload("res://tests/story_test_launcher.gd")
## Walk the native Story grid across the Rustboro / Route 115 seam and back.
const Game := preload("res://scenes/story/startup.tscn")
const Maps := preload("res://scripts/maps/map_catalog.gd")
const CITY := &"rustboro_city"
const ROUTE := &"route_115"
var manager: MapManager
var failures: Array[String] = []
var graphical := DisplayServer.get_name() != "headless"
var capture_dir := ""

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		capture_dir = OS.get_cmdline_user_args()[0]
	var city := Maps.load_map(CITY)
	var route := Maps.load_map(ROUTE)
	if route.is_empty() or city.is_empty():
		_check(false, "Both original maps are in the runtime catalog")
		_finish()
		return
	var allowed: Array[int] = []
	for x in range(40):
		if MapManager.is_legal_spawn(city, Vector2i(x, 0)) and MapManager.is_legal_spawn(route, Vector2i(x, 79)):
			allowed.append(x)
	_check(allowed == [19, 20, 21, 22, 23], "Only the original five road rows admit passage")
	var game := Game.instantiate()
	StoryTestLauncher.prepare(game)
	root.add_child(game)
	StoryTestLauncher.launch_to_story(game)
	manager = game.get_node("EmeraldWorld") as MapManager
	for _frame in 140:
		if manager.current_map_id == &"starter_town":
			break
		await process_frame
	_check(manager.current_map_id == &"starter_town", "Enter the normal Story mode")
	manager.set_physics_process(false)
	if not await manager.open_map_at_cell(CITY, Vector2i(21, 0), Vector2i.UP):
		_check(false, "Reach north side of Rustboro")
		_finish()
		return
	await process_frame
	await process_frame
	if graphical:
		var stage := manager._town_scene
		_check(stage != null and stage.presents_map(ROUTE), "One 3D stage mounts Route 115")
		if stage != null and stage.presents_map(ROUTE):
			_check(stage.linked_route_115.get_script().resource_path.ends_with("route_115_view.gd"), "The real route model, not 2D fallback, is mounted")
			var offset: Vector3 = stage.linked_route_115.terrain.position - stage.linked_rustboro.terrain.position
			_check(offset == Vector3(0, 0, -80), "Both maps share the original 80-tile zero-offset seam")
	await _shot("01-rustboro-north")
	await _edge(Vector2i.UP, ROUTE, Vector2i(21, 79))
	await _shot("02-route115-south")
	if manager.current_map_id == ROUTE:
		await _edge(Vector2i.DOWN, CITY, Vector2i(21, 0))
	if graphical and not capture_dir.is_empty():
		if manager.current_map_id == CITY:
			await _edge(Vector2i.UP, ROUTE, Vector2i(21, 79))
		for spec in [[Vector2i(17, 67), "03-coast"], [Vector2i(27, 40), "04-meteor-mouth"], [Vector2i(13, 18), "05-north-shelf"]]:
			# Debug capture only: move the existing actor on the same stage,
			# without rebuilding the entire connected region for each shot.
			var positioned: bool = manager.current_map_id == ROUTE and manager.player.snap_to_cell(spec[0], Vector2i.RIGHT)
			_check(positioned, "Legal capture cell " + spec[1])
			if positioned:
				await _shot(spec[1])
	game.queue_free()
	await process_frame
	_finish()

func _edge(dir: Vector2i, target: StringName, target_cell: Vector2i) -> void:
	var player := manager.player
	player.set_process(false)
	var stage := manager._town_scene
	var camera: Camera3D = stage.camera if stage != null else null
	var body: Node3D = stage.actors.get(player) if stage != null else null
	var screen := camera.unproject_position(body.global_position) if body != null else Vector2.ZERO
	var origin := player.global_position
	_check(player.try_move(dir), "Start edge step toward %s" % target)
	for i in range(1, 9):
		player.advance(2.0 / player.walk_speed if i < 8 else 1.0)
		await process_frame
		_check(player.global_position.is_equal_approx(origin + Vector2(dir) * i * 2.0), "No displacement jump toward %s" % target)
		if graphical:
			var continuous: bool = is_instance_valid(body) and manager._town_scene == stage and stage.camera == camera and stage.actors.get(player) == body
			_check(continuous, "Same camera and player proxy toward %s" % target)
			if continuous:
				_check(camera.unproject_position(body.global_position).distance_to(screen) < .02, "Player stays centered toward %s" % target)
			_check(manager._view_hold_layer == null or not manager._view_hold_layer.visible, "No frame hold during edge step toward %s" % target)
	_check(manager.current_map_id == target and player.cell == target_cell, "Maps agree on edge landing %s %s" % [target, target_cell])
	player.set_process(true)

func _shot(name: String) -> void:
	if not graphical or capture_dir.is_empty():
		return
	# Defer capture until the live SubViewport is actually rendered.
	for _frame in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(capture_dir.path_join(name + ".png")) == OK, "Capture " + name)

func _check(ok: bool, detail: String) -> void:
	if not ok and not failures.has(detail):
		failures.append(detail)

func _finish() -> void:
	for detail in failures:
		push_error(detail)
	print("Rustboro–Route115: %d failures (%s)." % [failures.size(), DisplayServer.get_name()])
	quit(0 if failures.is_empty() else 1)

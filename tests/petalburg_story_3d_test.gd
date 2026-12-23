extends SceneTree
const StoryTestLauncher = preload("res://tests/story_test_launcher.gd")
## Normal title, real walking edges, six porch exits, Center stairs and
## interior Gym warps. Run with a display for camera/frame identity.
const Game := preload("res://scenes/story/startup.tscn")
const Manager := preload("res://scripts/maps/map_manager.gd")
const Maps := preload("res://scripts/maps/map_catalog.gd")
const OLDALE := &"market_town"
const CITY := &"petalburg_city"
const INNER := "res://scenes/story/petalburg_interior.gd"
var failures: Array[String] = []
var graphical := DisplayServer.get_name() != "headless"
var capture := ""
var manager: Node

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		capture = OS.get_cmdline_user_args()[0]
	var game := Game.instantiate()
	StoryTestLauncher.prepare(game)
	root.add_child(game)
	StoryTestLauncher.launch_to_story(game)
	manager = game.get_node("EmeraldWorld")
	await _wait(&"starter_town")
	manager.set_physics_process(false)
	await _edge(Vector2i(10,0),Vector2i.UP,&"route_01",Vector2i(10,19))
	await _edge(Vector2i(10,0),Vector2i.UP,OLDALE,Vector2i(10,19))
	await _edge(Vector2i(9,0),Vector2i.UP,&"route_103",Vector2i(9,21))
	await _shot("103-entry")
	manager.player.snap_to_cell(Vector2i(21,10),Vector2i.RIGHT)
	await _shot("103-shore")
	manager.player.snap_to_cell(Vector2i(55,11),Vector2i.LEFT)
	await _shot("103-east")
	await _edge(Vector2i(10,21),Vector2i.DOWN,OLDALE,Vector2i(10,0))
	await _edge(Vector2i(0,10),Vector2i.LEFT,&"route_102",Vector2i(49,10))
	await _shot("102-entry")
	manager.player.snap_to_cell(Vector2i(25,9),Vector2i.LEFT)
	await _shot("102-mid")
	manager.player.snap_to_cell(Vector2i(43,10),Vector2i.UP)
	await _shot("102-pond")
	await _edge(Vector2i(49,11),Vector2i.RIGHT,OLDALE,Vector2i(0,11))
	await _edge(Vector2i(0,10),Vector2i.LEFT,&"route_102",Vector2i(49,10))
	await _edge(Vector2i(0,8),Vector2i.LEFT,CITY,Vector2i(29,18))
	await _shot("city-entry")
	for item in [[Vector2i(14,12), "city-gym"],[Vector2i(18,20), "city-main"],[Vector2i(8,22), "city-lake"]]:
		manager.player.snap_to_cell(item[0],Vector2i.UP)
		await _shot(item[1])
	await _edge(Vector2i(29,18),Vector2i.RIGHT,&"route_102",Vector2i(0,8))
	await _edge(Vector2i(0,8),Vector2i.LEFT,CITY,Vector2i(29,18))
	for item in [
		[Vector2i(10,20),&"petalburg_house_1",Vector2i(3,7),"house-1"],
		[Vector2i(7,6),&"petalburg_wally_house",Vector2i(3,6),"wally-home"],
		[Vector2i(20,25),&"petalburg_house_2",Vector2i(3,6),"house-2"],
		[Vector2i(25,13),&"petalburg_mart",Vector2i(3,6),"mart"],
		[Vector2i(20,17),&"petalburg_center",Vector2i(6,7),"center-1f"],
		[Vector2i(15,9),&"petalburg_gym",Vector2i(4,110),"gym-lobby"],
	]:
		await _door(item[0], item[1], item[2],item[3])
	_validate_gym_landings()
	game.queue_free()
	await process_frame
	for msg in failures:
		push_error(msg)
	print("Early maps story integration: %d failures (%s)." % [failures.size(), DisplayServer.get_name()])
	quit(0 if failures.is_empty() else 1)

func _edge(at: Vector2i, dir: Vector2i, destination: StringName, arrival: Vector2i) -> void:
	var hero: Node2D = manager.player
	if hero == null:
		_check(false, "No player before edge to " + destination)
		return
	hero.set_process(false)
	hero.snap_to_cell(at,dir)
	await process_frame
	await process_frame
	var anchor := hero.global_position
	var view: CanvasLayer = manager._town_scene
	var camera: Camera3D = view.get("camera") as Camera3D if view != null else null
	var body: Node3D = view.actors.get(hero) if camera != null else null
	var pixel := camera.unproject_position(body.global_position) if body != null else Vector2.ZERO
	_check(hero.try_move(dir), "Step toward " + destination)
	for i in range(1,9):
		hero.advance(2.0 / hero.walk_speed if i < 8 else 1.0)
		await process_frame
		_check(hero.global_position.is_equal_approx(anchor + Vector2(dir) * i * 2),"No displacement jump toward " + destination)
		if graphical:
			var current: CanvasLayer = manager._town_scene
			var same: bool = current != null and current == view and current.camera == camera and current.actors.get(hero) == body
			_check(same, "Retain camera, viewport and hero mesh toward " + destination)
			_check(manager._view_hold_layer == null or not manager._view_hold_layer.visible,"No screenshot hold toward " + destination)
			if same and is_instance_valid(body):
				_check(camera.unproject_position(body.global_position).distance_to(pixel) < .01, "Hero remains anchored toward " + destination)
	_check(manager.current_map_id == destination and manager.get_current_cell() == arrival, "Correct landing in " + destination)
	hero.set_process(true)

func _door(porch: Vector2i, id: StringName, arrival: Vector2i, label: String) -> void:
	if manager.current_map_id != CITY:
		await manager.open_map_at_cell(CITY,porch,Vector2i.UP)
	manager.player.snap_to_cell(porch,Vector2i.UP)
	_step(Vector2i.UP)
	await _wait(id)
	_check(manager.get_current_cell() == arrival, "Door lands inside " + id)
	if manager.current_map_id != id:
		return
	_verify_interior()
	await _shot(label)
	if id == &"petalburg_center":
		manager.player.snap_to_cell(Vector2i(1,7),Vector2i.UP)
		_step(Vector2i.UP)
		await _wait(&"petalburg_center_2f")
		_verify_interior()
		_check(manager.get_current_cell() == Vector2i(1,7),"Upper stairs clear the trigger")
		await _shot("center-2f")
		if manager.current_map_id == &"petalburg_center_2f":
			_step(Vector2i.UP)
			await _wait(id)
		manager.player.snap_to_cell(arrival,Vector2i.DOWN)
	elif id == &"petalburg_gym":
		manager.player.snap_to_cell(Vector2i(1,106),Vector2i.UP)
		_step(Vector2i.UP)
		await process_frame
		_check(manager.get_current_cell() == Vector2i(7,84), "Gym authentic left-door path")
		await _shot("gym-room")
		if manager.get_current_cell() == Vector2i(7,84):
			_step(Vector2i.DOWN)
			await process_frame
			_check(manager.get_current_cell() == Vector2i(1,106), "Gym authentic room exit back to lobby")
		manager.player.snap_to_cell(Vector2i(5,110),Vector2i.DOWN)
	_step(Vector2i.DOWN)
	await _wait(CITY)
	_check(manager.get_current_cell() == porch, "Return to the proper porch from " + id)

func _validate_gym_landings() -> void:
	var gym := Maps.load_map(&"petalburg_gym")
	for warp: Dictionary in gym.warp_events:
		if warp.target_map != "petalburg_gym":
			continue
		var dest := Manager.find_warp_spawn(gym,StringName(warp.target_warp_id))
		_check(not dest.is_empty() and Manager.is_legal_spawn(gym,dest.get("cell",Vector2i(-1,-1))),
			"Original Gym warp %s has a legal destination" % warp.id)

func _verify_interior() -> void:
	if graphical:
		var scene: CanvasLayer = manager._town_scene
		_check(scene != null and scene.get_script().resource_path == INNER,"Actual 3D room active: " + manager.current_map_id)

func _step(dir: Vector2i) -> void:
	var walker: Node = manager.player
	if walker.try_move(dir) and is_instance_valid(walker):
		walker.advance(1.0)

func _wait(id: StringName) -> void:
	for i in 22:
		if manager.current_map_id == id and not manager.is_transitioning():
			await process_frame
			await process_frame
			return
		await process_frame
	_check(false,"Expected %s, found %s" % [id,manager.current_map_id])

func _shot(label: String) -> void:
	if not graphical or capture.is_empty():
		return
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(capture.path_join(label + ".png")) == OK,"Capture " + label)

func _check(ok: bool, msg: String) -> void:
	if not ok and not failures.has(msg):
		failures.append(msg)

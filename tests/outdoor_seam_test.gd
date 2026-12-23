extends SceneTree
const StoryTestLauncher = preload("res://tests/story_test_launcher.gd")
## Start from the real title and move through both lanes in both directions.
## Run with a display to also assert camera projection and live viewport identity.

const Startup := preload("res://scenes/story/startup.tscn")
const TOWN := &"starter_town"
const ROUTE := &"route_01"
var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game := Startup.instantiate()
	StoryTestLauncher.prepare(game)
	root.add_child(game)
	StoryTestLauncher.launch_to_story(game)
	var manager := game.get_node("EmeraldWorld")
	for i in 180:
		if manager.current_map_id == TOWN and not manager.is_transitioning():
			break
		await process_frame
	if manager.current_map_id != TOWN or manager.player == null:
		push_error("Could not start story at Littleroot")
		quit(1)
		return
	manager.set_physics_process(false)
	var hero: Node2D = manager.player
	hero.set_process(false)
	for x in [10, 11]:
		_check(hero.snap_to_cell(Vector2i(x, 0), Vector2i.UP), "Approach town edge")
		await process_frame
		await process_frame
		await _cross(manager, Vector2i.UP, ROUTE, Vector2i(x, 19))
		await _cross(manager, Vector2i.DOWN, TOWN, Vector2i(x, 0))
	_check(manager.player == hero, "Keep one GridActor through both crossings")
	game.queue_free()
	await process_frame
	for failure in failures:
		push_error(failure)
	print("Outdoor seam: four crossings, %d failures (%s)." % [failures.size(), DisplayServer.get_name()])
	quit(0 if failures.is_empty() else 1)


func _cross(manager: Node, direction: Vector2i, destination: StringName, landing: Vector2i) -> void:
	var hero: Node2D = manager.player
	var start := hero.global_position
	var scene: CanvasLayer = manager._town_scene
	var graphical := DisplayServer.get_name() != "headless"
	var world_id: int = scene.world.get_instance_id() if graphical else 0
	var camera_id: int = scene.camera.get_instance_id() if graphical else 0
	var actor_id: int = scene.actors[hero].get_instance_id() if graphical else 0
	var origin: Vector2 = manager._views[TOWN].position
	var anchor: Vector2
	if graphical:
		anchor = scene.camera.unproject_position(scene.actors[hero].global_position)
	_check(hero.try_move(direction), "Step across the edge")
	for frame in range(1, 9):
		hero.advance(2.0 / hero.walk_speed if frame < 8 else 1.0)
		await process_frame
		var expected := start + Vector2(direction) * 2.0 * frame
		_check(hero.global_position.is_equal_approx(expected), "One continuous global grid step")
		if graphical:
			var view: CanvasLayer = manager._town_scene
			_check(view.visible and view.world.get_instance_id() == world_id, "No viewport swap")
			_check(view.camera.get_instance_id() == camera_id, "No camera swap")
			_check(manager._view_hold_layer == null or not manager._view_hold_layer.visible, "No screenshot hold")
			var body: Node3D = view.actors[hero]
			_check(body.visible and body.get_instance_id() == actor_id, "No duplicate or missing hero")
			var focus := (expected - origin) / 16.0
			_check(body.global_position.is_equal_approx(Vector3(focus.x, 0, focus.y)), "3D tracks the connected grid")
			_check(view.camera.unproject_position(body.global_position).distance_to(anchor) < 0.01, "Keep hero anchored within 0.01 px")
	_check(manager.current_map_id == destination and manager.get_current_cell() == landing, "Correct destination and landing")
	_check(not manager.is_transitioning() and not hero.is_moving, "Edge step settled")


func _check(ok: bool, message: String) -> void:
	if not ok and not failures.has(message):
		failures.append(message)

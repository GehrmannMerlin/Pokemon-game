extends SceneTree
## Verifies the 2.5D story presentation keeps the 2D gameplay layer intact.

const MapManager = preload("res://scripts/maps/map_manager.gd")
const MapCatalog = preload("res://scripts/maps/map_catalog.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var manager := MapManager.new()
	manager.configure_player(&"male", "透视检查")
	root.add_child(manager)
	await process_frame
	var opened: bool = await manager.open_map(&"starter_town", &"town_arrival")
	_check(opened and manager.current_map_id == &"starter_town", "The starter town opens in the story manager.")
	if not opened:
		_finish()
		return
	for _frame in 6:
		await process_frame
	var perspective = manager.get("_perspective")
	_check(perspective != null, "The story perspective layer is created.")
	if perspective == null:
		_finish()
		return
	var player = manager.player
	_check(perspective.get("_camera") != null and perspective._camera.current,
		"The 3D story camera becomes active.")
	_check(manager.get_viewport().get_camera_2d() == player.get_node("MapCamera"),
		"The original Camera2D remains available for map logic and camera tests.")
	_check(manager.current_map_view.get_node("Ground").visible == false,
		"The logical map view hides its flat environment art.")
	_check(not player.get_node("ActorSprite").visible,
		"The logical actor hides its flat Sprite2D while the 3D proxy is shown.")
	_check(perspective.get("_previews").has(manager.current_map_id),
		"The current map art is rendered into the perspective window.")
	_check(perspective.get("_object_nodes").size() > 0,
		"Trees, buildings and props are rendered as upright cut-outs.")
	var proxy := perspective.get("_proxies").get(player) as Sprite3D
	_check(proxy != null and proxy.visible, "The player has a visible upright 3D sprite.")
	if proxy != null:
		_check(proxy.texture == player.call("map_frame_texture"),
			"The upright sprite follows the GridActor's current frame atlas.")
	_check(perspective.get("_shadows").get(player) != null,
		"The upright sprite has a ground shadow.")

	manager.set_physics_process(false)
	player.set_process(false)
	var start_cell: Vector2i = player.cell
	var camera_before: Vector3 = perspective._camera.position
	player.try_move(Vector2i.DOWN)
	for _tick in 24:
		player.advance(1.0 / 60.0)
		await process_frame
	_check(player.cell != start_cell, "The player still moves on the 2D grid.")
	_check(perspective._camera.position.distance_to(camera_before) > 1.0,
		"The 3D camera follows the moved player.")

	manager.toggle_debug_view()
	await process_frame
	_check(manager._debug_overlay.visible, "F3 keeps the debug state panel visible.")
	_check(manager._debug_overlay.draw_map_markers == false,
		"The flat debug grid is suppressed in the 3D presentation.")
	_check(perspective._preview_debug.visible,
		"The debug grid is drawn inside the tilted map plane.")
	manager.toggle_debug_view()
	await process_frame
	_check(not perspective._preview_debug.visible,
		"The tilted debug grid hides again when F3 is released.")

	var home: Dictionary = MapCatalog.load_map(&"player_home")
	var spawns: Array = home.get("spawn_points", [])
	_check(not spawns.is_empty(), "The interior fixture has a spawn point.")
	if not spawns.is_empty():
		var spawn: Dictionary = spawns[0].get("cell", {})
		var cell := Vector2i(int(spawn.get("x", -1)), int(spawn.get("y", -1)))
		var entered: bool = await manager.open_map_at_cell(&"player_home", cell, Vector2i.DOWN)
		for _frame in 6:
			await process_frame
		_check(entered and manager.current_map_id == &"player_home",
			"The perspective layer survives switching to an interior map.")
		_check(perspective.get("_previews").has(&"player_home")
			and not perspective.get("_previews").has(&"starter_town"),
			"The interior switch replaces the outdoor map previews.")
		_check(manager.current_map_view.get_node("Ground").visible == false,
			"Interior map art is also routed through the perspective layer.")

	var route_opened: bool = await manager.open_map_at_cell(
		&"route_01", Vector2i(10, 19), Vector2i.UP)
	for _frame in 6:
		await process_frame
	_check(route_opened and manager.current_map_id == &"route_01",
		"The route opens for the field-grass check.")
	_check(perspective.get("_grass_nodes").size() > 0,
		"Tall grass is shown as upright grass tufts.")

	manager.queue_free()
	await process_frame
	_finish()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _finish() -> void:
	if failures == 0:
		print("Story map perspective checks passed.")
	else:
		print("Story map perspective checks failed: %d" % failures)
	quit(0 if failures == 0 else 1)

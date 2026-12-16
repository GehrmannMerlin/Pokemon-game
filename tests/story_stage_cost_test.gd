extends SceneTree
## A budget on work (not host-specific FPS): 3D needs the source images and
## movement grid, not 2D decoration sprites from every connected town.

const MapManager := preload("res://scripts/maps/map_manager.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var failures: Array[String] = []
	var manager := MapManager.new()
	root.add_child(manager)
	if not await manager.open_map(&"starter_town", &"town_arrival"):
		push_error("Cannot open the starter region")
		quit(1)
		return
	await process_frame
	var view = manager.current_map_view
	var count := 0
	for region in manager._views.values():
		count += region.get_animated_tile_count()
		if region.ground.tile_set.get_source_count() != 3 or region.entities == null:
			failures.append("Missing source atlases or actors for %s" % region.map_id)
	if not manager._views.has(&"slateport_city") or not manager._views.has(&"route_01"):
		failures.append("The connected grid must remain traversable without rebuilding it")
	if count != 0 or not view.ground.get_used_cells().is_empty():
		failures.append("Prepared hidden 2D cells or %d hidden animated sprites" % count)
	var stage = manager._town_scene
	if is_instance_valid(stage):
		if not stage.actors.has(manager.player):
			failures.append("The player's 3D view is not ready")
		for actor in manager._views[&"slateport_city"].entities.get_children():
			if stage.actors.has(actor):
				failures.append("Built an actor proxy for distant Slateport")
				break
	manager.toggle_debug_view()
	await process_frame
	await process_frame
	if view.ground.get_used_cells().size() != int(view.map_data.width) * int(view.map_data.height) or view.get_animated_tile_count() <= 0:
		failures.append("F3 did not restore both layers and tile animations")
	if not view.has_node("BorderGround") or view.get_node("BorderGround").get_used_cells().is_empty():
		failures.append("F3 did not restore the border")
	if manager._views[&"slateport_city"].get_animated_tile_count() != 0:
		failures.append("F3 built a region outside the camera")
	manager.toggle_debug_view()
	var group_count: int = view.get_animated_tile_count()
	var cursor: Array = []
	for group in view._animated_groups:
		cursor.append(group.elapsed)
	view._process(0.013)
	for i in cursor.size():
		if view._animated_groups[i].elapsed != cursor[i]:
			failures.append("Animations under the 3D view still tick")
			break
	manager.toggle_debug_view()
	await process_frame
	await process_frame
	if view.get_animated_tile_count() != group_count:
		failures.append("F3 duplicated an animation group")
	manager.toggle_debug_view()
	if is_instance_valid(stage):
		var previous: Node3D = stage.actors.get(manager.player)
		var first_camera: Camera3D = stage.camera
		if not await manager.open_map(&"player_home"):
			failures.append("Cannot enter home")
		await process_frame
		if not is_instance_valid(stage) or stage.visible or stage.is_processing() or stage.world.render_target_update_mode != SubViewport.UPDATE_DISABLED:
			failures.append("Indoor view must park the outdoor viewport")
		if is_instance_valid(previous):
			failures.append("Old player proxy retained after entering a house")
		if not await manager.open_map(&"starter_town", &"town_arrival"):
			failures.append("Cannot return to the starter town")
		await process_frame
		if not is_instance_valid(stage) or manager._town_scene != stage or not stage.actors.has(manager.player) or stage.camera != first_camera:
			failures.append("Door return must reuse the outdoor camera and bind the new player")
		elif not stage.visible or not stage.is_processing() or stage.world.render_target_update_mode == SubViewport.UPDATE_DISABLED:
			failures.append("Door return did not resume the outdoor viewport")
	manager.queue_free()
	await process_frame
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("Story stage checks passed (connected grids, lazy 2D, debug, distant actors, door reuse where rendered).")
	quit(0 if failures.is_empty() else 1)

extends SceneTree
## The playable map owns all event and collision data; the models use
## native grid cells and the composed pixel atlas without changing them.
const Manager := preload("res://scripts/maps/map_manager.gd")
const Route := preload("res://scenes/story/route_117.gd")
const Interior := preload("res://scenes/story/daycare_interior.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var manager := Manager.new()
	root.add_child(manager)
	if not await manager.open_map(&"route_117", &"validation_spawn"):
		quit(1)
		return
	var route: Route
	if manager._town_scene == null and DisplayServer.get_name() == "headless":
		route = Route.new()
		manager.add_child(route)
	elif manager._town_scene != null:
		for view in manager._town_scene._outdoor_neighbors():
			if view is Route: route = view
		if manager._town_scene is Route: route = manager._town_scene
	if route == null:
		push_error("Route 117 view missing from the shared stage")
		quit(1)
		return
	manager.set_physics_process(false)
	_check(route.grass_cells.size() == 65, "All tall grass cells receive rosettes")
	var meadow := route.art.get_region(Rect2i(0,8*16,16,16))
	_check(meadow.get_pixel(0,0).a > .9 and meadow.get_pixel(8,8).a > .9,
		"Short grass does not reveal sky below the world")
	var yard := route.terrain.get_node_or_null("PastureFence") as MeshInstance3D
	_check(yard != null and yard.mesh.get_aabb().size.y > .45, "Yard fence is actual wood geometry")
	var facade := route.terrain.get_node_or_null("Daycare") as MeshInstance3D
	_check(facade != null and facade.mesh.get_aabb().size.y > 3.05 and
		is_equal_approx(facade.position.x + 1.5, 51.5), "Full single gable roof and aligned door")
	var pond := route.terrain.get_node_or_null("RouteWater") as MeshInstance3D
	_check(pond != null and pond.mesh.get_aabb().end.y < -.14, "The blue ponds are recessed")
	var puddle := route.terrain.get_node_or_null("ShallowWater") as MeshInstance3D
	_check(puddle != null and puddle.mesh.get_aabb().end.y > -.06, "Puddle is shallow and separate from ponds")
	_check(manager.player.can_enter(Vector2i(44,0),Vector2i(45,0)), "Original puddle remains walkable")
	_check(not manager.player.can_enter(Vector2i(21,2),Vector2i(22,2)), "Original pond requires Surf")
	if not await manager.open_map(&"route_117_daycare", &"validation_spawn"):
		quit(1)
		return
	var indoors: Interior = manager._town_scene as Interior
	if indoors == null and DisplayServer.get_name() == "headless":
		indoors = Interior.new()
		manager.add_child(indoors)
	_check(indoors != null, "Indoor view is independent")
	if indoors != null:
		for label: String in ["DaycareShell", "ReceptionDesk", "Cubbies", "WaitingTable", "PlayAreaRail", "DaycarePC"]:
			_check(indoors.terrain.has_node(label), "3D indoor geometry: " + label)
		var mat := indoors.terrain.get_node_or_null("ExitMat") as MeshInstance3D
		_check(mat != null and is_equal_approx(mat.mesh.get_aabb().position.x, 2.0), "Exit mat uses both original south trigger tiles")
	print("Route 117 and daycare: %d failures." % failures)
	manager.queue_free()
	await process_frame
	quit(1 if failures else 0)

func _check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		push_error(reason)

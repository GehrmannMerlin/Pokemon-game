extends SceneTree
const Manager := preload("res://scripts/maps/map_manager.gd")
const ART := "res://scenes/story/mauville_city.gd"
var failures := 0

func _initialize() -> void:
	_verify.call_deferred()

func _verify() -> void:
	if not ResourceLoader.exists(ART):
		push_error("Missing Mauville outdoor renderer")
		quit(1)
		return
	var manager := Manager.new()
	root.add_child(manager)
	if not await manager.open_map(&"mauville_city", &"validation_spawn"):
		quit(1)
		return
	var art: Script = load(ART)
	var view: CanvasLayer
	if DisplayServer.get_name() == "headless":
		view = art.new()
		manager.add_child(view)
	else:
		view = manager._town_scene.linked_mauville
	_check(view != null, "Live Mauville renderer")
	if view == null:
		quit(1)
		return
	_check(view.occluders.size() == 8, "Seven doors and one non-enterable annex")
	for event: Dictionary in manager.current_map_data.warp_events:
		var door := Vector2i(event.cell.x, event.cell.y)
		var model := view.terrain.get_node_or_null(event.target_map) as MeshInstance3D
		_check(model != null, "Existing entrance has a model: %s" % event.target_map)
		if model == null:
			continue
		var box := model.mesh.get_aabb()
		var footprint: Rect2 = view.occluders[model]
		_check(box.size.y >= 2.5 and box.size.z >= 2.5, "Solid above-ground model")
		_check(absf(box.end.z + model.position.z - door.y - 1.0) < .35, "South exterior door aligns to warp")
		_check(footprint.has_point(Vector2(door.x + .5, model.position.z - .35)), "Walk behind support")
		_check(not footprint.has_point(Vector2(door.x + .5, door.y + 1.5)), "No fade in front of door")
	_check(view.terrain.get_node("MauvilleTownGround").mesh.get_aabb().position.x == 0, "Clean western seam with Route 117")
	_check(view.terrain.get_node("OriginalBikeDisplay").mesh.get_faces().size() > 300, "Eight original solid bicycles")
	_check(view.terrain.get_node("MauvilleAnnex").mesh.get_aabb().size.y >= 2.5, "Non-enterable annex modeled")
	manager.queue_free()
	await process_frame
	print("Mauville exterior: %d failures." % failures)
	quit(1 if failures else 0)

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

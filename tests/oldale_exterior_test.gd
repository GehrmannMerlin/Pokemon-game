extends SceneTree
## Geometry, art, alignment and occlusion on the actual Oldale map.
const Manager := preload("res://scripts/maps/map_manager.gd")
const Exterior := preload("res://scenes/story/oldale_town.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var manager := Manager.new()
	root.add_child(manager)
	if not await manager.open_map(&"market_town", &"from_route"):
		push_error("Oldale Town could not be opened")
		quit(1)
		return
	var view: Exterior
	if manager._town_scene != null:
		view = manager._town_scene.linked_oldale as Exterior
	elif DisplayServer.get_name() == "headless":
		view = Exterior.new()
		manager.add_child(view)
	if view == null:
		push_error("Oldale terrain is missing from the outdoor world")
		quit(1)
		return
	manager.set_physics_process(false)
	var offset := Vector2(view.terrain.position.x, view.terrain.position.z)
	_check(view.occluders.size() == 4, "Four actual buildings, not overlays")
	var first_house: Mesh
	var atlas := view.material.albedo_texture.get_image()
	for event: Dictionary in manager.current_map_data.warp_events:
		var door := Vector2i(event.cell.x, event.cell.y)
		var model := view.terrain.get_node_or_null(event.target_map) as MeshInstance3D
		_check(model != null, "Model matches warp to " + event.target_map)
		if model == null:
			continue
		var pos := Vector2(model.position.x, model.position.z)
		_check(pos + Vector2(1.5, 3) == Vector2(door) + Vector2(.5, 1), "Door aligned to grid")
		var box := model.mesh.get_aabb()
		_check(box.size.x >= 3.9 and box.size.y > 2.45 and box.size.z >= 2.9, "Full 3D roof and walls")
		var height_samples := {}
		var arrays := model.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var colors := {}
		for i in vertices.size():
			var uv := uvs[i] * Vector2(384, 320)
			if vertices[i].y > 2:
				height_samples[snappedf(vertices[i].y, .02)] = true
				colors[atlas.get_pixelv(Vector2i(uv)).to_html(false)] = true
		if event.target_map.begins_with("oldale_house"):
			_check(height_samples.size() > 16, "Individually stepped tile courses")
			_check(colors.has("ffe67b") and colors.has("bd8b73"), "Gold and clay roof from the local sprite")
			if first_house == null:
				first_house = model.mesh
			else:
				_check(first_house == model.mesh, "Residences share one mesh")
		else:
			var ink := "ffbd83" if event.target_map == "center" else "73bdf6"
			_check(colors.has(ink), "Original ribbed roof color: " + event.target_map)
		view._sync_terrain(offset + Vector2(door) + Vector2(.5, -2.5))
		_check(model.material_override == view.faded, "Walkable strip behind roof stays visible")
		view._sync_terrain(offset + Vector2(door) + Vector2(.5, 1.5))
		_check(model.material_override == view.material, "Facade is opaque from the front")
		_check(manager.current_map_data.grid[door.y][door.x].collision_blocked and
			not manager.current_map_data.grid[door.y + 1][door.x].collision_blocked, "Door and porch keep original collision")
	_check(view.trees.has(Vector2i(16, 2)), "Tree tucked behind the shop is restored")
	_check(not view.shadows.has(Vector2i(-1, 10)) and not view.shadows.has(Vector2i(9, -1)),
		"West and north connections remain open")
	manager.queue_free()
	await process_frame
	print("Oldale exterior: %d failures." % failures)
	quit(1 if failures else 0)

func _check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		push_error(reason)

extends SceneTree
## Check the rendered town against the actual doors and atlas, not a mock scene.
const Manager := preload("res://scripts/maps/map_manager.gd")
const Exterior := preload("res://scenes/story/petalburg_city.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var manager := Manager.new()
	root.add_child(manager)
	if not await manager.open_map(&"petalburg_city", &"from_route"):
		push_error("Could not load Petalburg City")
		quit(1)
		return
	var view: Exterior
	if DisplayServer.get_name() == "headless":
		view = Exterior.new()
		manager.add_child(view)
	elif manager._town_scene != null:
		view = manager._town_scene.linked_petalburg as Exterior
	if view == null:
		push_error("Missing Petalburg in outdoor world")
		quit(1)
		return
	manager.set_physics_process(false)
	var offset := Vector2(view.terrain.position.x, view.terrain.position.z)
	_check(view.occluders.size() == 6, "Six building meshes")
	var shared: Mesh
	for event: Dictionary in manager.current_map_data.warp_events:
		var door := Vector2i(event.cell.x, event.cell.y)
		var kind: String = event.target_map
		var model := view.terrain.get_node_or_null(kind) as MeshInstance3D
		_check(model != null, "Missing model: " + kind)
		if model == null:
			continue
		var gym := kind == "petalburg_gym"
		var wally := kind == "petalburg_wally_house"
		var width := 6 if gym else (5 if wally else 4)
		var threshold := Vector2(width - 2.5, 5 if gym else 3)
		var origin := Vector2(model.position.x, model.position.z)
		_check(origin + threshold == Vector2(door) + Vector2(.5, 1), "Door alignment: " + kind)
		var box := model.mesh.get_aabb()
		var min_depth := 4.45 if gym else threshold.y - .2
		_check(box.size.y > 2.55 and box.size.x >= width - .1 and box.size.z >= min_depth, "Silhouette: " + kind)
		if gym:
			_check(box.end.z >= 4.46 and box.end.z <= 4.71, "Gym entrance stays shallow, with a real vestibule")
		var arrays := model.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var z_steps := {}
		var paint := {}
		for i in points.size():
			if points[i].y > 2:
				z_steps[snappedf(points[i].z, .02)] = true
				var pixel := Vector2i(uvs[i] * Vector2(view.art.get_size()))
				paint[view.art.get_pixelv(pixel).to_html(false)] = true
			if gym and points[i].z > 4.05:
				_check(points[i].x >= 2 and points[i].x <= 5, "Only the Gym portico extends over the last row")
		if gym:
			_check(paint.has("d5b46a") and paint.has("cd9c52"), "Dotted golden Gym top")
			var bottom := INF
			var top := -INF
			var glass := Rect2((Vector2(door) - Vector2(3, 4)) * 16 + Vector2(48,60), Vector2(16,18))
			for i in points.size():
				if points[i].z > 4.45 and glass.has_point(uvs[i] * Vector2(view.art.get_size())):
					bottom = minf(bottom, points[i].y)
					top = maxf(top, points[i].y)
			_check(bottom < .10 and top - bottom >= 1.40 and top - bottom <= 1.64,
				"Gym double doors stay grounded and use the shorter original sprite proportion")
		elif kind.ends_with("_mart") or kind.ends_with("_center"):
			_check(paint.has("73bdf6" if kind.ends_with("_mart") else "ffbd83"), "Metal roof: " + kind)
		else:
			_check(z_steps.size() > 16 and paint.has("cd4152") and paint.has("ee9473"), "Layered red tiles: " + kind)
			if not wally:
				if shared == null:
					shared = model.mesh
				else:
					_check(shared == model.mesh, "Matching red houses reuse geometry")
		view._sync_terrain(offset + origin + Vector2(width / 2.0, -.5))
		_check(model.material_override == view.faded, "Rear occlusion: " + kind)
		view._sync_terrain(offset + Vector2(door) + Vector2(.5, 1.5))
		_check(model.material_override == view.material, "Front opacity: " + kind)
	_check(view.trees.has(Vector2i(26, 8)) and view.trees.has(Vector2i(5, 28)), "Mart and pond trees restored")
	_check(not view.shadows.has(Vector2i(-1, 13)) and not view.shadows.has(Vector2i(29, 17)), "City exits unobstructed")
	var square := view.terrain.get_node("PetalburgSquare") as MeshInstance3D
	_check(is_equal_approx(square.mesh.get_aabb().end.x, 30), "No overlap onto Route 102")
	_check(view.terrain.has_node("PetalburgGardens"), "Garden hedges and planter boxes")
	var water := view.terrain.get_node("RouteWater") as MeshInstance3D
	var bank := view.terrain.get_node("Shore") as MeshInstance3D
	var count := 0
	for row: Array in manager.current_map_data.grid:
		for cell: Dictionary in row:
			if cell.behavior_name == "MB_POND_WATER":
				count += 1
	_check(water.mesh.get_faces().size() == count * 6 and water.material_override is ShaderMaterial,
		"Both animated ponds exactly match the water cells")
	_check(bank.mesh.get_aabb().end.y > water.mesh.get_aabb().end.y and
		bank.mesh.get_aabb().position.y < water.mesh.get_aabb().position.y, "Banks extend below the waterline")
	manager.queue_free()
	await process_frame
	print("Petalburg exterior: %d failures." % failures)
	quit(1 if failures else 0)

func _check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		push_error(reason)

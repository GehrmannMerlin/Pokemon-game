extends SceneTree
## Both fixed V3 houses share one mesh and match the original warp anchors.

const MapManager := preload("res://scripts/maps/map_manager.gd")
const Town := preload("res://scenes/story/sunlit_town.gd")
const CAM_POINTS := [Vector2i(10,10),Vector2i(14,9),Vector2i(17,10),Vector2i(15,3),Vector2i(5,3),Vector2i(5,9)]
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var manager := MapManager.new()
	root.add_child(manager)
	if not await manager.open_map(&"starter_town", &"town_arrival"):
		push_error("Could not open starter town.")
		quit(1)
		return
	var town := manager._town_scene as Town
	if DisplayServer.get_name() == "headless":
		town = Town.new()
		manager.add_child(town)
	_check(town.occluders.size() == 3, "West house, east house, and lab share the original culling footprints.")
	var east: MeshInstance3D
	var west: MeshInstance3D
	var lab: MeshInstance3D
	for building: MeshInstance3D in town.occluders:
		if town.occluders[building].has_point(Vector2(15.5, 4.5)):
			east = building
		elif town.occluders[building].has_point(Vector2(4.5, 4.5)):
			west = building
		elif town.occluders[building].has_point(Vector2(7.5, 11.0)):
			lab = building
	if east == null:
		push_error("East house missing.")
		quit(1)
		return
	if west == null:
		push_error("West house missing.")
		quit(1)
		return
	if lab == null:
		push_error("Birch lab missing.")
		quit(1)
		return
	var lab_transform := lab.transform
	var lab_mesh := lab.mesh
	var lab_arrays := lab_mesh.surface_get_arrays(0)
	var lab_vertices: PackedVector3Array = lab_arrays[Mesh.ARRAY_VERTEX]
	_check(lab_vertices.size() > 1200, "Lab should render the solid layered tile courses and vent model.")
	_check(lab.mesh != east.mesh, "The research lab needs its own source geometry, not a house reskin.")
	_check((lab.transform * Vector3(1.0, 0.0, 2.0)).is_equal_approx(Vector3(7.5, 0.0, 17.0)),
		"The physical lab door must match the original warp, without a map data edit.")
	var lab_material := lab.mesh.surface_get_material(0) as StandardMaterial3D
	_check(lab_material != null and lab_material.albedo_texture != null
		and lab_material.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST,
		"Lab uses its separate nearest-filtered pixel atlas.")
	_check(east.mesh.get_surface_count() == 1, "East house should batch its shared material.")
	_check(west.mesh == east.mesh, "Both houses must reference the same V3 mesh.")
	var mesh_arrays := east.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = mesh_arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = mesh_arrays[Mesh.ARRAY_INDEX] if mesh_arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	_check((points.size() if indices.is_empty() else indices.size()) == 8872 * 3,
		"Gameplay mesh needs all 8,872 approved V3 triangles.")
	var local_door_plane := Vector3(-1.0725, 0.0, 1.96)
	_check((east.transform * local_door_plane).is_equal_approx(Vector3(14.5, 0.0, 9.0)),
		"Door plane should align with east entrance tile, no map edits required.")
	_check(east.basis.is_equal_approx(Basis.IDENTITY), "The east house should have unit scale and native orientation.")
	_check(west.basis.is_equal_approx(Basis.from_scale(Vector3(-1, 1, 1))),
		"The west house should reflect across X only.")
	_check((west.transform * local_door_plane).is_equal_approx(Vector3(5.5, 0.0, 9.0)),
		"The west door should align exactly with the original left entrance.")
	var window := Vector3(.97, .9, 1.96)
	_check((west.transform * window).x < (west.transform * local_door_plane).x,
		"The mirrored window stays to the left of the west door.")
	var west_transform := west.transform
	var west_mesh := west.mesh
	var initial_transform := east.transform
	var initial_mesh := east.mesh
	var initial_points := points.duplicate()
	var material := east.mesh.surface_get_material(0) as StandardMaterial3D
	_check(material != null and material.albedo_texture != null and material.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST,
		"V3 should use its embedded nearest-filtered texture.")
	for cell in CAM_POINTS + [Vector2i(7,17),Vector2i(8,12)]:
		manager.player.snap_to_cell(cell, Vector2i.UP)
		town._process(0.0)
		_check(lab.transform.is_equal_approx(lab_transform) and lab.mesh == lab_mesh
			and lab.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] == lab_vertices,
			"Moving the camera must not deform the research lab.")
		if cell in [Vector2i(8,12), Vector2i(5,9)]:
			var lab_faded := lab.material_override as StandardMaterial3D
			_check(lab_faded != null and lab_material != null
				and is_equal_approx(lab_faded.albedo_color.a, .16)
				and lab_faded.albedo_texture == lab_material.albedo_texture,
				"Keep the old behind-roof lab fade region, with the new atlas.")
		else:
			_check(lab.material_override == null or lab.material_override == lab_material,
				"The lab appears normally at its entrance and outside the occlusion region.")
		_check(east.transform.is_equal_approx(initial_transform) and east.mesh == initial_mesh,
			"The 3D house must not follow the camera.")
		_check(west.transform.is_equal_approx(west_transform) and west.mesh == west_mesh,
			"The mirrored 3D house must not follow the camera.")
		_check(east.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] == initial_points,
			"Camera motion must not warp the fixed V3 vertices.")
		if cell == Vector2i(15,3):
			var faded := east.material_override as StandardMaterial3D
			_check(faded != null and is_equal_approx(faded.albedo_color.a,.16) 				and material != null and faded.albedo_texture == material.albedo_texture,
				"Behind the east house, fade the same texture rather than changing appearance.")
		else:
			_check(east.material_override == null or east.material_override == material,
				"The east house should not be faded in front of the entrance.")
		if cell == Vector2i(5,3):
			var west_faded := west.material_override as StandardMaterial3D
			_check(west_faded != null and is_equal_approx(west_faded.albedo_color.a, .16)
				and material != null and west_faded.albedo_texture == material.albedo_texture,
				"West house keeps its established behind-roof visibility.")
		else:
			_check(west.material_override == null or west.material_override == material,
				"West house is not faded when the player stands outside its rear footprint.")
	manager.queue_free()
	await process_frame
	print("Starter town static V3 integration: %d failures." % failures)
	quit(0 if failures == 0 else 1)

func _check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failures += 1

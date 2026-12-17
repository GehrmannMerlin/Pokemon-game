extends SceneTree
## Run with --headless for a model audit, or a real graphics driver for exact
## per-cell transforms in the connected world (dummy MultiMesh drops transforms).
const Maps := preload("res://scripts/maps/map_catalog.gd")
const Manager := preload("res://scripts/maps/map_manager.gd")
const Forest := preload("res://scenes/story/verdanturf_forest.gd")
const Broad := preload("res://scenes/story/verdanturf_broad_tree.gd")

# (small, broad) origin cells INSIDE the source map. No foliage tips, trunks,
# decorative borders or trees rooted across a seam counted a second time.
const EXPECTED := {
	"starter_town": Vector2i(0,12), "route_01": Vector2i(0,37),
	"market_town": Vector2i(0,28), "route_102": Vector2i(0,116),
	"route_103": Vector2i(323,69), "petalburg_city": Vector2i(0,72),
	"route_104": Vector2i(510,147), "forest_or_cave": Vector2i(0,316),
	"rustboro_city": Vector2i(0,105), "route_115": Vector2i(220,66),
	"route_116": Vector2i(38,104), "verdanturf_town": Vector2i(25,0),
	"route_117": Vector2i(226,11), "mauville_city": Vector2i(68,0),
	"route_118": Vector2i(297,1), "route_110": Vector2i(648,1),
	"route_111_south": Vector2i(132,0), "slateport_city": Vector2i(233,0),
	"route_109_beach": Vector2i.ZERO,
}
var graphical := DisplayServer.get_name() != "headless"
var failures: Array[String] = []
var audited := {}
var signatures := {}
var models := {}
var atlas: Texture2D

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var ids := Maps.list_map_ids()
	var outside := []
	var indoors := 0
	for id in ids:
		var data := Maps.load_map(id)
		match data.get("map_type", ""):
			"MAP_TYPE_INDOOR": indoors += 1
			"MAP_TYPE_UNDERGROUND": _check(id == "rusturf_tunnel", id + ": review underground flora")
			"MAP_TYPE_ROUTE", "MAP_TYPE_CITY", "MAP_TYPE_TOWN":
				outside.append(id)
				_check(EXPECTED.has(id), id + ": review outdoor flora")
			_: _check(false, id + ": missing or unknown map")
	for id in Manager.TENT_ROOM_PREVIEWS:
		var room := Maps.load_map(id)
		_check(not ids.has(id) and room.get("map_type") == "MAP_TYPE_INDOOR", "%s: preview only" % id)
	_check(outside.size() == EXPECTED.size() and indoors + outside.size() + 1 == ids.size(), "Outdoor catalog")
	_register_meshes()
	var manager := Manager.new()
	root.add_child(manager)
	manager.set_physics_process(false)
	if graphical:
		# Use the real manager so all border clipping and seam rules apply.
		for id in [&"starter_town", &"forest_or_cave"]:
			if not await manager.open_map(id) or manager._town_scene == null:
				_check(false, "%s: missing world" % id)
				continue
			var stage := manager._town_scene
			for view in [stage] + stage._outdoor_neighbors():
				if view != null: _inspect(view)
	else:
		# Manager intentionally skips its 3D layers under the dummy driver.
		# Build exactly the same renderers against each original DataMap.
		for id in outside:
			if not await manager.open_map(id):
				_check(false, id + ": cannot open")
				continue
			var view: CanvasLayer = _renderer(id).new()
			manager.add_child(view)
			_inspect(view)
			view.free()
	for id in EXPECTED:
		_check(audited.has(id), id + ": renderer not inspected")
	manager.queue_free()
	await process_frame
	print("Forest catalog: %d playable, %d previews, %d outdoor renderers, %d failures" % [
		ids.size(), Manager.TENT_ROOM_PREVIEWS.size(), audited.size(), failures.size()])
	quit(1 if failures else 0)

func _renderer(id: StringName) -> Script:
	match id:
		&"starter_town": return Manager.TownView
		&"route_01": return Manager.RouteView
		&"market_town": return Manager.OldaleView
		&"route_102", &"route_103": return load(Manager.EARLY_ROUTE_VIEW)
		&"petalburg_city": return load(Manager.PETALBURG_VIEW)
		&"route_104": return load(Manager.ROUTE_104_VIEW)
		&"rustboro_city": return load(Manager.RUSTBORO_VIEW)
		&"forest_or_cave": return load(Manager.WOODS_VIEW)
		_: return load(Manager.EASTERN_OUTDOORS[id][0])

func _register_meshes() -> void:
	# Compare whole meshes, not batch names, triangle counts or a bounding box.
	models[hash(Broad.crown().surface_get_arrays(0))] = [Forest.BROAD,hash(Broad.trunk().surface_get_arrays(0))]
	for lod in 3:
		var crown := Forest.crown(Forest.SMALL, lod == 2, lod == 1)
		var trunk := Forest.trunk(Forest.SMALL, lod != 0)
		models[hash(crown.surface_get_arrays(0))] = [Forest.SMALL,hash(trunk.surface_get_arrays(0))]

func _signature(mesh: Mesh) -> int:
	if not signatures.has(mesh):
		signatures[mesh] = hash(mesh.surface_get_arrays(0))
	return signatures[mesh]

func _inspect(view: CanvasLayer) -> void:
	var id := String(view.town.map_id)
	_check(not audited.has(id), id + ": duplicate renderer")
	audited[id] = true
	var bounds := Rect2i(Vector2i.ZERO, view.town.map_size_pixels / 16)
	var expected: Vector2i = EXPECTED[id]
	var total := Vector2i.ZERO
	var inside := Vector2i.ZERO
	var roots := {}
	var foliage: Material = view.get_meta("canonical_foliage") if view.has_meta("canonical_foliage") else null
	var bark: Material = view.get_meta("canonical_bark") if view.has_meta("canonical_bark") else null
	if expected != Vector2i.ZERO:
		_check(foliage is ShaderMaterial and foliage == view.leaves and bark is StandardMaterial3D,
			id + ": missing shared tree materials or actor fade")
		if foliage is ShaderMaterial and bark is StandardMaterial3D:
			if atlas == null: atlas = foliage.get_shader_parameter("tex")
			_check(atlas != null and foliage.get_shader_parameter("tex") == atlas and bark.albedo_texture == atlas,
				id + ": foliage and bark should reuse the same tree atlas")
	var sapling_bark: Material = view.get_meta("canonical_sapling_bark") if view.has_meta("canonical_sapling_bark") else null
	var expected_bark := { Forest.SMALL: sapling_bark, Forest.BROAD: bark }
	if expected.x > 0:
		_check(sapling_bark is StandardMaterial3D and sapling_bark.albedo_texture == atlas,
			id + ": old sapling bark should reuse the shared atlas")
	var balance := 0
	for batch in view.terrain.get_children():
		if batch is not MultiMeshInstance3D: continue
		var mat: Material = batch.material_override
		if mat is ShaderMaterial:
			_check(not mat.shader.resource_path.ends_with("leaf_billboard.gdshader"), id + ": old leaf billboards")
		if mat != null and mat in expected_bark.values(): balance -= 1
		if mat == null or mat != foliage:
			_check(not batch.name.begins_with("Saplings") or mat in expected_bark.values(),
				id + ": legacy saplings without the shared foliage material")
			continue
		balance += 1
		var label := id + "/" + String(batch.name)
		var mm: MultiMesh = batch.multimesh
		var spec: Array = models.get(_signature(mm.mesh), [])
		if spec.is_empty():
			_check(false, label + ": unknown crown")
			continue
		var species: int = spec[0]
		total[species] += mm.instance_count
		if species == Forest.SMALL or batch.name.begins_with("WoodlandBroad"):
			var max_instances := 49 if species == Forest.SMALL else 9
			_check(mm.instance_count <= max_instances, label + ": oversized forest chunk")
		var pair := view.terrain.get_node_or_null(String(batch.name) + "Trunks") as MultiMeshInstance3D
		if pair == null or pair.multimesh.instance_count != mm.instance_count:
			_check(false, label + ": missing matching trunks")
			continue
		_check(pair.material_override == expected_bark[species] and pair.transform == batch.transform and
			_signature(pair.multimesh.mesh) == spec[1], label + ": wrong bark, trunk or elevation")
		if not graphical: continue
		var offset := Vector3(.5,0,.5) if species == Forest.SMALL else Vector3(1,0,1.13)
		for i in mm.instance_count:
			var pose := mm.get_instance_transform(i)
			var p := pose.origin - offset
			var cell := Vector2i(roundi(p.x),roundi(p.z))
			_check(pose.is_equal_approx(Forest.pose(cell,species)) and
				pair.multimesh.get_instance_transform(i).is_equal_approx(pose), label + ": misaligned roots")
			var key := Vector3i(cell.x,cell.y,species)
			_check(not roots.has(key), id + ": duplicate tree " + str(key))
			roots[key] = true
			if bounds.has_point(cell):
				inside[species] += 1
				_check(batch.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
					label + ": authored trees must cast shadows")
	_check(balance == 0, id + ": unpaired bark batches")
	for species in [Forest.SMALL, Forest.BROAD]:
		_check(total[species] >= expected[species] and (total[species] > 0) == (expected[species] > 0),
			"%s: missing or unexpected species %s" % [id,species])
	if graphical:
		_check(inside == expected, "%s: expected %s, got %s" % [id,expected,inside])
	print("%s small/broad incl. border: %s" % [id,total])

func _check(ok: bool, message: String) -> void:
	if not ok and not failures.has(message):
		failures.append(message)
		push_error(message)

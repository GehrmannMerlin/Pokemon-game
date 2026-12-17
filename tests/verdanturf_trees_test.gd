extends SceneTree
## Visual geometry supplements the grid: its source tree cells, plain
## borders, forest margin and the eastbound landing are still authoritative.
const Forest := preload("res://scenes/story/verdanturf_forest.gd")
const Town := preload("res://scenes/story/verdanturf_town.gd")
const Route := preload("res://scenes/story/route_117.gd")
const Manager := preload("res://scripts/maps/map_manager.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var manager := Manager.new()
	root.add_child(manager)
	if not await manager.open_map(&"verdanturf_town",&"validation_spawn"):
		push_error("Cannot open named town")
		quit(1)
		return
	manager.set_physics_process(false)
	var town: Town
	if manager._town_scene == null and DisplayServer.get_name()=="headless":
		town = Town.new()
		manager.add_child(town)
	elif manager._town_scene:
		town = manager._town_scene.linked_verdanturf
	if town == null:
		push_error("Verdanturf not mounted")
		quit(1)
		return
	var inside := town.terrain.get_node_or_null("VerdanturfSaplings") as MultiMeshInstance3D
	var margin := town.terrain.get_node_or_null("VerdanturfForestMargin") as MultiMeshInstance3D
	_check(inside != null and margin != null, "Canonical saplings in town and along its decorative border")
	if inside and margin:
		_check(inside.multimesh.instance_count == 25, "Exactly 23 original 199 and two 713 tree cells")
		for cell: Vector2i in town._terrain_groups.trees:
			_check(town.town.map_data.grid[cell.y][cell.x].collision_blocked, "Only original blocked cells")
		var crown := inside.multimesh.mesh
		var trunk := Forest.trunk(Forest.SMALL)
		_check(crown.get_faces() == margin.multimesh.mesh.get_faces() and
			crown.get_faces() == Forest.crown(Forest.SMALL,true).get_faces(),
			"The same efficient three-tier model repeats along the decorative border")
		_check(inside.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and
			margin.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
			"Authored crowns cast shadows, the decorative margin skips the shadow pass")
		var aabb := crown.get_aabb()
		_check(is_equal_approx(aabb.size.x,1.027141) and is_equal_approx(aabb.size.z,1.08) and
			is_equal_approx(aabb.end.y,1.40), "Original low, full three-tier crown envelope")
		_check(_shape_fingerprint([crown,trunk]) == "9e7467095684886ab5e7c1ba9df51f97c39d2b008bd2508f9c86f76e1e5211c3",
			"All visible triangles plus the original trunk match the Route 103 legacy sapling")
		var broad := Forest.crown(Forest.BROAD)
		var spread := broad.get_aabb().size
		_check(spread.x > 1.82 and spread.x < 2.13 and spread.z > 1.5 and broad.get_aabb().end.y > 2.24,
			"Rounded large canopy has a true two-cell, tiered envelope")
		var palette := {}
		var texture: Texture2D = inside.material_override.get_shader_parameter("tex")
		for color: Color in Forest.LEAF_INKS:
			palette[color.to_html(false)] = true
		var read := texture.get_image()
		# Exact texels sampled by the three legacy UV rectangles in Route 103.
		# The legacy bark itself includes two dark-green transition pixels.
		_check(_texels(read,Rect2i(4,4,7,4)) ==
			"e23236db8d2e214a8a5a9600183c1ba0d5fc66a4ccae975c5d4d5cc6222e270f", "Original crown tip paint")
		_check(_texels(read,Rect2i(4,19,6,5)) ==
			"2c55b1570105a291c70ea39b50613317c189ebf812db017d940774cb54bb877f", "Original crown lower paint")
		_check(_texels(read,Rect2i(5,25,6,4)) ==
			"76afbbbf244b73b9002c8fea6d1a300903d3db5fc9b20f717ade4732b9a59ee0", "Original bark paint")
		var actual := {}
		for y in 32:
			for x in range(24,56):
				actual[read.get_pixel(x,y).to_html(false)] = true
		_check(actual.size() == 4, "The broad crown retains 4 exact leaf shades without lawn pixels")
		for ink in actual: _check(palette.has(ink),"Broad palette stays inside the parent source sprite")
	var turf := town.terrain.get_node("VerdanturfTurf") as MeshInstance3D
	var tri := turf.mesh.get_faces()
	var common := 0
	for i in range(0,tri.size(),3):
		var c := (tri[i]+tri[i+1]+tri[i+2])/3.0
		if c.y < 0 and c.x < 0 and c.z < 16:
			common += 1
	_check(common == 0, "No duplicate decorative ground on Route116's apron")
	if manager._town_scene != null:
		var path: CanvasLayer = manager._town_scene.linked_route_116
		_check(path != null, "Route 116 shares the stage")
		if path != null:
			for tree: Vector2i in path.trees:
				_check(tree.x < 64 or tree.y < path.map_height,"No decorative round trees enter Verdanturf border")
		var road := manager._town_scene.linked_route_117 as Route
		_check(road != null and road.terrain.has_node("Route117Broadleaf"),"Distinct large grove only where paired metatiles exist")
		if road != null:
			var seam := road.terrain.get_node_or_null("Saplings") as MultiMeshInstance3D
			_check(seam != null and inside != null and seam.multimesh.mesh.get_faces()==inside.multimesh.mesh.get_faces(),
				"Same canonical sapling mesh across east seam")
	manager.queue_free()
	await process_frame
	print("Verdanturf atlas tree species and shared apron: %d failures." % failures)
	quit(int(failures != 0))

func _check(ok: bool, why: String) -> void:
	if not ok:
		push_error(why)
		failures += 1


# Order-independent, quantized triangle positions of the stored legacy mesh.
# The comparison permits splitting the trunk into a separate draw batch.
func _shape_fingerprint(meshes: Array[Mesh]) -> String:
	var faces := PackedStringArray()
	for mesh in meshes:
		var points := mesh.get_faces()
		for i in range(0,points.size(),3):
			var triangle := PackedStringArray()
			for p in points.slice(i,i+3):
				triangle.append(str(Vector3i((p*10000.).round())))
			triangle.sort()
			faces.append("/".join(triangle))
	faces.sort()
	return ";".join(faces).sha256_text()

func _texels(img: Image, region: Rect2i) -> String:
	var colors := PackedStringArray()
	for y in range(region.position.y,region.end.y):
		for x in range(region.position.x,region.end.x):
			colors.append(img.get_pixel(x,y).to_html())
	return "".join(colors).sha256_text()

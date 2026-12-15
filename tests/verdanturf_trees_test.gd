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
		var geometries := [inside.multimesh.mesh.get_faces(), margin.multimesh.mesh.get_faces()]
		var placed_box := inside.multimesh.mesh.get_aabb()
		var border_box := margin.multimesh.mesh.get_aabb()
		_check((placed_box.size-border_box.size).length()<.01 and (placed_box.position-border_box.position).length()<.01,
			"The decorative border keeps the same one-cell silhouette")
		_check(geometries[1].size() < geometries[0].size()*.65,
			"Decorative border omits hidden underside triangles")
		for cell: Vector2i in town._terrain_groups.trees:
			_check(town.town.map_data.grid[cell.y][cell.x].collision_blocked, "Only original blocked cells")
		var aabb := inside.multimesh.mesh.get_aabb()
		var separated := _connected_pieces(geometries[0])
		_check(separated >= 50, "Individual leaf meshes form folded, separate pieces, not one shell")
		var far := Forest.crown(Forest.SMALL,true)
		var near_bounds := inside.multimesh.mesh.get_aabb()
		var afar := far.get_aabb()
		_check((near_bounds.size-afar.size).length()<.055 and (near_bounds.position-afar.position).length()<.055,
			"Trees in decorative, distant chunks keep the very same silhouette")
		_check(far.get_faces().size() < geometries[0].size()*.60,"Nonplayable distant border uses fewer actual triangles")
		var rooted := Forest.trunk(Forest.SMALL)
		var wood := rooted.get_aabb()
		_check(wood.end.y > 1.15 and wood.size.x > .59 and wood.size.z > .55,
			"Real branch reaches and buttress roots are not a short paint prism")
		var broad := Forest.crown(Forest.BROAD)
		var spread := broad.get_aabb().size
		_check(aabb.size.x > .9 and aabb.size.x < 1.065 and aabb.size.z > .69 and aabb.end.y > 1.38,
			"Small tree preserves slender, full-volume one-cell silhouette")
		_check(spread.x > 1.82 and spread.x < 2.13 and spread.z > 1.5 and broad.get_aabb().end.y > 2.24,
			"Rounded large canopy has a true two-cell, tiered envelope")
		var palette := {}
		var texture: Texture2D = inside.material_override.get_shader_parameter("tex")
		for color: Color in Forest.LEAF_INKS:
			palette[color.to_html(false)] = true
		var read := texture.get_image()
		for area: Rect2i in [Rect2i(0,0,16,32),Rect2i(24,0,32,32)]:
			var actual := {}
			for y in area.size.y:
				for x in area.size.x:
					var ink := read.get_pixelv(area.position+Vector2i(x,y)).to_html(false)
					actual[ink] = true
			_check(actual.size() == 4, "Both rounded trees retain 4 exact original leaf shades, no lawn pixels")
			for ink in actual: _check(palette.has(ink),"Palette stays inside the parent source sprite")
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

# Use welded positions, not the array's UV and normal splits.
func _connected_pieces(points: PackedVector3Array) -> int:
	var vertex_faces := {}
	var count := points.size()/3
	for j in points.size():
		var key := Vector3i((points[j] * 10000).round())
		if not vertex_faces.has(key):
			vertex_faces[key] = []
		vertex_faces[key].append(j/3)
	var seen := {}
	var result := 0
	for face in count:
		if seen.has(face): continue
		var todo := [face]
		seen[face] = true
		var head := 0
		while head < todo.size():
			var vs := int(todo[head])*3
			head += 1
			for j in 3:
				var key := Vector3i((points[vs+j]*10000).round())
				for next: int in vertex_faces[key]:
					if seen.has(next): continue
					todo.append(next)
					seen[next] = true
		if todo.size() >= 6:
			result += 1
	return result

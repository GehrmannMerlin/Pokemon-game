extends SceneTree
## Check Route 115's existing gameplay grid against restored shore geometry.
const Manager := preload("res://scripts/maps/map_manager.gd")
const Route := preload("res://scenes/story/route_115_view.gd")
const Rustboro := preload("res://scenes/story/rustboro_city.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var manager := Manager.new()
	root.add_child(manager)
	if not await manager.open_map_at_cell(&"route_115", Vector2i(10, 71), Vector2i.UP):
		push_error("Route 115 is not reachable")
		quit(1)
		return
	manager.set_physics_process(false)
	var route := Route.new()
	manager.add_child(route)
	var cliff := route.terrain.get_node_or_null("SouthCoastalCliff") as MeshInstance3D
	_check(cliff != null and cliff.mesh != null, "Dedicated shared cliff profile")
	if cliff != null and cliff.mesh != null:
		var triangles := cliff.mesh.get_faces()
		var stair_crest := _highest(triangles, 12.25, 12.85, 70.2, 70.8)
		var coast_crest := _highest(triangles, 12.25, 12.85, 71.2, 72.85)
		_check(absf(stair_crest - Route.BANK) < .035
			and absf(stair_crest - coast_crest) < .035,
			"Stair cheek and right-hand coast have one level crest")
		_check(_has_turning_toe(triangles, 11.15, 11.85, 75.35, 76.0),
			"The cliff foot turns continuously into the first notch")
		_check(_has_turning_toe(triangles, 10.15, 10.85, 78.35, 79.0),
			"The cliff foot turns continuously toward the city seam")
		_check(_has_straight_cross_course(triangles, 11.65, 12.65, 76.0),
			"First bend keeps a level cross-run, with rounding only at each end")
		_check(_has_straight_cross_course(triangles, 10.65, 11.65, 79.0),
			"Second bend keeps a level cross-run, with rounding only at each end")
		_check(is_equal_approx(_highest(triangles, 8.999, 9.001, 70.82, 70.98), Route.SOUTH_SAND - .012),
			"Smooth west stair toe retains a sand floor, not an open wedge")
	_check(route.terrain.find_children("*", "CollisionObject3D").is_empty(), "No new physics colliders")
	_check(route._southern_cliffs.size() == 20, "Only the 20 authored shoreline rock cells")
	for cell in [Vector2i(9, 69), Vector2i(12, 71), Vector2i(11, 76), Vector2i(10, 79)]:
		_check(route._southern_cliffs.has(cell) and not route._sea.has(cell),
			"Solid source shore cell %s is not used as open water" % cell)
	for cell in [Vector2i(0, 65), Vector2i(0, 69), Vector2i(1, 73), Vector2i(2, 75), Vector2i(6, 77)]:
		_check(route._sea.has(cell) and not route._southern_cliffs.has(cell),
			"Rounded offshore reefs are not wall segments: %s" % cell)
	_check(is_equal_approx(route._height(Vector2i(10, 69)), Route.BANK) and
		is_equal_approx(route._height(Vector2i(10, 71)), Route.SOUTH_SAND) and
		is_equal_approx(route._height(Vector2i(9, 75)), Route.WATER_LEVEL),
		"The upper land, sand and water remain three separate elevations")
	for x in [10, 11]:
		for y in [69, 70, 71]:
			var cell := Vector2i(x, y)
			_check(not route._southern_cliffs.has(cell), "Stair corridor is unobstructed %s" % cell)
			for dy in [-1, 1]:
				var next := cell + Vector2i(0, dy)
				if next.y in [69, 70, 71]:
					_check(manager.player.can_enter(cell, next), "Two-way stair movement %s -> %s" % [cell, next])
	_check(manager.player.can_enter(Vector2i(10, 71), Vector2i(9, 71)), "Beach remains walkable")
	_check(not manager.player.can_enter(Vector2i(10, 69), Vector2i(9, 69)), "The rock boundary still blocks walking")
	_check(not manager.player.can_enter(Vector2i(8, 73), Vector2i(8, 74)), "The ocean still blocks walking")
	var join: Dictionary
	if cliff != null:
		join = _profile(cliff, 80.0)
		_check(join.size() == 5, "Five shared vertices at the Route 115 edge without a redundant end cap")
	manager.queue_free()
	await process_frame

	manager = Manager.new()
	root.add_child(manager)
	if not await manager.open_map_at_cell(&"rustboro_city", Vector2i(21, 0), Vector2i.DOWN):
		push_error("Rustboro is not reachable")
		quit(1)
		return
	var city := Rustboro.new()
	city.clip_north = true
	manager.add_child(city)
	var city_cliff := city.terrain.get_node("RustboroBreakwater") as MeshInstance3D
	_check(join == _profile(city_cliff, 0.0), "Rustboro and Route 115 share the exact same 3D cliff profile at the join")
	var shore := city.terrain.get_node("Shore") as MeshInstance3D
	var phantom_seam := 0
	for vertex in shore.mesh.get_faces():
		if absf(vertex.z) < .015 and vertex.x > .1 and vertex.x < 9.85:
			phantom_seam += 1
	_check(phantom_seam == 0, "No fake shore strip between the two water meshes")
	manager.queue_free()
	await process_frame
	print("Route115 coast: 20 source cliff cells, joined water, exact five-point seam and two-way stairs; %d failures." % failures)
	quit(1 if failures else 0)

func _profile(node: MeshInstance3D, z: float) -> Dictionary:
	var result := {}
	for vert in node.mesh.get_faces():
		if is_equal_approx(vert.z, z) and vert.x >= 9.9 and vert.x < 11.01:
			result[Vector2i(roundi(vert.x * 1000.0), roundi(vert.y * 1000.0))] = true
	return result

func _check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		push_error(detail)


func _highest(verts: PackedVector3Array, xmin: float, xmax: float, zmin: float, zmax: float) -> float:
	var high := -INF
	for p in verts:
		if p.x > xmin and p.x < xmax and p.z > zmin and p.z < zmax:
			high = maxf(high, p.y)
	return high

func _has_turning_toe(verts: PackedVector3Array, xmin: float, xmax: float, zmin: float, zmax: float) -> bool:
	for p in verts:
		if p.x > xmin and p.x < xmax and p.z > zmin and p.z < zmax and p.y <= Route.WATER_LEVEL:
			return true
	return false

func _has_straight_cross_course(verts: PackedVector3Array, xmin: float, xmax: float, row: float) -> bool:
	for i in range(0, verts.size(), 3):
		for edge in 3:
			var a := verts[i + edge]
			var b := verts[i + (edge + 1) % 3]
			if a.x <= xmin or a.x >= xmax or b.x <= xmin or b.x >= xmax:
				continue
			if a.z <= row - .6 or a.z >= row or absf(a.z - b.z) > .001:
				continue
			if absf(a.y - Route.BANK) < .003 and absf(b.y - Route.BANK) < .003 and absf(a.x - b.x) > .45:
				return true
	return false

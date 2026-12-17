extends SceneTree
## Verify original MapCatalog footprint against the 3D silhouette at
## vertex level. Raised shelves never add movement or event geometry.
const Manager := preload("res://scripts/maps/map_manager.gd")
const Route := preload("res://scenes/story/route_117.gd")
const SOURCE_HILL := [104,105,106,112,113,114,115,116,117,120,121,122,123,124,125]
const HIGH := Rect2i(33,1,3,2)
const LOWER := 1.03
const UPPER := 2.18
const TRIAL := [Vector2i(35,4),Vector2i(37,3)]
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var manager := Manager.new()
	root.add_child(manager)
	if not await manager.open_map(&"route_117",&"validation_spawn"):
		push_error("Route 117 did not load")
		quit(1)
		return
	manager.set_physics_process(false)
	var view: Route
	if manager._town_scene == null and DisplayServer.get_name() == "headless":
		view = Route.new()
		manager.add_child(view)
	elif manager._town_scene:
		view = manager._town_scene.linked_route_117 as Route
		if manager._town_scene is Route:
			view = manager._town_scene
	var cliff := view.terrain.get_node_or_null("Bluffs") as MeshInstance3D if view != null else null
	_check(cliff != null and cliff.mesh != null, "Authored hill has its own renderer batch")
	if cliff == null:
		quit(1)
		return
	var grid: Array = manager.current_map_data.grid
	var expected := {}
	for z in grid.size():
		for x in grid[z].size():
			if SOURCE_HILL.has(int(grid[z][x].metatile_id)):
				var c := Vector2i(x,z)
				expected[c] = snappedf(UPPER if HIGH.has_point(c) else LOWER,.01)
	var faces := cliff.mesh.get_faces()
	var bounds := cliff.mesh.get_aabb()
	_check(bounds.position.is_equal_approx(Vector3(32,0,1)) and bounds.end.is_equal_approx(Vector3(38,UPPER,5)),
		"Cap extents match the source footprints, not background grass")
	var caps := {}
	var cap_corners := {}
	var cap_areas := {}
	var rounded := {}
	var rim := {}
	var fractures := 0
	var front := {}
	var escaped := 0
	for i in range(0,faces.size(),3):
		var p := faces[i]
		var q := faces[i+1]
		var r := faces[i+2]
		var mid := (p+q+r)/3.0
		var c := Vector2i(floori(mid.x),floori(mid.z))
		var double_area := absf((q-p).cross(r-p).y)
		if is_equal_approx(p.y,q.y) and is_equal_approx(p.y,r.y) and double_area > .0001:
			caps[c] = snappedf(p.y,.01)
			cap_areas[c] = cap_areas.get(c,0.0) + .5*double_area
			if not cap_corners.has(c):
				cap_corners[c] = {}
			for vertex in [p,q,r]:
				var corner := Vector2i(roundi(vertex.x),roundi(vertex.z))
				if Vector2(vertex.x,vertex.z).is_equal_approx(Vector2(corner)):
					cap_corners[c][corner] = true
				else:
					if not rounded.has(c):
						rounded[c] = {}
					rounded[c][_point_key(vertex)] = true
		else:
			for vertex in [p,q,r]:
				if is_equal_approx(vertex.y,LOWER):
					rim[_point_key(vertex)] = true
			var norm := (q-p).cross(r-p).normalized()
			if absf(norm.y)>.016 and absf(norm.y)<.92:
				fractures += 1
			if p.z==5 and q.z==5 and r.z==5:
				front[floori(mid.x)] = true
			if not expected.has(c) and not expected.has(c+Vector2i.UP) and not expected.has(c+Vector2i.LEFT):
				escaped += 1
	_check(caps == expected and caps.size() == 22,"Exactly 22 flat cells in two authored-backed shelf outlines")
	for c: Vector2i in expected:
		var area: float = cap_areas.get(c,0.0)
		if not TRIAL.has(c):
			_check(not rounded.has(c) and is_equal_approx(area,1.0),"Original full-square shelf at %s" % c)
			continue
		var points: Dictionary = rounded.get(c,{})
		_check(points.size() >= 5 and .98 < area and area < .997 and not cap_corners.get(c,{}).has(c+Vector2i.ONE),
			"Only exposed southeast corner of %s has a short radius" % c)
		var east_tangent := Vector3(c.x+1,LOWER,c.y+.76)
		var south_tangent := Vector3(c.x+.76,LOWER,c.y+1)
		_check(points.has(_point_key(east_tangent)) and points.has(_point_key(south_tangent)),
			"Rounded cliff leaves straight adjacent rock faces at %s" % c)
		for v: Vector2i in points:
			_check(rim.has(v),"Curved cap meets its vertical rock face exactly at %s" % v)
		_check(int(grid[c.y][c.x].collision)==1,"Bevel leaves original solid map cell at %s" % c)
	_check(fractures > 85 and front.size()==4 and escaped == 0,
		"Continuous straight base and visible shallow face folds, no out-of-footprint spikes")
	# Only contour boundaries have full-height sides. Interior top
	# seams share exact endpoints between same-level adjacent cells.
	for c: Vector2i in expected:
		for dir: Vector2i in [Vector2i.RIGHT,Vector2i.DOWN]:
			var n := c+dir
			if expected.get(n,-1)!=expected[c]:
				continue
			var a := c+dir
			var b := a+Vector2i(dir.y,dir.x)
			var left: Dictionary = cap_corners.get(c,{})
			var right: Dictionary = cap_corners.get(n,{})
			_check(left.has(a) and left.has(b) and right.has(a) and right.has(b),
				"Shared cap seam for %s -> %s" % [c,n])
	_check(not manager.player.can_enter(Vector2i(33,6),Vector2i(33,5)),
		"Original pasture fence still blocks entry, with no new collider")
	_check(view.terrain.find_children("*","CollisionObject3D",true,false).is_empty(),"Visuals do not add collisions")
	manager.queue_free()
	await process_frame
	print("Route 117 original-footprint rock tiers: %d failures." % failures)
	quit(int(failures>0))

func _point_key(v: Vector3) -> Vector2i:
	return Vector2i(roundi(v.x*10000.0),roundi(v.z*10000.0))

func _check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		push_error(reason)

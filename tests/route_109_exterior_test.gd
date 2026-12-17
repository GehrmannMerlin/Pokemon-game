extends "res://tests/tiled_roof_geometry_test.gd"
## The live mesh, not a stand-in, must keep the two roof slopes, the
## recessed door on the original warp and the beach furniture placement.

func _run() -> void:
	var renderer := load("res://scenes/story/route_109_view.gd") as Script
	if not _check(renderer != null and renderer.can_instantiate(), "Route 109 renderer"):
		quit(1)
		return
	var data := Data.new()
	root.add_child(data)
	data.build(Maps.load_map(&"route_109_beach"), true)
	var view: CanvasLayer = renderer.new()
	view.world = SubViewport.new()
	root.add_child(view.world)
	view.town = data
	root.add_child(view)
	var house := view.terrain.get_node_or_null("route_109_seashore_house") as MeshInstance3D
	if _check(house != null and house.mesh != null, "Solid Seashore House"):
		_profile(house, "Seashore House")
		var box := house.mesh.get_aabb()
		_check(box.size.x > 4.8 and box.size.x <= 5.02 and box.size.z >= 3.0, "Original footprint")
		var tris := house.mesh.get_faces()
		var portal := Vector3(12.5, .65, 6) - house.position
		for offset: float in [-.35, 0., .35]:
			var reveal := _ray(tris, portal + Vector3.RIGHT * offset, Vector3.BACK) - 20.0
			_check(reveal > .28 and reveal < 1.2, "Recessed opening aligned to warp")
		for h: float in [.14, .42, 1.3]:
			_check(_ray(tris, Vector3(2.5, h, 4.), Vector3.BACK) > 20.5, "No trim across entrance")
		for offset: float in [-.7, .7]:
			_check(absf(_ray(tris, portal + Vector3.RIGHT * offset, Vector3.BACK) - 20) < .25, "Solid door jambs")
		for x in range(1, 10):
			var aft := Vector3(x * .5, 2., box.position.z)
			var fore := Vector3(x * .5, 2., box.end.z)
			_check(_ray(tris, aft, Vector3.BACK) < 19.6, "No rear eave visible from front")
			_check(absf(_ray(tris, fore, Vector3.BACK) - 20) < .15, "Closed front eave")
			_check(absf(_ray(tris, aft, Vector3.FORWARD) - 20) < .15, "Closed back eave")
	var umbrellas := 0
	for child in view.terrain.get_children():
		if child.name.begins_with("Parasol"):
			umbrellas += 1
			var cell := Vector2i(roundi(child.position.x) - 1, floori(child.position.z) - 2)
			_check(int(data.map_data.grid[cell.y][cell.x].metatile_id) in [738, 740, 742], "Native parasol anchor")
			# The southern shadow may obscure a character a full step below
			# the pole; the canopy should fade, not suggest a collision.
			var foot := Vector2(cell) + Vector2(1.5, 2.5)
			_check(view.occluders[child].has_point(foot), "Canopy fades for the walkable southern lane")

	_check(umbrellas == 12, "Three blue, six coral and three green parasols")
	_check(view.terrain.has_node("SunLoungers") and view.terrain.has_node("AirMattresses"), "Beach furniture")
	# A partially sandy water tile must not generate a dry walkable-looking plane.
	var dry := view.terrain.get_node("Beach") as MeshInstance3D
	var shore_ids := [291, 293, 299, 300, 301, 325, 326]
	var dry_on_shore := 0
	var faces: PackedVector3Array = dry.mesh.get_faces()
	for i in range(0, faces.size(), 3):
		var v := (faces[i] + faces[i+1] + faces[i+2]) / 3.0
		var p := Vector2i(floori(v.x), floori(v.z))
		if p.x in range(40) and p.y in range(28) and int(data.map_data.grid[p.y][p.x].metatile_id) in shore_ids:
			dry_on_shore += 1
	_check(dry_on_shore == 0, "Shallow water never looks like an elevated dry sand apron")
	var wash := view.terrain.get_node_or_null("SubmergedSand") as MeshInstance3D
	if _check(wash != null and wash.mesh != null, "Original partial-shore silhouettes stay visible under the sea"):
		var paint := wash.material_override as StandardMaterial3D
		_check(absf(wash.mesh.get_aabb().position.y + .091) < .001 and paint != null
				and paint.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and paint.albedo_color.a < .7,
			"Shore sand is blue-tinted, see-through and level with the water")
	var foam := view.terrain.get_node_or_null("BeachWaterline") as MeshInstance3D
	if _check(foam != null and foam.mesh != null, "Foam marks the true movement frontier"):
		var seam_crossings := 0
		for v: Vector3 in foam.mesh.get_faces():
			if v.z < .02 and v.x > 8.0 and v.x < 36.0: seam_crossings += 1
		_check(seam_crossings == 0, "No foam crosses the legal city connection")
	_check(view.terrain.find_children("*", "CollisionObject3D").is_empty(), "No 3D physics added")
	_city_edge()
	print("Route 109 exterior: %d failures." % failures)
	quit(0 if failures == 0 else 1)

func _city_edge() -> void:
	var data := Data.new()
	root.add_child(data)
	data.build(Maps.load_map(&"slateport_city"), true)
	var view: CanvasLayer = preload("res://scenes/story/slateport_city.gd").new()
	view.world = SubViewport.new()
	root.add_child(view.world)
	view.town = data
	view.clip_south = true
	root.add_child(view)
	var wet := view.terrain.get_node_or_null("SlateportSubmergedSand") as MeshInstance3D
	if _check(wet != null and wet.mesh != null, "City shore sand silhouettes sit in the water, not on a dry apron"):
		var centers := {}
		var vertices := wet.mesh.get_faces()
		for n in range(0, vertices.size(), 3):
			var center := (vertices[n]+vertices[n+1]+vertices[n+2])/3.0
			centers[Vector2i(floori(center.x),floori(center.z))] = true
		for cell: Vector2i in [Vector2i(39,54), Vector2i(39,55), Vector2i(39,56),
				Vector2i(2,57), Vector2i(5,57), Vector2i(36,57), Vector2i(39,57),
				Vector2i(5,58), Vector2i(6,58), Vector2i(7,58), Vector2i(36,58), Vector2i(7,59), Vector2i(36,59)]:
			var source_warm := 0
			for y in 16:
				for x in 16:
					var c: Color = view.art.get_pixelv(cell * 16 + Vector2i(x, y))
					if c.r > c.b * 1.3:
						source_warm += 1
			_check(view._sea.has(cell) and not view._ground_cells.has(cell)
					and centers.has(cell) == (source_warm > 0),
				"City shore is visibly water, retaining only actual native sand: %s" % cell)
		_check(absf(wet.mesh.get_aabb().position.y + .091) < .001, "City sand level matches the Route 109 shallows")
	var curb := view.terrain.get_node_or_null("SouthQuayStoneCurbs") as MeshInstance3D
	if _check(curb != null and curb.mesh != null, "Solid curbs explain the otherwise hidden stair-side obstacles"):
		var tris := curb.mesh.get_faces()
		for pos: Vector2 in [Vector2(16.25,57.5), Vector2(20.75,54.5), Vector2(20.75,55.5),
				Vector2(20.75,56.5), Vector2(20.75,57.5), Vector2(28.25,54.5), Vector2(28.25,55.5),
				Vector2(31.25,56.5), Vector2(31.25,57.5), Vector2(34.75,56.5), Vector2(34.75,57.5), Vector2(37.75,54.5), Vector2(37.75,55.5)]:
			_check(_ground_y(tris,pos) > .23, "Raised curb at %s" % pos)
		for pos: Vector2 in [Vector2(18.5,58.5), Vector2(32.5,58.5), Vector2(35.5,59.5)]:
			_check(_ground_y(tris,pos) < 0.0, "Original stair approaches stay open %s" % pos)
	view.queue_free()
	data.queue_free()

func _ground_y(tris: PackedVector3Array, pos: Vector2) -> float:
	var y := -1.0
	for n in range(0,tris.size(),3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(pos.x,2,pos.y), Vector3.DOWN,
			tris[n],tris[n+1],tris[n+2])
		if hit != null:
			y = maxf(y,hit.y)
	return y

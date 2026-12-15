extends SceneTree
## Check authentic geometry against the actual warp cells and sidewalk;
## works in both standalone headless renderer and the linked game world.
const Manager := preload("res://scripts/maps/map_manager.gd")
const Exterior := preload("res://scenes/story/verdanturf_town.gd")
var failures := 0

func _initialize() -> void:
	_validate.call_deferred()

func _validate() -> void:
	var manager := Manager.new()
	root.add_child(manager)
	if not await manager.open_map(&"verdanturf_town", &"validation_spawn"):
		push_error("Could not open Verdanturf")
		quit(1)
		return
	manager.set_physics_process(false)
	var view: Exterior
	if DisplayServer.get_name() == "headless":
		view = Exterior.new()
		manager.add_child(view)
	elif manager._town_scene:
		view = manager._town_scene.linked_verdanturf as Exterior
	if view == null:
		push_error("No Verdanturf renderer in MapManager")
		quit(1)
		return
	var offset := Vector2(view.terrain.position.x, view.terrain.position.z)
	_check(view.occluders.size() == 6, "All six building volumes")
	var door_count := 0
	for e: Dictionary in manager.current_map_data.warp_events:
		var kind: String = e.target_map
		var cell := Vector2i(e.cell.x, e.cell.y)
		var model := view.terrain.get_node_or_null(kind) as MeshInstance3D
		_check(model != null, "No 3D piece for " + kind)
		if model == null:
			continue
		door_count += 1
		var aabb := model.mesh.get_aabb()
		var faces := model.mesh.get_faces()
		if kind == "rusturf_tunnel":
			_check(cell == Exterior.PORTAL and e.target_warp_id == "1", "Original Verdanturf tunnel entry")
			_check(aabb.size.y > 2.1 and aabb.size.z > .9, "Cave headroom and rock thickness")
			# Probe the centre and both halves of the doorway. The sculpted
			# wall may taper at the edges but the middle must reach the
			# recessed dark rear, never terminate against the outside face.
			for x: float in [8.26, 8.49, 8.74]:
				for y: float in [.44, 1.08]:
					var start := Vector3(x, y, 2.20)
					var hit: Variant = _nearest_hit(faces, start, Vector3.FORWARD)
					_check(hit is Vector3 and hit.z < 1.40, "Real depth through %f, %f" % [x,y])
			continue
		_check(aabb.size.y > 2.7 and aabb.size.z > 2.62, "Grounded and dimensional " + kind)
		var reach := cell.y + 1.0
		_check(absf(model.position.z + aabb.end.z - reach) < .28, "Approach lines up: " + kind)
		var span: Vector2 = Vector2(INF, -INF)
		var depth_steps := {}
		var ink := {}
		var arrays := model.mesh.surface_get_arrays(0)
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var texel := Vector2(view.art.get_size())
		var source := cell
		if kind == "verdanturf_house":
			source = Vector2i(1, 14)
		var door_texels := Rect2(Vector2(source) * 16, Vector2(16,16))
		for i in faces.size():
			var p := faces[i] + model.position
			var pixel := uv[i] * texel
			if p.y > 2.08:
				depth_steps[snappedf(p.z, .03)] = true
				ink[view.art.get_pixelv(Vector2i(pixel)).to_html(false)] = true
			if p.y < .31 and absf(p.z - reach) < .3 and absf(p.x - cell.x - .50) < .57 and door_texels.has_point(pixel):
				span.x = minf(span.x, p.x)
				span.y = maxf(span.y, p.x)
		_check(span.x < cell.x + .26 and span.y > cell.x + .74, "Physical door at authored bay: " + kind)
		_check(depth_steps.size() > 9, "Roof depth folds for " + kind)
		if kind == "verdanturf_battle_tent_lobby":
			_check(ink.has("ffbd83") and ink.has("ffffff"), "Original orange and white shell colors")
			# In side view the vestibule floor and wall must actually join
			# the main body. The empty corner on the earlier facade failed
			# these three depths although its front screenshot looked fine.
			for z: float in [3.85,4.19,4.51]:
				var left_ray: Variant = _nearest_hit(faces, Vector3(-1,.76,z), Vector3.RIGHT)
				var right_ray: Variant = _nearest_hit(faces, Vector3(6,.76,z), Vector3.LEFT)
				_check(left_ray is Vector3 and right_ray is Vector3, "Solid vestibule at depth %f" % z)
				if left_ray is Vector3 and right_ray is Vector3:
					_check(absf(left_ray.x + right_ray.x - 5.0) < .013,
						"Symmetric side structure at depth %f" % z)
			_check_tent_supports(model, faces, view.art, uv)
		elif kind.ends_with("house"):
			_check(ink.has("399c5a") and ink.has("9cffbd") and ink.has("decd83"), "Original green tiles and golden ridge")
		view._sync_terrain(offset + Vector2(cell.x + .5, model.position.z - .65))
		_check(model.material_override == view.faded, "Rear occlusion " + kind)
		var window := model.get_node_or_null("BluePanoramaGlass") as MeshInstance3D
		if window:
			_check(is_equal_approx(window.material_override.get_shader_parameter("presence"), .14), "Pane follows rear fade")
		view._sync_terrain(offset + Vector2(cell) + Vector2(.5, 1.5))
		_check(model.material_override == view.material, "Front opacity " + kind)
		if window:
			_check(is_equal_approx(window.material_override.get_shader_parameter("presence"), 1.0), "Pane is visible normally")
	_check(door_count == 7, "All map entry cells accounted for")
	var a := view.terrain.get_node("verdanturf_friendship_house") as MeshInstance3D
	var b := view.terrain.get_node("verdanturf_house") as MeshInstance3D
	var c := view.terrain.get_node("verdanturf_wanda_house") as MeshInstance3D
	_check(a.mesh == b.mesh and a.mesh != c.mesh, "Reuse identical homes, preserve Wanda's extra bay")
	var turf := view.terrain.get_node("VerdanturfTurf") as MeshInstance3D
	_check(turf.mesh.get_aabb().position.z == 0 and turf.mesh.get_aabb().end.x == 20, "No ground overlap on north/east seams")
	for label in ["VerdanturfBluffs", "VerdanturfPickets", "VerdanturfPlanters", "VerdanturfWildflowers"]:
		var feature := view.terrain.get_node_or_null(label) as MeshInstance3D
		_check(feature != null and feature.mesh.get_faces().size() > 12, "Scenery " + label)
	var cliff := view.terrain.get_node("VerdanturfBluffs") as MeshInstance3D
	var flat_tiers := {}
	var facets := 0
	var points := cliff.mesh.get_faces()
	for i in range(0, points.size(), 3):
		if is_equal_approx(points[i].y, points[i + 1].y) and is_equal_approx(points[i].y, points[i + 2].y):
			flat_tiers[roundi(points[i].y * 100)] = true
		elif not is_equal_approx(points[i].z, points[i + 1].z) or not is_equal_approx(points[i].x, points[i + 1].x):
			facets += 1
	_check(flat_tiers.has(297) and flat_tiers.has(159), "Top planes are level on both source terraces")
	_check(facets > 150 and cliff.mesh.get_aabb().position.z >= 0, "Internal rock facets preserve the boundary")
	var forest := view.terrain.get_node("VerdanturfSaplings") as MultiMeshInstance3D
	_check(forest.multimesh.instance_count == 25, "Original 25 on-map foliage clusters")
	manager.queue_free()
	await process_frame
	print("Verdanturf exterior: %d entries, %d failures." % [door_count, failures])
	quit(1 if failures else 0)

func _check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		push_error(reason)


func _nearest_hit(faces: PackedVector3Array, origin: Vector3, direction: Vector3) -> Variant:
	var nearest: Variant = null
	var distance := INF
	for i in range(0, faces.size(), 3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(origin, direction, faces[i], faces[i + 1], faces[i + 2])
		if hit is Vector3 and origin.distance_squared_to(hit) < distance:
			nearest = hit
			distance = origin.distance_squared_to(hit)
	return nearest


func _check_tent_supports(model: MeshInstance3D, faces: PackedVector3Array, atlas: Image, uv: PackedVector2Array) -> void:
	var datum := Exterior.TENT_AXIS
	var rims: Array[bool] = []
	for i in 128:
		var angle := TAU * i / 128.0
		var radial := Vector3(sin(angle),0,cos(angle)*.929)
		var from := datum + radial * 2.155 + Vector3.UP * 2.520
		var hit: Variant = _nearest_hit(faces, from, -radial)
		var delta := (hit as Vector3) - datum if hit is Vector3 else Vector3.ZERO
		rims.append(Vector2(delta.x,delta.z/.929).length() > 2.019)
	var ribs := 0
	for i in rims.size():
		if rims[i] and not rims[(i + 127) % 128]:
			ribs += 1
	_check(ribs == 8, "Eight modeled rib sectors, got %d" % ribs)
	var flared_ribs: Array[int] = []
	for i in Exterior.TENT_RIB_COUNT:
		var angle := Exterior.TENT_RIB_PHASE + TAU * i / Exterior.TENT_RIB_COUNT
		_check(rims[roundi(angle*128/TAU) % 128], "Rib axis %d" % i)
		var azimuth := Vector3(sin(angle),0,cos(angle)*.929)
		var foot := datum+azimuth*2.63 + Vector3.UP*.03
		var head := datum+azimuth*.89 + Vector3.UP*3.28
		var foot_hit: Variant = _nearest_hit(faces, foot, -azimuth)
		var head_hit: Variant = _nearest_hit(faces, head, Vector3.DOWN)
		_check(foot_hit is Vector3 and (foot_hit as Vector3).distance_to(foot) < .24,
			"Rib foot seats on base %d" % i)
		_check(head_hit is Vector3 and absf((head_hit as Vector3).y - Exterior.TENT_TOP) < .28,
			"Rib head seats under skylight %d" % i)
		# Rays start outside the installed mesh. Measure the actual
		# outward contour at the same meridian above, within and below
		# the blue band, including its two former inward kinks.
		var radii := PackedFloat32Array()
		for h: float in [2.633,2.46,2.24,2.02,1.951,1.79,1.51,1.22,.965,.856,.732,.517,.328,.157,.055]:
			radii.append(_rib_projection(faces,angle,h,0.0))
		var grows := true
		for k in range(1,radii.size()):
			if radii[k] - radii[k-1] <= .002:
				grows = false
		if grows:
			flared_ribs.append(i)
			var high := _rib_half_width(faces,angle,1.79,radii[5])
			var middle := _rib_half_width(faces,angle,1.22,radii[7])
			var low := _rib_half_width(faces,angle,.328,radii[12])
			_check(high < middle and middle < low, "Flared beam %d widens continuously: %s" % [i,[high,middle,low]])
			# Equal positive outward rates across glass and boot sleeves
			# detect a hidden bump despite otherwise ordered samples.
			var rate_a := (radii[6] - radii[5]) / (1.79-1.51)
			var rate_b := (radii[10] - radii[9]) / (.856-.732)
			_check(absf(rate_a - rate_b) < .005 and rate_a > .04, "No kink at either glass rim")
	_check(flared_ribs == [1,2,5,6], "Exactly four mirrored continuously flared side ribs: %s" % [flared_ribs])
	_check_glass_band(model,faces,uv,atlas)
	var radii := {}
	for v in faces:
		var radius := Vector2(v.x-datum.x,v.z-datum.z).length()
		if absf(v.y - Exterior.TENT_LENS_EDGE) < .001 and absf(radius - Exterior.TENT_LENS_RADIUS) < .001:
			radii[Vector2i(roundi(v.x * 1000),roundi(v.z * 1000))] = true
	_check(radii.size() == 64, "Circular rim seats lens: 64 equal-radius points")
	var lens_color := {}
	var alphas := {}
	for y in range(294,311):
		for x in range(atlas.get_width()-25,atlas.get_width()-9):
			var c := atlas.get_pixel(x,y)
			alphas[roundi(c.a * 255)] = true
			lens_color[c.to_html()] = true
	_check(alphas.size() == 1 and alphas.has(255) and lens_color.size() > 25, "No alpha holes in real lens texture")
	var center: Variant = _nearest_hit(faces, datum+Vector3.UP*3.4, Vector3.DOWN)
	var grazing: Variant = _nearest_hit(faces, datum+Vector3(.57,3.4,0), Vector3.DOWN)
	_check(center is Vector3 and grazing is Vector3 and (center as Vector3).y - (grazing as Vector3).y > .08,
		"Modeled shallow convex pane, not a painted cap")


func _rib_projection(faces: PackedVector3Array, angle: float, height: float, side_offset: float) -> float:
	var center := Exterior.TENT_AXIS
	var normal := Vector2(sin(angle),cos(angle))
	var lateral := Vector2(cos(angle),-sin(angle))
	var o := normal * 2.76 + lateral * side_offset
	var origin := center + Vector3(o.x,height,o.y*.929)
	var hit: Variant = _nearest_hit(faces,origin,Vector3(-normal.x,0,-normal.y*.929))
	if hit is Vector3:
		var d: Vector3 = hit - center
		return Vector2(d.x,d.z/.929).dot(normal)
	return -1.0

func _rib_half_width(faces: PackedVector3Array, angle: float, height: float, peak: float) -> float:
	var width := 0.0
	for i in range(1,44):
		var offset := i * .01
		if _rib_projection(faces,angle,height,offset) >= peak-.040:
			width = offset
	return width


func _check_glass_band(model: MeshInstance3D, faces: PackedVector3Array, uv: PackedVector2Array, atlas: Image) -> void:
	var glass := model.get_node_or_null("BluePanoramaGlass") as MeshInstance3D
	_check(glass != null and glass.material_override is ShaderMaterial, "Separate blue glass layer")
	if glass == null:
		return
	var mesh := glass.mesh.get_faces()
	var angles := {}
	for p in mesh:
		var d := p - Exterior.TENT_AXIS
		var projected := Vector2(d.x,d.z/.929)
		_check(absf(projected.length() - Exterior.TENT_GLAZE_RADIUS) < .001, "Constant radius of both glass edges")
		angles[Vector2i(roundi(p.x*1000),roundi(p.z*1000))] = true
	_check(angles.size() == 80 and glass.mesh.get_aabb().size.y > 1.0, "Continuous cylinder of glass")
	for h: float in [.56,2.275]:
		var nearest := INF
		var sample := Color.BLACK
		var start := Exterior.TENT_AXIS+Vector3(0,h,-3.2)
		for i in range(0,faces.size(),3):
			var hit: Variant = Geometry3D.ray_intersects_triangle(start,Vector3.BACK,faces[i],faces[i+1],faces[i+2])
			if hit is Vector3 and start.distance_squared_to(hit) < nearest:
				nearest = start.distance_squared_to(hit)
				sample = atlas.get_pixelv(Vector2i(uv[i] * Vector2(atlas.get_size())))
		_check(sample.r > .70 and sample.g > .75 and sample.b > .80, "White solid shell at height %f" % h)

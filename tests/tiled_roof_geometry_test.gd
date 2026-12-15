extends SceneTree
## Cross-section checks operate on the actual triangles used by the game,
## not source pixels or a detached illustration.
const Maps := preload("res://scripts/maps/map_catalog.gd")
const Data := preload("res://scenes/story/data_map.gd")
const WANTS := {
	"slateport_city": ["slateport_name_rater", "slateport_house", "SlateportAnnex", "slateport_fan_club"],
	"mauville_city": ["mauville_bike_shop", "mauville_house_1", "mauville_house_2"],
}
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var views := {}
	for id: String in ["slateport_city", "mauville_city", "verdanturf_town"]:
		var data := Data.new()
		root.add_child(data)
		data.build(Maps.load_map(StringName(id)))
		var script := load("res://scenes/story/" + id + ".gd") as Script
		if not _check(script != null and script.can_instantiate(), "Renderer for " + id):
			continue
		var view: CanvasLayer = script.new()
		var world := SubViewport.new()
		root.add_child(world)
		view.world = world
		view.town = data
		root.add_child(view)
		views[id] = view
		for roof_name: String in WANTS.get(id, []):
			var model := view.terrain.get_node_or_null(roof_name) as MeshInstance3D
			if _check(model != null and model.mesh != null, "Authored house " + roof_name):
				_profile(model, roof_name)
	if views.has("mauville_city"):
		_mauville_eaves(views.mauville_city)
	if views.has("slateport_city") and views.has("verdanturf_town"):
		_shared_tents(views.slateport_city, views.verdanturf_town)
	print("Tile roofs and shared pavilion: %d failures." % failures)
	quit(0 if failures == 0 else 1)

func _profile(model: MeshInstance3D, label: String) -> void:
	var bounds := model.mesh.get_aabb()
	var faces := model.mesh.get_faces()
	var samples := PackedFloat32Array()
	var sweep_x := bounds.position.x + bounds.size.x * .487
	var start := bounds.position.z + bounds.size.z * .035
	var end := bounds.end.z - bounds.size.z * .035
	var top := bounds.end.y + 1.0
	const STEPS := 270
	for i in STEPS + 1:
		var p := Vector3(sweep_x, top, lerpf(start, end, float(i) / STEPS))
		var y := -INF
		for k in range(0, faces.size(), 3):
			var a: Vector3 = faces[k]
			var b: Vector3 = faces[k + 1]
			var c: Vector3 = faces[k + 2]
			if p.x < minf(a.x, minf(b.x,c.x)) or p.x > maxf(a.x, maxf(b.x,c.x)) \
				or p.z < minf(a.z, minf(b.z,c.z)) or p.z > maxf(a.z, maxf(b.z,c.z)):
				continue
			var hit: Variant = Geometry3D.ray_intersects_triangle(p, Vector3.DOWN, a,b,c)
			if hit is Vector3:
				y = maxf(y, hit.y)
		samples.push_back(y)
	var peak := 0
	for i in samples.size():
		if samples[i] > samples[peak]:
			peak = i
	var rear := samples[mini(peak - 1, 18)] if peak > 0 else -INF
	var front := samples[maxi(peak + 1, STEPS - 18)] if peak < STEPS else -INF
	_check(peak > 22 and peak < STEPS - 22 and is_finite(front) and is_finite(rear)
		and samples[peak] - maxf(front, rear) > .27, label + ": independent lower front and rear eaves")
	# The authentic lap lip is measurable at every course. Ignore the
	# outside gutter and central ridge cap so neither can fake tile relief.
	var rear_laps := _laps(samples, 17, peak - 14)
	var front_laps := _laps(samples, peak + 14, STEPS - 17)
	print(label, ": physical course steps z− / z+ = ", rear_laps, " / ", front_laps)
	_check(rear_laps >= 2, label + ": rear slope must not be a single flat textured patch")
	_check(front_laps >= 2, label + ": front slope has dimensional overlapping courses")

func _laps(ys: PackedFloat32Array, a: int, b: int) -> int:
	var n := 0
	var last := -20
	for i in range(maxi(2,a), mini(ys.size() - 1,b)):
		var change := ys[i] - ys[i-1]
		var slope := .5 * ((ys[i-1] - ys[i-2]) + (ys[i+1] - ys[i]))
		var excess := absf(change - slope)
		# The linear fall of a steep but planar slope is not a lap lip.
		if is_finite(excess) and excess > .024 and excess < .23 and i - last > 4:
			last = i
			n += 1
	return n

func _mauville_eaves(view: CanvasLayer) -> void:
	# Test from ground level and from the actual 44-degree Story camera
	# rather than accepting an attractive overhead review in isolation.
	var parts: Array = WANTS.mauville_city.duplicate()
	parts.append("mauville_game_corner")
	for name: String in parts:
		var model := view.terrain.get_node_or_null(name) as MeshInstance3D
		if not _check(model != null, "Eave model: " + name):
			continue
		var metal := name == "mauville_game_corner"
		var y := 2.028 if metal else 1.874
		var face: PackedVector3Array = model.mesh.get_faces()
		var width: int = view.SHOPS[name].size.x
		var covered := 0
		for i in 11:
			var x := float(width) * (float(i) + .7) / 11.5
			var rear := Vector3(x, y, -.158 if metal else -.167)
			var front := Vector3(x, y, 3.729 if metal else 3.717)
			for angle: float in [0.0, .32, tan(deg_to_rad(44.0))]:
				var forward := Vector3(0, angle, 1).normalized()
				var back := Vector3(0, angle, -1).normalized()
				if _ray(face, rear, forward) < 19.6 and absf(_ray(face, rear, back) - 20) < .10 \
					and absf(_ray(face, front, forward) - 20) < .10:
					covered += 1
		_check(covered == 33, "Rear eave hidden only from front, both eaves visible from their own sides: " + name)

func _ray(tris: PackedVector3Array, target: Vector3, direction: Vector3) -> float:
	var origin := target + 20.0 * direction
	var closest := INF
	for i in range(0, tris.size(), 3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(origin, -direction, tris[i], tris[i + 1], tris[i + 2])
		if hit is Vector3:
			closest = minf(closest, origin.distance_to(hit))
	return closest

func _shared_tents(slate: CanvasLayer, verdanturf: CanvasLayer) -> void:
	var new := slate.terrain.get_node_or_null("slateport_battle_tent_lobby") as MeshInstance3D
	var old := verdanturf.terrain.get_node_or_null("verdanturf_battle_tent_lobby") as MeshInstance3D
	if not _check(new != null and old != null, "Both Tent exteriors are present"):
		return
	_check(new.mesh.get_faces() == old.mesh.get_faces(), "Same shell, eight supporting ribs, skylight and vestibule geometry")
	var shade := new.get_node_or_null("BluePanoramaGlass") as MeshInstance3D
	var source := old.get_node_or_null("BluePanoramaGlass") as MeshInstance3D
	if _check(shade != null and source != null, "Both use actual cylindrical glazing"):
		_check(shade.mesh.get_faces() == source.mesh.get_faces(), "Same accepted physical glass mesh in both cities")
		_check(shade.position.is_equal_approx(source.position), "Same local glass registration")
	for view: CanvasLayer in [slate, verdanturf]:
		var model := new if view == slate else old
		var target := "slateport_battle_tent_lobby" if view == slate else "verdanturf_battle_tent_lobby"
		for warp: Dictionary in view.town.map_data.warp_events:
			if warp.target_map == target:
				_check(absf(model.position.z + model.mesh.get_aabb().end.z - (float(warp.cell.y) + 1.0)) < .28,
					"Original door contact plane: " + target)

func _check(ok: bool, message: String) -> bool:
	if not ok:
		failures += 1
		push_error(message)
	return ok

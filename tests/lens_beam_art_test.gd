extends SceneTree
## Capture actual draw primitives; no viewport or random battle seed is needed.

const ART := "res://scenes/playtest/lens_beam_art.gd"

class View:
	var k := 1.0
	func screen_scale(_position: Vector2) -> float:
		return k

	func screen_point(pos: Vector2, height := 0.0) -> Vector2:
		return Vector2(pos.x, pos.y * 0.72 - height) * k


class Probe:
	var valid := true
	var batches := 0
	var paths: Array[PackedVector2Array] = []
	var bounds := Rect2()

	func check(points: PackedVector2Array, color: Color, width: float) -> void:
		if points.is_empty() or not (color.a > 0 and color.a <= 1 and width > 0):
			valid = false
			return
		if batches == 0:
			bounds = Rect2(points[0], Vector2.ZERO)
		for pt in points:
			valid = valid and pt.is_finite()
			bounds = bounds.expand(pt)
		batches += 1

	func draw_polyline(points: PackedVector2Array, color: Color, width: float, _aa := false) -> void:
		paths.append(points)
		check(points, color, width)

	func draw_line(a: Vector2, b: Vector2, color: Color, width: float, _aa := false) -> void:
		check(PackedVector2Array([a,b]), color, width)

	func draw_circle(center: Vector2, r: float, color: Color, _fill := true, _w := -1.0, _aa := false) -> void:
		check(PackedVector2Array([center - Vector2.ONE * r, center + Vector2.ONE * r]), color, r)

	func draw_colored_polygon(points: PackedVector2Array, color: Color) -> void:
		valid = valid and not Geometry2D.triangulate_polygon(points).is_empty()
		check(points, color, 1.0)


class Caster:
	var visible := true
	var visual := {"visible":false}
	var action_slot := 0
	var action_started := 0
	var sprite_scale := 1.35
	var height := 13.0
	var position := Vector2(610, 600)
	var facing := Vector2.RIGHT
	var windup_left := 14
	var key := ""
	func move_at(_i: int) -> Dictionary:
		return {"lens_beam_fx":key}


func _initialize() -> void:
	if not ResourceLoader.exists(ART):
		push_error("Missing lens/beam renderer")
		quit(1)
		return
	var art := load(ART) as GDScript
	var ok := art != null and art.can_instantiate()
	var count := 0
	if ok:
		for key: String in ["confusion", "hyper_beam"]:
			for k: float in [.28, .55, 1.0, 1.85]:
				for i in 8:
					if not _case(art, key, k, Vector2.from_angle(i * TAU / 8)):
						printerr("Invalid primitives: ", key, ", scale ", k, ", heading ", i)
						ok = false
					count += 1
	print("Lens/beam draw cases: ", count, " ", "PASS" if ok else "FAIL")
	quit(int(not ok))


func _case(art: GDScript, key: String, k: float, d: Vector2) -> bool:
	var v := View.new()
	v.k = k
	var f := Caster.new()
	f.key = key
	f.facing = d
	var target := Caster.new()
	target.position += d * 1000.0
	for age in 14:
		f.windup_left = 14 - age
		var charge := Probe.new()
		art.cast(charge, v, f, target, age)
		if not charge.valid or charge.batches == 0 or charge.bounds.size.length() > k * 340:
			return false
	var start := f.position + d * 14
	var shot := {"move":f.move_at(0), "direction":d, "source":f, "target":target, "position":start,
		"height":f.height, "frame":14, "release_frame":14}
	art.prepare(shot, false)
	if shot.position != start or shot.height != f.height or shot.direction != d:
		return false
	var release := Probe.new()
	art.flight(release, v, shot, 14)
	if not release.valid or release.batches == 0:
		return false
	f.position += Vector2(172, 92) # never drag the ray along with the caster
	var turn := start + d * 200 + d.orthogonal() * 80
	for i in range(1, 11):
		shot.position = start + d * (i * 40.0) + d.orthogonal() * (80.0 - 16.0 * absf(i - 5.0))
		shot.height = 13.0 + minf(i, 5) * 2
		if shot.has("path"):
			shot.path.add(shot.position, shot.height)
	var head := v.screen_point(shot.position, shot.height + 26.0)
	var center := head + d * 22 * k
	var active := Probe.new()
	var held := Probe.new()
	art.flight(active, v, shot, 24)
	art.held(held, v, shot, center, d, k, 6)
	if not active.valid or not held.valid or active.batches == 0 or held.batches == 0:
		return false
	if not shot.has("path"): return false
	var path: RefCounted = shot.path
	var count: int = path.points.size()
	art.prepare(shot, true)
	if shot.path != path or path.points.size() != count:
		return false
	if key == "hyper_beam":
		for drawing in [active, held]:
			var continuous := false
			for line: PackedVector2Array in drawing.paths:
				if line[0].distance_to(v.screen_point(start, 13 + 26.0)) > 22 * k:
					continue
				if line[-1].distance_to(head if drawing == active else center) > .01:
					continue
				for point in line:
					if point.distance_to(v.screen_point(turn, 23 + 26.0)) < .1:
						continuous = true
			if not continuous: return false
	else:
		# Broad luminous wave at the projectile, neither a tiny pellet nor a
		# sustained line back to the launch point. Preserve its bent trajectory.
		if active.bounds.size.length() < 196 * k or active.bounds.size.length() > 445 * k:
			return false
		if held.bounds.size.length() > 320 * k or active.bounds.has_point(v.screen_point(start, 13 + 26.0)):
			return false
		var followed_turn := false
		for line: PackedVector2Array in active.paths:
			for point in line:
				if point.distance_to(v.screen_point(turn, 23 + 26.0)) < 35 * k:
					followed_turn = true
		if not followed_turn: return false
	var kinds := {"lb_hit":18, "lb_miss":10}
	if key == "hyper_beam": kinds.lb_end = 12
	else: kinds.lb_confused = 28
	for kind: String in kinds:
		for left in range(kinds[kind], -1, -1):
			var burst := {"kind":kind, "style":key, "position":shot.position, "height":shot.height + 26.0,
				"direction":d, "max":kinds[kind], "left":left, "shot":shot}
			if kind == "lb_confused" or (kind == "lb_hit" and key == "confusion"):
				burst.victim = target
			var event := Probe.new()
			art.event(event, v, burst)
			if not event.valid or (left == 0 and event.batches != 0):
				return false
			if kind == "lb_hit" and key == "confusion" and left == 14:
				# The normal battle recoil can move a fighter several body widths.
				# Keep the light around that fighter, not on the old damage number.
				var face := v.screen_point(target.position, target.height + 26.0 * target.sprite_scale)
				if event.bounds.get_center().distance_to(face) > k * 8: return false
			if left == kinds[kind] - 2 and event.batches == 0:
				return false
	return true

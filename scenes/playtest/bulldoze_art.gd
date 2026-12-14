extends RefCounted
## A single-foot pressure wave, not a second traveling hitbox. The outer
## contour comes from the combat circle projected by the current camera.
## All cel motion is deterministic: no random draws on the gameplay stream.

const INK := Color("#38232c")
const CLAY := Color("#733c35")
const SOIL := Color("#ac6040")
const OCHRE := Color("#df9047")
const SAND := Color("#ffc768")
const IVORY := Color("#fff1b9")
const SLATE := Color("#594452")


static func draw(canvas: CanvasItem, fx: Dictionary) -> void:
	for op in geometry(fx):
		canvas.draw_colored_polygon(op.points, op.color)


static func geometry(fx: Dictionary) -> Array:
	var out := []
	var t := clampf(fx.progress, 0.0, 1.0)
	if t >= 1.0 and fx.phase != "windup":
		return out
	var scale := float(fx.get("scale", 1.0))
	match fx.phase:
		"windup", "cast":
			var rim: PackedVector2Array = fx.get("rim", PackedVector2Array())
			if rim.size() != 48:
				rim = PackedVector2Array()
				var rx := float(fx.radius)
				var ry := float(fx.get("radius_y", rx * 0.72))
				for i in 48:
					rim.append(fx.ground + Vector2.from_angle(i * TAU / 48.0) * Vector2(rx, ry))
			var center: Vector2 = fx.ground
			var foot: Vector2 = fx.origin
			# Keep the boot mark near the planted foot even if the pose leans out.
			# Bigger stones on the wider field, without scaling up the caster's foot.
			var unit := scale * clampf(sqrt(float(fx.radius) / (88.0 * scale)), 1.0, 2.25)
			for edge in rim:
				unit = minf(unit, center.distance_to(edge) / 60.0)
			foot = center + (foot - center).limit_length(minf(unit, scale) * 14.0)
			if fx.phase == "windup":
				_warning(out, center, foot, rim, unit, t)
			else:
				_stomp(out, center, foot, rim, unit, t)
			var court: PackedVector2Array = fx.get("court", PackedVector2Array())
			if court.size() == 4:
				return _clip_to_court(out, rim, court)
		"hit":
			_contact(out, fx.target, scale, t)
		"status":
			_slow(out, fx.target, scale, t)
	return out


# Clip the individual fills *after* building the ribbons: connecting a clipped
# rim first would draw a false hit boundary along the wall. Skip intact shapes.
static func _clip_to_court(ops: Array, rim: PackedVector2Array, court: PackedVector2Array) -> Array:
	var edges: Array[int] = []
	for i in court.size():
		var side := court[i] - court[i - 1]
		for vertex in rim:
			if side.cross(vertex - court[i - 1]) < 0.0:
				edges.append(i)
				break
	if edges.is_empty():
		return ops
	var clipped := []
	for op in ops:
		var inside := true
		var outside := false
		for i in edges:
			var side := court[i] - court[i - 1]
			var any_inside := false
			for vertex: Vector2 in op.points:
				if side.cross(vertex - court[i - 1]) >= 0.0:
					any_inside = true
				else:
					inside = false
			if not any_inside:
				outside = true
				break
		if outside:
			continue
		if inside:
			clipped.append(op)
			continue
		for part in Geometry2D.intersect_polygons(op.points, court):
			if not Geometry2D.triangulate_polygon(part).is_empty():
				clipped.append({"kind": "poly", "points": part, "color": op.color})
	return clipped


static func _fill(out: Array, points: PackedVector2Array, tint: Color, alpha: float) -> void:
	if alpha > 0.015:
		out.append({"kind":"poly", "points":points, "color":Color(tint, alpha)})


# Stamps are drawn in screen space on a projected footprint, with chunky
# angular cutouts instead of transparent, soft-edged particle textures.
static func _stamp(out: Array, p: Vector2, size: Vector2, shape: Array,
		tint: Color, alpha: float) -> void:
	if alpha <= 0.015:
		return
	var pts := PackedVector2Array()
	for i in range(0, shape.size(), 2):
		pts.append(p + Vector2(shape[i], shape[i + 1]) * size)
	_fill(out, pts, tint, alpha)


# A tapered ribbon following the supplied rim, never a hard-coded circle.
static func _rim_arc(out: Array, center: Vector2, rim: PackedVector2Array, start: int,
		length: int, outer: float, inner: float, tint: Color, alpha: float) -> void:
	if alpha <= 0.015:
		return
	var pts := PackedVector2Array()
	for i in range(length + 1):
		pts.append(center.lerp(rim[(start + i) % rim.size()], outer))
	for i in range(length, -1, -1):
		pts.append(center.lerp(rim[(start + i) % rim.size()], inner))
	_fill(out, pts, tint, alpha)


static func _warning(out: Array, center: Vector2, foot: Vector2, rim: PackedVector2Array,
		k: float, t: float) -> void:
	var press := smoothstep(0.0, 1.0, t)
	_fill(out, rim, OCHRE, 0.07 + 0.08 * press)
	for i in 8:
		var first := floori(i * rim.size() / 8.0)
		var count := floori((i + 1) * rim.size() / 8.0) - first
		_rim_arc(out, center, rim, first, count, 1.0, 0.925, INK, 0.51)
		_rim_arc(out, center, rim, first, count, 0.99, 0.95, SAND, 0.60 + 0.4 * press)
		var mid := first + count / 2
		_fill(out, [center.lerp(rim[mid - 1], 0.94), center.lerp(rim[mid], 0.85 - 0.10 * press),
			center.lerp(rim[mid + 1], 0.94)], IVORY, 0.36 + 0.62 * press)
		var p := foot.lerp(rim[mid], 0.50 + 0.09 * sin(i * 4.2) - 0.13 * press)
		p.y -= k * press * (3.0 + 2.8 * sin(19.0 * t + i))
		_rock(out, p, k * (2.4 + i % 3), 0.42 + 0.58 * press, i)


static func _rock(out: Array, p: Vector2, r: float, alpha: float, i: int) -> void:
	if r < 0.28:
		return
	var s := Vector2(1.0 if i % 2 == 0 else -1.0, 0.82 + (i % 3) * 0.12) * r
	_stamp(out, p, s, [-1,0, -0.52,-0.78, 0.35,-1, 1,-0.12, 0.62,0.8, -0.68,0.63], INK, alpha)
	_stamp(out, p, s, [-0.83,-0.1, -0.52,-0.78, 0.35,-1, 0.73,-0.46, 0.03,-0.06], SAND, alpha)
	_stamp(out, p, s, [-0.83,-0.1, 0.03,-0.06, 0.14,0.55, -0.58,0.42], SOIL, alpha)


static func _stomp(out: Array, center: Vector2, foot: Vector2, rim: PackedVector2Array,
		k: float, t: float) -> void:
	var flash := 1.0 - smoothstep(0.0, 0.20, t)
	var fade := 1.0 - smoothstep(0.4, 0.96, t)
	var press := 1.0 - pow(1.0 - t, 4.0)
	# The full reach flashes on the contact frame; only low debris rolls later.
	_fill(out, rim, SAND, flash * 0.16)
	for i in 8:
		var first := floori(i * rim.size() / 8.0)
		var count := floori((i + 1) * rim.size() / 8.0) - first
		_rim_arc(out, center, rim, first, count, 1.0, 0.89, CLAY, flash * 0.82)
		_rim_arc(out, center, rim, first, count, 0.98, 0.91 + t * 0.18, IVORY, flash)
		var mid := first + count / 2 + (i % 3) - 1
		var p := foot.lerp(rim[mid - 1], 0.24 + 0.05 * sin(i * 3.7))
		var q := foot.lerp(rim[mid + 1], 0.43)
		var tip := foot.lerp(rim[mid], 0.67 + 0.12 * sin(i * 1.73))
		# Broken inward-facing plates. Keep thin splits behind kicked-up earth.
		_fill(out, [foot.lerp(p, 0.44), p, q, tip, foot.lerp(rim[mid], 0.44),
			foot.lerp(rim[mid - 3], 0.29)], INK, fade * 0.87)
		_fill(out, [q, tip, foot.lerp(rim[mid + 2], 0.44)], OCHRE, fade * 0.84)
		_fill(out, [p, foot.lerp(rim[mid - 3], 0.29), foot.lerp(rim[mid - 1], 0.17)],
			IVORY, flash * 0.94)
		if i % 3 != 0:
			_fill(out, [q, q.lerp(tip, 0.35), foot.lerp(rim[(mid + 3) % rim.size()], 0.62)], INK, fade * 0.75)
	# Sandstone lifted as one slab on landing, breaking into individual puffs.
	var skirt := smoothstep(0.20, 0.67, t)
	for i in 12:
		var first := floori(i * rim.size() / 12.0)
		var count := floori((i + 1) * rim.size() / 12.0) - first
		var ridge := 0.73 + 0.13 * press + 0.073 * cos(i * 1.7)
		var a := (1.0 - skirt) * (0.68 + 0.18 * sin(i * 1.35))
		_rim_arc(out, center, rim, first, count, ridge, ridge - 0.23, SOIL, a)
		_rim_arc(out, center, rim, first, count, ridge - 0.04, ridge - 0.16, SAND, a)
		var p := center.lerp(rim[first], ridge - 0.19)
		var q := center.lerp(rim[(first + 2) % rim.size()], ridge - 0.19)
		var tip := center.lerp(rim[first], ridge - 0.30 - 0.13 * absf(cos(i * 4.1)))
		_fill(out, [p, q, tip], IVORY, a * 0.8)
	for i in 14:
		var idx := floori((i + 0.26 * cos(i * 2.4)) * rim.size() / 14.0)
		var base := rim[idx]
		var size := 0.90 + 0.19 * cos(i * 1.95)
		var a := (1.0 - smoothstep(0.38 + 0.11 * sin(i * 4.2), 0.94, t)) * 0.95
		var rise := sin(PI * minf(t * 1.34, 1.0))
		var p := center.lerp(base, 0.55 + 0.15 * press + 0.034 * sin(i * 7.0))
		var side := 1.0 if base.x < center.x else -1.0
		var s := Vector2(side * (1.10 + press * 0.2), 0.91 + rise * 0.24 - t * 0.40)
		_dust(out, p, s * k * size, a, flash)
		if i % 3 != 1:
			var r := k * (3.5 + float((i * 7) % 6)) * (1.0 - t * 0.42)
			var rock := center.lerp(base, 0.53 + press * 0.29)
			rock.y -= k * rise * (7.0 + float(i % 4) * 2.9) * (0.24 if base.y < center.y else 1.0)
			_rock(out, rock, r, fade, i)
		var grit := center.lerp(rim[(idx + 1) % rim.size()], 0.73 + 0.13 * press)
		grit.y -= k * rise * 4.7
		_stamp(out, grit, Vector2.ONE * k, [-2,0, 0,-2, 3,-1, 1,2], SAND, fade)


static func _dust(out: Array, p: Vector2, s: Vector2, a: float, flash: float) -> void:
	_stamp(out, p, s, [-14,1, -8,-4, -5,-8, 1,-9, 5,-5, 9,-6, 14,0, 13,3, 3,5, -7,4],
		CLAY, 0.82 * a)
	_stamp(out, p, s, [-14,0, -11,-5, -6,-6, -3,-11, 3,-12, 7,-7, 10,-7, 14,-3, 12,1, 5,2, 1,0, -6,2],
		OCHRE.lerp(SAND, flash), a)
	_stamp(out, p, s, [-11,-5, -6,-6, -3,-11, 3,-12, 7,-7, 3,-8, -1,-7, -3,-4, -7,-4, -12,-2],
		SAND.lerp(IVORY, flash), a)
	_stamp(out, p, s, [2,-3, 6,-6, 10,-5, 12,-2, 8,-3, 5,-2], IVORY, 0.72 * a)


static func _contact(out: Array, target: Vector2, k: float, t: float) -> void:
	var a := 1.0 - smoothstep(0.20, 0.94, t)
	for i in 6:
		var side := 1.0 if i % 2 == 0 else -1.0
		var height := 8.0 + float(i / 2) * 6.0
		var base := target + Vector2(side * 5, 0) * k
		var tip := target + Vector2(side * (30.0 - height * 0.56 + t * 10.0),
			-height * (0.66 + sin(t * PI) * 0.74)) * k
		_fill(out, [base.lerp(tip, t), tip, base.lerp(tip, t) + Vector2(side * 5, 1.0) * k],
			IVORY if i < 4 else SAND, a)
		_rock(out, tip, k * (3.5 + i % 3) * (1.0 - t * 0.42), a, i)


static func _slow(out: Array, target: Vector2, k: float, t: float) -> void:
	# Paired notches descend to the ground only when the speed stage fell.
	var fade := smoothstep(0.04, 0.22, t) * (1.0 - smoothstep(0.72, 1.0, t))
	var fall := smoothstep(0.12, 0.84, t)
	for side: float in [-1.0, 1.0]:
		var p := target + Vector2(side * 21.0, -22.0 + fall * 22.0) * k
		for row in 2:
			var mark := p + Vector2.DOWN * (row * 8.0 * k)
			_stamp(out, mark, Vector2.ONE * k, [-8,-6, 0,-2, 8,-6, 8,0, 0,5, -8,0], SLATE, fade)
			_stamp(out, mark, Vector2.ONE * k, [-7,-4, 0,0, 7,-4, 7,-1, 0,3, -7,-1], SAND, fade)
		_rock(out, p + Vector2(side * 10, -5) * k, 3.8 * k, fade, 2)
		_rock(out, p + Vector2(side * 13, 5) * k, 2.6 * k, fade, 1)

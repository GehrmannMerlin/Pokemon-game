extends RefCounted
## Projected, deterministic artwork only. The caller owns the cast phase, real
## flight samples, confirmed contact/status, and lifetime of the fading stream.

const SUN := Color("#ffbc24")
const LEMON := Color("#fff16e")
const MINT := Color("#96ff71")
const LEAF := Color("#18b782")
const CORAL := Color("#ff77bf")
const SILK := Color("#ffd7f1")
const PEARL := Color("#effaff")
const LAVENDER := Color("#c9b1ff")
const PLUM := Color("#694bb6")
const SKY := Color("#52f2ff")
const IRIS := Color("#9557fa")
const ARCTIC := Color("#52ffc7")
const NAVY := Color("#273c91")
const MILK := Color("#fffef6")


# Local units are scaled just once on submission, including all flare radii.
class Paint:
	var canvas
	var k: float
	var opacity: float
	var screen: Transform2D

	func _init(c, p: Vector2, scale: float, a: float) -> void:
		canvas = c
		k = scale
		opacity = a
		screen = Transform2D(Vector2.RIGHT * k, Vector2.DOWN * k, p)

	func stroke(points: PackedVector2Array, width: float, tint: Color, a := 1.0) -> void:
		if a * opacity > .01 and points.size() > 1 and width > 0:
			canvas.draw_polyline(screen * points, Color(tint, opacity * a), maxf(1.0, width * k), true)

	func disc(p: Vector2, r: float, tint: Color, a := 1.0) -> void:
		if a * opacity > .01 and r * k >= .30:
			canvas.draw_circle(screen * p, r * k, Color(tint, opacity * a), true, -1.0, true)

	func arc(p: Vector2, axis: Vector2, rx: float, ry: float, start: float, span: float,
			width: float, tint: Color, a := 1.0) -> void:
		if a * opacity <= .01 or minf(rx, ry) < .1:
			return
		var pts := PackedVector2Array()
		var steps := maxi(5, ceili(absf(span) * 5))
		var cross_axis := axis.orthogonal()
		for j in steps + 1:
			var angle := start + span * j / steps
			pts.append(p + axis * (rx * cos(angle)) + cross_axis * (ry * sin(angle)))
		stroke(pts, width, tint, a)

	func facet(p: Vector2, axis: Vector2, radius: float, half: float, tint: Color, a := 1.0) -> void:
		if a * opacity <= .01 or minf(radius, half) * k < .20:
			return
		var u := axis * radius
		var v := axis.orthogonal() * half
		canvas.draw_colored_polygon(screen * PackedVector2Array([p + u, p + v, p - u, p - v]), Color(tint, a * opacity))

	func glint(p: Vector2, axis: Vector2, r: float, tint: Color, a := 1.0) -> void:
		facet(p, axis, r, r * .16, tint, a)
		facet(p, axis.orthogonal(), r * .63, r * .13, tint, a)


static func draw(canvas, fx: Dictionary) -> void:
	var alpha := clampf(fx.get("alpha", 1.0), 0, 1)
	if alpha <= .01:
		return
	var key: String = fx.key
	var phase: String = fx.phase
	var k := maxf(.001, fx.scale)
	var origin: Vector2 = fx.get("origin", Vector2.ZERO)
	var head: Vector2 = fx.get("head", origin)
	var c := Paint.new(canvas, head if phase == "hit" else origin, k, alpha)
	var d: Vector2 = fx.get("dir", Vector2.RIGHT)
	d = Vector2.RIGHT if d.is_zero_approx() else d.normalized()
	var t := clampf(fx.get("t", 0), 0, 1)
	var age := float(fx.get("age", 0))
	var rise := float(fx.get("rise", 34.0 * k)) / k
	var moon := Vector2.UP * (maxf(24.0, rise) + 51.0)
	match phase:
		"charge": _gather(c, t, age)
		"stored": _stored(c, age, fx.get("ready", false))
		"windup":
			match key:
				"solar_beam": _ignite(c, d, t, age)
				"aurora_beam": _fan(c, d, t)
				"moonblast": _moon(c, moon + Vector2.DOWN * (1 - smoothstep(0, .86, t)) * 35, .22 + .78 * smoothstep(0, .74, t), age)
		"beam":
			var source := moon if key == "moonblast" else Vector2.ZERO
			var trace := _trace(fx.get("path", PackedVector2Array()), origin, head, source, k)
			if trace.size() > 1:
				_stream(c, key, trace, age, fx.get("reduced", false))
			match key:
				"solar_beam": _sun(c, Vector2.ZERO, 19 + sin(age * .59), age)
				"aurora_beam": c.glint(Vector2.ZERO, d.orthogonal(), 24, PEARL)
				"moonblast": _moon(c, moon, 1.0, age)
		"hit":
			match key:
				"solar_beam": _bloom(c, d, t)
				"aurora_beam": _refract(c, d, t)
				"moonblast": _eclipse(c, d, t)
			if key != "solar_beam" and fx.get("stat_down", false):
				_lower(c, key, t)


static func _sun(c: Paint, p: Vector2, r: float, age: float) -> void:
	c.disc(p, r * 2.6, MINT, .12)
	c.disc(p, r * 1.8, SUN, .24)
	for i in 10:
		var axis := Vector2.from_angle(TAU * i / 10 + age * .038)
		var length := r * (.48 + .20 * sin(i * 3.2 + age * .3))
		c.facet(p + axis * (r + length * .64), axis, length, r * .17, LEMON if i % 2 else MINT)
	c.disc(p, r * 1.16, SUN)
	c.disc(p, r, LEMON)
	c.disc(p, r * .77, MILK)
	c.glint(p, Vector2.from_angle(-.19), r * 1.62, MILK)


static func _gather(c: Paint, t: float, age: float) -> void:
	# Spiralling seed trails accelerate inwards; no targeting line or beam.
	var p := Vector2.UP * (23 + t * 33)
	var closure := smoothstep(.62, 1, t)
	for arm in 3:
		var arc := PackedVector2Array()
		for j in 21:
			var f := j / 20.0
			var angle := TAU * arm / 3 + t * 1.9 + f * 1.24
			arc.append(p + Vector2.from_angle(angle) * (14 + f * (99 - closure * 73)))
		c.stroke(arc, 7, LEAF, .32)
		c.stroke(arc, 2.4, MINT, .90)
	for i in 24:
		var u := fposmod(t * 1.76 + i * .618, 1.0)
		var r := (1 - u * u) * (86 + 42 * sin(i * 13.4)) * (1 - .88 * closure)
		var axis := Vector2.from_angle(i * 2.39 + t * 1.9 + r * .009)
		var pt := p + axis * r
		var a := smoothstep(0, .20, u)
		var color := LEMON if i % 3 else MINT
		c.facet(pt + axis * 7, axis.rotated(.32), 7 + 11 * u, 3.7, color, a * .84)
		c.glint(pt, Vector2.UP, 6 + u * 7, MILK, a)
	var halo := 69 - closure * 35
	c.arc(p, Vector2.RIGHT, halo, halo, age * .09, PI * 1.47, 2.5, LEMON, .81)
	_sun(c, p, 6 + t * 15 + 4 * sin(t * PI), age)


static func _stored(c: Paint, age: float, ready: bool) -> void:
	var p := Vector2.DOWN * 29
	var theta := age * .042
	var r := 47 + 2 * sin(theta * 2)
	var col := LEMON if ready else MINT
	for side in 2:
		c.arc(p, Vector2.RIGHT, r, 11, theta + side * PI, 2.36, 7.5, LEAF, .72)
		c.arc(p, Vector2.RIGHT, r, 11, theta + side * PI, 2.36, 4.0, col)
		var q := p + Vector2.from_angle(theta + side * PI) * Vector2(r, 11)
		c.glint(q, Vector2.UP, 8, MILK)
	var mark := Vector2(0, -55 - 2.8 * sin(theta * 2))
	if ready:
		_sun(c, mark, 11.0, age)
	else:
		c.disc(mark, 10, LEAF, .8)
		c.disc(mark, 7, SUN)
		c.disc(mark, 4, MILK)


static func _ignite(c: Paint, d: Vector2, t: float, age: float) -> void:
	var p := d * (13 * (1 - t))
	var r := 33 + 39 * (1 - t)
	for i in 6:
		var a := Vector2.from_angle(i * TAU / 6 + 1.15 * t)
		c.facet(p + a * r, a, r * .49, 5 + t * 2, MINT, .92)
		c.facet(p + a * r, a, r * .35, 3, MILK)
	_sun(c, p, 12 + 14 * t, age)
	c.glint(p, d.orthogonal(), 30 + 55 * t * t, MILK)


static func _fan(c: Paint, d: Vector2, t: float) -> void:
	var n := d.orthogonal()
	for side: float in [-1, 1]:
		for i in 6:
			var ang := side * (.14 + i * .20) * (1 - .83 * t)
			var axis := (-d).rotated(ang)
			var r := 20 + sin(.45 * i) * 17
			var color: Color = [IRIS, CORAL, LAVENDER, SKY, ARCTIC, PEARL][i]
			c.facet(axis * r + d * (1 - t) * 19, axis, r, 4.5, color, .70)
		c.arc(Vector2.ZERO, d, 13, 24 + t * 15, side * .28, side * 1.32, 3.1, SKY)
	c.glint(Vector2.ZERO, n, 19 + 31 * t * t, PEARL)

# A true round, cratered lunar disk. The thin diagonal crescents are detached
# coronae, never a dark mask across the face of the full moon.
static func _moon(c: Paint, p: Vector2, amount: float, age: float) -> void:
	var r := 40 * amount
	c.disc(p, r * 1.76, PLUM, .15)
	c.disc(p, r * 1.53, CORAL, .16)
	c.disc(p, r * 1.31, SILK, .23)
	c.disc(p, r * 1.09, MILK)
	c.disc(p, r * 1.03, LAVENDER)
	c.disc(p, r, SILK)
	c.disc(p + Vector2(-.035, -.055) * r, r * .91, PEARL)
	for i in 7:
		var offset: Vector2 = [Vector2(-.54,-.29), Vector2(-.41,-.45), Vector2(-.30,-.23),
			Vector2(.31,.46), Vector2(.56,.26), Vector2(.18,.30), Vector2(.49,-.46)][i]
		var size := r * (.07 + .10 * (.5 + .5 * cos(i * 2.1)))
		c.disc(p + r * offset, size, LAVENDER, .51)
		c.disc(p + r * offset + Vector2(-.22,-.22) * size, size * .74, SILK, .61)
	var axis := Vector2.from_angle(-.34 + .11 * sin(age * .09))
	for i in 2:
		c.arc(p, axis, r * 1.33, r * 1.19, PI * i + .04, 1.91, 2.5 * amount, MILK, .91)
		c.arc(p, axis, r * 1.49, r * 1.30, PI * i + .51, .83, 1.7 * amount, SILK, .87)
	for i in 7:
		var ang := i * TAU / 7 + age * .015
		var at := p + Vector2.from_angle(ang) * (r * (1.29 + .26 * sin(3 * ang)))
		c.glint(at, Vector2.UP, amount * (8 + 4 * cos(i * 7 + age * .26)), MILK)


# Preserve the actual soft-lock bends, including a truncated clash seam. Only
# the moon's emission point is lifted, blended back into the first 260 units.
static func _trace(path: PackedVector2Array, origin: Vector2, head: Vector2,
		source: Vector2, k: float) -> PackedVector2Array:
	var trace := PackedVector2Array([source])
	var length := 0.0
	var last := origin
	for i in range(1, path.size() - 1):
		length += last.distance_to(path[i]) / k
		last = path[i]
	length += last.distance_to(head) / k
	if length < .5:
		return trace
	last = origin
	var distance := 0.0
	for i in range(1, maxi(2, path.size())):
		var pt := head if i >= path.size() - 1 else path[i]
		distance += last.distance_to(pt) / k
		last = pt
		var weight := maxf(0, 1 - distance / minf(260, length))
		var local := (pt - origin) / k + source * weight
		var start := trace[-1]
		var step := start.distance_to(local)
		if step < .2:
			continue
		var steps := clampi(ceili(step / 14), 1, 160)
		for j in range(1, steps):
			trace.append(start.lerp(local, float(j) / steps))
		trace.append(local)
	return trace


static func _stream(c: Paint, key: String, trace: PackedVector2Array, age: float, reduced: bool) -> void:
	var sun := key == "solar_beam"
	var aurora := key == "aurora_beam"
	var outer := LEAF if sun else (NAVY if aurora else PLUM)
	var inner := SUN if sun else (SKY if aurora else CORAL)
	var rim := LEMON if sun else (ARCTIC if aurora else SILK)
	var width := (47.0 if sun else (18.0 if aurora else 34.0)) * (1 + .052 * sin(age * .46))
	if sun and reduced:
		width *= .72
	c.stroke(trace, width * 2.27, inner if sun else outer, .11)
	c.stroke(trace, width * 1.68, outer, .23)
	c.stroke(trace, width * 1.15, outer, .84)
	c.stroke(trace, width, inner, .96)
	c.stroke(trace, width * .78, rim, .95)
	c.stroke(trace, width * .53, MILK if sun else PEARL)

	var length := 0.0
	for i in range(1, trace.size()):
		length += trace[i - 1].distance_to(trace[i])
	var travel := 0.0
	var side_a := PackedVector2Array()
	var side_b := PackedVector2Array()
	var side_c := PackedVector2Array()
	var next := 33 + fposmod(age * 8.7, 64)
	# Keep the curtain on one side even when pursuit swings past vertical.
	var sky_side := 1.0 if trace[1].x >= trace[0].x else -1.0
	var pleat_step := maxi(1, ceili(trace.size() / 180.0))
	for i in trace.size():
		var p := trace[i]
		if i > 0:
			travel += p.distance_to(trace[i - 1])
		var u := trace[maxi(0, i - 1)].direction_to(trace[mini(i + 1, trace.size() - 1)])
		var n := u.orthogonal()
		var taper := smoothstep(0, 58, minf(travel, length - travel))
		var wave := travel * .029 - age * .25
		var offset: float
		if sun:
			# Two helices, with a straight uninterrupted incandescent spine.
			offset = sin(wave) * width * .71 * taper
			side_a.append(p + n * offset)
			side_b.append(p - n * offset)
			side_c.append(p + n * (offset * 1.25))
		elif aurora:
			# Asymmetric, vertically pleated aurora, not a chain of prism shots.
			var pleat := .5 + .5 * sin(wave * .73 + .66 * sin(wave * 1.6))
			offset = (15 + 28 * pleat) * taper
			var sky := n * sky_side
			side_a.append(p + sky * offset)
			side_b.append(p + sky * (offset * .68))
			side_c.append(p - sky * (19 - 11 * pleat) * taper)
			if i % pleat_step == 0 and taper > .22:
				var high := p + sky * offset
				var low := p - u * minf(21, travel) + sky * 4
				c.facet(low.lerp(high, .5), low.direction_to(high), low.distance_to(high) * .5,
					12, CORAL if i % 3 else SKY, .58)
		else:
			# A velvet double veil encloses the river; the white stem never blinks.
			offset = (22 + 5 * sin(wave * .63) + 6 * cos(wave)) * taper
			side_a.append(p + n * offset)
			side_b.append(p - n * ((23 - 7 * sin(wave)) * taper))
			side_c.append(p + n * (sin(wave * .57) * width * .48 * taper))
		if travel >= next and length - travel > 24:
			var at := p + n * (offset * 1.11)
			if sun:
				c.facet(at, u, 16, 3.5, MILK)
			elif not aurora:
				c.glint(at, Vector2.UP, 10 + 4 * sin(wave), PEARL)
			next += 64
	if sun:
		c.stroke(side_c, 3, MINT, .74)
		c.stroke(side_a, 9, LEAF, .85)
		c.stroke(side_a, 5, MINT)
		c.stroke(side_b, 8, MINT, .82)
		c.stroke(side_b, 3, MILK)
	elif aurora:
		c.stroke(side_a, 9, IRIS, .62)
		c.stroke(side_a, 3, CORAL)
		c.stroke(side_b, 6, SKY, .82)
		c.stroke(side_c, 4, LAVENDER, .9)
	else:
		c.stroke(side_a, 9, CORAL, .71)
		c.stroke(side_a, 3, PEARL)
		c.stroke(side_b, 7, LAVENDER, .96)
		c.stroke(side_b, 3, SILK)
		c.stroke(side_c, 5, MILK, .92)
	c.stroke(trace, width * .26, MILK)

# Single-contact bursts. These only run on confirmed impacts, never on a
# dodge, loss of target, or the fade of an unsuccessful beam.
static func _bloom(c: Paint, d: Vector2, t: float) -> void:
	var pop := 1 - pow(1 - t, 3)
	var a := 1 - smoothstep(.38, 1, t)
	var radius := 15 + 55 * pop
	c.disc(Vector2.ZERO, radius, SUN, .31 * a)
	c.disc(Vector2.ZERO, radius * .74, LEMON, .52 * a)
	c.disc(Vector2.ZERO, radius * (1 - t), MILK, a)
	for i in 14:
		var u := d.rotated(TAU * i / 14 + .32 * t)
		var q := u * radius * (.81 + .31 * sin(i * 5.6)) + d * 17 * pop
		var size := (23 + 22 * pop) * (1 - t * .72)
		c.facet(q, u, size, 10, LEAF if i % 2 else SUN, a)
		c.facet(q, u, size * .81, 5, MINT if i % 2 else LEMON, a)
		c.glint(q + u * size, Vector2.UP, 9, MILK, a)
	c.glint(Vector2.ZERO, d.orthogonal(), 92 * (1 - t), MILK, a)


static func _refract(c: Paint, d: Vector2, t: float) -> void:
	var a := 1 - smoothstep(.34, 1, t)
	var spread := 1 - (1 - t) * (1 - t)
	var n := d.orthogonal()
	c.disc(Vector2.ZERO, 37, IRIS, .35 * a)
	for i in 7:
		var color: Color = [IRIS, CORAL, LAVENDER, PEARL, SKY, ARCTIC, SKY][i]
		var u := d.rotated((i - 3) * (.17 + spread * .37))
		var q := u * (11 + (37 + 11 * cos(i * 4)) * spread)
		c.facet(q, u, 40 * (1 - .58 * t), 7, color, a)
		c.facet(q, u, 33 * (1 - .58 * t), 2, MILK, a)
		c.facet(q + u * 45, n, 11, 2.7, color, a)
	c.glint(Vector2.ZERO, n.rotated(-.15), 61 * (1 - t), PEARL, a)


static func _eclipse(c: Paint, d: Vector2, t: float) -> void:
	# A white pin briefly implodes into a plum pupil. The corona then peels
	# outward, leaving negative space over the struck sprite.
	var pinch := 1 - smoothstep(0, .27, t)
	var release := smoothstep(.14, .72, t)
	var a := 1 - smoothstep(.52, 1, t)
	var r := 15 + 31 * pinch + 46 * release
	c.disc(Vector2.ZERO, r, PLUM, .68 * pinch)
	c.disc(Vector2.ZERO, 16 * pinch, PEARL, pinch)
	c.glint(Vector2.ZERO, Vector2.UP, 62 * pinch, MILK, pinch)
	for side in 2:
		var start := side * PI + t * 2.45
		c.arc(Vector2.ZERO, d, r, r, start, 2.77, 13, PLUM, .57 * a)
		c.arc(Vector2.ZERO, d, r, r, start, 2.71, 8, CORAL, a)
		c.arc(Vector2.ZERO, d, r, r, start, 2.49, 4.2, PEARL, a)
	for i in 10:
		var u := d.rotated(i * TAU / 10 + .62 * release)
		var q := u * (r + (11 + 21 * sin(i * 4.2)) * release)
		var blade := u.rotated(.27 + .8 * t)
		var size := 8 + 14 * release
		c.facet(q, blade, size, size * .39, LAVENDER if i % 2 else CORAL, a * release)
		c.facet(q, blade.rotated(.23), size * .86, size * .17, MILK, a * release)
		c.glint(q + u * 17, Vector2.UP, 8, PEARL, a * release)


static func _lower(c: Paint, key: String, t: float) -> void:
	var phase := smoothstep(.32, 1, t)
	var a := sin(PI * phase)
	var tint := CORAL if key == "moonblast" else SKY
	for i in 2:
		var pt := Vector2(0, -48 + phase * 73 + i * 14)
		var line := PackedVector2Array([pt + Vector2(-18, -11), pt, pt + Vector2(18, -11)])
		c.stroke(line, 8, NAVY, a)
		c.stroke(line, 4, tint, a)


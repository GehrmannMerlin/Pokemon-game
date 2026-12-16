extends RefCounted
## Two different soft-lock silhouettes. Only the simulation moves the projectile;
## nothing drawn here (including the fading ray) can produce another contact.

const Path = preload("res://scenes/playtest/projectile_path.gd")
const LIFT := 26.0
const VIOLET := Color("#7851d7")
const LILAC := Color("#d9aeff")
const CYAN := Color("#67f4ff")
const MILK := Color("#fffbff")
const INK := Color("#422038")
const EMBER := Color("#fc7121")
const AMBER := Color("#ffb32a")
const GOLD := Color("#ffe86f")
const HEAT := Color("#fffef0")


static func prepare(shot: Dictionary, resumed := false) -> void:
	if resumed and shot.has("path"):
		shot.path.add(shot.position, shot.height)
		return
	# _move_projectile appends real positions and elevations to this shared path.
	shot["path"] = Path.new(shot.position, shot.direction, shot.height)
	shot["lb_muzzle"] = LIFT * float(shot.source.sprite_scale)


static func _axis(view, pos: Vector2, h: float, dir: Vector2) -> Vector2:
	var p: Vector2 = view.screen_point(pos, h)
	var d := p.direction_to(view.screen_point(pos + dir * 24.0, h))
	return Vector2.RIGHT if d.is_zero_approx() else d


static func cast(c, view, fighter, target, frame_number: int) -> void:
	var age := frame_number - int(fighter.action_started)
	var t := clampf((age + 1.0) / maxf(1, age + fighter.windup_left), 0, 1)
	var dir: Vector2 = fighter.position.direction_to(target.position)
	var pos: Vector2 = fighter.position + dir * 14.0
	var lift: float = fighter.height + LIFT * fighter.sprite_scale
	var p: Vector2 = view.screen_point(pos, lift)
	var d := _axis(view, pos, lift, dir)
	var k: float = view.screen_scale(pos)
	if fighter.move_at(fighter.action_slot).lens_beam_fx == "hyper_beam":
		_gather(c, p, d, k, t)
	else:
		# A single bowed line opens at the muzzle. There is no aim line.
		_crest(c, p + d * (14.0 * k), d, k * (.14 + .38 * smoothstep(0, 1, t)), .29 + .71 * t)


static func flight(c, view, shot: Dictionary, frame_number: int) -> void:
	var age := frame_number - int(shot.release_frame)
	var p: Vector2 = view.screen_point(shot.position, float(shot.height) + LIFT)
	var k: float = view.screen_scale(shot.position)
	var d := _axis(view, shot.position, float(shot.height) + LIFT, shot.direction)
	if shot.move.lens_beam_fx == "hyper_beam":
		_ray(c, view, shot, p, d, k, age)
	else:
		_wave(c, view, shot, p, d, k, age)


static func held(c, view, shot: Dictionary, center: Vector2, axis: Vector2, scale: float, age: int) -> void:
	# 'center' already includes the shared clash pressure offset. Clip at that
	# screen-space seam; don't write a decorative oscillation back to the path.
	if shot.move.lens_beam_fx == "hyper_beam":
		_ray(c, view, shot, center, axis, scale, age, true)
	else:
		_wave(c, view, shot, center, axis, scale * .82, age, true)


static func event(c, view, b: Dictionary) -> void:
	if b.left <= 0: return
	var t := 1.0 - float(b.left) / float(b.max)
	var d := _axis(view, b.position, b.height, b.direction)
	var k: float = view.screen_scale(b.position)
	var p: Vector2 = view.screen_point(b.position, b.height)
	var beam: bool = b.style == "hyper_beam"
	match b.kind:
		"lb_end":
			var tip: Vector2 = view.screen_point(b.shot.position, float(b.shot.height) + LIFT)
			_cool(c, view, b.shot, tip, d, k, t)
		"lb_miss":
			# A pass-through or guard releases pressure, never a hit flash.
			if beam:
				_vent(c, p, d, k, t)
			else:
				for side: float in [-1, 1]:
					var q := p + (d.orthogonal() * side * (26.0 + 43.0 * t) + d * (32.0 * t)) * k
					_arc(c, q, d, 16 * k, 34 * k, .07 * side, 1.19 * side,
						Color(CYAN if side < 0 else LILAC, .86 * (1 - t)), k * (5.0 - 4.0 * t))
		"lb_hit":
			if beam:
				_impact(c, p, d, k, t)
			else:
				_refract(c, view, b.get("victim"), d, t)
		"lb_confused":
			# The battle only emits this event when a new condition actually landed.
			if is_instance_valid(b.get("victim")) and b.victim.visible:
				_halo(c, view, b.victim, t)


# A fibre on an ellipse. Its local x-axis is the direction of propagation.
static func _arc(c, p: Vector2, d: Vector2, rx: float, ry: float, start: float, span: float,
		col: Color, width: float, steps := 16) -> void:
	var pts := PackedVector2Array()
	var n := d.orthogonal() * ry
	var u := d * rx
	for i in steps + 1:
		var a := start + span * i / steps
		pts.append(p + u * cos(a) + n * sin(a))
	c.draw_polyline(pts, col, maxf(.75, width), true)


static func _shard(c, a: Vector2, b: Vector2, half_width: float, col: Color) -> void:
	if a.distance_squared_to(b) < .05 or half_width < .09: return
	var n := a.direction_to(b).orthogonal() * half_width
	var mid := a.lerp(b, .32)
	c.draw_colored_polygon(PackedVector2Array([a, mid + n, b, mid - n]), col)


static func _glint(c, p: Vector2, d: Vector2, r: float, col: Color) -> void:
	var n := d.orthogonal() * r * .72
	_shard(c, p - d * r, p + d * r, r * .15, col)
	_shard(c, p - n, p + n, r * .15, col)


# Confusion: one travelling crest with a narrowing, limited-length wake. Its
# axis bends with the projectile's recorded route; it never joins to a moving
# caster and never forecasts the target location.
static func _crest(c, tip: Vector2, d: Vector2, k: float, strength: float) -> void:
	var curve := PackedVector2Array()
	var n := d.orthogonal()
	for i in range(-12, 13):
		var y := i / 12.0
		curve.append(tip + (n * (y * 68.0) - d * (7.0 + y * y * 52.0)) * k)
	# Blend a translucent, swept-back face into the ribbon. Its two lips
	# converge to one crest rather than implying two separate projectiles.
	for band in [[119.0, Color(VIOLET, .18)], [83.0, Color(VIOLET, .34)], [46.0, Color(LILAC, .58)],
			[23.0, Color(CYAN, .59)]]:
		var face := curve.duplicate()
		for i in range(11, -12, -1):
			var y := i / 12.0
			var depth := sqrt(1.0 - y * y) * (.46 + 1.4 * y * y)
			face.append(curve[i + 12] - d * (float(band[0]) * k * depth))
		c.draw_colored_polygon(face, Color(band[1], band[1].a * strength))
	c.draw_polyline(curve, Color(VIOLET, .18 * strength), 29.0 * k, true)
	c.draw_polyline(curve, Color(CYAN, strength), 10.0 * k, true)
	c.draw_polyline(curve.slice(2, 23), Color(MILK, strength), 5.4 * k, true)
	for side: float in [-1.0, 1.0]:
		var wing := tip + (-d * 59.0 + n * (68.0 * side)) * k
		var edge := wing - (d * 61.0 + n * side * 2.0) * k
		_shard(c, wing + (d * 13.0 - n * side * 9.0) * k, edge, 4.1 * k, Color(LILAC, strength))
		_shard(c, wing, edge, 1.8 * k, Color(MILK, strength))
	_glint(c, tip - d * 10.0 * k, n, 21.0 * k, Color(MILK, strength))


static func _wave(c, view, shot: Dictionary, tip: Vector2, d: Vector2, k: float, age: int, pinned := false) -> void:
	var path: Path = shot.path
	var reach := minf(path.length, 262.0)
	var pulse := sin(age * .47)
	if reach > 2.0:
		var spine := PackedVector2Array([tip])
		var rims := PackedVector2Array()
		for i in range(1, 17):
			var t := i / 16.0
			var point := tip - d * (t * reach * k)
			if not pinned:
				var sample := path.sample(path.length - t * reach)
				var lift := lerpf(shot.lb_muzzle, LIFT, smoothstep(0, 145, path.length - t * reach))
				point = view.screen_point(sample.point, float(sample.height) + lift)
			# Clip a sudden reversal (e.g. immediately after a clash) instead
			# of folding a luminous band over itself or past its contact point.
			if (spine[-1] - point).dot(d) < .05: break
			spine.append(point)
		if spine.size() > 2:
			var end := spine.size() - 1
			for i in spine.size():
				var t := float(i) / end
				var size := sin(PI * pow(t, .64))
				var lean := sin(t * TAU * 1.15 - age * .43)
				spine[i] += d.orthogonal() * (size * lean * k * 8.5)
				rims.append(d.orthogonal() * (size * k * (23.0 + 2.5 * pulse)))
			# A single broad, tapered ribbon with a violet penumbra and white core.
			for layer in [[1.82, Color(VIOLET, .17)], [1.34, Color(VIOLET, .48)], [1.0, VIOLET],
					[.79, LILAC], [.37, MILK]]:
				var strip := PackedVector2Array([spine[0]])
				for i in range(1, end):
					strip.append(spine[i] + rims[i] * float(layer[0]))
				strip.append(spine[end])
				for i in range(end - 1, 0, -1):
					strip.append(spine[i] - rims[i] * float(layer[0]))
				c.draw_colored_polygon(strip, layer[1])
			var edge := PackedVector2Array()
			for i in spine.size():
				edge.append(spine[i] + rims[i] * (1.12 * cos(float(i) * .34 + age * .41)))
			c.draw_polyline(edge, Color(CYAN, .94), maxf(.9, k * 3.8), true)
	var bloom := .52 + .48 * smoothstep(0, 115, reach)
	_crest(c, tip, d, k * bloom * (1.0 + .044 * pulse), 1.0)


static func _refract(c, view, victim, d: Vector2, t: float) -> void:
	# The real Sprite3D bends on this event's clock in ArenaPerspective. Leave
	# the centre open so its silhouette can be read through ordinary hit recoil.
	if not is_instance_valid(victim) or not victim.visible: return
	var p: Vector2 = view.screen_point(victim.position, victim.height + LIFT * victim.sprite_scale)
	var k: float = view.screen_scale(victim.position)
	var snap := smoothstep(0, .19, t)
	var spring := smoothstep(.19, .57, t)
	var a := 1.0 - smoothstep(.42, 1.0, t)
	var r := (72.0 - snap * 31.0 + spring * 35.0) * k
	var n := d.orthogonal()
	for side: float in [-1, 1]:
		var col := CYAN if side < 0.0 else LILAC
		var u := d * side
		var shear := cos(t * TAU * 1.65) * (1 - t)
		var center := p + (u * .64 + n * side * .19 * shear) * r
		var axis := u.rotated(.29 * shear)
		_arc(c, center, axis, r * .49, r * 1.13, -1.24, 2.48, Color(VIOLET, .32 * a), 11.0 * k)
		_arc(c, center, axis, r * .49, r * 1.13, -1.24, 2.48, Color(col, a), 5.0 * k)
		_arc(c, center, axis, r * .49, r * 1.13, -.88, 1.76, Color(MILK, a), 1.9 * k)
		var star := center + axis * (r * .49)
		_glint(c, star, axis, k * (19.0 - 11.0 * t), Color(MILK, a))
		for i in 3:
			var ray := u.rotated((i - 1) * .49 + shear * .16)
			var start := p + ray * r * 1.26
			_shard(c, start, start + ray * k * (32.0 - t * 22.0), 2.0 * k, Color(col, a))


static func _halo(c, view, victim, t: float) -> void:
	var a := smoothstep(0, .14, t) * (1 - smoothstep(.68, 1, t))
	if a <= .01: return
	var p: Vector2 = view.screen_point(victim.position, victim.height + 66 * victim.sprite_scale)
	var k: float = view.screen_scale(victim.position)
	var d := Vector2.from_angle(-.37 + .16 * sin(t * TAU))
	var phase := t * TAU * 1.14
	for i in 2:
		var angle := phase + i * PI
		var col := Color(CYAN if i == 0 else LILAC, a)
		_arc(c, p, d, 32*k, 10*k, angle - 2.5, 2.5, col, k * 2.2)
		var q := p + (d * (32 * cos(angle)) + d.orthogonal() * (10 * sin(angle))) * k
		_glint(c, q, d, k * 8, Color(MILK, a))


# Hyper Beam: inward-accelerating light, eclipse, release, pressure train.
static func _gather(c, p: Vector2, d: Vector2, k: float, t: float) -> void:
	var pull := smoothstep(0, 1, t)
	var r := k * (7 + pull * 13)
	c.draw_circle(p, r * 1.83, Color(INK, .17))
	for i in 17:
		var u := Vector2.from_angle(i * 2.39996 + .46 * t)
		var phase := fposmod(t * 1.35 + i * .618, 1)
		var drift := k * (83 - pull * 46)
		var q := p + u * (r + drift * (1 - phase * phase))
		var tail := q + u.rotated(-.18) * k * (3 + phase * 18)
		_shard(c, q, tail, k * (1 + phase * 1.8), Color(AMBER if i % 3 else MILK, .42 + phase * .58))
		c.draw_circle(q, k * 1.7, HEAT)
	for i in 3:
		var a := t * 3 + i * TAU / 3
		var rad := (56 - 31 * pull + i * 4) * k
		_arc(c, p, d, rad, rad, a, 1.2, Color(EMBER, .37), k * 5)
		_arc(c, p, d, rad, rad, a, .94, GOLD, k * 1.9)
	c.draw_circle(p, r * 1.13, AMBER)
	c.draw_circle(p, r, INK)
	c.draw_circle(p, r * .81, EMBER)
	c.draw_circle(p, r * .73, GOLD)
	c.draw_circle(p, r * .66, HEAT)
	_glint(c, p, d.orthogonal().rotated(-.20), k * (8 + 33 * t * t), HEAT)


static func _spine(view, shot: Dictionary, tip: Vector2, held: bool) -> PackedVector2Array:
	var path: Path = shot.path
	var points := PackedVector2Array()
	for i in path.points.size():
		var lift := lerpf(shot.lb_muzzle, LIFT, smoothstep(0, 145, path.distances[i]))
		var q: Vector2 = view.screen_point(path.points[i], path.heights[i] + lift)
		if i == path.points.size() - 1 and i > 0:
			q = tip
		# During a clash the shared seam can momentarily retreat by a whole step.
		# Trim any samples in front of it so a ray never sticks through its rival.
		if held and i == path.points.size() - 1:
			while points.size() > 1 and (q - points[-1]).dot(points[-1] - points[-2]) <= 0:
				points.resize(points.size() - 1)
		if points.is_empty() or q.distance_squared_to(points[-1]) > .02:
			points.append(q)
	if path.points.size() == 1 and held and points[0].distance_squared_to(tip) > .02:
		points.append(tip)
	return points


static func _ray(c, view, shot: Dictionary, tip: Vector2, d: Vector2, k: float, age: int, held := false) -> void:
	var pts := _spine(view, shot, tip, held)
	var muzzle := pts[0]
	var start_k: float = view.screen_scale(shot.path.points[0])
	var width := (k + start_k) * .5
	var pulse := sin(age * .79)
	var strength := 1 + .047 * pulse
	if pts.size() >= 2:
		# Use one joined polyline per band, not a train of overlapping capsules.
		# The dark liner keeps the incandescent core legible on pale courts.
		for band in [[102, Color(EMBER, .055)], [82, Color(EMBER, .11)], [64, Color(EMBER, .18)],
				[52, Color(AMBER, .37)], [43, Color(INK, .74)], [40, EMBER], [35, GOLD], [27, HEAT]]:
			c.draw_polyline(pts, band[1], band[0] * width * strength, true)
		_train(c, pts, width, age)
	var origin_axis := muzzle.direction_to(pts[1]) if pts.size() > 1 else d
	var flare := (29 + 3 * pulse) * start_k
	c.draw_circle(muzzle, flare * 1.38, Color(EMBER, .19))
	c.draw_circle(muzzle, flare * .86, AMBER)
	c.draw_circle(muzzle, flare * .69, HEAT)
	_glint(c, muzzle, origin_axis.orthogonal().rotated(.16), flare * 1.85, Color(GOLD, .85))
	_glint(c, muzzle, origin_axis.orthogonal().rotated(.16), flare * 1.44, HEAT)
	if pts.size() < 2: return
	# A flat pressure bow closes the front. Its nose never leads the physical head.
	var front := pts[-2].direction_to(tip)
	var rx := minf(16 * k, pts[-2].distance_to(tip) * .74)
	_arc(c, tip - front * rx, front, rx, k * (32 + pulse), -1.46, 2.92, AMBER, k * 5)
	_arc(c, tip - front * rx, front, rx, k * (31 + pulse), -1.31, 2.62, HEAT, k * 2.6)


static func _train(c, pts: PackedVector2Array, k: float, age: int) -> void:
	# Advance a thin oblique wavefront along the *projected* bent spine. No
	# extrapolation from the heading and no samples from the future target.
	var spacing := 127.0 * k
	var next := (43 + fposmod(age * 15.0, 127)) * k
	var travelled := 0.0
	var length := 0.0
	for i in range(1, pts.size()):
		length += pts[i - 1].distance_to(pts[i])
	for i in range(1, pts.size()):
		var segment := pts[i] - pts[i - 1]
		var step := segment.length()
		while next < travelled + step and next < length - 24 * k:
			var u := segment / step
			var q := pts[i - 1] + u * (next - travelled)
			var rad := (39 + 5 * sin(next * .023 / k - age * .15)) * k
			var fade := smoothstep(23 * k, 50 * k, length - next) * smoothstep(43 * k, 67 * k, next)
			if fade > .015:
				_collar(c, q, u, rad, k, fade)
			next += spacing
		travelled += step


static func _collar(c, q: Vector2, u: Vector2, r: float, k: float, a: float) -> void:
	# The rear half disappears behind the core. Open, tapered side jets trail
	# the leading collar rather than looking like isolated luminous beads.
	for side: float in [-1, 1]:
		var jet := q + u.orthogonal() * (r * side)
		var length := (34 + side * 9) * k
		_shard(c, jet, jet - u * length, k * 2.1, Color(AMBER, .88 * a))
		_shard(c, jet, jet - u * length * .66, k * 1.2, Color(HEAT, a))
		var slip := q + u.orthogonal() * (25 * k * side)
		_shard(c, slip, slip - u * length * 1.0, k * 1.6, Color(GOLD, .85 * a))
		_arc(c, q - u * k * 6, u, 10 * k, r, side * .48, side * 1.98, Color(EMBER, .9 * a), 3 * k)
		_arc(c, q, u, 9 * k, r, side * .35, side * 2.24, Color(GOLD, a), 3.2 * k)
		_arc(c, q, u, 9 * k, r, side * .52, side * 1.26, Color(HEAT, a), 1.6 * k)
	_arc(c, q, u, 9 * k, r, -.42, .84, Color(AMBER, .60 * a), k * 1.7)


static func _cool(c, view, shot: Dictionary, tip: Vector2, d: Vector2, k: float, t: float) -> void:
	var pts := _spine(view, shot, tip, false)
	var a := 1 - t
	if pts.size() > 1 and t < .83:
		# No more core or moving pressure rings: a fading imprint stays behind.
		c.draw_polyline(pts, Color(EMBER, .24 * a * a), k * (21 + t * 39), true)
		c.draw_polyline(pts, Color(AMBER, .68 * a * a), k * (2 + a * 9), true)
	_vent(c, pts[0], -d, view.screen_scale(shot.path.points[0]), t)


static func _vent(c, p: Vector2, d: Vector2, k: float, t: float) -> void:
	for i in 7:
		var u := d.rotated(i * 2.4)
		var q := p + (u * (11 + t * (17 + i * 3)) + Vector2.UP * t * t * 25) * k
		_shard(c, q, q - u * (10 - 8 * t) * k, k * 1.8, Color(AMBER if i % 2 else GOLD, 1 - t))


static func _impact(c, p: Vector2, d: Vector2, k: float, t: float) -> void:
	var a := 1 - smoothstep(.33, 1, t)
	var rush := 1.0 - pow(1 - t, 3)
	var r := (32 + 78 * rush) * k
	# The impact expands across the beam, not as a radial area of damage.
	for side: float in [-1, 1]:
		var q := p + d * k * (8 + 17 * rush)
		_arc(c, q, d, .43 * r, r, side * .14, side * 2.52, Color(EMBER, a * .64), k * (7 - 6 * t))
		_arc(c, q, d, .43 * r, r, side * .39, side * 1.98, Color(GOLD, a), k * (4 - 3 * t))
		_arc(c, q - d * 16 * k, d, .37 * r, .79 * r, side * .78, side * 1.35, Color(HEAT, a), k * 1.8)
	for i in 19:
		var ray := d.rotated(i * 2.4)
		var scatter := (69 + (i * 31) % 75) * k
		var end := p + ray * scatter * (.39 + .61 * rush) + d * k * rush * 16
		var tail := p.lerp(end, rush * .88)
		var w := k * (2 + 6 * (1 - rush))
		_shard(c, tail, end, w, Color(EMBER if i % 3 else GOLD, a))
		_shard(c, tail, end, .47 * w, Color(HEAT, a))
	var flash := 1 - smoothstep(.10, .51, t)
	if flash > .01:
		c.draw_circle(p, k * 65 * flash, Color(EMBER, flash * .43))
		c.draw_circle(p, k * 46 * flash, Color(GOLD, flash))
		c.draw_circle(p, k * 34 * flash, Color(HEAT, flash))
		_glint(c, p, d.orthogonal().rotated(.29), k * 89 * flash, Color(HEAT, flash))

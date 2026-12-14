extends RefCounted
## Flail: loose, off-balance swings become a frantic pinwheel as HP drops.
## Only the settled game power is read; no independent damage or HP checks.

const INK := Color("#51273e")
const RUST := Color("#b94435")
const AMBER := Color("#ff9639")
const GOLD := Color("#ffdb64")
const FLASH := Color("#fffbd9")


static func _tier(power: float) -> int:
	# Pair the game's six power bands into three distinct choreographies.
	return int(power >= 80.0) + int(power >= 150.0)


static func _fill(out: Array, b: Transform2D, color: Color, coords: Array, a: float) -> void:
	if a < .025: return
	var points := PackedVector2Array()
	for i in range(0, coords.size(), 2):
		points.append(b * Vector2(coords[i], coords[i + 1]))
	out.append({"kind":"poly", "points":points, "color":Color(color, a)})


static func _line(out: Array, p: Vector2, q: Vector2, w: float, color: Color, a: float) -> void:
	if a < 1.0 / 255.0 or p.is_equal_approx(q): return
	out.append({"kind":"line", "a":p, "b":q, "width":maxf(1.0, w), "color":Color(color, a)})


static func geometry(fx: Dictionary) -> Array:
	var out := []
	var t := clampf(fx.progress, 0.0, 1.0)
	var k := float(fx.get("scale", 1.0))
	if k <= 0 or (t >= 1.0 and fx.phase not in ["windup", "rush"]): return out
	var power := float(fx.get("power", 20.0))
	var tier := _tier(power)
	var d := Vector2(fx.forward).normalized()
	if d.is_zero_approx(): d = Vector2.RIGHT
	var n := d.orthogonal()
	if d.x < 0: n = -n
	var center: Vector2 = fx.target if fx.phase == "hit" else fx.origin
	var size := k * (1.0 + .16 * clampf((power - 20.0) / 180.0, 0, 1))
	var b := Transform2D(d * size, n * size, center)
	match fx.phase:
		"windup": _wobble(out, b, t, tier)
		"rush": _tumble(out, b, fx.get("run", 0.0), fx.get("close", 0.0), tier)
		"cast": _flourish(out, b, t, tier)
		"hit": _impact(out, b, t, tier, fx.get("critical", false))
	return out


static func _wobble(out: Array, b: Transform2D, t: float, tier: int) -> void:
	# The marks rock in opposition and kick backwards just before launch.
	var swing := sin(PI * (1.5 + tier) * t)
	for i in 2 + tier:
		var side := 1.0 if i % 2 == 0 else -1.0
		var offset := Vector2(-6 - i * 3 - 9 * t + side * swing * 7, side * (18 + i * 4 + 4 * t))
		var z := b.translated_local(offset).rotated_local(side * (.45 + .34 * swing))
		var a := .55 + .45 * t
		_fill(out,z,INK,[-13,3, -4,-4, -2,-1, 9,-5, -3,5, -5,2],a)
		_fill(out,z,GOLD,[-10,2, -4,-2, -2,1, 6,-3, -2,3, -5,1],a)


static func _tumble(out: Array, b: Transform2D, run: float, close: float, tier: int) -> void:
	# Teeth trade sides while moving, then fold inward as the dash brakes.
	var roll := run * PI / (39.0 - 6 * tier)
	for i in 2 + tier:
		var side := 1.0 if i % 2 == 0 else -1.0
		var swing := side * sin(roll + i * .56)
		var offset := Vector2(-3 + 9 * swing - i * 4, side * (19 + i * 3 - 5 * close))
		var z := b.translated_local(offset).rotated_local(side * (.18 + .42 * swing - .65 * close))
		z = z.scaled_local(Vector2(1.0 - .38 * close, side))
		_fill(out,z,INK,[-26,-6, -11,4, -10,1, 0,4, 13,-4, -3,-2],.92)
		_fill(out,z,AMBER,[-22,-5, -13,2, -12,-1, 0,2, 10,-3, -3,-1],1)
		_fill(out,z,FLASH,[-12,-1, 0,1, 6,-2],.95)


static func wake(style: String, p: Vector2, q: Vector2, k: float, t: float, phase: float,
		span: float, power := 20.0) -> Array:
	var out := []
	if style != "flail" or p.is_equal_approx(q) or k <= 0 or span <= 0 or t >= 1.0: return out
	var tier := _tier(power)
	var d := p.direction_to(q)
	var n := d.orthogonal()
	var a := (1.0 - t) * (1.0 - t)
	# A continuous, thin spine records the real path. Tension kicks alternate
	# around it by distance travelled, not frame number or current target.
	_line(out, p, q, k * (6 + tier) * a, INK, .68 * a)
	_line(out, p, q, k * (3 + tier) * a, GOLD, .93 * a)
	var beat := 39.0 - 6 * tier
	for i in 1 + tier:
		var shift := i * 1.87
		var reach := k * (8 + 3 * tier + 6 * t)
		var l := p + n * (sin(phase * PI / beat + shift) * reach)
		var r := q + n * (sin((phase + span) * PI / beat + shift) * reach)
		_line(out, l, r, k * (3 + 2 * a), RUST, .87 * a)
		_line(out, l, r, k * (1 + 2 * a), AMBER if i else FLASH, a)
	# Interval ownership prevents duplicate glints on adjacent samples.
	for i in range(ceili(phase / beat), ceili((phase + span) / beat)):
		var side := 1.0 if i % 2 == 0 else -1.0
		var pos := p.lerp(q, (i * beat - phase) / span) + n * k * side * (13 + tier * 4 + t * 13)
		var z := Transform2D(d * k, n * k * side, pos)
		_fill(out,z,AMBER,[-11,1, -1,-3, 6,0, -1,3],a)
		_fill(out,z,FLASH,[-8,1, 0,-1, 4,0, -1,2],a)
	return out


static func _flourish(out: Array, b: Transform2D, t: float, tier: int) -> void:
	# Broken crescents skid past opposite shoulders. They never flash at the
	# target, so a missed rush shows the whole flurry but no false impact.
	for i in 1 + tier:
		var side := 1.0 if i % 2 == 0 else -1.0
		var u := clampf((t - i * .08) / .72, 0.0, 1.0)
		var a := (.95 - .1 * i) * (1.0 - smoothstep(.27, 1.0, u))
		var z := b.rotated_local(side * (.79 - i * .52 - 1.85 * u))
		z = z.scaled_local(Vector2(1.0 + .11 * i, side * (.90 + .17 * i)))
		_fill(out,z,INK,[-32,3, -20,21, -7,28, -8,23, 6,26, 24,14, 3,19, -17,15],a)
		_fill(out,z,AMBER,[-29,6, -19,20, -10,25, -11,21, 6,24, 19,16, 3,20, -15,17],a)
		_fill(out,z,FLASH,[-24,12, -13,21, -14,19, 5,22, 13,18, 2,21, -15,18],a)
	# One translucent trailing contour peels away as the body snaps back.
	var rebound := smoothstep(.12, .94, t)
	var fade := sin(PI * rebound)
	var echo := b.translated_local(Vector2(-6 - 17 * rebound, 5 * rebound)).rotated_local(.6 * rebound)
	_fill(out,echo,RUST,[5,20,-11,16,-18,6,-16,-9,-6,-17,9,-14,-1,-12,-9,-5,-8,7],.49 * fade)
	_fill(out,echo,GOLD,[5,20,-10,15,-16,7,-16,-6,-12,4,-8,11],.87 * fade)


static func _impact(out: Array, b: Transform2D, t: float, tier: int, critical: bool) -> void:
	# A single solid, uneven contact burst; chips coast outward and fall away.
	var a := 1.0 - smoothstep(.44, 1.0, t)
	var u := 1.0 - (1.0 - t) * (1.0 - t)
	var total := 5 + 3 * tier
	for i in total:
		var axis := Vector2.from_angle(TAU * i / total + .23 * sin(i * 5.0))
		var offset := axis * (12 + u * (17 + 6 * tier + (i % 4) * 4))
		var chip := b.translated_local(offset).rotated_local(axis.angle() + t * (i % 3 - 1))
		chip.origin += Vector2.DOWN * b.x.length() * 13 * t * t
		chip = chip.scaled_local(Vector2(.46 + .75 * (1.0 - t), .65 + .33 * a))
		_fill(out,chip,INK,[-7,1, 1,-3, 6,-1, 3,3],a)
		_fill(out,chip,GOLD if i % 2 else AMBER,[-5,1, 1,-2, 5,-1, 2,2],a)
	var flash := 1.0 - smoothstep(.11, .53, t)
	var size := (.75 + .14 * tier) * (1.0 + .25 * sin(PI * minf(t * 2.0, 1.0)))
	var z := b.scaled_local(Vector2.ONE * size * (1.13 if critical else 1.0))
	_fill(out,z,INK,[-27,0,-10,-7,-16,-24,0,-12,9,-29,12,-11,32,-16,20,-2,38,7,14,9,18,24,2,15,-9,28,-10,10],flash)
	_fill(out,z,AMBER,[-23,0,-7,-5,-13,-20,1,-8,8,-23,10,-8,27,-13,16,-1,32,6,10,7,15,20,1,12,-7,23,-8,8],flash)
	_fill(out,z,FLASH,[-19,0,-3,-5,3,-17,6,-5,24,-1,7,5,12,15,1,8,-5,15,-6,5],flash)

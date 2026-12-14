extends RefCounted
## Water carried by a turning tail. Screen-space cels only: never moves a fighter
## or extends contact. The foam fan is requested separately on confirmed damage.

const INK := Color("#103469")
const DEEP := Color("#1364ac")
const BLUE := Color("#0294cd")
const SEA := Color("#05c6cf")
const MINT := Color("#54eedf")
const ICE := Color("#a8f9fa")
const FOAM := Color("#f5ffff")


class Cel:
	var ops: Array
	var basis: Transform2D
	var alpha: float

	func _init(out: Array, space: Transform2D, opacity: float) -> void:
		ops = out
		basis = space
		alpha = opacity

	func fill(col: Color, xy: Array) -> void:
		var points := PackedVector2Array()
		for i in range(0, xy.size(), 2):
			points.append(basis * Vector2(xy[i], xy[i + 1]))
		ops.append({"kind":"poly", "points":points, "color":Color(col, alpha)})


static func draw(canvas: CanvasItem, fx: Dictionary) -> void:
	for op in geometry(fx):
		canvas.draw_colored_polygon(op.points, op.color)


static func geometry(fx: Dictionary) -> Array:
	var ops := []
	var t := clampf(fx.progress, 0.0, 1.0)
	var k := float(fx.get("scale", 1.0))
	var d: Vector2 = fx.forward.normalized()
	if t >= 1.0 or k <= 0.0 or d.is_zero_approx(): return ops
	var n := Vector2(-d.y, d.x)
	match fx.phase:
		"cast":
			_sweep(ops, fx.origin, fx.target, d, n, k, t)
		"hit":
			_splash(ops, fx.target, d, n, k, t)
	return ops


# The swing clip turns counterclockwise. Use the trailing, low side of its
# orbit, leaving the attacker's head visible inside the hollow of the wave.
static func _sweep(ops: Array, root: Vector2, tip: Vector2, d: Vector2, n: Vector2,
		k: float, t: float) -> void:
	var span := clampf((tip - root).dot(d) / k, 36, 110)
	var offset := clampf((tip - root).dot(n) / k, -18, 18)
	var whip := 1.0 - pow(1.0 - t, 3)
	var tear := smoothstep(.22, .82, t)
	var a := 1.0 - smoothstep(.16, .84, t)
	# Reach on the very first frame, then flick across the far side. The
	# attachment stays at the tail; only the front curls over and thins.
	var x := d * (span / 80.0) * (1.0 - .20 * whip * whip) + n * ((offset - 41 * whip) / 80.0)
	var y := (n * (1.0 - .57 * tear) + d * (.21 * whip)) * clampf(span / 72, .72, 1.0)
	var space := Transform2D(x * k, y * k, root)
	if a > .01:
		var c := Cel.new(ops, space, a)
		# Folded trough, dark underside, and three breaking tongues at the lip.
		c.fill(INK, [0,0, 13,10, 27,14, 43,13, 55,9, 67,0, 68,-4, 77,-12,
			76,-6, 83,-12, 84,-17, 89,-11, 88,-3, 85,3, 90,1, 87,12, 80,21,
			72,25, 76,26, 66,32, 52,35, 37,34, 23,30, 10,21, 19,24, 7,14])
		c.fill(DEEP, [3,4, 16,12, 30,16, 44,15, 56,11, 69,0, 75,-8, 73,0,
			84,-11, 87,-10, 86,-3, 81,8, 88,4, 84,13, 76,21, 63,28, 70,27,
			50,33, 36,32, 22,28, 27,28, 11,16])
		c.fill(BLUE, [5,5, 21,14, 38,16, 59,8, 69,0, 78,-4, 85,-12, 85,-5,
			82,5, 72,16, 77,15, 66,23, 52,28, 40,30, 20,23, 36,26, 15,16])
		c.fill(SEA, [13,10, 28,14, 45,14, 57,8, 72,-3, 72,1, 85,-12,
			81,1, 73,11, 57,20, 63,19, 51,24, 37,25, 20,19, 34,20])
		c.fill(MINT, [6,5, 22,11, 32,13, 48,11, 61,5, 73,-5, 66,6, 79,-3,
			72,6, 58,15, 43,18, 29,17, 37,16, 21,14])
		c.fill(ICE, [0,0, 19,9, 27,9, 22,11, 41,11, 57,7, 45,13, 27,14, 16,10])
		c.fill(FOAM, [31,13, 48,10, 55,6, 55,8, 63,3, 60,8, 50,12])
		c.fill(ICE, [55,16, 66,9, 73,2, 70,2, 79,-7, 82,-13, 86,-13,
			88,-9, 86,-2, 83,1, 84,-6, 78,1, 78,5, 73,9, 75,6, 64,14])
		c.fill(FOAM, [61,5, 67,-1, 69,-6, 75,-10, 73,-6, 68,1])
		c.fill(FOAM, [75,-1, 80,-8, 83,-15, 87,-12, 88,-8, 85,-6, 84,-10, 81,-6])
		c.fill(ICE, [63,25, 73,20, 79,13, 81,7, 89,2, 86,9, 84,8, 82,15, 76,20])
		c.fill(FOAM, [72,21, 78,15, 80,8, 84,6, 81,14])
		c.fill(MINT, [26,28, 43,31, 58,29, 52,32, 40,33])
		c.fill(SEA, [9,22, 20,27, 29,32, 17,28])
		# A moving specular break across the face rather than a rigid slash.
		var streak := Cel.new(ops, Transform2D(space.x, space.y,
			space * Vector2(26 + 30 * whip, 20 - 8 * whip * whip)), a)
		streak.fill(ICE, [-9,-3, -1,-1, 8,-2, 4,1, 0,2])
		streak.fill(FOAM, [7,0, 12,-2, 10,1])
	# Whiffs shed small flecks on the moving edge, never an impact star.
	var travel := 1.0 - pow(1.0 - t, 2)
	for i in 8:
		var u := float(i) / 7.0
		var q := space * Vector2(15.0 + 67.0 * u, 32.0 + (i * 5 % 9) - 23.0 * u * u)
		q += k * (n * (3 + i % 3 * 5) + d * (4 + i % 2 * 7)) * travel
		q += Vector2.DOWN * k * 22 * t * t
		_drop(ops, q, (d - n * u).normalized(), k * (1.3 + (i % 3) * .55),
			1.0 + (.5 + i % 3 * .42) * (1 - t), 1.0 - smoothstep(.37, .99 - i % 3 * .07, t))


# A flat sheet at contact bursts into a narrow, directional spray. Gravity
# acts in screen space so water falls down even when striking toward camera.
static func _splash(ops: Array, tip: Vector2, d: Vector2, n: Vector2, k: float, t: float) -> void:
	var thrust := 1.0 - pow(1.0 - t, 3)
	var push := (d * .48 - n).normalized()
	var across := Vector2(-push.y, push.x)
	var a := 1.0 - smoothstep(.08, .57, t)
	if a > .01:
		var c := Cel.new(ops, Transform2D(push * k * (.56 + .86 * thrust),
			across * k * (1.15 - .42 * thrust), tip + push * k * 11 * thrust), a)
		c.fill(BLUE, [-7,0, -3,-7, 12,-18, 9,-11, 23,-15, 14,-5, 30,-5,
			22,1, 27,5, 16,6, 22,14, 10,10, 12,19, 1,13, -5,6])
		c.fill(ICE, [-5,-3, 5,-12, 3,-8, 18,-13, 11,-4, 29,-4, 18,1, 24,4,
			11,4, 17,11, 6,8, 9,16, 1,11, -4,4])
		c.fill(FOAM, [-9,1, -2,-2, 0,-13, 3,-5, 16,-8, 9,-2, 25,-3,
			12,1, 14,4, 4,3, 6,11, 0,5])
	for i in 12:
		var v := push.rotated((i - 5.5) * .22 + .12 * sin(i * 1.9))
		var r := 12.0 + (i * 13 % 23)
		var q := tip + k * (v * (7 + (i * 5 % 9) + r * thrust) + Vector2.DOWN * (24 * t * t - 13 * t))
		var dir := (v * (1 - t) + Vector2.DOWN * t * t).normalized()
		_drop(ops, q, dir, k * (1.6 + (i % 3) * .68), 1.0 + (1 - thrust) * (1 + i % 3 * .8),
			1.0 - smoothstep(.27, 1.0 - (i % 4) * .045, t))


static func _drop(ops: Array, p: Vector2, dir: Vector2, size: float, stretch: float, a: float) -> void:
	if a <= .01 or dir.is_zero_approx(): return
	var r := size * (.55 + a * .45)
	var c := Cel.new(ops, Transform2D(dir * r * stretch, dir.orthogonal() * r, p), a)
	c.fill(BLUE, [-1.7,0, -.25,-.8, .32,-1, .86,-.73, 1,.22, .52,1, -.2,.83])
	c.fill(ICE, [-1.4,0, .11,-.8, .79,-.46, .71,.4, .13,.7])
	c.fill(FOAM, [-.6,-.12, .1,-.72, .75,-.44, .47,.06])

extends RefCounted
## Pure presentation. Only a confirmed hit opens the curtain / compresses the
## impact disk; a separate flinch event supplies the little recoil accent.

const DEPTH := Color("#133776")
const BLUE := Color("#115ee4")
const SKY := Color("#12aeff")
const SPRAY := Color("#78eaff")
const FOAM := Color("#f6ffff")
const OCHRE := Color("#8c492c")
const HONEY := Color("#eaa453")
const BONE := Color("#ffe2a0")
const IVORY := Color("#fffbea")


static func _line(out: Array, p: Vector2, q: Vector2, col: Color, w: float, a: float) -> void:
	if a > 0 and not p.is_equal_approx(q):
		out.append({"kind":"line", "a":p, "b":q, "color":Color(col, a), "width":maxf(1.0, w)})


static func _fill(out: Array, basis: Transform2D, xy: Array, col: Color, a: float) -> void:
	if a <= .01: return
	var pts := PackedVector2Array()
	for i in range(0, xy.size(), 2):
		pts.append(basis * Vector2(xy[i], xy[i + 1]))
	out.append({"kind":"poly", "points":pts, "color":Color(col, a)})


static func _drop(out: Array, p: Vector2, k: float, a: float, dx: float) -> void:
	var b := Transform2D(Vector2.RIGHT * k, Vector2(dx, -1) * k, p)
	_fill(out, b, [-3,0, -2,4, 1,5, 3,3, 3,0, 0,-7], SKY, a)
	_fill(out, b, [-2,1, -1,4, 1,4, 2,2, 0,-3], FOAM, a)


# The wake is painted on actual path segments. Cumulative distance, not current
# aim, drives the moving ripples; no chord is drawn across a turn.
static func wake(style: String, p: Vector2, q: Vector2, k: float, t: float,
		phase: float, span: float) -> Array:
	var out := []
	var d := p.direction_to(q)
	if d.is_zero_approx() or span <= 0 or t >= 1 or k <= 0: return out
	var n := d.orthogonal() * k
	var a := (1.0 - t) * (1.0 - t)
	if style == "waterfall":
		# A dark channel with alternating whitecaps on both banks. The foam
		# peels away and falls back while the channel drains.
		var width := 8.0 + 14.0 * a
		_line(out, p - d*k, q + d*k, DEPTH, (width + 5) * k, a * .87)
		_line(out, p, q, BLUE, width * k, a)
		for side: float in [-1, 1]:
			var u := phase * .054 + side
			var v := (phase + span) * .054 + side
			var l := p + n * side * (width * .37 + sin(u) * 4 + 8*t)
			var r := q + n * side * (width * .37 + sin(v) * 4 + 8*t)
			_line(out, l - d*k, r + d*k, SKY, k * (4 + 6*a), a)
			_line(out, l + n*side*2, r + n*side*2, SPRAY, k * (2 + 3*a), a)
			if sin(u) > .05:
				_line(out, l, r, FOAM, k * 2.8, a)
				var lift := 6 + 24*sin(PI*t) - 10*t*t
				_drop(out, l + n*side*13*t + Vector2.UP*k*lift, k, 1.0 - t, -d.x*.55)
	elif style == "headbutt":
		# Negative space between the pressure rails keeps the brow visible.
		for side: float in [-1, 1]:
			var l := p + n * side * (16 + 14*t)
			var r := q + n * side * (14 + 14*t)
			_line(out, l, r, OCHRE, k*6, a*.72)
			_line(out, l, r, BONE, k*3.6, a)
			if int(phase/33.0) % 2 == int(side > 0):
				_line(out, l - d*k*9, r, IVORY, k*2.5, a)
				_line(out, l + n*side*5, l + n*side*9 - d*k*10, HONEY, k*3, a)
	return out


static func geometry(fx: Dictionary) -> Array:
	var out := []
	var t := clampf(fx.progress, 0, 1)
	var d: Vector2 = fx.forward.normalized()
	var k := float(fx.get("scale", 1.0))
	if (t >= 1 and fx.phase != "windup") or k <= 0 or d.is_zero_approx(): return out
	var water: bool = fx.style == "waterfall"
	if not water and fx.style != "headbutt": return out
	match fx.phase:
		"windup", "rush", "cast":
			if water:
				_rise(out, fx.origin, fx.get("ground", fx.origin + Vector2.DOWN*21*k), d, k, t, fx.phase)
			else:
				_brow(out, fx.origin, d, k, t, fx.phase)
		"hit":
			var size := k * (1.12 if fx.get("critical", false) else 1.0)
			if water:
				_breaker(out, fx.target, d, size, t)
			else:
				_compress(out, fx.target, d, size, t)
		"status":
			_flinch(out, fx.target, k, t, water)
	return out


static func _rise(out: Array, p: Vector2, ground: Vector2, d: Vector2, k: float, t: float, phase: String) -> void:
	var load_up := smoothstep(0.0, 1.0, t) if phase == "windup" else 1.0
	var spill := smoothstep(.0, .92, t) if phase == "cast" else 0.0
	var a := (.48 + .52*load_up) * (1.0 - smoothstep(.32, 1.0, spill))
	var foot := p + (ground - p).limit_length(25*k)
	var base := foot + k * (d * (7 + 17*load_up + 10*spill) + Vector2.UP * 3)
	for side: float in [-1, 1]:
		var heel := foot + k * (Vector2(side*(41 - 15*load_up), 0) - d*13)
		var mid := heel.lerp(base, .58) + Vector2.DOWN*k*5
		var b := Transform2D((base - heel)*.01, Vector2.DOWN*k, heel)
		# Even when the forefoot and wake overlap vertically, avoid singular fills.
		if absf(b.x.x) > k*.09:
			_fill(out, b, [-4,-2, 21,-1, 16,-4, 42,1, 61,1, 85,-5, 102,-4,
				101,5, 64,10, 25,7, 31,6, 10,3], BLUE, a)
			_fill(out, b, [0,-2, 34,2, 59,3, 85,-3, 103,-4, 89,3, 54,7, 31,5], SKY, a)
			_fill(out, b, [4,-4, 41,2, 66,2, 48,5, 15,1], SPRAY, a)
		_line(out, mid, base, SKY, k*6, a)
	var h := (12 + 47*load_up + 4*sin(TAU*t)) * (1.0 - .90*spill)
	_curtain(out, base, d.x, k*(.56 + .23*spill), k*h, t, a)
	for i in 5:
		var u := fposmod(t + i*.2, 1.0)
		var x := (i - 2)*9.0 + d.x*6
		var point := base + k * Vector2(x, -h*u - 7)
		_drop(out, point, k*.82, a*sin(PI*u), d.x*.34)


# Screen-up stays vertical regardless of facing. Each falling cel pulls the
# cobalt base down before the broken white lip dissolves into individual drops.
static func _curtain(out: Array, p: Vector2, dx: float, w: float, h: float, t: float, a: float) -> void:
	var b := Transform2D(Vector2.RIGHT*w, Vector2(dx*.13, -1)*h*.01, p)
	_fill(out, b, [-31,0, -19,15, -22,61, -32,77, -28,88, -15,80, -18,96,
		-10,93, -5,83, 2,104, 9,105, 14,75, 25,90, 31,84, 22,57, 19,13, 30,1, 7,-4], DEPTH, a)
	_fill(out, b, [-26,1, -16,14, -20,65, -30,84, -17,79, -12,61, -13,92,
		-4,72, 4,102, 10,95, 13,67, 26,88, 20,58, 16,10, 22,3, 0,-2], BLUE, a)
	_fill(out, b, [-21,4, -12,15, -16,58, -25,80, -12,68, -8,30, -8,79, 2,90,
		5,100, 9,83, 7,37, 15,75, 25,83, 16,55, 13,15, 9,8, 9,32, 1,7, -5,36, -7,11], SKY, a)
	_fill(out, b, [-20,68, -30,75, -35,85, -30,91, -21,87, -17,76, -20,94,
		-17,100, -10,97, -5,85, -2,69, -10,79, -11,60, -16,51], SPRAY, a)
	_fill(out, b, [-4,44, -4,82, 0,105, 7,109, 14,104, 14,93, 9,86, 10,60, 4,72, 2,50, -1,81], SPRAY, a)
	_fill(out, b, [11,48, 10,72, 17,88, 26,94, 33,90, 34,81, 26,85, 21,70, 18,55, 17,71], SPRAY, a)
	_fill(out, b, [-36,84, -33,92, -27,94, -21,90, -17,74, -27,86, -30,81], FOAM, a)
	_fill(out, b, [-20,89, -20,99, -13,103, -8,96, -7,85, -13,91, -15,83], FOAM, a)
	_fill(out, b, [-3,80, -1,105, 7,111, 15,105, 15,97, 9,101, 4,88, 2,97], FOAM, a)
	_fill(out, b, [14,75, 18,89, 26,96, 34,92, 34,85, 27,89, 20,78, 21,84], FOAM, a)
	for i in 3:
		var u := fposmod(t*2 + i*.37, 1.0)
		var x := -12.0 + 11*i
		var y := 7.0 + 55*u
		_line(out, b*Vector2(x, y), b*Vector2(x - 1, y + 19), FOAM, 3.6*w, a*sin(PI*u))


static func _breaker(out: Array, p: Vector2, d: Vector2, k: float, t: float) -> void:
	var rise := 1.0 - pow(1.0 - minf(1.0, t/.36), 3)
	var drain := smoothstep(.33, .92, t)
	var h := (50 + 60*rise) * (1.0 - .94*drain)
	var base := p + k * Vector2(0, 18)
	# Rounded outside curls push up beside the main sheet, then peel apart.
	for side: float in [-1, 1]:
		var lip := base + k*Vector2(side*(8 + 16*t), 0)
		var curl := Transform2D(Vector2.RIGHT*side*k, Vector2.UP*k*h*.01, lip)
		_fill(out, curl, [-6,2, 11,17, 15,32, 12,42, 18,38, 14,55, 23,47,
			27,35, 25,20, 19,10, 29,14, 20,5, 8,0], BLUE, 1 - drain)
		_fill(out, curl, [1,3, 13,17, 19,36, 15,51, 23,43, 25,34, 21,20, 12,7], SKY, 1 - drain)
		_fill(out, curl, [11,10, 20,27, 19,44, 11,52, 13,58, 21,55, 26,46, 25,30, 20,16], SPRAY, 1 - drain)
		_fill(out, curl, [10,53, 14,60, 22,56, 25,48, 24,39, 21,50, 16,55, 15,50], FOAM, 1 - drain)
	_curtain(out, base, d.x, k*(.82 + .38*rise + .44*drain), k*h, t, 1 - drain)
	for i in 17:
		var x := float(i - 8)/8
		var lift := 79 - 36*absf(x) + i*11%21
		var pos := p + k*Vector2(x*(14 + 53*t) + d.x*12*t, lift*(3.8*t*t - 3.4*t - .3))
		_drop(out, pos, k*(.8 + .21*(i%4)), 1 - smoothstep(.65, 1.0 - .03*(i%4), t), x*.52)


# Just a sliver on the leading edge. No full helmet, and no impact chips on a miss.
static func _brow(out: Array, p: Vector2, d: Vector2, k: float, t: float, phase: String) -> void:
	var windup := phase == "windup"
	var charge := smoothstep(.0, 1.0, t) if windup else 1.0
	var push := 1 - pow(1 - t, 2) if phase == "cast" else 0.0
	var a := (.5 + .5*charge) * (1 - smoothstep(.5, 1.0, push))
	var tip := p + d*k*(12 + 7*charge + 23*push) + Vector2.UP*k*6
	var b := Transform2D(d*k, d.orthogonal()*k*(.63 + .37*charge + .42*push), tip)
	_fill(out, b, [-11,-16, -2,-12, 4,-6, 5,4, 0,11, -12,16, -6,9, -3,2, -5,-9], OCHRE, a)
	_fill(out, b, [-9,-15, 0,-10, 4,-4, 4,4, -2,12, -11,15, -4,9, -1,2, -3,-8], BONE, a)
	_fill(out, b, [-4,-11, 2,-6, 3,4, -2,10, -1,4, -1,-4], IVORY, a)
	if windup: return
	for side: float in [-1, 1]:
		var end := b * Vector2(-4, side*12)
		var start := b * Vector2(-23 - sin(t*TAU)*4, side*16)
		_line(out, start, end, IVORY, 2.8*k, a*.88)


static func _compress(out: Array, p: Vector2, d: Vector2, k: float, t: float) -> void:
	var snap := smoothstep(0.0, .27, t)
	var burst := 1.0 - pow(1.0 - t, 3)
	var a := 1.0 - smoothstep(.21, .64, t)
	var b := Transform2D(d*k*(1.0 - .66*snap), d.orthogonal()*k*(.7 + .68*snap), p + d*k*4*snap)
	_fill(out, b, [-15,-10, -8,-18, 3,-20, 13,-13, 17,-5, 17,6, 9,17, -2,20, -13,14, -17,4], OCHRE, a)
	_fill(out, b, [-13,-8, -6,-16, 3,-18, 11,-12, 15,-4, 14,6, 7,16, -3,18, -12,11, -14,3], HONEY, a)
	_fill(out, b, [-12,-6, -5,-14, 3,-15, 9,-9, 12,0, 8,12, 2,16, -8,12, -12,5], IVORY, a)
	_fill(out, b, [-24,0, -7,-3, 0,-23, 4,-3, 24,0, 3,4, 0,23, -5,4], IVORY, a)
	# Stagger the blunt fragments around the compressed edge; no long radial rays.
	for i in 8:
		var side := 1.0 if i%2 == 0 else -1.0
		var axis := d.rotated(side*(.46 + floorf(i*.5)*.63))
		var radius := 14 + burst*(16 + (i*7)%13 + 8*absf(axis.dot(d.orthogonal())))
		var at := p + k*(axis*radius + Vector2.DOWN*13*t*t)
		var r := k*(1 - .52*t)
		var chip := Transform2D(axis*r, axis.orthogonal()*r, at)
		var light := 1.0 - smoothstep(.36, 1.0 - .05*(i%3), t)
		_fill(out, chip, [-8,-2, 2,-4, 7,-1, 5,3, -5,3], OCHRE, light)
		_fill(out, chip, [-7,-1, 2,-3, 6,-1, 4,2, -4,2], IVORY if i%3 else BONE, light)


static func _flinch(out: Array, p: Vector2, k: float, t: float, water: bool) -> void:
	var a := 1 - smoothstep(.45, 1.0, t)
	var jitter := sin(4*PI*t)*4*(1 - t)
	var top := p + k*Vector2(jitter, -18 - 7*t)
	if water:
		for i in 4:
			var u := fposmod(t + .38*i, 1)
			_drop(out, top + k*Vector2(i*6 - 9, -21*u), k, a*sin(PI*u), (i - 1.5)*.35)
	else:
		for side: float in [-1, 1]:
			var b := Transform2D(Vector2.RIGHT*k*side, Vector2.UP*k, top)
			_fill(out, b, [10,0, 16,8, 11,9, 18,21, 24,17, 17,11, 22,9, 13,0], OCHRE, a)
			_fill(out, b, [12,1, 18,9, 13,10, 18,19, 22,17, 15,10, 20,9], IVORY, a)

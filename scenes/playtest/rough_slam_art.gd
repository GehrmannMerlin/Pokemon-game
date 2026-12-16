extends RefCounted
## Original vector cels. Neither of these artists predicts a hit: the approach
## and the recovery are anchored to the attacker, not the selected opponent.

const ROSE := Color("#ff588e")
const PLUM := Color("#a11e65")
const CREAM := Color("#fff4aa")
const PEACH := Color("#ffb597")
const BUTTER := Color("#ffc337")
const BERRY := Color("#db395e")
const MILK := Color("#fffdf0")
const VIOLET := Color("#7950d3")
const UMBER := Color("#663636")
const OCHRE := Color("#f19a53")
const IVORY := Color("#ffefc7")
const EARTH := Color("#a45138")
const LOAM := Color("#704039")
const SAND := Color("#eeb17a")
const VOLT := Color("#ffed00")
const PEAK := 69.0


# Signed lateral sprite offset only. A held pose stays on the same beat.
static func feint(close: float) -> float:
	if close <= 0 or close >= .8: return 0.0
	if close < .4: return 12.0 * sin(close * PI / .4)
	return -14.0 * sin((close - .4) * PI / .4)


# The lift is expressed in screen pixels at unit scale, never battle height.
static func slam_lift(close: float) -> float:
	if close <= 0 or close >= 1: return 0.0
	if close < .58: return PEAK * (1 - pow(1 - close / .58, 2))
	return PEAK * (1 - pow((close - .58) / .42, 2))


static func _fill(out: Array, m: Transform2D, xy: Array, c: Color, a: float) -> void:
	if a <= 0: return
	var points := PackedVector2Array()
	for i in range(0, xy.size(), 2):
		points.append(m * Vector2(xy[i], xy[i+1]))
	out.append({"kind":"poly", "points":points, "color":Color(c, a)})


static func _line(out: Array, p: Vector2, q: Vector2, c: Color, width: float, a: float) -> void:
	if a <= 0 or p.is_equal_approx(q): return
	out.append({"kind":"line", "a":p, "b":q, "width":maxf(1, width), "color":Color(c, a)})


# An uneven, folded four-point star. The bright and dark halves tumble together.
static func _glint(out: Array, p: Vector2, size: float, turn: float,
		edge: Color, face: Color, a: float) -> void:
	var m := Transform2D(turn, Vector2.ONE * size * .1, 0, p)
	_fill(out, m, [0,-13, 3,-3, 10,0, 3,3, 0,12, -3,3, -10,0, -3,-3], edge, a)
	_fill(out, m, [0,-9, 2,-2, 7,0, 2,2, 0,8, -2,2, -7,0, -2,-2], face, a)


# Side-lit clods double as the scalloped edge of the tussle cloud.
static func _puff(out: Array, p: Vector2, width: float, height: float,
		base: Color, sun: Color, a: float) -> void:
	var m := Transform2D(Vector2.RIGHT * width * .1, Vector2.DOWN * height * .1, p)
	_fill(out, m, [-10,4, -11,-1, -8,-6, -5,-6, -2,-10, 5,-10, 9,-6, 9,-2,
		12,1, 11,6, 6,9, -3,9], base, a)
	_fill(out, m, [-10,-1, -7,-5, -4,-5, -1,-9, 5,-9, 8,-6, 8,-1, 4,-3,
		2,1, -3,2, -4,0, -8,3], sun, a)


# Sample only the travelled segment; 'phase' is total distance before this
# segment, so a mid-rush correction leaves old ribbons curled along the turn.
static func wake(style: String, p: Vector2, q: Vector2, k: float, t: float,
		phase: float, span: float) -> Array:
	var out := []
	if p.is_equal_approx(q) or span <= 0 or k <= 0 or t >= 1: return out
	var d := p.direction_to(q)
	var n := d.orthogonal() * k
	var a := (1 - t) * (1 - t * .72)
	if style == "play_rough":
		var near := 1 if cos(phase * .025) > 0 else -1
		for side: float in [-near, near]:
			var pink := side > 0
			var edge := PLUM if pink else BERRY
			var silk := ROSE if pink else BUTTER
			var light := PEACH if pink else CREAM
			var steps := clampi(ceili(span / 18), 1, 4)
			var l := p + n * _fold(phase, side, t)
			for i in steps:
				var u := float(i + 1) / steps
				var v := phase + span * u
				var r := p.lerp(q, u) + n * _fold(v, side, t)
				var w := k * (5 + 10*a + side * 2*cos(v * .025))
				var overlap := l.direction_to(r) * k * 1.7
				_line(out, l-overlap, r+overlap, edge, w + 3*k, a*.81)
				_line(out, l-overlap, r+overlap, silk, w, a)
				_line(out, l-overlap+n*side, r+overlap+n*side, light, w*.5, a)
				l = r
			if int(phase / 29) % 2 == int(pink):
				var pin := p + n * side * (20 + 12*t) - d*k*8*t
				_glint(out, pin, k*(5+5*a), t*.85 + side*.35, silk, MILK, 1-t)
	elif style == "body_slam":
		# Compressed slipstream and sparse grit, not a field of flying rocks.
		for side: float in [-1, 1]:
			var l := p + n*side*(21 + 29*t)
			var r := q + n*side*(18 + 29*t)
			var plume := Transform2D(d*k, n*side, l)
			_fill(out, plume, [-25,6, -8,8, 6,6, 17,2, 8,3, 23,-4, 8,-7,
				-18,-6, -10,-2], LOAM, a*.68)
			_line(out, l-d*5*k, r, OCHRE, k*(5+5*a), a)
			_line(out, l-d*8*k+n*side, r, IVORY, k*3.5, a)
			if int(phase/31) % 2 == int(side > 0):
				var tip := l - d*10*k + n*side*(3+5*t)
				var expansion := 1 + .38*sin(phase*.07+side) + .6*t
				_puff(out, tip, k*16*side*expansion, k*11*expansion, EARTH, SAND, a)
				_puff(out, tip-d*k*10+n*side*6, k*11*side, k*7, OCHRE, IVORY, a*.9)
				_line(out, tip+n*side*12, tip+n*side*18-d*10*k, IVORY, k*4, a)
	return out


static func _fold(distance: float, side: float, t: float) -> float:
	return side*(16+7*t)*sin(distance*.025) + 3.5*sin(distance*.049) - 4*t


static func geometry(fx: Dictionary) -> Array:
	var out := []
	var playful: bool = fx.style == "play_rough"
	if not playful and fx.style != "body_slam": return out
	var t := clampf(fx.progress, 0, 1)
	var k := float(fx.scale)
	var d: Vector2 = fx.forward.normalized()
	if (t >= 1 and fx.phase != "windup") or k <= 0 or d.is_zero_approx(): return out
	match fx.phase:
		"windup", "rush", "cast":
			var ground: Vector2 = fx.get("ground", fx.origin + Vector2.DOWN*24*k)
			var close := clampf(fx.get("close", 0.0), 0, 1)
			if playful: _tease(out, fx.origin, ground, d, k, t, close, fx.phase)
			else: _compress(out, fx.origin, ground, d, k, t, close, fx.phase)
		"hit":
			if playful: _scramble(out, fx.target, d, k, t)
			else: _slam(out, fx.target, d, k, t)
		"status":
			if playful: _falling_stars(out, fx.target, k, t)
			else: _paralysis(out, fx.target, k, t)
	return out


# A folded strip on each shoulder rather than a second body. The first sweeps
# off to one side, the second catches up, and both recoil on release or miss.
static func _tease(out: Array, p: Vector2, ground: Vector2, d: Vector2, k: float,
		t: float, close: float, phase: String) -> void:
	var load_up := smoothstep(.0, 1.0, t) if phase == "windup" else 1.0
	var release := t if phase == "cast" else 0.0
	var a := (.50 + load_up * .50)*(1 - release)
	var n := d.orthogonal()
	var drift := feint(close)
	var heel := p + (ground-p).limit_length(32*k)
	if phase == "windup":
		for i in 3:
			var tip := heel + k * (-d*(18+9*load_up) + n*(i-1)*12)
			_line(out, tip+d*k*9, tip-d*k*(5+8*load_up), PLUM, k*5, a*.78)
			_line(out, tip+d*k*9, tip-d*k*(5+8*load_up), CREAM, k*2.5, a)
	for side: float in [-1, 1]:
		var beat := maxf(0, drift*side/14)
		var edge := BERRY if side > 0 else PLUM
		var silk := BUTTER if side > 0 else ROSE
		var shine := MILK if side > 0 else CREAM
		var curl := 4*sin(t*TAU) if close == 0 else 8*sin(close*TAU)
		var shoulder := p + n*k*(side*(17+curl+5*load_up+10*release) + drift*.55)
		shoulder += d*k*(9*load_up - 10*release + 9*beat)
		var m := Transform2D(d*k*(.72+.44*load_up+.48*beat), n*side*k*(.77+.45*load_up+.65*beat), shoulder)
		_fill(out, m, [10,-15, 16,-7, 16,1, 10,8, -3,12, -22,10, -39,2, -26,4,
			-31,-2, -17,2, -3,3, 7,0], edge, a)
		_fill(out, m, [11,-12, 14,-5, 14,1, 9,6, -4,10, -20,8, -30,5,
			-22,6, -25,2, -12,5, -1,5, 9,1], silk, a)
		_fill(out, m, [11,-7, 12,0, 7,5, -3,8, -16,7, -4,6, 6,3, 10,0], shine, a)
		_glint(out, m*Vector2(-12+beat*19, 12), (5+5*beat)*k, .42*side, silk, MILK, a)
		if beat > 0:
			# Offset echoes stay on the actor's side of the encounter.
			_fill(out, m, [-21,12, -5,15, 9,10, 22,-2, 14,11, 5,16, -5,18],
				silk, beat*.77)
			_line(out, m*Vector2(-24,12), m*Vector2(-14,17), shine, 2.5*k, beat)


# An impact-only comic burst: one biased flash grows through the cream cloud,
# then the overlapping puffs and spinning stars separate from it.
static func _scramble(out: Array, p: Vector2, d: Vector2, k: float, t: float) -> void:
	var blast := 1 - pow(1 - minf(1, t/.32), 3)
	var fade := 1 - smoothstep(.36, .84, t)
	var drift := p + d*k*(8*blast + 8*t)
	var r := k*(.67 + .56*blast)
	var spikes := [-54,-19, -28,-22, -34,-52, -11,-33, 6,-63, 14,-31, 46,-47,
		36,-17, 89,-8, 40,6, 57,35, 22,26, 11,64, -6,31, -36,46, -28,22, -62,17, -38,1]
	var m := Transform2D(d*r, d.orthogonal()*r, drift)
	_fill(out, m, spikes, PLUM, fade)
	_fill(out, m.scaled_local(Vector2.ONE*.91), spikes, ROSE, fade)
	_fill(out, m.scaled_local(Vector2.ONE*.77), spikes, CREAM, fade)
	for i in 7:
		var u := Vector2.from_angle(i*TAU/7 + .48*t)
		var at := drift + u*k*((14+13*blast) + 32*t*t) + Vector2.UP*k*t*(i%3)*8
		var size := k*(14 + 3*(i%3))*(.69 + .48*blast - .76*t*t)
		_puff(out, at, size, size*.92, PEACH, MILK, 1 - smoothstep(.34, .95, t))
	# Single white core; no repeat flash.
	var core := m.scaled_local(Vector2.ONE*(.75-.48*t))
	_fill(out, core, spikes, MILK, 1 - smoothstep(.20,.60,t))
	_glint(out, drift, k*(32-12*t), -.41 + t*1.5, BERRY, BUTTER, fade)
	_glint(out, drift, k*(21-8*t), -.41 + t*1.5, CREAM, MILK, fade)
	for i in 8:
		var ray := Vector2.from_angle(.23 + i*TAU/8)
		var turn := i*.83 + t*(2.8 if i%2 else -3.6)
		var at := drift + ray*k*(35 + 29*blast + (29 + (i*13)%26)*t)
		at.y += k*(26*t*t - 27*t)
		var edge := PLUM if i%3 else BERRY
		var face := ROSE if i%3 else BUTTER
		_glint(out, at, k*(11 + (i%3)*4)*(1-.53*t*t), turn, edge, face, 1-t*t)
		_glint(out, at, k*(6 + (i%3)*2)*(1-.53*t*t), turn, CREAM, MILK, 1-t*t)
		_line(out, at-ray*k*10, at-ray*k*(11+12*(1-t)), CREAM, k*3, 1-t*t)


static func _falling_stars(out: Array, p: Vector2, k: float, t: float) -> void:
	for i in 3:
		var pos := p + k*Vector2((i-1)*(24-5*t), -43+64*t*t + (i%2)*9)
		_glint(out, pos, k*(9-2*t), (i-1)*.77 + t*1.2, VIOLET, CREAM, 1-t*t)
		for side: float in [-1, 1]:
			_line(out, pos + k*Vector2(side*6, 8), pos + Vector2.DOWN*k*14,
				VIOLET, k*3.4, 1-t*t)


# No upward combat velocity: these cels only follow the presentation lift.
static func _compress(out: Array, p: Vector2, ground: Vector2, d: Vector2, k: float,
		t: float, close: float, phase: String) -> void:
	var charge := smoothstep(.0, 1.0, t) if phase == "windup" else 1.0
	var release := t if phase == "cast" else 0.0
	var h := slam_lift(close)
	var a := (.47+.53*charge)*(1-release)
	var foot := p + (ground-p).limit_length(k*36)
	var squeeze := h/PEAK
	var spread := 1 - .42*squeeze + .25*release
	# Contact shadow in perspective, broken only at the outside tips.
	var m := Transform2D(Vector2.RIGHT*k*spread, Vector2.DOWN*k*spread, foot)
	_fill(out, m, [-50,1, -36,-6, -8,-10, 21,-8, 48,-2, 45,4, 22,9, -6,10, -34,7],
		UMBER, a*(.35+.19*squeeze))
	for side: float in [-1, 1]:
		var offset := side*(29 + (1-charge)*17 + 12*release)
		var heel := foot + Vector2.RIGHT*k*offset - d*k*(12-8*charge)
		var bank := Transform2D(Vector2.RIGHT*k*side, Vector2.UP*k, heel)
		_fill(out, bank, [-13,0, 7,3, 22,9, 16,3, 30,4, 11,-2, -4,-3], EARTH, a)
		_fill(out, bank, [-9,0, 8,1, 22,7, 13,1, 24,3, 8,-1], IVORY, a)
		if close <= 0:
			# Low pressure streaks leave space around the head and center.
			var base := p.lerp(foot, .52) + d.orthogonal()*k*side*29
			_line(out, base-d*k*(21+17*charge), base+d*k*15, OCHRE, 5*k, a*.79)
			_line(out, base-d*k*(32+17*charge), base+d*k*9, IVORY, 2.5*k, a)
		else:
			var fall := smoothstep(.52,.86,close)
			for j in 3:
				var pos := p + Vector2(side*(29+9*j), -h-6+j*8)*k
				var drop := (10 + 19*squeeze + 25*fall - 4*j)*k
				var tip := pos + Vector2.DOWN*drop*(1-fall)
				var tail := pos + Vector2.UP*drop*fall
				_line(out, tail, tip, EARTH, (5-j*.65)*k, a*.78)
				_line(out, tail, tip, IVORY, (3-j*.5)*k, a)


# Heavy downward contact. Two low, hand-shaped plumes, not an expanding
# circular footprint. Their rake and leading side respond to travel direction.
static func _slam(out: Array, p: Vector2, d: Vector2, k: float, t: float) -> void:
	var push := 1 - pow(1 - minf(1.0, t/.58), 3)
	var flash := 1 - smoothstep(.1,.48,t)
	var a := 1 - t*t
	var foot := p + (Vector2.DOWN*20 + d*6)*k
	var m := Transform2D(Vector2.RIGHT*k*(.72+.35*push), Vector2.DOWN*k, foot)
	var flare := [-74,0, -20,-5, -48,-34, -12,-13, -6,-65, 4,-19, 30,-54, 18,-12,
		45,-25, 28,-5, 80,0, 22,8, 8,16, -17,10]
	_fill(out, m, flare, EARTH, flash)
	_fill(out, m.scaled_local(Vector2.ONE*.87), flare, OCHRE, flash)
	_fill(out, m.scaled_local(Vector2.ONE*.68), flare, MILK, flash)
	for side: float in [-1, 1]:
		var rake := d.y*.16 + side*d.x*.07
		var travel := Vector2(side, rake)
		var root := foot + travel*k*(10+19*t)
		var w := k*(.53+.58*push)*(1+side*d.x*.12)
		var h := k*(.83+.74*push-.8*t*t)
		var bank := Transform2D(travel*w, Vector2.UP*h, root)
		_fill(out, bank, [0,0, 19,8, 37,18, 29,8, 67,24, 57,13, 86,16, 75,8,
			99,6, 64,-3, 31,-5, 12,-4], UMBER, a)
		_fill(out, bank, [1,0, 27,7, 21,4, 52,13, 47,8, 79,14, 69,6, 88,6,
			59,-2, 26,-3], OCHRE, a)
		_fill(out, bank, [7,0, 37,5, 32,3, 69,9, 54,2, 75,5, 44,-1], IVORY, a)
		for i in 4:
			var speed := 48 + 13*i + side*d.x*6
			var at := root + (travel*(speed*push+i*5) + Vector2.UP*(4+13*sin(t*PI)+i%2*4))*k
			var size := k*(12 + 5*(i%3))*(.91+.25*push-.56*t*t)
			_puff(out, at, size*side, size*.86, EARTH, SAND, a)
			_puff(out, at + k*Vector2(4*side,-6), size*.68*side, size*.49, SAND, IVORY, a*.95)
			var grit := at + k*Vector2(5*side,-8-(16+4*i)*sin(t*PI))
			_line(out, grit, grit-k*Vector2(side*(6+i), -3), LOAM, 4*k, a)
			_line(out, grit, grit-k*Vector2(side*4, -1), IVORY, 2*k, a)
		_line(out, foot + travel*9*k, root + travel*80*w, MILK, k*4, flash)


# Only the separate confirmed paralysis event may request this yellow arc.
static func _paralysis(out: Array, p: Vector2, k: float, t: float) -> void:
	for side: float in [-1, 1]:
		var jolt := 4*cos(floor(t*8)*2.6+side)
		var m := Transform2D(Vector2.RIGHT*side*k, Vector2.DOWN*k,
			p+Vector2(side*(21+jolt),jolt*1.3)*k)
		_fill(out, m, [6,-27, 20,-30, 9,-6, 22,-11, 0,25, 7,1, -3,6], UMBER, 1-t*t)
		_fill(out, m, [8,-25, 17,-27, 6,-3, 18,-8, 3,17, 9,-1, 0,3], VOLT, 1-t*t)
		_line(out, m*Vector2(11,-21), m*Vector2(6,-6), MILK, 2.8*k, 1-t*t)

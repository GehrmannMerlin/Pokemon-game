extends RefCounted
## Projected artwork for the time and space moves. All axes and points are
## already in the effect canvas' coordinates. The battle owns all contact,
## recovery and clash clocks; nothing here advances time or mutates a shot.

const PEARL := Color("#fffdff")
const ICE := Color("#b5fcff")
const AQUA := Color("#2fe7ff")
const BLUE := Color("#2877ff")
const INDIGO := Color("#351ebf")
const ABYSS := Color("#17144b")
const IRIS := Color("#905cff")
const ORCHID := Color("#df74ff")
const ROSE := Color("#ff378f")
const PETAL := Color("#ffbdeb")


class Ink:
	var c
	var unit: float
	var a: float
	var diag: float
	var corners: Rect2
	var age: float
	var t: float
	var o: Vector2
	var p: Vector2
	var d: Vector2

	func _init(canvas, fx: Dictionary) -> void:
		c = canvas
		o = fx.origin
		p = fx.head
		d = fx.dir
		d = Vector2.RIGHT if d.is_zero_approx() else d.normalized()
		a = clampf(fx.get("alpha", 1.0), 0, 1)
		unit = clampf(float(fx.scale) / .43, .64, 2.10)
		corners = fx.get("bounds", Rect2(0, 0, 896, 640))
		diag = maxf(corners.size.length(), 100)
		t = clampf(fx.t, 0, 1)
		age = fx.age

	func stroke(points: PackedVector2Array, size: float, tint: Color, opacity := 1.) -> void:
		if a * opacity > .004 and points.size() > 1:
			c.draw_polyline(points, Color(tint, minf(a * opacity, 1.0)), maxf(.65, size * unit), true)

	func line(b: Vector2, e: Vector2, size: float, tint: Color, opacity := 1.) -> void:
		if a * opacity > .004 and b.distance_squared_to(e) > .02:
			c.draw_line(b, e, Color(tint, minf(a * opacity, 1.0)), maxf(.65, size * unit), true)

	func glow(center: Vector2, r: float, tint: Color, opacity: float) -> void:
		if a * opacity > .004 and r > .2:
			c.draw_circle(center, r, Color(tint, minf(a * opacity, 1.0)), true, -1, true)

	func crystal(center: Vector2, axis: Vector2, r: float, w: float, tint: Color, opacity := 1.) -> void:
		if a * opacity <= .004 or r < .37 or w < .29:
			return
		var u := axis * r
		var v := axis.orthogonal() * w
		c.draw_colored_polygon(PackedVector2Array([center+u, center+v, center-u, center-v]),
			Color(tint, minf(a * opacity, 1.0)))

	func spark(center: Vector2, axis: Vector2, r: float, tint: Color, opacity := 1.) -> void:
		crystal(center, axis, r, .12 * r, tint, opacity)
		crystal(center, axis.orthogonal(), r * .59, .09 * r, tint, opacity)

	func arc(center: Vector2, basis: Vector2, rx: float, ry: float, start: float, span: float,
			size: float, tint: Color, opacity := 1.) -> void:
		if a * opacity <= .004 or minf(rx, ry) < .6: return
		var pts := PackedVector2Array()
		var steps := maxi(5, ceili(absf(span) * 9.0))
		for i in steps + 1:
			var ang := start + span * i / steps
			pts.append(center + basis * (rx * cos(ang)) + basis.orthogonal() * (ry * sin(ang)))
		stroke(pts, size, tint, opacity)

	func warp(fx: Dictionary, pos: Vector2, axis: Vector2, span: float, width: float, power: float) -> void:
		if fx.get("warp") != null:
			fx.warp.submit(fx, pos, axis, span, width, a * power, age / 13.0)


static func draw_fx(canvas, fx: Dictionary) -> void:
	if fx.get("alpha", 1.0) <= .004:
		return
	var ink := Ink.new(canvas, fx)
	if fx.key == "roar_of_time":
		_roar(ink, fx)
	elif fx.key == "spacial_rend":
		_rend(ink, fx)


# Broken paired clockwork rims with diamond hour markers. During rupture the
# twelve sectors detach: each sector keeps its own needles and its own ticks.
static func _dial(b: Ink, center: Vector2, radius: float, turn: float, drift: float, alpha: float) -> void:
	if alpha < .015:
		return
	for i in 12:
		var theta := turn + TAU * i / 12
		var side := Vector2.from_angle(theta)
		var loc := center + side * (drift * (1.0 + .55 * sin(i * 13.2)))
		var color := ICE if i % 3 == 0 else AQUA
		b.arc(loc, Vector2.RIGHT, radius, radius, -theta - .201, .402, 5.6, BLUE, alpha * .48)
		b.arc(loc, Vector2.RIGHT, radius, radius, -theta - .188, .376, 1.7, color, alpha)
		b.arc(loc, Vector2.RIGHT, radius*.84, radius*.84, -theta - .152, .304, 1.0, ICE, alpha*.66)
		var axis := Vector2.from_angle(theta + drift * .0017)
		var r := radius * (.10 if i%3 == 0 else .058)
		b.crystal(loc + side * radius * .90, axis, r, r*.42, color, alpha)
		for signum: float in [-1.,1.]:
			var tick := side.rotated(signum*.121)
			b.line(loc + tick * radius * .924, loc + tick * radius * .982, 1.35, AQUA, alpha*.78)


static func _roar(b: Ink, fx: Dictionary) -> void:
	var k := b.unit
	var t := b.t
	var age := b.age
	match fx.phase:
		"windup":
			var buildup := smoothstep(0., .90, t)
			var r := (42 + 76*buildup + 10*sin(PI*t)) * k
			var c := b.o - b.d * (15 + buildup * 32) * k
			b.warp(fx, c, b.d, r, 0, .19 + .41*buildup)
			_dial(b, c, r, -.017*age - t*t*.72, 0, .44 + buildup*.53)
			for i in 4:
				var a := i * PI*.5 + age*.044
				var hand := Vector2.from_angle(a)
				b.arc(c, Vector2.RIGHT, r*.71, r*.71, -a, 1.19, 2.7, BLUE, .92)
				b.arc(c, Vector2.RIGHT, r*.67, r*.67, -a+.12, .68, 1.5, ICE)
				b.crystal(c + hand*r*.59, hand, r*.145, r*.027, AQUA, .76)
			for i in 24:
				var u := fposmod(i*.618 + t*1.6, 1.)
				var axis := Vector2.from_angle(i*2.4 + .46*u)
				var tip := b.o + axis * ((1-u*u)*r*(1.15 + .59 * sin(i*41.)) + k*9)
				b.line(tip + axis.rotated(.24)*k*(3+17*u), tip, 1.4, ICE, .86*sin(PI*u))
				b.glow(tip, k*1.9, AQUA, .88*sin(PI*u))
			var chest := b.o + b.d * k * 6
			b.glow(chest, k*(10+18*buildup), BLUE, .23)
			b.crystal(chest, Vector2.UP, k*(6+12*t), k*(4+7*t), AQUA, .93)
			b.crystal(chest, Vector2.UP, k*(3+10*t), k*(2+5*t), PEARL)
			b.spark(chest, b.d, k*(12+21*t*t), ICE)
		"flight", "clash":
			var strength := .49 if fx.phase == "clash" else .87
			b.warp(fx, b.p, b.d, k*(68 + 19*sin(age*.43)), 0, strength)
			_channel(b, fx, 1.)
		"miss":
			# No explosion, clock fragments, or post-processing on a dodge.
			_channel(b, fx, .58 * (1-t))
		"hit":
			var c: Vector2 = fx.get("target_center", b.p)
			var grow := 1.0 - pow(1.-t, 3.2)
			var tail := 1.0 - smoothstep(.38, 1., t)
			var shock := 34*k + b.diag*.49*grow
			b.warp(fx, c, b.d, shock, 0, tail)
			_channel(b, fx, 1.0 - smoothstep(.12, .54, t))
			var r := 49*k + b.diag*.168*grow
			_dial(b, c, r, -.32+t*.57, grow*grow*b.diag*.105, tail)
			# Bands of broken time expand to the bezel, independently of the
			# player's movement and the length of the actual swept path.
			for i in 6:
				var a := i*PI/3 + t*.67
				b.arc(c, Vector2.RIGHT, shock, shock, a+.03, .88, 9.0, BLUE, .27*tail)
				b.arc(c, Vector2.RIGHT, shock, shock, a+.05, .84, 2.0, ICE, .9*tail)
				b.arc(c, Vector2.RIGHT, shock*.91, shock*.91, a+.10, .63, 1.5, AQUA, .7*tail)
			for i in 31:
				var angle := i*2.39996 + t*(.16 + .28*sin(i*5.))
				var axis := Vector2.from_angle(angle)
				var speed := .52 + .42*sin(i*21.9)
				var distance := (18*k + (.19+speed*.91)*shock)
				var q := c + axis * distance
				var tint := AQUA if i%3 else PEARL
				b.crystal(q, axis, k*(5+42*speed)*tail, k*(.8+2*speed), tint, .95*tail)
				if i%3 == 0: b.spark(q, axis.rotated(.64), 11*k, ICE, tail)
			# A short inner shock drives a ring of fractured lancets ahead
			# of the larger dial. It is already fading as the outer rim opens.
			var outward := 1. - smoothstep(.21, .73, t)
			for i in 19:
				var ray := Vector2.from_angle(i * 2.39996 + t * .42)
				var span := k * (23 + 19 * sin(i * 7.93))
				var tip := c + ray * (28*k + grow * (span + 108*k))
				b.crystal(tip, ray, span*1.23, 3.8*k, BLUE, .90*outward)
				b.crystal(tip, ray, span, 1.9*k, ICE, outward)
			b.glow(c, k*(48+86*t), BLUE, .21 * tail)
			b.glow(c, k*(30+75*t), ICE, .48 * (1.0-smoothstep(0, .36, t)))
			b.spark(c, b.d, k*(197-130*t), PEARL, 1.0-smoothstep(.02,.32,t))


static func _channel(b: Ink, fx: Dictionary, strength: float) -> void:
	if strength < .013:
		return
	var k := b.unit
	# Trim just the muzzle: the projection's first sample is the center of
	# the sprite, not the jaw. Keep every later bend and the true leading tip.
	var start := b.o
	var path := PackedVector2Array()
	var actual: PackedVector2Array = fx.get("path", PackedVector2Array())
	var breath := 33. * k
	for q in actual:
		if path.is_empty():
			if q.distance_to(b.o) < breath: continue
			start = b.o.move_toward(q, breath)
			path.append(start)
		if q.distance_squared_to(path[-1]) > .36: path.append(q)
	if path.is_empty(): path.append(b.o.move_toward(b.p, breath))
	if b.p.distance_squared_to(path[-1]) > .36: path.append(b.p)
	var jaw := b.o.move_toward(path[0], 17. * k)
	b.line(jaw, path[0], 5.7, AQUA, .49 * strength)
	b.line(jaw, path[0], 2.2, PEARL, .72 * strength)
	var width := 1. + .09*sin(b.age*.61)
	if path.size() > 1:
		# Wide atmospheric shell; alternating ice / cobalt strands follow
		# the original soft-lock bend rather than a straight aim line.
		# The first elliptical aperture masks flat line caps without
		# covering the sprite. Narrow the glow before the first ring.
		b.stroke(path, 60*width, INDIGO, .18*strength)
		b.stroke(path, 45*width, BLUE, .64*strength)
		b.stroke(path, 28*width, AQUA, .49*strength)
		b.stroke(path, 9*width, ICE, .90*strength)
		b.stroke(path, 3.7, PEARL, strength)
		var length := 0.0
		for i in range(1,path.size()):
			length += path[i].distance_to(path[i-1])
		var sections := clampi(ceili(length / (11*k)), 5, 110)
		var trail := PackedVector2Array()
		var along := 0.0
		var segment := 1
		for i in sections + 1:
			var wanted := length*i/sections
			while segment < path.size()-1 and along+path[segment-1].distance_to(path[segment]) < wanted:
				along += path[segment-1].distance_to(path[segment])
				segment += 1
			trail.append(path[segment-1].move_toward(path[segment], maxf(0., wanted-along)))
		for j in 4:
			var strand := PackedVector2Array()
			for i in trail.size():
				var u := float(i)/sections
				var d := trail[maxi(0, i-1)].direction_to(trail[mini(sections, i+1)])
				var wav := sin(u*length/(k*29.) - b.age*.36 + j*PI*.5)
				strand.append(trail[i] + d.orthogonal()*k*(10+25*u)*wav)
			b.stroke(strand, 3.1 if j%2 == 0 else 1.45, ICE if j%2 == 0 else AQUA, strength*.87)
		var aperture := path[0].direction_to(path[1])
		_ripple(b, path[0] + aperture * 4 * k, aperture, k*26, .90*strength, 2)
		var rings := clampi(floori(length/(k*73)), 1, 7)
		for i in rings:
			var u := (i + fposmod(b.age*.063, 1.))/rings
			var ix := clampi(roundi(u*sections), 0, sections)
			var tangent := trail[maxi(0,ix-1)].direction_to(trail[mini(sections,ix+1)])
			_ripple(b, trail[ix], tangent, k*(18+34*u), strength*(.32+.46*sin(PI*u)), i)
	_ripple(b, b.p, b.d, k*62*width, strength, 1)
	_ripple(b, b.p-b.d*13*k, b.d, k*44, strength, 0)
	b.spark(b.p, b.d.orthogonal(), 36*k, ICE, strength)


static func _ripple(b: Ink, pos: Vector2, direction: Vector2, r: float, alpha: float, index: int) -> void:
	if direction.is_zero_approx(): return
	for i in 3:
		var a := i*TAU/3 + .045*b.age + index
		b.arc(pos, direction, .36*r, r, a, 1.86, 7.9, INDIGO, .63*alpha)
		b.arc(pos, direction, .36*r, r, a, 1.86, 3.9, AQUA, .91*alpha)
		b.arc(pos, direction, .36*r, r, a, 1.68, 1.4, PEARL, alpha)


static func _rend(b: Ink, fx: Dictionary) -> void:
	var k := b.unit
	var t := b.t
	# A raking cut, not a second forward beam. The surface is oblique to
	# the flight direction; on contact the entire court slips along it.
	var blade := b.d.rotated(-1.02)
	var n := blade.orthogonal()
	match fx.phase:
		"windup":
			var arm := b.o - b.d.orthogonal()*k*5 + b.d*20*k
			var charge := smoothstep(.08,.91,t)
			var r := (29+44*charge)*k
			var hinge := arm + b.d*13*k
			for signum: float in [-1, 1]:
				var edge := hinge + signum*blade*r
				var bezier := PackedVector2Array()
				for i in 23:
					var u := i / 22.0
					var s := u*2-1
					bezier.append(hinge + blade*(s*r) - b.d * (1-s*s) * k * (22+8*signum) * (1.0-charge*.83))
				b.stroke(bezier, 8, IRIS, .24)
				b.stroke(bezier, 2.8, ROSE if signum>0 else ORCHID, .82)
				b.stroke(bezier, 1.1, PEARL)
				b.spark(edge, blade, 14*k*charge, PETAL)
			for i in 11:
				var u := fposmod(i*.618 + t*1.45,1.)
				var a := Vector2.from_angle(2.4*i+.9*u)
				var pos := arm + a*k*(69-63*u)
				b.crystal(pos, a.rotated(.54), k*(3+4*u), k*1.5, PETAL, .91*sin(PI*u))
			b.glow(arm, k*(12+charge*12), IRIS, .33)
			b.glow(arm, k*(5+6*charge), ROSE, .87)
			b.glow(arm, k*(4+4*charge), PETAL, .95)
			b.glow(arm + Vector2(-1.8,-1.9)*k, k*(2+3*charge), PEARL, .95)
			b.spark(arm, blade, k*(13+25*charge), PEARL)
		"flight", "clash", "miss":
			var fade := 1. - t if fx.phase == "miss" else 1.0
			var r := k*(73 + 56*smoothstep(0.,9.,b.age))
			if fx.phase != "miss":
				b.warp(fx, b.p, blade, r, k*6, .55 if fx.phase == "clash" else .81)
			# The gliding plane sheds fragments from its trailing end.
			for i in 13:
				var u := fposmod(i*.618 + b.age*.049, 1.)
				var q := b.p + blade*r*.86*sin(i*7.74) - b.d*k*(4+104*u)
				b.crystal(q, b.d, k*(3+15*u), k*(1.+1.3*(1-u)), ORCHID if i%2 else PETAL, fade*(1-u))
			_lips(b, b.p, blade, r, 6*k, fade)
			b.spark(b.p, blade, 33*k, PEARL, fade)
		"hit":
			var c: Vector2 = fx.get("target_center", b.p)
			var opening := .38 + .62 * smoothstep(0, .17, t)
			var release := 1.0 - smoothstep(.39, .82, t)
			var flare := 1. - smoothstep(.66, 1., t)
			var length := b.diag * (.48 + .44*smoothstep(0.,.20,t)) * (1.-.56*smoothstep(.72,1.,t))
			var width := k * (1.4 + opening*release*32.)
			b.warp(fx, c, blade, length, width, .98 * flare)
			_lips(b, c, blade, length, width, flare)
			# Opposite angular shears meet in one snap. Star facets run
			# parallel to the lips, never a second strike or a displaced body.
			for signum: float in [-1.,1.]:
				for j in 4:
					var q := c + signum * blade * (13+41*t+j*51) * k
					var start := q + signum*n*k*(14 + j*7 + t*45)
					var end := start + signum*(blade*.96 - n*.19)*k*(30+j*15)
					b.line(start, end, 3, ROSE if j%2 else IRIS, .55*flare)
					b.line(start, end, 1, PEARL, flare)
			for i in (47 if fx.get("critical",false) else 29):
				var side := -1.0 if i%2 else 1.0
				var u := fposmod(i*.618034 + .55, 1.0) * 2.0 - 1.0
				var v := .5 + .5*cos(i*7.39)
				var q := c + blade * (b.diag*.345*u + side * k*(28+92*v)*t)
				q += n*side * k*(width*(1.-.5*u*u)/k + (7+126*v)*(1.-pow(1.-t,2.7)))
				var axis := blade.rotated(.79 * sin(i*19. + side*3.*t))
				var radius := (6+21*v)*k
				b.crystal(q, axis, radius, radius*.30, IRIS if i%2 else ROSE, .89*flare)
				b.crystal(q + axis.orthogonal()*radius*.08, axis, radius*.84, radius*.12, PEARL, flare)
				if i%3 == 0:
					b.spark(q, n, radius*1.35, PETAL, flare)
			var flash := maxf(1.-smoothstep(.0,.24,t), 1.-smoothstep(.0,.14,absf(t-.7)))
			b.spark(c, blade, k*(96+34*flash), PEARL, flash)
			b.spark(c, n, k*70, PETAL, .89*flash)


static func _lips(b: Ink, center: Vector2, axis: Vector2, r: float, width: float, alpha: float) -> void:
	if alpha < .015: return
	for side: float in [-1.,1.]:
		var normal := axis.orthogonal()*side
		var edge := PackedVector2Array()
		var reflection := PackedVector2Array()
		for i in 39:
			var u := i/19. - 1.
			var p := center + r * axis * u
			var offset := width * (1.-u*u)
			edge.append(p + normal * offset)
			reflection.append(p + normal * (offset + b.unit*(1.-u*u)*(5+4*cos(6*u+side+b.age*.13))))
		var tint := ROSE if side>0 else IRIS
		b.stroke(edge, 17, tint, .23*alpha)
		b.stroke(edge, 7, tint, .72*alpha)
		b.stroke(edge, 3.5, PETAL if side>0 else ORCHID, .96*alpha)
		b.stroke(edge, 1.5, PEARL, alpha)
		b.stroke(reflection, 1.2, PETAL if side>0 else ICE, .8*alpha)
		for j in 6:
			var u := fposmod(.157*j+.08*side+.021*b.age, 1.)*2.-1.
			var p := center + r * axis * u + normal * width * (1.-u*u)
			b.spark(p, axis, b.unit*(4+8*(1.-u*u)), PEARL, .83*alpha)

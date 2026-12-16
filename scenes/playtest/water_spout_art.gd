extends RefCounted
## Water Spout is a rising plume, not a second Hydro Pump. All arguments are
## projected positions; the caller owns the release HP, real tip and contacts.

const TRENCH := Color("#082b76")
const BLUE := Color("#095bba")
const SEA := Color("#009bea")
const RIM := Color("#36dcff")
const ICE := Color("#a9faff")
const WHITE := Color("#f5ffff")
const STEPS := 22


static func _seed(i: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + 17.7) * 43758.5453, 1.0)


# Keep the critical-HP jet legible at overview zoom. Does not affect collision.
static func _pressure(ratio: float) -> float:
	return lerpf(.38, 1.0, clampf(ratio, 0.0, 1.0))


static func draw_charge(c, body: Vector2, tip: Vector2, scale: float, progress: float,
		frame: int, ratio: float) -> void:
	var k := scale * _pressure(ratio)
	var fill := smoothstep(.10, .94, progress)
	var mouth := body + Vector2.UP * 13.0 * scale
	# Two low, flattened arcs of bubbles turn inward, then up. No aim laser.
	for bank: float in [-1, 1]:
		var arc := PackedVector2Array()
		for i in 15:
			var a := i * .155 + frame * .09
			var orbit := Vector2(cos(a), sin(a) * .34) * bank
			arc.append(body + orbit * k * (88 - i * 2.9 - fill * 18))
		c.draw_polyline(arc, Color(BLUE, .56), k * 9, true)
		c.draw_polyline(arc, Color(ICE, .89), k * 3.6, true)
		for i in 7:
			var u := fposmod(frame * .067 + _seed(i * 29), 1.0)
			var pos := mouth + Vector2(bank * (1 - u) * (67 + 40 * _seed(i)), 11 - 46 * u * u) * k
			_bead(c, pos, k * (3 + 5 * _seed(i * 11)), .09 + sin(PI * u) * .91)
	# A thin column breaks the surface just before release. Its mouth is
	# continuous across the windup/release boundary even at point-blank range.
	if fill > .03:
		var aim := body.direction_to(tip)
		var crest := mouth + Vector2(aim.x * 9, -fill * 101) * k
		c.draw_line(mouth, crest, Color(BLUE, .85), k * (6 + fill * 25), true)
		c.draw_line(mouth, crest, Color(RIM, .95), k * (3 + fill * 16), true)
		c.draw_line(mouth, crest, Color(WHITE, .95), k * (1 + fill * 7), true)
		_crown(c, crest, aim, k * (.12 + fill * .58), frame, .18 + fill * .8)


static func draw_stream(c, body: Vector2, tip: Vector2, scale: float, age: int,
		frame: int, fade: float, ratio: float) -> void:
	if fade <= .001:
		return
	var pressure := _pressure(ratio)
	var k := scale * pressure * (.58 + .42 * fade)
	var mouth := body + Vector2.UP * 13.0 * scale
	var open := smoothstep(0, 5, age)
	var lift := (105 + 71 * open + sin(frame * .51) * 4.5) * k
	var delta := tip - mouth
	# Give near-vertical shots a lateral roll instead of folding the two
	# sides back through one another. All arches end on the real projectile.
	var lean := (1.0 - smoothstep(0, 185 * k, absf(delta.x))) * 126 * k
	if delta.x < 0: lean = -lean
	var a := mouth + Vector2(lean * .21, -1.46 * lift)
	var b := mouth + Vector2(lean, -1.17 * lift) + delta * .43
	var spine := PackedVector2Array()
	var rails := PackedVector2Array()
	for i in STEPS + 1:
		spine.append(mouth.bezier_interpolate(a, b, tip, float(i) / STEPS))
	for i in STEPS + 1:
		var t := float(i) / STEPS
		var axis := spine[maxi(0, i-1)].direction_to(spine[mini(STEPS, i+1)])
		var radius := 9 + 25 * smoothstep(.0, .26, t) + 19 * sin(t * PI * 1.85) * sin(t * PI)
		radius += 25 * smoothstep(.72, 1, t) + sin(t * 31 - frame * .64) * 5.2
		radius *= 1 - .9 * smoothstep(.93, 1, t)
		rails.append(axis.orthogonal() * k * radius)
	# The dark back, blue body and white caustic share every cross-section.
	# Split quads into triangles so even a very tight turn cannot self-cross.
	for i in STEPS:
		var p := spine[i]
		var q := spine[i+1]
		var x := rails[i]
		var y := rails[i+1]
		_band(c, p + x, q + y, q + y * .44, p + x * .44, Color(RIM, .78 * fade), Color(SEA, .93 * fade))
		_band(c, p + x * .44, q + y * .44, q - y * .22, p - x * .22, Color(SEA, .93 * fade), Color(BLUE, .98 * fade))
		_band(c, p - x * .22, q - y * .22, q - y * .86, p - x * .86, Color(BLUE, .98 * fade), Color(TRENCH, .90 * fade))
		_band(c, p - x * .86, q - y * .86, q - y, p - x, Color(TRENCH, .90 * fade), Color(RIM, .77 * fade))
	# Broken longitudinal reflections sweep out of the throat towards the front.
	for j in 4:
		var line := PackedVector2Array()
		for i in STEPS + 1:
			var offset := -.9 + j * .6 + sin(i * .68 - frame * .31 + j * 1.8) * .09
			line.append(spine[i] + rails[i] * offset)
		c.draw_polyline(line, Color(WHITE if j == 3 else RIM, fade * (.47 if j < 2 else .84)), k * (3.2 + j * .42), true)
	# White-water sheets peel off and fall back into the stream.
	for j in 6:
		var sheet := PackedVector2Array()
		var bank := -1.0 if j % 2 else 1.0
		var start := 1 + 2 * j
		var count := 9 if j < 4 else 8
		for i in count:
			var u := float(i) / (count - 1)
			var index := start + i
			var lift_off := (17 + 28 * _seed(j * 23)) * sin(u * PI) * k
			var phase := index * .81 - frame * .4 + j * 2.33
			var plume := spine[index] + rails[index] * bank * (.59 + .25 * sin(phase))
			sheet.append(plume + rails[index].normalized() * bank * lift_off * (.69 + .35 * sin(phase * .56)))
		var width := (8 + 6 * _seed(j * 37)) * k
		c.draw_polyline(sheet, Color(SEA, .76 * fade), width, true)
		c.draw_polyline(sheet.slice(1, -1), Color(ICE, fade), width * .55, true)
		var flow := fposmod(frame * .051 + _seed(j * 5), 1)
		var r := flow * (count - 3)
		var drop := sheet[1 + int(r)].lerp(sheet[2 + int(r)], fposmod(r, 1))
		_bead(c, drop, .69 * width, sin(flow * PI) * fade)
	for i in 38:
		var u := fposmod(_seed(i * 3) + frame * (.031 + _seed(i) * .023), 1)
		var lane := (1.0 if i % 2 else -1.0) * (.08 + 2.04 * _seed(i * 13))
		var index := mini(STEPS - 1, int(u * STEPS))
		var t := u * STEPS - index
		var p := spine[index] + rails[index] * lane
		var end := spine[index+1] + rails[index+1] * lane
		var spot := p.lerp(end, t)
		var alpha := fade * sin(u * PI)
		if absf(lane) > 1:
			_bead(c, spot, (2.2 + 4.9 * _seed(i * 37)) * k, alpha)
		else:
			c.draw_line(spot, spot + (end - p) * .75, Color(ICE, alpha), k * 4.0, true)
	# A second, aerated silhouette breaks through the top of the column.
	# Its lobes turn forward while the smaller falling edge rides the hitbox.
	var direction := body.direction_to(tip)
	_crown(c, spine[8], direction, k * (.74 + .26 * open), frame, fade)
	_breaker(c, tip, spine[-2].direction_to(tip), k, frame, fade)


static func _band(c, a: Vector2, b: Vector2, d: Vector2, e: Vector2, high: Color, low: Color) -> void:
	if absf((b-a).cross(d-a)) > .05:
		c.draw_polygon(PackedVector2Array([a,b,d]), PackedColorArray([high,high,low]))
	if absf((d-a).cross(e-a)) > .05:
		c.draw_polygon(PackedVector2Array([a,d,e]), PackedColorArray([high,low,low]))


static func _bead(c, p: Vector2, radius: float, alpha: float) -> void:
	c.draw_circle(p, radius, Color(SEA, alpha), true, -1, true)
	c.draw_circle(p + Vector2(-.15,-.27) * radius, radius * .72, Color(WHITE, alpha), true, -1, true)


# Each plume contains a deep foot, a pale curling sheet, a torn foamy lip
# and a free droplet. The crest is screen-up even for north/south shots.
static func _crown(c, top: Vector2, aim: Vector2, k: float, frame: int, opacity: float) -> void:
	for j in 9:
		var side := (j - 4) * .25
		var time := frame * .28 + j * 2.31
		var cycle := fposmod(.048 * frame + _seed(j * 17), 1.0)
		var width := (110 + _seed(11 * j) * 31) * side + aim.x * 51
		var height := 57 - 31 * absf(side) + sin(time) * 11 + _seed(j * 43) * 32
		var path := PackedVector2Array()
		for i in 10:
			var t := i / 9.0
			var pos := Vector2(width * t, 12.0 - t * height * (3.25 - 2.7 * t))
			pos.x += side * 28 * (1 - t) + aim.x * 24 * cycle
			pos.y += 19 * (cycle - .5)
			path.append(top + pos * k)
		var weight := 15 + 9 * _seed(j * 19)
		c.draw_polyline(path, Color(BLUE, opacity * .83), weight * k, true)
		c.draw_polyline(path, Color(RIM, opacity * .96), weight * k * .74, true)
		c.draw_polyline(path.slice(3), Color(WHITE, opacity), weight * k * .42, true)
		for i in [5,7,9]:
			var p: Vector2 = path[i] + Vector2.UP * (sin(time + i) * 4 + 3) * k
			c.draw_circle(p, k * (5.0 + _seed(i * 13 + j) * 6.5), Color(WHITE, opacity * .98), true, -1, true)
		var spray := path[6] + Vector2((side + aim.x * .4) * 64 * cycle, 66 * cycle * (cycle - 1.5)) * k
		_bead(c, spray, k * (3 + _seed(j * 39) * 4), opacity * sin(cycle * PI))


static func _breaker(c, tip: Vector2, axis: Vector2, k: float, frame: int, opacity: float) -> void:
	var edge := PackedVector2Array()
	for i in 21:
		var u := (i - 10) * .1
		var roll := sin(frame * .4 + i * 1.37)
		var p := tip + (axis.orthogonal() * u * 58 - axis * (u*u*34 + 4 + 5 * roll)) * k
		edge.append(p)
		if i % 2 == 0:
			c.draw_line(p - axis * (19 + 9 * roll) * k, p, Color(RIM, .79 * opacity), 19 * k, true)
			c.draw_circle(p, (10 + 5 * _seed(i + 7)) * k, Color(WHITE, opacity * .93), true, -1, true)
			_bead(c, p - axis * (19 + 15 * roll) * k, 4.7 * k, opacity)
	c.draw_polyline(edge, Color(ICE, opacity), 12 * k, true)
	c.draw_polyline(edge, Color(WHITE, opacity), 6 * k, true)


static func draw_hit(c, center: Vector2, direction: Vector2, scale: float, progress: float,
		frame: int, ratio: float) -> void:
	if progress >= 1.0:
		return
	var k := scale * _pressure(ratio)
	var spread := smoothstep(0, .54, progress)
	var fade := 1 - smoothstep(.27, 1.0, progress)
	var flash := 1.0 - smoothstep(0, .32, progress)
	if flash > 0:
		c.draw_circle(center, k * (36 + 57 * spread), Color(RIM, .69 * flash), true, -1, true)
		c.draw_circle(center, k * (23 + 51 * spread), Color(WHITE, .94 * flash), true, -1, true)
	for i in 15:
		var side := (i - 7) / 7.0
		var offset := Vector2(side * (175 + 53 * _seed(i * 7)), -30 * _seed(i)) + direction * 62
		var height := (1 - absf(side) * .54) * (113 + 117 * _seed(i * 31))
		var path := PackedVector2Array()
		for j in 7:
			var u := lerpf(progress * progress * .78, minf(1, .13 + progress), j / 6.0)
			path.append(center + (offset * (1.0 - (1-u) * (1-u)) + Vector2.UP * (height * u * (3.56 - 3.7 * u))) * k)
		var w := k * (8 + 16 * _seed(i * 23)) * (1 - .82 * progress)
		c.draw_polyline(path, Color(BLUE, fade * .82), w, true)
		c.draw_polyline(path, Color(RIM, fade), w * .61, true)
		c.draw_polyline(path.slice(3), Color(WHITE, fade), w * .34, true)
		c.draw_circle(path[4], w * .42, Color(ICE, fade), true, -1, true)
		_bead(c, path[-1], w * .64, fade)
		_bead(c, path[-1] + Vector2(side * 27, -18 + 11 * sin(i + frame * .14)) * k, k * 4, fade)

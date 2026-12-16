extends RefCounted
## The footprint lives in the arena plane behind both sprites. Air, dust and
## flying grit live in screen space. Nothing here predicts damage or paralysis.
const Layout = preload("res://scenes/playtest/arena_art.gd")
const FLOOR := Layout.FLOOR
const COURT := [FLOOR.position, Vector2(FLOOR.end.x, FLOOR.position.y),
		FLOOR.end, Vector2(FLOOR.position.x, FLOOR.end.y)]
const INK := Color("#372435")
const SIENNA := Color("#87433c")
const CORAL := Color("#ff7947")
const APRICOT := Color("#ffbd6e")
const CLAY := Color("#ba7156")
const BISCUIT := Color("#f1aa70")
const CREAM := Color("#ffe3ad")
const LIGHT := Color("#fffdee")


# Clip individual ribbons, rather than clamping each vertex and drawing a
# misleading extra line at the wall. Intact polygons need no clipping.
static func _floor(c, points: PackedVector2Array, color: Color, alpha: float) -> void:
	if alpha < .012: return
	for p in points:
		if p.x < FLOOR.position.x or p.x > FLOOR.end.x or p.y < FLOOR.position.y or p.y > FLOOR.end.y:
			for part in Geometry2D.intersect_polygons(points, COURT):
				if not Geometry2D.triangulate_polygon(part).is_empty():
					c.draw_colored_polygon(part, Color(color, alpha))
			return
	c.draw_colored_polygon(points, Color(color, alpha))


static func _band(c, center: Vector2, rim: PackedVector2Array, first: int, count: int,
		outer: float, inner: float, color: Color, alpha: float) -> void:
	if alpha < .012: return
	var points := PackedVector2Array()
	for i in range(first, first + count + 1):
		points.append(center.lerp(rim[i % rim.size()], outer))
	for i in range(first + count, first - 1, -1):
		points.append(center.lerp(rim[i % rim.size()], inner))
	_floor(c, points, color, alpha)


static func draw_footprint(c, state: Dictionary, impact: bool, fighter = null) -> void:
	var center: Vector2 = state.center
	var r := float(state.radius)
	var t: float = 1.0 - float(state.left) / state.max if impact else float(state.elapsed) / state.landing
	if t >= 1.0: return
	if r <= 0:
		if not impact and fighter != null and fighter.height > 0: _shadow(c, fighter)
		return
	var rim := PackedVector2Array()
	for i in 96:
		rim.append(center + Vector2.from_angle(TAU * i / 96.0) * r)
	var fade := 1.0 - smoothstep(.02, .30, t) if impact else smoothstep(0, .2, t)
	var locked := impact or bool(state.committed)
	var pulse := smoothstep(.64, .97, t) if not impact else 1.0
	var width := minf(16 / r, .048)
	var paint := LIGHT if impact else (APRICOT if locked else CORAL)
	_floor(c, rim, CREAM if impact else CORAL, fade * (.26 if impact else .065 + .08 * pulse))
	for i in 8:
		var a := i * 12
		_band(c, center, rim, a, 12, 1, 1-width*1.6, INK, fade * .63)
		_band(c, center, rim, a, 12, 1, 1-width, paint, fade * .93)
		if impact:
			# Final radius is lit immediately, never as a delayed second damage wave.
			_band(c, center, rim, a, 12, 1-width, .86 + .04*t, APRICOT, fade*.86)
		else:
			# Wide opposing pressure brackets close towards the marked landing spot.
			var reach := .88 - .15 * pulse
			var j := a + 6
			var l := center.lerp(rim[j-2], .93)
			var h := center.lerp(rim[j+2], .93)
			_floor(c, [l, center.lerp(rim[j], reach), h, center.lerp(rim[j], reach+.05)],
				LIGHT, fade * (.92 if locked else .47))
			_band(c, center, rim, a+2, 8, .92, .905, CREAM, fade * .65)
	if impact:
		_pressure(c, center, rim, t)
	elif fighter != null and fighter.height > 0:
		_shadow(c, fighter)


# Flatten the active frame's alpha into the floor. This works with every
# atlas, pose, facing and sprite scale, including a mirrored flying pose.
static func _shadow(c, fighter) -> void:
	var frame = fighter.frame
	if not fighter.visible or not fighter.visual.visible or frame.atlas == null: return
	var k := smoothstep(0, 130, fighter.height)
	var size: Vector2 = frame.region.size * fighter.visual.scale * Layout.GROUND_PROJECTION
	size *= Vector2(.93 - k*.14, .49 + k*.19)
	var dst := Rect2(fighter.position - size*Vector2(.5,.46), size)
	if FLOOR.encloses(dst):
		if fighter.visual.flip_h: dst.size.x *= -1.0
		c.draw_texture_rect_region(frame.atlas, dst, frame.region, Color(INK, .58 - .17*k))
		return
	var clipped := dst.intersection(FLOOR)
	if not clipped.has_area(): return
	var uv := (clipped.position - dst.position) / size
	var span := clipped.size / size
	if fighter.visual.flip_h:
		uv.x = 1.0 - uv.x - span.x
		clipped.size.x *= -1.0
	var src := Rect2(frame.region.position + frame.region.size * uv, frame.region.size * span)
	c.draw_texture_rect_region(frame.atlas, clipped, src, Color(INK, .58 - .17*k))


# The compression flash is stretched horizontally at the feet, rather than
# cracking the ground. Short white wedges follow the first outward gust.
static func _pressure(c, center: Vector2, rim: PackedVector2Array, t: float) -> void:
	var flash := 1.0 - smoothstep(.02, .25, t)
	var blow := 1.0 - pow(1.0-t, 6)
	var wash := 1.0 - smoothstep(.15, .64, t)
	if wash < .012: return
	var flare := PackedVector2Array()
	for i in range(0, 96, 4):
		flare.append(center + (rim[i] - center)*Vector2(.57 + .36*blow, .15 - .10*blow))
	_floor(c, flare, LIGHT, flash)
	for i in 16:
		var a := i * 6
		var side := absf(cos(TAU * i / 16.0))
		var reach := .37 + blow * (.36 + .18 * side) + .05 * sin(i * 32.7)
		var tail := reach - (1.0 - blow*.82) * .30
		_floor(c, [center.lerp(rim[a], tail), center.lerp(rim[a+1], reach),
			center.lerp(rim[a+2], tail), center.lerp(rim[a+1], tail+.024)],
			LIGHT, wash * (.48+.52*side))
		_band(c, center, rim, a, 5, reach, reach-.06, CREAM, wash * (.48+.32*side))


static func _cel(c, m: Transform2D, xy: Array, color: Color, alpha: float) -> void:
	if alpha < .012: return
	var points := PackedVector2Array()
	for i in range(0, xy.size(), 2):
		points.append(m * Vector2(xy[i], xy[i+1]))
	c.draw_colored_polygon(points, Color(color, alpha))


static func _half_width(fighter) -> float:
	return fighter.frame.region.size.x * fighter.visual.scale.x * .5


static func draw_flight(c, view, fighter, state: Dictionary) -> void:
	var tick := float(state.elapsed)
	if tick < state.takeoff or tick >= state.landing: return
	var k := float(view.screen_scale(fighter.position))
	var feet: Vector2 = view.screen_point(fighter.position, fighter.height)
	var width := _half_width(fighter)
	var falling: bool = tick >= state.apex
	var up: float = (tick - state.takeoff) / (state.apex - state.takeoff)
	var down := maxf(0, (tick - state.apex) / (state.landing - state.apex))
	var strength := smoothstep(0, .16, up) * (1.0 - smoothstep(.48, 1, up)) if not falling else smoothstep(.05, .69, down)
	var axis: Vector2 = view.screen_point(state.center) - view.screen_point(state.origin)
	var drift := clampf(axis.x / maxf(1, axis.length()), -1, 1)
	for side: float in [-1, 1]:
		# Opposing scalloped slipstreams pause at the apex; impact streaks get
		# longer as the real descent speeds up, without drawing an aim line.
		var p := feet + Vector2(side * (width + 2.0), -14 if falling else -47) * k
		var thrust := 1.0 if falling else -1.0
		var edge := Vector2(side * k, 0)
		var wake := Vector2(side * .16 - drift*(.08 if falling else .42), -thrust) * k
		var length := .31 + strength * (.54 + down*.57)
		var m := Transform2D(edge, wake*length, p)
		_cel(c, m, [0,0, 13,9, 21,38, 20,77, 14,44, 9,54, 10,19], CORAL, .84*strength)
		_cel(c, m, [0,0, 9,9, 14,34, 11,85, 8,40, 3,24], LIGHT, strength)
		for j in 3:
			var q := p + edge * (22+11*j) + wake * (8+fposmod(j*17 + side*8 - tick*6, 29))
			var spark := Transform2D(edge, wake * length * (1.0 - .21*j), q)
			_cel(c, spark, [0,0, 6,14, 3,87, 1,41], LIGHT if j != 1 else APRICOT, .88*strength)
		var pause := 1.0 - smoothstep(0, 5, absf(tick-state.apex))
		var gleam := Transform2D(edge, Vector2.DOWN*k, p + edge*6)
		_cel(c, gleam, [-14,0, -3,-3, 0,-19, 3,-3, 15,0, 3,3, 0,18, -3,3], LIGHT, pause)


static func draw_landing(c, view, burst: Dictionary) -> void:
	var t: float = 1.0 - float(burst.left) / burst.max
	if t >= 1: return
	var center: Vector2 = burst.center
	var foot: Vector2 = view.screen_point(center)
	var k := float(view.screen_scale(center))
	var gap := _half_width(burst.source) + 4.0
	var fan := 1.0 - pow(1.0-t, 4)
	var flash := 1.0 - smoothstep(0, .31, t)
	var loft := sin(PI * minf(1.0, 1.22*t))
	for side: float in [-1, 1]:
		# Keep the complete sprite cell clear. Compress only the fan against
		# the arena wall; never move the center to make space for the artwork.
		var room := FLOOR.end.x - center.x if side > 0 else center.x - FLOOR.position.x
		var run := minf(room, burst.radius) - gap
		if run < 22: continue
		var spread := minf(1.0, run / 224.0)
		var dx := Vector2.RIGHT * (side * k * spread)
		var dy := Vector2.DOWN * k
		var base := foot + Vector2.RIGHT * (side * gap * k)
		var wave := Transform2D(dx, dy, base)
		_cel(c, wave, [0,6, 30,-14, 12,-54, 61,-27, 116,-44, 81,-14, 214,-11, 90,0, 105,9],
			CORAL, flash)
		_cel(c, wave, [0,5, 24,-12, 19,-37, 55,-17, 142,-26, 57,-8, 215,-8, 95,2],
			LIGHT, flash)
		# Rolling, offset wavelets split into small high wisps at the trailing edge.
		for i in 4:
			var spin := t*6.9 + i*1.8 + side*.5
			var alpha := 1.0 - smoothstep(.35 + i*.043, .92 + i*.026, t)
			var x := 31 + i*26 + fan*(44+7*i)
			var y := 7 + sin(spin)*6 - loft*(i*4+5)
			var size := (.61 + .32*loft + .15*sin(spin)) * (1.0-.55*t)
			var m := Transform2D(dx*size, dy*size*(.62+loft*.65), base + dx*x + dy*y)
			_puff(c, m, alpha, flash)
		for j in 6:
			var phase := (j * 3 + 1) % 7
			var fade := 1.0 - smoothstep(.44+.03*phase, .96, t)
			var x := 14 + j*9 + fan * (70 + 11*j)
			var y := -3 - loft * (23 + 12*phase)
			var size := (3.5 + (phase % 3)*3.1) * (1.0-.4*t)
			var m := Transform2D(dx * size, dy * size, base + dx*x + dy*y)
			var turn := t * (5.0+j) + phase
			m = m * Transform2D(turn, Vector2.ZERO)
			_cel(c, m, [-1,0, -.6,-1, .4,-.8, 1,-.3, .7,.8, -.5,.6], INK, fade)
			_cel(c, m, [-1,0, -.6,-1, .4,-.8, .66,-.57, -.1,.02], APRICOT, fade)
			_cel(c, m, [-1,0, -.1,.02, .7,.8, -.5,.6], CLAY, fade)


static func _puff(c, m: Transform2D, alpha: float, flash: float) -> void:
	_cel(c, m, [-34,1, -19,-11, -5,-17, 11,-16, 24,-8, 30,-4, 33,4, 24,12,
		-5,10, -13,5], SIENNA, .84 * alpha)
	_cel(c, m, [-35,-6, -18,-11, -9,-26, 6,-30, 15,-24, 18,-15, 28,-14,
		34,-7, 32,2, 21,6, 4,4, -9,1, -12,-3], BISCUIT.lerp(CREAM, flash), alpha)
	_cel(c, m, [-35,-6, -18,-11, -9,-26, 6,-30, 15,-24, 18,-15, 8,-20,
		-1,-18, -9,-8, -16,-7], CREAM.lerp(LIGHT, flash), alpha)
	_cel(c, m, [1,-9, 10,-12, 15,-8, 22,-11, 30,-7, 18,-6, 11,-3], LIGHT, .76*alpha)

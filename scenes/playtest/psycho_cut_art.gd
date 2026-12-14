extends RefCounted
## A single folded crystal crescent. Local +X follows the projected projectile
## heading; the moving cutting edge is at the simulation's contact point.
const Pen = preload("res://scenes/playtest/resonance_volley_art.gd").Pen
const INK := Color("#381356")
const ORCHID := Color("#8838e8")
const ROSE := Color("#ff55bf")
const PINK := Color("#ffbdeb")
const ICE := Color("#99eeff")
const WHITE := Color("#fffaff")
const GOLD := Color("#ffe16b")


static func _glint(c: Pen, at: Vector2, r: float, hue: Color, alpha: float) -> void:
	c.gem(at, r, r * .23, Color(hue, alpha), -.27)
	c.gem(at, r * .17, r * .8, Color(WHITE, alpha), -.27)


# Two halves of one bevel fold together around a third, central facet.
static func _edge(c: Pen, at: Vector2, size: float, gap: float, age: int) -> void:
	for side: float in [-1.0, 1.0]:
		var a := at + Vector2(-gap * .35, gap * side)
		var axis := Vector2.from_angle(side * gap * .036) * size
		var across := axis.orthogonal() * side
		var spire := a - axis * 37.0 + across * 54.0
		var knee := a - axis * 9.0 + across * 26.0
		var base := a - axis * 21.0
		var fold := a - axis * 24.0 + across * 24.0
		var tint := ROSE if side > 0 else ORCHID
		c.poly(PackedVector2Array([a, knee, spire, fold, base]), INK)
		c.poly(PackedVector2Array([a, knee, fold]), tint)
		c.poly(PackedVector2Array([a, fold, base + axis * 3.0]), ORCHID if side > 0 else ROSE)
		c.poly(PackedVector2Array([knee, spire, fold + axis * 3.0]), PINK if side > 0 else ICE)
		c.line(base, fold, 1.6, PINK)
		c.line(a, fold, 1.4, Color(WHITE, .80))
		c.line(a, knee, 8.0 * size, Color(ROSE, .38))
		c.line(knee, spire, 6.0 * size, Color(ROSE, .38))
		c.line(a, knee, 3.2 * size, WHITE)
		c.line(knee, spire, 2.1 * size, WHITE)
		var light := fposmod(age * .077 + side * .25, 1.0)
		var mark := a.lerp(knee, light * 2.0) if light < .5 else knee.lerp(spire, light * 2.0 - 1.0)
		_glint(c, mark, (6.0 + 5.0 * sin(light * PI)) * size, PINK, 1.0)
	var hub := at + Vector2(-10.0 * size + gap * .40, 0)
	c.gem(hub, 11.0 * size, 8.0 * size, PINK)
	c.gem(hub, 9.0 * size, 4.0 * size, WHITE)


static func cast(_key: String, p: Vector2, d: Vector2, k: float, t: float, age: int) -> Array:
	var c := Pen.new(p, d, k)
	var fold := smoothstep(.07, .89, t)
	var at := Vector2(26.0 + fold * 13.0, 0)
	for i in 7:
		var a := i * TAU / 7.0 + t * 1.4
		var u := Vector2.from_angle(a)
		var r := 43.0 - 34.0 * fold
		c.gem(at + u * r, 6.0, 2.2, Color(PINK if i % 2 else ICE, .89 - .60 * fold), a)
	_edge(c, at, .28 + .44 * fold, 23.0 * (1.0 - fold), age)
	_glint(c, at, 6.0 + 19.0 * smoothstep(.70, 1.0, t), ROSE, 1.0)
	return c.ops


static func flight(_key: String, p: Vector2, d: Vector2, k: float, age: int, tail: float) -> Array:
	var c := Pen.new(p, d, k)
	# Only the nearby wake follows the edge. No beam, line to the source, or
	# second blade. A resumed clash starts with the wake clipped to its travel.
	var length := minf(140.0, tail / c.scale)
	var size := .74 + .26 * smoothstep(0.0, 86.0, length)
	if length > 38.0:
		for side: float in [-1.0, 1.0]:
			var hue := ROSE if side > 0 else ORCHID
			var fold := Vector2(-18, 23 * side) * size
			var back := Vector2(-length, 38.0 * side)
			var tip := Vector2(-34, 51 * side) * size
			c.poly(PackedVector2Array([tip, back, fold]), Color(hue, .26))
			c.poly(PackedVector2Array([fold, back * .85, Vector2(-14, 0)]), Color(hue, .20))
			c.line(tip, back, 1.8, Color(PINK, .65))
			for i in 5:
				var f := fposmod(i * .20 + age * .112, 1.0)
				var at := fold.lerp(back, f) + Vector2(0, side * sin(i * 2.17) * 17.0)
				c.gem(at, 12.0 - f * 8.0, 1.8, Color(ICE if i % 2 else PINK, .95 - .79 * f), -.06 * side)
	_edge(c, Vector2.ZERO, size, 0, age)
	return c.ops


static func impact(_key: String, p: Vector2, d: Vector2, k: float, t: float, age: int, critical: bool) -> Array:
	var c := Pen.new(p, d, k)
	var u := Vector2.from_angle(-1.01)
	var split := smoothstep(0, .26, t)
	var a := 1.0 - t
	var span := 53.0 + split * 62.0
	# One diagonal incision opens into two refracted rims, then breaks apart.
	for side: float in [-1.0, 1.0]:
		var offset := u.orthogonal() * side * (1.0 + 16.0 * t)
		var hue := ROSE if side > 0 else ORCHID
		c.gem(offset, span, 12.0 * a + 1.0, Color(hue, .65 * a), u.angle())
		c.gem(offset, span * .94, 3.0 * a + 1.0, Color(ICE if side < 0 else PINK, a), u.angle())
		for i in 6:
			var phase := i * 2.39
			var travel := (24.0 + 15.0 * sin(phase)) * (1.0 - pow(a, 3))
			var shard := u * (i - 2.5) * 28.0 + offset * 1.6 + u.orthogonal() * side * travel
			c.gem(shard, 12.0 * a + 1.0, 3.4 * a + .8, Color(PINK if i % 2 else ICE, a), u.angle() + side * t * 2.3)
	c.gem(Vector2.ZERO, span + 7.0, 5.0 * a + 1.0, Color(WHITE, a), u.angle())
	_glint(c, u * span * (split - .52) * 1.5, 24.0 * a, PINK, a)
	# Only a confirmed battle critical event earns the extra gold glints.
	if critical and age < 8:
		for side: float in [-1.0, 1.0]:
			_glint(c, u * side * span * .77, 29.0 * a, GOLD, a)
	return c.ops


static func fade(_key: String, p: Vector2, d: Vector2, k: float, t: float, _age: int) -> Array:
	var c := Pen.new(p, d, k)
	for i in 9:
		var v := (i - 4) * .25
		var shard := Vector2(-29.0 * v * v - 22.0 * t, v * (39.0 + 16.0 * t))
		c.gem(shard, 9.0 - 7.0 * t, 2.7 - t, Color(PINK if i % 2 else ORCHID, .85 * (1.0 - t)), 1.57 + v + t)
	return c.ops

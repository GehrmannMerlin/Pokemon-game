extends RefCounted

const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const COURT = preload("res://scenes/playtest/arena_art.gd")
const LIFT := 42.0
const IMPACT_FRAMES := 15
const PINK := Color("#ffb9e5")
const LILAC := Color("#c2a3ff")
const BLUE := Color("#96e7ff")
const WHITE := Color("#fffdf9")


static func draw_charge(canvas: CanvasItem, view: Arena, point: Vector2, height: float, progress: float) -> void:
	var center := view.screen_point(point, height + LIFT)
	var scale := view.screen_scale(point)
	var gather := smoothstep(0.0, 1.0, progress)
	for index in range(4):
		var angle := float(index) * TAU / 4.0 + progress * 2.0
		var ray := Vector2.from_angle(angle)
		var offset := ray * lerpf(72.0, 9.0, gather) * scale
		_facet(canvas, center + offset, ray, 16.0 * scale, 6.0 * scale, Color(PINK.lerp(LILAC, index / 3.0), gather))
	var flash := smoothstep(0.75, 1.0, progress)
	canvas.draw_circle(center, (4.0 + 9.0 * gather) * scale, Color(WHITE, gather), true, -1.0, true)
	_star(canvas, center, 35.0 * scale, 0.0, flash)


static func draw_impact(canvas: CanvasItem, view: Arena, burst: Dictionary) -> void:
	var point: Vector2 = burst.position
	var center := view.screen_point(point, float(burst.height) + LIFT)
	var scale := view.screen_scale(point) * float(burst.span)
	var age := float(burst.max - burst.left)
	var spread := 1.0 - pow(1.0 - clampf(age / 11.0, 0.0, 1.0), 2.0)
	var fade := 1.0 - smoothstep(4.0, 15.0, age)
	for index in range(6):
		var angle := float(index) * TAU / 6.0 - PI * 0.5
		var ray := Vector2.from_angle(angle)
		var tint: Color = [PINK, LILAC, BLUE][index % 3]
		var spot := center + ray * lerpf(21.0, 89.0, spread) * scale
		_facet(canvas, spot, ray.rotated(spread * 0.33), lerpf(43.0, 13.0, spread) * scale,
			lerpf(12.0, 4.0, spread) * scale, Color(tint, fade * 0.92))
	if age < 5.0:
		var flash := 1.0 - smoothstep(1.0, 5.0, age)
		canvas.draw_circle(center, (53.0 + age * 6.0) * scale, Color(PINK, flash * 0.36), true, -1.0, true)
		_star(canvas, center, (87.0 + age * 7.0) * scale, -PI * 0.5, flash)


static func _star(canvas: CanvasItem, center: Vector2, radius: float, start: float, alpha: float) -> void:
	var shape := PackedVector2Array()
	for index in range(12):
		var length := radius if index % 2 == 0 else radius * 0.25
		shape.append(center + Vector2.from_angle(start + float(index) * TAU / 12.0) * length)
	canvas.draw_colored_polygon(shape, Color(WHITE, alpha))


static func _facet(canvas: CanvasItem, center: Vector2, axis: Vector2, length: float, width: float, tint: Color) -> void:
	var side := axis.orthogonal() * width
	var tip := axis * length
	canvas.draw_colored_polygon(PackedVector2Array([center + tip, center + side, center - tip * 0.72, center - side]), tint)
static func crossing(start: Vector2, end: Vector2, radius: float, growth: float) -> float:
	var delta := end - start
	var c := start.length_squared() - radius * radius
	if c <= 0.0:
		return 0.0
	var a := delta.length_squared() - growth * growth
	var b := 2.0 * (start.dot(delta) - radius * growth)
	var peak := clampf(-b / (2.0 * a), 0.0, 1.0) if a > 0.0 else 1.0
	if (a * peak + b) * peak + c > 0.0:
		return -1.0
	var low := 0.0
	for iteration in range(16):
		var t := (low + peak) * 0.5
		if (a * t + b) * t + c > 0.0:
			low = t
		else:
			peak = t
	return peak


static func draw_ring(canvas: CanvasItem, view: Arena, origin: Vector2, radius: float, height: float, age: float) -> void:
	if radius < 1.0:
		return
	var colors: Array[Color] = [Color("#ff526a"), Color("#ff981f"), Color("#fff377"), Color("#70ff9e"),
		Color("#55e6ff"), Color("#7189ff"), Color("#e691ff")]
	var scale := view.screen_scale(origin)
	for band in range(7):
		var line := PackedVector2Array()
		for index in range(97):
			var angle := float(index) * TAU / 96.0
			var point := origin + Vector2.from_angle(angle) * maxf(1.0, radius - band * 6.0)
			if not COURT.FLOOR.grow(1.0).has_point(point):
				_ring_line(canvas, line, colors[band], scale, band == 0)
				line.clear()
				continue
			line.append(view.screen_point(point, height + LIFT + sin(angle * 5.0 - age * 0.24) * 5.0))
		_ring_line(canvas, line, colors[band], scale, band == 0)
	for index in range(32):
		var angle := float(index) * TAU / 32.0
		var phase := fposmod(age * 0.12 + index * 0.618, 1.0)
		var ray := Vector2.from_angle(angle)
		var point := origin + ray * maxf(0.0, radius - phase * 65.0)
		if not COURT.FLOOR.has_point(point):
			continue
		var tip := view.screen_point(point, height + LIFT + 32.0 * phase)
		_facet(canvas, tip, Vector2.UP, (10.0 + 13.0 * phase) * scale, 3.0 * scale,
			Color(colors[index % 7].lerp(WHITE, 0.53), 1.0 - phase))


static func _ring_line(canvas: CanvasItem, points: PackedVector2Array, tint: Color, scale: float, rim: bool) -> void:
	if points.size() < 2:
		return
	canvas.draw_polyline(points, Color(tint, 0.86), maxf(1.2, 8.0 * scale), true)
	if rim:
		canvas.draw_polyline(points, Color(WHITE, 0.92), maxf(1.0, 2.5 * scale), true)

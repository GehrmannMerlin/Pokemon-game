extends RefCounted

const Blizzard = preload("res://scenes/playtest/blizzard_effect.gd")
const DUST_ATLAS = preload("res://assets/pokemon/vfx/earthquake-dust.png")
const DUST_CELL := Vector2(128.0, 128.0)
const SUNLIGHT := Color("#ffe2a0")
const RAINLIGHT := Color("#a0d4ea")
const SANDLIGHT := Color("#e1b77e")
const SNOWLIGHT := Color("#e3f9ff")


static func draw(canvas: CanvasItem, size: Vector2, kind: String, frame: int, density := 1.0) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var unit := size.y / 640.0
	var time := float(frame)
	match kind:
		"sun": _sun(canvas, size, unit, time, density)
		"rain": _rain(canvas, size, unit, time, density)
		"sand": _sand(canvas, size, unit, time, density)
		"snow": _snow(canvas, size, unit, time, frame, density)


static func _sun(canvas: CanvasItem, size: Vector2, unit: float, time: float, density: float) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, size), Color("#ffd88a", 0.16))
	var point := Vector2(size.x * 0.82, -size.y * 0.15)
	var pulse := sin(time * 0.028) * 0.12
	for i in range(7):
		var direction := Vector2.from_angle(PI * (0.40 + 0.083 * float(i)) + sin(time * 0.02) * 0.035)
		var spread := lerpf(0.075, 0.128, _sample(i + 97)) * lerpf(0.2,1.0,density)
		var reach := size.length() * lerpf(0.54, 0.88, _sample(i + 8))
		var left := direction.rotated(-spread)
		var right := direction.rotated(spread)
		var light := 0.24 + 0.085 * sin(time * 0.035 + float(i) * 1.83)
		canvas.draw_polygon(PackedVector2Array([
			point + left * size.y * 0.06, point + right * size.y * 0.06,
			point + right * reach, point + left * reach,
		]), PackedColorArray([Color(SUNLIGHT, light), Color(SUNLIGHT, light),
			Color(SUNLIGHT, 0.0), Color(SUNLIGHT, 0.0)]))
	for i in range(4):
		var radius := (210.0 - float(i) * 46.0 + pulse * 12.0) * unit
		canvas.draw_circle(point, radius, Color(SUNLIGHT, 0.038 + float(i) * 0.020), true, -1.0, true)
	for i in range(ceili(34 * density)):
		var seed := _sample(i + 223)
		var motion := Vector2(sin(time * 0.026 + float(i)) * 14.0, -time * lerpf(0.16, 0.56, seed)) * unit
		var mote := _wrap(size, unit, _anchor(i + 309) * size + motion)
		var light := (0.07 + 0.35 * (0.5 + 0.5 * sin(time * 0.051 + float(i)))) * seed
		canvas.draw_circle(mote, lerpf(1.0, 3.2, seed) * unit, Color(SUNLIGHT, light), true, -1.0, true)


static func _rain(canvas: CanvasItem, size: Vector2, unit: float, time: float, density: float) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, size), Color("#375e83", 0.24))
	canvas.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0.0),
		Vector2(size.x, size.y * 0.55), Vector2(0.0, size.y * 0.55)]),
		PackedColorArray([Color("#365b86", 0.40), Color("#365b86", 0.40),
			Color("#365b86", 0.0), Color("#365b86", 0.0)]))
	for i in range(ceili(94 * density)):
		var depth := _sample(i + 401)
		var fall := Vector2(-2.1, 9.1 + depth * 13.0) * unit
		var point := _wrap(size, unit, _anchor(i + 508) * size + fall * time)
		var tail := fall.normalized() * lerpf(13.0, 39.0, depth) * unit * lerpf(0.45,1.0,density)
		canvas.draw_line(point - tail, point, Color(RAINLIGHT, lerpf(0.16, 0.50, depth)),
			maxf(1.0, unit * lerpf(0.6, 1.8, depth)), true)
		if depth > 0.73:
			canvas.draw_line(point - tail * 0.25, point, Color("#effbff", depth * 0.46), maxf(1.0, unit), true)
	for i in range(ceili(26 * density)):
		var anchor := _anchor(i + 707)
		var progress := fposmod(time / lerpf(16.0, 32.0, anchor.x) + anchor.y * 7.0, 1.0)
		var point := size * Vector2(lerpf(0.13, 0.87, anchor.x), lerpf(0.39, 0.88, anchor.y))
		var radius := lerpf(2.0, 14.0, progress) * unit
		var ring := PackedVector2Array()
		for segment in range(13):
			var turn := float(segment) * TAU / 12.0
			ring.append(point + Vector2(cos(turn), 0.27 * sin(turn)) * radius)
		canvas.draw_polyline(ring, Color(RAINLIGHT, (1.0 - progress) * 0.40), maxf(1.0, unit), true)


static func _sand(canvas: CanvasItem, size: Vector2, unit: float, time: float, density: float) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, size), Color("#9e6439", 0.20))
	for i in range(ceili(9 * density)):
		var seed := _sample(i + 817)
		var drift := Vector2(3.2 + 2.8 * seed, -0.4 - seed * 0.4) * unit
		var origin := size * _anchor(i + 919) + drift * time
		var point := Vector2(fposmod(origin.x + 200.0 * unit, size.x + 400.0 * unit) - 200.0 * unit,
			fposmod(origin.y + 65.0 * unit, size.y + 130.0 * unit) - 65.0 * unit)
		var patch := Vector2(lerpf(215.0, 360.0, seed), lerpf(47.0, 114.0, seed)) * unit
		var region := Rect2(Vector2(float(i % 4) * DUST_CELL.x, 0.0), DUST_CELL)
		var light := lerpf(0.17, 0.31, 0.5 + 0.5 * sin(time * 0.025 + float(i)))
		canvas.draw_texture_rect_region(DUST_ATLAS, Rect2(point - patch * 0.5, patch), region,
			Color(SANDLIGHT, light))
	for i in range(ceili(93 * density)):
		var seed := _sample(i + 1028)
		var drift := Vector2(5.0 + 12.0 * seed, -1.3 - 2.5 * seed) * unit
		var point := _wrap(size, unit, _anchor(i + 1214) * size + drift * time
			+ Vector2(0.0, sin(time * 0.10 + float(i)) * 12.0 * unit))
		canvas.draw_line(point - drift * lerpf(0.21, 0.75, seed), point,
			Color(SANDLIGHT, lerpf(0.19, 0.54, seed)), maxf(1.0, unit * lerpf(0.5, 2.0, seed)), true)


static func _snow(canvas: CanvasItem, size: Vector2, unit: float, time: float, frame: int, density: float) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, size), Color("#b2ddf8", 0.097))
	# A trace of the existing mist links the art styles. The main snow remains slow and sparse.
	Blizzard.draw_weather(canvas, size, floori(float(frame) * 0.45), 0.125)
	for i in range(ceili(82 * density)):
		var depth := _sample(i + 1361)
		var fall := Vector2(0.18 + depth * 0.80, 0.32 + depth * 1.98) * unit
		var swaying := Vector2(sin(time * (0.018 + depth * 0.016) + float(i)) * 10.0, 0.0) * unit
		var point := _wrap(size, unit, _anchor(i + 1472) * size + fall * time + swaying)
		var radius := lerpf(0.8, 3.5, depth * depth) * unit
		var light := lerpf(0.34, 0.87, depth)
		if depth > 0.86:
			var rotation := time * 0.018 + _sample(i + 1539) * TAU
			for arm in range(3):
				var segment := Vector2.from_angle(rotation + float(arm) * PI / 3.0) * radius * 1.33
				canvas.draw_line(point - segment, point + segment, Color(SNOWLIGHT, light), maxf(1.0, unit), true)
		else:
			canvas.draw_circle(point, radius, Color(SNOWLIGHT, light), true, -1.0, true)


static func _wrap(size: Vector2, unit: float, point: Vector2) -> Vector2:
	var margin := 40.0 * unit
	return Vector2(fposmod(point.x + margin, size.x + margin * 2.0) - margin,
		fposmod(point.y + margin, size.y + margin * 2.0) - margin)


static func _anchor(index: int) -> Vector2:
	return Vector2(_sample(index * 2), _sample(index * 2 + 1))


static func _sample(index: int) -> float:
	return fposmod(sin(float(index) * 13.173 + 27.917) * 43758.5453, 1.0)

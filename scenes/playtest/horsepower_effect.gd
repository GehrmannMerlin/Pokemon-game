extends RefCounted

const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const Layout = preload("res://scenes/playtest/arena_art.gd")
const DEBRIS = preload("res://assets/pokemon/vfx/horsepower-debris.png")
const CELL := Vector2(96, 96)
const IMPACT_FRAMES := 34
const SHAKE_FRAMES := 11.0
const CHALK := Color("#ffe4ac")
const EARTH := Color("#66584c")
const SHADE := Color("#2a282a")


static func draw_floor(canvas: CanvasItem, burst: Dictionary) -> void:
	var origin: Vector2 = burst.position
	var axis: Vector2 = burst.direction
	var age := float(burst.max) - float(burst.left)
	var fade := 1.0 - smoothstep(7.0, float(burst.max), age)
	match burst.kind:
		"horsepower_launch":
			_draw_gouge(canvas, origin + axis * 21.0, -axis, 113.0, 15.0, fade)
		"horsepower_skid":
			for sign: float in [-1.0, 1.0]:
				var point := origin + axis.orthogonal() * sign * 15.0
				_draw_gouge(canvas, point, axis, 103.0 - sign * 18.0, 8.0, fade * 0.86)
		"horsepower_impact":
			_draw_gouge(canvas, origin - axis * 20.0, axis, 156.0, 25.0, fade)


static func draw_air(canvas: CanvasItem, view: Arena, burst: Dictionary) -> void:
	var origin: Vector2 = burst.position
	var direction: Vector2 = burst.direction
	var age := float(burst.max) - float(burst.left)
	var seed := float(burst.max) * 3.1 + origin.x * 0.037 + origin.y * 0.025
	match burst.kind:
		"horsepower_launch":
			_draw_cone(canvas, view, origin, -direction, age, seed, 8, 99.0, 34.0)
		"horsepower_wake":
			var span: float = burst.span
			_draw_wake(canvas, view, origin + direction * span * 0.38, direction, age, seed)
		"horsepower_skid":
			_draw_cone(canvas, view, origin, direction, age, seed, 7, 91.0, 23.0)
		"horsepower_impact":
			_draw_cone(canvas, view, origin, direction, age, seed, 25, 222.0, 108.0)
			_draw_shock(canvas, view, origin, direction, float(burst.height), age)


static func camera_offset(burst: Dictionary) -> Vector2:
	var age := float(burst.max) - float(burst.left)
	var power := 1.0 - smoothstep(0.0, SHAKE_FRAMES, age)
	var direction: Vector2 = burst.direction
	var kick := Vector2(direction.x, -direction.y) * (18.0 * cos(age * 1.18))
	kick.y += 10.0 * cos(age * 1.53 + 0.34)
	return kick * power


static func _draw_gouge(canvas: CanvasItem, point: Vector2, direction: Vector2, length: float,
		width: float, fade: float) -> void:
	var across := direction.orthogonal()
	var start := point.clamp(Layout.FLOOR.position, Layout.FLOOR.end)
	for branch: float in [-1.0, 0.0, 1.0]:
		var last := start
		for index in range(1, 7):
			var t := float(index) / 6.0
			var end := point + direction * length * lerpf(0.67, 1.0, 1.0 - absf(branch)) * t
			end += across * (branch * 60.0 * t + sin(t * 19.0 + branch * 2.0) * (10.0 + t * 6.0))
			end = end.clamp(Layout.FLOOR.position, Layout.FLOOR.end)
			if end.distance_squared_to(last) > 0.1:
				var weight := width * (1.0 - t * 0.82) * lerpf(0.52, 1.0, 1.0 - absf(branch))
				canvas.draw_line(last + across * 2.5, end + across * 2.5, Color(EARTH, fade * 0.62), weight + 5.0, true)
				canvas.draw_line(last, end, Color(SHADE, fade * 0.82), weight, true)
			last = end


static func _draw_wake(canvas: CanvasItem, view: Arena, origin: Vector2, direction: Vector2,
		age: float, seed: float) -> void:
	var fade := 1.0 - smoothstep(3.0, 19.0, age)
	if fade <= 0.0:
		return
	var across := direction.orthogonal()
	var scale := view.screen_scale(origin)
	var screen := view.screen_point(origin, 6.0)
	var axis := screen.direction_to(view.screen_point(origin + direction * 77.0, 6.0))
	for side: float in [-1.0, 1.0]:
		var point := origin - direction * age * 1.5 + across * (15.0 + age * 2.5) * side
		var drift := view.screen_point(point, 7.0 + age * 0.57)
		var size := Vector2(91.0 + age * 2.3, 58.0 + age * 1.75) * scale
		_stamp(canvas, drift, size, axis.angle() + side * 0.13, int(seed + side + 8.0), 0, fade * 0.56)
		if _seed(seed + side) > 0.24:
			var height := sin(clampf(age / 18.0, 0.0, 1.0) * PI) * 23.0
			var stone := view.screen_point(point - direction * 19.0, height + 3.0)
			_stamp(canvas, stone, Vector2.ONE * (15.0 + _seed(seed + side * 5.0) * 13.0) * scale,
				age * side * 0.28, int(seed), 1, fade * 0.95)


static func _draw_cone(canvas: CanvasItem, view: Arena, origin: Vector2, direction: Vector2,
		age: float, seed: float, pieces: int, length: float, launch_height: float) -> void:
	var scale := view.screen_scale(origin)
	var foot := view.screen_point(origin)
	var screen_heading := foot.direction_to(view.screen_point(origin + direction * 80.0))
	var cloud := smoothstep(0.0, 4.0, age) * (1.0 - smoothstep(14.0, 31.0, age))
	if cloud > 0.0:
		var curl := 1.0 - exp(-age * 0.15)
		var mass := lerpf(0.60, 1.15, clampf((length - 90.0) / 132.0, 0.0, 1.0))
		for index in range(6):
			var sample := seed + float(index) * 23.0
			var axis := direction.rotated(lerpf(-0.56, 0.56, _seed(sample)))
			var distance := length * lerpf(0.22, 0.85, _seed(sample + 6.0)) * curl
			var floor := (origin + axis * distance).clamp(Layout.FLOOR.position, Layout.FLOOR.end)
			var point := view.screen_point(floor, 6.0 + curl * lerpf(12.0, 43.0, _seed(sample * 1.8)))
			var size := lerpf(67.0, 126.0, _seed(sample + 31.0)) * scale * lerpf(0.63, 1.12, curl) * mass
			_stamp(canvas, point, Vector2(size * 1.17, size * 0.75), screen_heading.angle() * 0.30,
				int(sample), 0, cloud * 0.79)
	for index in range(pieces):
		var sample := seed + float(index) * 29.0
		var life := lerpf(15.0, 26.0, _seed(sample + 4.0))
		var elapsed := age - _seed(sample) * 4.0
		if elapsed < 0.0 or elapsed > life + 6.0:
			continue
		var t := clampf(elapsed / life, 0.0, 1.0)
		var axis := direction.rotated(lerpf(-0.72, 0.72, _seed(sample + 2.0)))
		var distance := length * lerpf(0.23, 1.19, _seed(sample + 7.0)) * (1.0 - (1.0 - t) ** 1.62)
		var floor := (origin + axis * distance).clamp(Layout.FLOOR.position, Layout.FLOOR.end)
		var height := 4.0 * t * (1.0 - t) * launch_height * lerpf(0.38, 1.12, _seed(sample + 87.0))
		var point := view.screen_point(floor, height + 3.0)
		var opacity := 1.0 - smoothstep(life * 0.72, life + 6.0, elapsed)
		var size := lerpf(10.0, 34.0, _seed(sample * 2.3)) * scale * lerpf(0.65, 1.0, launch_height / 108.0)
		_stamp(canvas, point, Vector2.ONE * size, elapsed * lerpf(-0.25, 0.27, _seed(sample + 3.0)),
			int(sample), 1, opacity)


static func _draw_shock(canvas: CanvasItem, view: Arena, position: Vector2, direction: Vector2,
		height: float, age: float) -> void:
	var flash := 1.0 - smoothstep(0.0, 7.0, age)
	if flash <= 0.0:
		return
	var scale := view.screen_scale(position)
	var center := view.screen_point(position, 22.0 + height)
	var axis := center.direction_to(view.screen_point(position + direction * 45.0, 22.0 + height))
	var side := axis.orthogonal()
	var spread := (15.0 + age * 8.0) * scale
	var width := (16.0 + age * 3.0) * scale
	var rise := Vector2.UP * 5.0 * scale
	canvas.draw_colored_polygon(PackedVector2Array([
		center - axis * width * 0.47, center + side * width + rise,
		center + axis * spread, center - side * width + rise,
	]), Color(CHALK, flash * 0.84))
	for index in range(6):
		var ray := axis.rotated(lerpf(-0.89, 0.89, float(index) / 5.0))
		var point := center + ray * (9.0 + age * 13.0) * scale
		canvas.draw_line(point, point + ray * (7.0 + 15.0 * flash) * scale, Color(CHALK, flash * 0.87),
			4.0 * scale * flash, true)


static func _stamp(canvas: CanvasItem, center: Vector2, size: Vector2, angle: float,
		frame: int, row: int, opacity: float) -> void:
	canvas.draw_set_transform(center, angle)
	canvas.draw_texture_rect_region(DEBRIS, Rect2(-size * 0.5, size),
		Rect2(Vector2(float(posmod(frame, 4)), float(row)) * CELL, CELL), Color(1.0, 1.0, 1.0, opacity))
	canvas.draw_set_transform(Vector2.ZERO)


static func _seed(value: float) -> float:
	return fposmod(sin(value * 12.9898 + 13.7) * 43758.5453, 1.0)

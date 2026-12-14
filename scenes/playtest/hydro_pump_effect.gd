extends RefCounted

const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const Path = preload("res://scenes/playtest/projectile_path.gd")
const Layout = preload("res://scenes/playtest/arena_art.gd")
const FOAM_ATLAS = preload("res://assets/pokemon/vfx/hydro-pump-foam.png")
const CELL := Vector2(104, 104)
const FADE_FRAMES := 11
const IMPACT_FRAMES := 37
const DEEP := Color("#1250a0")
const BLUE := Color("#0c97df")
const CYAN := Color("#6be2ff")
const WHITE := Color("#edfeff")


static func muzzle(fighter: Fighter, direction: Vector2) -> Vector3:
	var socket: Vector2 = fighter.species.get("hydro_muzzle", Vector2(21.0, -49.0))
	var position := fighter.position + direction * socket.x * fighter.sprite_scale
	return Vector3(position.x, position.y, fighter.height - socket.y * fighter.sprite_scale)


static func draw_charge(canvas: CanvasItem, view: Arena, fighter: Fighter, frame: int) -> void:
	var mouth := muzzle(fighter, fighter.facing)
	var center := view.screen_point(Vector2(mouth.x, mouth.y), mouth.z)
	var scale := view.screen_scale(fighter.position)
	var age := float(frame - fighter.action_started)
	var pressure := age / maxf(1.0, age + fighter.windup_left)
	var squeeze := smoothstep(0.72, 1.0, pressure)
	for index in range(13):
		var t := fposmod(age * 0.055 + _seed(index * 11), 1.0)
		var angle := float(index) * 2.399 + age * 0.088
		var orbit := Vector2.from_angle(angle) * Vector2(1.0, 0.73)
		var radius := lerpf(88.0, 9.0, t) * scale * (1.0 - squeeze * 0.83)
		var tip := center + orbit * radius
		var length := (16.0 + t * 11.0) * scale
		var alpha := sin(t * PI) * (1.0 - squeeze) * smoothstep(0.0, 0.18, pressure)
		canvas.draw_line(tip + orbit * length, tip, Color(CYAN, alpha * 0.68), 5.5 * scale, true)
		canvas.draw_circle(tip, (2.8 + t * 3.7) * scale, Color(WHITE, alpha * 0.94), true, -1.0, true)
	var core := scale * lerpf(8.0, 28.0, smoothstep(0.0, 0.76, pressure)) * (1.0 - squeeze * 0.48)
	canvas.draw_circle(center, core, Color(BLUE, pressure * 0.62), true, -1.0, true)
	canvas.draw_circle(center, core * 0.61, Color(CYAN, pressure * 0.95), true, -1.0, true)
	canvas.draw_circle(center, core * 0.34, Color(WHITE, pressure * 0.98), true, -1.0, true)


static func draw_projectile(canvas: CanvasItem, view: Arena, effect: Dictionary, frame: int) -> void:
	var path: Path = effect.path
	var socket: Vector3 = effect.hydro_origin
	var current: Vector2 = effect.position
	var age := float(frame - int(effect.frame))
	var alpha := 1.0 if effect.hydro_until < 0 else clampf(float(effect.hydro_until - frame) / FADE_FRAMES, 0.0, 1.0)
	if alpha <= 0.0:
		return
	var origin := view.screen_point(Vector2(socket.x, socket.y), socket.z)
	var points := PackedVector2Array([origin])
	var count := maxi(1, ceili(path.length / 58.0))
	for index in range(1, count + 1):
		var distance := path.length * float(index) / float(count)
		var sample := path.sample(distance)
		var head := view.screen_point(sample.point, float(sample.height) + float(effect.hydro_lift))
		if points[-1].distance_squared_to(head) > 1.0:
			points.append(head)
	if points.size() >= 2:
		_draw_water(canvas, points, view.screen_scale(current), age, alpha)


static func draw_clash_stream(canvas: CanvasItem, start: Vector2, finish: Vector2, scale: float, age: int) -> void:
	var axis := start.direction_to(finish)
	if axis.is_zero_approx():
		return
	var points := PackedVector2Array()
	for index in range(17):
		var t := float(index) / 16.0
		var shake := sin(float(age) * 0.37 - t * 21.0) * sin(t * PI) * 5.0 * scale
		points.append(start.lerp(finish, t) + axis.orthogonal() * shake)
	_draw_water(canvas, points, scale, float(age), 1.0)


static func draw_steam(canvas: CanvasItem, center: Vector2, toward_fire: Vector2, scale: float, age: int) -> void:
	for index in range(10):
		var phase := fposmod(float(age) * 0.039 + _seed(index * 3), 1.0)
		var lift := (28.0 + phase * 165.0) * scale
		var push := toward_fire * (13.0 + (37.0 + _seed(index * 7) * 57.0) * phase) * scale
		var point := center + push + Vector2.UP * lift + toward_fire.orthogonal() * sin(phase * 3.9 + index) * 10.0 * scale
		var size := lerpf(46.0, 123.0, phase) * scale
		var alpha := sin(phase * PI) * 0.49
		_stamp(canvas, point, Vector2(size, size * 0.79), 0.0, index, 1, Color("#e7f9fc", alpha))


static func draw_launch(canvas: CanvasItem, view: Arena, burst: Dictionary) -> void:
	var ground: Vector2 = burst.position
	var direction: Vector2 = burst.direction
	var age := float(burst.max) - float(burst.left)
	var fade := 1.0 - smoothstep(3.0, float(burst.max), age)
	var scale := view.screen_scale(ground)
	for side: float in [-1.0, 1.0]:
		var point := ground - direction * (18.0 + age * 5.0) + direction.orthogonal() * side * (22.0 + age * 3.0)
		var center := view.screen_point(point, float(burst.height) + 9.0 + age * 1.3)
		var size := Vector2(87.0 + age * 2.2, 46.0 + age * 2.4) * scale
		_stamp(canvas, center, size, direction.angle() + side * 0.16, int(side + 2.0), 0, Color(CYAN, fade * 0.87))


static func draw_impact(canvas: CanvasItem, view: Arena, burst: Dictionary) -> void:
	var ground: Vector2 = burst.position
	var direction: Vector2 = burst.direction
	var side := direction.orthogonal()
	var age := float(burst.max) - float(burst.left)
	var height: float = burst.height
	var scale := view.screen_scale(ground)
	var flash := 1.0 - smoothstep(0.0, 6.0, age)
	var opening := smoothstep(0.0, 13.0, age)
	var fade := smoothstep(0.0, 4.0, age) * (1.0 - smoothstep(15.0, 34.0, age))
	if flash > 0.0:
		var center := view.screen_point(ground, height + 39.0)
		var tilt := center.direction_to(view.screen_point(ground + side * 60.0, height + 39.0))
		var size := Vector2(135.0 + age * 6.0, 76.0 + age * 2.0) * scale
		_stamp(canvas, center, size, tilt.angle(), 3, 0, Color(WHITE, flash * 0.97))
		canvas.draw_circle(center, 17.0 * scale * flash, Color(WHITE, flash * 0.82), true, -1.0, true)
	if fade > 0.02:
		for layer in range(2, -1, -1):
			_water_wall(canvas, view, ground, direction, side, height, age, opening, fade, layer)
	_scatter(canvas, view, ground, direction, side, height, age, scale)


static func camera_offset(burst: Dictionary) -> Vector2:
	var age := float(burst.max) - float(burst.left)
	var shake := 1.0 - smoothstep(0.0, 9.0, age)
	var direction: Vector2 = burst.direction
	return (Vector2(direction.x, -direction.y) * cos(age * 1.38) * 14.0 + Vector2(0, sin(age * 1.59 + 0.5) * 7.0)) * shake


static func _draw_water(canvas: CanvasItem, points: PackedVector2Array, scale: float, age: float, alpha: float) -> void:
	var steps := points.size() - 1
	var banks := PackedVector2Array()
	for index in range(points.size()):
		var from := points[maxi(0, index - 1)]
		var to := points[mini(steps, index + 1)]
		var t := float(index) / float(steps)
		var radius := lerpf(23.0, 57.0, smoothstep(0.0, 0.24, t))
		radius += sin(age * 0.57 - t * 29.0) * 6.0 + sin(t * 18.0) * 4.0
		banks.append(from.direction_to(to).orthogonal() * radius * scale)
	_draw_stream_layer(canvas, points, banks, 1.0, 0.04, Color(DEEP, alpha * 0.86))
	_draw_stream_layer(canvas, points, banks, 0.83, -0.07, Color(BLUE, alpha * 0.94))
	_draw_stream_layer(canvas, points, banks, 0.51, 0.10, Color(CYAN, alpha * 0.85))
	_draw_stream_layer(canvas, points, banks, 0.27, -0.08, Color(WHITE, alpha * 0.87))
	for index in range(1, points.size()):
		var from := points[index - 1]
		var to := points[index]
		var axis := from.direction_to(to)
		var wave_phase := fposmod(age * 0.098 + _seed(index * 2), 1.0)
		var travel := from.lerp(to, wave_phase)
		var rail := banks[index - 1].lerp(banks[index], wave_phase)
		var radius := rail.length()
		for bank: float in [-1.0, 1.0]:
			var curl := sin(age * 0.66 + float(index) / steps * 46.0 + bank) * 0.20
			var spray := travel + rail * bank * (0.66 + curl)
			var foam_size := Vector2(radius * 1.74, radius * 0.83)
			_stamp(canvas, spray, foam_size, axis.angle(), index + int(age / 2.0), 0,
				Color(WHITE, alpha * (0.35 + 0.48 * wave_phase)))
			var droplet := spray + rail * bank * (0.43 + wave_phase * 0.37)
			canvas.draw_circle(droplet, scale * lerpf(2.8, 5.6, _seed(index * 7 + int(bank))),
				Color(CYAN, alpha * sin(wave_phase * PI) * 0.84), true, -1.0, true)
	var head := points[-1]
	var head_axis := points[-2].direction_to(head)
	_stamp(canvas, head - head_axis * 11.0 * scale, Vector2(123.0, 126.0) * scale, head_axis.angle(),
		int(age / 2.0), 0, Color(WHITE, alpha * 0.98))


static func _draw_stream_layer(canvas: CanvasItem, points: PackedVector2Array, banks: PackedVector2Array,
		width: float, offset: float, tint: Color) -> void:
	var end := points.size() - 1
	var outline := PackedVector2Array()
	for index in range(end):
		outline.append(points[index] + banks[index] * (width + offset))
	var tangent := points[end - 1].direction_to(points[end]) * banks[end].length()
	for index in range(7):
		var angle := float(index) * PI / 6.0
		outline.append(points[end] + banks[end] * (cos(angle) * width + offset)
			+ tangent * sin(angle) * width * 0.68)
	for index in range(end - 1, -1, -1):
		outline.append(points[index] + banks[index] * (-width + offset))
	var triangles := Geometry2D.triangulate_polygon(outline)
	if not triangles.is_empty():
		canvas.draw_colored_polygon(outline, tint)


static func _water_wall(canvas: CanvasItem, view: Arena, ground: Vector2, direction: Vector2, side: Vector2,
		height: float, age: float, opening: float, fade: float, layer: int) -> void:
	var low := PackedVector2Array()
	var high := PackedVector2Array()
	var scale := view.screen_scale(ground)
	var span := lerpf(103.0, 402.0, opening) * (1.0 - 0.15 * layer)
	var rise := lerpf(75.0, 236.0, opening) * (1.0 - 0.16 * layer)
	for index in range(19):
		var t := float(index) / 18.0
		var swell := pow(maxf(0.0, sin(t * PI)), 0.68)
		var jag := (sin(t * 23.0 - age * 0.38 + layer) * 11.0 + sin(t * 46.0 + layer) * 5.0) * swell
		var from := ground + direction * (27.0 + layer * 20.0 + swell * 33.0)
		from += side * (t - 0.50) * span
		var lip := from + direction * swell * lerpf(14.0, 69.0, opening)
		lip += side * (t - 0.50) * 32.0 * opening
		low.append(view.screen_point(from, height * (1.0 - opening) + 12.0))
		high.append(view.screen_point(lip, height + (rise + jag) * swell))
	for index in range(18):
		var bottom := Color(DEEP.lerp(BLUE, layer * 0.17), fade * (0.66 - layer * 0.10))
		var top := Color(CYAN.lerp(WHITE, _seed(index * 21 + layer) * 0.34), fade * (0.92 - layer * 0.11))
		_triangle(canvas, low[index], low[index + 1], high[index + 1], bottom, bottom, top)
		_triangle(canvas, low[index], high[index + 1], high[index], bottom, top, top)
		if (index + layer) % 2 == 0:
			var width := (35.0 + _seed(index * 8 + layer) * 40.0) * scale
			_stamp(canvas, high[index], Vector2(width, width * 0.62), 0.0,
				index + layer + int(age / 3.0), 0, Color(WHITE, fade * (0.96 - layer * 0.16)))


static func _scatter(canvas: CanvasItem, view: Arena, ground: Vector2, direction: Vector2, side: Vector2,
		height: float, age: float, scale: float) -> void:
	for index in range(34):
		var t := (age - _seed(index * 6) * 6.0) / lerpf(18.0, 29.0, _seed(index * 23))
		if t < 0.0 or t > 1.0:
			continue
		var fan := (_seed(index * 5 + 4) - 0.5) * 520.0
		var spot := ground + direction * (34.0 + t * (100.0 + _seed(index * 11) * 125.0)) + side * fan * t
		spot = spot.clamp(Layout.FLOOR.position, Layout.FLOOR.end)
		var rise := 4.0 * t * (1.0 - t) * lerpf(61.0, 192.0, _seed(index * 17))
		var point := view.screen_point(spot, (1.0 - t) * height + rise)
		var opacity := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.49, 1.0, t))
		var size := lerpf(5.0, 15.0, _seed(index * 19)) * scale * opacity
		var motion := Vector2(direction.x * 0.75 + side.x * fan / 320.0, -(1.0 - 2.0 * t)).normalized()
		canvas.draw_line(point - motion * size * 2.1, point, Color(CYAN, opacity * 0.45), size * 0.81, true)
		canvas.draw_circle(point, size, Color(CYAN, opacity * 0.93), true, -1.0, true)
		canvas.draw_circle(point + Vector2(-0.25, -0.34) * size, size * 0.48,
			Color(WHITE, opacity * 0.93), true, -1.0, true)


static func _triangle(canvas: CanvasItem, a: Vector2, b: Vector2, c: Vector2, ca: Color, cb: Color, cc: Color) -> void:
	if absf((b - a).cross(c - a)) > 0.05:
		canvas.draw_polygon(PackedVector2Array([a, b, c]), PackedColorArray([ca, cb, cc]))


static func _stamp(canvas: CanvasItem, center: Vector2, size: Vector2, angle: float, index: int, row: int, tint: Color) -> void:
	var origin := Vector2(float(posmod(index, 4)), float(row)) * CELL
	canvas.draw_set_transform(center, angle)
	canvas.draw_texture_rect_region(FOAM_ATLAS, Rect2(-size * 0.5, size), Rect2(origin, CELL), tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func _seed(value: int) -> float:
	return fposmod(sin(float(value) * 12.9898 + 4.7) * 43758.54, 1.0)

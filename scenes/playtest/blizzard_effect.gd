extends RefCounted

const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const LeafStormEffect = preload("res://scenes/playtest/leaf_storm_effect.gd")
const COLUMN_SIZE := LeafStormEffect.COLUMN_SIZE
const FADE_FRAMES := 24
const FROST := Color("#e5f8ff")
const ICE := Color("#83dcff")
const BLUE := Color("#4799cc")
static var _snow_cloud: Texture2D


static func draw_weather(canvas: CanvasItem, area: Vector2, frame: int, strength: float) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, area), Color("#bbd9ed", strength * 0.29))
	var time := float(frame)
	var scale := area.y / 640.0
	var gust := 0.5 + 0.5 * sin(time * 0.13)
	for index in range(12):
		var seed := _sample(index + 1051)
		var span := area.x * (0.45 + seed * 0.42)
		var x := fposmod(seed * area.x - time * (7.0 + seed * 7.0) * scale, area.x + span) - span * 0.5
		var y := fposmod(_sample(index + 1319) * area.y + time * 2.2 * scale, area.y + 100.0 * scale) - 50.0 * scale
		_draw_cloud(canvas, Vector2(x, y), Vector2(span, area.y * (0.19 + seed * 0.16)),
			-0.27 + seed * 0.08, FROST, strength * lerpf(0.18, 0.57, seed) * lerpf(0.82, 1.0, gust))
	for index in range(340):
		var seed := _sample(index)
		var depth := _sample(index + 251)
		var density := smoothstep(0.0, 0.2, strength - _sample(index + 503) * 0.76)
		if density <= 0.0:
			continue
		var drift := Vector2(-3.0 - 12.0 * depth, 0.8 + 4.0 * depth) * scale
		var offset := drift * (time + 4.0 * gust) + Vector2(0.0, sin(time * 0.14 + index) * 9.0 * scale)
		var padded := area + Vector2.ONE * 48.0 * scale
		var point := (Vector2(
			fposmod(seed * padded.x + offset.x, padded.x),
			fposmod(_sample(index + 773) * padded.y + offset.y, padded.y)) - Vector2.ONE * 24.0 * scale).round()
		var opacity := density * strength * lerpf(0.34, 0.94, depth)
		var radius := lerpf(1.2, 11.5, depth * depth * depth) * scale
		if depth > 0.79:
			if index % 3 == 0:
				_draw_flake(canvas, point, radius * 1.45, seed * TAU + time * 0.04, opacity)
			else:
				_draw_cloud(canvas, point, Vector2(4.1, 2.6) * radius, -0.29,
					Color.WHITE, opacity * 0.82)
		else:
			canvas.draw_line(point, point - drift * depth, Color(FROST, opacity * 0.38), maxf(1.0, radius), true)
			canvas.draw_circle(point, radius * 0.71, Color(FROST, opacity))


static func draw_charge(canvas: CanvasItem, view: Arena, point: Vector2, direction: Vector2,
		height: float, age: int, remaining: int) -> void:
	var progress := clampf(float(age + 1) / float(age + remaining), 0.0, 1.0)
	var foot := point + direction * 54.0
	_draw_world_column(canvas, view, foot, direction, height, float(age), progress, 1.0)


static func draw_flight(canvas: CanvasItem, view: Arena, shot: Dictionary, frame: int) -> void:
	_draw_world_column(canvas, view, shot.position, shot.direction, float(shot.height),
		float(frame - int(shot.frame)) + 19.0, 1.0, 1.0)


static func draw_clash(canvas: CanvasItem, contact: Vector2, outward: Vector2, scale: float, age: int) -> void:
	var foot := contact + (outward * 66.0 + Vector2.DOWN * 20.0) * scale
	_draw_column(canvas, foot, outward.x * -0.12, scale, float(age) + 19.0, 0.95, 0.9)


static func draw_fade(canvas: CanvasItem, view: Arena, burst: Dictionary) -> void:
	var phase := 1.0 - float(burst.left) / float(burst.max)
	_draw_world_column(canvas, view, burst.position, burst.direction, float(burst.height),
		19.0 + phase * float(burst.max), 1.0 - phase * 0.28, (1.0 - phase) ** 1.35)


static func _draw_world_column(canvas: CanvasItem, view: Arena, ground: Vector2, direction: Vector2,
		height: float, time: float, growth: float, opacity: float) -> void:
	var foot := view.screen_point(ground, height + 3.0)
	var axis := foot.direction_to(view.screen_point(ground + direction * 48.0, height + 3.0))
	_draw_column(canvas, foot, axis.x * 0.12, view.screen_scale(ground), time, growth, opacity)


static func _draw_column(canvas: CanvasItem, foot: Vector2, lean: float, scale: float,
		time: float, growth: float, opacity: float) -> void:
	var rise := smoothstep(0.18, 0.90, growth)
	var size := COLUMN_SIZE * scale * Vector2(lerpf(0.35, 1.0, rise), lerpf(0.22, 1.0, rise))
	var wind := rise * opacity
	var drift := lean + sin(time * 0.19) * 0.09
	if wind > 0.0:
		_draw_cloud(canvas, foot - Vector2(0.0, size.y * 0.025), Vector2(size.x * 0.86, size.y * 0.20),
			-0.08, FROST, wind * 0.82)
		_draw_billows(canvas, foot, size, drift, time, wind, false)
	for index in range(76):
		var seed := _sample(index + 409)
		var level := fposmod(seed + time * (0.031 + _sample(index + 589) * 0.018), 1.0)
		var angle := time * 0.44 + _sample(index + 720) * TAU + level * 4.3
		var point := foot + _orbit(level, angle, size).rotated(drift)
		var tail := foot + _orbit(level - 0.015, angle - 0.18 - seed * 0.28, size).rotated(drift)
		var fade := smoothstep(0.0, 0.13, level) * (1.0 - smoothstep(0.79, 1.0, level))
		canvas.draw_line(point, tail, Color(FROST, wind * fade * (0.22 + 0.5 * seed)),
			maxf(1.0, scale * (2.0 + seed * 4.0)), true)
	for index in range(45):
		var seed := _sample(index + 11)
		var visible := smoothstep(0.0, 0.26, growth - seed * 0.59) * opacity
		var level := fposmod(_sample(index + 109) + time * (0.025 + seed * 0.017), 1.0)
		var angle := time * 0.45 + seed * TAU + level * 4.1
		var point := foot + _orbit(level, angle, size).rotated(drift)
		var depth := 0.5 + 0.5 * sin(angle)
		visible *= (0.52 + 0.48 * depth) * (1.0 - smoothstep(0.88, 1.0, level))
		var crystal_size := lerpf(13.0, 43.0, seed * seed) * scale * lerpf(0.65, 1.0, depth)
		draw_crystal(canvas, point, crystal_size, angle + seed * 3.0, visible)
	if wind > 0.0:
		_draw_billows(canvas, foot, size, drift, time, wind, true)
	for index in range(21):
		var seed := _sample(index + 2941)
		var age := fposmod(time * (0.039 + seed * 0.014) + _sample(index + 3133), 1.0)
		var level := _sample(index + 3319) * 0.89
		var angle := time * 0.36 + seed * TAU - age * 2.0
		var spread := Vector2(cos(angle) * age * size.x * 0.23, -age * size.y * 0.13)
		var point := foot + (_orbit(level, angle, size) + spread).rotated(drift)
		var alpha := wind * (1.0 - age) * smoothstep(0.0, 0.14, age)
		draw_crystal(canvas, point, lerpf(16.0, 45.0, seed) * scale,
			angle + age * 5.0, alpha)


static func _draw_billows(canvas: CanvasItem, foot: Vector2, size: Vector2, lean: float,
		time: float, opacity: float, front: bool) -> void:
	for index in range(50):
		var seed := _sample(index + 1949)
		var level := fposmod(_sample(index + 2053) + time * (0.018 + seed * 0.021), 1.0)
		var angle := _sample(index + 2113) * TAU + time * 0.35 + level * 7.2
		var depth := sin(angle)
		if (depth >= 0.0) != front:
			continue
		var position := foot + (_orbit(level, angle, size) * Vector2(0.83 + seed * 0.25, 1.0)).rotated(lean)
		var spread := lerpf(0.24, 0.55, seed) * (0.74 + level * 0.39)
		var patch_size := size * Vector2(spread, 0.11 + seed * 0.19)
		var fade := smoothstep(0.0, 0.07, level) * (1.0 - smoothstep(0.83, 1.0, level))
		var tint := FROST.lerp(Color.WHITE, seed) if front else BLUE.lerp(ICE, seed)
		var alpha := opacity * fade * (0.24 + 0.46 * seed) * (0.68 if front else 1.0)
		_draw_cloud(canvas, position, patch_size, lean - 0.38 * cos(angle), tint, alpha)


static func _radius(level: float) -> float:
	return 0.31 - 0.10 * smoothstep(0.0, 0.36, level) + 0.23 * smoothstep(0.36, 1.0, level)


static func _orbit(level: float, angle: float, size: Vector2) -> Vector2:
	var radius := _radius(level) * size.x
	var bend := sin(level * 5.8 + angle * 0.35) * level * size.x * 0.11
	return Vector2(bend + cos(angle) * radius, -size.y * 0.76 * level + sin(angle) * radius * 0.26)


static func draw_crystal(canvas: CanvasItem, point: Vector2, size: float, angle: float, opacity: float) -> void:
	if opacity <= 0.01:
		return
	var up := Vector2.UP.rotated(angle) * size
	var side := up.orthogonal() * 0.29
	var tip := point + up * 0.67 + side * 0.26
	var shoulder := point + side + up * 0.15
	var heel := point + side * 0.44 - up * 0.32
	var base := point - up * 0.51 - side * 0.28
	var edge := point - side - up * 0.04
	var seam := point - side * 0.22 + up * 0.17
	canvas.draw_colored_polygon(PackedVector2Array([tip, shoulder, heel, base, edge]), Color(ICE, opacity))
	canvas.draw_colored_polygon(PackedVector2Array([tip, shoulder, seam]), Color(Color.WHITE, opacity))
	canvas.draw_colored_polygon(PackedVector2Array([edge, tip, seam, base]), Color(FROST, opacity))
	canvas.draw_colored_polygon(PackedVector2Array([seam, shoulder, heel, base]), Color(BLUE, opacity))


static func _draw_flake(canvas: CanvasItem, point: Vector2, radius: float, angle: float, opacity: float) -> void:
	var width := maxf(1.0, radius * 0.14)
	for index in range(6):
		var axis := Vector2.from_angle(angle + float(index) * TAU / 6.0) * radius
		canvas.draw_line(point, point + axis, Color(FROST, opacity), width, true)
		var fork := point + axis * 0.57
		for side: float in [-1.0, 1.0]:
			canvas.draw_line(fork, fork + axis.rotated(side * 0.90) * 0.34,
				Color(FROST, opacity * 0.82), width * 0.76, true)


static func _draw_cloud(canvas: CanvasItem, point: Vector2, size: Vector2, angle: float,
		tint: Color, opacity: float) -> void:
	if opacity <= 0.01:
		return
	if _snow_cloud == null:
		_snow_cloud = _make_snow_cloud()
	canvas.draw_set_transform(point, angle)
	canvas.draw_texture_rect(_snow_cloud, Rect2(-size * 0.5, size), false, Color(tint, opacity))
	canvas.draw_set_transform(Vector2.ZERO)


static func _make_snow_cloud() -> Texture2D:
	var brush := Image.create_empty(96, 64, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 684
	noise.frequency = 0.072
	for y in range(brush.get_height()):
		for x in range(brush.get_width()):
			var uv := Vector2(float(x) / 95.0, float(y) / 63.0) * 2.0 - Vector2.ONE
			var billow := noise.get_noise_2d(float(x), float(y))
			var grain := noise.get_noise_2d(float(x) * 4.0, float(y) * 4.0)
			var edge := uv.length() + billow * 0.28
			var alpha := (1.0 - smoothstep(0.22, 0.99, edge)) * (0.63 + 0.34 * billow + 0.19 * grain)
			alpha *= 1.0 - smoothstep(0.82, 1.0, maxf(absf(uv.x), absf(uv.y)))
			brush.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	return ImageTexture.create_from_image(brush)


static func _sample(index: int) -> float:
	return fposmod(sin(float(index) * 17.367 + 4.184) * 41763.185, 1.0)

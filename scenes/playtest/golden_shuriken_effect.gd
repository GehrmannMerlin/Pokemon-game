extends RefCounted

const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const GOLD := Color("#ffc446")
const HOT_GOLD := Color("#fff0a3")
const DEEP_GOLD := Color("#aa6416")
const WATER := Color("#338cc8")
const WATER_LIGHT := Color("#b5f4ff")
const BLADE_LIFT := 51.0
const BLADE_RADIUS := 103.0
const IMPACT_LIFE := 54
const STAR_INNER_RADIUS := 0.37


static func launch_point(source: Vector2, target: Vector2, direction: Vector2, width: float) -> Vector2:
	var front := clampf(source.distance_to(target) - width * 0.5, 14.0, 106.0)
	return source + direction * front


static func draw_charge(canvas: Node2D, view: Arena, ground: Vector2, progress: float, age: int,
		focus: float) -> void:
	var growth := smoothstep(0.0, 0.77, progress)
	var radius := view.screen_scale(ground) * BLADE_RADIUS * lerpf(0.22, 1.0, growth)
	var center := view.screen_point(ground, BLADE_LIFT + 3.0 * sin(age * 0.16))
	center += _close_up_offset(view, ground, progress, focus)
	var angle := 0.28 + age * 0.026 + age * age * 0.0040
	var intensity := lerpf(0.45, 1.0, growth)
	_draw_blade(canvas, center, radius, angle, intensity, progress)
	for index in range(16):
		var phase := fposmod(index * 0.292 - age * (0.018 + progress * 0.018), 1.0)
		var direction := Vector2.from_angle(index * 2.399 + age * 0.041)
		var point := center + direction * radius * (0.43 + phase * 1.24)
		canvas.draw_circle(point, radius * 0.016 * (1.2 - phase), Color(HOT_GOLD, (1.0 - phase) * 0.66))


static func draw_flight(canvas: Node2D, view: Arena, ground: Vector2, direction: Vector2,
		age: int, charge_frames: int, focus: float) -> void:
	var projected := view.screen_point(ground, BLADE_LIFT)
	var center := projected + _close_up_offset(view, ground, 1.0, focus * (1.0 - smoothstep(0.0, 7.0, age)))
	var radius := view.screen_scale(ground) * BLADE_RADIUS
	var velocity := view.screen_point(ground + direction * 110.0, BLADE_LIFT) - projected
	var angle := 0.28 + charge_frames * 0.026 + charge_frames * charge_frames * 0.0040
	angle += age * (0.026 + charge_frames * 0.0080)
	for index in range(11):
		var phase := fposmod(index * 0.39 + age * 0.15, 1.0)
		var shift := Vector2.from_angle(index * 2.399 + age * 0.22) * radius * (0.25 + phase * 0.32)
		var point := center - velocity * (0.12 + phase * 1.45) + shift
		canvas.draw_line(point, point - velocity * (0.5 + phase * 0.20),
			Color(GOLD, (1.0 - phase) * 0.60), maxf(1.0, radius * 0.040 * (1.0 - phase)), true)
	_draw_blade(canvas, center, radius, angle, 1.0, 0.77)


static func draw_held(canvas: CanvasItem, center: Vector2, scale: float, angle: float) -> void:
	_draw_blade(canvas, center, 41.0 * scale, angle, 1.0, 0.45)


static func _close_up_offset(view: Arena, ground: Vector2, progress: float, strength: float) -> Vector2:
	# Place the star around the open hand, off the face and the planted front leg.
	var shift := smoothstep(0.10, 0.67, progress)
	var down := 14.0 * shift + sin(progress * PI) * 13.0
	return Vector2(-lerpf(13.0, 83.0, shift), down) * view.screen_scale(ground) * strength


static func _draw_blade(canvas: CanvasItem, center: Vector2, radius: float, rotation: float,
		opacity: float, speed: float) -> void:
	var glint := lerpf(0.03, 0.13, speed)
	var streak_strength := smoothstep(0.28, 1.0, speed)
	for index in range(4):
		var start := rotation + index * PI * 0.5 - 0.42
		canvas.draw_arc(center, radius * 1.04, start - 0.56, start, 10,
			Color(GOLD, opacity * streak_strength * 0.55), maxf(1.1, radius * 0.018), true)
	for band in range(3):
		canvas.draw_circle(center, radius * (0.43 + band * 0.23), Color(GOLD, glint * opacity / (band + 1)))
	var outline := PackedVector2Array()
	for index in range(8):
		var length := radius if index % 2 == 0 else radius * STAR_INNER_RADIUS
		outline.append(center + Vector2.from_angle(rotation + index * PI * 0.25) * length)

	canvas.draw_colored_polygon(outline, Color(GOLD, opacity))
	for point in range(4):
		var index := point * 2
		var tip := outline[index]
		var leading_valley := outline[posmod(index - 1, 8)]
		var trailing_valley := outline[index + 1]
		canvas.draw_colored_polygon(PackedVector2Array([center, leading_valley, tip]),
			Color(HOT_GOLD, opacity))
		canvas.draw_colored_polygon(PackedVector2Array([center, tip, trailing_valley]),
			Color(GOLD.lerp(DEEP_GOLD, 0.19), opacity))
		var gleam_start := leading_valley.lerp(tip, 0.23)
		var gleam_end := leading_valley.lerp(tip, 0.86)
		canvas.draw_line(gleam_start, gleam_end, Color(HOT_GOLD.lightened(0.30), opacity * 0.82),
			maxf(1.0, radius * 0.013), true)

	outline.append(outline[0])
	canvas.draw_polyline(outline, Color(DEEP_GOLD, opacity * 0.84), maxf(1.05, radius * 0.016), true)


static func draw_impact(canvas: Node2D, view: Arena, center: Vector2, age: int) -> void:
	var t := float(age)
	var alpha := 1.0 - smoothstep(28.0, IMPACT_LIFE, t)
	if alpha <= 0.0:
		return
	for ring in range(2):
		var opacity := alpha * (1.0 - smoothstep(18.0, 47.0, t))
		var points := PackedVector2Array()
		for index in range(45):
			var direction := Vector2.from_angle(TAU * index / 44.0)
			points.append(view.screen_point(center + direction * (20.0 + t * 3.6 + ring * 17.0)))
		canvas.draw_polyline(points, Color(WATER_LIGHT, opacity * (0.70 - ring * 0.24)), 2.0, true)
	# Draw the far jets first. The jets are projected as vertical world-space streams.
	var jets: Array[Vector2] = []
	for index in range(8):
		jets.append(center + Vector2.from_angle(TAU * index / 8.0 + 0.27) * (48.0 + (index % 3) * 12.0))
	jets.sort_custom(func(a: Vector2, b: Vector2) -> bool: return view.screen_point(a).y < view.screen_point(b).y)
	for index in range(jets.size()):
		var local := maxf(0.0, t - (index % 3) * 1.45)
		var height := (88.0 + (index % 4) * 13.0) * smoothstep(0.0, 13.0, local)
		height *= 1.0 - 0.66 * smoothstep(21.0, 49.0, local)
		if height > 0.5:
			_draw_jet(canvas, view, jets[index], index, local, height, alpha)
	for index in range(36):
		var birth := float(index % 9) * 1.5
		var elapsed := t - birth
		if elapsed < 0.0:
			continue
		var rise := 16.0 + elapsed * (4.2 + float(index % 7) * 0.63) - elapsed * elapsed * 0.20
		if rise < 3.0:
			continue
		var direction := Vector2.from_angle(index * 2.399)
		var ground := center + direction * (24.0 + elapsed * (2.8 + index % 4))
		var point := view.screen_point(ground, rise)
		var width := maxf(1.0, view.screen_scale(ground) * (2.5 + index % 3))
		canvas.draw_line(point, point + Vector2(-direction.x * width, width * 1.8),
			Color(WATER_LIGHT.lerp(GOLD, 0.46 if index % 8 == 0 else 0.0), alpha * 0.86), width, true)


static func _draw_jet(canvas: Node2D, view: Arena, ground: Vector2, index: int,
		age: float, height: float, alpha: float) -> void:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var crest := PackedVector2Array()
	var scale := view.screen_scale(ground)
	for step in range(13):
		var u := float(step) / 12.0
		var curl := sin(u * 8.2 - age * 0.44 + index) * 7.0 * u
		var point := view.screen_point(ground + Vector2(curl + sin(index * 2.4) * 27.0 * u * u, 0.0), height * u)
		var width := maxf(0.7, scale * lerpf(23.0, 3.5, u)
			* (0.81 + 0.19 * sin(u * 14.0 - age * 0.85 + index)))
		left.append(point - Vector2(width, 0.0))
		right.append(point + Vector2(width, 0.0))
		crest.append(point + Vector2(width * 0.31, 0.0))
	right.reverse()
	left.append_array(right)
	canvas.draw_colored_polygon(left, Color(WATER.lerp(WATER_LIGHT, 0.22 + (index % 3) * 0.11), alpha * 0.77))
	for step in range(1, crest.size()):
		var flow := 0.55 + 0.43 * sin(step * 0.82 - age * 0.84 + float(index))
		canvas.draw_line(crest[step - 1], crest[step], Color(WATER_LIGHT, alpha * flow),
			maxf(1.1, scale * (5.0 - step * 0.27)), true)

extends RefCounted

const Layout = preload("res://scenes/playtest/arena_art.gd")
const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const DUST_ATLAS = preload("res://assets/pokemon/vfx/earthquake-dust.png")
const IMPACT_FRAMES := 62
const SHAKE_FRAMES := 22.0
const AMBER := Color("#dea76c")
const CRACK := Color("#171e22")
const EARTH := Color("#594b42")
const SLATE := Color("#607071")
const EDGE_POINTS := [
	Vector2(0.016, 0.24), Vector2(0.30, 0.012), Vector2(0.83, 0.018),
	Vector2(0.985, 0.67), Vector2(0.39, 0.98), Vector2(0.07, 0.78),
]


static func draw_warning(canvas: CanvasItem, origin: Vector2, progress: float) -> void:
	var warning := smoothstep(0.0, 0.80, progress)
	canvas.draw_rect(Layout.FLOOR, Color(AMBER, lerpf(0.04, 0.15, warning)))
	canvas.draw_rect(Layout.FLOOR.grow(-4.0), Color(AMBER, lerpf(0.28, 0.82, warning)), false, 6.0)
	var reveal := smoothstep(0.17, 0.96, progress)
	if reveal <= 0.0:
		return
	for fracture in _fractures(origin):
		_draw_fracture(canvas, fracture, reveal, 0.30, warning * 0.57)


static func prepare(origin: Vector2) -> Dictionary:
	var fractures := _fractures(origin)
	var vents: Array[Dictionary] = []
	for fracture in fractures:
		var path: PackedVector2Array = fracture.path
		for index in range(2, path.size() - 1, 3):
			var seed := float(fracture.seed) + float(index) * 23.0
			vents.append({"position": path[index],
				"side": path[index - 1].direction_to(path[index + 1]).orthogonal(),
				"seed": seed, "strength": 1.0 if fracture.width >= 22.0 else 0.68})
	return {"fractures": fractures, "vents": vents}


static func draw_floor(canvas: CanvasItem, art: Dictionary, age: int) -> void:
	var time := float(age)
	var flash := 1.0 - smoothstep(0.0, 7.0, time)
	var fade := 1.0 - smoothstep(22.0, float(IMPACT_FRAMES), time)
	canvas.draw_rect(Layout.FLOOR, Color(AMBER, flash * 0.21))
	for fracture: Dictionary in art.fractures:
		_draw_fracture(canvas, fracture, 1.0, lerpf(0.84, 1.22, flash), fade)


static func draw_air(canvas: CanvasItem, view: Arena, art: Dictionary, age: int) -> void:
	for vent: Dictionary in art.vents:
		var seed: float = vent.seed
		var elapsed := float(age) - floorf(_sample(seed * 1.7) * 8.0)
		if elapsed < 0.0:
			continue
		_draw_dust(canvas, view, vent, elapsed)
		_draw_rock(canvas, view, vent, elapsed, seed, 1.0)
		if vent.strength > 0.9 and _sample(seed * 7.3) > 0.38:
			_draw_rock(canvas, view, vent, elapsed - 3.0, seed + 41.0, 0.72)


static func camera_offset(age: int) -> Vector2:
	var time := float(age)
	var strength := 1.0 - smoothstep(0.0, SHAKE_FRAMES, time)
	var shock := Vector2(cos(time * 1.15) * 25.0, sin(time * 1.39 + 0.86) * 20.0)
	return shock * strength


static func _fractures(origin: Vector2) -> Array[Dictionary]:
	var bounds := Layout.FLOOR.grow(-15.0)
	var source := origin.clamp(bounds.position, bounds.end)
	var fractures: Array[Dictionary] = []
	for lane in range(EDGE_POINTS.size()):
		var finish: Vector2 = bounds.position + bounds.size * EDGE_POINTS[lane]
		var span := source.distance_to(finish)
		if span < 160.0:
			continue
		var seed := float(lane) * 39.0 + 4.0
		var width := lerpf(22.0, 39.0, _sample(seed + 8.0))
		var sides := source.direction_to(finish).orthogonal()
		var path := _spine(source, finish, seed, bounds)
		fractures.append({"path": path, "width": width, "seed": seed})
		for fork in range(2):
			var fork_index := clampi(roundi(float(path.size() - 1) * (0.29 + 0.27 * fork)), 1, path.size() - 3)
			var pivot := path[fork_index]
			var side := 1.0 if (lane + fork) % 2 == 0 else -1.0
			var tip := pivot.lerp(finish, 0.27) + sides * side * lerpf(75.0, 200.0, _sample(seed + fork))
			tip = tip.clamp(bounds.position, bounds.end)
			if pivot.distance_to(tip) < 55.0:
				continue
			var fork_seed := seed + 15.0 + float(fork) * 11.0
			fractures.append({"path": _spine(pivot, tip, fork_seed, bounds),
				"width": width * (0.40 if fork == 0 else 0.25), "seed": fork_seed})
	return fractures


static func _spine(start: Vector2, finish: Vector2, seed: float, bounds: Rect2) -> PackedVector2Array:
	var span := start.distance_to(finish)
	var count := maxi(4, ceili(span / 39.0))
	var bearing := start.direction_to(finish)
	var ortho := bearing.orthogonal()
	var path := PackedVector2Array([start])
	for index in range(1, count):
		var offset := _sample(seed + float(index) * 1.73) - 0.5
		var ratio := (float(index) + offset * 0.68) / float(count)
		var turn := sin(ratio * TAU * 1.31 + seed) + 0.40 * sin(ratio * TAU * 3.20 + seed)
		var serration := (_sample(seed + float(index) * 3.8) - 0.5) * 23.0
		var jag := (turn * minf(49.0, span * 0.17) + serration) * sin(ratio * PI)
		path.append((start.lerp(finish, ratio) + ortho * jag).clamp(bounds.position, bounds.end))
	path.append(finish)
	return path


static func _draw_fracture(canvas: CanvasItem, fracture: Dictionary, reveal: float, aperture: float,
		fade: float) -> void:
	var path: PackedVector2Array = fracture.path
	var width: float = fracture.width
	var seed: float = fracture.seed
	var visible := reveal * float(path.size() - 1)
	for index in range(ceili(visible)):
		var amount := minf(1.0, visible - float(index))
		var from := path[index]
		var to := from.lerp(path[index + 1], amount)
		if from.distance_squared_to(to) < 0.01:
			continue
		var first_side := path[maxi(0, index - 1)].direction_to(path[index + 1]).orthogonal()
		var next_side := from.direction_to(path[mini(index + 2, path.size() - 1)]).orthogonal()
		var from_width := _width_at(index, path.size(), seed) * width * aperture
		var to_width := _width_at(index + 1, path.size(), seed) * width * aperture * amount
		var uneven := _sample(seed + float(index) * 9.1)
		var left_from := from - first_side * from_width * 0.47
		var right_from := from + first_side * from_width * 0.53
		var left_to := to - next_side * to_width * 0.47
		var right_to := to + next_side * to_width * 0.53
		if aperture > 0.4:
			var broken_edge := first_side * from_width * lerpf(0.11, 0.48, uneven)
			var tone := EARTH.lerp(SLATE, uneven)
			_quad(canvas, left_from, left_to, left_to - broken_edge * 0.35,
				left_from - broken_edge, Color(tone, fade * 0.75))
			_quad(canvas, right_from, right_to, right_to + broken_edge,
				right_from + broken_edge * 0.28, Color(tone.darkened(0.35), fade * 0.72))
		_quad(canvas, left_from, left_to, right_to, right_from, Color(CRACK, fade))


static func _width_at(index: int, count: int, seed: float) -> float:
	var along := float(index) / float(count - 1)
	var taper := 1.0 - smoothstep(0.09, 1.0, along) * 0.94
	var jag := lerpf(0.33, 1.36, _sample(seed + float(index) * 7.1))
	return maxf(0.08, taper * jag)


static func _quad(canvas: CanvasItem, a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color) -> void:
	var diagonal := c - a
	if absf((b - a).cross(diagonal)) > 0.05:
		canvas.draw_colored_polygon(PackedVector2Array([a, b, c]), color)
	if absf(diagonal.cross(d - a)) > 0.05:
		canvas.draw_colored_polygon(PackedVector2Array([a, c, d]), color)


static func _draw_dust(canvas: CanvasItem, view: Arena, vent: Dictionary, age: float) -> void:
	var rise := 1.0 - exp(-age * 0.083)
	var density := smoothstep(0.0, 8.0, age) * (1.0 - smoothstep(21.0, 53.0, age))
	if density <= 0.0:
		return
	var seed: float = vent.seed
	var origin: Vector2 = vent.position
	var side: Vector2 = vent.side if _sample(seed) < 0.5 else -Vector2(vent.side)
	var point := origin + side * rise * lerpf(45.0, 89.0, _sample(seed + 2.0))
	var scale := view.screen_scale(origin)
	var strength: float = vent.strength
	var span := lerpf(82.0, 221.0, rise) * scale * strength * lerpf(0.76, 1.2, _sample(seed + 9.0))
	var base := view.screen_point(point - side * 19.0, 14.0 + rise * 15.0)
	var crest := view.screen_point(point + side * 24.0, 19.0 + rise * 80.0 * strength)
	var frame := floori(_sample(seed + 5.4) * 4.0)
	draw_dust_puff(canvas, base, Vector2(span * 1.24, span * 0.61), frame, Color("#8d847a", density * strength * 0.55))
	draw_dust_puff(canvas, crest, Vector2(span, span * 0.76), (frame + 1) % 4,
		Color("#d2bfa6", density * strength * 0.56))


static func draw_dust_puff(canvas: CanvasItem, center: Vector2, size: Vector2, frame: int, tint: Color) -> void:
	canvas.draw_texture_rect_region(DUST_ATLAS, Rect2(center - size * 0.5, size),
		Rect2(Vector2(frame * 128.0, 0), Vector2(128, 128)), tint)


static func _draw_rock(canvas: CanvasItem, view: Arena, vent: Dictionary, age: float, seed: float,
		size_multiplier: float) -> void:
	if age < 0.0:
		return
	var flight_frames := lerpf(20.0, 33.0, _sample(seed + 15.0))
	var flight := clampf(age / flight_frames, 0.0, 1.0)
	var alpha := 1.0 - smoothstep(flight_frames + 4.0, flight_frames + 16.0, age)
	if alpha <= 0.0:
		return
	var direction: Vector2 = vent.side.rotated(lerpf(-0.75, 0.75, _sample(seed + 7.0)))
	direction *= 1.0 if _sample(seed + 5.0) < 0.5 else -1.0
	var origin: Vector2 = vent.position
	var strength: float = vent.strength
	var limit := Layout.FLOOR.grow(-9.0)
	var ground := (origin + direction * flight * lerpf(66.0, 170.0, _sample(seed + 21.0))).clamp(
		limit.position, limit.end)
	var height := (4.0 * flight * (1.0 - flight)) * lerpf(82.0, 208.0, _sample(seed + 31.0)) * strength
	var center := view.screen_point(ground, height)
	var radius := lerpf(10.0, 30.0, _sample(seed * 1.9)) * view.screen_scale(ground) * size_multiplier * strength
	var angle := age * lerpf(-0.22, 0.22, _sample(seed + 13.0)) + seed
	var points := PackedVector2Array()
	for index in range(6):
		var ray := Vector2.from_angle(angle + float(index) * TAU / 6.0)
		var length := lerpf(0.62, 1.22, _sample(seed + float(index) * 12.7)) * radius
		points.append(center + ray * length)
	canvas.draw_colored_polygon(points, Color("#302c2a", alpha))
	var face := points[1].lerp(points[4], 0.40)
	canvas.draw_colored_polygon(PackedVector2Array([points[3], points[4], points[5], face]),
		Color("#827163", alpha))
	canvas.draw_colored_polygon(PackedVector2Array([points[5], points[0], points[1], face]),
		Color("#535354", alpha))


static func _sample(seed: float) -> float:
	return fposmod(sin(seed * 11.716 + 9.58) * 43758.52, 1.0)

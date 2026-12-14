extends RefCounted

const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const ProjectilePath = preload("res://scenes/playtest/projectile_path.gd")
const IMPACT_FRAMES := 13
const STREAM_FADE_FRAMES := 10
const WAVE_LIFT := 28.0
const LANE_OFFSETS: Array[float] = [-33.0, 0.0, 33.0]
const HEIGHTS: Array[float] = [12.0, 23.0, 16.0]
const COLORS: Array[Color] = [Color("#bb91ff"), Color("#fff3ff"), Color("#ef9dff")]
const PATTERNS := [
	[0.0, 0.27, -0.39, 0.18, -0.13, 0.85, -0.55, 0.24, -0.15, 0.08],
	[0.0, -0.13, 0.28, -0.37, 1.0, -0.80, 0.19, -0.12, 0.40, -0.22],
	[0.0, 0.11, -0.10, 0.17, -0.25, 0.67, -0.52, 0.13, 0.06, -0.18],
]


static func draw_charge(canvas: CanvasItem, view: Arena, fighter: Fighter, age: int, progress: float) -> void:
	var lift := fighter.height + WAVE_LIFT
	var point := fighter.position + fighter.facing * 31.0
	var center := view.screen_point(point, lift)
	var axis := _axis(view, point, fighter.facing, lift)
	var scale := view.screen_scale(point)
	var sync_up := smoothstep(0.58, 1.0, progress)
	for lane: int in [0, 2, 1]:
		var appear := smoothstep(0.05, 0.36, progress) if lane == 1 else smoothstep(0.24, 0.65, progress)
		var spread := LANE_OFFSETS[lane] * lerpf(0.67, 0.38, sync_up)
		var crest := HEIGHTS[lane] * lerpf(0.40, 0.82, sync_up)
		_draw_local(canvas, center + axis.orthogonal() * spread * scale, axis, lane,
			lerpf(22.0, 65.0, progress) * scale, crest * scale, float(age) * (1.0 - sync_up) * 0.37, appear, scale)
	if progress > 0.90:
		canvas.draw_line(center - axis * 7.0 * scale, center + axis * 15.0 * scale,
			Color("#ffdcff"), maxf(1.0, 2.7 * scale), true)


static func draw_flight(canvas: CanvasItem, view: Arena, shot: Dictionary, age: int) -> void:
	var end := view.screen_point(shot.position, float(shot.height) + WAVE_LIFT)
	var fade := 1.0
	if shot.has("psyshock_until"):
		fade = clampf(float(shot.psyshock_until - shot.frame - age) / STREAM_FADE_FRAMES, 0.0, 1.0)
	_draw_stream(canvas, view, shot, end, age, fade)


static func _draw_stream(canvas: CanvasItem, view: Arena, shot: Dictionary, end: Vector2,
		age: int, opacity: float, pressure := 0.0) -> void:
	var path: ProjectilePath = shot.path
	var source: Fighter = shot.source
	var start := path.sample(0.0)
	var root := view.screen_point(source.position + Vector2(start.direction) * 21.0, source.height + WAVE_LIFT)
	var launch := view.screen_point(start.point, float(start.height) + WAVE_LIFT)
	var scale := view.screen_scale(shot.position)
	var spacing := lerpf(1.0, 1.26, pressure)
	var tip_shift := end - view.screen_point(shot.position, float(shot.height) + WAVE_LIFT)
	for lane: int in [0, 2, 1]:
		var head_gap := absf(LANE_OFFSETS[lane]) * (0.45 if lane == 0 else 0.72) * spacing
		var head := maxf(0.0, path.length - head_gap)
		var segments := maxi(6, ceili((head + 12.0) / 6.0))
		var points := PackedVector2Array()
		for i in range(segments + 1):
			var t := float(i) / float(segments)
			var distance := lerpf(-12.0, head, t)
			var sample := path.sample(distance)
			var height := float(sample.height) + WAVE_LIFT
			var center := view.screen_point(sample.point, height)
			var axis := _axis(view, sample.point, sample.direction, height)
			var local_scale := view.screen_scale(sample.point)
			var spread := lerpf(0.31, 1.0, smoothstep(0.0, 82.0, distance))
			var envelope := smoothstep(-12.0, 57.0, distance)
			var wave := _signal(lane, distance / (11.2 + lane * 1.4) - float(age) * (0.89 + lane * 0.083))
			var offset := LANE_OFFSETS[lane] * spread * lerpf(0.78, spacing, smoothstep(0.65, 1.0, t))
			center += (root - launch) * (1.0 - smoothstep(0.0, 120.0, distance))
			center += tip_shift * smoothstep(0.55, 1.0, t)
			points.append(center + axis.orthogonal() * (offset + wave * HEIGHTS[lane] * envelope) * local_scale)
		_draw_trace(canvas, points, lane, scale, opacity)


static func draw_clash(canvas: CanvasItem, view: Arena, shot: Dictionary, center: Vector2,
		scale: float, age: int) -> void:
	var pressure := 0.5 + 0.5 * sin(float(age) * 0.47)
	_draw_stream(canvas, view, shot, center, age, 1.0, pressure)
	var blink := pow(pressure, 5.0)
	canvas.draw_circle(center, (4.5 + 5.5 * blink) * scale, Color("#f6ceff", 0.3 + 0.63 * blink), true, -1.0, true)


static func draw_impact(canvas: CanvasItem, view: Arena, burst: Dictionary) -> void:
	var age := int(burst.max) - int(burst.left)
	var fade := 1.0 - smoothstep(2.0, float(IMPACT_FRAMES), float(age))
	var point: Vector2 = burst.position
	var height := float(burst.height) + WAVE_LIFT
	var center := view.screen_point(point, height)
	var axis := _axis(view, point, burst.direction, height)
	var scale := view.screen_scale(point)
	var width := lerpf(43.0, 82.0, smoothstep(2.0, 10.0, float(age))) * scale
	for lane: int in [0, 2, 1]:
		var direction := axis.rotated(LANE_OFFSETS[lane] * lerpf(0.008, 0.043, 1.0 - fade))
		var origin := center + direction * absf(LANE_OFFSETS[lane]) * (1.0 - fade) * scale
		var amplitude := (HEIGHTS[lane] + 15.0) * fade * scale
		_draw_local(canvas, origin, direction, lane, width, amplitude, float(age) * 0.52, fade, scale)
	if age < 3:
		var spike := axis.orthogonal() * (35.0 - float(age) * 7.0) * scale
		var ridge := axis * 9.0 * scale
		canvas.draw_colored_polygon(PackedVector2Array([center - spike, center + ridge,
			center + spike, center - ridge]), Color("#fff2ff", 1.0 - float(age) * 0.27))


static func _draw_local(canvas: CanvasItem, center: Vector2, axis: Vector2, lane: int,
		length: float, amplitude: float, phase: float, opacity: float, scale: float) -> void:
	var points := PackedVector2Array()
	for i in range(25):
		var t := float(i) / 24.0
		var envelope := sin(PI * t) ** 0.72
		var wave := _signal(lane, t * 19.0 - phase)
		points.append(center + axis * ((t - 0.5) * length) + axis.orthogonal() * wave * amplitude * envelope)
	_draw_trace(canvas, points, lane, scale, opacity)


static func _draw_trace(canvas: CanvasItem, points: PackedVector2Array, lane: int, scale: float, opacity: float) -> void:
	var width := 9.5 if lane == 1 else 7.1
	canvas.draw_polyline(points, Color("#742fc4", opacity * 0.26), maxf(3.0, (width + 11.0) * scale), true)
	canvas.draw_polyline(points, Color("#a659f6", opacity * 0.64), maxf(1.7, (width + 4.0) * scale), true)
	canvas.draw_polyline(points, Color(COLORS[lane], opacity), maxf(1.1, width * scale), true)


static func _signal(lane: int, phase: float) -> float:
	var pattern: Array = PATTERNS[lane]
	var frame := floori(phase)
	return lerpf(pattern[posmod(frame, pattern.size())], pattern[posmod(frame + 1, pattern.size())], phase - frame)


static func _axis(view: Arena, point: Vector2, direction: Vector2, height: float) -> Vector2:
	var axis := view.screen_point(point, height).direction_to(view.screen_point(point + direction * 48.0, height))
	return Vector2.RIGHT if axis.is_zero_approx() else axis

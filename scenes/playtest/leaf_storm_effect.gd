extends RefCounted

const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const ProjectilePath = preload("res://scenes/playtest/projectile_path.gd")
const CELL := Vector2(128, 128)
const FOOT := Vector2(0.5, 116.0 / 128.0)
const CENTER := Vector2(0.5, 0.5)
# The active pixels occupy about 80% of the cel, matching the scale of the
# fully risen Mega Evolution water column after its fighter scale is applied.
const COLUMN_SIZE := Vector2(394.0, 502.0)
const IMPACT_FRAMES := 25
const FADE_FRAMES := 13
const IMPACT_CEL_END_TICKS := [2, 5, 14, IMPACT_FRAMES]


static func draw_charge(canvas: CanvasItem, view: Arena, fighter: Fighter, age: int) -> void:
	var progress := float(age + 1) / float(age + fighter.windup_left)
	var foot := fighter.position + fighter.facing * 23.0 * fighter.sprite_scale
	var axis := _axis(view, foot, fighter.facing, fighter.height)
	var center := view.screen_point(foot, fighter.height + 3.0)
	var size := Vector2(lerpf(215.0, 294.0, progress), 340.0) * view.screen_scale(foot)
	var atlas: Texture2D = fighter.moves[fighter.action_slot].leaf_storm_frames
	_draw_cel(canvas, atlas, mini(3, floori(progress * 4.0)), center, size, FOOT,
		_lean(axis, float(age)), _side(axis))


static func draw_flight(canvas: CanvasItem, view: Arena, shot: Dictionary, age: int) -> void:
	var path: ProjectilePath = shot.path
	var atlas: Texture2D = shot.move.leaf_storm_frames
	var point: Vector2 = shot.position
	var height := float(shot.height) + 3.0
	var scale := view.screen_scale(point)
	var axis := _axis(view, point, shot.direction, height)
	var sweep := smoothstep(0.0, 130.0, path.length)
	var foot := view.screen_point(point, height)
	_draw_wake(canvas, view, atlas, path, age)
	_draw_funnel(canvas, atlas, foot, axis, scale, float(age),
		Vector2(lerpf(0.78, 1.0, sweep), lerpf(0.52, 1.0, sweep)))


static func draw_impact(canvas: CanvasItem, view: Arena, burst: Dictionary) -> void:
	var age := int(burst.max) - int(burst.left)
	var point: Vector2 = burst.position
	var height := float(burst.height)
	var scale := view.screen_scale(point)
	var axis := _axis(view, point, burst.direction, height)
	var foot := view.screen_point(point, height + 3.0)
	var fades: bool = burst.kind == "leaf_storm_fade"
	var index := 11 if fades else 8 + IMPACT_CEL_END_TICKS.bsearch(age, false)
	var phase := float(age) / float(burst.max)
	var opacity := (1.0 - smoothstep(0.48, 1.0, phase)) * (0.66 if fades else 1.0)
	var spread := smoothstep(2.0, 13.0, float(age))
	var size := COLUMN_SIZE * Vector2(lerpf(0.92, 1.15, spread), lerpf(0.93, 1.12, spread)) * scale
	_draw_cel(canvas, burst.texture, index, foot + axis * 11.0 * scale, size, FOOT,
		_lean(axis, float(age)), _side(axis), opacity)
	_draw_spill(canvas, burst.texture, foot, axis, scale, float(age), opacity, 12)


static func draw_clash(canvas: CanvasItem, atlas: Texture2D, contact: Vector2,
		incoming: Vector2, scale: float, age: int) -> void:
	var pressure := 0.5 + 0.5 * sin(float(age) * 0.32)
	_draw_funnel(canvas, atlas, contact - incoming * 80.0 * scale + Vector2.DOWN * 16.0 * scale,
		incoming, scale, float(age), Vector2(lerpf(0.94, 0.78, pressure), lerpf(0.88, 0.97, pressure)))
	_draw_spill(canvas, atlas, contact, incoming, scale, float(age), 0.82, 14)


static func _draw_funnel(canvas: CanvasItem, atlas: Texture2D, foot: Vector2,
		axis: Vector2, scale: float, time: float, shape: Vector2) -> void:
	var size := shape * COLUMN_SIZE * scale
	var lean := _lean(axis, time)
	var side := _side(axis)
	_draw_cel(canvas, atlas, 4 + floori(time * 0.5) % 4, foot, size, FOOT, lean, side, 0.88)
	# Broken wind filaments reveal the spiral between the moving leaves.
	for turn in range(5):
		var band := turn * 0.195
		var phase := time * 0.31 + turn * 2.7
		var strand := PackedVector2Array()
		for step in range(13):
			var fraction := float(step) / 12.0
			var angle := phase + fraction * 3.5
			var progress := band + fraction * 0.19
			var orbit_offset := _orbit_offset(progress, angle, size)
			var offset := Vector2(side * progress * size.x * 0.03, 0.0) + orbit_offset
			strand.append(foot + offset.rotated(lean))
		canvas.draw_polyline(strand, Color(0.77, 1.0, 0.71, 0.36), maxf(1.0, scale * 2.6), true)
	# The leaves follow the same wide base and flared crown as the wind.
	for i in range(32):
		var phase := fposmod(time * 0.066 + float(i) * 0.147, 1.0)
		var orbit := float(i) * 2.4 - time * 0.36 + phase * 2.7
		var depth := sin(orbit)
		var offset := Vector2(side * phase * size.x * 0.03, 0.0) + _orbit_offset(phase, orbit, size)
		var face_width := lerpf(0.35, 1.0, absf(cos(orbit + time * 0.18)))
		var diameter := lerpf(17.0, 38.0, phase) * scale
		var opacity := lerpf(0.37, 0.94, (depth + 1.0) * 0.5)
		opacity *= smoothstep(0.0, 0.12, phase) * (1.0 - smoothstep(0.82, 1.0, phase))
		_draw_cel(canvas, atlas, 13 if depth > 0.1 else 12, foot + offset.rotated(lean),
			Vector2(diameter * face_width, diameter), CENTER, orbit, 1.0, opacity)


static func _orbit_offset(level: float, angle: float, size: Vector2) -> Vector2:
	var radius := lerpf(0.34, 0.24, smoothstep(0.0, 0.50, level))
	radius += 0.19 * smoothstep(0.38, 1.0, level)
	radius *= size.x
	return Vector2(cos(angle) * radius, -level * size.y * 0.76 + sin(angle) * radius * 0.14)


static func _draw_wake(canvas: CanvasItem, view: Arena, atlas: Texture2D,
		path: ProjectilePath, age: int) -> void:
	for i in range(5, -1, -1):
		var gap := 22.0 + i * 24.0 + fposmod(float(age) * 5.0, 24.0)
		if gap >= path.length:
			continue
		var sample := path.sample(path.length - gap)
		var foot := view.screen_point(sample.point, float(sample.height) + 4.0)
		var scale := view.screen_scale(sample.point)
		var axis := _axis(view, sample.point, sample.direction, float(sample.height))
		var drift := sin(float(age) * 0.35 + i * 2.4) * (5.0 + 2.0 * i)
		var center := foot + axis.orthogonal() * drift * scale
		var size := Vector2(43.0, 28.0) * scale
		_draw_cel(canvas, atlas, 14 + i % 2, center, size, CENTER, axis.angle(), 1.0, 0.68 - 0.075 * i)


static func _draw_spill(canvas: CanvasItem, atlas: Texture2D, center: Vector2,
		axis: Vector2, scale: float, age: float, opacity: float, count: int) -> void:
	for i in range(count):
		var phase := fposmod(age * (0.047 + (i % 3) * 0.008) + i * 0.16, 1.0)
		var side := -1.0 if i % 2 == 0 else 1.0
		var offset := axis.orthogonal() * side * (14.0 + phase * 109.0)
		offset += axis * (10.0 + phase * 27.0) + Vector2.UP * sin(phase * PI * 0.8) * (41.0 + i % 4 * 13.0)
		var size := Vector2(24.0, 31.0) * scale * (1.0 - phase * 0.35)
		_draw_cel(canvas, atlas, 12 + int(i % 4 >= 2), center + offset * scale, size, CENTER,
			i * 1.7 + phase * 3.0 * side, 1.0, opacity * (1.0 - phase))


static func _axis(view: Arena, point: Vector2, direction: Vector2, lift: float) -> Vector2:
	return view.screen_point(point, lift).direction_to(view.screen_point(point + direction * 48.0, lift))


static func _side(axis: Vector2) -> float:
	return -1.0 if axis.x < 0.0 else 1.0


static func _lean(axis: Vector2, time: float) -> float:
	return sin(time * 0.28) * 0.058 + axis.x * 0.065


static func _draw_cel(canvas: CanvasItem, atlas: Texture2D, index: int, center: Vector2,
		size: Vector2, anchor: Vector2, angle: float, side: float, opacity := 1.0) -> void:
	var origin := Vector2(index % 4, floori(float(index) / 4.0)) * CELL
	canvas.draw_set_transform(center.round(), angle, Vector2(side, 1.0))
	canvas.draw_texture_rect_region(atlas, Rect2(-size * anchor, size), Rect2(origin, CELL),
		Color(Color.WHITE, opacity), false, true)
	canvas.draw_set_transform(Vector2.ZERO)

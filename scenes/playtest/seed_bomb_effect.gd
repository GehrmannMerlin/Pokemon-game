extends RefCounted

const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const CELL := Vector2(128, 128)
const FLIGHT_LIFT := 26.0
const FLIGHT_SIZE := 112.0
const IMPACT_FRAMES := 16
const IMPACT_CEL_END_TICKS := [1, 3, 5, 7, 10, 12, 14, IMPACT_FRAMES]


static func launch_offset(fighter: Fighter, direction: Vector2, projectile_start: Vector2) -> Vector3:
	var shoulder := fighter.position + direction * 18.0 * fighter.sprite_scale
	var shift := shoulder - projectile_start
	return Vector3(shift.x, shift.y, 36.0 * fighter.sprite_scale - FLIGHT_LIFT)


static func draw_charge(canvas: CanvasItem, view: Arena, fighter: Fighter, age: int) -> void:
	var progress := float(age + 1) / float(age + fighter.windup_left)
	var lift_fraction := smoothstep(0.18, 1.0, progress)
	var offset := lerpf(-9.0, 18.0, lift_fraction) * fighter.sprite_scale
	var point := fighter.position + fighter.facing * offset
	var lift := fighter.height + lerpf(30.0, 36.0, lift_fraction) * fighter.sprite_scale
	_draw_cel(canvas, fighter.moves[fighter.action_slot].seed_bomb_frames,
		mini(3, floori(progress * 4.0)), view.screen_point(point, lift),
		FLIGHT_SIZE * view.screen_scale(point), _screen_angle(view, point, fighter.facing, lift))


static func draw_flight(canvas: CanvasItem, view: Arena, effect: Dictionary, age: int) -> void:
	var offset: Vector3 = effect.seed_bomb_launch_offset * (1.0 - smoothstep(0.0, 4.0, float(age)))
	var point: Vector2 = effect.position + Vector2(offset.x, offset.y)
	var lift := float(effect.height) + FLIGHT_LIFT + offset.z
	_draw_cel(canvas, effect.move.seed_bomb_frames, _flight_cel(age), view.screen_point(point, lift),
		FLIGHT_SIZE * view.screen_scale(point), _screen_angle(view, point, effect.direction, lift))


static func draw_impact(canvas: CanvasItem, view: Arena, burst: Dictionary) -> void:
	var age := int(burst.max) - int(burst.left)
	var point: Vector2 = burst.position
	var lift := float(burst.height) + FLIGHT_LIFT
	var opacity := 1.0 - smoothstep(12.0, float(IMPACT_FRAMES), float(age))
	var size := lerpf(FLIGHT_SIZE, 158.0, smoothstep(1.0, 7.0, float(age)))
	_draw_cel(canvas, burst.texture, 8 + IMPACT_CEL_END_TICKS.bsearch(age, false),
		view.screen_point(point, lift), size * view.screen_scale(point),
		_screen_angle(view, point, burst.direction, lift), Color(Color.WHITE, opacity))


static func draw_held(canvas: CanvasItem, atlas: Texture2D, center: Vector2,
		scale: float, age: int, incoming: Vector2) -> void:
	_draw_cel(canvas, atlas, _flight_cel(age), center, FLIGHT_SIZE * scale, incoming.angle())
	var phase := float(age % 26) / 26.0
	var chips := center + incoming * (20.0 + 38.0 * phase) * scale
	chips += Vector2.DOWN * (phase * phase * 19.0) * scale
	_draw_cel(canvas, atlas, 14, chips, 32.0 * scale, phase * 1.7, Color(Color.WHITE, 1.0 - phase))


static func _flight_cel(age: int) -> int:
	return 4 + floori(float(age) * 0.5) % 4


static func _screen_angle(view: Arena, point: Vector2, direction: Vector2, lift: float) -> float:
	return view.screen_point(point, lift).angle_to_point(view.screen_point(point + direction * 48.0, lift))


static func _draw_cel(canvas: CanvasItem, atlas: Texture2D, index: int, center: Vector2,
		diameter: float, angle: float, tint := Color.WHITE) -> void:
	var origin := Vector2(index % 4, floori(float(index) / 4.0)) * CELL
	var size := Vector2.ONE * diameter
	canvas.draw_set_transform(center.round(), angle)
	canvas.draw_texture_rect_region(atlas, Rect2(-size * 0.5, size), Rect2(origin, CELL), tint, false, true)
	canvas.draw_set_transform(Vector2.ZERO)

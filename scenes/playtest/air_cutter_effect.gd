extends RefCounted

const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const ProjectilePath = preload("res://scenes/playtest/projectile_path.gd")
const CELL := Vector2(128, 128)
const FLIGHT_LIFT := 37.0
const IMPACT_FRAMES := 17
const IMPACT_CEL_END_TICKS := [2, 5, 10, IMPACT_FRAMES]


static func draw_charge(canvas: CanvasItem, view: Arena, fighter: Fighter, elapsed: int) -> void:
	var move := fighter.moves[fighter.action_slot]
	var progress := float(elapsed) / maxf(1.0, elapsed + fighter.windup_left)
	var index := mini(3, floori(progress * 4.0))
	var lift := fighter.height + 39.0 * fighter.sprite_scale
	var scale := view.screen_scale(fighter.position)
	var across := fighter.facing.orthogonal()
	for side: float in [-1.0, 1.0]:
		var point := fighter.position + across * side * lerpf(45.0, 23.0, progress) * fighter.sprite_scale
		var center := view.screen_point(point, lift)
		_draw_cel(canvas, move.air_cutter_frames, index, center, Vector2.ONE * 88.0 * scale,
			_screen_angle(view, point, fighter.facing, lift) + side * 0.31)


static func draw_flight(canvas: CanvasItem, view: Arena, effect: Dictionary, age: int) -> void:
	var atlas: Texture2D = effect.move.air_cutter_frames
	var path: ProjectilePath = effect.path
	var point: Vector2 = effect.position
	var lift := float(effect.height) + FLIGHT_LIFT
	var scale := view.screen_scale(point)
	var size := Vector2.ONE * 172.0 * scale
	var index := 4 + floori(float(age) / 3.0) % 4
	var wake_gap := 38.0
	if path.length >= wake_gap:
		var sample := path.sample(path.length - wake_gap)
		var trail_lift := float(sample.height) + FLIGHT_LIFT
		_draw_cel(canvas, atlas, 14 + floori(float(age) / 3.0) % 2,
			view.screen_point(sample.point, trail_lift), size * 0.81,
			_screen_angle(view, sample.point, sample.direction, trail_lift), Color(Color.WHITE, 0.55))
	var unfold := lerpf(0.72, 1.0, smoothstep(0.0, 4.0, float(age)))
	_draw_cel(canvas, atlas, index, view.screen_point(point, lift), size * unfold,
		_screen_angle(view, point, effect.direction, lift))


static func draw_impact(canvas: CanvasItem, view: Arena, burst: Dictionary) -> void:
	var age := int(burst.max) - int(burst.left)
	var index := 8 + IMPACT_CEL_END_TICKS.bsearch(age, false)
	var point: Vector2 = burst.position
	var lift := float(burst.height) + FLIGHT_LIFT
	var scale := view.screen_scale(point)
	var center := view.screen_point(point, lift)
	var angle := _screen_angle(view, point, burst.direction, lift)
	var size := Vector2.ONE * lerpf(150.0, 205.0, smoothstep(0.0, 9.0, float(age))) * scale
	_draw_cel(canvas, burst.texture, index, center, size, angle,
		Color(Color.WHITE, 1.0 - smoothstep(12.0, float(IMPACT_FRAMES), float(age))))


static func draw_held(canvas: CanvasItem, atlas: Texture2D, center: Vector2,
		scale: float, age: int, angle: float) -> void:
	var flex := 0.5 + 0.5 * sin(float(age) * 0.54)
	var cel := 12 if flex < 0.50 else 13
	var size := Vector2(lerpf(170.0, 123.0, flex), lerpf(145.0, 171.0, flex)) * scale
	_draw_cel(canvas, atlas, cel, center, size, angle + sin(float(age) * 0.25) * 0.12)
	for side: float in [-1, 1]:
		var phase := fposmod(float(age) * 0.10 + side * 0.23, 1.0)
		var heading := Vector2.from_angle(angle + side * PI * 0.55)
		var point := center + heading * (25.0 + phase * 43.0) * scale
		_draw_cel(canvas, atlas, 14 + int(side > 0.0), point, Vector2.ONE * 69.0 * scale,
			heading.angle(), Color(Color.WHITE, (1.0 - phase) * 0.81))


static func _screen_angle(view: Arena, point: Vector2, direction: Vector2, lift: float) -> float:
	return view.screen_point(point, lift).angle_to_point(view.screen_point(point + direction * 48.0, lift))


static func _draw_cel(canvas: CanvasItem, atlas: Texture2D, index: int, center: Vector2,
		size: Vector2, angle: float, tint := Color.WHITE) -> void:
	var origin := Vector2(index % 4, floori(float(index) / 4.0)) * CELL
	canvas.draw_set_transform(center.round(), angle)
	canvas.draw_texture_rect_region(atlas, Rect2(-size * 0.5, size), Rect2(origin, CELL), tint, false, true)
	canvas.draw_set_transform(Vector2.ZERO)


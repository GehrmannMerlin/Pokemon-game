extends RefCounted

const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const ProjectilePath = preload("res://scenes/playtest/projectile_path.gd")
const CELL := Vector2(128, 128)
const FLIGHT_LIFT := 24.0
const IMPACT_FRAMES := 19
const IMPACT_CEL_END_TICKS := [2, 5, 11, IMPACT_FRAMES]


static func muzzle_offset(fighter: Fighter) -> Vector3:
	var muzzle: Vector2 = fighter.species.get("water_gun_muzzle", Vector2(19.0, -26.0))
	var horizontal := fighter.facing * muzzle.x * fighter.sprite_scale
	return Vector3(horizontal.x, horizontal.y, -muzzle.y * fighter.sprite_scale)


static func draw_charge(canvas: CanvasItem, view: Arena, fighter: Fighter, elapsed: int) -> void:
	var move := fighter.moves[fighter.action_slot]
	var progress := float(elapsed) / maxf(1.0, elapsed + fighter.windup_left)
	var index := mini(3, floori(progress * 4.0))
	var mouth := muzzle_offset(fighter)
	var point := fighter.position + Vector2(mouth.x, mouth.y)
	var center := view.screen_point(point, fighter.height + mouth.z)
	_draw_cel(canvas, move.water_gun_frames, index, center, Vector2.ONE * 88.0 * view.screen_scale(point), 0.0)


static func draw_flight(canvas: CanvasItem, view: Arena, effect: Dictionary, age: int) -> void:
	var atlas: Texture2D = effect.move.water_gun_frames
	var path: ProjectilePath = effect.path
	var offset: Vector3 = effect.water_gun_launch_offset * (1.0 - smoothstep(0.0, 5.0, float(age)))
	var point: Vector2 = effect.position + Vector2(offset.x, offset.y)
	var lift := float(effect.height) + FLIGHT_LIFT + offset.z
	var center := view.screen_point(point, lift)
	var angle := _screen_angle(view, point, effect.direction, lift)
	var scale := view.screen_scale(point)
	for drop in range(2, -1, -1):
		var gap := 18.0 + drop * 10.0 + fposmod(float(age) * 2.0, 10.0)
		if path.length <= gap:
			continue
		var sample := path.sample(path.length - gap)
		var height := float(sample.height) + FLIGHT_LIFT
		var speck := view.screen_point(sample.point, height)
		var drift := sin(float(age) * 0.26 + drop * 2.7) * (2.0 + drop * 1.6)
		speck += Vector2(0.0, (drift + 2.0 * drop) * scale)
		var diameter := (30.0 - drop * 5.0) * scale
		_draw_cel(canvas, atlas, 14 + drop % 2, speck, Vector2.ONE * diameter,
			_screen_angle(view, sample.point, sample.direction, height), Color(Color.WHITE, 0.60 - drop * 0.14))
	var index := 4 + floori(float(age) / 3.0) % 4
	var stretch := 1.0 + (1.0 - smoothstep(0.0, 5.0, float(age))) * 0.10
	_draw_cel(canvas, atlas, index, center, Vector2(150.0 * stretch, 164.0) * scale, angle)


static func draw_impact(canvas: CanvasItem, view: Arena, burst: Dictionary) -> void:
	var age := int(burst.max) - int(burst.left)
	var index := 8 + IMPACT_CEL_END_TICKS.bsearch(age, false)
	var point: Vector2 = burst.position
	var lift := float(burst.height) + FLIGHT_LIFT
	var scale := view.screen_scale(point)
	var center := view.screen_point(point, lift)
	var angle := _screen_angle(view, point, burst.direction, lift)
	var size := Vector2.ONE * lerpf(102.0, 154.0, smoothstep(0.0, 9.0, float(age))) * scale
	var opacity := 1.0 - smoothstep(12.0, float(IMPACT_FRAMES), float(age))
	_draw_cel(canvas, burst.texture, index, center, size, angle, Color(Color.WHITE, opacity))
	if age >= 4:
		var time := float(age - 4)
		for drop in range(4):
			var fling := Vector2.from_angle(angle + (float(drop) - 1.5) * 0.84)
			var trajectory := fling * (8.0 + time * (1.9 + drop * 0.20)) + Vector2.DOWN * (time * time * 0.14)
			_draw_cel(canvas, burst.texture, 14 + drop % 2, center + trajectory * scale,
				Vector2.ONE * (25.0 - float(drop) * 2.3) * scale, fling.angle(), Color(Color.WHITE, opacity * 0.85))


static func draw_held(canvas: CanvasItem, atlas: Texture2D, center: Vector2,
		scale: float, age: int, angle: float) -> void:
	var pulse := 0.5 + 0.5 * sin(float(age) * 0.51)
	var cel := 12 if pulse < 0.50 else 13
	var radii := Vector2(lerpf(112.0, 79.0, pulse), lerpf(109.0, 140.0, pulse)) * scale
	_draw_cel(canvas, atlas, cel, center, radii, angle)
	for side: float in [-1, 1]:
		var phase := fposmod(float(age) * 0.12 + side * 0.19, 1.0)
		var across := Vector2.from_angle(angle + side * PI * 0.42)
		var point := center + across * (12.0 + phase * 26.0) * scale
		_draw_cel(canvas, atlas, 14 + int(side > 0.0), point, Vector2.ONE * 26.0 * scale,
			across.angle(), Color(Color.WHITE, (1.0 - phase) * 0.82))


static func _screen_angle(view: Arena, point: Vector2, direction: Vector2, lift: float) -> float:
	return view.screen_point(point, lift).angle_to_point(view.screen_point(point + direction * 48.0, lift))


static func _draw_cel(canvas: CanvasItem, atlas: Texture2D, index: int, center: Vector2,
		size: Vector2, angle: float, tint := Color.WHITE) -> void:
	var origin := Vector2(index % 4, floori(float(index) / 4.0)) * CELL
	canvas.draw_set_transform(center.round(), angle)
	canvas.draw_texture_rect_region(atlas, Rect2(-size * 0.5, size), Rect2(origin, CELL), tint, false, true)
	canvas.draw_set_transform(Vector2.ZERO)


extends RefCounted

const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const ProjectilePath = preload("res://scenes/playtest/projectile_path.gd")
const AuraSphereEffect = preload("res://scenes/playtest/aura_sphere_effect.gd")
const LEAVES = preload("res://assets/pokemon/vfx/leaf-storm-frames.png")
const LEAF_REGION := Rect2(30, 413, 68, 73)
const LANES := [-2, 2, -1, 1, 0]
const LIFT := 30.0
const IMPACT_FRAMES := 18
const FADE_FRAMES := 12
const PALE := Color("#ecffcb")
const GLOW := Color("#a8ed6d")


static func draw_charge(canvas: CanvasItem, view: Arena, fighter: Fighter, target: Fighter, progress: float) -> void:
	var point := AuraSphereEffect.charge_point(fighter, target)
	var height := fighter.height + LIFT
	var center := view.screen_point(point, height)
	var axis := _axis(view, point, fighter.facing, height)
	var scale := view.screen_scale(point)
	for lane: int in LANES:
		var weight := float(absi(lane))
		var appear := smoothstep(weight * 0.14, weight * 0.14 + 0.42, progress)
		var position := center + (axis.orthogonal() * (lane * 20.0) - axis * weight * 13.0) * scale
		position += (axis.orthogonal() * sin(progress * TAU + lane) * 11.0 - axis * 11.0) * scale * (1.0 - appear)
		var direction := axis.rotated(float(lane) * lerpf(0.42, 0.07, progress))
		var size := Vector2(42.0, 32.0) * scale * lerpf(0.35, 1.0, appear)
		_draw_leaf(canvas, position, direction, size, lane == 0, appear)
		if appear > 0.05:
			var glow := sin(appear * PI)
			canvas.draw_line(position - direction * 10.0 * scale, position + direction * 17.0 * scale,
				Color(PALE, glow * 0.65), maxf(1.0, 2.8 * scale), true)


static func draw_flight(canvas: CanvasItem, view: Arena, shot: Dictionary, age: int) -> void:
	var path: ProjectilePath = shot.path
	var target: Fighter = shot.target
	var separation := smoothstep(0.0, 130.0, path.length)
	var convergence := smoothstep(0.0, 185.0, Vector2(shot.position).distance_to(target.position))
	for lane: int in LANES:
		var weight := float(absi(lane))
		var gap := weight * lerpf(8.0, 31.0, convergence) * separation
		var sample := path.sample(maxf(0.0, path.length - gap))
		var lift := float(sample.height) + LIFT + float(lane) * 2.0
		var axis := _axis(view, sample.point, sample.direction, lift)
		var scale := view.screen_scale(sample.point)
		var spread := float(lane) * lerpf(8.0, 27.0, convergence) * lerpf(0.60, 1.0, separation)
		var roll := 0.84 + 0.16 * cos(float(age) * 0.59 + lane * 1.85)
		var center := view.screen_point(sample.point, lift) + axis.orthogonal() * spread * scale
		var size := Vector2(48.0 - weight * 5.0, 34.0 * roll) * scale
		_draw_blade(canvas, center, axis.rotated(lane * 0.035), size, scale, lane == 0)


static func draw_held(canvas: CanvasItem, center: Vector2, axis: Vector2, scale: float, age: int) -> void:
	var squeeze := 0.5 + 0.5 * sin(float(age) * 0.42)
	for lane: int in LANES:
		var weight := float(absi(lane))
		var direction := axis.rotated(lane * lerpf(0.16, 0.07, squeeze))
		var position := center + (axis.orthogonal() * lane * lerpf(21.0, 12.0, squeeze)
			- axis * weight * lerpf(21.0, 12.0, squeeze)) * scale
		_draw_blade(canvas, position, direction, Vector2(43.0 - weight * 3.0, 28.0) * scale, scale, lane == 0)


static func draw_impact(canvas: CanvasItem, view: Arena, burst: Dictionary) -> void:
	var age := int(burst.max) - int(burst.left)
	var phase := float(age) / float(burst.max)
	var point: Vector2 = burst.position
	var height := float(burst.height) + LIFT
	var center := view.screen_point(point, height)
	var axis := _axis(view, point, burst.direction, height)
	var scale := view.screen_scale(point)
	if burst.kind == "magical_leaf_impact" and age < 8:
		var flash := 1.0 - float(age) / 8.0
		for side: float in [-1.0, 1.0]:
			var slash := axis.rotated(side * 0.69)
			var offset := slash * (35.0 + float(age) * 4.5) * scale
			var edge := slash.orthogonal() * (5.0 + flash * 4.0) * scale
			canvas.draw_colored_polygon(PackedVector2Array([center - offset, center + edge, center + offset,
				center - edge * 0.38]), Color(PALE, flash * 0.89))
	for i in range(9):
		var lane := float(i % 5 - 2)
		var ray := axis.rotated(lane * 0.49 + (0.14 if i >= 5 else -0.12))
		var distance := (9.0 + phase * float(65 + i % 4 * 15)) * scale
		var direction := ray.rotated(phase * (1.0 + float(i % 3)))
		var size := Vector2(15.0, 10.0) * scale * (1.0 - phase * 0.4)
		_draw_leaf(canvas, center + ray * distance, direction, size, i % 3 == 0, (1.0 - phase) * 0.88)


static func _draw_blade(canvas: CanvasItem, center: Vector2, axis: Vector2, size: Vector2,
		scale: float, bright: bool) -> void:
	var tail := center - axis * size.x * 1.35
	var edge := axis.orthogonal() * size.y * 0.23
	canvas.draw_colored_polygon(PackedVector2Array([tail, center + edge, center + axis * size.x * 0.37,
		center - edge]), Color(GLOW, 0.43 if bright else 0.28))
	_draw_leaf(canvas, center, axis, size, bright, 1.0)
	canvas.draw_line(center + axis * size.x * 0.21, center + axis * size.x * 0.47,
		Color(PALE, 0.89), maxf(1.0, 2.3 * scale), true)


static func _draw_leaf(canvas: CanvasItem, center: Vector2, axis: Vector2, size: Vector2,
		bright: bool, opacity: float) -> void:
	if opacity <= 0.0:
		return
	var region := LEAF_REGION
	if bright:
		region.position.x += 128.0
	canvas.draw_set_transform(center, axis.angle() + PI * 0.25)
	canvas.draw_texture_rect_region(LEAVES, Rect2(-size * 0.5, size), region, Color(Color.WHITE, opacity), false, true)
	canvas.draw_set_transform(Vector2.ZERO)


static func _axis(view: Arena, point: Vector2, direction: Vector2, height: float) -> Vector2:
	var axis := view.screen_point(point, height).direction_to(view.screen_point(point + direction * 48.0, height))
	return Vector2.RIGHT if axis.is_zero_approx() else axis

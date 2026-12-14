extends RefCounted

const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const AuraSphereEffect = preload("res://scenes/playtest/aura_sphere_effect.gd")
const ProjectilePath = preload("res://scenes/playtest/projectile_path.gd")
const IMPACT_FRAMES := 12
const FADE_FRAMES := 6
const HEIGHT := AuraSphereEffect.LIFT
const RADIUS := AuraSphereEffect.RADIUS
const OUTLINE := Color("#143925")
const SHELL := Color("#288850")
const LEAF := Color("#8be54e")
const CORE := Color("#d9ff9a")
const FLASH := Color("#ffffe8")


static func draw_charge(canvas: CanvasItem, view: Arena, muzzle: Vector2, height: float, age: int, progress: float) -> void:
	var center := view.screen_point(muzzle, HEIGHT + height)
	var scale := view.screen_scale(muzzle)
	var gathered := smoothstep(0.0, 1.0, progress)
	var opacity := smoothstep(0.0, 0.22, progress) * (1.0 - smoothstep(0.73, 1.0, progress))
	for index in range(6):
		var offset := float(index) / 6.0
		var angle := offset * TAU + float(age) * 0.20
		var orbit := lerpf(RADIUS * (1.62 + 0.46 * offset), RADIUS * 0.64, gathered)
		var point := center + Vector2.from_angle(angle) * orbit * scale
		var size := lerpf(3.7, 8.0, offset) * scale
		_draw_leaf(canvas, point, angle + 2.2, size, Color(LEAF.lerp(CORE, offset), opacity))

	var radius := AuraSphereEffect.charge_radius(progress) * scale
	_draw_orb(canvas, center, radius, float(age) * 0.17, lerpf(0.40, 1.0, gathered))


static func draw_flight(canvas: CanvasItem, view: Arena, effect: Dictionary, age: int) -> void:
	var position := AuraSphereEffect.flight_point(effect, float(age))
	var direction: Vector2 = effect.direction
	var lift := HEIGHT + float(effect.height)
	var center := view.screen_point(position, lift)
	var scale := view.screen_scale(position)
	var angle := (view.screen_point(position + direction * 48.0, lift) - center).angle()
	var path: ProjectilePath = effect.path
	for index in range(3):
		var gap := RADIUS + 18.0 + 25.0 * float(index)
		if path.length < gap:
			break
		var fade := 1.0 - float(index) * 0.25
		var drift := sin(float(age) * 0.64 + index * 2.4) * (4.0 + 3.0 * index)
		var sample := path.sample(path.length - gap)
		var point := view.screen_point(Vector2(sample.point) + Vector2(sample.direction).orthogonal() * drift,
			HEIGHT + float(sample.height))
		_draw_leaf(canvas, point, angle + drift * 0.08, 8.0 * fade * scale, Color(LEAF, fade * 0.8))

	_draw_orb(canvas, center, AuraSphereEffect.flight_radius(float(age)) * scale, float(age) * 0.24, 1.0)


static func draw_impact(canvas: CanvasItem, center: Vector2, angle: float, scale: float, age: int) -> void:
	var progress := float(age) / float(IMPACT_FRAMES)
	var spread := 1.0 - (1.0 - progress) ** 2.0
	var fade := (1.0 - progress) ** 1.4
	var flash := maxf(0.0, 1.0 - float(age) / 4.0)
	if flash > 0.0:
		canvas.draw_circle(center, (RADIUS + 18.0 * spread) * scale, Color(LEAF, flash * 0.34), true, -1.0, true)
		_draw_leaf(canvas, center, angle, (45.0 + 17.0 * spread) * scale, Color(FLASH, flash))
		_draw_leaf(canvas, center, angle + PI * 0.5, 31.0 * scale, Color(FLASH, flash * 0.85))

	for index in range(6):
		var offset := float(index) / 5.0
		var ray := Vector2.from_angle(angle + lerpf(-1.65, 1.65, offset))
		var travel := 18.0 + spread * (72.0 + 29.0 * sin(offset * PI))
		var point := center + (ray * travel + Vector2.UP * spread * (5.0 + 8.0 * offset)) * scale
		var size := lerpf(12.0 - 3.0 * absf(0.5 - offset), 3.0, progress) * scale
		var spin := float(age) * (0.2 if index % 2 == 0 else -0.2)
		var tint := LEAF.lerp(CORE, 0.28 + offset * 0.48)
		_draw_leaf(canvas, point, ray.angle() + spin, size, Color(tint, fade))


static func draw_fade(canvas: CanvasItem, center: Vector2, scale: float, age: int) -> void:
	var progress := float(age + 1) / float(FADE_FRAMES)
	_draw_orb(canvas, center, RADIUS * lerpf(1.0, 0.25, progress) * scale, float(age) * 0.24, 1.0 - progress)


static func draw_held(canvas: CanvasItem, center: Vector2, scale: float, age: float) -> void:
	_draw_orb(canvas, center, AuraSphereEffect.HELD_RADIUS * scale, age * 0.21, 1.0)


static func _draw_orb(canvas: CanvasItem, center: Vector2, radius: float, spin: float, opacity: float) -> void:
	canvas.draw_set_transform(center)
	canvas.draw_circle(Vector2.ZERO, radius * 1.29, Color(LEAF, opacity * 0.12), true, -1.0, true)
	canvas.draw_circle(Vector2.ZERO, radius * 1.12, Color(LEAF, opacity * 0.28), true, -1.0, true)
	canvas.draw_circle(Vector2.ZERO, radius, Color(OUTLINE, opacity), true, -1.0, true)
	canvas.draw_circle(Vector2.ZERO, radius * 0.85, Color(SHELL, opacity), true, -1.0, true)
	canvas.draw_circle(Vector2(-0.13, -0.14) * radius, radius * 0.53, Color(LEAF, opacity * 0.88), true, -1.0, true)
	for index in range(3):
		var vein := Vector2.from_angle(spin + float(index) * TAU / 3.0)
		var fork := (vein * 0.55 + vein.orthogonal() * 0.08) * radius
		var tip := (vein * 0.83 - vein.orthogonal() * 0.03) * radius
		canvas.draw_polyline(PackedVector2Array([vein * radius * 0.24, fork, tip]),
			Color(CORE, opacity * 0.78), maxf(1.0, radius * 0.083), true)
		canvas.draw_line(fork, (vein * 0.6 + vein.orthogonal() * 0.26) * radius,
			Color(LEAF, opacity), maxf(1.0, radius * 0.065), true)

	canvas.draw_circle(Vector2(-0.10, -0.12) * radius, radius * 0.31, Color(CORE, opacity), true, -1.0, true)
	canvas.draw_circle(Vector2(-0.18, -0.20) * radius, radius * 0.17, Color(FLASH, opacity), true, -1.0, true)
	canvas.draw_set_transform(Vector2.ZERO)


static func _draw_leaf(canvas: CanvasItem, center: Vector2, angle: float, size: float, color: Color) -> void:
	var front := Vector2.from_angle(angle) * size
	var side := front.orthogonal()
	canvas.draw_colored_polygon(PackedVector2Array([center + front, center + side * 0.40,
		center - front * 0.78, center - side * 0.29]), color)

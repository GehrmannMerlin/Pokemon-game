extends RefCounted
## Draws event-driven new status effects in the existing arena's world-space effects viewport.
## Each callback expects *seconds* (ages come from battle time, not wall-clock).
## Ground effects use world positions. Optional view_scale > 0 enables the screen-space
## variants: pass the coordinates from ArenaPerspective.screen_point() and its screen_scale().

const Arena = preload("res://scenes/playtest/arena_art.gd")
const HEAL_RING = preload("res://assets/art/status_moves/heal_prism_ring.png")
const HEAL_CORE = preload("res://assets/art/status_moves/heal_cast_core.png")
const HEAL_RECEIPT = preload("res://assets/art/status_moves/heal_received.png")
const AQUA_BACK = preload("res://assets/art/status_moves/aqua_ribbon_back.png")
const AQUA_FRONT = preload("res://assets/art/status_moves/aqua_ribbon_front.png")
const AQUA_DROP = preload("res://assets/art/status_moves/aqua_heal_droplet.png")
const ROOST_RING = preload("res://assets/art/status_moves/roost_landing_ring.png")
const ROOST_LONG = preload("res://assets/art/status_moves/roost_feather_long.png")
const ROOST_DOWN = preload("res://assets/art/status_moves/roost_feather_down.png")
const ROOST_GLINT = preload("res://assets/art/status_moves/roost_heal_glint.png")
const SCREEN = preload("res://assets/art/status_moves/light_screen_prism.png")
const SCREEN_HIT = preload("res://assets/art/status_moves/light_screen_special_hit.png")
const SCREEN_BREAK = preload("res://assets/art/status_moves/light_screen_break_shards.png")
const PROTECT = preload("res://assets/art/status_moves/protect_hex_shell.png")
const PROTECT_HIT = preload("res://assets/art/status_moves/protect_guard_glint.png")
const PROTECT_FRAGMENT = preload("res://assets/art/status_moves/protect_guard_fragments.png")

# One full-strength wave reaches exactly the battle's treatment radius. Echoes also reach it,
# then disappear rather than expanding past the hit zone. Display bounds are clipped in world space.
static func wave_geometry(origin: Vector2, radius: float, age: float) -> Array[Dictionary]:
	var rings: Array[Dictionary] = []
	if radius <= 0.0:
		return rings
	for i in 3:
		var t := age - i * 0.085
		if t <= 0.0 or t >= 0.59:
			continue
		var radial := radius * (0.045 + 0.955 * smoothstep(0.0, 0.44, t))
		var opacity := smoothstep(0.0, 0.085, t) * (1.0 - smoothstep(0.43, 0.59, t))
		var window := _clipped_square(origin, radial, 338.0, HEAL_RING.get_size())
		if not window.is_empty():
			window.alpha = opacity * (1.0 - i * 0.20)
			rings.append(window)
	return rings


static func _clipped_square(origin: Vector2, radius: float, native_radius: float,
		texture_size: Vector2) -> Dictionary:
	var px_world := radius / native_radius
	var world_size := texture_size * px_world
	var world := Rect2(origin - world_size * 0.5, world_size)
	var visible := world.intersection(Arena.FLOOR)
	if not visible.has_area():
		return {}
	return {"dest": visible, "src": Rect2((visible.position - world.position) / px_world,
		visible.size / px_world)}


static func draw_heal_wave(c: CanvasItem, origin: Vector2, radius: float, age: float) -> void:
	for ring: Dictionary in wave_geometry(origin, radius, age):
		c.draw_texture_rect_region(HEAL_RING, ring.dest, ring.src, Color(1, 1, 1, ring.alpha))
	if age >= 0.0 and age < 0.45:
		var t := age / 0.45
		_draw(c, HEAL_CORE, origin, Vector2(64, 64), Vector2.ONE * (0.75 + t * 0.65),
			sin(PI * (0.15 + t * 0.85)), t * 0.38)


static func draw_heal_received(c: CanvasItem, position: Vector2, age: float, view_scale := 0.0) -> void:
	if age < 0.0 or age >= 0.56:
		return
	var t := age / 0.56
	var rise := _lift(20.0 * t, view_scale)
	_draw(c, HEAL_RECEIPT, position - rise, Vector2(64, 64), Vector2.ONE * lerpf(0.36, 1.0, t),
		_flicker(t), -0.11 + t * 0.39, view_scale)
	for i in 5:
		var heading := Vector2.from_angle(i * TAU / 5.0 + 0.3)
		_draw(c, HEAL_RECEIPT, position - rise + heading * lerpf(13.0, 40.0, t) * _factor(view_scale), Vector2(64, 64),
			Vector2.ONE * (0.16 + 0.09 * sin(i * 1.8)), _flicker(t) * 0.68, i * 0.3, view_scale)


static func draw_aqua(c: CanvasItem, position: Vector2, sprite_scale: float, age: float, front: bool,
		view_scale := 0.0) -> void:
	if age < 0.0 or age >= 12.0:
		return
	var opening := smoothstep(0.0, 0.29, age)
	var collapse := 1.0 - smoothstep(11.72, 12.0, age)
	var live := opening * collapse
	var hover := _lift(sprite_scale * (20.0 + 2.4 * sin(age * 4.3)), view_scale)
	var swell := (0.15 + 0.025 * sin(age * 3.8)) * sprite_scale * (0.72 + live * 0.28)
	var tilt := 0.12 * sin(age * 3.2)
	var spin := 0.91 + 0.09 * sin(age * 5.5 + (0.0 if front else PI))
	var tex: Texture2D = AQUA_FRONT if front else AQUA_BACK
	_draw(c, tex, position - hover, Vector2(256, 192), Vector2.ONE * swell,
		live * spin * (0.96 if front else 0.75), tilt, view_scale)
	for i in 3:
		var orbit := fposmod(age * 3.25 + i * TAU / 3.0, TAU)
		if (sin(orbit) > 0.0) != front:
			continue
		var offset := Vector2(cos(orbit) * 213.0, sin(orbit) * 102.0) * swell * _factor(view_scale)
		offset = Vector2(offset.x + offset.y * 0.30, offset.y - offset.x * 0.22).rotated(tilt)
		_draw(c, AQUA_DROP, position - hover + offset, Vector2(40, 40), Vector2.ONE * 0.14 * sprite_scale,
			live * (0.58 if front else 0.38), orbit - PI * 0.5, view_scale)


static func draw_aqua_received(c: CanvasItem, position: Vector2, age: float, view_scale := 0.0) -> void:
	if age < 0.0 or age >= 0.44:
		return
	var t := age / 0.44
	for i in 6:
		var dir := Vector2.from_angle(i * TAU / 6.0 + 0.61)
		var p := position + dir * lerpf(60.0, 4.0, smoothstep(0.0, 1.0, t)) * _factor(view_scale) - _lift(19.0 * t, view_scale)
		_draw(c, AQUA_DROP, p, Vector2(40, 40), Vector2.ONE * (0.23 + t * 0.14), _flicker(t), dir.angle() + PI * 0.5, view_scale)


static func draw_roost_landing(c: CanvasItem, origin: Vector2, age: float) -> void:
	if age < 0.0 or age >= 0.51:
		return
	var t := age / 0.51
	var dst := _clipped_square(origin, lerpf(16.0, 89.0, smoothstep(0.0, 1.0, t)), 146.0, ROOST_RING.get_size())
	if not dst.is_empty():
		c.draw_texture_rect_region(ROOST_RING, dst.dest, dst.src, Color(1, 1, 1, _flicker(t) * 0.66))


static func draw_roost(c: CanvasItem, position: Vector2, age: float, completed: bool,
		view_scale := 0.0) -> void:
	if age < 0.0:
		return
	if completed:
		if age < 0.49:
			var t := age / 0.49
			_draw(c, ROOST_GLINT, position - _lift(16.0 + age * 46.0, view_scale), Vector2(64, 64),
				Vector2.ONE * (0.63 + t * 0.29), _flicker(t), t * 0.5, view_scale)
		return
	if age >= 0.77:
		return
	var t := age / 0.77
	for i in 9:
		var phase := i * TAU / 9.0 + 0.35
		var drift := Vector2.from_angle(phase) * lerpf(10.0, 68.0, t)
		drift.x += 11.0 * sin(t * 7.4 + i) * t
		drift.y *= 0.62
		var lift := 49.0 * sin((0.14 + 0.86 * t) * PI) * (0.63 + 0.37 * sin(i * 3.17 + 0.7))
		var tex: Texture2D = ROOST_DOWN if i % 2 == 0 else ROOST_LONG
		_draw(c, tex, position + drift * _factor(view_scale) - _lift(lift, view_scale), Vector2(53, 202),
			Vector2.ONE * (0.12 + 0.035 * sin(i * 2.1)), _flicker(t), phase * 0.69 + t * 2.8, view_scale)


static func draw_light_screen(c: CanvasItem, position: Vector2, direction: Vector2,
		age: float, hit_age := -1.0, broken := false, view_scale := 0.0, lifetime := 50.0) -> void:
	var normal := direction.normalized() if direction.length_squared() > 0.001 else Vector2.RIGHT
	var pane := position + normal * 35.0 * _factor(view_scale) - _lift(3.0, view_scale)
	var angle := -0.09 + normal.x * 0.20
	if not broken and age >= 0.0 and age < lifetime:
		var buildup := smoothstep(0.0, 0.22, age)
		var glow := lerpf(0.93, 0.24, smoothstep(0.23, 1.05, age)) * buildup
		var hit := 0.0
		if hit_age >= 0.0:
			hit = _flicker(clampf(hit_age / 0.39, 0.0, 1.0))
		var opacity := (1.0 - smoothstep(lifetime - 0.40, lifetime, age)) * maxf(glow, hit * 0.97)
		var x_scale := (0.24 + absf(normal.y) * 0.10) * (0.70 + 0.30 * buildup)
		_draw(c, SCREEN, pane, Vector2(224, 336), Vector2(x_scale, 0.28 * (0.72 + 0.28 * buildup)),
			opacity, angle, view_scale)
		if hit > 0.0:
			_draw(c, SCREEN_HIT, pane - _lift(40.0, view_scale), Vector2(80, 80),
				Vector2.ONE * lerpf(0.35, 0.78, hit_age / 0.39), hit, angle, view_scale)
	if broken and hit_age >= 0.0 and hit_age < 0.50:
		var t := hit_age / 0.50
		var away := pane - _lift(34.0, view_scale) + normal * lerpf(0.0, 50.0, t) * _factor(view_scale)
		_draw(c, SCREEN_BREAK, away, Vector2(60, 128), Vector2.ONE * lerpf(0.42, 0.71, t),
			1.0 - t, normal.angle(), view_scale)


## On guard hits, direction points from the defender toward the part of the shield being struck.
static func draw_protect(c: CanvasItem, position: Vector2, alpha: float,
		hit_age := -1.0, direction := Vector2.RIGHT, view_scale := 0.0) -> void:
	var opacity := clampf(alpha, 0.0, 1.0)
	var strength := 0.0
	if hit_age >= 0.0:
		strength = _flicker(clampf(hit_age / 0.32, 0.0, 1.0))
	if opacity > 0.0:
		var open := lerpf(0.70, 1.0, smoothstep(0.0, 1.0, opacity))
		_draw(c, PROTECT, position + Vector2(0, 5) * _factor(view_scale), Vector2(256, 350),
			Vector2(0.31, 0.31) * open, opacity * (0.80 + strength * 0.20), 0.0, view_scale)
	if strength > 0.0:
		var normal := direction.normalized() if direction.length_squared() > 0.001 else Vector2.RIGHT
		var t := hit_age / 0.32
		var point := position + normal * 56.0 * _factor(view_scale) - _lift(43.0, view_scale)
		_draw(c, PROTECT_HIT, point, Vector2(80, 80), Vector2.ONE * lerpf(0.43, 0.98, t),
			strength, normal.angle(), view_scale)
		_draw(c, PROTECT_FRAGMENT, point + normal * t * 37.0 * _factor(view_scale), Vector2(60, 128),
			Vector2.ONE * (0.37 + t * 0.3), strength * 0.87, normal.angle(), view_scale)


static func _flicker(t: float) -> float:
	return smoothstep(0.0, 0.10, t) * (1.0 - smoothstep(0.31, 1.0, t))


static func _draw(c: CanvasItem, tex: Texture2D, point: Vector2, anchor: Vector2,
		scale: Vector2, opacity: float, angle := 0.0, view_scale := 0.0) -> void:
	if opacity <= 0.002:
		return
	var projected := scale * view_scale if view_scale > 0.0 else scale / Arena.GROUND_PROJECTION
	c.draw_set_transform(point, angle, projected)
	c.draw_texture(tex, -anchor, Color(1, 1, 1, clampf(opacity, 0.0, 1.0)))
	c.draw_set_transform(Vector2.ZERO)


static func _factor(view_scale: float) -> float:
	return view_scale if view_scale > 0.0 else 1.0


static func _lift(amount: float, view_scale: float) -> Vector2:
	return Vector2.DOWN * amount * view_scale if view_scale > 0.0 else Arena.visual_lift(amount)


# Integration conveniences for the arena's screen-level layer. Position is gameplay world-space.
static func draw_aqua_screen(c: CanvasItem, view, position: Vector2, height: float,
		sprite_scale: float, age: float) -> void:
	draw_aqua(c, view.screen_point(position, height), sprite_scale, age, true, view.screen_scale(position))


static func draw_light_screen_screen(c: CanvasItem, view, position: Vector2, height: float,
		direction: Vector2, age: float, hit_age := -1.0, broken := false, lifetime := 50.0) -> void:
	draw_light_screen(c, view.screen_point(position, height), _project_direction(view, position, height, direction),
		age, hit_age, broken, view.screen_scale(position), lifetime)


static func draw_protect_screen(c: CanvasItem, view, position: Vector2, height: float,
		alpha: float, hit_age := -1.0, direction := Vector2.RIGHT) -> void:
	draw_protect(c, view.screen_point(position, height), alpha, hit_age,
		_project_direction(view, position, height, direction), view.screen_scale(position))


static func draw_support_receipt(c: CanvasItem, view, position: Vector2, height: float,
		kind: String, age: float) -> void:
	var point: Vector2 = view.screen_point(position, height)
	var view_scale: float = view.screen_scale(position)
	match kind:
		"heal_received":
			draw_heal_received(c, point, age, view_scale)
		"aqua_received":
			draw_aqua_received(c, point, age, view_scale)
		"roost_heal":
			draw_roost(c, point, age, true, view_scale)
		"roost_landing":
			draw_roost(c, point, age, false, view_scale)


static func _project_direction(view, position: Vector2, height: float, direction: Vector2) -> Vector2:
	if direction.length_squared() <= 0.001:
		return Vector2.RIGHT
	var start: Vector2 = view.screen_point(position, height)
	var ahead: Vector2 = view.screen_point(position + direction * 32.0, height)
	return (ahead - start).normalized()

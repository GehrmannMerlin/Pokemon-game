extends RefCounted

const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const FLAMES = preload("res://assets/pokemon/vfx/blaze-kick-flames.png")
const CELL := Vector2(112, 112)
const SWEEP_FRAMES := 17
const IMPACT_FRAMES := 24
const WAKE_FRAMES := 11
const SCARLET := Color("#f14121")
const ORANGE := Color("#ff9438")
const GOLD := Color("#ffda72")
const WHITE := Color("#ffefbc")


static func draw_charge(canvas: CanvasItem, view: Arena, fighter: Fighter, frame: int) -> void:
	var until_kick := float(fighter.lock_dash_strike_frame - frame)
	var ready := 1.0 - smoothstep(0.0, 12.0, until_kick)
	var ground := fighter.position
	var scale := view.screen_scale(ground) * fighter.sprite_scale
	var foot := fighter.facing * lerpf(18.0, 29.0, ready) * fighter.sprite_scale
	var point := view.screen_point(ground + foot, fighter.height + lerpf(19.0, 46.0, ready) * fighter.sprite_scale)
	var size := Vector2(48.0, 66.0) * scale * lerpf(0.46, 1.0, ready)
	draw_flame(canvas, point + Vector2.UP * size.y * 0.14, size, fighter.facing.x * 0.34,
		floori(float(frame) / 2.0), lerpf(0.40, 0.98, ready))
	canvas.draw_circle(point, (3.0 + ready * 4.0) * scale, Color(GOLD, ready * 0.73), true, -1.0, true)
	for index in range(3):
		var time := fposmod(float(frame) * 0.19 + float(index) * 0.33, 1.0)
		var drift := Vector2(sin(float(index) * 2.21) * 13.0, -time * 21.0) * scale
		canvas.draw_circle(point + drift, (2.1 + ready * 1.9) * scale, Color(GOLD, (1.0 - time) * ready),
			true, -1.0, true)


static func draw(canvas: CanvasItem, view: Arena, burst: Dictionary) -> void:
	var age := float(burst.max) - float(burst.left)
	var origin: Vector2 = burst.position
	var heading: Vector2 = burst.direction
	var height: float = burst.height
	match burst.kind:
		"blaze_kick_wake":
			_draw_wake(canvas, view, origin, heading, age)
		"blaze_kick_sweep":
			_draw_sweep(canvas, view, origin, heading, height, age)
		"blaze_kick_impact":
			_draw_impact(canvas, view, origin, heading, height, age)


static func _draw_wake(canvas: CanvasItem, view: Arena, origin: Vector2, heading: Vector2, age: float) -> void:
	var alpha := 1.0 - smoothstep(1.0, WAKE_FRAMES, age)
	var scale := view.screen_scale(origin)
	var side := heading.orthogonal()
	for index in range(4):
		var seed := origin.x * 0.083 + origin.y * 0.043 + float(index) * 5.7
		var spread := (_noise(seed) - 0.5) * (19.0 + age * 2.5)
		var point := origin - heading * (5.0 + age * lerpf(1.6, 3.7, _noise(seed + 3.0))) + side * spread
		var lift := sin(age / WAKE_FRAMES * PI) * lerpf(5.0, 18.0, _noise(seed + 7.0))
		var tip := view.screen_point(point, 4.0 + lift)
		var end := view.screen_point(point - heading * (13.0 + 10.0 * alpha), 3.0 + lift * 0.86)
		canvas.draw_line(tip, end, Color(SCARLET, alpha * 0.54), 6.0 * scale * alpha, true)
		canvas.draw_line(tip, tip.lerp(end, 0.55), Color(ORANGE, alpha * 0.93), 3.3 * scale * alpha, true)


static func _draw_sweep(canvas: CanvasItem, view: Arena, origin: Vector2, heading: Vector2,
		height: float, age: float) -> void:
	var extension := smoothstep(0.0, 4.0, age + 1.0)
	var fade := 1.0 - smoothstep(4.0, SWEEP_FRAMES, age)
	var scale := view.screen_scale(origin)
	var point := _kick_tip(view, origin, heading, height, 0.0)
	var steps := ceili(extension * 12.0)
	for index in range(1, steps + 1):
		var t := minf(float(index) / 12.0, extension)
		var tip := _kick_tip(view, origin, heading, height, t)
		var angle := point.direction_to(tip).angle() + PI * 0.5
		var width := lerpf(10.0, 30.0, t) * scale * fade
		canvas.draw_line(point, tip, Color(SCARLET, fade * 0.68), width * 1.20, true)
		canvas.draw_line(point, tip, Color(ORANGE, fade * 0.80), width * 0.59, true)
		canvas.draw_line(point, tip, Color(GOLD, fade * 0.92), width * 0.26, true)
		if index % 3 == 0:
			draw_flame(canvas, tip, Vector2(width * 1.64, width * 2.05), angle, index + int(age), fade * 0.82)
		point = tip
	if age <= 7.0:
		_draw_kicking_leg(canvas, view, origin, heading, height, extension, age, scale)
		var size := Vector2(58.0, 72.0) * scale * fade
		var rise := _kick_tip(view, origin, heading, height, extension - 0.04).direction_to(point)
		draw_flame(canvas, point + rise * size.y * 0.24, size, rise.angle() + PI * 0.5, int(age) + 4, fade)


static func _draw_kicking_leg(canvas: CanvasItem, view: Arena, origin: Vector2, heading: Vector2, height: float,
		extension: float, age: float, scale: float) -> void:
	var hip := view.screen_point(origin + heading * 11.0, height + 50.0)
	var ankle := view.screen_point(origin + heading * lerpf(31.0, 77.0, extension), height + lerpf(26.0, 65.0, extension))
	var knee := hip.lerp(ankle, 0.53) + Vector2.UP * lerpf(12.0, 5.0, extension) * scale
	var opacity := 1.0 - smoothstep(4.0, 8.0, age)
	canvas.draw_line(hip, knee, Color("#522c28", opacity), 16.0 * scale, true)
	canvas.draw_line(hip, knee, Color("#cb4b33", opacity), 12.0 * scale, true)
	canvas.draw_line(knee, ankle, Color("#753a29", opacity), 14.0 * scale, true)
	canvas.draw_line(knee, ankle, Color("#ffb658", opacity), 10.0 * scale, true)
	canvas.draw_circle(ankle, 5.5 * scale, Color(WHITE, opacity), true, -1.0, true)


static func _kick_tip(view: Arena, origin: Vector2, heading: Vector2, height: float, t: float) -> Vector2:
	var progress := clampf(t, 0.0, 1.0)
	var reach := lerpf(27.0, 124.0, sin(progress * PI * 0.5))
	var lift := lerpf(12.0, 104.0, progress * progress * (3.0 - 2.0 * progress))
	return view.screen_point(origin + heading * reach, height + lift)


static func _draw_impact(canvas: CanvasItem, view: Arena, origin: Vector2, heading: Vector2,
		height: float, age: float) -> void:
	var scale := view.screen_scale(origin)
	var center := view.screen_point(origin, height + 31.0)
	var attack := center.direction_to(view.screen_point(origin + heading * 80.0, height + 31.0))
	var flash := 1.0 - smoothstep(0.0, 6.0, age)
	if flash > 0.0:
		var side := attack.orthogonal()
		var point := center + attack * (15.0 + age * 9.0) * scale
		var width := (17.0 + age * 4.0) * scale
		canvas.draw_colored_polygon(PackedVector2Array([
			center - attack * width * 0.59, center + side * width,
			point + Vector2.UP * width * 0.49, center - side * width * 0.74,
		]), Color(WHITE, flash * 0.97))
	var bloom := 1.0 - exp(-age * 0.24)
	var fire_alpha := smoothstep(0.0, 3.0, age) * (1.0 - smoothstep(8.0, 20.0, age))
	for index in range(7):
		var seed := float(index) * 7.1
		var scatter := heading.rotated(lerpf(-0.66, 0.66, float(index) / 6.0))
		var point := origin + scatter * (21.0 + lerpf(37.0, 112.0, _noise(seed)) * bloom)
		var lift := height * (1.0 - bloom * 0.42) + lerpf(27.0, 64.0, _noise(seed + 1.1)) * bloom
		var tip := view.screen_point(point, lift)
		var direction := (tip - center + Vector2.UP * 13.0 * scale).angle() + PI * 0.5
		var size := lerpf(56.0, 92.0, _noise(seed + 2.0)) * scale * lerpf(0.8, 1.10, bloom)
		if fire_alpha > 0.0:
			var travel := center.direction_to(tip)
			var across := travel.orthogonal()
			var body := center.lerp(tip, 0.58)
			var width := size * (0.16 + bloom * 0.16)
			canvas.draw_polygon(PackedVector2Array([
				center.lerp(tip, 0.19), body + across * width,
				tip + travel * size * 0.29, body - across * width * 0.72,
			]), PackedColorArray([
				Color(SCARLET, fire_alpha * 0.19), Color(ORANGE, fire_alpha * 0.52),
				Color(SCARLET, fire_alpha * 0.10), Color(SCARLET, fire_alpha * 0.46),
			]))
			draw_flame(canvas, tip, Vector2(size * 0.75, size * 1.25), direction, index + int(age * 0.45), fire_alpha)
	for index in range(16):
		var seed := float(index) * 15.7
		var t := clampf((age - _noise(seed) * 3.0) / lerpf(13.0, 22.0, _noise(seed + 2.0)), 0.0, 1.0)
		var fade := sin(t * PI) * (1.0 - smoothstep(0.63, 1.0, t))
		var scatter := heading.rotated(lerpf(-0.80, 0.80, _noise(seed + 3.0)))
		var point := origin + scatter * (16.0 + t * lerpf(71.0, 173.0, _noise(seed + 4.0)))
		var lift := height * (1.0 - t) + 4.0 * t * (1.0 - t) * lerpf(22.0, 89.0, _noise(seed + 5.0))
		var dot := view.screen_point(point, lift)
		canvas.draw_circle(dot, lerpf(2.0, 6.0, _noise(seed + 6.0)) * scale,
			Color(GOLD.lerp(SCARLET, t), fade), true, -1.0, true)


static func draw_flame(canvas: CanvasItem, center: Vector2, size: Vector2, angle: float, frame: int,
		opacity: float) -> void:
	var index := posmod(frame, 8)
	var region := Rect2(Vector2(float(index % 4), floorf(float(index) / 4.0)) * CELL, CELL)
	canvas.draw_set_transform(center, angle)
	canvas.draw_texture_rect_region(FLAMES, Rect2(-size * 0.5, size), region, Color(1.0, 1.0, 1.0, opacity))
	canvas.draw_set_transform(Vector2.ZERO)


static func _noise(seed: float) -> float:
	return fposmod(sin(seed * 14.31 + 1.77) * 43758.5453, 1.0)

extends RefCounted

const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const CRESCENT = preload("res://assets/pokemon/vfx/x-scissor-cyan-crescent.png")
const WAKE = preload("res://assets/pokemon/vfx/x-scissor-cyan-wake.png")
const CYAN := Color("#62f5ff")
const TRAIL_FRAMES := 13
const IMPACT_FRAMES := 20
const CRESCENT_REGION := Rect2(185, 38, 908, 1203)
const WAKE_REGION := Rect2(30, 252, 2114, 228)


static func draw_trail(canvas: CanvasItem, view: Arena, burst: Dictionary) -> void:
	var start: Vector2 = burst.position
	var direction: Vector2 = burst.direction
	var end := start + direction * float(burst.span)
	var lift := 18.0 + float(burst.height)
	var tail := view.screen_point(start, lift)
	var head := view.screen_point(end, lift)
	var segment := head - tail
	var scale := view.screen_scale(end)
	var fade := pow(float(burst.left) / TRAIL_FRAMES, 1.6)
	canvas.draw_line(tail, head, Color("#0895aa", fade * 0.58), 20.0 * scale * fade, true)
	canvas.draw_line(tail, head, Color(CYAN, fade * 0.72), 5.0 * scale * fade, true)
	var length := segment.length()
	var height := (15.0 + 11.0 * fade) * scale
	canvas.draw_set_transform(tail, segment.angle())
	canvas.draw_texture_rect_region(WAKE, Rect2(Vector2(0.0, -height * 0.5), Vector2(length, height)),
		WAKE_REGION, Color(1.0, 1.0, 1.0, fade))
	canvas.draw_set_transform(Vector2.ZERO)


static func draw_impact(canvas: CanvasItem, view: Arena, burst: Dictionary) -> void:
	var position: Vector2 = burst.position
	var direction: Vector2 = burst.direction
	var lift := 40.0 + float(burst.span)
	var center := view.screen_point(position, lift)
	var ahead := view.screen_point(position + direction * 64.0, lift)
	var angle := (ahead - center).angle()
	var scale := view.screen_scale(position)
	var age := float(int(burst.max) - int(burst.left))
	var expansion := smoothstep(0.0, 4.0, age)
	var fade := 1.0 - smoothstep(5.0, float(IMPACT_FRAMES), age)
	var size := Vector2(108.0, 306.0) * scale * lerpf(0.84, 1.08, expansion)
	var crossing := lerpf(0.68, 0.8, expansion)
	for side: float in [-1.0, 1.0]:
		var pivot := center + Vector2.from_angle(angle).orthogonal() * side * 4.0 * scale
		canvas.draw_set_transform(pivot, angle + side * crossing)
		var opacity := fade * (0.80 if side < 0.0 else 1.0)
		canvas.draw_texture_rect_region(CRESCENT, Rect2(-size * Vector2(0.81, 0.5), size),
			CRESCENT_REGION, Color(1.0, 1.0, 1.0, opacity))
	canvas.draw_set_transform(Vector2.ZERO)

	var flash := 1.0 - smoothstep(0.0, 5.0, age)
	if flash > 0.0:
		canvas.draw_circle(center, 29.0 * scale * flash, Color(CYAN, 0.52 * flash), true, -1.0, true)
		for side: float in [-1.0, 1.0]:
			var ray := Vector2.from_angle(angle + side * crossing) * 35.0 * scale * flash
			canvas.draw_line(center - ray, center + ray, Color("#e9ffff", flash), 4.0 * scale * flash, true)

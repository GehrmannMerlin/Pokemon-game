extends Node2D

const Icons = preload("res://scripts/ui/ui_kit.gd")
const View = preload("res://scenes/playtest/arena_perspective.gd")
const FontArt = preload("res://assets/fonts/fusion-pixel/fusion-pixel-12px-proportional-zh_hans.ttf")
const PORTRAITS := [
	preload("res://assets/ui/portraits/protagonist_male_hd.png"),
	preload("res://assets/ui/portraits/protagonist_female_hd.png"),
]
const ACCENTS := [Color("#ee6757"), Color("#65c4e4")]
const INKS := [Color("#d2513f"), Color("#2f86c4")]
const BANNER_SLIDE := 0.84
const BANNER_HOLD := 1.42
const BANNER_END := 1.78
const FIRST_THROW := 1.83
const FLIGHT_TIME := 0.90
const THROW_GAP := FLIGHT_TIME + 0.65
const DURATION := FIRST_THROW + THROW_GAP + FLIGHT_TIME + 0.55

var clock := 0.0
var trainers: Array[Vector2]
var landings: Array[Vector2]
var world: View
const RECALL := 21
const OPEN := RECALL + 22
const SOLID := OPEN + 14
const READY := SOLID + 6
var swaps: Array[Dictionary] = [{}, {}]


static func release_time(team: int) -> float:
	return FIRST_THROW + team * THROW_GAP + FLIGHT_TIME


func show_frame(time: float) -> void:
	clock = time
	queue_redraw()


func _draw() -> void:
	if clock < 0:
		for team in 2:
			if not swaps[team].is_empty():
				_draw_swap(team, swaps[team])
		return
	var viewport_size := get_viewport_rect().size
	if clock < BANNER_END:
		_draw_banners(viewport_size)
	for team in range(2):
		_draw_send_out(team, viewport_size.y / 640.0)


func _draw_banners(viewport_size: Vector2) -> void:
	var factor := minf(viewport_size.x / 896.0, viewport_size.y / 640.0)
	var pivot := viewport_size * 0.5
	var progress := smoothstep(0.0, BANNER_SLIDE, clock)
	var fade := 1.0 - smoothstep(BANNER_HOLD, BANNER_END, clock)
	draw_rect(Rect2(Vector2.ZERO, viewport_size), Color(0.09, 0.16, 0.24, 0.46 * fade))
	for team in range(2):
		var side := -1.0 if team == 0 else 1.0
		var offscreen := side * viewport_size.x * (1.0 - progress)
		offscreen -= side * viewport_size.x * (1.0 - fade) * 0.27
		var y := pivot.y + side * 76.0 * factor
		var band := Rect2(Vector2(offscreen, y - 71.0 * factor), Vector2(viewport_size.x, 142.0 * factor))
		draw_rect(band, Color(INKS[team], fade))
		for line in range(6):
			var stripe := Rect2(band.position + Vector2(0.0, (13.0 + line * 23.0) * factor),
				Vector2(band.size.x, 1.4 * factor))
			draw_rect(stripe, Color(ACCENTS[team], 0.19 * fade))
		for offset in [0.0, 137.0]:
			draw_rect(Rect2(band.position + Vector2(0, offset * factor),
				Vector2(band.size.x, 5.0 * factor)), Color(ACCENTS[team], fade))
		for step in range(7):
			var x := pivot.x + offscreen + side * (248.0 + step * 18.0) * factor
			draw_rect(Rect2(Vector2(x, y + (step * 11.0 - 42.0) * factor),
				Vector2(48, 7) * factor), Color(ACCENTS[team], 0.5 * fade))
		var portrait: Texture2D = PORTRAITS[team]
		var crop := Rect2(Vector2.ZERO, portrait.get_size() * Vector2(1.0, 0.61))
		var display := Vector2(crop.size.x / crop.size.y, 1.0) * 132.0 * factor
		var portrait_mid := Vector2(pivot.x + side * 103.0 * factor + offscreen, y)
		draw_texture_rect_region(portrait, Rect2(portrait_mid - display * 0.5, display),
			crop, Color(1, 1, 1, fade))
		var label := "玩家" if team == 0 else "对手"
		var label_position := Vector2(pivot.x + offscreen - side * 209.0 * factor - 23.0 * factor, y + 8.0 * factor)
		draw_string(FontArt, label_position, label, HORIZONTAL_ALIGNMENT_LEFT, -1,
			maxi(12, roundi(24.0 * factor)), Color(0.94, 0.97, 1.0, fade))
	if clock >= BANNER_SLIDE:
		var pop := smoothstep(BANNER_SLIDE, BANNER_SLIDE + 0.14, clock)
		var extent := lerpf(27.0, 60.0, pop) * factor
		draw_set_transform(pivot.round(), PI * 0.25)
		draw_rect(Rect2(Vector2(-29, -29) * factor, Vector2(58, 58) * factor),
			Color(0.055, 0.075, 0.12, fade))
		draw_set_transform(Vector2.ZERO)
		_draw_ball(pivot, extent, 0.0, fade)


func _draw_swap(team: int, swap: Dictionary) -> void:
	var age: int = swap.age
	if age < 0:
		return
	var hand := world.screen_point(trainers[team], 52)
	var landing: Vector2 = swap.landing
	if age < RECALL:
		var t := float(age) / RECALL
		var origin := world.screen_point(swap.origin, swap.lift)
		var tip := origin.lerp(hand, smoothstep(0.45, 1.0, t))
		draw_line(hand, tip, Color(1, 0.1, 0.25, 0.4), 6, true)
		draw_line(hand, tip, Color("#ffe5ec"), 1.5, true)
		draw_circle(tip, 7 - 4 * t, Color("#ff8195"))
		_draw_ball(hand, 10, 0, 1)
	elif age < OPEN:
		var t := float(age - RECALL) / (OPEN - RECALL)
		var travel := trainers[team].lerp(landing, t)
		var point := world.screen_point(travel, lerpf(52, 16, t) + sin(PI * t) * 115)
		var tangent := hand.direction_to(world.screen_point(landing, 16))
		draw_line(point - tangent * 16, point, Color(1, 1, 1, 0.65), 2)
		_draw_ball(point, 28 * world.screen_scale(travel), t * TAU, 1)
	else:
		_draw_release(landing, float(age - OPEN) / (READY - OPEN), Color("#79dbff"),
			get_viewport_rect().size.y / 640.0)


func _draw_send_out(team: int, scale_factor: float) -> void:
	var age := clock - FIRST_THROW - team * THROW_GAP
	if age < 0.0 or age > FLIGHT_TIME + 0.43:
		return
	var accent: Color = ACCENTS[team]
	if age < FLIGHT_TIME:
		var progress := age / FLIGHT_TIME
		var travel := trainers[team].lerp(landings[team], progress)
		var baseline := lerpf(49.0, 16.0, progress)
		var arc := sin(progress * PI) * 118.0
		var point := world.screen_point(travel, baseline + arc)
		_draw_ball(point, 28.0 * world.screen_scale(travel), progress * TAU * (1.0 if team == 0 else -1.0), 1.0)
		return
	var burst := (age - FLIGHT_TIME) / 0.43
	_draw_release(landings[team], burst, accent, scale_factor)


func _draw_release(landing: Vector2, burst: float, accent: Color, scale_factor: float) -> void:
	var center := world.screen_point(landing, 16.0).round()
	var fade := 1.0 - burst
	var radius := lerpf(7.0, 41.0, burst) * scale_factor
	draw_arc(center, radius, 0.0, TAU, 26, Color(accent, 0.85 * fade), 2.0, false)
	if burst < 0.25:
		draw_circle(center, (17.0 + 35.0 * burst) * scale_factor, Color(0.93, 0.98, 1.0, fade * 0.85))
	for spark in range(8):
		var point := center + Vector2.from_angle(spark * TAU / 8.0) * (radius + 7.0)
		draw_rect(Rect2(point.round(), Vector2.ONE * maxf(2.0, 4.0 * fade * scale_factor)),
			Color(0.94, 0.98, 1.0, fade))


func _draw_ball(point: Vector2, size: float, angle: float, alpha: float) -> void:
	draw_set_transform(point.round(), angle)
	draw_texture_rect(Icons.pokeball_icon(), Rect2(Vector2.ONE * -size * 0.5, Vector2.ONE * size),
		false, Color(1, 1, 1, alpha))
	draw_set_transform(Vector2.ZERO)

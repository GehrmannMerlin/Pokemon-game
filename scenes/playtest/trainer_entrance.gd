extends Node2D

const Icons = preload("res://scripts/ui/ui_kit.gd")
const View = preload("res://scenes/playtest/arena_perspective.gd")
const Catalog = preload("res://scripts/playtest/trainer_catalog.gd")
const FontArt = preload("res://assets/fonts/fusion-pixel/fusion-pixel-12px-proportional-zh_hans.ttf")
const ACCENTS := [Color("#ee6757"), Color("#65c4e4")]
const INKS := [Color("#302825"), Color("#242729")]

# 统一登场时间轴（秒，左闭右开）。动作段长度 A 由本局敌方素材完整动作帧数决定：
# A = max(帧数 / 10, 0.8)，大吾 11 帧 A=1.10、整套 7.84 秒；长序列不截尾。
const BANNER_SLIDE := 0.84
const BANNER_HOLD := 1.42
const BANNER_END := 1.78
const CAMERA_PUSH_END := 2.08
const ENEMY_HOLD := 0.20
const WHIP_TIME := 0.16
const PLAYER_CLOSEUP := 0.80
const PLAYER_PUSH := 0.24
const PULLBACK_TIME := 0.40
const ARENA_PAUSE := 0.10
const FLIGHT_TIME := 0.90
const THROW_GAP := 1.55
const FINISH_AFTER_RELEASE := 0.55
const DEFAULT_ACTION_DURATION := 1.10
const FIRST_THROW_BASE := 3.74

# 换人时精灵球演出帧计数（60 帧/秒）。与首局登场共用同一图形层。
const RECALL := 21
const OPEN := RECALL + 22
const SOLID := OPEN + 14
const READY := SOLID + 6

var clock := 0.0
var trainers: Array[Vector2]
var landings: Array[Vector2]
var world: View
var swaps: Array[Dictionary] = [{}, {}]
var player_profile: Dictionary = {}
var opponent_profile: Dictionary = {}
var action_duration := DEFAULT_ACTION_DURATION
var total_duration := 7.84


static func action_duration_for(frames: int) -> float:
	return maxf(float(frames) / 10.0, 0.8)


static func first_throw_time(duration := DEFAULT_ACTION_DURATION) -> float:
	return FIRST_THROW_BASE + duration


static func release_time(team: int, duration := DEFAULT_ACTION_DURATION) -> float:
	return first_throw_time(duration) + team * THROW_GAP + FLIGHT_TIME


static func total_duration_for(duration := DEFAULT_ACTION_DURATION) -> float:
	return first_throw_time(duration) + THROW_GAP + FLIGHT_TIME + FINISH_AFTER_RELEASE


static func phase_bounds(duration := DEFAULT_ACTION_DURATION) -> Dictionary:
	var action_end := CAMERA_PUSH_END + duration
	var enemy_hold_end := action_end + ENEMY_HOLD
	var whip_end := enemy_hold_end + WHIP_TIME
	var player_end := whip_end + PLAYER_CLOSEUP
	var pullback_end := player_end + PULLBACK_TIME
	var first_throw := pullback_end + ARENA_PAUSE
	var second_throw := first_throw + THROW_GAP
	return {
		"banner_in": [0.0, BANNER_SLIDE],
		"banner_hold": [BANNER_SLIDE, BANNER_HOLD],
		"banner_out": [BANNER_HOLD, BANNER_END],
		"push_in": [BANNER_END, CAMERA_PUSH_END],
		"action": [CAMERA_PUSH_END, action_end],
		"enemy_hold": [action_end, enemy_hold_end],
		"whip": [enemy_hold_end, whip_end],
		"player_closeup": [whip_end, player_end],
		"pull_back": [player_end, pullback_end],
		"arena_hold": [pullback_end, first_throw],
		"throw_player": [first_throw, first_throw + FLIGHT_TIME],
		"player_burst": [first_throw + FLIGHT_TIME, second_throw],
		"throw_enemy": [second_throw, second_throw + FLIGHT_TIME],
		"enemy_burst": [second_throw + FLIGHT_TIME, total_duration_for(duration)],
	}


static func phase_at(time: float, duration := DEFAULT_ACTION_DURATION) -> String:
	if time < 0.0:
		return "swap"
	var bounds := phase_bounds(duration)
	for name: String in bounds.keys():
		var span: Array = bounds[name]
		if time >= float(span[0]) and time < float(span[1]):
			return name
	return "done"


func configure(player: Dictionary, opponent: Dictionary) -> void:
	player_profile = player if not player.is_empty() else Catalog.player()
	opponent_profile = opponent
	action_duration = float(opponent_profile.get("action_duration", action_duration_for(int(opponent_profile.get("frame_count", 11)))))
	total_duration = total_duration_for(action_duration)


func player_name() -> String:
	return String(player_profile.get("name", "佑树"))


func opponent_name() -> String:
	return String(opponent_profile.get("name", ""))


func first_throw() -> float:
	return first_throw_time(action_duration)


func show_frame(time: float) -> void:
	clock = time
	queue_redraw()


func phase() -> String:
	return phase_at(clock, action_duration)


func enemy_action_frame() -> int:
	var start_at := CAMERA_PUSH_END
	if clock <= start_at:
		return int(opponent_profile.get("action_start", 0))
	var elapsed := clock - start_at
	return Catalog.animation_frame(opponent_profile, elapsed, action_duration)


func _throw_lift(team: int) -> float:
	var profile: Dictionary = player_profile if team == 0 else opponent_profile
	var offset: Vector2 = profile.get("throw_offset", Vector2(0.0, 76.0))
	return offset.y


func _profile_for(team: int) -> Dictionary:
	return player_profile if team == 0 else opponent_profile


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
	draw_rect(Rect2(Vector2.ZERO, viewport_size), Color(0.08, 0.08, 0.07, 0.50 * fade))
	for team in range(2):
		var side := -1.0 if team == 0 else 1.0
		var offscreen := side * viewport_size.x * (1.0 - progress)
		offscreen -= side * viewport_size.x * (1.0 - fade) * 0.27
		var y := pivot.y + side * 76.0 * factor
		var band := Rect2(Vector2(offscreen, y - 71.0 * factor), Vector2(viewport_size.x, 142.0 * factor))
		draw_rect(band, Color(INKS[team], fade))
		var edge_y := band.end.y if team == 0 else band.position.y
		draw_line(Vector2(band.position.x, edge_y), Vector2(band.end.x, edge_y),
			Color(ACCENTS[team], fade), 2.0 * factor)
		var profile := _profile_for(team)
		var texture := Catalog.banner_texture(profile)
		if texture != null and texture.atlas != null:
			_draw_banner_portrait(texture, Vector2(pivot.x + side * 106.0 * factor + offscreen, y), factor, fade)
		var label := String(profile.get("name", "佑树" if team == 0 else ""))
		var font_size := maxi(12, roundi(24.0 * factor))
		var text_width := FontArt.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var label_center := Vector2(pivot.x - side * 112.0 * factor + offscreen, y)
		var baseline := label_center.y + font_size * 0.36
		draw_string(FontArt, Vector2((label_center.x - text_width * 0.5), baseline).round(), label,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.96, 0.98, 1.0, fade))
	if clock >= BANNER_SLIDE:
		var pop := smoothstep(BANNER_SLIDE, BANNER_SLIDE + 0.14, clock)
		var extent := lerpf(27.0, 60.0, pop) * factor
		draw_set_transform(pivot.round(), PI * 0.25)
		draw_rect(Rect2(Vector2(-29, -29) * factor, Vector2(58, 58) * factor),
			Color(0.055, 0.075, 0.12, fade))
		draw_set_transform(Vector2.ZERO)
		_draw_ball(pivot, extent, 0.0, fade)


func _draw_banner_portrait(texture: Texture2D, center: Vector2, factor: float, fade: float) -> void:
	var source_size := texture.get_size()
	if source_size.x <= 0.0 or source_size.y <= 0.0:
		return
	var scale := minf(108.0 * factor / source_size.y, 136.0 * factor / source_size.x)
	var display := Vector2(roundf(source_size.x * scale), roundf(source_size.y * scale))
	var origin := (center - display * 0.5).round()
	draw_texture_rect(texture, Rect2(origin, display), false, Color(1, 1, 1, fade))


func _draw_swap(team: int, swap: Dictionary) -> void:
	var age: int = swap.age
	if age < 0:
		return
	var hand := world.screen_point(trainers[team], _throw_lift(team))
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
		var point := world.screen_point(travel, lerpf(_throw_lift(team), 16, t) + sin(PI * t) * 115)
		var tangent := hand.direction_to(world.screen_point(landing, 16))
		draw_line(point - tangent * 16, point, Color(1, 1, 1, 0.65), 2)
		_draw_ball(point, 28 * world.screen_scale(travel), t * TAU, 1)
	else:
		_draw_release(landing, float(age - OPEN) / (READY - OPEN), Color("#79dbff"),
			get_viewport_rect().size.y / 640.0)


func _draw_send_out(team: int, scale_factor: float) -> void:
	var age := clock - first_throw() - team * THROW_GAP
	if age < 0.0 or age > FLIGHT_TIME + 0.43:
		return
	var accent: Color = ACCENTS[team]
	if age < FLIGHT_TIME:
		var progress := age / FLIGHT_TIME
		var travel := trainers[team].lerp(landings[team], progress)
		var baseline := lerpf(_throw_lift(team), 16.0, progress)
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

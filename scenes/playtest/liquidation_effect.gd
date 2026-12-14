extends Node2D

const Fighter = preload("res://scenes/playtest/fighter.gd")
const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const WATER_SHELL = preload("res://assets/pokemon/vfx/liquidation-shell.gdshader")
const WAKE_FRAMES := 17
const IMPACT_FRAMES := 30
const WATER_BLUE := Color("#218df0")
const WATER_CYAN := Color("#66dbfc")
const FOAM := Color("#e8fbff")

var _fighter: Fighter
var _view: Arena
var _shell := ColorRect.new()
var _water := ShaderMaterial.new()
var _wake: Array[Vector3] = []
var _frame := 0
var _impact_frame := -1
var _impact_position := Vector2.ZERO
var _impact_direction := Vector2.RIGHT
var _impact_height := 0.0


func _init(fighter: Fighter, view: Arena) -> void:
	_fighter = fighter
	_view = view
	_water.shader = WATER_SHELL
	_shell.material = _water
	_shell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shell.hide()
	add_child(_shell)


func record_motion(origin: Vector2, finish: Vector2, frame: int) -> void:
	if _wake.is_empty() or frame - _wake.back().z > 1.0:
		_wake.append(Vector3(origin.x, origin.y, frame - 1))
	_wake.append(Vector3(finish.x, finish.y, frame))


func strike(target: Fighter, direction: Vector2, frame: int) -> void:
	_impact_frame = frame
	_impact_position = target.position
	_impact_direction = direction
	_impact_height = target.height


func sync(frame: int) -> void:
	_frame = frame
	while not _wake.is_empty() and frame - _wake.front().z >= WAKE_FRAMES:
		_wake.pop_front()
	queue_redraw()

	var strength := _body_strength(frame)
	if strength <= 0.0:
		_shell.hide()
		return
	var ground := _fighter.position
	var size_scale := _view.screen_scale(ground) * _fighter.sprite_scale
	var height := _fighter.height + 33.0 * _fighter.sprite_scale
	var anchor := _view.screen_point(ground, height)
	var heading := anchor.direction_to(_view.screen_point(ground + _fighter.facing * 74.0, height))
	var charging := _fighter.lock_dash_pose == Fighter.LockDashPose.WINDUP
	var radius := Vector2(56.0 if charging else 76.0, 45.0) * size_scale
	radius.y += absf(heading.y) * 10.0 * size_scale
	var compression := 0.0
	if _impact_frame >= 0:
		compression = 1.0 - smoothstep(0.0, 7.0, float(frame - _impact_frame))
	radius *= Vector2(1.0 - compression * 0.62, 1.0 + compression * 0.23)
	var bounds := Vector2.ONE * maxf(radius.x, radius.y) * 3.2
	var center := anchor + heading * (7.0 + compression * 18.0) * size_scale
	_shell.position = center - bounds * 0.5
	_shell.size = bounds
	_water.set_shader_parameter("extent", bounds)
	_water.set_shader_parameter("radii", radius)
	_water.set_shader_parameter("heading", heading)
	_water.set_shader_parameter("age", float(frame) / 60.0)
	_water.set_shader_parameter("power", strength)
	_shell.show()


func _draw() -> void:
	for index in range(1, _wake.size()):
		var earlier := _wake[index - 1]
		var current := _wake[index]
		if current.z - earlier.z > 1.0:
			continue
		var age := float(_frame) - current.z
		var fade := 1.0 - smoothstep(2.0, WAKE_FRAMES, age)
		var ground := Vector2(current.x, current.y)
		var scale := _view.screen_scale(ground)
		var start := _view.screen_point(Vector2(earlier.x, earlier.y), 14.0)
		var finish := _view.screen_point(ground, 14.0)
		var axis := start.direction_to(finish)
		if axis.is_zero_approx():
			continue
		var side := axis.orthogonal()
		var width := (20.0 + age * 2.0) * scale
		var flow_alpha := fade * (1.0 - smoothstep(4.0, 12.0, age))
		_draw_foam_strip(start, finish, side, width, flow_alpha, current.z)
		for branch: float in [-1.0, 1.0]:
			var drift := branch * (1.0 + 0.30 * sin(current.z * 2.37 + branch))
			var spread := side * (width * 1.45 * drift)
			var lift := Vector2.UP * sin(clampf(age / WAKE_FRAMES, 0.0, 1.0) * PI) * 36.0 * scale
			var splash := finish + spread + lift - axis * age * 5.0 * scale
			var length := (9.0 + 16.0 * fade) * scale
			var tail := (spread.normalized() * 0.53 - axis * 0.47).normalized() * length
			draw_line(splash, splash + tail, Color(WATER_CYAN, fade * 0.78), 8.0 * scale * fade, true)
			draw_line(splash + tail * 0.48, splash + tail, Color(FOAM, fade * 0.92), 4.0 * scale * fade, true)
			draw_circle(splash + tail * 1.65 + lift * 0.2, 3.8 * scale * fade, Color(FOAM, fade * 0.80), true, -1.0, true)
	var impact_age := _frame - _impact_frame
	if _impact_frame >= 0 and impact_age < IMPACT_FRAMES:
		_draw_impact(float(impact_age))


func _draw_foam_strip(start: Vector2, finish: Vector2, side: Vector2, width: float, alpha: float, seed: float) -> void:
	draw_line(start, finish, Color(WATER_BLUE, alpha * 0.50), width * 2.2, true)
	for bank: float in [-1.0, 1.0]:
		var offset := side * width * bank * 0.69
		var crest := 0.5 + 0.5 * sin(seed * 2.18 + bank)
		var edge := finish + offset * lerpf(0.8, 1.52, crest)
		draw_colored_polygon(PackedVector2Array([start + offset * 0.68, edge, finish + offset * 0.24]),
			Color(WATER_CYAN, alpha * lerpf(0.36, 0.82, crest)))
		draw_line(start.lerp(finish, crest * 0.48) + offset, edge,
			Color(FOAM, alpha * lerpf(0.35, 0.85, crest)), width * lerpf(0.12, 0.29, crest), true)


func _draw_impact(age: float) -> void:
	var sideways := _impact_direction.orthogonal()
	var scale := _view.screen_scale(_impact_position)
	var flash := 1.0 - smoothstep(0.0, 5.0, age)
	var opening := smoothstep(0.0, 9.0, age)
	var sheet_alpha := smoothstep(0.0, 3.0, age) * (1.0 - smoothstep(8.0, 22.0, age))
	if flash > 0.0:
		var height := _impact_height + 26.0
		var center := _view.screen_point(_impact_position - _impact_direction * 12.0, height)
		var edge := _view.screen_point(_impact_position + sideways * (28.0 + age * 9.0), height)
		var reverse := _view.screen_point(_impact_position - sideways * (28.0 + age * 9.0), height)
		draw_line(center, edge, Color(WATER_CYAN, flash * 0.76), 19.0 * scale * flash, true)
		draw_line(center, reverse, Color(WATER_CYAN, flash * 0.76), 19.0 * scale * flash, true)
		draw_circle(center, (11.0 + age * 1.1) * scale, Color(FOAM, flash * 0.90), true, -1.0, true)
	for bank: float in [-1.0, 1.0]:
		var side := sideways * bank
		if sheet_alpha > 0.0:
			_draw_wave_face(side, bank, age, opening, sheet_alpha, scale)
		for index in range(13):
			_draw_impact_drop(side, bank, age, index, scale)


func _draw_wave_face(side: Vector2, bank: float, age: float, opening: float, alpha: float, scale: float) -> void:
	var base := PackedVector2Array()
	var lip := PackedVector2Array()
	var crest_base := _view.screen_point(_impact_position)
	var projected_forward := crest_base.direction_to(_view.screen_point(_impact_position + _impact_direction * 65.0))
	var wing := crest_base.direction_to(_view.screen_point(_impact_position + side * 155.0 + _impact_direction * 68.0))
	var curl_normal := wing.orthogonal()
	if curl_normal.dot(projected_forward) < 0.0:
		curl_normal = -curl_normal
	for index in range(13):
		var t := float(index) / 12.0
		var arch := sin(t * PI)
		var waterline := _impact_position + side * (12.0 + t * lerpf(53.0, 172.0, opening))
		waterline += _impact_direction * lerpf(-14.0, 98.0, t * t * opening)
		var roll := 6.0 * sin(t * 18.0 + age * 0.9 + bank)
		base.append(_view.screen_point(waterline, _impact_height * (1.0 - t) + 3.0))
		var spread := curl_normal * lerpf(43.0, 87.0, opening)
		var roll_up := (wing * 29.0 + Vector2.UP * 26.0) * opening + curl_normal * roll
		lip.append(base[index] + (spread + roll_up) * scale * arch)
	for index in range(12):
		var a := base[index]
		var b := base[index + 1]
		var c := lip[index + 1]
		var d := lip[index]
		var crest := 0.5 + 0.5 * sin(float(index) * 2.64 + age * 0.57 + bank)
		var deep := Color(WATER_BLUE.darkened(0.18), alpha * 0.82)
		var blue := Color(WATER_CYAN, alpha * lerpf(0.62, 0.93, crest))
		if absf((b - a).cross(c - a)) > 0.01:
			draw_polygon(PackedVector2Array([a, b, c]), PackedColorArray([deep, deep, blue]))
		if absf((c - a).cross(d - a)) > 0.01:
			draw_polygon(PackedVector2Array([a, c, d]), PackedColorArray([deep, blue, blue]))
		if index > 0 and lip[index].distance_squared_to(lip[index + 1]) > 0.01:
			draw_line(lip[index], lip[index + 1], Color(FOAM, alpha * lerpf(0.42, 0.92, crest)),
				scale * lerpf(3.0, 8.0, crest), true)


func _draw_impact_drop(side: Vector2, bank: float, age: float, index: int, scale: float) -> void:
	var seed := float(index) * 17.3 + bank * 5.6
	var life := lerpf(15.0, 24.0, _sample(seed + 3.0))
	var time := age - lerpf(2.0, 7.0, _sample(seed + 8.0))
	if time < 0.0 or time > life + 4.0:
		return
	var t := minf(1.0, time / life)
	var alpha := 1.0 - smoothstep(0.65, 1.0 + 4.0 / life, time / life)
	var lateral := lerpf(68.0, 218.0, _sample(seed + 7.0))
	var forward := lerpf(15.0, 143.0, _sample(seed + 9.0))
	var ground := _impact_position + side * (22.0 + lateral * t) + _impact_direction * (forward * t)
	var height := (1.0 - t) * _impact_height + 4.0 * t * (1.0 - t) * lerpf(43.0, 121.0, _sample(seed))
	var point := _view.screen_point(ground, height)
	var radius := scale * lerpf(4.0, 11.0, _sample(seed + 10.0))
	if t >= 1.0:
		draw_circle(point, radius * (1.0 + 0.23 * (time - life)), Color(WATER_CYAN, alpha * 0.36), true, -1.0, true)
		return
	draw_circle(point, radius, Color(WATER_CYAN, alpha * 0.96), true, -1.0, true)
	draw_circle(point - Vector2.ONE * radius * 0.26, radius * 0.49, Color(FOAM, alpha * 0.88), true, -1.0, true)


func _sample(seed: float) -> float:
	return fposmod(sin(seed * 11.716 + 9.58) * 43758.52, 1.0)


func _body_strength(frame: int) -> float:
	if _fighter.lock_dash_style != "liquidation":
		return 0.0
	match _fighter.lock_dash_pose:
		Fighter.LockDashPose.WINDUP:
			return lerpf(0.15, 0.78, smoothstep(0.0, 9.0, float(frame - _fighter.action_started)))
		Fighter.LockDashPose.DASH:
			return 1.0
		Fighter.LockDashPose.CLOSE:
			return 0.83
		Fighter.LockDashPose.STRIKE:
			if _impact_frame >= _fighter.action_started:
				return 0.85 * (1.0 - smoothstep(1.0, 6.0, float(frame - _impact_frame)))
			return 0.78 * smoothstep(2.0, 9.0, _fighter.attack_flash)
	return 0.0

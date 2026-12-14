extends Node2D

const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const RIFT_SHADER = preload("res://scenes/playtest/metal_claw_rift.gdshader")
const SILVER := Color("#d7e8fd")
const WHITE := Color("#f6fbff")
const STEEL := Color("#6f98cf")
const INK := Color("#17264b")
const TRAIL_FRAMES := 7
const SWING_FRAMES := 6
const IMPACT_FRAMES := 16
const RIFT_SIZE := Vector2(308.0, 196.0)

var _view: Arena
var _fighters: Array[Fighter] = []
var _bursts: Array[Dictionary] = []
var _frame := 0
var _rifts: Array[ColorRect] = []


func sync(view: Arena, fighters: Array[Fighter], bursts: Array[Dictionary], frame: int) -> void:
	_view = view
	_fighters = fighters
	_bursts = bursts
	_frame = frame
	var active := 0
	for burst in bursts:
		if burst.kind not in ["metal_claw_impact", "ghost_rift", "cut_rift"]:
			continue
		if active == _rifts.size():
			var rift := ColorRect.new()
			rift.mouse_filter = Control.MOUSE_FILTER_IGNORE
			rift.show_behind_parent = true
			var material := ShaderMaterial.new()
			material.shader = RIFT_SHADER
			material.set_shader_parameter("rift_extent", RIFT_SIZE)
			rift.material = material
			add_child(rift)
			_rifts.append(rift)
		var rift := _rifts[active]
		var scale := _view.screen_scale(burst.position) * float(burst.span)
		var axis := _sweep_axis(burst.position, burst.height, burst.direction)
		if burst.kind == "cut_rift":
			axis = Vector2.RIGHT
		elif burst.kind == "ghost_rift":
			axis.y = -axis.y
		rift.material.set_shader_parameter("style", 1 if burst.kind == "ghost_rift" else (2 if burst.kind == "cut_rift" else 0))
		rift.size = RIFT_SIZE * scale
		rift.pivot_offset = rift.size * 0.5
		rift.position = _view.screen_point(burst.position, burst.height) - rift.pivot_offset
		rift.rotation = axis.angle()
		rift.material.set_shader_parameter("screen_normal", axis.orthogonal())
		rift.material.set_shader_parameter("pixels_per_unit", scale)
		rift.material.set_shader_parameter("age", float(int(burst.max) - int(burst.left)))
		rift.show()
		active += 1
	for index in range(active, _rifts.size()):
		_rifts[index].hide()
	queue_redraw()


func _draw() -> void:
	if _view == null:
		return
	for burst in _bursts:
		match burst.kind:
			"metal_claw_swing":
				_draw_swing(burst)
			"metal_claw_impact":
				_draw_shards(burst)
	for fighter in _fighters:
		var streak := fighter.metal_claw_dashing()
		_draw_dash_light(fighter, streak)
		if not streak and fighter.action_slot >= 0 and fighter.lock_dash_style in ["metal_claw", "scratch"]:
			_draw_claws(fighter)


func _draw_claws(fighter: Fighter) -> void:
	var phase := fighter.lock_dash_pose
	var reach := 16.0
	var lift := 30.0
	var strength := 0.66
	var glint := 0.0
	match phase:
		Fighter.LockDashPose.WINDUP:
			var age := float(_frame - fighter.action_started)
			strength = 0.1 + 0.70 * smoothstep(0.0, age + fighter.windup_left, age)
			reach = 8.0
			lift = 24.0
		Fighter.LockDashPose.CLOSE:
			var left := float(fighter.lock_dash_strike_frame - _frame)
			var ready := 1.0 - smoothstep(1.0, 12.0, left)
			reach = lerpf(11.0, 19.0, ready)
			lift = lerpf(29.0, 45.0, ready)
			strength = lerpf(0.78, 1.0, ready)
			glint = maxf(smoothstep(9.0, 12.0, left), 1.0 - smoothstep(1.0, 4.5, left))
		_:
			return
	var point := fighter.position + fighter.facing * reach
	var size := fighter.sprite_scale * _view.screen_scale(point)
	if fighter.lock_dash_style == "scratch":
		size *= 0.78
	var hand_height := fighter.height + lift * fighter.sprite_scale
	var hand := _view.screen_point(point, hand_height)
	var heading := hand.direction_to(_view.screen_point(point + fighter.facing * 50.0, hand_height))
	var across := heading.orthogonal()
	for index in range(3):
		var side := float(index) - 1.0
		var light := clampf(strength * 1.35 - index * 0.13, 0.0, 1.0)
		var length := lerpf(9.0, 23.0 - absf(side) * 3.5, light) * size
		var root := hand + across * side * 4.4 * size
		var tip := root + (heading + across * side * 0.11) * length
		var edge := across * 2.15 * size
		draw_line(root, tip, Color(INK, 0.67 * light), maxf(1.0, 6.0 * size), true)
		draw_colored_polygon(PackedVector2Array([root - edge * 0.78, root + edge,
			tip, root + heading * length * 0.44 - edge * 0.45]), Color(STEEL.lerp(WHITE, light), light))
		if glint > 0.0:
			draw_line(tip - heading * 4.0 * size, tip + heading * 3.0 * size, Color(WHITE, glint),
				maxf(1.0, 3.0 * size), true)
	if glint > 0.0:
		var star := hand + heading * 21.0 * size
		draw_circle(star, 14.0 * size, Color(STEEL, glint * 0.31), true, -1.0, true)
		draw_line(star - across * 13.0 * size, star + across * 13.0 * size,
			Color(WHITE, glint * 0.87), maxf(1.0, 2.7 * size), true)


func _draw_dash_light(fighter: Fighter, streak: bool) -> void:
	var points := PackedVector2Array()
	var last: Dictionary = {}
	var lift := fighter.sprite_scale * 25.0
	for burst in _bursts:
		if burst.kind == "metal_claw_trail" and burst.source == fighter:
			points.append(_view.screen_point(burst.position, lift + float(burst.height)))
			last = burst
	if last.is_empty() and not streak:
		return
	var ground := fighter.position if last.is_empty() else (
		Vector2(last.position) + Vector2(last.direction) * float(last.span))
	var height := lift + (fighter.height if last.is_empty() else float(last.height))
	var head := _view.screen_point(ground, height)
	var scale := _view.screen_scale(ground) * fighter.sprite_scale / Fighter.ARENA_SPRITE_SCALE
	var remaining := 1.0 if streak else pow(maxf(0.0, (float(last.left) - 1.0) / TRAIL_FRAMES), 2.5) * 0.62
	points.append(head)
	for index in range(points.size() - 1):
		var taper := float(index + 1) / float(points.size() - 1)
		var alpha := remaining * taper * taper
		var from := points[index]
		var to := points[index + 1]
		if not streak and index == points.size() - 2:
			to = from.lerp(to, 0.63)
		draw_line(from, to, Color(STEEL, alpha * 0.40), maxf(1.0, scale * (15.0 + 15.0 * taper)), true)
		draw_line(from, to, Color(SILVER, alpha * 0.75), maxf(1.0, 12.0 * scale * taper), true)
		draw_line(from, to, Color(WHITE, alpha * 0.93), maxf(1.0, 4.6 * scale * taper), true)
	if not streak:
		return
	var heading := fighter.facing if last.is_empty() else Vector2(last.direction)
	var axis := head.direction_to(_view.screen_point(ground + heading * 48.0, height))
	var across := axis.orthogonal()
	var ramp := smoothstep(0.0, 4.0, float(_frame - fighter.lock_dash_started))
	var length := lerpf(46.0, 62.0, ramp) * scale
	var tip := head + axis * 31.0 * scale
	var tail := head - axis * length
	var flare := across * lerpf(14.0, 17.5, ramp) * scale
	draw_colored_polygon(PackedVector2Array([tail, head - axis * 17.0 * scale + flare,
		tip, head - axis * 17.0 * scale - flare]), Color(STEEL, 0.71))
	draw_colored_polygon(PackedVector2Array([tail.lerp(head, 0.22), head - axis * 9.0 * scale + flare * 0.55,
		tip, head - axis * 9.0 * scale - flare * 0.55]), SILVER)
	draw_line(tail.lerp(head, 0.37), tip, WHITE, maxf(1.0, 7.0 * scale), true)
	draw_circle(head, 16.0 * scale, Color(SILVER, 0.30), true, -1.0, true)


func _draw_swing(burst: Dictionary) -> void:
	var point: Vector2 = burst.position
	var center := _view.screen_point(point, burst.height)
	var axis := _sweep_axis(point, burst.height, burst.direction)
	var across := axis.orthogonal()
	var fade := float(burst.left) / float(SWING_FRAMES)
	var scale := _view.screen_scale(point) * float(burst.span)
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for index in range(13):
		var t := float(index) / 12.0
		var bow := sin(t * PI)
		var middle := center + (axis * lerpf(-47.0, 50.0, t) - across * bow * 20.0) * scale
		outer.append(middle - across * bow * 6.8 * scale)
		inner.append(middle + across * bow * 3.2 * scale)
	var shape := outer.duplicate()
	inner.reverse()
	shape.append_array(inner)
	# Both ends are shared by the two edges, so keep each tip only once.
	shape.remove_at(13)
	shape.remove_at(shape.size() - 1)
	draw_colored_polygon(shape, Color(SILVER, 0.82 * fade * fade))
	draw_polyline(outer, Color(WHITE, fade * fade), maxf(1.0, 2.2 * scale), true)
	var age := float(SWING_FRAMES - int(burst.left))
	var slash := smoothstep(0.0, 3.5, age + 0.6)
	var claw := center + (axis * lerpf(-37.0, 36.0, slash) - across * sin(slash * PI) * 18.0) * scale
	for side: float in [-1.0, 0.0, 1.0]:
		var tip := claw + across * side * 6.0 * scale
		var root := tip - axis * (13.0 - absf(side) * 2.0) * scale
		var edge := across * 2.4 * scale
		draw_colored_polygon(PackedVector2Array([root - edge, root + edge, tip]), Color(WHITE, fade * fade))


func _draw_shards(burst: Dictionary) -> void:
	var point: Vector2 = burst.position
	var center := _view.screen_point(point, burst.height)
	var axis := _sweep_axis(point, burst.height, burst.direction)
	var across := axis.orthogonal()
	var age := float(int(burst.max) - int(burst.left))
	var spread := 1.0 - (1.0 - clampf(age / 13.0, 0.0, 1.0)) ** 2.0
	var opacity := smoothstep(0.0, 2.0, age) * (1.0 - smoothstep(7.0, float(IMPACT_FRAMES) - 1.0, age))
	var scale := _view.screen_scale(point) * float(burst.span)
	for index in range(10):
		var seed := fposmod(float(index) * 0.618, 1.0)
		var side := -1.0 if index % 2 == 0 else 1.0
		var ray := (axis * lerpf(-0.78, 0.92, seed) + across * side * (0.63 + 0.36 * seed)).normalized()
		var distance := lerpf(26.0, 82.0 + 64.0 * seed, spread)
		var tip := center + (ray * distance + axis * 12.0 * spread) * scale
		var tail := ray * lerpf(21.0, 8.0, spread) * scale
		var edge := ray.orthogonal() * (2.5 + 1.9 * seed) * scale
		draw_colored_polygon(PackedVector2Array([tip, tip - tail * 0.48 + edge,
			tip - tail, tip - tail * 0.40 - edge * 0.42]), Color(STEEL.lerp(WHITE, seed), opacity))


func _sweep_axis(point: Vector2, lift: float, direction: Vector2) -> Vector2:
	var start := _view.screen_point(point, lift)
	var end := _view.screen_point(point + direction * 45.0, lift)
	var heading := start.direction_to(end)
	return Vector2(-1.0 if heading.x < 0.0 else 1.0, 0.70 + absf(heading.y) * 0.32).normalized()

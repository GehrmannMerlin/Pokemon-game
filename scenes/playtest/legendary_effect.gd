extends RefCounted
## Real attack snapshots -> projected, transient artwork. The particle count is
## never the number of hits; seven water beams share one expanding pressure face.
const Divine = preload("res://scenes/playtest/legendary_divine_art.gd")
const SpaceTime = preload("res://scenes/playtest/legendary_spacetime_art.gd")
const Path = preload("res://scenes/playtest/projectile_path.gd")
const LIFT := 28.0


static func prepare(shot: Dictionary, resumed: bool) -> void:
	if resumed:
		shot.path.add(shot.position, shot.height)
		return
	var start: Vector2 = shot.source.position
	shot["path"] = Path.new(start, shot.direction, shot.source.height)
	shot["source_lift"] = shot.source.height + LIFT * shot.source.sprite_scale
	shot["range_at_launch"] = start.distance_to(shot.target.position)
	if shot.move.has("drop_radius"):
		# A delayed vertical strike. No horizontal collision, auto-retarget or
		# homing after release. The circle applies at any altitude.
		shot.position = shot.target.position
		shot.height = 0.0
	else:
		shot.path.add(shot.position, shot.height)


static func pulse_span(move: Dictionary, distance: float) -> float:
	return minf(move.pulse_cap, move.pulse_span + move.pulse_growth * distance)


## Clip a moving point against the four planes of this tick's advancing,
## widening front. Use the same lateral extent for render, dodge, and impact.
static func pulse_time(shot: Dictionary, end: Vector2, from: Vector2, to: Vector2,
		padding := 0.0) -> float:
	var start: Vector2 = shot.position
	var axis := start.direction_to(end)
	if axis.is_zero_approx(): axis = shot.direction
	var a := from - start
	var b := to - end
	var half_depth := float(shot.move.width) * .5 + padding
	var span_a := pulse_span(shot.move, shot.path.length) + padding
	var span_b := pulse_span(shot.move, shot.path.length + start.distance_to(end)) + padding
	var enter := 0.0
	var leave := 1.0
	for i in 4:
		var n := axis if i < 2 else axis.orthogonal()
		if i % 2 == 1: n = -n
		var d0 := a.dot(n) - (half_depth if i < 2 else span_a)
		var d1 := b.dot(n) - (half_depth if i < 2 else span_b)
		if d0 > 0.0 and d1 > 0.0: return -1.0
		if d0 > 0.0: enter = maxf(enter, d0/(d0-d1))
		elif d1 > 0.0: leave = minf(leave, -d0/(d1-d0))
	return enter if enter <= leave else -1.0


static func _body(view, fighter) -> Vector2:
	return view.screen_point(fighter.position, fighter.height + LIFT * fighter.sprite_scale)


static func _base(canvas, move: Dictionary, source: Vector2, point: Vector2, age: int,
		phase: String, t: float, color: Color, k: float) -> Dictionary:
	var axis := source.direction_to(point)
	if axis.is_zero_approx(): axis = Vector2.RIGHT
	var fx := {"key":move.legendary_fx, "phase":phase, "t":clampf(t,0,1), "age":age,
		"origin":source, "head":point, "dir":axis, "alpha":1.0, "bounds":canvas.get_viewport_rect(),
		"scale":k, "color":color, "critical":false, "target_center":point,
		"path":PackedVector2Array([source,point]), "shape":PackedVector2Array()}
	return fx


static func _footprint(fx: Dictionary, view, center: Vector2, radius: float) -> void:
	var shape := PackedVector2Array()
	for i in 48:
		shape.append(view.screen_point(center + Vector2.from_angle(i * TAU/48.0) * radius))
	fx.shape = shape


static func _paint(canvas, view, fx: Dictionary, warp, fighters: Array) -> void:
	if fx.key in ["judgment", "origin_pulse"]:
		Divine.draw_fx(canvas, fx)
		return
	if warp != null:
		fx["warp"] = warp
		var guards := PackedVector2Array()
		for fighter in fighters:
			if fighter.visible: guards.append(_body(view, fighter))
		fx["guards"] = guards
	SpaceTime.draw_fx(canvas, fx)


static func windup(canvas, view, fighter, target, frame: int, color: Color, warp, fighters: Array) -> void:
	var move: Dictionary = fighter.move_at(fighter.action_slot)
	var age := frame - int(fighter.action_started)
	var progress := float(age + 1) / maxf(1, age + fighter.windup_left)
	var head := _body(view, target)
	if move.has("drop_radius"): head = view.screen_point(target.position)
	var fx := _base(canvas, move, _body(view, fighter), head, age, "windup", progress,
		color, view.screen_scale(fighter.position))
	if move.has("drop_radius"): _footprint(fx, view, target.position, move.drop_radius)
	_paint(canvas, view, fx, warp, fighters)


static func flight(canvas, view, shot: Dictionary, frame: int, warp = null,
		fighters: Array = [], event: Dictionary = {}, seam := Vector2.INF) -> void:
	var move: Dictionary = shot.move
	var path: Path = shot.path
	var source: Vector2 = view.screen_point(path.points[0], shot.source_lift)
	var head: Vector2 = view.screen_point(shot.position, shot.height + LIFT)
	var k: float = view.screen_scale(path.points[0])
	var age := maxi(0, frame - int(shot.release_frame))
	var t := path.length / maxf(1.0, shot.range_at_launch)
	var phase := "flight"
	if move.has("drop_radius"):
		head = view.screen_point(shot.position)
		t = float(age) / move.fall_frames
	if seam != Vector2.INF:
		head = seam
		phase = "clash"
	if not event.is_empty():
		age = event.max - event.left
		t = float(age) / event.max
		phase = "hit" if event.kind == "legendary_hit" else "miss"
	var fx := _base(canvas, move, source, head, age, phase, t, shot.color, k)
	if phase == "hit":
		fx.target_center = view.screen_point(event.position, event.height)
		fx.critical = event.critical
	elif phase == "miss":
		fx.alpha = 1.0 - smoothstep(.0, 1.0, t)
	if move.has("drop_radius"):
		_footprint(fx, view, shot.position, move.drop_radius)
	else:
		var points := PackedVector2Array([source])
		for i in range(1, path.points.size()-1):
			var p: Vector2 = view.screen_point(path.points[i], path.heights[i]+LIFT)
			if phase != "clash" or (head-p).dot(head-source) > 0: points.append(p)
		points.append(head)
		fx.path = points
		if phase == "hit" and not Vector2(shot.direction).is_zero_approx():
			var next: Vector2 = view.screen_point(shot.position + Vector2(shot.direction)*24.0, shot.height + LIFT)
			if not next.is_equal_approx(head): fx.dir = head.direction_to(next)
		if move.has("pulse_span"):
			# Cosmetic focus only: collision still uses the unchanged widening
			# pressure front in pulse_time(). Live focus can guide the bundle but
			# never moves the simulated point or acquires another target.
			fx["pulse_focus"] = head
			fx["convergence"] = clampf(path.length/maxf(1.0, shot.range_at_launch),0,1)
			if phase == "flight":
				var remaining := Vector2(shot.position).distance_to(shot.target.position)
				fx.convergence = path.length / maxf(1.0, path.length + remaining)
				var focus := _body(view, shot.target)
				var delta := focus - head
				var pull := smoothstep(.54, .99, fx.convergence)
				fx.pulse_focus = head + delta.limit_length(86.0*k) * pull
			elif phase == "hit":
				fx.pulse_focus = fx.target_center
				fx["pulse_ground"] = view.screen_point(event.position)
				fx.convergence = 1.0
			elif phase == "clash":
				fx.convergence = 1.0

	_paint(canvas, view, fx, warp, fighters)

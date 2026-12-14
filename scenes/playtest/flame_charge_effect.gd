extends Node2D

const Fighter = preload("res://scenes/playtest/fighter.gd")
const ArenaPerspective = preload("res://scenes/playtest/arena_perspective.gd")
const FIRE = preload("res://assets/pokemon/vfx/flame-charge.gdshader")
const WAKE_FRAMES := 13
const IMPACT_FRAMES := 21
const MAX_POINTS := 16
const BLITZ_CELL := Vector2(128, 128)
const BLITZ_IMPACT_END_TICKS := [2, 6, 12, IMPACT_FRAMES]
const BLITZ_RECOIL_TICKS := 14
const BLITZ_SKID_TICKS := 16

var _fighter: Fighter
var _view: ArenaPerspective
var _wake: Array[Vector4] = []
var _impact_position := Vector2.ZERO
var _impact_lift := 0.0
var _impact_frame := -1
var _surface := ColorRect.new()
var _fire := ShaderMaterial.new()
var _blitz_frames: Texture2D
var _blitz_profile: Dictionary
var _sprites := Node2D.new()
var _frame := 0
var _strike_frame := -1
var _strike_position := Vector2.ZERO
var _strike_lift := 0.0
var _strike_direction := Vector2.RIGHT
var _recoil_frame := -1


func _init(fighter: Fighter, view: ArenaPerspective) -> void:
	_fighter = fighter
	_view = view
	_fire.shader = FIRE
	_fire.set_shader_parameter("seed", float(fighter.species.id) + fighter.accent.r * 13.0)
	_surface.material = _fire
	_surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_surface.hide()
	add_child(_surface)
	_sprites.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprites.draw.connect(_draw_blitz)
	add_child(_sprites)


func begin(blitz_frames: Texture2D) -> void:
	_blitz_frames = blitz_frames
	_blitz_profile = _fighter.species.get("flare_blitz_visual", {})
	_impact_frame = -1
	_strike_frame = -1
	_recoil_frame = -1
	_wake.clear()


func finish_strike(direction: Vector2, frame: int) -> void:
	_strike_frame = frame
	_strike_direction = direction
	_strike_position = _fighter.position + direction * 23.0
	_strike_lift = _fighter.height


func recoil(frame: int) -> void:
	_recoil_frame = frame


func camera_offset(frame: int) -> Vector2:
	var age := frame - _impact_frame
	if _blitz_frames == null or _impact_frame < 0 or age >= 10:
		return Vector2.ZERO
	var decay := 1.0 - float(age) / 10.0
	return Vector2(sin(float(age) * 2.4) * 7.5, cos(float(age) * 1.91) * 4.5) * decay


func record_motion(origin: Vector2, finish: Vector2, frame: int, origin_height: float) -> void:
	if _wake.is_empty():
		_wake.append(Vector4(origin.x, origin.y, origin_height, frame))
	_wake.append(Vector4(finish.x, finish.y, _fighter.height, frame))


func ignite_impact(target: Fighter, frame: int) -> void:
	_impact_position = target.position
	_impact_lift = target.height + 26.0 * target.sprite_scale
	if _blitz_frames != null:
		_impact_position = _fighter.position.lerp(target.position, 0.61)
		_impact_lift = target.height + 30.0 * target.sprite_scale
	_impact_frame = frame


func sync(frame: int) -> void:
	_frame = frame
	_sprites.queue_redraw()
	while not _wake.is_empty() and frame - _wake.front().w >= WAKE_FRAMES:
		_wake.pop_front()
	if _wake.size() < 2 and not _wake.is_empty() and _wake.front().w < frame:
		_wake.clear()

	var strength := _body_strength(frame)
	var impact_age := frame - _impact_frame
	var has_impact := _impact_frame >= 0 and impact_age < IMPACT_FRAMES and _blitz_frames == null
	if strength <= 0.0 and _wake.size() < 2 and not has_impact:
		_surface.hide()
		return

	var position_on_court := _fighter.position
	var size_scale := _view.screen_scale(position_on_court) * _fighter.sprite_scale
	var feet := _view.screen_point(position_on_court)
	var axis := feet.direction_to(_view.screen_point(position_on_court + _fighter.facing * 80.0))
	var dash_pose := _fighter.lock_dash_pose == Fighter.LockDashPose.DASH
	var head := _view.screen_point(position_on_court, _fighter.height) + Vector2(0.0, (-45.0 if dash_pose else -35.0) * size_scale) + axis * 5.0 * size_scale
	var axis_depth := absf(axis.y)
	var radii := Vector2(62.0 + 10.0 * axis_depth, 46.0 + 7.0 * axis_depth) * size_scale
	var brace := 0.0
	if _blitz_frames != null:
		head = _blitz_center(axis, size_scale)
		brace = _blitz_brace()
		var dimensions: Vector2 = _blitz_profile.get("radii", Vector2(51.0, 33.0))
		radii = dimensions * size_scale * Vector2(lerpf(1.18, 0.74, brace), lerpf(0.92, 1.16, brace))
	var body_margin := Vector2.ONE * radii.x * 1.55
	var bounds := Rect2(head - body_margin, body_margin * 2.0)
	var points := PackedVector4Array()
	points.resize(MAX_POINTS)
	for index in range(_wake.size()):
		var sample := _wake[index]
		var ground := Vector2(sample.x, sample.y)
		var scale := _view.screen_scale(ground) * _fighter.sprite_scale
		var point := _view.screen_point(ground, sample.z) - Vector2(0.0, 42.0 * scale)
		var life := 1.0 - (frame - sample.w) / WAKE_FRAMES
		var width := (46.0 if _blitz_frames != null else 38.0) * scale * lerpf(0.24, 1.0, life)
		var margin := Vector2.ONE * width * 2.0
		bounds = bounds.expand(point - margin).expand(point + margin)
		points[index] = Vector4(point.x, point.y, width, life)

	var impact_center := Vector2.ZERO
	var impact_scale := 1.0
	if has_impact:
		impact_center = _view.screen_point(_impact_position, _impact_lift)
		impact_scale = _view.screen_scale(_impact_position)
		var margin := Vector2.ONE * impact_scale * 170.0
		bounds = bounds.expand(impact_center - margin).expand(impact_center + margin)

	_surface.position = bounds.position.floor()
	_surface.size = bounds.end.ceil() - _surface.position
	for index in range(_wake.size()):
		points[index] -= Vector4(_surface.position.x, _surface.position.y, 0.0, 0.0)
	_fire.set_shader_parameter("extent", _surface.size)
	_fire.set_shader_parameter("surface_origin", _surface.position)
	_fire.set_shader_parameter("head", head - _surface.position)
	_fire.set_shader_parameter("axis", axis)
	_fire.set_shader_parameter("radii", radii)
	_fire.set_shader_parameter("body_strength", strength)
	_fire.set_shader_parameter("heavy_charge", _blitz_frames != null)
	_fire.set_shader_parameter("brace", brace)
	_fire.set_shader_parameter("phase", frame / 60.0)
	_fire.set_shader_parameter("wake_count", _wake.size())
	_fire.set_shader_parameter("wake_points", points)
	_fire.set_shader_parameter("impact_center", impact_center - _surface.position)
	_fire.set_shader_parameter("impact_scale", impact_scale)
	_fire.set_shader_parameter("impact_age", float(impact_age) / IMPACT_FRAMES if has_impact else -1.0)
	_surface.show()


func _body_strength(frame: int) -> float:
	if _fighter.lock_dash_style not in ["flame_charge", "flare_blitz"]:
		return 0.0
	match _fighter.lock_dash_pose:
		Fighter.LockDashPose.WINDUP:
			if _blitz_frames != null:
				return lerpf(0.17, 0.89, _windup_progress())
			return lerpf(0.20, 0.86, smoothstep(0.0, 7.0, frame - _fighter.action_started))
		Fighter.LockDashPose.DASH:
			return 1.0
		Fighter.LockDashPose.CLOSE:
			return 1.0 if _blitz_frames != null else 0.0
		Fighter.LockDashPose.STRIKE:
			return 0.80 * smoothstep(0.0, 9.0, _fighter.attack_flash)
	return 0.0


func _windup_progress() -> float:
	var age := maxi(0, _frame - _fighter.action_started)
	return float(age) / maxf(1.0, age + _fighter.windup_left)


func _blitz_brace() -> float:
	if _fighter.lock_dash_pose != Fighter.LockDashPose.CLOSE:
		return 0.0
	var move := _fighter.moves[_fighter.action_slot]
	return clampf(1.0 - float(_fighter.lock_dash_strike_frame - _frame) / int(move.strike_delay_frames), 0.0, 1.0)


func _blitz_center(axis: Vector2, scale: float) -> Vector2:
	var lift := float(_blitz_profile.get("lift", 35.0)) * _fighter.sprite_scale
	var forward := float(_blitz_profile.get("forward", 8.0))
	return _view.screen_point(_fighter.position, _fighter.height + lift) + axis * forward * scale


func _screen_axis(ground: Vector2, direction: Vector2, lift: float) -> Vector2:
	return _view.screen_point(ground, lift).direction_to(_view.screen_point(ground + direction * 64.0, lift))


func _draw_blitz() -> void:
	if _blitz_frames == null:
		return
	var scale := _view.screen_scale(_fighter.position) * _fighter.sprite_scale
	var axis := _screen_axis(_fighter.position, _fighter.facing, _fighter.height)
	var center := _blitz_center(axis, scale)
	if _fighter.lock_dash_style == "flare_blitz":
		if _fighter.lock_dash_pose == Fighter.LockDashPose.WINDUP:
			var progress := _windup_progress()
			var anchors: Array = _blitz_profile.get("ignition", [Vector2(-16, 2), Vector2(16, 7)])
			for anchor: Vector2 in anchors:
				var burn := center + (axis * anchor.x + Vector2.UP * anchor.y) * scale * (1.20 - progress * 0.57)
				_draw_cel(mini(3, floori(progress * 4.0)), burn, lerpf(58.0, 84.0, progress) * scale, axis.angle())
		elif _fighter.lock_dash_pose == Fighter.LockDashPose.CLOSE:
			var press := _blitz_brace()
			var tip := center + axis * 42.0 * scale
			_draw_cel(3, tip, lerpf(68.0, 109.0, press) * scale, axis.angle(),
				Color(1.0, 1.0, 0.89, 0.62 + 0.38 * press))

	var impact_age := _frame - _impact_frame
	if _impact_frame >= 0 and impact_age < IMPACT_FRAMES:
		var hit_point := _view.screen_point(_impact_position, _impact_lift)
		var hit_scale := _view.screen_scale(_impact_position)
		var heading := _screen_axis(_impact_position, _strike_direction, _impact_lift)
		var progress := smoothstep(0.0, 12.0, float(impact_age))
		var frame := 4 + BLITZ_IMPACT_END_TICKS.bsearch(impact_age, false)
		_draw_cel(frame, hit_point, lerpf(174.0, 237.0, progress) * hit_scale, heading.angle(),
			Color(Color.WHITE, 1.0 - smoothstep(13.0, float(IMPACT_FRAMES), float(impact_age))))
		var fade := 1.0 - smoothstep(0.0, 11.0, float(impact_age))
		if fade > 0.0:
			_sprites.draw_set_transform(hit_point, heading.angle(), Vector2(0.43, 1.0))
			_sprites.draw_arc(Vector2.ZERO, lerpf(16.0, 92.0, progress) * hit_scale, 0, TAU, 26,
				Color(1.0, 0.67, 0.29, fade * 0.68), 4.0 * hit_scale, true)
			_sprites.draw_set_transform(Vector2.ZERO)

	var recoil_age := _frame - _recoil_frame
	if _recoil_frame >= 0 and recoil_age < BLITZ_RECOIL_TICKS:
		var fade := 1.0 - smoothstep(6.0, float(BLITZ_RECOIL_TICKS), float(recoil_age))
		_draw_cel(8 + mini(3, floori(float(recoil_age) / 3.0)), center - axis * recoil_age * 1.8 * scale,
			129.0 * scale, axis.angle(), Color(Color.WHITE, fade))

	var skid_age := _frame - _strike_frame
	if _strike_frame >= 0 and _impact_frame != _strike_frame and skid_age < BLITZ_SKID_TICKS:
		var point := _strike_position + _strike_direction * float(skid_age) * 2.9
		var skid := _view.screen_point(point, _strike_lift)
		var skid_scale := _view.screen_scale(point)
		var heading := _screen_axis(point, _strike_direction, _strike_lift)
		_draw_cel(12 + floori(float(skid_age) / 4.0), skid, 136.0 * skid_scale, heading.angle(),
			Color(Color.WHITE, 1.0 - smoothstep(8.0, float(BLITZ_SKID_TICKS), float(skid_age))))


func _draw_cel(index: int, center: Vector2, width: float, angle: float, tint := Color.WHITE) -> void:
	var cell := Vector2(index % 4, floori(float(index) / 4.0)) * BLITZ_CELL
	var size := Vector2.ONE * width
	_sprites.draw_set_transform(center.round(), angle)
	_sprites.draw_texture_rect_region(_blitz_frames, Rect2(-size * 0.5, size), Rect2(cell, BLITZ_CELL), tint, false, true)
	_sprites.draw_set_transform(Vector2.ZERO)

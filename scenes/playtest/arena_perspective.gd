extends Node3D

const Layout = preload("res://scenes/playtest/arena_art.gd")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const EXTRASENSORY_WARP = preload("res://scenes/playtest/extrasensory_warp.gdshader")
const CONFUSION_WARP = preload("res://scenes/playtest/confusion_warp.gdshader")
const ANGLE := 46.0
const EFFECT_MARGIN := 180
const FLOOR_EFFECT_Y := 0.95

var _camera: Camera3D
var _effects := SubViewport.new()
var _fighters: Dictionary = {}
var _framing_points: PackedVector3Array
var _view_area: Rect2
var _overview_distance := 0.0
var _overview := Transform3D.IDENTITY
var _overview_offset := Vector2.ZERO
var _base_fov := 46.0
var _has_cast_focus := false


func setup(camera: Camera3D, ground: Node2D, foreground: Node2D, framing_points: PackedVector3Array) -> void:
	_camera = camera
	_base_fov = _camera.fov
	_framing_points = framing_points
	_effects.name = "EffectsViewport"
	_effects.size = Vector2i(Layout.SIZE) + Vector2i.ONE * EFFECT_MARGIN * 2
	_effects.disable_3d = true
	_effects.world_2d = World2D.new()
	_effects.transparent_bg = true
	_effects.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_effects)
	for layer in [ground, foreground]:
		layer.position = Vector2.ONE * EFFECT_MARGIN
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_effects.add_child(layer)
	foreground.z_index = 1

	var surface := PlaneMesh.new()
	surface.size = Vector2(_effects.size)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = _effects.get_texture()
	surface.material = material
	var floor_effects := MeshInstance3D.new()
	floor_effects.name = "CourtEffects"
	floor_effects.mesh = surface
	floor_effects.position = Vector3(Layout.SIZE.x * 0.5, FLOOR_EFFECT_Y, Layout.SIZE.y * 0.5)
	floor_effects.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor_effects)


func fit(area: Rect2) -> void:
	_view_area = area
	_overview_distance = _fit_pose()
	_overview = _camera.transform
	_overview_offset = Vector2(_camera.h_offset, _camera.v_offset)
	restore_overview()


func _fit_pose() -> float:
	_camera.fov = _base_fov
	_camera.rotation_degrees = Vector3(-ANGLE, 0.0, 0.0)
	_camera.h_offset = 0.0
	_camera.v_offset = 0.0
	var focus := Vector3(Layout.SIZE.x * 0.5, 0.0, Layout.SIZE.y * 0.5)
	var near_distance := 1050.0
	var far_distance := 4800.0
	var usable := _view_area.size - Vector2.ONE * 12.0
	for iteration in range(16):
		var distance := (near_distance + far_distance) * 0.5
		_camera.position = focus + _camera.basis.z * distance
		var extent := _projected_bounds().size
		if extent.x > usable.x or extent.y > usable.y:
			near_distance = distance
		else:
			far_distance = distance
	_camera.position = focus + _camera.basis.z * far_distance
	for iteration in range(4):
		var delta := _projected_bounds().get_center() - _view_area.get_center()
		var scale := screen_scale(Layout.SIZE * 0.5)
		_camera.h_offset += delta.x / scale
		_camera.v_offset -= delta.y / scale

	return far_distance


func restore_overview() -> void:
	_camera.fov = _base_fov
	_camera.transform = _overview
	_camera.h_offset = _overview_offset.x
	_camera.v_offset = _overview_offset.y
	_camera.set_cull_mask_value(Layout.REAR_ARCHITECTURE_LAYER, true)
	_camera.set_cull_mask_value(Layout.WEST_ARCHITECTURE_LAYER, true)
	_camera.set_cull_mask_value(Layout.EAST_ARCHITECTURE_LAYER, true)
	_has_cast_focus = false
	for fighter: Fighter in _fighters:
		sync_fighter(fighter)


func focus_cast(center: Vector2, facing: Vector2, amount: float, shake := Vector2.ZERO) -> void:
	_camera.fov = _base_fov
	if amount <= 0.0:
		if _has_cast_focus:
			restore_overview()
		_camera.h_offset = _overview_offset.x + shake.x
		_camera.v_offset = _overview_offset.y + shake.y
		return
	_has_cast_focus = true
	var yaw := lerp_angle(0.0, atan2(facing.x, facing.y), amount)
	var basis := Basis.from_euler(Vector3(-deg_to_rad(ANGLE), yaw, 0.0))
	var overview_center := _overview.origin - _overview.basis.z * _overview_distance
	var cast_center := world_point(center + facing * 45.0, 35.0)
	var anchor := overview_center.lerp(cast_center, amount)
	var distance := lerpf(_overview_distance, 570.0, amount)
	_camera.transform = Transform3D(basis, anchor + basis.z * distance)
	_camera.h_offset = _overview_offset.x * (1.0 - amount) + shake.x
	_camera.v_offset = _overview_offset.y * (1.0 - amount) + shake.y
	_update_close_camera_mask()


func focus_transformation(center: Vector2, facing: Vector2, amount: float) -> void:
	_camera.fov = _base_fov
	if amount <= 0.0:
		restore_overview()
		return
	_has_cast_focus = true
	var yaw := lerp_angle(0.0, atan2(facing.x, facing.y), amount)
	var pitch := lerpf(ANGLE, 12.0, amount)
	var basis := Basis.from_euler(Vector3(-deg_to_rad(pitch), yaw, 0.0))
	var overview_center := _overview.origin - _overview.basis.z * _overview_distance
	var anchor := overview_center.lerp(world_point(center, 60.0), amount)
	var distance := lerpf(_overview_distance, 360.0, amount)
	_camera.transform = Transform3D(basis, anchor + basis.z * distance)
	_camera.h_offset = _overview_offset.x * (1.0 - amount)
	_camera.v_offset = _overview_offset.y * (1.0 - amount)
	_update_close_camera_mask()


const ENTRANCE_PITCH_DEGREES := -3.0
## 正面特写只通过窄视场“放大镜头”：后拉到远处、再用长焦拉近人物；
## 保持小人物与看台台阶的世界比例，同时让整张图等比放大到人物成为主体。
const ENTRANCE_FOV := 10.0


## 登场专用机位：镜头位于球场内侧，朝场边的 TRAINER_EDGES 拍摄。
## 训练家站在场边面向球场、背对观众席，因此镜头里人物身后是看台与观众。
## 脚底锚点按屏幕比例定位，身高按世界单位换算，保证不同素材可见身高一致。
func entrance_pose(side: int, foot: Vector2, world_height: float, center_x: float,
		foot_y: float, height_fraction: float, world_width := 0.0,
		world_left_of_anchor := -1.0, margin := 0.035) -> Dictionary:
	# 左侧训练家用 +90°（朝西看场边），右侧训练家用 -90°（朝东看场边）。
	var yaw := -PI * 0.5 if side == 1 else PI * 0.5
	var basis := Basis.from_euler(Vector3(deg_to_rad(-ENTRANCE_PITCH_DEGREES), yaw, 0.0))
	var anchor := world_point(foot)
	var tan_half := tan(deg_to_rad(ENTRANCE_FOV) * 0.5)
	var view_size := _camera.get_viewport().get_visible_rect().size
	var aspect := view_size.x / maxf(view_size.y, 1.0)
	# 宽动作或非对称脚底（如小菊儿）不能越出画框：按整套包围盒左右展开
	# 计算安全高度与锚点位置；普通立绘仍保持设计指定的 60% / 40%。
	if world_width > 0.0 and world_height > 0.0:
		var per_world_w := height_fraction * (view_size.y / maxf(view_size.x, 1.0)) / world_height
		var left_world := world_left_of_anchor
		if left_world < 0.0:
			left_world = world_width * 0.5
		var total_fraction := per_world_w * world_width
		var allowed_width := 1.0 - 2.0 * margin
		if total_fraction > allowed_width:
			height_fraction *= allowed_width / total_fraction
			per_world_w = height_fraction * (view_size.y / maxf(view_size.x, 1.0)) / world_height
		var left_fraction := per_world_w * left_world
		var right_fraction := per_world_w * (world_width - left_world)
		var lowest_center := margin + left_fraction
		var highest_center := 1.0 - margin - right_fraction
		center_x = clampf(center_x, lowest_center, maxf(lowest_center, highest_center))
	var distance := world_height / (2.0 * height_fraction * tan_half)
	var ndc_x := 2.0 * center_x - 1.0
	var ndc_y := 1.0 - 2.0 * foot_y
	var aim := anchor - basis.x * (ndc_x * distance * tan_half * aspect) \
		- basis.y * (ndc_y * distance * tan_half)
	var eye := aim + basis.z * distance
	return {"transform": Transform3D(basis, eye), "eye": eye, "aim": aim, "distance": distance,
		"fov": ENTRANCE_FOV}


func apply_entrance_pose(pose: Dictionary, overview_offset_weight := 0.0) -> void:
	_has_cast_focus = true
	_camera.fov = float(pose.get("fov", _base_fov))
	_camera.transform = pose.transform
	_camera.h_offset = _overview_offset.x * overview_offset_weight
	_camera.v_offset = _overview_offset.y * overview_offset_weight
	# 登场镜头从场内朝场边看，身后的观众席与看台必须完整保留，不能按旧的外侧特写机位裁掉。
	_camera.set_cull_mask_value(Layout.REAR_ARCHITECTURE_LAYER, true)
	_camera.set_cull_mask_value(Layout.WEST_ARCHITECTURE_LAYER, true)
	_camera.set_cull_mask_value(Layout.EAST_ARCHITECTURE_LAYER, true)


func overview_pose() -> Dictionary:
	var aim := _overview.origin - _overview.basis.z * _overview_distance
	return {"transform": _overview, "eye": _overview.origin, "aim": aim, "distance": _overview_distance,
		"fov": _base_fov}


## 全景与特写之间的推进/拉回：镜头与注视点同时插值，始终看向场馆，
## 避免四元数旋转在中间帧把看台甩出画面。
func entrance_transition_pose(from: Dictionary, to: Dictionary, progress: float) -> Dictionary:
	var t := clampf(progress, 0.0, 1.0)
	var eye: Vector3 = from.eye.lerp(to.eye, t)
	var aim: Vector3 = from.aim.lerp(to.aim, t)
	var basis := Basis.looking_at(aim - eye, Vector3.UP)
	var fov := lerpf(float(from.get("fov", _base_fov)), float(to.get("fov", _base_fov)), t)
	return {"transform": Transform3D(basis, eye), "eye": eye, "aim": aim,
		"distance": eye.distance_to(aim), "fov": fov}


## 两位训练家之间的快速摇移：沿场馆近侧画弧掠过球场，避免穿模或黑屏。
func entrance_whip_pose(from: Dictionary, to: Dictionary, progress: float) -> Dictionary:
	var t := smoothstep(0.0, 1.0, clampf(progress, 0.0, 1.0))
	var arc := sin(PI * t)
	var eye: Vector3 = from.eye.lerp(to.eye, t) + Vector3(0.0, 150.0 * arc, 520.0 * arc)
	var aim: Vector3 = from.aim.lerp(to.aim, t)
	var basis := Basis.looking_at(aim - eye, Vector3.UP)
	var fov := lerpf(float(from.get("fov", _base_fov)), float(to.get("fov", _base_fov)), t)
	return {"transform": Transform3D(basis, eye), "eye": eye, "aim": aim,
		"distance": eye.distance_to(aim), "fov": fov}


func _update_close_camera_mask() -> void:
	# Cut away any grandstand the frontal cast camera is looking through.
	var eye := _camera.get_camera_transform().origin
	var opening := Layout.STAND_OPENING
	_camera.set_cull_mask_value(Layout.REAR_ARCHITECTURE_LAYER, eye.z >= opening.position.y - 23.0)
	_camera.set_cull_mask_value(Layout.WEST_ARCHITECTURE_LAYER, eye.x >= opening.position.x - 30.0)
	_camera.set_cull_mask_value(Layout.EAST_ARCHITECTURE_LAYER, eye.x <= opening.end.x + 30.0)


func screen_point(ground: Vector2, lift := 0.0) -> Vector2:
	return _camera.unproject_position(world_point(ground, lift))


func screen_scale(ground: Vector2) -> float:
	var point := world_point(ground)
	return _camera.unproject_position(point).distance_to(_camera.unproject_position(point + _camera.basis.x))


static func world_point(ground: Vector2, lift := 0.0) -> Vector3:
	return Vector3(ground.x, lift / cos(deg_to_rad(ANGLE)), ground.y)


func attach_fighter(fighter: Fighter) -> void:
	var sprite := Sprite3D.new()
	sprite.name = "FighterSprite%d" % _fighters.size()
	sprite.texture = fighter.frame
	sprite.centered = false
	sprite.offset = Vector2(-Fighter.ANCHOR.x, Fighter.ANCHOR.y - Fighter.CELL)
	sprite.pixel_size = 1.0
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.alpha_scissor_threshold = 0.18
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.shaded = false
	add_child(sprite)
	_fighters[fighter] = sprite
	# Keep the existing pose state available to the animation and afterimage logic.
	fighter.visual.self_modulate.a = 0.0
	sync_fighter(fighter)


func sprite_for(fighter: Fighter) -> Sprite3D:
	return _fighters[fighter]


func sync_fighter(fighter: Fighter, bursts: Array = [], sensory := Vector2.ZERO, sensory_time := 0.0) -> void:
	var proxy := sprite_for(fighter)
	var mat := proxy.material_override as ShaderMaterial
	if sensory.y > 0.0 and fighter.visible and fighter.visual.visible:
		if mat == null or mat.shader != EXTRASENSORY_WARP:
			mat = ShaderMaterial.new()
			mat.shader = EXTRASENSORY_WARP
			proxy.material_override = mat
			mat.set_shader_parameter("heel", Fighter.ANCHOR)
		mat.set_shader_parameter("pose_atlas", fighter.frame.atlas)
		mat.set_shader_parameter("cell_origin", fighter.frame.region.position)
		mat.set_shader_parameter("cell_size", fighter.frame.region.size)
		mat.set_shader_parameter("mirrored", fighter.visual.flip_h)
		mat.set_shader_parameter("power", sensory.y)
		mat.set_shader_parameter("clock", sensory_time)
	else:
		if mat != null and mat.shader == EXTRASENSORY_WARP:
			proxy.material_override = null
		_sync_confusion_warp(proxy, fighter, bursts)
	# Camera resets also sync reserves and fighters still inside their balls.
	if not fighter.visible:
		proxy.hide()
		return
	var pose := fighter.visual
	var size := pose.scale * Layout.GROUND_PROJECTION
	var shift := pose.transform * Fighter.ANCHOR + Layout.visual_lift(fighter.height)
	var screen_shift := shift * Layout.GROUND_PROJECTION
	var origin := world_point(fighter.position, fighter.height + fighter.dragon_rush_lift + fighter.brave_bird_lift + fighter.sky_lift + sensory.x)
	origin += _camera.basis.x * screen_shift.x - _camera.basis.y * screen_shift.y
	# Lift the full quad along its viewing rays so even pixels below the anchor stay visible.
	var bottom := origin.y - (Fighter.CELL - Fighter.ANCHOR.y) * size.y * _camera.basis.y.y
	var safe_y := FLOOR_EFFECT_Y + 0.2
	if bottom < safe_y:
		var eye := _camera.get_camera_transform().origin
		var factor := (eye.y - safe_y) / (eye.y - bottom)
		origin = eye + (origin - eye) * factor
		size *= factor
	proxy.transform = Transform3D(_camera.basis.scaled_local(Vector3(size.x, size.y, 1.0)), origin)
	proxy.flip_h = pose.flip_h
	proxy.visible = pose.visible
	proxy.cast_shadow = (GeometryInstance3D.SHADOW_CASTING_SETTING_ON if fighter.casts_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	proxy.modulate = Color("#311b53") if pose.material != null else pose.modulate
	var morph := maxf(fighter.sky_morph, maxf(fighter.dragon_rush_morph, fighter.brave_bird_morph))
	# Scissoring makes a gradual crossfade pop. Restore pixel cutout outside the transition.
	var blending := morph > 0.0 and morph < 1.0
	proxy.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED if blending else SpriteBase3D.ALPHA_CUT_DISCARD
	if morph > 0.0:
		proxy.modulate.a *= 1.0 - morph
		if morph >= 1.0:
			proxy.hide()


# Use the same lb_hit clock as the optical shell. There is no timer or status
# on Fighter to leak into another party member, a replay, or the next cast.
func _sync_confusion_warp(proxy: Sprite3D, fighter: Fighter, bursts: Array) -> void:
	var mat := proxy.material_override as ShaderMaterial
	if proxy.material_override != null and (mat == null or mat.shader != CONFUSION_WARP):
		return
	if fighter.visible and fighter.visual.visible and fighter.dragon_rush_morph <= 0.0:
		for index in range(bursts.size() - 1, -1, -1):
			var hit: Dictionary = bursts[index]
			if hit.kind != "lb_hit" or hit.style != "confusion" or hit.get("victim") != fighter or hit.left <= 0:
				continue
			if mat == null:
				mat = ShaderMaterial.new()
				mat.shader = CONFUSION_WARP
				mat.set_shader_parameter("heel", Fighter.ANCHOR)
				proxy.material_override = mat
			mat.set_shader_parameter("pose_atlas", fighter.frame.atlas)
			mat.set_shader_parameter("cell_origin", fighter.frame.region.position)
			mat.set_shader_parameter("cell_size", fighter.frame.region.size)
			mat.set_shader_parameter("mirrored", fighter.visual.flip_h)
			mat.set_shader_parameter("direction", -1.0 if hit.direction.x < 0.0 else 1.0)
			mat.set_shader_parameter("progress", 1.0 - float(hit.left) / float(hit.max))
			return
	if mat != null:
		proxy.material_override = null


func _projected_bounds() -> Rect2:
	var bounds := Rect2(_camera.unproject_position(_framing_points[0]), Vector2.ZERO)
	for point in _framing_points:
		bounds = bounds.expand(_camera.unproject_position(point))
	return bounds

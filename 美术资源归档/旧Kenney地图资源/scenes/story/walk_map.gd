extends Node2D
## 故事模式地图的公共骨架：网格移动、镜头跟随、HUD 与出口。
##
## 子类只负责三件事：_build_environment() 画环境、_map_size() 给镜头边界、
## _can_stand() 判定可站立；要接下一个场景时覆写 _exit_at() 返回目的地标识。
## 移动、步频与朝向逻辑沿用原未白镇实现，测试里仍可直接调 _advance()。

signal home_requested
signal exit_requested(destination: StringName)

const TownHud = preload("res://scenes/story/town_hud.gd")
const HERO_ART := {
	&"male": [
		preload("res://assets/trainers/sprites/protagonist-male-chibi-idle-4dir.png"),
		preload("res://assets/trainers/sprites/protagonist-male-chibi-walk-4dir.png"),
		preload("res://assets/trainers/sprites/protagonist-male-chibi-run-4dir.png"),
	],
	&"female": [
		preload("res://assets/trainers/sprites/protagonist-female-chibi-idle-4dir.png"),
		preload("res://assets/trainers/sprites/protagonist-female-chibi-walk-4dir.png"),
		preload("res://assets/trainers/sprites/protagonist-female-chibi-run-4dir.png"),
	],
}
const CELL_SIZE := 16
const FRAME_SIZE := 128
const FOOT_ANCHOR := Vector2(64, 83)
const WALK_SPEED := 112.0
const RUN_SPEED := 208.0
const SETTLE_TIME := 0.035
const FACINGS := [Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT]

var hero_id: StringName = &"male"
var trainer_name := ""
var map_title := "未白镇"
## 从别的场景回来时由外部指定落脚点；保持 (0, 0) 则用子类的默认出生点。
var spawn_point := Vector2.ZERO

var _trainer: Sprite2D
var _idle: Texture2D
var _walk: Texture2D
var _run: Texture2D
var _cutout := AtlasTexture.new()
var _facing := Vector2i.DOWN
var _target := Vector2.ZERO
var _running := false
var _phase := 0.0
var _exit_fired := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	y_sort_enabled = true
	_build_environment()

	if spawn_point == Vector2.ZERO:
		spawn_point = _default_spawn()
	_target = spawn_point

	var art: Array = HERO_ART[hero_id]
	_idle = art[0]
	_walk = art[1]
	_run = art[2]
	_cutout.filter_clip = true
	_trainer = Sprite2D.new()
	_trainer.name = "Trainer"
	_trainer.centered = false
	_trainer.offset = -FOOT_ANCHOR
	_trainer.position = spawn_point
	_show_idle()
	add_child(_trainer)

	var size := _map_size()
	var camera := Camera2D.new()
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = size.x
	camera.limit_bottom = size.y
	_trainer.add_child(camera)

	var overlay := CanvasLayer.new()
	add_child(overlay)
	var hud := TownHud.new()
	hud.title = map_title
	hud.trainer_name = trainer_name
	hud.home_requested.connect(func(): home_requested.emit())
	overlay.add_child(hud)


func _physics_process(delta: float) -> void:
	var axes := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	_advance(delta, _direction_from_axes(axes), Input.is_physical_key_pressed(KEY_SHIFT))


func _direction_from_axes(axes: Vector2) -> Vector2i:
	if axes.is_zero_approx():
		return Vector2i.ZERO
	var x := Vector2i(int(signf(axes.x)), 0)
	var y := Vector2i(0, int(signf(axes.y)))
	if x != Vector2i.ZERO and y != Vector2i.ZERO and (_facing == x or _facing == y):
		return _facing
	return x if absf(axes.x) >= absf(axes.y) else y


func _advance(delta: float, direction: Vector2i, wants_run: bool) -> void:
	if _trainer.position == _target:
		if direction == Vector2i.ZERO:
			_show_idle()
			return
		_facing = direction
		var next := _target + Vector2(direction) * CELL_SIZE
		if not _can_stand(next):
			var destination := _exit_at(next)
			if destination != &"":
				_leave(destination)
				return
			_show_idle()
			return
		_target = next
		_running = wants_run
	var previous := _trainer.position
	var speed := RUN_SPEED if _running else WALK_SPEED
	_trainer.position = previous.move_toward(_target, speed * delta)
	if _trainer.position == _target:
		if direction == Vector2i.ZERO:
			_show_idle()
			return
		if not _can_stand(_target + Vector2(direction) * CELL_SIZE):
			_facing = direction
			_show_idle()
			return
	# Distance drives gait phase so a turn or a change of speed keeps its rhythm.
	var distance_per_frame := 13.0 if _running else 11.0
	_phase = fposmod(_phase + previous.distance_to(_trainer.position) / distance_per_frame, 4.0)
	var column := floori(_phase)
	if direction == Vector2i.ZERO and _trainer.position.distance_to(_target) <= speed * SETTLE_TIME:
		# Bring the feet under the body before showing the standing pose at the grid point.
		_show_frame(_walk, 1 if column < 2 else 3)
		return
	_show_frame(_run if _running else _walk, column)


## 出口只能在地图边界上触发，避免走到障碍前也被当成离开。
func _leave(destination: StringName) -> void:
	if _exit_fired:
		return
	_exit_fired = true
	_show_idle()
	exit_requested.emit(destination)


func _show_idle() -> void:
	_phase = 0.0
	_show_frame(_idle, 0)


func _show_frame(atlas: Texture2D, column: int) -> void:
	_cutout.atlas = atlas
	var row := FACINGS.find(_facing)
	_cutout.region = Rect2(column * FRAME_SIZE, row * FRAME_SIZE, FRAME_SIZE, FRAME_SIZE)
	_trainer.texture = _cutout


## 以下四项由子类覆写。
func _build_environment() -> void:
	pass


func _map_size() -> Vector2i:
	return Vector2i(896, 640)


func _default_spawn() -> Vector2:
	return Vector2.ZERO


func _can_stand(_point: Vector2) -> bool:
	return false


func _exit_at(_next: Vector2) -> StringName:
	return &""

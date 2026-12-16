extends Node2D

enum Strength { NORMAL, HEAVY, BREAK }

const STOP_TICKS := [2, 4, 6]
const FLASH_SECONDS := [0.033, 0.041, 0.050]
const REPEAT_STOP_GAP := 6
const REPEAT_FLASH_GAP := 12

var world_view: Node3D
var contact_point := Vector2.ZERO
var contact_height := 0.0
var _direction := Vector2.RIGHT
var _strength := Strength.NORMAL
var _impact_frame := -100
var _last_flash_frame := -100
var _stop_left := 0
var _flash_pending := false
var _flash_time := 0.0
var _first_draw_pending := false


func _ready() -> void:
	z_index = 901
	hide()
	set_process(false)


func queue_impact(frame: int, strength: Strength, point: Vector2, height: float,
		direction: Vector2, flash_enabled := true) -> void:
	if frame - _impact_frame < REPEAT_STOP_GAP and strength <= _strength:
		return
	_impact_frame = frame
	_strength = strength
	contact_point = point
	contact_height = height
	_direction = direction.normalized()
	_stop_left = STOP_TICKS[strength]
	# Dedicated full-field impacts must leave the HUD and move artwork readable.
	_flash_pending = flash_enabled
	hide()
	set_process(false)


func holds_result_panel() -> bool:
	return _stop_left > 0 or _flash_pending or visible


func step() -> bool:
	if _stop_left > 0:
		_stop_left -= 1
		return true
	if _flash_pending:
		_flash_pending = false
		if _impact_frame - _last_flash_frame >= REPEAT_FLASH_GAP:
			_last_flash_frame = _impact_frame
			_flash_time = FLASH_SECONDS[_strength]
			_first_draw_pending = true
			show()
			queue_redraw()
			set_process(true)
	return false


func _process(delta: float) -> void:
	if _first_draw_pending:
		_first_draw_pending = false
		return
	_flash_time -= delta
	if _flash_time <= 0.0:
		hide()
		set_process(false)
		return
	queue_redraw()


func _draw() -> void:
	if _flash_time <= 0.0:
		return
	var viewport_rect := get_viewport_rect()
	var center: Vector2 = world_view.screen_point(contact_point, contact_height)
	var ahead: Vector2 = world_view.screen_point(contact_point + _direction * 64.0, contact_height)
	var angle := (ahead - center).angle()
	var remaining := clampf(_flash_time / FLASH_SECONDS[_strength], 0.0, 1.0)
	var scale := clampf(viewport_rect.size.y / 640.0, 0.65, 2.0) * (1.0 + 0.20 * _strength)
	var opacity := lerpf(0.84, 0.97, remaining)
	draw_rect(viewport_rect, Color(0.008, 0.009, 0.015, opacity))
	var ink := Color(1.0, 1.0, 1.0, lerpf(0.62, 1.0, remaining))
	for i in range(10 + 2 * _strength):
		var ray_angle := angle + float(i) * TAU / (10.0 + 2.0 * _strength)
		var ray := Vector2.from_angle(ray_angle + sin(float(i) * 8.4) * 0.14)
		var across := ray.orthogonal()
		var inner := center + ray * (14.0 + float(i % 3) * 4.0) * scale
		var outside := center + ray * (73.0 + float(i % 4) * 16.0 + remaining * 23.0) * scale
		var elbow := inner.lerp(outside, 0.63)
		draw_colored_polygon(PackedVector2Array([inner, elbow + across * 2.6 * scale,
			outside, elbow - across * 1.2 * scale]), ink)
	var axis := Vector2.from_angle(angle)
	var cross := axis.orthogonal()
	draw_colored_polygon(PackedVector2Array([center + axis * 26.0 * scale, center + cross * 4.0 * scale,
		center - axis * 19.0 * scale, center - cross * 4.0 * scale]), ink)
	draw_colored_polygon(PackedVector2Array([center + cross * 17.0 * scale, center - axis * 3.0 * scale,
		center - cross * 16.0 * scale, center + axis * 3.0 * scale]), ink)
	draw_circle(center, 4.0 * scale, ink)

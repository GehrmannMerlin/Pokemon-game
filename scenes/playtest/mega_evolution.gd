extends Node2D

const WATER_SHADER = preload("res://assets/pokemon/vfx/mega-evolution-water.gdshader")
const DURATION := 132
const SWITCH_FRAME := 69
const EFFECT_SIZE := Vector2(336, 368)
const ANCHOR := Vector2(168, 330)
const FOAM := Color("#c3f3ff")
const WATER := Color("#3dc9f3")

var _surface := ShaderMaterial.new()
var _tick := 0.0
var _rise := 0.0
var _lift := 0.0
var _fade := 1.0


func _ready() -> void:
	var column := ColorRect.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.position = -ANCHOR
	column.size = EFFECT_SIZE
	_surface.shader = WATER_SHADER
	column.material = _surface
	add_child(column)


func play_frame(tick: int) -> void:
	_tick = float(tick)
	var growth := clampf((_tick - 17.0) / 60.0, 0.0, 1.0)
	var height := 291.0 * pow(growth, 1.49) + 9.0 * smoothstep(75.0, 88.0, _tick)
	# The top of the effect fits the view even when evolution starts along the far edge.
	var canvas := get_global_transform_with_canvas()
	var overhead := (canvas.origin.y - 55.0) / canvas.y.length()
	_rise = height * clampf(overhead / 310.0, 0.50, 1.0)
	_lift = smoothstep(88.0, 117.0, _tick)
	_fade = 1.0 - smoothstep(93.0, 122.0, _tick)
	_surface.set_shader_parameter("effect_frame", _tick)
	_surface.set_shader_parameter("rise", _rise)
	_surface.set_shader_parameter("lift", _lift)
	_surface.set_shader_parameter("fade", _fade)
	queue_redraw()


func _draw() -> void:
	if _rise < 10.0 or _fade <= 0.0:
		return
	for index in range(88):
		var seed := _sample(index)
		var lifetime := 23.0 + _sample(index + 151) * 22.0
		var start := 17.0 + _sample(index + 257) * 22.0
		if _tick < start:
			continue
		var age := fposmod(_tick - start + seed * lifetime, lifetime)
		var height := age * (4.8 + 4.7 * seed)
		if height > _rise + 18.0 or height < _rise * 0.72 * _lift - 8.0:
			continue
		var angle := seed * TAU + _tick * (0.18 + 0.07 * seed)
		var level := clampf(height / _rise, 0.0, 1.0)
		var radius := (44.0 + 64.0 * pow(level, 0.72)) * (0.76 + 0.45 * seed)
		var drop := Vector2(cos(angle) * radius, -height + sin(angle) * radius * 0.12)
		var opacity := _fade * smoothstep(0.0, 3.0, age) * (1.0 - smoothstep(0.68, 1.0, age / lifetime))
		draw_circle(drop, 0.9 + seed * 1.35, Color(WATER, opacity * 0.64))
		draw_circle(drop + Vector2(0.0, -0.65), 0.55 + seed * 0.72, Color(FOAM, opacity * 0.82))


static func _sample(index: int) -> float:
	return fposmod(sin(float(index) * 17.175 + 8.13) * 43758.52, 1.0)

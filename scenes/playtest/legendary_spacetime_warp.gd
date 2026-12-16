extends ColorRect
## One optional screen-texture draw BEHIND the move art and HUD. The bridge calls
## clear_frame once before submitting shots. Overlapping effects share the pass;
## never accumulate tint or leave a cached image over the next stage.

const SHADER := preload("res://scenes/playtest/legendary_spacetime_warp.gdshader")
var _rank := 0.0


func _init() -> void:
	name = "LegendaryBackgroundBend"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	material = mat
	hide()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func clear_frame() -> void:
	_rank = 0.0
	hide()


func submit(fx: Dictionary, pivot: Vector2, axis: Vector2, span: float, width: float,
		power: float, elapsed: float) -> void:
	var rank := power + (1.0 if fx.phase == "hit" else 0.0)
	if power < .006 or rank <= _rank:
		return
	_rank = rank
	var guards: PackedVector2Array = fx.get("guards", PackedVector2Array())
	var mat := material as ShaderMaterial
	mat.set_shader_parameter("slice_mode", fx.key == "spacial_rend")
	mat.set_shader_parameter("source_point", fx.origin)
	mat.set_shader_parameter("pivot", pivot)
	mat.set_shader_parameter("axis", axis)
	mat.set_shader_parameter("span", span)
	mat.set_shader_parameter("width", width)
	mat.set_shader_parameter("power", power)
	mat.set_shader_parameter("elapsed", elapsed)
	mat.set_shader_parameter("guard_radius", clampf(fx.scale * 69.0, 23, 93))
	mat.set_shader_parameter("guard_a", guards[0] if guards.size() > 0 else fx.origin)
	mat.set_shader_parameter("guard_b", guards[1] if guards.size() > 1 else fx.head)
	mat.set_shader_parameter("extent", size if size.x > 0 else fx.bounds.size)
	show()

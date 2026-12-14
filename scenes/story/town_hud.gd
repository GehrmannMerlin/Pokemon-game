extends "res://scenes/ui/arena_menu.gd"

signal home_requested
signal entry_selected(index: int)

const NAMES := ["图鉴", "地图", "背包", "卡片", "设置", "存档", "退出"]
const ICONS := ["poke-radar", "town-map", "explorer-kit", "pass", "vs-recorder", "journal", "eject-button"]
const EDGE := Color("#281f23")
const ORIGIN := Vector2(448, 619)
const PITCH := 49
const HALF := 171.5

var title := ""
var trainer_name := ""
var expanded := false
var _progress := 0.0
var _projection := Control.new()
var _entries := Control.new()
var _motion: Tween
var _panel_view: Panel
var _capsule := Button.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	super._ready()
	_projection.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(canvas, _projection, Rect2(0, 0, 896, 640))
	_projection.draw.connect(_draw_projection)
	_projection.hide()
	_entries.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_entries.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_place(_projection, _entries, Rect2(277, 523, 343, 64))
	for i in NAMES.size():
		var button := Button.new()
		button.name = ICONS[i]
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		button.add_theme_stylebox_override("hover", UI.box(Color("#ffffff55"), Color.TRANSPARENT, 5, 0))
		button.add_theme_stylebox_override("pressed", UI.box(Color("#27775255"), Color.TRANSPARENT, 5, 0))
		_place(_entries, button, Rect2(i * PITCH + 1, 0, 47, 64))
		var icon := TextureRect.new()
		icon.texture = load("res://assets/ui/showdown/menu/%s.png" % ICONS[i])
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(button, icon, Rect2(3, 2, 40, 40))
		_label(button, NAMES[i], Rect2(0, 41, 47, 18), 12, EDGE, false, HORIZONTAL_ALIGNMENT_CENTER)
		button.pressed.connect(_select.bind(i))
	_capsule.text = "菜单"
	_capsule.name = "Menu"
	_capsule.focus_mode = Control.FOCUS_NONE
	_capsule.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed"]:
		var fill := Color("#10253888") if state == "normal" else Color("#102538cf")
		_capsule.add_theme_stylebox_override(state, UI.box(fill, Color("#ffffffaa"), 11, 1))
		_capsule.add_theme_color_override("font_" + ("" if state == "normal" else state + "_") + "color", Color.WHITE)
	_place(canvas, _capsule, Rect2(420, 608, 56, 22))
	_capsule.pressed.connect(_open_menu)


func _draw_background() -> void:
	pass


func _open_menu() -> void:
	if expanded:
		return
	# 原作菜单框弹出播 SE_WIN_OPEN（overworld.c），归档为 ui/se_win_open。
	Sfx.play(self, Sfx.WIN_OPEN, -11.0)
	expanded = true
	_capsule.hide()
	_animate(0.0)
	_projection.show()
	_motion = create_tween()
	_motion.tween_method(_animate, 0.0, 1.0, 0.38)


func _collapse_menu() -> void:
	_motion = create_tween()
	_motion.tween_method(_animate, 1.0, 0.0, 0.27)
	_motion.tween_callback(func():
		_projection.hide()
		_capsule.show()
		expanded = false
	)


func _animate(value: float) -> void:
	_progress = value
	_entries.visible = value > 0.87
	_entries.modulate.a = smoothstep(0.87, 1.0, value)
	_entries.scale.x = smoothstep(0.38, 1, value)
	_entries.position.x = roundf(448 - HALF * _entries.scale.x)
	_projection.queue_redraw()


func _draw_projection() -> void:
	var lift := smoothstep(0, 0.42, _progress)
	var spread := smoothstep(0.38, 1, _progress)
	var center := ORIGIN - Vector2(0, 64 * lift)
	var half := HALF * spread
	var radius := 40.0 * lift
	if radius < 1:
		return
	_projection.draw_colored_polygon(PackedVector2Array([ORIGIN + Vector2(-20, 0), center + Vector2(-half - radius, 0),
		center + Vector2(half + radius, 0), ORIGIN + Vector2(20, 0)]), Color(0.7, 1, 0.97, 0.22 * lift))
	_projection.draw_set_transform(center, 0, Vector2.ONE * lift)
	half /= lift
	var bar := Rect2(-half, -40, half * 2, 80)
	if half > 0:
		_projection.draw_rect(bar, EDGE)
		_projection.draw_rect(Rect2(-half, -37, half * 2, 74), Color("#76d49a"))
		_projection.draw_rect(Rect2(-half, -37, half * 2, 6), Color("#a0edb7"))
		_projection.draw_rect(Rect2(-half, 32, half * 2, 5), Color("#49aa78"))
	for side in [-1, 1]:
		var edge := Vector2(side * half, 0)
		var angle := PI if side < 0 else 0.0
		for ring in [[40, EDGE], [36, Color("#ed4044") if side < 0 else Color.WHITE], [17, EDGE], [11, Color.WHITE]]:
			var points := PackedVector2Array()
			for step in 33:
				points.append(edge + Vector2.from_angle(angle - PI / 2 + step * PI / 32) * float(ring[0]))
			_projection.draw_colored_polygon(points, ring[1])
		if half > 0:
			_projection.draw_line(edge - Vector2(0, 38), edge + Vector2(0, 38), EDGE, 3)
	if half == 0:
		_projection.draw_circle(Vector2.ZERO, 11, Color.WHITE)
	_projection.draw_set_transform(Vector2.ZERO)


func _select(index: int) -> void:
	if not expanded or _motion.is_running():
		return
	# 确认用 SE_PIN（ui/se_confirm），光标移动才用 SE_SELECT。
	Sfx.play(self, Sfx.CONFIRM, -12.0)
	close_page(true)
	if index == 6:
		_collapse_menu()
	else:
		entry_selected.emit(index)


func show_dex() -> void:
	var dex := preload("res://scenes/playtest/main.tscn").instantiate()
	dex.dex_only = true
	dex.launcher_requested.connect(func():
		dex.queue_free()
		_projection.show()
	)
	_projection.hide()
	add_child(dex)


## quiet = true 时只收回面板不出声（换页、确认后开关面板已经播过音了）。
func close_page(quiet := false) -> void:
	if is_instance_valid(_panel_view):
		if not quiet:
			Sfx.play(self, Sfx.CANCEL, -13.0)
		_panel_view.hide()
		_panel_view.queue_free()
		_panel_view = null


func show_page(index: int, message: String) -> Panel:
	close_page(true)
	_panel_view = _panel(canvas, Rect2(276, 330, 344, 168), UI.box(Color("#fffdf3fa"), EDGE, 9, 3))
	_label(_panel_view, NAMES[index], Rect2(18, 9, 240, 28), 20)
	_button(_panel_view, "Close", "关闭", Rect2(272, 8, 62, 30), close_page, &"quiet", 12)
	_paragraph(_panel_view, message, Rect2(18, 47, 308, 65), 16)
	return _panel_view


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if is_instance_valid(_panel_view):
			close_page()
		elif not expanded:
			home_requested.emit()

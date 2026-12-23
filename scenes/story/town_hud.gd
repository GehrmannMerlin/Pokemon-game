extends "res://scenes/ui/arena_menu.gd"

signal home_requested
signal entry_selected(index: int)
signal destination_selected(map_id: StringName, spawn_cell: Vector2i)

const NAMES := ["图鉴", "地图", "背包", "卡片", "设置", "存档", "退出"]
const ICONS := ["poke-radar", "town-map", "explorer-kit", "pass", "vs-recorder", "journal", "eject-button"]
const Look := preload("res://scripts/lobby/lobby_skin.gd")
const MENU_ART := ["navigation/rule-book", "navigation/town-map", "navigation/seal-bag",
	"menu/pass", "navigation/machine-part", "menu/journal", "menu/eject-button"]
var _active_style := UI.box(Color("#48332b"), Look.ORANGE_HOVER, 7, 1)
var _idle_style := StyleBoxEmpty.new()
var _dock_style := UI.box(Look.PANEL, Look.LINE, 12, 1)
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
var _panel_view: Control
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
		button.add_theme_stylebox_override("normal", _idle_style)
		button.add_theme_stylebox_override("hover", UI.box(Look.ROW_HOVER, Color.TRANSPARENT, 5, 0))
		button.add_theme_stylebox_override("pressed", UI.box(Look.ORANGE_DARK, Color.TRANSPARENT, 5, 0))
		_place(_entries, button, Rect2(i * PITCH + 1, 0, 47, 64))
		var icon := TextureRect.new()
		icon.texture = load("res://assets/ui/showdown/%s.png" % MENU_ART[i])
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(button, icon, Rect2(8, 4, 32, 32))
		_label(button, NAMES[i], Rect2(0, 41, 47, 18), 12, Look.INK, false, HORIZONTAL_ALIGNMENT_CENTER)
		button.pressed.connect(_select.bind(i))
	_capsule.add_theme_font_override("font", UI.PIXEL_FONT)
	_capsule.add_theme_font_size_override("font_size", 13)
	_capsule.text = "菜单"
	_capsule.name = "Menu"
	_capsule.focus_mode = Control.FOCUS_NONE
	_capsule.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed"]:
		var fill := Look.PANEL if state == "normal" else Look.ROW_HOVER
		_capsule.add_theme_stylebox_override(state, UI.box(fill, Look.LINE, 11, 1))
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
	if lift <= 0.01:
		return
	var extent := Vector2(half + 10.0 * lift, 40.0 * lift)
	_projection.draw_style_box(_dock_style, Rect2(center - extent, extent * 2.0))


func style_volume(slider: HSlider) -> void:
	for state in ["slider", "grabber_area", "grabber_area_highlight"]:
		var color := UI.LINE if state == "slider" else UI.ACCENT
		var track := UI.box(color, color, 3, 0)
		track.content_margin_top = 3
		track.content_margin_bottom = 3
		slider.add_theme_stylebox_override(state, track)
	for state in ["grabber", "grabber_highlight"]:
		slider.add_theme_icon_override(state, UI.pokeball_icon())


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
		for entry in _entries.get_children():
			entry.add_theme_stylebox_override("normal", _idle_style)
		if not quiet:
			Sfx.play(self, Sfx.CANCEL, -13.0)
		_panel_view.hide()
		_panel_view.queue_free()
		_panel_view = null


func show_page(index: int, message: String) -> Panel:
	close_page(true)
	_entries.get_child(index).add_theme_stylebox_override("normal", _active_style)
	_panel_view = _panel(canvas, Rect2(276, 330, 344, 168), UI.card(8, UI.CARD_SOFT))
	_texture(_panel_view, load("res://assets/ui/showdown/%s.png" % MENU_ART[index]), Rect2(16, 10, 24, 24), true)
	_label(_panel_view, NAMES[index], Rect2(48, 9, 200, 28), 18, UI.INK, true)
	_fill(_panel_view, Rect2(18, 44, 308, 1), UI.LINE, 0)
	_button(_panel_view, "Close", "关闭", Rect2(272, 8, 62, 30), close_page, &"quiet", 12)
	_paragraph(_panel_view, message, Rect2(18, 55, 308, 52), 16)
	return _panel_view as Panel


func show_region_map(current_map_id: StringName, current_map_name: String, destinations: Array) -> void:
	close_page(true)
	_panel_view = Control.new()
	_panel_view.name = "HoennRegionMapPage"
	_panel_view.mouse_filter = Control.MOUSE_FILTER_STOP
	_place(canvas, _panel_view, Rect2(0, 0, 896, 640))
	var shade := ColorRect.new()
	shade.color = Color("#141413d9")
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_place(_panel_view, shade, Rect2(0, 0, 896, 640))
	var card := _panel(_panel_view, Rect2(26, 40, 844, 560), UI.card(8, UI.CARD_SOFT))
	_texture(card, preload("res://assets/ui/showdown/navigation/town-map.png"), Rect2(20, 24, 32, 32), true)
	_label(card, "丰缘地区地图", Rect2(60, 18, 310, 42), 24, UI.INK, true)
	_label(card, "当前位置  " + current_map_name, Rect2(426, 23, 302, 32), 14,
		UI.INK_SOFT, false, HORIZONTAL_ALIGNMENT_RIGHT)
	_button(card, "CloseRegionMap", "关闭", Rect2(746, 22, 76, 34), close_page, &"quiet", 12)
	_fill(card, Rect2(22, 76, 800, 1), UI.LINE, 0)
	var map_panel := _panel(card, Rect2(22, 100, 542, 392), UI.box(Color("#5f9eaa"), UI.LINE, 8, 1))
	var map_view = preload("res://scenes/story/hoenn_region_map.gd").new()
	map_view.configure(current_map_id, destinations)
	map_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	map_view.destination_selected.connect(_request_destination)
	_place(map_panel, map_view, Rect2(5, 5, 532, 382))
	var list_panel := _panel(card, Rect2(578, 100, 244, 392), UI.sunken(8))
	_label(list_panel, "选择城镇", Rect2(12, 8, 130, 26), 16, UI.INK, true)
	_label(list_panel, "橙色为当前位置  灰色暂不可达", Rect2(12, 33, 220, 22), 12, UI.INK_SOFT)
	for index in range(destinations.size()):
		var destination: Dictionary = destinations[index]
		var column := int(index / 8)
		var row := index % 8
		var map_id := StringName(destination.get("map_id", &""))
		var spawn_cell: Vector2i = destination.get("spawn_cell", Vector2i(-1, -1))
		var button := _button(list_panel, "HoennTown_%02d" % (index + 1), "%02d  %s" % [index + 1, destination.get("name", "")],
			Rect2(10 + column * 115, 62 + row * 37, 110, 32), _request_destination.bind(map_id, spawn_cell),
			&"primary" if map_id == current_map_id else &"secondary", 12)
		button.disabled = not bool(destination.get("available", false))
		button.tooltip_text = String(destination.get("name", "")) if not button.disabled else "此城镇地图尚未接入"
	_label(card, "选择地图编号或城镇名称即可传送", Rect2(24, 512, 530, 28), 14, UI.INK_SOFT)
	_label(card, "Esc  返回", Rect2(596, 512, 224, 28), 14, UI.INK_SOFT, false, HORIZONTAL_ALIGNMENT_RIGHT)


func _request_destination(map_id: StringName, spawn_cell: Vector2i) -> void:
	if map_id.is_empty() or spawn_cell.x < 0:
		return
	Sfx.play(self, Sfx.CONFIRM, -12.0)
	close_page(true)
	destination_selected.emit(map_id, spawn_cell)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if is_instance_valid(_panel_view):
			close_page()
		elif not expanded:
			home_requested.emit()

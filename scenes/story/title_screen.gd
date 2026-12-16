extends Control

signal story_requested
signal free_battle_requested

const COVER := preload("res://assets/ui/infinite-war-title-plate.png")
const TITLE_MUSIC := preload("res://assets/audio/title-bgm.mp3")
const UI := preload("res://scripts/ui/ui_kit.gd")
const BUTTON_EXTENT := Vector2(208.0, 40.0)
const BUTTON_TOP_RATIO := 0.735
const BUTTON_GAP := 10.0
const BUTTON_FONT_SIZE := 20

var _story_button: Button
var _battle_button: Button
var _music := AudioStreamPlayer.new()
var _request_sent := false
## 初始 grab_focus 不应该发声，进入页面之后才允许焦点移动音效。
var _focus_sound_armed := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	resized.connect(_layout_buttons)
	get_viewport().size_changed.connect(_layout_buttons)
	_build_buttons()
	_music.name = "TitleMusic"
	_music.stream = TITLE_MUSIC
	_music.volume_db = -10.0
	_music.bus = &"Music"
	add_child(_music)
	_music.play()
	_layout_buttons()
	_story_button.grab_focus()
	_focus_sound_armed = true


func _play_focus_sound() -> void:
	if _focus_sound_armed:
		Sfx.play(self, Sfx.SELECT)


func _build_buttons() -> void:
	_story_button = _make_button("开始游戏", "StoryButton")
	_battle_button = _make_button("自由对战", "FreeBattleButton")
	_story_button.pressed.connect(_request_story)
	_battle_button.pressed.connect(_request_free_battle)
	_story_button.focus_neighbor_bottom = _story_button.get_path_to(_battle_button)
	_battle_button.focus_neighbor_top = _battle_button.get_path_to(_story_button)
	# 方向键在两个按钮间移动焦点时播 SE_SELECT（原作菜单移动音效）。
	_story_button.focus_entered.connect(func(): _play_focus_sound())
	_battle_button.focus_entered.connect(func(): _play_focus_sound())


func _make_button(caption: String, node_name: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = caption
	button.focus_mode = Control.FOCUS_ALL
	button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", UI.PIXEL_FONT)
	button.add_theme_font_size_override("font_size", BUTTON_FONT_SIZE)
	for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color",
			&"font_focus_color", &"font_hover_pressed_color"]:
		button.add_theme_color_override(state, Color("#fff5d7"))
	button.add_theme_color_override("font_disabled_color", Color("#a7b1bc"))
	button.add_theme_stylebox_override("normal", _button_box(Color("#394653"), Color("#17212b"), 5))
	button.add_theme_stylebox_override("hover", _button_box(Color("#536678"), Color("#17212b"), 5))
	button.add_theme_stylebox_override("pressed", _button_box(Color("#2d3842"), Color("#111820"), 3))
	button.add_theme_stylebox_override("hover_pressed", _button_box(Color("#2d3842"), Color("#111820"), 3))
	button.add_theme_stylebox_override("disabled", _button_box(Color("#313b44"), Color("#252c32"), 3))
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color.TRANSPARENT
	focus.border_color = Color("#ffe17a")
	focus.set_border_width_all(2)
	focus.set_corner_radius_all(0)
	focus.set_expand_margin_all(2.0)
	button.add_theme_stylebox_override("focus", focus)
	var bevel := Control.new()
	bevel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(bevel)
	bevel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bevel.resized.connect(bevel.queue_redraw)
	bevel.draw.connect(func():
		var width := bevel.size.x
		var height := bevel.size.y
		bevel.draw_rect(Rect2(2, 2, width - 4, 2), Color("#9aadb9"))
		bevel.draw_rect(Rect2(2, 4, 2, height - 9), Color("#657b8c"))
		bevel.draw_rect(Rect2(width - 4, 4, 2, height - 9), Color("#28343f"))
	)
	add_child(button)
	return button


func _button_box(fill: Color, edge: Color, depth: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(2)
	style.border_width_bottom = depth
	style.set_corner_radius_all(0)
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0 + maxi(0, depth - 2)
	return style


func _layout_buttons() -> void:
	if _story_button == null or _battle_button == null:
		return
	var cover := _cover_bounds(size)
	var button_width := minf(BUTTON_EXTENT.x, maxf(180.0, cover.size.x - 40.0))
	var extent := Vector2(button_width, BUTTON_EXTENT.y)
	var x := floorf((size.x - button_width) * 0.5)
	var y := floorf(minf(cover.position.y + cover.size.y * BUTTON_TOP_RATIO,
		cover.end.y - BUTTON_EXTENT.y * 2.0 - BUTTON_GAP - 10.0))
	_story_button.position = Vector2(x, y)
	_story_button.size = extent
	_battle_button.position = Vector2(x, y + BUTTON_EXTENT.y + BUTTON_GAP)
	_battle_button.size = extent
	queue_redraw()


func _cover_bounds(area: Vector2) -> Rect2:
	var cover_size := COVER.get_size()
	var fit := minf(area.x / cover_size.x, area.y / cover_size.y)
	var fitted := cover_size * fit
	return Rect2((area - fitted) * 0.5, fitted)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	draw_texture_rect(COVER, _cover_bounds(size), false)


func show_loading() -> void:
	_story_button.release_focus()
	_story_button.disabled = true
	_story_button.mouse_default_cursor_shape = Control.CURSOR_ARROW
	_story_button.add_theme_color_override("font_disabled_color", Color("#fff5d7"))
	_story_button.text = "正在进入未白镇…"
	_battle_button.hide()


func _request_story() -> void:
	if _request_sent:
		return
	_request_sent = true
	Sfx.play(self, Sfx.CONFIRM, -11.0)
	_music.stop()
	story_requested.emit()


func _request_free_battle() -> void:
	if _request_sent:
		return
	_request_sent = true
	Sfx.play(self, Sfx.CONFIRM, -11.0)
	_music.stop()
	free_battle_requested.emit()

extends Control
## 宣传封面。保留封面图、Logo 比例与音乐；任意有效按键进入玩家大厅。

signal continue_requested

const COVER := preload("res://assets/ui/infinite-war-title-plate.png")
const TITLE_MUSIC_PATH := "res://assets/audio/title-bgm.mp3"
const UI := preload("res://scripts/ui/ui_kit.gd")
const PROMPT := "PRESS ANY KEY"
const PROMPT_BASELINE_RATIO := 0.86
const PROMPT_FONT_SIZE := 24
const PULSE_SECONDS := 1.6
const PULSE_MIN_ALPHA := 0.55

var _music := AudioStreamPlayer.new()
var _request_sent := false
var _prompt_clock := PULSE_SECONDS * 0.5


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	resized.connect(queue_redraw)
	_music.name = "TitleMusic"
	if ResourceLoader.exists(TITLE_MUSIC_PATH):
		_music.stream = load(TITLE_MUSIC_PATH) as AudioStream
	_music.volume_db = -10.0
	_music.bus = &"Music"
	add_child(_music)
	if _music.stream != null:
		_music.play()
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	_prompt_clock = fmod(_prompt_clock + delta, PULSE_SECONDS)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if _request_sent:
		return
	if not _is_continue_event(event):
		return
	get_viewport().set_input_as_handled()
	_request_continue()


## 接受首次非重复键盘按下、鼠标左键或手柄按钮；忽略移动、滚轮、松开与按键回声。
func _is_continue_event(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key != null:
		return key.pressed and not key.echo
	var mouse := event as InputEventMouseButton
	if mouse != null:
		return mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT
	var pad := event as InputEventJoypadButton
	if pad != null:
		return pad.pressed
	return false


func _request_continue() -> void:
	if _request_sent:
		return
	_request_sent = true
	Sfx.play(self, Sfx.CONFIRM, -11.0)
	_music.stop()
	continue_requested.emit()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	var cover := _cover_bounds(size)
	draw_texture_rect(COVER, cover, false)
	var prompt_y := roundf(cover.position.y + cover.size.y * PROMPT_BASELINE_RATIO)
	var wave := 0.5 + 0.5 * sin(_prompt_clock / PULSE_SECONDS * TAU - PI * 0.5)
	var alpha := lerpf(PULSE_MIN_ALPHA, 1.0, wave)
	var font := UI.PIXEL_FONT
	var extent := font.get_string_size(PROMPT, HORIZONTAL_ALIGNMENT_LEFT, -1, PROMPT_FONT_SIZE)
	var x := roundf(size.x * 0.5 - extent.x * 0.5)
	draw_string(font, Vector2(x, prompt_y), PROMPT, HORIZONTAL_ALIGNMENT_LEFT, -1,
		PROMPT_FONT_SIZE, Color(1.0, 1.0, 1.0, alpha))


func _cover_bounds(area: Vector2) -> Rect2:
	var cover_size := COVER.get_size()
	var fit := minf(area.x / cover_size.x, area.y / cover_size.y)
	var fitted := cover_size * fit
	return Rect2((area - fitted) * 0.5, fitted)

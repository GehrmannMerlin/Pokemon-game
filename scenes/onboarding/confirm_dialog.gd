extends Control
## 模态二次确认：默认焦点在取消，Esc 取消，确认才发出 confirmed。

signal confirmed
signal cancelled

const Look = preload("res://scripts/lobby/lobby_skin.gd")
const PosterButton = preload("res://scripts/lobby/poster_button.gd")
const CANVAS := Vector2(896.0, 640.0)
const PANEL_SIZE := Vector2(520.0, 260.0)

var _title := "确认操作"
var _message := ""
var _confirm_text := "确认"
var _cancel_text := "取消"
var _input_guard_until := 0


func setup(title: String, message_text: String, confirm_text: String = "确认", cancel_text: String = "取消") -> void:
	_title = title
	_message = message_text
	_confirm_text = confirm_text
	_cancel_text = cancel_text


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size = CANVAS
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_input_guard_until = Time.get_ticks_msec() + 120
	_build()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.055, 0.055, 0.05, 0.82)
	dim.position = Vector2.ZERO
	dim.size = CANVAS
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var panel := Control.new()
	panel.position = ((CANVAS - PANEL_SIZE) * 0.5).floor()
	panel.size = PANEL_SIZE
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	var bg := ColorRect.new()
	bg.color = Color.TRANSPARENT
	bg.position = Vector2.ZERO
	bg.size = PANEL_SIZE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.draw.connect(func() -> void:
		Look.surface(bg, Rect2(Vector2.ZERO, PANEL_SIZE), Look.PANEL_SOFT, Look.LINE, 12)
		bg.draw_rect(Rect2(2, 2, PANEL_SIZE.x - 4, 48), Color(1, 1, 1, 0.035))
		Look.draw_text(bg, 26.0, 34.0, _title, 20, Look.INK, 2)
		var y := 86.0
		for line: String in _message.split("\n"):
			Look.draw_text(bg, 28.0, y, line, 14, Look.INK, 0)
			y += 24.0)
	panel.add_child(bg)
	var cancel := PosterButton.new()
	cancel.name = "ConfirmCancel"
	cancel.variant = "secondary"
	cancel.payload = {"text": _cancel_text}
	cancel.position = Vector2(28, PANEL_SIZE.y - 60)
	cancel.size = Vector2(132, 40)
	cancel.focus_mode = Control.FOCUS_ALL
	panel.add_child(cancel)
	var confirm := PosterButton.new()
	confirm.name = "ConfirmOk"
	confirm.variant = "primary"
	confirm.payload = {"text": _confirm_text}
	confirm.position = Vector2(PANEL_SIZE.x - 28 - 156, PANEL_SIZE.y - 60)
	confirm.size = Vector2(156, 40)
	confirm.focus_mode = Control.FOCUS_ALL
	panel.add_child(confirm)
	cancel.focus_next = cancel.get_path_to(confirm)
	cancel.focus_previous = cancel.get_path_to(confirm)
	confirm.focus_next = confirm.get_path_to(cancel)
	confirm.focus_previous = confirm.get_path_to(cancel)
	cancel.pressed.connect(func(): cancelled.emit())
	confirm.pressed.connect(func(): confirmed.emit())
	cancel.grab_focus()


func _input(event: InputEvent) -> void:
	if Time.get_ticks_msec() < _input_guard_until:
		if (event is InputEventKey and event.pressed) or (event is InputEventJoypadButton and event.pressed) \
				or (event is InputEventMouseButton and event.pressed):
			get_viewport().set_input_as_handled()
			return
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	if (key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE) \
			or (pad != null and pad.pressed and pad.button_index == JOY_BUTTON_B):
		get_viewport().set_input_as_handled()
		Sfx.play(self, Sfx.CANCEL, -13.0)
		cancelled.emit()

extends Control
## 海报风格通用分流页：草稿选择、异常恢复、排他锁提示。
## 只发出动作 ID，导航与存档操作由启动器处理。

signal action_selected(action_id: String)
signal cancelled

const Look = preload("res://scripts/lobby/lobby_skin.gd")
const PosterButton = preload("res://scripts/lobby/poster_button.gd")
const CANVAS := Vector2(896.0, 640.0)


class DrawLayer extends Control:
	var painter: Callable

	func _draw() -> void:
		if painter.is_valid():
			painter.call(self)


var _title := ""
var _subtitle := ""
var _message := ""
var _actions: Array = []
var _buttons: Array[Control] = []
var _notice := ""
var _input_guard_until := 0
var _anchor := ""


func setup(title: String, subtitle: String, message_text: String, actions: Array, anchor: String = "") -> void:
	_title = title
	_subtitle = subtitle
	_message = message_text
	_actions = actions.duplicate(true)
	_anchor = anchor


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	_input_guard_until = Time.get_ticks_msec() + 150
	_build()


func show_notice(text: String) -> void:
	_notice = text
	queue_redraw()


func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_buttons.clear()
	var count := _actions.size()
	var button_w := 190.0
	var gap := 14.0
	var total := float(count) * button_w + float(maxi(0, count - 1)) * gap
	var start_x := (CANVAS.x - total) * 0.5
	for index in count:
		var info: Dictionary = _actions[index]
		var button := PosterButton.new()
		button.name = "EntryAction_%s" % String(info.id)
		button.variant = String(info.get("variant", "secondary"))
		button.payload = {"text": String(info.label)}
		button.position = Vector2(start_x + float(index) * (button_w + gap), 520.0)
		button.size = Vector2(button_w, 46)
		button.focus_mode = Control.FOCUS_ALL
		button.pressed.connect(func(): action_selected.emit(String(info.id)))
		add_child(button)
		_buttons.append(button)
	for i in _buttons.size():
		_buttons[i].focus_next = _buttons[i].get_path_to(_buttons[(i + 1) % _buttons.size()])
		_buttons[i].focus_previous = _buttons[i].get_path_to(_buttons[(i - 1 + _buttons.size()) % _buttons.size()])
	if not _buttons.is_empty():
		var target := _buttons[0]
		for button in _buttons:
			if button.name == "EntryAction_%s" % _anchor:
				target = button
		target.grab_focus()
	queue_redraw()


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


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, CANVAS), Look.BG)
	var panel := Rect2(176, 112, 544, 360)
	Look.surface(self, panel, Look.PANEL, Look.LINE, 14)
	Look.draw_text(self, panel.position.x + 36.0, panel.position.y + 56.0, _title, 32, Look.INK, 2)
	Look.draw_text(self, panel.position.x + 38.0, panel.position.y + 86.0, _subtitle, 13, Look.GOLD_SOFT, 1)
	draw_line(Vector2(panel.position.x + 36.0, panel.position.y + 104.0), Vector2(panel.position.x + panel.size.x - 36.0, panel.position.y + 104.0), Look.LINE, 1.0)
	var y := panel.position.y + 140.0
	for line: String in _message.split("\n"):
		Look.draw_text(self, panel.position.x + 38.0, y, line, 15, Look.INK, 0)
		y += 26.0
	Look.draw_text(self, 176.0, 494.0, "方向键移动焦点  确认键执行  Esc 返回", 12, Look.FAINT, 0)
	if not _notice.is_empty():
		var width := maxf(280.0, Look.text_size(_notice, 14, 2).x + 44.0)
		var rect := Rect2(roundf(CANVAS.x * 0.5 - width * 0.5), 72.0, width, 34.0)
		draw_rect(rect, Color("#2A1A24"))
		Look.draw_border_rect(self, rect, Look.ORANGE_HOVER, 2.0)
		Look.draw_text_centered(self, rect, _notice, 14, Look.GOLD_SOFT, 2)

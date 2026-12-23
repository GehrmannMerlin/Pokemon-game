extends Control
## 剧情模式选槽：三个独立剧情档位。只提交新建、继续、恢复备份与导入旧位置意图。

signal back_requested
signal new_story_requested(slot_id: String)
signal continue_story_requested(slot_id: String)
signal import_story_requested(slot_id: String)
signal continue_safe_requested(slot_id: String, map_id: String, spawn_id: String)

const Look = preload("res://scripts/lobby/lobby_skin.gd")
const PosterButton = preload("res://scripts/lobby/poster_button.gd")
const MapCatalog = preload("res://scripts/maps/map_catalog.gd")
const Service = preload("res://scripts/save/player_save_service.gd")

const CANVAS := Vector2(896.0, 640.0)
const SLOT_X := [24.0, 312.0, 600.0]
const CARD_Y := 108.0
const CARD_W := 272.0
const CARD_H := 432.0


class DrawLayer extends Control:
	var painter: Callable

	func _draw() -> void:
		if painter.is_valid():
			painter.call(self)


var _service: RefCounted
var _slots: Array[Dictionary] = []
var _buttons: Array[Control] = []
var _focus_buttons: Array[Control] = []
var _notice := ""
var _notice_serial := 0
var _modal: Control
var _modal_payload: Dictionary = {}
var _input_guard_until := 0


func setup(service: RefCounted) -> void:
	_service = service


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	_input_guard_until = Time.get_ticks_msec() + 150
	refresh()


func refresh(focus_key: String = "") -> void:
	if _modal != null:
		_close_modal(false)
	_slots = _service.list_story_slots() if _service != null else []
	_build()
	queue_redraw()
	if not focus_key.is_empty():
		for button in _focus_buttons:
			if button.name == focus_key:
				button.grab_focus()
				return
	if not _focus_buttons.is_empty():
		_focus_buttons[0].grab_focus()


func show_error(message: String) -> void:
	_notice = message
	_notice_serial += 1
	queue_redraw()
	var serial := _notice_serial
	var timer := get_tree().create_timer(4.0)
	timer.timeout.connect(func() -> void:
		if serial == _notice_serial and _notice == message:
			_notice = ""
			queue_redraw())


func show_safe_prompt(slot_id: String, map_id: String, spawn_id: String, message: String) -> void:
	_modal_payload = {"slot_id": slot_id, "map_id": map_id, "spawn_id": spawn_id, "message": message}
	_open_modal()


func _clear_children() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_buttons.clear()
	_focus_buttons.clear()


func _make_button(key: String, variant: String, rect: Rect2, payload: Dictionary) -> Button:
	var button := PosterButton.new()
	button.name = key
	button.variant = variant
	button.payload = payload
	button.position = rect.position
	button.size = rect.size
	button.focus_mode = Control.FOCUS_ALL
	add_child(button)
	_focus_buttons.append(button)
	return button


func _build() -> void:
	_clear_children()
	var back := _make_button("StoryBack", "secondary", Rect2(24, 24, 104, 40), {"text": "返回大厅"})
	back.pressed.connect(func(): back_requested.emit())
	var legacy: bool = _service != null and bool(_service.legacy_checkpoint_available())
	for index in 3:
		var slot: Dictionary = _slots[index] if index < _slots.size() else {"slot_id": "slot_%02d" % (index + 1), "state": "empty"}
		var slot_id := String(slot.slot_id)
		var x: float = SLOT_X[index]
		match String(slot.state):
			"valid":
				var save: Dictionary = slot.save
				var progress: Dictionary = save.progress
				var map_id := String(progress.get("map_id", ""))
				var map_data := MapCatalog.load_map(StringName(map_id))
				var map_name := String(map_data.get("name", map_id))
				var trainer: Dictionary = save.trainer
				var meta_rect := Rect2(x + 16, CARD_Y + 64, CARD_W - 32, 252)
				var layer := DrawLayer.new()
				layer.painter = _paint_valid_card.bind(meta_rect, index + 1, String(trainer.get("nickname", "")),
					map_name, float(progress.get("game_time", 0.0)), String(save.get("updated_at", "")),
					String(trainer.get("character_id", "brendan")), String(trainer.get("outfit_id", "emerald")))
				layer.position = Vector2.ZERO
				layer.size = CANVAS
				layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
				add_child(layer)
				var cont := _make_button("StorySlot_%d_Continue" % index, "primary",
					Rect2(x + 18, CARD_Y + CARD_H - 62, CARD_W - 36, 42), {"text": "继续冒险"})
				cont.pressed.connect(func(): continue_story_requested.emit(slot_id))
			"recoverable":
				var layer := DrawLayer.new()
				layer.painter = _paint_status_card.bind(Rect2(x + 16, CARD_Y + 64, CARD_W - 32, 252), index + 1, "存档需要恢复",
					"检测到主档损坏，但有可验证的备份。\n恢复前会保留异常原件，不影响其他档位。",
					"备份时间  %s" % _format_time(int(slot.get("backup_time", 0))), Look.GOLD_SOFT)
				layer.position = Vector2.ZERO
				layer.size = CANVAS
				layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
				add_child(layer)
				var restore := _make_button("StorySlot_%d_Restore" % index, "primary",
					Rect2(x + 18, CARD_Y + CARD_H - 62, CARD_W - 36, 42), {"text": "恢复备份"})
				restore.pressed.connect(_restore_slot.bind(slot_id))
			"empty":
				var layer := DrawLayer.new()
				layer.painter = _paint_status_card.bind(Rect2(x + 16, CARD_Y + 64, CARD_W - 32, 252), index + 1, "空档位",
					"从「未白镇」的清晨开始新的旅程。\n剧情身份、位置与进度只写入本槽。",
					"独立剧情档位", Look.MUTED)
				layer.position = Vector2.ZERO
				layer.size = CANVAS
				layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
				add_child(layer)
				var start := _make_button("StorySlot_%d_Start" % index, "primary",
					Rect2(x + 18, CARD_Y + CARD_H - 62, CARD_W - 36, 42), {"text": "开始冒险"})
				start.pressed.connect(func(): new_story_requested.emit(slot_id))
				if legacy:
					var legacy_button := _make_button("StorySlot_%d_Import" % index, "chip",
						Rect2(x + 38, CARD_Y + CARD_H - 110, CARD_W - 76, 32), {"text": "导入旧位置"})
					legacy_button.pressed.connect(func(): import_story_requested.emit(slot_id))
			_:
				var title := "存档版本过高" if String(slot.state) == "version_too_high" else (
					"存档暂不可用" if String(slot.state) == "io_error" else "存档损坏")
				var detail := String(slot.get("message", "无法验证该剧情档。"))
				var layer := DrawLayer.new()
				layer.painter = _paint_status_card.bind(Rect2(x + 16, CARD_Y + 64, CARD_W - 32, 252), index + 1, title,
					detail + "\n该槽不会被覆盖或自动重建。", "保留异常原件", Color("#FF9A86"))
				layer.position = Vector2.ZERO
				layer.size = CANVAS
				layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
				add_child(layer)
				var retry := _make_button("StorySlot_%d_Retry" % index, "secondary",
					Rect2(x + 18, CARD_Y + CARD_H - 62, CARD_W - 36, 42), {"text": "重试"})
				retry.pressed.connect(func(): refresh("StorySlot_%d_Retry" % index))
	_chain()
	if _notice.is_empty():
		return
	queue_redraw()


func _chain() -> void:
	if _focus_buttons.is_empty():
		return
	for i in _focus_buttons.size():
		var current := _focus_buttons[i]
		current.focus_next = current.get_path_to(_focus_buttons[(i + 1) % _focus_buttons.size()])
		current.focus_previous = current.get_path_to(_focus_buttons[(i - 1 + _focus_buttons.size()) % _focus_buttons.size()])


func _restore_slot(slot_id: String) -> void:
	var result: Dictionary = _service.restore_story_backup(slot_id)
	if bool(result.get("ok", false)):
		_notice = "已从备份恢复剧情档"
		refresh("StorySlot_%d_Continue" % (Service.STORY_SLOTS.find(slot_id)))
	else:
		refresh()
		show_error(String(result.get("message", "恢复备份失败，请重试")))


func _format_time(unix_time: int) -> String:
	if unix_time <= 0:
		return "未知"
	var bias: int = int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var d := Time.get_datetime_dict_from_unix_time(unix_time + bias)
	return "%04d-%02d-%02d %02d:%02d" % [int(d.year), int(d.month), int(d.day), int(d.hour), int(d.minute)]


func _format_play_time(seconds: float) -> String:
	var total := maxi(0, int(seconds))
	var h := total / 3600
	var m := (total % 3600) / 60
	return "%d 小时 %02d 分" % [h, m] if h > 0 else "%d 分钟" % m


func _on_modal_confirm() -> void:
	var payload := _modal_payload
	_close_modal(false)
	continue_safe_requested.emit(String(payload.slot_id), String(payload.map_id), String(payload.spawn_id))


func _open_modal() -> void:
	_modal = Control.new()
	_modal.position = Vector2.ZERO
	_modal.size = CANVAS
	_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_modal)
	var dim := ColorRect.new()
	dim.color = Color(0.055, 0.055, 0.05, 0.82)
	dim.position = Vector2.ZERO
	dim.size = CANVAS
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal.add_child(dim)
	var size := Vector2(560.0, 268.0)
	var holder := Control.new()
	holder.position = ((CANVAS - size) * 0.5).floor()
	holder.size = size
	holder.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal.add_child(holder)
	var bg := DrawLayer.new()
	bg.painter = _paint_safe_modal
	bg.position = Vector2.ZERO
	bg.size = size
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(bg)
	for control in _focus_buttons:
		control.focus_mode = Control.FOCUS_NONE
	var back := PosterButton.new()
	back.name = "SafeModalBack"
	back.variant = "secondary"
	back.payload = {"text": "返回"}
	back.position = Vector2(32, size.y - 58)
	back.size = Vector2(130, 40)
	holder.add_child(back)
	back.pressed.connect(_close_modal.bind(true))
	back.focus_mode = Control.FOCUS_ALL
	var safe := PosterButton.new()
	safe.name = "SafeModalConfirm"
	safe.variant = "primary"
	safe.payload = {"text": "回到安全出生点"}
	safe.position = Vector2(size.x - 32 - 190, size.y - 58)
	safe.size = Vector2(190, 40)
	holder.add_child(safe)
	safe.pressed.connect(_on_modal_confirm)
	safe.focus_mode = Control.FOCUS_ALL
	back.focus_next = back.get_path_to(safe)
	safe.focus_previous = safe.get_path_to(back)
	back.focus_previous = back.get_path_to(safe)
	safe.focus_next = safe.get_path_to(back)
	back.grab_focus()


func _close_modal(play_cancel: bool = false) -> void:
	if _modal == null:
		return
	if play_cancel:
		Sfx.play(self, Sfx.CANCEL, -13.0)
	remove_child(_modal)
	_modal.queue_free()
	_modal = null
	for control in _focus_buttons:
		if is_instance_valid(control) and control.is_inside_tree():
			control.focus_mode = Control.FOCUS_ALL
	if not _focus_buttons.is_empty():
		_focus_buttons[0].grab_focus()


func _input(event: InputEvent) -> void:
	if Time.get_ticks_msec() < _input_guard_until:
		if (event is InputEventKey and event.pressed) or (event is InputEventJoypadButton and event.pressed) \
				or (event is InputEventMouseButton and event.pressed):
			get_viewport().set_input_as_handled()
			return
	if _modal != null:
		var mk := event as InputEventKey
		var mp := event as InputEventJoypadButton
		if (mk != null and mk.pressed and not mk.echo and mk.keycode == KEY_ESCAPE) \
				or (mp != null and mp.pressed and mp.button_index == JOY_BUTTON_B):
			get_viewport().set_input_as_handled()
			_close_modal(true)
		return
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	if (key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE) \
			or (pad != null and pad.pressed and pad.button_index == JOY_BUTTON_B):
		get_viewport().set_input_as_handled()
		Sfx.play(self, Sfx.CANCEL, -13.0)
		back_requested.emit()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, CANVAS), Look.BG)
	Look.draw_text(self, 148.0, 42.0, "剧情模式  选择档位", 24, Look.INK, 2)
	Look.draw_text(self, 150.0, 64.0, "三个档位各自保存剧情身份、位置与进度，不与对战档共用", 12, Look.MUTED, 0)
	for index in 3:
		var x: float = SLOT_X[index]
		Look.surface(self, Rect2(x, CARD_Y, CARD_W, CARD_H), Look.PANEL, Look.LINE, 12)
		Look.draw_text(self, x + 18.0, CARD_Y + 34.0, "剧情档位  %02d" % (index + 1), 17, Look.GOLD_SOFT, 2)
		Look.draw_text_right(self, x + CARD_W - 16.0, CARD_Y + 34.0, ["SLOT 01", "SLOT 02", "SLOT 03"][index], 11, Look.FAINT, 1)
		draw_line(Vector2(x + 16, CARD_Y + 48), Vector2(x + CARD_W - 16, CARD_Y + 48), Look.LINE, 1.0)
	Look.draw_text(self, 24.0, 586.0, "每个档位独立备份；继续时先验证地图、坐标与返回栈。", 13, Look.MUTED, 0)
	Look.draw_text(self, 24.0, 610.0, "空档位可从旧版位置文件补齐剧情身份后导入，旧文件不会被修改或删除。", 12, Look.FAINT, 0)
	_draw_notice()


func _draw_notice() -> void:
	if _notice.is_empty():
		return
	var width := maxf(260.0, Look.text_size(_notice, 14, 2).x + 44.0)
	var rect := Rect2(roundf(CANVAS.x * 0.5 - width * 0.5), 76.0, width, 32.0)
	draw_rect(rect, Color("#2A1A24"))
	Look.draw_border_rect(self, rect, Look.ORANGE_HOVER, 2.0)
	Look.draw_text_centered(self, rect, _notice, 14, Look.GOLD_SOFT, 2)


func _paint_valid_card(canvas: Control, rect: Rect2, slot_number: int, nickname: String,
		map_name: String, game_time: float, saved_at: String, _character_id: String, _outfit_id: String) -> void:
	Look.draw_text(canvas, rect.position.x, rect.position.y + 26.0, nickname, 24, Look.INK, 2)
	Look.draw_text(canvas, rect.position.x, rect.position.y + 50.0, "训练家  Lv.1", 12, Look.MUTED, 1)
	canvas.draw_rect(Rect2(rect.position.x, rect.position.y + 64.0, rect.size.x, 72.0), Look.ROW)
	Look.draw_text(canvas, rect.position.x + 12.0, rect.position.y + 90.0, "当前地图", 11, Look.MUTED, 0)
	Look.draw_text(canvas, rect.position.x + 12.0, rect.position.y + 116.0, map_name, 19, Look.GOLD_SOFT, 2)
	Look.draw_text(canvas, rect.position.x, rect.position.y + 164.0, "游玩时长", 11, Look.MUTED, 0)
	Look.draw_text(canvas, rect.position.x + 82.0, rect.position.y + 164.0, _format_play_time(game_time), 14, Look.INK, 1)
	Look.draw_text(canvas, rect.position.x, rect.position.y + 190.0, "最近保存", 11, Look.MUTED, 0)
	Look.draw_text(canvas, rect.position.x + 82.0, rect.position.y + 190.0, saved_at.replace("T", " ").trim_suffix("Z"), 12, Look.INK, 1)
	Look.draw_text(canvas, rect.position.x, rect.position.y + 216.0, "剧情伙伴由剧情事件获得，不从对战编队复制。", 11, Look.FAINT, 0)
	Look.draw_text(canvas, rect.position.x, rect.position.y + 240.0, "档位  0%d" % slot_number, 11, Look.MUTED, 0)


func _paint_status_card(canvas: Control, rect: Rect2, slot_number: int, title: String, body: String,
		foot: String, accent: Color) -> void:
	Look.draw_text(canvas, rect.position.x, rect.position.y + 28.0, title, 22, accent, 2)
	var y := rect.position.y + 64.0
	for line: String in body.split("\n"):
		Look.draw_text(canvas, rect.position.x, y, line, 13, Look.INK, 0)
		y += 24.0
	Look.draw_text(canvas, rect.position.x, rect.position.y + 190.0, foot, 12, Look.GOLD_SOFT, 1)
	Look.draw_text(canvas, rect.position.x, rect.position.y + 240.0, "档位  0%d" % slot_number, 11, Look.MUTED, 0)


func _paint_safe_modal(canvas: Control) -> void:
	var sz := Vector2(560.0, 268.0)
	canvas.draw_rect(Rect2(Vector2.ZERO, sz), Look.PANEL)
	Look.draw_border_rect(canvas, Rect2(1, 1, sz.x - 2, sz.y - 2), Look.GOLD, 2.0)
	canvas.draw_rect(Rect2(2, 2, sz.x - 4, 52), Color(1, 1, 1, 0.035))
	Look.draw_text(canvas, 28.0, 36.0, "读取位置失败", 20, Look.INK, 2)
	var message := String(_modal_payload.get("message", "保存的位置坐标无效，未覆盖历史进度。"))
	var y := 92.0
	for line: String in message.split("："):
		Look.draw_text(canvas, 28.0, y, line, 14, Look.INK, 1)
		y += 24.0
	Look.draw_text(canvas, 28.0, 166.0, "可先回到已验证的安全出生点「未白镇」。原存档会保留到你主动保存。", 12, Look.MUTED, 0)

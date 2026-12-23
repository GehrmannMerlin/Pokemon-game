extends Control
## 共享配招弹层：初选与大厅共用，只展示当前形态免费招式池。
## 仅提交有序 1–4 招；保存结果通过回调持久化，失败时保留弹层与草稿。

signal closed(saved: bool, equipped: Array)

const Look = preload("res://scripts/lobby/lobby_skin.gd")
const Paint = preload("res://scripts/lobby/lobby_palette.gd")
const Finish = preload("res://scripts/lobby/lobby_finish.gd")
const PosterButton = preload("res://scripts/lobby/poster_button.gd")
const Roster = preload("res://scripts/playtest/roster.gd")
const Catalog = preload("res://scripts/save/initial_catalog.gd")
const Learnsets = preload("res://scripts/save/battle_learnsets.gd")
const TypeArt = preload("res://scripts/playtest/type_art.gd")
const MoveCategoryArt = preload("res://scripts/playtest/move_category_art.gd")

const CANVAS := Vector2(896.0, 640.0)
const SLOT_KEYS := ["U", "I", "O", "P"]
const PANEL_RECT := Rect2(24.0, 18.0, 848.0, 604.0)
const LEFT_CARD := Rect2(32.0, 76.0, 458.0, 442.0)
const RIGHT_RECT := Rect2(494.0, 76.0, 366.0, 442.0)
const LIST_RECT := Rect2(38.0, 126.0, 446.0, 382.0)
const SLOT_Y := 532.0
const ROW_HEIGHT := 38.0
const EFFECT_WIDTH := 326.0
const EFFECT_FONT_SIZE := 14
const CLOSING_PUNCT := "，。；：！？、）》】」』…"
const OPENING_PUNCT := "（《【「『"

var _runtime_id := 0
var _pool: Dictionary = {}
var _equipped: Array[String] = []
var _original: Array[String] = []
var _selected_id := ""
var _target_slot := -1
var _query := ""
var _type_filter := "全部"
var _readonly := false
var _notice := ""
var _notice_left := 0
var _context: Dictionary = {}
var _save_callback: Callable
var _saved_done := false

var _search_edit: LineEdit
var _type_chip: PosterButton
var _scroll: ScrollContainer
var _list_box: VBoxContainer
var _load_button: PosterButton
var _slot_buttons: Array[PosterButton] = []
var _cancel_button: PosterButton
var _save_button: PosterButton
var _move_buttons: Dictionary = {}
var _visible_moves: Array[String] = []
var _confirm_layer: Control
var _filtered_type_cycle := ["全部"]


func _ready() -> void:
	position = Vector2.ZERO
	size = CANVAS
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_process(true)
	set_process_unhandled_key_input(true)


func _process(delta: float) -> void:
	if _notice_left > 0:
		_notice_left -= 1
		if _notice_left <= 0 and not _notice.is_empty():
			_notice = ""
			queue_redraw()


func open(runtime_id: int, equipped: Array, options: Dictionary = {}) -> void:
	_runtime_id = runtime_id
	_pool = Learnsets.pool_for(runtime_id)
	_original = []
	for value: Variant in equipped:
		_original.append(String(value))
	var free: Array = _pool.get("free", [])
	var free_set := {}
	for move_id: Variant in free:
		free_set[String(move_id)] = true
	_equipped = []
	for move_id: String in _original:
		if free_set.has(move_id) and not _equipped.has(move_id) and _equipped.size() < 4:
			_equipped.append(move_id)
	if _equipped.is_empty():
		for move_id: String in Catalog.starting_moves(Catalog.species_for(runtime_id)):
			if free_set.has(move_id) and not _equipped.has(move_id) and _equipped.size() < 4:
				_equipped.append(move_id)
	_original = _equipped.duplicate()
	_selected_id = _equipped[0] if not _equipped.is_empty() else ""
	_target_slot = -1
	_query = ""
	_type_filter = "全部"
	_readonly = bool(options.get("readonly", false))
	_context = options.get("context", {}) if options.get("context", {}) is Dictionary else {}
	_context = (_context as Dictionary).duplicate(true)
	_save_callback = options.get("save_callback", Callable())
	_notice = ""
	_notice_left = 0
	_saved_done = false
	_build_ui()
	_rebuild_list()
	_update_controls()
	if _scroll != null:
		_scroll.queue_sort()
	queue_redraw()


func _build_ui() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_slot_buttons.clear()
	_move_buttons.clear()
	_confirm_layer = null
	_search_edit = LineEdit.new()
	_search_edit.name = "MoveSearch"
	_search_edit.placeholder_text = "搜索招式"
	_search_edit.position = Vector2(46.0, 86.0)
	_search_edit.size = Vector2(140.0, 30.0)
	_search_edit.text = _query
	_search_edit.add_theme_font_override("font", Look.font(1))
	_search_edit.add_theme_font_size_override("font_size", 13)
	_search_edit.add_theme_color_override("font_color", Paint.PAPER_INK)
	_search_edit.add_theme_color_override("font_placeholder_color", Paint.PAPER_FAINT)
	_search_edit.add_theme_color_override("caret_color", Paint.PAPER_SELECTED_EDGE)
	_search_edit.add_theme_stylebox_override("normal", _edit_style(Paint.PAPER_CARD, Paint.PAPER_LINE))
	_search_edit.add_theme_stylebox_override("focus", _edit_style(Paint.PAPER_CARD, Paint.PAPER_SELECTED_EDGE, 2))
	_search_edit.text_changed.connect(_on_search_changed)
	add_child(_search_edit)

	_type_chip = _make_chip("TypeFilter", "", Vector2(194.0, 86.0), Vector2(136.0, 30.0), _cycle_type)

	_scroll = ScrollContainer.new()
	_scroll.name = "MoveListScroll"
	_scroll.position = LIST_RECT.position
	_scroll.size = LIST_RECT.size
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	add_child(_scroll)
	_list_box = VBoxContainer.new()
	_list_box.name = "MoveList"
	_list_box.add_theme_constant_override("separation", 4)
	_list_box.custom_minimum_size = Vector2(426.0, 0.0)
	_scroll.add_child(_list_box)
	var scroll_bar := _scroll.get_v_scroll_bar()
	scroll_bar.custom_minimum_size.x = 8.0
	for state: String in ["scroll", "scroll_focus"]:
		var track := StyleBoxFlat.new()
		track.bg_color = Paint.PAPER_SOFT
		track.set_corner_radius_all(4)
		scroll_bar.add_theme_stylebox_override(state, track)
	for state: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var grabber := StyleBoxFlat.new()
		grabber.bg_color = Paint.SELECTED_EDGE if state == "grabber_highlight" else Paint.SELECTED
		grabber.set_corner_radius_all(4)
		scroll_bar.add_theme_stylebox_override(state, grabber)

	_load_button = _make_action("LoadMove", "装入", Vector2(514.0, 454.0), Vector2(158.0, 44.0), "move_primary", _load_selected)
	for index in 4:
		var slot := PosterButton.new()
		slot.name = "MoveSlot_%d" % index
		slot.setup("move_slot", {"text": "", "caret": false})
		slot.position = Vector2(40.0 + float(index) * 110.0, SLOT_Y)
		slot.size = Vector2(104.0, 42.0)
		slot.focus_mode = Control.FOCUS_ALL
		slot.pressed.connect(_on_slot_pressed.bind(index))
		add_child(slot)
		_slot_buttons.append(slot)
	_cancel_button = _make_action("MoveCancel", "取消", Vector2(604.0, SLOT_Y), Vector2(108.0, 42.0), "move_secondary", _attempt_close)
	_save_button = _make_action("MoveSave", "保存配招", Vector2(724.0, SLOT_Y), Vector2(136.0, 42.0), "move_primary", _save)


func _make_chip(node_name: String, text: String, pos: Vector2, sz: Vector2, callback: Callable) -> PosterButton:
	var chip := PosterButton.new()
	chip.name = node_name
	chip.setup("move_chip", {"text": text, "caret": true})
	chip.position = pos
	chip.size = sz
	chip.focus_mode = Control.FOCUS_ALL
	chip.pressed.connect(callback)
	add_child(chip)
	return chip


func _make_action(node_name: String, text: String, pos: Vector2, sz: Vector2, variant: String, callback: Callable) -> PosterButton:
	var button := PosterButton.new()
	button.name = node_name
	button.setup(variant, {"text": text})
	button.position = pos
	button.size = sz
	button.focus_mode = Control.FOCUS_ALL
	button.pressed.connect(callback)
	add_child(button)
	return button


func _edit_style(bg: Color, border: Color, width: int = 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(8)
	style.anti_aliasing = true
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	return style


func _rebuild_list() -> void:
	if _list_box == null:
		return
	for child in _list_box.get_children():
		_list_box.remove_child(child)
		child.queue_free()
	_move_buttons.clear()
	_visible_moves.clear()
	var free_entries: Array = []
	for entry: Dictionary in _pool.get("entries", []):
		var move_id := String(entry.id)
		if String(entry.classification) == "free" and _matches_filters(move_id, entry):
			free_entries.append(entry)
	free_entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var an := String(Roster.get_move(String(a.id)).get("name", a.id))
		var bn := String(Roster.get_move(String(b.id)).get("name", b.id))
		if an == bn:
			return String(a.id) < String(b.id)
		return an < bn)
	for entry: Dictionary in free_entries:
		var move_id := String(entry.id)
		var move: Dictionary = Roster.get_move(move_id)
		if move.is_empty():
			continue
		var row := Button.new()
		row.name = "MoveRow_%s" % move_id
		row.focus_mode = Control.FOCUS_ALL
		row.toggle_mode = false
		row.flat = true
		row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		row.custom_minimum_size = Vector2(426.0, ROW_HEIGHT)
		row.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus", &"disabled"]:
			row.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color",
				&"font_focus_color", &"font_hover_pressed_color", &"font_disabled_color"]:
			row.add_theme_color_override(state, Color.TRANSPARENT)
		row.tooltip_text = _effect_text(move)
		row.pressed.connect(_on_move_pressed.bind(move_id))
		row.mouse_entered.connect(row.queue_redraw)
		row.mouse_exited.connect(row.queue_redraw)
		row.focus_entered.connect(row.queue_redraw)
		row.focus_exited.connect(row.queue_redraw)
		row.button_down.connect(row.queue_redraw)
		row.button_up.connect(row.queue_redraw)
		row.draw.connect(_draw_move_row.bind(row, move_id))
		_list_box.add_child(row)
		_move_buttons[move_id] = row
		_visible_moves.append(move_id)
		_style_row_row(move_id)
	if _selected_id.is_empty() and not _visible_moves.is_empty():
		_selected_id = _visible_moves[0]
	_update_controls()
	_reveal_selected_move.call_deferred()


func _reveal_selected_move() -> void:
	if _scroll == null or not is_instance_valid(_scroll) or not _move_buttons.has(_selected_id):
		return
	var row: Control = _move_buttons[_selected_id]
	if row != null and is_instance_valid(row) and row.is_inside_tree():
		_scroll.ensure_control_visible(row)


func _style_row_row(move_id: String) -> void:
	if not _move_buttons.has(move_id):
		return
	var row: Button = _move_buttons[move_id]
	if row == null or not is_instance_valid(row):
		return
	row.queue_redraw()


func _draw_move_row(row: Button, move_id: String) -> void:
	var move: Dictionary = Roster.get_move(move_id)
	if move.is_empty() or row == null:
		return
	var chosen := move_id == _selected_id
	var hover := row.is_hovered()
	var focus := row.has_focus()
	var rect := Rect2(Vector2.ZERO, row.size)
	var top := Paint.PAPER_CARD
	var bottom := Paint.PAPER_CARD
	var edge := Paint.PAPER_LINE_SOFT
	var border := 1
	if chosen:
		top = Paint.PAPER_CARD
		bottom = Paint.PAPER_SELECTED
		edge = Paint.PAPER_SELECTED_EDGE
		border = 2
	elif hover:
		top = Paint.PAPER_CARD
		bottom = Paint.PAPER_SOFT
		edge = Paint.PAPER_SELECTED_EDGE
	if focus:
		edge = Paint.PRIMARY
		border = 2
	Finish.beveled(row, rect, 8, top, bottom, edge, border, 0.0, 0.0)
	var cy := rect.size.y * 0.5
	var ink := Paint.PAPER_SELECTED_EDGE if hover and not chosen else Paint.PAPER_INK
	var sub_ink := Paint.PAPER_MUTED
	var slot_index := _equipped.find(move_id)
	if slot_index >= 0:
		var key_rect := Rect2(8.0, cy - 10.0, 24.0, 20.0)
		Finish.beveled(row, key_rect, 5, Paint.SELECTED_HOVER, Paint.SELECTED,
			Paint.SELECTED_EDGE, 1, 0.18, 0.0)
		Look.draw_text_centered(row, key_rect, SLOT_KEYS[slot_index], 11, Paint.WHITE, 2)
	var name_text := _fit(String(move.get("name", move_id)), 112.0, 14, 2)
	Look.draw_text_left_v(row, 40.0, rect, name_text, 14, ink, 2)
	var type_id := String(move.get("type", "normal"))
	row.draw_texture_rect(TypeArt.badge(type_id), Rect2(160.0, cy - 10.0, 77.0, 20.0),
		false)
	var category_icon: Texture2D = MoveCategoryArt.icon(String(move.get("category", "status")))
	if category_icon != null:
		row.draw_texture_rect(category_icon,
			Rect2(244.0, cy - MoveCategoryArt.ICON_SIZE.y * 0.5,
				MoveCategoryArt.ICON_SIZE.x, MoveCategoryArt.ICON_SIZE.y), false)
	var power_text := "—"
	if String(move.get("category", "")) != "status":
		power_text = str(int(move.get("power", 0)))
	var power_label := "威力 %s" % power_text
	Look.draw_text_left_v(row, 414.0 - Look.text_size(power_label, 12, 1).x, rect,
		power_label, 12, sub_ink, 1)


func _fit(text: String, max_width: float, font_size: int, weight: int = 0) -> String:
	if Look.text_size(text, font_size, weight).x <= max_width:
		return text
	var out := text
	while out.length() > 1 and Look.text_size(out + "…", font_size, weight).x > max_width:
		out = out.substr(0, out.length() - 1)
	return out + "…"


func _wrap_effect_lines(text: String, max_width: float, font_size: int) -> Array[String]:
	var lines: Array[String] = []
	for paragraph: String in text.split("\n", true):
		if paragraph.is_empty():
			lines.append("")
			continue
		var current := ""
		for token: String in _wrap_tokens(paragraph):
			if current.is_empty() and token == " ":
				continue
			if current.is_empty() or Look.text_size(current + token, font_size, 0).x <= max_width:
				current += token
			elif token.length() == 1 and CLOSING_PUNCT.contains(token):
				current += token
			else:
				var carry := ""
				while not current.is_empty() and OPENING_PUNCT.contains(current.right(1)):
					carry = current.right(1) + carry
					current = current.left(current.length() - 1)
				if not current.is_empty():
					lines.append(current.rstrip(" "))
					current = carry
				if token == " " and current.is_empty():
					continue
				current += token
			while Look.text_size(current, font_size, 0).x > max_width and current.length() > 1:
				var cut := current.length() - 1
				while cut > 1 and Look.text_size(current.left(cut), font_size, 0).x > max_width:
					cut -= 1
				lines.append(current.left(cut))
				current = current.substr(cut)
		if not current.is_empty():
			lines.append(current.rstrip(" "))
	return lines


func _wrap_tokens(paragraph: String) -> Array[String]:
	var tokens: Array[String] = []
	var index := 0
	while index < paragraph.length():
		var code := paragraph.unicode_at(index)
		if code > 32 and code < 127:
			var end := index + 1
			while end < paragraph.length():
				var next_code := paragraph.unicode_at(end)
				if next_code <= 32 or next_code >= 127:
					break
				end += 1
			tokens.append(paragraph.substr(index, end - index))
			index = end
		else:
			tokens.append(paragraph.substr(index, 1))
			index += 1
	return tokens


func _draw_effect_text(move: Dictionary) -> void:
	var lines := _wrap_effect_lines(_effect_text(move), EFFECT_WIDTH, EFFECT_FONT_SIZE)
	var line_height := float(Look.font(0).get_height(EFFECT_FONT_SIZE)) + 2.0
	for index in lines.size():
		Look.draw_text(self, 514.0, 242.0 + float(index) * line_height, lines[index],
			EFFECT_FONT_SIZE, Paint.PAPER_INK, 0)


func _matches_filters(move_id: String, _entry: Dictionary) -> bool:
	var move: Dictionary = Roster.get_move(move_id)
	if move.is_empty():
		return false
	if not _query.is_empty():
		var name := String(move.get("name", ""))
		if not name.to_lower().contains(_query) and not move_id.to_lower().contains(_query):
			return false
	if _type_filter != "全部" and String(move.get("type", "")) != _type_filter:
		return false
	return true


func _on_search_changed(text: String) -> void:
	_query = text.strip_edges().to_lower()
	_rebuild_list()


func _cycle_type() -> void:
	var types: Array = ["全部"]
	for entry: Dictionary in _pool.get("entries", []):
		var move: Dictionary = Roster.get_move(String(entry.id))
		var type_id := String(move.get("type", ""))
		if not types.has(type_id):
			types.append(type_id)
	var index := types.find(_type_filter)
	_type_filter = String(types[(index + 1) % types.size()])
	_rebuild_list()


func _on_move_pressed(move_id: String) -> void:
	_selected_id = move_id
	for key: String in _move_buttons:
		_style_row_row(key)
	_update_controls()
	queue_redraw()


func _on_slot_pressed(index: int) -> void:
	if _readonly:
		_set_notice("当前无法调整配招")
		return
	if index >= 0 and index < _equipped.size():
		_target_slot = index
		# 点击槽位同时展示该槽招式详情，便于替换判断。
		if not _selected_id.is_empty() and _selected_id != _equipped[index]:
			_selected_id = _equipped[index]
			for key: String in _move_buttons:
				_style_row_row(key)
	_update_controls()
	queue_redraw()


func _load_selected() -> void:
	if _readonly:
		_set_notice("当前无法调整配招")
		return
	if _selected_id.is_empty():
		_set_notice("请先选择一个招式")
		return
	if _equipped.has(_selected_id):
		_set_notice("该招式已经装备")
		_selected_id = _selected_id
		_update_controls()
		return
	if _equipped.size() < 4:
		_equipped.append(_selected_id)
		_target_slot = _equipped.size() - 1
	else:
		if _target_slot < 0 or _target_slot >= _equipped.size():
			_set_notice("请先选择要替换的槽位")
			return
		_equipped[_target_slot] = _selected_id
	_rebuild_visible_labels()
	_update_controls()
	queue_redraw()


func _rebuild_visible_labels() -> void:
	for move_id: String in _move_buttons.keys():
		var row: Button = _move_buttons[move_id]
		if row == null or not is_instance_valid(row):
			continue
		_style_row_row(move_id)


func _update_controls() -> void:
	if _type_chip != null:
		var type_label := "属性  " + ("全部" if _type_filter == "全部" else String(Roster.TYPE_NAMES.get(_type_filter, _type_filter)))
		_type_chip.selected = _type_filter != "全部"
		_type_chip.update_payload({"text": type_label, "caret": true,
			"type_icon": "" if _type_filter == "全部" else _type_filter})
	for index in _slot_buttons.size():
		var slot := _slot_buttons[index]
		var key: String = String(SLOT_KEYS[index])
		if index < _equipped.size():
			var move: Dictionary = Roster.get_move(_equipped[index])
			slot.update_payload({"text": "%s  %s" % [key, String(move.get("name", _equipped[index]))],
				"caret": false, "type_icon": String(move.get("type", "normal"))})
			slot.selected = index == _target_slot
			slot.disabled = _readonly
		else:
			slot.update_payload({"text": "%s  空槽" % key, "caret": false, "type_icon": ""})
			slot.selected = false
			slot.disabled = _readonly
		slot.queue_redraw()
	if _load_button != null:
		_load_button.disabled = _readonly or _selected_id.is_empty()
		_load_button.update_payload({"text": "装入", "caret": false})
	if _save_button != null:
		_save_button.disabled = _readonly
	if _cancel_button != null:
		_cancel_button.update_payload({"text": "关闭" if _readonly else "取消", "caret": false})
	queue_redraw()


func _set_notice(text: String) -> void:
	_notice = text
	_notice_left = 150
	queue_redraw()


func _is_dirty() -> bool:
	if _equipped.size() != _original.size():
		return true
	for index in _equipped.size():
		if _equipped[index] != _original[index]:
			return true
	return false


func _save() -> void:
	if _readonly:
		_set_notice("当前无法调整配招")
		return
	var check := Catalog.validate_loadout(_runtime_id, _equipped)
	if not bool(check.get("ok", false)):
		_set_notice(String(check.get("message", "配招无效")))
		return
	if _save_callback.is_valid():
		var result: Variant = _save_callback.call((check.equipped as Array).duplicate())
		if result is Dictionary and not bool(result.get("ok", false)):
			_set_notice(String(result.get("message", "保存失败，请重试")))
			return
	_finish(true)


func _attempt_close() -> void:
	if _saved_done:
		return
	if not _readonly and _is_dirty():
		_show_discard_confirm()
		return
	_finish(false)


func _show_discard_confirm() -> void:
	if _confirm_layer != null:
		return
	_confirm_layer = Control.new()
	_confirm_layer.name = "DiscardConfirm"
	_confirm_layer.position = Vector2.ZERO
	_confirm_layer.size = CANVAS
	_confirm_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_confirm_layer)
	var dim := ColorRect.new()
	dim.color = Paint.MODAL_DIM
	dim.position = Vector2.ZERO
	dim.size = CANVAS
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirm_layer.add_child(dim)
	var card := Control.new()
	card.name = "DiscardCard"
	card.position = Vector2(238.0, 242.0)
	card.size = Vector2(420.0, 148.0)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.draw.connect(_draw_discard_card.bind(card))
	_confirm_layer.add_child(card)
	var keep := PosterButton.new()
	keep.name = "DiscardKeep"
	keep.setup("move_secondary", {"text": "继续编辑"})
	keep.position = Vector2(262.0, 336.0)
	keep.size = Vector2(150.0, 40.0)
	keep.pressed.connect(_cancel_discard_confirm)
	_confirm_layer.add_child(keep)
	var discard := PosterButton.new()
	discard.name = "DiscardConfirmButton"
	discard.setup("move_primary", {"text": "放弃修改"})
	discard.position = Vector2(484.0, 336.0)
	discard.size = Vector2(150.0, 40.0)
	discard.pressed.connect(_confirm_discard)
	_confirm_layer.add_child(discard)
	_grab_confirm_button.call_deferred(keep)


func _draw_discard_card(canvas: Control) -> void:
	Finish.beveled(canvas, Rect2(0.0, 0.0, 420.0, 148.0), 16,
		Paint.PAPER_CARD, Paint.PAPER, Paint.PAPER_LINE, 2, 0.0, 4.0)
	Look.draw_text_centered(canvas, Rect2(0.0, 18.0, 420.0, 38.0),
		"放弃未保存的配招修改？", 20, Paint.PAPER_INK, 2)
	Look.draw_text_centered(canvas, Rect2(0.0, 58.0, 420.0, 24.0),
		"未保存的修改将丢失。", 13, Paint.PAPER_MUTED, 0)


func _grab_confirm_button(button: Control) -> void:
	if button != null and is_instance_valid(button) and button.is_inside_tree():
		button.grab_focus()


func _cancel_discard_confirm() -> void:
	if _confirm_layer == null:
		return
	remove_child(_confirm_layer)
	_confirm_layer.queue_free()
	_confirm_layer = null
	queue_redraw()


func _confirm_discard() -> void:
	_cancel_discard_confirm()
	_finish(false)


func _finish(saved: bool) -> void:
	if _saved_done:
		return
	_saved_done = true
	var equipped_out: Array[String] = _equipped.duplicate() if saved else _original.duplicate()
	var context := _context.duplicate(true)
	set_process(false)
	set_process_unhandled_key_input(false)
	closed.emit(saved, equipped_out)
	# 宿主可能在 closed 中释放本节点。
	if is_inside_tree():
		queue_free()


func _input(event: InputEvent) -> void:
	if _saved_done:
		return
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	var cancel := (key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE) \
		or (pad != null and pad.pressed and pad.button_index == JOY_BUTTON_B)
	if not cancel:
		return
	get_viewport().set_input_as_handled()
	if _confirm_layer != null:
		_cancel_discard_confirm()
		return
	if _target_slot >= 0:
		_target_slot = -1
		_update_controls()
		return
	_attempt_close()


func _effect_text(move: Dictionary) -> String:
	if move.has("effect_text") and not String(move.effect_text).is_empty():
		return String(move.effect_text)
	if move.has("playtest_note") and not String(move.playtest_note).is_empty():
		return String(move.playtest_note)
	if move.has("description") and not String(move.description).is_empty():
		return String(move.description)
	var category := String(move.get("category", "status"))
	if category == "status":
		var parts: Array[String] = []
		var self_stages: Dictionary = move.get("self_stages", {})
		var target_stages: Dictionary = move.get("target_stages", {})
		if not self_stages.is_empty():
			parts.append("使自身%s。" % _stage_text(self_stages))
		if not target_stages.is_empty():
			parts.append("使目标%s。" % _stage_text(target_stages))
		if move.has("ailment"):
			parts.append("使目标陷入%s。" % String(move.ailment))
		if move.get("status_effect", "") == "weather" and move.has("weather"):
			parts.append("改变天气。")
		if move.get("status_vfx", "") == "protect":
			parts.append("短时间内防护对手攻击。")
		if parts.is_empty():
			parts.append("变化招式。")
		return "".join(parts)
	var parts2: Array[String] = []
	var hit_stages: Dictionary = move.get("target_stages", {})
	if not hit_stages.is_empty():
		parts2.append("可能使目标%s。" % _stage_text(hit_stages))
	var self_stages2: Dictionary = move.get("self_stages", move.get("self_attack_stages_on_hit", {}))
	if not self_stages2.is_empty():
		parts2.append("可能使自身%s。" % _stage_text(self_stages2))
	if move.has("ailment"):
		parts2.append("可能使目标陷入%s。" % String(move.ailment))
	if float(move.get("drain_fraction", 0.0)) > 0.0:
		parts2.append("回复造成伤害的一部分。")
	if float(move.get("recoil_fraction", 0.0)) > 0.0:
		parts2.append("承受反作用力伤害。")
	if move.has("hit_weights"):
		parts2.append("连续攻击 2–5 次。")
	if parts2.is_empty():
		parts2.append("造成伤害，无附加效果。")
	return "".join(parts2)


func _stage_text(stages: Dictionary) -> String:
	var labels := {"attack": "物攻", "defense": "物防", "special_attack": "特攻",
		"special_defense": "特防", "speed": "速度", "accuracy": "命中", "evasion": "闪避"}
	var parts: Array[String] = []
	for stat: String in stages:
		var amount := int(stages[stat])
		parts.append("%s %s%d 级" % [String(labels.get(stat, stat)), "提高" if amount > 0 else "降低", absi(amount)])
	return "、".join(parts)


func _draw() -> void:
	Finish.gradient_round(self, Rect2(Vector2.ZERO, CANVAS), 0.0,
		Paint.SILVER_PAGE_TOP, Paint.SILVER_PAGE_BOTTOM)
	Finish.beveled(self, PANEL_RECT, 18, Paint.PAPER_CARD, Paint.PAPER, Paint.PAPER_LINE, 2, 0.0, 5.0)
	draw_line(Vector2(36.0, 68.0), Vector2(860.0, 68.0), Paint.PAPER_LINE, 1.5)
	var species := Catalog.species_for(_runtime_id)
	var species_name := String(species.get("name", "未知形态"))
	Look.draw_text_left_v(self, 42.0, Rect2(0.0, 18.0, 600.0, 50.0), species_name, 28, Paint.PAPER_INK, 2)
	if _readonly:
		Look.draw_text_right(self, 858.0, 50.0, "只读", 12, Paint.PAPER_MUTED, 1)
	Finish.beveled(self, LEFT_CARD, 14, Paint.PAPER_CARD, Paint.PAPER, Paint.PAPER_LINE, 1, 0.0)
	Finish.beveled(self, RIGHT_RECT, 14, Paint.PAPER_CARD, Paint.PAPER, Paint.PAPER_LINE, 1, 0.0)
	var count_text := "%d 招" % _visible_moves.size()
	Look.draw_text_left_v(self, 478.0 - Look.text_size(count_text, 12, 0).x,
		Rect2(0.0, 86.0, 478.0, 30.0), count_text, 12, Paint.PAPER_MUTED, 0)
	var move: Dictionary = Roster.get_move(_selected_id)
	if not move.is_empty():
		var type_id := String(move.get("type", "normal"))
		Look.draw_text(self, 514.0, 114.0, String(move.get("name", _selected_id)), 24, Paint.PAPER_INK, 2)
		draw_texture_rect(TypeArt.badge(type_id), Rect2(514.0, 126.0, 77.0, 20.0), false)
		var category_icon: Texture2D = MoveCategoryArt.icon(String(move.get("category", "status")))
		if category_icon != null:
			draw_texture_rect(category_icon,
				Rect2(600.0, 126.0, MoveCategoryArt.ICON_SIZE.x, MoveCategoryArt.ICON_SIZE.y), false)
		var equipped_index := _equipped.find(_selected_id)
		if equipped_index >= 0:
			var key_rect := Rect2(688.0, 126.0, 24.0, 20.0)
			Finish.beveled(self, key_rect, 5, Paint.SELECTED_HOVER, Paint.SELECTED,
				Paint.SELECTED_EDGE, 1, 0.16)
			Look.draw_text_centered(self, key_rect, SLOT_KEYS[equipped_index], 11, Paint.WHITE, 2)
		Look.draw_text(self, 514.0, 176.0, "威力 %s   命中 %s   PP %s" % [
			"—" if String(move.get("category", "")) == "status" else str(int(move.get("power", 0))),
			"—" if int(move.get("accuracy", 0)) <= 0 else str(int(move.get("accuracy", 0))),
			str(int(move.get("pp", 0)))], 14, Paint.PAPER_INK, 1)
		draw_line(Vector2(514.0, 193.0), Vector2(840.0, 193.0), Paint.PAPER_LINE_SOFT, 1.0)
		Look.draw_text(self, 514.0, 218.0, "效果", 13, Paint.PAPER_MUTED, 1)
		_draw_effect_text(move)
	else:
		Look.draw_text(self, 514.0, 114.0, "未选择招式", 20, Paint.PAPER_MUTED, 1)
	if not _notice.is_empty():
		var toast_w := maxf(176.0, Look.text_size(_notice, 13, 1).x + 40.0)
		var toast := Rect2(roundf(CANVAS.x * 0.5 - toast_w * 0.5), 588.0, toast_w, 28.0)
		Finish.beveled(self, toast, 14, Paint.PANEL_SOFT, Paint.PANEL, Paint.LINE, 1, 0.12, 2.0)
		Look.draw_text_centered(self, toast, _notice, 13, Paint.GOLD_SOFT, 1)

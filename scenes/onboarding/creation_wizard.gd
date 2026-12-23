extends Control
## 创建向导与资料编辑：选择形象 -> 设置昵称 -> 初始六只自选 -> 最终确认 -> 伙伴报告。
## 本页只通过 PlayerSaveService 读写；确认信号不接旧的开战流程。

signal cancelled
signal battle_ready(save: Dictionary)
signal profile_updated(save: Dictionary)
signal story_identity_confirmed(identity: Dictionary)

const Look = preload("res://scripts/lobby/lobby_skin.gd")
const Paint = preload("res://scripts/lobby/lobby_palette.gd")
const Kit = preload("res://scripts/ui/ui_kit.gd")
const PosterButton = preload("res://scripts/lobby/poster_button.gd")
const Profiles = preload("res://scripts/save/trainer_profiles.gd")
const Catalog = preload("res://scripts/save/initial_catalog.gd")
const MemberAssets = preload("res://scripts/lobby/member_assets.gd")
const Training = preload("res://scripts/training_stats.gd")
const Roster = preload("res://scripts/playtest/roster.gd")
const MoveEditor = preload("res://scenes/lobby/move_editor.gd")

const CANVAS := Vector2(896.0, 640.0)
const TOP_H := 58.0
const BOTTOM_Y := 532.0
const GRID_COLS := 5
const MON_CELL := Vector2(90.0, 84.0)
const MON_GAP := 6.0
const TYPE_ORDER := ["grass", "fire", "water", "electric", "psychic", "dragon", "normal", "fighting",
	"flying", "ground", "rock", "steel", "dark", "ice", "poison", "bug", "ghost", "fairy"]
# 选择主角：三张卡片的轮播尺寸与位置（896 × 640 逻辑画布）。
const HERO_CARD := Vector2(288.0, 392.0)
const SIDE_CARD := Vector2(216.0, 344.0)
const HERO_CARD_TOP := 100.0
const SIDE_CARD_TOP := 124.0
const CARD_GAP := 14.0
const IDENTITY_BACK_RECT := Rect2(74, 566, 120, 48)
const IDENTITY_NEXT_RECT := Rect2(676, 566, 146, 48)
# 设置昵称：与选角页共用左右边界（74…822），左侧展示卡，右侧白色输入面板。
const NICK_PREVIEW_RECT := Rect2(74, 100, 288, 392)
const NICK_CARD_RECT := Rect2(390, 100, 432, 392)
const NICK_FIELD_RECT := Rect2(422, 244, 368, 68)
const PROFILE_BACK_RECT := Rect2(544, 566, 120, 48)


class DrawLayer extends Control:
	var painter: Callable

	func _draw() -> void:
		if painter.is_valid():
			painter.call(self)


var service: RefCounted
var mode := "battle"
var initial_profile: Dictionary = {}

var _step := 0
var _char_id := "brendan"
var _outfit_id := "emerald"
var _char_outfits: Dictionary = {}
var _nickname := ""
var _nickname_touched := false
var _members: Array[Dictionary] = []
var _recall: Dictionary = {}
var _selected_runtime := 0
var _selected_ability_id := 0
var _selected_ability_slot := ""
var _active_slot := -1
var _search_text := ""
var _region_filter := "全部"
var _type_filter := "全部"
var _stage_filter := "全部"
var _only_eligible := false
var _filtered: Array[int] = []
var _grid_buttons: Dictionary = {}
var _slot_buttons: Array = []
var _focusable: Array[Control] = []
var _controls: Dictionary = {}
var _char_buttons: Dictionary = {}
var _outfit_buttons: Dictionary = {}
var _visible_chars: Array[String] = []
var _nick_edit: LineEdit
var _nick_error := ""
var _notice := ""
var _notice_serial := 0
var _selector_scroll: ScrollContainer
var _modal_layer: Control
var _modal_kind := ""
var _modal_return_focus: Control
var _modal_target: Dictionary = {}
var _pending_action: Dictionary = {}
var _return_focus_key := ""
var _submitting := false
var _report_save: Dictionary = {}
var _report_uid := ""
var _report_enter: Button
var _report_buttons: Array = []
var _report_focusables: Array[Control] = []
var _input_guard_until := 0
var _focus_sound_armed := false
var _suppress_focus_sound := false
var _move_editor: Control


func setup(save_service: RefCounted, wizard_mode: String = "battle", options: Dictionary = {}) -> void:
	service = save_service
	mode = wizard_mode
	initial_profile = options.duplicate(true)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	_input_guard_until = Time.get_ticks_msec() + 150
	_init_state()
	resized.connect(queue_redraw)
	_build()


func _init_state() -> void:
	_char_outfits = {"brendan": "emerald", "red": "default"}
	if mode == "profile":
		_char_id = String(initial_profile.get("character_id", Profiles.DEFAULT_CHARACTER))
		_outfit_id = String(initial_profile.get("outfit_id", Profiles.default_outfit(_char_id)))
		_nickname = String(initial_profile.get("nickname", Profiles.display_name(_char_id)))
		_nickname_touched = true
		_step = 0
		return
	if mode == "story":
		_char_id = "brendan"
		_outfit_id = "emerald"
		_nickname = Profiles.display_name(_char_id)
		_nickname_touched = false
		_step = 0
		return
	if initial_profile.has("report_save"):
		_report_save = initial_profile.report_save
		_report_uid = String(_report_save.get("party", {}).get("lead_uid", ""))
		_step = 3
		return
	# 对战：使用已保存草稿恢复最近一次成功编辑。
	if service != null:
		var loaded: Dictionary = service.load_draft()
		if bool(loaded.get("ok", false)):
			var draft: Dictionary = loaded.draft
			_step = clampi(int(draft.get("step", 0)), 0, 2)
			_char_id = String(draft.get("character_id", "brendan"))
			_outfit_id = String(draft.get("outfit_id", Profiles.default_outfit(_char_id)))
			_nickname = String(draft.get("nickname", Profiles.display_name(_char_id)))
			_nickname_touched = bool(draft.get("nickname_touched", false))
			for raw: Dictionary in draft.get("members", []):
				var member: Dictionary = raw.duplicate(true)
				var runtime := int(member.get("species_id", 0))
				if not member.has("equipped") or not (member.get("equipped") is Array):
					member["equipped"] = Catalog.starting_moves(Catalog.species_for(runtime))
				_members.append(member)
		else:
			_step = 0
			_char_id = "brendan"
			_outfit_id = "emerald"
			_nickname = Profiles.display_name(_char_id)
			_nickname_touched = false
	if _members.size() > 0:
		_selected_runtime = int(_members[0].species_id)
		_selected_ability_id = int(_members[0].ability_id)
		_selected_ability_slot = String(_members[0].ability_slot)
		_active_slot = 0
	else:
		_selected_runtime = 252
		_load_candidate_ability(_selected_runtime)
		_active_slot = -1


# ── 基础构建 ─────────────────────────────────────────────
func _clear_ui() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_focusable.clear()
	_controls.clear()
	_char_buttons.clear()
	_outfit_buttons.clear()
	_visible_chars.clear()
	_grid_buttons.clear()
	_slot_buttons.clear()
	_report_buttons.clear()
	_report_focusables.clear()
	_nick_edit = null
	_move_editor = null
	_selector_scroll = null


func _add_button(key: String, variant: String, rect: Rect2, payload: Dictionary,
		focus_key: String = "", focusable: bool = true) -> Button:
	var button := PosterButton.new()
	button.name = key
	button.variant = variant
	button.payload = payload
	button.position = rect.position
	button.size = rect.size
	button.focus_mode = Control.FOCUS_ALL if focusable else Control.FOCUS_NONE
	button.focus_entered.connect(_on_focus_entered)
	add_child(button)
	if focusable:
		_focusable.append(button)
	_controls[key] = button
	if not focus_key.is_empty():
		_controls[focus_key] = button
	return button


func _fit(text: String, max_width: float, font_size: int, weight: int = 0) -> String:
	if Look.text_size(text, font_size, weight).x <= max_width:
		return text
	var out := text
	while out.length() > 1 and Look.text_size(out + "…", font_size, weight).x > max_width:
		out = out.substr(0, out.length() - 1)
	return out + "…"


func _on_focus_entered() -> void:
	if _focus_sound_armed and not _suppress_focus_sound:
		Sfx.play(self, Sfx.SELECT)


func _chain_focus(buttons: Array) -> void:
	var list: Array[Control] = []
	for entry: Variant in buttons:
		if entry is Control and is_instance_valid(entry) and (entry as Control).focus_mode == Control.FOCUS_ALL:
			list.append(entry)
	if list.is_empty():
		return
	for i in list.size():
		var current := list[i]
		var next := list[(i + 1) % list.size()]
		var prev := list[(i - 1 + list.size()) % list.size()]
		current.focus_next = current.get_path_to(next)
		current.focus_previous = current.get_path_to(prev)


func _set_neighbors(control: Control, left: Control, right: Control, top: Control, bottom: Control) -> void:
	if control == null:
		return
	for pair: Array in [[SIDE_LEFT, left], [SIDE_RIGHT, right], [SIDE_TOP, top], [SIDE_BOTTOM, bottom]]:
		var target: Control = pair[1]
		if target == null:
			target = control
		control.set_focus_neighbor(int(pair[0]), control.get_path_to(target))


func _grab(control: Control) -> void:
	if control == null or not is_instance_valid(control) or not control.is_inside_tree():
		return
	_suppress_focus_sound = true
	control.grab_focus()
	_suppress_focus_sound = false


func _show_notice(text: String) -> void:
	_notice = text
	_notice_serial += 1
	queue_redraw()
	if text.is_empty():
		return
	var serial := _notice_serial
	var timer := get_tree().create_timer(3.5)
	timer.timeout.connect(func() -> void:
		if serial == _notice_serial and _notice == text:
			_notice = ""
			queue_redraw())


func _build() -> void:
	_clear_ui()
	if not _report_save.is_empty():
		_build_report()
		_arm_focus_after_build()
		return
	if _step == 0:
		# 选择主角是独立的晴空浅色页，不挂深色步骤条和底部教程栏。
		_build_identity_step()
		_arm_focus_after_build()
		return
	if _step == 1:
		# 设置昵称沿用同一晴空主题：左侧展示卡，右侧白色输入面板，底栏只留导航。
		_build_nickname_step()
		_arm_focus_after_build()
		return
	_build_topbar()
	_build_team_step()
	_arm_focus_after_build()


func _arm_focus_after_build() -> void:
	queue_redraw()
	var target: Control = null
	if _report_save.is_empty():
		if not _return_focus_key.is_empty():
			target = _controls.get(_return_focus_key)
		if target == null:
			if _step == 0:
				target = _char_buttons.get(_char_id)
			elif _step == 1:
				target = _nick_edit if _nick_edit != null else _controls.get("bottom_next")
			elif _step == 2:
				target = _controls.get("bottom_confirm")
				if target != null and (target as Button).disabled:
					target = _controls.get("mon_search")
	else:
		target = _report_buttons[0] if not _report_buttons.is_empty() else _controls.get("report_enter")
	_return_focus_key = ""
	if target != null and target.focus_mode == Control.FOCUS_ALL:
		_grab(target)
		if target == _nick_edit and _nick_edit != null:
			_nick_edit.caret_column = _nick_edit.text.length()
	_focus_sound_armed = true


func _build_topbar() -> void:
	var back_text := "返回" if _step == 0 else "上一步"
	var back := _add_button("step_back", "secondary", Rect2(16, 8, 92, 42), {"text": back_text})
	back.pressed.connect(_on_back_pressed)
	var labels: Array[String] = ["选择形象", "设置昵称", "初始伙伴"]
	if mode == "story" or mode == "profile":
		labels = ["选择形象", "设置昵称"]
	var count := labels.size()
	var total_w := 190.0 * count + 8.0 * (count - 1)
	var start_x := 448.0 - total_w * 0.5 + 36.0
	for i in count:
		var active := i == _step
		var done := i < _step
		var chip := _add_button("step_%d" % i, "step",
			Rect2(start_x + float(i) * 198.0, 8, 190, 42),
			{"number": str(i + 1), "text": labels[i], "active": active, "done": done})
		chip.disabled = not done and not active
		chip.pressed.connect(_on_step_chip_pressed.bind(i))
		_controls["step_%d" % i] = chip
	controls_caption()


func controls_caption() -> void:
	pass


func _build_identity_step() -> void:
	var ids := Profiles.character_ids()
	var count := ids.size()
	if count == 0:
		return
	var index := ids.find(_char_id)
	if index < 0:
		index = 0
		_char_id = ids[0]
		_outfit_id = Profiles.default_outfit(_char_id)
	var prev_id: String = ids[(index - 1 + count) % count]
	var next_id: String = ids[(index + 1) % count]
	_visible_chars.append(prev_id)
	_visible_chars.append(_char_id)
	_visible_chars.append(next_id)
	var center_rect := Rect2(roundf((CANVAS.x - HERO_CARD.x) * 0.5), HERO_CARD_TOP, HERO_CARD.x, HERO_CARD.y)
	var left_rect := Rect2(center_rect.position.x - CARD_GAP - SIDE_CARD.x, SIDE_CARD_TOP, SIDE_CARD.x, SIDE_CARD.y)
	var right_rect := Rect2(center_rect.end.x + CARD_GAP, SIDE_CARD_TOP, SIDE_CARD.x, SIDE_CARD.y)
	# 左右相邻卡只接受点击；中间当前卡是唯一的角色焦点，统一承载左右切换与确认。
	var left := _add_identity_card("neighbor_prev", "sky_side", left_rect, prev_id, -1, false)
	left.pressed.connect(_step_character.bind(-1))
	var right := _add_identity_card("neighbor_next", "sky_side", right_rect, next_id, 1, false)
	right.pressed.connect(_step_character.bind(1))
	var center := _add_identity_card("char_" + _char_id, "sky_hero", center_rect, _char_id, 0, true)
	center.selected = true
	center.pressed.connect(_on_next_pressed)
	_char_buttons[_char_id] = center
	_controls["hero_card"] = center
	_controls["hero_rect"] = center_rect
	# 只有多套造型的角色才出现造型胶囊，单套造型不再重复显示“默认造型”。
	var outfit_ids := Profiles.outfit_order(_char_id)
	if outfit_ids.size() > 1:
		var pill_gap := 8.0
		var pill_h := 34.0
		var widths: Array[float] = []
		var total := pill_gap * float(outfit_ids.size() - 1)
		for outfit_id: String in outfit_ids:
			var label := String(Profiles.outfit(_char_id, outfit_id).label)
			var width := maxf(76.0, Look.text_size(label, 15, 2).x + 32.0)
			widths.append(width)
			total += width
		var px := roundf(CANVAS.x * 0.5 - total * 0.5)
		var py := HERO_CARD_TOP + HERO_CARD.y + 12.0
		for i in outfit_ids.size():
			var outfit_id: String = outfit_ids[i]
			var label := String(Profiles.outfit(_char_id, outfit_id).label)
			var chip := _add_button("outfit_%s" % outfit_id, "sky_pill",
				Rect2(px, py, widths[i], pill_h), {"text": label}, "outfit_" + outfit_id)
			chip.selected = outfit_id == _outfit_id
			chip.pressed.connect(_on_outfit_pressed.bind(outfit_id))
			_outfit_buttons[outfit_id] = chip
			px += widths[i] + pill_gap
	var back := _add_button("step_back", "sky_secondary", IDENTITY_BACK_RECT, {"text": "返回"})
	back.pressed.connect(_on_back_pressed)
	var next := _add_button("bottom_next", "sky_primary", IDENTITY_NEXT_RECT, {"text": "下一步"})
	next.pressed.connect(_on_next_pressed)
	_controls["focus_default"] = next
	_wire_identity_focus()


func _outfit_for(char_id: String) -> String:
	var outfit := _outfit_id if char_id == _char_id else String(_char_outfits.get(char_id, Profiles.default_outfit(char_id)))
	if not Profiles.has_outfit(char_id, outfit):
		outfit = Profiles.default_outfit(char_id)
	return outfit


func _character_texture(char_id: String, outfit_id: String) -> Texture2D:
	var info := Profiles.outfit(char_id, outfit_id)
	var tex: Texture2D = Look.texture(String(info.texture))
	if tex == null:
		tex = Look.texture(String(info.fallback))
	return tex


func _add_identity_card(key: String, variant: String, rect: Rect2, char_id: String, direction: int,
		focusable: bool) -> Button:
	var meta := Profiles.character(char_id)
	var button := _add_button(key, variant, rect, {
		"texture": _character_texture(char_id, _outfit_for(char_id)),
		"label": String(meta.name), "direction": direction,
	}, ("char_" + char_id) if focusable else "", focusable)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return button


func _wire_identity_focus() -> void:
	var center: Control = _char_buttons.get(_char_id)
	if center == null:
		return
	var ordered: Array = []
	ordered.append(center)
	var first_chip: Control = null
	for outfit_id in Profiles.outfit_order(_char_id):
		if _outfit_buttons.has(outfit_id):
			var chip: Control = _outfit_buttons[outfit_id]
			ordered.append(chip)
			if first_chip == null:
				first_chip = chip
	ordered.append(_controls["step_back"])
	ordered.append(_controls["bottom_next"])
	_chain_focus(ordered)
	# 左右键专用于切换主角（在 _input 中统一处理），上下与 Tab 在卡片、造型、按钮间移动。
	var below: Control = first_chip if first_chip != null else _controls["bottom_next"]
	_set_neighbors(center, center, center, center, below)
	for outfit_id in _outfit_buttons:
		var chip: Control = _outfit_buttons[outfit_id]
		_set_neighbors(chip, chip, chip, center, _controls["bottom_next"])
	_set_neighbors(_controls["step_back"], _controls["step_back"], _controls["step_back"], center, _controls["step_back"])
	var next_up: Control = first_chip if first_chip != null else center
	_set_neighbors(_controls["bottom_next"], _controls["bottom_next"], _controls["bottom_next"], next_up, _controls["bottom_next"])


func _build_nickname_step() -> void:
	# 左侧沿用「选择主角」的当前主角卡，仅作展示，不占焦点。
	var preview := _add_button("nick_preview", "sky_hero", NICK_PREVIEW_RECT, {
		"texture": _character_texture(_char_id, _outfit_for(_char_id)),
		"label": String(Profiles.character(_char_id).name), "direction": 0,
	}, "", false)
	preview.disabled = true
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.mouse_default_cursor_shape = Control.CURSOR_ARROW
	# 右侧白卡在 _paint_nickname 中绘制；输入框盖在白卡上方。
	_controls["nick_panel"] = NICK_CARD_RECT
	_nick_edit = LineEdit.new()
	_nick_edit.name = "NicknameInput"
	_nick_edit.position = NICK_FIELD_RECT.position
	_nick_edit.size = NICK_FIELD_RECT.size
	_nick_edit.max_length = 0
	_nick_edit.text = _nickname
	_nick_edit.placeholder_text = "输入昵称"
	_nick_edit.caret_blink = true
	_nick_edit.add_theme_font_override("font", Look.font(2))
	_nick_edit.add_theme_font_size_override("font_size", 28)
	_nick_edit.add_theme_color_override("font_color", Paint.SKY_INK)
	_nick_edit.add_theme_color_override("font_selected_color", Paint.SKY_INK)
	_nick_edit.add_theme_color_override("font_placeholder_color", Color("#86A2BC"))
	_nick_edit.add_theme_color_override("caret_color", Paint.SKY_ACCENT)
	_nick_edit.add_theme_color_override("selection_color", Color(0.09, 0.47, 0.9, 0.22))
	var normal := _nickname_field_style(Paint.SKY_PLATE_TOP, Paint.SKY_CARD_EDGE, 2)
	var focused := _nickname_field_style(Color.WHITE, Paint.SKY_ACCENT, 2)
	focused.shadow_color = Color(0.09, 0.47, 0.9, 0.20)
	focused.shadow_size = 5
	_nick_edit.add_theme_stylebox_override("normal", normal)
	_nick_edit.add_theme_stylebox_override("focus", focused)
	_nick_edit.add_theme_stylebox_override("read_only", normal)
	_nick_edit.text_changed.connect(_on_nick_changed)
	_nick_edit.gui_input.connect(_on_nick_gui_input)
	add_child(_nick_edit)
	_focusable.append(_nick_edit)
	_controls["nick_input"] = _nick_edit
	_nick_error = _nickname_error(_nickname)
	# 底栏与选角页同一位置：创建时「上一步／下一步」，编辑资料时「取消／上一步／保存」。
	var next := _add_button("bottom_next", "sky_primary", IDENTITY_NEXT_RECT,
		{"text": "保存" if mode == "profile" else "下一步"})
	next.pressed.connect(_on_next_pressed)
	var back := _add_button("bottom_back", "sky_secondary", IDENTITY_BACK_RECT, {"text": "上一步"})
	back.pressed.connect(_on_back_pressed)
	var ordered: Array = [_nick_edit, back]
	if mode == "profile":
		var cancel := _add_button("bottom_cancel", "sky_secondary", PROFILE_BACK_RECT, {"text": "取消"})
		cancel.pressed.connect(func(): cancelled.emit())
		ordered.append(cancel)
		ordered.append(next)
		_chain_focus(ordered)
		_set_neighbors(back, back, cancel, _nick_edit, back)
		_set_neighbors(cancel, back, next, _nick_edit, cancel)
		_set_neighbors(next, cancel, next, _nick_edit, next)
	else:
		ordered.append(next)
		_chain_focus(ordered)
		_set_neighbors(back, back, next, _nick_edit, back)
		_set_neighbors(next, back, next, _nick_edit, next)
	_controls["focus_default"] = next
	_validate_nick_button()


func _nickname_field_style(fill: Color, border: Color, width: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(16)
	box.content_margin_left = 24
	box.content_margin_right = 24
	box.anti_aliasing = true
	return box


func _line_edit_style(fill: Color, border: Color, width: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(width)
	box.content_margin_left = 14
	box.content_margin_right = 14
	box.corner_radius_top_left = 2
	box.corner_radius_top_right = 2
	box.corner_radius_bottom_left = 2
	box.corner_radius_bottom_right = 2
	return box


func _build_team_step() -> void:
	if _selected_runtime == 0:
		_selected_runtime = 252
	if not Catalog.is_eligible(_selected_runtime) and _members.is_empty():
		_selected_runtime = 252
	if _active_slot >= 0 and _active_slot >= _members.size():
		_active_slot = -1
	_apply_filters()
	# 顶部标题与搜索筛选行（实际绘制在 _paint 中，控件在此创建）。
	var search := LineEdit.new()
	search.name = "MonSearch"
	search.position = Vector2(24, 92)
	search.size = Vector2(130, 28)
	search.placeholder_text = "搜索名称或编号"
	search.text = _search_text
	search.add_theme_font_override("font", Look.font(1))
	search.add_theme_font_size_override("font_size", 13)
	search.add_theme_color_override("font_color", Look.INK)
	search.add_theme_color_override("font_placeholder_color", Look.FAINT)
	search.add_theme_color_override("caret_color", Look.GOLD)
	search.add_theme_stylebox_override("normal", _line_edit_style(Look.ROW, Look.LINE, 1))
	search.add_theme_stylebox_override("focus", _line_edit_style(Look.ROW_HOVER, Look.GOLD, 1))
	search.text_changed.connect(_on_search_changed)
	add_child(search)
	_focusable.append(search)
	_controls["mon_search"] = search
	_controls["filter_region"] = _add_button("filter_region", "chip", Rect2(160, 92, 108, 28),
		{"text": "地区  " + _region_filter, "caret": true})
	_controls["filter_region"].pressed.connect(_cycle_region)
	_controls["filter_type"] = _add_button("filter_type", "chip", Rect2(274, 92, 112, 28),
		{"text": "属性  " + _type_filter_label(), "caret": true})
	_controls["filter_type"].pressed.connect(_cycle_type)
	_controls["filter_stage"] = _add_button("filter_stage", "chip", Rect2(392, 92, 94, 28),
		{"text": "阶段  " + _stage_filter, "caret": true})
	_controls["filter_stage"].pressed.connect(_cycle_stage)
	_controls["filter_only"] = _add_button("filter_only", "chip", Rect2(24, 124, 100, 26),
		{"text": "只看可选", "caret": false})
	_controls["filter_only"].selected = _only_eligible
	_controls["filter_only"].pressed.connect(_toggle_only_eligible)
	_controls["filter_reset"] = _add_button("filter_reset", "chip", Rect2(132, 124, 66, 26),
		{"text": "重置", "caret": false})
	_controls["filter_reset"].pressed.connect(_reset_filters)
	# 滚动网格。
	_selector_scroll = ScrollContainer.new()
	_selector_scroll.name = "MonScroll"
	_selector_scroll.position = Vector2(20, 154)
	_selector_scroll.size = Vector2(496, 372)
	_selector_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_selector_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	add_child(_selector_scroll)
	var grid := GridContainer.new()
	grid.name = "MonGrid"
	grid.columns = GRID_COLS
	grid.add_theme_constant_override("h_separation", int(MON_GAP))
	grid.add_theme_constant_override("v_separation", int(MON_GAP))
	_selector_scroll.add_child(grid)
	_controls["mon_grid"] = grid
	# 底部六个队伍槽与操作按钮。
	for i in 6:
		var slot := _add_button("team_slot_%d" % i, "slot",
			Rect2(14.0 + float(i) * 88.0, 540, 84, 82), {"empty": true}, "slot_%d" % i)
		slot.pressed.connect(_on_slot_clicked.bind(i))
		_slot_buttons.append(slot)
	_controls["move_left"] = _add_button("move_left", "secondary", Rect2(546, 562, 60, 40), {"text": "左移"})
	_controls["move_left"].pressed.connect(_move_active.bind(-1))
	_controls["move_right"] = _add_button("move_right", "secondary", Rect2(610, 562, 60, 40), {"text": "右移"})
	_controls["move_right"].pressed.connect(_move_active.bind(1))
	_controls["remove_member"] = _add_button("remove_member", "secondary", Rect2(674, 562, 60, 40), {"text": "移除"})
	_controls["remove_member"].pressed.connect(_remove_active)
	_controls["bottom_confirm"] = _add_button("bottom_confirm", "primary", Rect2(748, 556, 136, 48), {"text": "确认选择"})
	_controls["bottom_confirm"].pressed.connect(_open_confirm_modal)
	# 右侧操作按钮。
	_controls["moves_edit"] = _add_button("moves_edit", "secondary", Rect2(536, 487, 156, 34), {"text": "调整招式"})
	_controls["moves_edit"].pressed.connect(_on_moves_edit_pressed)
	_controls["right_action"] = _add_button("right_action", "primary", Rect2(700, 487, 164, 34), {"text": "加入队伍"})
	_controls["right_action"].pressed.connect(_on_right_action)
	_rebuild_grid()
	_refresh_team_ui()
	_wire_team_focus()


func _wire_team_focus() -> void:
	var chips: Array = [_controls["mon_search"], _controls["filter_region"], _controls["filter_type"],
		_controls["filter_stage"], _controls["filter_only"], _controls["filter_reset"]]
	_chain_focus(chips)
	# 网格方向在 _wire_grid_neighbors 中按行列连接。
	_set_neighbors(_controls["mon_search"], _controls["mon_search"], _controls["filter_region"],
		_controls["step_back"], _controls["filter_only"])
	_set_neighbors(_controls["filter_region"], _controls["mon_search"], _controls["filter_type"],
		_controls["step_back"], _controls["filter_only"])
	_set_neighbors(_controls["filter_type"], _controls["filter_region"], _controls["filter_stage"],
		_controls["step_back"], _controls["filter_only"])
	_set_neighbors(_controls["filter_stage"], _controls["filter_type"], _controls["filter_stage"],
		_controls["step_back"], _controls["filter_only"])
	_set_neighbors(_controls["filter_only"], _controls["filter_only"], _controls["filter_reset"],
		_controls["mon_search"], _controls["bottom_confirm"])
	_set_neighbors(_controls["filter_reset"], _controls["filter_only"], _controls["filter_reset"],
		_controls["mon_search"], _controls["bottom_confirm"])
	var bottom: Array = []
	for i in 6:
		bottom.append(_slot_buttons[i])
	bottom.append(_controls["move_left"])
	bottom.append(_controls["move_right"])
	bottom.append(_controls["remove_member"])
	bottom.append(_controls["bottom_confirm"])
	for i in bottom.size():
		var control: Control = bottom[i]
		_set_neighbors(control,
			bottom[(i - 1 + bottom.size()) % bottom.size()], bottom[(i + 1) % bottom.size()],
			control, _controls["right_action"] if i >= 6 else control)
	_chain_focus(bottom)
	_set_neighbors(_controls["moves_edit"], _controls["moves_edit"], _controls["right_action"],
		_controls["filter_only"], _controls["bottom_confirm"])
	_set_neighbors(_controls["right_action"], _controls["moves_edit"], _controls["right_action"],
		_controls["filter_only"], _controls["bottom_confirm"])
	_set_neighbors(_controls["step_back"], _controls["step_back"], _controls["mon_search"],
		_controls["step_back"], _controls["filter_only"])
	# 槽位支持拖动换位。
	for i in 6:
		_slot_buttons[i].gui_input.connect(_on_slot_gui_input.bind(i))


func _apply_filters() -> void:
	_filtered.clear()
	var query := _search_text.strip_edges().to_lower()
	for runtime: int in Catalog.runtime_ids():
		if _only_eligible and not Catalog.is_eligible(runtime):
			continue
		if _region_filter != "全部" and Catalog.region_of(runtime) != _region_filter:
			continue
		var species := Catalog.species_for(runtime)
		if _type_filter != "全部":
			var labels: Array[String] = []
			for type_id: Variant in species.get("types", []):
				labels.append(Catalog.type_label(String(type_id)))
			if not labels.has(_type_filter):
				continue
		if _stage_filter != "全部" and Catalog.STAGE_LABELS.get(int(species.get("stage", 1)), "一阶") != _stage_filter:
			continue
		if not query.is_empty():
			var num := str(runtime)
			var padded := "%04d" % runtime
			var name := String(species.get("name", ""))
			if not name.to_lower().contains(query) and not num.contains(query) and not padded.contains(query):
				continue
		_filtered.append(runtime)


func _rebuild_grid() -> void:
	var grid: GridContainer = _controls.get("mon_grid")
	if grid == null:
		return
	for child in grid.get_children():
		if child is Control:
			_focusable.erase(child)
		grid.remove_child(child)
		child.queue_free()
	_grid_buttons.clear()
	for runtime in _filtered:
		var species := Catalog.species_for(runtime)
		var button := Button.new()
		button.flat = true
		button.text = ""
		button.focus_mode = Control.FOCUS_ALL
		button.custom_minimum_size = MON_CELL
		button.size = MON_CELL
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.focus_entered.connect(_on_grid_focus.bind(runtime))
		for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		button.set_script(PosterButton)
		_focusable.append(button)
		button.variant = "mon"
		button.payload = {
			"texture": MemberAssets.portrait_texture(runtime),
			"name": String(species.get("name", "")),
			"number": "%03d" % runtime,
			"eligible": Catalog.is_eligible(runtime),
		}
		button.pressed.connect(_on_grid_pressed.bind(runtime))
		button.gui_input.connect(_on_grid_gui_input.bind(runtime))
		grid.add_child(button)
		_grid_buttons[runtime] = button
	_wire_grid_neighbors()
	_refresh_grid_state()


func _wire_grid_neighbors() -> void:
	var count := _filtered.size()
	for index in count:
		var runtime := _filtered[index]
		var button: Control = _grid_buttons[runtime]
		var col := index % GRID_COLS
		var row := index / GRID_COLS
		var left: Control = _grid_buttons[_filtered[index - 1]] if col > 0 else _controls["filter_only"]
		var right: Control = _grid_buttons[_filtered[index + 1]] if col < GRID_COLS - 1 and index + 1 < count else _controls["right_action"]
		var top: Control = _grid_buttons[_filtered[index - GRID_COLS]] if row > 0 else _controls["filter_only"]
		var bottom: Control = _grid_buttons[_filtered[index + GRID_COLS]] if index + GRID_COLS < count else _slot_buttons[0]
		_set_neighbors(button, left, right, top, bottom)
		var next: Control = _grid_buttons[_filtered[(index + 1) % count]]
		var prev: Control = _grid_buttons[_filtered[(index - 1 + count) % count]]
		button.focus_next = button.get_path_to(next)
		button.focus_previous = button.get_path_to(prev)


func _refresh_grid_state() -> void:
	var team_ids: Array[int] = []
	for i in _members.size():
		team_ids.append(int(_members[i].species_id))
	for runtime: int in _grid_buttons:
		var button: Button = _grid_buttons[runtime]
		var idx := team_ids.find(runtime)
		var payload_copy: Dictionary = button.payload.duplicate()
		payload_copy["team_index"] = idx
		button.payload = payload_copy
		button.selected = runtime == _selected_runtime
		button.queue_redraw()


# ── 焦点/输入 ────────────────────────────────────────────
func _input(event: InputEvent) -> void:
	if _move_editor != null:
		return
	if _modal_layer == null and _step == 2 and _report_save.is_empty() and event is InputEventMouseButton:
		var drag_mouse := event as InputEventMouseButton
		if drag_mouse.button_index == MOUSE_BUTTON_LEFT:
			if drag_mouse.pressed:
				var pressed_slot := _slot_at(drag_mouse.position)
				if pressed_slot >= 0 and pressed_slot < _members.size():
					_drag_from = pressed_slot
			elif _drag_from >= 0:
				var from_slot := _drag_from
				_drag_from = -1
				var target_slot := _slot_at(drag_mouse.position)
				if target_slot >= 0 and target_slot != from_slot and target_slot < _members.size() and _pending_slot() < 0:
					get_viewport().set_input_as_handled()
					_swap_members(from_slot, target_slot)
					return
	if _modal_layer != null:
		# 弹层独占焦点；Esc 与手柄取消关闭最上层弹窗。
		var mkey := event as InputEventKey
		var mpad := event as InputEventJoypadButton
		if (mkey != null and mkey.pressed and not mkey.echo and mkey.keycode == KEY_ESCAPE) \
				or (mpad != null and mpad.pressed and mpad.button_index == JOY_BUTTON_B):
			get_viewport().set_input_as_handled()
			_close_modal(true)
		return
	if Time.get_ticks_msec() < _input_guard_until:
		if event is InputEventKey:
			if (event as InputEventKey).pressed:
				get_viewport().set_input_as_handled()
				return
		elif event is InputEventJoypadButton:
			if (event as InputEventJoypadButton).pressed:
				get_viewport().set_input_as_handled()
				return
		elif event is InputEventMouseButton:
			if (event as InputEventMouseButton).pressed:
				get_viewport().set_input_as_handled()
				return
	if _step == 0 and _modal_layer == null and _report_save.is_empty() and _handle_identity_input(event):
		return
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	var cancel_pressed := (key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE) \
		or (pad != null and pad.pressed and pad.button_index == JOY_BUTTON_B)
	if not cancel_pressed:
		return
	get_viewport().set_input_as_handled()
	if _nick_edit != null and _nick_edit.has_focus():
		_nick_edit.release_focus()
		_grab(_controls.get("bottom_back"))
		return
	_on_back_pressed()


## 选择主角：左右方向键／A、D、手柄方向键与滚轮切换三卡轮播。
func _handle_identity_input(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		if key.keycode in [KEY_LEFT, KEY_A]:
			get_viewport().set_input_as_handled()
			_step_character(-1)
			return true
		if key.keycode in [KEY_RIGHT, KEY_D]:
			get_viewport().set_input_as_handled()
			_step_character(1)
			return true
	var pad := event as InputEventJoypadButton
	if pad != null and pad.pressed:
		if pad.button_index == JOY_BUTTON_DPAD_LEFT:
			get_viewport().set_input_as_handled()
			_step_character(-1)
			return true
		if pad.button_index == JOY_BUTTON_DPAD_RIGHT:
			get_viewport().set_input_as_handled()
			_step_character(1)
			return true
	var mouse := event as InputEventMouseButton
	if mouse != null and mouse.pressed and mouse.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		get_viewport().set_input_as_handled()
		_step_character(-1 if mouse.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
		return true
	return false


func _on_step_chip_pressed(index: int) -> void:
	if index >= _step or _modal_layer != null:
		return
	_go_to_step(index)


func _on_back_pressed() -> void:
	if _submitting or _modal_layer != null:
		return
	if _step > 0:
		if _step == 2 and _pending_slot() >= 0:
			_ask_pending({"type": "back"})
			return
		_go_to_step(_step - 1, true)
	else:
		if mode == "battle" and service != null:
			# 第一步返回封面也保留未领取草稿中的形象选择。
			var written := _persist_draft(0)
			if not bool(written.get("ok", false)):
				return
		Sfx.play(self, Sfx.CANCEL, -13.0)
		cancelled.emit()


func _go_to_step(target: int, from_back: bool = false) -> void:
	if mode == "battle" and service != null:
		var save_step := clampi(target, 0, 2)
		# 返回已完成的步骤时，把当前草稿步骤写为返回后的步骤。
		var written: Dictionary = _persist_draft(save_step)
		if not bool(written.get("ok", false)):
			_show_notice("草稿保存失败，请重试")
			return
	_step = target
	_return_focus_key = ""
	if _step == 0:
		_return_focus_key = "char_" + _char_id
	_build()


func _on_next_pressed() -> void:
	if _submitting or _modal_layer != null:
		return
	if _step == 0:
		_char_outfits[_char_id] = _outfit_id
		if mode == "battle" and service != null:
			var written := _persist_draft(1)
			if not bool(written.get("ok", false)):
				_show_notice("草稿保存失败，请重试")
				return
		Sfx.play(self, Sfx.CONFIRM, -12.0)
		_step = 1
		_build()
		return
	if _step == 1:
		if mode == "profile":
			_submit_profile()
			return
		var check := _validate_nickname(_nickname)
		if not bool(check.ok):
			_nick_error = String(check.message)
			queue_redraw()
			return
		_nickname = String(check.value)
		if mode == "story":
			Sfx.play(self, Sfx.CONFIRM, -11.0)
			story_identity_confirmed.emit({
				"nickname": _nickname, "character_id": _char_id, "outfit_id": _outfit_id,
				"hero_id": Profiles.map_hero(_char_id),
			})
			return
		if service != null:
			var written := _persist_draft(2)
			if not bool(written.get("ok", false)):
				_nick_error = "草稿保存失败，请重试"
				queue_redraw()
				return
		Sfx.play(self, Sfx.CONFIRM, -11.0)
		_step = 2
		_build()


func _submit_profile() -> void:
	var check := _validate_nickname(_nickname)
	if not bool(check.ok):
		_nick_error = String(check.message)
		queue_redraw()
		return
	if service == null:
		return
	_submitting = true
	var result: Dictionary = service.update_battle_profile(String(check.value), _char_id, _outfit_id)
	_submitting = false
	if bool(result.get("ok", false)):
		Sfx.play(self, Sfx.CONFIRM, -11.0)
		profile_updated.emit(result.save)
	else:
		_nick_error = String(result.get("message", "保存失败，请重试"))
		queue_redraw()
		_show_notice(_nick_error)


# ── 第一步：形象与昵称 ────────────────────────────────────
## 三卡轮播：-1 向左、+1 向右，首尾循环。切换时保存旧角色造型并回填新角色上次的造型。
func _step_character(direction: int) -> void:
	if direction == 0 or _step != 0 or _modal_layer != null or not _report_save.is_empty():
		return
	var ids := Profiles.character_ids()
	if ids.is_empty():
		return
	var index := ids.find(_char_id)
	if index < 0:
		index = 0
	var target: String = ids[(index + direction + ids.size()) % ids.size()]
	if target == _char_id:
		return
	_preview_character(target)
	Sfx.play(self, Sfx.SELECT)


func _preview_character(char_id: String) -> void:
	if _char_id == char_id:
		return
	_char_outfits[_char_id] = _outfit_id
	_char_id = char_id
	_outfit_id = String(_char_outfits.get(_char_id, Profiles.default_outfit(_char_id)))
	if not Profiles.has_outfit(_char_id, _outfit_id):
		_outfit_id = Profiles.default_outfit(_char_id)
	if not _nickname_touched:
		_nickname = Profiles.display_name(_char_id)
	if _step == 0:
		_return_focus_key = "char_" + _char_id
		_build()
	else:
		_build()


func _on_outfit_pressed(outfit_id: String) -> void:
	if not Profiles.has_outfit(_char_id, outfit_id) or outfit_id == _outfit_id:
		return
	_outfit_id = outfit_id
	_char_outfits[_char_id] = outfit_id
	if mode == "profile" and _step == 1:
		# 资料编辑第二步仍可从左侧预览造型变化由返回处理；此处无造型按钮。
		return
	_return_focus_key = "outfit_" + outfit_id
	_build()


func _on_nick_changed(new_text: String) -> void:
	if _nick_edit == null:
		return
	if new_text != _nickname:
		_nickname_touched = true
	_nickname = new_text
	_nick_error = _nickname_error(_nickname)
	_validate_nick_button()
	queue_redraw()


func _on_nick_gui_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		if _nick_edit != null and _nick_edit.has_ime_text():
			accept_event()
			return
		accept_event()
		_on_next_pressed()


func _nickname_error(raw: String) -> String:
	var stripped := raw.strip_edges()
	if stripped.is_empty():
		return "昵称不能为空"
	if stripped.length() > int(service.DEFAULTS.nickname_max) if service != null else stripped.length() > 10:
		return "昵称最多 10 个字符"
	for index in stripped.length():
		var code := stripped.unicode_at(index)
		if code < 32 or code == 127:
			return "昵称不能包含换行或控制字符"
	return ""


func _validate_nick_button() -> bool:
	var ok := _nickname_error(_nickname).is_empty()
	var next: Control = _controls.get("bottom_next")
	if next != null:
		next.disabled = not ok
	return ok


func _validate_nickname(raw: String) -> Dictionary:
	var stripped := raw.strip_edges()
	if stripped.is_empty():
		return {"ok": false, "message": "昵称不能为空"}
	if stripped.length() > 10:
		return {"ok": false, "message": "昵称最多 10 个字符"}
	for index in stripped.length():
		var code := stripped.unicode_at(index)
		if code < 32 or code == 127:
			return {"ok": false, "message": "昵称不能包含换行或控制字符"}
	return {"ok": true, "value": stripped, "message": ""}


# ── 第三步：初始六只自选 ──────────────────────────────────
func _build_draft_payload(step_value: int) -> Dictionary:
	var nickname := _nickname
	if not _nickname_touched:
		nickname = Profiles.display_name(_char_id)
	return {
		"schema_version": 1, "kind": "creation_draft", "step": clampi(step_value, 0, 2),
		"character_id": _char_id, "outfit_id": _outfit_id,
		"nickname": nickname, "nickname_touched": _nickname_touched,
		"members": _members.duplicate(true), "updated_at": "",
	}


func _persist_draft(step_value: int) -> Dictionary:
	if service == null:
		return {"ok": false, "message": "缺少存档服务"}
	var result: Dictionary = service.save_draft(_build_draft_payload(step_value))
	if not bool(result.get("ok", false)):
		_show_notice("草稿保存失败，请重试")
	return result


func _load_candidate_ability(runtime_id: int) -> void:
	if _recall.has(runtime_id):
		var mem: Dictionary = _recall[runtime_id]
		_selected_ability_id = int(mem.ability_id)
		_selected_ability_slot = String(mem.ability_slot)
		return
	var species := Catalog.species_for(runtime_id)
	var default_opt := Catalog.default_ability(species)
	_selected_ability_id = int(default_opt.get("id", 0))
	_selected_ability_slot = String(default_opt.get("slot", ""))


func _team_index_of(runtime_id: int) -> int:
	for i in _members.size():
		if int(_members[i].species_id) == runtime_id:
			return i
	return -1


func _selected_allowed() -> bool:
	return Catalog.is_eligible(_selected_runtime)


func _pending_slot() -> int:
	if _active_slot < 0 or _active_slot >= _members.size():
		return -1
	var member: Dictionary = _members[_active_slot]
	if int(member.species_id) != _selected_runtime:
		return -1
	if int(member.ability_id) != _selected_ability_id or String(member.ability_slot) != _selected_ability_slot:
		return _active_slot
	return -1


func _ask_pending(action: Dictionary) -> void:
	_pending_action = action
	_open_modal("pending")
	_modal_target = action


func _resolve_pending_apply() -> bool:
	var slot := _pending_slot()
	if slot < 0:
		return true
	var old_ability_id := int(_members[slot].ability_id)
	var old_ability_slot := String(_members[slot].ability_slot)
	_members[slot]["ability_id"] = _selected_ability_id
	_members[slot]["ability_slot"] = _selected_ability_slot
	_recall[_selected_runtime] = {"ability_id": _selected_ability_id, "ability_slot": _selected_ability_slot}
	if service != null and mode == "battle":
		var written := _persist_draft(2)
		if not bool(written.get("ok", false)):
			# 回滚内存变更，保持原显示。
			_members[slot]["ability_id"] = old_ability_id
			_members[slot]["ability_slot"] = old_ability_slot
			return false
	return true


func _resolve_pending_discard() -> void:
	var slot := _active_slot
	if slot >= 0 and slot < _members.size():
		_selected_ability_id = int(_members[slot].ability_id)
		_selected_ability_slot = String(_members[slot].ability_slot)


func _pending_confirm(apply_change: bool) -> void:
	var action := _pending_action.duplicate(true)
	_pending_action = {}
	if apply_change:
		if not _resolve_pending_apply():
			_close_modal(false)
			_show_notice("草稿保存失败，请重试")
			_refresh_team_ui()
			return
	else:
		_resolve_pending_discard()
	_close_modal(false)
	match String(action.get("type", "")):
		"select":
			_select_preview_runtime(int(action.runtime_id), true)
		"slot":
			_select_preview_runtime(int(_members[int(action.index)].species_id), true)
		"back":
			_go_to_step(1, true)
		"add":
			_do_add_selected()
		"remove":
			_do_remove_active()
		_:
			_refresh_team_ui()


func _on_grid_focus(runtime: int) -> void:
	if _modal_layer != null:
		return
	_focus_preview_runtime(runtime)


func _focus_preview_runtime(runtime: int) -> void:
	if _pending_slot() >= 0 and runtime != _selected_runtime:
		_ask_pending({"type": "select", "runtime_id": runtime})
		return
	_select_preview_runtime(runtime, false)


func _select_preview_runtime(runtime: int, update_focus: bool) -> void:
	_selected_runtime = runtime
	var idx := _team_index_of(runtime)
	if idx >= 0:
		_active_slot = idx
		_selected_ability_id = int(_members[idx].ability_id)
		_selected_ability_slot = String(_members[idx].ability_slot)
	else:
		_active_slot = -1
		_load_candidate_ability(runtime)
	_refresh_team_ui()
	if update_focus and _grid_buttons.has(runtime):
		_grab(_grid_buttons[runtime])


func _on_grid_pressed(runtime: int) -> void:
	if _modal_layer != null:
		return
	if _pending_slot() >= 0 and runtime != _selected_runtime:
		_ask_pending({"type": "select", "runtime_id": runtime})
		return
	_select_preview_runtime(runtime, false)


func _on_grid_gui_input(event: InputEvent, runtime: int) -> void:
	var mouse := event as InputEventMouseButton
	if mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT and mouse.double_click:
		get_viewport().set_input_as_handled()
		_double_click_runtime(runtime)


func _double_click_runtime(runtime: int) -> void:
	if _modal_layer != null or _submitting:
		return
	if _pending_slot() >= 0 and runtime != _selected_runtime:
		_ask_pending({"type": "select", "runtime_id": runtime})
		return
	_select_preview_runtime(runtime, false)
	var idx := _team_index_of(runtime)
	if idx >= 0:
		_active_slot = idx
		_refresh_team_ui()
		return
	if not Catalog.is_eligible(runtime):
		_show_notice(Catalog.exclusion_reason(runtime))
		return
	if _members.size() >= 6:
		_show_notice("已选满六只，请先移除一只")
		return
	_do_add_selected()


func _do_add_selected() -> void:
	if not Catalog.is_eligible(_selected_runtime):
		_show_notice(Catalog.exclusion_reason(_selected_runtime))
		return
	if _members.size() >= 6:
		_show_notice("已选满六只，请先移除一只")
		return
	if _team_index_of(_selected_runtime) >= 0:
		_active_slot = _team_index_of(_selected_runtime)
		_refresh_team_ui()
		return
	var check := Catalog.can_add(_member_ids(), _selected_runtime)
	if not bool(check.get("ok", false)):
		_show_notice(String(check.reason))
		return
	_members.append({"species_id": _selected_runtime, "form_key": "0",
		"ability_id": _selected_ability_id, "ability_slot": _selected_ability_slot,
		"equipped": Catalog.starting_moves(Catalog.species_for(_selected_runtime))})
	_recall[_selected_runtime] = {"ability_id": _selected_ability_id, "ability_slot": _selected_ability_slot}
	_active_slot = _members.size() - 1
	if service != null:
		var written := _persist_draft(2)
		if not bool(written.get("ok", false)):
			_members.pop_back()
			_active_slot = -1
			_refresh_team_ui()
			return
	Sfx.play(self, Sfx.CONFIRM, -14.0)
	_refresh_team_ui()


func _member_ids() -> Array[int]:
	var ids: Array[int] = []
	for member in _members:
		ids.append(int(member.species_id))
	return ids


func _on_slot_clicked(index: int) -> void:
	if _modal_layer != null or index >= _members.size() or index >= 6:
		return
	if _pending_slot() >= 0:
		if index != _active_slot:
			_ask_pending({"type": "slot", "index": index})
		return
	_active_slot = index
	_select_preview_runtime(int(_members[index].species_id), false)
	Sfx.play(self, Sfx.SELECT, -16.0)


func _on_slot_gui_input(event: InputEvent, index: int) -> void:
	var mouse := event as InputEventMouseButton
	if mouse == null or not mouse.pressed or mouse.button_index != MOUSE_BUTTON_LEFT:
		return
	if _modal_layer != null or _move_editor != null or index >= _members.size():
		return
	if mouse.double_click and _pending_slot() < 0:
		get_viewport().set_input_as_handled()
		_active_slot = index
		_select_preview_runtime(int(_members[index].species_id), false)
		_open_move_editor_for_member(index)
		return
	# 拖动换位：按下记录来源槽，释放时落入另一槽则交换整条记录（含特性）。
	if index != _active_slot and _pending_slot() < 0:
		get_viewport().set_input_as_handled()


func _is_dragging_slot_valid(from_index: int, to_index: int) -> bool:
	return from_index >= 0 and to_index >= 0 and from_index < _members.size() and to_index < _members.size() and from_index != to_index


func _swap_members(a: int, b: int) -> void:
	if not _is_dragging_slot_valid(a, b):
		return
	var temp: Dictionary = _members[a]
	_members[a] = _members[b]
	_members[b] = temp
	if service != null:
		var written := _persist_draft(2)
		if not bool(written.get("ok", false)):
			_members[b] = _members[a]
			_members[a] = temp
			_show_notice("草稿保存失败，请重试")
			_refresh_team_ui()
			return
	_active_slot = b
	_selected_runtime = int(_members[b].species_id)
	_selected_ability_id = int(_members[b].ability_id)
	_selected_ability_slot = String(_members[b].ability_slot)
	_refresh_team_ui()


func _swap_slots(from_index: int, to_index: int) -> void:
	_swap_members(from_index, to_index)


func _move_active(direction: int) -> void:
	if _modal_layer != null or _active_slot < 0 or _active_slot >= _members.size():
		return
	if _pending_slot() >= 0:
		_ask_pending({"type": "move", "direction": direction})
		return
	_do_move_active(direction)


func _do_move_active(direction: int) -> void:
	var target := _active_slot + direction
	if target < 0 or target >= _members.size():
		return
	_swap_members(_active_slot, target)


func _remove_active() -> void:
	if _modal_layer != null or _active_slot < 0 or _active_slot >= _members.size():
		return
	if _pending_slot() >= 0:
		_ask_pending({"type": "remove"})
		return
	_do_remove_active()


func _do_remove_active() -> void:
	var index := _active_slot
	if index < 0 or index >= _members.size():
		return
	var removed: Dictionary = _members[index]
	_members.remove_at(index)
	_recall[int(removed.species_id)] = {"ability_id": int(removed.ability_id), "ability_slot": String(removed.ability_slot)}
	if service != null:
		var written := _persist_draft(2)
		if not bool(written.get("ok", false)):
			_members.insert(index, removed)
			_refresh_team_ui()
			return
	if _members.is_empty():
		_active_slot = -1
		_selected_runtime = 0
		_start_default_preview()
	else:
		_active_slot = mini(index, _members.size() - 1)
		_selected_runtime = int(_members[_active_slot].species_id)
		_selected_ability_id = int(_members[_active_slot].ability_id)
		_selected_ability_slot = String(_members[_active_slot].ability_slot)
	Sfx.play(self, Sfx.CANCEL, -16.0)
	_refresh_team_ui()


func _start_default_preview() -> void:
	if _selected_runtime == 0:
		_selected_runtime = 252
	_load_candidate_ability(_selected_runtime)


func _on_right_action() -> void:
	if _modal_layer != null or _submitting:
		return
	if _pending_slot() >= 0:
		if _resolve_pending_apply():
			Sfx.play(self, Sfx.CONFIRM, -14.0)
		else:
			_show_notice("草稿保存失败，请重试")
		_refresh_team_ui()
		return
	var idx := _team_index_of(_selected_runtime)
	if idx >= 0:
		_active_slot = idx
		_refresh_team_ui()
		return
	if not Catalog.is_eligible(_selected_runtime):
		_show_notice(Catalog.exclusion_reason(_selected_runtime))
		return
	_do_add_selected()


func select_first_ability() -> void:
	var species := Catalog.species_for(_selected_runtime)
	var options := Catalog.ability_options(species)
	if options.is_empty():
		return
	_selected_ability_id = int(options[0].id)
	_selected_ability_slot = String(options[0].slot)
	_refresh_team_ui()


func _on_ability_pressed(ability_id: int, slot: String) -> void:
	if _modal_layer != null:
		return
	if _selected_ability_id == ability_id and _selected_ability_slot == slot:
		return
	_selected_ability_id = ability_id
	_selected_ability_slot = slot
	if _active_slot < 0:
		_recall[_selected_runtime] = {"ability_id": ability_id, "ability_slot": slot}
	_refresh_team_ui()


func _refresh_team_ui() -> void:
	if _step != 2:
		queue_redraw()
		return
	# 过滤器文本
	if _controls.has("filter_region"):
		_controls["filter_region"].update_payload({"text": "地区  " + _region_filter, "caret": true})
		_controls["filter_type"].update_payload({"text": "属性  " + _type_filter_label(), "caret": true})
		_controls["filter_stage"].update_payload({"text": "阶段  " + _stage_filter, "caret": true})
		_controls["filter_only"].selected = _only_eligible
	_refresh_grid_state()
	# 底部六个槽位
	for i in 6:
		var slot: Button = _slot_buttons[i]
		if i < _members.size():
			var member: Dictionary = _members[i]
			var runtime := int(member.species_id)
			var species := Catalog.species_for(runtime)
			var ability_label := ""
			var hidden := false
			for option: Dictionary in Catalog.ability_options(species):
				if int(option.id) == int(member.ability_id) and String(option.slot) == String(member.ability_slot):
					ability_label = String(option.label)
					hidden = bool(option.hidden)
					break
			slot.payload = {
				"empty": false, "texture": MemberAssets.portrait_texture(runtime),
				"name": String(species.get("name", "")), "ability": ability_label, "hidden": hidden,
				"index": str(i + 1), "lead": i == 0,
			}
			slot.selected = i == _active_slot
			slot.disabled = false
			slot.tooltip_text = "%s  %s" % [String(species.get("name", "")), ability_label]
		else:
			slot.payload = {"empty": true, "index": str(i + 1)}
			slot.selected = false
			slot.tooltip_text = "空位"
		slot.queue_redraw()
	var focused_before := get_viewport().gui_get_focus_owner()
	var refocus_ability := ""
	if focused_before != null and String(focused_before.name).begins_with("ability_"):
		refocus_ability = String(focused_before.name)
	# 右侧按钮状态
	var action: Button = _controls["right_action"]
	var pending := _pending_slot() >= 0
	var in_team := _team_index_of(_selected_runtime) >= 0
	var eligible := Catalog.is_eligible(_selected_runtime)
	if pending:
		action.update_payload({"text": "更新特性"})
		action.disabled = false
	elif not eligible:
		action.update_payload({"text": "不可选择"})
		action.disabled = true
	elif in_team:
		# 已入队且没有待应用变更：点按定位槽位，不重复加入。
		action.update_payload({"text": "已在队伍中"})
		action.disabled = false
	elif _members.size() >= 6:
		action.update_payload({"text": "加入队伍"})
		action.disabled = true
	else:
		action.update_payload({"text": "加入队伍"})
		action.disabled = false
	var moves_edit: Button = _controls.get("moves_edit")
	if moves_edit != null:
		var member_index := _team_index_of(_selected_runtime)
		moves_edit.disabled = pending or member_index < 0 or _submitting
		moves_edit.tooltip_text = "调整招式" if not moves_edit.disabled else (
			"请先应用或放弃当前特性修改" if pending else "先加入队伍后可调整招式")
		moves_edit.update_payload({"text": "调整招式"})
	var move_l: Button = _controls["move_left"]
	var move_r: Button = _controls["move_right"]
	var remove_b: Button = _controls["remove_member"]
	move_l.disabled = _active_slot <= 0
	move_r.disabled = _active_slot < 0 or _active_slot >= _members.size() - 1
	remove_b.disabled = _active_slot < 0 or _active_slot >= _members.size()
	var confirm: Button = _controls["bottom_confirm"]
	confirm.disabled = _members.size() != 6 or pending
	confirm.tooltip_text = "确认选择" if not confirm.disabled else ("请先应用或放弃当前特性修改" if pending else "还需选择 %d 只初始伙伴" % (6 - _members.size()))
	# 重新构建右侧特性按钮及焦点。
	_rebuild_ability_controls()
	if not refocus_ability.is_empty() and _controls.has(refocus_ability):
		_grab(_controls[refocus_ability])
	queue_redraw()


func _rebuild_ability_controls() -> void:
	# 移除旧特性按钮
	for key in _controls.keys():
		if String(key).begins_with("ability_"):
			var old: Variant = _controls[key]
			if old is Control and is_instance_valid(old):
				_focusable.erase(old)
				old.queue_free()
			_controls.erase(key)
	var species := Catalog.species_for(_selected_runtime)
	var options := Catalog.ability_options(species)
	var y := 332.0
	for index in options.size():
		var option: Dictionary = options[index]
		var button := _add_button("ability_%d" % index, "choice", Rect2(536, y, 328, 34), {
			"label": String(option.label), "hidden": bool(option.hidden),
		}, "ability_%d" % index)
		button.selected = int(option.id) == _selected_ability_id and String(option.slot) == _selected_ability_slot
		button.pressed.connect(_on_ability_pressed.bind(int(option.id), String(option.slot)))
		button.disabled = false
		# 单选项没有副标题，避免拥挤。
		y += 38.0
	if not options.is_empty():
		# 特性按钮焦点与右侧操作按钮串联，并更新方向键。
		for index in options.size():
			var button: Control = _controls["ability_%d" % index]
			var prev_button: Control = _controls["ability_%d" % maxi(0, index - 1)]
			var next_button: Control = _controls["ability_%d" % mini(options.size() - 1, index + 1)]
			_set_neighbors(button, button, button, prev_button, next_button if index + 1 < options.size() else _controls["moves_edit"])
		_set_neighbors(_controls["ability_0"], _controls["ability_0"], _controls["ability_0"], _controls["filter_only"], _controls["moves_edit"])
		_set_neighbors(_controls["moves_edit"], _controls["moves_edit"], _controls["right_action"],
			_controls["ability_%d" % (options.size() - 1)], _controls["bottom_confirm"])
		_set_neighbors(_controls["right_action"], _controls["moves_edit"], _controls["right_action"],
			_controls["ability_%d" % (options.size() - 1)], _controls["bottom_confirm"])
		# 加入 Tab 序列
		var ordered: Array = _focusable.duplicate()
		_chain_focus(ordered)


# ── 过滤控件 ─────────────────────────────────────────────
func _cycle_region() -> void:
	var values: Array[String] = ["全部"]
	values.append_array(Catalog.all_regions())
	var idx := values.find(_region_filter)
	_region_filter = values[(idx + 1) % values.size()]
	_filter_changed()


func _cycle_type() -> void:
	var values: Array[String] = ["全部"]
	for type_id: String in TYPE_ORDER:
		values.append(Catalog.type_label(type_id))
	var idx := values.find(_type_filter)
	_type_filter = values[(idx + 1) % values.size()]
	_filter_changed()


func _cycle_stage() -> void:
	var values: Array[String] = ["全部", "一阶", "二阶", "最终"]
	var idx := values.find(_stage_filter)
	_stage_filter = values[(idx + 1) % values.size()]
	_filter_changed()


func _toggle_only_eligible() -> void:
	_only_eligible = not _only_eligible
	_filter_changed()


func _reset_filters() -> void:
	_search_text = ""
	_region_filter = "全部"
	_type_filter = "全部"
	_stage_filter = "全部"
	_only_eligible = false
	if _controls.has("mon_search"):
		var search: LineEdit = _controls["mon_search"]
		search.text = ""
	_filter_changed()


func _on_search_changed(text: String) -> void:
	_search_text = text
	_filter_changed()


func _filter_changed() -> void:
	_apply_filters()
	_rebuild_grid()
	_refresh_team_ui()


func _type_filter_label() -> String:
	return _type_filter


# ── 最终确认与领取 ────────────────────────────────────────
func _can_confirm() -> bool:
	return _members.size() == 6 and _pending_slot() < 0 and _selected_slot_valid()


func _selected_slot_valid() -> bool:
	return _members.size() == 6


func _on_moves_edit_pressed() -> void:
	if _modal_layer != null or _submitting or _move_editor != null:
		return
	if _pending_slot() >= 0:
		_show_notice("请先应用或放弃当前特性修改")
		return
	var index := _team_index_of(_selected_runtime)
	if index < 0:
		_show_notice("先加入队伍后可调整招式")
		return
	_open_move_editor_for_member(index)


func _open_move_editor_for_member(index: int) -> void:
	if _move_editor != null or _modal_layer != null or _submitting:
		return
	if index < 0 or index >= _members.size():
		return
	if _pending_slot() >= 0:
		_show_notice("请先应用或放弃当前特性修改")
		return
	var member: Dictionary = _members[index]
	var runtime := int(member.species_id)
	var fallback := Catalog.starting_moves(Catalog.species_for(runtime))
	var equipped: Array = []
	if member.get("equipped") is Array:
		for move_id: Variant in member.equipped:
			equipped.append(String(move_id))
	if equipped.is_empty():
		equipped = fallback.duplicate()
	_save_editor_state_for_modal()
	for control in _focusable:
		if is_instance_valid(control):
			control.focus_mode = Control.FOCUS_NONE
	var editor := MoveEditor.new()
	editor.name = "MoveEditor"
	_move_editor = editor
	add_child(editor)
	var save_cb := func(new_equipped: Array) -> Dictionary:
		if index < 0 or index >= _members.size():
			return {"ok": false, "message": "成员已变化，请重试"}
		var check := Catalog.validate_loadout(runtime, new_equipped)
		if not bool(check.get("ok", false)):
			return {"ok": false, "message": String(check.get("message", "配招无效"))}
		var previous: Variant = (_members[index] as Dictionary).get("equipped", null)
		(_members[index] as Dictionary)["equipped"] = (check.equipped as Array).duplicate()
		var written := _persist_draft(2)
		if not bool(written.get("ok", false)):
			if previous == null:
				(_members[index] as Dictionary).erase("equipped")
			else:
				(_members[index] as Dictionary)["equipped"] = previous
			return {"ok": false, "message": "草稿保存失败，请重试"}
		return {"ok": true}
	editor.closed.connect(_on_move_editor_closed.bind(index))
	editor.open(runtime, equipped, {"save_callback": save_cb, "context": {"member_index": index}})


func _save_editor_state_for_modal() -> void:
	if _move_editor == null:
		return
	_move_editor.set_meta("return_focus_key", "moves_edit")


func _on_move_editor_closed(saved: bool, _equipped: Array, index: int) -> void:
	if _move_editor != null and is_instance_valid(_move_editor):
		_move_editor.queue_free()
	_move_editor = null
	for control in _focusable:
		if is_instance_valid(control) and control.is_inside_tree():
			control.focus_mode = Control.FOCUS_ALL
	if index >= 0 and index < _members.size() and _step == 2:
		_active_slot = index
		_selected_runtime = int(_members[index].species_id)
		_selected_ability_id = int(_members[index].ability_id)
		_selected_ability_slot = String(_members[index].ability_slot)
	_refresh_team_ui()
	if saved and index < _members.size():
		_notice = "配招已保存"
		_notice_serial += 1
	if _controls.has("moves_edit"):
		_grab(_controls["moves_edit"])
	queue_redraw()


func _open_confirm_modal() -> void:
	if _submitting or _modal_layer != null:
		return
	if _members.size() != 6:
		_show_notice("需选满六只初始伙伴")
		return
	if _pending_slot() >= 0:
		_show_notice("请先应用或放弃当前特性修改")
		return
	_modal_return_focus = get_viewport().gui_get_focus_owner()
	_open_modal("confirm")


func _submit_claim() -> void:
	if _submitting:
		return
	_submitting = true
	_disable_all_for_save()
	var request := {
		"character_id": _char_id, "outfit_id": _outfit_id, "nickname": _nickname.strip_edges(),
		"members": _members.duplicate(true),
	}
	var result: Dictionary = service.confirm_claim(request)
	_submitting = false
	if bool(result.get("ok", false)):
		_close_modal(false)
		_report_save = result.save
		_report_uid = String(_report_save.party.lead_uid)
		_step = 3
		_build()
		Sfx.play(self, Sfx.CONFIRM, -10.0)
		return
	if String(result.get("code", "")) == "already_claimed" and result.has("save"):
		_close_modal(false)
		_report_save = result.save
		_report_uid = String(_report_save.party.lead_uid)
		_step = 3
		_build()
		return
	if String(result.get("code", "")) == "validation_failed":
		_close_modal(false)
		_apply_validation_errors(result.get("errors", []))
		_show_notice(String(result.get("message", "队伍校验失败")))
		return
	# 保存失败：保留当前输入，允许重试；服务事务会复用同一笔结果。
	_open_modal("save_failed")


func _apply_validation_errors(errors: Array) -> void:
	_build()
	for raw: Variant in errors:
		if not (raw is Dictionary):
			continue
		var slot := int(raw.get("slot", -1))
		if slot >= 0 and slot < _members.size():
			_active_slot = slot
			_select_preview_runtime(int(_members[slot].species_id), false)
			_show_notice(String(raw.get("message", "校验失败")))
			return


func _disable_all_for_save() -> void:
	for control in _focusable:
		if is_instance_valid(control):
			control.focus_mode = Control.FOCUS_NONE
	queue_redraw()


# ── 弹层 ────────────────────────────────────────────────
func _open_modal(kind: String) -> void:
	if _modal_layer != null:
		_close_modal(false)
	_modal_kind = kind
	if _modal_return_focus == null:
		_modal_return_focus = get_viewport().gui_get_focus_owner()
	for control in _focusable:
		if is_instance_valid(control):
			control.focus_mode = Control.FOCUS_NONE
	_modal_layer = Control.new()
	_modal_layer.name = "WizardModal"
	_modal_layer.position = Vector2.ZERO
	_modal_layer.size = CANVAS
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_modal_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.055, 0.055, 0.05, 0.82)
	dim.position = Vector2.ZERO
	dim.size = CANVAS
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_layer.add_child(dim)
	var panel: Control
	match kind:
		"confirm":
			panel = _build_confirm_modal()
		"save_failed":
			panel = _build_save_failed_modal()
		"pending":
			panel = _build_pending_modal()
		"errors":
			panel = _build_errors_modal()
	if panel != null:
		_modal_layer.add_child(panel)
		var default_name := "ModalBack" if kind == "confirm" else ("ModalRetry" if kind == "save_failed" else "ModalCancel")
		var default_button := panel.find_child(default_name, true, false) as Control
		if default_button != null:
			_grab(default_button)
	queue_redraw()


func _modal_button(parent: Control, key: String, variant: String, rect: Rect2, payload: Dictionary) -> Button:
	var button := PosterButton.new()
	button.name = key
	button.variant = variant
	button.payload = payload
	button.position = rect.position
	button.size = rect.size
	button.focus_mode = Control.FOCUS_ALL
	button.focus_entered.connect(_on_focus_entered)
	parent.add_child(button)
	return button


func _modal_panel_control(rect: Rect2, painter: Callable) -> Control:
	var panel_holder := Control.new()
	panel_holder.position = rect.position
	panel_holder.size = rect.size
	panel_holder.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := DrawLayer.new()
	bg.painter = painter
	bg.position = Vector2.ZERO
	bg.size = rect.size
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_holder.add_child(bg)
	panel_holder.set_meta("painter", bg)
	return panel_holder


func _build_confirm_modal() -> Control:
	var size := Vector2(632.0, 486.0)
	var holder := _modal_panel_control(Rect2((CANVAS - size) * 0.5, size), _paint_confirm_modal)
	var back := _modal_button(holder, "ModalBack", "secondary", Rect2(size.x - 16.0 - 140.0 - 12.0 - 140.0, size.y - 56.0, 140.0, 42.0), {"text": "返回调整"})
	back.pressed.connect(_close_modal.bind(true))
	var confirm := _modal_button(holder, "ModalConfirm", "primary", Rect2(size.x - 16.0 - 140.0, size.y - 56.0, 140.0, 42.0), {"text": "确认领取"})
	confirm.pressed.connect(_submit_claim)
	return holder


func _build_save_failed_modal() -> Control:
	var size := Vector2(440.0, 226.0)
	var holder := _modal_panel_control(Rect2((CANVAS - size) * 0.5, size), _paint_message_modal)
	var cancel := _modal_button(holder, "ModalCancel", "secondary", Rect2(42.0, size.y - 58.0, 120.0, 40.0), {"text": "稍后再试"})
	cancel.pressed.connect(_close_modal.bind(true))
	var retry := _modal_button(holder, "ModalRetry", "primary", Rect2(size.x - 42.0 - 136.0, size.y - 58.0, 136.0, 40.0), {"text": "重试保存"})
	retry.pressed.connect(_retry_save)
	return holder


func _build_pending_modal() -> Control:
	var size := Vector2(520.0, 236.0)
	var holder := _modal_panel_control(Rect2((CANVAS - size) * 0.5, size), _paint_pending_modal)
	holder.set_meta("size", size)
	var discard := _modal_button(holder, "ModalDiscard", "secondary", Rect2(30.0, size.y - 58.0, 126.0, 40.0), {"text": "放弃修改"})
	discard.pressed.connect(_pending_confirm.bind(false))
	var apply_button := _modal_button(holder, "ModalApply", "primary", Rect2(size.x - 30.0 - 142.0, size.y - 58.0, 142.0, 40.0), {"text": "应用特性"})
	apply_button.pressed.connect(_pending_confirm.bind(true))
	var cancel := _modal_button(holder, "ModalCancel", "secondary", Rect2(size.x - 30.0 - 142.0 - 12.0 - 110.0, size.y - 58.0, 110.0, 40.0), {"text": "取消"})
	cancel.pressed.connect(_close_modal.bind(true))
	return holder


func _build_errors_modal() -> Control:
	return null


func _close_modal(play_cancel: bool = false) -> void:
	if _modal_layer == null:
		return
	if play_cancel:
		Sfx.play(self, Sfx.CANCEL, -13.0)
	var restore := _modal_return_focus
	remove_child(_modal_layer)
	_modal_layer.queue_free()
	_modal_layer = null
	_modal_kind = ""
	_pending_action = {}
	_modal_target = {}
	_modal_return_focus = null
	for control in _focusable:
		if is_instance_valid(control) and control.is_inside_tree():
			control.focus_mode = Control.FOCUS_ALL
	if restore != null and is_instance_valid(restore) and restore.is_inside_tree() and restore.focus_mode == Control.FOCUS_ALL:
		_grab(restore)
	else:
		_arm_focus_after_build()


func _retry_save() -> void:
	if _submitting:
		return
	_close_modal(false)
	_submit_claim()


# ── 伙伴报告 ─────────────────────────────────────────────
func _build_report() -> void:
	var order: Array = _report_save.party.order
	if order.is_empty():
		return
	if not order.has(_report_uid):
		_report_uid = String(order[0])
	for index in 6:
		# 报告按领取时的队伍顺序排列，首发放第一位。
		var uid := String(order[index])
		var ind: Dictionary = _report_save.collection[uid]
		var runtime := int(ind.species_id)
		var species := Catalog.species_for(runtime)
		var button := _add_button("report_%d" % index, "slot",
			Rect2(24, 134.0 + float(index) * 68.0, 270, 60), {
				"empty": false, "texture": MemberAssets.portrait_texture(runtime),
				"name": String(species.get("name", "")), "ability": Training.nature_name(StringName(ind.nature)),
				"hidden": false, "index": str(index + 1), "lead": index == 0,
			}, "report_%d" % index)
		button.size = Vector2(270, 60)
		button.selected = uid == _report_uid
		button.pressed.connect(_on_report_row.bind(uid, button))
		_report_buttons.append(button)
	_report_enter = _add_button("report_enter", "primary", Rect2(728, 574, 144, 46), {"text": "进入大厅"})
	_report_enter.pressed.connect(func(): battle_ready.emit(_report_save))
	var chain: Array = _report_buttons.duplicate()
	chain.append(_report_enter)
	_chain_focus(chain)
	_return_focus_key = "report_0"


func _on_report_row(uid: String, button: Button) -> void:
	_report_uid = uid
	for i in _report_buttons.size():
		var b: Button = _report_buttons[i]
		b.selected = String(_report_save.party.order[i]) == _report_uid
		b.queue_redraw()
	queue_redraw()


func _report_member(uid: String) -> Dictionary:
	return _report_save.collection.get(uid, {})


func _report_stats(ind: Dictionary) -> Array[int]:
	var species := Catalog.species_for(int(ind.species_id))
	return Training.calculate(species.base_stats, int(ind.level), ind.ivs, ind.evs, StringName(String(ind.nature)))


# ── 绘制 ────────────────────────────────────────────────
func _draw() -> void:
	var w := maxf(size.x, CANVAS.x)
	var h := maxf(size.y, CANVAS.y)
	draw_rect(Rect2(0, 0, w, h), Look.BG)
	if not _report_save.is_empty():
		_paint_report()
		_paint_notice()
		return
	if _step == 0 or _step == 1:
		_paint_identity_backdrop(w, h)
	_paint_topbar()
	if _step == 0:
		_paint_identity()
	elif _step == 1:
		_paint_nickname()
	elif _step == 2:
		_paint_team()
	_paint_notice()


func _paint_topbar() -> void:
	pass


## 沿用旧选人页的晴空浅色背景：天空蓝渐变、白色斜向光带、点阵与四枚低透明色圆。
func _paint_identity_backdrop(w: float, h: float) -> void:
	for i in 64:
		var t := float(i) / 63.0
		draw_rect(Rect2(0, h * float(i) / 64.0, w, h / 64.0 + 1.0),
			Paint.SKY_TOP.lerp(Paint.SKY_BOTTOM, t))
	var drift := w * 0.42
	draw_colored_polygon(PackedVector2Array([Vector2(w * 0.56, 0), Vector2(w * 0.72, 0),
		Vector2(w * 0.72 - drift, h), Vector2(w * 0.56 - drift, h)]), Color(1, 1, 1, 0.11))
	draw_colored_polygon(PackedVector2Array([Vector2(w * 0.81, 0), Vector2(w * 0.89, 0),
		Vector2(w * 0.89 - drift, h), Vector2(w * 0.81 - drift, h)]), Color(1, 1, 1, 0.08))
	draw_colored_polygon(PackedVector2Array([Vector2(w * 0.21, 0), Vector2(w * 0.27, 0),
		Vector2(w * 0.27 - drift, h), Vector2(w * 0.21 - drift, h)]), Color(1, 1, 1, 0.07))
	draw_circle(Vector2(w * 0.09, h * 0.25), 72.0, Color(1.0, 0.86, 0.42, 0.34))
	draw_circle(Vector2(w * 0.915, h * 0.18), 46.0, Color(1.0, 0.62, 0.75, 0.36))
	draw_circle(Vector2(w * 0.94, h * 0.80), 84.0, Color(0.45, 0.91, 0.76, 0.38))
	draw_circle(Vector2(w * 0.07, h * 0.85), 62.0, Color(0.68, 0.64, 1.0, 0.30))
	draw_circle(Vector2(w * 0.5, h * 0.47), 248.0, Color(1, 1, 1, 0.15))
	for gy in 23:
		for gx in 33:
			var dot := Vector2(14.0 + gx * 28.0 + (14.0 if gy % 2 == 1 else 0.0), 16.0 + gy * 28.0)
			if dot.x < w and dot.y < h:
				draw_rect(Rect2(dot.x, dot.y, 2.0, 2.0), Color(1, 1, 1, 0.32))
	for i in 20:
		var t2 := float(i + 1) / 20.0
		draw_rect(Rect2(0, h - 132.0 + float(i) * 6.6, w, 7.0), Color(1, 1, 1, 0.32 * t2))


func _paint_identity() -> void:
	# 卡片、名字与造型都由 PosterButton 绘制；这里只留页题与短下划线。
	Look.draw_text(self, 74.0, 62.0, "选择主角", 32, Paint.SKY_INK, 2)
	Look.surface(self, Rect2(74, 74, 46, 5), Paint.SKY_ACCENT, Color.TRANSPARENT, 2, 0)


func _paint_nickname() -> void:
	# 页题与选角页同一位置、同一字号与短下划线。
	Look.draw_text(self, 74.0, 62.0, "设置昵称", 32, Paint.SKY_INK, 2)
	Look.surface(self, Rect2(74, 74, 46, 5), Paint.SKY_ACCENT, Color.TRANSPARENT, 2, 0)
	# 右侧白卡（左侧展示卡由昵称步骤的 PosterButton 绘制）。
	var card := NICK_CARD_RECT
	var box := Kit.box(Paint.SKY_CARD, Paint.SKY_CARD_EDGE, 20, 2)
	box.shadow_color = Paint.SKY_SIDE_SHADOW
	box.shadow_size = 8
	box.shadow_offset = Vector2(0, 5)
	draw_style_box(box, card)
	# 输入框下方仅保留字数；非法时才在同一行左侧给出原因。
	var text_y := NICK_FIELD_RECT.end.y + 30.0
	var warning := not _nick_error.is_empty()
	Look.draw_text_right(self, card.end.x - 32.0, text_y, "%d / 10" % _nickname.length(), 15,
		Color("#C23B3B") if warning else Paint.SKY_MUTED, 1)
	if warning:
		Look.draw_text(self, card.position.x + 32.0, text_y, _nick_error, 15, Color("#C23B3B"), 1)


func _paint_team() -> void:
	# 两个面板与标题
	draw_rect(Rect2(16, 62, 504, 466), Look.PANEL)
	Look.draw_border_rect(self, Rect2(16, 62, 504, 466), Look.LINE, 1.0)
	draw_rect(Rect2(524, 62, 356, 466), Look.PANEL)
	Look.draw_border_rect(self, Rect2(524, 62, 356, 466), Look.LINE, 1.0)
	Look.draw_text(self, 24.0, 84.0, "选择初始伙伴", 17, Look.INK, 2)
	Look.draw_text_right(self, 512.0, 84.0, "已选  %d / 6" % _members.size(), 14,
		Look.GOLD_SOFT if _members.size() == 6 else Look.MUTED, 2)
	# 无结果时的提示
	if _filtered.is_empty():
		Look.draw_text_centered(self, Rect2(24, 248, 480, 30), "没有符合条件的结果", 15, Look.INK, 2)
		Look.draw_text_centered(self, Rect2(24, 280, 480, 24), "清空搜索或筛选后可继续选择，已选成员不会被清空。", 12, Look.MUTED, 0)
	# 右侧预览
	var species := Catalog.species_for(_selected_runtime)
	if species.is_empty():
		return
	var runtime := _selected_runtime
	# 头像框 120×120
	var portrait_tex := MemberAssets.portrait_texture(runtime)
	var portrait_rect := Rect2(536, 70, 92, 92)
	draw_rect(portrait_rect, Look.BG)
	Look.draw_border_rect(self, portrait_rect, Look.LINE, 1.0)
	if portrait_tex != null:
		var scale := minf(portrait_rect.size.x / float(portrait_tex.get_width()), portrait_rect.size.y / float(portrait_tex.get_height()))
		var draw_size := Vector2(portrait_tex.get_width(), portrait_tex.get_height()) * scale
		draw_texture_rect(portrait_tex, Rect2(portrait_rect.position + (portrait_rect.size - draw_size) * 0.5, draw_size), false)
	Look.draw_text(self, 640.0, 102.0, String(species.name), 24, Look.INK, 2)
	Look.draw_text(self, 640.0, 126.0, "Lv.50  %s  %s" % ["%04d" % runtime, Catalog.region_of(runtime)], 12, Look.MUTED, 1)
	# 属性徽标
	var tx := 640.0
	for type_id: Variant in species.get("types", []):
		var label := Catalog.type_label(String(type_id))
		var type_color := _type_color(String(type_id))
		var badge := Rect2(tx, 136, maxf(40.0, Look.text_size(label, 12, 2).x + 18.0), 22)
		draw_rect(badge, type_color)
		Look.draw_text_centered(self, badge, label, 12, Look.WHITE, 2)
		tx += badge.size.x + 6.0
	# 资格状态
	var elig := Catalog.eligibility(runtime)
	if not bool(elig.eligible):
		Look.draw_text(self, 536.0, 188.0, _fit(String(elig.reason), 328.0, 13, 2), 13, Color("#FF8A78"), 2)
	else:
		Look.draw_text(self, 536.0, 188.0, "初始伙伴  Lv.50 可领取", 12, Look.GOLD_SOFT, 1)
	# 种族值 3×2
	Look.draw_text(self, 536.0, 212.0, "种族值", 13, Look.MUTED, 1)
	var base_stats: Array = species.get("base_stats", [])
	for index in mini(6, base_stats.size()):
		var col := index / 3
		var row := index % 3
		var x := 536.0 + float(col) * 166.0
		var y := 228.0 + float(row) * 17.0
		Look.draw_text(self, x, y, ["HP", "物攻", "物防", "特攻", "特防", "速度"][index], 12, Look.MUTED, 0)
		Look.draw_text_right(self, x + 56.0, y, str(int(base_stats[index])), 13, Look.INK, 2)
		var bar := Rect2(x + 64.0, y - 8.0, 80.0, 5.0)
		draw_rect(bar, Look.ROW)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(float(int(base_stats[index])) / 160.0, 0.05, 1.0), bar.size.y)),
			Look.ORANGE if int(base_stats[index]) >= 100 else Look.GOLD_SOFT)
	# 配招：已入队显示玩家手选，未入队显示默认推荐
	var team_index := _team_index_of(runtime)
	var moves: Array = []
	var moves_title := "默认配招"
	if team_index >= 0:
		moves_title = "当前配招"
		var member_equipped: Variant = (_members[team_index] as Dictionary).get("equipped", null)
		if member_equipped is Array and not (member_equipped as Array).is_empty():
			moves = (member_equipped as Array).duplicate()
		else:
			moves = Catalog.starting_moves(species)
	else:
		moves = Catalog.starting_moves(species)
	Look.draw_text(self, 536.0, 278.0, moves_title, 13, Look.MUTED, 1)
	if moves.is_empty():
		Look.draw_text(self, 612.0, 278.0, "资料待补", 12, Color("#FF8A78"), 1)
	else:
		for i in 4:
			var col := i % 2
			var row := i / 2
			var text := "—"
			if i < moves.size():
				var mv: Dictionary = Roster.get_move(String(moves[i]))
				text = "%s  %s" % [["U", "I", "O", "P"][i], String(mv.get("name", moves[i]))]
			Look.draw_text(self, 610.0 + float(col) * 128.0, 294.0 + float(row) * 14.0, text, 11,
				Look.INK if i < moves.size() else Look.FAINT, 0)
		Look.draw_text_right(self, 864.0, 278.0, "%d / 4" % moves.size(), 10, Look.FAINT, 0)
	# 特性标题与说明在按钮上方，给两行已装招式留出间距。
	Look.draw_text(self, 536.0, 323.0, "特性", 13, Look.MUTED, 1)
	Look.draw_text_right(self, 864.0, 323.0, "普通与隐藏均可免费自选", 11, Look.FAINT, 0)
	var detail := ""
	var options := Catalog.ability_options(species)
	for option: Dictionary in options:
		if int(option.id) == _selected_ability_id and String(option.slot) == _selected_ability_slot:
			detail = String(option.detail)
			break
	detail = detail.replace("\n", "  ")
	Look.draw_text(self, 536.0, 464.0, _fit(detail, 328.0, 11, 0), 11, Look.GOLD_SOFT, 0)
	# 随机说明
	Look.draw_text(self, 24.0, 530.0 - 0.0, "", 11, Look.MUTED, 0)
	# 右下禁用原因
	var pending := _pending_slot() >= 0
	if pending:
		Look.draw_text_right(self, 864.0, 478.0, "特性已修改  请点更新特性", 11, Look.GOLD_SOFT, 1)
	elif not bool(elig.eligible):
		Look.draw_text_right(self, 864.0, 478.0, "该条目不可加入，仍可查看原因", 11, Look.MUTED, 0)
	elif _team_index_of(runtime) >= 0:
		Look.draw_text_right(self, 864.0, 478.0, "已入队第 %d 位  点按定位槽位" % (_team_index_of(runtime) + 1), 11, Look.MUTED, 0)
	elif _members.size() >= 6:
		Look.draw_text_right(self, 864.0, 478.0, "已选满六只，请先移除一只", 11, Color("#FF9A86"), 1)
	else:
		Look.draw_text_right(self, 864.0, 478.0, "双击条目可用当前特性快捷加入", 11, Look.MUTED, 0)
	# 底栏：禁用原因紧邻确认按钮上方
	if _members.size() != 6:
		Look.draw_text_right(self, 880.0, 549.0, "还需选择 %d 只" % (6 - _members.size()), 11, Look.MUTED, 1)
	elif pending:
		Look.draw_text_right(self, 880.0, 549.0, "请先应用或放弃特性修改", 11, Look.GOLD_SOFT, 1)



func _type_color(type_id: String) -> Color:
	var colors := {
		"grass": "#4E9B55", "fire": "#D95432", "water": "#3F7BC4", "electric": "#C79B22",
		"psychic": "#C75786", "dragon": "#6C55C8", "normal": "#8B8E8A", "fighting": "#B34234",
		"flying": "#7B8FD1", "ground": "#B78B46", "rock": "#9B8A49", "steel": "#6C8A9B",
		"dark": "#5C4B50", "ice": "#58B2B8", "poison": "#8B4A9C", "bug": "#7E9A2E",
		"ghost": "#5D5A9C", "fairy": "#C77DA9",
	}
	return Color(String(colors.get(type_id, "#54627A")))


func _paint_report() -> void:
	var order: Array = _report_save.party.order
	var lead := String(_report_save.party.lead_uid)
	draw_rect(Rect2(20, 64, 278, 556), Look.PANEL)
	Look.draw_border_rect(self, Rect2(20, 64, 278, 556), Look.LINE, 1.0)
	draw_rect(Rect2(20, 64, 4, 556), Look.GOLD)
	Look.draw_text(self, 36.0, 92.0, "伙伴报告", 22, Look.INK, 2)
	Look.draw_text(self, 36.0, 112.0, "点击任一伙伴查看性格、个体值与六维", 11, Look.MUTED, 0)
	for i in _report_buttons.size():
		var button: Button = _report_buttons[i]
		button.selected = String(order[i]) == _report_uid
		button.queue_redraw()
	var ind := _report_member(_report_uid)
	if ind.is_empty():
		return
	var runtime := int(ind.species_id)
	var species := Catalog.species_for(runtime)
	var name := String(species.name)
	var nick := String(_report_save.trainer.nickname)
	# 右侧详情面板
	var detail := Rect2(314, 64, 562, 492)
	draw_rect(detail, Look.PANEL)
	Look.draw_border_rect(self, detail, Look.LINE, 1.0)
	draw_rect(Rect2(detail.position.x, detail.position.y, 4, detail.size.y), Look.ORANGE)
	var portrait := MemberAssets.portrait_texture(runtime)
	Look.draw_text(self, 338.0, 104.0, name, 28, Look.INK, 2)
	Look.draw_text(self, 338.0, 130.0, "Lv.%d  %s  训练家 %s" % [int(ind.level), Catalog.region_of(runtime), nick], 13, Look.GOLD_SOFT, 1)
	# 对照大立绘（立绘纹理首帧）或头像
	var sprite_path := MemberAssets.sprite_path(runtime)
	if not sprite_path.is_empty():
		var atlas: Texture2D = Look.texture(sprite_path)
		if atlas != null:
			var frame := AtlasTexture.new()
			frame.atlas = atlas
			frame.region = Rect2(0, 0, 128, 128)
			draw_texture_rect(frame, Rect2(746, 76, 116, 116), false)
	else:
		draw_rect(Rect2(752, 82, 100, 100), Look.BG)
		if portrait != null:
			draw_texture_rect(portrait, Rect2(756, 86, 92, 92), false)
	# 性格、特性、携带物
	var nature_id := StringName(String(ind.nature))
	var nature_summary := Training.nature_summary(nature_id)
	Look.draw_text(self, 338.0, 168.0, "性格", 13, Look.MUTED, 1)
	Look.draw_text(self, 398.0, 168.0, "%s  %s" % [Training.nature_name(nature_id), nature_summary], 14, Look.INK, 2)
	var ability_tag := "隐藏特性" if String(ind.ability_slot) == "hidden" else "普通特性"
	Look.draw_text(self, 338.0, 194.0, "特性", 13, Look.MUTED, 1)
	Look.draw_text(self, 398.0, 194.0, "%s  %s" % [String(ind.ability_label), ability_tag], 14,
		Look.GOLD_SOFT if String(ind.ability_slot) == "hidden" else Look.INK, 2)
	Look.draw_text(self, 338.0, 220.0, "携带物", 13, Look.MUTED, 1)
	Look.draw_text(self, 398.0, 220.0, "无", 14, Look.INK, 2)
	Look.draw_text(self, 500.0, 220.0, "初始不携带道具，正式路径需用金币购买。", 11, Look.FAINT, 0)
	# 六维与个体值、努力值表
	draw_line(Vector2(338, 238), Vector2(852, 238), Look.LINE, 1.0)
	var stats := _report_stats(ind)
	var ivs: Array = ind.ivs
	var evs: Array = ind.evs
	Look.draw_text(self, 346.0, 260.0, "能力", 12, Look.MUTED, 1)
	Look.draw_text_right(self, 564.0, 260.0, "实际六维", 12, Look.MUTED, 1)
	Look.draw_text_right(self, 676.0, 260.0, "个体值", 12, Look.MUTED, 1)
	Look.draw_text_right(self, 772.0, 260.0, "努力值", 12, Look.MUTED, 1)
	Look.draw_text_right(self, 848.0, 260.0, "王冠", 12, Look.MUTED, 1)
	for index in 6:
		var y := 286.0 + float(index) * 24.0
		if index % 2 == 0:
			draw_rect(Rect2(334, y - 17, 522, 23), Color(1, 1, 1, 0.025))
		Look.draw_text(self, 346.0, y, Catalog.STAT_NAMES[index], 13, Look.INK, 1)
		Look.draw_text_right(self, 564.0, y, str(int(stats[index])), 15, Look.GOLD_SOFT, 2)
		Look.draw_text_right(self, 676.0, y, str(int(ivs[index])), 14, Look.INK, 2)
		Look.draw_text_right(self, 772.0, y, str(int(evs[index])), 13, Look.MUTED, 1)
		Look.draw_text_right(self, 848.0, y, "待用", 11, Look.FAINT, 0)
	# 招式
	draw_line(Vector2(338, 436), Vector2(852, 436), Look.LINE, 1.0)
	Look.draw_text(self, 338.0, 456.0, "已装备招式", 13, Look.MUTED, 1)
	var equipped: Array = ind.moves.equipped
	var move_x := 338.0
	for i in equipped.size():
		var move: Dictionary = Roster.get_move(String(equipped[i]))
		var label := "%s  %s" % [["U", "I", "O", "P"][i], String(move.get("name", equipped[i]))]
		var w := maxf(108.0, Look.text_size(label, 13, 2).x + 24.0)
		var pill := Rect2(move_x, 468.0, w, 30.0)
		draw_rect(pill, Look.ROW)
		Look.draw_border_rect(self, pill, _type_color(String(move.get("type", "normal"))), 1.5)
		Look.draw_text_centered(self, pill, label, 13, Look.INK, 2)
		move_x += w + 8.0
	Look.draw_text(self, 338.0, 522.0, "努力值均为 0；性格与个体值在确认领取时独立随机生成，不可重抽。", 11, Look.MUTED, 0)
	# 底栏提示
	Look.draw_text_left_v(self, 24.0, Rect2(0, 574, 660, 46), "六只伙伴已写入正式存档。关闭游戏后再次进入会直接回到大厅。", 12, Look.MUTED, 0)


func _paint_notice() -> void:
	if _notice.is_empty():
		return
	var width := maxf(220.0, Look.text_size(_notice, 14, 2).x + 44.0)
	if _step <= 1 and _report_save.is_empty():
		var toast := Rect2(roundf(CANVAS.x * 0.5 - width * 0.5), 20.0, width, 34.0)
		Look.surface(self, toast, Paint.SKY_CARD, Paint.SKY_ACCENT, 17, 2)
		Look.draw_text_centered(self, toast, _notice, 14, Paint.SKY_INK, 2)
		return
	var rect := Rect2(roundf(CANVAS.x * 0.5 - width * 0.5), 64.0, width, 34.0)
	draw_rect(rect, Color("#2A1A24"))
	Look.draw_border_rect(self, rect, Look.ORANGE_HOVER, 2.0)
	Look.draw_text_centered(self, rect, _notice, 14, Look.GOLD_SOFT, 2)


func _paint_confirm_modal(canvas: CanvasItem) -> void:
	var sz := Vector2(632.0, 486.0)
	canvas.draw_rect(Rect2(Vector2.ZERO, sz), Look.PANEL)
	Look.draw_border_rect(canvas, Rect2(1, 1, sz.x - 2, sz.y - 2), Look.GOLD, 2.0)
	canvas.draw_rect(Rect2(2, 2, sz.x - 4, 54), Color(1, 1, 1, 0.035))
	canvas.draw_line(Vector2(2, 56), Vector2(sz.x - 2, 56), Look.LINE, 1.5)
	Look.draw_text(canvas, 26.0, 36.0, "确认初始伙伴", 20, Look.INK, 2)
	Look.draw_text_right(canvas, sz.x - 24.0, 36.0, "第 3 步  共 3 步", 12, Look.MUTED, 0)
	# 六张卡片，两列三行
	for index in 6:
		var member: Dictionary = _members[index]
		var col := index % 2
		var row := index / 2
		var rect := Rect2(22.0 + float(col) * 300.0, 72.0 + float(row) * 90.0, 286.0, 84.0)
		canvas.draw_rect(rect, Look.ROW)
		Look.draw_border_rect(canvas, rect, Look.GOLD if index == 0 else Look.LINE, 2.0 if index == 0 else 1.0)
		var runtime := int(member.species_id)
		var species := Catalog.species_for(runtime)
		var portrait := MemberAssets.portrait_texture(runtime)
		var image_rect := Rect2(rect.position.x + 10.0, rect.position.y + 9.0, 64.0, 64.0)
		canvas.draw_rect(image_rect, Look.BG)
		if portrait != null:
			canvas.draw_texture_rect(portrait, image_rect.grow(-3.0), false)
		Look.draw_text(canvas, rect.position.x + 86.0, rect.position.y + 28.0,
			"%d  %s" % [index + 1, String(species.name)], 18, Look.INK, 2)
		var ability_label := ""
		var hidden := false
		for option: Dictionary in Catalog.ability_options(species):
			if int(option.id) == int(member.ability_id) and String(option.slot) == String(member.ability_slot):
				ability_label = String(option.label)
				hidden = bool(option.hidden)
				break
		Look.draw_text(canvas, rect.position.x + 86.0, rect.position.y + 52.0,
			"Lv.50  %s%s" % [ability_label, "  隐藏" if hidden else ""], 13,
			Look.GOLD_SOFT if hidden else Look.MUTED, 1)
		var card_equipped: Array = member.get("equipped", []) if member.get("equipped", []) is Array else []
		var move_summary := ""
		for slot_index in card_equipped.size():
			var mv: Dictionary = Roster.get_move(String(card_equipped[slot_index]))
			var short_name := String(mv.get("name", card_equipped[slot_index]))
			if not move_summary.is_empty():
				move_summary += "  "
			move_summary += "%s %s" % [["U", "I", "O", "P"][slot_index], short_name]
		Look.draw_text(canvas, rect.position.x + 86.0, rect.position.y + 72.0,
			_fit(move_summary if not move_summary.is_empty() else "未配置招式", 190.0, 10, 0), 10, Look.MUTED, 0)
		if index == 0:
			var tag := Rect2(rect.position.x + rect.size.x - 54.0, rect.position.y + 8.0, 46.0, 20.0)
			canvas.draw_rect(tag, Look.ORANGE)
			Look.draw_text_centered(canvas, tag, "首发", 11, Look.WHITE, 2)
	# 警告与禁用原因
	Look.draw_text(canvas, 26.0, 376.0, "初始伙伴只能领取一次。确认后将随机生成性格和个体值，初始不携带道具。", 14, Look.GOLD_SOFT, 2)
	Look.draw_text(canvas, 26.0, 402.0, "确认前不会生成或保存任何个体；确认后仅能恢复同一笔领取，不能重抽。", 12, Look.MUTED, 0)
	Look.draw_text(canvas, 26.0, 424.0, "第一位为首发，其余成员按当前顺序入场。", 12, Look.MUTED, 0)


func _paint_message_modal(canvas: CanvasItem) -> void:
	var sz := Vector2(440.0, 226.0)
	canvas.draw_rect(Rect2(Vector2.ZERO, sz), Look.PANEL)
	Look.draw_border_rect(canvas, Rect2(1, 1, sz.x - 2, sz.y - 2), Look.ORANGE_HOVER, 2.0)
	canvas.draw_rect(Rect2(2, 2, sz.x - 4, 50), Color(1, 1, 1, 0.035))
	Look.draw_text(canvas, 28.0, 36.0, "保存失败", 20, Look.INK, 2)
	Look.draw_text(canvas, 28.0, 96.0, "保存失败，请重试。", 17, Color("#FF9A86"), 2)
	Look.draw_text(canvas, 28.0, 126.0, "当前选择与输入已保留，重试会复用同一笔领取，不会重新随机。", 12, Look.MUTED, 0)


func _paint_pending_modal(canvas: CanvasItem) -> void:
	var sz := Vector2(520.0, 236.0)
	canvas.draw_rect(Rect2(Vector2.ZERO, sz), Look.PANEL)
	Look.draw_border_rect(canvas, Rect2(1, 1, sz.x - 2, sz.y - 2), Look.GOLD, 2.0)
	canvas.draw_rect(Rect2(2, 2, sz.x - 4, 50), Color(1, 1, 1, 0.035))
	Look.draw_text(canvas, 28.0, 36.0, "特性尚未应用", 20, Look.INK, 2)
	Look.draw_text(canvas, 28.0, 92.0, "当前成员的特性已修改但尚未写入该槽。", 15, Look.INK, 2)
	Look.draw_text(canvas, 28.0, 120.0, "应用后将更新该槽并保存草稿；放弃则保留原来的特性。", 12, Look.MUTED, 0)


# ── 鼠标拖动换位 ──────────────────────────────────────────
var _drag_from := -1
var _drag_active := false


func _gui_input(event: InputEvent) -> void:
	pass


func _unhandled_input(event: InputEvent) -> void:
	# 槽位拖动：按下在槽上记录来源，移动到其他槽上方释放则交换；普通点击仍由按钮触发。
	var mouse := event as InputEventMouseButton
	if mouse == null or _step != 2 or _modal_layer != null:
		return
	if mouse.button_index != MOUSE_BUTTON_LEFT:
		return
	if mouse.pressed:
		var hovered := _slot_at(mouse.position)
		if hovered >= 0 and hovered < _members.size():
			_drag_from = hovered
			_drag_active = false
		return
	if _drag_from >= 0:
		var from_index := _drag_from
		_drag_from = -1
		var target := _slot_at(mouse.position)
		if target >= 0 and target != from_index and target < _members.size() and _pending_slot() < 0:
			get_viewport().set_input_as_handled()
			_swap_members(from_index, target)
			_drag_active = false


func _slot_at(global_point: Vector2) -> int:
	for i in _slot_buttons.size():
		var button: Control = _slot_buttons[i]
		if button != null and button.get_global_rect().has_point(global_point):
			return i
	return -1

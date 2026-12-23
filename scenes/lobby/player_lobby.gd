extends Control
## 丰缘联盟正门大厅。全屏自绘背景 + 可聚焦控件 + 统一弹层。
## 只提交意图（mode_requested / story_requested / dex_requested / back_requested），不直接创建地图、图鉴或战斗。

signal mode_requested(mode_id: String)
signal story_requested
signal dex_requested
signal back_requested
signal profile_edit_requested

const Look = preload("res://scripts/lobby/lobby_skin.gd")
const Paint = preload("res://scripts/lobby/lobby_palette.gd")
const Finish = preload("res://scripts/lobby/lobby_finish.gd")
const LobbyButton = preload("res://scripts/lobby/lobby_button.gd")
const Catalog = preload("res://scripts/lobby/lobby_catalog.gd")
const MoveEditor = preload("res://scenes/lobby/move_editor.gd")
const InitialCatalog = preload("res://scripts/save/initial_catalog.gd")
const Session = preload("res://scripts/lobby/lobby_session.gd")
const Profiles = preload("res://scripts/save/trainer_profiles.gd")
const STICKER_SHADER = preload("res://scenes/lobby/sticker_outline.gdshader")

const CANVAS := Vector2(896.0, 640.0)

# ── 施工图坐标（逻辑像素，左上起算）────────────────────
const RECT_PROFILE := Rect2(26, 20, 174, 48)
const RECT_STORY := Rect2(224, 24, 124, 40)
const RECT_COIN := Rect2(660, 24, 92, 40)
const RECT_TICKET := Rect2(760, 24, 62, 40)
const RECT_GEAR := Rect2(830, 24, 40, 40)

const RECT_BATTLE_CARD := Rect2(574, 438, 286, 108)
const RECT_MODE_TOGGLE := Rect2(754, 444, 96, 30)
const RECT_MAIN := Rect2(586, 483, 262, 50)
const RECT_MODE_PICKER := Rect2(574, 228, 286, 202)
const MODE_ROW_X := 582.0
const MODE_ROW_Y := 239.0
const MODE_ROW_W := 270.0
const MODE_ROW_H := 42.0
const MODE_ROW_GAP := 4.0

const RECT_TEAM_PANEL := Rect2(26, 521, 365, 101)
const SLOT_X := 41.0
const SLOT_Y := 558.0
const SLOT_SIZE := 50.0
const SLOT_GAP := 7.0
const RECT_ADJUST := Rect2(302, 526, 82, 24)

const RECT_FUNCTIONS := Rect2(410, 564, 450, 58)
const FUNC_W := 90.0

# EverGrandeCity 原版 2D 静态瓦片预览。原图 x=296 的正门对齐左侧道路中心。
const LEAGUE_MAP := preload("res://assets/ui/lobby/ever_grande_city.png")
const MAP_ZOOM := 3.0
const MAP_ORIGIN := Vector2(-590, 0)
const TRAINER_HEIGHT := 110.0
const TRAINER_FOOT := Vector2(250, 478)
const LEAD_FOOT := Vector2(345, 478)
const Heights := preload("res://scripts/lobby/lobby_heights.gd")
const TRAINER_DM := 16.0 # 大厅展示基准，不是各主角的官方身高。
const MIN_LEAD_RATIO := 0.31 # 皮卡丘展示比例
const MAX_LEAD_RATIO := 17.0 / TRAINER_DM # 喷火龙展示比例
var _trainer_bounds := Rect2()
var _trainer_center := TRAINER_FOOT
var _lead_center := LEAD_FOOT
var _visible_bounds := {}
var _pose_heights := {}
var _trainer_shadow_width := 26.0

const MODAL_DIM := Paint.MODAL_DIM


class PainterControl extends Control:
	var painter: Callable

	func _draw() -> void:
		if painter.is_valid():
			painter.call(self)


var _session: Session
var _service: RefCounted
var _controls: Dictionary = {}
var _focusable_base: Array[Control] = []
var _tab_order: Array[String] = []

var _trainer_sticker: ColorRect
var _trainer_material: ShaderMaterial
var _lead_sticker: ColorRect
var _lead_material: ShaderMaterial
var _frame_cache: Dictionary = {}
var _lead_fallback_mode := ""
const DEX_SPRITES := preload("res://assets/ui/showdown/dex_sprites.gd")
const LEAD_PADDING := 3.0
var _lead_anim: Dictionary = {}
var _lead_index := 0
var _lead_elapsed_ms := 0.0
var _lead_half_width := 32.0
var _lead_member_id := ""

var _modal_layer: Control
var _modal_panel: PainterControl
var _modal_kind := ""
var _modal_size := Vector2.ZERO
var _modal_payload: Dictionary = {}
var _modal_controls: Array[Control] = []
var _modal_return_focus: Control
var _modal_cards: Dictionary = {}
var _modal_rows: Array[Control] = []
var _modal_cancel: Control
var _modal_confirm: Control
var _draft_outfit := ""
var _draft_team: Array[String] = []
var _draft_lead := ""

var _mode_menu_open := false
var _loading := false
var _loading_overlay: PainterControl
var _focus_sound_armed := false
var _suppress_focus_sound := false
var _launching := false
var _accept_guard_until := 0
var _notice := ""
var _notice_serial := 0
var _pending_notice := ""
var _move_editor: Control
var _adjust_return_focus: Control


func setup(session: Session, save_service: RefCounted = null) -> void:
	_session = session
	_service = save_service


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _session == null:
		_session = Session.new()
	_accept_guard_until = Time.get_ticks_msec() + 160
	resized.connect(queue_redraw)
	_build_stickers()
	_build_controls()
	_wire_focus()
	_refresh_session_chrome()
	_apply_outfit_visual()
	_apply_lead_visual()
	_select_mode(_session.mode_id, false)
	_arm_initial_focus()
	if not _pending_notice.is_empty():
		var text := _pending_notice
		_pending_notice = ""
		show_notice(text)
	elif not _notice.is_empty():
		var text := _notice
		_notice = ""
		show_notice(text)


func is_loading() -> bool:
	return _loading


func show_notice(text: String) -> void:
	_notice = text
	_notice_serial += 1
	if not is_inside_tree():
		_pending_notice = text
		return
	queue_redraw()
	if text.is_empty():
		return
	var serial := _notice_serial
	var timer := get_tree().create_timer(4.0)
	timer.timeout.connect(func() -> void:
		if serial == _notice_serial and _notice == text:
			_notice = ""
			queue_redraw())


# ── 构建 ─────────────────────────────────────────────
func _make_sticker(node_name: String) -> ColorRect:
	var rect := ColorRect.new()
	rect.name = node_name
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var material := ShaderMaterial.new()
	material.shader = STICKER_SHADER
	material.set_shader_parameter("outline_color", Color.TRANSPARENT)
	material.set_shader_parameter("shadow_color", Color.TRANSPARENT)
	rect.material = material
	add_child(rect)
	return rect


func _build_stickers() -> void:
	_trainer_sticker = _make_sticker("TrainerSticker")
	_trainer_material = _trainer_sticker.material as ShaderMaterial
	_lead_sticker = _make_sticker("LeadSticker")
	_lead_material = _lead_sticker.material as ShaderMaterial


func _make_button(key: String, variant: String, rect: Rect2, item_id: String = "",
		payload: Dictionary = {}, focusable: bool = true) -> LobbyButton:
	var button := LobbyButton.new()
	button.name = "Lobby_" + key
	button.variant = variant
	button.item_id = item_id
	button.payload = payload
	button.position = rect.position
	button.size = rect.size
	button.focus_mode = Control.FOCUS_ALL if focusable else Control.FOCUS_NONE
	if not focusable:
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.mouse_default_cursor_shape = Control.CURSOR_ARROW
	button.focus_entered.connect(_on_control_focus)
	add_child(button)
	_controls[key] = button
	if focusable:
		_focusable_base.append(button)
	return button


func _build_controls() -> void:
	var profile := _make_button("profile", "profile", RECT_PROFILE, "profile", {})
	profile.pressed.connect(_on_profile_pressed)
	var story := _make_button("story", "story", RECT_STORY, "story",
		{"text": "剧情模式"})
	story.pressed.connect(_request_story)
	_make_button("coin", "chip", RECT_COIN, "coin",
		{"icon": "coin", "icon_color": Paint.GOLD, "text": _format_number(_session.coins)}, false)
	_make_button("ticket", "chip", RECT_TICKET, "ticket",
		{"icon": "ticket", "icon_color": Paint.GOLD, "text": str(_session.tickets)}, false)
	var gear := _make_button("gear", "gear", RECT_GEAR, "gear", {})
	gear.pressed.connect(_open_settings_modal)

	for i in Catalog.MODE_ORDER.size():
		var mode_id: String = Catalog.MODE_ORDER[i]
		var info: Dictionary = Catalog.mode(mode_id)
		var rect := Rect2(MODE_ROW_X, MODE_ROW_Y + float(i) * (MODE_ROW_H + MODE_ROW_GAP),
			MODE_ROW_W, MODE_ROW_H)
		var button := _make_button("mode_" + mode_id, "mode", rect, mode_id,
			{"name": info.name, "icon": info.icon, "summary": info.summary})
		button.hide()
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_on_mode_pressed.bind(mode_id))

	var mode_toggle := _make_button("mode_toggle", "mode_toggle", RECT_MODE_TOGGLE, "mode_toggle",
		{"text": "切换模式", "expanded": false})
	mode_toggle.tooltip_text = "选择对战模式"
	mode_toggle.pressed.connect(_on_mode_toggle_pressed)

	var main := _make_button("main_action", "main", RECT_MAIN, "main_action", {"text": ""})
	main.pressed.connect(_on_main_action)
	var adjust := _make_button("adjust", "adjust", RECT_ADJUST, "adjust", {"text": "调整编队"})
	adjust.pressed.connect(_open_adjust_modal)

	for i in 6:
		var rect := Rect2(SLOT_X + float(i) * (SLOT_SIZE + SLOT_GAP), SLOT_Y, SLOT_SIZE, SLOT_SIZE)
		var slot := _make_button("slot_%d" % i, "slot", rect, "")
		slot.pressed.connect(_on_slot_pressed.bind(i))

	for i in Catalog.FUNCTION_ORDER.size():
		var func_id: String = Catalog.FUNCTION_ORDER[i]
		var info: Dictionary = Catalog.function_entry(func_id)
		var rect := Rect2(RECT_FUNCTIONS.position.x + float(i) * FUNC_W, RECT_FUNCTIONS.position.y,
			FUNC_W, RECT_FUNCTIONS.size.y)
		var button := _make_button("func_" + func_id, "function", rect, func_id,
			{"name": info.name, "icon": info.icon})
		button.pressed.connect(_on_function_pressed.bind(func_id))


func _apply_tab_order() -> void:
	var order: Array[String] = ["profile", "story", "gear", "mode_toggle"]
	if _mode_menu_open:
		for mode_id in Catalog.MODE_ORDER:
			order.append("mode_" + mode_id)
	order.append("main_action")
	order.append("adjust")
	for i in 6:
		order.append("slot_%d" % i)
	for func_id in Catalog.FUNCTION_ORDER:
		order.append("func_" + func_id)
	_tab_order = order
	_wire_tab_order(order)


func _wire_focus() -> void:
	_apply_tab_order()

	# 方向键：展开的模式菜单上下循环；队伍与功能栏左右循环，其余区域各有出口。
	var modes: Array[Control] = []
	for mode_id in Catalog.MODE_ORDER:
		modes.append(_controls["mode_" + mode_id])
	for i in modes.size():
		var current := modes[i]
		var above := modes[(i - 1 + modes.size()) % modes.size()]
		var below := modes[(i + 1) % modes.size()]
		_set_neighbor(current, SIDE_TOP, above)
		_set_neighbor(current, SIDE_BOTTOM, below)
		_set_neighbor(current, SIDE_LEFT, current)
		_set_neighbor(current, SIDE_RIGHT, current)

	var profile: Control = _controls["profile"]
	_set_neighbor(profile, SIDE_LEFT, profile)
	_set_neighbor(profile, SIDE_TOP, profile)
	_set_neighbor(profile, SIDE_RIGHT, _controls["story"])
	_set_neighbor(profile, SIDE_BOTTOM, _controls["adjust"])

	var story: Control = _controls["story"]
	_set_neighbor(story, SIDE_LEFT, profile)
	_set_neighbor(story, SIDE_RIGHT, _controls["gear"])
	_set_neighbor(story, SIDE_TOP, story)
	_set_neighbor(story, SIDE_BOTTOM, _controls["mode_toggle"])

	var gear: Control = _controls["gear"]
	_set_neighbor(gear, SIDE_LEFT, story)
	_set_neighbor(gear, SIDE_RIGHT, gear)
	_set_neighbor(gear, SIDE_TOP, gear)
	_set_neighbor(gear, SIDE_BOTTOM, _controls["mode_toggle"])

	var toggle: Control = _controls["mode_toggle"]
	_set_neighbor(toggle, SIDE_LEFT, toggle)
	_set_neighbor(toggle, SIDE_TOP, gear)
	_set_neighbor(toggle, SIDE_RIGHT, toggle)
	_set_neighbor(toggle, SIDE_BOTTOM, _controls["main_action"])

	var main: Control = _controls["main_action"]
	_set_neighbor(main, SIDE_LEFT, _controls["adjust"])
	_set_neighbor(main, SIDE_RIGHT, main)
	_set_neighbor(main, SIDE_TOP, toggle)
	_set_neighbor(main, SIDE_BOTTOM, _controls["func_dex"])

	var adjust: Control = _controls["adjust"]
	_set_neighbor(adjust, SIDE_LEFT, _controls["slot_0"])
	_set_neighbor(adjust, SIDE_RIGHT, main)
	_set_neighbor(adjust, SIDE_TOP, main)
	_set_neighbor(adjust, SIDE_BOTTOM, _controls["slot_0"])

	var slots: Array[Control] = []
	for i in 6:
		slots.append(_controls["slot_%d" % i])
	for i in slots.size():
		var current := slots[i]
		_set_neighbor(current, SIDE_LEFT, slots[(i - 1 + slots.size()) % slots.size()])
		_set_neighbor(current, SIDE_RIGHT, slots[(i + 1) % slots.size()])
		_set_neighbor(current, SIDE_TOP, adjust)
		_set_neighbor(current, SIDE_BOTTOM, _controls["func_%s" % Catalog.FUNCTION_ORDER[mini(i, 4)]])

	var funcs: Array[Control] = []
	for func_id in Catalog.FUNCTION_ORDER:
		funcs.append(_controls["func_" + func_id])
	for i in funcs.size():
		var current := funcs[i]
		_set_neighbor(current, SIDE_LEFT, funcs[(i - 1 + funcs.size()) % funcs.size()])
		_set_neighbor(current, SIDE_RIGHT, funcs[(i + 1) % funcs.size()])
		_set_neighbor(current, SIDE_TOP, slots[mini(i, 5)])
		_set_neighbor(current, SIDE_BOTTOM, current)

	_update_context_neighbors()


func _wire_tab_order(order: Array[String]) -> void:
	if order.is_empty():
		return
	for i in order.size():
		var control: Control = _controls[order[i]]
		var next: Control = _controls[order[(i + 1) % order.size()]]
		var prev: Control = _controls[order[(i - 1 + order.size()) % order.size()]]
		control.focus_next = control.get_path_to(next)
		control.focus_previous = control.get_path_to(prev)


func _set_neighbor(control: Control, side: int, target: Control) -> void:
	if control == null or target == null:
		return
	control.set_focus_neighbor(side, control.get_path_to(target))


func _update_context_neighbors() -> void:
	if _controls.is_empty():
		return
	var main: Control = _controls["main_action"]
	var adjust: Control = _controls["adjust"]
	_set_neighbor(main, SIDE_TOP, _controls["mode_toggle"])
	_set_neighbor(adjust, SIDE_TOP, main)
	var lead_index := _session.team_ids.find(_session.lead_id)
	if lead_index < 0:
		lead_index = 0
	var lead_slot: Control = _controls["slot_%d" % lead_index]
	_set_neighbor(adjust, SIDE_LEFT, lead_slot)
	_set_neighbor(adjust, SIDE_BOTTOM, lead_slot)
	for i in 6:
		var slot: Control = _controls["slot_%d" % i]
		_set_neighbor(slot, SIDE_TOP, adjust)


func _arm_initial_focus() -> void:
	_focus_sound_armed = false
	_suppress_focus_sound = true
	var focus_key := _session.return_focus
	var target: Control = _controls.get(focus_key)
	# 旧会话中的 mode_* 焦点映射到紧凑卡片的主操作。
	if focus_key != "mode_toggle" and focus_key.begins_with("mode_"):
		target = _controls["main_action"]
	if target == null or target.focus_mode != Control.FOCUS_ALL or not target.visible:
		target = _controls["main_action"]
	if target != null:
		target.grab_focus()
	_suppress_focus_sound = false
	_focus_sound_armed = true


func _on_control_focus() -> void:
	if _mode_menu_open:
		var focused := get_viewport().gui_get_focus_owner() as LobbyButton
		var in_menu: bool = focused == _controls.get("mode_toggle") \
			or (focused != null and focused.variant == "mode")
		if not in_menu:
			_close_mode_menu(false)
	if _focus_sound_armed and not _suppress_focus_sound:
		Sfx.play(self, Sfx.SELECT)


# ── 视觉数据刷新 ─────────────────────────────────────
func _format_number(value: int) -> String:
	var digits := str(value)
	var out := ""
	var count := 0
	for i in range(digits.length() - 1, -1, -1):
		out = digits[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "," + out
	return out


func _member(id: String) -> Dictionary:
	return _session.member(id)


func _on_profile_pressed() -> void:
	if _loading or _modal_layer != null or _launching:
		return
	if _mode_menu_open:
		_close_mode_menu(false)
	Sfx.play(self, Sfx.CONFIRM, -13.0)
	_session.return_focus = "profile"
	profile_edit_requested.emit()


func _refresh_session_chrome() -> void:
	var coin: LobbyButton = _controls.get("coin")
	if coin != null:
		coin.update_payload({"icon": "coin", "icon_color": Paint.GOLD, "text": _format_number(_session.coins)})
	var ticket: LobbyButton = _controls.get("ticket")
	if ticket != null:
		ticket.update_payload({"icon": "ticket", "icon_color": Paint.GOLD, "text": str(_session.tickets)})
	queue_redraw()


func _apply_outfit_visual() -> void:
	var outfit: Dictionary = Profiles.outfit(_session.character_id, _session.outfit_id)
	var tex: Texture2D = Look.texture(String(outfit.texture))
	var region: Rect2 = outfit.avatar_region
	var anchor: Vector2 = outfit.foot_anchor
	var scale := TRAINER_HEIGHT / 64.0
	if tex == null:
		push_warning("Missing lobby outfit texture: %s" % String(outfit.texture))
		var fallback_path := String(outfit.get("fallback", ""))
		tex = Look.texture(fallback_path)
		if tex != null:
			region = Rect2(Vector2.ZERO, tex.get_size())
			anchor = Vector2(tex.get_width() * 0.5, tex.get_height() - 1.0)
		else:
			push_warning("Missing lobby outfit fallback: %s" % fallback_path)
	if tex != null:
		var display := Vector2(tex.get_size()) * scale
		_trainer_bounds = _sprite_bounds(tex, Vector2i(tex.get_size()), 1, 1)
		_trainer_sticker.visible = true
		_trainer_sticker.position = (TRAINER_FOOT - anchor * scale).round()
		_trainer_sticker.size = display
		_trainer_material.set_shader_parameter("tex", tex)
		_trainer_material.set_shader_parameter("tex_size", Vector2(tex.get_size()))
		_trainer_material.set_shader_parameter("display_size", display)
	else:
		_trainer_sticker.visible = false
	var profile: LobbyButton = _controls.get("profile")
	if profile != null:
		profile.update_payload({
			"name": _session.trainer_name if not _session.trainer_name.is_empty() else "训练家",
			"level": "Lv.%d" % _session.trainer_level,
			"outfit_texture": tex,
			"avatar_region": region,
		})
	queue_redraw()


func _lead_frame_data(member: Dictionary) -> Dictionary:
	var member_id := String(member.get("id", ""))
	if _frame_cache.has(member_id):
		return _frame_cache[member_id]
	var empty := {"texture": null, "used": Rect2i(0, 0, 0, 0)}
	var path := String(member.get("sprite", ""))
	var source: Texture2D = Look.texture(path)
	if source == null:
		push_warning("Missing lobby sprite: %s" % path)
		_frame_cache[member_id] = empty
		return empty
	var image := source.get_image()
	if image == null:
		push_warning("Missing lobby sprite image: %s" % path)
		_frame_cache[member_id] = empty
		return empty
	if image.is_compressed():
		image.decompress()
	var frame_size: Vector2i = Catalog.SPRITE_FRAME_SIZE
	if image.get_width() < frame_size.x or image.get_height() < frame_size.y:
		push_warning("Lobby sprite smaller than one frame: %s" % path)
		_frame_cache[member_id] = empty
		return empty
	# 只取首行首帧 128 × 128，不按统一列数切整张图集。
	var frame_image := image.get_region(Rect2i(0, 0, frame_size.x, frame_size.y))
	var result := {
		"texture": ImageTexture.create_from_image(frame_image),
		"used": frame_image.get_used_rect(),
	}
	_frame_cache[member_id] = result
	return result


# 合并每个独立帧的非透明范围，剪掉图集留白对身高的影响，播放时不再读图。
func _sprite_bounds(tex: Texture2D, cell: Vector2i, cols: int, count: int) -> Rect2:
	var key := tex.resource_path
	if _visible_bounds.has(key):
		return _visible_bounds[key]
	var image := tex.get_image()
	var bounds := Rect2i()
	if image != null and (not image.is_compressed() or image.decompress() == OK):
		for i in count:
			var offset := Vector2i(i % cols, floori(float(i) / cols)) * cell
			var used := image.get_region(Rect2i(offset, cell)).get_used_rect()
			if used.has_area():
				if i == 0:
					_pose_heights[key] = float(used.size.y)
				bounds = bounds.merge(used) if bounds.has_area() else used
	var result := Rect2(bounds) if bounds.has_area() else Rect2(Vector2.ZERO, Vector2(cell))
	_visible_bounds[key] = result
	return result


func _fit_pair(runtime_id: int, used: Rect2, pose_height: float) -> float:
	# 常规身高等比例；极小、极长物种适当压缩差异。超宽时两者共同缩放。
	var dm := float(Heights.HEIGHT_DM.get(runtime_id, 12))
	var ratio := clampf(dm / TRAINER_DM, MIN_LEAD_RATIO, MAX_LEAD_RATIO) * used.size.y / pose_height
	var trainer := _trainer_bounds if _trainer_bounds.has_area() else Rect2(0, 0, 40, 64)
	var trainer_aspect := trainer.size.x / trainer.size.y
	var lead_aspect := used.size.x / used.size.y
	var height := minf(TRAINER_HEIGHT, 145.0 / ratio)
	height = minf(height, 440.0 / (trainer_aspect + lead_aspect * ratio))
	var trainer_width := height * trainer_aspect
	var lead_width := height * ratio * lead_aspect
	# 宽体精灵先向右让开训练家，必要时再一起左移，始终避开模式菜单。
	var gap := (lead_width + trainer_width) * 0.5 + 8.0
	_lead_center = Vector2(minf(maxf(LEAD_FOOT.x, TRAINER_FOOT.x + gap),
		556.0 - lead_width * 0.5), LEAD_FOOT.y)
	_trainer_center = Vector2(minf(TRAINER_FOOT.x, _lead_center.x - gap), TRAINER_FOOT.y)
	if _trainer_sticker.visible:
		var tex: Texture2D = _trainer_material.get_shader_parameter("tex")
		var scale_factor := height / trainer.size.y
		var anchor := Vector2(trainer.get_center().x, trainer.end.y)
		_trainer_sticker.position = (_trainer_center - anchor * scale_factor).round()
		_trainer_sticker.size = (tex.get_size() * scale_factor).round()
		_trainer_material.set_shader_parameter("display_size", _trainer_sticker.size)
	_trainer_shadow_width = minf(trainer_width * 0.46, 36.0)
	_lead_half_width = clampf(lead_width * 0.38, 10.0, 64.0)
	return height * ratio / used.size.y


func _show_dex_lead(runtime_id: int) -> bool:
	var meta: Dictionary = DEX_SPRITES.DATA.get(str(runtime_id), {})
	if meta.is_empty() or meta.seq.is_empty():
		return false
	var path := "res://assets/ui/showdown/ani/%d.png" % runtime_id
	if not ResourceLoader.exists(path):
		return false
	var atlas := load(path) as Texture2D
	if atlas == null:
		return false
	_lead_anim = meta
	_lead_index = 0
	_lead_elapsed_ms = 0.0
	# 整段动画共用同一画布，透明外边距留给贴纸描边和投影。
	var cell := Vector2(meta.w, meta.h)
	var used := _sprite_bounds(atlas, Vector2i(cell), meta.cols, meta.unique)
	var zoom := _fit_pair(runtime_id, used, _pose_heights.get(atlas.resource_path, used.size.y))
	var pad := Vector2.ONE * LEAD_PADDING
	var padded := cell + pad * 2.0
	var display := (padded * zoom).round()
	_lead_sticker.size = display
	var anchor := Vector2(used.get_center().x, used.end.y) + pad
	_lead_sticker.position = (_lead_center - anchor * zoom).round()
	_lead_sticker.visible = true
	_lead_material.set_shader_parameter("tex", atlas)
	_lead_material.set_shader_parameter("tex_size", padded)
	_lead_material.set_shader_parameter("display_size", display)
	_lead_material.set_shader_parameter("padding_px", LEAD_PADDING)
	_update_lead_cell()
	return true


func _update_lead_cell() -> void:
	var cell: int = _lead_anim.seq[_lead_index]
	var cols: int = _lead_anim.cols
	var origin := Vector2((cell % cols) * int(_lead_anim.w),
		floori(float(cell) / cols) * int(_lead_anim.h))
	_lead_material.set_shader_parameter("cell_origin", origin)


func _process(delta: float) -> void:
	if _lead_anim.is_empty() or not is_visible_in_tree():
		return
	_lead_elapsed_ms += minf(delta, 0.5) * 1000.0
	var timings: Variant = _lead_anim.ms
	var previous := _lead_index
	while true:
		var duration := maxf(1.0, float(timings[_lead_index]) if timings is Array else float(timings))
		if _lead_elapsed_ms < duration:
			break
		_lead_elapsed_ms -= duration
		_lead_index = (_lead_index + 1) % _lead_anim.seq.size()
	if previous != _lead_index:
		_update_lead_cell()


func _apply_lead_visual() -> void:
	if not _session.team_ids.has(_session.lead_id):
		_session.lead_id = Catalog.lead_of(_session.team_ids, _session.lead_id)
	_lead_member_id = _session.lead_id
	var member: Dictionary = _session.member(_lead_member_id)
	_lead_fallback_mode = ""
	if _show_dex_lead(int(member.get("runtime_id", 0))):
		_refresh_team_ui()
		queue_redraw()
		return
	_lead_anim = {}
	_trainer_center = TRAINER_FOOT
	_lead_center = LEAD_FOOT
	_trainer_shadow_width = 26.0
	_apply_outfit_visual()
	_lead_material.set_shader_parameter("cell_origin", Vector2.ZERO)
	_lead_material.set_shader_parameter("padding_px", 0.0)
	var frame_data := _lead_frame_data(member)
	var frame: ImageTexture = frame_data.get("texture")
	if frame != null:
		var used: Rect2i = frame_data.get("used", Rect2i(0, 0, 0, 0))
		if used.size.x <= 0 or used.size.y <= 0:
			used = Rect2i(0, 0, Catalog.SPRITE_FRAME_SIZE.x, Catalog.SPRITE_FRAME_SIZE.y)
		var scale := _fit_pair(int(member.get("runtime_id", 0)), Rect2(used), float(used.size.y))
		var frame_size := Vector2(Catalog.SPRITE_FRAME_SIZE)
		var display := frame_size * scale
		_lead_sticker.visible = true
		_lead_sticker.position = (_lead_center - Catalog.SPRITE_FOOT_ANCHOR * scale).round()
		_lead_sticker.size = display
		_lead_material.set_shader_parameter("tex", frame)
		_lead_material.set_shader_parameter("tex_size", frame_size)
		_lead_material.set_shader_parameter("display_size", display)
	else:
		_lead_sticker.visible = false
		_lead_fallback_mode = "silhouette"
		_lead_half_width = 32.0
	_refresh_team_ui()


func _refresh_team_ui() -> void:
	var lead := Catalog.lead_of(_session.team_ids, _session.lead_id)
	for i in _session.team_ids.size():
		var member_id: String = _session.team_ids[i]
		var member: Dictionary = _session.member(member_id)
		var portrait: Texture2D = Look.texture(String(member.get("portrait", "")))
		if portrait == null:
			push_warning("Missing lobby portrait: %s" % String(member.get("portrait", "")))
		var slot: LobbyButton = _controls.get("slot_%d" % i)
		if slot == null:
			continue
		slot.item_id = member_id
		slot.update_payload({"portrait": portrait, "member_id": member_id})
		slot.set_selected(member_id == lead)
	_update_context_neighbors()
	queue_redraw()


# ── 交互 ─────────────────────────────────────────────
func _on_mode_toggle_pressed() -> void:
	if _loading or _launching or _modal_layer != null:
		return
	if _mode_menu_open:
		Sfx.play(self, Sfx.CANCEL, -13.0)
		_close_mode_menu(true)
	else:
		Sfx.play(self, Sfx.CONFIRM, -12.0)
		_open_mode_menu()


func _open_mode_menu() -> bool:
	if _mode_menu_open or _loading or _launching or _modal_layer != null:
		return false
	_mode_menu_open = true
	for mode_id in Catalog.MODE_ORDER:
		var row: LobbyButton = _controls.get("mode_" + mode_id)
		if row == null:
			continue
		row.show()
		row.focus_mode = Control.FOCUS_ALL
	var toggle: LobbyButton = _controls.get("mode_toggle")
	if toggle != null:
		toggle.update_payload({"text": "切换模式", "expanded": true})
	_apply_tab_order()
	_suppress_focus_sound = true
	var current: LobbyButton = _controls.get("mode_" + _session.mode_id)
	if current == null or not current.visible:
		current = _controls.get("mode_" + Catalog.DEFAULT_MODE_ID)
	if current != null:
		current.grab_focus()
	_suppress_focus_sound = false
	queue_redraw()
	return true


func _close_mode_menu(return_to_toggle: bool = true) -> void:
	if not _mode_menu_open:
		return
	_mode_menu_open = false
	for mode_id in Catalog.MODE_ORDER:
		var row: LobbyButton = _controls.get("mode_" + mode_id)
		if row == null:
			continue
		row.hide()
		row.focus_mode = Control.FOCUS_NONE
	var toggle: LobbyButton = _controls.get("mode_toggle")
	if toggle != null:
		toggle.update_payload({"text": "切换模式", "expanded": false})
	_apply_tab_order()
	if return_to_toggle and toggle != null:
		_suppress_focus_sound = true
		toggle.grab_focus()
		_suppress_focus_sound = false
	queue_redraw()


func _on_mode_pressed(mode_id: String) -> void:
	if _loading or _modal_layer != null or _launching or not _mode_menu_open:
		return
	_select_mode(mode_id)
	_session.return_focus = "main_action"
	_close_mode_menu(false)
	Sfx.play(self, Sfx.CONFIRM, -12.0)
	var main: LobbyButton = _controls.get("main_action")
	if main != null:
		_suppress_focus_sound = true
		main.grab_focus()
		_suppress_focus_sound = false


func _select_mode(mode_id: String, update_session: bool = true) -> void:
	if not Catalog.MODES.has(mode_id):
		return
	if update_session and _session.mode_id != mode_id:
		_session.select_mode(mode_id)
	for id in Catalog.MODE_ORDER:
		var row: LobbyButton = _controls.get("mode_" + id)
		if row != null:
			row.set_selected(id == mode_id)
	var info: Dictionary = Catalog.mode(mode_id)
	var main: LobbyButton = _controls.get("main_action")
	if main != null:
		main.update_payload({"text": info.action})
		main.tooltip_text = String(info.hint)
	_update_context_neighbors()
	queue_redraw()


func _on_main_action() -> void:
	if _loading or _launching or _modal_layer != null:
		return
	if _mode_menu_open:
		_close_mode_menu(false)
	var mode_id := _session.mode_id
	if mode_id == "endless":
		_request_mode(mode_id)
	else:
		Sfx.play(self, Sfx.CONFIRM, -12.0)
		_open_preview_modal(mode_id)


func _request_mode(mode_id: String) -> void:
	if _loading or _launching or _modal_layer != null:
		return
	_launching = true
	_session.select_mode(mode_id)
	_session.return_focus = "main_action"
	Sfx.play(self, Sfx.CONFIRM, -11.0)
	mode_requested.emit(mode_id)


func _request_story() -> void:
	if _loading or _launching or _modal_layer != null:
		return
	_launching = true
	_session.return_focus = "story"
	Sfx.play(self, Sfx.CONFIRM, -11.0)
	story_requested.emit()


func _on_function_pressed(func_id: String) -> void:
	if func_id == "dex":
		_request_dex()
	else:
		_open_info_modal(func_id)


func _request_dex() -> void:
	if _loading or _launching or _modal_layer != null:
		return
	_launching = true
	_session.return_focus = "func_dex"
	Sfx.play(self, Sfx.CONFIRM, -11.0)
	dex_requested.emit()


func _request_back() -> void:
	if _loading or _launching:
		return
	_launching = true
	Sfx.play(self, Sfx.CANCEL, -13.0)
	back_requested.emit()


func _on_slot_pressed(index: int) -> void:
	if _loading or _launching or _modal_layer != null:
		return
	if index < 0 or index >= _session.team_ids.size():
		return
	var member_id: String = _session.team_ids[index]
	if member_id == _session.lead_id:
		return
	if _service != null:
		var result: Dictionary = _service.set_party_lead(member_id)
		if not bool(result.get("ok", false)):
			show_notice("首发保存失败，请重试")
			return
		_session.apply_save(result.save)
		_refresh_after_save()
		Sfx.play(self, Sfx.CONFIRM, -12.0)
	elif _session.set_lead(member_id):
		Sfx.play(self, Sfx.CONFIRM, -12.0)
		_apply_lead_visual()


func _refresh_after_save() -> void:
	_refresh_session_chrome()
	_apply_outfit_visual()
	_apply_lead_visual()


func _input(event: InputEvent) -> void:
	if _move_editor != null:
		return
	if _loading:
		get_viewport().set_input_as_handled()
		return
	var mouse := event as InputEventMouseButton
	if _mode_menu_open and mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
		var point := mouse.position - global_position
		if not RECT_MODE_PICKER.has_point(point) and not RECT_BATTLE_CARD.has_point(point):
			_close_mode_menu(true)
			get_viewport().set_input_as_handled()
			return
	var key := event as InputEventKey
	if key != null:
		if key.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			if key.pressed and not key.echo:
				_handle_cancel()
			return
		if key.echo and key.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			get_viewport().set_input_as_handled()
			return
	var pad := event as InputEventJoypadButton
	if pad != null and pad.pressed:
		match pad.button_index:
			JOY_BUTTON_B:
				get_viewport().set_input_as_handled()
				_handle_cancel()
				return
			JOY_BUTTON_A:
				get_viewport().set_input_as_handled()
				_activate_focus()
				return
			JOY_BUTTON_DPAD_UP:
				get_viewport().set_input_as_handled()
				_move_focus_side(SIDE_TOP)
				return
			JOY_BUTTON_DPAD_DOWN:
				get_viewport().set_input_as_handled()
				_move_focus_side(SIDE_BOTTOM)
				return
			JOY_BUTTON_DPAD_LEFT:
				get_viewport().set_input_as_handled()
				_move_focus_side(SIDE_LEFT)
				return
			JOY_BUTTON_DPAD_RIGHT:
				get_viewport().set_input_as_handled()
				_move_focus_side(SIDE_RIGHT)
				return
	if _modal_layer == null and Time.get_ticks_msec() < _accept_guard_until:
		if _is_accept_press(event):
			get_viewport().set_input_as_handled()
			return


func _activate_focus() -> void:
	var owner := get_viewport().gui_get_focus_owner()
	var button := owner as Button
	if button == null or button.disabled or button.focus_mode == Control.FOCUS_NONE:
		return
	button.pressed.emit()


func _move_focus_side(side: int) -> void:
	var owner := get_viewport().gui_get_focus_owner()
	if owner == null:
		return
	var path := owner.get_focus_neighbor(side)
	if path.is_empty():
		return
	var target := owner.get_node_or_null(path)
	if target is Control and (target as Control).focus_mode != Control.FOCUS_NONE:
		(target as Control).grab_focus()


func _handle_cancel() -> void:
	if _mode_menu_open:
		_close_mode_menu(true)
	elif _modal_layer != null:
		_close_modal(true)
	else:
		_request_back()


func _is_accept_press(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key != null:
		return key.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
	var pad := event as InputEventJoypadButton
	if pad != null:
		return pad.pressed and pad.button_index == JOY_BUTTON_A
	return false


func show_loading() -> void:
	if _loading:
		return
	if _mode_menu_open:
		_close_mode_menu(false)
	_loading = true
	if _modal_layer != null:
		_close_modal(false)
	for control in _focusable_base:
		control.focus_mode = Control.FOCUS_NONE
		if control is Button:
			(control as Button).disabled = true
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null:
		focused.release_focus()
	var main: LobbyButton = _controls.get("main_action")
	if main != null:
		main.update_payload({"text": "正在加载…", "loading": true})
	_loading_overlay = PainterControl.new()
	_loading_overlay.name = "LoadingOverlay"
	_loading_overlay.painter = Callable(self, "_paint_loading_overlay")
	_loading_overlay.position = Vector2.ZERO
	_loading_overlay.size = CANVAS
	_loading_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_loading_overlay)
	move_child(_loading_overlay, get_child_count() - 1)
	queue_redraw()


func _paint_loading_overlay(canvas: CanvasItem) -> void:
	var rect := Rect2(CANVAS.x * 0.5 - 104.0, 72.0, 208.0, 38.0)
	Finish.beveled(canvas, rect, 12, Paint.PANEL_SOFT, Paint.PANEL, Paint.LINE, 1, 0.12, 2.0)
	Look.draw_text_centered(canvas, rect, "正在加载地图…", 15, Paint.GOLD_SOFT, 2)


# ── 弹层通用 ─────────────────────────────────────────
func _begin_modal(kind: String, panel_size: Vector2, payload: Dictionary = {}) -> PainterControl:
	if _modal_layer != null:
		return null
	_modal_kind = kind
	_modal_size = panel_size
	_modal_payload = payload
	_modal_return_focus = get_viewport().gui_get_focus_owner()
	for control in _focusable_base:
		control.focus_mode = Control.FOCUS_NONE
	_modal_controls.clear()
	_modal_cards.clear()
	_modal_rows.clear()
	_modal_cancel = null
	_modal_confirm = null
	_modal_layer = Control.new()
	_modal_layer.name = "LobbyModal"
	_modal_layer.position = Vector2.ZERO
	_modal_layer.size = CANVAS
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_modal_layer)
	move_child(_modal_layer, get_child_count() - 1)
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = MODAL_DIM
	dim.position = Vector2.ZERO
	dim.size = CANVAS
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_layer.add_child(dim)
	_modal_panel = PainterControl.new()
	_modal_panel.name = "Panel"
	_modal_panel.painter = Callable(self, "_paint_modal")
	_modal_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_panel.position = ((CANVAS - panel_size) * 0.5).floor()
	_modal_panel.size = panel_size
	_modal_layer.add_child(_modal_panel)
	var close := _add_modal_button("ModalClose", "dialog_close",
		Rect2(panel_size.x - 46.0, 10.0, 36.0, 36.0), {"text": ""})
	close.pressed.connect(_close_modal.bind(true))
	return _modal_panel


func _add_modal_button(node_name: String, variant: String, rect: Rect2, payload: Dictionary,
		item_id: String = "") -> LobbyButton:
	var button := LobbyButton.new()
	button.name = node_name
	button.variant = variant
	button.item_id = item_id
	button.payload = payload
	button.position = rect.position
	button.size = rect.size
	button.focus_mode = Control.FOCUS_ALL
	button.focus_entered.connect(_on_control_focus)
	_modal_panel.add_child(button)
	_modal_controls.append(button)
	return button


func _wire_modal_tab(order: Array[Control]) -> void:
	if order.is_empty():
		return
	for i in order.size():
		var control := order[i]
		var next := order[(i + 1) % order.size()]
		var prev := order[(i - 1 + order.size()) % order.size()]
		control.focus_next = control.get_path_to(next)
		control.focus_previous = control.get_path_to(prev)


func _finish_modal(default_control: Control, tab_order: Array = []) -> void:
	if tab_order.is_empty():
		_wire_modal_tab(_modal_controls)
	else:
		var ordered: Array[Control] = []
		for entry in tab_order:
			if entry is Control:
				ordered.append(entry)
		_wire_modal_tab(ordered)
		for i in ordered.size():
			var control := ordered[i]
			if control.get_focus_neighbor(SIDE_LEFT).is_empty():
				_set_neighbor(control, SIDE_LEFT, ordered[(i - 1 + ordered.size()) % ordered.size()])
			if control.get_focus_neighbor(SIDE_RIGHT).is_empty():
				_set_neighbor(control, SIDE_RIGHT, ordered[(i + 1) % ordered.size()])
			if control.get_focus_neighbor(SIDE_TOP).is_empty():
				_set_neighbor(control, SIDE_TOP, control)
			if control.get_focus_neighbor(SIDE_BOTTOM).is_empty():
				_set_neighbor(control, SIDE_BOTTOM, control)
	_suppress_focus_sound = true
	if default_control != null:
		default_control.grab_focus()
	_suppress_focus_sound = false


func _close_modal(play_cancel: bool = false) -> void:
	if _modal_layer == null:
		return
	if play_cancel:
		Sfx.play(self, Sfx.CANCEL, -13.0)
	var return_focus := _modal_return_focus
	remove_child(_modal_layer)
	_modal_layer.queue_free()
	_modal_layer = null
	_modal_panel = null
	_modal_kind = ""
	_modal_payload = {}
	_modal_controls.clear()
	_modal_cards.clear()
	_modal_rows.clear()
	_modal_cancel = null
	_modal_confirm = null
	_modal_return_focus = null
	for control in _focusable_base:
		control.focus_mode = Control.FOCUS_ALL if control.visible else Control.FOCUS_NONE
	if return_focus != null and is_instance_valid(return_focus) and return_focus.is_inside_tree() \
			and return_focus.visible:
		return_focus.grab_focus()
	else:
		var fallback: Control = _controls.get("main_action")
		if fallback != null:
			fallback.grab_focus()


# ── 玩法预览与信息面板 ───────────────────────────────
func _open_preview_modal(mode_id: String) -> void:
	if _modal_layer != null:
		return
	if _mode_menu_open:
		_close_mode_menu(false)
	var info: Dictionary = Catalog.mode(mode_id)
	var size := Vector2(480.0, 344.0)
	if _begin_modal("preview", size, {"mode_id": mode_id}) == null:
		return
	var back := _add_modal_button("ModalReturn", "dialog_primary",
		Rect2(size.x - 32.0 - 124.0, size.y - 54.0, 124.0, 40.0), {"text": "返回"})
	back.pressed.connect(_close_modal.bind(true))
	_modal_panel.queue_redraw()
	_finish_modal(back)


func _open_info_modal(entry_id: String) -> void:
	if _modal_layer != null or _loading or _launching:
		return
	if _mode_menu_open:
		_close_mode_menu(false)
	Sfx.play(self, Sfx.CONFIRM, -13.0)
	var size := Vector2(480.0, 340.0)
	if _begin_modal("info", size, {"entry_id": entry_id}) == null:
		return
	var back := _add_modal_button("ModalReturn", "dialog_primary",
		Rect2(size.x - 32.0 - 124.0, size.y - 54.0, 124.0, 40.0), {"text": "返回"})
	back.pressed.connect(_close_modal.bind(true))
	_modal_panel.queue_redraw()
	_finish_modal(back)


func _open_settings_modal() -> void:
	if _modal_layer != null or _loading or _launching:
		return
	if _mode_menu_open:
		_close_mode_menu(false)
	Sfx.play(self, Sfx.CONFIRM, -13.0)
	var size := Vector2(480.0, 340.0)
	if _begin_modal("info", size, {"entry_id": "settings"}) == null:
		return
	var back := _add_modal_button("ModalReturn", "dialog_primary",
		Rect2(size.x - 32.0 - 124.0, size.y - 54.0, 124.0, 40.0), {"text": "返回"})
	back.pressed.connect(_close_modal.bind(true))
	_modal_panel.queue_redraw()
	_finish_modal(back)


# ── 训练家换装 ───────────────────────────────────────
func _open_outfit_modal() -> void:
	if _modal_layer != null or _loading or _launching:
		return
	if _mode_menu_open:
		_close_mode_menu(false)
	Sfx.play(self, Sfx.CONFIRM, -13.0)
	var size := Vector2(620.0, 420.0)
	if _begin_modal("outfit", size, {}) == null:
		return
	_draft_outfit = _session.outfit_id
	for i in Catalog.OUTFIT_ORDER.size():
		var outfit_id: String = Catalog.OUTFIT_ORDER[i]
		var outfit: Dictionary = Catalog.outfit(outfit_id)
		var tex: Texture2D = Look.texture(String(outfit.texture))
		if tex == null:
			push_warning("Missing lobby outfit texture: %s" % String(outfit.texture))
			tex = Look.texture(String(outfit.get("fallback", "")))
		var rect := Rect2(46.0 + float(i) * 182.0, 74.0, 164.0, 232.0)
		var card := _add_modal_button("Outfit_%s" % outfit_id, "outfit_card", rect, {
			"texture": tex, "label": outfit.label, "blurb": outfit.blurb,
		}, outfit_id)
		card.set_selected(outfit_id == _draft_outfit)
		card.pressed.connect(_on_outfit_card_pressed.bind(outfit_id))
		card.focus_entered.connect(_preview_outfit.bind(outfit_id))
		_modal_cards[outfit_id] = card
	var cancel := _add_modal_button("ModalCancel", "dialog_secondary",
		Rect2(size.x - 32.0 - 124.0 - 12.0 - 120.0, size.y - 54.0, 120.0, 40.0), {"text": "取消"})
	cancel.pressed.connect(_close_modal.bind(true))
	var confirm := _add_modal_button("ModalConfirm", "dialog_primary",
		Rect2(size.x - 32.0 - 124.0, size.y - 54.0, 124.0, 40.0), {"text": "确认"})
	confirm.pressed.connect(_confirm_outfit)
	_modal_cancel = cancel
	_modal_confirm = confirm
	var cards: Array[Control] = []
	for outfit_id in Catalog.OUTFIT_ORDER:
		cards.append(_modal_cards[outfit_id])
	for i in cards.size():
		var card := cards[i]
		_set_neighbor(card, SIDE_LEFT, cards[(i - 1 + cards.size()) % cards.size()])
		_set_neighbor(card, SIDE_RIGHT, cards[(i + 1) % cards.size()])
		_set_neighbor(card, SIDE_TOP, card)
		_set_neighbor(card, SIDE_BOTTOM, cancel)
	_set_neighbor(cancel, SIDE_LEFT, confirm)
	_set_neighbor(cancel, SIDE_RIGHT, confirm)
	_set_neighbor(cancel, SIDE_TOP, _modal_cards[_draft_outfit])
	_set_neighbor(cancel, SIDE_BOTTOM, cancel)
	_set_neighbor(confirm, SIDE_LEFT, cancel)
	_set_neighbor(confirm, SIDE_RIGHT, cancel)
	_set_neighbor(confirm, SIDE_TOP, _modal_cards[_draft_outfit])
	_set_neighbor(confirm, SIDE_BOTTOM, confirm)
	var tab: Array = cards.duplicate()
	tab.append(cancel)
	tab.append(confirm)
	tab.append(_modal_controls[0])
	_modal_panel.queue_redraw()
	_finish_modal(_modal_cards[_draft_outfit], tab)


func _on_outfit_card_pressed(outfit_id: String) -> void:
	if _modal_kind != "outfit" or not Catalog.OUTFITS.has(outfit_id):
		return
	_preview_outfit(outfit_id)


func _preview_outfit(outfit_id: String) -> void:
	if _modal_kind != "outfit" or not Catalog.OUTFITS.has(outfit_id):
		return
	if _draft_outfit == outfit_id:
		return
	_draft_outfit = outfit_id
	for key in _modal_cards:
		var card: LobbyButton = _modal_cards[key]
		card.set_selected(key == outfit_id)
	_set_neighbor(_modal_cancel, SIDE_TOP, _modal_cards[outfit_id])
	_set_neighbor(_modal_confirm, SIDE_TOP, _modal_cards[outfit_id])
	_modal_panel.queue_redraw()


func _confirm_outfit() -> void:
	if _modal_kind != "outfit":
		return
	var chosen := _draft_outfit
	_close_modal(false)
	if _session.set_outfit(chosen):
		Sfx.play(self, Sfx.CONFIRM, -12.0)
		_apply_outfit_visual()
		_apply_lead_visual()


# ── 调整编队 ─────────────────────────────────────────
func _open_adjust_modal() -> void:
	if _modal_layer != null or _loading or _launching:
		return
	if _mode_menu_open:
		_close_mode_menu(false)
	Sfx.play(self, Sfx.CONFIRM, -13.0)
	var size := Vector2(540.0, 452.0)
	if _begin_modal("adjust_team", size, {}) == null:
		return
	_draft_team = _session.team_snapshot()
	_draft_lead = Catalog.lead_of(_draft_team, _session.lead_id)
	for i in 6:
		var rect := Rect2(30.0, 94.0 + float(i) * 48.0, 480.0, 42.0)
		var row := _add_modal_button("TeamRow_%d" % i, "team_row", rect, {})
		row.pressed.connect(_on_team_row_pressed.bind(row))
		_modal_rows.append(row)
	var moves_button := _add_modal_button("AdjustMoves", "dialog_secondary",
		Rect2(30.0, size.y - 54.0, 186.0, 40.0), {"text": "调整招式"})
	moves_button.pressed.connect(_open_adjust_moves)
	var cancel := _add_modal_button("ModalCancel", "dialog_secondary",
		Rect2(size.x - 32.0 - 124.0 - 12.0 - 120.0, size.y - 54.0, 120.0, 40.0), {"text": "取消"})
	cancel.pressed.connect(_close_modal.bind(true))
	var confirm := _add_modal_button("ModalConfirm", "dialog_primary",
		Rect2(size.x - 32.0 - 124.0, size.y - 54.0, 124.0, 40.0), {"text": "确认"})
	confirm.pressed.connect(_confirm_team_adjust)
	_modal_cancel = cancel
	_modal_confirm = confirm
	_refresh_modal_rows()
	for i in _modal_rows.size():
		var row := _modal_rows[i]
		_set_neighbor(row, SIDE_TOP, _modal_rows[(i - 1 + _modal_rows.size()) % _modal_rows.size()])
		_set_neighbor(row, SIDE_BOTTOM, _modal_rows[(i + 1) % _modal_rows.size()])
		_set_neighbor(row, SIDE_LEFT, row)
		_set_neighbor(row, SIDE_RIGHT, row)
	var lead_row: Control = _modal_rows[maxi(0, _draft_team.find(_draft_lead))]
	_set_neighbor(moves_button, SIDE_LEFT, moves_button)
	_set_neighbor(moves_button, SIDE_RIGHT, cancel)
	_set_neighbor(moves_button, SIDE_TOP, lead_row)
	_set_neighbor(moves_button, SIDE_BOTTOM, moves_button)
	_set_neighbor(cancel, SIDE_LEFT, moves_button)
	_set_neighbor(cancel, SIDE_RIGHT, confirm)
	_set_neighbor(cancel, SIDE_TOP, lead_row)
	_set_neighbor(cancel, SIDE_BOTTOM, cancel)
	_set_neighbor(confirm, SIDE_LEFT, cancel)
	_set_neighbor(confirm, SIDE_RIGHT, confirm)
	_set_neighbor(confirm, SIDE_TOP, lead_row)
	_set_neighbor(confirm, SIDE_BOTTOM, confirm)
	var tab: Array = _modal_rows.duplicate()
	tab.append(moves_button)
	tab.append(cancel)
	tab.append(confirm)
	tab.append(_modal_controls[0])
	_modal_panel.queue_redraw()
	_finish_modal(lead_row, tab)


func _on_team_row_pressed(row: LobbyButton) -> void:
	if _modal_kind != "adjust_team":
		return
	var member_id := row.item_id
	var index := _draft_team.find(member_id)
	if index < 0:
		return
	var moved := index > 0
	if moved:
		_draft_team.remove_at(index)
		_draft_team.push_front(member_id)
	_draft_lead = member_id
	_refresh_modal_rows()
	_update_adjust_neighbors()
	if moved and not _modal_rows.is_empty():
		_modal_rows[0].grab_focus()
		Sfx.play(self, Sfx.CONFIRM, -15.0)


func _open_adjust_moves() -> void:
	if _modal_kind != "adjust_team" or _move_editor != null or _loading:
		return
	var uid := _draft_lead
	if uid.is_empty():
		return
	var collection: Dictionary = (_session.save_data as Dictionary).get("collection", {})
	if not collection.has(uid):
		return
	var individual: Dictionary = collection[uid]
	var runtime := int(individual.get("species_id", 0))
	var moves_raw: Variant = individual.get("moves", {})
	var equipped: Array = []
	if moves_raw is Dictionary and (moves_raw as Dictionary).get("equipped", null) is Array:
		for move_id: Variant in (moves_raw as Dictionary).equipped:
			equipped.append(String(move_id))
	if equipped.is_empty():
		equipped = InitialCatalog.starting_moves(InitialCatalog.species_for(runtime))
	_adjust_return_focus = get_viewport().gui_get_focus_owner() as Control
	var readonly: bool = _loading or _launching or (_service != null and _service.is_locked_by_other())
	var editor := MoveEditor.new()
	editor.name = "MoveEditor"
	_move_editor = editor
	add_child(editor)
	move_child(editor, get_child_count() - 1)
	var save_cb := func(new_equipped: Array) -> Dictionary:
		if _service == null:
			return {"ok": false, "message": "缺少存档服务"}
		var result: Dictionary = _service.update_member_moves(uid, new_equipped)
		if not bool(result.get("ok", false)):
			return {"ok": false, "message": String(result.get("message", "保存失败，请重试"))}
		_session.apply_save(result.save)
		_refresh_after_save()
		return {"ok": true}
	editor.closed.connect(_on_move_editor_closed)
	editor.open(runtime, equipped, {"readonly": readonly, "save_callback": save_cb,
		"context": {"uid": uid}})


func _on_move_editor_closed(saved: bool, _equipped: Array) -> void:
	if _move_editor != null and is_instance_valid(_move_editor):
		_move_editor.queue_free()
	_move_editor = null
	if _modal_layer != null and _modal_kind == "adjust_team":
		_refresh_modal_rows()
		_modal_panel.queue_redraw()
		if saved:
			show_notice("配招已保存")
		var restore := _adjust_return_focus
		if restore != null and is_instance_valid(restore) and restore.is_inside_tree() and restore.focus_mode == Control.FOCUS_ALL:
			restore.grab_focus()
		else:
			for control in _modal_controls:
				if String(control.name) == "AdjustMoves":
					control.grab_focus()
					break
	_adjust_return_focus = null


func _refresh_modal_rows() -> void:
	for i in _modal_rows.size():
		if i >= _draft_team.size():
			continue
		var member_id: String = _draft_team[i]
		var member: Dictionary = _session.member(member_id)
		var portrait: Texture2D = Look.texture(String(member.get("portrait", "")))
		if portrait == null:
			push_warning("Missing lobby portrait: %s" % String(member.get("portrait", "")))
		var row: LobbyButton = _modal_rows[i]
		row.item_id = member_id
		row.update_payload({
			"portrait": portrait,
			"name": member.name,
			"level": "Lv.%d" % int(member.level),
		})
		row.set_selected(member_id == _draft_lead)
	_modal_panel.queue_redraw()


func _update_adjust_neighbors() -> void:
	if _modal_rows.is_empty():
		return
	var lead_index := maxi(0, _draft_team.find(_draft_lead))
	if _modal_cancel != null:
		_set_neighbor(_modal_cancel, SIDE_TOP, _modal_rows[lead_index])
	if _modal_confirm != null:
		_set_neighbor(_modal_confirm, SIDE_TOP, _modal_rows[lead_index])


func _confirm_team_adjust() -> void:
	if _modal_kind != "adjust_team":
		return
	if _service != null:
		var result: Dictionary = _service.update_party(_draft_team, _draft_lead)
		if not bool(result.get("ok", false)):
			_close_modal(false)
			show_notice("编队保存失败，请重试")
			return
		_close_modal(false)
		_session.apply_save(result.save)
		_refresh_after_save()
		Sfx.play(self, Sfx.CONFIRM, -12.0)
		return
	_close_modal(false)
	if _session.apply_team_order(_draft_team, _draft_lead):
		Sfx.play(self, Sfx.CONFIRM, -12.0)
		_apply_lead_visual()


# ── 弹层绘制 ─────────────────────────────────────────
func _paint_modal(canvas: CanvasItem) -> void:
	var sz := _modal_size
	Finish.beveled(canvas, Rect2(Vector2.ZERO, sz), 12, Paint.PANEL_SOFT, Paint.PANEL, Paint.LINE, 1, 0.08)
	canvas.draw_rect(Rect2(2.0, 2.0, sz.x - 4.0, 53.0), Color(1, 1, 1, 0.035))
	canvas.draw_line(Vector2(2.0, 56.0), Vector2(sz.x - 2.0, 56.0), Paint.LINE, 1.5)
	canvas.draw_line(Vector2(2.0, sz.y - 64.0), Vector2(sz.x - 2.0, sz.y - 64.0), Paint.LINE, 1.5)
	match _modal_kind:
		"preview":
			_paint_preview_modal(canvas, sz)
		"info":
			_paint_info_modal(canvas, sz)
		"outfit":
			_paint_outfit_modal(canvas, sz)
		"adjust_team":
			_paint_adjust_modal(canvas, sz)


func _paint_header(canvas: CanvasItem, icon_key: String, title: String, with_icon: bool = true) -> void:
	var text_x := 28.0
	if with_icon:
		Look.draw_icon(canvas, icon_key, Vector2(32.0, 28.0), 20.0, Paint.GOLD, 2.0)
		text_x = 52.0
	Look.draw_text_left_v(canvas, text_x, Rect2(0.0, 0.0, 0.0, 56.0), title, 20, Paint.INK, 2)


func _paint_preview_modal(canvas: CanvasItem, sz: Vector2) -> void:
	var mode_id := String(_modal_payload.get("mode_id", Catalog.DEFAULT_MODE_ID))
	var info: Dictionary = Catalog.mode(mode_id)
	_paint_header(canvas, String(info.icon), String(info.name), true)
	var icon_rect := Rect2(36.0, 76.0, 76.0, 76.0)
	canvas.draw_rect(icon_rect, Paint.ROW)
	Look.draw_border_rect(canvas, icon_rect, Paint.LINE, 1.0)
	Look.draw_icon(canvas, String(info.icon), icon_rect.get_center(), 40.0, Paint.PRIMARY_HOVER, 2.5)
	Look.draw_text_left_v(canvas, 130.0, Rect2(0.0, 78.0, 0.0, 34.0), String(info.preview_title), 22, Paint.INK, 2)
	Look.draw_text_left_v(canvas, 130.0, Rect2(0.0, 114.0, 0.0, 24.0), "玩法预览", 12, Paint.MUTED, 0)
	Look.draw_text_right(canvas, sz.x - 36.0, 112.0, String(info.summary), 13, Paint.GOLD_SOFT, 1)
	var lines: Array = info.preview_lines
	for i in lines.size():
		var baseline := 180.0 + float(i) * 26.0
		canvas.draw_rect(Rect2(40.0, baseline - 9.0, 5.0, 5.0), Paint.PRIMARY_HOVER)
		Look.draw_text(canvas, 56.0, baseline, String(lines[i]), 15, Paint.INK, 1)
	Look.draw_text(canvas, 40.0, sz.y - 78.0, String(info.preview_note), 12, Paint.MUTED, 0)


func _paint_info_modal(canvas: CanvasItem, sz: Vector2) -> void:
	var entry_id := String(_modal_payload.get("entry_id", ""))
	if entry_id == "settings":
		var settings: Dictionary = Catalog.SETTINGS_ENTRY
		_paint_header(canvas, String(settings.icon), String(settings.title), true)
		_paint_info_lines(canvas, sz, settings, false)
		return
	var info: Dictionary = Catalog.INFO_PANELS.get(entry_id, {})
	if info.is_empty():
		return
	info = info.duplicate(true)
	if entry_id == "recruit":
		info["lines"] = [
			"持有招募券  %d" % _session.tickets,
			"初始六只自选已在首次进入时完成。",
			"重复招募会转换为金币，正式招募流程将在后续版本开放。",
		]
	elif entry_id == "bag":
		info["lines"] = [
			"背包为空，初始伙伴不携带道具。",
			"正式路径需先用金币购买携带物，本期未开放商店。",
		]
	elif entry_id == "shop":
		info["lines"] = [
			"持有金币  %s" % _format_number(_session.coins),
			"商店在后续版本开放，本期不开放购买与支付。",
		]
	_paint_header(canvas, String(info.icon), String(info.title), true)
	_paint_info_lines(canvas, sz, info, entry_id == "recruit")


func _paint_info_lines(canvas: CanvasItem, sz: Vector2, info: Dictionary, highlight_first: bool) -> void:
	var lines: Array = info.get("lines", [])
	for i in lines.size():
		var baseline := 108.0 + float(i) * 32.0
		var color := Paint.INK
		var weight := 1
		var font_size := 15
		if highlight_first and i == 0:
			color = Paint.GOLD_SOFT
			weight = 2
			font_size = 18
		Look.draw_text(canvas, 40.0, baseline, String(lines[i]), font_size, color, weight)
	Look.draw_text(canvas, 40.0, sz.y - 78.0, String(info.get("note", "")), 12, Paint.MUTED, 0)


func _paint_outfit_modal(canvas: CanvasItem, sz: Vector2) -> void:
	_paint_header(canvas, "", "选择形象", false)
	var outfit: Dictionary = Catalog.outfit(_draft_outfit)
	Look.draw_text_left_v(canvas, 46.0, Rect2(0.0, 318.0, 0.0, 28.0),
		"当前预览  " + String(outfit.label), 14, Paint.GOLD_SOFT, 2)
	Look.draw_text_left_v(canvas, 200.0, Rect2(0.0, 318.0, 0.0, 28.0),
		String(outfit.blurb), 12, Paint.MUTED, 0)


func _paint_adjust_modal(canvas: CanvasItem, sz: Vector2) -> void:
	_paint_header(canvas, "", "调整编队", false)
	Look.draw_text(canvas, 30.0, 84.0, "点击队员移至队首并设为首发  \"调整招式\"编辑当前选中成员", 13, Paint.MUTED, 0)


# ── 主画面绘制（背景、大字、阴影、面板、名牌与提示）──
func _draw() -> void:
	draw_texture_rect(LEAGUE_MAP, Rect2(MAP_ORIGIN, LEAGUE_MAP.get_size() * MAP_ZOOM), false)
	draw_rect(Rect2(Vector2.ZERO, CANVAS), Paint.SCENE_TINT)
	_draw_shadows()
	_draw_panels()
	if _mode_menu_open:
		_draw_mode_picker()
	if _lead_fallback_mode == "silhouette":
		Look.draw_text_centered(self, Rect2(LEAD_FOOT - Vector2(44, 40), Vector2(88, 26)),
			"缺少立绘", 13, Paint.INK, 1)
	if not _notice.is_empty():
		_draw_notice()


func _draw_shadows() -> void:
	if _trainer_sticker.visible:
		Look.draw_ellipse(self, _trainer_center, _trainer_shadow_width, 6.0, Paint.SHADOW)
	if _lead_sticker.visible:
		Look.draw_ellipse(self, _lead_center, _lead_half_width, 7.0, Paint.SHADOW)


func _draw_panels() -> void:
	# 我的编队面板
	Finish.beveled(self, RECT_TEAM_PANEL, 12, Paint.PANEL_SOFT, Paint.PANEL, Paint.LINE, 1, 0.10, 2.0)
	# 面板标题：首发 + 当前名称
	var lead_member: Dictionary = _session.member(Catalog.lead_of(_session.team_ids, _session.lead_id))
	var header_rect := Rect2(RECT_TEAM_PANEL.position.x + 15.0, RECT_TEAM_PANEL.position.y + 4.0, 260.0, 26.0)
	Look.draw_text_left_v(self, header_rect.position.x, header_rect, "首发", 12, Paint.MUTED, 1)
	var lead_w := Look.text_size("首发", 12, 1).x
	Look.draw_text_left_v(self, header_rect.position.x + lead_w + 10.0, header_rect,
		String(lead_member.get("name", "未选择")), 14, Paint.INK, 2)
	if not lead_member.is_empty():
		Look.draw_text_right(self, RECT_ADJUST.position.x - 8.0, header_rect.position.y + 18.0,
			"Lv.%d" % int(lead_member.get("level", Catalog.MEMBER_LEVEL)), 12, Paint.GOLD_SOFT, 1)

	# 底部功能栏
	Finish.beveled(self, RECT_FUNCTIONS, 12, Paint.PANEL_SOFT, Paint.PANEL, Paint.LINE, 1, 0.10, 2.0)
	_draw_battle_card()


func _draw_battle_card() -> void:
	var rect := RECT_BATTLE_CARD
	Finish.beveled(self, rect, 16, Paint.PANEL_SOFT, Paint.PANEL, Paint.LINE, 1, 0.10, 4.0)
	var info: Dictionary = Catalog.mode(_session.mode_id)
	Look.draw_icon(self, String(info.icon), Vector2(rect.position.x + 24.0, rect.position.y + 22.0),
		20.0, Paint.GOLD, 2.0)
	Look.draw_text_left_v(self, rect.position.x + 42.0,
		Rect2(0.0, rect.position.y, 0.0, 44.0), String(info.name), 17, Paint.INK, 2)


func _draw_mode_picker() -> void:
	var rect := RECT_MODE_PICKER
	Finish.beveled(self, rect, 14, Paint.PANEL_SOFT, Paint.PANEL, Paint.LINE, 1, 0.10, 4.0)
	# 小尖角指向下方的模式切换按钮，表明展开层属于这张对战卡片。
	var cx := RECT_MODE_TOGGLE.get_center().x
	var notch_top := rect.end.y - 1.0
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 7.0, notch_top), Vector2(cx, notch_top + 7.0),
		Vector2(cx + 7.0, notch_top)]), Paint.PANEL)
	draw_polyline(PackedVector2Array([
		Vector2(cx - 7.0, notch_top), Vector2(cx, notch_top + 7.0),
		Vector2(cx + 7.0, notch_top)]), Paint.LINE, 1.5, true)


func _draw_notice() -> void:
	var width := maxf(220.0, Look.text_size(_notice, 14, 2).x + 44.0)
	var rect := Rect2(roundf(CANVAS.x * 0.5 - width * 0.5), 74.0, width, 36.0)
	draw_rect(rect, Paint.NOTICE_BG)
	Look.draw_border_rect(self, rect, Paint.PRIMARY_HOVER, 2.0)
	Look.draw_text_centered(self, rect, _notice, 14, Paint.GOLD_SOFT, 2)

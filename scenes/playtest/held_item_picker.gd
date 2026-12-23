extends Control
## 自由对战组队页的携带道具选择面板（模态，896×640 逻辑画布内居中 800×520）。
## 点击条目只更新“预览中”，确认携带才发出 confirmed 写入队伍配置。
## 图标来自 assets/ui/showdown/items/<id>.png（24×24 最近邻，详情 72×72 整数倍）。

signal confirmed(holder_id: int, item_name: String)
signal closed

const HeldItems = preload("res://scripts/playtest/held_items.gd")
const Roster = preload("res://scripts/playtest/roster.gd")
const Weather = preload("res://scenes/playtest/battle_weather.gd")
const Abilities = preload("res://scripts/playtest/ability_registry.gd")
const HeldItemRules = preload("res://scripts/playtest/held_item_rules.gd")
const UI = preload("res://scripts/ui/ui_kit.gd")
const PIXEL_FONT = preload("res://assets/fonts/fusion-pixel/fusion-pixel-12px-proportional-zh_hans.ttf")

const PANEL_AREA := Rect2(48.0, 60.0, 800.0, 520.0)
const PANEL_SIZE := Vector2(800.0, 520.0)
const PAD := 16.0
const GRID_COLUMNS := 3
const CELL_WIDTH := 150.0
const CELL_HEIGHT := 34.0
const CELL_GAP_X := 4.0
const CELL_GAP_Y := 4.0
const GRID_PAD := 6.0
const GRID_WIDTH := 470.0
const CONTENT_TOP := 164.0
const CONTENT_BOTTOM := 456.0
const LEFT_WIDTH := 490.0
const RIGHT_X := 518.0
const RIGHT_WIDTH := 266.0
const DETAIL_ICON := 72.0
const BERRY_SUBCATEGORIES: Array[String] = ["all", "status", "recovery", "boost", "reduction", "retaliation"]
const BERRY_SUBCATEGORY_LABELS := {
	"all": "全部", "status": "状态", "recovery": "回复", "boost": "强化", "reduction": "减伤", "retaliation": "反伤",
}
const BERRY_SEARCH_TERMS := {
	"status": "状态解除 异常解除 麻痹 睡眠 中毒 剧毒 灼伤 冰冻 混乱",
	"recovery": "回复 恢复 治疗 HP 体力 血量",
	"boost": "强化 升阶 阶级提升 能力提升 攻击 防御 特攻 特防 速度",
	"reduction": "减伤 抗性 减半 伤害降低 弱点 效果绝佳",
	"retaliation": "反伤 反击",
}
const SEARCH_TRANSLATIONS := {
	"physical": "物理 物攻 攻击", "special": "特殊 特攻",
	"attack": "攻击 物攻", "defense": "防御 物防", "special_attack": "特攻",
	"special_defense": "特防", "speed": "速度",
	"burn": "灼伤 烧伤", "paralysis": "麻痹", "sleep": "睡眠",
	"poison": "中毒", "toxic": "剧毒", "freeze": "冰冻 冻结", "confusion": "混乱",
	"status": "状态 异常", "recovery": "回复 恢复 治疗", "healing": "回复 恢复 治疗",
	"boost": "强化 升阶", "reduction": "减伤 抗性 减半", "damage_reduction": "减伤 抗性 减半",
	"berry": "树果",
}

var holder_id := -1
var _equipped_id := ""
var _preview_id := ""
var _category := "all"
var _berry_subcategory := "all"
var _query := ""
var _filtered: Array[String] = []
var _cursor_index := 0
var _active := false
var _species_label := ""
var _ability_id := 0

var _panel: Panel
var _title_label: Label
var _species_text: Label
var _current_label: Label
var _close_button: Button
var _search_edit: LineEdit
var _clear_button: Button
var _tab_buttons: Dictionary = {}
var _berry_filter_row: Control
var _berry_filter_buttons: Dictionary = {}
var _category_rows := 1
var _content_top := CONTENT_TOP
var _content_height := CONTENT_BOTTOM - CONTENT_TOP
var _left_panel: Panel
var _scroll: ScrollContainer
var _grid: Control
var _empty_box: Control
var _empty_label: Label
var _empty_clear_button: Button
var _right_panel: Panel
var _detail_icon: TextureRect
var _detail_name: Label
var _detail_meta: Label
var _detail_desc: Label
var _equipped_label: Label
var _preview_label: Label
var _ability_hint: Label
var _context: Dictionary = {}
var _unequip_button: Button
var _cancel_button: Button
var _confirm_button: Button
var _grid_buttons: Dictionary = {}
var _icon_cache: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_build()
	visible = false


func _draw() -> void:
	# 模态遮罩：压暗底层组队页，并拦截落在面板外的点击。
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.16, 0.30, 0.46), true)


func _gui_input(event: InputEvent) -> void:
	# 落在面板外的点击由遮罩吞掉，不穿透到底层按钮。
	accept_event()


# ── 构建 ─────────────────────────────────────────────

func _build() -> void:
	_panel = Panel.new()
	_panel.name = "HeldItemPanel"
	_panel.add_theme_stylebox_override("panel", UI.card(16))
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.position = PANEL_AREA.position
	_panel.size = PANEL_AREA.size
	add_child(_panel)

	_title_label = _label(_panel, "携带道具", Rect2(PAD, 8.0, 120.0, 34.0), UI.SIZE_M, UI.INK, true)
	_species_text = _label(_panel, "", Rect2(124.0, 8.0, 170.0, 34.0), UI.SIZE_S, UI.ACCENT, true)
	_current_label = _label(_panel, "当前　未携带", Rect2(296.0, 8.0, 300.0, 34.0), UI.SIZE_XS, UI.INK_SOFT)
	_close_button = _make_button(_panel, "ClosePicker", "关闭", Rect2(716.0, 10.0, 68.0, 30.0), &"secondary", UI.SIZE_XS)
	_close_button.pressed.connect(_cancel)

	_search_edit = LineEdit.new()
	_search_edit.name = "SearchEdit"
	_search_edit.placeholder_text = "搜索中英文名、ID、属性、状态或效果…"
	_search_edit.max_length = 40
	_search_edit.add_theme_font_override("font", PIXEL_FONT)
	_search_edit.add_theme_font_size_override("font_size", UI.SIZE_S)
	_search_edit.add_theme_color_override("font_color", UI.INK)
	_search_edit.add_theme_color_override("font_placeholder_color", UI.INK_FAINT)
	_search_edit.add_theme_color_override("caret_color", UI.ACCENT)
	_search_edit.add_theme_color_override("selection_color", UI.ACCENT_SOFT)
	_search_edit.add_theme_stylebox_override("normal", UI.sunken(10))
	_search_edit.add_theme_stylebox_override("focus", UI.box(UI.CARD, UI.ACCENT, 10, 2))
	_search_edit.add_theme_constant_override("minimum_character_width", 1)
	_place(_panel, _search_edit, Rect2(PAD, 54.0, 368.0, 34.0))
	_search_edit.text_changed.connect(_on_search_changed)
	_search_edit.text_submitted.connect(_on_search_submitted)
	_clear_button = _make_button(_panel, "ClearSearch", "清空搜索", Rect2(392.0, 54.0, 100.0, 34.0), &"secondary", UI.SIZE_XS)
	_clear_button.pressed.connect(_clear_filters)
	_search_edit.text_changed.connect(func(_text: String): _clear_button.disabled = _search_edit.text.is_empty())
	_clear_button.disabled = true

	_build_tabs()
	_build_grid()
	_build_detail()
	_build_footer()


func _build_tabs() -> void:
	var group := ButtonGroup.new()
	var counts := _category_counts()
	var x := PAD
	var row := 0
	var row_width := PANEL_SIZE.x - PAD
	for category: String in HeldItems.CATEGORY_ORDER:
		if not HeldItems.CATEGORY_LABELS.has(category):
			continue
		var caption := "%s %d" % [HeldItems.CATEGORY_LABELS[category], int(counts.get(category, 0))]
		var text_width := PIXEL_FONT.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.SIZE_XS).x
		var width := maxf(72.0, text_width + 24.0)
		if x + width > row_width and x > PAD:
			row += 1
			x = PAD
		var tab := Button.new()
		tab.name = "Tab_" + category
		tab.text = caption
		tab.toggle_mode = true
		tab.button_group = group
		tab.focus_mode = Control.FOCUS_ALL
		tab.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		UI.apply_tab(tab, UI.SIZE_XS, Vector2(10.0, 5.0), 10)
		_place(_panel, tab, Rect2(x, 98.0 + row * 30.0, width, 28.0))
		tab.pressed.connect(_select_category.bind(category))
		_tab_buttons[category] = tab
		x += width + 6.0
	_category_rows = row + 1
	if _tab_buttons.has("all"):
		(_tab_buttons["all"] as Button).set_pressed_no_signal(true)
	_build_berry_filters()


func _build_berry_filters() -> void:
	_berry_filter_row = Control.new()
	_berry_filter_row.name = "BerrySubcategoryFilters"
	_berry_filter_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var filter_y := 98.0 + _category_rows * 30.0
	_place(_panel, _berry_filter_row, Rect2(Vector2.ZERO, Vector2(PANEL_SIZE.x, 28.0)))
	_berry_filter_row.position.y = filter_y
	var counts := _berry_subcategory_counts()
	var caption := _label(_berry_filter_row, "树果筛选", Rect2(PAD, 0.0, 72.0, 28.0), UI.SIZE_XS, UI.INK_SOFT, true)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var group := ButtonGroup.new()
	var x := 94.0
	for subcategory: String in BERRY_SUBCATEGORIES:
		var label := String(BERRY_SUBCATEGORY_LABELS.get(subcategory, subcategory))
		var button_text := "%s %d" % [label, int(counts.get(subcategory, 0))]
		var text_width := PIXEL_FONT.get_string_size(button_text, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.SIZE_XS).x
		var width := maxf(58.0, text_width + 20.0)
		var button := Button.new()
		button.name = "BerryFilter_" + subcategory
		button.text = button_text
		button.toggle_mode = true
		button.button_group = group
		button.focus_mode = Control.FOCUS_ALL
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		UI.apply_tab(button, UI.SIZE_XS, Vector2(8.0, 4.0), 9)
		_place(_berry_filter_row, button, Rect2(x, 0.0, width, 28.0))
		button.pressed.connect(_select_berry_subcategory.bind(subcategory))
		_berry_filter_buttons[subcategory] = button
		x += width + 5.0
	if _berry_filter_buttons.has("all"):
		(_berry_filter_buttons["all"] as Button).set_pressed_no_signal(true)
	_berry_filter_row.visible = false
	_content_top = maxf(CONTENT_TOP, filter_y + 34.0)
	_content_height = CONTENT_BOTTOM - _content_top


func _build_grid() -> void:
	# 贴图必须在绘制回调外先载入；在 draw 里首次 load 的纹理会漏画当前帧。
	for item_id: String in HeldItems.all_ids():
		_icon_cache[item_id] = HeldItems.icon(item_id)
	_left_panel = Panel.new()
	_left_panel.name = "ItemGridPanel"
	_left_panel.add_theme_stylebox_override("panel", UI.sunken(10))
	_left_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_place(_panel, _left_panel, Rect2(PAD, _content_top, LEFT_WIDTH, _content_height))

	_scroll = ScrollContainer.new()
	_scroll.name = "ItemScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.follow_focus = true
	_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	_place(_left_panel, _scroll, Rect2(2.0, 2.0, LEFT_WIDTH - 4.0, _content_height - 4.0))

	_grid = Control.new()
	_grid.name = "ItemGrid"
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grid.size = Vector2(GRID_WIDTH, 10.0)
	_grid.custom_minimum_size = Vector2(GRID_WIDTH, 10.0)
	_scroll.add_child(_grid)

	_empty_box = Control.new()
	_empty_box.name = "EmptyState"
	_empty_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_left_panel, _empty_box, Rect2(Vector2.ZERO, Vector2(LEFT_WIDTH, _content_height)))
	_empty_label = _label(_empty_box, "没有找到匹配的携带道具", Rect2(0.0, 92.0, LEFT_WIDTH, 28.0),
		UI.SIZE_S, UI.INK_SOFT, true, HORIZONTAL_ALIGNMENT_CENTER)
	_empty_clear_button = _make_button(_empty_box, "EmptyClear", "清空筛选", Rect2((LEFT_WIDTH - 112.0) * 0.5, 132.0, 112.0, 36.0), &"secondary", UI.SIZE_XS)
	_empty_clear_button.pressed.connect(_clear_filters)
	_empty_box.visible = false


func _build_detail() -> void:
	_right_panel = Panel.new()
	_right_panel.name = "ItemDetailPanel"
	_right_panel.add_theme_stylebox_override("panel", UI.sunken(10))
	_right_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_panel, _right_panel, Rect2(RIGHT_X, _content_top, RIGHT_WIDTH, _content_height))

	_detail_icon = TextureRect.new()
	_detail_icon.name = "DetailIcon"
	_detail_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_detail_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_place(_right_panel, _detail_icon, Rect2(12.0, 6.0, DETAIL_ICON, DETAIL_ICON))

	_detail_name = _label(_right_panel, "未携带", Rect2(86.0, 17.0, RIGHT_WIDTH - 98.0, 26.0), UI.SIZE_S, UI.INK, true, HORIZONTAL_ALIGNMENT_CENTER)
	_detail_meta = _label(_right_panel, "", Rect2(86.0, 45.0, RIGHT_WIDTH - 98.0, 20.0), UI.SIZE_XS, UI.ACCENT, false, HORIZONTAL_ALIGNMENT_CENTER)
	_detail_desc = Label.new()
	_detail_desc.name = "DetailDescription"
	_detail_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_detail_desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_desc.clip_text = false
	_detail_desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_desc.add_theme_font_override("font", PIXEL_FONT)
	_detail_desc.add_theme_font_size_override("font_size", UI.SIZE_XS)
	_detail_desc.add_theme_color_override("font_color", UI.INK_SOFT)
	_detail_desc.add_theme_constant_override("line_spacing", 4)
	_place(_right_panel, _detail_desc, Rect2(12.0, 82.0, RIGHT_WIDTH - 24.0, 94.0))

	var rule := ColorRect.new()
	rule.color = UI.LINE
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_right_panel, rule, Rect2(12.0, 177.0, RIGHT_WIDTH - 24.0, 1.0))

	_equipped_label = _label(_right_panel, "已装备　未携带", Rect2(12.0, 180.0, RIGHT_WIDTH - 24.0, 20.0), UI.SIZE_XS, UI.INK_SOFT)
	_preview_label = _label(_right_panel, "预览中　未携带", Rect2(12.0, 200.0, RIGHT_WIDTH - 24.0, 20.0), UI.SIZE_XS, UI.ACCENT, true)
	_ability_hint = Label.new()
	_ability_hint.name = "AbilityHint"
	_ability_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_ability_hint.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_ability_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ability_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ability_hint.add_theme_font_override("font", PIXEL_FONT)
	_ability_hint.add_theme_font_size_override("font_size", UI.SIZE_XS)
	_ability_hint.add_theme_color_override("font_color", UI.WARN)
	_ability_hint.add_theme_constant_override("line_spacing", 4)
	_ability_hint.clip_text = false
	_place(_right_panel, _ability_hint, Rect2(12.0, 222.0, RIGHT_WIDTH - 24.0, maxf(42.0, _content_height - 226.0)))


func _build_footer() -> void:
	_unequip_button = _make_button(_panel, "UnequipButton", "不携带", Rect2(PAD, 464.0, 112.0, 40.0), &"secondary", UI.SIZE_S)
	_unequip_button.tooltip_text = "将预览设为空，再点“确认携带”卸下当前道具"
	_unequip_button.pressed.connect(_on_unequip_pressed)
	_cancel_button = _make_button(_panel, "CancelButton", "取消", Rect2(556.0, 464.0, 108.0, 40.0), &"secondary", UI.SIZE_S)
	_cancel_button.pressed.connect(_cancel)
	_confirm_button = _make_button(_panel, "ConfirmButton", "确认携带", Rect2(672.0, 464.0, 112.0, 40.0), &"primary", UI.SIZE_S)
	_confirm_button.pressed.connect(_confirm)


func _make_button(parent: Control, id: String, caption: String, area: Rect2,
		kind: StringName = &"secondary", size := UI.SIZE_XS) -> Button:
	var button := Button.new()
	button.name = id
	button.text = caption
	button.focus_mode = Control.FOCUS_ALL
	UI.apply_button(button, kind, size)
	_place(parent, button, area)
	return button


func _place(parent: Control, child: Control, area: Rect2) -> void:
	parent.add_child(child)
	child.position = area.position
	child.size = area.size


func _label(parent: Control, caption: String, area: Rect2, px: int, color := UI.INK,
		bold := false, alignment := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = caption
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.horizontal_alignment = alignment
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", PIXEL_FONT)
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", color)
	_place(parent, label, area)
	return label


# ── 打开与关闭 ───────────────────────────────────────

func open_for(target_holder: int, current_item: Variant, species_label: String, ability_id: int,
		context: Dictionary = {}) -> void:
	holder_id = target_holder
	_context = context.duplicate(true)
	_equipped_id = HeldItems.normalize_id(current_item)
	_preview_id = _equipped_id
	_category = "all"
	_berry_subcategory = "all"
	_query = ""
	_cursor_index = 0
	_species_label = species_label
	_ability_id = ability_id
	_active = true
	visible = true
	position = Vector2.ZERO
	size = Vector2(896.0, 640.0)
	_search_edit.set_block_signals(true)
	_search_edit.text = ""
	_search_edit.set_block_signals(false)
	_clear_button.disabled = true
	for category: String in _tab_buttons:
		(_tab_buttons[category] as Button).set_pressed_no_signal(category == "all")
	for subcategory: String in _berry_filter_buttons:
		(_berry_filter_buttons[subcategory] as Button).set_pressed_no_signal(subcategory == "all")
	_berry_filter_row.visible = false
	_species_text.text = _species_label
	_rebuild(true)
	_update_header()
	_update_detail()
	_focus_cell.call_deferred()


func _finish(committed: bool) -> void:
	if not _active and not visible:
		return
	_active = false
	visible = false
	if committed:
		confirmed.emit(holder_id, HeldItems.canonical_name(_preview_id))
	closed.emit()


func _cancel() -> void:
	_finish(false)


func _confirm() -> void:
	if not _active:
		return
	_finish(true)


func _on_unequip_pressed() -> void:
	_set_preview("")


func is_active() -> bool:
	return _active and visible


func preview_id() -> String:
	return _preview_id


func equipped_id() -> String:
	return _equipped_id


func filtered_ids() -> Array[String]:
	return _filtered.duplicate()


func current_category() -> String:
	return _category


func handle_input(event: InputEvent) -> bool:
	# 测试与上层可直接调用；返回 true 表示事件已消费。
	if not _active:
		return false
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return false
	if key.keycode == KEY_ESCAPE:
		if not key.echo:
			_cancel()
		return true
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		if key.echo:
			return true
		_activate_focused()
		return true
	if key.keycode in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
		if key.keycode in [KEY_LEFT, KEY_RIGHT] and _search_edit.has_focus():
			return false
		if key.echo:
			return true
		match key.keycode:
			KEY_LEFT: _move_cursor(-1, 0)
			KEY_RIGHT: _move_cursor(1, 0)
			KEY_UP: _move_cursor(0, -1)
			KEY_DOWN: _move_cursor(0, 1)
		return true
	return false


## Enter：条目上预览、确认/取消/不携带上提交，搜索框里预览当前焦点，分类标签上切换分类。
func _activate_focused() -> void:
	var focus := get_viewport().gui_get_focus_owner()
	if focus == _confirm_button:
		_confirm()
		return
	if focus == _cancel_button or focus == _close_button:
		_cancel()
		return
	if focus == _unequip_button:
		_on_unequip_pressed()
		return
	if focus == _search_edit:
		_on_search_submitted(_search_edit.text)
		return
	for category: String in _tab_buttons:
		if focus == _tab_buttons[category]:
			_select_category(category)
			return
	if _filtered.is_empty():
		return
	_cursor_index = clampi(_cursor_index, 0, _filtered.size() - 1)
	_set_preview(_filtered[_cursor_index])


func _input(event: InputEvent) -> void:
	if not _active or not visible:
		return
	if handle_input(event):
		get_viewport().set_input_as_handled()


# ── 筛选 ────────────────────────────────────────────

func _category_counts() -> Dictionary:
	var counts: Dictionary = {"all": 0}
	for category: String in HeldItems.CATEGORY_ORDER:
		counts[category] = 0
	for id in HeldItems.all_ids():
		var category := String(HeldItems.entry(id).get("category", ""))
		counts["all"] = int(counts.get("all", 0)) + 1
		counts[category] = int(counts.get(category, 0)) + 1
	return counts


func _berry_subcategory_counts() -> Dictionary:
	var counts: Dictionary = {}
	for subcategory: String in BERRY_SUBCATEGORIES:
		counts[subcategory] = 0
	for id in HeldItems.all_ids():
		var info := HeldItems.entry(id)
		if String(info.get("category", "")) != "berry":
			continue
		counts["all"] = int(counts.get("all", 0)) + 1
		var subcategory := _subcategory_for_entry(info)
		if counts.has(subcategory):
			counts[subcategory] = int(counts[subcategory]) + 1
	return counts


func _subcategory_for_entry(info: Dictionary) -> String:
	var declared := String(info.get("subcategory", ""))
	if BERRY_SUBCATEGORY_LABELS.has(declared) and declared != "all":
		return declared
	# Keep the UI usable while older registry entries are being migrated to the
	# explicit field. New catalog rows should always provide `subcategory`.
	var effect := String(info.get("effect", "")).to_lower()
	if effect.contains("status") or effect.contains("cure") or effect.contains("confusion"):
		return "status"
	if effect.contains("heal") or effect.contains("recovery"):
		return "recovery"
	if effect.contains("boost") or effect.contains("stage"):
		return "boost"
	if effect.contains("resist") or effect.contains("damage"):
		return "reduction"
	return ""


func _select_category(category: String) -> void:
	if not HeldItems.CATEGORY_LABELS.has(category):
		return
	_category = category
	_berry_subcategory = "all"
	for key: String in _tab_buttons:
		(_tab_buttons[key] as Button).set_pressed_no_signal(key == category)
	for subcategory: String in _berry_filter_buttons:
		(_berry_filter_buttons[subcategory] as Button).set_pressed_no_signal(subcategory == "all")
	_berry_filter_row.visible = category == "berry"
	_rebuild(false)


func _select_berry_subcategory(subcategory: String) -> void:
	if not BERRY_SUBCATEGORY_LABELS.has(subcategory):
		return
	_berry_subcategory = subcategory
	for key: String in _berry_filter_buttons:
		(_berry_filter_buttons[key] as Button).set_pressed_no_signal(key == subcategory)
	_rebuild(false)


func _on_search_changed(text: String) -> void:
	_query = text.strip_edges().replace("　", " ").replace("\t", " ").to_lower()
	_clear_button.disabled = text.is_empty()
	_rebuild(false)


func _on_search_submitted(_text: String) -> void:
	if _filtered.is_empty():
		return
	_cursor_index = clampi(_cursor_index, 0, _filtered.size() - 1)
	_preview_id = _filtered[_cursor_index]
	_refresh_preview_visuals()
	_focus_cell()


func _clear_filters() -> void:
	_search_edit.set_block_signals(true)
	_search_edit.text = ""
	_search_edit.set_block_signals(false)
	_clear_button.disabled = true
	_query = ""
	_category = "all"
	_berry_subcategory = "all"
	for category: String in _tab_buttons:
		(_tab_buttons[category] as Button).set_pressed_no_signal(category == "all")
	for subcategory: String in _berry_filter_buttons:
		(_berry_filter_buttons[subcategory] as Button).set_pressed_no_signal(subcategory == "all")
	_berry_filter_row.visible = false
	_rebuild(false)


func _rebuild(grab_focus: bool) -> void:
	var terms := PackedStringArray()
	if not _query.is_empty():
		terms = PackedStringArray(_query.split(" ", false))
	_filtered.clear()
	for id in HeldItems.all_ids():
		var info := HeldItems.entry(id)
		if _category != "all" and String(info.get("category", "")) != _category:
			continue
		if _category == "berry" and _berry_subcategory != "all" and _subcategory_for_entry(info) != _berry_subcategory:
			continue
		if not terms.is_empty() and not _matches_terms(id, terms):
			continue
		_filtered.append(id)
	_rebuild_grid()
	if _filtered.is_empty():
		_empty_box.visible = true
		_scroll.visible = false
		_empty_label.text = "没有找到匹配的携带道具"
		_cursor_index = 0
	else:
		_empty_box.visible = false
		_scroll.visible = true
		var found := _filtered.find(_preview_id)
		_cursor_index = clampi(found if found >= 0 else 0, 0, _filtered.size() - 1)
	if grab_focus:
		_focus_cell.call_deferred()


func _matches_terms(id: String, terms: PackedStringArray) -> bool:
	var info := HeldItems.entry(id)
	var hay_parts: Array[String] = []
	_append_search_value(info, hay_parts)
	var category := String(info.get("category", ""))
	if HeldItems.CATEGORY_LABELS.has(category):
		hay_parts.append(String(HeldItems.CATEGORY_LABELS[category]))
	if category == "berry":
		var subcategory := _subcategory_for_entry(info)
		hay_parts.append(String(BERRY_SUBCATEGORY_LABELS.get(subcategory, "")))
		hay_parts.append(String(BERRY_SEARCH_TERMS.get(subcategory, "")))
	var effect := String(info.get("effect", ""))
	var effect_aliases := _effect_search_terms(effect, info)
	if not effect_aliases.is_empty():
		hay_parts.append(effect_aliases)
	var hay := " ".join(hay_parts).to_lower()
	for term in terms:
		if not hay.contains(term):
			return false
	return true


func _append_search_value(value: Variant, parts: Array[String]) -> void:
	if value is Dictionary:
		var data: Dictionary = value
		for key in data:
			_append_search_value(str(key), parts)
			_append_search_value(data[key], parts)
		return
	if value is Array:
		var array_value: Array = value
		for item in array_value:
			_append_search_value(item, parts)
		return
	if value is PackedStringArray:
		var string_array: PackedStringArray = value
		for item in string_array:
			_append_search_value(item, parts)
		return
	if value == null:
		return
	var term := str(value).strip_edges().to_lower()
	if term.is_empty():
		return
	parts.append(term)
	if Roster.TYPE_NAMES.has(term):
		parts.append(String(Roster.TYPE_NAMES[term]))
	for element: String in Roster.TYPE_NAMES:
		if term == String(Roster.TYPE_NAMES[element]).to_lower():
			parts.append(element)
	if SEARCH_TRANSLATIONS.has(term):
		parts.append(String(SEARCH_TRANSLATIONS[term]))
	for english: String in SEARCH_TRANSLATIONS:
		if String(SEARCH_TRANSLATIONS[english]).to_lower().contains(term):
			parts.append(english)
	if term in Weather.LABELS:
		parts.append(String(Weather.LABELS[term]))


func _effect_search_terms(effect: String, info: Dictionary) -> String:
	var aliases := [
		"效果绝佳 克制", "属性威力", "招式威力", "精准 命中率", "天气持续",
		"状态解除 异常解除", "状态果", "回复 回复量", "减伤 抗性果", "升阶 能力提升",
		"进化条件 进化资格", "种族限定 形态限定", "声波招式 粉末招式", "命中失败",
	]
	var data := String(info.get("description", "")) + " " + str(info.get("params", {}))
	var extra := ""
	for alias: String in aliases:
		if data.contains(alias.split(" ")[0]):
			extra += " " + alias
	if effect == "weather_duration":
		var params: Dictionary = info.get("params", {})
		var kind := String(params.get("weather", ""))
		extra += " 天气 8回合 80秒 " + String(Weather.LABELS.get(kind, ""))
	if effect == "screen_duration":
		extra += " 反射壁 光墙 极光幕 屏障 墙壁 80秒"
	if effect == "expert_belt":
		extra += " 效果绝佳 效果拔群 克制 20%"
	if effect == "berry_heal":
		extra += " 回复 恢复 树果 消耗 半血 50% 25%"
	if effect == "accuracy":
		extra += " 命中 命中率 10%"
	return extra


func _rebuild_grid() -> void:
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	_grid_buttons.clear()
	var count := _filtered.size()
	var rows := ceili(float(count) / float(GRID_COLUMNS))
	var height: float = GRID_PAD * 2.0 + rows * (CELL_HEIGHT + CELL_GAP_Y) - (CELL_GAP_Y if rows > 0 else 0)
	_grid.custom_minimum_size = Vector2(GRID_WIDTH, maxf(height, 10.0))
	_grid.size = Vector2(GRID_WIDTH, maxf(height, 10.0))
	for index in count:
		var id := _filtered[index]
		var cell := Button.new()
		cell.name = "Item_" + id
		cell.focus_mode = Control.FOCUS_ALL
		cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		cell.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		cell.add_theme_stylebox_override("normal", UI.box(UI.CARD_SOFT, UI.CARD_SOFT, 8, 0))
		cell.add_theme_stylebox_override("hover", UI.box(UI.ACCENT_SOFT, UI.LINE, 8, 1))
		var selected := UI.box(UI.ACCENT_SOFT, UI.ACCENT, 8, 2)
		cell.add_theme_stylebox_override("pressed", selected)
		cell.add_theme_stylebox_override("hover_pressed", selected)
		cell.add_theme_stylebox_override("focus", UI.box(Color.TRANSPARENT, UI.ACCENT, 8, 2))
		cell.position = Vector2(GRID_PAD + (index % GRID_COLUMNS) * (CELL_WIDTH + CELL_GAP_X),
			GRID_PAD + (index / GRID_COLUMNS) * (CELL_HEIGHT + CELL_GAP_Y))
		cell.size = Vector2(CELL_WIDTH, CELL_HEIGHT)
		cell.draw.connect(_draw_cell.bind(cell, id))
		cell.pressed.connect(_select_preview.bind(id))
		cell.focus_entered.connect(_on_cell_focused.bind(index))
		cell.gui_input.connect(_on_cell_input)
		_grid.add_child(cell)
		_grid_buttons[id] = cell


func _draw_cell(cell: Button, id: String) -> void:
	var icon: Texture2D = _icon_cache.get(id)
	if icon != null:
		cell.draw_texture_rect(icon, Rect2(6.0, 5.0, 24.0, 24.0), false)
	var name_text := String(HeldItems.entry(id).get("name", id))
	cell.draw_string(PIXEL_FONT, Vector2(34.0, 22.0), name_text, HORIZONTAL_ALIGNMENT_LEFT, 94.0, UI.SIZE_XS, UI.INK)
	if id == _preview_id:
		cell.draw_rect(Rect2(0.0, 5.0, 3.0, cell.size.y - 10.0), UI.ACCENT, true)
	if id == _equipped_id:
		var cx := cell.size.x - 14.0
		var cy := cell.size.y * 0.5
		cell.draw_polyline(PackedVector2Array([
			Vector2(cx - 4.5, cy), Vector2(cx - 1.0, cy + 3.5), Vector2(cx + 5.0, cy - 4.0),
		]), UI.GO, 2.0, true)


func _on_cell_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	if mouse == null or not mouse.pressed:
		return
	if mouse.button_index == MOUSE_BUTTON_WHEEL_UP:
		_scroll.scroll_vertical = maxi(0, _scroll.scroll_vertical - 48)
		accept_event()
	elif mouse.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_scroll.scroll_vertical += 48
		accept_event()


func _on_cell_focused(index: int) -> void:
	if index >= 0 and index < _filtered.size():
		_cursor_index = index


func _focus_cell() -> void:
	if not _active or _filtered.is_empty():
		return
	_cursor_index = clampi(_cursor_index, 0, _filtered.size() - 1)
	var cell: Button = _grid_buttons.get(_filtered[_cursor_index])
	if cell != null and is_instance_valid(cell) and cell.is_inside_tree():
		cell.grab_focus()
		_scroll.ensure_control_visible(cell)


func _move_cursor(dx: int, dy: int) -> void:
	if _filtered.is_empty():
		return
	var next := clampi(_cursor_index + dx + dy * GRID_COLUMNS, 0, _filtered.size() - 1)
	_cursor_index = next
	_focus_cell()


func _select_preview(id: String) -> void:
	if not HeldItems.all_ids().has(id):
		return
	_set_preview(id)


func _set_preview(id: String) -> void:
	var next := HeldItems.normalize_id(id)
	if next == _preview_id:
		_update_detail()
		return
	_preview_id = next
	_refresh_preview_visuals()
	_update_detail()


func _refresh_preview_visuals() -> void:
	_update_header()
	for cell: Button in _grid_buttons.values():
		if is_instance_valid(cell):
			cell.queue_redraw()


func _update_header() -> void:
	var equipped_name := String(HeldItems.entry(_equipped_id).get("name", ""))
	_current_label.text = "当前　" + (equipped_name if not equipped_name.is_empty() else "未携带")
	var preview_name := String(HeldItems.entry(_preview_id).get("name", ""))
	_preview_label.text = "预览中　" + (preview_name if not preview_name.is_empty() else "未携带")


func _update_detail() -> void:
	var info := HeldItems.entry(_preview_id)
	var equipped_name := String(HeldItems.entry(_equipped_id).get("name", ""))
	_equipped_label.text = "已装备　" + (equipped_name if not equipped_name.is_empty() else "未携带")
	var preview_name := String(HeldItems.entry(_preview_id).get("name", ""))
	_preview_label.text = "预览中　" + (preview_name if not preview_name.is_empty() else "未携带")
	if info.is_empty():
		_detail_icon.texture = null
		_detail_name.text = "不携带"
		_detail_meta.text = "空手出战"
		_detail_desc.text = "不携带任何道具。点“确认携带”后该精灵将空手出战。"
	else:
		_detail_icon.texture = HeldItems.icon(_preview_id)
		_detail_name.text = String(info.name)
		var meta := String(info.category_label)
		var element := String(info.params.get("type", ""))
		if not element.is_empty():
			meta += "  " + String(Roster.TYPE_NAMES.get(element, element))
		elif String(info.effect) == "weather_duration":
			meta += "  " + String(Weather.LABELS.get(String(info.params.weather), ""))
		_detail_meta.text = meta
		_detail_desc.text = String(info.description)
	var hints: Array[String] = []
	if not info.is_empty():
		var species_rule: Variant = _species_constraint(info)
		var species_result: Dictionary = HeldItemRules.species_eligible({"species": _holder_species()}, info)
		var species_applicable := bool(species_result.get("eligible", true))
		if not species_applicable:
			var reason := String(species_result.get("reason", ""))
			if reason.is_empty():
				reason = _species_constraint_reason(info, species_rule)
			hints.append("当前持有者无法获得此加成：%s" % reason)
		if not Abilities.item_effects_enabled(_ability_id):
			if _ability_id == 103:
				hints.append("笨拙失效，仍可装备。")
			else:
				hints.append("特性「%s」使携带物效果失效。" % Abilities.label_for(_ability_id))
		elif species_applicable and bool(info.get("consumable", false)):
			hints.append("尚未触发，生效后消耗。")
	if _ability_id == 127:
		hints.append("紧张感：对手无法食用树果。")
	if not info.is_empty() and Abilities.item_effects_enabled(_ability_id):
		if _preview_id == "assaultvest":
			var holder_moves: Array = _context.get("moves", [])
			if not holder_moves.is_empty() and _all_status_moves(holder_moves):
				hints.append("全部配招为变化技，装备后只能挣扎。")
		elif _preview_id == "ejectbutton" or _preview_id == "ejectpack":
			var next_slot := _preview_next_slot()
			var party_ids: Array = _context.get("party_ids", [])
			if next_slot >= 0 and next_slot < party_ids.size():
				var next_name := String(Roster.get_species(int(party_ids[next_slot])).get("name", ""))
				hints.append("自动换人 → %s（跳过倒下者）" % next_name)
			else:
				hints.append("自动换人：无可用后备。")
		elif _preview_id == "redcard":
			hints.append("红牌：随机换下攻击者。")
	_ability_hint.text = "\n".join(hints)
	_ability_hint.visible = not hints.is_empty()


func _all_status_moves(moves: Array) -> bool:
	if moves.is_empty():
		return false
	for move: Variant in moves:
		if move is Dictionary and String((move as Dictionary).get("category", "")) != "status":
			return false
	return true


func _preview_next_slot() -> int:
	var party: Array = _context.get("party_ids", [])
	if party.size() <= 1:
		return -1
	var slot := int(_context.get("holder_slot", -1))
	if slot < 0 or slot >= party.size():
		return -1
	return (slot + 1) % party.size()


func _holder_species() -> Dictionary:
	return Roster.get_species(holder_id)


func _species_constraint(info: Dictionary) -> Variant:
	var constraint: Variant = info.get("species", null)
	if not _constraint_is_empty(constraint):
		return constraint
	var params: Dictionary = info.get("params", {})
	for key: String in ["species", "eligible_species", "species_ids", "species_names", "eligible_species_ids", "forms", "form"]:
		constraint = params.get(key, null)
		if not _constraint_is_empty(constraint):
			return constraint
	for key: String in ["eligible_species", "species_ids", "species_names", "forms", "form"]:
		constraint = info.get(key, null)
		if not _constraint_is_empty(constraint):
			return constraint
	return null


func _constraint_is_empty(value: Variant) -> bool:
	if value == null:
		return true
	if value is String or value is StringName:
		return str(value).strip_edges().is_empty()
	if value is Array:
		var array_value: Array = value
		return array_value.is_empty()
	if value is PackedStringArray:
		var string_array: PackedStringArray = value
		return string_array.is_empty()
	if value is Dictionary:
		return value.is_empty()
	return false


func _species_constraint_reason(info: Dictionary, constraint: Variant) -> String:
	var params: Dictionary = info.get("params", {})
	if constraint is Dictionary:
		var rule: Dictionary = constraint
		var rule_reason := String(rule.get("reason", rule.get("description", ""))).strip_edges()
		if not rule_reason.is_empty():
			return rule_reason
	for key: String in ["species_reason", "applicability_reason", "restriction_reason"]:
		var reason := String(info.get(key, params.get(key, ""))).strip_edges()
		if not reason.is_empty():
			return reason
	if String(info.get("effect", "")) == "eviolite":
		return "进化奇石只适用于仍有后续进化形态的种族或形态。"
	var names: Array[String] = []
	_collect_species_names(constraint, names)
	if not names.is_empty() and names.size() <= 5:
		return "该道具仅适用于%s。" % "、".join(names)
	return "该道具仅适用于指定种族或形态。"


func _collect_species_names(value: Variant, names: Array[String]) -> void:
	if value is Array:
		var array_value: Array = value
		for child in array_value:
			_collect_species_names(child, names)
		return
	if value is PackedStringArray:
		var string_array: PackedStringArray = value
		for child in string_array:
			_collect_species_names(child, names)
		return
	if value is Dictionary:
		var rule: Dictionary = value
		var has_identity := false
		if rule.has("name"):
			names.append(String(rule.name))
			has_identity = true
		elif rule.has("id") or rule.has("species_id") or rule.has("playtest_id") or rule.has("dex"):
			var species_id := int(rule.get("id", rule.get("species_id", rule.get("playtest_id", rule.get("dex", 0)))))
			var species := Roster.get_species(species_id)
			if not species.is_empty():
				names.append(String(species.get("name", str(species_id))))
			has_identity = true
		if has_identity:
			return
		for key: String in ["any_of", "species", "ids", "species_ids", "forms"]:
			if rule.has(key):
				_collect_species_names(rule[key], names)
		return
	if value is int or value is float:
		var species := Roster.get_species(int(value))
		if not species.is_empty():
			names.append(String(species.get("name", str(int(value)))))
		return
	var text := str(value).strip_edges()
	if text.is_valid_int():
		_collect_species_names(int(text), names)
	elif not text.is_empty() and not names.has(text):
		names.append(text)

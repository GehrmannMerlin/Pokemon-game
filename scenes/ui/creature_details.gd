extends "res://scenes/ui/arena_menu.gd"
## 可复用精灵详情组件。队伍、图鉴和选人界面可以传入各自的资料并处理返回。
##
## present() 接收 species、portrait、level、stats（HP/物攻/物防/特攻/特防/速度）、
## moves（按槽位排列的招式字典），以及可选的 ability、ability_detail、
## trainer_name、trainer_id、nature_id、first_encounter、experience、slot_keys。
## first_encounter 为精灵个体的初遇记录，资料页显示其中的 level 和 place。
## experience 包含 total、remaining 和 fraction。
## 实例进入场景树后调用 present()。底部操作由调用方可选注入。
##
## 版面：页眉给名字与三个标签页，左侧只放立绘与身份，右侧放当前标签页的内容。
## 名字只在页眉出现一次，左侧不再重复。

signal back_requested

const TRAINING = preload("res://scripts/training_stats.gd")
const CATEGORY_NAMES := {"physical": "物理", "special": "特殊", "status": "变化"}
const SLOT_NUMBERS := ["1", "2", "3", "4"]
const TAB_NAMES := ["资料", "能力", "招式"]
const MEMO_HIGHLIGHT := Color("#c2410c")
const MEMO_EFFECT := Color("#b45309")
const STAT_UP := Color("#15803d")
const STAT_DOWN := Color("#b91c1c")

var _profile: Dictionary
var _page: int = 0
var _move_index: int = 0
var _page_dots: Array[Button] = []
var _move_buttons: Array[Button] = []
var _title: Label
var _page_body: Panel
var _move_body: Panel
var _footer_action: Button
var _identity: Panel
var _identity_types: Control


func _ready() -> void:
	super._ready()
	_title = _label(canvas, "", Rect2(MARGIN_X - 2.0, HEADER_TITLE_Y, 480, 44), UI.SIZE_XL, INK, true)
	_label(canvas, "精灵详情", Rect2(MARGIN_X, HEADER_KICKER_Y, 420, 18), UI.SIZE_XS, ACCENT, true)
	_fill(canvas, Rect2(MARGIN_X, HEADER_RULE_Y, CANVAS_SIZE.x - MARGIN_X * 2.0, 2.0), UI.LINE, 1)
	_fill(canvas, Rect2(MARGIN_X, HEADER_RULE_Y - 1.0, 64.0, 4.0), ACCENT, 2)
	_build_tabs()
	_footer_rule()
	_button(canvas, "BackToSelection", "返回 · Esc", Rect2(MARGIN_X, 556, 132, 44),
		_request_back, &"secondary", UI.SIZE_XS)
	_hints(canvas, ["Q / E", "切换栏目", "↑ ↓", "查看招式详情"], Rect2(184, FOOTER_Y, 420, 28))


func _build_tabs() -> void:
	var group := ButtonGroup.new()
	for index in TAB_NAMES.size():
		var tab := Button.new()
		tab.name = "PageIndicator%d" % (index + 1)
		tab.text = TAB_NAMES[index]
		tab.toggle_mode = true
		tab.button_group = group
		tab.focus_mode = Control.FOCUS_NONE
		UI.apply_tab(tab, UI.SIZE_S, Vector2(10, 6), 12)
		_place(canvas, tab, Rect2(556.0 + index * 102.0, 30.0, 96.0, 40.0))
		tab.pressed.connect(_show_page.bind(index))
		_page_dots.append(tab)


func present(profile: Dictionary, action_caption := "", action := Callable()) -> void:
	_profile = profile
	_page = 0
	_move_index = 0
	if is_instance_valid(_identity):
		canvas.remove_child(_identity)
		_identity.queue_free()
	if is_instance_valid(_footer_action):
		canvas.remove_child(_footer_action)
		_footer_action.queue_free()
		_footer_action = null
	_title.text = profile.species.name
	_build_identity()
	_show_page(0)
	if not action_caption.is_empty() and action.is_valid():
		_footer_action = _button(canvas, "FooterAction", action_caption, Rect2(700, 556, 160, 44),
			func():
				Sfx.play(self, Sfx.CONFIRM, -11.0)
				action.call(), &"primary", UI.SIZE_S)


## 返回上一层：原作退出当前界面播 SE_EXIT。
func _request_back() -> void:
	Sfx.play(self, Sfx.EXIT)
	back_requested.emit()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not is_visible_in_tree() or _profile.is_empty() or key == null or not key.pressed:
		return
	match key.keycode:
		KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			if not key.echo:
				_request_back()
		KEY_Q, KEY_E:
			get_viewport().set_input_as_handled()
			if not key.echo:
				_show_page(posmod(_page + (-1 if key.keycode == KEY_Q else 1), _page_dots.size()))
		KEY_UP, KEY_DOWN:
			if _page == 2 and not _move_buttons.is_empty():
				get_viewport().set_input_as_handled()
				_show_move(clampi(_move_index + (-1 if key.keycode == KEY_UP else 1), 0, _move_buttons.size() - 1))


# ── 左侧身份卡 ───────────────────────────────────────

func _build_identity() -> void:
	var species: Dictionary = _profile.species
	_identity = _card(canvas, Rect2(36, CONTENT_TOP, 292, 424))
	_identity.name = "Identity"
	var tint := TYPE_ART.color(species.types[0])
	var plate := _fill(_identity, Rect2(16, 16, 260, 292), tint.lightened(0.74), 14)
	_texture(plate, _profile.get("portrait"), Rect2(14, 12, 232, 268), true)
	_label(_identity, "#%04d" % species.id, Rect2(20, 320, 120, 28), UI.SIZE_M, INK, true)
	_label(_identity, "Lv. %d" % _profile.level, Rect2(152, 320, 120, 28), UI.SIZE_M, INK, true,
		HORIZONTAL_ALIGNMENT_RIGHT)
	_fill(_identity, Rect2(20, 356, 252, 2), UI.LINE, 1)
	_identity_types = Control.new()
	_identity_types.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_identity, _identity_types, Rect2(20, 372, 252, 24))
	_type_badges(_identity_types, species.types, Vector2.ZERO, 24.0)


# ── 右侧内容区 ───────────────────────────────────────

func _show_page(index: int) -> void:
	if _profile.is_empty():
		return
	var changed := index != _page
	var focus_on_tab := get_viewport().gui_get_focus_owner() in _page_dots
	_page = index
	_page_dots[index].button_pressed = true
	if focus_on_tab:
		_focus(_page_dots[index])
	if changed:
		# 原作图鉴切换栏目 / 翻页播 SE_DEX_PAGE（pokedex.c）。
		Sfx.play(self, Sfx.DEX_PAGE)
	if is_instance_valid(_page_body):
		canvas.remove_child(_page_body)
		_page_body.queue_free()
	_page_body = _card(canvas, Rect2(348, CONTENT_TOP, 512, 424))
	_page_body.name = "PageBody"
	match index:
		0: _build_profile()
		1: _build_stats()
		2: _build_moves()


func _section(caption: String, top: float) -> void:
	_label(_page_body, caption, Rect2(18, top, 476, 26), UI.SIZE_S, ACCENT, true)
	_fill(_page_body, Rect2(18, top + 28.0, 476.0, 2.0), UI.LINE, 1)


func _build_profile() -> void:
	var species: Dictionary = _profile.species
	_section("资料", 12.0)
	var info := _slot(_page_body, Rect2(16, 46, 480, 52), 12)
	_label(info, "训练师", Rect2(16, 12, 76, 28), UI.SIZE_XS, MUTED)
	_label(info, _profile.get("trainer_name", "未登记"), Rect2(96, 10, 250, 32), UI.SIZE_M, INK, true)
	var trainer_id: String = _profile.get("trainer_id", "")
	if not trainer_id.is_empty():
		_label(info, "ID " + trainer_id, Rect2(350, 12, 114, 28), UI.SIZE_XS, MUTED, false,
			HORIZONTAL_ALIGNMENT_RIGHT)

	_section("特性", 128.0)
	var ability := _slot(_page_body, Rect2(16, 162, 480, 104), 12)
	var ability_name := _label(ability, _profile.get("ability", species.get("ability", "—")),
		Rect2(16, 10, 270, 30), UI.SIZE_M, INK, true)
	var effect := _paragraph(ability, _profile.get("ability_detail", ""), Rect2(16, 46, 448, 50),
		UI.SIZE_XS, INK_SOFT)
	_add_ability_picker(ability, ability_name, effect)

	_section("训练师笔记", 276.0)
	var notes := _slot(_page_body, Rect2(16, 310, 480, 98), 12)
	_build_trainer_memo(notes)


func _add_ability_picker(row: Panel, ability_name: Label, effect: Label) -> void:
	var choices: Array = _profile.get("ability_choices", [])
	if choices.size() < 2:
		return
	var picker := OptionButton.new()
	picker.name = "AbilityPicker"
	picker.focus_mode = Control.FOCUS_NONE
	UI.apply_button(picker, &"secondary", UI.SIZE_S, Vector2(12, 4), 10)
	picker.add_theme_icon_override("arrow", UI.caret_icon(UI.INK_SOFT, 12))
	picker.add_theme_constant_override("arrow_margin", 10)
	picker.add_theme_constant_override("h_separation", 8)
	var popup := picker.get_popup()
	popup.add_theme_font_override("font", PIXEL_FONT)
	popup.add_theme_font_size_override("font_size", UI.SIZE_S)
	popup.add_theme_color_override("font_color", INK)
	popup.add_theme_color_override("font_hover_color", INK)
	popup.add_theme_color_override("font_separator_color", LINE)
	popup.add_theme_stylebox_override("panel", UI.card(12))
	popup.add_theme_stylebox_override("hover", UI.box(UI.ACCENT_SOFT, UI.ACCENT_SOFT, 8, 0))
	_place(row, picker, Rect2(292, 6, 172, 36))
	for choice: Dictionary in choices:
		var suffix := "（隐藏）" if choice.hidden else ""
		picker.add_item(str(choice.name) + suffix)
		if choice.id == _profile.get("ability_id"):
			picker.select(picker.item_count - 1)
	picker.item_selected.connect(func(index: int) -> void:
		Sfx.play(self, Sfx.CONFIRM, -12.0)
		var choice: Dictionary = choices[index]
		_profile["ability"] = choice.name
		_profile["ability_detail"] = choice.detail
		_profile["ability_id"] = choice.id
		ability_name.text = choice.name
		effect.text = choice.detail
		var on_selected: Callable = _profile.get("select_ability", Callable())
		if on_selected.is_valid():
			on_selected.call(int(choice.id)))


func _build_trainer_memo(notes: Panel) -> void:
	var memo := RichTextLabel.new()
	memo.name = "TrainerMemo"
	memo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	memo.scroll_active = false
	memo.add_theme_font_override("normal_font", PIXEL_FONT)
	memo.add_theme_font_size_override("normal_font_size", UI.SIZE_S)
	memo.add_theme_color_override("default_color", INK)
	memo.add_theme_constant_override("line_separation", 8)
	_place(notes, memo, Rect2(16, 14, 448, 72))

	var nature: StringName = _profile.get("nature_id", &"")
	memo.add_text("性格 ")
	if nature.is_empty():
		memo.add_text(_profile.get("nature", "未记录"))
	else:
		_memo_highlight(memo, TRAINING.nature_name(nature), MEMO_HIGHLIGHT)
		_memo_highlight(memo, "（%s）" % TRAINING.nature_summary(nature), MEMO_EFFECT)
	memo.newline()
	var encounter: Dictionary = _profile.get("first_encounter", {})
	var level := int(encounter.get("level", 0))
	var place: String = encounter.get("place", "")
	if level >= 1 and level <= 100 and not place.is_empty():
		var line := "Lv. %d 在%s相遇。" % [level, place]
		if PIXEL_FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.SIZE_S).x > memo.size.x:
			notes.size.y += 22
			memo.size.y += 22
		memo.add_text("Lv. ")
		_memo_highlight(memo, str(level), MEMO_HIGHLIGHT)
		memo.add_text(" 在")
		_memo_highlight(memo, place, MEMO_HIGHLIGHT)
		memo.add_text("相遇。")
	else:
		memo.add_text(_profile.get("encounter", _profile.get("trainer_note", "暂无相遇记录")))


func _memo_highlight(memo: RichTextLabel, caption: String, color: Color) -> void:
	memo.push_color(color)
	memo.add_text(caption)
	memo.pop()


func _build_stats() -> void:
	_section("能力值", 12.0)
	var stats: Array = _profile.get("stats", [])
	var nature: StringName = _profile.get("nature_id", TRAINING.DEFAULT_NATURE)
	for index in mini(stats.size(), TRAINING.STAT_NAMES.size()):
		var column := 0 if index < 3 else 1
		var row_index := index % 3
		var row := _slot(_page_body, Rect2(16 + column * 244, 46 + row_index * 60, 236, 52), 12)
		var modifier := TRAINING.nature_percent(nature, index)
		var stat_name: String = TRAINING.STAT_NAMES[index]
		var stat_color := MUTED
		if modifier > TRAINING.NEUTRAL:
			stat_name += " ↑"
			stat_color = STAT_UP
		elif modifier < TRAINING.NEUTRAL:
			stat_name += " ↓"
			stat_color = STAT_DOWN
		_label(row, stat_name, Rect2(14, 6, 130, 22), UI.SIZE_XS, stat_color)
		_label(row, str(stats[index]), Rect2(140, 4, 82, 26), UI.SIZE_M, INK, true,
			HORIZONTAL_ALIGNMENT_RIGHT)
		_bar(row, Rect2(14, 34, 208, 6), float(stats[index]) / 600.0, UI.GO)

	_section("等级进度", 234.0)
	var exp: Dictionary = _profile.get("experience", {})
	var card := _slot(_page_body, Rect2(16, 268, 480, 96), 12)
	if exp.is_empty():
		_label(card, "暂无经验记录", Rect2(16, 12, 448, 24), UI.SIZE_XS, MUTED)
		return
	_label(card, "累计 %s EXP" % _number(exp.total), Rect2(16, 12, 260, 26), UI.SIZE_S, INK, true)
	var progress := "已达满级" if _profile.level >= 100 else "距下一级 %s EXP" % _number(exp.remaining)
	_label(card, progress, Rect2(280, 12, 184, 26), UI.SIZE_XS, MUTED, false, HORIZONTAL_ALIGNMENT_RIGHT)
	_bar(card, Rect2(16, 54, 448, 8), exp.fraction, UI.ACCENT)


func _number(value: int) -> String:
	var digits := str(value)
	for index in range(digits.length() - 3, 0, -3):
		digits = digits.insert(index, ",")
	return digits


func _build_moves() -> void:
	_move_buttons.clear()
	_move_body = null
	_section("出战招式", 12.0)
	var moves: Array = _profile.get("moves", [])
	var keys: Array = _profile.get("slot_keys", SLOT_NUMBERS)
	var slots := ButtonGroup.new()
	for index in mini(moves.size(), SLOT_NUMBERS.size()):
		var move: Dictionary = moves[index]
		var row := Button.new()
		row.name = "Move%d" % (index + 1)
		row.toggle_mode = true
		row.button_group = slots
		row.focus_mode = Control.FOCUS_NONE
		UI.apply_row_toggle(row, UI.SIZE_S, Vector2(10, 4), 12)
		_place(_page_body, row, Rect2(16, 46 + 42 * index, 480, 38))
		var key: String = keys[index] if index < keys.size() else SLOT_NUMBERS[index]
		var key_chip := _fill(row, Rect2(8, 7, 30, 24), UI.ACCENT_SOFT, 8)
		_label(key_chip, key, Rect2(Vector2.ZERO, Vector2(30, 24)), UI.SIZE_XS, ACCENT, true,
			HORIZONTAL_ALIGNMENT_CENTER)
		var badge := TYPE_ART.badge_size(18)
		_texture(row, TYPE_ART.badge(move.type), Rect2(Vector2(46, 10), badge))
		_label(row, move.name, Rect2(46 + badge.x + 10.0, 0, 220, 38), UI.SIZE_S, INK, true)
		_label(row, CATEGORY_NAMES.get(move.category, "—"), Rect2(340, 0, 124, 38), UI.SIZE_XS, MUTED,
			false, HORIZONTAL_ALIGNMENT_RIGHT)
		row.pressed.connect(_show_move.bind(index))
		_move_buttons.append(row)
	if _move_buttons.is_empty():
		_label(_page_body, "暂无出战招式", Rect2(16, 46, 480, 40), UI.SIZE_S, MUTED)
		return
	_show_move(clampi(_move_index, 0, _move_buttons.size() - 1))


func _show_move(index: int) -> void:
	var changed := index != _move_index
	_move_index = index
	var focus_on_move := get_viewport().gui_get_focus_owner() in _move_buttons
	_move_buttons[index].button_pressed = true
	if focus_on_move:
		_focus(_move_buttons[index])
	if changed:
		# 原作图鉴列表滚动播 SE_DEX_SCROLL（pokedex.c）。
		Sfx.play(self, Sfx.DEX_SCROLL)
	if is_instance_valid(_move_body):
		_page_body.remove_child(_move_body)
		_move_body.queue_free()
	_move_body = _slot(_page_body, Rect2(16, 222, 480, 186), 12)
	var move: Dictionary = _profile.moves[index]
	var accuracy := "必中" if move.get("always_hits", false) else ("%s%%" % move.accuracy if move.accuracy > 0 else "—")
	_move_metric("威力", str(move.power) if move.category != "status" else "—", 16)
	_move_metric("命中率", accuracy, 134)
	_move_metric("耗体", str(move.get("stamina", "—")), 252)
	_move_metric("基础 PP", str(move.get("pp", "—")), 370)
	var summary := _paragraph(_move_body, move.get("detail", ""), Rect2(16, 64, 448, 56), UI.SIZE_XS, INK)
	_fill(_move_body, Rect2(16, 128, 448, 2), UI.LINE, 1)
	_label(_move_body, "习得方式", Rect2(16, 140, 100, 26), UI.SIZE_XS, MUTED)
	_label(_move_body, move.get("learn", "—"), Rect2(118, 140, 346, 26), UI.SIZE_XS, INK)


func _move_metric(caption: String, value: String, x: int) -> void:
	_label(_move_body, caption, Rect2(x, 12, 110, 20), UI.SIZE_XS, MUTED)
	_label(_move_body, value, Rect2(x, 32, 110, 28), UI.SIZE_M, INK, true)

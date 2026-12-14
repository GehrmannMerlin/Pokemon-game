extends "res://scenes/ui/arena_menu.gd"
## 故事开场：主菜单 → 小田卷博士的欢迎词 → 选主角 → 起名并确认。
##
## 名字确认与"进入未白镇"合并在同一页：输入框下方直接展开确认条，
## 不再多开一页重复显示同一张立绘和同一个名字。

signal story_started(hero_id: StringName, trainer_name: String)
signal battle_requested

enum Stage { HOME, INTRO, HERO, NAME }

const PORTRAITS := preload("res://assets/ui/portraits/story-opening.png")
const MAP := preload("res://assets/maps/emerald/previews/littleroot_sample.png")
const KICKER := "丰缘对战 · 试玩版"
const INTRO := [
	"欢迎来到未白镇。我是小田卷，在镇东的研究所工作。这里的来信，多半是镇民在路上遇见的有趣故事。",
	"有人在院子里第一次遇见伙伴，也有人每天从同一条路出发，却总能发现点新东西。你在丰缘的故事，就从这里开始。",
	"研究所的门白天一直开着。等你安顿下来，可以来和我聊聊。出门之前，先告诉我该怎么称呼你吧。",
]
const HERO_NAMES := ["男主角", "女主角"]

var _stage := Stage.HOME
var _page := 0
var _hero := 0
var _trainer_name := ""
var _content: Control
var _hero_buttons: Array[Button] = []
var _name_field: LineEdit
var _confirm_name: Button
var _confirm_strip: Control
var _confirm_caption: Label
var _enter_town: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	super._ready()
	_show(Stage.HOME)


func _show(stage: Stage) -> void:
	_stage = stage
	if is_instance_valid(_content):
		canvas.remove_child(_content)
		_content.queue_free()
	_content = Control.new()
	_content.name = "Stage"
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(canvas, _content, Rect2(Vector2.ZERO, CANVAS_SIZE))
	match stage:
		Stage.HOME: _build_home()
		Stage.INTRO: _build_intro()
		Stage.HERO: _build_hero_selection()
		Stage.NAME: _build_name_entry()


# ── 主菜单 ───────────────────────────────────────────

func _build_home() -> void:
	_header(KICKER, "从未白镇出发", _content)
	var left := _card(_content, Rect2(36, CONTENT_TOP, 356, 424))
	_label(left, "冒险的起点", Rect2(24, 24, 308, 34), UI.SIZE_L, INK, true)
	_paragraph(left, "先到未白镇报到，再决定今天要往哪里走。", Rect2(24, 70, 308, 60), UI.SIZE_S)
	_fill(left, Rect2(24, 142, 308, 2), UI.LINE, 1)
	var rows := [
		["故事开场", "未白镇与镇郊"],
		["精灵图鉴", "326 只精灵的完整资料"],
		["即时对战", "训练道馆与暮影古堡"],
	]
	for index in rows.size():
		var top := 158.0 + index * 36.0
		_fill(left, Rect2(26, top + 10.0, 8, 8), UI.ACCENT, 4)
		_label(left, rows[index][0], Rect2(44, top, 96, 28), UI.SIZE_S, INK, true)
		_label(left, rows[index][1], Rect2(140, top, 192, 28), UI.SIZE_XS, MUTED)
	var start := _button(left, "NewGame", "开始新游戏", Rect2(24, 286, 308, 54), _begin_intro,
		&"primary", UI.SIZE_M)
	_button(left, "BattlePlaytest", "对战试玩", Rect2(24, 352, 308, 46),
		func(): battle_requested.emit(), &"secondary", UI.SIZE_S)

	var right := _card(_content, Rect2(416, CONTENT_TOP, 444, 424))
	_slot(right, Rect2(16, 16, 412, 276), 12)
	_texture(right, MAP, Rect2(24, 24, 396, 260))
	_label(right, "未白镇", Rect2(20, 306, 200, 30), UI.SIZE_M, INK, true)
	_label(right, "你的冒险从这里开始", Rect2(20, 340, 404, 22), UI.SIZE_XS, MUTED)
	_chip(right, "试玩版", Rect2(344, 310, 84, 24), UI.ACCENT_SOFT, ACCENT)

	_footer_rule(_content)
	_hints(_content, ["Enter", "开始新游戏"], Rect2(MARGIN_X, FOOTER_Y, 500, 28))
	_focus(start)


# ── 欢迎词 ───────────────────────────────────────────

func _begin_intro() -> void:
	_page = 0
	_hero = 0
	_trainer_name = ""
	_show(Stage.INTRO)


func _build_intro() -> void:
	_header(KICKER, "小田卷博士", _content)
	var left := _card(_content, Rect2(36, CONTENT_TOP, 290, 424))
	_slot(left, Rect2(16, 16, 258, 392), 12)
	_portrait(left, 0, Rect2(26, 30, 238, 357))

	var right := _card(_content, Rect2(346, CONTENT_TOP, 514, 424))
	_label(right, "小田卷博士", Rect2(26, 24, 462, 34), UI.SIZE_L, ACCENT, true)
	# 先量出换行后的实际高度，再把段落放进 210 高的留白里居中，避免依赖标签的垂直对齐。
	var copy: String = INTRO[_page]
	var measured := PIXEL_FONT.get_multiline_string_size(copy, HORIZONTAL_ALIGNMENT_LEFT, 462.0, UI.SIZE_M)
	var top := 70.0 + maxf(0.0, (210.0 - measured.y) * 0.5)
	_paragraph(right, copy, Rect2(26, top, 462, 210.0 - (top - 70.0)), UI.SIZE_M, INK)
	for index in INTRO.size():
		var active := index == _page
		_fill(right, Rect2(26 + index * 22, 296, 16, 6),
			ACCENT if active else UI.LINE_STRONG, 3)
	_label(right, "第 %d / %d 页" % [_page + 1, INTRO.size()], Rect2(26, 308, 200, 20),
		UI.SIZE_XS, MUTED)
	_button(right, "Back", "返回", Rect2(26, 350, 124, 48), _back, &"secondary", UI.SIZE_S)
	var caption := "继续" if _page < INTRO.size() - 1 else "选择主角"
	var next := _button(right, "ContinueIntro", caption, Rect2(348, 350, 140, 48),
		_next_intro_page, &"primary", UI.SIZE_S)
	_footer_rule(_content)
	_hints(_content, ["Enter", "继续", "Esc", "返回"], Rect2(MARGIN_X, FOOTER_Y, 500, 28))
	_focus(next)


func _next_intro_page() -> void:
	if _page < INTRO.size() - 1:
		_page += 1
		_show(Stage.INTRO)
	else:
		_show(Stage.HERO)


# ── 选主角 ───────────────────────────────────────────

func _build_hero_selection() -> void:
	_header(KICKER, "选择主角", _content)
	_hero_buttons.clear()
	var group := ButtonGroup.new()
	for index in 2:
		var area := Rect2(172 + 296 * index, CONTENT_TOP, 256, 386)
		var button := Button.new()
		button.name = "Male" if index == 0 else "Female"
		button.toggle_mode = true
		button.button_group = group
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.focus_mode = Control.FOCUS_NONE
		for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		_place(_content, button, area)
		button.pressed.connect(_select_hero.bind(index))
		_hero_buttons.append(button)
		var card := _card(button, Rect2(Vector2.ZERO, area.size))
		var plate := _slot(card, Rect2(16, 16, 224, 300), 12)
		_portrait(plate, index + 1, Rect2(18, 20, 188, 262))
		_label(card, HERO_NAMES[index], Rect2(0, 328, area.size.x, 36), UI.SIZE_L, INK, true,
			HORIZONTAL_ALIGNMENT_CENTER)
	_select_hero(_hero)
	_button(_content, "Back", "返回", Rect2(172, 500, 124, 44), _back, &"secondary", UI.SIZE_S)
	var next := _button(_content, "ChooseHero", "继续", Rect2(578, 500, 146, 44),
		func(): _show(Stage.NAME), &"primary", UI.SIZE_S)
	_label(_content, "← / →  切换主角", Rect2(300, 500, 296, 44), UI.SIZE_XS, MUTED, false,
		HORIZONTAL_ALIGNMENT_CENTER)
	_footer_rule(_content)
	_hints(_content, ["← →", "切换主角", "Enter", "继续", "Esc", "返回"],
		Rect2(MARGIN_X, FOOTER_Y, 600, 28))
	_focus(next)


func _select_hero(index: int) -> void:
	_hero = index
	for order in _hero_buttons.size():
		var card: Panel = _hero_buttons[order].get_child(0)
		card.add_theme_stylebox_override("panel", _selected_card_style() if order == index else UI.card())


func _selected_card_style() -> StyleBoxFlat:
	var style := UI.card(16, UI.CARD, ACCENT, 14)
	style.set_border_width_all(3)
	return style


# ── 起名并确认 ───────────────────────────────────────

func _build_name_entry() -> void:
	_header(KICKER, "你叫什么名字？", _content)
	var left := _card(_content, Rect2(36, CONTENT_TOP, 290, 424))
	_slot(left, Rect2(16, 16, 258, 392), 12)
	_portrait(left, _hero + 1, Rect2(26, 30, 238, 357))

	var right := _card(_content, Rect2(346, CONTENT_TOP, 514, 424))
	_label(right, "训练家名字", Rect2(26, 24, 462, 30), UI.SIZE_M, ACCENT, true)
	_name_field = LineEdit.new()
	_name_field.name = "NameInput"
	_name_field.placeholder_text = "输入名字"
	_name_field.max_length = 12
	_name_field.text = _trainer_name
	_name_field.add_theme_font_override("font", PIXEL_FONT)
	_name_field.add_theme_font_size_override("font_size", UI.SIZE_M)
	_name_field.add_theme_color_override("font_color", INK)
	_name_field.add_theme_color_override("font_uneditable_color", INK)
	_name_field.add_theme_color_override("font_placeholder_color", UI.INK_FAINT)
	_name_field.add_theme_color_override("caret_color", ACCENT)
	var field := UI.sunken(10, UI.CARD_SOFT, UI.LINE_STRONG)
	field.content_margin_left = 14.0
	field.content_margin_right = 14.0
	_name_field.add_theme_stylebox_override("normal", field)
	_name_field.add_theme_stylebox_override("focus", UI.box(UI.CARD, ACCENT, 10, 3))
	var read_only := UI.sunken(10, UI.CARD_SOFT, UI.LINE)
	read_only.content_margin_left = 14.0
	read_only.content_margin_right = 14.0
	_name_field.add_theme_stylebox_override("read_only", read_only)
	_place(right, _name_field, Rect2(26, 64, 462, 56))
	_label(right, "最多 12 字，可用中文、字母与数字", Rect2(26, 124, 462, 20), UI.SIZE_XS, MUTED)

	_confirm_strip = Control.new()
	_confirm_strip.name = "ConfirmStrip"
	_confirm_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(right, _confirm_strip, Rect2(26, 158, 462, 172))
	_slot(_confirm_strip, Rect2(0, 0, 462, 172), 12)
	_label(_confirm_strip, "确认后进入未白镇", Rect2(20, 14, 422, 20), UI.SIZE_XS, MUTED)
	_confirm_caption = _label(_confirm_strip, "", Rect2(20, 38, 422, 30), UI.SIZE_M, INK, true)
	_enter_town = _button(_confirm_strip, "EnterTown", "进入未白镇", Rect2(20, 96, 422, 54),
		_enter_town_action, &"primary", UI.SIZE_M)
	_enter_town.disabled = true

	_button(right, "Back", "返回", Rect2(26, 350, 124, 48), _back, &"secondary", UI.SIZE_S)
	_confirm_name = _button(right, "ConfirmName", "确认名字", Rect2(348, 350, 140, 48),
		_review_name, &"primary", UI.SIZE_S)
	_name_field.text_changed.connect(_update_name_button)
	_name_field.text_submitted.connect(func(_value: String): _review_name())
	_set_confirmed(false)

	_footer_rule(_content)
	_hints(_content, ["Enter", "确认名字", "Esc", "返回"], Rect2(MARGIN_X, FOOTER_Y, 500, 28))
	_focus(_name_field)
	_name_field.caret_column = _name_field.text.length()


func _update_name_button(value: String) -> void:
	var trimmed := value.strip_edges()
	_confirm_name.disabled = trimmed.is_empty()
	_set_confirmed(false)


## 确认条只在名字确认后出现，避免和输入框同时给出两条路径。
func _set_confirmed(confirmed: bool) -> void:
	if not is_instance_valid(_confirm_strip):
		return
	_confirm_strip.visible = confirmed
	_enter_town.disabled = not confirmed
	_confirm_name.disabled = confirmed or _name_field.text.strip_edges().is_empty()
	_name_field.editable = not confirmed
	_confirm_name.text = "已确认" if confirmed else "确认名字"
	if confirmed:
		_confirm_caption.text = "「%s」，可以出发了" % _trainer_name
		_focus(_enter_town)


func _review_name() -> void:
	var trimmed := _name_field.text.strip_edges()
	if trimmed.is_empty():
		return
	_trainer_name = trimmed
	_set_confirmed(true)


func _enter_town_action() -> void:
	if _trainer_name.is_empty():
		return
	story_started.emit(&"male" if _hero == 0 else &"female", _trainer_name)


func _back() -> void:
	match _stage:
		Stage.INTRO:
			if _page > 0:
				_page -= 1
				_show(Stage.INTRO)
			else:
				_show(Stage.HOME)
		Stage.HERO:
			_page = INTRO.size() - 1
			_show(Stage.INTRO)
		Stage.NAME:
			if is_instance_valid(_name_field):
				_trainer_name = _name_field.text.strip_edges()
			_show(Stage.HERO)


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_ESCAPE and _stage != Stage.HOME:
		get_viewport().set_input_as_handled()
		_back()
	elif _stage == Stage.HERO and key.keycode in [KEY_LEFT, KEY_RIGHT]:
		get_viewport().set_input_as_handled()
		_select_hero(0 if key.keycode == KEY_LEFT else 1)
	elif _stage == Stage.HERO and key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		_show(Stage.NAME)


func _portrait(parent: Control, column: int, area: Rect2) -> void:
	var cutout := AtlasTexture.new()
	cutout.atlas = PORTRAITS
	cutout.region = Rect2(column * 192, 0, 192, 288)
	cutout.filter_clip = true
	_texture(parent, cutout, area, true)

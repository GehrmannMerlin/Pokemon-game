extends Control
## 界面页公共骨架。
##
## 固定 896×640 逻辑画布，等比缩放并居中；背景、标签、贴图、面板、按钮全部走 ui_kit，
## 各页因此是同一套视觉语言。子类只写自己的内容区，不要再自绘底色或自定义按钮外观。
##
## 约定：所有坐标都写在 CANVAS_SIZE 坐标系里，通过 _place() 放到 canvas 上。

const UI = preload("res://scripts/ui/ui_kit.gd")
const TYPE_ART = preload("res://scripts/playtest/type_art.gd")

const CANVAS_SIZE := Vector2(896, 640)
const INK := UI.INK
const INK_SOFT := UI.INK_SOFT
const INK_FAINT := UI.INK_FAINT
const MUTED := UI.INK_SOFT
const ACCENT := UI.ACCENT
const ACCENT_SOFT := UI.ACCENT_SOFT
const BACKGROUND := UI.SKY_TOP
const PANEL := UI.CARD
const CARD := UI.CARD
const CARD_SOFT := UI.CARD_SOFT
const CARD_SUNKEN := UI.CARD_SUNKEN
const LINE := UI.LINE
const LINE_STRONG := UI.LINE_STRONG
const GO := UI.GO
const PIXEL_FONT := UI.PIXEL_FONT

## 页眉与页脚的标准位置，各页共用，保证跨页的视觉节奏一致。
const HEADER_KICKER_Y := 20.0
const HEADER_TITLE_Y := 38.0
const HEADER_RULE_Y := 88.0
const FOOTER_RULE_Y := 548.0
const FOOTER_Y := 562.0
const MARGIN_X := 36.0
const CONTENT_TOP := 104.0
const CONTENT_BOTTOM := 536.0

var canvas: Control
var bold_font: Font


func _ready() -> void:
	theme = Theme.new()
	theme.default_font = PIXEL_FONT
	theme.default_font_size = UI.SIZE_XS
	bold_font = PIXEL_FONT
	canvas = Control.new()
	canvas.name = "Canvas"
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(canvas)
	canvas.size = CANVAS_SIZE
	resized.connect(_fit_canvas)
	_fit_canvas()


func _fit_canvas() -> void:
	var zoom := minf(size.x / CANVAS_SIZE.x, size.y / CANVAS_SIZE.y)
	canvas.scale = Vector2.ONE * zoom
	canvas.position = (size - CANVAS_SIZE * zoom) * 0.5
	queue_redraw()


func _draw() -> void:
	_draw_background()


## 子类可覆写。默认铺晴空背景；叠在地图上的 HUD 覆写为空即可保持透明。
func _draw_background() -> void:
	UI.draw_sky(self, size)


# ── 布局工具 ─────────────────────────────────────────

## 安全地交出键盘焦点。界面页可能在进入场景树之前就开始搭建，
## 直接 grab_focus 会报 "!is_inside_tree()"，所以推迟到空闲帧再确认一次。
func _focus(control: Control) -> void:
	if control == null:
		return
	_focus_now.call_deferred(control)


func _focus_now(control: Control) -> void:
	if is_instance_valid(control) and control.is_inside_tree() and control.is_visible_in_tree():
		control.grab_focus()


func _place(parent: Control, child: Control, area: Rect2) -> void:
	parent.add_child(child)
	child.position = area.position
	child.size = area.size


func _label(parent: Control, caption: String, area: Rect2, px: int,
		color := INK, bold := false, alignment := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = caption
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.horizontal_alignment = alignment
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", bold_font if bold else PIXEL_FONT)
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", color)
	_place(parent, label, area)
	return label


## 自动换行的正文段落。必须先开自动换行再定尺寸，否则最小宽度会把文本顶出框外。
func _paragraph(parent: Control, copy: String, area: Rect2, px: int, color := INK_SOFT,
		alignment := VERTICAL_ALIGNMENT_TOP) -> Label:
	var label := Label.new()
	label.text = copy
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = alignment
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", PIXEL_FONT)
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("line_spacing", 8)
	_place(parent, label, area)
	return label


func _texture(parent: Control, texture: Texture2D, area: Rect2, pixel_art := false) -> TextureRect:
	var image := TextureRect.new()
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if pixel_art else CanvasItem.TEXTURE_FILTER_LINEAR
	image.texture = texture
	_place(parent, image, area)
	return image


func _panel(parent: Control, area: Rect2, style: StyleBoxFlat) -> Panel:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", style)
	_place(parent, panel, area)
	return panel


## 标准白色卡片。
func _card(parent: Control, area: Rect2, radius := 16) -> Panel:
	return _panel(parent, area, UI.card(radius))


## 卡片内的下沉槽位。
func _slot(parent: Control, area: Rect2, radius := 10) -> Panel:
	return _panel(parent, area, UI.sunken(radius))


## 无描边色块。
func _fill(parent: Control, area: Rect2, color: Color, radius := 999) -> Panel:
	return _panel(parent, area, UI.disc(color, radius))


## 胶囊标签：底色 + 居中文字。
func _chip(parent: Control, caption: String, area: Rect2, fill: Color, ink: Color,
		px := UI.SIZE_XS) -> Panel:
	var chip := _fill(parent, area, fill, int(area.size.y * 0.5))
	_label(chip, caption, Rect2(Vector2.ZERO, area.size), px, ink, false, HORIZONTAL_ALIGNMENT_CENTER)
	return chip


func _box(fill: Color, edge: Color, radius := 12) -> StyleBoxFlat:
	return UI.box(fill, edge, radius, 2)


## 统一外观按钮。kind 见 ui_kit.BUTTON_KINDS。
func _button(parent: Control, id: String, caption: String, area: Rect2, action: Callable,
		kind: StringName = &"secondary", size := UI.SIZE_S) -> Button:
	var button := Button.new()
	button.name = id
	button.text = caption
	UI.apply_button(button, kind, size)
	_place(parent, button, area)
	button.pressed.connect(action)
	return button


## 进度条：底槽 + 按比例填充，填充端保持圆角。
func _bar(parent: Control, area: Rect2, fraction: float, tint: Color, track := UI.CARD_SUNKEN) -> void:
	_fill(parent, area, track, int(area.size.y * 0.5))
	var width := area.size.x * clampf(fraction, 0.0, 1.0)
	if width > 0.0:
		_fill(parent, Rect2(area.position, Vector2(maxf(width, area.size.y), area.size.y)),
			tint, int(area.size.y * 0.5))


## 统一的页眉：小标签 + 大标题 + 一条细线，线的左端带强调色段。
func _header(kicker: String, title: String, parent: Control = null) -> void:
	if parent == null:
		parent = canvas
	_label(parent, kicker, Rect2(MARGIN_X, HEADER_KICKER_Y, 420, 18), UI.SIZE_XS, ACCENT, true)
	_label(parent, title, Rect2(MARGIN_X - 2.0, HEADER_TITLE_Y, 620, 44), UI.SIZE_XL, INK, true)
	_fill(parent, Rect2(MARGIN_X, HEADER_RULE_Y, CANVAS_SIZE.x - MARGIN_X * 2.0, 2.0), UI.LINE, 1)
	_fill(parent, Rect2(MARGIN_X, HEADER_RULE_Y - 1.0, 64.0, 4.0), ACCENT, 2)


## 统一的页脚：一条细线 + 左侧键位提示。右侧动作由调用方自己放。
func _footer_rule(parent: Control = null) -> void:
	if parent == null:
		parent = canvas
	_fill(parent, Rect2(MARGIN_X, FOOTER_RULE_Y, CANVAS_SIZE.x - MARGIN_X * 2.0, 2.0), UI.LINE, 1)


## 键位提示行。keys 为「按键 → 说明」交替数组，按键用强调色胶囊呈现。
func _hints(parent: Control, entries: Array, area: Rect2) -> void:
	var x := area.position.x
	for index in range(0, entries.size(), 2):
		var key: String = entries[index]
		var caption: String = entries[index + 1]
		var key_width := PIXEL_FONT.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.SIZE_XS).x + 14.0
		_chip(parent, key, Rect2(x, area.position.y + 4.0, key_width, 20.0), UI.ACCENT_SOFT, ACCENT)
		x += key_width + 6.0
		_label(parent, caption, Rect2(x, area.position.y, 200.0, 28.0), UI.SIZE_XS, MUTED)
		x += PIXEL_FONT.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.SIZE_XS).x + 18.0


## 属性徽标横排。返回占用的宽度。
func _type_badges(parent: Control, types: Array, at: Vector2, height: float) -> float:
	var badge_size := TYPE_ART.badge_size(height)
	var x := at.x
	for type: String in types:
		_texture(parent, TYPE_ART.badge(type), Rect2(Vector2(x, at.y), badge_size))
		x += badge_size.x + 6.0
	return x - at.x

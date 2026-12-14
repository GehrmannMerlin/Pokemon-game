extends RefCounted
## 全局 UI 视觉规范：色板、字号、按钮与面板样式、背景绘制。
##
## 所有界面（标题、主菜单、剧情、选人、详情、城镇 HUD、战斗 HUD）都只从这里取样式，
## 整套 UI 因此是同一套视觉语言。基调：晴空蓝渐变背景 + 白色圆角卡片 + 深蓝墨色文字。
##
## 硬性约束：任何界面都不允许整屏深色底（墨绿、纯黑）。卡片以外一律用晴空背景，
## 战斗内短暂的电影遮罩不算界面底色，但也不得铺满整屏。

const PIXEL_FONT: FontFile = preload("res://assets/fonts/fusion-pixel/fusion-pixel-12px-proportional-zh_hans.ttf")

# ── 色板 ─────────────────────────────────────────────
const SKY_TOP := Color("#7cc8ff")
const SKY_BOTTOM := Color("#e6f7ff")
const CARD := Color("#ffffff")
const CARD_SOFT := Color("#f4f9fe")
const CARD_SUNKEN := Color("#e9f2fb")
const INK := Color("#17283c")
const INK_SOFT := Color("#47607a")
const INK_FAINT := Color("#7d95ad")
const LINE := Color("#cfe0f0")
const LINE_STRONG := Color("#a3c0da")
const ACCENT := Color("#1877e6")
const ACCENT_EDGE := Color("#0f5bb8")
const ACCENT_SOFT := Color("#e4f0ff")
const GO := Color("#2fb457")
const GO_EDGE := Color("#1d8240")
const WARN := Color("#f2a93b")
const DANGER := Color("#e5484d")
const DISABLED_FILL := Color("#e3eaf1")
const DISABLED_EDGE := Color("#c3d0dc")
const DISABLED_INK := Color("#93a5b6")
const SHADOW := Color(0.07, 0.22, 0.42, 1.0)
const ON_DARK := Color("#ffffff")

# ── 字号阶梯 ─────────────────────────────────────────
const SIZE_XS := 12
const SIZE_S := 16
const SIZE_M := 20
const SIZE_L := 24
const SIZE_XL := 36

const BUTTON_KINDS := {
	&"primary": [GO, GO_EDGE, ON_DARK],
	&"accent": [ACCENT, ACCENT_EDGE, ON_DARK],
	&"secondary": [CARD, LINE_STRONG, INK],
	&"quiet": [CARD_SOFT, LINE, INK_SOFT],
	&"danger": [DANGER, Color("#b83236"), ON_DARK],
}


## 通用圆角盒。border 为 0 时不描边。
static func box(fill: Color, edge: Color, radius := 12, border := 2) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(border)
	style.set_corner_radius_all(radius)
	style.anti_aliasing = true
	return style


## 白色卡片：细边 + 向下的柔和投影，全项目统一。
static func card(radius := 16, fill := CARD, edge := LINE, shadow := 10) -> StyleBoxFlat:
	var style := box(fill, edge, radius, 2)
	style.shadow_color = Color(SHADOW, 0.16)
	style.shadow_size = shadow
	style.shadow_offset = Vector2(0.0, 4.0)
	return style


## 卡片内的下沉槽位（列表行、输入框、属性条底槽）。
static func sunken(radius := 10, fill := CARD_SUNKEN, edge := LINE) -> StyleBoxFlat:
	return box(fill, edge, radius, 1)


## 无描边的实心胶囊，用于色块、进度条与徽标底。
static func disc(fill: Color, radius := 999) -> StyleBoxFlat:
	var style := box(fill, fill, radius, 0)
	style.anti_aliasing = true
	return style


## 按钮盒：底边加粗成"厚度"，按下时厚度收回，文字位置不跳。
static func button_box(fill: Color, edge: Color, pad: Vector2, depth: int, radius := 12) -> StyleBoxFlat:
	var style := box(fill, edge, radius, 2)
	style.border_width_bottom = maxi(2, depth)
	style.content_margin_left = pad.x
	style.content_margin_right = pad.x
	style.content_margin_top = pad.y
	style.content_margin_bottom = pad.y + maxi(0, depth - 2)
	return style


## 给按钮套上统一外观。kind 见 BUTTON_KINDS。
static func apply_button(button: Button, kind: StringName = &"secondary", size := SIZE_S,
		pad := Vector2(14, 7), radius := 12) -> void:
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", PIXEL_FONT)
	button.add_theme_font_size_override("font_size", size)
	var entry: Array = BUTTON_KINDS.get(kind, BUTTON_KINDS[&"secondary"])
	var fill: Color = entry[0]
	var edge: Color = entry[1]
	var ink: Color = entry[2]
	for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color",
			&"font_focus_color", &"font_hover_pressed_color"]:
		button.add_theme_color_override(state, ink)
	button.add_theme_color_override("font_disabled_color", DISABLED_INK)
	button.add_theme_stylebox_override("normal", button_box(fill, edge, pad, 5, radius))
	button.add_theme_stylebox_override("hover", button_box(fill.lightened(0.10), edge, pad, 5, radius))
	var pressed := button_box(fill.darkened(0.10), edge, pad, 2, radius)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("hover_pressed", pressed)
	button.add_theme_stylebox_override("disabled", button_box(DISABLED_FILL, DISABLED_EDGE, pad, 2, radius))
	var focus := box(Color.TRANSPARENT, ACCENT, radius, 2)
	focus.set_expand_margin_all(3.0)
	button.add_theme_stylebox_override("focus", focus)


## 选中态按钮（toggle_mode 用）：保持"按下"的厚度，文字换强调色。
static func apply_toggle(button: Button, kind: StringName = &"secondary", size := SIZE_S,
		pad := Vector2(14, 7), radius := 12) -> void:
	apply_button(button, kind, size, pad, radius)
	var entry: Array = BUTTON_KINDS.get(kind, BUTTON_KINDS[&"secondary"])
	var fill: Color = entry[0]
	var edge: Color = entry[1]
	var selected := button_box(fill.darkened(0.10), edge, pad, 2, radius)
	button.add_theme_stylebox_override("pressed", selected)
	button.add_theme_stylebox_override("hover_pressed", selected)


## 独立标签页：未选中是浅色胶囊，选中时整块换成强调色并反白文字。
static func apply_tab(button: Button, size := SIZE_S, pad := Vector2(14, 7), radius := 12) -> void:
	apply_button(button, &"quiet", size, pad, radius)
	var selected := button_box(ACCENT, ACCENT_EDGE, pad, 2, radius)
	button.add_theme_stylebox_override("pressed", selected)
	button.add_theme_stylebox_override("hover_pressed", selected)
	button.add_theme_color_override("font_pressed_color", ON_DARK)
	button.add_theme_color_override("font_hover_pressed_color", ON_DARK)


## 内容行开关：行内还有自己的文字，所以选中态用浅强调底 + 强调描边，不反白。
static func apply_row_toggle(button: Button, size := SIZE_S, pad := Vector2(14, 7), radius := 12) -> void:
	apply_button(button, &"quiet", size, pad, radius)
	var selected := button_box(ACCENT_SOFT, ACCENT, pad, 2, radius)
	selected.set_border_width_all(2)
	button.add_theme_stylebox_override("pressed", selected)
	button.add_theme_stylebox_override("hover_pressed", selected)


## 晴空背景：竖向渐变 + 斜向光带 + 点阵 + 几团柔光。全项目共用，禁止各页自绘底色。
static func draw_sky(item: CanvasItem, size: Vector2) -> void:
	item.draw_polygon(
		PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)]),
		PackedColorArray([SKY_TOP, SKY_TOP, SKY_BOTTOM, SKY_BOTTOM]))
	for band in 5:
		var x := 110.0 + band * 196.0
		item.draw_colored_polygon(PackedVector2Array([
			Vector2(x, 0.0), Vector2(x + 84.0, 0.0),
			Vector2(x - 214.0, size.y), Vector2(x - 298.0, size.y)]), Color(1.0, 1.0, 1.0, 0.07))
	item.draw_circle(Vector2(size.x * 0.13, size.y * 0.24), size.y * 0.075, Color(1.0, 0.92, 0.48, 0.22))
	item.draw_circle(Vector2(size.x * 0.88, size.y * 0.19), size.y * 0.050, Color(1.0, 0.66, 0.78, 0.20))
	item.draw_circle(Vector2(size.x * 0.92, size.y * 0.64), size.y * 0.085, Color(0.64, 0.95, 0.72, 0.20))
	item.draw_circle(Vector2(size.x * 0.09, size.y * 0.68), size.y * 0.045, Color(0.78, 0.76, 1.0, 0.24))
	for y in range(10, int(size.y), 18):
		for x in range(10, int(size.x), 18):
			item.draw_circle(Vector2(x, y), 1.0, Color(1.0, 1.0, 1.0, 0.22))


## 像素三角箭头。direction 小于 0 指向左，大于 0 指向右。
static func arrow_icon(direction: int, color := INK, px := 16) -> ImageTexture:
	var key := "arrow|%d|%s|%d" % [direction, color.to_html(false), px]
	if _cache.has(key):
		return _cache[key]
	var image := Image.create_empty(px, px, false, Image.FORMAT_RGBA8)
	for y in px:
		var span := mini(y, px - 1 - y) + 1
		for x in span:
			var column := px - 1 - x if direction < 0 else x
			image.set_pixel(column, y, color)
	var result := ImageTexture.create_from_image(image)
	_cache[key] = result
	return result


## 像素下拉三角，用于下拉框右侧，替换引擎默认箭头。
static func caret_icon(color := INK_SOFT, px := 12) -> ImageTexture:
	var key := "caret|%s|%d" % [color.to_html(false), px]
	if _cache.has(key):
		return _cache[key]
	var image := Image.create_empty(px, px, false, Image.FORMAT_RGBA8)
	var rows := px / 2
	for row in rows:
		# 上宽下尖：最宽的一行在顶部，尖端落在底部。
		var span := 1 + 2 * (rows - 1 - row)
		var start := (px - span) / 2
		for x in range(start, start + span):
			image.set_pixel(x, px - rows + row, color)
	var result := ImageTexture.create_from_image(image)
	_cache[key] = result
	return result


## 像素精灵球，上红下白，中间一道深色腰线。
static func pokeball_icon() -> ImageTexture:
	if _cache.has("pokeball"):
		return _cache["pokeball"]
	var px := 16
	var image := Image.create_empty(px, px, false, Image.FORMAT_RGBA8)
	var center := Vector2(7.5, 7.5)
	var outline := Color("#17283c")
	for y in px:
		for x in px:
			var point := Vector2(x, y)
			var distance := point.distance_to(center)
			var color := Color(0, 0, 0, 0)
			if distance <= 7.6:
				if distance > 6.6:
					color = outline
				elif distance <= 1.6:
					color = Color("#ffffff")
				elif distance <= 2.7:
					color = outline
				elif absf(point.y - 7.5) < 1.0:
					color = outline
				elif point.y < 7.5:
					color = Color("#e5392f")
				else:
					color = Color("#ffffff")
			image.set_pixel(x, y, color)
	var result := ImageTexture.create_from_image(image)
	_cache["pokeball"] = result
	return result


static var _cache: Dictionary = {}

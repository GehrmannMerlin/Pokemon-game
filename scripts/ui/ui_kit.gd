extends RefCounted
## 浅色菜单与 HUD 共享色板。深色流程使用 lobby_skin.gd。

const PIXEL_FONT: FontFile = preload("res://assets/fonts/fusion-pixel/fusion-pixel-12px-proportional-zh_hans.ttf")

# 队伍与战斗面板共用原版 5×7 性别像素图标；保留各性别的原始颜色。
const GENDER = preload("res://scripts/pokemon_gender.gd")
const MALE_PIXELS := ["00111", "00011", "00101", "01100", "10010", "10010", "01100"]
const FEMALE_PIXELS := ["01110", "10001", "10001", "01110", "00100", "11111", "00100"]
const GENDER_PIXEL_SIZE := 4
const GENDER_ICON_SIZE := Vector2(20, 28)


static func gender_icon_data(value: Variant) -> Dictionary:
	match GENDER.canonical(value):
		GENDER.MALE:
			return {"pixels": MALE_PIXELS, "color": Color("#2554df")}
		GENDER.FEMALE:
			return {"pixels": FEMALE_PIXELS, "color": Color("#d61027")}
	return {}


static func draw_gender_icon(canvas: CanvasItem, top_left: Vector2, value: Variant) -> void:
	var icon := gender_icon_data(value)
	if icon.is_empty():
		return
	for y in icon.pixels.size():
		for x in icon.pixels[y].length():
			if icon.pixels[y][x] == "1":
				canvas.draw_rect(Rect2(top_left + Vector2(x, y) * GENDER_PIXEL_SIZE,
					Vector2.ONE * GENDER_PIXEL_SIZE), icon.color)


# ── 色板 ─────────────────────────────────────────────
const SKY_TOP := Color("#f9f9f7")
const SKY_BOTTOM := Color("#f9f9f7")
const CARD := Color("#ffffff")
const CARD_SOFT := Color("#f6f5f2")
const CARD_SUNKEN := Color("#eeece7")
const INK := Color("#252521")
const INK_SOFT := Color("#56554e")
const INK_FAINT := Color("#74726a")
const LINE := Color("#dedcd5")
const LINE_STRONG := Color("#c4c1b8")
const ACCENT := Color("#b65032")
const ACCENT_EDGE := Color("#963f28")
const ACCENT_SOFT := Color("#f9e7df")
const GO := Color("#2fb457")
const GO_EDGE := Color("#1d8240")
const WARN := Color("#f2a93b")
const DANGER := Color("#e5484d")
const DISABLED_FILL := Color("#eae9e5")
const DISABLED_EDGE := Color("#d7d5cf")
const DISABLED_INK := Color("#85837c")
const SHADOW := Color(0.07, 0.22, 0.42, 1.0)
const ON_DARK := Color("#ffffff")

# ── 字号阶梯 ─────────────────────────────────────────
const SIZE_XS := 12
const SIZE_S := 16
const SIZE_M := 20
const SIZE_L := 24
const SIZE_XL := 36

const BUTTON_KINDS := {
	&"primary": [ACCENT, ACCENT_EDGE, ON_DARK],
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
static func card(radius := 16, fill := CARD, edge := LINE, shadow := 4) -> StyleBoxFlat:
	var style := box(fill, edge, mini(radius, 8), 1)
	style.shadow_color = Color(0.16, 0.14, 0.1, 0.08)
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


## 交互状态之间保持相同的内容边距。
static func button_box(fill: Color, edge: Color, pad: Vector2, _depth: int, radius := 12) -> StyleBoxFlat:
	var style := box(fill, edge, mini(radius, 8), 1)
	style.border_width_bottom = 1
	style.content_margin_left = pad.x
	style.content_margin_right = pad.x
	style.content_margin_top = pad.y
	style.content_margin_bottom = pad.y + 2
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
	button.add_theme_stylebox_override("hover", button_box(fill.darkened(0.05) if fill.v > 0.9 else fill.lightened(0.06), edge, pad, 5, radius))
	var pressed := button_box(fill.darkened(0.10), edge, pad, 2, radius)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("hover_pressed", pressed)
	button.add_theme_stylebox_override("disabled", button_box(DISABLED_FILL, DISABLED_EDGE, pad, 2, radius))
	var focus := box(Color.TRANSPARENT, ACCENT, radius, 2)
	focus.set_expand_margin_all(3.0)
	button.add_theme_stylebox_override("focus", focus)


## 选中态使用强调色。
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


## 浅色菜单画布。
static func draw_sky(item: CanvasItem, size: Vector2) -> void:
	item.draw_rect(Rect2(Vector2.ZERO, size), SKY_TOP)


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
	var image := preload("res://assets/ui/showdown/navigation/pokeball.png").get_image()
	image.resize(16, 16, Image.INTERPOLATE_NEAREST)
	var result := ImageTexture.create_from_image(image)
	_cache["pokeball"] = result
	return result


static var _cache: Dictionary = {}

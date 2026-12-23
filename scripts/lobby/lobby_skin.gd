extends RefCounted
## 大厅、创建与剧情页面共享的暖灰色板及绘制工具。
const UI := preload("res://scripts/ui/ui_kit.gd")

# ── 色板 ─────────────────────────────────────────────
const BG := Color("#191918")
const PANEL := Color("#232321")
const PANEL_SOFT := Color("#292927")
const ROW := Color("#30302D")
const ROW_HOVER := Color("#3C3C38")
const ORANGE := Color("#B65032")
const ORANGE_HOVER := Color("#C25C3D")
const ORANGE_DARK := Color("#963F28")
const DEEP_RED := Color("#A91F30")
const DEEP_RED_DARK := Color("#7C1625")
const GOLD := Color("#ECA184")
const GOLD_SOFT := Color("#F1C1A7")
const INK := Color("#F7F5EF")
const MUTED := Color("#BDBBB4")
const FAINT := Color("#96948D")
const LINE := Color("#44443F")
const FOCUS := GOLD
const WHITE := Color("#FFFFFF")


static var _fonts: Dictionary = {}
static var _textures: Dictionary = {}


## weight: 0 常规，1 半粗，2 粗体。italic 通过字体变体倾斜，不额外旋转节点。
static func font(weight: int = 0, italic: bool = false) -> Font:
	var key := "%d|%s" % [weight, italic]
	if _fonts.has(key):
		return _fonts[key]
	var variation := FontVariation.new()
	variation.base_font = UI.PIXEL_FONT
	if weight > 0:
		variation.variation_embolden = 0.45 * float(weight)
	if italic:
		# x' = x - 0.22 * y：基线以上向右倾斜，形成粗体斜字的动势。
		variation.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(-0.22, 1.0), Vector2.ZERO)
	_fonts[key] = variation
	return variation


static func texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if _textures.has(path):
		return _textures[path]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_textures[path] = tex
	return tex


static func clear_texture_cache() -> void:
	_textures.clear()


static func text_size(text: String, font_size: int, weight: int = 0, italic: bool = false) -> Vector2:
	return font(weight, italic).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)


static func baseline_for(rect: Rect2, font_size: int, weight: int = 0, italic: bool = false,
		dy: float = 0.0) -> float:
	var f := font(weight, italic)
	return roundf(rect.position.y + (rect.size.y - f.get_ascent(font_size) - f.get_descent(font_size)) * 0.5
		+ f.get_ascent(font_size) + dy)


static func draw_text(item: CanvasItem, x: float, baseline: float, text: String, font_size: int,
		color: Color, weight: int = 0, italic: bool = false) -> void:
	item.draw_string(font(weight, italic), Vector2(roundf(x), roundf(baseline)), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


static func draw_text_centered(item: CanvasItem, rect: Rect2, text: String, font_size: int,
		color: Color, weight: int = 0, italic: bool = false, dx: float = 0.0, dy: float = 0.0) -> void:
	var f := font(weight, italic)
	var extent := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var x := rect.position.x + (rect.size.x - extent.x) * 0.5 + dx
	var baseline := baseline_for(rect, font_size, weight, italic, dy)
	item.draw_string(f, Vector2(roundf(x), roundf(baseline)), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


static func draw_text_right(item: CanvasItem, right: float, baseline: float, text: String,
		font_size: int, color: Color, weight: int = 0, italic: bool = false) -> void:
	var extent := text_size(text, font_size, weight, italic)
	draw_text(item, right - extent.x, baseline, text, font_size, color, weight, italic)


static func draw_text_left_v(item: CanvasItem, x: float, rect: Rect2, text: String, font_size: int,
		color: Color, weight: int = 0, italic: bool = false, dx: float = 0.0, dy: float = 0.0) -> void:
	draw_text(item, x + dx, baseline_for(rect, font_size, weight, italic, dy), text, font_size, color,
		weight, italic)


# ── 形状 ─────────────────────────────────────────────
static func fill_poly(item: CanvasItem, points: PackedVector2Array, color: Color) -> void:
	item.draw_colored_polygon(points, color)


static func draw_ellipse(item: CanvasItem, center: Vector2, rx: float, ry: float, color: Color,
		segments: int = 32) -> void:
	var points := PackedVector2Array()
	for i in segments:
		var angle := TAU * float(i) / float(segments)
		points.append(center + Vector2(cos(angle) * rx, sin(angle) * ry))
	item.draw_colored_polygon(points, color)


static func draw_border_rect(item: CanvasItem, rect: Rect2, color: Color, width: float = 2.0) -> void:
	var x := rect.position.x
	var y := rect.position.y
	var w := rect.size.x
	var h := rect.size.y
	item.draw_rect(Rect2(x, y, w, width), color, true)
	item.draw_rect(Rect2(x, y + h - width, w, width), color, true)
	item.draw_rect(Rect2(x, y, width, h), color, true)
	item.draw_rect(Rect2(x + w - width, y, width, h), color, true)


const NAV_ICONS := {
	"gym": "items/blackbelt", "league": "items/kingsrock",
	"training": "items/ringtarget", "endless": "items/loadeddice",
	"map": "navigation/town-map", "gear": "navigation/machine-part",
	"coin": "navigation/amulet-coin", "ticket": "navigation/eon-ticket",
	"book": "navigation/rule-book", "ball": "navigation/pokeball",
	"flask": "navigation/rare-candy", "bag": "navigation/seal-bag", "shop": "navigation/coin-case",
}

static var _surfaces := {}


static func surface(item: CanvasItem, rect: Rect2, fill: Color, edge := LINE, radius := 8, border := 1) -> void:
	var key := [fill, edge, radius, border]
	if not _surfaces.has(key):
		_surfaces[key] = UI.box(fill, edge, radius, border)
	item.draw_style_box(_surfaces[key], rect)


static func draw_icon(item: CanvasItem, key: String, center: Vector2, size_px: float, color: Color,
		width: float = 2.0) -> void:
	if NAV_ICONS.has(key):
		var icon := texture("res://assets/ui/showdown/%s.png" % NAV_ICONS[key])
		if icon != null:
			var extent := Vector2.ONE * (48.0 if size_px >= 40.0 else 24.0)
			item.draw_texture_rect(icon, Rect2((center - extent * 0.5).round(), extent), false)
			return
	var u := size_px * 0.5
	var arc := func(radius: float, from: float = 0.0, to: float = TAU, segs: int = 28) -> void:
		item.draw_arc(center, radius * u, from, to, segs, color, width, false)
	var line := func(a: Vector2, b: Vector2) -> void:
		item.draw_line(center + a * u, center + b * u, color, width, false)
	var poly := func(points: Array, closed: bool = true) -> void:
		var pts := PackedVector2Array()
		for p in points:
			pts.append(center + Vector2(p[0], p[1]) * u)
		if closed and pts.size() > 0:
			pts.append(pts[0])
		item.draw_polyline(pts, color, width, false)
	match key:
		"arrow_right":
			item.draw_colored_polygon(PackedVector2Array([
				center + Vector2(-0.5, -0.85) * u, center + Vector2(0.6, 0.0) * u,
				center + Vector2(-0.5, 0.85) * u]), color)
		"chevron_right":
			poly.call([Vector2(-0.35, -0.7), Vector2(0.35, 0.0), Vector2(-0.35, 0.7)], false)
		"double_chevron":
			poly.call([Vector2(-0.75, -0.7), Vector2(-0.05, 0.0), Vector2(-0.75, 0.7)], false)
			poly.call([Vector2(0.05, -0.7), Vector2(0.75, 0.0), Vector2(0.05, 0.7)], false)
		"caret_down":
			item.draw_colored_polygon(PackedVector2Array([
				center + Vector2(-0.85, -0.5) * u, center + Vector2(0.85, -0.5) * u,
				center + Vector2(0.0, 0.55) * u]), color)
		"caret_up":
			item.draw_colored_polygon(PackedVector2Array([
				center + Vector2(-0.85, 0.5) * u, center + Vector2(0.85, 0.5) * u,
				center + Vector2(0.0, -0.55) * u]), color)
		"close":
			line.call(Vector2(-0.7, -0.7), Vector2(0.7, 0.7))
			line.call(Vector2(0.7, -0.7), Vector2(-0.7, 0.7))
		"check":
			poly.call([Vector2(-0.8, 0.05), Vector2(-0.25, 0.6), Vector2(0.8, -0.55)], false)
		"star":
			var star := PackedVector2Array()
			for i in 10:
				var radius := 0.9 if i % 2 == 0 else 0.4
				var a := -PI * 0.5 + TAU * float(i) / 10.0
				star.append(center + Vector2(cos(a), sin(a)) * radius * u)
			item.draw_colored_polygon(star, color)
		_:
			arc.call(0.7)

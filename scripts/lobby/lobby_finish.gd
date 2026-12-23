extends RefCounted
## 大厅控件的浅边渐变与倒角。先铺横向圆角轮廓，再逐行压低亮度，给面板与选项统一的上亮下暗质感。

const Look = preload("res://scripts/lobby/lobby_skin.gd")
const Paint = preload("res://scripts/lobby/lobby_palette.gd")


static func gradient_round(item: CanvasItem, rect: Rect2, radius: float, top: Color, bottom: Color) -> void:
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	var rows := maxi(1, int(round(rect.size.y)))
	var row_h := rect.size.y / float(rows)
	var r := clampf(radius, 0.0, minf(rect.size.x, rect.size.y) * 0.5)
	for i in rows:
		var y := (float(i) + 0.5) * row_h
		var color := top.lerp(bottom, y / rect.size.y)
		var inset := 0.0
		if y < r:
			var top_dx := r - y
			inset = r - sqrt(maxf(0.0, r * r - top_dx * top_dx))
		elif y > rect.size.y - r:
			var bottom_dx := y - (rect.size.y - r)
			inset = r - sqrt(maxf(0.0, r * r - bottom_dx * bottom_dx))
		var x0 := rect.position.x + roundf(inset)
		var x1 := rect.end.x - roundf(inset)
		if x1 > x0:
			item.draw_rect(Rect2(x0, rect.position.y + float(i) * row_h, x1 - x0, row_h + 0.2), color)


## 可选投影、底色渐变、细边与顶部高光条；各控件用同一组参数控制亮边强度。
static func beveled(item: CanvasItem, rect: Rect2, radius: float, top: Color, bottom: Color,
		edge: Color = Paint.LINE, border: int = 1, gloss_alpha: float = 0.12,
		shadow_offset: float = 0.0) -> void:
	if shadow_offset > 0.0:
		Look.surface(item, Rect2(rect.position.x, rect.position.y + shadow_offset, rect.size.x, rect.size.y),
			Paint.SHADOW, Color.TRANSPARENT, radius, 0)
	Look.surface(item, rect, bottom, edge, radius, border)
	var inset := float(border)
	if rect.size.x > inset * 2.0 and rect.size.y > inset * 2.0:
		gradient_round(item, rect.grow(-inset), maxf(0.0, radius - inset), top, bottom)
	if gloss_alpha > 0.0 and rect.size.x > 20.0 and rect.size.y > 8.0:
		var side := maxf(radius * 0.65, 4.0)
		Look.surface(item, Rect2(rect.position.x + side, rect.position.y + inset + 1.0,
			rect.size.x - side * 2.0, 1.25), Color(1.0, 1.0, 1.0, gloss_alpha),
			Color.TRANSPARENT, 0.6, 0)


## 环形渐变：按角度分段，上沿取亮色，下沿取深色；用于圆形头像框的金属包边。
static func ring_gradient(item: CanvasItem, center: Vector2, outer_r: float, inner_r: float,
		top: Color, bottom: Color) -> void:
	if outer_r <= inner_r or inner_r <= 0.0:
		return
	var segments := 48
	for i in segments:
		var a0 := TAU * float(i) / float(segments) - 0.012
		var a1 := TAU * float(i + 1) / float(segments) + 0.012
		var mid := (a0 + a1) * 0.5
		var color := top.lerp(bottom, 0.5 + 0.5 * sin(mid))
		var d0 := Vector2(cos(a0), sin(a0))
		var d1 := Vector2(cos(a1), sin(a1))
		item.draw_colored_polygon(PackedVector2Array([
			center + d0 * inner_r, center + d0 * outer_r,
			center + d1 * outer_r, center + d1 * inner_r]), color)


## 双段金属反光：上段亮面压向暗面，下段再回亮；用于配招页的蓝色金属按钮。
static func metal_gradient(item: CanvasItem, rect: Rect2, radius: float, top: Color, upper: Color,
		lower: Color, lower_light: Color, hover: bool, pressed: bool) -> void:
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	var rows := maxi(1, int(round(rect.size.y)))
	var r := clampf(radius, 0.0, minf(rect.size.x, rect.size.y) * 0.5)
	for i in rows:
		var t := (float(i) + 0.5) / float(rows)
		var color: Color
		if t < 0.43:
			color = top.lerp(upper, t / 0.43)
		else:
			color = lower.lerp(lower_light, (t - 0.43) / 0.57)
		if hover:
			color = color.lightened(0.08)
		if pressed:
			color = color.darkened(0.10)
		var y := (float(i) + 0.5) * rect.size.y / float(rows)
		var inset := 0.0
		if y < r:
			var top_dx := r - y
			inset = r - sqrt(maxf(0.0, r * r - top_dx * top_dx))
		elif y > rect.size.y - r:
			var bottom_dx := y - (rect.size.y - r)
			inset = r - sqrt(maxf(0.0, r * r - bottom_dx * bottom_dx))
		var x0 := rect.position.x + roundf(inset)
		var x1 := rect.end.x - roundf(inset)
		if x1 > x0:
			item.draw_rect(Rect2(x0, rect.position.y + float(i) * rect.size.y / float(rows),
				x1 - x0, rect.size.y / float(rows) + 0.2), color)

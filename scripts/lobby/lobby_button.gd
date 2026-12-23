extends Button
## 大厅自绘按钮。所有可点击/可聚焦区域都走同一套按下、悬停、焦点与选中绘制。
## variant 决定外形；item_id 与 payload 只携带大厅稳定 ID 与展示数据。

const Look = preload("res://scripts/lobby/lobby_skin.gd")
const Paint = preload("res://scripts/lobby/lobby_palette.gd")
const Finish = preload("res://scripts/lobby/lobby_finish.gd")

var variant := "mode"
var item_id := ""
var payload: Dictionary = {}
var selected := false


func _ready() -> void:
	flat = true
	text = ""
	action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color",
			&"font_focus_color", &"font_hover_pressed_color", &"font_disabled_color"]:
		add_theme_color_override(state, Color.TRANSPARENT)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)
	resized.connect(queue_redraw)


func configure(new_variant: String, new_id: String = "", new_payload: Dictionary = {}) -> void:
	variant = new_variant
	item_id = new_id
	payload = new_payload
	queue_redraw()


func update_payload(new_payload: Dictionary) -> void:
	payload = new_payload
	queue_redraw()


func set_selected(value: bool) -> void:
	if selected == value:
		return
	selected = value
	queue_redraw()


func _sink() -> float:
	return 1.0 if is_pressed() and not disabled else 0.0


func _draw() -> void:
	var hover := is_hovered() and not disabled
	var focus := has_focus()
	var sink := _sink()
	match variant:
		"profile":
			_draw_profile(hover, focus, sink)
		"story":
			_draw_story(hover, focus, sink)
		"chip":
			_draw_chip()
		"gear":
			_draw_gear(hover, focus)
		"mode":
			_draw_mode(hover, focus, sink)
		"mode_toggle":
			_draw_mode_toggle(hover, focus, sink)
		"main":
			_draw_main(hover, focus, sink)
		"adjust":
			_draw_adjust(hover, focus, sink)
		"slot":
			_draw_slot(hover, focus)
		"function":
			_draw_function(hover, focus, sink)
		"dialog_primary":
			_draw_dialog_button(hover, focus, sink, true)
		"dialog_secondary":
			_draw_dialog_button(hover, focus, sink, false)
		"dialog_close":
			_draw_dialog_close(hover, focus)
		"outfit_card":
			_draw_outfit_card(hover, focus, sink)
		"team_row":
			_draw_team_row(hover, focus, sink)
		_:
			Look.surface(self, Rect2(Vector2.ZERO, size), Paint.PANEL)


func _draw_profile(hover: bool, focus: bool, sink: float) -> void:
	Finish.beveled(self, Rect2(0.0, sink, size.x, size.y - sink), 8,
		Paint.OPTION_HOVER_TOP if hover else Paint.OPTION_TOP,
		Paint.PANEL_SOFT if hover else Paint.PANEL,
		Paint.FOCUS if focus else Paint.LINE, 2 if focus else 1, 0.14 if hover else 0.08)
	var avatar := Rect2(5.0, 5.0 + sink, 38.0, 38.0)
	draw_rect(avatar, Paint.AVATAR_BG)
	var tex: Texture2D = payload.get("outfit_texture")
	if tex != null:
		var region: Rect2 = payload.get("avatar_region", Rect2(Vector2.ZERO, tex.get_size()))
		draw_texture_rect_region(tex, Rect2(6.0, 6.0 + sink, 36.0, 36.0), region)
	else:
		_draw_person_placeholder(avatar.get_center() + Vector2(0.0, sink))
	var name_text := String(payload.get("name", ""))
	var level_text := String(payload.get("level", ""))
	Look.draw_text_left_v(self, 52.0, Rect2(0.0, 0.0, size.x, 48.0), name_text, 15, Paint.INK, 2, false, 0.0, sink)
	var name_w := Look.text_size(name_text, 15, 2).x
	Look.draw_text_left_v(self, 52.0 + name_w + 8.0, Rect2(0.0, 0.0, size.x, 48.0),
		level_text, 12, Paint.GOLD_SOFT, 2, false, 0.0, sink)
	Look.draw_icon(self, "caret_down", Vector2(size.x - 16.0, 24.0 + sink), 12.0, Paint.INK)


func _draw_person_placeholder(center: Vector2) -> void:
	draw_circle(center + Vector2(0.0, -5.0), 8.0, Paint.PLACEHOLDER)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-13.0, 15.0), center + Vector2(-10.0, 3.0),
		center + Vector2(10.0, 3.0), center + Vector2(13.0, 15.0)]), Paint.PLACEHOLDER)


func _draw_story(hover: bool, focus: bool, sink: float) -> void:
	Finish.beveled(self, Rect2(0.0, sink, size.x, size.y - sink), 8,
		Paint.OPTION_HOVER_TOP if hover else Paint.OPTION_TOP,
		Paint.PANEL_SOFT if hover else Paint.PANEL,
		Paint.FOCUS if focus else Paint.LINE, 2 if focus else 1, 0.14 if hover else 0.08)
	Look.draw_icon(self, "map", Vector2(23.0, 20.0 + sink), 17.0, Paint.INK, 2.0)
	Look.draw_text_left_v(self, 38.0, Rect2(0.0, 0.0, size.x, size.y),
		String(payload.get("text", "剧情模式")), 15, Paint.INK, 2, false, 0.0, sink)


func _draw_chip() -> void:
	Finish.beveled(self, Rect2(Vector2.ZERO, size), 8, Paint.OPTION_TOP, Paint.PANEL,
		Paint.LINE, 1, 0.08)
	var icon_key := String(payload.get("icon", "coin"))
	Look.draw_icon(self, icon_key, Vector2(20.0, size.y * 0.5), 18.0,
		payload.get("icon_color", Paint.GOLD), 2.0)
	Look.draw_text_left_v(self, 34.0, Rect2(0.0, 0.0, size.x, size.y),
		String(payload.get("text", "")), 14, Paint.INK, 2)


func _draw_gear(hover: bool, focus: bool) -> void:
	Finish.beveled(self, Rect2(Vector2.ZERO, size), 8,
		Paint.OPTION_HOVER_TOP if hover else Paint.OPTION_TOP,
		Paint.PANEL_SOFT if hover else Paint.PANEL,
		Paint.FOCUS if focus else Paint.LINE, 2 if focus else 1, 0.14 if hover else 0.08)
	var color := Paint.GOLD if (hover or focus) else Paint.MUTED
	Look.draw_icon(self, "gear", size * 0.5, 22.0, color, 2.0)


func _draw_mode(hover: bool, focus: bool, sink: float) -> void:
	var top: Color
	var bottom: Color
	if selected:
		top = Paint.SELECTED_HOVER.lightened(0.06) if hover else Paint.SELECTED_HOVER
		bottom = Paint.SELECTED.lightened(0.04) if hover else Paint.SELECTED.darkened(0.10)
	else:
		top = Paint.OPTION_HOVER_TOP if hover else Paint.OPTION_TOP
		bottom = Paint.OPTION_HOVER_BOTTOM if hover else Paint.OPTION_BOTTOM
	var edge := Paint.FOCUS if focus else (
		(Paint.SELECTED_EDGE.lightened(0.12) if hover else Paint.SELECTED_EDGE) if selected
		else (Paint.SELECTED_EDGE.darkened(0.18) if hover else Paint.LINE))
	Finish.beveled(self, Rect2(0.0, sink, size.x, size.y - 2.0 - sink), 9, top, bottom,
		edge, 2 if focus else 1, 0.20 if selected else (0.16 if hover else 0.08), 2.0)
	var text_h := size.y - 2.0
	var cy := text_h * 0.5 + sink
	var ink := Paint.WHITE if selected else Paint.INK
	Look.draw_icon(self, String(payload.get("icon", "gym")), Vector2(33.0, cy), 18.0, ink, 2.0)
	Look.draw_text_left_v(self, 54.0, Rect2(0.0, 0.0, size.x, text_h),
		String(payload.get("name", "")), 16, ink, 2 if selected else 0, false, 0.0, sink)
	var summary := String(payload.get("summary", ""))
	if not summary.is_empty():
		var baseline := Look.baseline_for(Rect2(0.0, 0.0, size.x, text_h), 12, 0, false, sink)
		Look.draw_text_right(self, size.x - (44.0 if selected else 18.0), baseline, summary, 12,
			Paint.WHITE if selected else Paint.MUTED, 0)
	if selected:
		Look.draw_icon(self, "arrow_right", Vector2(size.x - 28.0, cy), 13.0, Paint.WHITE)


func _draw_mode_toggle(hover: bool, focus: bool, sink: float) -> void:
	var expanded := bool(payload.get("expanded", false))
	var rect := Rect2(0.0, sink, size.x, size.y - 2.0 - sink)
	var hot := hover or expanded
	var top := Paint.SELECTED_HOVER if hot else Paint.OPTION_TOP
	var bottom := Paint.SELECTED if hot else Paint.OPTION_BOTTOM
	var edge := Paint.FOCUS if focus else (Paint.SELECTED_EDGE if expanded else Paint.LINE)
	Finish.beveled(self, rect, roundf(rect.size.y * 0.5), top, bottom, edge,
		2 if focus else 1, 0.18 if hot else 0.08, 2.0)
	var label := String(payload.get("text", "切换模式"))
	var color := Paint.GOLD_SOFT if (hover or focus or expanded) else Paint.INK
	var text_w := Look.text_size(label, 12, 2).x
	var icon_size := 9.0
	var gap := 5.0
	var start := (size.x - text_w - gap - icon_size) * 0.5
	var cy := rect.position.y + rect.size.y * 0.5
	Look.draw_text_left_v(self, start, Rect2(0.0, 0.0, size.x, rect.size.y), label, 12, color, 2, false, 0.0, sink)
	Look.draw_icon(self, "caret_up" if expanded else "caret_down",
		Vector2(start + text_w + gap + icon_size * 0.5, cy), icon_size, color, 2.0)


func _draw_main(hover: bool, focus: bool, sink: float) -> void:
	_draw_gold_plate(hover, focus, sink)
	var label := String(payload.get("text", ""))
	var text_rect := Rect2(0.0, 0.0, size.x - 8.0, size.y - 3.0)
	Look.draw_text_centered(self, text_rect, label, 20, Paint.PRIMARY_EDGE, 2, false, 0.0, sink + 1.0)
	Look.draw_text_centered(self, text_rect, label, 20, Paint.PRIMARY_INK, 2, false, 0.0, sink)
	if not bool(payload.get("loading", false)):
		var arrow_center := Vector2(size.x - 28.0, (size.y - 3.0) * 0.5 + sink)
		Look.draw_icon(self, "double_chevron", arrow_center + Vector2(0.0, 1.0), 16.0,
			Paint.PRIMARY_EDGE, 3.0)
		Look.draw_icon(self, "double_chevron", arrow_center, 16.0, Paint.PRIMARY_INK, 3.0)


func _draw_gold_plate(hover: bool, focus: bool, sink: float, radius: float = 10.0) -> void:
	var plate_h := size.y - 3.0
	# 深蓝投影把按钮从面板上托起；琥珀色下沿做出金属倒角。
	Look.surface(self, Rect2(0.0, sink + 2.0, size.x, plate_h),
		Paint.SHADOW, Color.TRANSPARENT, radius, 0)
	Look.surface(self, Rect2(0.0, sink, size.x, plate_h),
		Paint.PRIMARY_BRONZE, Paint.PRIMARY_BRONZE, radius, 1)
	Look.surface(self, Rect2(1.0, sink + 1.0, size.x - 2.0, plate_h - 2.0),
		Paint.PRIMARY_LIP, Paint.PRIMARY_EDGE, radius - 1.0, 1)
	var inner := Rect2(2.0, sink + 2.0, size.x - 4.0, plate_h - 7.0)
	_draw_gold_reflection(inner, radius - 2.0, hover, is_pressed())
	if not is_pressed():
		Look.surface(self, Rect2(inner.position.x + 10.0, inner.position.y + 1.5,
			inner.size.x - 20.0, 2.0), Color(1.0, 1.0, 1.0, 0.28 if hover else 0.20),
			Color.TRANSPARENT, 1.0, 0)
	if focus:
		Look.surface(self, Rect2(0.0, 0.0, size.x, plate_h + 1.0),
			Color.TRANSPARENT, Paint.PRIMARY_INK, radius + 1.0, 3)
		Look.surface(self, Rect2(3.5, 3.5, size.x - 7.0, plate_h - 5.0),
			Color.TRANSPARENT, Paint.FOCUS, radius - 2.0, 2)


## 金属反光：上半段由亮金压向暖橙，下半段从琥珀色回亮，底边收进深铜色倒角。
func _draw_gold_reflection(rect: Rect2, radius: float, hover: bool, pressed: bool) -> void:
	var h := maxi(1, int(round(rect.size.y)))
	var r := minf(radius, rect.size.y * 0.5)
	for i in h:
		var t := (float(i) + 0.5) / float(h)
		var color: Color
		if t < 0.43:
			color = Paint.PRIMARY_TOP.lerp(Paint.PRIMARY_UPPER, t / 0.43)
		else:
			color = Paint.PRIMARY_LOWER.lerp(Paint.PRIMARY_LOWER_LIGHT, (t - 0.43) / 0.57)
		if hover:
			color = color.lightened(0.08)
		if pressed:
			color = color.darkened(0.10)
		var y := float(i) + 0.5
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
			draw_rect(Rect2(x0, rect.position.y + float(i), x1 - x0, 1.0), color)


func _draw_adjust(hover: bool, focus: bool, sink: float) -> void:
	var rect := Rect2(Vector2.ZERO, size)
	if hover:
		draw_rect(rect, Color(1, 1, 1, 0.07))
	if focus:
		Look.draw_border_rect(self, rect, Paint.FOCUS, 1.5)
	var lit := hover or focus
	var color := Paint.GOLD_SOFT if lit else Paint.GOLD
	var text := String(payload.get("text", "调整编队"))
	Look.draw_text_left_v(self, 6.0, Rect2(0.0, 0.0, size.x, size.y), text, 12, color, 2, false, 0.0, sink)
	var w := Look.text_size(text, 12, 2).x
	Look.draw_icon(self, "chevron_right", Vector2(8.0 + w + 8.0, size.y * 0.5 + sink), 9.0, color, 2.0)


func _draw_slot(hover: bool, focus: bool) -> void:
	var center := Vector2(size.x * 0.5, size.y * 0.5 - 1.0)
	var outer_r := minf(size.x, size.y) * 0.5 - 1.0
	var inner_r := outer_r - 4.0
	var ring_top: Color
	var ring_bottom: Color
	var outline: Color
	var inner_edge: Color
	if selected:
		ring_top = Paint.PRIMARY_TOP
		ring_bottom = Paint.PRIMARY_LOWER_LIGHT
		outline = Paint.PRIMARY_BRONZE
		inner_edge = Paint.PRIMARY_BRONZE
	else:
		ring_top = Paint.OPTION_HOVER_TOP if hover else Paint.OPTION_TOP
		ring_bottom = Paint.OPTION_HOVER_BOTTOM if hover else Paint.OPTION_BOTTOM
		outline = Paint.SELECTED_EDGE.darkened(0.22) if hover else Paint.LINE
		inner_edge = Paint.BG
	# 圆形投影、金属外沿与渐变圆环，头像以内圈精确裁成圆形。
	draw_circle(center + Vector2(0.0, 2.0), outer_r, Paint.SHADOW, true, -1.0, true)
	draw_circle(center, outer_r, outline, true, -1.0, true)
	Finish.ring_gradient(self, center, outer_r - 1.0, inner_r + 1.0, ring_top, ring_bottom)
	draw_circle(center, inner_r + 1.0, inner_edge, true, -1.0, true)
	var portrait: Texture2D = payload.get("portrait")
	if portrait != null:
		_draw_round_portrait(center, inner_r, portrait)
	else:
		draw_circle(center, inner_r, Paint.ROW, true, -1.0, true)
		_draw_person_placeholder(center)
	# 上沿反光与内沿细线让圆框保持金属倒角。
	draw_arc(center, outer_r - 2.25, PI * 1.08, PI * 1.92, 24,
		Color(1.0, 1.0, 1.0, 0.38 if (selected or hover) else 0.24), 1.1, true)
	draw_arc(center, inner_r - 0.25, 0.0, TAU, 48, Color(0.02, 0.04, 0.14, 0.45), 1.0, true)
	if focus:
		draw_arc(center, outer_r - 0.5, 0.0, TAU, 56,
			Paint.WHITE if selected else Paint.FOCUS, 2.0, true)


func _draw_round_portrait(center: Vector2, radius: float, portrait: Texture2D) -> void:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var segments := 56
	for i in segments:
		var angle := TAU * float(i) / float(segments)
		var direction := Vector2(cos(angle), sin(angle))
		points.append(center + direction * radius)
		colors.append(Color.WHITE)
		uvs.append(Vector2(0.5, 0.5) + direction * 0.5)
	draw_polygon(points, colors, uvs, portrait)


func _draw_function(hover: bool, focus: bool, sink: float) -> void:
	var tile := Rect2(4.0, 4.0 + sink, size.x - 8.0, size.y - 10.0 - sink)
	var hot := hover or focus
	Finish.beveled(self, tile, 10,
		Paint.OPTION_HOVER_TOP if hot else Paint.OPTION_TOP,
		Paint.OPTION_HOVER_BOTTOM if hot else Paint.OPTION_BOTTOM,
		Paint.FOCUS if focus else (Paint.SELECTED_EDGE.darkened(0.18) if hover else Paint.LINE),
		2 if focus else 1, 0.16 if hot else 0.10, 2.0)
	var icon_key := String(payload.get("icon", "book"))
	var label := String(payload.get("name", ""))
	var icon_size := 24.0
	var gap := 6.0
	var total := icon_size + gap + Look.text_size(label, 14, 2).x
	var start := tile.position.x + (tile.size.x - total) * 0.5
	var cy := tile.position.y + tile.size.y * 0.5
	var color := Paint.GOLD_SOFT if (hover or focus) else Paint.INK
	Look.draw_icon(self, icon_key, Vector2(start + icon_size * 0.5, cy), icon_size, color, 2.0)
	Look.draw_text_left_v(self, start + icon_size + gap,
		Rect2(0.0, tile.position.y, 0.0, tile.size.y), label, 14, color, 2)


func _draw_dialog_button(hover: bool, focus: bool, sink: float, primary: bool) -> void:
	if primary:
		_draw_gold_plate(hover, focus, sink, 9.0)
		var label := String(payload.get("text", ""))
		Look.draw_text_centered(self, Rect2(0.0, 0.0, size.x, size.y - 3.0),
			label, 16, Paint.PRIMARY_EDGE, 2, false, 0.0, sink + 1.0)
		Look.draw_text_centered(self, Rect2(0.0, 0.0, size.x, size.y - 3.0),
			label, 16, Paint.PRIMARY_INK, 2, false, 0.0, sink)
	else:
		var hot := hover or focus
		Finish.beveled(self, Rect2(0.0, sink, size.x, size.y - 2.0 - sink), 9,
			Paint.OPTION_HOVER_TOP if hot else Paint.OPTION_TOP,
			Paint.OPTION_HOVER_BOTTOM if hot else Paint.OPTION_BOTTOM,
			Paint.FOCUS if focus else (Paint.SELECTED_EDGE.darkened(0.18) if hover else Paint.LINE),
			2 if focus else 1, 0.14 if hot else 0.08, 2.0)
		Look.draw_text_centered(self, Rect2(0.0, 0.0, size.x, size.y - 2.0),
			String(payload.get("text", "")), 15, Paint.INK, 1, false, 0.0, sink)


func _draw_dialog_close(hover: bool, focus: bool) -> void:
	Finish.beveled(self, Rect2(0.0, 0.0, size.x, size.y - 2.0), 8,
		Paint.OPTION_HOVER_TOP if hover else Paint.OPTION_TOP,
		Paint.PANEL_SOFT if hover else Paint.PANEL,
		Paint.FOCUS if focus else Paint.LINE, 2 if focus else 1, 0.14 if hover else 0.08, 2.0)
	Look.draw_icon(self, "close", Vector2(size.x * 0.5, (size.y - 2.0) * 0.5), 14.0,
		Paint.WHITE if hover else Paint.MUTED, 2.0)


func _draw_outfit_card(hover: bool, focus: bool, sink: float) -> void:
	var rect := Rect2(0.0, sink, size.x, size.y - 3.0 - sink)
	var top: Color
	var bottom: Color
	var edge: Color
	if selected:
		top = Paint.SELECTED_HOVER
		bottom = Paint.SELECTED
		edge = Paint.SELECTED_EDGE
	else:
		top = Paint.OPTION_HOVER_TOP if hover else Paint.OPTION_TOP
		bottom = Paint.OPTION_HOVER_BOTTOM if hover else Paint.OPTION_BOTTOM
		edge = Paint.SELECTED_EDGE.darkened(0.18) if hover else Paint.LINE
	Finish.beveled(self, rect, 10, top, bottom, Paint.FOCUS if focus else edge,
		3 if selected else (2 if focus else 1), 0.18 if (selected or hover) else 0.08, 3.0)
	draw_rect(Rect2(16.0, 10.0 + sink, size.x - 32.0, 132.0), Color(1, 1, 1, 0.035))
	Look.draw_ellipse(self, Vector2(size.x * 0.5, 138.0 + sink), 40.0, 7.0, Color(0.02, 0.04, 0.08, 0.5), 20)
	var tex: Texture2D = payload.get("texture")
	if tex != null:
		draw_texture_rect(tex, Rect2((size.x - 122.0) * 0.5, 14.0 + sink, 122.0, 122.0), false)
	else:
		_draw_person_placeholder(Vector2(size.x * 0.5, 76.0 + sink))
	if selected:
		Look.draw_icon(self, "check", Vector2(size.x - 18.0, 18.0), 13.0, Paint.GOLD, 2.5)
	var label := String(payload.get("label", ""))
	Look.draw_text_centered(self, Rect2(0.0, 146.0, size.x, 28.0), label, 17, Paint.INK, 2, false, 0.0, sink)
	var blurb := String(payload.get("blurb", ""))
	var lines := blurb.split("  ", false)
	var baseline := 188.0
	for line in lines:
		if baseline > 216.0:
			break
		Look.draw_text_centered(self, Rect2(6.0, baseline - 12.0, size.x - 12.0, 16.0),
			line, 11, Paint.MUTED, 0, false, 0.0, sink)
		baseline += 16.0


func _draw_team_row(hover: bool, focus: bool, sink: float) -> void:
	var tile_h := size.y - 2.0
	var rect := Rect2(0.0, sink, size.x, tile_h - sink)
	var top: Color
	var bottom: Color
	if selected:
		top = Paint.SELECTED_HOVER
		bottom = Paint.SELECTED
	else:
		top = Paint.OPTION_HOVER_TOP if hover else Paint.OPTION_TOP
		bottom = Paint.OPTION_HOVER_BOTTOM if hover else Paint.OPTION_BOTTOM
	var edge := Paint.FOCUS if focus else (Paint.SELECTED_EDGE if selected else Paint.LINE)
	Finish.beveled(self, rect, 7, top, bottom, edge, 2 if (focus or selected) else 1,
		0.18 if (selected or hover) else 0.08, 2.0)
	if selected:
		Look.surface(self, Rect2(3.0, sink + 6.0, 3.0, tile_h - 12.0), Paint.PRIMARY,
			Color.TRANSPARENT, 2.0, 0)
	var portrait: Texture2D = payload.get("portrait")
	var img_rect := Rect2(12.0, 3.0 + sink, 34.0, 34.0)
	if portrait != null:
		draw_texture_rect(portrait, img_rect, false)
	else:
		draw_rect(img_rect, Paint.ROW)
		_draw_person_placeholder(img_rect.get_center())
	var name_text := String(payload.get("name", ""))
	Look.draw_text_left_v(self, 56.0, Rect2(0.0, 0.0, size.x, tile_h), name_text, 15, Paint.INK, 2, false, 0.0, sink)
	var name_w := Look.text_size(name_text, 15, 2).x
	Look.draw_text_left_v(self, 56.0 + name_w + 10.0, Rect2(0.0, 0.0, size.x, tile_h),
		String(payload.get("level", "")), 12, Paint.MUTED, 0, false, 0.0, sink)
	var tag := "当前首发" if selected else "设为首发"
	var tag_w := Look.text_size(tag, 12, 2 if selected else 1).x
	Look.draw_text_left_v(self, size.x - 14.0 - tag_w, Rect2(0.0, 0.0, size.x, tile_h),
		tag, 12, Paint.GOLD_SOFT if selected else Paint.MUTED, 2 if selected else 1, false, 0.0, sink)

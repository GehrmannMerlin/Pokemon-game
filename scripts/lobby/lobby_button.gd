extends Button
## 大厅自绘按钮。所有可点击/可聚焦区域都走同一套按下、悬停、焦点与选中绘制。
## variant 决定外形；item_id 与 payload 只携带大厅稳定 ID 与展示数据。

const Look = preload("res://scripts/lobby/lobby_skin.gd")
const Paint = preload("res://scripts/lobby/lobby_palette.gd")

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


## 亮红实底按钮：统一 #D61B3C + 深红描边 + 浅金焦点环，不使用渐变。
func _flat_fill(rect: Rect2, radius: int, hover: bool, focus: bool, sink: float = 0.0,
		focus_color: Color = Paint.FOCUS) -> void:
	var fill := Paint.FLAT_BUTTON_HOVER if hover else Paint.CRIMSON
	if is_pressed():
		fill = Paint.CRIMSON_DARK
	var box := Rect2(rect.position.x, rect.position.y + sink, rect.size.x, rect.size.y)
	Look.surface(self, box, fill, Paint.CRIMSON_DARK, radius, 2)
	if focus:
		Look.surface(self, Rect2(box.position.x - 3.0, box.position.y - 3.0,
			box.size.x + 6.0, box.size.y + 6.0), Color.TRANSPARENT, focus_color, radius + 3, 2)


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
		_:
			Look.surface(self, Rect2(Vector2.ZERO, size), Paint.PANEL)


func _draw_profile(hover: bool, focus: bool, sink: float) -> void:
	_flat_fill(Rect2(0.0, 0.0, size.x, size.y), 8, hover, focus, sink)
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
		level_text, 12, Paint.INK, 2, false, 0.0, sink)
	Look.draw_icon(self, "caret_down", Vector2(size.x - 16.0, 24.0 + sink), 12.0, Paint.INK)


func _draw_person_placeholder(center: Vector2) -> void:
	draw_circle(center + Vector2(0.0, -5.0), 8.0, Paint.PLACEHOLDER)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-13.0, 15.0), center + Vector2(-10.0, 3.0),
		center + Vector2(10.0, 3.0), center + Vector2(13.0, 15.0)]), Paint.PLACEHOLDER)


func _draw_story(hover: bool, focus: bool, sink: float) -> void:
	_flat_fill(Rect2(0.0, 0.0, size.x, size.y), 8, hover, focus, sink)
	Look.draw_icon(self, "map", Vector2(23.0, 20.0 + sink), 17.0, Paint.INK, 2.0)
	Look.draw_text_left_v(self, 38.0, Rect2(0.0, 0.0, size.x, size.y),
		String(payload.get("text", "剧情模式")), 15, Paint.INK, 2, false, 0.0, sink)


func _draw_chip() -> void:
	Look.surface(self, Rect2(Vector2.ZERO, size), Paint.CRIMSON, Paint.CRIMSON_DARK, 8, 2)
	var icon_key := String(payload.get("icon", "coin"))
	Look.draw_icon(self, icon_key, Vector2(20.0, size.y * 0.5), 18.0,
		payload.get("icon_color", Paint.GOLD), 2.0)
	Look.draw_text_left_v(self, 34.0, Rect2(0.0, 0.0, size.x, size.y),
		String(payload.get("text", "")), 14, Paint.INK, 2)


func _draw_gear(hover: bool, focus: bool) -> void:
	_flat_fill(Rect2(Vector2.ZERO, size), 8, hover, focus)
	Look.draw_icon(self, "gear", size * 0.5, 22.0, Paint.INK, 2.0)


func _draw_mode(hover: bool, focus: bool, sink: float) -> void:
	var text_h := size.y - 2.0
	var fill := Paint.FLAT_BUTTON_HOVER if hover else Paint.CRIMSON
	if is_pressed():
		fill = Paint.CRIMSON_DARK
	Look.surface(self, Rect2(0.0, sink, size.x, text_h), fill, Paint.CRIMSON_DARK, 9, 2)
	if selected:
		Look.surface(self, Rect2(2.0, sink + 2.0, size.x - 4.0, text_h - 4.0),
			Color.TRANSPARENT, Paint.PRIMARY_EDGE, 7, 2)
	if focus:
		Look.surface(self, Rect2(-3.0, sink - 3.0, size.x + 6.0, text_h + 6.0),
			Color.TRANSPARENT, Paint.INK_BLACK, 12, 2)
	var cy := text_h * 0.5 + sink
	Look.draw_icon(self, String(payload.get("icon", "gym")), Vector2(33.0, cy), 18.0, Paint.INK, 2.0)
	Look.draw_text_left_v(self, 54.0, Rect2(0.0, 0.0, size.x, text_h),
		String(payload.get("name", "")), 16, Paint.INK, 2 if selected else 0, false, 0.0, sink)
	var summary := String(payload.get("summary", ""))
	if not summary.is_empty():
		var baseline := Look.baseline_for(Rect2(0.0, 0.0, size.x, text_h), 12, 0, false, sink)
		Look.draw_text_right(self, size.x - (44.0 if selected else 18.0), baseline, summary, 12,
			Paint.INK, 0)
	if selected:
		Look.draw_icon(self, "arrow_right", Vector2(size.x - 28.0, cy), 13.0, Paint.WHITE)


func _draw_mode_toggle(hover: bool, focus: bool, sink: float) -> void:
	var expanded := bool(payload.get("expanded", false))
	var height := size.y - 2.0
	var radius := int(roundf(height * 0.5))
	var fill := Paint.FLAT_BUTTON_HOVER if (hover or expanded) else Paint.CRIMSON
	if is_pressed():
		fill = Paint.CRIMSON_DARK
	Look.surface(self, Rect2(0.0, sink, size.x, height), fill, Paint.CRIMSON_DARK, radius, 2)
	if focus:
		Look.surface(self, Rect2(-3.0, sink - 3.0, size.x + 6.0, height + 6.0),
			Color.TRANSPARENT, Paint.INK_BLACK, radius + 3, 2)
	var label := String(payload.get("text", "切换模式"))
	var color := Paint.INK
	var text_w := Look.text_size(label, 12, 2).x
	var icon_size := 9.0
	var gap := 5.0
	var start := (size.x - text_w - gap - icon_size) * 0.5
	var cy := sink + height * 0.5
	Look.draw_text_left_v(self, start, Rect2(0.0, 0.0, size.x, height), label, 12, color, 2, false, 0.0, sink)
	Look.draw_icon(self, "caret_up" if expanded else "caret_down",
		Vector2(start + text_w + gap + icon_size * 0.5, cy), icon_size, color, 2.0)


func _draw_main(hover: bool, focus: bool, sink: float) -> void:
	_draw_primary_plate(hover, focus, sink, 10.0, Paint.INK_BLACK)
	var label := String(payload.get("text", ""))
	var text_rect := Rect2(0.0, 0.0, size.x - 8.0, size.y - 3.0)
	Look.draw_text_centered(self, text_rect, label, 20, Paint.PRIMARY_EDGE, 2, false, 0.0, sink + 1.0)
	Look.draw_text_centered(self, text_rect, label, 20, Paint.PRIMARY_INK, 2, false, 0.0, sink)
	if not bool(payload.get("loading", false)):
		var arrow_center := Vector2(size.x - 28.0, (size.y - 3.0) * 0.5 + sink)
		Look.draw_icon(self, "double_chevron", arrow_center + Vector2(0.0, 1.0), 16.0,
			Paint.PRIMARY_EDGE, 3.0)
		Look.draw_icon(self, "double_chevron", arrow_center, 16.0, Paint.PRIMARY_INK, 3.0)


func _draw_primary_plate(hover: bool, focus: bool, sink: float, radius: float = 10.0,
		focus_color: Color = Paint.INK_BLACK) -> void:
	var plate_h := size.y - 3.0
	# 纯色亮红牌：同一块 #D61B3C，只用深红描边与浅金焦点环，不做渐变。
	var fill := Paint.FLAT_BUTTON_HOVER if hover else Paint.CRIMSON
	if is_pressed():
		fill = Paint.CRIMSON_DARK
	Look.surface(self, Rect2(0.0, sink, size.x, plate_h), fill, Paint.PRIMARY_EDGE, int(radius), 2)
	if focus:
		Look.surface(self, Rect2(-3.0, sink - 3.0, size.x + 6.0, plate_h + 6.0),
			Color.TRANSPARENT, focus_color, int(radius) + 3, 2)


func _draw_adjust(hover: bool, focus: bool, sink: float) -> void:
	_flat_fill(Rect2(0.0, 0.0, size.x, size.y), 6, hover, focus, sink)
	var color := Paint.INK
	var text := String(payload.get("text", "调整编队"))
	Look.draw_text_left_v(self, 6.0, Rect2(0.0, 0.0, size.x, size.y), text, 12, color, 2, false, 0.0, sink)
	var w := Look.text_size(text, 12, 2).x
	Look.draw_icon(self, "chevron_right", Vector2(8.0 + w + 8.0, size.y * 0.5 + sink), 9.0, color, 2.0)


func _draw_slot(hover: bool, focus: bool) -> void:
	var center := Vector2(size.x * 0.5, size.y * 0.5 - 1.0)
	var outer_r := minf(size.x, size.y) * 0.5 - 1.0
	var inner_r := outer_r - 4.0
	var ring_color := Paint.FLAT_BUTTON_HOVER if hover else Paint.CRIMSON
	var outline := Paint.PRIMARY_EDGE if selected else Paint.CRIMSON_DARK
	var inner_edge := Paint.PRIMARY_EDGE if selected else Paint.CRIMSON_DARK
	# 纯色亮红圆环；当前首发用浅粉外沿标出，头像以内圈精确裁成圆形。
	draw_circle(center + Vector2(0.0, 2.0), outer_r, Paint.SHADOW, true, -1.0, true)
	draw_circle(center, outer_r, outline, true, -1.0, true)
	draw_circle(center, outer_r - 1.0, ring_color, true, -1.0, true)
	draw_circle(center, inner_r + 1.0, inner_edge, true, -1.0, true)
	var portrait: Texture2D = payload.get("portrait")
	if portrait != null:
		_draw_round_portrait(center, inner_r, portrait)
	else:
		draw_circle(center, inner_r, Paint.ROW, true, -1.0, true)
		_draw_person_placeholder(center)
	# 上沿反光与内沿细线保留圆框的层次。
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
	_flat_fill(tile, 10, hover, focus, 0.0, Paint.INK_BLACK)
	var icon_key := String(payload.get("icon", "book"))
	var label := String(payload.get("name", ""))
	var icon_size := 24.0
	var gap := 6.0
	var total := icon_size + gap + Look.text_size(label, 14, 2).x
	var start := tile.position.x + (tile.size.x - total) * 0.5
	var cy := tile.position.y + tile.size.y * 0.5
	var color := Paint.INK
	Look.draw_icon(self, icon_key, Vector2(start + icon_size * 0.5, cy), icon_size, color, 2.0)
	Look.draw_text_left_v(self, start + icon_size + gap,
		Rect2(0.0, tile.position.y, 0.0, tile.size.y), label, 14, color, 2)


func _draw_dialog_button(hover: bool, focus: bool, sink: float, primary: bool) -> void:
	if primary:
		_draw_primary_plate(hover, focus, sink, 9.0, Paint.FOCUS)
		var label := String(payload.get("text", ""))
		Look.draw_text_centered(self, Rect2(0.0, 0.0, size.x, size.y - 3.0),
			label, 16, Paint.PRIMARY_EDGE, 2, false, 0.0, sink + 1.0)
		Look.draw_text_centered(self, Rect2(0.0, 0.0, size.x, size.y - 3.0),
			label, 16, Paint.PRIMARY_INK, 2, false, 0.0, sink)
	else:
		_flat_fill(Rect2(0.0, 0.0, size.x, size.y - 2.0), 9, hover, focus, sink, Paint.FOCUS)
		Look.draw_text_centered(self, Rect2(0.0, 0.0, size.x, size.y - 2.0),
			String(payload.get("text", "")), 15, Paint.INK, 1, false, 0.0, sink)


func _draw_dialog_close(hover: bool, focus: bool) -> void:
	var fill := Paint.FLAT_BUTTON_HOVER if hover else Paint.CRIMSON
	Look.surface(self, Rect2(0.0, 0.0, size.x, size.y - 2.0), fill, Paint.CRIMSON_DARK, 8, 2)
	if focus:
		Look.surface(self, Rect2(-3.0, -3.0, size.x + 6.0, size.y + 4.0),
			Color.TRANSPARENT, Paint.FOCUS, 11, 2)
	Look.draw_icon(self, "close", Vector2(size.x * 0.5, (size.y - 2.0) * 0.5), 14.0,
		Paint.WHITE, 2.0)


func _draw_outfit_card(hover: bool, focus: bool, sink: float) -> void:
	var rect := Rect2(0.0, sink, size.x, size.y - 3.0 - sink)
	var fill := Paint.FLAT_BUTTON_HOVER if hover else Paint.CRIMSON
	Look.surface(self, rect, fill, Paint.PRIMARY_EDGE if selected else Paint.CRIMSON_DARK, 10,
		3 if selected else 2)
	if focus:
		Look.surface(self, Rect2(-3.0, sink - 3.0, size.x + 6.0, size.y + 3.0),
			Color.TRANSPARENT, Paint.FOCUS, 13, 2)
	draw_rect(Rect2(16.0, 10.0 + sink, size.x - 32.0, 132.0), Color(1, 1, 1, 0.10))
	Look.draw_ellipse(self, Vector2(size.x * 0.5, 138.0 + sink), 40.0, 7.0, Color(0.02, 0.04, 0.08, 0.42), 20)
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
			line, 11, Paint.INK, 0, false, 0.0, sink)
		baseline += 16.0

extends Button
## 竞技海报风格通用按钮：创建向导、选队、资料编辑与剧情槽共用。
## 只负责绘制和状态展示，业务含义由 variant / payload 提供。

const Look = preload("res://scripts/lobby/lobby_skin.gd")
const Paint = preload("res://scripts/lobby/lobby_palette.gd")
const Finish = preload("res://scripts/lobby/lobby_finish.gd")
const TypeArt = preload("res://scripts/playtest/type_art.gd")
const Kit = preload("res://scripts/ui/ui_kit.gd")
static var _sky_boxes: Dictionary = {}

var variant := "primary"
var payload: Dictionary = {}
var selected := false
var disabled_reason := ""
var dimmed := false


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


func setup(new_variant: String, new_payload: Dictionary = {}, new_selected: bool = false) -> void:
	variant = new_variant
	payload = new_payload
	selected = new_selected
	queue_redraw()


func update_payload(new_payload: Dictionary) -> void:
	payload = new_payload
	queue_redraw()


func set_selected(value: bool) -> void:
	if selected == value:
		return
	selected = value
	queue_redraw()


func _fit(text: String, max_width: float, font_size: int, weight: int = 0, italic: bool = false) -> String:
	if Look.text_size(text, font_size, weight, italic).x <= max_width:
		return text
	var out := text
	while out.length() > 1 and Look.text_size(out + "…", font_size, weight, italic).x > max_width:
		out = out.substr(0, out.length() - 1)
	return out + "…"


func _sink() -> float:
	return 1.0 if is_pressed() and not disabled else 0.0


func _draw() -> void:
	var hover := is_hovered() and not disabled
	var focus := has_focus()
	match variant:
		"primary":
			_draw_action(hover, focus, _sink(), true)
		"secondary":
			_draw_action(hover, focus, _sink(), false)
		"chip":
			_draw_chip(hover, focus, _sink())
		"card":
			_draw_card(hover, focus, _sink())
		"avatar":
			_draw_avatar(hover, focus, _sink())
		"choice":
			_draw_choice(hover, focus, _sink())
		"slot":
			_draw_slot(hover, focus, _sink())
		"mon":
			_draw_mon(hover, focus, _sink())
		"remove":
			_draw_remove(hover, focus)
		"step":
			_draw_step(focus)
		"move_primary":
			_draw_move_action(hover, focus, _sink(), true)
		"move_secondary":
			_draw_move_action(hover, focus, _sink(), false)
		"move_chip":
			_draw_move_chip(hover, focus, _sink())
		"move_slot":
			_draw_move_slot(hover, focus, _sink())
		"sky_hero":
			_draw_sky_hero(hover, focus, _sink())
		"sky_side":
			_draw_sky_side(hover, focus, _sink())
		"sky_pill":
			_draw_sky_pill(hover, focus, _sink())
		"sky_primary":
			_draw_sky_action(hover, focus, _sink(), true)
		"sky_secondary":
			_draw_sky_action(hover, focus, _sink(), false)
		_:
			draw_rect(Rect2(Vector2.ZERO, size), Look.PANEL)


func _draw_blue_plate(hover: bool, focus: bool, sink: float, radius: float, secondary: bool = false) -> void:
	var plate_h := size.y - 3.0
	var top: Color
	var upper: Color
	var lower: Color
	var reflect: Color
	var rim: Color
	if disabled:
		top = Color("#C7D2E8")
		upper = Color("#B7C4DF")
		lower = Color("#A6B5D3")
		reflect = Color("#B6C3DE")
		rim = Color("#DCE4F4")
	else:
		top = Paint.OPTION_TOP if secondary else Paint.METAL_TOP
		upper = Paint.ROW if secondary else Paint.METAL_HIGH
		lower = Paint.OPTION_BOTTOM if secondary else Paint.METAL_LOW
		reflect = Paint.OPTION_HOVER_BOTTOM if secondary else Paint.METAL_REFLECT
		rim = Paint.LINE if secondary else Paint.METAL_EDGE
	var shell := Color("#8E9CBE") if disabled else Paint.METAL_BRONZE
	var lip := Color("#AFBCDA") if disabled else Paint.METAL_LIP
	Look.surface(self, Rect2(0.0, sink + 2.0, size.x, plate_h),
		Paint.SHADOW, Color.TRANSPARENT, radius, 0)
	Look.surface(self, Rect2(0.0, sink, size.x, plate_h), shell, shell, radius, 1)
	Look.surface(self, Rect2(1.0, sink + 1.0, size.x - 2.0, plate_h - 2.0),
		lip, rim, radius - 1.0, 1)
	var inner := Rect2(2.0, sink + 2.0, size.x - 4.0, plate_h - 7.0)
	Finish.metal_gradient(self, inner, radius - 2.0, top, upper, lower, reflect,
		hover and not disabled, is_pressed() and not disabled)
	if not is_pressed() and not disabled:
		Look.surface(self, Rect2(inner.position.x + 8.0, inner.position.y + 1.5,
			inner.size.x - 16.0, 1.6), Color(1.0, 1.0, 1.0, 0.26 if hover else 0.18),
			Color.TRANSPARENT, 1.0, 0)
	if focus:
		Look.surface(self, Rect2(0.0, 0.0, size.x, plate_h + 1.0),
			Color.TRANSPARENT, Paint.PRIMARY, radius + 1.0, 2)


func _draw_move_action(hover: bool, focus: bool, sink: float, primary: bool) -> void:
	_draw_blue_plate(hover, focus, sink, 10.0, not primary)
	var label := _fit(String(payload.get("text", "")), size.x - 24.0, 16, 2)
	var rect := Rect2(0.0, 0.0, size.x, size.y - 3.0)
	var shadow := Color("#91A1C3") if disabled else Paint.METAL_BRONZE
	Look.draw_text_centered(self, rect, label, 16, shadow, 2, false, 0.0, sink + 1.0)
	Look.draw_text_centered(self, rect, label, 16, Color("#F2F5FF") if disabled else Paint.WHITE,
		2, false, 0.0, sink)


func _draw_move_chip(hover: bool, focus: bool, sink: float) -> void:
	var text_h := size.y - 2.0
	var top := Paint.SELECTED_HOVER if selected else (Paint.METAL_HIGH if hover else Paint.OPTION_HOVER_TOP)
	var bottom := Paint.SELECTED if selected else (Paint.METAL_LOW if hover else Paint.OPTION_HOVER_BOTTOM)
	var edge := Paint.FOCUS if focus else (Paint.SELECTED_EDGE if selected else Paint.LINE)
	Finish.beveled(self, Rect2(0.0, sink, size.x, text_h - sink), 9, top, bottom, edge,
		2 if focus else 1, 0.18 if (selected or hover) else 0.12, 2.0)
	var label := String(payload.get("text", ""))
	var icon_type := String(payload.get("type_icon", ""))
	var caret := bool(payload.get("caret", false))
	var text_x := 10.0
	if not icon_type.is_empty():
		var icon: Texture2D = TypeArt.icon(icon_type)
		if icon != null:
			draw_texture_rect(icon, Rect2(7.0, (text_h - 18.0) * 0.5 + sink, 18.0, 18.0), false)
		text_x = 29.0
	if not caret and icon_type.is_empty():
		var centered := _fit(label, size.x - 16.0, 13, 1)
		Look.draw_text_centered(self, Rect2(0.0, 0.0, size.x, text_h), centered, 13,
			Paint.METAL_BRONZE, 1, false, 0.0, sink + 1.0)
		Look.draw_text_centered(self, Rect2(0.0, 0.0, size.x, text_h), centered, 13,
			Paint.WHITE, 1, false, 0.0, sink)
	else:
		var avail := size.x - text_x - (22.0 if caret else 8.0)
		var fitted := _fit(label, avail, 13, 1)
		Look.draw_text_left_v(self, text_x, Rect2(0.0, 0.0, size.x, text_h), fitted, 13,
			Paint.METAL_BRONZE, 1, false, 0.0, sink + 1.0)
		Look.draw_text_left_v(self, text_x, Rect2(0.0, 0.0, size.x, text_h), fitted, 13,
			Paint.WHITE, 1, false, 0.0, sink)
	if caret:
		Look.draw_icon(self, "caret_down", Vector2(size.x - 12.0, text_h * 0.5 + sink),
			8.0, Paint.WHITE, 1.5)


func _draw_move_slot(hover: bool, focus: bool, sink: float) -> void:
	_draw_blue_plate(hover, focus, sink, 9.0, not selected)
	var text_h := size.y - 3.0
	var label := String(payload.get("text", ""))
	var icon_type := String(payload.get("type_icon", ""))
	var text_x := 8.0
	if not icon_type.is_empty():
		var icon: Texture2D = TypeArt.icon(icon_type)
		if icon != null:
			draw_texture_rect(icon, Rect2(8.0, (text_h - 16.0) * 0.5 + sink, 16.0, 16.0), false)
		text_x = 28.0
	var fitted := _fit(label, size.x - text_x - 4.0, 12, 2)
	if icon_type.is_empty():
		Look.draw_text_centered(self, Rect2(0.0, 0.0, size.x, text_h), fitted, 12,
			Paint.METAL_BRONZE, 2, false, 0.0, sink + 1.0)
		Look.draw_text_centered(self, Rect2(0.0, 0.0, size.x, text_h), fitted, 12,
			Color("#F2F5FF") if disabled else Paint.WHITE, 2, false, 0.0, sink)
	else:
		Look.draw_text_left_v(self, text_x, Rect2(0.0, 0.0, size.x, text_h), fitted, 12,
			Paint.METAL_BRONZE, 2, false, 0.0, sink + 1.0)
		Look.draw_text_left_v(self, text_x, Rect2(0.0, 0.0, size.x, text_h), fitted, 12,
			Color("#F2F5FF") if disabled else Paint.WHITE, 2, false, 0.0, sink)


func _draw_action(hover: bool, focus: bool, sink: float, primary: bool) -> void:
	var r := Rect2(0, sink, size.x, size.y - sink)
	var fill := Look.ORANGE_HOVER if primary and hover else Look.ORANGE
	if not primary:
		fill = Look.ROW_HOVER if hover else Look.PANEL_SOFT
	if disabled:
		fill = Look.ROW if not primary else Color("#6B3A34")
	var edge := fill if primary else Look.LINE
	Look.surface(self, r, fill, Look.FOCUS if focus else edge, 8, 2 if focus else 1)
	var ink := Look.WHITE if (primary and not disabled) else Look.INK
	if disabled:
		ink = Look.FAINT
	var text_value := String(payload.get("text", ""))
	Look.draw_text_centered(self, r, _fit(text_value, size.x - 26.0, 16, 2), 16, ink, 2, false, 0, 0)
	if bool(payload.get("loading", false)):
		draw_circle(Vector2(14.0, size.y * 0.5), 3.0, Look.GOLD)


func _draw_chip(hover: bool, focus: bool, sink: float) -> void:
	var rect := Rect2(0.0, sink, size.x, size.y)
	draw_rect(rect, Look.ROW_HOVER if (hover or selected) else Look.ROW)
	if selected:
		Look.draw_border_rect(self, rect, Look.GOLD, 2.0)
	elif hover:
		Look.draw_border_rect(self, rect, Look.LINE, 1.0)
	if focus:
		Look.draw_border_rect(self, rect, Look.FOCUS, 2.0)
	var ink := Look.GOLD_SOFT if selected else Look.INK
	if disabled:
		ink = Look.FAINT
	var label := String(payload.get("text", ""))
	if bool(payload.get("caret", false)):
		Look.draw_text_left_v(self, 8.0, rect, _fit(label, size.x - 24.0, 13, 1), 13, ink, 1, false, 0.0, sink)
		Look.draw_icon(self, "caret_down", Vector2(size.x - 11.0, size.y * 0.5 + sink), 8.0, ink, 1.5)
	else:
		Look.draw_text_centered(self, rect, _fit(label, size.x - 12.0, 13, 1), 13, ink, 1)


func _draw_card(hover: bool, focus: bool, sink: float) -> void:
	var rect := Rect2(0.0, sink, size.x, size.y)
	var fill := Look.PANEL_SOFT if not (hover or selected) else Look.ROW_HOVER
	if selected:
		fill = Look.ROW_HOVER
	if dimmed:
		fill = Look.PANEL
	draw_rect(rect, fill)
	if selected:
		Look.draw_border_rect(self, rect, Look.GOLD, 2.5)
		draw_rect(Rect2(2.5, sink + 2.5, size.x - 5.0, 3.0), Look.ORANGE)
	elif hover:
		Look.draw_border_rect(self, rect, Look.FAINT, 1.5)
	else:
		Look.draw_border_rect(self, rect, Look.LINE, 1.0)
	if focus:
		Look.draw_border_rect(self, Rect2(-3.0, -3.0 + sink, size.x + 6.0, size.y + 6.0), Look.FOCUS, 2.5)
	var tex: Texture2D = payload.get("texture")
	var image_rect := Rect2(8.0, 8.0 + sink, size.x - 16.0, size.y - 54.0)
	if tex != null:
		var avail := image_rect.size
		var scale := minf(avail.x / float(tex.get_width()), avail.y / float(tex.get_height()))
		var draw_size := Vector2(tex.get_width(), tex.get_height()) * scale
		var dest := Rect2(image_rect.position + (avail - draw_size) * 0.5, draw_size)
		draw_texture_rect(tex, dest, false)
		if dimmed:
			draw_rect(dest, Color(0.04, 0.06, 0.1, 0.45))
	else:
		draw_rect(image_rect.grow(-8.0), Look.PANEL_SOFT)
		Look.draw_text_centered(self, image_rect, "缺图", 13, Look.MUTED, 1)
	var label := _fit(String(payload.get("label", "")), size.x - 14.0, 14, 2)
	Look.draw_text_centered(self, Rect2(4.0, size.y - 44.0 + sink, size.x - 8.0, 22.0), label, 14,
		Look.GOLD_SOFT if selected else Look.INK, 2)
	var sub := String(payload.get("sub", ""))
	if not sub.is_empty():
		Look.draw_text_centered(self, Rect2(4.0, size.y - 23.0 + sink, size.x - 8.0, 18.0),
			_fit(sub, size.x - 14.0, 11, 0), 11, Look.MUTED, 0)
	var region_text := String(payload.get("badge", ""))
	if not region_text.is_empty():
		var badge_w := maxf(36.0, Look.text_size(region_text, 11, 2).x + 14.0)
		var badge := Rect2(size.x - badge_w - 5.0, 5.0 + sink, badge_w, 20.0)
		draw_rect(badge, Look.ORANGE if selected else Look.PANEL)
		Look.draw_text_centered(self, badge, region_text, 11, Look.WHITE, 2)
	if bool(payload.get("missing", false)):
		Look.draw_text_centered(self, image_rect, "备用", 12, Look.GOLD_SOFT, 2)


func _draw_avatar(hover: bool, focus: bool, sink: float) -> void:
	var rect := Rect2(0.0, sink, size.x, size.y)
	draw_rect(rect, Look.ROW_HOVER if (hover or selected) else Look.ROW)
	if selected:
		Look.draw_border_rect(self, rect, Look.GOLD, 2.5)
	elif hover:
		Look.draw_border_rect(self, rect, Look.FAINT, 1.5)
	if focus:
		Look.draw_border_rect(self, rect, Look.FOCUS, 2.0)
	var tex: Texture2D = payload.get("texture")
	var image_rect := Rect2(7.0, 6.0 + sink, size.x - 14.0, size.y - 28.0)
	if tex != null:
		var avail := image_rect.size
		var scale := minf(avail.x / float(tex.get_width()), avail.y / float(tex.get_height()))
		var draw_size := Vector2(tex.get_width(), tex.get_height()) * scale
		draw_texture_rect(tex, Rect2(image_rect.position + (avail - draw_size) * 0.5, draw_size), false)
	else:
		draw_rect(image_rect, Look.PANEL_SOFT)
	var label := _fit(String(payload.get("label", "")), size.x - 8.0, 12, 2)
	Look.draw_text_centered(self, Rect2(2.0, size.y - 26.0 + sink, size.x - 4.0, 22.0), label, 12,
		Look.GOLD_SOFT if selected else Look.INK, 2)
	if bool(payload.get("selected_outfit", false)):
		var dot := Vector2(size.x - 12.0, 12.0 + sink)
		draw_circle(dot, 5.0, Look.ORANGE)
		draw_circle(dot, 2.0, Look.WHITE)


func _draw_choice(hover: bool, focus: bool, sink: float) -> void:
	var rect := Rect2(0.0, sink, size.x, size.y)
	draw_rect(rect, Look.ROW_HOVER if (hover or selected) else Look.ROW)
	if selected:
		Look.draw_border_rect(self, rect, Look.ORANGE_HOVER, 2.0)
		draw_rect(Rect2(2.0, sink + 2.0, 4.0, size.y - 4.0), Look.ORANGE)
	elif hover:
		Look.draw_border_rect(self, rect, Look.LINE, 1.0)
	if focus:
		Look.draw_border_rect(self, rect, Look.FOCUS, 2.0)
	if disabled:
		draw_rect(rect, Color(0.04, 0.06, 0.1, 0.45))
	# 单选标记
	var mark := Vector2(19.0, size.y * 0.5 + sink)
	draw_arc(mark, 7.0, 0.0, TAU, 20, Look.GOLD if selected else Look.FAINT, 2.0, false)
	if selected:
		draw_circle(mark, 3.5, Look.GOLD)
	var text_x := 36.0
	var label := String(payload.get("label", ""))
	Look.draw_text_left_v(self, text_x, rect, _fit(label, size.x - text_x - 58.0, 15, 2), 15,
		Look.INK if not disabled else Look.FAINT, 2, false, 0.0, sink)
	if bool(payload.get("hidden", false)):
		var tag_rect := Rect2(size.x - 56.0, size.y * 0.5 - 10.0 + sink, 46.0, 20.0)
		draw_rect(tag_rect, Look.DEEP_RED)
		Look.draw_text_centered(self, tag_rect, "隐藏", 11, Look.WHITE, 2)
	var detail := String(payload.get("sub", ""))
	if not detail.is_empty():
		Look.draw_text_centered(self, rect, _fit(detail, size.x - text_x - 12.0, 11, 0), 11, Look.MUTED, 0)


func _draw_slot(hover: bool, focus: bool, sink: float) -> void:
	var rect := Rect2(0.0, sink, size.x, size.y)
	draw_rect(rect, Look.ROW_HOVER if (hover or selected) else Look.ROW)
	if selected:
		Look.draw_border_rect(self, rect, Look.GOLD, 2.5)
	elif hover:
		Look.draw_border_rect(self, rect, Look.FAINT, 1.5)
	else:
		Look.draw_border_rect(self, rect, Look.LINE, 1.0)
	if focus:
		Look.draw_border_rect(self, Rect2(-3.0, -3.0 + sink, size.x + 6.0, size.y + 6.0), Look.FOCUS, 2.0)
	var empty := bool(payload.get("empty", false))
	if empty:
		Look.draw_text_centered(self, rect, "空位", 12, Look.FAINT, 1)
	else:
		var tex: Texture2D = payload.get("texture")
		var image_rect := Rect2(5.0, 5.0 + sink, 34.0, 34.0)
		draw_rect(image_rect, Look.BG)
		if tex != null:
			var scale := minf(image_rect.size.x / float(tex.get_width()), image_rect.size.y / float(tex.get_height()))
			var draw_size := Vector2(tex.get_width(), tex.get_height()) * scale
			draw_texture_rect(tex, Rect2(image_rect.position + (image_rect.size - draw_size) * 0.5, draw_size), false)
		var text_x := 40.0
		var text_w := maxf(24.0, size.x - text_x - 2.0)
		var name_text := _fit(String(payload.get("name", "")), text_w, 11, 2)
		Look.draw_text_left_v(self, text_x, Rect2(0.0, 4.0 + sink, size.x, 22.0), name_text, 11, Look.INK, 2)
		var ability := _fit(String(payload.get("ability", "")), text_w, 10, 0)
		Look.draw_text_left_v(self, text_x, Rect2(0.0, 23.0 + sink, size.x, 22.0), ability, 10,
			Look.GOLD_SOFT if bool(payload.get("hidden", false)) else Look.MUTED, 0)
		var badge := String(payload.get("index", ""))
		if not badge.is_empty():
			var badge_rect := Rect2(3.0, 3.0 + sink, 17.0, 16.0)
			draw_rect(badge_rect, Look.ORANGE if selected else Look.PANEL)
			Look.draw_text_centered(self, badge_rect, badge, 9, Look.WHITE, 2)
		if bool(payload.get("lead", false)):
			var tag_rect := Rect2(size.x - 32.0, size.y - 17.0 + sink, 29.0, 14.0)
			draw_rect(tag_rect, Look.GOLD)
			Look.draw_text_centered(self, tag_rect, "首发", 9, Color("#2A1A04"), 2)


func _draw_mon(hover: bool, focus: bool, sink: float) -> void:
	var rect := Rect2(0.0, sink, size.x, size.y)
	draw_rect(rect, Look.ROW_HOVER if (hover or selected) else Look.ROW)
	if selected:
		Look.draw_border_rect(self, rect, Look.GOLD, 2.5)
	elif hover:
		Look.draw_border_rect(self, rect, Look.FAINT, 1.5)
	else:
		Look.draw_border_rect(self, rect, Look.PANEL_SOFT, 1.0)
	if focus:
		Look.draw_border_rect(self, Rect2(-3.0, -3.0 + sink, size.x + 6.0, size.y + 6.0), Look.FOCUS, 2.0)
	var disabled_entry := not bool(payload.get("eligible", true))
	if disabled_entry:
		draw_rect(rect, Color(0.04, 0.06, 0.1, 0.48))
	var tex: Texture2D = payload.get("texture")
	var image_rect := Rect2(5.0, 3.0 + sink, size.x - 10.0, size.y - 26.0)
	if tex != null:
		var scale := minf(image_rect.size.x / float(tex.get_width()), image_rect.size.y / float(tex.get_height()))
		var draw_size := Vector2(tex.get_width(), tex.get_height()) * scale
		draw_texture_rect(tex, Rect2(image_rect.position + (image_rect.size - draw_size) * 0.5, draw_size), false)
	else:
		draw_rect(image_rect.grow(-6.0), Look.PANEL_SOFT)
		Look.draw_text_centered(self, image_rect, "缺图", 11, Look.MUTED, 1)
	var label := _fit(String(payload.get("name", "")), size.x - 8.0, 11, 2)
	Look.draw_text_centered(self, Rect2(2.0, size.y - 24.0 + sink, size.x - 4.0, 20.0), label, 11,
		Look.MUTED if disabled_entry else (Look.GOLD_SOFT if selected else Look.INK), 2)
	var number := String(payload.get("number", ""))
	if not number.is_empty():
		Look.draw_text(self, 5.0, 14.0 + sink, number, 10, Look.MUTED if not disabled_entry else Look.FAINT, 1)
	var slot_index := int(payload.get("team_index", -1))
	if slot_index >= 0:
		var badge_rect := Rect2(size.x - 22.0, 3.0 + sink, 19.0, 18.0)
		draw_rect(badge_rect, Look.ORANGE)
		Look.draw_text_centered(self, badge_rect, str(slot_index + 1), 11, Look.WHITE, 2)
	elif disabled_entry:
		var mark_rect := Rect2(size.x - 21.0, 3.0 + sink, 18.0, 18.0)
		draw_rect(mark_rect, Color("#4A2530"))
		Look.draw_text_centered(self, mark_rect, "锁", 10, Color("#FFB3A8"), 2)


func _draw_remove(hover: bool, focus: bool) -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color("#5A2230") if hover else Color("#2B1B26"))
	Look.draw_border_rect(self, rect, Color("#FF7A6A") if hover else Color("#5A3444"), 1.0)
	if focus:
		Look.draw_border_rect(self, rect, Look.FOCUS, 1.5)
	var c := size * 0.5
	draw_line(c + Vector2(-4, -4), c + Vector2(4, 4), Color("#FFD3CC"), 2.0, true)
	draw_line(c + Vector2(4, -4), c + Vector2(-4, 4), Color("#FFD3CC"), 2.0, true)


func _draw_step(focus: bool) -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var active := bool(payload.get("active", false))
	var done := bool(payload.get("done", false))
	draw_rect(rect, Color("#2A1A1F") if active else (Look.PANEL_SOFT if done else Look.BG))
	if active:
		draw_rect(Rect2(0.0, size.y - 3.0, size.x, 3.0), Look.ORANGE)
	elif done:
		draw_rect(Rect2(0.0, size.y - 2.0, size.x, 2.0), Color("#8C6130"))
	if focus:
		Look.draw_border_rect(self, rect, Look.FOCUS, 2.0)
	var number := String(payload.get("number", ""))
	var c := Vector2(22.0, size.y * 0.5)
	draw_circle(c, 12.0, Look.ORANGE if active else (Color("#7A5624") if done else Look.ROW))
	Look.draw_text_centered(self, Rect2(c.x - 12.0, c.y - 12.0, 24.0, 24.0), number, 12, Look.WHITE, 2)
	var label := String(payload.get("text", ""))
	Look.draw_text_left_v(self, 42.0, rect, label, 14, Look.GOLD_SOFT if active else (Look.INK if done else Look.MUTED), 2)


# ── 选择主角：晴空浅色三卡轮播 ─────────────────────────────
func _sky_box(fill: Color, edge: Color, radius: int, border: int,
		shadow: Color = Color(0.0, 0.0, 0.0, 0.0), shadow_size: int = 0,
		shadow_offset: Vector2 = Vector2.ZERO) -> StyleBoxFlat:
	var key := [fill, edge, radius, border, shadow, shadow_size, shadow_offset]
	if not _sky_boxes.has(key):
		var box := Kit.box(fill, edge, radius, border)
		box.shadow_color = shadow
		box.shadow_size = shadow_size
		box.shadow_offset = shadow_offset
		_sky_boxes[key] = box
	return _sky_boxes[key]


## 中间的当前主角：白卡、宝可梦蓝描边、浅蓝站台与脚下投影。
func _draw_sky_hero(hover: bool, focus: bool, sink: float) -> void:
	var w := size.x
	var h := size.y
	var oy := sink
	draw_style_box(_sky_box(Paint.SKY_CARD, Paint.SKY_ACCENT, 20, 3,
		Paint.SKY_CARD_SHADOW, 10, Vector2(0, 6)), Rect2(0, oy, w, h))
	if focus:
		Look.surface(self, Rect2(-4, oy - 4, w + 8, h + 8), Color.TRANSPARENT, Paint.SKY_FOCUS, 24, 2)
	var plate := Rect2(12, oy + 12, w - 24, 274)
	Finish.gradient_round(self, plate, 14, Paint.SKY_PLATE_TOP, Paint.SKY_PLATE_BOTTOM)
	draw_circle(plate.position + Vector2(plate.size.x * 0.5, 134), 98, Color(1, 1, 1, 0.42))
	Look.draw_ellipse(self, Vector2(w * 0.5, plate.position.y + 252), 68, 11, Color(0.28, 0.52, 0.74, 0.30))
	var tex: Texture2D = payload.get("texture")
	if tex != null:
		var draw_size := Vector2(tex.get_width(), tex.get_height()) * 3.0
		draw_texture_rect(tex, Rect2((w - draw_size.x) * 0.5, plate.position.y + 18,
			draw_size.x, draw_size.y), false)
	Look.draw_text_centered(self, Rect2(0, oy + 286, w, 92), String(payload.get("label", "")), 30,
		Paint.SKY_INK, 2)


## 左右相邻主角：略小的白卡，外侧圆钮提示可点击切换。
func _draw_sky_side(hover: bool, focus: bool, sink: float) -> void:
	var w := size.x
	var h := size.y
	var direction := int(payload.get("direction", 1))
	var oy := sink + (-3.0 if hover and not disabled else 0.0)
	draw_style_box(_sky_box(Paint.SKY_CARD if hover else Paint.SKY_SIDE_FILL,
		Paint.SKY_ACCENT if hover else Paint.SKY_CARD_EDGE, 18, 2,
		Paint.SKY_SIDE_SHADOW, 7, Vector2(0, 5)), Rect2(0, oy, w, h))
	var plate := Rect2(10, oy + 10, w - 20, 232)
	Finish.gradient_round(self, plate, 12, Paint.SKY_SIDE_PLATE_TOP, Paint.SKY_SIDE_PLATE_BOTTOM)
	draw_circle(plate.position + Vector2(plate.size.x * 0.5, 112), 82, Color(1, 1, 1, 0.40))
	Look.draw_ellipse(self, Vector2(w * 0.5, plate.position.y + 214), 55, 9, Color(0.28, 0.52, 0.74, 0.24))
	var tex: Texture2D = payload.get("texture")
	if tex != null:
		var draw_size := Vector2(tex.get_width(), tex.get_height()) * 2.0
		draw_texture_rect(tex, Rect2((w - draw_size.x) * 0.5, plate.position.y + 30,
			draw_size.x, draw_size.y), false)
	Look.draw_text_centered(self, Rect2(0, oy + 244, w, 86), String(payload.get("label", "")), 20,
		Paint.SKY_SIDE_INK, 2)
	var bubble := Vector2(30.0 if direction < 0 else w - 30.0, plate.position.y + plate.size.y * 0.5)
	Look.surface(self, Rect2(bubble.x - 15, bubble.y - 15, 30, 30),
		Paint.SKY_ACCENT if hover else Color("#FFFFFF"),
		Paint.SKY_ACCENT if hover else Paint.SKY_CARD_EDGE, 15, 2)
	var ink := Color.WHITE if hover else Paint.SKY_ACCENT
	var pts := PackedVector2Array()
	if direction < 0:
		pts = PackedVector2Array([bubble + Vector2(4, -6), bubble + Vector2(-3, 0), bubble + Vector2(4, 6)])
	else:
		pts = PackedVector2Array([bubble + Vector2(-4, -6), bubble + Vector2(3, 0), bubble + Vector2(-4, 6)])
	draw_polyline(pts, ink, 2.5, true)


## 同角色造型胶囊：选中为宝可梦蓝实底白字。
func _draw_sky_pill(hover: bool, focus: bool, sink: float) -> void:
	var w := size.x
	var h := size.y
	var oy := sink
	var radius := int(h * 0.5)
	var rect := Rect2(0, oy, w, h)
	var fill := Paint.SKY_CARD
	var edge := Paint.SKY_CARD_EDGE
	var ink := Paint.SKY_INK
	if selected:
		fill = Color("#2C86EE") if hover else Paint.SKY_ACCENT
		edge = Paint.SKY_ACCENT_DARK
		ink = Color.WHITE
	elif hover:
		fill = Paint.SKY_ACCENT_SOFT
		edge = Paint.SKY_ACCENT
		ink = Paint.SKY_ACCENT_DARK
	Look.surface(self, Rect2(0, oy + 2, w, h - 2), Paint.SKY_PILL_SHADOW, Color.TRANSPARENT, radius, 0)
	Look.surface(self, rect, fill, edge, radius, 2 if selected else 1)
	if focus:
		Look.surface(self, Rect2(-3, oy - 3, w + 6, h + 6), Color.TRANSPARENT, Paint.SKY_FOCUS, radius + 3, 2)
	Look.draw_text_centered(self, rect, String(payload.get("text", "")), 15, ink, 2)


## 底栏返回（白卡描边）与下一步（亮绿主按钮）。
func _draw_sky_action(hover: bool, focus: bool, sink: float, primary: bool) -> void:
	var w := size.x
	var h := size.y
	var radius := 14
	var oy := sink
	var label := String(payload.get("text", ""))
	if disabled:
		Look.surface(self, Rect2(0, oy + 3, w, h - 3), Color("#B9C9DA"), Color.TRANSPARENT, radius, 0)
		Look.surface(self, Rect2(0, oy, w, h - 3), Color("#EDF4FA"), Color("#C5D6E6"), radius, 2)
		Look.draw_text_centered(self, Rect2(0, oy, w, h - 3), label, 17, Color("#8298AE"), 2)
		return
	if primary:
		var top := Paint.SKY_GO_TOP
		var bottom := Paint.SKY_GO
		if hover:
			top = top.lightened(0.08)
			bottom = bottom.lightened(0.05)
		if is_pressed():
			top = top.darkened(0.08)
			bottom = bottom.darkened(0.09)
		Look.surface(self, Rect2(0, oy + 5, w, h - 3), Color(0.05, 0.24, 0.10, 0.22),
			Color.TRANSPARENT, radius, 0)
		Look.surface(self, Rect2(0, oy + 3, w, h - 3), Paint.SKY_GO_LIP, Paint.SKY_GO_EDGE, radius, 1)
		Finish.gradient_round(self, Rect2(2, oy + 2, w - 4, h - 8), radius - 2, top, bottom)
		Look.surface(self, Rect2(13, oy + 4, w - 26, 2), Color(1, 1, 1, 0.32), Color.TRANSPARENT, 1, 0)
		Look.draw_text_centered(self, Rect2(0, oy + 1, w, h - 8), label, 18,
			Paint.SKY_GO_EDGE, 2, false, 0.0, 2.0)
		Look.draw_text_centered(self, Rect2(0, oy + 1, w, h - 8), label, 18, Color.WHITE, 2)
	else:
		var fill := Paint.SKY_ACCENT_SOFT if hover else Paint.SKY_CARD
		var edge := Paint.SKY_ACCENT if hover else Paint.SKY_CARD_EDGE
		Look.surface(self, Rect2(0, oy + 3, w, h - 3), Paint.SKY_SIDE_SHADOW, Color.TRANSPARENT, radius, 0)
		Look.surface(self, Rect2(0, oy, w, h - 3), fill, edge, radius, 2)
		Look.draw_text_centered(self, Rect2(0, oy, w, h - 3), label, 17, Paint.SKY_INK, 2)
	if focus:
		Look.surface(self, Rect2(-4, oy - 4, w + 8, h + 3), Color.TRANSPARENT, Paint.SKY_FOCUS,
			radius + 4, 2)

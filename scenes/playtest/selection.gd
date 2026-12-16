extends "res://scenes/ui/arena_menu.gd"
## 选择出战精灵页（图鉴式）。
##
## 布局参照图鉴页：顶部导航栏显示图鉴图标与对应文字，左下角是经典红白精灵球的半边造型，
## 右侧是精灵列表，中央是当前精灵的动态正面立绘。
## 旋转左下角的精灵球即可滚动列表：逆时针向下滚，顺时针向上滚。
## 种族值、招式、经验等完整资料一律留给详情页，这里不重复。
##
## 立绘、列表小图标与精灵球图标全部来自 Pokémon Showdown 图鉴，来源见
## assets/ui/showdown/SOURCE.md。

signal details_requested(id: int)
signal team_confirmed(team_ids: Array[int])
signal launcher_requested

const ROSTER = preload("res://scripts/playtest/roster.gd")
const DEX = preload("res://assets/ui/showdown/dex_sprites.gd")
const ASSET_DIR := "res://assets/ui/showdown/"

const TOPBAR_HEIGHT := 56.0
const LIST_AREA := Rect2(592.0, 68.0, 292.0, 560.0)
const LIST_INNER := Rect2(8.0, 8.0, 276.0, 544.0)
const STAGE_AREA := Rect2(150.0, 68.0, 430.0, 560.0)
const ROW_HEIGHT := 34.0
const ROW_GAP := 5.0
const BALL_DIAMETER := 300.0
const BALL_CENTER := Vector2(-4.0, 320.0)
const PIXELS_PER_RADIAN := 210.0
const WHEEL_STEP := 0.34
const MAX_SPIN := 14.0
const SPRITE_SCALE := 4

# 参照图鉴页的米色纸风格。
const PAPER := Color("#fbfaf6")
const GRID := Color("#e8e6de")
const PANEL_FILL := Color("#f4eedc")
const PANEL_EDGE := Color("#dcd2b8")
const ROW_FILL := Color("#ece3c9")
const ROW_EDGE := Color("#d9cfb2")
const ROW_HOVER := Color("#f4ecd6")
const ROW_SELECTED := Color("#f8dd9c")
const ROW_SELECTED_EDGE := Color("#c9952b")
const DIAL_INK := Color("#3b3a36")
const DIAL_MUTED := Color("#7c776c")
const DIAL_ACCENT := Color("#b45309")

# 精灵球配色与比例，按参照图实测：外圈描边约占直径 3.5%，腰带 7.8%，
# 按钮灰环 23.5%、白芯 12.8%。列表行标记用同一造型的淡色版。
const BALL_RED := Color("#e8604c")
const BALL_WHITE := Color("#ffffff")
const BALL_GRAY := Color("#998989")
const BALL_ROW_RED := Color("#cf8a84")
const BALL_ROW_WHITE := Color("#efe9df")
const BALL_ROW_GRAY := Color("#b3a999")
const BALL_OUTLINE_RATIO := 0.035
const BALL_BAND_RATIO := 0.078
const BALL_BUTTON_RATIO := 0.235
const BALL_CORE_RATIO := 0.128


## 左下角的旋转球。命中区取圆而不是方框，旋转后方角不会挡住立绘区域。
class BallDial extends Control:
	func _has_point(point: Vector2) -> bool:
		return point.distance_to(size * 0.5) <= size.x * 0.5

var selected_id := 252
var team_mode := false
var dex_only := false
const Abilities = preload("res://scripts/playtest/ability_registry.gd")
const Plates = preload("res://scripts/playtest/arceus_plates.gd")
const ABILITY_OFFSET := 1000
var team_abilities: Dictionary = {}
const Weather = preload("res://scenes/playtest/battle_weather.gd")
var weather_items: Dictionary = {}
var _rock_menu: PopupMenu
var _plate_menu: PopupMenu
var _team_ids: Array[int] = []
var _team_buttons: Array[Button] = []
var _add_button: Button
var _start_button: Button
var show_launcher_return := false
var _order: Array[int] = []
var _index_of: Dictionary = {}
var _portraits: Dictionary = {}
var _rows: Dictionary = {}
var _entries: Dictionary = {}
var _first_row := 0
var _past_last_row := 0
var _meta: Dictionary = {}
var _scroll := 0.0
var _ball_angle := 0.0
var _ball_spin := 0.0
var _dragging := false
var _last_pointer_angle := 0.0
var _last_motion_ms := 0
var _frame_index := 0
var _frame_clock := 0.0
var _sprite_atlas: AtlasTexture
var _sprite_rect: TextureRect
var _name_label: Label
var _number_label: Label
var _types_holder: Control
var _ball: BallDial
var _list_clip: Control
var _scrollbar: Panel
var _row_styles: Dictionary = {}
var _selected_row: Button
# 图标纹理跨实例常驻：选人页会被反复创建销毁，每次重新 load 同一批图标既浪费也会在
# 资源释放与加载交叠时出问题。
static var _icon_cache: Dictionary = {}


func _ready() -> void:
	super._ready()
	_build_roster()
	if not _index_of.has(selected_id):
		selected_id = _order[0]
	_build_topbar()
	_build_stage()
	_build_list()
	_build_ball()
	_build_footer()
	select_fighter(selected_id)


## 名单直接取自精灵数据，按图鉴编号升序，同编号按形态排序。
func _build_roster() -> void:
	var entries: Array[Dictionary] = ROSTER.all().duplicate()
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.id != b.id:
			return a.id < b.id
		return a.get("form", 0) < b.get("form", 0))
	for entry in entries:
		var fighter_id := ROSTER.playtest_id(entry)
		_order.append(fighter_id)
		_index_of[fighter_id] = _order.size() - 1
		_entries[fighter_id] = entry
		_meta[fighter_id] = DEX.DATA.get(str(fighter_id), {})


# ── 顶部导航栏 ───────────────────────────────────────

func _build_topbar() -> void:
	_panel(canvas, Rect2(0.0, 0.0, CANVAS_SIZE.x, TOPBAR_HEIGHT), UI.box(PANEL_FILL, PANEL_EDGE, 0, 0))
	_fill(canvas, Rect2(0.0, TOPBAR_HEIGHT - 2.0, CANVAS_SIZE.x, 2.0), PANEL_EDGE, 0)
	var badge := Control.new()
	badge.name = "DexBadge"
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(canvas, badge, Rect2(20.0, 10.0, 36.0, 36.0))
	badge.draw.connect(_draw_ball.bind(badge, Vector2(18.0, 18.0), 16.0, 2.0, 0))
	_label(canvas, "图鉴", Rect2(68.0, 10.0, 72.0, 36.0), UI.SIZE_L, DIAL_INK, true)
	if dex_only:
		var back := Button.new()
		back.text = "返回 · Esc"
		back.focus_mode = Control.FOCUS_NONE
		back.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_apply_paper_button(back, UI.SIZE_XS, Vector2(10, 6), 6)
		_place(canvas, back, Rect2(774, 11, 108, 34))
		back.pressed.connect(_request_launcher)
	else:
		_label(canvas, "选择出战精灵　·　右键队员设置特性与携带物" if team_mode else "选择出战精灵", Rect2(144.0, 16.0, 395.0, 24.0), UI.SIZE_XS, DIAL_MUTED)

func _apply_paper_button(button: Button, size: int, pad: Vector2, radius: int) -> void:
	button.add_theme_font_override("font", PIXEL_FONT)
	button.add_theme_font_size_override("font_size", size)
	for state: StringName in [&"font_color", &"font_hover_color", &"font_focus_color"]:
		button.add_theme_color_override(state, DIAL_INK)
	button.add_theme_color_override("font_pressed_color", DIAL_INK)
	button.add_theme_color_override("font_hover_pressed_color", DIAL_INK)
	button.add_theme_stylebox_override("normal", UI.box(Color.WHITE, PANEL_EDGE, radius, 2))
	button.add_theme_stylebox_override("hover", UI.box(ROW_HOVER, ROW_EDGE, radius, 2))
	var selected := UI.box(ROW_SELECTED, ROW_SELECTED_EDGE, radius, 2)
	button.add_theme_stylebox_override("pressed", selected)
	button.add_theme_stylebox_override("hover_pressed", selected)
	button.add_theme_stylebox_override("disabled", UI.box(PAPER, PANEL_EDGE, radius, 2))
	var focus := UI.box(Color.TRANSPARENT, DIAL_ACCENT, radius, 2)
	focus.set_expand_margin_all(3.0)
	button.add_theme_stylebox_override("focus", focus)


# ── 中央立绘 ─────────────────────────────────────────

func _build_stage() -> void:
	var stage := Control.new()
	stage.name = "Stage"
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(canvas, stage, STAGE_AREA)
	_sprite_atlas = AtlasTexture.new()
	_sprite_rect = TextureRect.new()
	_sprite_rect.name = "DexSprite"
	_sprite_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sprite_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprite_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_sprite_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite_rect.texture = _sprite_atlas
	_place(stage, _sprite_rect, Rect2(0.0, 40.0, STAGE_AREA.size.x, 280.0))
	_number_label = _label(stage, "", Rect2(0.0, 352.0, STAGE_AREA.size.x, 22.0), UI.SIZE_S,
		DIAL_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)
	_name_label = _label(stage, "", Rect2(0.0, 374.0, STAGE_AREA.size.x, 40.0), UI.SIZE_L,
		DIAL_INK, true, HORIZONTAL_ALIGNMENT_CENTER)
	_types_holder = Control.new()
	_types_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(stage, _types_holder, Rect2(0.0, 420.0, STAGE_AREA.size.x, 22.0))
	if not team_mode:
		_label(stage, "旋转左侧的精灵球滚动列表", Rect2(0.0, 456.0, STAGE_AREA.size.x, 22.0),
			UI.SIZE_XS, DIAL_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)


# ── 右侧列表 ─────────────────────────────────────────

func _build_list() -> void:
	var panel := _panel(canvas, LIST_AREA, UI.box(PANEL_FILL, PANEL_EDGE, 14, 2))
	panel.name = "ListPanel"
	_list_clip = Control.new()
	_list_clip.name = "ListClip"
	_list_clip.clip_contents = true
	_list_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 共享普通样式；逐条设置主题会在入场时触发上千次样式更新。
	var list_theme := Theme.new()
	list_theme.set_stylebox("normal", "Button", _row_style("plain"))
	list_theme.set_stylebox("hover", "Button", _row_style("plain_hover"))
	list_theme.set_stylebox("pressed", "Button", _row_style("selected"))
	_list_clip.theme = list_theme
	_place(panel, _list_clip, LIST_INNER)
	for index in _order.size():
		_add_row(_order[index], index)
	_scrollbar = _panel(panel, Rect2(LIST_AREA.size.x - 9.0, LIST_INNER.position.y, 4.0, 40.0),
		UI.disc(ROW_SELECTED_EDGE, 2))
	_scrollbar.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _add_row(fighter_id: int, index: int) -> void:
	var row := Button.new()
	row.name = "Fighter%d" % fighter_id
	row.hide()
	row.focus_mode = Control.FOCUS_NONE
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_place(_list_clip, row, Rect2(0.0, index * (ROW_HEIGHT + ROW_GAP), LIST_INNER.size.x, ROW_HEIGHT))
	row.draw.connect(_draw_row.bind(row, fighter_id))
	row.pressed.connect(select_fighter.bind(fighter_id))
	row.gui_input.connect(_on_row_input.bind(fighter_id, row))
	_rows[fighter_id] = row


## 行内容直接自绘，不给每行挂子节点。
func _draw_row(row: Button, fighter_id: int) -> void:
	var entry: Dictionary = _entries[fighter_id]
	_draw_ball(row, Vector2(23.0, ROW_HEIGHT * 0.5), 13.0, 1.6, 1)
	var icon: Texture2D = _portraits.get(fighter_id)
	if icon != null:
		row.draw_texture_rect(icon, _fit(icon, Rect2(236.0, 4.0, 34.0, 26.0)), false)
	row.draw_string(PIXEL_FONT, Vector2(44.0, 23.0), "%d" % entry.id,
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, UI.SIZE_S, DIAL_MUTED)
	row.draw_string(PIXEL_FONT, Vector2(92.0, 23.0), str(entry.get("card_name", entry.name)),
		HORIZONTAL_ALIGNMENT_LEFT, 136.0, UI.SIZE_S, DIAL_INK)


## 红白精灵球正面，矢量绘制。Showdown 的精灵球资源只有 18×18 像素图标，放大后是
## 明显的像素块，与参照图的平滑球体不符，所以这里按参照图的几何结构直接画。
## variant 为 0 是大球的饱和配色，为 1 是列表行标记的淡色版。
func _draw_ball(item: CanvasItem, center: Vector2, radius: float, outline: float, variant: int) -> void:
	var red := BALL_ROW_RED if variant == 1 else BALL_RED
	var white := BALL_ROW_WHITE if variant == 1 else BALL_WHITE
	var gray := BALL_ROW_GRAY if variant == 1 else BALL_GRAY
	# 下面的比例都是相对直径的，换算成半径要乘 2。
	var edge := outline if outline > 0.0 else radius * 2.0 * BALL_OUTLINE_RATIO
	var inner := radius - edge
	var steps := 72
	# 先铺红色整圆，再盖白色下半圆与腰带，最后才画外圈描边环：
	# 多边形近似圆弧时弦在弧内侧，锯齿正好落在描边环下面，不会露出来。
	item.draw_circle(center, inner, red, true, -1.0, true)
	var bottom := PackedVector2Array()
	for i in range(steps + 1):
		var angle := PI * float(i) / steps
		bottom.append(center + Vector2(cos(angle), sin(angle)) * inner)
	item.draw_colored_polygon(bottom, white)
	var half := maxf(radius * BALL_BAND_RATIO, 1.2)
	# 腰带两端略微伸出内圆，多出来的角落在最后画的外圈描边环下面，不会露出底色。
	var span := inner + 2.0
	item.draw_colored_polygon(PackedVector2Array([
		center + Vector2(-span, -half), center + Vector2(span, -half),
		center + Vector2(span, half), center + Vector2(-span, half)]), gray)
	item.draw_line(center + Vector2(-span, -half), center + Vector2(span, -half), gray, 1.5, true)
	item.draw_line(center + Vector2(-span, half), center + Vector2(span, half), gray, 1.5, true)
	item.draw_circle(center, maxf(radius * BALL_BUTTON_RATIO, 3.4), gray, true, -1.0, true)
	item.draw_circle(center, maxf(radius * BALL_CORE_RATIO, 1.9), white, true, -1.0, true)
	item.draw_arc(center, inner + edge * 0.5, 0.0, TAU, steps * 2, gray, edge, true)


## 在框内按原比例居中摆放，避免图标被拉伸。
func _fit(texture: Texture2D, area: Rect2) -> Rect2:
	var size := texture.get_size()
	var zoom := minf(area.size.x / size.x, area.size.y / size.y)
	var shown := size * zoom
	return Rect2(area.position + (area.size - shown) * 0.5, shown)


func _on_row_input(event: InputEvent, id: int, row: Button) -> void:
	var mouse := event as InputEventMouseButton
	if mouse == null:
		return
	if mouse.button_index == MOUSE_BUTTON_LEFT and mouse.pressed and mouse.double_click:
		row.accept_event()
		select_fighter(id)
		_submit()
	elif mouse.pressed and mouse.button_index == MOUSE_BUTTON_WHEEL_UP:
		row.accept_event()
		_rotate(WHEEL_STEP)
	elif mouse.pressed and mouse.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		row.accept_event()
		_rotate(-WHEEL_STEP)


func _max_scroll() -> float:
	return maxf(0.0, _order.size() * (ROW_HEIGHT + ROW_GAP) - ROW_GAP - LIST_INNER.size.y)


func _set_scroll(value: float) -> void:
	var clamped := clampf(value, 0.0, _max_scroll())
	if _past_last_row > 0 and clamped == _scroll:
		return
	_scroll = clamped
	# 每个编号仍有独立按钮；滚动只处理旧、新窗口，不遍历整本图鉴。
	# 先拿到对应图标再显示，直接跳到远处或键盘首尾循环也不会出现空行。
	var pitch := ROW_HEIGHT + ROW_GAP
	var first := floori((_scroll + ROW_GAP) / pitch)
	var past_last := mini(_order.size(), ceili((_scroll + LIST_INNER.size.y) / pitch))
	for index in range(_first_row, _past_last_row):
		if index < first or index >= past_last:
			_rows[_order[index]].hide()
	for index in range(first, past_last):
		var id := _order[index]
		var row: Button = _rows[id]
		row.position.y = index * pitch - _scroll
		if not row.visible:
			_portraits[id] = _icon(id)
			row.show()
	_first_row = first
	_past_last_row = past_last
	var span := _max_scroll()
	if span > 0.0:
		var track := LIST_INNER.size.y
		var height := maxf(40.0, track * track / (track + span))
		_scrollbar.size = Vector2(4.0, height)
		_scrollbar.position = Vector2(LIST_AREA.size.x - 9.0,
			LIST_INNER.position.y + (track - height) * (_scroll / span))


func _reveal_selected() -> void:
	if not _index_of.has(selected_id):
		return
	var index: int = _index_of[selected_id]
	var top := index * (ROW_HEIGHT + ROW_GAP)
	var bottom := top + ROW_HEIGHT
	if top < _scroll:
		_set_scroll(top - 4.0)
	elif bottom > _scroll + LIST_INNER.size.y:
		_set_scroll(bottom - LIST_INNER.size.y + 4.0)
	elif _past_last_row == 0:
		_set_scroll(0.0)


func _row_style(key: String) -> StyleBoxFlat:
	if not _row_styles.has(key):
		match key:
			"plain": _row_styles[key] = UI.box(ROW_FILL, ROW_EDGE, 8, 2)
			"plain_hover": _row_styles[key] = UI.box(ROW_HOVER, ROW_EDGE, 8, 2)
			_: _row_styles[key] = UI.box(ROW_SELECTED, ROW_SELECTED_EDGE, 8, 2)
	return _row_styles[key]


func _refresh_rows() -> void:
	var next: Button = _rows.get(selected_id)
	if next == _selected_row:
		return
	if _selected_row != null:
		_selected_row.remove_theme_stylebox_override("normal")
		_selected_row.remove_theme_stylebox_override("hover")
	_selected_row = next
	if next != null:
		next.add_theme_stylebox_override("normal", _row_style("selected"))
		next.add_theme_stylebox_override("hover", _row_style("selected"))


# ── 左下角可旋转的半边精灵球 ─────────────────────────────

func _build_ball() -> void:
	_ball = BallDial.new()
	_ball.name = "DialBall"
	_ball.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_place(canvas, _ball, Rect2(BALL_CENTER - Vector2.ONE * BALL_DIAMETER * 0.5,
		Vector2.ONE * BALL_DIAMETER))
	_ball.pivot_offset = Vector2.ONE * BALL_DIAMETER * 0.5
	_ball.draw.connect(_draw_ball.bind(_ball, Vector2.ONE * BALL_DIAMETER * 0.5,
		BALL_DIAMETER * 0.5, 0.0, 0))
	_ball.gui_input.connect(_on_ball_input)


func _icon(fighter_id: int) -> Texture2D:
	if not _icon_cache.has(fighter_id):
		_icon_cache[fighter_id] = load("%sicon/%d.png" % [ASSET_DIR, fighter_id]) as Texture2D
	return _icon_cache[fighter_id]


func _pointer_angle(local: Vector2) -> float:
	return atan2(local.y - _ball.size.y * 0.5, local.x - _ball.size.x * 0.5)


func _on_ball_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	if mouse != null:
		if mouse.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mouse.pressed
			if _dragging:
				_last_pointer_angle = _pointer_angle(mouse.position)
				_last_motion_ms = Time.get_ticks_msec()
				_ball_spin = 0.0
			_ball.accept_event()
		elif mouse.pressed and mouse.button_index == MOUSE_BUTTON_WHEEL_UP:
			_ball.accept_event()
			_rotate(WHEEL_STEP)
		elif mouse.pressed and mouse.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_ball.accept_event()
			_rotate(-WHEEL_STEP)
		return
	var motion := event as InputEventMouseMotion
	if motion == null or not _dragging:
		return
	var offset := motion.position - _ball.size * 0.5
	if offset.length() < 30.0:
		return
	var angle := atan2(offset.y, offset.x)
	var delta := wrapf(angle - _last_pointer_angle, -PI, PI)
	_last_pointer_angle = angle
	var now := Time.get_ticks_msec()
	var elapsed := maxf(float(now - _last_motion_ms) / 1000.0, 0.004)
	_last_motion_ms = now
	_ball_spin = clampf(delta / elapsed, -MAX_SPIN, MAX_SPIN)
	_rotate(delta)
	_ball.accept_event()


## 顺时针（delta 为正）列表向上滚，逆时针列表向下滚。
func _rotate(delta: float) -> void:
	if is_zero_approx(delta):
		return
	_ball_angle = wrapf(_ball_angle + delta, -TAU, TAU)
	_ball.rotation = _ball_angle
	_set_scroll(_scroll - delta * PIXELS_PER_RADIAN)


func _process(delta_time: float) -> void:
	if not _dragging and absf(_ball_spin) > 0.05:
		_rotate(_ball_spin * delta_time)
		_ball_spin = move_toward(_ball_spin, 0.0, delta_time * 16.0)
	_advance_sprite(delta_time)


# ── 中央立绘播放 ─────────────────────────────────────

func _advance_sprite(delta_time: float) -> void:
	var meta: Dictionary = _meta.get(selected_id, {})
	if meta.is_empty() or _sprite_atlas.atlas == null:
		return
	var seq: Array = meta["seq"]
	if seq.is_empty():
		return
	_frame_clock += delta_time * 1000.0
	var ms: Variant = meta["ms"]
	var guard := 0
	while guard < 12:
		var need: float = float(ms) if ms is int else float(ms[_frame_index])
		if _frame_clock < need:
			break
		_frame_clock -= need
		_frame_index = (_frame_index + 1) % seq.size()
		guard += 1
	var cell: int = seq[_frame_index]
	var cols: int = meta["cols"]
	_sprite_atlas.region = Rect2((cell % cols) * meta["w"], floori(cell / float(cols)) * meta["h"],
		meta["w"], meta["h"])


func _refresh_stage() -> void:
	var entry: Dictionary = _entries[selected_id]
	var meta: Dictionary = _meta.get(selected_id, {})
	_sprite_atlas.atlas = load("%sani/%d.png" % [ASSET_DIR, selected_id]) as Texture2D
	_frame_index = 0
	_frame_clock = 0.0
	if not meta.is_empty():
		_sprite_atlas.region = Rect2(0.0, 0.0, meta["w"], meta["h"])
		# 像素画必须整数倍放大，否则像素会忽宽忽窄。
		var w: int = meta["w"]
		var h: int = meta["h"]
		var zoom := maxi(1, mini(SPRITE_SCALE, floori(minf(400.0 / w, 260.0 / h))))
		var shown := Vector2(w * zoom, h * zoom)
		_sprite_rect.size = shown
		_sprite_rect.position = Vector2((STAGE_AREA.size.x - shown.x) * 0.5,
			40.0 + (280.0 - shown.y) * 0.5)
	_number_label.text = "#%04d" % entry.id
	_name_label.text = entry.get("card_name", entry.name)
	_refresh_stage_types(entry)


func _refresh_stage_types(entry: Dictionary) -> void:
	var types: Array = entry.types
	if team_mode and selected_id == Plates.ARCEUS:
		types = [Plates.element(weather_items.get(selected_id, ""))]
	for child in _types_holder.get_children():
		_types_holder.remove_child(child)
		child.queue_free()
	var sizes: Array[Vector2] = []
	var width := 0.0
	for type: String in types:
		var size := TYPE_ART.badge_size(20.0)
		sizes.append(size)
		width += size.x + 6.0
	var x := (STAGE_AREA.size.x - (width - 6.0)) * 0.5
	for order in types.size():
		_texture(_types_holder, TYPE_ART.badge(types[order]),
			Rect2(x, 1.0, sizes[order].x, 20.0))
		x += sizes[order].x + 6.0


# ── 页脚 ────────────────────────────────────────────

func _build_footer() -> void:
	if team_mode:
		_build_team_footer()
		return
	var detail := Button.new()
	detail.name = "OpenDetails"
	detail.text = "查看详情"
	detail.focus_mode = Control.FOCUS_NONE
	detail.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_paper_button(detail, UI.SIZE_S, Vector2(14, 7), 12)
	detail.add_theme_stylebox_override("normal", UI.box(ROW_SELECTED, ROW_SELECTED_EDGE, 12, 2))
	detail.add_theme_stylebox_override("hover", UI.box(ROW_SELECTED.lightened(0.10), ROW_SELECTED_EDGE, 12, 2))
	_place(canvas, detail, Rect2(284.0, 566.0, 162.0, 44.0))
	detail.pressed.connect(_submit)


func set_team(team_ids: Array[int], items: Dictionary = {}, abilities: Dictionary = {}) -> void:
	team_abilities = abilities.duplicate()
	weather_items = items.duplicate()
	_team_ids = team_ids.duplicate()
	_refresh_team()


func _open_rock_menu(event: InputEvent, slot: int) -> void:
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_RIGHT or not event.pressed:
		return
	if slot >= _team_ids.size():
		return
	var id := _team_ids[slot]
	_rock_menu.clear()
	_rock_menu.add_radio_check_item("不携带", 0)
	_rock_menu.set_item_checked(0, not weather_items.has(id))
	for kind: String in Weather.ROCKS:
		var rock: String = Weather.ROCKS[kind]
		var index := _rock_menu.item_count
		_rock_menu.add_radio_check_item("%s  ·  %s 80 秒" % [rock, Weather.LABELS[kind]], index)
		_rock_menu.set_item_checked(index, weather_items.get(id, "") == rock)
	_rock_menu.add_radio_check_item("文柚果  ·  半血时回复 25%", 5)
	_rock_menu.set_item_checked(5, weather_items.get(id, "") == Abilities.Conditions.BERRY)
	if id == Plates.ARCEUS:
		var item: String = weather_items.get(id, "")
		for index in _plate_menu.item_count:
			_plate_menu.set_item_checked(index, _plate_menu.get_item_metadata(index) == item)
		var label := "携带石板  ·  " + (item if Plates.TYPES.has(item) else "制裁光砾")
		_rock_menu.add_submenu_item(label, _plate_menu.name)
	_rock_menu.add_separator("特性")
	var slots := Abilities.slots_for(ROSTER.get_species(id))
	var seen := {}
	for key: String in ["default", "secondary", "hidden"]:
		var ability := int(slots[key])
		if ability <= 0 or seen.has(ability):
			continue
		seen[ability] = true
		var index := _rock_menu.item_count
		var suffix := "（隐藏）" if key == "hidden" else ""
		_rock_menu.add_radio_check_item(Abilities.label_for(ability) + suffix, ABILITY_OFFSET + ability)
		_rock_menu.set_item_checked(index, ability == team_abilities.get(id, slots.default))
		_rock_menu.set_item_tooltip(index, Abilities.detail_for(ability))
	_rock_menu.set_meta("holder", id)
	_rock_menu.reset_size()
	_rock_menu.popup_on_parent(Rect2i(Vector2i(get_viewport().get_mouse_position()), Vector2i.ZERO))
	get_viewport().set_input_as_handled()


func _equip_rock(index: int) -> void:
	var id := int(_rock_menu.get_meta("holder"))
	if index >= ABILITY_OFFSET:
		team_abilities[id] = index - ABILITY_OFFSET
	elif index == 5:
		weather_items[id] = Abilities.Conditions.BERRY
	elif index == 0:
		weather_items.erase(id)
	elif index > 0 and index <= Weather.ROCKS.size():
		weather_items[id] = Weather.ROCKS.values()[index - 1]
	_refresh_team()


func _equip_plate(index: int) -> void:
	if _rock_menu.get_meta("holder", -1) != Plates.ARCEUS or not _team_ids.has(Plates.ARCEUS):
		return
	if index >= 0 and index < _plate_menu.item_count:
		weather_items[Plates.ARCEUS] = _plate_menu.get_item_metadata(index)
		_refresh_team()


func _build_team_footer() -> void:
	_rock_menu = PopupMenu.new()
	add_child(_rock_menu)
	_rock_menu.id_pressed.connect(_equip_rock)
	_plate_menu = PopupMenu.new()
	_plate_menu.name = "ArceusPlates"
	_rock_menu.add_child(_plate_menu)
	_plate_menu.id_pressed.connect(_equip_plate)
	for item: String in Plates.TYPES:
		var index := _plate_menu.item_count
		var element: String = Plates.TYPES[item]
		_plate_menu.add_radio_check_item("%s  ·  %s" % [item, ROSTER.TYPE_NAMES[element]], index)
		_plate_menu.set_item_icon(index, TYPE_ART.icon(element))
		_plate_menu.set_item_metadata(index, item)
		_plate_menu.set_item_tooltip(index, "阿尔宙斯与制裁光砾变为%s属性" % ROSTER.TYPE_NAMES[element])
	_panel(canvas, Rect2(150, 516, 430, 112), UI.box(PANEL_FILL, PANEL_EDGE, 4, 2))
	for slot in range(6):
		var button := _team_button("", Rect2(156 + 70 * slot, 523, 66, 53))
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 44)
		button.pressed.connect(_remove_team_slot.bind(slot))
		button.gui_input.connect(_open_rock_menu.bind(slot))
		_team_buttons.append(button)
	_add_button = _team_button("加入队伍", Rect2(156, 582, 205, 39))
	_start_button = _team_button("开始对战", Rect2(367, 582, 207, 39))
	_add_button.pressed.connect(_submit)
	_start_button.pressed.connect(_confirm_team)
	_refresh_team()


func _team_button(caption: String, bounds: Rect2) -> Button:
	var button := Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_paper_button(button, UI.SIZE_XS, Vector2(4, 3), 4)
	_place(canvas, button, bounds)
	return button


func _refresh_team() -> void:
	if _start_button == null:
		return
	if selected_id == Plates.ARCEUS:
		_refresh_stage_types(_entries[selected_id])
	for slot in _team_buttons.size():
		var button := _team_buttons[slot]
		var occupied := slot < _team_ids.size()
		button.icon = _icon(_team_ids[slot]) if occupied else null
		var rock := String(weather_items.get(_team_ids[slot], "")) if occupied else ""
		button.text = "" if rock.is_empty() else rock.left(1)
		button.tooltip_text = "空槽"
		if occupied:
			var id := _team_ids[slot]
			var species := ROSTER.get_species(id)
			var ability := int(team_abilities.get(id, Abilities.slots_for(species).default))
			button.tooltip_text = "%s · %s · %s\n%s\n左键移除精灵，右键设置特性与携带物" % [
				species.name, Abilities.label_for(ability), rock if not rock.is_empty() else "未携带", Abilities.detail_for(ability)]
		button.disabled = not occupied
	_add_button.disabled = _team_ids.size() == 6 or _team_ids.has(selected_id)
	_add_button.text = "已在队伍中" if _team_ids.has(selected_id) else "加入队伍"
	_start_button.disabled = _team_ids.size() != 6


func _remove_team_slot(slot: int) -> void:
	if slot < _team_ids.size():
		# 取消已选成员用 SE_BOO（ui/se_cancel），与原作的「取消 / 无效」音一致。
		Sfx.play(self, Sfx.CANCEL, -13.0)
		team_abilities.erase(_team_ids[slot])
		weather_items.erase(_team_ids[slot])
		_team_ids.remove_at(slot)
		_refresh_team()


func _confirm_team() -> void:
	if _team_ids.size() == 6:
		Sfx.play(self, Sfx.CONFIRM, -11.0)
		team_confirmed.emit(_team_ids.duplicate())


# ── 交互 ────────────────────────────────────────────

func select_fighter(id: int, _direction := 0) -> void:
	if not _index_of.has(id):
		if not is_node_ready() and not ROSTER.get_species(id).is_empty():
			selected_id = id
		return
	var changed := id != selected_id
	selected_id = id
	if not is_node_ready():
		return
	if changed:
		# 原作图鉴列表滚动播 SE_DEX_SCROLL（pokedex.c）。
		Sfx.play(self, Sfx.DEX_SCROLL)
	_refresh_rows()
	_refresh_stage()
	_refresh_team()
	_reveal_selected()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not _index_of.has(selected_id):
		return
	var key := event as InputEventKey
	if key != null:
		if not key.pressed:
			return
		if show_launcher_return and key.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			if not key.echo:
				_request_launcher()
			return
		if key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
			get_viewport().set_input_as_handled()
			if not key.echo:
				_submit()
			return
		var step := 0
		match key.keycode:
			KEY_LEFT, KEY_A, KEY_UP, KEY_W: step = -1
			KEY_RIGHT, KEY_D, KEY_DOWN, KEY_S: step = 1
			_: return
		get_viewport().set_input_as_handled()
		_move(step)
		return
	var wheel := event as InputEventMouseButton
	if wheel != null and wheel.pressed:
		if wheel.button_index == MOUSE_BUTTON_WHEEL_UP:
			_rotate(WHEEL_STEP)
		elif wheel.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_rotate(-WHEEL_STEP)


func _move(step: int) -> void:
	if step == 0:
		return
	var next := posmod(_index_of[selected_id] + step, _order.size())
	if _order[next] != selected_id:
		select_fighter(_order[next], signi(step))


func _submit() -> void:
	if _index_of.has(selected_id):
		# 确认播 SE_PIN（ui/se_confirm）；光标移动才用 SE_SELECT。
		Sfx.play(self, Sfx.CONFIRM, -11.0)
		if not team_mode:
			details_requested.emit(selected_id)
		elif _team_ids.size() < 6 and not _team_ids.has(selected_id):
			_team_ids.append(selected_id)
			_refresh_team()


func _request_launcher() -> void:
	Sfx.play(self, Sfx.EXIT)
	launcher_requested.emit()


## 纸风格背景：米白纸面 + 细网格。
func _draw_background() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	var step := 24.0
	var x := step
	while x < size.x:
		draw_line(Vector2(x, 0.0), Vector2(x, size.y), GRID, 1.0)
		x += step
	var y := step
	while y < size.y:
		draw_line(Vector2(0.0, y), Vector2(size.x, y), GRID, 1.0)
		y += step

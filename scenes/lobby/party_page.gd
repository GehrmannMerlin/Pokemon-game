extends Control
## 队员浏览与实际写入分开。仅在明确设为首发或选择交换目标时提交。
signal back
signal edit_moves(uid: String)
signal commit(order: Array[String], lead: String)

const Look := preload("res://scripts/lobby/lobby_skin.gd")
const Dex := preload("res://assets/ui/showdown/dex_sprites.gd")
const Catalog := preload("res://scripts/save/initial_catalog.gd")
const Training := preload("res://scripts/training_stats.gd")
const Gender := preload("res://scripts/pokemon_gender.gd")
const MALE_PIXELS := ["00111", "00011", "00101", "01100", "10010", "10010", "01100"]
const FEMALE_PIXELS := ["01110", "10001", "10001", "01110", "00100", "11111", "00100"]
const Background := preload("res://scenes/lobby/party_background.gdshader")
const Paint := preload("res://scripts/lobby/lobby_palette.gd")
const INK := Color("#09080d")
const PAPER := Color("#fcfdfa")
const YELLOW := Color("#ffdc62")
const ROW_SIZE := Vector2(416, 86)
const ACTIONS := ["调整招式", "交换", "设为首发", "返回"]

var rows: Array[Button] = []
var actions: Array[Button] = []
var members: Array[Dictionary] = []
var selected := -1
var swap_from := -1
var lead_uid: String
var order: Array[String]
var sprite := TextureRect.new()
var atlas := AtlasTexture.new()
var meta: Dictionary
var frame := 0
var elapsed := 0.0
var warning: Label


func open(session) -> void:
	name = "PartyPage"
	size = Vector2(896, 640)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var bg := ColorRect.new()
	bg.size = size
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = Background
	bg.material = mat
	add_child(bg)
	sprite.texture = atlas
	sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprite.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(sprite)
	order = session.team_snapshot()
	lead_uid = session.lead_id
	for i in order.size():
		var uid := order[i]
		var member: Dictionary = session.member(uid).duplicate()
		var ind: Dictionary = session.save_data.collection[uid]
		var species := Catalog.species_for(member.runtime_id)
		var hp := Training.calculate(species.base_stats, member.level, ind.ivs, ind.evs, StringName(ind.nature))[0]
		member.max_hp = hp
		member.hp = clampi(int(ind.get("current_hp", hp)), 0, hp)
		member.icon = Look.texture("res://assets/ui/showdown/icon/%d.png" % member.runtime_id)
		# 小图原始画布一致，留白不同。只放大可见区域，保留整数像素。
		var icon: Texture2D = member.icon
		var crop := Rect2(icon.get_image().get_used_rect())
		var scale_px := clampf(floorf(minf(101.0 / crop.size.x, 84.0 / crop.size.y)), 1.0, 5.0)
		member.crop = crop
		member.extent = crop.size * scale_px
		members.append(member)
		var row := _button("TeamRow_%d" % i, Rect2(Vector2(58, 26 + i * 98), ROW_SIZE))
		rows.append(row)
		row.draw.connect(_draw_row.bind(row, i))
		row.focus_entered.connect(select.bind(i))
		row.pressed.connect(_choose.bind(i))
	var x := 476
	for i in ACTIONS.size():
		var width: int = [116, 76, 122, 76][i]
		var button := _button(["AdjustMoves", "Swap", "SetLead", "Back"][i], Rect2(x, 582, width, 46))
		x += width + 6
		actions.append(button)
		button.draw.connect(_draw_action.bind(button, i))
		button.pressed.connect(_action.bind(i))
	for i in rows.size():
		var row := rows[i]
		row.focus_neighbor_top = row.get_path_to(rows[posmod(i - 1, rows.size())])
		row.focus_neighbor_bottom = row.get_path_to(rows[(i + 1) % rows.size()])
		row.focus_neighbor_right = row.get_path_to(actions[0])
		row.focus_neighbor_left = row.get_path_to(actions[-1])
	for i in actions.size():
		var button := actions[i]
		button.focus_neighbor_left = button.get_path_to(actions[posmod(i - 1, actions.size())])
		button.focus_neighbor_right = button.get_path_to(actions[(i + 1) % actions.size()])
	select(maxi(0, order.find(lead_uid)))
	rows[selected].grab_focus()


func _button(id: String, rect: Rect2) -> Button:
	var b := Button.new()
	b.name = id
	b.flat = true
	b.focus_mode = FOCUS_ALL
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.position = rect.position
	b.size = rect.size
	for state in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	add_child(b)
	return b


func select(i: int) -> void:
	if selected == i:
		return
	selected = i
	for row in rows:
		row.queue_redraw()
	for button in actions:
		button.focus_neighbor_top = button.get_path_to(rows[i])
		button.focus_neighbor_bottom = button.focus_neighbor_top
		button.queue_redraw()
	var id: int = members[i].runtime_id
	meta = Dex.DATA[str(id)]
	atlas.atlas = Look.texture("res://assets/ui/showdown/ani/%d.png" % id)
	frame = 0
	elapsed = 0.0
	var cell := Vector2(meta.w, meta.h)
	var zoom := minf(6.0, minf(332.0 / cell.x, 360.0 / cell.y))
	sprite.size = (cell * zoom).round()
	sprite.position = (Vector2(690, 286) - sprite.size * 0.5).round()
	_update_frame()


func _process(delta: float) -> void:
	if meta.is_empty() or not is_visible_in_tree():
		return
	elapsed += minf(delta, 0.5) * 1000.0
	var previous := frame
	while true:
		var duration := maxf(1.0, float(meta.ms[frame] if meta.ms is Array else meta.ms))
		if elapsed < duration:
			break
		elapsed -= duration
		frame = (frame + 1) % meta.seq.size()
	if frame != previous:
		_update_frame()


func _update_frame() -> void:
	var n: int = meta.seq[frame]
	atlas.region = Rect2((n % meta.cols) * meta.w, floori(float(n) / meta.cols) * meta.h, meta.w, meta.h)


func cancel() -> void:
	if swap_from >= 0:
		var source := swap_from
		swap_from = -1
		rows[source].grab_focus()
		rows[source].queue_redraw()
		actions[1].queue_redraw()
	else:
		back.emit()


func _choose(i: int) -> void:
	select(i)
	if swap_from < 0:
		return
	if swap_from == i:
		cancel()
		return
	var next := order.duplicate()
	next[swap_from] = order[i]
	next[i] = order[swap_from]
	commit.emit(next, lead_uid)


func _action(i: int) -> void:
	match i:
		0:
			edit_moves.emit(order[selected])
		1:
			if swap_from >= 0:
				cancel()
			else:
				swap_from = selected
				rows[selected].grab_focus()
				rows[selected].queue_redraw()
				actions[1].queue_redraw()
		2:
			var next := order.duplicate()
			next.remove_at(selected)
			next.push_front(order[selected])
			commit.emit(next, order[selected])
		3:
			cancel()


# 像素胶囊按两像素阶梯绘制，无抗锯齿圆边。
func _pill(canvas: CanvasItem, rect: Rect2, color: Color) -> void:
	var r := rect.size.y * 0.5
	for y in range(0, int(rect.size.y), 2):
		var dy := y + 1.0 - r
		var inset := roundf((r - sqrt(maxf(0, r*r - dy*dy))) * 0.5) * 2.0
		canvas.draw_rect(Rect2(rect.position + Vector2(inset, y), Vector2(rect.size.x - 2*inset, 2)), color)


func _draw_row(b: Button, i: int) -> void:
	var m := members[i]
	var active := i == selected
	var ink := PAPER if active else INK
	var area := Rect2(Vector2.ZERO, ROW_SIZE)
	if swap_from == i or (b.is_hovered() and not active):
		_pill(b, area.grow(4), YELLOW if swap_from == i else Color("#ff94a2"))
	_pill(b, area, INK if active else PAPER)
	if active:
		for j in range(-10, 11):
			var width := 40 - absi(j) * 3
			b.draw_rect(Rect2(-24, 42 + j * 2, width + 6, 2), PAPER)
			if absi(j) < 9:
				b.draw_rect(Rect2(-20, 42 + j * 2, width - 6, 2), INK)
	if m.icon != null:
		var top_left := (Vector2(65, 43) - Vector2(m.extent) * 0.5).round()
		b.draw_texture_rect_region(m.icon, Rect2(top_left, m.extent), m.crop)
	var px := 28
	while px > 14 and Look.text_size(m.name, px, 1).x > 222:
		px -= 1
	Look.draw_text_left_v(b, 122, Rect2(0, 1, 0, 37), m.name, px, ink, 1)
	var gender := Gender.canonical(m.get("gender", ""))
	if gender in [Gender.MALE, Gender.FEMALE]:
		var pixels := MALE_PIXELS if gender == Gender.MALE else FEMALE_PIXELS
		var color := Color("#2554df") if gender == Gender.MALE else Color("#d61027")
		for y in pixels.size():
			for x in pixels[y].length():
				if pixels[y][x] == "1":
					b.draw_rect(Rect2(352 + x * 4, 7 + y * 4, 4, 4), color)
	var ratio := float(m.hp) / float(m.max_hp)
	var tint := Color("#20db51") if ratio > 0.5 else (Color("#ffb820") if ratio > 0.2 else Color("#f34347"))
	b.draw_rect(Rect2(122, 39, 250, 8), Color("#84858b"))
	b.draw_rect(Rect2(122, 39, roundf(250 * ratio), 8), tint)
	Look.draw_text(b, 122, 75, "%d/%d" % [m.hp, m.max_hp], 23, ink, 1)
	Look.draw_text_right(b, 378, 75, "Lv.%d" % m.level, 22, ink, 1)


func _draw_action(b: Button, i: int) -> void:
	var hot := b.has_focus() or b.is_hovered()
	var area := Rect2(Vector2.ZERO, b.size)
	if hot:
		_pill(b, area, PAPER)
		_pill(b, area.grow(-3.0), Paint.FLAT_BUTTON_HOVER)
	elif b.is_pressed():
		_pill(b, area, Paint.CRIMSON_DARK)
	else:
		_pill(b, area, Paint.CRIMSON)
	var title: String = "取消" if i == 1 and swap_from >= 0 else ACTIONS[i]
	Look.draw_text_centered(b, area, title, 20, PAPER, 1)


func save_failed() -> void:
	if is_instance_valid(warning):
		return
	warning = Label.new()
	warning.text = "编队保存失败，请重试"
	warning.add_theme_font_override("font", Look.font(1))
	warning.add_theme_font_size_override("font_size", 16)
	warning.add_theme_stylebox_override("normal", Look.UI.box(INK, INK, 6, 0))
	warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warning.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	warning.position = Vector2(564, 508)
	warning.size = Vector2(260, 40)
	add_child(warning)
	await get_tree().create_timer(2.0).timeout
	warning.queue_free()

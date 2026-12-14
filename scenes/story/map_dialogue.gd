extends CanvasLayer

signal dismissed

const FONT = preload("res://scripts/ui/ui_kit.gd").PIXEL_FONT
const FRAME = preload("res://assets/ui/dialogue/panel-border-017.png")
const PORTRAITS = {
	"professor_birch": [preload("res://assets/ui/portraits/story-opening.png"), Rect2(36, 8, 120, 120)],
	"home_mother": [preload("res://assets/maps/emerald/characters/actors/obj_event_gfx_woman_1_idle.png"), Rect2(52, 60, 24, 24)]
}
const SPEAKERS := {
	"professor_birch": "小田卷博士", "home_mother": "妈妈", "center_nurse": "护士",
	"forest_ranger": "护林员", "forest_camp_child": "露营少年", "market_woman": "镇民",
	"market_man": "镇民", "mart_clerk": "店员", "route_hiker": "登山客",
	"route_youngster": "少年", "town_gardener": "园丁", "town_resident": "居民"
}
const INK := Color("#21384a")
const TEAL := Color("#208d89")
const PAPER := Color("#fffae8")
var box := Control.new()
var border := NinePatchRect.new()
var body := Label.new()
var speaker := Label.new()
var portrait := TextureRect.new()
var arrow := Control.new()
var pages: Array[String] = []
var elapsed := 0.0
var opening: Tween


func _ready() -> void:
	name = "MapDialogueLayer"
	layer = 20
	box.name = "DialoguePanel"
	box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(box)
	box.draw.connect(_draw_box)
	box.add_child(border)
	border.texture = FRAME
	border.modulate = Color("#98e7cf")
	border.draw_center = false
	border.z_index = 0
	for side in 4:
		border.set_patch_margin(side, 16)
	for label in [body, speaker]:
		label.add_theme_font_override("font", FONT)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(label)
	body.add_theme_color_override("font_color", INK)
	body.add_theme_constant_override("line_spacing", 6)
	speaker.add_theme_color_override("font_color", Color.WHITE)
	speaker.add_theme_font_size_override("font_size", 16)
	speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	speaker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var tag := StyleBoxFlat.new()
	tag.bg_color = Color("#126965")
	tag.border_color = INK
	tag.set_border_width_all(3)
	tag.set_expand_margin_all(3)
	speaker.add_theme_stylebox_override("normal", tag)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	box.add_child(portrait)
	box.add_child(arrow)
	arrow.draw.connect(func():
		for row in 4:
			arrow.draw_rect(Rect2(row * 2, row * 2, 14 - row * 4, 2), Color("#dc4145"))
	)


func present(message: String, source: String, display_name: String) -> void:
	var caption := String(SPEAKERS.get(source, display_name))
	var compact := caption.is_empty()
	var px := 16 if compact else 24
	var width := 560 if compact else 756
	var left := 124 if PORTRAITS.has(source) else 28
	var available := width - left - 44
	var lines: Array[String] = []
	var line := ""
	for ch in message:
		if ch == "\n" or FONT.get_string_size(line + ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > available:
			lines.append(line)
			line = ""
		if ch != "\n":
			line += ch
	lines.append(line)
	pages.clear()
	for i in range(0, lines.size(), 2):
		pages.append("\n".join(lines.slice(i, i + 2)))
	var height := (68 if lines.size() == 1 else 90) if compact else 116
	box.size = Vector2(width, height)
	border.position = Vector2(4, 4)
	border.size = box.size - Vector2(8, 8)
	box.position = Vector2((896 - width) / 2, 616 - height)
	box.pivot_offset = Vector2(width * 0.5, height)
	speaker.visible = not compact
	speaker.text = caption
	speaker.position = Vector2(left - 5, -22)
	speaker.size = Vector2(maxf(82, FONT.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 30), 30)
	portrait.visible = PORTRAITS.has(source)
	if portrait.visible:
		var crop := AtlasTexture.new()
		crop.atlas = PORTRAITS[source][0]
		crop.region = PORTRAITS[source][1]
		portrait.texture = crop
		portrait.position = Vector2(20, 16)
		portrait.size = Vector2(84, 84)
	body.add_theme_font_size_override("font_size", px)
	body.position = Vector2(left, 0)
	body.size = Vector2(available, height)
	body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	show()
	_next_page()
	box.queue_redraw()
	if opening:
		opening.kill()
	box.scale.y = 0.1
	opening = create_tween()
	opening.tween_property(box, "scale:y", 1.0, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _draw_box() -> void:
	var bounds := Rect2(Vector2.ZERO, box.size)
	box.draw_rect(Rect2(Vector2(0, 5), box.size), Color("#10213555"))
	box.draw_rect(bounds, INK)
	box.draw_rect(bounds.grow(-3), TEAL)
	box.draw_rect(bounds.grow(-7), PAPER)
	if portrait.visible:
		var plate := Rect2(portrait.position, portrait.size)
		box.draw_rect(plate.grow(3), TEAL)
		box.draw_rect(plate, Color("#c4eddf"))



func _next_page() -> void:
	body.text = pages.pop_front()
	body.visible_characters = 0
	elapsed = 0
	arrow.hide()


func _process(delta: float) -> void:
	if not visible:
		return
	elapsed += delta
	if body.visible_characters >= 0:
		body.visible_characters = int(elapsed * 32)
		if body.visible_characters >= body.get_total_character_count():
			body.visible_characters = -1
	arrow.visible = body.visible_characters == -1
	arrow.position = box.size - Vector2(33, 25 + roundf(2 * sin(elapsed * 8)))


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if click or event.is_action_pressed("ui_accept") or event.is_action_pressed("map_interact"):
		get_viewport().set_input_as_handled()
		Sfx.play(self, Sfx.CONFIRM, -13.0)
		if body.visible_characters >= 0:
			body.visible_characters = -1
		elif not pages.is_empty():
			_next_page()
		else:
			hide()
			dismissed.emit()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()



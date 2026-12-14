extends Node3D

const Abilities = preload("res://scripts/playtest/ability_registry.gd")
const Roster = preload("res://scripts/playtest/roster.gd")
const TypeArt = preload("res://scripts/playtest/type_art.gd")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const Layout = preload("res://scenes/playtest/arena_art.gd")
const RESOLUTION := Vector2i(640, 360)
const PIXEL_SIZE := 0.45
const PANEL_SIZE := Vector2(RESOLUTION) * PIXEL_SIZE
const BOARD_WHITE := Color("#ffffff")
const PORTRAIT_PAPER := Color("#eef5fb")
const PORTRAIT_STRIPE := Color("#dbe8f4")
const PORTRAIT_RADIUS := 16
const INK := Color("#17283c")
const MUTED := Color("#47607a")

static var _font: SystemFont
static var _bold: SystemFont

var _viewport: SubViewport
var _card: Node2D
var _portrait: Texture2D
var _accent: Color
var _species: Dictionary


func _ready() -> void:
	if _bold == null:
		_bold = display_font().duplicate() as SystemFont
		_bold.font_weight = 700
	_viewport = SubViewport.new()
	_viewport.size = RESOLUTION
	_viewport.disable_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	_card = Node2D.new()
	_card.draw.connect(_draw_card)
	_viewport.add_child(_card)

	var face := Sprite3D.new()
	face.name = "Display"
	face.texture = _viewport.get_texture()
	face.pixel_size = PIXEL_SIZE
	face.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	face.layers = 1 << (Layout.REAR_ARCHITECTURE_LAYER - 1)
	face.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(face)


static func display_font() -> SystemFont:
	if _font == null:
		_font = SystemFont.new()
		_font.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC", "Arial"])
	return _font


func set_fighter(fighter: Fighter) -> void:
	_species = fighter.species.duplicate()
	_species.types = fighter.battle_types
	_species.ability = "受压制" if fighter.gas_suppressed else Abilities.label_for(fighter.ability_id)
	_accent = fighter.accent
	_portrait = Roster.portrait(_species)
	_card.queue_redraw()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func _draw_card() -> void:
	if _species.is_empty():
		return
	_card.draw_rect(Rect2(Vector2.ZERO, Vector2(RESOLUTION)), BOARD_WHITE)
	_card.draw_rect(Rect2(0, 0, 640, 8), _accent)

	var portrait_area := Rect2(24, 28, 252, 304)
	_draw_portrait_plate(portrait_area)
	var center := portrait_area.get_center()
	if _portrait != null:
		var extent := _portrait.get_size()
		extent *= minf(226.0 / extent.x, 260.0 / extent.y)
		_card.draw_texture_rect(_portrait, Rect2(center - extent * 0.5, extent), false)

	_text(Vector2(306, 88), "Lv.%d" % Roster.PLAYTEST_LEVEL, 26, MUTED, _font)
	var name_size := 56
	var title: String = _species.name
	var title_width := _bold.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x
	if title_width > 308.0:
		name_size = floori(name_size * 308.0 / title_width)
	_text(Vector2(303, 158), title, name_size, INK, _bold)
	var x := 306.0
	var badge_size := TypeArt.badge_size(34.0)
	for type: String in _species.types:
		_card.draw_texture_rect(TypeArt.badge(type), Rect2(Vector2(x, 204), badge_size), false)
		x += badge_size.x + 9.0
	_text(Vector2(306, 286), "特性", 20, MUTED, _font)
	_text(Vector2(372, 287), _species.ability, 24, INK, _bold)


func _draw_portrait_plate(bounds: Rect2) -> void:
	var plate := StyleBoxFlat.new()
	plate.bg_color = PORTRAIT_PAPER
	plate.set_corner_radius_all(PORTRAIT_RADIUS)
	_card.draw_style_box(plate, bounds)

	for y in range(6, int(bounds.size.y) - 2, 6):
		var distance := minf(y, bounds.size.y - y - 2.0)
		var corner_offset := maxf(PORTRAIT_RADIUS - distance, 0.0)
		# Inset the ends of each stripe so it stays inside the rounded silhouette.
		var inset := ceilf(PORTRAIT_RADIUS - sqrt(PORTRAIT_RADIUS * PORTRAIT_RADIUS - corner_offset * corner_offset))
		_card.draw_rect(Rect2(bounds.position + Vector2(inset, y),
			Vector2(bounds.size.x - 2.0 * inset, 2.0)), PORTRAIT_STRIPE)


func _text(point: Vector2, value: String, text_size: int, color: Color, font: Font) -> void:
	_card.draw_string(font, point, value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, text_size, color)

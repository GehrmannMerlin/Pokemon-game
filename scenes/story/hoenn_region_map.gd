extends Control
## Small interactive overview built from Emerald's 28×15 region-map section layout.

signal destination_selected(map_id: StringName, spawn_cell: Vector2i)

const UI := preload("res://scripts/ui/ui_kit.gd")
const EDGE := Color("#294f55")
const GRID_ORIGIN := Vector2(31, 37)
const CELL_SIZE := 16.4
const REGION_ROWS := [
	".LLTLLLLL..LTL..............",
	".L....MML..L.L..............",
	"LL....MML..L.L..M...........",
	"L....TLLL..L.LLLLLTT~~~~~~..",
	"L.......L..L....L...~~~~~~..",
	"TLLLL...L..L....L...~~~~TT..",
	"T...TLLLTTLLLLLLL...~~~~~~..",
	"L.......L...........~T~~~~..",
	"L...LLLLL...........~~~~~~.T",
	"LTLLT...L..............~~~~T",
	"~...L...T~~~~~~~~T~~~~~~~~..",
	"~...T...T...................",
	"~.......~.............I.....",
	"~~~.....~...................",
	"..T~~~~~~...I...............",
]
const WATER := Color("#5f9eaa")
const LAND := Color("#91c39b")
const TOWN := Color("#c8dba2")
const MOUNTAIN := Color("#c7896d")
const ISLAND := Color("#d8b178")
const OCEAN_ROUTE := Color("#5594a4")

var _current_map_id: StringName = &""
var _destinations: Array = []


func configure(current_map_id: StringName, destinations: Array) -> void:
	_current_map_id = current_map_id
	_destinations = destinations.duplicate(true)
	_build_markers()
	queue_redraw()


func _build_markers() -> void:
	for child in get_children():
		child.queue_free()
	for index in range(_destinations.size()):
		var destination: Dictionary = _destinations[index]
		var marker := Button.new()
		marker.name = "MapMarker_%02d" % (index + 1)
		marker.text = str(index + 1)
		marker.focus_mode = Control.FOCUS_NONE
		marker.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		marker.tooltip_text = String(destination.get("name", ""))
		marker.add_theme_font_override("font", UI.PIXEL_FONT)
		marker.add_theme_font_size_override("font_size", 10)
		var available := bool(destination.get("available", false))
		var is_current := StringName(destination.get("map_id", &"")) == _current_map_id and available
		var fill := UI.ACCENT if is_current else Color("#343530")
		var border := UI.CARD if is_current else UI.LINE
		var ink := Color.WHITE if available else UI.CARD_SOFT
		marker.add_theme_color_override("font_color", ink)
		marker.add_theme_color_override("font_hover_color", Color.WHITE)
		marker.add_theme_color_override("font_pressed_color", Color.WHITE)
		marker.add_theme_color_override("font_disabled_color", ink)
		marker.add_theme_stylebox_override("normal", UI.box(fill, border, 99, 2))
		marker.add_theme_stylebox_override("hover", UI.box(fill.lightened(0.15), border, 99, 2))
		marker.add_theme_stylebox_override("pressed", UI.box(UI.ACCENT_EDGE, border, 99, 2))
		marker.add_theme_stylebox_override("disabled", UI.box(Color("#777972"), UI.LINE_STRONG, 99, 2))
		marker.disabled = not available
		var map_cell: Vector2 = destination.get("region_cell", Vector2.ZERO)
		var center := GRID_ORIGIN + Vector2((map_cell.x + 0.5) * CELL_SIZE, (map_cell.y + 0.5) * CELL_SIZE)
		marker.position = center - Vector2(12, 12)
		marker.size = Vector2(24, 24)
		if available:
			marker.pressed.connect(_emit_destination.bind(
				StringName(destination.get("map_id", &"")),
				destination.get("spawn_cell", Vector2i(-1, -1))))
		add_child(marker)


func _emit_destination(map_id: StringName, spawn_cell: Vector2i) -> void:
	destination_selected.emit(map_id, spawn_cell)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), WATER)
	# Short wave marks leave the route tiles readable while giving the sea some texture.
	for y in range(14, int(size.y) - 10, 25):
		for x in range(12 + (int(y / 25) % 2) * 12, int(size.x) - 14, 28):
			var wave := Vector2(x, y)
			draw_line(wave, wave + Vector2(5, -2), Color("#b9dfd355"), 1.0, true)
			draw_line(wave + Vector2(5, -2), wave + Vector2(10, 0), Color("#b9dfd355"), 1.0, true)
	for y in REGION_ROWS.size():
		var row: String = REGION_ROWS[y]
		for x in row.length():
			var terrain := row.substr(x, 1)
			if terrain == ".":
				continue
			var tile := Rect2(GRID_ORIGIN + Vector2(x, y) * CELL_SIZE, Vector2.ONE * (CELL_SIZE + 0.2))
			draw_rect(tile, _terrain_color(terrain))
			if terrain in ["L", "T", "M", "I"]:
				draw_rect(Rect2(tile.position + Vector2(3, 3), Vector2(2, 2)), Color("#f7f1d633"))
				_draw_coast_edges(x, y, tile)
	draw_rect(Rect2(GRID_ORIGIN - Vector2.ONE, Vector2(CELL_SIZE * 28, CELL_SIZE * 15) + Vector2(2, 2)),
		Color(EDGE, 0.75), false, 1.0)
	draw_string(UI.PIXEL_FONT, Vector2(12, size.y - 14), "丰缘地区  北 ↑", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#e9f0d9"))


func _terrain_color(terrain: String) -> Color:
	match terrain:
		"L": return LAND
		"T": return TOWN
		"M": return MOUNTAIN
		"I": return ISLAND
		"~": return OCEAN_ROUTE
	return WATER


func _cell_at(x: int, y: int) -> String:
	if y < 0 or y >= REGION_ROWS.size() or x < 0 or x >= REGION_ROWS[y].length():
		return "."
	return REGION_ROWS[y].substr(x, 1)


func _draw_coast_edges(x: int, y: int, tile: Rect2) -> void:
	var right := tile.position + Vector2(tile.size.x, 0)
	var bottom_right := tile.position + tile.size
	var bottom_left := tile.position + Vector2(0, tile.size.y)
	if not (_cell_at(x, y - 1) in ["L", "T", "M", "I"]):
		draw_line(tile.position, right, Color(EDGE, 0.9), 1.5, true)
	if not (_cell_at(x + 1, y) in ["L", "T", "M", "I"]):
		draw_line(right, bottom_right, Color(EDGE, 0.9), 1.5, true)
	if not (_cell_at(x, y + 1) in ["L", "T", "M", "I"]):
		draw_line(bottom_left, bottom_right, Color(EDGE, 0.9), 1.5, true)
	if not (_cell_at(x - 1, y) in ["L", "T", "M", "I"]):
		draw_line(tile.position, bottom_left, Color(EDGE, 0.9), 1.5, true)

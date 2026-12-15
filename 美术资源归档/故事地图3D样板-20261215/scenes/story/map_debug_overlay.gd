extends Node2D
## Optional runtime inspection layer for Emerald map data and metatile composition.

const MapCatalog := preload("res://scripts/maps/map_catalog.gd")
const CELL_SIZE := 16

var map_data: Dictionary = {}
var actor: Node2D
var layer_view := "All"
var draw_map_markers := true
var status_panel_enabled := true
var _metatiles: Dictionary = {}
var _status_layer: CanvasLayer
var _status_label: Label
var _refresh_frames := 0


func _ready() -> void:
	name = "MapDebugOverlay"
	z_index = 40
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	if status_panel_enabled:
		_build_status_label()


## Used by the 2.5D story presentation so only the status panel stays in the
## flat 2D viewport while the cell grid is drawn inside the tilted map plane.
func set_map_drawing_enabled(enabled: bool) -> void:
	draw_map_markers = enabled
	queue_redraw()


func configure(source_map: Dictionary, player_actor: Node2D) -> void:
	map_data = source_map
	actor = player_actor
	_metatiles = MapCatalog.metatile_index(map_data.get("tilesets", {}))
	_refresh_status()
	queue_redraw()


func set_debug_visible(enabled: bool) -> void:
	visible = enabled
	if _status_layer != null:
		_status_layer.visible = enabled
	_refresh_status()
	queue_redraw()


func set_layer_view(name: String) -> void:
	layer_view = name
	_refresh_status()


func inspect_cell(cell: Vector2i) -> Dictionary:
	var grid: Array = map_data.get("grid", [])
	if cell.y < 0 or cell.x < 0 or cell.y >= grid.size() or cell.x >= grid[cell.y].size():
		return {}
	var terrain: Dictionary = grid[cell.y][cell.x]
	var metatile_id := int(terrain.get("metatile_id", -1))
	var metatile: Dictionary = _metatiles.get(metatile_id, {})
	return {
		"cell": cell,
		"metatile_id": metatile_id,
		"collision": int(terrain.get("collision", 1)),
		"elevation": int(terrain.get("elevation", 0)),
		"behavior_name": String(terrain.get("behavior_name", "")),
		"source_tileset": String(metatile.get("source_tileset", terrain.get("source_tileset", ""))),
		"local_metatile_id": int(metatile.get("source_local_metatile_id", terrain.get("local_metatile_id", -1))),
		"tile_entries": metatile.get("tile_entries", []),
	}


func _process(_delta: float) -> void:
	if not visible:
		return
	_refresh_frames += 1
	if _refresh_frames >= 8:
		_refresh_frames = 0
		_refresh_status()
		queue_redraw()


func _draw() -> void:
	if not visible or map_data.is_empty() or not draw_map_markers:
		return
	var grid: Array = map_data.get("grid", [])
	var width := int(map_data.get("width", 0))
	var height := int(map_data.get("height", 0))
	var inverse := get_global_transform_with_canvas().affine_inverse()
	var viewport_size := get_viewport_rect().size
	var first := inverse * Vector2.ZERO
	var last := inverse * viewport_size
	var min_x := clampi(floori(minf(first.x, last.x) / CELL_SIZE) - 1, 0, width)
	var max_x := clampi(ceili(maxf(first.x, last.x) / CELL_SIZE) + 1, 0, width)
	var min_y := clampi(floori(minf(first.y, last.y) / CELL_SIZE) - 1, 0, height)
	var max_y := clampi(ceili(maxf(first.y, last.y) / CELL_SIZE) + 1, 0, height)
	for y in range(min_y, max_y):
		for x in range(min_x, max_x):
			var terrain: Dictionary = grid[y][x]
			var cell_rect := Rect2(Vector2(x, y) * CELL_SIZE, Vector2.ONE * CELL_SIZE)
			if int(terrain.get("collision", 1)) != 0:
				draw_rect(cell_rect, Color(0.95, 0.14, 0.20, 0.22), true)
			draw_string(ThemeDB.fallback_font, cell_rect.position + Vector2(1, 7), "%03d" % int(terrain.get("metatile_id", 0)), HORIZONTAL_ALIGNMENT_LEFT, CELL_SIZE - 1, 6, Color(1, 1, 1, 0.9))
	for x in range(min_x, max_x + 1):
		draw_line(Vector2(x * CELL_SIZE, min_y * CELL_SIZE), Vector2(x * CELL_SIZE, max_y * CELL_SIZE), Color(0.1, 0.13, 0.18, 0.68), 1.0)
	for y in range(min_y, max_y + 1):
		draw_line(Vector2(min_x * CELL_SIZE, y * CELL_SIZE), Vector2(max_x * CELL_SIZE, y * CELL_SIZE), Color(0.1, 0.13, 0.18, 0.68), 1.0)
	_draw_event_markers("warp_events", Color(0.82, 0.32, 1.0, 0.95), min_x, max_x, min_y, max_y)
	_draw_event_markers("npc_events", Color(0.25, 0.8, 1.0, 0.95), min_x, max_x, min_y, max_y)
	_draw_event_markers("bg_events", Color(1.0, 0.77, 0.2, 0.95), min_x, max_x, min_y, max_y)
	_draw_event_markers("coord_events", Color(1.0, 0.36, 0.22, 0.95), min_x, max_x, min_y, max_y)
	for zone: Variant in map_data.get("encounter_zones", []):
		if zone is not Dictionary:
			continue
		for cell_data: Variant in zone.get("cells", []):
			if not cell_data is Dictionary:
				continue
			var cell := Vector2i(int(cell_data.get("x", -1)), int(cell_data.get("y", -1)))
			if _cell_in_view(cell, min_x, max_x, min_y, max_y):
				draw_rect(Rect2(Vector2(cell) * CELL_SIZE + Vector2.ONE * 5, Vector2.ONE * 6), Color(0.36, 1.0, 0.35, 0.95), true)


func _draw_event_markers(event_key: String, marker_color: Color, min_x: int, max_x: int, min_y: int, max_y: int) -> void:
	for event: Variant in map_data.get(event_key, []):
		if not event is Dictionary:
			continue
		var cell_data: Dictionary = event.get("cell", {})
		var cell := Vector2i(int(cell_data.get("x", -1)), int(cell_data.get("y", -1)))
		if _cell_in_view(cell, min_x, max_x, min_y, max_y):
			draw_rect(Rect2(Vector2(cell) * CELL_SIZE + Vector2.ONE * 3, Vector2.ONE * 10), marker_color, false, 2.0)


func _cell_in_view(cell: Vector2i, min_x: int, max_x: int, min_y: int, max_y: int) -> bool:
	return cell.x >= min_x and cell.x < max_x and cell.y >= min_y and cell.y < max_y


func _build_status_label() -> void:
	_status_layer = CanvasLayer.new()
	_status_layer.name = "MapDebugStatusLayer"
	_status_layer.layer = 30
	_status_layer.visible = false
	add_child(_status_layer)
	var panel := PanelContainer.new()
	panel.name = "StatusPanel"
	panel.position = Vector2(268, 16)
	panel.custom_minimum_size = Vector2(600, 66)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.12, 0.16, 0.94)
	style.border_color = Color(0.52, 0.78, 0.88, 1.0)
	style.set_border_width_all(2)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", style)
	_status_layer.add_child(panel)
	_status_label = Label.new()
	_status_label.name = "InspectionText"
	_status_label.add_theme_color_override("font_color", Color("eff7ff"))
	_status_label.add_theme_font_size_override("font_size", 13)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(_status_label)


func _refresh_status() -> void:
	if _status_label == null:
		return
	if actor == null or not is_instance_valid(actor):
		_status_label.text = "F3 调试 | F4 图层 | F5 快速切图 | 当前图层：%s" % layer_view
		return
	var cell: Vector2i = actor.get("cell")
	var info := inspect_cell(cell)
	var entries: Array = info.get("tile_entries", [])
	var subtile_text := PackedStringArray()
	for entry: Variant in entries:
		if entry is Dictionary:
			subtile_text.append("%d/P%d%s%s" % [int(entry.get("tile_id", -1)), int(entry.get("palette", 0)), "H" if bool(entry.get("flip_h", false)) else "", "V" if bool(entry.get("flip_v", false)) else ""])
	_status_label.text = "F3 调试  ·  F4 切图层  ·  F5 快速切图  ·  当前：%s\n%s (%d,%d)  Metatile %03d  %s  碰撞 %d  高度 %d  %s:%d  子图 [%s]" % [
		layer_view,
		String(map_data.get("name", map_data.get("id", ""))), cell.x, cell.y,
		int(info.get("metatile_id", -1)), String(info.get("behavior_name", "")), int(info.get("collision", 1)),
		int(info.get("elevation", 0)), String(info.get("source_tileset", "")), int(info.get("local_metatile_id", -1)),
		", ".join(subtile_text),
	]

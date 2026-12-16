extends Node2D
## Native TileMapLayer renderer for normalized 16x16 Emerald metatiles.

const MapCatalog := preload("res://scripts/maps/map_catalog.gd")
const ATLAS_COLUMNS := 16
const CELL_SIZE := 16
const CANOPY_SHADER := preload("res://scenes/story/canopy.gdshader")
const TREE_TIPS_LEFT := [454, 462, 488]
const TREE_TIPS_RIGHT := [455, 463, 489]

var map_id: StringName = &""
var map_data: Dictionary = {}
var map_size_pixels := Vector2i.ZERO
var ground: TileMapLayer
var ground_detail: TileMapLayer
var props: TileMapLayer
var entities: Node2D
var foreground: TileMapLayer
var animated: Node2D
var _built := false
var _tile_paint_pending := false
var _border_margin := Vector2i.ZERO
# Preserve is_visible_in_tree() on ActorSprite: the 3D proxy uses that flag.
var render_tiles := true:
	set(value):
		render_tiles = value
		modulate.a = 1.0 if value else 0.0
static var _animation_frames: Dictionary = {}
var _animated_groups: Array[Dictionary] = []


func build(source_map_data: Dictionary, defer_2d: bool = false) -> void:
	_clear_layers()
	_border_margin = Vector2i.ZERO
	_tile_paint_pending = defer_2d
	render_tiles = not defer_2d
	map_data = source_map_data.duplicate(true)
	map_id = StringName(map_data.get("id", ""))
	var width := int(map_data.get("width", 0))
	var height := int(map_data.get("height", 0))
	map_size_pixels = Vector2i(width * CELL_SIZE, height * CELL_SIZE)
	var tilesets: Dictionary = map_data.get("tilesets", {})
	var tile_set_path := MapCatalog.resolve_resource_path(String(tilesets.get("tile_set", "")))
	var shared_tile_set := _source_atlases(tilesets) if defer_2d else null
	if shared_tile_set == null:
		shared_tile_set = ResourceLoader.load(tile_set_path, "TileSet") as TileSet
	if shared_tile_set == null:
		push_error("Could not load map TileSet for %s from %s" % [map_id, tile_set_path])
		return
	ground = _create_tile_layer("Ground", -2, shared_tile_set)
	ground_detail = _create_tile_layer("GroundDetail", -1, shared_tile_set)
	props = _create_tile_layer("Props", 0, shared_tile_set)
	entities = Node2D.new()
	entities.name = "Entities"
	entities.z_index = 1
	entities.y_sort_enabled = true
	entities.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(entities)
	# Children of both layers share one depth ordering. Sort an overhang at
	# its lower edge so a character emerging on the near side draws in front.
	y_sort_enabled = true
	foreground = _create_tile_layer("Foreground", entities.z_index, shared_tile_set)
	foreground.y_sort_enabled = true
	foreground.y_sort_origin = CELL_SIZE / 2 - 1
	animated = Node2D.new()
	animated.name = "Animated"
	animated.z_index = 3
	animated.y_sort_enabled = true
	animated.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(animated)
	if not defer_2d:
		_paint_layers()
	_built = true


# 3D composes art from these same three PNGs. Parsing the generated .tres
# also decodes millions of embedded RGBA numbers and every 2D tile record.
# Delay that work until an actual 2D view (F3 or fallback) needs the cells.
func _source_atlases(tilesets: Dictionary) -> TileSet:
	var files: Dictionary = tilesets.get("atlas_files", {})
	var result := TileSet.new()
	for plane in ["ground", "behind_entities", "foreground"]:
		var path := MapCatalog.resolve_resource_path(String(files.get(plane, "")))
		if path.is_empty() or not ResourceLoader.exists(path):
			return null
		var atlas := TileSetAtlasSource.new()
		atlas.texture = ResourceLoader.load(path, "Texture2D") as Texture2D
		if atlas.texture == null:
			return null
		result.add_source(atlas, result.get_source_count())
	return result


func _paint_layers() -> void:
	if _tile_paint_pending:
		var path := MapCatalog.resolve_resource_path(String(map_data.tilesets.tile_set))
		var full_set := ResourceLoader.load(path, "TileSet") as TileSet
		if full_set == null:
			return
		for layer: TileMapLayer in [ground, ground_detail, props, foreground]:
			layer.tile_set = full_set
		_tile_paint_pending = false
		if _border_margin != Vector2i.ZERO:
			extend_border(_border_margin)
	_paint_map_cells()
	_paint_ground_details()
	_setup_animated_tiles()


func get_layer_names() -> PackedStringArray:
	return PackedStringArray(["Ground", "GroundDetail", "Props", "Entities", "Foreground", "Animated"])


func is_built() -> bool:
	return _built


func get_animated_tile_count() -> int:
	var result := 0
	for group: Dictionary in _animated_groups:
		result += group.get("sprites", []).size()
	return result


func get_animation_frame_index(animation_name: String) -> int:
	for group: Dictionary in _animated_groups:
		if String(group.get("name", "")) == animation_name:
			var sequence: Array = group.get("frame_sequence", [])
			if sequence.is_empty():
				return -1
			return int(sequence[int(group.get("frame_cursor", 0))])
	return -1


func advance_animations(delta: float) -> void:
	for group_index in _animated_groups.size():
		var group: Dictionary = _animated_groups[group_index]
		var sequence: Array = group.get("frame_sequence", [])
		if sequence.size() < 2:
			continue
		var elapsed := float(group.get("elapsed", 0.0)) + maxf(delta, 0.0)
		var duration := float(group.get("frame_duration_seconds", 0.0))
		if duration <= 0.0:
			continue
		var frame_cursor := int(group.get("frame_cursor", 0))
		var changed := false
		while elapsed >= duration:
			elapsed -= duration
			frame_cursor = (frame_cursor + 1) % sequence.size()
			changed = true
		group["elapsed"] = elapsed
		group["frame_cursor"] = frame_cursor
		if changed:
			_apply_animation_frame(group_index, int(sequence[frame_cursor]))


func _process(delta: float) -> void:
	if not _built or not render_tiles or (not _tile_paint_pending and _animated_groups.is_empty()):
		return
	# Connected maps share a canvas. Skip offscreen water and flower updates.
	var bounds := get_global_transform_with_canvas() * Rect2(Vector2.ZERO, Vector2(map_size_pixels))
	if _tile_paint_pending and bounds.intersects(get_viewport_rect().grow(CELL_SIZE * 2)):
		_paint_layers()
	if bounds.intersects(get_viewport_rect()):
		advance_animations(delta)


func _create_tile_layer(layer_name: String, layer_z: int, shared_tile_set: TileSet) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.name = layer_name
	layer.tile_set = shared_tile_set
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layer.z_index = layer_z
	layer.collision_enabled = false
	add_child(layer)
	return layer


# Border graphics sit below every real grid, including adjacent maps.
# These cells never participate in movement or event lookups.
func extend_border(margin: Vector2i) -> void:
	if _tile_paint_pending:
		_border_margin = margin
		return
	var pattern: Array = map_data.get("border_grid", [])
	if pattern.is_empty() or pattern[0].is_empty():
		return
	var base := _create_tile_layer("BorderGround", -5, ground.tile_set)
	var detail := _create_tile_layer("BorderDetail", -4, ground.tile_set)
	var size := map_size_pixels / CELL_SIZE
	for y in range(-margin.y, size.y + margin.y):
		var row: Array = pattern[posmod(y, pattern.size())]
		for x in range(-margin.x, size.x + margin.x):
			if x >= 0 and y >= 0 and x < size.x and y < size.y:
				continue
			var tile := int(row[posmod(x, row.size())])
			var atlas := Vector2i(tile % ATLAS_COLUMNS, int(tile / ATLAS_COLUMNS))
			base.set_cell(Vector2i(x, y), 0, atlas)
			detail.set_cell(Vector2i(x, y), 2, atlas)


func _paint_map_cells() -> void:
	var width := int(map_data.get("width", 0))
	var height := int(map_data.get("height", 0))
	var grid: Array = map_data.get("grid", [])
	var general: bool = map_data.tilesets.get("primary") == "gTileset_General"
	var leaves := ShaderMaterial.new()
	leaves.shader = CANOPY_SHADER
	for y in height:
		for x in width:
			var cell: Dictionary = grid[y][x]
			var coords := Vector2i(x, y)
			var metatile_id := int(cell.get("metatile_id", 0))
			var atlas_coords := Vector2i(metatile_id % ATLAS_COLUMNS, int(metatile_id / ATLAS_COLUMNS))
			ground.set_cell(coords, 0, atlas_coords)
			if int(cell.get("layer_type", 0)) == 1:
				props.set_cell(coords, 1, atlas_coords)
			else:
				foreground.set_cell(coords, 2, atlas_coords)
			if general and metatile_id in TREE_TIPS_LEFT and x + 1 < width and y + 1 < height:
				if int(grid[y][x + 1].metatile_id) in TREE_TIPS_RIGHT and int(grid[y + 1][x].metatile_id) in [468, 470]:
					_add_tree_crown(coords, leaves)


func _add_tree_crown(coords: Vector2i, leaves: ShaderMaterial) -> void:
	# The source tip only occupies the last four pixels of a tile. Continue
	# the canopy using the paired 468/469 foliage already in the base atlas.
	var atlas := ground.tile_set.get_source(0) as TileSetAtlasSource
	var crown := Sprite2D.new()
	crown.texture = atlas.texture
	crown.region_enabled = true
	crown.region_rect = Rect2(4 * CELL_SIZE, 29 * CELL_SIZE, 32, 28)
	crown.centered = false
	crown.position = Vector2(coords * CELL_SIZE) + Vector2(0, 15)
	crown.offset = Vector2(0, -11)
	crown.material = leaves
	foreground.add_child(crown)


func _paint_ground_details() -> void:
	var details: Variant = map_data.get("ground_detail", [])
	if not details is Array:
		return
	for entry: Variant in details:
		if not entry is Dictionary:
			continue
		var cell: Dictionary = entry.get("cell", {})
		var coords := Vector2i(int(cell.get("x", -1)), int(cell.get("y", -1)))
		var metatile_id := int(entry.get("metatile_id", -1))
		if _cell_in_bounds(coords) and metatile_id >= 0 and metatile_id < 1024:
			ground_detail.set_cell(coords, 0, Vector2i(metatile_id % ATLAS_COLUMNS, int(metatile_id / ATLAS_COLUMNS)))


func _setup_animated_tiles() -> void:
	var tilesets: Dictionary = map_data.get("tilesets", {})
	var metatiles_by_id := MapCatalog.metatile_index(tilesets)
	var animations: Array = map_data.get("animation_refs", [])
	var grid: Array = map_data.get("grid", [])
	for animation: Variant in animations:
		if not animation is Dictionary or animation.get("playback_status", "") != "resolved":
			continue
		var tile_start := int(animation.get("tile_start", -1))
		var tile_count := int(animation.get("tile_count", 0))
		var sequence: Array = animation.get("frame_sequence", [])
		var frames: Array = animation.get("frames", [])
		if tile_start < 0 or tile_count <= 0 or sequence.is_empty() or frames.is_empty():
			continue
		var key := "%s/%s/%s" % [tilesets.bundle_id, animation.name, tile_start]
		if not _animation_frames.has(key):
			_animation_frames[key] = _load_animation_textures(animation)
		var textures_by_palette: Dictionary = _animation_frames[key]
		if textures_by_palette.is_empty():
			continue
		var group := {
			"name": String(animation.get("name", "")),
			"frame_sequence": sequence,
			"frame_cursor": 0,
			"elapsed": 0.0,
			"frame_duration_seconds": float(animation.get("frame_duration_frames", 0)) / 60.0,
			"textures_by_palette": textures_by_palette,
			"sprites": [],
		}
		for y in int(map_data.get("height", 0)):
			for x in int(map_data.get("width", 0)):
				var cell: Dictionary = grid[y][x]
				var meta: Dictionary = metatiles_by_id.get(int(cell.get("metatile_id", -1)), {})
				if meta.is_empty():
					continue
				var entries: Array = meta.get("tile_entries", [])
				for entry_index in entries.size():
					var entry: Dictionary = entries[entry_index]
					var tile_id := int(entry.get("tile_id", -1))
					if tile_id < tile_start or tile_id >= tile_start + tile_count:
						continue
					var palette_id := int(entry.get("palette", 0))
					if not textures_by_palette.has(palette_id):
						continue
					var local_tile := tile_id - tile_start
					var frame_texture: Texture2D = textures_by_palette[palette_id].get(int(sequence[0]), null)
					if frame_texture == null:
						continue
					var frame_columns := int(frame_texture.get_width() / CELL_SIZE * 2)
					if frame_columns <= 0:
						continue
					var subcell := entry_index % 4
					var sprite := Sprite2D.new()
					sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
					sprite.centered = true
					sprite.texture = frame_texture
					sprite.region_enabled = true
					sprite.region_rect = Rect2((local_tile % frame_columns) * 8, int(local_tile / frame_columns) * 8, 8, 8)
					sprite.flip_h = bool(entry.get("flip_h", false))
					sprite.flip_v = bool(entry.get("flip_v", false))
					sprite.position = Vector2(x * CELL_SIZE + (subcell % 2) * 8 + 4, y * CELL_SIZE + int(subcell / 2) * 8 + 4)
					if entry_index < 4:
						sprite.z_index = -5
					elif int(cell.get("layer_type", 0)) == 1:
						sprite.z_index = -3
					else:
						sprite.z_index = entities.z_index - animated.z_index
						var base_y := y * CELL_SIZE + CELL_SIZE - 1
						sprite.offset.y = sprite.position.y - base_y
						sprite.position.y = base_y
					animated.add_child(sprite)
					group["sprites"].append({"sprite": sprite, "palette_id": palette_id, "local_tile": local_tile, "subcell": subcell})
		if not group["sprites"].is_empty():
			_animated_groups.append(group)


func _load_animation_textures(animation: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	var palette_ids: Array = animation.get("palette_ids", [])
	for palette_value: Variant in palette_ids:
		var palette_id := int(palette_value)
		var frame_map: Dictionary = {}
		for frame: Variant in animation.get("frames", []):
			if not frame is Dictionary:
				continue
			var palette_outputs: Dictionary = frame.get("palette_outputs", {})
			var relative_path := String(palette_outputs.get(str(palette_id), ""))
			var texture_path := MapCatalog.resolve_resource_path(relative_path)
			if texture_path.is_empty() or not FileAccess.file_exists(texture_path):
				continue
			var texture: Texture2D = ResourceLoader.load(texture_path, "Texture2D") as Texture2D if ResourceLoader.exists(texture_path) else null
			if texture == null:
				var image := Image.new()
				if image.load(texture_path) == OK:
					texture = ImageTexture.create_from_image(image)
			if texture != null:
				frame_map[int(frame.get("index", -1))] = texture
		if not frame_map.is_empty():
			result[palette_id] = frame_map
	return result


func _apply_animation_frame(group_index: int, frame_index: int) -> void:
	if group_index < 0 or group_index >= _animated_groups.size():
		return
	var group: Dictionary = _animated_groups[group_index]
	var textures_by_palette: Dictionary = group.get("textures_by_palette", {})
	for record: Dictionary in group.get("sprites", []):
		var sprite: Sprite2D = record.get("sprite")
		var frame_map: Dictionary = textures_by_palette.get(int(record.get("palette_id", 0)), {})
		var texture: Texture2D = frame_map.get(frame_index, null)
		if sprite == null or texture == null:
			continue
		sprite.texture = texture
		var local_tile := int(record.get("local_tile", 0))
		var columns := int(texture.get_width() / CELL_SIZE * 2)
		sprite.region_rect = Rect2((local_tile % columns) * 8, int(local_tile / columns) * 8, 8, 8)


func _cell_in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < int(map_data.get("width", 0)) and cell.y < int(map_data.get("height", 0))


func _clear_layers() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	ground = null
	ground_detail = null
	props = null
	entities = null
	foreground = null
	animated = null
	_animated_groups.clear()
	_built = false

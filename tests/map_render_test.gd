extends SceneTree
## Verifies normalized Emerald map JSON is rendered through native TileMapLayers.

const MapCatalog := preload("res://scripts/maps/map_catalog.gd")
const DataMap := preload("res://scenes/story/data_map.gd")


func _initialize() -> void:
	var failures: Array[String] = []
	var map_data: Dictionary = MapCatalog.load_map(&"starter_town")
	if map_data.is_empty():
		failures.append("MapCatalog should load the authored Emerald starter town JSON")
	else:
		var map_node := DataMap.new()
		map_node.name = "RenderTestMap"
		map_node.build(map_data)
		root.add_child(map_node)
		await process_frame
		_check_layers(map_node, map_data, failures)
		map_node.queue_free()
		await process_frame
	if failures.is_empty():
		print("Emerald map layer rendering checks passed.")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)


func _check_layers(map_node: Node2D, map_data: Dictionary, failures: Array[String]) -> void:
	for layer_name in ["Ground", "GroundDetail", "Props", "Entities", "Foreground", "Animated"]:
		if map_node.get_node_or_null(NodePath(layer_name)) == null:
			failures.append("DataMap is missing logical layer %s" % layer_name)
	var ground := map_node.get_node_or_null("Ground") as TileMapLayer
	var detail := map_node.get_node_or_null("GroundDetail") as TileMapLayer
	var props := map_node.get_node_or_null("Props") as TileMapLayer
	var entities := map_node.get_node_or_null("Entities") as Node2D
	var foreground := map_node.get_node_or_null("Foreground") as TileMapLayer
	var animated := map_node.get_node_or_null("Animated") as Node2D
	if ground == null or detail == null or props == null or entities == null or foreground == null or animated == null:
		return
	var width := int(map_data.get("width", 0))
	var height := int(map_data.get("height", 0))
	if ground.get_used_cells().size() != width * height:
		failures.append("Ground should render exactly one Emerald metatile for each map cell")
	if ground.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST or props.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST or foreground.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST:
		failures.append("all TileMapLayer textures should use nearest-neighbor filtering")
	if props.z_index >= entities.z_index or entities.z_index != foreground.z_index \
			or not map_node.y_sort_enabled or not foreground.y_sort_enabled or foreground.y_sort_origin != 7:
		failures.append("covered tiles, entities, and foreground are not ordered for occlusion")
	if not entities.y_sort_enabled:
		failures.append("the shared entity layer should y-sort player and NPCs")
	var grid: Array = map_data.get("grid", [])
	var checked_covered := false
	var checked_foreground := false
	for y in height:
		for x in width:
			var cell: Dictionary = grid[y][x]
			var coord := Vector2i(x, y)
			if ground.get_cell_source_id(coord) != 0:
				failures.append("ground cell %s does not use the base atlas source" % coord)
				return
			var layer_type := int(cell.get("layer_type", 0))
			if layer_type == 1:
				if props.get_cell_source_id(coord) != 1:
					failures.append("covered metatile %s should use the behind-entities atlas" % coord)
					return
				checked_covered = true
			else:
				if foreground.get_cell_source_id(coord) != 2:
					failures.append("normal/split metatile %s should use the foreground atlas" % coord)
					return
				checked_foreground = true
	if not checked_covered or not checked_foreground:
		failures.append("sample should exercise both covered and foreground metatile render paths")
	if map_node.get_animated_tile_count() <= 0 or animated.get_child_count() <= 0:
		failures.append("source animation frames should overlay the animated metatile tile slots")
	elif map_node.get_animation_frame_index("flower") != 0:
		failures.append("source flower animation should begin on its first declared frame")
	else:
		map_node.advance_animations(16.0 / 60.0)
		if map_node.get_animation_frame_index("flower") != 1:
			failures.append("source animation sequence should advance after its decoded 16-frame interval")

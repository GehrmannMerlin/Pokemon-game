extends SceneTree
## 校验未白镇 16×16 TileSet 能在 Godot 中加载，并核对地形、碰撞与排序数据。
## 运行：godot --headless --path . --script tests/tileset_check.gd

const TILESET_PATH := "res://assets/maps/tilesets/town_16.tres"
const TOWN := 0
const FARM := 1
const TownPaint = preload("res://scripts/tools/town_paint.gd")

var _failures: int = 0


func _init() -> void:
	var board: TileSet = load(TILESET_PATH)
	_check(board != null, "TileSet 能作为资源载入")
	if board == null:
		_finish()
		return

	_check(board.tile_size == Vector2i(16, 16), "瓦片尺寸为 16×16")
	_check(board.get_source_count() == 2, "包含 Tiny Town 与 Tiny Farm 两个图集来源")
	_check(board.get_terrain_sets_count() == 1, "有且只有一组地形")
	_check(board.get_terrain_set_mode(0) == TileSet.TERRAIN_MODE_MATCH_CORNERS_AND_SIDES,
		"地形按四边四角匹配")
	_check(board.get_terrains_count(0) == 2, "地形包含草地与泥路")
	_check(board.get_terrain_name(0, 1) == "泥路", "泥路名称可读")
	_check(board.get_physics_layers_count() == 1, "有一个碰撞层")
	_check(board.get_physics_layer_collision_layer(0) == 1, "碰撞层为第 1 层")

	for source_id: int in [TOWN, FARM]:
		var source := board.get_source(source_id) as TileSetAtlasSource
		_check(source != null, "图集来源 %d 是图集" % source_id)
		if source != null:
			_check(source.texture != null, "图集来源 %d 的贴图已载入" % source_id)

	_check(_road_bits(board, 25) == 8, "泥路中心连接四边四角")
	_check(_road_bits(board, 13) == 5, "上边过渡保留三面泥路")
	_check(_road_bits(board, 12) == 3, "左上圆角过渡保留两面泥路")
	_check(_road_bits(board, 39) == 3, "左上直角过渡与圆角同方位")
	_check(_room_of(board, 0) == 0, "草地瓦片不属于泥路地形")

	_check(_has_collision(board, TOWN, 3), "树木占据整格")
	_check(_has_collision(board, TOWN, 81), "围栏占据整格")
	_check(_has_collision(board, TOWN, 72), "墙体占据整格")
	_check(_has_collision(board, TOWN, 83), "木牌占据整格")
	_check(not _has_collision(board, TOWN, 48), "屋顶不带碰撞")
	_check(not _has_collision(board, TOWN, 96), "石地可通行")
	_check(not _has_collision(board, TOWN, 0), "草地可通行")
	_check(_has_collision(board, FARM, 89), "农场大石头占据整格")

	_check(_sort_origin(board, TOWN, 3) == 8, "树木按格子底边排序")
	_check(_sort_origin(board, TOWN, 0) == 0, "地面瓦片不额外排序")
	_check(_sort_origin(board, TOWN, 52) == 8, "屋顶按格子底边排序")

	print("已收录瓦片：城镇 %d 张，农场 %d 张" % [_tile_count(board, TOWN), _tile_count(board, FARM)])
	_check_painter(board)
	_finish()


func _check_painter(board: TileSet) -> void:
	## 3×2 泥路块应得到 12/13/14 与 36/37/38。
	var layer := TileMapLayer.new()
	layer.tile_set = board
	TownPaint.paint_road(layer, [
		Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1),
		Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2),
	])
	var expected := {
		Vector2i(1, 1): 12, Vector2i(2, 1): 13, Vector2i(3, 1): 14,
		Vector2i(1, 2): 36, Vector2i(2, 2): 37, Vector2i(3, 2): 38,
	}
	for cell: Vector2i in expected:
		var coords := layer.get_cell_atlas_coords(cell)
		_check(coords.y * 12 + coords.x == expected[cell],
			"铺设助手在 %s 选中 %d 号过渡瓦片" % [cell, expected[cell]])
	layer.free()


func _finish() -> void:
	if _failures == 0:
		print("TileSet 校验通过")
		quit(0)
	else:
		printerr("TileSet 校验失败：%d 项" % _failures)
		quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		printerr("失败：", message)


func _tile_data(board: TileSet, source_id: int, index: int) -> TileData:
	var source := board.get_source(source_id) as TileSetAtlasSource
	if source == null:
		return null
	var coords := Vector2i(index % 12, int(index / 12.0))
	return source.get_tile_data(coords, 0)


func _road_bits(board: TileSet, index: int) -> int:
	var data := _tile_data(board, TOWN, index)
	if data == null:
		return -1
	var count := 0
	for bit: int in [TileSet.CELL_NEIGHBOR_RIGHT_SIDE, TileSet.CELL_NEIGHBOR_BOTTOM_RIGHT_CORNER,
			TileSet.CELL_NEIGHBOR_BOTTOM_SIDE, TileSet.CELL_NEIGHBOR_BOTTOM_LEFT_CORNER,
			TileSet.CELL_NEIGHBOR_LEFT_SIDE, TileSet.CELL_NEIGHBOR_TOP_LEFT_CORNER,
			TileSet.CELL_NEIGHBOR_TOP_SIDE, TileSet.CELL_NEIGHBOR_TOP_RIGHT_CORNER]:
		if data.get_terrain_peering_bit(bit) == 1:
			count += 1
	return count


func _room_of(board: TileSet, index: int) -> int:
	var data := _tile_data(board, TOWN, index)
	return -1 if data == null else data.terrain


func _has_collision(board: TileSet, source_id: int, index: int) -> bool:
	var data := _tile_data(board, source_id, index)
	return data != null and data.get_collision_polygons_count(0) > 0


func _sort_origin(board: TileSet, source_id: int, index: int) -> int:
	var data := _tile_data(board, source_id, index)
	return -999 if data == null else data.y_sort_origin


func _tile_count(board: TileSet, source_id: int) -> int:
	var source := board.get_source(source_id) as TileSetAtlasSource
	return 0 if source == null else source.get_tiles_count()

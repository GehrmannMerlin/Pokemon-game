extends SceneTree
## 生成未白镇与镇郊共用的 16×16 TileSet。
## 素材来自 Kenney Tiny Town（CC0）与 Tiny Farm（CC0），见 assets/maps/tilesets/来源.md。
## 运行：godot --headless --path . --script scripts/tools/build_town_tileset.gd

const TOWN_SHEET := "res://assets/maps/tilesets/kenney-tiny-town/tilemap_packed.png"
const FARM_SHEET := "res://assets/maps/tilesets/kenney-tiny-farm/tilemap_packed.png"
const OUTPUT_PATH := "res://assets/maps/tilesets/town_16.tres"
const GRID_COLUMNS := 12
const TILE_SIZE := Vector2i(16, 16)

## 泥路对外的连接方向名，键与 TileSet 的邻接枚举一一对应。
const NEIGHBOR_BITS := {
	"right_side": TileSet.CELL_NEIGHBOR_RIGHT_SIDE,
	"bottom_right_corner": TileSet.CELL_NEIGHBOR_BOTTOM_RIGHT_CORNER,
	"bottom_side": TileSet.CELL_NEIGHBOR_BOTTOM_SIDE,
	"bottom_left_corner": TileSet.CELL_NEIGHBOR_BOTTOM_LEFT_CORNER,
	"left_side": TileSet.CELL_NEIGHBOR_LEFT_SIDE,
	"top_left_corner": TileSet.CELL_NEIGHBOR_TOP_LEFT_CORNER,
	"top_side": TileSet.CELL_NEIGHBOR_TOP_SIDE,
	"top_right_corner": TileSet.CELL_NEIGHBOR_TOP_RIGHT_CORNER,
}

## 草地瓦片：四边四角都是草地。2 号（花丛）与 43 号（碎石纹）作点缀，不参与自动过渡。
const GRASS_TILES: Array[int] = [0, 1]

## 泥路填充与过渡：键为瓦片编号，值为泥路占据的方位。
## 12/14/36/38 是圆角过渡，39/40/41/42 是同一方位的直角过渡。
const ROAD_TILES := {
	25: ["right_side", "bottom_right_corner", "bottom_side", "bottom_left_corner",
		"left_side", "top_left_corner", "top_side", "top_right_corner"],
	13: ["left_side", "right_side", "bottom_side", "bottom_left_corner", "bottom_right_corner"],
	37: ["left_side", "right_side", "top_side", "top_left_corner", "top_right_corner"],
	24: ["top_side", "right_side", "bottom_side", "top_right_corner", "bottom_right_corner"],
	26: ["top_side", "left_side", "bottom_side", "top_left_corner", "bottom_left_corner"],
	12: ["right_side", "bottom_side", "bottom_right_corner"],
	14: ["left_side", "bottom_side", "bottom_left_corner"],
	36: ["top_side", "right_side", "top_right_corner"],
	38: ["top_side", "left_side", "top_left_corner"],
	39: ["right_side", "bottom_side", "bottom_right_corner"],
	40: ["left_side", "bottom_side", "bottom_left_corner"],
	41: ["top_side", "left_side", "top_left_corner"],
	42: ["top_side", "right_side", "top_right_corner"],
}

## 石地：民居门前与水井广场的地面，可通行。
const STONE_TILES: Array[int] = [96, 97, 98, 100, 101, 102, 108, 109, 110, 120, 121, 122]

## 屋顶：分层摆放，屋脊在上、檐口在下，不带碰撞。
const ROOF_TILES: Array[int] = [48, 49, 50, 51, 52, 53, 54, 55, 56,
	60, 61, 62, 63, 64, 65, 66, 67]

## 墙体、门窗与烟囱：本体碰撞由墙体负责。
const WALL_TILES: Array[int] = [57, 72, 73, 74, 75, 76, 77, 78, 79,
	84, 85, 86, 87, 88, 89, 90, 91]

## 围栏：横向栏杆与立柱。
const FENCE_TILES: Array[int] = [45, 46, 47, 68, 69, 70, 71, 80, 81, 82]

## 树木与灌木，整格阻挡。
const TREE_TILES: Array[int] = [3, 4, 5, 6, 7, 8, 15, 16, 18, 19, 20,
	21, 22, 23, 27, 28, 30, 31, 32, 33, 34, 35]

## 可通行的点缀：花丛、碎石纹、草芽、蘑菇、小物件。
const DECOR_TILES: Array[int] = [2, 17, 29, 43, 92, 93, 94, 95, 105]

## 木牌、木桶、木箱等道具，整格阻挡。
const PROP_TILES: Array[int] = [83, 104, 106, 107, 130, 131]

## Tiny Farm 补位：菜园土垄、作物、向日葵、水桶与石头。
const FARM_TILES: Array[int] = [0, 1, 12, 13, 17, 29, 41, 60, 61, 62, 63, 65,
	73, 77, 83, 85, 89]
const FARM_SOLID: Array[int] = [73, 85, 89]

var _board := TileSet.new()


func _init() -> void:
	_build()
	var error := ResourceSaver.save(_board, OUTPUT_PATH)
	if error != OK:
		printerr("保存失败：", error)
		quit(1)
		return
	print("已生成 ", OUTPUT_PATH, "：", _board.get_source_count(), " 个图集来源，",
		_board.get_terrain_sets_count(), " 组地形，", _board.get_physics_layers_count(), " 个碰撞层")


func _build() -> void:
	_board.tile_size = TILE_SIZE
	_setup_terrains()
	_setup_physics()
	var town := _add_source(0, TOWN_SHEET)
	_paint_town(town)
	var farm := _add_source(1, FARM_SHEET)
	_paint_farm(farm)


func _setup_terrains() -> void:
	_board.add_terrain_set()
	_board.set_terrain_set_mode(0, TileSet.TERRAIN_MODE_MATCH_CORNERS_AND_SIDES)
	_board.add_terrain(0)
	_board.add_terrain(0)
	_board.set_terrain_name(0, 0, "草地")
	_board.set_terrain_color(0, 0, Color(0.42, 0.72, 0.34))
	_board.set_terrain_name(0, 1, "泥路")
	_board.set_terrain_color(0, 1, Color(0.87, 0.71, 0.44))


func _setup_physics() -> void:
	_board.add_physics_layer()
	_board.set_physics_layer_collision_layer(0, 1)
	_board.set_physics_layer_collision_mask(0, 1)


func _add_source(source_id: int, sheet: String) -> TileSetAtlasSource:
	var texture: Texture2D = load(sheet)
	assert(texture != null, "缺少图集：" + sheet)
	var source := TileSetAtlasSource.new()
	source.texture = texture
	source.texture_region_size = TILE_SIZE
	_board.add_source(source, source_id)
	return source


func _paint_town(source: TileSetAtlasSource) -> void:
	for index: int in GRASS_TILES:
		_apply_terrain(_create(source, index), 0)
	for index: int in ROAD_TILES:
		## 先把八方标成草地，再把实际相连的方位改成泥路，Godot 才能精确匹配过渡。
		var data := _create(source, index)
		_apply_terrain(data, 0)
		data.terrain = 1
		for direction: String in ROAD_TILES[index]:
			data.set_terrain_peering_bit(NEIGHBOR_BITS[direction], 1)
	for index: int in STONE_TILES:
		_create(source, index)
	for index: int in ROOF_TILES:
		_stand_up(_create(source, index))
	for index: int in WALL_TILES:
		_solid(_stand_up(_create(source, index)))
	for index: int in FENCE_TILES:
		_solid(_stand_up(_create(source, index)))
	for index: int in TREE_TILES:
		_solid(_stand_up(_create(source, index)))
	for index: int in DECOR_TILES:
		_create(source, index)
	for index: int in PROP_TILES:
		_solid(_stand_up(_create(source, index)))


func _paint_farm(source: TileSetAtlasSource) -> void:
	for index: int in FARM_TILES:
		var data := _create(source, index)
		if FARM_SOLID.has(index):
			_solid(_stand_up(data))
		elif index == 83:
			_stand_up(data)


func _create(source: TileSetAtlasSource, index: int) -> TileData:
	var coords := Vector2i(index % GRID_COLUMNS, int(index / float(GRID_COLUMNS)))
	if not source.has_tile(coords):
		source.create_tile(coords)
	return source.get_tile_data(coords, 0)


func _apply_terrain(data: TileData, terrain: int) -> void:
	data.terrain_set = 0
	data.terrain = terrain
	for direction: String in NEIGHBOR_BITS:
		data.set_terrain_peering_bit(NEIGHBOR_BITS[direction], terrain)


func _stand_up(data: TileData) -> TileData:
	## 以格子底边作为排序基线，角色走到下方时排在这类物件之前。
	data.y_sort_origin = TILE_SIZE.y / 2
	return data


func _solid(data: TileData) -> TileData:
	var half := Vector2(TILE_SIZE) * 0.5
	data.set_collision_polygons_count(0, 1)
	data.set_collision_polygon_points(0, 0, PackedVector2Array([
		-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)]))
	return data

extends RefCounted
## 未白镇与镇郊共用的 16×16 瓦片绘制助手。
##
## 瓦片编号 = 图集行 × 12 + 列，全部取自 assets/maps/tilesets/town_16.tres。
## source 0 = Tiny Town，source 1 = Tiny Farm，来源与许可见 assets/maps/tilesets/来源.md。
## 地面层放平铺的草地、道路与石地；物件层开 y_sort，树冠、屋檐和墙体按格子底边与角色交错。

const BOARD := preload("res://assets/maps/tilesets/town_16.tres")
const TownPaint := preload("res://scripts/tools/town_paint.gd")
const COLUMNS := 12

## 地面
const GRASS_PLAIN := 0
const GRASS_TUFT := 1
const FLOWERS := 2
const STONE := 101
## 25 号是泥路中心块，也用来铺苗床：整格平整，不会在园子里留下草边。
const ROAD_SOIL := 25

## 点缀（可通行）
const BUSH_SMALL := 5
const BUSH_ROUND := 28

## 树：16 号是唯一一档自带深绿色块、在草地上看得出体积的单株树。
const TREE_GREEN := 16
const TREE_AUTUMN := 15
const TREE_AUTUMN_SMALL := 27

## 屋顶与墙体：上左、上中、上带天窗、上右 / 檐左、檐中、檐右
const RED_ROOF: Array[int] = [52, 53, 55, 54, 64, 65, 66]
const BLUE_ROOF: Array[int] = [48, 50, 51, 49, 60, 61, 62]
## 墙左、墙中、墙右、带窗、带门
const RED_WALL: Array[int] = [72, 73, 75, 84, 85]
const BLUE_WALL: Array[int] = [76, 77, 79, 88, 89]

## 围栏与道具
const FENCE_LEFT := 45
const FENCE_MIDDLE := 46
const FENCE_RIGHT := 47
const SIGN := 83
const BARREL := 106
const CRATE := 130
const WATER_CRATE := 131
const BASIN := 107

## 农场补位（source 1）
const FARM_SOURCE := 1
const FARM_SUNFLOWER := 83
const FARM_TOMATO := 41
const FARM_CABBAGE := 56
const FARM_WHEAT := 66
const FARM_STONE_BIG := 89
const FARM_BUCKET := 85
const FARM_SPROUT := 65


## 新建一层瓦片。z_index 决定与角色的前后关系，sorted 打开层内与兄弟节点的 Y 排序。
static func layer(parent: Node, z: int, sorted: bool) -> TileMapLayer:
	var node := TileMapLayer.new()
	node.tile_set = BOARD
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.z_index = z
	node.y_sort_enabled = sorted
	## 未白镇沿用 littleroot.gd 的矩形碰撞表，瓦片层自身不参与判定。
	node.collision_enabled = false
	parent.add_child(node)
	return node


static func put(target: TileMapLayer, cell: Vector2i, index: int, source: int = 0) -> void:
	target.set_cell(cell, source, Vector2i(index % COLUMNS, int(index / float(COLUMNS))))


## 整图铺草：18% 的格子换成带草簇的 1 号，避免一大片同色。
static func fill_grass(target: TileMapLayer, size: Vector2i) -> void:
	for y in size.y:
		for x in size.x:
			put(target, Vector2i(x, y), GRASS_TUFT if _roll(x, y, 5) == 0 else GRASS_PLAIN)


## 铺路：先汇总所有格子，再交给铺设助手按邻接关系选过渡瓦片。
static func roads(target: TileMapLayer, rects: Array) -> void:
	var cells: Array[Vector2i] = []
	var seen := {}
	for rect: Rect2i in rects:
		for y in rect.size.y:
			for x in rect.size.x:
				var cell := rect.position + Vector2i(x, y)
				if seen.has(cell):
					continue
				seen[cell] = true
				cells.append(cell)
	TownPaint.paint_road(target, cells)


## 草地上稀疏点缀。只放小花，深色道具在大片草地上会显得很脏。
static func decorate(target: TileMapLayer, cell: Vector2i) -> void:
	if _roll(cell.x, cell.y, 37) == 0:
		put(target, cell, FLOWERS)


## 森林带。dense 用于房屋后方：整片铺满，保证实心脚印上方看不到「看不见的墙」；
## 地图四周用稀疏版，混入灌木和空地，边界才不像一排整齐的绿梳子。
static func forest(target: TileMapLayer, rect: Rect2i, dense: bool = false) -> void:
	for y in rect.size.y:
		for x in rect.size.x:
			var cell := rect.position + Vector2i(x, y)
			var index := _tree(cell.x, cell.y) if dense else _tree_edge(cell.x, cell.y)
			if index >= 0:
				put(target, cell, index)


static func stone_pad(target: TileMapLayer, rect: Rect2i) -> void:
	for y in rect.size.y:
		for x in rect.size.x:
			put(target, rect.position + Vector2i(x, y), STONE)


## 民居：两行屋顶 + wall_rows 行墙体，最后一行放门，其余行按 windows 放窗。
## door_offset 必须落在 1..width-2，否则会覆盖墙体边缘。
static func house(target: TileMapLayer, origin: Vector2i, width: int, style: StringName,
		door_offset: int, windows: Array, wall_rows: int = 2) -> void:
	var roof: Array = RED_ROOF if style == &"red" else BLUE_ROOF
	var wall: Array = RED_WALL if style == &"red" else BLUE_WALL
	var middle := int(width / 2.0)
	for column in width:
		var ridge: int = roof[1]
		if column == 0:
			ridge = roof[0]
		elif column == width - 1:
			ridge = roof[3]
		elif column == middle and width >= 5:
			ridge = roof[2]
		put(target, Vector2i(origin.x + column, origin.y), ridge)
		var eave: int = roof[5]
		if column == 0:
			eave = roof[4]
		elif column == width - 1:
			eave = roof[6]
		put(target, Vector2i(origin.x + column, origin.y + 1), eave)
	for row in wall_rows:
		var is_door_row := row == wall_rows - 1
		for column in width:
			var index: int = wall[1]
			if column == 0:
				index = wall[0]
			elif column == width - 1:
				index = wall[2]
			elif is_door_row and column == door_offset:
				index = wall[4]
			elif not is_door_row and windows.has(column):
				index = wall[3]
			put(target, Vector2i(origin.x + column, origin.y + 2 + row), index)


## 围栏：上下两行横杆，左右两列立柱。
static func fence(target: TileMapLayer, rect: Rect2i) -> void:
	var x0 := rect.position.x
	var x1 := rect.position.x + rect.size.x - 1
	var y0 := rect.position.y
	var y1 := rect.position.y + rect.size.y - 1
	for column in rect.size.x:
		var left_side: int = FENCE_LEFT if column == 0 else (FENCE_RIGHT if column == rect.size.x - 1 else FENCE_MIDDLE)
		put(target, Vector2i(x0 + column, y0), left_side)
		put(target, Vector2i(x0 + column, y1), left_side)
	for row in range(1, rect.size.y - 1):
		put(target, Vector2i(x0, y0 + row), FENCE_RIGHT)
		put(target, Vector2i(x1, y0 + row), FENCE_RIGHT)


## 菜园/花圃内容：地面铺整块泥土，物件层按格放作物或花。园子是实心区域，玩家进不来。
static func garden_bed(ground: TileMapLayer, props: TileMapLayer, rect: Rect2i,
		flowers: bool = false) -> void:
	for row in range(1, rect.size.y - 1):
		for column in range(1, rect.size.x - 1):
			var cell := Vector2i(rect.position.x + column, rect.position.y + row)
			## 25 号是泥路中心块，整格平整，凑成一片才像耕过的苗床。
			put(ground, cell, ROAD_SOIL)
			if flowers:
				## 花圃只叠透明底的作物，花丛瓦片自带草地底色，铺在土床上会露绿块。
				match _roll(cell.x, cell.y, 5):
					0, 1:
						put(props, cell, FARM_SUNFLOWER, FARM_SOURCE)
					2:
						put(props, cell, FARM_SPROUT, FARM_SOURCE)
				continue
			var plant := _crop(cell.x, cell.y)
			if plant >= 0:
				put(props, cell, plant, FARM_SOURCE)


static func _crop(x: int, y: int) -> int:
	match _roll(x, y, 10):
		0:
			return FARM_SUNFLOWER
		1, 2:
			return FARM_TOMATO
		3, 4:
			return FARM_WHEAT
		5, 6, 7:
			return FARM_CABBAGE
	return -1


static func _tree(x: int, y: int) -> int:
	match _roll(x, y, 9):
		0:
			return TREE_AUTUMN
		1:
			return TREE_AUTUMN_SMALL
	return TREE_GREEN


## 边界林：六成树、两成灌木、两成空地，避免整条边界重复同一格。
static func _tree_edge(x: int, y: int) -> int:
	match _roll(x, y, 10):
		0, 1, 2, 3:
			return TREE_GREEN
		4:
			return TREE_AUTUMN
		5:
			return TREE_AUTUMN_SMALL
		6:
			return BUSH_ROUND
		7:
			return BUSH_SMALL
		8:
			return TREE_GREEN
	return -1


## 成片的小花，用来代替旧图里成簇的花圃。
static func flower_bed(target: TileMapLayer, rect: Rect2i) -> void:
	for y in rect.size.y:
		for x in rect.size.x:
			put(target, rect.position + Vector2i(x, y), FLOWERS)


## 稳定的坐标散列：同一格每次生成的瓦片一致，脚本铺图和截图对照不会漂移。
## 先做一次位混合，避免按列递增时针叶树/阔叶树排成规则条纹。
static func _roll(x: int, y: int, limit: int) -> int:
	var value := (x * 374761393 + y * 668265263) & 0x7fffffff
	value = (value ^ (value >> 13)) * 1274126177
	value = value & 0x7fffffff
	return value % limit

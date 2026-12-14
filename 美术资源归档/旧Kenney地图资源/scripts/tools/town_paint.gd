extends RefCounted
## 未白镇 16×16 瓦片铺设助手。
##
## TileSet 的地形数据本身是完整的，但脚本里用 set_cells_terrain_connect 批量铺路时，
## Godot 会先擦除这一批格子再逐个重铺，先铺的格子看不到还没铺的邻居，边角会退化成
## 全连接的中心瓦片。这里按 TileSet 里已经写好的邻接位直接选块，结果固定、可复算。
## 编辑器里用「地形」笔刷铺设不受影响。

const GRID_COLUMNS := 12
const GRID_ROWS := 11
const ROAD_CENTER := Vector2i(1, 2)

## 八个方向，顺序与 TileSet 的邻接枚举一致，用于拼邻接掩码。
const DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1),
	Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
]

const PEERING_BITS := [
	TileSet.CELL_NEIGHBOR_RIGHT_SIDE, TileSet.CELL_NEIGHBOR_BOTTOM_RIGHT_CORNER,
	TileSet.CELL_NEIGHBOR_BOTTOM_SIDE, TileSet.CELL_NEIGHBOR_BOTTOM_LEFT_CORNER,
	TileSet.CELL_NEIGHBOR_LEFT_SIDE, TileSet.CELL_NEIGHBOR_TOP_LEFT_CORNER,
	TileSet.CELL_NEIGHBOR_TOP_SIDE, TileSet.CELL_NEIGHBOR_TOP_RIGHT_CORNER,
]


## 按泥路集合推导每格的过渡瓦片，再逐格写入。
static func paint_road(layer: TileMapLayer, cells: Array[Vector2i], source_id: int = 0) -> void:
	var table := _road_table(layer.tile_set, source_id)
	var members := {}
	for cell: Vector2i in cells:
		members[cell] = true
	for cell: Vector2i in cells:
		layer.set_cell(cell, source_id, table.get(_mask(cell, members), ROAD_CENTER))


## 从 TileSet 的泥路瓦片读出「邻接掩码 → 图集坐标」对照表，同类掩码只取第一张。
static func _road_table(board: TileSet, source_id: int) -> Dictionary:
	var table := {}
	var source := board.get_source(source_id) as TileSetAtlasSource
	if source == null:
		return table
	for row in GRID_ROWS:
		for column in GRID_COLUMNS:
			var coords := Vector2i(column, row)
			if not source.has_tile(coords):
				continue
			var data := source.get_tile_data(coords, 0)
			if data == null or data.terrain_set != 0 or data.terrain != 1:
				continue
			var mask := 0
			for bit in PEERING_BITS.size():
				if data.get_terrain_peering_bit(PEERING_BITS[bit]) == 1:
					mask |= 1 << bit
			if not table.has(mask):
				table[mask] = coords
	return table


static func _mask(cell: Vector2i, members: Dictionary) -> int:
	var mask := 0
	for bit in DIRECTIONS.size():
		if members.has(cell + DIRECTIONS[bit]):
			mask |= 1 << bit
	return mask

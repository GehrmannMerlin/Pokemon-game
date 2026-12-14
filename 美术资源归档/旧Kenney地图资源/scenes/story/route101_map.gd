extends RefCounted
## 未白镇北郊（镇郊）的瓦片布局。与未白镇共用 town_16.tres，镜头与通行范围另行定义。

const TownTiles := preload("res://scenes/story/town_tiles.gd")

const SIZE := Vector2i(64, 44)

## 南北向小路与东侧岔路。
const PATHS: Array[Rect2i] = [
	Rect2i(29, 4, 6, 40),
	Rect2i(34, 18, 13, 4),
]

## 边界林带：中间给小路留出缺口。
const FOREST_BANDS: Array[Rect2i] = [
	Rect2i(0, 0, 6, 44),
	Rect2i(58, 0, 6, 44),
	Rect2i(0, 0, 64, 4),
	Rect2i(0, 39, 64, 5),
]

## 路边的小物件：石头占 2×2 格，灌木与路牌各占一格。岔路尽头用一块大石收口。
const ROCKS: Array[Vector2i] = [Vector2i(25, 12), Vector2i(37, 26), Vector2i(45, 19)]
const BUSHES: Array[Vector2i] = [Vector2i(26, 9), Vector2i(37, 8), Vector2i(26, 30), Vector2i(37, 31)]
const SIGN := Vector2i(35, 17)


static func paint(ground: TileMapLayer, props: TileMapLayer) -> void:
	TownTiles.fill_grass(ground, SIZE)
	for band: Rect2i in FOREST_BANDS:
		TownTiles.forest(props, band)
	TownTiles.roads(ground, PATHS)

	var blocked := {}
	for rect: Rect2i in PATHS:
		for y in rect.size.y:
			for x in rect.size.x:
				blocked[rect.position + Vector2i(x, y)] = true
	for y in SIZE.y:
		for x in SIZE.x:
			var cell := Vector2i(x, y)
			if not blocked.has(cell):
				TownTiles.decorate(ground, cell)

	for cell: Vector2i in ROCKS:
		for y in 2:
			for x in 2:
				TownTiles.put(props, cell + Vector2i(x, y), TownTiles.FARM_STONE_BIG,
					TownTiles.FARM_SOURCE)
	for cell: Vector2i in BUSHES:
		TownTiles.put(props, cell, TownTiles.BUSH_ROUND)
	TownTiles.put(props, SIGN, TownTiles.SIGN)

extends RefCounted
## 未白镇整图的瓦片布局。
##
## 网格沿用旧图 96 × 64 格（1536 × 1024 像素），道路、房屋与道具都对齐
## littleroot.gd 的 TOWN_INTERIOR、NORTH_PATH 与 SOLID_FOOTPRINTS，
## 所以换装只改画面，不移动出生点、镜头边界和可通行区域。

const TownTiles := preload("res://scenes/story/town_tiles.gd")

const SIZE := Vector2i(96, 64)

## 道路：南北大街、东西主路、西侧支路、井边支路、南侧门前路。
const ROADS: Array[Rect2i] = [
	Rect2i(44, 0, 8, 59),
	Rect2i(10, 29, 76, 6),
	Rect2i(15, 21, 4, 8),
	Rect2i(67, 35, 4, 17),
	Rect2i(14, 52, 40, 5),
]

## 三栋建筑：西北民宅、西南自宅、东部研究所与温室。
const NEIGHBOR_HOUSE := {"origin": Vector2i(11, 17), "width": 11, "door": 5, "windows": [2, 8]}
const COTTAGE := {"origin": Vector2i(13, 46), "width": 14, "door": 6, "windows": [2, 11]}
const LABORATORY := {"origin": Vector2i(58, 19), "width": 15, "door": 13, "windows": [3, 7, 10]}
const GREENHOUSE := {"origin": Vector2i(73, 17), "width": 18, "door": 3, "windows": [6, 10, 14],
	"wall_rows": 4}

## 门前的石地与短径：对齐旧图的门槛与研究所台阶。
const DOORSTEPS: Array[Rect2i] = [
	Rect2i(15, 21, 4, 1),
	Rect2i(18, 50, 4, 2),
	Rect2i(70, 23, 8, 2),
]

## 房屋后方补满林子，让实心脚印上方不出现「看不见的墙」。
const BEHIND_HOUSE: Array[Rect2i] = [
	Rect2i(11, 15, 11, 2),
	Rect2i(13, 43, 14, 3),
	Rect2i(58, 16, 15, 3),
	Rect2i(73, 16, 18, 1),
]

## 两处围栏园子与两片灌木。花圃只占房子西侧，东侧压在房屋脚印里由房子盖住。
const FLOWER_GARDEN := Rect2i(5, 17, 6, 8)
const VEGETABLE_GARDEN := Rect2i(6, 45, 6, 9)
const SHRUBS: Array[Rect2i] = [Rect2i(30, 17, 6, 2), Rect2i(33, 44, 7, 3)]

## 草坪上的成片小花，可通行，只作视觉填充。
const FLOWER_BEDS: Array[Rect2i] = [
	Rect2i(25, 10, 3, 2),
	Rect2i(60, 10, 3, 2),
	Rect2i(12, 39, 2, 2),
	Rect2i(72, 55, 3, 2),
	Rect2i(23, 14, 3, 2),
	Rect2i(55, 37, 3, 2),
	Rect2i(80, 45, 3, 2),
	Rect2i(30, 50, 3, 2),
]

## 地图四周的树墙。北侧给道路留出 43..52 列的缺口。
const FOREST_BANDS: Array[Rect2i] = [
	Rect2i(0, 0, 5, 64),
	Rect2i(91, 0, 5, 64),
	Rect2i(0, 0, 43, 5),
	Rect2i(53, 0, 43, 5),
	Rect2i(0, 59, 96, 5),
	Rect2i(9, 43, 2, 2),
]

## 井台、石头与道具。
const WELL_PAD := Rect2i(65, 45, 5, 4)
const STONES: Array[Vector2i] = [Vector2i(37, 21), Vector2i(83, 7), Vector2i(10, 55), Vector2i(86, 47)]
## 道具用「格子 → 瓦片编号」的平铺数组，避免在常量里放字典键。
const PROPS: Array = [
	[Vector2i(22, 19), TownTiles.BARREL],
	[Vector2i(23, 19), TownTiles.CRATE],
	[Vector2i(22, 20), TownTiles.WATER_CRATE],
	[Vector2i(27, 47), TownTiles.CRATE],
	[Vector2i(28, 47), TownTiles.WATER_CRATE],
	[Vector2i(27, 48), TownTiles.BARREL],
	[Vector2i(16, 49), TownTiles.CRATE],
	[Vector2i(17, 49), TownTiles.BARREL],
	[Vector2i(22, 49), TownTiles.BARREL],
	[Vector2i(23, 49), TownTiles.CRATE],
	[Vector2i(55, 21), TownTiles.BARREL],
	[Vector2i(56, 21), TownTiles.CRATE],
	[Vector2i(58, 21), TownTiles.WATER_CRATE],
	[Vector2i(68, 23), TownTiles.BUSH_SMALL],
	[Vector2i(69, 23), TownTiles.BUSH_ROUND],
	[Vector2i(79, 23), TownTiles.BUSH_ROUND],
	[Vector2i(80, 23), TownTiles.BUSH_SMALL],
	[Vector2i(66, 46), TownTiles.BASIN],
	[Vector2i(67, 46), TownTiles.FARM_BUCKET, TownTiles.FARM_SOURCE],
	[Vector2i(43, 5), TownTiles.SIGN],
]


## 铺出整张未白镇。ground 放平铺地面，props 放立起来的物件。
static func paint(ground: TileMapLayer, props: TileMapLayer) -> void:
	TownTiles.fill_grass(ground, SIZE)
	TownTiles.roads(ground, ROADS)
	for pad: Rect2i in DOORSTEPS:
		TownTiles.stone_pad(ground, pad)
	TownTiles.stone_pad(ground, WELL_PAD)

	var blocked := _road_cells()
	for pad: Rect2i in DOORSTEPS:
		_add_rect(blocked, pad)
	_add_rect(blocked, WELL_PAD)
	_add_rect(blocked, FLOWER_GARDEN)
	_add_rect(blocked, VEGETABLE_GARDEN)
	for spec in [NEIGHBOR_HOUSE, COTTAGE, LABORATORY, GREENHOUSE]:
		_add_rect(blocked, Rect2i(spec["origin"],
			Vector2i(spec["width"], int(spec.get("wall_rows", 2)) + 2)))
	## 先铺草地点缀，后面的树和房屋会盖住重叠部分。
	for y in SIZE.y:
		for x in SIZE.x:
			var cell := Vector2i(x, y)
			if not blocked.has(cell):
				TownTiles.decorate(ground, cell)

	for band: Rect2i in FOREST_BANDS:
		TownTiles.forest(props, band)
	for band: Rect2i in BEHIND_HOUSE:
		TownTiles.forest(props, band, true)
	for bed: Rect2i in FLOWER_BEDS:
		TownTiles.flower_bed(ground, bed)

	_build_house(props, NEIGHBOR_HOUSE, &"red")
	_build_house(props, COTTAGE, &"red")
	_build_house(props, LABORATORY, &"blue")
	_build_house(props, GREENHOUSE, &"blue")

	TownTiles.fence(props, FLOWER_GARDEN)
	TownTiles.garden_bed(ground, props, FLOWER_GARDEN, true)
	TownTiles.fence(props, VEGETABLE_GARDEN)
	TownTiles.garden_bed(ground, props, VEGETABLE_GARDEN)

	for band: Rect2i in SHRUBS:
		TownTiles.forest(props, band, true)
	for cell: Vector2i in STONES:
		_place_rock(props, cell)
	for entry: Array in PROPS:
		var source: int = int(entry[2]) if entry.size() > 2 else 0
		TownTiles.put(props, entry[0], entry[1], source)


static func _build_house(props: TileMapLayer, spec: Dictionary, style: StringName) -> void:
	TownTiles.house(props, spec["origin"], spec["width"], style, spec["door"],
		spec["windows"], int(spec.get("wall_rows", 2)))


static func _place_rock(props: TileMapLayer, cell: Vector2i) -> void:
	for y in 2:
		for x in 2:
			TownTiles.put(props, cell + Vector2i(x, y), TownTiles.FARM_STONE_BIG, TownTiles.FARM_SOURCE)


static func _road_cells() -> Dictionary:
	var cells := {}
	for rect: Rect2i in ROADS:
		_add_rect(cells, rect)
	return cells


static func _add_rect(cells: Dictionary, rect: Rect2i) -> void:
	for y in rect.size.y:
		for x in rect.size.x:
			cells[rect.position + Vector2i(x, y)] = true

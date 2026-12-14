extends "res://scenes/story/walk_map.gd"
## 未白镇。画面由 16×16 瓦片层绘制，碰撞沿用下面的矩形表，两套不并存。

const TownMap := preload("res://scenes/story/littleroot_map.gd")
const TownTiles := preload("res://scenes/story/town_tiles.gd")
const MAP_SIZE := Vector2i(1536, 1024)
const SPAWN := Vector2(320, 824)

# Coordinates follow the trainer's foot anchor on the map. The tree line
# encloses the town except where the northern road reaches the top edge.
const TOWN_INTERIOR := Rect2(70, 80, 1396, 866)
const NORTH_PATH := Rect2(700, 24, 132, 56)
## 北口的离开区：站上这里再往上走就进入镇郊。
const NORTH_EXIT := Rect2(700, 0, 132, 24)
# Ground footprints leave room to walk behind roof overhangs and tree canopies.
const SOLID_FOOTPRINTS := [
	Rect2(170, 234, 188, 97), # Neighbor's house and step.
	Rect2(242, 329, 52, 14),
	Rect2(197, 686, 237, 114), # Starting cottage and step.
	Rect2(289, 796, 59, 15),
	Rect2(930, 250, 534, 122), # Laboratory and greenhouse.
	Rect2(1131, 368, 121, 36), # Laboratory stairway.
	Rect2(83, 268, 150, 133), # Neighbor's fenced flower garden.
	Rect2(81, 715, 120, 145), # Cottage's fenced vegetable garden.
	Rect2(146, 691, 30, 25), # Tree trunk beside the vegetable garden.
	Rect2(357, 302, 31, 26), # Barrel and crates beside the neighbor's house.
	Rect2(429, 756, 34, 34), # Cottage crates.
	Rect2(262, 786, 24, 22), # Cottage pots.
	Rect2(353, 787, 24, 22),
	Rect2(887, 329, 58, 41), # Lab crates and barrel.
	Rect2(1085, 366, 45, 27), # Lab planters beside the stairway.
	Rect2(1252, 366, 46, 27),
	Rect2(469, 275, 115, 36), # Dense shrubs on either side of the west road.
	Rect2(520, 705, 110, 43),
	Rect2(585, 340, 45, 33), # Large stones.
	Rect2(1325, 105, 45, 31),
	Rect2(146, 888, 47, 32),
	Rect2(1363, 760, 47, 32),
	Rect2(1028, 719, 96, 62), # Stone base of the well.
	Rect2(688, 80, 16, 16), # Signpost beside the north road.
]


func _build_environment() -> void:
	var ground := TownTiles.layer(self, -2, false)
	ground.name = "Ground"
	var props := TownTiles.layer(self, 0, true)
	props.name = "Props"
	TownMap.paint(ground, props)


func _map_size() -> Vector2i:
	return MAP_SIZE


func _default_spawn() -> Vector2:
	return SPAWN


func _can_stand(point: Vector2) -> bool:
	if not (TOWN_INTERIOR.has_point(point) or NORTH_PATH.has_point(point)):
		return false
	for footprint: Rect2 in SOLID_FOOTPRINTS:
		if footprint.has_point(point):
			return false
	return true


func _exit_at(next: Vector2) -> StringName:
	return &"route101" if NORTH_EXIT.has_point(next) else &""

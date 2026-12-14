extends "res://scenes/story/walk_map.gd"
## 未白镇北郊。从北口小路走到头就接上这里，往南走回未白镇。
## 与新场景一样，碰撞用一张可通行矩形表加少量实心脚印，画面与判定一一对应。

const RouteMap := preload("res://scenes/story/route101_map.gd")
const TownTiles := preload("res://scenes/story/town_tiles.gd")
const MAP_SIZE := Vector2i(1024, 704)
const SPAWN := Vector2(496, 584)

const WALKABLE := Rect2(96, 96, 832, 512)
const SOUTH_EXIT := Rect2(96, 608, 832, 16)
const SOLID_FOOTPRINTS := [
	Rect2(400, 192, 32, 32), # 西侧大石
	Rect2(592, 416, 32, 32), # 东南大石
	Rect2(720, 304, 32, 32), # 岔路尽头的大石
	Rect2(416, 144, 16, 16), # 路边灌木
	Rect2(592, 128, 16, 16),
	Rect2(416, 480, 16, 16),
	Rect2(592, 496, 16, 16),
	Rect2(560, 272, 16, 16), # 岔路口木牌
]


func _ready() -> void:
	map_title = "未白镇北郊"
	super._ready()


func _build_environment() -> void:
	var ground := TownTiles.layer(self, -2, false)
	ground.name = "Ground"
	var props := TownTiles.layer(self, 0, true)
	props.name = "Props"
	RouteMap.paint(ground, props)


func _map_size() -> Vector2i:
	return MAP_SIZE


func _default_spawn() -> Vector2:
	return SPAWN


func _can_stand(point: Vector2) -> bool:
	if not WALKABLE.has_point(point):
		return false
	for footprint: Rect2 in SOLID_FOOTPRINTS:
		if footprint.has_point(point):
			return false
	return true


func _exit_at(next: Vector2) -> StringName:
	return &"littleroot" if SOUTH_EXIT.has_point(next) else &""

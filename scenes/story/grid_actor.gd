class_name GridActor
extends Node2D
## Shared pixel-aligned grid mover for the player and map entities.

signal move_started(from_cell: Vector2i, to_cell: Vector2i, is_jump: bool)
signal move_finished(from_cell: Vector2i, to_cell: Vector2i)
signal cell_entered(cell: Vector2i, terrain: Dictionary)
signal blocked_cell_attempted(cell: Vector2i, terrain: Dictionary)
signal map_edge_requested(direction: Vector2i, source_cell: Vector2i)

const GRASS_SHADER := preload("res://scenes/story/grass_cover.gdshader")
const GRASS_HEIGHTS := {"MB_TALL_GRASS": 5.5, "MB_LONG_GRASS": 6.5,
	"MB_LONG_GRASS_SOUTH_EDGE": 6.5, "MB_ASHGRASS": 5.0, "MB_SHORT_GRASS": 3.0}
const CELL_SIZE := 16
const FRAME_SIZE := 128
const FOOT_ANCHOR := Vector2(64, 83)
const WALK_SPEED := 112.0
const RUN_SPEED := 208.0
const JUMP_HEIGHT := 12.0
const NO_JUMP := Vector2i(-1, -1)
const FACINGS := [Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT]
const WATER_BEHAVIORS := [
	"MB_POND_WATER", "MB_INTERIOR_DEEP_WATER", "MB_DEEP_WATER", "MB_WATERFALL",
	"MB_SOOTOPOLIS_DEEP_WATER", "MB_OCEAN_WATER", "MB_SEAWEED", "MB_SEAWEED_NO_SURFACING",
	"MB_WATER_DOOR", "MB_WATER_SOUTH_ARROW_WARP",
]
const HERO_ART_PATHS := {
	&"male": [
		"res://assets/maps/emerald/characters/player/brendan_idle.png",
		"res://assets/maps/emerald/characters/player/brendan_walk.png",
		"res://assets/maps/emerald/characters/player/brendan_run.png",
	],
	&"female": [
		"res://assets/maps/emerald/characters/player/may_idle.png",
		"res://assets/maps/emerald/characters/player/may_walk.png",
		"res://assets/maps/emerald/characters/player/may_run.png",
	],
}

var map_data: Dictionary = {}
var cell := Vector2i.ZERO
var target_cell := Vector2i.ZERO
var facing := Vector2i.DOWN
var is_moving := false
var is_jumping := false
var can_surf := false
var uses_pedestrian_limits := true
var walk_speed := WALK_SPEED
var run_speed := RUN_SPEED
var hero_id: StringName = &"male"

var _occupied_cells: Dictionary = {}
var _from_cell := Vector2i.ZERO
var _running := false
var _elapsed := 0.0
var _duration := 0.0
var _stride_start := 0
var _sprite: Sprite2D
var _grass_cover: ShaderMaterial
var _cutout := AtlasTexture.new()
var _idle: Texture2D
var _walk: Texture2D
var _run: Texture2D


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ensure_sprite()
	if not map_data.is_empty():
		position = cell_to_world(cell)
	_show_idle()


func configure(source_map: Dictionary, spawn_cell: Vector2i, initial_facing: Vector2i = Vector2i.DOWN, player_hero_id: StringName = &"male") -> bool:
	if not _configure_spawn(source_map, spawn_cell, initial_facing):
		return false
	hero_id = player_hero_id if HERO_ART_PATHS.has(player_hero_id) else &"male"
	var art: Array = HERO_ART_PATHS[hero_id]
	_idle = _load_texture(String(art[0]))
	_walk = _load_texture(String(art[1]))
	_run = _load_texture(String(art[2]))
	if is_inside_tree():
		_ensure_sprite()
		_show_idle()
	return true


# Validate and place an actor without loading player artwork for every NPC.
func _configure_spawn(source_map: Dictionary, spawn_cell: Vector2i, initial_facing: Vector2i) -> bool:
	if not _cell_in_map(source_map, spawn_cell) or not _is_direction(initial_facing):
		return false
	var spawn_data := _cell_data(source_map, spawn_cell)
	if int(spawn_data.get("collision", 1)) != 0 or _is_water(spawn_data) and not can_surf:
		return false
	if uses_pedestrian_limits and pedestrian_access_blocked(source_map, spawn_data, spawn_cell):
		return false
	map_data = source_map
	cell = spawn_cell
	target_cell = spawn_cell
	_from_cell = spawn_cell
	facing = initial_facing
	position = cell_to_world(cell)
	return true


func configure_entity(source_map: Dictionary, spawn_cell: Vector2i, initial_facing: Vector2i, idle_texture: Texture2D, walk_texture: Texture2D, run_texture: Texture2D = null) -> bool:
	if idle_texture == null or walk_texture == null:
		return false
	# Authored NPCs may be cyclists even where the player cannot ride yet.
	uses_pedestrian_limits = false
	if not _configure_spawn(source_map, spawn_cell, initial_facing):
		return false
	hero_id = &"male"
	_idle = idle_texture
	_walk = walk_texture
	_run = run_texture if run_texture != null else walk_texture
	if is_inside_tree():
		_ensure_sprite()
		_show_idle()
	return true


func set_map_data(source_map: Dictionary) -> void:
	map_data = source_map


func set_occupied_cells(occupied: Dictionary) -> void:
	_occupied_cells = occupied.duplicate()


func set_surfing_enabled(enabled: bool) -> void:
	can_surf = enabled


func set_facing(direction: Vector2i) -> void:
	if _is_direction(direction):
		facing = direction
		if not is_moving:
			_show_idle()


func snap_to_cell(map_cell: Vector2i, direction: Vector2i) -> bool:
	if not _cell_in_map(map_data, map_cell) or not _is_direction(direction):
		return false
	cell = map_cell
	target_cell = map_cell
	_from_cell = map_cell
	facing = direction
	is_moving = false
	is_jumping = false
	position = cell_to_world(map_cell)
	if _sprite != null:
		_sprite.position = Vector2.ZERO
	if is_inside_tree():
		_show_idle()
	return true


func cell_to_world(map_cell: Vector2i) -> Vector2:
	return Vector2(map_cell * CELL_SIZE) + Vector2(CELL_SIZE, CELL_SIZE) * 0.5


func world_to_cell(world_position: Vector2) -> Vector2i:
	return Vector2i(floori(world_position.x / CELL_SIZE), floori(world_position.y / CELL_SIZE))


func try_move(direction: Vector2i, run: bool = false) -> bool:
	if is_moving or not _is_direction(direction):
		return false
	facing = direction
	var destination := cell + direction
	if not _cell_in_map(map_data, destination):
		_running = run
		map_edge_requested.emit(direction, cell)
		if is_moving:
			return true
		_show_idle()
		return false
	var landing := jump_landing(cell, direction)
	if landing != NO_JUMP:
		if not _can_land(cell, landing, direction, true):
			blocked_cell_attempted.emit(destination, _cell_data(map_data, destination))
			_show_idle()
			return false
		_running = run
		return _begin_step(landing, true)
	if not can_enter(cell, destination):
		blocked_cell_attempted.emit(destination, _cell_data(map_data, destination))
		_show_idle()
		return false
	_running = run
	return _begin_step(destination, false)


# The manager validates the adjoining map before authorizing this one-cell step.
func begin_edge_step() -> void:
	_begin_step(cell + facing, false)


func _begin_step(destination: Vector2i, jump: bool) -> bool:
	_from_cell = cell
	target_cell = destination
	is_jumping = jump
	_elapsed = 0.0
	_duration = CELL_SIZE * Vector2(destination - _from_cell).length() / (run_speed if _running else walk_speed)
	is_moving = true
	move_started.emit(_from_cell, target_cell, is_jumping)
	_animate(0.0)
	return true


func can_enter(from_cell: Vector2i, to_cell: Vector2i) -> bool:
	var direction := to_cell - from_cell
	if not _is_direction(direction) or not _cell_in_map(map_data, from_cell) or not _cell_in_map(map_data, to_cell):
		return false
	return _can_land(from_cell, to_cell, direction)


## Original Emerald Jump2 steps once onto the ledge tile and once off it, so
## the actor only ever lands on the far side. Return that far cell, or
## NO_JUMP when the adjacent cell is not a ledge facing this direction.
func jump_landing(from_cell: Vector2i, direction: Vector2i) -> Vector2i:
	if not _is_direction(direction) or not _cell_in_map(map_data, from_cell):
		return NO_JUMP
	var ledge := from_cell + direction
	if not _cell_in_map(map_data, ledge) or not _is_jump_behavior(_cell_data(map_data, ledge), direction):
		return NO_JUMP
	var landing := ledge + direction
	return landing if _cell_in_map(map_data, landing) else NO_JUMP


func can_jump(from_cell: Vector2i, direction: Vector2i) -> bool:
	var landing := jump_landing(from_cell, direction)
	return landing != NO_JUMP and _can_land(from_cell, landing, direction, true)


## A ledge jump keeps the original land-anywhere behavior for elevation:
## only the adjacent ledge tile is consulted. Solid, water, pedestrian and
## entity checks still apply to the actual landing cell two tiles away.
func _can_land(from_cell: Vector2i, to_cell: Vector2i, direction: Vector2i, ledge_jump := false) -> bool:
	var destination := _cell_data(map_data, to_cell)
	if int(destination.get("collision", 1)) != 0:
		return false
	if _occupied_cells.has(to_cell):
		return false
	var parent := get_parent()
	if parent != null:
		for sibling: Node in parent.get_children():
			if sibling == self or not sibling.has_method("occupies_cell"):
				continue
			if bool(sibling.call("occupies_cell", to_cell)):
				return false
	if _is_water(destination) and not can_surf:
		return false
	if uses_pedestrian_limits and pedestrian_access_blocked(map_data, destination, to_cell):
		return false
	if _is_directionally_blocked(_behavior_name(destination), direction):
		return false
	if _has_jump_behavior(destination):
		return false
	if ledge_jump:
		return true
	var current := _cell_data(map_data, from_cell)
	var from_elevation := int(current.get("elevation", 3))
	var to_elevation := int(destination.get("elevation", 3))
	if from_elevation not in [0, 15] and to_elevation not in [0, 15] and from_elevation != to_elevation:
		return uses_pedestrian_limits and _has_elevation_link(from_cell, to_cell)
	return true


# Supplemental pedestrian edges may join two tiles of a single modeled
# surface. The raw grid stays authoritative for solid objects and water.
func _has_elevation_link(from_cell: Vector2i, to_cell: Vector2i) -> bool:
	for edge: Dictionary in map_data.get("pedestrian_elevation_links", []):
		var a := Vector2i(int(edge.from.x), int(edge.from.y))
		var b := Vector2i(int(edge.to.x), int(edge.to.y))
		if (from_cell == a and to_cell == b) or (from_cell == b and to_cell == a):
			return true
	return false


# Dual-elevation bridges expose a ground crossing beneath the raised
# deck. The original grid stays intact; the map can opt out of landing on
# the deck and submerged easements until the player's field abilities exist.
static func pedestrian_access_blocked(source_map: Dictionary, terrain: Dictionary, cell: Vector2i) -> bool:
	var blocked: Variant = source_map.get("pedestrian_blocked_elevations")
	if blocked is Array:
		var elevation := int(terrain.get("elevation", 3))
		for level: Variant in blocked:
			if (level is int or level is float) and int(level) == elevation:
				return true
	var cells: Variant = source_map.get("pedestrian_blocked_cells")
	if cells is Array:
		for point: Variant in cells:
			if point is Dictionary and Vector2i(int(point.get("x", -1)), int(point.get("y", -1))) == cell:
				return true
	return false


func occupies_cell(map_cell: Vector2i) -> bool:
	return map_cell == cell or is_moving and map_cell == target_cell


func advance(delta: float) -> void:
	if not is_moving:
		return
	_elapsed = minf(_elapsed + maxf(delta, 0.0), _duration)
	var t := 1.0 if _duration <= 0.0 else _elapsed / _duration
	position = cell_to_world(_from_cell).lerp(cell_to_world(target_cell), t)
	if is_jumping and _sprite != null:
		_sprite.position.y = -sin(t * PI) * JUMP_HEIGHT
	_animate(t)
	if t >= 1.0:
		_stride_start = 2 - _stride_start
		var previous_cell := _from_cell
		cell = target_cell
		is_moving = false
		is_jumping = false
		if _sprite != null:
			_sprite.position = Vector2.ZERO
		move_finished.emit(previous_cell, cell)
		# An edge crossing remaps the cell into the adjoining grid on move_finished.
		cell_entered.emit(cell, _cell_data(map_data, cell))
		_show_idle()


func _process(delta: float) -> void:
	advance(delta)


func _ensure_sprite() -> void:
	if _sprite != null:
		return
	_sprite = Sprite2D.new()
	_sprite.name = "ActorSprite"
	_sprite.centered = false
	_sprite.offset = -FOOT_ANCHOR
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cutout.filter_clip = true
	_sprite.texture = _cutout
	add_child(_sprite)


func _animate(progress: float) -> void:
	if _sprite == null or _walk == null:
		return
	# One tile is one footfall. The next step starts on the opposite foot.
	var column := _stride_start + int(progress >= .55)
	var texture := _run if _running else _walk
	_show_frame(texture, column)


func _show_idle() -> void:
	if _idle != null:
		_show_frame(_idle, 0)


func _show_frame(atlas: Texture2D, column: int) -> void:
	if _sprite == null:
		return
	_cutout.atlas = atlas
	_cutout.region = Rect2(column * FRAME_SIZE, FACINGS.find(facing) * FRAME_SIZE, FRAME_SIZE, FRAME_SIZE)
	_sprite.texture = _cutout
	_update_grass_cover()


func _update_grass_cover() -> void:
	var origin := _from_cell if is_moving else cell
	var destination := target_cell if is_moving else cell
	var start_height := float(GRASS_HEIGHTS.get(_behavior_name(_cell_data(map_data, origin)), 0.0))
	var end_height := float(GRASS_HEIGHTS.get(_behavior_name(_cell_data(map_data, destination)), 0.0))
	if start_height == 0.0 and end_height == 0.0:
		_sprite.material = null
		return
	if _grass_cover == null:
		_grass_cover = ShaderMaterial.new()
		_grass_cover.shader = GRASS_SHADER
	_sprite.material = _grass_cover
	_grass_cover.set_shader_parameter("height_from", start_height)
	_grass_cover.set_shader_parameter("height_to", end_height)
	_grass_cover.set_shader_parameter("progress", _elapsed / _duration if is_moving and _duration > 0.0 else 0.0)
	_grass_cover.set_shader_parameter("step_x", float(destination.x - origin.x))
	_grass_cover.set_shader_parameter("foot_x", roundf(position.x))
	_grass_cover.set_shader_parameter("lift", -_sprite.position.y)


func _cell_in_map(source_map: Dictionary, map_cell: Vector2i) -> bool:
	return map_cell.x >= 0 and map_cell.y >= 0 and map_cell.x < int(source_map.get("width", 0)) and map_cell.y < int(source_map.get("height", 0))


func _cell_data(source_map: Dictionary, map_cell: Vector2i) -> Dictionary:
	if not _cell_in_map(source_map, map_cell):
		return {}
	var grid: Array = source_map.get("grid", [])
	var value: Variant = grid[map_cell.y][map_cell.x]
	return value if value is Dictionary else {}


func _behavior_name(terrain: Dictionary) -> String:
	return String(terrain.get("behavior_name", "MB_NORMAL"))


func _is_water(terrain: Dictionary) -> bool:
	return is_water_behavior(_behavior_name(terrain))


static func is_water_behavior(behavior_name: String) -> bool:
	return WATER_BEHAVIORS.has(behavior_name)


func _has_jump_behavior(terrain: Dictionary) -> bool:
	return _behavior_name(terrain).begins_with("MB_JUMP_")


func _is_jump_behavior(terrain: Dictionary, direction: Vector2i) -> bool:
	var expected := {
		Vector2i.UP: "MB_JUMP_NORTH",
		Vector2i.RIGHT: "MB_JUMP_EAST",
		Vector2i.DOWN: "MB_JUMP_SOUTH",
		Vector2i.LEFT: "MB_JUMP_WEST",
	}
	return _behavior_name(terrain) == String(expected.get(direction, ""))


func _is_directionally_blocked(behavior: String, direction: Vector2i) -> bool:
	var blocked := {
		"MB_IMPASSABLE_NORTH": Vector2i.UP,
		"MB_IMPASSABLE_SOUTH": Vector2i.DOWN,
		"MB_IMPASSABLE_EAST": Vector2i.RIGHT,
		"MB_IMPASSABLE_WEST": Vector2i.LEFT,
		"MB_IMPASSABLE_NORTHWEST": Vector2i.UP,
		"MB_IMPASSABLE_NORTHEAST": Vector2i.UP,
		"MB_IMPASSABLE_SOUTHWEST": Vector2i.DOWN,
		"MB_IMPASSABLE_SOUTHEAST": Vector2i.DOWN,
		"MB_IMPASSABLE_SOUTH_AND_NORTH": Vector2i.UP,
		"MB_IMPASSABLE_WEST_AND_EAST": Vector2i.LEFT,
	}
	if not blocked.has(behavior):
		return false
	if behavior.ends_with("_AND_NORTH"):
		return direction == Vector2i.UP or direction == Vector2i.DOWN
	if behavior.ends_with("_AND_EAST"):
		return direction == Vector2i.LEFT or direction == Vector2i.RIGHT
	return blocked[behavior] == direction


func _load_texture(path: String) -> Texture2D:
	var loaded := ResourceLoader.load(path, "Texture2D") as Texture2D if ResourceLoader.exists(path) else null
	if loaded != null:
		return loaded
	var image := Image.new()
	if image.load(path) == OK:
		return ImageTexture.create_from_image(image)
	return null


func _is_direction(direction: Vector2i) -> bool:
	return direction == Vector2i.UP or direction == Vector2i.DOWN or direction == Vector2i.LEFT or direction == Vector2i.RIGHT

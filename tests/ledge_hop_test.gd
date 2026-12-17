extends SceneTree
## Every authored cardinal ledge hops from the approach cell to the cell past
## the ledge tile, matching Emerald's two-tile Jump2 action. The actor never
## lands on the ledge tile itself and the ledge stays one-way.
const MapCatalog := preload("res://scripts/maps/map_catalog.gd")
const MapManager := preload("res://scripts/maps/map_manager.gd")
const GridActor := preload("res://scenes/story/grid_actor.gd")
const DIRECTIONS := {
	"MB_JUMP_NORTH": Vector2i.UP,
	"MB_JUMP_EAST": Vector2i.RIGHT,
	"MB_JUMP_SOUTH": Vector2i.DOWN,
	"MB_JUMP_WEST": Vector2i.LEFT,
}
const EXPECTED_MAPS := ["forest_or_cave", "route_01", "route_102", "route_103",
	"route_104", "route_115", "route_116", "route_118"]
var failures: Array[String] = []
var jumps_checked := 0
var checked_maps := {}

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	for map_id in MapCatalog.list_map_ids():
		var map_data: Dictionary = MapCatalog.load_map(StringName(map_id))
		if map_data.is_empty():
			continue
		await _check_map(map_id, map_data)
	for map_id: String in EXPECTED_MAPS:
		_check(checked_maps.has(map_id), "No reachable ledge was checked in " + map_id)
	_check(jumps_checked > 0, "No authored ledge jump was exercised")
	for detail in failures:
		push_error(detail)
	print("Ledge hops: %d jumps across %d maps, %d failures." %
		[jumps_checked, checked_maps.size(), failures.size()])
	quit(1 if not failures.is_empty() else 0)

func _check_map(map_id: String, map_data: Dictionary) -> void:
	var width := int(map_data.get("width", 0))
	var height := int(map_data.get("height", 0))
	var actor: GridActor
	for y in height:
		for x in width:
			var cell := Vector2i(x, y)
			var behavior := String(map_data.grid[y][x].get("behavior_name", ""))
			if not DIRECTIONS.has(behavior):
				continue
			var direction: Vector2i = DIRECTIONS[behavior]
			var approach := cell - direction
			var landing := cell + direction
			# Unreachable authored leftovers (solid approaches) are not jumps
			# the player can attempt; every reachable one must be exact.
			if not MapManager.is_legal_spawn(map_data, approach) \
					or not MapManager.is_legal_spawn(map_data, landing):
				continue
			if actor == null:
				actor = GridActor.new()
				root.add_child(actor)
				if not actor.configure(map_data, approach, direction, &"male"):
					_check(false, "%s: cannot configure a reachable ledge actor at %s" %
						[map_id, approach])
					actor.queue_free()
					return
			checked_maps[map_id] = true
			var label := "%s %s %s" % [map_id, cell, behavior]
			actor.snap_to_cell(approach, direction)
			_check(not actor.can_enter(approach, cell),
				label + ": the ledge tile itself must not be a landing cell")
			_check(actor.jump_landing(approach, direction) == landing,
				label + ": should land two cells from the approach")
			_check(actor.can_jump(approach, direction),
				label + ": declared jump direction must start the hop")
			_check(not actor.can_jump(landing, -direction),
				label + ": the ledge must remain one-way")
			if not actor.try_move(direction):
				_check(false, label + ": walk input did not start the hop")
				continue
			_check(actor.target_cell == landing and actor.is_jumping,
				label + ": the hop target must be the far landing cell")
			actor.advance(GridActor.CELL_SIZE / actor.walk_speed)
			_check(actor.cell == approach and actor.is_jumping \
				and actor._sprite.position.y < -GridActor.JUMP_HEIGHT * .99,
				label + ": the actor should be airborne over the ledge halfway through")
			actor.advance(1.0)
			_check(actor.cell == landing and not actor.is_moving,
				label + ": the hop must finish on the far cell without another step")
			jumps_checked += 1
	if actor != null:
		actor.queue_free()
		await process_frame

func _check(ok: bool, detail: String) -> void:
	if not ok:
		failures.append(detail)

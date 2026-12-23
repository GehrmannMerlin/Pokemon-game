extends SceneTree
const StoryTestLauncher = preload("res://tests/story_test_launcher.gd")
## Real Story route, no F5 hops along the way. Optional screenshot directory: -- <path>.
const Game := preload("res://scenes/story/startup.tscn")
const Maps := preload("res://scripts/maps/map_catalog.gd")
const MAUVILLE := &"mauville_city"
const ROAD := &"route_110"
const PORT := &"slateport_city"
var manager: MapManager
var issues: Array[String] = []
var native := DisplayServer.get_name() != "headless"
var shots := ""

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		shots = OS.get_cmdline_user_args()[0]
	var road := Maps.load_map(ROAD)
	var port := Maps.load_map(PORT)
	if road.is_empty() or port.is_empty():
		_check(false, "Both new original maps must load through MapCatalog")
		_finish()
		return
	_check(Vector2i(int(road.width), int(road.height)) == Vector2i(40, 100), "Route retains source footprint")
	_check(Vector2i(int(port.width), int(port.height)) == Vector2i(40, 60), "City retains source footprint")
	_check(not _connects(ROAD, &"route_103"), "Unsupported western water connection stays closed")
	_check(not MapManager.is_legal_spawn(road, Vector2i(27, 16)), "A story checkpoint cannot start on the cycling deck")
	var original := Maps.load_map(MAUVILLE)
	var north_passes: Array[int] = []
	var south_passes: Array[int] = []
	for x in range(40):
		if MapManager.is_legal_spawn(original, Vector2i(x, 19)) and MapManager.is_legal_spawn(road, Vector2i(x, 0)):
			north_passes.append(x)
		if MapManager.is_legal_spawn(road, Vector2i(x, 99)) and MapManager.is_legal_spawn(port, Vector2i(x, 0)):
			south_passes.append(x)
	_check(north_passes == [12,13,14,15,16,17,18,28], "Northern seam keeps the actual ground apertures")
	_check(south_passes == [15,16,17,18,19], "Southern seam keeps the actual ground apertures")

	var game := Game.instantiate()
	StoryTestLauncher.prepare(game)
	root.add_child(game)
	StoryTestLauncher.launch_to_story(game)
	manager = game.get_node("EmeraldWorld") as MapManager
	await _wait_for(&"starter_town")
	manager.set_physics_process(false)
	if not await manager.open_map_at_cell(MAUVILLE, Vector2i(16, 19), Vector2i.DOWN):
		_check(false, "Story can enter Mauville's southern approach")
		_finish()
		return
	await process_frame
	await process_frame
	if native:
		var stage := manager._town_scene
		var both: bool = stage != null and stage.presents_map(ROAD) and stage.presents_map(PORT)
		_check(both, "One live 3D stage mounts road and town")
		if both:
			_check(stage.linked_route_110.terrain.position - stage.linked_mauville.terrain.position == Vector3(0, 0, 20), "Route north anchoring")
			_check(stage.linked_mauville.clip_south and stage.linked_slateport.clip_north, "No overlapping decorative tiles on either main seam")
			_check(stage.linked_route_103.clip_east_apron, "The closed Route 103 side does not cover the new footpath")
			_check(stage.linked_slateport.terrain.position - stage.linked_route_110.terrain.position == Vector3(0, 0, 100), "Slateport north anchoring")
	await _edge(Vector2i.DOWN, ROAD, Vector2i(16, 0))
	await _shot("01-mauville-to-route110")
	await _edge(Vector2i.UP, MAUVILLE, Vector2i(16, 19))
	await _edge(Vector2i.DOWN, ROAD, Vector2i(16, 0))
	if manager.current_map_id == ROAD and await _walk_route(Vector2i(17, 99), true):
		await _edge(Vector2i.DOWN, PORT, Vector2i(17, 0))
		await _shot("03-entering-slateport")
		if native and not shots.is_empty() and manager.current_map_id == PORT:
			var overlooks := [[Vector2i(10, 46), "04-market"], [Vector2i(30, 28), "05-museum"],
				[Vector2i(30, 41), "06-shipyard-and-docks"], [Vector2i(33, 56), "07-fountain"]]
			for at: Array in overlooks:
				if MapManager.is_legal_spawn(port, at[0]):
					manager.player.snap_to_cell(at[0], Vector2i.UP)
					await _shot(at[1])
			manager.player.snap_to_cell(Vector2i(17, 0), Vector2i.UP)
			await process_frame
			await process_frame
		await _edge(Vector2i.UP, ROAD, Vector2i(17, 99))
		_check(await _walk_route(Vector2i(16, 0), false), "Original footpath is bidirectional")
		await _edge(Vector2i.UP, MAUVILLE, Vector2i(16, 19))
	else:
		_check(false, "Walk the full route to Slateport without cycling or teleporting")
	game.queue_free()
	await process_frame
	_finish()

func _edge(direction: Vector2i, target: StringName, cell: Vector2i) -> void:
	var player := manager.player
	var stage := manager._town_scene
	var camera: Camera3D = stage.camera if stage != null else null
	var body: Node3D = stage.actors.get(player) if stage != null else null
	var anchor := camera.unproject_position(body.global_position) if body != null else Vector2.ZERO
	var origin := player.global_position
	player.set_process(false)
	_check(player.try_move(direction), "Start edge step toward " + target)
	for i in range(1, 9):
		player.advance(2.0 / player.walk_speed if i < 8 else 1.0)
		await process_frame
		_check(player.global_position.is_equal_approx(origin + Vector2(direction) * i * 2.0), "No discontinuous movement toward " + target)
		if native:
			var stable: bool = is_instance_valid(body) and is_instance_valid(stage) and manager._town_scene == stage and stage.camera == camera and stage.actors.get(player) == body
			_check(stable, "Unchanged camera, hero proxy and viewport toward " + target)
			if stable:
				_check(camera.unproject_position(body.global_position).distance_to(anchor) < .025, "Keep hero centered toward " + target)
			_check(manager._view_hold_layer == null or not manager._view_hold_layer.visible, "No freeze frame toward " + target)
	_check(manager.current_map_id == target and player.cell == cell, "Real map and landing matches " + target)
	player.set_process(true)

func _walk_route(target: Vector2i, capture: bool) -> bool:
	var actor := manager.player
	var start := actor.cell
	var start_map := manager.current_map_id
	var checked := {start:start}
	var frontier: Array[Vector2i] = [start]
	var warps := {}
	for warp: Dictionary in manager.current_map_data.warp_events:
		warps[Vector2i(warp.cell.x, warp.cell.y)] = true
	var cursor := 0
	while cursor < frontier.size():
		var p := frontier[cursor]
		cursor += 1
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var q := p + d
			if not checked.has(q) and not warps.has(q) and actor.can_enter(p, q):
				checked[q] = p
				frontier.append(q)
	var leaks := 0
	for p: Vector2i in checked:
		if int(manager.current_map_data.grid[p.y][p.x].elevation) in [1, 4]:
			leaks += 1
	_check(leaks == 0, "Walking reaches neither submerged bridge cells nor the raised cycling deck (%d)" % leaks)
	if not checked.has(target):
		return false
	var path: Array[Vector2i] = []
	var p := target
	while p != start:
		path.append(p)
		p = checked[p]
	path.reverse()
	actor.set_process(false)
	var photographed := false
	for next in path:
		if not actor.try_move(next - actor.cell):
			actor.set_process(true)
			return false
		actor.advance(1.0)
		if not is_instance_valid(actor) or manager.player != actor or actor.cell != next or manager.current_map_id != start_map:
			return false
		if capture and not photographed and next.y >= 67:
			await _shot("02-cycling-road-and-footpath")
			photographed = true
	actor.set_process(true)
	print("Route 110: walked %d steps, %d reachable cells, %d deck/water leaks." % [path.size(), checked.size(), leaks])
	return true

func _connects(from: StringName, to: StringName) -> bool:
	for edge: Dictionary in Maps.load_map(from).get("connections", []):
		if StringName(edge.map) == to:
			return true
	return false

func _wait_for(id: StringName) -> void:
	for _i in 180:
		if manager.current_map_id == id and not manager.is_transitioning():
			return
		await process_frame
	_check(false, "Timed out entering " + id)

func _shot(label: String) -> void:
	if not native or shots.is_empty():
		return
	for _i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(shots.path_join(label + ".png")) == OK, "Capture " + label)

func _check(ok: bool, detail: String) -> void:
	if not ok and not issues.has(detail):
		issues.append(detail)

func _finish() -> void:
	for detail in issues:
		push_error(detail)
	print("Mauville–Route 110–Slateport: %d failures (%s)." % [issues.size(), DisplayServer.get_name()])
	quit(0 if issues.is_empty() else 1)

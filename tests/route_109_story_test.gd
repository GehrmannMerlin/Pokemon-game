extends SceneTree
const StoryTestLauncher = preload("res://tests/story_test_launcher.gd")
## Run headless for the live grid and warps, or graphically for camera continuity.
## Optional: -- /absolute/path/to/existing/screenshot-directory

const Game := preload("res://scenes/story/startup.tscn")
const Maps := preload("res://scripts/maps/map_catalog.gd")
const CITY := &"slateport_city"
const BEACH := &"route_109_beach"
const HOUSE := &"route_109_seashore_house"
const DOOR := Vector2i(12, 5)
const PORCH := Vector2i(12, 6)
const LANDING := Vector2i(6, 8)
const POTION := Vector2i(25, 6)
const LOUNGER_HEADS := [
	Vector2i(17, 8), Vector2i(23, 8), Vector2i(24, 8),
	Vector2i(14, 9), Vector2i(15, 9), Vector2i(12, 11),
	Vector2i(20, 13), Vector2i(21, 13), Vector2i(22, 13), Vector2i(23, 13),
	Vector2i(18, 14), Vector2i(12, 16), Vector2i(16, 17), Vector2i(17, 17), Vector2i(23, 17),
]
var manager: MapManager
var issues: Array[String] = []
var potions_collected := 0
var native := DisplayServer.get_name() != "headless"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var ids := Maps.list_map_ids()
	if not ids.has(BEACH) or not ids.has(HOUSE):
		_check(false, "Beach and Seashore House are both playable")
		_done()
		return
	var beach := Maps.load_map(BEACH)
	var house := Maps.load_map(HOUSE)
	var city := Maps.load_map(CITY)
	_actor_art(beach.npc_events + house.npc_events)
	_source(beach, "Route109", 40, 28, 63)
	_source(house, "Route109_SeashoreHouse", 15, 10, 10)
	_check(beach.connections.size() == 1 and beach.connections[0].map == CITY
			and beach.connections[0].direction == "up" and beach.connections[0].offset == 0,
			"Only the original northern road is connected")
	for x in 40:
		var open := x >= 8 and x <= 35
		_check(MapManager.is_legal_spawn(city, Vector2i(x, 59)) == open
				and MapManager.is_legal_spawn(beach, Vector2i(x, 0)) == open, "Only the 28 sand columns are open")
	_check(beach.warp_events.size() == 1 and beach.warp_events[0].target_map == HOUSE
			and house.warp_events.size() == 2, "No boat transfers or other warps")
	var game := Game.instantiate()
	StoryTestLauncher.prepare(game)
	root.add_child(game)
	StoryTestLauncher.launch_to_story(game)
	manager = game.get_node("EmeraldWorld") as MapManager
	await _wait(&"starter_town")
	manager.set_physics_process(false)
	if await manager.open_map_at_cell(CITY, Vector2i(18, 59), Vector2i.DOWN):
		await _edge(Vector2i.DOWN, BEACH, Vector2i(18, 0))
		if manager.current_map_id == BEACH:
			await _visit()
	else:
		_check(false, "Story can reach Slateport")
	game.queue_free()
	await process_frame
	_done()

func _actor_art(npcs: Array) -> void:
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/maps/emerald/characters/index.json"))
	var checked := {}
	for npc: Dictionary in npcs:
		var id := String(npc.graphics_id)
		if checked.has(id): continue
		checked[id] = true
		for state in ["actor_idle", "actor_walk"]:
			var path := Maps.resolve_resource_path(index.objects[id][state])
			var image := (load(path) as Texture2D).get_image()
			for row in 4:
				for column in 8:
					var frame := image.get_region(Rect2i(128 * column, 128 * row, 128, 128))
					var bounds := frame.get_used_rect()
					var height := int(index.objects[id].height)
					_check(bounds.has_area(), "Visible %s: %s" % [state, id])
					_check(Rect2i(56, 83 - height, 16, height).encloses(bounds), "Foot anchor (64,83): " + id)

func _source(map: Dictionary, source: String, width: int, rows: int, full_rows: int) -> void:
	var raw := FileAccess.get_file_as_bytes("res://third_party/pokeemerald_source/data/layouts/%s/map.bin" % source)
	_check(raw.size() == width * full_rows * 2 and map.width == width and map.height == rows, "Dimensions " + source)
	var imported: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/maps/emerald/source_maps/%s.json" % source))
	_check(imported.grid.size() == full_rows and map.grid == imported.grid.slice(0, rows)
			and map.tilesets == imported.tilesets, "Complete source and authentic crop " + source)
	for y in rows:
		for x in width:
			_check(map.grid[y][x].raw == raw.decode_u16((y * width + x) * 2), "Exact native tiles " + source)
	print("%s: %d cells compared" % [source, width * rows])

func _visit() -> void:
	await _shot("01-seam")
	var seen := _paths()
	var furthest := 0
	for p: Vector2i in seen:
		furthest = maxi(furthest, p.y)
		_check(p.y < 25 and manager.current_map_data.grid[p.y][p.x].elevation != 1, "No Surf or crop bypass")
	_check(furthest == 24 and seen.has(PORCH), "Main beach and porch reachable")
	print("Accessible beach: %d cells, southernmost y=%d" % [seen.size(), furthest])
	var stage := manager._town_scene
	_audit_elevation_changes()
	_check(manager.player.can_enter(Vector2i(11, 6), PORCH)
			and not manager.player.can_enter(PORCH, Vector2i(11, 6)), "Visible girl still occupies her location")
	_walk(Vector2i(25, 5))
	manager.player.set_facing(Vector2i.DOWN)
	manager.item_acquired.connect(func(id: StringName, _details: Dictionary) -> void:
		if id == &"potion": potions_collected += 1
	)
	var item: Node = manager.current_map_view.entities.get_node_or_null("npc_22")
	if native: await process_frame
	var body: Node3D = stage.actors.get(item) if native else null
	_check(not manager.player.can_enter(manager.player.cell, POTION), "Uncollected visible ball occupies its cell")
	_check(manager._event_runtime.interact() and potions_collected == 1, "Interact to collect the original Potion")
	if native:
		_check(is_instance_valid(body) and not body.visible and not stage.actors.has(item), "Release visible ball immediately")
	_step(Vector2i.DOWN)
	_check(manager.player.cell == POTION, "Collected ball no longer blocks the visible sand")
	for x in [6, 7]:
		_walk(PORCH)
		await _shot("02-porch")
		_step(Vector2i.UP)
		await _wait(HOUSE)
		if manager.current_map_id != HOUSE: return
		_check(manager.player.cell == LANDING and manager.player.facing == Vector2i.UP, "Indoor landing")
		if native:
			_check(manager._town_scene.get_script().resource_path == "res://scenes/story/route_109_interior.gd", "Actual indoor model")
		await _shot("03-interior")
		if x == 7: _step(Vector2i.RIGHT)
		_check(manager.player.cell == Vector2i(x, 8), "Both exits reachable")
		_step(Vector2i.DOWN)
		await _wait(BEACH)
		if manager.current_map_id != BEACH: return
		_check(manager.player.cell == PORCH and manager.player.facing == Vector2i.DOWN, "Original porch")
		_check(not native or manager._town_scene == stage, "Reuse exterior")
	_walk(Vector2i(25, 5))
	manager.player.set_facing(Vector2i.DOWN)
	_check(not manager._event_runtime.interact() and potions_collected == 1
			and manager.player.can_enter(manager.player.cell, POTION), "Collected ball does not respawn after re-entering")
	_walk(Vector2i(18, 0))
	await _edge(Vector2i.UP, CITY, Vector2i(18, 59))

func _audit_elevation_changes() -> void:
	var hero := manager.player
	var augmented := hero.map_data
	var base := augmented.duplicate(false)
	base.erase("pedestrian_elevation_links")
	var changed := 0
	for y in int(augmented.height):
		for x in int(augmented.width):
			var p := Vector2i(x, y)
			for dir: Vector2i in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
				var q := p + dir
				hero.map_data = base
				var old := hero.can_enter(p, q)
				hero.map_data = augmented
				var new := hero.can_enter(p, q)
				var expected := (dir == Vector2i.DOWN and p in LOUNGER_HEADS) \
						or (dir == Vector2i.UP and q in LOUNGER_HEADS)
				_check(old != new if expected else old == new, "Only internal lounger joins are changed: %s -> %s" % [p, q])
				if new and not old: changed += 1
	_check(changed == 30, "Exactly fifteen bidirectional same-lounger links")
	for head: Vector2i in LOUNGER_HEADS:
		hero.snap_to_cell(head, Vector2i.DOWN)
		_step(Vector2i.DOWN)
		_check(hero.cell == head + Vector2i.DOWN, "Step down the lounger")
		_step(Vector2i.UP)
		_check(hero.cell == head, "Step up the lounger")
	hero.snap_to_cell(Vector2i(18, 0), Vector2i.DOWN)

func _paths() -> Dictionary:
	var hero := manager.player
	var seen := {hero.cell: hero.cell}
	var queue: Array[Vector2i] = [hero.cell]
	var i := 0
	while i < queue.size():
		var p := queue[i]
		i += 1
		for d: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
			var q := p + d
			if q != DOOR and not seen.has(q) and hero.can_enter(p, q):
				seen[q] = p
				queue.append(q)
	return seen

func _walk(p: Vector2i) -> void:
	var path: Array[Vector2i] = []
	var seen := _paths()
	if not seen.has(p):
		_check(false, "Unreachable cell " + str(p))
		return
	while p != manager.player.cell:
		path.append(p)
		p = seen[p]
	path.reverse()
	for q in path:
		_step(q - manager.player.cell)
		_check(manager.player.cell == q, "GridActor walk " + str(q))

func _step(dir: Vector2i) -> void:
	var hero := manager.player
	if hero.try_move(dir) and is_instance_valid(hero):
		hero.advance(1.0)

func _edge(direction: Vector2i, id: StringName, cell: Vector2i) -> void:
	await process_frame
	await process_frame
	var hero := manager.player
	var origin := hero.global_position
	var stage := manager._town_scene
	var cam: Camera3D = stage.camera if stage != null else null
	var body: Node3D = stage.actors.get(hero) if stage != null else null
	var anchor := cam.unproject_position(body.global_position) if body != null else Vector2.ZERO
	hero.set_process(false)
	_check(hero.try_move(direction), "Start edge step")
	for i in range(1, 9):
		hero.advance(2.0 / hero.walk_speed if i < 8 else 1.0)
		await process_frame
		_check(hero.global_position.is_equal_approx(origin + Vector2(direction) * i * 2.0), "Continuous edge motion")
		if native:
			var same: bool = is_instance_valid(body) and manager._town_scene == stage and stage.camera == cam and stage.actors.get(hero) == body
			_check(same and stage.presents_map(BEACH), "Same live scene, camera, avatar, and beach")
			if same:
				_check(cam.unproject_position(body.global_position).distance_to(anchor) < .025, "Continuous hero tracking")
	hero.set_process(true)
	_check(manager.current_map_id == id and hero.cell == cell, "Original seam landing " + id)

func _wait(id: StringName) -> void:
	for i in 240:
		if manager.current_map_id == id and not manager.is_transitioning():
			await process_frame
			await process_frame
			return
		await process_frame
	_check(false, "Did not reach " + id)

func _shot(stem: String) -> void:
	if native and not OS.get_cmdline_user_args().is_empty():
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw
		var path := OS.get_cmdline_user_args()[0].path_join(stem + ".png")
		_check(root.get_texture().get_image().save_png(path) == OK, "Capture " + stem)

func _check(ok: bool, what: String) -> void:
	if not ok and not issues.has(what): issues.append(what)

func _done() -> void:
	for what in issues: push_error(what)
	print("Slateport / Route 109 / Seashore House: %d failures (%s)." % [issues.size(), DisplayServer.get_name()])
	quit(0 if issues.is_empty() else 1)

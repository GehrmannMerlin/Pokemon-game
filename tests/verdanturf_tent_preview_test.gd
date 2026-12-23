extends SceneTree
const StoryTestLauncher = preload("res://tests/story_test_launcher.gd")
## Run with an optional screenshot directory after -- on a graphical display.
const Game := preload("res://scenes/story/startup.tscn")
const Maps := preload("res://scripts/maps/map_catalog.gd")
const RENDERER := "res://scenes/story/verdanturf_tent_rooms.gd"
const LOBBY := &"verdanturf_battle_tent_lobby"
const CORRIDOR := &"verdanturf_battle_tent_corridor"
const ROOM := &"verdanturf_battle_tent_room"
var problems := 0
var native := DisplayServer.get_name() != "headless"

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	if not ok:
		problems += 1
		push_error(what)

func _run() -> void:
	var playable := Maps.list_map_ids()
	_check(ResourceLoader.exists(RENDERER), "Both preview rooms need a 3D model")
	for id: StringName in [CORRIDOR, ROOM]:
		_check(not playable.has(String(id)), "Preview must not count as a Story map")
		_check(FileAccess.file_exists(Maps.MAP_ROOT.path_join(String(id)+".json")), "Missing preview: "+id)
	if problems:
		quit(1)
		return
	var game := Game.instantiate()
	StoryTestLauncher.prepare(game)
	root.add_child(game)
	StoryTestLauncher.launch_to_story(game)
	var manager := game.get_node("EmeraldWorld") as MapManager
	for frame in 180:
		if manager.current_map_id == &"starter_town" and not manager.is_transitioning():
			break
		await process_frame
	_check(manager.current_map_id == &"starter_town", "Normal story startup")
	manager.set_physics_process(false)
	_check(await manager.open_map_at_cell(LOBBY,Vector2i(6,6),Vector2i.UP), "Real lobby")
	_check(manager.current_map_data.warp_events.size()==2, "Lobby still has two ordinary exits only")

	# Exercise the save guard only when explicitly asked in an isolated
	# user-data directory. Never risk replacing a personal game save.
	var checkpoint := ""
	if OS.get_environment("TENT_EMPTY_PROFILE_TEST")=="1":
		_check(not FileAccess.file_exists(MapManager.CHECKPOINT),"The test profile must be empty")
		if not FileAccess.file_exists(MapManager.CHECKPOINT):
			manager._save_position()
			manager._hud.close_page(true)
			checkpoint = FileAccess.get_sha256(MapManager.CHECKPOINT)
			_check(not checkpoint.is_empty(), "A lobby checkpoint was written")
	for gate: Dictionary in manager.current_map_data.warp_events:
		_check(gate.target_map=="verdanturf_town","No artificial lobby warp")
	for id: StringName in [CORRIDOR, ROOM]:
		_key(manager, KEY_F3)
		_key(manager, KEY_F5)
		await process_frame
		_check(manager.current_map_id==id and manager.is_debug_enabled(), "F5 preview for "+id)
		if manager.current_map_id!=id: break
		_key(manager, KEY_F3)
		_check(not manager.is_debug_enabled(),"F3 returns to model")
		if not checkpoint.is_empty():
			manager._save_position()
			manager._hud.close_page(true)
			_check(FileAccess.get_sha256(MapManager.CHECKPOINT)==checkpoint, "Original lobby checkpoint preserved")
		var data := manager.current_map_data
		_check(not data.playable and data.debug_preview and data.warp_events.is_empty() and data.connections.is_empty(),"No story edges")
		var suffix := "Corridor" if id==CORRIDOR else "BattleRoom"
		var src: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/maps/emerald/source_maps/VerdanturfTown_BattleTent"+suffix+".json"))
		_check(src.source_id==data.source_id and src.tilesets==data.tilesets, "Correct atlas")
		for y in int(src.height):
			for x in int(src.width):
				_check(data.grid[y][x].raw==src.grid[y][x].raw and data.grid[y][x].metatile_id==src.grid[y][x].metatile_id,"Original layout")
		var start := Vector2i(2,7) if id==CORRIDOR else Vector2i(6,5)
		_check(manager.player.cell==start,"Script destination: "+id)
		_check(manager.player.can_enter(start,start+Vector2i.LEFT), "Free floor: "+id)
		_check(not manager.player.can_enter(Vector2i(0,2),Vector2i(0,1)), "No walking through back wall")
		var room := manager._town_scene
		if not native:
			room = load(RENDERER).new()
			manager.add_child(room)
		_check(room!=null and room.get_script().resource_path==RENDERER, "Correct 3D dispatch")
		if room==null: break
		room._process(0.0)
		_check(room.visible and room.actors.has(manager.player) and room.actors.size()==2, "Real player and attendant, no fake opponent")
		for actor in room.actors:
			_check(room.actors[actor].body.mesh!=null,"Missing renderer for "+actor.name)
		var fixtures := ["Shell","WallPanels","ArrivalMat"]
		fixtures.append_array(["HallDoor","LaneRails"] if id==CORRIDOR else ["EntryPortal","ArenaPad","BorderFlowers"])
		for feature: String in fixtures:
			var part := room.terrain.get_node_or_null(feature) as MeshInstance3D
			_check(part!=null and part.mesh!=null and part.get_aabb().size.y>.025,"Solid fixture: "+feature)
		if id==ROOM:
			var court := room.terrain.get_node("ArenaPad") as MeshInstance3D
			var bounds := court.get_aabb()
			_check(absf(bounds.get_center().x-7)<.01 and absf(bounds.get_center().z-5.5)<.01, "Court kept its original offset")
			_check(absf(bounds.size.x-8)<.1 and absf(bounds.size.z-5)<.1,"Court footprint is 8 × 5")
			var blades := 0
			for child in room.terrain.get_children():
				if child is MultiMeshInstance3D: blades += child.multimesh.instance_count
			_check(blades==6,"Six planted grass cells")
		var mat := room.terrain.get_node("ArrivalMat") as MeshInstance3D
		_check(is_equal_approx(mat.get_aabb().get_center().x,2.5 if id==CORRIDOR else 2.0),"Complete symbol aligned to the original mat")
		# Walk away from the spawn so the emblem, court centre and attendant
		# remain separately visible. Use the actual GridActor for each step.
		var walk := [Vector2i.LEFT,Vector2i.UP,Vector2i.UP,Vector2i.UP] if id==CORRIDOR else [Vector2i.LEFT,Vector2i.LEFT]
		for step: Vector2i in walk:
			_check(manager.player.try_move(step),"Walk through "+id)
			manager.player.advance(1.0)
		manager.player.set_facing(Vector2i.RIGHT)
		room._process(0.0)
		_check(manager.player.cell==(Vector2i(1,4) if id==CORRIDOR else Vector2i(4,5)),"Walk reached expected tile")
		if native and not OS.get_cmdline_user_args().is_empty():
			for frame in 5: await process_frame
			await RenderingServer.frame_post_draw
			var path := OS.get_cmdline_user_args()[0].path_join(suffix+".png")
			_check(root.get_texture().get_image().save_png(path)==OK,"Save "+path)
		if not native: room.free()
		print("F5 → ",id," → F3: ",start)
	_key(manager,KEY_F3)
	_key(manager,KEY_F5)
	await process_frame
	_check(playable.has(String(manager.current_map_id)), "F5 exits preview into the normal list")
	if not checkpoint.is_empty():
		manager._load_position()
		await process_frame
		_check(manager.current_map_id==LOBBY and manager.player.cell==Vector2i(6,6),"Load preserved story checkpoint")
		print("Verified preview save guard and restored lobby checkpoint")
	game.queue_free()
	await process_frame
	print("Tent previews: ",problems," failures")
	quit(1 if problems else 0)

func _key(manager: MapManager, key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	manager._unhandled_input(event)

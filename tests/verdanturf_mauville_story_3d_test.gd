extends SceneTree
const StoryTestLauncher = preload("res://tests/story_test_launcher.gd")
## Live chapter wiring. Exercises GridActor seams and MapEvents from Story
## startup, not only a renderer loaded in isolation.
const Game := preload("res://scenes/story/startup.tscn")
const Manager := preload("res://scripts/maps/map_manager.gd")
const Maps := preload("res://scripts/maps/map_catalog.gd")
const RUSTBORO := &"rustboro_city"
const ROAD := &"route_116"
const TUNNEL := &"rusturf_tunnel"
const VERDANTURF := &"verdanturf_town"
const ROUTE117 := &"route_117"
const MAUVILLE := &"mauville_city"
const SCRIPT := "res://scenes/story/"
const NEIGHBORS := {
	ROAD: ["linked_route_116","route_116_view.gd"],
	VERDANTURF: ["linked_verdanturf","verdanturf_town.gd"],
	ROUTE117: ["linked_route_117","route_117.gd"],
	MAUVILLE: ["linked_mauville","mauville_city.gd"],
}
const DOORS := {
	ROAD: [[38,9,&"route_116_rest_house",4,7,37,9]],
	VERDANTURF: [
		[3,8,&"verdanturf_battle_tent_lobby",6,8],
		[12,4,&"verdanturf_mart",3,6],
		[16,4,&"verdanturf_center",7,7],
		[10,15,&"verdanturf_wanda_house",7,6],
		[1,15,&"verdanturf_friendship_house",3,6],
		[17,16,&"verdanturf_house",3,7],
	],
	ROUTE117: [[51,6,&"route_117_daycare",2,7]],
	MAUVILLE: [
		[8,6,&"mauville_gym",4,19,8,7],
		[22,6,&"mauville_center",7,7],
		[35,6,&"mauville_bike_shop",3,7],
		[23,15,&"mauville_mart",3,6],
		[32,15,&"mauville_house_1",3,6],
		[8,14,&"mauville_game_corner",11,9],
		[19,15,&"mauville_house_2",3,7],
	],
}
const TOPS := {VERDANTURF: &"verdanturf_center_2f", MAUVILLE: &"mauville_center_2f"}
var graphical := DisplayServer.get_name() != "headless"
var errors: Array[String] = []
var manager: MapManager
var folder := ""

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		folder = OS.get_cmdline_user_args()[0]
	_audit_arrivals()
	var game := Game.instantiate()
	StoryTestLauncher.prepare(game)
	root.add_child(game)
	StoryTestLauncher.launch_to_story(game)
	manager = game.get_node("EmeraldWorld") as MapManager
	await _wait(&"starter_town")
	manager.set_physics_process(false)
	_check(await manager.open_map_at_cell(RUSTBORO,Vector2i(39,10),Vector2i.RIGHT),"Open chapter through Story")
	await _cross(Vector2i(39,10),Vector2i.RIGHT,ROAD,Vector2i(0,10))
	await _shot("route-116-west-seam")
	await _cross(Vector2i(0,10),Vector2i.LEFT,RUSTBORO,Vector2i(39,10))
	await _cross(Vector2i(39,10),Vector2i.RIGHT,ROAD,Vector2i(0,10))
	if manager.current_map_id == ROAD:
		_check(_walk(Vector2i(47,9)),"Reach west tunnel mouth on the original road")
		_step(Vector2i.UP)
		await _wait(TUNNEL)
		_expect_spawn(Vector2i(4,9),Vector2i.UP)
		_view("rusturf_view.gd")
		await _shot("rusturf-west")
		# The imported story objects and Rock Smash tiles remain intact.
		if manager.current_map_id==TUNNEL:
			_check(not manager.player.can_enter(Vector2i(13,5),Vector2i(14,5)),"Preserve cave story gate")
			_check(not manager.player.can_enter(Vector2i(23,4),Vector2i(24,4)),"Preserve cave Rock Smash gate")
			_step(Vector2i.DOWN)
			await _wait(ROAD)
			_expect_spawn(Vector2i(47,9),Vector2i.DOWN)
		await _door(ROAD,DOORS[ROAD][0])
	# Route116's other entrance and Verdanturf's exit are on the
	# eastern side of the preserved story/Rock Smash gate.
	_check(await manager.open_map_at_cell(ROAD,Vector2i(65,11),Vector2i.UP),"Open authored east portal approach")
	_step(Vector2i.UP)
	await _wait(TUNNEL)
	_expect_spawn(Vector2i(18,19),Vector2i.UP)
	if manager.current_map_id == TUNNEL:
		_check(_walk(Vector2i(29,15)),"Walk from east tunnel approach to town mouth")
		await _shot("rusturf-east")
		_step(Vector2i.DOWN)
		await _wait(VERDANTURF)
		_expect_spawn(Vector2i(8,2),Vector2i.DOWN)
	if manager.current_map_id == VERDANTURF:
		_view("verdanturf_town.gd","linked_verdanturf")
		await _shot("verdanturf-north")
		_step(Vector2i.UP)
		await _wait(TUNNEL)
		_expect_spawn(Vector2i(29,15),Vector2i.UP)
		if manager.current_map_id==TUNNEL:
			_check(_walk(Vector2i(18,19)),"Return to the eastern Route116 mouth")
			_step(Vector2i.DOWN)
			await _wait(ROAD)
			_expect_spawn(Vector2i(65,11),Vector2i.DOWN)
	_check(await manager.open_map_at_cell(VERDANTURF,Vector2i(14,11),Vector2i.RIGHT),"Open town track")
	await _shot("verdanturf-center")
	_check(_walk(Vector2i(19,9)),"Follow town track to Route117")
	await _cross(Vector2i(19,9),Vector2i.RIGHT,ROUTE117,Vector2i(0,9))
	await _shot("route-117-west")
	await _cross(Vector2i(0,9),Vector2i.LEFT,VERDANTURF,Vector2i(19,9))
	await _cross(Vector2i(19,9),Vector2i.RIGHT,ROUTE117,Vector2i(0,9))
	if manager.current_map_id==ROUTE117:
		_check(_walk(Vector2i(51,6)),"Reach Day Care without using scene selector")
		await _shot("route-117-daycare")
		await _door(ROUTE117,DOORS[ROUTE117][0])
	if manager.current_map_id==ROUTE117:
		_check(_walk(Vector2i(59,8)),"Follow Route117 to Mauville")
	await _cross(Vector2i(59,8),Vector2i.RIGHT,MAUVILLE,Vector2i(0,8))
	await _shot("mauville-west")
	await _cross(Vector2i(0,8),Vector2i.LEFT,ROUTE117,Vector2i(59,8))
	await _cross(Vector2i(59,8),Vector2i.RIGHT,MAUVILLE,Vector2i(0,8))
	for id in [VERDANTURF,MAUVILLE]:
		for door in DOORS[id]:
			await _door(id,door)
	game.queue_free()
	await process_frame
	for message in errors: push_error(message)
	print("Verdanturf–Mauville chapter: ",errors.size()," failures (",DisplayServer.get_name(),").")
	quit(0 if errors.is_empty() else 1)

func _cross(at: Vector2i,dir: Vector2i,dest: StringName,landing: Vector2i) -> void:
	var hero := manager.player
	hero.set_process(false)
	_check(hero.snap_to_cell(at,dir),"Edge approach toward "+dest)
	await process_frame
	await process_frame
	var origin := hero.global_position
	var stage := manager._town_scene
	var cam: Camera3D = stage.camera if stage!=null else null
	var body: Node3D = stage.actors.get(hero) if cam!=null else null
	var pixel := cam.unproject_position(body.global_position) if body!=null else Vector2.ZERO
	_check(hero.try_move(dir),"Take continuous edge toward "+dest)
	for i in range(1,9):
		hero.advance(2.0/hero.walk_speed if i<8 else 1.0)
		await process_frame
		_check(hero.global_position.is_equal_approx(origin+Vector2(dir)*i*2),"No jump in edge motion toward "+dest)
		if graphical:
			var same: bool = stage!=null and stage==manager._town_scene and stage.camera==cam and stage.actors.get(hero)==body
			_check(same and body!=null,"Keep stage, camera and hero at edge toward "+dest)
			_check(manager._view_hold_layer==null or not manager._view_hold_layer.visible,"No held/frozen frame at edge toward "+dest)
			if same and body!=null:
				_check(cam.unproject_position(body.global_position).distance_to(pixel)<.01,"Keep hero anchored toward "+dest)
	_check(manager.current_map_id==dest and manager.get_current_cell()==landing,"Correct original edge landing toward "+dest)
	hero.set_process(true)
	if NEIGHBORS.has(dest):
		_view(NEIGHBORS[dest][1],NEIGHBORS[dest][0])

func _door(id: StringName,spec: Array) -> void:
	var porch := Vector2i(spec[0],spec[1])
	var room: StringName = spec[2]
	var landing := Vector2i(spec[3],spec[4])
	var outside := Vector2i(spec[5],spec[6]) if spec.size()>5 else porch
	if manager.current_map_id!=id:
		_check(await manager.open_map_at_cell(id,outside,Vector2i.UP),"Open door map "+id)
	if spec.size()>5:
		# That door retains a scripted NPC on its porch. Fire the real
		# event directly to verify destination art and reciprocal landing;
		# a playthrough still needs the existing story gate resolved.
		_check(not manager.player.can_enter(outside,porch),"Gate object remains on porch of "+room)
		_check(manager._event_runtime.try_warp_at_cell(porch+Vector2i.UP),"Original gated warp "+room)
	else:
		manager.player.snap_to_cell(porch,Vector2i.UP)
		_step(Vector2i.UP)
	await _wait(room)
	if manager.current_map_id!=room:
		return
	_expect_spawn(landing,Vector2i.UP)
	var renderer := "verdanturf_rooms.gd" if id==VERDANTURF else "mauville_interior.gd" if id==MAUVILLE else "daycare_interior.gd" if id==ROUTE117 else "route_116_interior.gd"
	_view(renderer)
	await _shot(String(room))
	if room in [&"verdanturf_center",&"mauville_center"]:
		manager.player.snap_to_cell(Vector2i(1,7),Vector2i.UP)
		_step(Vector2i.UP)
		await _wait(TOPS[id])
		if manager.current_map_id==TOPS[id]:
			_expect_spawn(Vector2i(1,7),Vector2i.DOWN)
			_view(renderer)
			await _shot(TOPS[id])
			_step(Vector2i.UP)
			await _wait(room)
			_expect_spawn(Vector2i(1,7),Vector2i.DOWN)
			manager.player.snap_to_cell(landing,Vector2i.DOWN)
	_step(Vector2i.DOWN)
	await _wait(id)
	_expect_spawn(outside,Vector2i.DOWN)

func _walk(target: Vector2i) -> bool:
	var hero := manager.player
	var start := hero.cell
	var seen := {start:start}
	var q: Array[Vector2i] = [start]
	var avoid := {}
	for warp: Dictionary in manager.current_map_data.warp_events:
		avoid[Vector2i(warp.cell.x,warp.cell.y)] = true
	var head := 0
	while head<q.size() and not seen.has(target):
		var at := q[head]
		head += 1
		for d: Vector2i in [Vector2i.UP,Vector2i.LEFT,Vector2i.DOWN,Vector2i.RIGHT]:
			var next := at+d
			if not seen.has(next) and not avoid.has(next) and hero.can_enter(at,next):
				seen[next]=at
				q.append(next)
	if not seen.has(target): return false
	var path: Array[Vector2i] = []
	var at := target
	while at!=start:
		path.append(at)
		at=seen[at]
	path.reverse()
	for p in path:
		_step(p-hero.cell)
		if manager.player!=hero or hero.cell!=p: return false
	print("Walked ",path.size()," original grid steps on ",manager.current_map_id)
	return true

func _audit_arrivals() -> void:
	var ids := [ROAD,TUNNEL,VERDANTURF,ROUTE117,MAUVILLE]
	ids.append_array(TOPS.values())
	for map in DOORS:
		for spec in DOORS[map]:
			ids.append(spec[2])
	for map in ids:
		var data := Maps.load_map(map)
		_check(not data.is_empty(),"Catalog includes "+map)
		for warp: Dictionary in data.warp_events:
			var destination := Maps.load_map(StringName(warp.target_map))
			var landing := Manager.find_warp_spawn(destination,StringName(warp.target_warp_id))
			var cell: Vector2i = landing.get("cell",Vector2i(-1,-1))
			_check(Manager.is_legal_spawn(destination,cell),"Legal arrival at %s/%s" % [map,warp.id])
			for field in ["warp_events","npc_events"]:
				for object: Dictionary in destination.get(field,[]):
					_check(Vector2i(object.cell.x,object.cell.y)!=cell,"Arrival clear of %s at %s/%s" % [field,map,warp.id])
	var road := Maps.load_map(ROAD)
	var town := Maps.load_map(VERDANTURF)
	for x in range(80,100):
		_check(not Manager.is_legal_spawn(road,Vector2i(x,19)) or not Manager.is_legal_spawn(town,Vector2i(x-80,0)),
			"Preserve blocked geographic seam instead of bypassing Rusturf")

func _expect_spawn(cell: Vector2i,dir: Vector2i) -> void:
	_check(manager.get_current_cell()==cell and manager.player.facing==dir,
		"Expected %s facing %s in %s, got %s" % [cell,dir,manager.current_map_id,manager.get_current_cell()])

func _step(dir: Vector2i) -> void:
	var hero := manager.player
	if hero.try_move(dir) and is_instance_valid(hero): hero.advance(1.0)

func _wait(id:StringName) -> void:
	for i in 140:
		if manager.current_map_id==id and not manager.is_transitioning():
			await process_frame
			await process_frame
			return
		await process_frame
	_check(false,"Expected map %s, found %s" % [id,manager.current_map_id])

func _view(script: String,property := "") -> void:
	if not graphical: return
	var view := manager._town_scene
	if view!=null and property!="":
		view=view.get(property) as CanvasLayer
	_check(view!=null and view.get_script().resource_path==SCRIPT+script,"Engine mounted "+script)

func _shot(label: String) -> void:
	if not graphical or folder.is_empty(): return
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(folder.path_join(label+".png"))==OK,"Capture "+label)

func _check(ok: bool,why: String) -> void:
	if not ok and not errors.has(why): errors.append(why)

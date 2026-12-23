extends SceneTree
const StoryTestLauncher = preload("res://tests/story_test_launcher.gd")
## Real chapter route and doors; no mocks of GridActor or any transitions.
const Game := preload("res://scenes/story/startup.tscn")
const Manager := preload("res://scripts/maps/map_manager.gd")
const Maps := preload("res://scripts/maps/map_catalog.gd")
const ROUTE := &"route_104"
const WOODS := &"forest_or_cave"
const CITY := &"rustboro_city"
const PETALBURG := &"petalburg_city"
const CASES := [
	[&"rustboro_gym", Vector2i(27,20), Vector2i(5,18)],
	[&"rustboro_flat_1_1f", Vector2i(13,31), Vector2i(6,6)],
	[&"rustboro_mart", Vector2i(16,46), Vector2i(3,6)],
	[&"rustboro_center", Vector2i(16,39), Vector2i(6,7)],
	[&"rustboro_school", Vector2i(27,35), Vector2i(5,9)],
	[&"rustboro_devon_1f", Vector2i(11,16), Vector2i(5,7)],
	[&"rustboro_house_1", Vector2i(33,20), Vector2i(5,6)],
	[&"rustboro_cutters_house", Vector2i(9,39), Vector2i(5,7)],
	[&"rustboro_house_2", Vector2i(30,29), Vector2i(5,7)],
	[&"rustboro_flat_2_1f", Vector2i(5,52), Vector2i(2,7)],
	[&"rustboro_house_3", Vector2i(26,47), Vector2i(5,7)],
]
const FLOOR_CASES := [
	[&"rustboro_center", Vector2i(1,7), &"rustboro_center_2f", Vector2i(1,7)],
	[&"rustboro_flat_1_1f", Vector2i(2,2), &"rustboro_flat_1_2f", Vector2i(2,2)],
	[&"rustboro_flat_2_1f", Vector2i(3,2), &"rustboro_flat_2_2f", Vector2i(3,2)],
	[&"rustboro_flat_2_2f", Vector2i(1,2), &"rustboro_flat_2_3f", Vector2i(1,2)],
	[&"rustboro_devon_1f", Vector2i(14,2), &"rustboro_devon_2f", Vector2i(14,2)],
	[&"rustboro_devon_2f", Vector2i(2,2), &"rustboro_devon_3f", Vector2i(2,2)],
]
const HOMES_SCRIPT := "res://scenes/story/rustboro_rooms.gd"
const INSTITUTIONS_SCRIPT := "res://scenes/story/rustboro_institutions.gd"
var failures: Array[String] = []
var manager: Node
var graphical := DisplayServer.get_name() != "headless"
var capture := ""

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		capture = OS.get_cmdline_user_args()[0]
	var game := Game.instantiate()
	StoryTestLauncher.prepare(game)
	root.add_child(game)
	StoryTestLauncher.launch_to_story(game)
	manager = game.get_node("EmeraldWorld")
	await _wait(&"starter_town")
	manager.set_physics_process(false)
	if not await manager.open_map_at_cell(PETALBURG,Vector2i(0,12),Vector2i.LEFT):
		_check(false,"Open the chapter from normal Story startup")
	await _cross(Vector2i(0,12),Vector2i.LEFT,ROUTE,Vector2i(39,62))
	_view("res://scenes/story/route_104_view.gd", "linked_route_104")
	await _shot("route-south")
	if not graphical:
		_walk_path(Vector2i(10,39))
	await _along_woods(Vector2i(10,39), Vector2i.UP, Vector2i(16,37), Vector2i.DOWN)
	if not graphical:
		await _along_woods(Vector2i(11,39), Vector2i.UP, Vector2i(17,37), Vector2i.DOWN)
		await _along_woods(Vector2i(32,43), Vector2i.UP, Vector2i(36,37), Vector2i.DOWN)
		await _along_woods(Vector2i(33,43), Vector2i.UP, Vector2i(37,37), Vector2i.DOWN)
		await _along_woods(Vector2i(11,29), Vector2i.DOWN, Vector2i(15,6), Vector2i.UP)
		await _road_door(Vector2i(17,51),&"route_104_briney_house",Vector2i(5,7))
		await _road_door(Vector2i(5,19),&"route_104_flower_shop",Vector2i(2,7))
	# A real pass through the main north exit of the forest.
	manager.player.snap_to_cell(Vector2i(10,39),Vector2i.UP)
	_step(Vector2i.UP)
	await _wait(WOODS)
	if manager.current_map_id == WOODS:
		if graphical or not _walk_path(Vector2i(14,6)):
			manager.player.snap_to_cell(Vector2i(14,6),Vector2i.UP)
		_step(Vector2i.UP)
		await _wait(ROUTE)
		_check(manager.get_current_cell() == Vector2i(10,29),"Forest north exit returns to correct side of route")
	if manager.current_map_id == ROUTE:
		manager.player.snap_to_cell(Vector2i(10,29),Vector2i.UP)
		await _shot("route-north")
	if not graphical and manager.current_map_id == ROUTE:
		_walk_path(Vector2i(15,0))
	await _cross(Vector2i(15,0),Vector2i.UP,CITY,Vector2i(15,59))
	_view("res://scenes/story/rustboro_city.gd","linked_rustboro")
	await _shot("city-gate")
	await _cross(Vector2i(15,59),Vector2i.DOWN,ROUTE,Vector2i(15,0))
	await _cross(Vector2i(16,0),Vector2i.UP,CITY,Vector2i(16,59))
	if graphical:
		for pos in [[Vector2i(21,41),"city-main"],[Vector2i(12,18),"city-devon"],[Vector2i(27,23),"city-gym"],[Vector2i(13,51),"city-south"]]:
			if Manager.is_legal_spawn(manager.current_map_data,pos[0]):
				manager.player.snap_to_cell(pos[0],Vector2i.UP)
				await _shot(pos[1])
	# All door events are driven by actual steps in headless mode. A
	# graphic-mode cycle uses real doors for the standout structures;
	# the other rooms are photographed at their true arrival cells.
	for item in CASES:
		var id: StringName = item[0]
		if graphical and not id in [&"rustboro_gym",&"rustboro_devon_1f",&"rustboro_school"]:
			_check(await manager.open_map_at_cell(id,item[2],Vector2i.UP),"Open %s in 3D" % id)
			_check_room(id)
			await _shot(id)
		else:
			await _city_door(id,item[1],item[2])
	if not graphical:
		await _city_door(&"rustboro_devon_1f",Vector2i(12,16),Vector2i(6,7))
	for item in FLOOR_CASES:
		if graphical:
			_check(await manager.open_map_at_cell(item[2],item[3],Vector2i.UP),"Open upper floor")
			_check_room(item[2])
			await _shot(item[2])
		else:
			await _floor_pair(item[0],item[1],item[2],item[3])
	if graphical:
		for item in [[&"route_104_briney_house",Vector2i(5,7)],[&"route_104_flower_shop",Vector2i(2,7)]]:
			_check(await manager.open_map_at_cell(item[0],item[1],Vector2i.UP),"Open road interior")
			_view("res://scenes/story/route_104_interior.gd")
			await _shot(item[0])
	_audit_warp_data()
	game.queue_free()
	await process_frame
	for msg in failures:
		push_error(msg)
	print("Rustboro chapter: %d failures (%s)." % [failures.size(), DisplayServer.get_name()])
	quit(0 if failures.is_empty() else 1)

func _cross(at: Vector2i, dir: Vector2i, dest: StringName, landing: Vector2i) -> void:
	var hero: Node2D = manager.player
	hero.set_process(false)
	hero.snap_to_cell(at,dir)
	await process_frame
	await process_frame
	var origin := hero.global_position
	var view: CanvasLayer = manager._town_scene
	var camera: Camera3D = view.get("camera") as Camera3D if view != null else null
	var body: Node3D = view.actors.get(hero) if camera != null else null
	var pixel := camera.unproject_position(body.global_position) if body != null else Vector2.ZERO
	_check(hero.try_move(dir), "Take the story road toward " + dest)
	for i in range(1,9):
		hero.advance(2.0 / hero.walk_speed if i < 8 else 1.0)
		await process_frame
		_check(hero.global_position.is_equal_approx(origin + Vector2(dir) * i * 2), "Edge motion is continuous toward " + dest)
		if graphical:
			var now: CanvasLayer = manager._town_scene
			var same: bool = now != null and now == view and now.camera == camera and now.actors.get(hero) == body
			_check(same,"Stage/camera/hero are retained toward " + dest)
			_check(manager._view_hold_layer == null or not manager._view_hold_layer.visible,"No hold frame at edge toward " + dest)
			if same and is_instance_valid(body):
				_check(camera.unproject_position(body.global_position).distance_to(pixel) < .01,"Hero remains camera-anchored toward " + dest)
	_check(manager.current_map_id == dest and manager.get_current_cell() == landing, "Correct edge landing toward " + dest)
	hero.set_process(true)

func _view(path: String, key := "") -> void:
	if not graphical:
		return
	var actor_view: CanvasLayer = manager._town_scene
	if actor_view != null and not key.is_empty():
		actor_view = actor_view.get(key) as CanvasLayer
	_check(actor_view != null and actor_view.get_script().resource_path == path,"Live 3D renderer: " + path)

func _road_door(source:Vector2i, id:StringName, landing:Vector2i) -> void:
	manager.player.snap_to_cell(source,Vector2i.UP)
	_step(Vector2i.UP)
	await _wait(id)
	_check(manager.get_current_cell() == landing, "Road door lands in " + id)
	_view("res://scenes/story/route_104_interior.gd")
	await _shot(id)
	_step(Vector2i.DOWN)
	await _wait(ROUTE)
	_check(manager.get_current_cell() == source, "Road house exit " + id)

func _along_woods(source:Vector2i, dir:Vector2i, landing:Vector2i, back:Vector2i) -> void:
	manager.player.snap_to_cell(source,dir)
	_step(dir)
	await _wait(WOODS)
	if manager.current_map_id != WOODS:
		return
	_check(manager.get_current_cell() == landing,"Correct forest portal landing")
	_view("res://scenes/story/woods_3d_view.gd")
	await _shot("woods")
	_step(back)
	await _wait(ROUTE)
	_check(manager.get_current_cell() == source,"Forest portal returns to same route opening")

func _city_door(id: StringName, porch: Vector2i, landing: Vector2i) -> void:
	if manager.current_map_id != CITY:
		await manager.open_map_at_cell(CITY,porch,Vector2i.UP)
	manager.player.snap_to_cell(porch,Vector2i.UP)
	_step(Vector2i.UP)
	await _wait(id)
	_check(manager.get_current_cell() == landing, "City door lands inside " + id)
	if manager.current_map_id != id:
		return
	_check_room(id)
	await _shot(id)
	if graphical and id == &"rustboro_gym":
		manager.player.snap_to_cell(Vector2i(5,5),Vector2i.UP)
		await _shot("rustboro_gym-inner")
		manager.player.snap_to_cell(landing,Vector2i.DOWN)
	_step(Vector2i.DOWN)
	await _wait(CITY)
	_check(manager.get_current_cell() == porch, "Correct city porch for " + id)

func _floor_pair(a:StringName, source:Vector2i,b:StringName, landing:Vector2i) -> void:
	_check(await manager.open_map_at_cell(a,source,Vector2i.UP),"Open floor " + a)
	_step(Vector2i.UP)
	await _wait(b)
	_check(manager.get_current_cell() == landing,"Correct stair landing " + b)
	_step(Vector2i.UP)
	await _wait(a)
	_check(manager.get_current_cell() == source,"Reciprocal stair landing " + a)

func _check_room(id:StringName) -> void:
	var public_building := id in [&"rustboro_school",&"rustboro_gym",&"rustboro_devon_1f",&"rustboro_devon_2f",&"rustboro_devon_3f"]
	_view(INSTITUTIONS_SCRIPT if public_building else HOMES_SCRIPT)

func _audit_warp_data() -> void:
	var ids: Array[StringName] = [CITY, ROUTE, WOODS, &"route_104_briney_house",&"route_104_flower_shop"]
	for item in CASES:
		if not ids.has(item[0]): ids.append(item[0])
	for item in FLOOR_CASES:
		if not ids.has(item[2]): ids.append(item[2])
	for id in ids:
		var source := Maps.load_map(id)
		for event: Dictionary in source.warp_events:
			var target := Maps.load_map(StringName(event.target_map))
			var landing := Manager.find_warp_spawn(target,StringName(event.target_warp_id))
			_check(not landing.is_empty() and Manager.is_legal_spawn(target,landing.get("cell",Vector2i(-1,-1))),
				"Legal warp landing: %s/%s" % [id,event.id])

# Route between the real portals using GridActor's actual passability;
# scenery is not allowed to introduce a second movement grid.
func _walk_path(target:Vector2i) -> bool:
	var actor: Node = manager.player
	var start: Vector2i = actor.cell
	var source: StringName = manager.current_map_id
	var avoid := {}
	for event: Dictionary in manager.current_map_data.warp_events:
		avoid[Vector2i(event.cell.x,event.cell.y)] = true
	var seen := {start:start}
	var q: Array[Vector2i] = [start]
	var head := 0
	while head < q.size() and not seen.has(target):
		var at := q[head]
		head += 1
		for d: Vector2i in [Vector2i.UP,Vector2i.LEFT,Vector2i.DOWN,Vector2i.RIGHT]:
			var next := at+d
			if not seen.has(next) and not avoid.has(next) and actor.can_enter(at,next):
				seen[next] = at
				q.append(next)
	if not seen.has(target):
		_check(false,"No original walkable path on %s from %s to %s" % [source,start,target])
		return false
	var order: Array[Vector2i] = []
	var at := target
	while at != start:
		order.append(at)
		at = seen[at]
	order.reverse()
	for step: Vector2i in order:
		var dir: Vector2i = step - manager.player.cell
		_step(dir)
		if manager.current_map_id != source or manager.player.cell != step:
			_check(false,"Walk was interrupted on %s at %s" % [source,step])
			return false
	print("Walked ",order.size()," normal steps on ",source)
	return true

func _step(dir:Vector2i) -> void:
	var walker: Node = manager.player
	if walker.try_move(dir) and is_instance_valid(walker):
		walker.advance(1.0)

func _wait(id:StringName) -> void:
	for i in 24:
		if manager.current_map_id == id and not manager.is_transitioning():
			await process_frame
			await process_frame
			return
		await process_frame
	_check(false,"Expected %s, found %s" % [id,manager.current_map_id])

func _shot(name:String) -> void:
	if not graphical or capture.is_empty():
		return
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(capture.path_join(name + ".png")) == OK,"Capture " + name)

func _check(ok:bool, msg:String) -> void:
	if not ok and not failures.has(msg):
		failures.append(msg)

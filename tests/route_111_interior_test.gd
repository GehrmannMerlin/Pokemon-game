extends SceneTree
const StoryTestLauncher = preload("res://tests/story_test_launcher.gd")
## End-to-end: retain source House2 and the actual doors, verify seated
## residents and solid furniture in the real indoor renderer.
const Manager := preload("res://scripts/maps/map_manager.gd")
const Catalog := preload("res://scripts/maps/map_catalog.gd")
const Startup := preload("res://scenes/story/startup.tscn")
const HOUSE := &"route_111_winstrate_house"
const RENDERER := "res://scenes/story/route_111_interior.gd"
const ORIGINAL := "res://assets/maps/emerald/source_maps/Route111_WinstrateFamilysHouse.json"
const SEATS := {Vector2i(7,5):"OBJ_EVENT_GFX_LASS",Vector2i(4,5):"OBJ_EVENT_GFX_MAN_1",
	Vector2i(7,4):"OBJ_EVENT_GFX_POKEFAN_F",Vector2i(4,4):"OBJ_EVENT_GFX_EXPERT_F"}
var errors := 0
var native := DisplayServer.get_name()!="headless"
var manager: MapManager

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	_check(ResourceLoader.exists(RENDERER),"Winstrate house has a model renderer")
	_check(FileAccess.file_exists(ORIGINAL),"Original source layout imported")
	if errors:
		quit(1)
		return
	var house := Catalog.load_map(HOUSE)
	var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ORIGINAL))
	var template := Catalog.load_map(&"oldale_house_2")
	_check(house.get("grid",[])==source.grid and house.get("grid",[])==template.grid,"Authentic House2 grid")
	_check(house.get("tilesets",{})==source.tilesets and house.get("tilesets",{})==template.tilesets,"Source palette")
	_check(house.get("npc_events",[]).size()==4 and house.get("coord_events",[]).is_empty(),"Four residents, no battle trigger")
	var gates: Array = house.get("warp_events",[])
	_check(gates.size()==2 and gates[0].target_map==gates[1].target_map,"Original two doors")
	if errors:
		quit(1)
		return
	var route_id := StringName(gates[0].target_map)
	var route := Catalog.load_map(route_id)
	var outside: Dictionary
	for gate: Dictionary in route.warp_events:
		if gate.target_map==HOUSE: outside=gate; break
	_check(not outside.is_empty(),"Original Route 111 doorway")
	if outside.is_empty(): quit(1); return
	var entry := Vector2i(outside.cell.x,outside.cell.y)
	var approach := Vector2i(outside.arrival_cell.x,outside.arrival_cell.y)
	_check(approach==entry+Vector2i.DOWN,"Original approach")
	var game := Startup.instantiate()
	StoryTestLauncher.prepare(game)
	root.add_child(game)
	StoryTestLauncher.launch_to_story(game)
	manager = game.get_node("EmeraldWorld") as Manager
	_check(await _wait_for(&"starter_town"),"Actual Story startup")
	manager.set_physics_process(false)
	if not await manager.open_map_at_cell(route_id,approach,Vector2i.UP):
		push_error("Could not reach the original door")
		quit(1)
		return
	if native:
		_check(manager._town_scene!=null and manager._town_scene.presents_map(route_id),"Outdoor Route 111 is rendered in 3D before entry")
	await _step(Vector2i.UP)
	_check(await _wait_for(HOUSE),"Walk in original door")
	if manager.current_map_id!=HOUSE: quit(1); return
	_check(manager.get_current_cell()==Vector2i(3,6) and manager.player.facing==Vector2i.UP,"Indoor spawn")
	var model := manager._town_scene
	if not native:
		model=load(RENDERER).new()
		manager.add_child(model)
	_check(model!=null and model.get_script().resource_path==RENDERER,"Correct 3D renderer")
	if model==null: quit(1); return
	await process_frame
	model._process(0)
	_check(model.actors.size()==5,"All four family members and the player")
	for actor: GridActor in model.actors:
		if actor==manager.player:
			_check(model.actors[actor].pose==0,"Player is standing")
			continue
		var npcs: Array = house.npc_events.filter(func(n:Dictionary)->bool:return n.id==String(actor.name))
		_check(SEATS.has(actor.cell) and npcs.size()==1 and npcs[0].graphics_id==SEATS.get(actor.cell),"Exact family seat and original sprite")
		_check(model.actors[actor].visible and model.actors[actor].body.mesh!=null and model.actors[actor].pose==1,"Family sprite visible and seated")
	for label in ["Shell","Cupboard","Kitchen","Dining","DiningChairs"]:
		var part:=model.terrain.get_node_or_null(label) as MeshInstance3D
		_check(part!=null and part.mesh!=null and part.get_aabb().size.y>.1,"Solid fixture: "+label)
	var table:=model.terrain.get_node("Dining") as MeshInstance3D
	_check(table.get_aabb().position.x>5 and table.get_aabb().end.x<7,"Table footprint")
	_check(not manager.player.can_enter(Vector2i(5,6),Vector2i(5,5)),"Table still blocks traversal")
	_check(manager.player.can_enter(Vector2i(3,6),Vector2i(4,6)),"Clear south aisle")
	if native and not OS.get_cmdline_user_args().is_empty():
		for _i in 4: await process_frame
		await RenderingServer.frame_post_draw
		var dest:=OS.get_cmdline_user_args()[0].path_join("winstrate-interior.png")
		_check(root.get_texture().get_image().save_png(dest)==OK,"Real Story screenshot")
	if not native: model.free()
	await _step(Vector2i.DOWN)
	_check(await _wait_for(route_id) and manager.get_current_cell()==approach,"Original return to Route 111")
	if native:
		_check(manager._town_scene!=null and manager._town_scene.presents_map(route_id),"Return to the live 3D route")
	game.queue_free()
	await process_frame
	print("Winstrate house: ",errors," failures")
	quit(1 if errors else 0)

func _step(dir: Vector2i) -> void:
	var actor:=manager.player
	actor.set_process(false)
	actor.try_move(dir)
	if is_instance_valid(actor) and manager.player==actor:
		actor.advance(1.0)
	await process_frame
	if is_instance_valid(actor): actor.set_process(true)

func _wait_for(id: StringName) -> bool:
	for frame in 135:
		if manager.current_map_id==id and not manager.is_transitioning(): return true
		await process_frame
	return false

func _check(ok: bool, label: String) -> void:
	if not ok:
		errors+=1
		push_error(label)

extends SceneTree
## Exercise all seven live data maps and all nine halls in the tall Gym map.
const Manager := preload("res://scripts/maps/map_manager.gd")
const Room := preload("res://scenes/story/petalburg_interior.gd")
const FIXTURES := {
	&"petalburg_house_1": ["Dining","Cupboard","Bookshelf"],
	&"petalburg_wally_house": ["Dining","Cupboard","Kitchen"],
	&"petalburg_house_2": ["Dining","Bed","Bookshelf","Drawers"],
	&"petalburg_center": ["Reception","HealingMachine","Escalator"],
	&"petalburg_center_2f": ["LinkDesks","LinkTerminals","Escalator"],
	&"petalburg_mart": ["Checkout","Stock","Aisle"],
	&"petalburg_gym": [],
}
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var manager := Manager.new()
	root.add_child(manager)
	manager.set_physics_process(false)
	for id in FIXTURES:
		if not await manager.open_map(id,&"validation_spawn"):
			_check(false,"Cannot load " + id)
			continue
		var room := manager._town_scene
		if DisplayServer.get_name() == "headless":
			room = Room.new()
			manager.add_child(room)
		if not is_instance_valid(room) or room.get_script() != Room:
			_check(false,"Missing 3D scene for " + id)
			continue
		room._process(0.0)
		_check(room.actors.has(manager.player),"Player missing in " + id)
		if id == &"petalburg_gym":
			_check_gym(room,manager)
		else:
			for fixture in FIXTURES[id] + ["Shell"]:
				_mesh(room.terrain,fixture)
			if id == &"petalburg_house_2":
				_check(room.seats.size()==2 and room.seats.has(Vector2i(9,3)) and room.seats.has(Vector2i(7,5)),"Bedroom chairs")
		if DisplayServer.get_name() == "headless":
			manager.remove_child(room)
			room.free()
			if id == &"petalburg_gym":
				await _walk_gym_doors(manager)
		print("Checked ",id)
	manager.queue_free()
	await process_frame
	quit(1 if failures else 0)

func _check_gym(room: CanvasLayer,manager: Node2D) -> void:
	var doors := 0
	for hall in 9:
		var z := hall * 13
		manager.player.snap_to_cell(Vector2i(4,z+5),Vector2i.UP)
		room._process(0.0)
		_check(room.art.get_height()>=112*16,"Gym art clipped")
		_check(absf((room.camera.position-room.camera.basis.z*room.camera.position.y/room.camera.basis.z.y).z-(z+4.0))<1,"Camera on wrong hall")
		_mesh(room.terrain,"Shell")
		if hall==0:
			_mesh(room.terrain,"Dais")
			_mesh(room.terrain,"Clerestory")
			_check(is_zero_approx(room.actors[manager.player].position.y),"Dojo floor contact")
			manager.player.snap_to_cell(Vector2i(4,3),Vector2i.UP)
			room._process(0.0)
			_check(room.actors[manager.player].position.y>.35,"Dais support")
		elif hall==8:
			_mesh(room.terrain,"FlowerAlcove")
			_mesh(room.terrain,"Statue1")
			_mesh(room.terrain,"Statue7")
		else:
			_mesh(room.terrain,"Tatami",.025)
		for warp in manager.current_map_data.warp_events:
			if int(warp.cell.y)!=z+1: continue
			_mesh(room.terrain,"Door"+str(int(warp.cell.x)))
			doors += 1
		for actor in room.actors:
			if room.actors[actor].visible:
				_check(actor.cell.y>=z and actor.cell.y<z+8,"NPC leaked from adjacent room")
	_check(doors==12,"Expected twelve Gym doors")

# The north doors are blocked interaction tiles, the south exits are
# walkable triggers. Exercise both paths via GridActor and MapEvents.
func _walk_gym_doors(manager: Node2D) -> void:
	var data: Dictionary = manager.current_map_data
	var used := 0
	for warp: Dictionary in data.warp_events:
		if warp.target_map != "petalburg_gym": continue
		var cell := Vector2i(int(warp.cell.x),int(warp.cell.y))
		var dir := Vector2i.UP if cell.y%13==1 else Vector2i.DOWN
		var expected := Manager.find_warp_spawn(data,StringName(warp.target_warp_id))
		var actor: Node2D = manager.player
		actor.snap_to_cell(cell-dir,dir)
		if actor.try_move(dir) and is_instance_valid(actor):
			actor.advance(1.0)
		await process_frame
		_check(manager.current_map_id == &"petalburg_gym" and manager.get_current_cell() == expected.get("cell"),
			"Unreachable Gym doorway at " + str(cell))
		used += 1
	_check(used==36,"Expected twelve entrances and 24 return triggers")
	print("Tested ",used," Gym transitions")

func _mesh(root_node: Node3D,label: String,min_height := .35) -> void:
	var mesh := root_node.get_node_or_null(label) as MeshInstance3D
	if not is_instance_valid(mesh) or mesh.mesh == null:
		_check(false,"Missing fixture " + label)
		return
	var bounds := mesh.get_aabb()
	_check(bounds.size.x>.3 and bounds.size.y>min_height and bounds.size.z>.2,"Flat " + label)
	_check(bounds.position.y>-.55 and bounds.end.y<3.6,"Height " + label)

func _check(ok: bool,msg: String) -> void:
	if not ok:
		failures += 1
		push_error(msg)

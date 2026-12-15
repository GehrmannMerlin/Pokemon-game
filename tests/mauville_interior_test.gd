extends SceneTree

const Manager := preload("res://scripts/maps/map_manager.gd")
const RENDERER := "res://scenes/story/mauville_interior.gd"
const ROOMS := {
	&"mauville_center": ["Reception","Escalator","HealingMachine"],
	&"mauville_center_2f": ["LinkDesks","Escalator","LinkTerminals"],
	&"mauville_house_1": ["Kitchen","Cupboard","Dining"],
	&"mauville_house_2": ["Bookshelf","Cupboard","Dining"],
	&"mauville_mart": ["Checkout","Stock","Aisle"],
	&"mauville_bike_shop": ["SalesCounter","Workbenches","BikeBanks","Partition"],
	&"mauville_game_corner": ["PrizeCounter","SlotBankA","SlotBankB","Roulette1","Roulette2","SlotStools"],
	&"mauville_gym": ["Pylons","ElectricArcs","Switches","LeaderDais","EntryStatue3","EntryStatue6"],
}

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if not ResourceLoader.exists(RENDERER):
		_check(false,"Mauville's 3D renderer is missing")
		quit(1)
		return
	var script := load(RENDERER) as Script
	var manager := Manager.new()
	root.add_child(manager)
	manager.set_physics_process(false)
	for id in ROOMS:
		if not await manager.open_map(id,&"validation_spawn"):
			_check(false,"Cannot load "+id)
			continue
		var room: CanvasLayer = manager._town_scene
		if DisplayServer.get_name() == "headless":
			room = script.new()
			manager.add_child(room)
		if not is_instance_valid(room) or room.get_script() != script:
			_check(false,"3D scene inactive in "+id)
			continue
		room._process(0.0)
		_check(room.actors.has(manager.player),"Missing visible player in "+id)
		_check(room.art.get_height() >= int(manager.current_map_data.height)*16,"Atlas height: "+id)
		for fixture in ROOMS[id] + ["Shell"]:
			var mesh: MeshInstance3D = room.terrain.get_node_or_null(fixture)
			_check(mesh != null and mesh.mesh != null,"Missing "+id+"/"+fixture)
			if mesh != null:
				var bounds := mesh.get_aabb()
				_check(bounds.size.x>.18 and bounds.size.z>.04 and bounds.size.y>.12,"Flat geometry: "+fixture)
		if id==&"mauville_gym":
			_check(room.terrain.get_node("ElectricArcs").mesh.surface_get_array_len(0)>=120,"Four original electrical arc assemblies")
			manager.player.snap_to_cell(Vector2i(4,2),Vector2i.UP)
			room._process(0)
			_check(room.actors[manager.player].position.y>.15,"Hero rests on leader dais")
		if id==&"mauville_game_corner":
			_check(room.seats.size()==16,"Sixteen original slot seats")
			manager.player.snap_to_cell(Vector2i(1,8),Vector2i.RIGHT)
			room._process(0)
			_check(room.actors[manager.player].pose==1,"Seated player pose")
		if DisplayServer.get_name() == "headless":
			manager.remove_child(room)
			room.free()
		print("Checked ",id)
	manager.queue_free()
	await process_frame
	quit(1 if failures else 0)

func _check(ok: bool,message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

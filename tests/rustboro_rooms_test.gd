extends SceneTree
## The residential, shop and clinic maps use real DataMap composites and actors.
const Manager := preload("res://scripts/maps/map_manager.gd")
const SCENE := "res://scenes/story/rustboro_rooms.gd"
const FIXTURES := {
	&"rustboro_mart": ["Checkout","Stock","Aisle","WallRack"],
	&"rustboro_center": ["Reception","HealingMachine","WaitingTable","Escalator"],
	&"rustboro_center_2f": ["LinkDesks","LinkTerminals","Escalator","Seats"],
	&"rustboro_house_1": ["Media","LongTable","Sofa","Rug"],
	&"rustboro_house_2": ["Media","Cupboard","Bookcase","Dining","Rug"],
	&"rustboro_house_3": ["Media","Cupboard","Bookcase","Dining","Rug"],
	&"rustboro_cutters_house": ["Bookcase","Cupboard","Kitchen","PlankTable","Rug"],
	&"rustboro_flat_1_1f": ["Kitchen","Dining","TeaTable","Rug","StairsUp"],
	&"rustboro_flat_1_2f": ["Bed","LongTable","Sofa","Rug","StairsDown"],
	&"rustboro_flat_2_1f": ["StairsUp","Kitchen","PlankTable","Divider","Partition"],
	&"rustboro_flat_2_2f": ["StairsUp","StairsDown","Cupboard","Dining","Divider","Partition"],
	&"rustboro_flat_2_3f": ["StairsDown","Rug","Bookcase","Sofa","Divider","Partition"],
}
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if not ResourceLoader.exists(SCENE):
		push_error("Missing Rustboro room renderer")
		quit(1)
		return
	var renderer := load(SCENE) as Script
	var manager := Manager.new()
	root.add_child(manager)
	manager.set_physics_process(false)
	var stair_count := 0
	for id in FIXTURES:
		if not await manager.open_map(id,&"validation_spawn"):
			_check(false,"Map failed: " + id)
			continue
		var room := manager._town_scene
		if DisplayServer.get_name() == "headless":
			room = renderer.new()
			manager.add_child(room)
		if not is_instance_valid(room) or room.get_script() != renderer:
			_check(false,"Renderer missing: " + id)
			continue
		room._process(0)
		_check(room.actors.has(manager.player),"Player missing: " + id)
		for key in FIXTURES[id]+["Shell"]:
			var part := room.terrain.get_node_or_null(key) as MeshInstance3D
			if not part or not part.mesh:
				_check(false,"Missing %s in %s"%[key,id])
				continue
			var size := part.get_aabb().size
			_check(size.x>.3 and size.z>.2 and size.y>(.01 if key=="Rug" else .34),"Flat %s in %s"%[key,id])
		if not room.clinic and not room.shop:
			_check_furnishings(room,manager)
		if DisplayServer.get_name() == "headless":
			room.free()
			for warp in manager.current_map_data.warp_events:
				if not String(warp.target_map).begins_with("rustboro_flat_"): continue
				if manager.current_map_id != id:
					await manager.open_map(id,&"validation_spawn")
				var cell := Vector2i(int(warp.cell.x),int(warp.cell.y))
				var actor := manager.player
				actor.snap_to_cell(cell+Vector2i.DOWN,Vector2i.UP)
				if actor.try_move(Vector2i.UP) and is_instance_valid(actor):
					actor.advance(1.0)
				await process_frame
				var destination := Manager.find_warp_spawn(manager.current_map_data,StringName(warp.target_warp_id))
				_check(manager.current_map_id == StringName(warp.target_map) and manager.player.cell == destination.get("cell"),"Stair failed: %s at %s"%[id,cell])
				stair_count += 1
		print("Checked ",id)
	if DisplayServer.get_name() == "headless":
		_check(stair_count==6,"Expected all six stair directions")
		print("Stair transitions: ",stair_count)
	manager.queue_free()
	await process_frame
	quit(1 if failures else 0)

func _check_furnishings(room: CanvasLayer,manager: Node2D) -> void:
	var data: Dictionary = manager.current_map_data
	for z in int(data.height):
		for x in int(data.width):
			var tile := int(data.grid[z][x].metatile_id)
			var is_chair := tile in [0x344,0x345,0x2e1,0x2e2]
			_check(room.seats.has(Vector2i(x,z))==is_chair,"Seat mismatch in %s at %s"%[data.id,Vector2i(x,z)])
			if tile==0x34c:
				var mat := room.terrain.get_node_or_null("ExitMat") as MeshInstance3D
				_check(mat != null and mat.get_aabb().position.is_equal_approx(Vector3(x,.012,z)),"Exit mat shifted: "+data.id)
	if not String(data.id).ends_with("_1f") and String(data.id).begins_with("rustboro_flat_"):
		_check(not room.terrain.has_node("ExitMat"),"False upstairs exit")
	if String(data.id).begins_with("rustboro_flat_2"):
		var partition := room.terrain.get_node("Partition") as MeshInstance3D
		for z in [5,8]:
			manager.player.snap_to_cell(Vector2i(9,z),Vector2i.UP)
			room._process(0)
			_check((partition.material_override == room.faded)==(z==5),"Partition visibility: "+data.id)
	if data.id=="rustboro_flat_1_2f":
		var child := room.terrain.get_node_or_null("BedResident") as Node3D
		_check(child != null and child.position.y>.45 and child.body.mesh!=null,"Resident missing from bed")
		# Verify the original event on the bed without claiming that its
		# surrounding doll cells are normally walkable.
		manager.player.snap_to_cell(Vector2i(9,4),Vector2i.DOWN)
		var events := MapEvents.new()
		events.configure(data,manager.player)
		var seen := []
		events.dialogue_requested.connect(func(id: StringName,_text: String): seen.append(id))
		_check(events.interact() and seen==[&"npc_1"],"Bed event lost")
		events.free()
	for actor in room.actors:
		_check(room.actors[actor].body.mesh!=null,"Invisible %s in %s"%[actor.name,data.id])

func _check(ok: bool,msg: String) -> void:
	if not ok:
		failures += 1
		push_error(msg)

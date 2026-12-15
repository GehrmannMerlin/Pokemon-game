extends SceneTree
## Validate original Verdanturf room layouts with their live map actor data.
const Manager := preload("res://scripts/maps/map_manager.gd")
const PATH := "res://scenes/story/verdanturf_rooms.gd"
const ROOMS := {
	&"verdanturf_center": ["Reception", "HealingMachine", "Escalator"],
	&"verdanturf_center_2f": ["LinkDesks", "LinkTerminals", "Escalator"],
	&"verdanturf_mart": ["Checkout", "Stock", "Aisle"],
	&"verdanturf_house": ["Cupboard", "Bookshelf", "Dining", "DiningChairs"],
	&"verdanturf_friendship_house": ["Cupboard", "Kitchen", "Dining", "DiningChairs"],
	&"verdanturf_wanda_house": ["Kitchen", "BedroomDoorway", "WandasBed", "Bookshelf", "FamilyDining", "Rug", "ExitMat"],
	&"verdanturf_battle_tent_lobby": ["ArchWest", "ArchEast", "HallDoor", "DeskWest", "DeskEast", "Notice", "PC", "ExitMat"],
}
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if not ResourceLoader.exists(PATH):
		push_error("Verdanturf's indoor renderer is missing")
		quit(1)
		return
	var script := load(PATH) as Script
	if script == null or not script.can_instantiate():
		quit(1)
		return
	var manager := Manager.new()
	root.add_child(manager)
	manager.set_physics_process(false)
	var headless := DisplayServer.get_name()=="headless"
	for id in ROOMS:
		if not await manager.open_map(id,&"validation_spawn"):
			_check(false,"Couldn't load " + id)
			continue
		var room := manager._town_scene
		if headless:
			room = script.new()
			manager.add_child(room)
		if room == null or room.get_script()!=script:
			_check(false,"Verdanturf renderer not active: " + id)
			continue
		room._process(0)
		_check(room.actors.has(manager.player),"Missing player: " + id)
		for actor in room.actors:
			_check(room.actors[actor].body.mesh!=null,"Invisible source occupant: " + id + " " + actor.name)
		for fixture in ROOMS[id]+["Shell"]:
			var part := room.terrain.get_node_or_null(fixture) as MeshInstance3D
			if part==null or part.mesh==null:
				_check(false,"Missing %s in %s"%[fixture,id])
				continue
			var bounds := part.get_aabb()
			var height := .009 if fixture=="Rug" or fixture=="ExitMat" else .25
			_check(bounds.size.x>.18 and bounds.size.y>height and bounds.size.z>.04,
				"Flat %s in %s: %s"%[fixture,id,bounds])
		if id==&"verdanturf_house":
			_check(room.seats.size()==2 and room.seats.has(Vector2i(4,4)),"Lost Oldale house 1 layout")
		elif id==&"verdanturf_friendship_house":
			_check(room.seats.size()==4 and room.seats.has(Vector2i(7,5)),"Lost Oldale house 2 layout")
		elif id==&"verdanturf_wanda_house":
			_check(room.seats.size()==5 and room.seats.has(Vector2i(16,5)),"Changed Wanda's source chair cells")
			var gate := room.terrain.get_node_or_null("BedroomDoorway") as MeshInstance3D
			_check(gate != null and gate.get_aabb().position.x>12 and gate.get_aabb().end.z<=6.1,"Bedroom wall changed its tile footprint")
			_check(manager.player.can_enter(Vector2i(11,6),Vector2i(12,6)),"Blocked actual bedroom passage")
			_check(not manager.player.can_enter(Vector2i(11,5),Vector2i(12,5)),"Walk through bedroom wall")
			var bed := room.terrain.get_node_or_null("WandasBed") as MeshInstance3D
			_check(bed!=null and bed.get_aabb().get_center().x>15.0,"Wrong room for Wanda's bed")
		elif id==&"verdanturf_battle_tent_lobby":
			var dest: Array = manager.current_map_data.warp_events
			_check(dest.size()==2 and dest[0].target_map=="verdanturf_town" and dest[1].target_map=="verdanturf_town","Lobby gained fictitious story progression")
			_check(manager.player.can_enter(Vector2i(6,7),Vector2i(6,6)),"Can't reach lobby aisle")
			_check(not manager.player.can_enter(Vector2i(3,6),Vector2i(3,5)),"Walk through lobby counter")
			var left := room.terrain.get_node("DeskWest") as MeshInstance3D
			var right := room.terrain.get_node("DeskEast") as MeshInstance3D
			_check(left.get_aabb().end.x<=6 and right.get_aabb().position.x>=7,"Lobby aisle blocked in 3D")
		if headless: room.free()
		print("Checked ",id)
	manager.queue_free()
	await process_frame
	quit(1 if failures else 0)

func _check(ok:bool,message:String) -> void:
	if not ok:
		failures+=1
		push_error(message)

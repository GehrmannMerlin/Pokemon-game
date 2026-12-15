extends SceneTree
## Checks the actual room geometry even on the headless server, where
## MapManager normally skips the 3D renderer.
const Manager := preload("res://scripts/maps/map_manager.gd")
const Room := preload("res://scenes/story/oldale_interior.gd")
const FIXTURES := {
	&"oldale_house_1": ["Dining", "Cupboard", "Bookshelf"],
	&"oldale_house_2": ["Dining", "Cupboard", "Kitchen"],
	&"center": ["Reception", "HealingMachine", "Escalator", "WaitingTable"],
	&"oldale_center_2f": ["LinkDesks", "Escalator", "LinkTerminals"],
	&"mart": ["Checkout", "Stock", "Aisle"],
}

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var manager := Manager.new()
	root.add_child(manager)
	manager.set_physics_process(false)
	for id in FIXTURES:
		if not await manager.open_map(id, &"validation_spawn"):
			_check(false, "Open " + id)
			continue
		var room := manager._town_scene
		if DisplayServer.get_name() == "headless":
			room = Room.new()
			manager.add_child(room)
		if not is_instance_valid(room) or room.get_script() != Room:
			_check(false, "Missing 3D interior for " + id)
			continue
		room._process(0.0)
		_check(room.actors.has(manager.player), "Player mesh in " + id)
		for fixture in FIXTURES[id] + ["Shell"]:
			var mesh := room.terrain.get_node_or_null(fixture) as MeshInstance3D
			if mesh == null or mesh.mesh == null:
				_check(false, "Missing " + id + "/" + fixture)
				continue
			var bounds := mesh.get_aabb()
			_check(bounds.size.x > .3 and bounds.size.y > .35 and bounds.size.z > .3, "Flat " + id + "/" + fixture)
			_check(bounds.position.y > -.55 and bounds.end.y < 3.6, "Height " + id + "/" + fixture)
		if DisplayServer.get_name() == "headless":
			manager.remove_child(room)
			room.free()
		print("Checked ", id)
	manager.queue_free()
	await process_frame
	quit(1 if failures else 0)

func _check(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		push_error(msg)

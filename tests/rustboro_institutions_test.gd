extends SceneTree
## Exercise the five authored room layouts, seats, stepped walkable areas,
## stairs and interaction fixtures against their actual MapManager maps.
const Manager := preload("res://scripts/maps/map_manager.gd")
const Room := preload("res://scenes/story/rustboro_institutions.gd")
const FIXTURES := {
	&"rustboro_gym": ["Shell","GymWall","Dais","Maze","Statue2","Statue8"],
	&"rustboro_school": ["Shell","Blackboard","Windows","Lectern","Chairs"],
	&"rustboro_devon_1f": ["Shell","Stairs14","Reception","Showcase3","Showcase8"],
	&"rustboro_devon_2f": ["Shell","Stairs14","Stairs2","Blueprint","Stools","Bins"],
	&"rustboro_devon_3f": ["Shell","Stairs2","Showcase5","Showcase7","Sofas","Conference","SideTable"]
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
			_check(false,"Map could not open: " + id)
			continue
		var room := manager._town_scene
		var manual := DisplayServer.get_name() == "headless"
		if manual:
			room = Room.new()
			manager.add_child(room)
		if not is_instance_valid(room) or room.get_script() != Room:
			_check(false,"Renderer missing: " + id)
			continue
		room._process(0.0)
		_check(room.actors.has(manager.player),"Player missing: " + id)
		_check(room.art.get_width()>=room.w*16 and room.art.get_height()>=room.rows*16,"Clipped atlas: " + id)
		_check(room.material.texture_filter==BaseMaterial3D.TEXTURE_FILTER_NEAREST,"Lost source pixel edges")
		for actor in room.town.entities.get_children():
			if actor.get_node_or_null("ActorSprite") != null:
				_check(room.actors.has(actor),"Missing map actor in " + id)
		for label in FIXTURES[id]:
			_mesh(room.terrain,label)
		for cell in room.seats:
			_check(not manager.current_map_data.grid[cell.y][cell.x].collision_blocked,"Blocked seat: " + str(cell))
		match id:
			&"rustboro_gym":
				_gym(room,manager)
			&"rustboro_school":
				for col in [1,3,8,10]:
					for row in [5,7,9]:
						_mesh(room.terrain,"Desk%d_%d" % [col,row])
						_check(room.seats.has(Vector2i(col,row+1)),"Missing chair")
				_check(room.seats.size()==12,"Expected 12 school seats")
				_check(room.terrain.get_node("Desk3_5").get_aabb().end.y > room.terrain.get_node("Desk1_5").get_aabb().end.y+.04,
					"Notebook absent at the interactive desk")
			&"rustboro_devon_2f":
				for col in [6,10,14]:
					for row in [4,7]:
						_mesh(room.terrain,"PC%d_%d" % [col,row],1.34)
						_check(room.seats.has(Vector2i(col,row+1)),"Missing computer stool")
				_check(room.seats.size()==9,"Expected 9 research stools")
			&"rustboro_devon_3f":
				_check(room.seats.size()==5,"Expected 5 lounge seats")
		if room.seats.size()>0:
			manager.player.snap_to_cell(room.seats.keys()[0],Vector2i.UP)
			room._process(0.0)
			_check(room.actors[manager.player].pose==1,"Seat not usable in " + id)
		for warp in manager.current_map_data.warp_events:
			if int(warp.cell.y)!=1: continue
			var x := int(warp.cell.x)
			var stairs := room.terrain.get_node("Stairs"+str(x)) as MeshInstance3D
			var box := stairs.get_aabb()
			_check(absf(box.get_center().x-x-.5)<.05,"Landing misaligned")
			var down := int(String(warp.target_map).right(2).left(1)) < int(String(id).right(2).left(1))
			_check(box.position.y<-.4 if down else box.position.y>-.1,"Wrong stair direction")
			manager.player.snap_to_cell(Vector2i(x,1),Vector2i.UP)
			room._process(0.0)
			var lift: float = room.actors[manager.player].position.y
			_check(lift<-.1 if down else lift>.1,"Player not supported by stairs")
		print("Checked ",id," with ",room.terrain.get_child_count()," meshes and ",room.seats.size()," seats")
		if manual:
			manager.remove_child(room)
			room.free()
	manager.queue_free()
	await process_frame
	print("Rustboro public interiors: ",failures," failures (",DisplayServer.get_name(),").")
	quit(1 if failures else 0)

func _gym(room: CanvasLayer,manager: Node2D) -> void:
	# Walkable lanes must not contain raised wall tops. Every non-walkable
	# cell in the maze must contain a section with real height.
	var maze := room.terrain.get_node("Maze") as MeshInstance3D
	var tops := {}
	for p: Vector3 in maze.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if p.y>.75:
			tops[Vector2i(floori(p.x),floori(p.z))] = true
	for z in range(6,16):
		for x in 11:
			_check(tops.has(Vector2i(x,z)) == manager.current_map_data.grid[z][x].collision_blocked,
				"Gym wall misaligned at " + str(Vector2i(x,z)))
	manager.player.snap_to_cell(Vector2i(5,3),Vector2i.UP)
	room._process(0)
	_check(room.actors[manager.player].position.y>.3,"Player not supported by dais")
	var view_z: float = room.camera.position.z
	manager.player.snap_to_cell(Vector2i(5,18),Vector2i.UP)
	room._process(0)
	_check(room.camera.position.z>view_z+6,"Camera does not track long hall")
	_check(is_zero_approx(room.actors[manager.player].position.y),"Actor floating above floor")

func _mesh(node: Node3D,label: String,minimum := .35) -> void:
	var model := node.get_node_or_null(label) as MeshInstance3D
	if not is_instance_valid(model) or model.mesh == null:
		_check(false,"Missing mesh: " + label)
		return
	var bounds := model.get_aabb()
	_check(bounds.size.x>.3 and bounds.size.y>minimum and bounds.size.z>.2,"Flat fixture: " + label)
	_check(bounds.position.y>-.9 and bounds.end.y<3.65,"Height: " + label)

func _check(ok: bool,message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

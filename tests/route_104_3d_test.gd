extends SceneTree
## Exercise the authored warps, not custom showcase scenes. Physics belongs
## exclusively to GridActor; the 3D overlays must not add another collider.
const Manager := preload("res://scripts/maps/map_manager.gd")
const MAPS := {
	&"route_104": ["route_104_view", &"from_woods", 126, 147],
	&"forest_or_cave": ["woods_3d_view", &"forest_arrival", 325, 316],
	&"route_104_briney_house": ["route_104_interior", &"validation_spawn", 0, 0],
	&"route_104_flower_shop": ["route_104_interior", &"validation_spawn", 0, 0]
}
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	for id: StringName in MAPS:
		var manager := Manager.new()
		root.add_child(manager)
		if not await manager.open_map(id, MAPS[id][1]):
			_check(false,"Cannot load " + id)
			manager.free()
			continue
		manager.set_physics_process(false)
		var path: String = "res://scenes/story/%s.gd" % MAPS[id][0]
		var view := manager._town_scene
		if DisplayServer.get_name()=="headless" and ResourceLoader.exists(path):
			view = load(path).new()
			manager.add_child(view)
		elif view != null and id == &"route_104" and view.town != manager.current_map_view:
			for child in view.get_children():
				if child is CanvasLayer and child.town == manager.current_map_view:
					view = child
					break
		if view == null or view.get_script().resource_path != path:
			_check(false,"Missing 3D view " + id)
			manager.free()
			continue
		_check(view.terrain.find_children("*","CollisionObject3D").is_empty(),"No duplicate physics")
		if MAPS[id][2] > 0:
			_check(view.grass_cells.size() == MAPS[id][2], "Grass count " + id)
			var count := 0
			for cell: Vector2i in view.trees:
				if Rect2i(0,0,view.map_width,view.map_height).has_point(cell):
					count += 1
			_check(count == MAPS[id][3], "Paired tree count %d for %s" % [count,id])
			_height(view,"Ledges",.4)
			_height(view,"BoundaryRails",.45)
			for event: Dictionary in view.town.map_data.warp_events:
				var cell := Vector2i(event.cell.x,event.cell.y)
				if event.target_map in ["forest_or_cave","route_104"]:
					_check(view.clearings.has(cell) and not view.shadows.has(cell),"Clear forest passage at " + str(cell))
			if id == &"route_104":
				_route(view,manager)
				_check(view.shadows.get(Vector2i(38,0)) == Vector2i(38,-1) and
					view.shadows.get(Vector2i(39,0)) == Vector2i(38,-1),
					"Both lower tiles continue the single tree at Rustboro's southern edge")
			else:
				for x in [12,16]:
					var split := Vector2i(x,-1)
					_check(view.trees.count(split) == 1 and not view.trees.has(Vector2i(x,-2)) and
						view.shadows.get(Vector2i(x,0)) == split and view.shadows.get(Vector2i(x+1,0)) == split,
						"North woods apron aligns with the visible trunk pair at x=%d" % x)
				for x in [14,15]:
					for y in range(-2,6):
						_check(not view.shadows.has(Vector2i(x,y)), "Keep the northern passage free of trees")
		else:
			_height(view,"Shell",2)
			if id == &"route_104_briney_house":
				for mesh in ["Portholes","Cabinets","Dining","Jars","Cushion"]:
					_height(view,mesh,.2)
				_check(view.seats.has(Vector2i(9,5)), "Tatami seat")
			else:
				for mesh in ["Checkout","FlowerStands","Bouquets","SeedShelf","Vases"]:
					_height(view,mesh,.4)
				_check(view.seats.size()==3, "Shop stools")
		manager.queue_free()
		await process_frame
	print("Route 104, Woods, cabin and flower shop: %d failures." % failures)
	quit(1 if failures else 0)

func _route(view: CanvasLayer, manager: Node2D) -> void:
	for anchor: Vector2i in view.trees:
		_check(anchor.y>=0 and (anchor.x<40 or anchor.y<30), "Open town connections")
	_height(view,"route_104_briney_house",3)
	_height(view,"route_104_flower_shop",3)
	_height(view,"Bridge",.2)
	_height(view,"Pier",.6)
	_height(view,"Cliffs",.55)
	_height(view,"Reefs",1)
	_height(view,"Bluffs",1.9)
	for name in ["Pond","Ocean"]:
		var water := view.terrain.get_node_or_null(name) as MeshInstance3D
		_check(water != null and water.material_override is ShaderMaterial, "Ripples " + name)
	for cell in [Vector2i(24,14), Vector2i(27,16), Vector2i(31,20), Vector2i(13,51), Vector2i(16,54), Vector2i(16,55), Vector2i(28,71)]:
		manager.player.snap_to_cell(cell,Vector2i.DOWN)
		view._sync_terrain(Vector2(cell)+Vector2(.5,.5)+Vector2(view.terrain.position.x,view.terrain.position.z))
		var y: float = view.actors[manager.player].position.y
		_check(y < -.45 if cell.y>=55 else y < -.1 if cell.y==54 else absf(y)<.02,"Foot contact " + str(cell))
	_check(manager.player.can_enter(Vector2i(29,51), Vector2i(28,51)) and
		not manager.player.can_enter(Vector2i(27,51),Vector2i(28,51)), "One-way west ledge")

func _height(view: CanvasLayer, label: String, minimum: float) -> void:
	var mesh := view.terrain.get_node_or_null(label) as MeshInstance3D
	_check(mesh != null and mesh.mesh.get_aabb().size.y >= minimum,"Geometry: " + label)

func _check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		push_error(reason)

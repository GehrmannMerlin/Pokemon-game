extends SceneTree

const Manager := preload("res://scripts/maps/map_manager.gd")
const CASES := {
	&"route_116": ["route_116_view", ["Terraces","Stairways","Mouth47","Mouth65","RestHouse"]],
	&"rusturf_tunnel": ["rusturf_view", ["CavernFloor","CavernWalls","CavernStairs","Exit4","Exit18","Exit29","CavernRocks"]],
	&"route_116_rest_house": ["route_116_interior", ["Shell","Portholes","Cabinets","LeftDining","RightDining","Cushions"]],
}
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	for id: StringName in CASES:
		var manager := Manager.new()
		root.add_child(manager)
		if not await manager.open_map(id,&"validation_spawn"):
			_check(false,"Cannot load "+id)
			manager.queue_free()
			continue
		manager.set_physics_process(false)
		var path: String = "res://scenes/story/%s.gd" % CASES[id][0]
		var view := manager._town_scene
		if DisplayServer.get_name()=="headless" and ResourceLoader.exists(path):
			var script := load(path) as Script
			if script!=null and script.can_instantiate():
				view = script.new()
				manager.add_child(view)
		elif view != null and id==&"route_116" and view.town != manager.current_map_view:
			for child in view.get_children():
				if child is CanvasLayer and child.get("town")==manager.current_map_view:
					view = child
					break
		_check(is_instance_valid(view) and view.get_script().resource_path==path,"3D renderer for "+id)
		if not is_instance_valid(view) or view.get_script().resource_path!=path:
			manager.queue_free()
			continue
		for label in CASES[id][1]:
			var node: Node3D = view.terrain.get_node_or_null(label)
			_check(node!=null and node.get_child_count()>0 or node is MeshInstance3D and node.mesh.get_surface_count()>0,
				"Real geometry for %s on %s" % [label,id])
		_check(view.terrain.find_children("*","CollisionObject3D",true,false).is_empty(),"Existing map data owns collision")
		match id:
			&"route_116":
				_check(view.grass_cells.size()==138,"All 138 high grass cells")
				_check(view.terrain.get_node("Terraces").mesh.get_aabb().size.y>2.7,"Layered rock mass, not flat backdrop")
				var mountain: AABB = view.terrain.get_node("Terraces").mesh.get_aabb()
				_check(mountain.position.x>=0,"No mountain in Rustboro")
				for pairs in [[Vector2i(51,12),0.0],[Vector2i(52,11),.34],[Vector2i(52,10),.68],[Vector2i(53,7),1.36]]:
					var cell: Vector2i = pairs[0]
					manager.player.snap_to_cell(cell,Vector2i.UP)
					view._sync_terrain(Vector2(cell)+Vector2(.5,.5))
					_check(absf(view.actors[manager.player].position.y-float(pairs[1]))<.051,"Player foot height on Route 116 %s" % cell)
			&"rusturf_tunnel":
				_check(view.terrain.get_node("CavernWalls").mesh.get_aabb().size.y>1.2,"Volumetric tunnel walls")
				_check(view.town.map_data.warp_events.size()==3,"Exactly three source exits")
				_check(view.terrain.get_node("CavernWalls").material_override is ShaderMaterial,"Player-sensitive overhang shader")
			&"route_116_rest_house":
				_check(view.seats.size()==5,"Five source cushions")
		manager.queue_free()
		await process_frame
	print("Route 116, Rusturf Tunnel and rest house: %d failures." % failures)
	quit(1 if failures else 0)

func _check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		push_error(reason)


extends SceneTree
## Both routes use DataMap cells as their visual footprints. A real map load,
## rather than a mock grid, catches lost east-bank and tree/grass composites.
const Manager := preload("res://scripts/maps/map_manager.gd")
const Route := preload("res://scenes/story/early_route.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	for id: StringName in [&"route_102", &"route_103"]:
		var manager := Manager.new()
		root.add_child(manager)
		if not await manager.open_map(id, &"from_oldale"):
			push_error("Failed to load %s" % id)
			quit(1)
			return
		manager.set_physics_process(false)
		var view: Route
		if manager._town_scene != null:
			for child in manager._town_scene.get_children():
				if child is Route and child.town == manager.current_map_view:
					view = child
		elif DisplayServer.get_name() == "headless":
			view = Route.new()
			manager.add_child(view)
		if view == null:
			push_error("No 3D renderer for %s" % id)
			quit(1)
			return
		var pond := id == &"route_102"
		var water := view.terrain.get_node_or_null("RouteWater") as MeshInstance3D
		_check(water != null and water.material_override is ShaderMaterial, "Animated water")
		if water != null:
			var table := water.mesh.surface_get_arrays(0)
			var vertices: PackedVector3Array = table[Mesh.ARRAY_VERTEX]
			var grid := Rect2i(0, 0, view.map_width, view.map_height)
			var wet_count := 0
			for i in range(0, vertices.size(), 6):
				if grid.has_point(Vector2i(vertices[i].x, vertices[i].z)):
					wet_count += 1
			_check(wet_count == (26 if pond else 431), "Every water and reef cell has a surface")
			_check(water.mesh.get_aabb().end.y < 0, "Water recedes below the grassy shore")
		var path: Vector2 = view._sources[473]
		var clearing := view.art.get_region(Rect2i(Vector2i(path), Vector2i(16,16)))
		_check(clearing.get_used_rect().size == Vector2i(16,16) and clearing.get_pixel(8,8).a > .9,
			"Original pale path survives the lawn colour key")
		_check(_height(view, "Shore") >= .18, "Visible cut bank above the water")
		_check(_height(view, "Ledges") >= .40, "Folded one-way ledges")
		var grass_count := 0
		var trees_in_bounds := 0
		for cell: Vector2i in view.trees:
			if Rect2i(0, 0, view.map_width, view.map_height).has_point(cell):
				trees_in_bounds += 1
		for cell: Vector2i in view.grass_cells:
			if view.art.get_region(Rect2i(cell * 16, Vector2i(16,16))).is_invisible():
				grass_count += 1
		_check(grass_count == (143 if pond else 92), "Tall grass uses the same turf under every tuft")
		_check(trees_in_bounds == (116 if pond else 69), "Only paired, original tree cells")
		_check(not view.shadows.has(Vector2i(-1,10)), "No trees spill west into adjacent terrain")
		var player := manager.player
		if pond:
			_check(not view.shadows.has(Vector2i(50,10)), "Open east seam to Oldale")
			_check(player.can_jump(Vector2i(33,5), Vector2i.RIGHT) and
				not player.can_jump(Vector2i(35,5), Vector2i.LEFT), "Eastward ledge still one way")
			_check(not player.can_enter(Vector2i(41,7), Vector2i(41,6)), "Cannot walk into pond")
			player.snap_to_cell(Vector2i(33,5), Vector2i.RIGHT)
			_check(player.try_move(Vector2i.RIGHT) and player.is_jumping \
				and player.target_cell == Vector2i(35,5),
				"Eastward ledge hops across the ledge cell")
			player.advance(1.0)
			_check(player.cell == Vector2i(35,5) and not player.is_moving,
				"The eastward hop finishes beyond the bank")
		else:
			_check(not view.shadows.has(Vector2i(10,22)), "Open south seam to Oldale")
			var crowns := 0
			var trunks := 0
			# Count all spatial chunks, but never the separate SaplingBorder apron.
			for part: MultiMeshInstance3D in view.terrain.find_children("Saplings*", "MultiMeshInstance3D", false, false):
				if part.name.ends_with("Trunks"):
					trunks += part.multimesh.instance_count
				else:
					crowns += part.multimesh.instance_count
			_check(crowns == 323 and trunks == 323,
				"Every east-bank footprint has one sapling crown and trunk, excluding border padding")
			_check(_height(view, "Reefs") > 1 and _height(view, "Bluffs") > 2, "Solid rocks and cliffs")
			_check(player.can_jump(Vector2i(8,4), Vector2i.DOWN) and
				not player.can_jump(Vector2i(8,6), Vector2i.UP), "Southward ledge still one way")
			_check(not player.can_enter(Vector2i(21,10), Vector2i(22,10)), "Cannot walk into the sea")
			player.snap_to_cell(Vector2i(8,4), Vector2i.DOWN)
			_check(player.try_move(Vector2i.DOWN) and player.is_jumping \
				and player.target_cell == Vector2i(8,6),
				"Southward ledge hops across the ledge cell")
			player.advance(1.0)
			_check(player.cell == Vector2i(8,6) and not player.is_moving,
				"The southward hop finishes beyond the bank")
		manager.queue_free()
		await process_frame
	print("Early routes: %d failures." % failures)
	quit(1 if failures else 0)

func _height(view: Route, node_name: String) -> float:
	var node := view.terrain.get_node_or_null(node_name) as MeshInstance3D
	return node.mesh.get_aabb().size.y if node != null else 0.0

func _check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		push_error(reason)

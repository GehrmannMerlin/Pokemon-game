extends SceneTree
## The route visual is spatial, while the existing grid remains authoritative.

const Manager := preload("res://scripts/maps/map_manager.gd")
const Route := preload("res://scenes/story/route_01.gd")
const GridActor := preload("res://scenes/story/grid_actor.gd")
const LedgeModel := preload("res://scenes/story/ledge_model.gd")
const LEDGE_IDS := [110,135,142,213,214]
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var manager := Manager.new()
	root.add_child(manager)
	if not await manager.open_map(&"route_01", &"from_town"):
		push_error("Could not open Route 101")
		quit(1)
		return
	var route: Route
	if manager._town_scene != null:
		route = manager._town_scene.linked_route as Route
	if route == null and DisplayServer.get_name() == "headless":
		route = Route.new()
		manager.add_child(route)
	if route == null:
		push_error("Shared outdoor scene did not mount the route terrain")
		quit(1)
		return
	var map_data: Dictionary = manager.current_map_data
	var expected_grass: Array[Vector2i] = []
	var expected_ledge: Array[Vector2i] = []
	for y in int(map_data.height):
		for x in int(map_data.width):
			var cell: Dictionary = map_data.grid[y][x]
			if cell.behavior_name == "MB_TALL_GRASS":
				expected_grass.append(Vector2i(x,y))
			if LEDGE_IDS.has(int(cell.metatile_id)):
				expected_ledge.append(Vector2i(x,y))
	_check(route.grass_cells == expected_grass and expected_grass.size() == 91,
		"All 91 routed passable grass cells, also under trees, have foliage.")
	# A restored ground graphic under the foliage would bypass the tint and
	# trunk shadows on the continuous route floor, making bright squares.
	var exposed_turf := 0
	for cell in expected_grass:
		var overlay := route.art.get_region(Rect2i(cell * 16, Vector2i(16, 16)))
		if overlay.is_invisible():
			exposed_turf += 1
	_check(exposed_turf == expected_grass.size(),
		"Every tall-grass cell lets the continuous route floor show through (%d/%d)." %
		[exposed_turf, expected_grass.size()])
	var count := 0
	var visual_root: Node = route.terrain
	for child in visual_root.get_children():
		if child is MultiMeshInstance3D and String(child.name).begins_with("Route101Grass"):
			var field := child as MultiMeshInstance3D
			count += field.multimesh.instance_count
			var ext := field.multimesh.mesh.get_aabb()
			_check(ext.size.x > .86 and ext.size.x < 1.01 and ext.size.z > .52
				and ext.size.y > .39 and ext.size.y < .57,
				"A single full-width rosette has a raised back leaf and low front leaves.")
			var roots := 0
			var vertices: PackedVector3Array = field.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var central := true
			for vertex in vertices:
				# Check only the actual stem, not the low, overhanging front leaf.
				if vertex.y < .021:
					roots += 1
					central = central and Vector2(vertex.x, vertex.z).length() < .11
			_check(roots > 0 and central, "Each rosette must emerge from one shared, compact root.")
			var material := field.material_override as StandardMaterial3D
			_check(material != null and material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED,
				"Grass must write ordinary 3D depth, not a fading billboard.")
			if material != null:
				var inks := _grass_inks(field, material)
				_check(inks.size() >= 4 and inks.has("3f5d32") and inks.has("87b05c"),
					"Leaves carry dark olive rims, green folds and yellow-green highlights.")
	_check(count == expected_grass.size(), "Each original tall-grass tile has a local 3D tuft.")
	_check(expected_ledge.size() == 14, "The original grid has its 14 ledge/obstacle tiles.")
	_check(visual_root.get_node_or_null("Route101SolidLedges") == null,
		"The replacement stone banks must not obscure the original ledge pixels.")
	var bank := visual_root.get_node_or_null("Ledges") as MeshInstance3D
	_check(bank != null and bank.mesh != null, "The route builds one solid ledge mesh.")
	var vertices := PackedVector3Array()
	if bank != null and bank.mesh != null:
		vertices = bank.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	_check(GridActor.JUMP_HEIGHT / GridActor.CELL_SIZE > LedgeModel.HEIGHT,
		"The hop arc must clear the modeled ledge bank.")
	var min_z := 99.0
	var max_z := -99.0
	var top_min_z := 99.0
	var top_max_z := -99.0
	var south_wall := false
	var north_wall := false
	var corner_l_filled := false
	for v: Vector3 in vertices:
		if absf(v.y - (LedgeModel.HEIGHT - LedgeModel.BEVEL)) < .001 \
				and v.x >= 7.999 and v.x <= 9.001 and v.z >= 6.499 and v.z <= 7.001:
			min_z = minf(min_z, v.z)
			max_z = maxf(max_z, v.z)
		if is_equal_approx(v.y, LedgeModel.HEIGHT) \
				and v.x >= 7.999 and v.x <= 9.001 and v.z > 6.499 and v.z < 7.001:
			top_min_z = minf(top_min_z, v.z)
			top_max_z = maxf(top_max_z, v.z)
		if is_zero_approx(v.y) and v.x >= 7.999 and v.x <= 9.001:
			if absf(v.z - 7.0) < .001:
				south_wall = true
			if absf(v.z - 6.5) < .001:
				north_wall = true
		if is_equal_approx(v.y, LedgeModel.HEIGHT) \
				and v.x > 6.001 and v.x < 6.499 and v.z > 7.001 and v.z < 7.499:
			corner_l_filled = true
	_check(absf(min_z - 6.5) < .001 and absf(max_z - 7.0) < .001,
		"A horizontal ledge is now a half-cell-deep solid bank, not a thin strip.")
	_check(top_min_z > 6.5 + LedgeModel.BEVEL - .002 \
		and top_max_z < 7.0 - LedgeModel.BEVEL + .002 and top_max_z - top_min_z > .3,
		"The bank's top face sits inside its rounded shoulder.")
	_check(south_wall and north_wall, "The bank closes its south and north walls down to the ground.")
	_check(not corner_l_filled,
		"The SE corner keeps its L footprint instead of growing a full-width block.")
	manager.set_physics_process(false)
	var player := manager.player
	player.snap_to_cell(Vector2i(6,15),Vector2i.LEFT)
	_check(player.try_move(Vector2i.LEFT), "Tall grass does not block walking.")
	player.advance(1.0)
	_check(player.cell == Vector2i(5,15), "Grass remains the original passable cell.")
	player.snap_to_cell(Vector2i(6,5),Vector2i.DOWN)
	_check(not player.try_move(Vector2i.DOWN), "Ordinary rock blocker remains solid.")
	player.snap_to_cell(Vector2i(8,5),Vector2i.DOWN)
	_check(not player.can_enter(Vector2i(8,5), Vector2i(8,6)),
		"A ledge tile is never a standing or landing cell.")
	_check(player.try_move(Vector2i.DOWN) and player.is_jumping \
		and player.target_cell == Vector2i(8,7),
		"Authored south-only ledge leaps past its tile to the far landing cell.")
	player.advance(1.0)
	_check(player.cell == Vector2i(8,7) and not player.is_moving,
		"The hop finishes at (8,7) without an extra step out of the bank.")
	player.snap_to_cell(Vector2i(8,7),Vector2i.UP)
	_check(not player.try_move(Vector2i.UP), "The same ledge remains nontraversable uphill.")
	manager.queue_free()
	await process_frame
	print("Route 101 geometry: %d failures."%failures)
	quit(0 if failures==0 else 1)

func _grass_inks(field: MultiMeshInstance3D, material: StandardMaterial3D) -> Array:
	var atlas := material.albedo_texture.get_image()
	var mesh: Mesh = field.multimesh.mesh
	var inks := {}
	for i in mesh.get_surface_count():
		var uv: PackedVector2Array = mesh.surface_get_arrays(i)[Mesh.ARRAY_TEX_UV]
		for point in uv:
			var pixel := Vector2i(point * Vector2(atlas.get_size()))
			inks[atlas.get_pixelv(pixel).to_html(false)] = true
	var names := inks.keys()
	names.sort()
	return names

func _check(condition: bool, problem: String) -> void:
	if not condition:
		push_error(problem)
		failures += 1

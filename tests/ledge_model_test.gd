extends SceneTree
## The reusable bank builder must give every ledge a closed solid volume:
## top, four walls, real depth, clean L corners, and no geometry outside
## the authored footprint.
const LedgeModel := preload("res://scenes/story/ledge_model.gd")
const Manager := preload("res://scripts/maps/map_manager.gd")
const Route101 := preload("res://scenes/story/route_01.gd")
const EarlyRoute := preload("res://scenes/story/early_route.gd")
const Route104View := preload("res://scenes/story/route_104_view.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	_check_synthetic_horizontal()
	_check_synthetic_corner()
	await _check_route_101()
	await _check_route_102()
	await _check_route_103()
	await _check_route_104()
	await _check_route_115_lookout()
	print("Ledge model: %d failures." % failures)
	quit(1 if failures else 0)

func _check_synthetic_horizontal() -> void:
	var art := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for pz in range(8, 16):
		for px in 16:
			art.set_pixel(px, pz, Color(.55, .42, .38, 1.0))
	var cells: Array[Vector2i] = [Vector2i.ZERO]
	var verts := _build(art, cells, 0.0)
	var top := _top_range(verts, 0.0, 1.0, 0.0, 1.0)
	_check(absf(top[0] - (.5 + LedgeModel.BEVEL)) < .002
		and absf(top[1] - (1.0 - LedgeModel.BEVEL)) < .002,
		"The top face is inset by the rounded shoulder.")
	var rim := _band_range(verts, 0.0, 1.0, 0.0, 1.0, LedgeModel.HEIGHT - LedgeModel.BEVEL)
	_check(absf(rim[0] - .5) < .002 and absf(rim[1] - 1.0) < .002,
		"A horizontal bank is extruded to its authored half-cell depth (8/16).")
	_check(_has_vertex(verts, 0.999, 1.001, -.001, .001, .499, 1.001), "East wall reaches the ground.")
	_check(_has_vertex(verts, -.001, .001, -.001, .001, .499, 1.001), "West wall reaches the ground.")
	_check(_has_vertex(verts, -.001, 1.001, -.001, .001, .999, 1.001), "South wall reaches the ground.")
	_check(_has_vertex(verts, -.001, 1.001, -.001, .001, .499, .501), "North wall reaches the ground.")
	var sunk := _build(art, cells, -.05)
	_check(_has_vertex(sunk, -.001, 1.001, -.051, -.049, .499, 1.001),
		"The base offset lets coastal maps bury the wall foot.")

func _check_synthetic_corner() -> void:
	var art := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for pz in 16:
		for px in 16:
			var solid := px < 8 or pz >= 8
			if solid:
				art.set_pixel(px, pz, Color(.55, .42, .38, 1.0))
	var cells: Array[Vector2i] = [Vector2i.ZERO]
	var verts := _build(art, cells, 0.0)
	_check(_has_top(verts, .01, .49, .01, .49), "The corner keeps its vertical arm.")
	_check(_has_top(verts, .01, .99, .51, .99), "The corner keeps its horizontal arm.")
	_check(not _has_top(verts, .51, .99, .01, .49),
		"The corner leaves the inside of the turn empty.")
	_check(_has_vertex(verts, .999, 1.001, -.001, .001, .499, 1.001), "The corner closes its east wall.")
	_check(_has_vertex(verts, .499, .501, -.001, .001, .001, .499),
		"The corner closes the inner vertical wall.")
	_check(_has_vertex(verts, -.001, .501, -.001, .001, -.001, .001),
		"The corner closes the back of its vertical arm.")

func _check_route_101() -> void:
	var stack := await _open(&"route_01", &"from_town", "res://scenes/story/route_01.gd")
	if stack.is_empty():
		return
	var view = stack[0]
	var verts := _ledge_vertices(view)
	_check_ledge_texels(view, "Route 101")
	var z := _band_range(verts, 7.999, 9.001, 6.0, 7.1, LedgeModel.HEIGHT - LedgeModel.BEVEL)
	_check(absf(z[0] - 6.5) < .001 and absf(z[1] - 7.0) < .001,
		"Route 101's straight bank spans z+0.5..z+1.0 (half-cell thickness).")
	_check(_has_vertex(verts, 7.999, 9.001, -.001, .001, 6.999, 7.001),
		"Route 101's south bank face reaches the ground.")
	_check(_has_vertex(verts, 7.999, 9.001, -.001, .001, 6.499, 6.501),
		"Route 101's north bank face reaches the ground.")
	_check(not _has_top(verts, 6.001, 6.499, 7.001, 7.499),
		"Route 101's SE corner no longer builds a full-width block.")
	stack[1].queue_free()
	await process_frame

func _check_route_102() -> void:
	var stack := await _open(&"route_102", &"from_oldale", "res://scenes/story/early_route.gd")
	if stack.is_empty():
		return
	var verts := _ledge_vertices(stack[0])
	_check_ledge_texels(stack[0], "Route 102")
	var x := _foot_range(verts, 33.0, 35.1, 4.999, 6.001, true)
	_check(absf(x[0] - 34.5) < .001 and absf(x[1] - 35.0) < .001,
		"Route 102's eastward bank spans x+0.5..x+1.0 (half-cell thickness).")
	_check(_has_vertex(verts, 34.499, 34.501, -.001, .001, 5.0, 6.0),
		"Route 102's west wall reaches the ground.")
	_check(_has_vertex(verts, 34.999, 35.001, -.001, .001, 5.0, 6.0),
		"Route 102's east wall reaches the ground.")
	_check(not _has_top(verts, 34.001, 34.499, 8.001, 8.499),
		"Route 102's tile-635 corner leaves the inner turn empty.")
	stack[1].queue_free()
	await process_frame

func _check_route_103() -> void:
	var stack := await _open(&"route_103", &"from_oldale", "res://scenes/story/early_route.gd")
	if stack.is_empty():
		return
	var verts := _ledge_vertices(stack[0])
	_check_ledge_texels(stack[0], "Route 103")
	_check(_has_top(verts, 13.01, 13.49, 6.01, 6.49),
		"Route 103's corner keeps its north-south arm.")
	_check(_has_top(verts, 13.01, 13.99, 6.51, 6.99),
		"Route 103's corner keeps its west-east arm.")
	_check(not _has_top(verts, 13.51, 13.99, 6.01, 6.49),
		"Route 103's corner has no protruding full-width block.")
	stack[1].queue_free()
	await process_frame

func _check_route_104() -> void:
	var stack := await _open(&"route_104", &"from_woods", "res://scenes/story/route_104_view.gd")
	if stack.is_empty():
		return
	var view = stack[0]
	var verts := _ledge_vertices(view)
	_check(_has_top(verts, 28.01, 28.49, 55.01, 55.49),
		"Route 104's zigzag corner keeps its vertical arm.")
	_check(_has_top(verts, 28.01, 28.99, 55.51, 55.99),
		"Route 104's zigzag corner keeps its horizontal arm.")
	_check(not _has_top(verts, 28.51, 28.99, 55.01, 55.49),
		"Route 104's zigzag corner has no protruding block.")
	_check(view.terrain.get_node_or_null("WestLedges") == null,
		"Route 104 uses the shared bank builder, not the old west-ledge strips.")
	_check_ledge_texels(view, "Route 104")
	stack[1].queue_free()
	await process_frame


func _check_route_115_lookout() -> void:
	var stack := await _open(&"route_115", &"from_rustboro", "res://scenes/story/route_115_view.gd")
	if stack.is_empty():
		return
	var view = stack[0]
	var bank := view.terrain.get_node_or_null("LookoutLedge") as MeshInstance3D
	_check(bank != null and bank.mesh != null, "Route 115 has an independent connected lookout bank.")
	if bank != null and bank.mesh != null:
		var verts: PackedVector3Array = bank.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		_check(bank.position.y + LedgeModel.HEIGHT > view.BANK + .20,
			"Lookout crest rises above the level-5 floor rather than hiding under it.")
		for z: int in [68, 69, 70, 71]:
			_check(_has_top(verts, 15.0, 15.5, z + .005, z + .995),
				"Route 115 west arm visible in row %d." % z)
		for x: int in [15, 16, 17, 18, 19]:
			_check(_has_top(verts, x + .005, x + .995, 71.5, 72.0),
				"Route 115 south arm visible in column %d." % x)
		_check(not _has_top(verts, 15.5, 16.0, 71.0, 71.5),
			"The connected bend keeps its inner quarter open.")
		_check_ledge_texels(view, "Route 115 lookout", "LookoutLedge")
	var terrain := view.terrain.get_node("Limestone") as MeshInstance3D
	var cliffs: PackedVector3Array = terrain.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	_check(not _has_vertex(cliffs, 17.01, 17.99, .02, .40, 70.92, 71.10),
		"No secondary limestone strip on the lookout interior edge.")
	_check(not _has_vertex(cliffs, 13.01, 14.99, .02, .40, 70.92, 71.10),
		"No stone spur extends west of the lookout bend behind the trees.")
	var floor_mesh := view.terrain.get_node("CapeFloor") as MeshInstance3D
	var floor_verts: PackedVector3Array = floor_mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	_check(_has_vertex(floor_verts, 13.0, 15.0, .06, .40, 71.26, 71.9),
		"The blocked tree margin grades into the lower grass without an exposed cut.")
	var player: GridActor = stack[1].player
	player.set_process(false)
	for y: int in [68, 69, 70]:
		var east := Vector2i(16, y)
		var west := Vector2i(14, y)
		player.snap_to_cell(east, Vector2i.LEFT)
		_check(not player.can_enter(east, Vector2i(15, y)) and player.can_jump(east, Vector2i.LEFT),
			"The rendered west arm blocks standing and permits the original westward hop.")
		_check(not player.can_jump(west, Vector2i.RIGHT), "The west arm is not jumpable in reverse.")
		_check(is_equal_approx(view._height(east), view._height(west)),
			"The west arm joins the two existing level-5 landings.")
	player.snap_to_cell(Vector2i(16, 70), Vector2i.DOWN)
	_check(player.try_move(Vector2i.DOWN) and player.is_jumping, "Start the original southward hop.")
	player.advance(GridActor.CELL_SIZE / player.walk_speed)
	view._sync_terrain(Vector2.ZERO)
	var proxy := view.actors.get(player) as Node3D
	_check(proxy != null and is_equal_approx(proxy.position.y, view.BANK * .5),
		"The crest crossing smoothly interpolates between level-5 and level-3 landings.")
	player.advance(1.0)
	_check(player.cell == Vector2i(16, 72), "South arm still lands at the original level-3 cell.")
	stack[1].queue_free()
	await process_frame


## Every sampled texel must stay opaque: a transparent sample would let alpha
## scissor punch a hole into the bank and show grass through the top or wall.
func _check_ledge_texels(view: Node, label: String, name := "Ledges") -> void:
	var bank := view.terrain.get_node_or_null(name) as MeshInstance3D
	if bank == null or bank.mesh == null or bank.material_override == null:
		return
	var material := bank.material_override as BaseMaterial3D
	if material == null or material.albedo_texture == null:
		return
	var img := material.albedo_texture.get_image()
	var w := img.get_width()
	var h := img.get_height()
	var uvs: PackedVector2Array = bank.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
	var cut := 0
	for uv in uvs:
		var px := clampi(int(floor(uv.x * w)), 0, w - 1)
		var py := clampi(int(floor(uv.y * h)), 0, h - 1)
		if img.get_pixel(px, py).a < .5:
			cut += 1
	_check(cut == 0, label + " ledge UVs never sample transparent texels.")


func _open(id: StringName, spawn: StringName, view_path: String) -> Array:
	var manager := Manager.new()
	root.add_child(manager)
	if not await manager.open_map(id, spawn):
		_check(false, "Cannot open " + id)
		manager.queue_free()
		return []
	manager.set_physics_process(false)
	var view: CanvasLayer
	if manager._town_scene != null:
		if manager._town_scene.get_script().resource_path == view_path:
			view = manager._town_scene
		else:
			for child in manager._town_scene.get_children():
				if child is CanvasLayer and child.town == manager.current_map_view \
						and child.get_script().resource_path == view_path:
					view = child
					break
	elif DisplayServer.get_name() == "headless":
		view = load(view_path).new()
		manager.add_child(view)
	if view == null:
		_check(false, "No 3D view for " + id)
		manager.queue_free()
		return []
	return [view, manager]

func _ledge_vertices(view: Node) -> PackedVector3Array:
	var bank := view.terrain.get_node_or_null("Ledges") as MeshInstance3D
	_check(bank != null and bank.mesh != null, "Shared ledge mesh exists.")
	if bank == null or bank.mesh == null:
		return PackedVector3Array()
	var arrays: Array = bank.mesh.surface_get_arrays(0)
	return arrays[Mesh.ARRAY_VERTEX]

func _build(art: Image, cells: Array[Vector2i], base: float) -> PackedVector3Array:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	LedgeModel.build(surface, art, cells, base)
	var mesh := surface.commit()
	if mesh == null:
		return PackedVector3Array()
	return mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]

func _foot_range(verts: PackedVector3Array, x0: float, x1: float, z0: float, z1: float,
		x_axis := false) -> Array:
	var low := 99.0
	var high := -99.0
	for v in verts:
		if v.x < x0 or v.x > x1 or v.z < z0 or v.z > z1:
			continue
		var value := v.x if x_axis else v.z
		low = minf(low, value)
		high = maxf(high, value)
	return [low, high]


func _top_range(verts: PackedVector3Array, x0: float, x1: float, z0: float, z1: float,
		x_axis := false) -> Array:
	return _band_range(verts, x0, x1, z0, z1, LedgeModel.HEIGHT, x_axis)


func _band_range(verts: PackedVector3Array, x0: float, x1: float, z0: float, z1: float,
		height: float, x_axis := false) -> Array:
	var low := 99.0
	var high := -99.0
	for v in verts:
		if absf(v.y - height) > .002:
			continue
		if v.x < x0 or v.x > x1 or v.z < z0 or v.z > z1:
			continue
		var value := v.x if x_axis else v.z
		low = minf(low, value)
		high = maxf(high, value)
	return [low, high]

func _has_top(verts: PackedVector3Array, x0: float, x1: float, z0: float, z1: float) -> bool:
	for v in verts:
		if is_equal_approx(v.y, LedgeModel.HEIGHT) \
				and v.x > x0 and v.x < x1 and v.z > z0 and v.z < z1:
			return true
	return false

func _has_vertex(verts: PackedVector3Array, x0: float, x1: float, y0: float, y1: float,
		z0: float, z1: float) -> bool:
	for v in verts:
		if v.x >= x0 and v.x <= x1 and v.y >= y0 and v.y <= y1 and v.z >= z0 and v.z <= z1:
			return true
	return false

func _check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		push_error(detail)

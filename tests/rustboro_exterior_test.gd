extends SceneTree
## Validate the real map/mesh pair. In graphical mode use MapManager's
## connected outdoor world; headless mode builds just Rustboro's renderer.
const Manager := preload("res://scripts/maps/map_manager.gd")
const City := preload("res://scenes/story/rustboro_city.gd")
var failures := 0

func _initialize() -> void:
	_validate.call_deferred()

func _validate() -> void:
	var manager := Manager.new()
	root.add_child(manager)
	if not await manager.open_map(&"rustboro_city", &"validation_spawn"):
		push_error("Could not open Rustboro")
		quit(1)
		return
	manager.set_physics_process(false)
	var view: City
	if DisplayServer.get_name() == "headless":
		view = City.new()
		manager.add_child(view)
	elif manager._town_scene != null:
		view = manager._town_scene.linked_rustboro as City
	if view == null:
		push_error("Rustboro is not connected")
		quit(1)
		return
	var offset := Vector2(view.terrain.position.x, view.terrain.position.z)
	_check(view.occluders.size() == 12, "Expected eleven enterable buildings plus the tower")
	var doors := {}
	for event: Dictionary in manager.current_map_data.warp_events:
		var tile := Vector2i(event.cell.x, event.cell.y)
		var kind: String = event.target_map
		var house := view.terrain.get_node_or_null(kind) as MeshInstance3D
		_check(house != null, "Missing building for " + kind)
		if house == null:
			continue
		doors[tile] = kind
		var bounds := house.mesh.get_aabb()
		_check(bounds.size.y > 2.45 and bounds.size.z > 2.62, "3D volume for " + kind)
		_check(absf(house.position.z + bounds.end.z - tile.y - 1) < .4, "Front edge for " + kind)
		# The modeled door must include the actual warp cell's pixels at
		# ground level and in the same horizontal bay, not only a metadata anchor.
		var source := tile
		if kind == "rustboro_house_2":
			source = Vector2i(33, 19) # shares House 1's mesh and atlas region
		var arrays := house.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var left := INF
		var right := -INF
		var found_depths := {}
		for i in points.size():
			var v := house.position + points[i]
			if points[i].y > 2.0:
				found_depths[snappedf(points[i].z, .025)] = true
			if v.y > .3 or absf(v.z - tile.y - 1) > .54:
				continue
			var pixel := uvs[i] * Vector2(view.art.get_size())
			if Rect2(Vector2(source) * 16, Vector2(16, 16)).has_point(pixel) and absf(v.x - tile.x - .5) < .56:
				left = minf(left, v.x)
				right = maxf(right, v.x)
		_check(left <= tile.x + .21 and right >= tile.x + .79, "Door bay for %s %s" % [kind, tile])
		_check(found_depths.size() > 7, "Stepped roof or relief for " + kind)
		var rear := Vector2(tile.x + .5, house.position.z - .5)
		view._sync_terrain(offset + rear)
		_check(house.material_override == view.faded, "Walk-behind fade for " + kind)
		view._sync_terrain(offset + Vector2(tile) + Vector2(.5, 1.5))
		_check(house.material_override == view.material, "Front opacity for " + kind)
	_check(doors.size() == 12 and doors.get(Vector2i(11, 15)) == "rustboro_devon_1f"
		and doors.get(Vector2i(12, 15)) == "rustboro_devon_1f", "Both Devon arches are accessible")
	var tower := view.terrain.get_node("rustboro_tower") as MeshInstance3D
	_check(tower.mesh.get_aabb().size.y > 5.7 and not doors.values().has("rustboro_tower"), "Non-enterable tower")
	_check(view.terrain.get_node("rustboro_house_1").mesh == view.terrain.get_node("rustboro_house_2").mesh,
		"Matching paired houses share geometry")
	_check(view.terrain.get_node("rustboro_house_3").mesh.get_aabb().size.y <
		view.terrain.get_node("rustboro_school").mesh.get_aabb().size.y, "House 3 has no chimney")
	_check(view._lights.size() == 17, "All seventeen lanterns")
	_check(view.terrain.get_node("RustboroSquare").mesh.get_aabb().end.z == 60, "Route 104 seam")
	_check(not view.shadows.has(Vector2i(16, 59)) and not view.shadows.has(Vector2i(40, 10)),
		"Southern and eastern exits are clear")
	for label in ["RustboroIronwork", "RustboroFountain", "FountainJet", "RustboroFlowers", "RustboroBreakwater", "RouteWater"]:
		var feature := view.terrain.get_node_or_null(label) as MeshInstance3D
		_check(feature != null and feature.mesh.get_faces().size() > 12, "Geometry: " + label)
	_check_west_coast(view, manager.player)
	manager.queue_free()
	await process_frame
	print("Rustboro exterior: %d door cells; %d failures." % [doors.size(), failures])
	quit(1 if failures else 0)

func _check_west_coast(view: City, actor: GridActor) -> void:
	var shore := view.terrain.get_node_or_null("RustboroBreakwater") as MeshInstance3D
	if shore == null or shore.mesh == null:
		return
	var points := shore.mesh.get_faces()
	var west_x := 5
	for z in range(6, 34):
		if z in [18, 23, 27, 30]:
			var turned := false
			for i in range(0, points.size(), 3):
				for j in 3:
					var a := points[i + j]
					var b := points[i + (j + 1) % 3]
					if absf(a.y - .46) < .004 and absf(b.y - .46) < .004 \
							and absf(a.z - b.z) < .001 and a.z >= z - .625 and a.z < z \
							and minf(a.x, b.x) > west_x - .36 and maxf(a.x, b.x) < west_x + .71 \
							and absf(a.x - b.x) > .45:
						turned = true
			_check(turned, "West cliff turns through a straight level span near row %d" % z)
			west_x -= 1
		var cell := Vector2i(west_x, z)
		var tile: Dictionary = view.town.map_data.grid[z][west_x]
		_check(int(tile.metatile_id) in [373, 378] and int(tile.collision) == 1,
			"Preserve solid original shore cell %s" % cell)
		_check(not actor.can_enter(cell + Vector2i.RIGHT, cell), "No new shore crossing at %s" % cell)
	for z in [9, 16, 21, 25, 28, 32]:
		var inside_cap := false
		for i in range(0, points.size(), 3):
			var a := points[i]
			var b := points[i + 1]
			var c := points[i + 2]
			if a.x > 6.05 or b.x > 6.05 or c.x > 6.05:
				continue
			if absf(a.z - z) < .001 and absf(b.z - z) < .001 and absf(c.z - z) < .001 \
					and maxf(a.y, maxf(b.y, c.y)) - minf(a.y, minf(b.y, c.y)) > .06:
				inside_cap = true
		_check(not inside_cap, "Continuous west cliff has no internal end cap at row %d" % z)


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

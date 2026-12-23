extends SceneTree
## Regression for genuine floor planes, treads and all three data-map warps.
const Manager := preload("res://scripts/maps/map_manager.gd")
const Tunnel := preload("res://scenes/story/rusturf_view.gd")
const MAP := &"rusturf_tunnel"
const STEP_CELLS: Array[Vector2i] = [Vector2i(8,3),Vector2i(4,6),Vector2i(29,10)]
const PORTALS := [
	[&"route_116",Vector2i(47,9),Vector2i(4,9)],
	[&"route_116",Vector2i(65,11),Vector2i(18,19)],
	[&"verdanturf_town",Vector2i(8,2),Vector2i(29,15)],
]
var failures := 0
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var manager := Manager.new()
	root.add_child(manager)
	manager.set_physics_process(false)
	_check(await manager.open_map(MAP,&"validation_spawn"),"Open the live cave")
	var room := manager._town_scene as Tunnel
	if DisplayServer.get_name()=="headless":
		room = Tunnel.new()
		manager.add_child(room)
	_check(room!=null,"Native renderer attached")
	if room==null:
		quit(1)
		return
	_test_terraces(room,manager)
	_test_palette(room)
	# Compare both straight runs and their corner returns against the
	# shelf above and the actual walkable floor below.
	for x in range(22,28):
		var upper: float = room._wall_top[Vector2i(x,11)]
		var lower: float = room._wall_top[Vector2i(x,12)]
		_check(is_equal_approx(upper,Tunnel.BEDROCK) and is_equal_approx(lower,Tunnel.RISE)
			and lower>room._height_at(Vector2(x+.5,13.5)), "Two continuous beds at x=%d"%x)
	for x in range(15,19):
		_check(room._wall_top[Vector2i(x,7)]==room._wall_top[Vector2i(x,8)]
			and room._wall_top[Vector2i(x,7)]>Tunnel.BEDROCK,"Unbroken raised cap x=%d"%x)
	_check(room._stone_foot(Vector2i(32,11))==room._stone_foot(Vector2i(31,11)),
		"Inner rubble rests on the same ground as adjacent stones")
	_check(room.terrain.get_node("CavernWalls").mesh.get_aabb().size.y>1.4,"Continuous volumetric rock strata")
	_check(room.terrain.find_children("*","CollisionObject3D",true,false).is_empty(),"Original grid is sole collision")
	if DisplayServer.get_name()=="headless":
		manager.remove_child(room)
		room.free()
	for source in PORTALS:
		_check(await manager.open_map_at_cell(source[0],source[1],Vector2i.UP),"Open original porch")
		_step(manager,Vector2i.UP)
		for i in 3: await process_frame
		_check(manager.current_map_id==MAP and manager.get_current_cell()==source[2] and manager.player.facing==Vector2i.UP,"Walk into original tunnel portal")
		_step(manager,Vector2i.DOWN)
		for i in 3: await process_frame
		_check(manager.current_map_id==source[0] and manager.get_current_cell()==source[1] and manager.player.facing==Vector2i.DOWN,"Walk back through original tunnel portal")
	manager.queue_free()
	await process_frame
	print("Rusturf cave floor ranks, lighting, and reciprocal portals: ",failures," failures.")
	quit(int(failures>0))

func _test_terraces(room: Tunnel,manager: MapManager) -> void:
	var grid: Array = manager.current_map_data.grid
	var floors: Dictionary = {}
	# The northeast spur crosses y=2 without leaving the gallery. It is
	# not connected to the northwest landing above the separate stairs.
	var northeast := room._height_at(Vector2(30.5,2.5))
	_check(is_equal_approx(northeast,room._height_at(Vector2(30.5,3.5))) and
		northeast<room._height_at(Vector2(8.5,2.5)),"Northeast spur remains on gallery height")
	var edges := 0
	# Attribute the render mesh's six distinct quad vertices to the cell
	# under their centroid; verify actual geometry, not only a helper.
	var floor_mesh: ArrayMesh = room.terrain.get_node("CavernFloor").mesh
	var pts: PackedVector3Array = floor_mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for i in range(0,pts.size(),3):
		var center := (pts[i]+pts[i+1]+pts[i+2])/3.0
		var cell := Vector2i(floori(center.x),floori(center.z))
		if not floors.has(cell):
			floors[cell] = [pts[i].y,pts[i+1].y,pts[i+2].y]
		else:
			floors[cell].append_array([pts[i].y,pts[i+1].y,pts[i+2].y])
	for y in grid.size():
		for x in grid[y].size():
			var cell := Vector2i(x,y)
			if grid[y][x].collision_blocked or cell in STEP_CELLS: continue
			var center := Vector2(cell)+Vector2(.5,.5)
			var h := room._height_at(center)
			_check(floors.has(cell),"Missing walkable floor %s"%cell)
			for v: float in floors.get(cell,[]):
				_check(absf(v-h)<.014,"Floor and feet disagree at %s"%cell)
			manager.player.snap_to_cell(cell,Vector2i.DOWN)
			room._sync_terrain(center)
			_check(absf(room.actors[manager.player].position.y-h)<.001,"Trainer foot contact %s"%cell)
			for dir in [Vector2i.RIGHT,Vector2i.DOWN]:
				var n: Vector2i = cell+dir
				if n.y>=grid.size() or n.x>=grid[y].size() or grid[n.y][n.x].collision_blocked or n in STEP_CELLS: continue
				var hn := room._height_at(Vector2(n)+Vector2(.5,.5))
				_check(absf(h-hn)<.001,"False stair between original floor tiles %s and %s" % [cell,n])
				edges += 1
	_check(edges>200,"Audit >200 contiguous tile edges")
	for cell in STEP_CELLS:
		var above := room._height_at(Vector2(cell)+Vector2(.5,-.05))
		var below := room._height_at(Vector2(cell)+Vector2(.5,1.05))
		_check(above-below>.25,"Real stair changes levels %s"%cell)
		var heights := []
		for i in 4:
			heights.append(room._height_at(Vector2(cell)+Vector2(.5,i*.25+.125)))
		_check(is_equal_approx(above,heights[0]) and above>heights[1] and heights[1]>heights[2] and heights[2]>heights[3] and heights[3]>below,
			"Four physically supported treads %s"%cell)

func _test_palette(room: Tunnel) -> void:
	_check(room.camera.environment.ambient_light_color==Color.WHITE,"Neutral overhead light, no green wash")
	var floor := _mean(room.art,room._area(513))
	var stone := _mean(room.art,room._area(529))
	_check(floor.r>floor.g+.04 and floor.g>floor.b+.035,"Warm tan sand comes from graded floor texels")
	_check(stone.r>=stone.g and stone.r-stone.b<.22 and stone.g-stone.r<.02,"Neutral rock, not uniform grass green")
	_check(floor.get_luminance()>stone.get_luminance()+.07,"Readable paths against stone shelf")

func _mean(img: Image,rect: Rect2) -> Color:
	var result := Color(0,0,0,0)
	var n := 0
	for y in range(ceili(rect.position.y),floori(rect.end.y)):
		for x in range(ceili(rect.position.x),floori(rect.end.x)):
			result += img.get_pixel(x,y)
			n += 1
	return result/float(n)

func _step(manager: MapManager,dir: Vector2i) -> void:
	var hero := manager.player
	if hero.try_move(dir) and is_instance_valid(hero): hero.advance(1.0)

func _check(ok: bool,label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

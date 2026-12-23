extends SceneTree
const StoryTestLauncher = preload("res://tests/story_test_launcher.gd")
## Use the live Story map, meshes and actors. On headless, attach only the
## presentation layer that the display driver normally instantiates.
const GAME := preload("res://scenes/story/startup.tscn")
const HOUSE := &"route_109_seashore_house"
const VIEW := "res://scenes/story/route_109_interior.gd"
const ORIGINAL := "res://assets/maps/emerald/source_maps/Route109_SeashoreHouse.json"
const WIDTH := 15
const ROWS := 10
const DIRECTIONS := [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]
const DOORS := [Vector2i(6,9),Vector2i(7,9)]
const NPCS := [Vector2i(6,2),Vector2i(2,3),Vector2i(14,9),Vector2i(10,5)]
var errors := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(valid: bool, reason: String) -> void:
	if not valid:
		errors += 1
		push_error(reason)

func _run() -> void:
	_check(ResourceLoader.exists(VIEW),"Seashore House needs a 3D interior view")
	_check(FileAccess.file_exists(ORIGINAL),"Seashore House needs its imported source")
	if errors:
		quit(1)
		return
	var game := GAME.instantiate()
	StoryTestLauncher.prepare(game)
	root.add_child(game)
	StoryTestLauncher.launch_to_story(game)
	var manager := game.get_node("EmeraldWorld") as MapManager
	for i in 180:
		if manager.current_map_id==&"starter_town" and not manager.is_transitioning(): break
		await process_frame
	manager.set_physics_process(false)
	_check(await manager.open_map_at_cell(HOUSE,Vector2i(6,8),Vector2i.UP),"Story can load the house")
	if errors:
		quit(1)
		return
	var model := manager._town_scene
	var native := DisplayServer.get_name()!="headless"
	if not native:
		model = load(VIEW).new()
		manager.add_child(model)
	_check(model!=null and model.get_script().resource_path==VIEW,"Real indoor dispatch")
	if errors:
		quit(1)
		return
	await process_frame
	model._process(0)
	var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ORIGINAL))
	var data: Dictionary = manager.current_map_view.map_data
	_check(data.grid==source.grid and data.tilesets==source.tilesets,"Preserve every grid cell and source palette")
	_check(model.actors.size()==5 and model.actors.has(manager.player),"Four residents and player")
	for actor: GridActor in model.actors:
		var proxy: Node3D = model.actors[actor]
		_check(proxy.visible and proxy.body.mesh!=null,"Actor rendered: "+str(actor.cell))
		if actor!=manager.player:
			_check(actor.cell in NPCS,"Original NPC cell: "+str(actor.cell))
			_check(proxy.pose==(1 if actor.cell==NPCS[0] else 0),"Only owner uses the folding stool")
	for item in ["Shell","IceStand","FoldingStool","ColdCase1","ColdCase12","SwimRings"]:
		var mesh := model.terrain.get_node_or_null(item) as MeshInstance3D
		_check(mesh!=null and mesh.mesh!=null and mesh.get_aabb().size.y>.42 and mesh.get_aabb().size.z>.2,"Solid "+item)
	# Both cells between the side wall and a display case are walkable.
	# The pixel actor leans backwards; leave the head clear of the posts.
	for x in [.5,14.5]:
		for offset in [-.18,.18]:
			var face := Vector3(x+offset,.8,2.1)
			for label in ["Shell","ColdCase1","ColdCase12"]:
				var fixture := model.terrain.get_node_or_null(label) as MeshInstance3D
				if fixture:
					_check(_clear(fixture,model.camera.position,face),"%s hides head at %s"%[label,face])
	var mat := model.terrain.get_node_or_null("DoorMat") as MeshInstance3D
	if mat:
		var bounds := mat.get_aabb()
		_check(is_equal_approx(bounds.position.x,6.0) and is_equal_approx(bounds.position.z,9.0)
				and is_equal_approx(bounds.end.x,8.0) and is_equal_approx(bounds.end.z,10.0),
				"Door mat covers both original exits")
	else:
		_check(false,"No exit mat")
	# Four benches on each of the first two rows, only two on the last.
	var count := 0
	for z in [4,6,8]:
		for x in [0,3,8,13]:
			var bench := model.terrain.get_node_or_null("Bench%d_%d"%[x,z]) as MeshInstance3D
			if z==8 and x in [3,8]:
				_check(bench==null,"South approach kept open")
				continue
			_check(bench!=null,"Wood bench at %d,%d"%[x,z])
			if bench==null: continue
			var width := 2 if x in [0,13] else 3
			var bounds := bench.get_aabb()
			_check(bounds.size.y>.4 and bounds.size.x>width-.2 and bounds.size.z>.6,"Solid wood bench")
			_check(bounds.position.x>=x and bounds.end.x<=x+width and bounds.position.z>=z and bounds.end.z<=z+1,"Bench fits source footprint")
			for i in width:
				var cell := Vector2i(x+i,z)
				_check(not manager.player.can_enter(cell+Vector2i.DOWN,cell),"Blocked wood: "+str(cell))
			count += 1
	_check(count==10,"Ten wood benches")
	for x in [6,7]:
		for z in range(4,9):
			_check(manager.player.can_enter(Vector2i(x,z+1),Vector2i(x,z)),"Main aisle open")
	_audit_airwalls(manager.player,model)
	if native and not OS.get_cmdline_user_args().is_empty():
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw
		var dest := OS.get_cmdline_user_args()[0].path_join("seashore-interior.png")
		_check(root.get_texture().get_image().save_png(dest)==OK,"Story screenshot")
	if not native: model.free()
	for door: Vector2i in DOORS:
		_check(await manager.open_map_at_cell(HOUSE,door+Vector2i.UP,Vector2i.DOWN),"Reach exit "+str(door))
		var hero := manager.player
		_check(hero.try_move(Vector2i.DOWN),"Step onto exit "+str(door))
		hero.advance(1.0)
		for i in 30:
			if manager.current_map_id==&"route_109_beach": break
			await process_frame
		_check(manager.current_map_id==&"route_109_beach" and manager.get_current_cell()==Vector2i(12,6),"Exit to original porch "+str(door))
	game.queue_free()
	await process_frame
	print("Route 109 Seashore House: ",errors," failures")
	quit(1 if errors else 0)

func _clear(fixture: MeshInstance3D, eye: Vector3, face: Vector3) -> bool:
	var points := fixture.mesh.get_faces()
	for i in range(0,points.size(),3):
		if Geometry3D.segment_intersects_triangle(eye,face,points[i],points[i+1],points[i+2])!=null:
			return false
	return true

func _audit_airwalls(hero: GridActor, model: CanvasLayer) -> void:
	var fixtures: Array[MeshInstance3D] = []
	var geometry := PackedVector3Array()
	for node: Node in model.terrain.get_children():
		if node is MeshInstance3D:
			geometry.append_array(node.mesh.get_faces())
			if node.name.begins_with("Bench") or node.name in ["ColdCase1","ColdCase12","IceStand","FoldingStool"]:
				fixtures.append(node)
	var todo: Array[Vector2i] = [hero.cell]
	var seen := {hero.cell:true}
	var outside: Array[String] = []
	var structural_open: Array[Vector2i] = []
	var wall := 0
	var furniture := 0
	var closed_edges := 0
	for y in ROWS:
		for x in WIDTH:
			var pos := Vector2i(x,y)
			var blocked: bool = int(hero.map_data.grid[y][x].collision)!=0
			var covered := false
			if y<2:
				_check(blocked,"Rear wall remains blocked "+str(pos))
				wall += 1
				continue
			for model_part in fixtures:
				if not _clear(model_part,Vector3(x+.5,2.65,y+.5),Vector3(x+.5,.075,y+.5)):
					covered = true
					break
			if blocked:
				furniture += 1
			elif pos not in NPCS and pos not in DOORS:
				structural_open.append(pos)
			_check(covered==(blocked or pos==NPCS[0]),"Furniture/logic agree at "+str(pos))
	var active := 0
	while active<todo.size():
		var pos := todo[active]
		active += 1
		for d: Vector2i in DIRECTIONS:
			var next := pos+d
			var in_room := Rect2i(0,0,WIDTH,ROWS).has_point(next)
			if DOORS.has(next):
				_check(hero.can_enter(pos,next),"Exit mat walkable from "+str(pos))
			if hero.can_enter(pos,next):
				# A real warp does not let you stand on its mat and continue.
				if next not in DOORS and not seen.has(next):
					todo.append(next)
					seen[next] = true
			elif not in_room or next.y<=1:
				closed_edges += 1
				var p := Vector3(pos.x+.5,.2,pos.y+.5)
				var offset := Vector3(d.x,0,d.y)
				if not _has_border(geometry,p+offset*.40,p+offset*.78):
					outside.append("%s -> %s"%[pos,next])
	for door: Vector2i in DOORS:
		var p := Vector3(door.x+.5,.2,door.y+.5)
		_check(not _has_border(geometry,p+Vector3.BACK*.40,p+Vector3.BACK*.78),"No decorative wall across exit "+str(door))
	_check(outside.is_empty(),"Blocked edges without a raised boundary: "+str(outside))
	# One left service nook keeps its original sailor, cases and benches.
	# The sailor is a visible NPC obstacle; don't open a way through him.
	var nook := structural_open.filter(func(pos: Vector2i) -> bool: return not seen.has(pos))
	_check(nook==[Vector2i(0,2),Vector2i(0,3),Vector2i(1,3)] and seen.size()==82,
			"Walkable floor and original visible-NPC service nook: "+str(nook))
	_check(wall==30 and furniture==29,"Original 30 wall and 29 furniture blocked tiles")
	print("Interior audit: ",wall," wall, ",furniture," furniture, 4 occupied NPC, 2 exits, ",seen.size()," reachable floor; ",closed_edges," closed approach edges, missing raised boundary: ",outside.size(),"; original service nook ",nook)

func _has_border(triangles: PackedVector3Array, from: Vector3, to: Vector3) -> bool:
	for i in range(0,triangles.size(),3):
		if Geometry3D.segment_intersects_triangle(from,to,triangles[i],triangles[i+1],triangles[i+2])!=null:
			return true
	return false

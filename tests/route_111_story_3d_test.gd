extends SceneTree
const StoryTestLauncher = preload("res://tests/story_test_launcher.gd")
const Game := preload("res://scenes/story/startup.tscn")
const Route111 := preload("res://scenes/story/route_111_view.gd")
const Maps := preload("res://scripts/maps/map_catalog.gd")
const CITY := &"mauville_city"
const ROAD := &"route_111_south"
const HOUSE := &"route_111_winstrate_house"
const OUTDOOR_VIEW := "res://scenes/story/route_111_view.gd"
const INDOOR_VIEW := "res://scenes/story/route_111_interior.gd"
const DOOR := Vector2i(13,17)
const PORCH := Vector2i(13,18)
const ROCKS := [Vector2i(18,5),Vector2i(19,4)]
var manager: MapManager
var issues: Array[String] = []
var native := DisplayServer.get_name() != "headless"
var out := ""

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		out = OS.get_cmdline_user_args()[0]
	var data := Maps.load_map(ROAD)
	_check(not data.is_empty() and not Maps.load_map(HOUSE).is_empty(), "Runtime maps are present")
	_check(ResourceLoader.exists(OUTDOOR_VIEW) and ResourceLoader.exists(INDOOR_VIEW), "Actual 3D renderers")
	if not issues.is_empty():
		_done()
		return
	_check(Vector2i(data.width,data.height) == Vector2i(40,44), "Preserve original rows 96–139")
	var source: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/maps/emerald/source_maps/Route111.json"))
	if _audit_source(data,source):
		print("All 1,760 runtime cells retain the original southern raw grid values.")

	_check(data.connections.size() == 1 and data.connections[0].map == CITY
		and data.connections[0].direction == "down" and int(data.connections[0].offset) == 0, "Only the real Mauville seam opens")
	_check(data.warp_events.size() == 2 and data.warp_events[1].target_map == "trainer_hill_entrance" and data.warp_events[0].target_map == HOUSE
		and Vector2i(data.warp_events[0].cell.x,data.warp_events[0].cell.y) == DOOR, "House and Trainer Hill thresholds")
	var game := Game.instantiate()
	StoryTestLauncher.prepare(game)
	root.add_child(game)
	StoryTestLauncher.launch_to_story(game)
	manager = game.get_node("EmeraldWorld") as MapManager
	await _wait_for(&"starter_town")
	manager.set_physics_process(false)
	if not await manager.open_map_at_cell(CITY,Vector2i(16,0),Vector2i.UP):
		_check(false,"Mauville north approach")
		_done()
		return
	await process_frame
	await process_frame
	if native:
		var stage := manager._town_scene
		var mounted: bool = stage != null and stage.presents_map(ROAD)
		_check(mounted,"One connected 3D stage mounts Route 111")
		if mounted:
			_check(stage.linked_route_111.terrain.position-stage.linked_mauville.terrain.position == Vector3(0,0,-44)
				and stage.linked_mauville.clip_north,"Match map offset and clip only decorative ground")
	await _edge(Vector2i.UP,ROAD,Vector2i(16,43))
	await _shot("01-north-from-mauville")
	await _edge(Vector2i.DOWN,CITY,Vector2i(16,0))
	await _edge(Vector2i.UP,ROAD,Vector2i(16,43))
	if manager.current_map_id != ROAD:
		_done()
		return
	_audit_stair_shoulders()
	var rocks := {}
	for actor in manager.current_map_view.entities.get_children():
		if actor is GridActor and actor != manager.player and actor.cell in ROCKS:
			rocks[actor.cell] = true
	_check(rocks.size()==2,"Both original boulders are collision-bearing actors")
	if native and manager._town_scene != null and manager._town_scene.presents_map(ROAD):
		var terrain: Node3D = manager._town_scene.linked_route_111.terrain
		for cell: Vector2i in ROCKS:
			var rock := terrain.get_node_or_null("BreakableRock%d_%d"%[cell.x,cell.y]) as MeshInstance3D
			_check(rock != null and rock.visible and rock.mesh.get_faces().size() >= 30,
				"Visible physical boulder at %s" % cell)

	var available := _walkable()
	for pos: Vector2i in available:
		_check(pos.y != 0 and pos not in ROCKS,"No route around the original Rock Smash gate")
	print("Route 111: %d walkable cells before the gate; %d retained rocks." % [available.size(),rocks.size()])
	if native and not out.is_empty():
		for approach: Vector2i in [Vector2i(18,6),Vector2i(19,6),Vector2i(18,7),Vector2i(19,7)]:
			if _walkable().has(approach):
				_check(_walk(approach),"Walk up to the original boulders")
				await _shot("04-original-rock-smash-gate")
				_check(_walk(Vector2i(16,43)),"Walk from the boulders back to the seam")
				break
	_check(_walk(PORCH),"Walk original trails and stairs to Winstrate porch")
	await _shot("02-winstrate-exterior")
	_step(Vector2i.UP)
	await _wait_for(HOUSE)
	if manager.current_map_id == HOUSE:
		_check(manager.player.cell == Vector2i(3,6) and manager.player.facing == Vector2i.UP,"Original indoor landing")
		if native:
			_check(manager._town_scene != null and manager._town_scene.get_script().resource_path == INDOOR_VIEW,"Real 3D home")
		await _shot("03-winstrate-interior")
		_step(Vector2i.DOWN)
		await _wait_for(ROAD)
		_check(manager.player.cell == PORCH and manager.player.facing == Vector2i.DOWN,"Return through the actual door")
	if manager.current_map_id == ROAD:
		_check(_walk(Vector2i(16,43)),"Walk back south on the original path")
		await _edge(Vector2i.DOWN,CITY,Vector2i(16,0))
	game.queue_free()
	await process_frame
	_done()

func _audit_stair_shoulders() -> void:
	var before := issues.size()
	var view: CanvasLayer
	var temporary: SubViewport
	if native:
		view = manager._town_scene.linked_route_111 if manager._town_scene != null else null
		if view == null:
			_check(false,"Route 111 terrain is present for the stair shoulder audit")
			return
	else:
		# Build the actual renderer in headless mode without a second camera rig.
		view = Route111.new()
		temporary = SubViewport.new()
		root.add_child(temporary)
		view.town = manager.current_map_view
		view.world = temporary
		temporary.add_child(view)
	_audit_tree_beds(view)
	# The rock pixels live in two different overlay layers. A ground-only
	# read would leave the reconstructed meshes with a single dark color.
	for offset in [0,32,48]:
		var inks := {}
		var size := 32 if offset==0 else 16
		for y in size:
			for x in size:
				var pixel: Color = view.art.get_pixel(view.art_margin_x+offset+x,Route111.ROCK_ATLAS_Y+y)
				inks[pixel.to_html(false)]=true
		_check(inks.size()>=(6 if offset!=48 else 4),"Rock highlights and clefts at atlas offset %d"%offset)
	# Three two-by-two rocks in the fork are independent of the two
	# Rock Smash actors. One is assembled from two different substrates.
	for anchor in [Vector2i(16,4),Vector2i(20,3),Vector2i(17,7)]:
		_check(view._boulders.count(anchor)==1,"One junction boulder at %s"%anchor)
		for delta in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]:
			_check(not view._height_map.has(anchor+delta),"No plateau beneath %s"%[anchor+delta])
	for anchor in [Vector2i(8,3),Vector2i(13,4),Vector2i(24,1)]:
		var top: float = view._height_map[anchor]
		for delta in [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]:
			_check(is_equal_approx(top,view._height_map[anchor+delta]),"Flat rock support at %s"%anchor)
	var cliff := view.terrain.get_node("SandstoneTerraces") as MeshInstance3D
	var faces := cliff.mesh.get_faces()
	for z: int in [26,29]:
		for x: int in [20,24]:
			var cell := Vector2i(x,z)
			var h: float = view._height_map[cell]
			var turn := Vector2(x+1 if x==20 else x,z+1)
			var inner_x := -1.0 if x==20 else 1.0
			var corner_square := false
			var straight_edges := [false,false]
			var arc := {}
			for i in range(0,faces.size(),3):
				if not (is_equal_approx(faces[i].y,h) and is_equal_approx(faces[i+1].y,h)
					and is_equal_approx(faces[i+2].y,h)):
					continue
				var center: Vector3 = (faces[i]+faces[i+1]+faces[i+2])/3
				if Vector2i(floori(center.x),floori(center.z)) != cell:
					continue
				for j in range(i,i+3):
					var offset := Vector2((faces[j].x-turn.x)*inner_x,turn.y-faces[j].z)
					if offset.length_squared() < 0.000001:
						corner_square = true
					if offset.x > .001 and offset.y > .001 and offset.x < .18 and offset.y < .18:
						arc[offset] = true
					straight_edges[0] = straight_edges[0] or offset.distance_to(Vector2(.17,0)) < .001
					straight_edges[1] = straight_edges[1] or offset.distance_to(Vector2(0,.17)) < .001
			if cell in [Vector2i(24,26),Vector2i(20,29)]:
				_check(is_equal_approx(h,view._height_map[cell+Vector2i.DOWN]) and corner_square and arc.is_empty(),
					"Continuous straight shoulder without a single raised block at %s" % cell)
			else:
				_check(not corner_square and arc.size()>=5 and straight_edges.all(func(v): return v),
					"Rounded stair turn meets both tangents at %s" % cell)
			var lane := Vector2i(21 if x==20 else 23,z)
			_check(not manager.player.can_enter(lane,cell),"Rounded rock stays blocked at %s" % cell)
		for x in range(21,24):
			var step := Vector2i(x,z)
			for dir: Vector2i in [Vector2i.UP,Vector2i.DOWN]:
				_check(manager.player.can_enter(step,step+dir) and manager.player.can_enter(step+dir,step),
					"Original stair lane stays bidirectional beside %s" % step)
	if temporary != null:
		temporary.queue_free()
	if issues.size()==before:
		print("Two continuous shoulders and two rounded stair turns; six original stair lanes stay bidirectional.")

func _audit_tree_beds(view: CanvasLayer) -> void:
	var roots := {}
	# The dummy renderer returns identity for all MultiMesh reads.
	# Check generation inputs there and actual trunk transforms on GPU.
	if not native:
		for cell in view._pinery:
			_check(not roots.has(cell),"Duplicate tree input at %s"%cell)
			roots[cell]=view._level(cell)
	for child in view.terrain.get_children():
		if not native: break
		if not child is MultiMeshInstance3D or not String(child.name).begins_with("Route111Saplings") or not "Trunks" in String(child.name):
			continue
		for i in child.multimesh.instance_count:
			var foot: Vector3 = child.transform*child.multimesh.get_instance_transform(i).origin
			var cell := Vector2i(floori(foot.x),floori(foot.z))
			_check(not roots.has(cell),"Duplicate tree at %s"%cell)
			roots[cell]=foot.y
	var expected := 0
	for y in 44:
		for x in 40:
			var p := Vector2i(x,y)
			if view._tile(p) not in [22,23,198,199]: continue
			expected+=1
			_check(roots.has(p) and is_equal_approx(roots[p],view._level(p)),"Source tree rooted on terrace %s"%p)
	_check(roots.size()==expected,"All original tree roots represented exactly once")
	for p in [Vector2i(18,30),Vector2i(9,34),Vector2i(12,36),Vector2i(30,35),Vector2i(34,36)]:
		_check(view._green.has(p) and roots.has(p) and roots[p]>0 and roots[p]>=view._height_map.get(p+Vector2i.DOWN,0.0)-.001,
			"Tree above its front wall at %s"%p)
	print("Route 111 tree positions: %d source, %d modeled."%[expected,roots.size()])

func _audit_source(data: Dictionary, source: Variant) -> bool:
	if not source is Dictionary or int(source.get("width",0)) != 40 or int(source.get("height",0)) < 140:
		_check(false,"Original full route is kept for verification")
		return false
	var mismatches := 0
	for y in 44:
		for x in 40:
			if int(data.grid[y][x].raw) != int(source.grid[y+96][x].raw):
				mismatches += 1
	_check(mismatches==0,"No adapted route cell changes the raw original metatile, collision or elevation")
	return mismatches==0

func _walkable() -> Dictionary:
	var hero := manager.player
	var seen := {hero.cell:hero.cell}
	var queue: Array[Vector2i] = [hero.cell]
	var i := 0
	while i<queue.size():
		var p := queue[i]
		i += 1
		for d: Vector2i in [Vector2i.UP,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN]:
			var q := p+d
			if q != DOOR and not seen.has(q) and hero.can_enter(p,q):
				seen[q]=p
				queue.append(q)
	return seen

func _walk(target: Vector2i) -> bool:
	var hero := manager.player
	var from := hero.cell
	var seen := _walkable()
	if not seen.has(target):
		return false
	var path: Array[Vector2i] = []
	var p := target
	while p != from:
		path.append(p)
		p = seen[p]
	path.reverse()
	for q in path:
		_step(q-hero.cell)
		if hero != manager.player or hero.cell != q:
			return false
	print("Walked %d original Route 111 grid steps." % path.size())
	return true

func _edge(dir: Vector2i,target: StringName,cell: Vector2i) -> void:
	# Accelerated fixture walking completes both terrace stairs between frames.
	await process_frame
	await process_frame
	var hero := manager.player
	var stage := manager._town_scene
	var cam: Camera3D = stage.camera if stage != null else null
	var body: Node3D = stage.actors.get(hero) if stage != null else null
	var origin := hero.global_position
	var screen := cam.unproject_position(body.global_position) if body != null else Vector2.ZERO
	hero.set_process(false)
	_check(hero.try_move(dir),"Enter seam toward " + target)
	for i in range(1,9):
		hero.advance(2.0/hero.walk_speed if i<8 else 1.0)
		await process_frame
		_check(hero.global_position.is_equal_approx(origin+Vector2(dir)*i*2.0),"Continuous world coordinates at " + target)
		if native:
			var same: bool = is_instance_valid(body) and manager._town_scene == stage and stage.camera == cam and stage.actors.get(hero) == body
			_check(same,"Same 3D stage, camera, and player at " + target)
			if same:
				_check(cam.unproject_position(body.global_position).distance_to(screen)<.025,"Player stays anchored at " + target)
			_check(manager._view_hold_layer == null or not manager._view_hold_layer.visible,"No freeze across seam")
	_check(manager.current_map_id == target and hero.cell == cell,"Correct original landing at " + target)
	hero.set_process(true)

func _wait_for(id: StringName) -> void:
	for f in 150:
		if manager.current_map_id == id and not manager.is_transitioning():
			await process_frame
			await process_frame
			return
		await process_frame
	_check(false,"Did not reach " + id)

func _step(dir: Vector2i) -> void:
	var hero := manager.player
	if hero.try_move(dir) and is_instance_valid(hero):
		hero.advance(1.0)

func _shot(stem: String) -> void:
	if not native or out.is_empty():
		return
	for f in 4: await process_frame
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(out.path_join(stem+".png")) == OK,"Captured " + stem)

func _check(ok: bool,what: String) -> void:
	if not ok and not issues.has(what): issues.append(what)

func _done() -> void:
	for what in issues: push_error(what)
	print("Mauville–Route 111–Winstrate: %d failures (%s)." % [issues.size(),DisplayServer.get_name()])
	quit(0 if issues.is_empty() else 1)

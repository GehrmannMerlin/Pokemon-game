extends SceneTree
## Standalone fixed-angle study. Pass -- --capture to save two views.
const Manager = preload("res://scripts/maps/map_manager.gd")
var manager = Manager.new()
var stage := Node3D.new()
var sheet: Image
var bark := Color("77503c")
var p
var houses := []

func _initialize():
	start.call_deferred()

func start():
	manager.configure_player(&"male", "Preview")
	root.add_child(manager)
	await process_frame
	if not await manager.open_map(&"starter_town", &"town_arrival"):
		quit(1)
		return
	p = manager._perspective
	p.add_child(stage)
	sheet = p._object_sheet(&"starter_town").get_image()
	if sheet.is_compressed():
		sheet.decompress()
	house(32,144,0,80)
	house(208,144,112,80)
	house(48,272,192,112)
	for cell in [[7,8],[12,8],[6,17],[15,13]]:
		var x = cell[0]*16
		var z = cell[1]*16+10
		block(stage,x+1,0,z-3,14,14,3,Color("526078"))
		face(stage,x,0,z+0.1,16,16,Rect2i(1056,0,16,16))
		shade(stage,x+11,z,20,8)
	forest()
	p._object_shadow_material.albedo_color = Color(.32,.35,.55,1)
	RenderingServer.frame_pre_draw.connect(sync)
	if "--capture" in OS.get_cmdline_user_args():
		manager.set_physics_process(false)
		for shot in [["square",10,12],["home",5,10],["path",10,6],["side",9,8]]:
			manager.player.snap_to_cell(Vector2i(shot[1],shot[2]),Vector2i.DOWN)
			for i in 5:
				await RenderingServer.frame_post_draw
			print(root.get_texture().get_image().save_png("res://previews/story-map-3d/sample_"+shot[0]+".png"))
		quit()

func sync():
	var active = manager.current_map_id == &"starter_town" and p._debug_layer == "All"
	stage.visible = active
	p._object_root.visible = not active
	p._object_shadow_root.visible = not active
	if active:
		for shadow in p._shadows.values():
			shadow.rotation.y = -.5
			shadow.position += Vector3(6,0,4)
			shadow.scale *= Vector3(2.1,1,0.85)
	if not active:
		return
	var preview = p._previews.get(&"starter_town")
	if not preview:
		return
	stage.position = Vector3(preview.position.x,0,preview.position.y)
	for view in p._previews.values():
		if view.map_data.get("map_role")!="overworld" or view.has_meta("sample_border"):
			continue
		view.set_meta("sample_border",true)
		var border = view.get_node_or_null("BorderGround")
		if border:
			for cell in border.get_used_cells():
				border.set_cell(cell,0,Vector2i(1,0))
			view.get_node("BorderDetail").hide()
	if not preview.has_meta("restored"):
		preview.set_meta("restored",true)
		for v in p._object_data(&"starter_town").clear:
			var c = Vector2i(v[0],v[1])
			if c in [Vector2i(5,9),Vector2i(14,9),Vector2i(7,17)] or int(preview.map_data.grid[c.y][c.x].metatile_id)==4:
				for layer in ["ground","props","foreground"]:
					var src = manager.current_map_view.get(layer)
					preview.get(layer).set_cell(c,src.get_cell_source_id(c),src.get_cell_atlas_coords(c))
	var pos = manager.player.position
	for h in houses:
		h[0].transparency = 0.78 if pos.x>h[1]-6 and pos.x<h[1]+h[3]+6 and pos.y<h[2]-60 and pos.y>h[2]-112 else 0.0

func material(color, rect=Rect2i()):
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = color
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	if rect.size.x:
		m.albedo_texture = ImageTexture.create_from_image(sheet.get_region(rect))
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	return m

func mesh(parent,shape,center,mat):
	var n = MeshInstance3D.new()
	n.mesh = shape
	n.material_override = mat
	parent.add_child(n)
	n.position = center
	return n

func block(parent,x,y,z,w,h,d,col):
	var box = BoxMesh.new()
	box.size = Vector3(w,h,d)
	return mesh(parent,box,Vector3(x+w*.5,y+h*.5,z+d*.5),material(col))

func face(parent,x,y,z,w,h,r):
	var q = QuadMesh.new()
	q.size = Vector2(w,h)
	return mesh(parent,q,Vector3(x+w*.5,y+h*.5,z),material(Color.WHITE,r))

func shade(parent,x,z,w,d):
	var s = p._create_object_shadow()
	s.reparent(parent,false)
	s.position = Vector3(x,0.06,z)
	s.scale = Vector3(w,1,d)

func house(x,z,u,w):
	var group = Node3D.new()
	stage.add_child(group)
	block(group,x,-.3,z-64,w,33,64,Color("59546b"))
	for side in [-1,1]:
		var edge = x if side<0 else x+w
		var wall = face(group,edge-32,-.1,z-32,64,32.5,Rect2i(u,48,48,32))
		wall.rotation.y = side*PI/2
		wall.position.x += side*.12
		wall.material_override.albedo_color = Color("e2e2ee") if side<0 else Color("b2aac3")
		for post in [0,32,63]:
			block(group,edge-.55,0,z-post-1,1.1,32,1.2,Color("655e73"))
		block(group,edge-.45,0,z-64,.9,2,64,Color("655d6d"))
		block(group,edge-.5,28,z-64,1,3,64,Color("59536b"))
	face(group,x,-.1,z+.25,w,32.3,Rect2i(u,48,w,32))
	var rise = 19 if w==80 else 10
	var trim = Color("654556") if w==80 else Color("525769")
	block(group,x-4,31,z-68,w+8,3,72,trim)
	block(group,x-4,33,z+4,w+8,1,0.6,Color("d59874") if w==80 else Color("ebe9bf"))
	block(group,x,29,z+.35,w,2,.2,Color("777083"))
	if w==112:
		var top = face(group,x-4,0,z-32,120,72,Rect2i(240,0,64,48))
		for edge in [x-4,x+w+2]:
			block(group,edge,34.3,z-68,2,1.3,72,Color("62627a"))
		top.rotation.x = -PI/2
		top.position.y = 34.2
		block(group,x+13,34.3,z-64,30,2,30,Color("595777"))
		var vent = CylinderMesh.new()
		vent.top_radius = 11
		vent.bottom_radius = 11
		vent.height = 8
		mesh(group,vent,Vector3(x+28,39,z-50),material(Color("74768f")))
		var lid = face(group,x+16,0,z-50,24,24,Rect2i(208,0,24,24))
		lid.rotation.x = -PI/2
		lid.position.y = 43.1
	else:
		var a = Vector3(x-4,34,z+4)
		var b = Vector3(x+w+4,34,z+4)
		var c = Vector3(x+w+4,34,z-68)
		var d = Vector3(x-4,34,z-68)
		var l = Vector3(x+14,55,z-32)
		var r = Vector3(x+w-14,55,z-32)
		var tiles = material(Color.WHITE,Rect2i(u+16,12,48,19))
		tiles.vertex_color_use_as_albedo = true
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for plane in [[a,b,r,l,1.0],[c,d,l,r,0.86],[b,c,r,r,0.65],[d,a,l,l,0.81]]:
			for i in [0,1,2,2,3,0]:
				var pt = plane[i]
				st.set_uv(Vector2((pt.x-x)/48 if plane[2]!=plane[3] else pt.z/48,(55-pt.y)/19))
				st.set_color(Color.WHITE.darkened(1.0-plane[4]))
				st.add_vertex(pt)
		mesh(group,st.commit(),Vector3.ZERO,tiles)
		block(group,x+13,54.5,z-34,w-26,2.6,4,trim)
		block(group,x+13,57,z-34,w-26,1,4,Color("ffce85"))
	for n in group.get_children():
		houses.append([n,x,z,w])
	shade(stage,x+w*.5,z-31,w+19,83)
	var polygon = SurfaceTool.new()
	polygon.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for point in [[0,0],[20,13],[w,0],[w+20,13],[w,-64],[w+20,-51]]:
		polygon.add_vertex(Vector3(x+point[0],.12,z+point[1]))
	var ink = material(Color(.14,.12,.30,.24))
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh(stage,polygon.commit(),Vector3.ZERO,ink)

func forest():
	var tree = Node3D.new()
	stage.add_child(tree)
	block(tree,-4,0,-4,8,15,8,Color("463840"))
	block(tree,-3,0,4,6,14,.5,bark)
	block(tree,-3,0,4.6,2,12,.3,Color("a17853"))
	# Bow the original leaf pattern over three overlapping curved shells.
	var leaves = sheet.get_region(Rect2i(496,0,32,29))
	leaves.convert(Image.FORMAT_RGBA8)
	for y in 29:
		for x in 32:
			var c = leaves.get_pixel(x,y)
			if c.b8>c.r8 or c.g8<70 or (y<4 and absf(x-15.5)>9+y):
				leaves.set_pixel(x,y,Color.TRANSPARENT)
	var tex = ImageTexture.create_from_image(leaves)
	for layer in 3:
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 12:
			for j in 8:
				for v in [0,1,2,2,1,3]:
					var u = (i+(v%2))/12.0
					var t = (j+(v>>1))/8.0
					var dx = u*2-1
					var radius = [16.8,16.1,13.7][layer]
					var height = [26,32,36][layer]
					var depth = 4*(1-dx*dx)+sin(PI*t)*3-6+layer*1.7
					st.set_uv(Vector2(u,t))
					st.add_vertex(Vector3(dx*radius,height-t*19-4*dx*dx,depth+(t-.5)*12))
		var m = material([Color("93ab96"),Color("cfdecd"),Color.WHITE][layer])
		m.albedo_texture = tex
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mesh(tree,st.commit(),Vector3.ZERO,m)
	shade(tree,7,5,40,29)
	shade(tree,1,0,18,12)
	var rng = RandomNumberGenerator.new()
	rng.seed = 51
	for row in range(-8,16):
		for col in range(-8,16):
			if row<=0 and (col==5 or (row<=-2 and col==6)): continue
			if row>=0 and row<10 and col>=0 and col<10:
				if row==0 or row==9 or (row==1 and col in [0,9]) or (row==8 and col==9):
					pass
				else: continue
			var t = tree.duplicate()
			stage.add_child(t)
			t.position = Vector3(16+32*col+rng.randf_range(-1.2,1.2),0,16+32*row+rng.randf_range(-1,1))
			t.scale.y = rng.randf_range(.82,1.08) if row!=9 else .73
	tree.queue_free()




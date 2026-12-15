extends CanvasLayer
## One world unit per DataMap cell. All interaction stays in GridActor.
var world := SubViewport.new()
var camera := Camera3D.new()
var town: Node2D
var actors := {}
var art := Image.create(384,320,false,Image.FORMAT_RGBA8)
var surface := SurfaceTool.new()
var occluders := {}
var leaves: ShaderMaterial
var faded: StandardMaterial3D
var material := StandardMaterial3D.new()

func _ready() -> void:
	layer = 1
	town = get_parent().current_map_view
	var panel := SubViewportContainer.new()
	panel.stretch = true
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	world.own_world_3d = true
	world.msaa_3d = Viewport.MSAA_2X
	panel.add_child(world)
	world.add_child(camera)
	camera.fov = 28
	camera.rotation_degrees.x = -44
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("bee6eb")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d6e3ff")
	env.ambient_light_energy = 0.82
	camera.environment = env
	var sun := DirectionalLight3D.new()
	world.add_child(sun)
	sun.rotation_degrees = Vector3(-50,-112,0)
	sun.light_color = Color("fff1d4")
	sun.light_energy = 0.22
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 42
	sun.shadow_bias = 0.12
	material.roughness = 1.0
	material.metallic_specular = 0.0
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_prepare_art()
	material.albedo_color = Color(.94,.93,.94)
	material.albedo_texture = ImageTexture.create_from_image(art)
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	faded = material.duplicate()
	faded.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	faded.albedo_color.a = .16
	_build_environment()
	_process(0)

func _build_environment() -> void:
	_landscape()
	_house(2,4,5)
	_east_house()
	_house(3,12,7)

func _position_camera(focus: Vector2) -> void:
	camera.position = Vector3(focus.x,0,minf(focus.y - 0.75,15.4)) + camera.basis.z * 29.9

func _process(_delta: float) -> void:
	var manager := get_parent()
	visible = manager.is_visible_in_tree() and not manager.is_debug_enabled()
	if not visible or not is_instance_valid(manager.player): return
	var focus: Vector2 = manager.player.position / 16.0
	_position_camera(focus)
	if leaves: leaves.set_shader_parameter("player_xz",focus)
	for house: MeshInstance3D in occluders:
		var footprint: Rect2 = occluders[house]
		house.material_override = faded if footprint.has_point(focus) else material
	for actor in town.entities.get_children():
		var source := actor.get_node_or_null("ActorSprite") as Sprite2D
		if source == null: continue
		if not actors.has(actor):
			var body := preload("res://scenes/story/pixel_actor_3d.gd").new()
			world.add_child(body)
			actors[actor] = body
		actors[actor].sync_frame(actor,source,camera)

# Compose the same metatiles as DataMap. Reserve the right strip for reusable
# ground, foliage and side textures, leaving the source atlases untouched.
func _map_pixels(size:int,height:int = -1) -> Image:
	var sheets: Array[Image] = []
	for id in 3:
		var source := town.ground.tile_set.get_source(id) as TileSetAtlasSource
		var sheet := source.texture.get_image()
		if sheet.is_compressed(): sheet.decompress()
		sheet.convert(Image.FORMAT_RGBA8)
		sheets.append(sheet)
	for y in range(size if height<0 else height):
		for x in size:
			var cell: Dictionary = town.map_data.grid[y][x]
			var tile := int(cell.metatile_id)
			var region := Rect2i(tile%16*16,(tile>>4)*16,16,16)
			var pos := Vector2i(x,y)*16
			art.blit_rect(sheets[0],region,pos)
			art.blend_rect(sheets[1 if int(cell.layer_type)==1 else 2],region,pos)
	return sheets[0]

func _prepare_art() -> void:
	var ground_sheet := _map_pixels(20)
	var grass := Rect2i(16,0,16,16)
	art.blit_rect(ground_sheet,grass,Vector2i(320,0))
		# The second grass sample carries a soft contact shadow at the trunk.
	for y in 32:
		for x in 32:
			var base := art.get_pixel(320+x%16,y%16)
			var radius := Vector2((x-16.0)/16,(y-18.0)/14).length()
			var shade := 1.0-smoothstep(.22,1.0,radius)
			art.set_pixel(320+x,64+y,base.lerp(Color("164f38"),.76*shade))
	var palette := {}
	for y in 16:
		for x in 16: palette[art.get_pixel(320+x,y)] = true
	for y in 320:
		for x in 320:
			if palette.has(art.get_pixel(x,y)): art.set_pixel(x,y,Color.TRANSPARENT)
	# Keep the original front-facing pixel artwork. Its irregular edge and
	# baked highlights must not be wrapped or stretched around a sphere.
	for variant in 8:
		var origin := Vector2i(320+(variant%2)*32,100+(variant>>1)*36)
		for y in 33:
			for x in 32:
				var edge := sin(x*.87+variant)+.55*sin(x*1.9)
				var tier := 0 if y<10+edge else (1 if y<19+edge else 2)
				var u := (x-15.5-sin(variant*4.7+y*.1))/15.35
				var v := (y-16.3)/16.1
				var radius := u*u+v*v+.035*sin(y*.8+x*.5)
				if radius>1.0+.075*sin(y*1.7+variant)+.06*edge: continue
				var dx := roundi(3*sin(variant*2.7+tier*4)*(1-u*u))
				var sx := clampi(x+dx,0,31)
				if (variant+tier)%2==1: sx=31-sx
				var sy := clampi(y-[0,7,10][tier],0,22)
				var c := art.get_pixel(sx,sy)
				if c.a<.5 or c.b>c.r*1.2: c=Color("315d22")
				var light := clampf(.62-.23*u-.4*v-.21*radius,0,1)
				c *= Color(.69+.4*light,.75+.29*light,.8+.11*light)
				if absf(y-10-edge)<1 or absf(y-19-edge)<1: c=c.darkened(.17)
				if radius>.89: c=c.darkened(.22)
				art.set_pixelv(origin+Vector2i(x,y),c)
	var bark := [Color("503430"),Color("754633"),Color("996041"),Color("b87c50")]
	for y in 16:
		for x in 32:
			var vein := sin(x*1.77+.4*sin(y*.5+x))
			art.set_pixel(320+x,268+y,bark[clampi(roundi(1.35+vein+.45*cos(y+x)),0,3)])

func _finish() -> MeshInstance3D:
	surface.generate_normals()
	var instance := MeshInstance3D.new()
	instance.mesh = surface.commit()
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	world.add_child(instance)
	return instance

# Corners in image order, clockwise from top left.
func _patch(rect: Rect2, a: Vector3,b: Vector3,c: Vector3,d: Vector3, tint := Color.WHITE) -> void:
	var points := [a,b,c,d]
	var uv := [rect.position, Vector2(rect.end.x,rect.position.y), rect.end, Vector2(rect.position.x,rect.end.y)]
	surface.set_color(tint)
	for i in [0,1,2,0,2,3]:
		surface.set_uv(uv[i]/Vector2(384,320))
		surface.add_vertex(points[i])

func _strip(rect: Rect2,x: float,width: float,top: Vector2,bottom: Vector2) -> void:
	var a := Vector3(x,top.x,top.y)
	var d := Vector3(x,bottom.x,bottom.y)
	var span := Vector3.RIGHT*width
	_patch(rect,a,a+span,d+span,d)

func _house(x:int,y:int,w:int) -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var front := float(y+5)
	var lab := w==7
	var eave := 52 if lab else 54
	var px := x*16
	var py := y*16
	var width := w*16
	# Pixel rows at ridge, upper roof, fascia, lower roof and sill.
	var rows := [0,12,49,52,80] if lab else [0,14,37,44,54,80]
	var profile := [Vector2(2.8,front-4),Vector2(2.78,front-3.35),Vector2(2.16,front+.08),Vector2(1.98,front+.08),Vector2(0,front)] if lab else [
		Vector2(2.85,front-4),Vector2(2.85,front-3.23),Vector2(2.36,front-1.18),
		Vector2(1.96,front-1.18),Vector2(1.8,front+.12),Vector2(0,front)]
	for i in range(rows.size()-1):
		_strip(Rect2(px,py+rows[i],width,rows[i+1]-rows[i]),x,w,profile[i],profile[i+1])
	# Recess the upper storey behind the eight transparent pixels flanking
	# the ridge. The lower returns start at the first opaque side tiles.
	var brick := Rect2(px+6,py+eave+7,4,12)
	var inset := .23 if lab else .14
	var back := front-4
	var low := 1.8 if not lab else 1.98
	var rear := back if lab else front-3.05
	var wall_width := w-2*inset
	_strip(brick,x+inset,wall_width,Vector2(low,rear),Vector2(0,rear))
	for side in [x+inset,x+w-inset]:
		_patch(brick,Vector3(side,low,rear),Vector3(side,low,front),Vector3(side,0,front),Vector3(side,0,rear),Color(.78,.8,.88))
	var margin := inset if lab else .57
	_strip(brick,x+margin,w-2*margin,profile[0],Vector2(0,back))
	for side in [x+margin,x+w-margin]:
		for i in 2:
			var a := Vector3(side,profile[i].x,profile[i].y)
			var b := Vector3(side,profile[i+1].x,profile[i+1].y)
			_patch(brick,a,b,Vector3(side,low,b.z),Vector3(side,low,a.z))
		if not lab:
			_patch(brick,Vector3(side,low,back),Vector3(side,low,rear),Vector3(side,0,rear),Vector3(side,0,back))
	occluders[_finish()] = Rect2(x-.25,y-2.8,w+.5,3.82)

# Closed solid with an independent front graphic and shaded edge texels.
func _block(center:Vector3,size:Vector3,face:Rect2,edge:Rect2) -> void:
	var a := center-size*.5
	var b := a+Vector3.RIGHT*size.x
	var c := b+Vector3.BACK*size.z
	var d := a+Vector3.BACK*size.z
	var h := Vector3.UP*size.y
	_patch(face,d+h,c+h,c,d)
	_patch(edge,a+h,b+h,c+h,d+h)
	_patch(edge,b+h,a+h,a,b)
	_patch(edge,a+h,d+h,d,a,Color(.7,.75,.86))
	_patch(edge,c+h,b+h,b,c,Color(.7,.75,.86))
	_patch(edge,d,c,b,a)

func _sign(x:int,y:int) -> void:
	var pos := Vector3(x+.5,0,y+.60)
	var uv := Vector2(x,y)*16
	var rim := Rect2(uv+Vector2(7.2,12.2),Vector2(.6,.6))
	var silver := Rect2(uv+Vector2(7.2,2.2),Vector2(.6,.6))
	for dx in [-.34,.34]:
		_block(pos+Vector3(dx,.26,0),Vector3(.13,.52,.18),rim,silver)
		_block(pos+Vector3(dx,.055,0),Vector3(.23,.11,.42),rim,rim)
	_block(pos+Vector3(0,.79,0),Vector3(.96,.84,.24),rim,rim)
	_block(pos+Vector3(0,.79,.136),Vector3(.84,.73,.044),Rect2(uv+Vector2(1,2),Vector2(14,11)),silver)
	_block(pos+Vector3(0,1.245,0),Vector3(1,.09,.34),silver,silver)

func _crown(variant:int) -> ArrayMesh:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var origin := Vector2(320+(variant%2)*32,100+(variant>>1)*36)
	var rings := [0,5,9,10,14,18,19,24,29,33]
	# Joined folds give the three tiers separate depth without gaps or
	# intersecting transparent planes. All tiers rotate about the same root.
	var depth := [-.48,-.32,-.15,-.16,.01,.13,.11,.23,.22,.16]
	var points: Array[Vector3] = []
	for j in rings.size():
		var t := float(rings[j])/33
		for k in 9:
			var u := (k-4)/4.0
			var h := .38+1.90*(1-t)+.04*sin(variant+u*4+t*6)
			points.append(Vector3(u*.96+.07*sin(variant)*(1-t),h,depth[j]-.13*u*u*sin(t*PI)))
	for j in range(rings.size()-1):
		for k in 8:
			var p := j*9+k
			var rect := Rect2(origin+Vector2(k*4,rings[j]),Vector2(4,rings[j+1]-rings[j]))
			_patch(rect,points[p],points[p+1],points[p+10],points[p+9])
	surface.generate_normals()
	surface.index()
	var mesh := surface.commit()
	mesh.custom_aabb=AABB(Vector3(-1.2,0,-1.2),Vector3(2.4,2.5,2.4))
	return mesh

func _wood_mesh(shadow_only:bool) -> ArrayMesh:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile := [Vector2(0,1.42),Vector2(.64,1.18),Vector2(.76,.94),Vector2(0,.68)] if shadow_only else [
		Vector2(0,1.04),Vector2(.19,.99),Vector2(.215,.34),Vector2(.29,.09),Vector2(.28,0),Vector2(0,0)]
	var previous: Array[Vector3] = []
	for j in profile.size():
		var ring: Array[Vector3] = []
		for i in 16:
			var angle := TAU*i/16
			var r:float = profile[j].x
			var h:float = profile[j].y
			r *= 1+maxf(0,1-h/.34)*pow(maxf(0,cos(angle*4)),2)*.44
			ring.append(Vector3(sin(angle)*r,h,cos(angle)*r))
		if j>0:
			for i in 16:
				var k := (i+1)%16
				_patch(Rect2(320+i*2,268+(j-1)*3,2,3),previous[i],previous[k],ring[k],ring[i])
		previous=ring
	surface.generate_normals()
	surface.index()
	return surface.commit()

func _batch(mesh:ArrayMesh,poses:Array,paint:Material,mode:int) -> void:
	var batch := MultiMeshInstance3D.new()
	var multi := MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.mesh=mesh
	multi.instance_count=poses.size()
	for i in poses.size(): multi.set_instance_transform(i,poses[i])
	batch.multimesh=multi
	batch.material_override=paint
	batch.cast_shadow=mode
	world.add_child(batch)

func _forest() -> void:
	leaves=ShaderMaterial.new()
	leaves.shader=preload("res://scenes/story/leaf_billboard.gdshader")
	leaves.set_shader_parameter("atlas",material.albedo_texture)
	var groups := {}
	var trunks := []
	for j in range(-9,16):
		for i in range(-8,18):
			var x := i*2+1
			var z := j*2+1
			if not _woodland(x,z): continue
			var key := hash(Vector2i(x,z))
			var variant := key%8
			if not groups.has(variant): groups[variant]=[]
			var width := .97+.05*sin(key*.75)
			var basis := Basis.from_scale(Vector3(width,.98+.065*cos(key*.37),width))
			var root := Vector3(x,0,z+.13)
			groups[variant].append(Transform3D(basis,root))
			trunks.append(Transform3D(basis.rotated(Vector3.UP,key%360*PI/180),root))
	for variant in groups:
		_batch(_crown(variant),groups[variant],leaves,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_batch(_wood_mesh(false),trunks,material,GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	# A fixed invisible canopy casts the sun shadow independently of camera yaw.
	_batch(_wood_mesh(true),trunks,material,GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)

func _woodland(x:int,z:int) -> bool:
	if z==19 and x>0 and x<20: return false
	if z<2 and x==11: return false
	if z>=2 and z<18 and x>0 and x<20:
		return (z==3 and x in [1,19]) or (z==17 and x==19)
	return true

func _landscape() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in range(-20,34):
		for x in range(-18,38):
			var ground := Rect2(320.16,.16,15.68,15.68)
			if _woodland(x|1,y|1):
				ground.position += Vector2((x&1)*16,64+(y&1)*16)
			var a := Vector3(x,-.01,y)
			_patch(ground,a,a+Vector3.RIGHT,a+Vector3(1,0,1),a+Vector3.BACK,Color(.83,.88,.89))
	for y in 20:
		for x in 20:
			var tile := int(town.map_data.grid[y][x].metatile_id)
			var rect := Rect2(x*16,y*16,16,16)
			if tile==3:
				_sign(x,y)
			elif tile==4:
				var h := .55
				_strip(rect,x,1,Vector2(h,y+.22),Vector2(0,y+.98))
			elif tile==513:
				_strip(rect,x,1,Vector2(0,y),Vector2(0,y+1))
	_finish()
	_forest()

# Trial for the east house only. Source rectangle (208,64,80,80).
func _east_house() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var plaster := Rect2(249,125,6,14)
	var trim := Rect2(233,100,8,2)
	_strip(Rect2(208,118,80,26),13,5,Vector2(1.76,9),Vector2(0,9))
	for i in 10:
		_strip(plaster,13.04+i*.492,.492,Vector2(1.76,5),Vector2(0,5))
	for x in [13.04,17.96]:
		for i in 8:
			var z := 5.0+i*.5
			_patch(plaster,Vector3(x,1.76,z),Vector3(x,1.76,z+.5),Vector3(x,0,z+.5),Vector3(x,0,z),Color(.8,.78,.75))
		for z in [5.09,8.91]:
			_block(Vector3(x,.855,z),Vector3(.085,1.71,.16),trim,Rect2(214,120,3,18))
		for h in [.06,1.58]:
			_block(Vector3(x,h,7),Vector3(.075,.12,4),trim,trim)
	# Lower eaves wrap around the second storey. Keep the two narrow
	# side bands off the main roof, even where they share image rows.
	for side in 2:
		var x := 13.0 if side==0 else 17.5
		var u := 208+72*side
		_strip(Rect2(u,81,8,8),x,.5,Vector2(1.82,4.88),Vector2(2.29,6.9))
		_strip(Rect2(u,89,8,7),x,.5,Vector2(2.29,6.9),Vector2(2.29,7.1))
		_strip(Rect2(u,96,8,13),x,.5,Vector2(2.29,7.1),Vector2(1.99,8.36))
	_strip(Rect2(216,109,64,7),13.5,4,Vector2(1.82,4.88),Vector2(1.99,5.64))
	_strip(Rect2(208,109,80,7),13,5,Vector2(1.99,8.36),Vector2(1.82,9.12))
	for z in [4.88,9.12]:
		_strip(Rect2(208,116,80,2),13,5,Vector2(1.82,z),Vector2(1.71,z))
	_strip(trim,13,5,Vector2(1.71,4.88),Vector2(1.71,9.12))
	for z in [5.48,8.36]:
		_strip(trim,13.5,4,Vector2(2.4,z),Vector2(2.4,z+.16))
	for z in [5.64,8.36]:
		_strip(Rect2(216,102,64,7),13.5,4,Vector2(2.41,z),Vector2(1.99,z))
	# The far pitch (rows 1..8) is compressed in the original projection.
	# Restore its run behind the ridge. Only rows 16..35 face the street.
	_strip(Rect2(216,65,64,8),13.5,4,Vector2(2.52,5.48),Vector2(3.29,6.91))
	_strip(Rect2(216,80,64,20),13.5,4,Vector2(3.29,7.09),Vector2(2.52,8.52))
	for z in [5.48,8.52]:
		_strip(Rect2(216,100,64,2),13.5,4,Vector2(2.52,z),Vector2(2.40,z))
	_block(Vector3(15.5,3.32,7),Vector3(4.04,.15,.29),Rect2(216,74,64,5),Rect2(216,69,64,3))
	_gable(13,18,[Vector2(1.82,4.88),Vector2(2.29,6.9),Vector2(2.29,7.1),Vector2(1.99,8.36),Vector2(1.82,9.12)],1.71,Rect2(249,125,6,14))
	_gable(13.5,17.5,[Vector2(2.52,5.48),Vector2(3.29,6.91),Vector2(3.29,7.09),Vector2(2.52,8.52)],1.99,plaster)
	# Local oblique projection: hold the door plane at z=9, expose the west
	# return as the roof recedes and leave the map camera and grid unchanged.
	var house := _finish()
	var facade := Vector3(15.5,0,9)
	var shape := Basis(Vector3.RIGHT,Vector3.UP*1.24,Vector3(.13,0,1))
	house.transform = Transform3D(shape,facade-shape*facade)
	occluders[house]=Rect2(12.36,1.0,5.89,4.02)

func _gable(left:float,right:float,profile:Array,base:float,wall:Rect2) -> void:
	for x in [left,right]:
		for i in profile.size()-1:
			var a:Vector2=profile[i]
			var b:Vector2=profile[i+1]
			var p := Vector3(x,a.x,a.y)
			var q := Vector3(x,b.x,b.y)
			_patch(wall,p,q,Vector3(x,base,b.y),Vector3(x,base,a.y),Color(.78,.76,.73))
			var offset := Vector3.RIGHT*(.008 if x==right else -.008)
			_patch(Rect2(217,81,3,15),p+offset,q+offset,q+offset-Vector3.UP*.1,p+offset-Vector3.UP*.1)

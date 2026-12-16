extends CanvasLayer
## One world unit per DataMap cell. All interaction stays in GridActor.

const MAY_HOUSE_V3 := preload("res://assets/maps/emerald/models/may-house-v3.glb")
const BIRCH_LAB := preload("res://assets/maps/emerald/models/birch-lab.glb")
const V3_DOOR_PLANE := Vector3(-1.0725, 0.0, 1.96)
static var _house_gameplay_mesh: ArrayMesh
static var _lab_gameplay_mesh: ArrayMesh
var world: SubViewport
var camera: Camera3D
var terrain := Node3D.new()
var linked_route: CanvasLayer
var linked_oldale: CanvasLayer
var linked_route_102: CanvasLayer
var linked_route_103: CanvasLayer
var linked_petalburg: CanvasLayer
var linked_route_104: CanvasLayer
var linked_rustboro: CanvasLayer
var linked_route_115: CanvasLayer
var linked_route_116: CanvasLayer
var linked_verdanturf: CanvasLayer
var linked_route_117: CanvasLayer
var linked_mauville: CanvasLayer
var linked_route_118: CanvasLayer
var linked_route_110: CanvasLayer
var linked_route_111: CanvasLayer
var linked_slateport: CanvasLayer
var town: Node2D
var actors := {}
var art_margin_x := 320
var art := Image.create(384,320,false,Image.FORMAT_RGBA8)
var surface := SurfaceTool.new()
var occluders := {}
var _east_building: MeshInstance3D
var _west_building: MeshInstance3D
var _house_faded: StandardMaterial3D
var _lab_building: MeshInstance3D
var _lab_faded: StandardMaterial3D
var leaves: ShaderMaterial
var faded: StandardMaterial3D
var material := StandardMaterial3D.new()

func _ready() -> void:
	if world != null:
		# The adjacent map supplies its own atlas and geometry, not another
		# viewport, light rig, camera or frame loop.
		set_process(false)
		_prepare_terrain()
		return
	layer = 1
	if town == null:
		town = get_parent().current_map_view
	world = SubViewport.new()
	camera = Camera3D.new()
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
	_configure_daylight()
	_prepare_terrain()
	for adjacent: CanvasLayer in _outdoor_neighbors():
		_attach_neighbor(adjacent)
	_process(0)

func _outdoor_neighbors() -> Array[CanvasLayer]:
	return [linked_route, linked_oldale, linked_route_102, linked_route_103, linked_petalburg,
		linked_route_104, linked_rustboro, linked_route_115, linked_route_116, linked_verdanturf, linked_route_117, linked_mauville, linked_route_118,
		linked_route_110, linked_route_111, linked_slateport]


func presents_map(id: StringName) -> bool:
	if town != null and town.map_id == id:
		return true
	for adjacent: CanvasLayer in _outdoor_neighbors():
		if adjacent != null and adjacent.town.map_id == id:
			return true
	return false

func _attach_neighbor(view: CanvasLayer) -> void:
	if view == null:
		return
	view.world = world
	view.camera = camera
	view.actors = actors
	var offset: Vector2 = (view.town.position - town.position) / 16.0
	view.terrain.position = Vector3(offset.x, 0, offset.y)
	add_child(view)

# A door changes the player instance, not the 17 connected outdoor grids.
# Keep their meshes alive, but stop both the viewport and script updates.
func park_outdoors() -> void:
	set_process(false)
	visible = false
	world.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for actor in actors.keys():
		if not is_instance_valid(actor) or not actor.is_inside_tree():
			actors[actor].hide()
			actors[actor].queue_free()
			actors.erase(actor)


func resume_outdoors() -> void:
	set_process(true)
	world.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_process(0)


func _prepare_terrain() -> void:
	terrain.name = town.map_id
	world.add_child(terrain)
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

# A bright sky fills the shade, while the slightly warm sun still models
# roofs, foliage and the ground. Only one light casts shadows.
func _configure_daylight() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("bee6eb")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("edf2f5")
	env.ambient_light_energy = 0.72
	camera.environment = env
	var sun := DirectionalLight3D.new()
	sun.name = "TownSun"
	sun.rotation_degrees = Vector3(-58, -112, 0)
	sun.light_color = Color("fff5e2")
	sun.light_energy = .19
	sun.light_specular = 0.0
	sun.shadow_enabled = true
	sun.shadow_opacity = .69
	sun.shadow_blur = 2.2
	sun.directional_shadow_max_distance = 42
	sun.shadow_bias = .12
	world.add_child(sun)
	var bounce := DirectionalLight3D.new()
	bounce.name = "TownSkyBounce"
	bounce.rotation_degrees = Vector3(-25, 60, 0)
	bounce.light_color = Color("f3f6ff")
	bounce.light_energy = .045
	bounce.light_specular = 0.0
	bounce.shadow_enabled = false
	world.add_child(bounce)


func _build_environment() -> void:
	_landscape()
	_west_building = _v3_house(&"PlayerHomeV3", 5.5, true, Rect2(1.75, 1.2, 5.5, 3.82))
	_east_building = _v3_house(&"MayHouseV3", 14.5, false, Rect2(12.36, 1.0, 5.89, 4.02))
	_birch_lab()

func _position_camera(focus: Vector2) -> void:
	camera.position = Vector3(focus.x, 0, focus.y - 0.75) + camera.basis.z * 29.9

func _process(_delta: float) -> void:
	var manager := get_parent()
	visible = manager.is_visible_in_tree() and not manager.is_debug_enabled()
	if not visible or not is_instance_valid(manager.player): return
	# Keep a stable origin even when GridActor is reparented on the last
	# substep. The camera, canopy shader and actor bodies all use this space.
	var focus: Vector2 = (manager.player.position + manager.current_map_view.position - town.position) / 16.0
	_position_camera(focus)
	# The 28-degree camera sees ~15 ground cells north and ~10 per side
	# at unit aspect. Pad for tall props, cast shadows and fast edge steps.
	# Terrain is already placed: never bake geometry on a walking frame.
	var viewport_size := world.get_visible_rect().size
	var reach := Vector2(maxf(22, 11 * viewport_size.x / maxf(viewport_size.y, 1) + 6), 22)
	var nearby := Rect2(focus - reach, reach * 2)
	if town == manager.current_map_view or _touches_view(nearby):
		_sync_terrain(focus)
	for adjacent: CanvasLayer in _outdoor_neighbors():
		if adjacent != null and (adjacent.town == manager.current_map_view or adjacent._touches_view(nearby)):
			adjacent._sync_terrain(focus)


func _touches_view(area: Rect2) -> bool:
	var origin := Vector2(terrain.position.x, terrain.position.z)
	return area.intersects(Rect2(origin, Vector2(town.map_size_pixels) / 16.0))


func _sync_terrain(focus: Vector2) -> void:
	if leaves: leaves.set_shader_parameter("player_xz",focus)
	var local_focus := focus - Vector2(terrain.position.x, terrain.position.z)
	for house: MeshInstance3D in occluders:
		var footprint: Rect2 = occluders[house]
		var hide_house := footprint.has_point(local_focus)
		if house == _east_building or house == _west_building:
			house.material_override = _house_faded if hide_house else null
		elif house == _lab_building:
			house.material_override = _lab_faded if hide_house else null
		else:
			house.material_override = faded if hide_house else material
	for actor in town.entities.get_children():
		var source := actor.get_node_or_null("ActorSprite") as Sprite2D
		if source == null: continue
		if not actors.has(actor):
			var body := preload("res://scenes/story/pixel_actor_3d.gd").new()
			world.add_child(body)
			actors[actor] = body
		actors[actor].sync_frame(actor,source,camera)
		actors[actor].position += terrain.position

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
	var w := int(town.map_data.width)
	var h := int(town.map_data.height)
	art_margin_x = maxi(320, w * 16)
	art = Image.create(art_margin_x + 64, maxi(320, h * 16), false, Image.FORMAT_RGBA8)
	var ground_sheet := _map_pixels(w, h)
	var grass := Rect2i(16,0,16,16)
	art.blit_rect(ground_sheet,grass,Vector2i(art_margin_x,0))
		# The second grass sample carries a soft contact shadow at the trunk.
	for y in 32:
		for x in 32:
			var base := art.get_pixel(art_margin_x+x%16,y%16)
			var radius := Vector2((x-16.0)/16,(y-18.0)/14).length()
			var shade := 1.0-smoothstep(.22,1.0,radius)
			art.set_pixel(art_margin_x+x,64+y,base.lerp(Color("164f38"),.76*shade))
	var palette := {}
	for y in 16:
		for x in 16: palette[art.get_pixel(art_margin_x+x,y)] = true
	for y in h * 16:
		for x in w * 16:
			if palette.has(art.get_pixel(x,y)): art.set_pixel(x,y,Color.TRANSPARENT)
	# Keep the original front-facing pixel artwork. Its irregular edge and
	# baked highlights must not be wrapped or stretched around a sphere.
	var canopy_source := Vector2i.ZERO
	if w > 20 or h > 20:
		for y in h - 1:
			for x in w - 1:
				var cell: Dictionary = town.map_data.grid[y][x]
				var below: Dictionary = town.map_data.grid[y + 1][x]
				if int(cell.metatile_id) in [468, 470] and int(below.metatile_id) in [476, 478, 484, 486]:
					canopy_source = Vector2i(x, y) * 16
					break
			if canopy_source != Vector2i.ZERO:
				break
	for variant in 8:
		var origin := Vector2i(art_margin_x+(variant%2)*32,100+(variant>>1)*36)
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
				var c := art.get_pixelv(canopy_source + Vector2i(sx, sy))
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
			art.set_pixel(art_margin_x+x,268+y,bark[clampi(roundi(1.35+vein+.45*cos(y+x)),0,3)])

func _finish() -> MeshInstance3D:
	surface.generate_normals()
	var instance := MeshInstance3D.new()
	instance.mesh = surface.commit()
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	terrain.add_child(instance)
	return instance

# Corners in image order, clockwise from top left.
func _patch(rect: Rect2, a: Vector3,b: Vector3,c: Vector3,d: Vector3, tint := Color.WHITE) -> void:
	var points := [a,b,c,d]
	var uv := [rect.position, Vector2(rect.end.x,rect.position.y), rect.end, Vector2(rect.position.x,rect.end.y)]
	surface.set_color(tint)
	for i in [0,1,2,0,2,3]:
		surface.set_uv(uv[i] / Vector2(art.get_size()))
		surface.add_vertex(points[i])

func _strip(rect: Rect2,x: float,width: float,top: Vector2,bottom: Vector2) -> void:
	var a := Vector3(x,top.x,top.y)
	var d := Vector3(x,bottom.x,bottom.y)
	var span := Vector3.RIGHT*width
	_patch(rect,a,a+span,d+span,d)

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
	var origin := Vector2(art_margin_x+(variant%2)*32,100+(variant>>1)*36)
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
				_patch(Rect2(art_margin_x+i*2,268+(j-1)*3,2,3),previous[i],previous[k],ring[k],ring[i])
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
	terrain.add_child(batch)

# Godot culls a MultiMesh as one bounding box. Split only the two dense
# trunk and shadow batches, not the eight already smaller leaf variants.
# This preserves every transform and lets the renderer reject far strips.
func _wood_batch(mesh: ArrayMesh, poses: Array, paint: Material, mode: int) -> void:
	var groups := {}
	for pose: Transform3D in poses:
		var key := Vector2i(floori(pose.origin.x / 12.0), floori(pose.origin.z / 12.0))
		if not groups.has(key):
			groups[key] = []
		groups[key].append(pose)
	for group: Array in groups.values():
		_batch(mesh, group, paint, mode)


func _forest() -> void:
	leaves=ShaderMaterial.new()
	leaves.shader=preload("res://scenes/story/leaf_billboard.gdshader")
	leaves.set_shader_parameter("atlas",material.albedo_texture)
	var groups := {}
	var trunks := []
	for j in range(0 if linked_route != null else -9, 16):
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
	_wood_batch(_wood_mesh(false),trunks,material,GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	# A fixed invisible canopy casts the sun shadow independently of camera yaw.
	_wood_batch(_wood_mesh(true),trunks,material,GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)

func _woodland(x:int,z:int) -> bool:
	if z==19 and x>0 and x<20: return false
	if z<2 and x==11: return false
	if z>=2 and z<18 and x>0 and x<20:
		return (z==3 and x in [1,19]) or (z==17 and x==19)
	return true

func _landscape() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Route 101 owns every row north of the seam, including the side forest.
	for y in range(0 if linked_route != null else -20, 34):
		for x in range(-18,38):
			var ground := Rect2(art_margin_x+.16,.16,15.68,15.68)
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

# Reuse the same fixed V3 mesh; reflect only the west house so its door
# stays to the right of the window. Each doorway matches the authored
# grid exactly rather than moving either warp to fit the visual.
func _v3_house(node_name: StringName, entrance_x: float, mirrored: bool, footprint: Rect2) -> MeshInstance3D:
	if _house_gameplay_mesh == null:
		_house_gameplay_mesh = _batch_building_scene(MAY_HOUSE_V3)
	if _house_faded == null:
		var house_material := _house_gameplay_mesh.surface_get_material(0) as StandardMaterial3D
		_house_faded = house_material.duplicate()
		_house_faded.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_house_faded.albedo_color.a = .16
	var house := MeshInstance3D.new()
	house.name = node_name
	house.mesh = _house_gameplay_mesh
	var facing := Basis.from_scale(Vector3(-1, 1, 1)) if mirrored else Basis.IDENTITY
	var entrance := Vector3(entrance_x, 0.0, 9.0)
	house.transform = Transform3D(facing, entrance - facing * V3_DOOR_PLANE)
	house.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	terrain.add_child(house)
	occluders[house] = footprint
	return house

# Lab doorway sits one cell east of its model pivot and two south of it.
# The facade at z=17 still meets the original warp; colliders and event
# data stay entirely in the original map.
func _birch_lab() -> void:
	if _lab_gameplay_mesh == null:
		_lab_gameplay_mesh = _batch_building_scene(BIRCH_LAB)
	var lab_material := _lab_gameplay_mesh.surface_get_material(0) as StandardMaterial3D
	_lab_faded = lab_material.duplicate()
	_lab_faded.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_lab_faded.albedo_color.a = .16
	_lab_building = MeshInstance3D.new()
	_lab_building.name = "ProfessorBirchLab"
	_lab_building.mesh = _lab_gameplay_mesh
	_lab_building.position = Vector3(6.5, 0.0, 15.0)
	_lab_building.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	terrain.add_child(_lab_building)
	occluders[_lab_building] = Rect2(2.75, 9.2, 7.5, 3.82)

static func _batch_building_scene(scene: PackedScene) -> ArrayMesh:
	var imported := scene.instantiate() as Node3D
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	var original := _batch_house_part(imported, Transform3D.IDENTITY, batch)
	batch.set_material(original)
	var mesh := batch.commit()
	imported.free()
	return mesh

# Batch the original shared material and authored triangles once. Neither
# this mesh nor its transform is changed by the follow camera.
static func _batch_house_part(node: Node3D, parent_transform: Transform3D, batch: SurfaceTool) -> Material:
	var transform := parent_transform * node.transform
	var part := node as MeshInstance3D
	var source_material: Material
	if part and part.mesh:
		for i in part.mesh.get_surface_count():
			batch.append_from(part.mesh, i, transform)
			source_material = part.mesh.surface_get_material(i)
	for child in node.get_children():
		if child is Node3D:
			var child_material := _batch_house_part(child, transform, batch)
			if child_material != null:
				source_material = child_material
	return source_material

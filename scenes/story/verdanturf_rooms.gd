extends "res://scenes/story/oldale_interior.gd"
## All coordinates are in source 16px cells. Use the shared model only
## where the full Verdanturf composite exactly matches the Oldale layout.
const Maps := preload("res://scripts/maps/map_catalog.gd")
const LOBBY := &"verdanturf_battle_tent_lobby"
const WANDA := &"verdanturf_wanda_house"
const SLATE := Color("414a6a")
const LINEN := Color("b4b4a4")
const BRASS := Color("bdb431")
const SKY := Color("acdee6")
const AVOCADO := Color("a4cd6a")
const CORAL := Color("ee9473")
const SCARLET := Color("cd4152")
const RUBY := Color("de6a62")
const WARM := Color("ffde83")
const RUG := Color("ffcd8b")

var lobby := false
var wanda := false
var small_frames := {}

func _prepare_art() -> void:
	super()
	shop = town.map_id == &"verdanturf_mart"
	upper = town.map_id == &"verdanturf_center_2f"
	clinic = upper or town.map_id == &"verdanturf_center"
	lobby = town.map_id == LOBBY
	wanda = town.map_id == WANDA

func _position_camera(focus: Vector2) -> void:
	if not (lobby or wanda):
		super(focus)
		return
	var center := Vector3(w*.5+(focus.x-w*.5)*.04,0,rows*.5-.04+(focus.y-rows*.5)*.045)
	camera.position = center + camera.basis.z*(30.68 if wanda else 25.17)

func _build_environment() -> void:
	super()
	_prepare_small_objects()

func _shell() -> void:
	if lobby:
		_lobby_shell()
	elif wanda:
		_wanda_shell()
	else:
		super()

func _house() -> void:
	if lobby:
		_lobby()
	elif wanda:
		_wanda_house()
	else:
		super()

func _exit_mat(x: int, z: int,lip: Color) -> void:
	_top(Rect2(x*16,z*16,32,16),x,z,2,1,.012)
	_box(Vector3(x+1,-.08,z+1.09),Vector3(2.04,.16,.23),lip)
	_group("ExitMat")

func _wanda_shell() -> void:
	_box(Vector3(8.5,-.185,4.53),Vector3(17.44,.34,7.35),SLATE)
	_box(Vector3(8.5,-.092,8.19),Vector3(17.45,.11,.061),BRASS)
	for z in range(1,rows):
		for x in w:
			var uv := Rect2(7*16,4*16,16,16)
			if x==0: uv = Rect2(0,4*16,16,16)
			if z==1: uv = Rect2(5*16,32,16,16)
			_top(uv,x,z,1,1,0)
	_box(Vector3(8.5,1.36,.77),Vector3(17.42,2.72,.48),CERAMIC)
	_box(Vector3(8.5,.25,1.04),Vector3(17.42,.5,.12),SAGE)
	_box(Vector3(8.5,.49,1.075),Vector3(17.42,.08,.13),LINEN)
	_box(Vector3(8.5,.14,1.075),Vector3(17.42,.075,.13),SLATE)
	_box(Vector3(8.5,2.7,.79),Vector3(17.47,.15,.57),LINEN)
	_box(Vector3(8.5,2.79,.8),Vector3(17.52,.09,.64),Color.WHITE)
	for x in [-.1,17.1]:
		for tier in 3:
			var h := 2.56-.68*tier
			_box(Vector3(x,h*.5,1.045+.39*tier),Vector3(.22,h,.402),CERAMIC)
			_box(Vector3(x,h,1.045+.39*tier),Vector3(.26,.09,.411),Color.WHITE)
		_box(Vector3(x,.215,4.99),Vector3(.24,.43,6.17),CERAMIC)
		_box(Vector3(x,.45,4.99),Vector3(.26,.1,6.17),SAGE)

func _wanda_house() -> void:
	_exit_mat(7,7,APRICOT)
	# The partition runs from the north wall to row 5, leaving the open
	# walkway across row 6. Give the viewer an actual wall end and cap.
	_box(Vector3(12.5,1.19,1.68),Vector3(.82,2.38,1.36),CERAMIC)
	_box(Vector3(12.5,2.42,1.68),Vector3(.86,.102,1.37),Color.WHITE)
	_box(Vector3(12.5,.78,4.14),Vector3(.82,1.56,3.56),CERAMIC)
	_box(Vector3(12.5,.17,4.15),Vector3(.86,.34,3.6),SAGE)
	_box(Vector3(12.5,1.59,4.17),Vector3(.88,.1,3.69),Color.WHITE)
	_box(Vector3(12.5,.35,5.965),Vector3(.82,.092,.08),SKY)
	_group("BedroomDoorway")
	for x in [7,16]:
		_box(Vector3(x+.5,1.58,1.096),Vector3(.94,1.23,.13),SLATE,Rect2(x*16,8,16,16))
		_box(Vector3(x+.5,.93,1.18),Vector3(1.02,.11,.25),Color.WHITE)
		_box(Vector3(x+.5,2.22,1.16),Vector3(.98,.093,.21),PEACH)
		# Slightly bowed fabric folds at the edge of the original panes.
		for side in [-1,1]:
			_bevel(Vector3(x+.5+side*.416,1.73,1.196),Vector3(.12,.88,.105),PEACH,.036)
			_box(Vector3(x+.5+side*.392,1.31,1.23),Vector3(.15,.085,.109),LACQUER)
	_group("Windows")
	_wanda_kitchen()
	_wanda_case()
	_wanda_bed()
	_bevel(Vector3(4,.008,5),Vector3(5.74,.016,3.73),RUG,.29)
	for row in [3,6]:
		_top(Rect2(16,16*row,96,16),1,row,6,1,.018)
	for col in [1,6]:
		_top(Rect2(16*col,64,16,32),col,4,1,2,.018)
	_group("Rug")
	# The model shares the actual teacup footprint with Oldale's table.
	_dining_table(4,true)
	terrain.get_child(terrain.get_child_count()-1).name = "FamilyDining"
	for chair in [Vector3i(2,4,-1),Vector3i(2,5,-1),Vector3i(5,5,1),Vector3i(11,3,1),Vector3i(16,5,1)]:
		_dining_chair(chair.x,chair.y,chair.z)
	_group("DiningChairs")
	_plant(.5,7.5)
	_plant(16.5,7.5)

func _wanda_kitchen() -> void:
	# Actual source order is sink, fridge, then the three-drawer hutch.
	_box(Vector3(1,.43,1.57),Vector3(1.96,.86,.88),GRAIN,Rect2(0,32,32,7))
	_box(Vector3(1,.92,1.57),Vector3(1.99,.14,.96),CERAMIC)
	_bevel(Vector3(.65,1.013,1.56),Vector3(1,.042,.68),BLUE_GRAY,.086)
	_bevel(Vector3(.65,1.036,1.56),Vector3(.84,.024,.55),LINEN,.075)
	_box(Vector3(.61,1.255,1.2),Vector3(.085,.49,.09),STEEL)
	_box(Vector3(.61,1.483,1.346),Vector3(.088,.084,.385),Color.WHITE)
	_box(Vector3(.61,1.425,1.49),Vector3(.087,.17,.094),STEEL)
	for i in 3:
		_bevel(Vector3(1.56,1.019+i*.055,1.56),Vector3(.43,.051,.43),Color.WHITE if i!=1 else LINEN,.13)
	_box(Vector3(2.5,1.11,1.55),Vector3(.93,2.22,.92),CERAMIC,Rect2(32,18,16,21))
	_box(Vector3(2.5,2.23,1.55),Vector3(.985,.1,.99),Color.WHITE)
	for h in [.68,1.68]:
		_box(Vector3(2.21,h,2.04),Vector3(.066,.31,.1),SLATE)
	_box(Vector3(3.77,.94,1.53),Vector3(1.39,1.88,.86),BEECH,Rect2(49,18,22,21))
	_box(Vector3(3.77,1.91,1.53),Vector3(1.46,.13,.92),PINE)
	for i in 3:
		_box(Vector3(3.77,.33+i*.48,1.986),Vector3(1.28,.056,.095),GRAIN)
		for x in [3.36,3.77,4.18]:
			_box(Vector3(x,.47+i*.48,2.033),Vector3(.09,.068,.077),LEMON)
	_group("Kitchen")

func _wanda_case() -> void:
	_box(Vector3(11,1.04,1.18),Vector3(1.86,2.08,.22),SLATE,Rect2(161,19,30,19))
	for x in [10.08,11.92]:
		_box(Vector3(x,1.055,1.565),Vector3(.14,2.11,.88),SAGE)
	for h in [.1,1,1.87]:
		_box(Vector3(11,h,1.55),Vector3(1.96,.13,.88),SAGE)
	_box(Vector3(11,2.07,1.57),Vector3(1.98,.12,.95),SKY)
	_box(Vector3(11,2.15,1.57),Vector3(1.87,.045,.91),Color.WHITE)
	for level in 2:
		for i in 10:
			var h := .52+.065*((i+level)%4)
			var color:Color = [PINE,SLATE,BEECH,LINEN,CERAMIC][(i*3+level)%5]
			_box(Vector3(10.24+.166*i,.17+level*.9+h*.5,1.68),Vector3(.14,h,.49),color)
	_box(Vector3(13.5,.59,1.55),Vector3(.95,1.18,.87),Color("6a8b31"),Rect2(209,24,14,15))
	_box(Vector3(13.5,1.22,1.55),Vector3(.98,.13,.95),AVOCADO)
	_box(Vector3(13.5,.56,2),Vector3(.95,.076,.097),Color("6a8b31"))
	_group("Bookshelf")

func _wanda_bed() -> void:
	# The original bed starts just north of the blocked mattress cell.
	var cx := 15.5
	for x in [cx-.56,cx+.56]:
		for z in [2.18,3.63]:
			_box(Vector3(x,.18,z),Vector3(.12,.36,.12),SLATE)
	_bevel(Vector3(cx,.28,2.92),Vector3(1.4,.19,1.78),SLATE,.09)
	_box(Vector3(cx,.52,2.08),Vector3(1.37,.98,.15),Color("8b8b8b"))
	_box(Vector3(cx,1.019,2.08),Vector3(1.43,.1,.19),BRASS)
	_bevel(Vector3(cx,.44,2.91),Vector3(1.33,.21,1.66),PEARL,.08)
	_bevel(Vector3(cx,.63,2.38),Vector3(.88,.21,.4),Color.WHITE,.13)
	_bevel(Vector3(cx,.65,3.27),Vector3(1.36,.29,1.13),Color("e6def6"),.12)
	_bevel(Vector3(cx,.808,3.25),Vector3(1.29,.057,1.09),Color.WHITE,.09)
	_bevel(Vector3(cx,.84,2.8),Vector3(1.38,.11,.21),PEARL,.055)
	_group("WandasBed",Rect2(14.72,1.3,1.56,.76))

func _lobby_shell() -> void:
	# The two clipped corners remain empty. Clean alternating lavender
	# metatiles come from row 7, where no furniture or reflections are baked.
	var base := PackedVector2Array([Vector2(-.08,.48),Vector2(13.08,.48),Vector2(13.08,8.53),
		Vector2(11.04,10.14),Vector2(1.96,10.14),Vector2(-.08,8.53)])
	_extrude(base,-.36,-.015,SLATE,BLUE_GRAY)
	for z in range(1,10):
		for x in w:
			var uv := Rect2((x+z)%2*16+16,112,16,16)
			if z>=8 and x in [0,1,11,12]:
				_lobby_corner(base,Vector2(x,z),uv)
			else:
				_top(uv,x,z,1,1,0)
	for side: Vector2 in [Vector2(0,5.48),Vector2(7.54,13)]:
		var length := side.y-side.x
		var cx := (side.y+side.x)*.5
		_box(Vector3(cx,1.51,.72),Vector3(length,3.02,.56),PEARL)
		_box(Vector3(cx,.18,1.035),Vector3(length,.36,.13),TANGERINE)
		_box(Vector3(cx,2.87,1.068),Vector3(length,.17,.15),TANGERINE)
		_box(Vector3(cx,2.99,.85),Vector3(length+.04,.09,.58),PEARL)
	for x in [.95,1.95,2.95,3.95,4.95,8.05,9.05,10.05,11.05,12.05]:
		_box(Vector3(x,1.57,1.028),Vector3(.075,2.47,.088),Color("cdbdc5"))
		_box(Vector3(x,.48,1.064),Vector3(.15,.45,.12),PEARL.darkened(.09))
	for x in [-.05,13.05]:
		_box(Vector3(x,.15,5.05),Vector3(.16,.3,6.55),TANGERINE)
		_box(Vector3(x,.31,5.03),Vector3(.2,.08,6.51),CORAL)

func _lobby_corner(footprint: PackedVector2Array,cell: Vector2, uv: Rect2) -> void:
	# Clip each corner tile independently. This keeps the source checks
	# matched to the floor and avoids overlapping coplanar patches.
	var tile := PackedVector2Array([cell,cell+Vector2.RIGHT,cell+Vector2.ONE,cell+Vector2.DOWN])
	for cut in Geometry2D.intersect_polygons(footprint,tile):
		var tris := Geometry2D.triangulate_polygon(cut)
		surface.set_color(Color.WHITE)
		for i in range(0,tris.size(),3):
			var a := cut[tris[i]]
			var b := cut[tris[i+1]]
			var c := cut[tris[i+2]]
			if (b-a).cross(c-a)<0:
				var saved := b
				b = c
				c = saved
			for p:Vector2 in [a,b,c]:
				surface.set_uv((uv.position+Vector2.ONE*.08+(p-cell)*15.84)/Vector2(art.get_size()))
				surface.add_vertex(Vector3(p.x,0,p.y))

func _lobby() -> void:
	_exit_mat(6,9,CORAL)
	_lobby_door()
	_arch(false)
	_arch(true)
	for side in [false,true]:
		_desk(side)
	_notice()
	_pc(11.5,4.78,Vector2(176,56))
	_group("PC",Rect2(11,3.23,1,.86))

func _lobby_door() -> void:
	_box(Vector3(6.5,1.5,.83),Vector3(2.09,3,.7),BLUE_GRAY)
	_box(Vector3(6.5,2.99,.85),Vector3(2.08,.09,.58),PEARL)
	_box(Vector3(6.5,2.91,1.14),Vector3(1.96,.2,.26),Color.WHITE)
	_box(Vector3(6.5,2.69,1.19),Vector3(1.88,.21,.13),Color("bdcde6"))
	for sign_x: int in [-1,1]:
		var x := 6.5+.445*sign_x
		_box(Vector3(x,1.18,1.198),Vector3(.846,2.29,.148),SLATE,Rect2(94 if sign_x<0 else 105,10,9,20))
		_box(Vector3(x,1.04,1.293),Vector3(.82,.255,.06),RUBY)
		_box(Vector3(x-sign_x*.2,1.034,1.34),Vector3(.185,.17,.069),Color.WHITE)
		var post := 6.5+sign_x*.976
		_box(Vector3(post,1.23,1.14),Vector3(.18,2.46,.31),SLATE)
		_box(Vector3(post,1.051,1.313),Vector3(.16,.81,.08),CORAL)
	_group("HallDoor")

func _arch(mirrored: bool) -> void:
	# The source tent curve is an orange fabric rib, not a flat painted
	# column. Give it an inner light band, dark seam and capped extrusion.
	var path: Array[Vector3] = [
		Vector3(.51,.16,4.77),Vector3(.5,.64,4.68),Vector3(.49,1.41,4.23),
		Vector3(.54,2.13,3.68),Vector3(.68,2.84,2.99),Vector3(.95,3.36,2.41),
		Vector3(1.32,3.73,1.81),Vector3(1.89,3.9,1.28),Vector3(2.60,3.97,.86),
	]
	for i in path.size():
		if mirrored: path[i].x = 13-path[i].x
	for i in path.size()-1:
		var a := path[i]
		var b := path[i+1]
		_arch_strip(a,b,-.43,.43,.275,CORAL)
		var direction := -1.0 if mirrored else 1.0
		_arch_strip(a,b,-.416*direction,-.264*direction,.307,SCARLET)
		_arch_strip(a,b,-.24*direction,-.155*direction,.301,RUBY)
		_arch_strip(a,b,.275*direction,.405*direction,.300,PEACH)
	var foot := Vector3(.5 if not mirrored else 12.5,.13,4.69)
	_bevel(foot,Vector3(.95,.26,.47),CORAL,.09)
	_bevel(foot+Vector3.UP*.14,Vector3(.912,.075,.43),RUBY,.08)
	_group("ArchEast" if mirrored else "ArchWest",Rect2(10.88 if mirrored else 0,2.1,2.12,2.5))

func _arch_strip(a: Vector3,b: Vector3,left: float,right: float,depth: float,color: Color) -> void:
	var low := Vector3(minf(left,right),0,depth)
	var high := Vector3(maxf(left,right),0,depth)
	_patch(SOLID,a+low,a+high,b+high,b+low,color)
	if absf(right-left)<.8: return
	var back := Vector3.BACK*(depth+.19)
	_patch(SOLID,a+low,a+low-back,b+low-back,b+low,color.darkened(.24))
	_patch(SOLID,a+high-back,a+high,b+high,b+high-back,color.darkened(.19))
	_patch(SOLID,a+high-back,a+low-back,b+low-back,b+high-back,color.darkened(.24))
	if a.y<.2:
		_patch(SOLID,a+low-back,a+high-back,a+high,a+low,color.darkened(.1))
	if b.y>3.93:
		_patch(SOLID,b+low,b+high,b+high-back,b+low-back,color.lightened(.08))

func _desk(right: bool) -> void:
	# This notched polygon matches the yellow L silhouette on the source
	# grid, including the rounded outside corners and narrow center aisle.
	var footprint := PackedVector2Array([Vector2(2.12,1.94),Vector2(3.84,1.94),Vector2(3.94,2.09),
		Vector2(3.94,2.68),Vector2(3.78,2.8),Vector2(2.95,2.8),Vector2(2.95,4.46),Vector2(3.03,4.72),
		Vector2(3.27,4.88),Vector2(5.8,4.88),Vector2(5.94,5.03),Vector2(5.94,5.77),Vector2(5.8,5.9),
		Vector2(3.2,5.9),Vector2(2.72,5.77),Vector2(2.33,5.49),Vector2(2.12,5.12),Vector2(2.06,4.72),
		Vector2(2.06,2.08)])
	if right:
		for i in footprint.size():
			footprint[i].x = 13-footprint[i].x
		footprint.reverse()
	_extrude(footprint,.025,.16,BLUE_GRAY,BLUE_GRAY)
	_extrude(footprint,.16,.61,PEARL,PEARL)
	_extrude(footprint,.61,.717,Color("62627b"),BLUE_GRAY)
	_extrude(footprint,.717,.821,PEARL,PEARL)
	_extrude(footprint,.821,.916,Color.WHITE,Color.WHITE)
	var inset := Geometry2D.offset_polygon(footprint,-.053)
	if not inset.is_empty(): _extrude(inset[0],.916,.965,WARM,WARM)
	_group("DeskEast" if right else "DeskWest",Rect2(7.06 if right else 2.07,3.97,3.87,1.01))

func _notice() -> void:
	for dx in [-.34,.34]:
		_box(Vector3(4.49+dx,.25,6),Vector3(.101,.5,.1),BLUE_GRAY)
	_box(Vector3(4.49,.66,6),Vector3(1.78,1.04,.17),SLATE,Rect2(58,82,28,17))
	_box(Vector3(4.49,1.229,6.01),Vector3(1.8,.09,.18),Color("bdac52"))
	for dx in [-.89,.89]:
		_box(Vector3(4.49+dx,.65,6.017),Vector3(.071,1.12,.19),SAGE)
	_group("Notice",Rect2(3.55,5.04,1.91,.6))

func _extrude(outline: PackedVector2Array, bottom: float, top_y: float, cap: Color, side: Color) -> void:
	var tris := Geometry2D.triangulate_polygon(outline)
	surface.set_color(cap)
	surface.set_uv((SOLID.position+Vector2(.5,.5))/Vector2(art.get_size()))
	for i in range(0,tris.size(),3):
		var a := outline[tris[i]]
		var b := outline[tris[i+1]]
		var c := outline[tris[i+2]]
		if (b-a).cross(c-a)<0:
			var saved := b
			b = c
			c = saved
		for p in [a,b,c]:
			surface.add_vertex(Vector3(p.x,top_y,p.y))
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i+1)%outline.size()]
		var da := Vector3(a.x,bottom,a.y)
		var db := Vector3(b.x,bottom,b.y)
		var h := Vector3.UP*(top_y-bottom)
		var normal := (b-a).normalized()
		_patch(SOLID,db+h,da+h,da,db,side.darkened(.06+.1*absf(normal.y)))
	# Close the underside for the exposed lip at the cutaway edge, but
	# leave intermediate stacked desk layers as shared volumes.
	if bottom<0:
		surface.set_color(side.darkened(.32))
		surface.set_uv((SOLID.position+Vector2(.5,.5))/Vector2(art.get_size()))
		for i in range(0,tris.size(),3):
			var a := outline[tris[i+2]]
			var b := outline[tris[i+1]]
			var c := outline[tris[i]]
			if (b-a).cross(c-a)>0:
				var saved := b
				b = c
				c = saved
			for p in [a,b,c]: surface.add_vertex(Vector3(p.x,bottom,p.y))

func _prepare_small_objects() -> void:
	# Imported sheets for two original 16px NPCs are empty, while the
	# index still points to the intact source art. Substitute only here.
	var objects: Dictionary = get_parent()._character_index.get("objects",{})
	for event: Dictionary in town.map_data.npc_events:
		if String(event.graphics_id) not in ["OBJ_EVENT_GFX_LITTLE_BOY","OBJ_EVENT_GFX_PIKACHU"]: continue
		var item: Dictionary = objects.get(event.graphics_id,{})
		var actor: Node = town.entities.get_node_or_null(String(event.id))
		if actor==null or item.is_empty(): continue
		var raw := load(Maps.resolve_resource_path(item.output)) as Texture2D
		if raw == null: continue
		var img := raw.get_image()
		if img.is_compressed(): img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		var atlas := Image.create(128,512,false,Image.FORMAT_RGBA8)
		for row in 4:
			var col: int = [0,2,1,2][row] if img.get_width()>=48 else 0
			var frame := img.get_region(Rect2i(col*16,0,16,16))
			if row==3 and col==2: frame.flip_x()
			atlas.blit_rect(frame,Rect2i(0,0,16,16),Vector2i(56,row*128+67))
		small_frames[actor] = ImageTexture.create_from_image(atlas)

func _sync_terrain(focus: Vector2) -> void:
	super(focus)
	for actor in small_frames:
		if not actors.has(actor): continue
		var proxy: Node3D = actors[actor]
		if proxy.body.mesh==null and proxy.visible:
			var row := GridActor.FACINGS.find(actor.facing)
			proxy.body.mesh = proxy._relief(small_frames[actor],Rect2i(0,row*128,128,128))
			proxy.contact.visible = proxy.pose==0

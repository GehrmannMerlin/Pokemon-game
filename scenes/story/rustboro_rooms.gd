extends "res://scenes/story/oldale_interior.gd"
## Rustboro residences use the GenericBuilding metatile vocabulary. Read the
## actual grid so the apartment floors retain their own plans and furnishings.
## The shop and both clinic composites match their Oldale counterparts.

const MapCatalog := preload("res://scripts/maps/map_catalog.gd")
const SUNFLOWER := Color("ded552")
const BUTTER := Color("f6f6a4")
const OLIVE := Color("7b7331")
const BRASS := Color("bdb431")
const SLATE := Color("414a6a")
const LINEN := Color("b4b4a4")
const SKY := Color("acdee6")
const AVOCADO := Color("a4cd6a")
const TWIG := Color("6a8b31")
const RUG := Color("ffcd8b")
const ASCEND := 0x20b
const DESCEND := 0x219
const CLEAR_TILE := 0x32c
const RUG_CORNER := 0x37b
const EXIT_TILE := 0x34c
const SPINE := 0x2d7
const RETURN_WALL := 0x29e

var bed_head := Vector2i(-1,-1)
var small_frames := {}

func _prepare_art() -> void:
	super()
	shop = town.map_id == &"rustboro_mart"
	upper = town.map_id == &"rustboro_center_2f"
	clinic = upper or town.map_id == &"rustboro_center"

func _position_camera(focus: Vector2) -> void:
	if clinic or shop:
		super(focus)
		return
	var center := Vector3(w*.5,0,rows*.5-.18)
	center.x += (focus.x-w*.5)*.045
	center.z += (focus.y-rows*.5)*.055
	camera.position = center + camera.basis.z * maxf(21.4,w*1.81)

func _setup_lighting() -> void:
	super()
	if not (clinic or shop):
		camera.environment.ambient_light_energy = .76

func _tile(x: int,z: int) -> int:
	return int(town.map_data.grid[z][x].metatile_id)

func _shell() -> void:
	if clinic or shop:
		super()
		return
	# Preserve checker size and colour but remove all painted furniture,
	# walls and cast shadows below their solid replacements.
	var floor_uv := Rect2()
	for z in range(2,rows):
		for x in w:
			if _tile(x,z)==CLEAR_TILE:
				floor_uv = Rect2(x*16,z*16,16,16)
				break
		if floor_uv.has_area(): break
	_box(Vector3(w*.5,-.185,(rows+2.19)*.5),Vector3(w+.43,.34,rows-1.81),SLATE)
	for z in range(2,rows):
		for x in w:
			_top(floor_uv,x,z,1,1,0)
	# Openings go all the way through both the north wall and the floor.
	var edge := 0.0
	for x in w:
		if _tile(x,1) in [ASCEND,DESCEND]:
			_wall_span(edge,x-.23,floor_uv)
			edge = x+1.23
	_wall_span(edge,w,floor_uv)
	for x in [-.1,w+.1]:
		_box(Vector3(x,1.36,.83),Vector3(.23,2.72,.57),SUNFLOWER)
		for i in 3:
			var h := 2.65-i*.74
			_box(Vector3(x,h*.5,1.25+.35*i),Vector3(.22,h,.35),SUNFLOWER)
			_box(Vector3(x,h,1.25+.35*i),Vector3(.25,.1,.36),Color.WHITE)
		_box(Vector3(x,.2,(rows+2.13)*.5),Vector3(.21,.4,rows-2.13),SUNFLOWER)
		_box(Vector3(x,.42,(rows+2.13)*.5),Vector3(.24,.09,rows-2.13),BUTTER)
	_box(Vector3(w*.5,-.095,rows+.19),Vector3(w+.43,.115,.045),BRASS)

func _wall_span(left: float,right: float,uv: Rect2) -> void:
	var cx := (left+right)*.5
	var span := right-left
	_box(Vector3(cx,-.185,1.25),Vector3(span,.34,1.5),SLATE)
	for x in range(floori(left),ceili(right)):
		var start := maxf(x,left)
		var width := minf(x+1,right)-start
		_top(Rect2(uv.position.x+(start-x)*16,uv.position.y,width*16,16),start,1,width,1,0)
	_box(Vector3(cx,1.34,.75),Vector3(span,2.68,.5),SUNFLOWER)
	_patch(SOLID,Vector3(left,2.59,1.006),Vector3(right,2.59,1.006),
		Vector3(right,.36,1.006),Vector3(left,.36,1.006),SUNFLOWER)
	_box(Vector3(cx,.19,1.035),Vector3(span,.38,.11),OLIVE)
	_box(Vector3(cx,.17,1.095),Vector3(span,.075,.034),SLATE)
	_box(Vector3(cx,.385,1.055),Vector3(span,.075,.15),LINEN)
	_box(Vector3(cx,2.53,1.02),Vector3(span,.09,.08),OLIVE)
	_box(Vector3(cx,2.68,.76),Vector3(span,.18,.61),BUTTER)
	_box(Vector3(cx,2.79,.76),Vector3(span,.1,.65),Color.WHITE)

func _house() -> void:
	# Wall furniture is anchored at the first cell of each multi-tile prop.
	for x in w:
		match _tile(x,0):
			0x339,0x33a: _window(x)
			0x379: _books(x)
			0x366: _cupboard(x)
			0x378: _sink(x)
			SPINE: _divider(x)
		match _tile(x,1):
			ASCEND,DESCEND: _stairs(x,_tile(x,1)==ASCEND)
			0x348,0x349: _cabinet(x,_tile(x,1)==0x349)
			0x34a: _media(x)
			0x354: _sofa(x,3 if _tile(x+1,1)==0x337 else 2)
	for z in range(2,rows):
		for x in w:
			match _tile(x,z):
				RUG_CORNER: _rug(x,z)
				EXIT_TILE: _exit_mat(x,z)
				RETURN_WALL: _partition(x,z)
				0x34e,0x34f: _plant(x+.5,z+.5)
				0x321: _bed(x,z)
				0x37e: _long_table(x,z)
				0x36a: _plank_table(x,z)
				0x248,0x368:
					# Only the breakfast table in apartment A has a cup.
					if _tile(x+1,z)==0x249:
						_square_table(x,z,true)
					else:
						_square_table(x,z)
	for z in range(2,rows):
		for x in w:
			match _tile(x,z):
				0x344,0x2e1: _dining_chair(x,z,-1)
				0x345,0x2e2: _dining_chair(x,z,1)
	if not seats.is_empty(): _group("DiningChairs")
	_prepare_residents()

func _stairs(tile_x: int,up: bool) -> void:
	var x := tile_x+.5
	# Recess the descending flight below ground. Both flights leave the
	# actual north warp tile reachable, including the two-way middle landing.
	_box(Vector3(x,.89,-.1),Vector3(1.46,3.76,.18),SLATE)
	for dir in [-1,1]:
		_box(Vector3(x+dir*.705,.92,.55),Vector3(.075,3.75,1.18),OLIVE)
		_box(Vector3(x+dir*.685,1.16,1.075),Vector3(.11,2.32,.2),OLIVE)
		_box(Vector3(x+dir*.68,2.3,1.1),Vector3(.14,.14,.21),BRASS)
	_box(Vector3(x,2.47,.73),Vector3(1.46,.58,.59),SUNFLOWER)
	_box(Vector3(x,2.79,.46),Vector3(1.46,.1,1.25),Color.WHITE)
	_box(Vector3(x,2.23,1.095),Vector3(1.46,.18,.19),BRASS)
	for i in 9:
		var h := (.15 if up else -.11)*i+.012
		var z := 1.89-i*.22
		_box(Vector3(x,(h-1)*.5,z),Vector3(1.39,h+1,.22),OLIVE)
		_box(Vector3(x,h,z),Vector3(1.37,.05,.217),SUNFLOWER if up else BRASS)
		_box(Vector3(x,h+.021,z+.087),Vector3(1.37,.024,.035),BUTTER if up else SUNFLOWER)
	_group("StairsUp" if up else "StairsDown")

func _divider(x: int) -> void:
	# Full-width spine stepping down towards the camera, ending one cell
	# short of the facade. The corridor passes around its foot, not through it.
	for i in 7:
		var h := 2.63 if i<2 else 1.83
		_box(Vector3(x+.5,h*.5,i+1.5),Vector3(.78,h,1),SUNFLOWER)
		_box(Vector3(x+.5,h,i+1.5),Vector3(.83,.12,1),Color.WHITE)
		_box(Vector3(x+.5,.13,i+1.5),Vector3(.82,.26,1),OLIVE)
	_box(Vector3(x+.5,.26,8.02),Vector3(.78,.08,.07),LINEN)
	_group("Divider")

func _partition(left: int,z: int) -> void:
	var length := w-left
	var cx := left+length*.5
	# Set the wall at the front of its two-cell footprint. A narrower
	# cornice lets the player see the chairs in the recessed room beyond.
	_box(Vector3(cx,.12,z+1),Vector3(length,.24,1.94),OLIVE)
	_box(Vector3(cx,.88,z+1.46),Vector3(length,1.76,.91),SUNFLOWER)
	_box(Vector3(cx,.31,z+1.47),Vector3(length,.16,1.0),OLIVE)
	_box(Vector3(cx,.395,z+1.47),Vector3(length,.07,1.02),LINEN)
	_box(Vector3(cx,1.77,z+1.46),Vector3(length,.1,.96),BUTTER)
	_box(Vector3(cx,1.85,z+1.46),Vector3(length,.09,.99),Color.WHITE)
	_group("Partition",Rect2(left-.18,z-1.98,length+.18,1.98))

func _exit_mat(x: int,z: int) -> void:
	_top(Rect2(16*x,16*z,32,16),x,z,2,1,.012)
	_group("ExitMat")

func _rug(x: int,z: int) -> void:
	var right := x+1
	var bottom := z+1
	while right<w and _tile(right,z)!=0x37d: right += 1
	while bottom<rows and _tile(x,bottom)!=0x38b: bottom += 1
	if right==w or bottom==rows: return
	var width := right-x+1
	var depth := bottom-z+1
	_bevel(Vector3(x+width*.5,.009,z+depth*.5),Vector3(width-.22,.018,depth-.22),RUG,.32)
	# Sample the complete woven hem. Leave the center clean under the solid
	# table, chair legs and quilt, not a second copy of the painted furniture.
	for row in [z,bottom]:
		_top(Rect2(x*16,row*16,width*16,16),x,row,width,1,.019)
	if depth>2:
		for col in [x,right]:
			_top(Rect2(col*16,(z+1)*16,16,(depth-2)*16),col,z+1,1,depth-2,.019)
	_group("Rug")

func _window(x: int) -> void:
	_box(Vector3(x+.5,1.59,1.085),Vector3(.93,1.38,.15),SLATE,Rect2(x*16,8,16,16))
	_box(Vector3(x+.5,.89,1.18),Vector3(.99,.1,.3),Color.WHITE)
	_box(Vector3(x+.5,2.28,1.15),Vector3(.97,.07,.12),SLATE)
	if _tile(x,0)==0x33a:
		_box(Vector3(x+.5,1.59,1.175),Vector3(.08,1.31,.052),SAGE)
	else:
		_box(Vector3(x+.5,1.59,1.175),Vector3(.86,.08,.052),SAGE)
	_group("Window"+str(x))

func _cabinet(x: int,green: bool) -> void:
	var side := TWIG if green else GRAIN
	var cap := AVOCADO if green else PINE
	_box(Vector3(x+.5,.58,1.51),Vector3(.94,1.16,.86),side,Rect2(x*16+1,24,14,15))
	_box(Vector3(x+.5,1.19,1.51),Vector3(.98,.11,.93),cap)
	if not green:
		for h in [.32,.84]:
			_box(Vector3(x+.5,h,1.98),Vector3(.25,.075,.1),CERAMIC)
	else:
		_box(Vector3(x+.5,.57,1.98),Vector3(.95,.07,.12),TWIG)
	_group("Cabinet")

func _books(x: int) -> void:
	# The mint case is open, unlike the adjacent two-pane glazed hutch.
	_box(Vector3(x+1,1.03,1.17),Vector3(1.96,2.06,.23),SLATE,Rect2(x*16+1,19,30,19))
	for side in [.08,1.92]:
		_box(Vector3(x+side,1.04,1.55),Vector3(.14,2.08,.88),SAGE)
	for h in [.1,1.0,1.88]:
		_box(Vector3(x+1,h,1.56),Vector3(1.94,.13,.87),SAGE)
	_box(Vector3(x+1,2,1.54),Vector3(1.99,.14,.94),SKY)
	_box(Vector3(x+1,2.08,1.55),Vector3(1.84,.055,.85),Color.WHITE)
	for row in 2:
		for i in 10:
			var shade: Color = [PINE,OLIVE,CERAMIC,SLATE,LINEN][(i*3+row)%5]
			var height := .53+.055*((i+row*2)%4)
			_box(Vector3(x+.25+i*.166,.17+row*.9+height*.5,1.69),Vector3(.14,height,.45),shade)
	_group("Bookcase")

func _cupboard(x: int) -> void:
	_box(Vector3(x+1,.93,1.51),Vector3(1.91,1.86,.9),GRAIN,Rect2(x*16+1,20,30,19))
	_box(Vector3(x+1,1.92,1.52),Vector3(1.98,.14,.97),LACQUER)
	_box(Vector3(x+1,1.81,1.99),Vector3(1.92,.09,.08),Color("cd6a31"))
	_box(Vector3(x+1,1.2,1.99),Vector3(.057,1.07,.08),BEECH)
	for dx in [.82,1.18]:
		_box(Vector3(x+dx,.34,2.01),Vector3(.08,.22,.1),PINE)
	_group("Cupboard")

func _media(x: int) -> void:
	_box(Vector3(x+1,.54,1.52),Vector3(1.92,1.08,.89),LINEN,Rect2(x*16+1,27,30,11))
	_box(Vector3(x+1,1.12,1.52),Vector3(1.96,.12,.95),Color.WHITE)
	for i in 3:
		_box(Vector3(x+1.32+i*.17,.47,1.99),Vector3(.12,.4,.08),[CERAMIC,Color.WHITE,PEACH][i])
	_box(Vector3(x+2.5,.3,1.56),Vector3(.96,.6,.83),GLASS,Rect2((x+2)*16,31,16,9))
	_bevel(Vector3(x+2.5,1.12,1.54),Vector3(.97,1.11,.86),Color("62627b"),.13)
	_box(Vector3(x+2.5,1.09,1.98),Vector3(.85,.82,.05),SLATE,Rect2((x+2)*16+1,20,14,11))
	_group("Media")

func _sink(x: int) -> void:
	# The refrigerator is left of the sink in all three Rustboro kitchens.
	_box(Vector3(x+.5,1.08,1.53),Vector3(.94,2.16,.9),CERAMIC,Rect2(x*16,18,16,21))
	_box(Vector3(x+.5,2.2,1.54),Vector3(.98,.1,.96),Color.WHITE)
	for h in [.68,1.68]:
		_box(Vector3(x+.2,h,2),Vector3(.07,.35,.11),SLATE)
	_box(Vector3(x+2,.42,1.54),Vector3(1.94,.84,.9),GRAIN,Rect2(x*16+16,32,32,7))
	_box(Vector3(x+2,.91,1.54),Vector3(1.99,.15,.96),CERAMIC)
	_bevel(Vector3(x+1.61,1.003,1.58),Vector3(.98,.04,.65),SLATE,.085)
	_bevel(Vector3(x+1.61,1.03,1.58),Vector3(.83,.025,.54),LINEN,.08)
	_box(Vector3(x+1.61,1.26,1.18),Vector3(.08,.56,.08),STEEL)
	_box(Vector3(x+1.61,1.51,1.34),Vector3(.09,.08,.36),Color.WHITE)
	_box(Vector3(x+1.61,1.45,1.5),Vector3(.09,.17,.09),STEEL)
	for i in 3:
		_bevel(Vector3(x+2.49,1.015+i*.055,1.6),Vector3(.43,.051,.43),Color.WHITE if i!=1 else STEEL,.15)
	_group("Kitchen")

func _sofa(x: int,width: int) -> void:
	var cx := x+width*.5
	for dx in [.22,width-.22]:
		for z in [1.23,1.86]:
			_box(Vector3(x+dx,.15,z),Vector3(.12,.3,.12),OLIVE)
	_bevel(Vector3(cx,.33,1.55),Vector3(width-.1,.3,.87),LINEN,.11)
	_bevel(Vector3(cx,.56,1.61),Vector3(width-.42,.24,.64),Color.WHITE,.1)
	_bevel(Vector3(cx,.83,1.2),Vector3(width-.11,.85,.24),LINEN,.08)
	_bevel(Vector3(cx,1.25,1.2),Vector3(width-.16,.1,.26),Color.WHITE,.09)
	for dx in [.13,width-.13]:
		_bevel(Vector3(x+dx,.69,1.57),Vector3(.21,.46,.79),CERAMIC,.09)
		_bevel(Vector3(x+dx,.93,1.57),Vector3(.22,.11,.8),Color.WHITE,.09)
	_group("Sofa")

func _frame(x: int,z: int,width: int) -> void:
	for dx in [.26,width-.26]:
		for dz in [.27,1.73]:
			_box(Vector3(x+dx,.42,z+dz),Vector3(.16,.84,.16),BEECH)
	_box(Vector3(x+width*.5,.75,z+1),Vector3(width-.36,.21,1.61),BEECH)
	_box(Vector3(x+width*.5,.89,z+1),Vector3(width-.26,.15,1.77),GRAIN)

func _square_table(x: int,z: int,tea := false) -> void:
	_frame(x,z,2)
	var left := x*16+2
	_top(Rect2(left,z*16,14,23),x+.13,z+.115,.87,1.77,.97)
	_top(Rect2(left+14,z*16,-14 if tea else 14,23),x+1,z+.115,.87,1.77,.97)
	if tea:
		_bevel(Vector3(x+1.32,1.11,z+1),Vector3(.34,.28,.34),Color.WHITE,.11)
		_bevel(Vector3(x+1.32,1.26,z+1),Vector3(.25,.02,.25),SLATE,.08)
		_box(Vector3(x+1.54,1.12,z+1),Vector3(.15,.13,.08),Color.WHITE)
	_group("TeaTable" if tea else "Dining",Rect2(x+.06,z-.8,1.88,.8))

func _plank_table(x: int,z: int) -> void:
	_frame(x,z,2)
	# Alternating light and dark slats; expose the end grain on the front.
	for i in 5:
		var tint: Color = [PINE,LACQUER,PINE,LACQUER,PINE][i]
		_box(Vector3(x+.3+.35*i,.948,z+1),Vector3(.337,.11,1.78),tint)
	_top(Rect2(x*16+2,z*16+1,28,23),x+.13,z+.11,1.74,1.78,1.006)
	_group("PlankTable",Rect2(x+.06,z-.8,1.88,.8))

func _long_table(x: int,z: int) -> void:
	_frame(x,z,3)
	# Coral corner guards under a chamfered yellow tablecloth.
	for dx in [.34,2.66]:
		for dz in [.31,1.69]:
			_bevel(Vector3(x+dx,.96,z+dz),Vector3(.43,.19,.42),APRICOT,.065)
			_box(Vector3(x+dx,1.06,z+dz),Vector3(.11,.015,.11),RUG)
	_bevel(Vector3(x+1.5,.997,z+1),Vector3(2.55,.13,1.69),BUTTER,.31)
	_group("LongTable",Rect2(x+.06,z-.8,2.88,.8))

func _bed(x: int,z: int) -> void:
	bed_head = Vector2i(x,z)
	var cx := x+.5
	for dx in [-.53,.53]:
		for dz in [.18,1.8]:
			_box(Vector3(cx+dx,.17,z+dz),Vector3(.13,.34,.13),SLATE)
	_bevel(Vector3(cx,.28,z+1),Vector3(1.41,.18,1.88),SLATE,.08)
	_box(Vector3(cx,.52,z+.1),Vector3(1.35,.98,.16),Color("8b8b8b"))
	_box(Vector3(cx,1.04,z+.1),Vector3(1.43,.09,.19),CERAMIC)
	_bevel(Vector3(cx,.44,z+1),Vector3(1.36,.21,1.77),PEARL,.08)
	_bevel(Vector3(cx,.63,z+.41),Vector3(.91,.21,.42),Color.WHITE,.13)
	_bevel(Vector3(cx,.65,z+1.34),Vector3(1.39,.29,1.17),Color("838be6"),.12)
	_bevel(Vector3(cx,.798,z+1.34),Vector3(1.34,.075,1.12),Color("e6def6"),.09)
	_bevel(Vector3(cx,.84,z+.9),Vector3(1.4,.09,.21),Color("a4a4ff"),.055)
	_box(Vector3(cx,.85,z+1.04),Vector3(1.3,.05,.09),Color.WHITE)
	_group("Bed",Rect2(x-.22,z-.91,1.44,.91))

# Some of the imported 16px object atlases contain empty actor frames;
# their original indexed object PNGs are intact. Use those only in this
# view, without replacing source data, touching GridActor or adding events.
func _prepare_residents() -> void:
	var objects: Dictionary = get_parent()._character_index.get("objects",{})
	for event: Dictionary in town.map_data.npc_events:
		var art_info: Dictionary = objects.get(event.graphics_id,{})
		if art_info.is_empty(): continue
		var actor: Node = town.entities.get_node_or_null(String(event.id))
		if actor != null and int(art_info.height)==16:
			var raw := load(MapCatalog.resolve_resource_path(art_info.output)) as Texture2D
			if raw == null: continue
			var image := raw.get_image()
			if image.is_compressed(): image.decompress()
			image.convert(Image.FORMAT_RGBA8)
			var sheet := Image.create(128,512,false,Image.FORMAT_RGBA8)
			for row in 4:
				var column: int = [0,2,1,2][row] if image.get_width()>=48 else 0
				var frame := image.get_region(Rect2i(column*16,0,16,16))
				if row==3 and column==2: frame.flip_x()
				sheet.blit_rect(frame,Rect2i(0,0,16,16),Vector2i(56,row*128+67))
			small_frames[actor] = ImageTexture.create_from_image(sheet)
		elif actor == null and bed_head == Vector2i(int(event.cell.x),int(event.cell.y)):
			# The bed cell is blocked by design, so GridActor.configure()
			# cannot spawn the resident. This is only the visual component.
			var idle := load(MapCatalog.resolve_resource_path(art_info.actor_idle)) as Texture2D
			if idle == null: continue
			var resident := preload("res://scenes/story/pixel_actor_3d.gd").new()
			resident.name = "BedResident"
			terrain.add_child(resident)
			resident.contact.visible = false
			resident.body.mesh = resident._relief(idle,Rect2i(0,0,128,128))
			resident.body.rotation.x = -1.15
			resident.position = Vector3(bed_head.x+.5,.58,bed_head.y+1.12)

func _sync_terrain(focus: Vector2) -> void:
	super(focus)
	for actor in small_frames:
		if not actors.has(actor): continue
		var proxy: Node3D = actors[actor]
		if proxy.body.mesh==null and proxy.visible:
			var row := GridActor.FACINGS.find(actor.facing)
			proxy.body.mesh = proxy._relief(small_frames[actor],Rect2i(0,row*128,128,128))
			proxy.contact.visible = proxy.pose==0

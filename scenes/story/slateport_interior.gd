extends "res://scenes/story/verdanturf_rooms.gd"
## Slateport/Route 110 interiors. Visual cutaways only; MapManager and GridActor
## still own the exact source grid, warps and actors. Coordinates in map cells.
const CENTER := &"slateport_center"
const UPPER := &"slateport_center_2f"
const MART := &"slateport_mart"
const TENT := &"slateport_battle_tent_lobby"
const HOUSE := &"slateport_house"
const RATER := &"slateport_name_rater"
const CLUB := &"slateport_fan_club"
const MUSEUM_1 := &"slateport_museum_1f"
const MUSEUM_2 := &"slateport_museum_2f"
const YARD_1 := &"slateport_shipyard_1f"
const YARD_2 := &"slateport_shipyard_2f"
const HARBOR := &"slateport_harbor"
const BIKES := [&"route_110_cycling_north",&"route_110_cycling_south"]
const TEAL := Color("568e87")
const GLACIER := Color("a4c5ee")
const INSTRUMENT := Color("838b9c")
const ALUMINUM := Color("e6e6ee")
const PIPE := Color("b4b8d0")
const COAL := Color("414a62")
const BROWNSTONE := Color("9c6339")
const TREAD := Color("a4ac83")
const IRON_RED := Color("ad4e23")
const WOOD_WALL := Color("d5d5b4")
var id: StringName

func _prepare_art() -> void:
	id = town.map_id
	super()
	shop = id==MART
	upper = id==UPPER
	clinic = upper or id==CENTER
	lobby = id==TENT
	# The standardized rooms use byte-identical original layouts; no
	# geometry is duplicated. Extend the white sample beyond the map for
	# the larger coastal rooms; patches still use their actual coordinates.
	if not (clinic or shop or lobby):
		var orig := art.get_pixel(221,1)
		if orig != Color.WHITE:
			art.set_pixel(221,1,Color.WHITE)

func _position_camera(focus: Vector2) -> void:
	if clinic or shop or lobby:
		super(focus)
		return
	var center := Vector3(w*.5,0,rows*.5-.42)
	center.x += .03*(focus.x-center.x)
	center.z += .04*(focus.y-center.z)
	var distance := maxf(w*1.78,(rows+1.15)*1.89)
	if id in BIKES: distance = 26.65
	if id==CLUB: distance = 26.55
	if id==HARBOR: distance = 40.8
	camera.position = center + camera.basis.z*distance

func _shell() -> void:
	if clinic or shop or lobby:
		super()
		return
	match id:
		MUSEUM_1,MUSEUM_2: _museum_shell()
		YARD_1,YARD_2,HARBOR: _facility_shell()
		_: _domestic_shell()

func _house() -> void:
	match id:
		TENT: super()
		HOUSE,RATER: _residence()
		CLUB: _fan_club()
		MUSEUM_1,MUSEUM_2: _museum()
		YARD_1,YARD_2: _shipyard()
		HARBOR: _harbor()
		_: _cycling_center()

func _tile(x: int,z: int) -> int:
	return int(town.map_data.grid[z][x].metatile_id)

func _uv(x: float,z: float,wid := 1.0,deep := 1.0) -> Rect2:
	return Rect2(x*16,z*16,wid*16,deep*16)

func _slab(first: int,lip: Color) -> void:
	_box(Vector3(w*.5,-.266,(first+rows)*.5),Vector3(w+.18,.52,rows-first+.15),COAL)
	_box(Vector3(w*.5,-.18,rows+.08),Vector3(w+.19,.109,.095),lip)
	for x: float in [-.069,w+.069]:
		_box(Vector3(x,-.046,(first+rows)*.5),Vector3(.132,.089,rows-first+.16),lip)

func _wall(left: float,right: float,z: float,h: float,paint: Color,base: Color,top: Color) -> void:
	if right-left<.005: return
	var x := (left+right)*.5
	var width := right-left
	_box(Vector3(x,h*.5,z-.265),Vector3(width,h,.53),paint)
	_box(Vector3(x,h-.142,z-.265),Vector3(width,.266,.63),COAL)
	_box(Vector3(x,h-.028,z-.27),Vector3(width,.104,.713),top)
	_box(Vector3(x,.357,z+.027),Vector3(width,.693,.102),base)
	_box(Vector3(x,.733,z+.045),Vector3(width,.082,.135),top.darkened(.09))

func _face(p: Vector3,width: float,height: float,tex: Rect2) -> void:
	_patch(tex, p+Vector3(-width*.5,height*.5,0),p+Vector3(width*.5,height*.5,0),
		p+Vector3(width*.5,-height*.5,0),p+Vector3(-width*.5,-height*.5,0))

func _rail(a: Vector3,b: Vector3,tint: Color,height := .67) -> void:
	var step := b-a
	var length := step.length()
	var axis := step.normalized()
	var span := axis.abs() * length
	var side := Vector3(axis.z,0,axis.x).abs()*.087
	_box((a+b)*.5+Vector3.UP*height,span+side+Vector3.UP*.116,tint)
	_box((a+b)*.5+Vector3.UP*(height*.29),span+side+Vector3.UP*.054,tint.darkened(.28))
	for i in range(ceili(length/.29)+1):
		var p := a+axis*minf(i*.29,length)
		_box(p+Vector3.UP*height*.55,Vector3(.077,height*.98,.077),tint.darkened(.19))
		if i%4==0:
			_box(p+Vector3.UP*(height+.067),Vector3(.145,.052,.145),ALUMINUM.darkened(.12))

func _round(p: Vector3,r0: float,r1: float,height: float,tint: Color,along_z := false) -> void:
	# Joined ring geometry with separately lit facets and end caps.
	var axis := Vector3.BACK if along_z else Vector3.UP
	var axis2 := Vector3.UP if along_z else Vector3.BACK
	var head := p+axis*height*.5
	var foot := p-axis*height*.5
	for i in 20:
		var a := TAU*i/20.0
		var b := TAU*(i+1)/20.0
		var da := Vector3.RIGHT*cos(a)+axis2*sin(a)
		var db := Vector3.RIGHT*cos(b)+axis2*sin(b)
		_patch(SOLID,head+da*r1,head+db*r1,foot+db*r0,foot+da*r0,tint)
		_patch(SOLID,head,head+da*r1,head+db*r1,head,tint.lightened(.06))
		_patch(SOLID,foot,foot+db*r0,foot+da*r0,foot,tint.darkened(.22))

func _table(p: Vector2,size: Vector2,tint: Color,top_y := 1.0) -> void:
	for x: float in [-1,1]:
		for z: float in [-1,1]:
			var pos := Vector3(p.x+x*(size.x*.5-.19),(top_y-.15)*.5,p.y+z*(size.y*.5-.17))
			_box(pos,Vector3(.143,top_y-.15,.151),tint.darkened(.39))
	_bevel(Vector3(p.x,top_y-.125,p.y),Vector3(size.x,.255,size.y),tint.darkened(.16),.168)
	_bevel(Vector3(p.x,top_y,p.y),Vector3(size.x,.091,size.y),tint,.162)

func _mat(x: int,z: int) -> void:
	_bevel(Vector3(x+1,.015,z+.5),Vector3(1.98,.03,.94),BROWNSTONE,.09)
	_top(_uv(x,z,2),x,z,2,1,.034)
	_group("ArrivalMat"+str(x))

func _stairs_at(cx: float,width: float,up: bool,metal: bool) -> void:
	var t := ALUMINUM if metal else Color("e6debd")
	_box(Vector3(cx,1.14,.02),Vector3(width,2.77,.24),COAL)
	_box(Vector3(cx,2.684,.73),Vector3(width,.287,1.34),t)
	for x: float in [-1,1]:
		_box(Vector3(cx+x*(width*.5-.103),1.36,.72),Vector3(.21,2.72,1.33),t.darkened(.18))
		_box(Vector3(cx+x*(width*.5-.10),1.44,1.39),Vector3(.234,2.64,.122),t)
	for i in 8:
		var h := .023+(.15 if up else -.079)*i
		var z := 1.94-i*.218
		_box(Vector3(cx,h-.017,z),Vector3(width-.43,.15,.226),t.darkened(.21))
		_box(Vector3(cx,h+.066,z+.085),Vector3(width-.46,.035,.043),t)
	_group("Stairs")

func _domestic_shell() -> void:
	_slab(2,BROWNSTONE)
	var clean := _uv(3,3)
	if id==CLUB: clean = _uv(5,3)
	if id in BIKES: clean = _uv(3,3)
	for z in range(2,rows):
		for x in w:
			var tile := clean
			if id==CLUB: tile = _uv(5+(x+z)%2,3)
			_top(tile,x,z,1,1,0)
	var wall := WOOD_WALL
	var trim := SAGE
	if id==CLUB:
		wall = Color("efdb8c")
		trim = Color("b5a266")
	if id in BIKES:
		wall = Color("d5ded5")
		trim = Color("eeac89")
	_box(Vector3(w*.5,-.153,1.637),Vector3(w,.295,.734),COAL)
	for x in w:
		_top(clean,x,1.285,1,.718,0)
	_wall(0,w,1.28,2.62,wall,trim,ALUMINUM)
	_group("Shell")

func _residence() -> void:
	var rater := id==RATER
	for x: int in [3,6] if rater else [5]:
		_box(Vector3(x+.5,1.845,1.33),Vector3(.949,1.35,.208),BROWNSTONE,_uv(x,.48,1,1.12))
		_box(Vector3(x+.5,1.105,1.46),Vector3(1,.102,.31),Color("eee5bd"))
	_group("CurtainedWindows")
	if rater:
		_cabinet_front(0,1,1.37,GRAIN)
		_cabinet_front(1,1,1.39,Color("78984e"))
		_cabinet_front(8,2,2.14,SAGE,.76)
		_group("Cases")
		_bedstead()
		_table(Vector2(9,5),Vector2(1.8,1.72),WARM,.95)
		for i in 5:
			_box(Vector3(8.31+i*.347,1.01,5),Vector3(.323,.036,1.65),WARM.darkened(.085*(i%2)))
		_group("WritingTable")
		_dining_chair(7,5,-1)
		_dining_chair(9,3,1)
	else:
		_cabinet_front(0,2,1.99,GRAIN,.53)
		_cabinet_front(2,1,1.94,BLUE_GRAY,.52)
		_group("HutchAndTV")
		_cabinet_front(7,1,1.35,GRAIN)
		_cabinet_front(10,1,2.18,CERAMIC,.48)
		_box(Vector3(9,.48,1.74),Vector3(1.94,.96,.92),GRAIN,_uv(8,2.07,2,.38))
		_bevel(Vector3(9,1.004,1.74),Vector3(1.95,.142,.95),ALUMINUM,.104)
		_bevel(Vector3(8.55,1.083,1.72),Vector3(.64,.04,.55),BLUE_GRAY,.085)
		_bevel(Vector3(8.55,1.111,1.72),Vector3(.52,.027,.43),STEEL,.08)
		_box(Vector3(8.61,1.29,1.39),Vector3(.073,.36,.07),ALUMINUM)
		_box(Vector3(8.61,1.473,1.53),Vector3(.076,.08,.32),ALUMINUM)
		_round(Vector3(9.48,1.105,1.71),.23,.24,.043,ALUMINUM)
		_group("Kitchen")
		_table(Vector2(6,5),Vector2(1.82,1.7),WARM)
		_top(_uv(5.18,4.08,1.64,1.28),5.2,4.22,1.6,1.56,1.051)
		_group("BreakfastTable",Rect2(5,3.67,2,.33))
		for z in [4,5]:
			_dining_chair(4,z,-1)
			_dining_chair(7,z,1)
		_plant(.52,7.39)
		_plant(10.51,7.39)
	_group("DiningChairs")
	_mat(3,7)

func _cabinet_front(x: int,width: int,height: float,tint: Color,top := 1.12) -> void:
	_bevel(Vector3(x+width*.5,height*.5,1.79),Vector3(width-.11,height,.9),tint,.073)
	_face(Vector3(x+width*.5,height*.53,2.244),width-.147,height*.85,_uv(x+.037,top,width-.074,2.59-top))
	_box(Vector3(x+width*.5,height,1.77),Vector3(width-.047,.092,.948),tint.lightened(.3))
	_box(Vector3(x+width*.5,.13,2.239),Vector3(width-.118,.234,.051),tint.darkened(.22))

func _bedstead() -> void:
	var x := .99
	_box(Vector3(x,.32,4),Vector3(1.51,.25,1.85),BLUE_GRAY)
	_box(Vector3(x,.68,3.12),Vector3(1.49,1.36,.115),COAL)
	_box(Vector3(x,1.32,3.12),Vector3(1.62,.08,.15),ALUMINUM)
	for z: float in [3.19,4.79]:
		for dx: float in [-.67,.67]:
			_box(Vector3(x+dx,.225,z),Vector3(.115,.45,.143),COAL)
	_bevel(Vector3(x,.558,4),Vector3(1.42,.23,1.745),PEARL,.14)
	_bevel(Vector3(x,.716,3.36),Vector3(.94,.203,.433),Color.WHITE,.117)
	_bevel(Vector3(x,.73,4.22),Vector3(1.46,.243,1.208),Color("aca4ff"),.129)
	_bevel(Vector3(x,.847,3.7),Vector3(1.44,.068,.22),Color("d5cdff"),.066)
	_group("VioletBed",Rect2(.16,2.42,1.55,.59))

func _fan_club() -> void:
	for x in 56:
		var col := Color("d9bc77") if x%2==0 else Color("efd795")
		_box(Vector3((x+.5)*.25,1.605,1.287),Vector3(.246,1.674,.021),col)
	_face(Vector3(7.0,1.692,1.316),2.05,1.05,_uv(5.95,1.22,2.10,.91))
	for x: float in [2.45,11.55]:
		_box(Vector3(x,1.28,1.43),Vector3(.44,2.55,.59),Color("a28750"))
		_box(Vector3(x,2.58,1.45),Vector3(.51,.083,.652),WARM)
	_group("ClubWall")
	_cabinet_front(0,2,1.55,Color("638043"))
	_cabinet_front(12,2,1.82,Color("638043"))
	_group("ClubBookcases")
	for p: Vector2 in [Vector2(3.5,2.49),Vector2(10.5,2.49),Vector2(.5,10.28),Vector2(13.5,10.28)]:
		_plant(p.x,p.y)
	_bevel(Vector3(7,.014,6.50),Vector3(9.96,.029,4.96),Color("e98365"),.09)
	for x: float in [2.08,11.92]:
		_box(Vector3(x,.031,6.5),Vector3(.084,.018,4.89),Color("f6b473"))
	_group("ClubRug")
	_sofa_seat(Vector2(7,5.03),4.0,Vector2i.DOWN)
	_sofa_seat(Vector2(3.51,7),1.92,Vector2i.RIGHT)
	_sofa_seat(Vector2(10.5,7),1.92,Vector2i.LEFT)
	_group("ClubSofas")
	_table(Vector2(7,7.15),Vector2(3.86,1.77),ALUMINUM,.82)
	_bevel(Vector3(7,.886,7.15),Vector3(3.32,.081,1.36),Color("a4d5e6"),.164)
	_top(_uv(5.63,6.52,2.75,.80),5.39,6.61,3.22,1.08,.934)
	for dir: float in [-1,1]:
		_box(Vector3(7+dir*1.85,.38,7.15),Vector3(.173,.76,1.74),INSTRUMENT)
	_group("ClubCoffeeTable",Rect2(5.14,5.98,3.72,.24))
	_mat(6,10)

func _sofa_seat(pos: Vector2,width: float,face: Vector2i) -> void:
	var rotate := face.x!=0
	var sx := .96 if rotate else width
	var sz := width if rotate else .96
	var p := Vector3(pos.x,0,pos.y)
	var dir := Vector3(face.x,0,face.y)
	_bevel(p+Vector3.UP*.25,Vector3(sx,.46,sz),Color("4d6741"),.112)
	_bevel(p+Vector3.UP*.71-dir*.405,Vector3(.25 if rotate else width,1.13,width if rotate else .25),Color("638644"),.106)
	_bevel(p+Vector3.UP*1.28-dir*.405,Vector3(.272 if rotate else width,.115,width if rotate else .272),AVOCADO,.102)
	var axis := Vector3(dir.z,0,dir.x)
	var n := maxi(1,int(width/.43))
	for i in n:
		var cushion := p+Vector3.UP*.529+axis*((i+.5)/n-.5)*(width-.26)+dir*.1
		_bevel(cushion,Vector3(.7 if rotate else width/n-.06,.205,width/n-.06 if rotate else .7),
			AVOCADO if i%2==0 else Color("91bc6a"),.068)

func _cycling_center() -> void:
	# Shared identical gate-house art. The colliders and enabled land
	# doorway belong to the corresponding 2D logic map, not this view.
	_box(Vector3(7.98,.435,3.57),Vector3(5.95,.87,.75),INSTRUMENT)
	_box(Vector3(7.98,.912,3.57),Vector3(5.9,.145,.77),Color("b5e6c5"))
	for x in [5.51,10.49]:
		_box(Vector3(x,.43,2.61),Vector3(.974,.859,1.93),INSTRUMENT)
		_bevel(Vector3(x,.933,2.61),Vector3(.95,.152,1.95),Color("c5ffd5"),.071)
	_bevel(Vector3(7.45,1.015,3.51),Vector3(.803,.079,.456),CORAL,.071)
	_group("CycleCounter")
	_face(Vector3(6.5,1.93,1.3),.72,.707,_uv(6.12,.55,.75,.75))
	_face(Vector3(8.5,1.8,1.3),.844,.842,_uv(8.05,.63,.92,.98))
	_group("CycleSigns")
	_plant(.5,5.43)
	_plant(14.5,5.43)
	for x: float in [7.0,9.0]:
		_box(Vector3(x,.23,5.4),Vector3(1.87,.46,.831),GRAIN)
		_box(Vector3(x,.51,5.39),Vector3(1.92,.148,.86),WARM)
		for j in 3:
			var pt := Vector3(x-.59+j*.574,.765,5.42)
			_bevel(pt,Vector3(.535,.48,.601),Color("6aa451"),.188)
			_bevel(pt+Vector3.UP*.234,Vector3(.299,.11,.356),AVOCADO,.115)
	_group("CyclePlants")
	_mat(1,5)
	_mat(12,5)

func _museum_shell() -> void:
	_slab(2,TEAL)
	for z in range(2,rows):
		for x in w:
			var src := _uv(4,4) if id==MUSEUM_1 else _uv(7,6)
			if x == 0 or z==2: src = _uv(1,2)
			_top(src,x,z,1,1,0)
	for ends: Vector2 in [Vector2(0,5.518),Vector2(7.482,w)]:
		_box(Vector3((ends.x+ends.y)*.5,-.137,1.729),Vector3(ends.y-ends.x,.265,.545),COAL)
		for x in range(floori(ends.x),ceili(ends.y)):
			var left := maxf(ends.x,x)
			var right := minf(ends.y,x+1)
			_top(_uv(1,2),left,1.456,right-left,.553,0)
		_wall(ends.x,ends.y,1.46,2.95,Color("decd7b"),Color("627be6"),Color("fff6de"))
		_box(Vector3((ends.x+ends.y)*.5,2.23,1.476),Vector3(ends.y-ends.x,.062,.061),Color("cd9c41"))
	_box(Vector3(.045,.136,5.19),Vector3(.084,.272,6.36),TEAL.darkened(.25))
	_box(Vector3(w-.045,.136,5.19),Vector3(.084,.272,6.36),TEAL.darkened(.25))
	_group("Shell")

func _museum() -> void:
	var first := id==MUSEUM_1
	_stairs_at(6.5,1.96,first,false)
	if first:
		_aquarium(3,1.73,1.95,_uv(2,.72,2,.93))
		_face(Vector3(4.38,1.823,1.51),.91,.55,_uv(4,.69,.92,.55))
		for x: float in [9.5,12.5]:
			_glass_pillar(Vector2(x,2.0),2.48,.48)
		_aquarium(17,1.66,1.59,_uv(16,.47,2,1.16))
		_group("MuseumWallExhibits")
		for p: Vector2 in [Vector2(2.49,4.04),Vector2(2.49,7.03)]:
			_glass_pillar(p,1.67,.426)
		_group("MuseumColumns")
		for p: Vector2 in [Vector2(15.52,4.13),Vector2(18.52,4.13),Vector2(18.52,7.13)]:
			_info_pedestal(p)
		_group("InformationStands")
		_museum_desk(5)
		_museum_desk(11)
		_group("MuseumBalconies")
		_mat(9,8)
	else:
		for x: float in [9,13,16,19]:
			_aquarium(x,1.67,1.83,_uv(x-1,.86,2,1.47))
			if x!=13:
				_face(Vector3(x,2.3,1.5),.91,.56,_uv(x-.46,.2,.91,.62))
		_box(Vector3(10.5,1.46,1.995),Vector3(.889,2.91,1.039),Color("94a4ee"))
		_box(Vector3(10.5,2.989,1.995),Vector3(.979,.189,1.106),ALUMINUM)
		_box(Vector3(10.5,.523,2.52),Vector3(.895,1.045,.08),Color("627be6"))
		_group("MuseumWallExhibits")
		_table(Vector2(4,4.3),Vector2(3.84,1.82),Color("fff6de"),1.05)
		_table(Vector2(4,7.3),Vector2(3.84,1.82),Color("fff6de"),1.05)
		_ship_model(Vector3(4,1.233,7.31),1.69,.72,Color("6262a4"))
		_round(Vector3(3.26,1.258,4.25),.59,.44,.303,GLACIER)
		_round(Vector3(3.26,1.496,4.25),.267,.158,.263,ALUMINUM)
		_round(Vector3(4.51,1.296,4.3),.239,.199,.359,INSTRUMENT)
		_group("ShipModels")
		for x: float in [13,16]:
			_electronics(Vector2(x,4.49))
			_boat_base(Vector3(x,.287,4.51),Vector2(1.79,.88),.565)
		_boat_base(Vector3(14,.324,7.48),Vector2(1.87,.894),.642)
		_ship_model(Vector3(14,.841,7.5),1.26,.64,Color("627be6"))
		for z: float in [4.02,7.05]:
			_glass_pillar(Vector2(18.51,z),1.66,.425)
		_group("ExhibitCases")

func _museum_desk(start: int) -> void:
	var x := float(start)
	var poly := PackedVector2Array([Vector2(x,6.24),Vector2(x+.24,5.99),
		Vector2(x+3.76,5.99),Vector2(x+4,6.24),Vector2(x+4,8.8),
		Vector2(x+3.79,9),Vector2(x+3.22,9),Vector2(x+3,8.80),Vector2(x+3,6.87),
		Vector2(x+1,6.87),Vector2(x+1,8.81),Vector2(x+.78,9),Vector2(x+.23,9),Vector2(x,8.78)])
	_extrude(poly,-.007,.204,COAL,COAL)
	_extrude(poly,.204,.768,Color("d6c279"),Color("decd7b"))
	_extrude(poly,.768,.948,Color("fff6de"),Color("fff6de"))
	for dx: float in [1.68,2.23,2.63]:
		_box(Vector3(x+dx,.961,6.43),Vector3(.281,.023,.3),GLACIER)
		_box(Vector3(x+dx,.974,6.43),Vector3(.231,.009,.25),Color("edf2fb"))

func _glass_pillar(p: Vector2,h: float,r: float) -> void:
	var center := Vector3(p.x,0,p.y)
	_round(center+Vector3.UP*.099,r*.92,r,.196,GOLD)
	_round(center+Vector3.UP*(h*.51),r*.94,r*.94,h-.251,GLACIER)
	_round(center+Vector3.UP*(h-.042),r*.97,r*.954,.185,Color("fff6de"))
	for i in 12:
		var dir := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/12)
		var ortho := Vector3.UP.cross(dir)*(.028 if i%4 else .068)
		var a := center+dir*r*.949
		_patch(SOLID,a-ortho+Vector3.UP*(h-.21),a+ortho+Vector3.UP*(h-.25),
			a+ortho+Vector3.UP*.235,a-ortho+Vector3.UP*.281,Color("e6eeff") if i%4==0 else Color("a4b4e6"))

func _info_pedestal(p: Vector2) -> void:
	var x := p.x
	var z := p.y
	_bevel(Vector3(x,.33,z),Vector3(.91,.66,.823),Color("666fb4"),.083)
	_bevel(Vector3(x,.692,z),Vector3(.959,.105,.872),GLACIER,.096)
	_patch(Rect2(x*16-7.1,(z-.61)*16,14.2,15),Vector3(x-.414,1.24,z-.314),
		Vector3(x+.414,1.24,z-.314),Vector3(x+.414,.789,z+.391),Vector3(x-.414,.789,z+.391))
	_box(Vector3(x,1.082,z-.342),Vector3(.854,.356,.081),GLACIER)

func _aquarium(cx: float,z: float,width: float,uv: Rect2) -> void:
	_bevel(Vector3(cx,.134,z),Vector3(width,.264,.63),GOLD,.078)
	_bevel(Vector3(cx,.783,z),Vector3(width-.057,1.16,.558),GLACIER,.067)
	_face(Vector3(cx,.781,z+.292),width-.171,1.043,uv)
	_box(Vector3(cx,1.388,z),Vector3(width,.162,.65),ALUMINUM)
	for x: float in [-1,1]:
		_box(Vector3(cx+x*(width*.5-.036),.808,z+.301),Vector3(.057,1.083,.064),PEARL)

func _boat_base(p: Vector3,size: Vector2,h: float) -> void:
	_bevel(p,Vector3(size.x,h,size.y),Color("7989c5"),.102)
	_bevel(p+Vector3.UP*h*.48,Vector3(size.x+.049,.106,size.y+.059),ALUMINUM,.081)

func _ship_model(p: Vector3,length: float,width: float,tint: Color) -> void:
	# White deck, distinct waterline, steps, cabin windows and twin stacks.
	var s := Vector3(length,.17,width)
	_bevel(p,s,tint,.169)
	_bevel(p+Vector3.UP*.107,s*Vector3(.98,.61,.93),ALUMINUM,.145)
	_bevel(p+Vector3(-length*.07,.193,0),Vector3(length*.637,.173,width*.71),Color.WHITE,.077)
	_box(p+Vector3(-length*.21,.316,0),Vector3(length*.28,.101,width*.52),ALUMINUM)
	_round(p+Vector3(length*.11,.302,-width*.15),width*.07,width*.06,.235,tint)
	_round(p+Vector3(length*.11,.302,width*.15),width*.07,width*.06,.235,tint)
	for i in 5:
		_box(p+Vector3((-2.5+i)*length*.116,.219,width*.365),Vector3(length*.056,.053,.023),COAL)

func _facility_shell() -> void:
	var harbor := id==HARBOR
	var upstairs := id==YARD_2
	var floor0 := _uv(5,12) if harbor else _uv(2,12)
	var floor_green := _uv(13,11) if upstairs else _uv(17,5)
	var cut := Rect2i(9,6,6,6)
	if harbor:
		# The water and steel coping are recessed below the passenger deck.
		_box(Vector3(w*.5,-.84,(rows+4)*.5),Vector3(w+.17,.62,rows-4+.16),COAL)
		_box(Vector3(1.5,-.267,7.499),Vector3(3.01,.527,7.006),TEAL.darkened(.31))
		_box(Vector3(w*.5,-.267,13),Vector3(w,.527,4.006),TEAL.darkened(.29))
		_box(Vector3(w*.5,-.123,rows+.092),Vector3(w+.172,.159,.212),ALUMINUM.darkened(.21))
	elif upstairs:
		# Continuous deck slab minus the actual observation well; otherwise
		# the slab top would hide the lower machine base and trackwork.
		_box(Vector3(w*.5,-1.676,8.5),Vector3(w+.18,.621,13.15),COAL)
		for deck: Rect2 in [Rect2(0,2,9,13),Rect2(15,2,2,13),Rect2(9,2,6,4),Rect2(9,12,6,3)]:
			_box(Vector3(deck.get_center().x,-.266,deck.get_center().y),
				Vector3(deck.size.x,.52,deck.size.y),COAL)
		_box(Vector3(w*.5,-.173,rows+.055),Vector3(w,.136,.098),TREAD)
	else:
		_slab(2,TREAD)
	for z in range(4 if harbor else 2,rows):
		for x in w:
			if harbor and x>=3 and z<11: continue
			if harbor and x>=17 and z>=11:
				_top(_uv(21,13),x,z,1,1,0)
			elif upstairs and cut.has_point(Vector2i(x,z)):
				_strip(floor_green,x,1,Vector2(-1.34,z),Vector2(-1.34,z+1))
			elif id==YARD_1 and x>=7:
				_top(floor_green,x,z,1,1,0)
			else:
				_top(floor0,x,z,1,1,0)
	if harbor:
		_wall(0,w,3.9,3.21,INSTRUMENT,Color("839494"),ALUMINUM)
	else:
		for ends: Vector2 in [Vector2(0,2.16),Vector2(4.84,w)]:
			_box(Vector3((ends.x+ends.y)*.5,-.154,1.77),Vector3(ends.y-ends.x,.301,.466),COAL)
			for x in range(floori(ends.x),ceili(ends.y)):
				var left := maxf(ends.x,x)
				var right := minf(ends.y,x+1)
				_top(floor0,left,1.55,right-left,.459,0)
			_wall(ends.x,ends.y,1.55,2.98,INSTRUMENT,Color("839494"),ALUMINUM)
		for x: float in [6.5,12.5,17.5,20.5] if id==YARD_1 else [9.5,14.5]:
			_box(Vector3(x,1.484,1.55),Vector3(.356,2.971,.617),PIPE)
			_box(Vector3(x,2.971,1.51),Vector3(.416,.146,.689),ALUMINUM)
	_group("Shell")

func _shipyard() -> void:
	var upstairs := id==YARD_2
	_stairs_at(3.5,2.68,not upstairs,true)
	var pit := -1.34 if upstairs else 0.0
	var origin := Vector3(13, pit, 7.9 if upstairs else 7.22)
	_subassembly(origin)
	_group("SubAssembly")
	if upstairs:
		for v: Vector2 in [Vector2(9,6),Vector2(15,6)]:
			_box(Vector3(v.x,-.58,9),Vector3(.16,1.16,6.0),COAL)
		for v: Vector2 in [Vector2(9,5.96),Vector2(15,12.28)]:
			_rail(Vector3(8.65,0,v.y),Vector3(15.77,0,v.y),INSTRUMENT)
		for x: float in [8.65,15.77]:
			_rail(Vector3(x,0,5.96),Vector3(x,0,12.28),INSTRUMENT)
		_group("WorkshopRails")
	else:
		_box(Vector3(6.4,1.421,3.82),Vector3(.617,2.842,5.13),INSTRUMENT)
		_box(Vector3(6.4,2.88,3.82),Vector3(.68,.126,5.19),ALUMINUM)
		_box(Vector3(6.43,1.2,13.02),Vector3(.68,2.40,3.92),INSTRUMENT)
		_box(Vector3(6.43,2.411,13.02),Vector3(.74,.142,3.98),ALUMINUM)
		_box(Vector3(10.69,1.356,4.14),Vector3(7.6,2.71,.633),INSTRUMENT)
		_box(Vector3(10.69,2.78,4.08),Vector3(7.68,.164,.739),ALUMINUM)
		_group("WorkshopDivider",Rect2(7,2.01,7.6,1.9))
	for xz: Vector2 in [Vector2(10.5,10),Vector2(14.5,11)] if upstairs else [Vector2(7.5,5.54),Vector2(10.5,10.95),Vector2(14.5,11.75)]:
		_cradle(Vector3(xz.x,pit,xz.y),2.68)
	_group("RailCradles")
	for xz: Vector2 in [Vector2(.99,5.6),Vector2(3.02,5.6),Vector2(.99,8.64),Vector2(3.02,8.64),
		Vector2(.99,11.58),Vector2(3.02,11.58),Vector2(10,4.54),Vector2(14,4.54)] if upstairs else [
		Vector2(.98,5.44),Vector2(.98,8.56),Vector2(.98,11.62),Vector2(5,7.04)]:
		_table(xz,Vector2(1.94,.98),Color("d5def6"),.811)
		if xz.x<4:
			_terminal(Vector3(xz.x-.3,.839,xz.y-.01))
		else:
			_top(_uv(floori(xz.x)-1,floori(xz.y)-.1,1.94,.55),xz.x-.91,xz.y-.438,1.82,.88,.867)
	_group("EngineeringBenches")
	for p: Vector2i in [Vector2i(1,6),Vector2i(3,6),Vector2i(1,9),Vector2i(3,9),
		Vector2i(1,12),Vector2i(3,12),Vector2i(11,4),Vector2i(15,4)] if upstairs else [
		Vector2i(1,6),Vector2i(5,5),Vector2i(4,8),Vector2i(0,9),Vector2i(1,12)]:
		_stool(p.x,p.y,false)
	_group("EngineeringStools")
	_machine(Vector3(9.38,pit,6.8 if upstairs else 6.41))
	if not upstairs:
		for x: float in [8.55,9.55,10.54]:
			_box(Vector3(x,.567,1.93),Vector3(.929,1.136,.72),INSTRUMENT)
			_box(Vector3(x,.653,2.298),Vector3(.797,.187,.041),PIPE)
			for i in 3:
				_box(Vector3(x-.25+i*.22,.477,2.325),Vector3(.085,.105,.033),WARM if i%2==0 else SCARLET)
		for x: float in [19,20]:
			_box(Vector3(x,2.614,1.723),Vector3(.133,.606,.14),IRON_RED)
			_round(Vector3(x,2.322,1.747),.211,.218,.431,Color("d58451"))
			_box(Vector3(x,1.995,1.745),Vector3(.108,.43,.126),IRON_RED)
	_group("Machines")
	if not upstairs:
		for p: Vector2 in [Vector2(7.58,13.24),Vector2(8.59,13.74),Vector2(9.58,14.22),
			Vector2(19.51,5.48),Vector2(20.52,5),Vector2(18.47,13.43),Vector2(19.48,13.45),Vector2(20.46,13)]:
			_lumber(p)
		_group("TimberStock")
		_mat(2,14)

func _subassembly(p: Vector3) -> void:
	# Stern's under-construction module: satin metal barrel perpendicular
	# to the north wall; separate nose cylinder and dark coupling seam.
	var width := 1.47
	if id==YARD_2: width=1.32
	_box(p+Vector3(0,.116,.24),Vector3(3.77,.232,4.24),PIPE)
	_box(p+Vector3(0,.258,.21),Vector3(3.5,.076,3.96),ALUMINUM)
	for sign_x: float in [-1,1]:
		_bevel(p+Vector3(sign_x*1.31,.632,.147),Vector3(.58,.77,3.40),INSTRUMENT,.148)
		_box(p+Vector3(sign_x*1.55,.942,.152),Vector3(.12,.101,3.44),ALUMINUM)
	_round(p+Vector3(0,1.236,-.371),width,width*.92,2.77,ALUMINUM,true)
	_round(p+Vector3(0,1.242,.925),width*.931,width*.844,.415,PIPE,true)
	_round(p+Vector3(0,1.073,1.46),width*.75,width*.48,.637,INSTRUMENT,true)
	_round(p+Vector3(0,1.009,2.12),width*.506,width*.506,1.165,ALUMINUM,true)
	_round(p+Vector3(0,1.009,2.714),width*.507,width*.421,.161,INSTRUMENT,true)
	_round(p+Vector3(0,1.009,2.799),.297,.197,.095,COAL,true)
	_round(p+Vector3(0,1.009,2.855),.133,.1,.06,ALUMINUM,true)
	_box(p+Vector3(0,2.723,-.531),Vector3(.455,.145,.662),INSTRUMENT)
	_box(p+Vector3(0,2.817,-.529),Vector3(.409,.064,.563),ALUMINUM)
	for x: float in [-.51,.51]:
		_round(p+Vector3(x,1.86,1.23),.105,.105,.276,SLATE)
		_round(p+Vector3(x,2.033,1.23),.119,.089,.119,Color("ffe16a"))

func _machine(p: Vector3) -> void:
	_box(p+Vector3(0,.447,.17),Vector3(1.58,.894,1.469),INSTRUMENT)
	_round(p+Vector3(-.31,1.161,-.014),.486,.447,1.34,ALUMINUM)
	_round(p+Vector3(-.31,1.869,-.014),.478,.381,.159,PIPE)
	_round(p+Vector3(.431,.91,.242),.294,.265,.533,ALUMINUM)
	_round(p+Vector3(.432,1.231,.242),.267,.26,.158,INSTRUMENT)
	_box(p+Vector3(.49,.704,.939),Vector3(.696,.86,.128),PEACH)
	for i in 3:
		_box(p+Vector3(.284+i*.233,.91,1.019),Vector3(.089,.094,.034),COAL if i%2==0 else WARM)

func _cradle(p: Vector3,length: float) -> void:
	for x: float in [-.35,.35]:
		_box(p+Vector3(x,.12,0),Vector3(.123,.24,length),IRON_RED)
		_box(p+Vector3(x,.51,0),Vector3(.118,.121,length),Color("de8b59"))
	for i in 5:
		var z := (i/4.0-.5)*(length-.16)
		_box(p+Vector3(0,.06,z),Vector3(.85,.106,.109),COAL)
		_box(p+Vector3(0,.59,z),Vector3(.85,.111,.139),IRON_RED)
		if i==4: continue
		var a := p+Vector3(-.36,.125,z)
		var b := a+Vector3(.72,.389,(length-.16)/4.0)
		_patch(SOLID,a,a+Vector3(0,.108,.07),b+Vector3(0,.108,.07),b,Color("b4b094"))

func _lumber(p: Vector2) -> void:
	for i in 5:
		var depth := 2.21-i*.138
		_box(Vector3(p.x,.064+i*.13,p.y),Vector3(.944,.116,depth),Color("a85736"))
		_box(Vector3(p.x,.125+i*.13,p.y),Vector3(.951,.038,depth),Color("db925a"))
		for dx: float in [-.27,.24]:
			_box(Vector3(p.x+dx,.137+i*.13,p.y),Vector3(.053,.021,depth),Color("924c36"))

func _terminal(p: Vector3) -> void:
	_bevel(p+Vector3(0,.164,.162),Vector3(.77,.323,.672),PIPE,.073)
	_bevel(p+Vector3(0,.458,-.119),Vector3(.716,.638,.465),ALUMINUM,.092)
	_box(p+Vector3(0,.491,.124),Vector3(.551,.37,.031),COAL)
	_box(p+Vector3(0,.511,.148),Vector3(.42,.061,.012),Color("9cd5b4"))
	for x in 5:
		_box(p+Vector3(-.26+x*.125,.327,.367),Vector3(.074,.018,.098),ALUMINUM)

func _electronics(p: Vector2) -> void:
	_terminal(Vector3(p.x-.303,.489,p.y-.037))
	_bevel(Vector3(p.x+.447,.684,p.y),Vector3(.719,.485,.697),Color("e6e6f6"),.084)

func _harbor() -> void:
	# Lowered blue basin. Preserve the original repeated wave texture
	# from the Facility atlas; use the lighter central band and dark edge.
	for z in range(4,11):
		for x in range(3,w):
			var source := _uv(6,7) if z>=6 and z<10 and x>=5 else _uv(4,5)
			_strip(source,x,1,Vector2(-.43,z),Vector2(-.43,z+1))
	_group("DockWater")
	_box(Vector3(3.32,-.145,7.5),Vector3(.609,.575,6.70),INSTRUMENT)
	_box(Vector3(13.65,-.154,4.32),Vector3(20.72,.576,.634),INSTRUMENT)
	_box(Vector3(13.65,-.154,10.63),Vector3(20.72,.575,.644),INSTRUMENT)
	_rail(Vector3(3.35,.012,4.28),Vector3(23.94,.012,4.28),INSTRUMENT)
	_rail(Vector3(3.35,.012,4.31),Vector3(3.35,.012,10.69),INSTRUMENT)
	_rail(Vector3(3.35,.012,10.68),Vector3(6.96,.012,10.68),INSTRUMENT)
	_rail(Vector3(9.01,.012,10.68),Vector3(23.94,.012,10.68),INSTRUMENT)
	_rail(Vector3(17.15,.012,11.05),Vector3(17.15,.012,14.93),INSTRUMENT)
	for i in 5:
		var y := -.094*i
		_box(Vector3(8,y-.021,10.88-i*.154),Vector3(1.98,.089,.162),WARM)
		_box(Vector3(8,y+.025,10.928-i*.154),Vector3(1.99,.039,.055),BROWNSTONE)
	_group("PoolRails")
	for x: float in [1.5,6.5,11.5,16.5,21.5]:
		for d: float in [0,1]:
			_box(Vector3(x+d,1.716,3.939),Vector3(.918,.683,.122),COAL)
			_box(Vector3(x+d,1.71,4.007),Vector3(.742,.501,.053),Color("83c5de"))
			_box(Vector3(x+d,1.764,4.039),Vector3(.706,.211,.022),Color("a4d5e6"))
			_box(Vector3(x+d,1.401,4.074),Vector3(.95,.081,.23),ALUMINUM)
	_group("HarborWindows")
	for x in [9,12,15]:
		_stool(x,11,false)
	_group("WaitingStools")
	for p: Vector3 in [Vector3(19,0,11.88),Vector3(21,0,11.93),Vector3(23,0,14.21),Vector3(19,1,11.28)]:
		_crate(p)
	_group("CargoCrates")
	_mat(11,14)

func _crate(p: Vector3) -> void:
	_box(p+Vector3.UP*.431,Vector3(1.866,.861,1.61),BROWNSTONE)
	for i in 8:
		var x := p.x-.813+i*.232
		var tint := Color("d5ac62") if i%2==0 else Color("bd8339")
		_box(Vector3(x,p.y+.857,p.z),Vector3(.227,.085,1.649),tint)
		_box(Vector3(x,p.y+.435,p.z+.831),Vector3(.227,.78,.065),tint.darkened(.23))
	for x: float in [-.87,.87]:
		_box(p+Vector3(x,.44,.873),Vector3(.162,.846,.069),Color("95693e"))

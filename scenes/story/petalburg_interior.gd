extends "res://scenes/story/oldale_interior.gd"
## Five layouts share their entire composite with Oldale (including Wally's
## kitchen). Keep the two distinct layouts here. All coordinates are in the
## original 16px grid; no additional colliders or event state.

const GYM := &"petalburg_gym"
const HALL_PITCH := 13 # 8 playable rows, 5 rows of empty space
const HALL_DEPTH := 8
const OAK := Color("8b4a29")
const CEDAR := Color("ac6a41")
const MAPLE := Color("deac7b")
const HONEY := Color("ffd59c")
const SLATE := Color("414a6a")
const PEWTER := Color("8b8ba4")
var hall_z := -1

func _prepare_art() -> void:
	if town.map_id == GYM:
		art = Image.create(384,int(town.map_data.height)*16,false,Image.FORMAT_RGBA8)
	super()

func _house() -> void:
	if town.map_id != &"petalburg_house_2":
		super()
		return
	for x in [3.5,6.5]:
		_box(Vector3(x,1.67,1.085),Vector3(.98,1.37,.16),SLATE,Rect2(int(x)*16,8,16,16))
		_box(Vector3(x,.97,1.2),Vector3(1.04,.095,.3),Color.WHITE)
		_box(Vector3(x,2.36,1.18),Vector3(1.02,.07,.12),BEECH)
	# Two narrow chests, only the left one has pull handles.
	for i in 2:
		_box(Vector3(i+.5,.62,1.5),Vector3(.96,1.24,.9),BEECH,Rect2(i*16,24,16,15))
		_box(Vector3(i+.5,1.26,1.5),Vector3(.98,.11,.96),PINE if i==0 else Color("a4cd6a"))
	for h in [.29,.85]:
		_box(Vector3(.5,h,1.985),Vector3(.23,.085,.105),CERAMIC)
	_group("Drawers")
	# Mint-framed bookcase. Deep shelves, inset spines, projecting cornice.
	_box(Vector3(9,1.07,1.2),Vector3(1.97,2.14,.25),SLATE,Rect2(129,19,30,19))
	for x in [8.08,9.92]:
		_box(Vector3(x,1.06,1.55),Vector3(.145,2.12,.87),SAGE)
	for h in [.12,1,1.94]:
		_box(Vector3(9,h,1.56),Vector3(1.96,.13,.86),SAGE)
	_box(Vector3(9,2.1,1.55),Vector3(2,.15,.94),Color("acdee6"))
	_box(Vector3(9,2.18,1.55),Vector3(1.87,.05,.85),Color.WHITE)
	for shelf in 2:
		for i in 10:
			var shade: Color = [PINE,SLATE,CERAMIC,BEECH,Color("8b8b8b")][(i*3+shelf)%5]
			var h := .51 + .055*((i+2*shelf)%4)
			_box(Vector3(8.25+.166*i,.19+.88*shelf+h*.5,1.68),Vector3(.145,h,.46),shade)
	_group("Bookshelf")
	_bed()
	_dining_table(9,false)
	_dining_chair(9,3,1)
	_dining_chair(7,5,-1)
	_group("DiningChairs")

func _bed() -> void:
	# Bed occupies exactly the four blocked cells next to the two cabinets.
	# Separate inset pillow, turned-down sheet, padded quilt and bound hem.
	for x in [.42,1.58]:
		for z in [3.18,4.81]:
			_box(Vector3(x,.19,z),Vector3(.13,.38,.13),SLATE)
	_bevel(Vector3(1,.29,4),Vector3(1.44,.19,1.93),SLATE,.08)
	_box(Vector3(1,.58,3.13),Vector3(1.42,1.08,.16),Color("8b8b8b"))
	_box(Vector3(1,1.09,3.13),Vector3(1.51,.1,.2),CERAMIC)
	_bevel(Vector3(1,.48,4.06),Vector3(1.39,.24,1.75),Color("e6def6"),.09)
	_bevel(Vector3(1,.68,3.5),Vector3(.89,.22,.43),Color.WHITE,.13)
	_bevel(Vector3(1,.62,4.37),Vector3(1.44,.32,1.21),Color("838be6"),.12)
	_bevel(Vector3(1,.78,4.35),Vector3(1.29,.075,1.14),Color("a4a4ff"),.09)
	_bevel(Vector3(1,.8,3.86),Vector3(1.45,.13,.24),Color.WHITE,.055)
	_group("Bed",Rect2(.25,2,1.5,1))

func _build_environment() -> void:
	if town.map_id != GYM:
		super()
	else:
		_setup_lighting()

func _position_camera(focus: Vector2) -> void:
	if town.map_id != GYM:
		super(focus)
		return
	# The same map contains nine physically separated halls. Rebuild only
	# on a change of hall, never as the player moves inside a hall.
	var start := floori(focus.y/HALL_PITCH)*HALL_PITCH
	if start != hall_z:
		hall_z = start
		occluders.clear()
		for old in terrain.get_children(): old.free()
		_hall()
	var center := Vector3(w*.5+(focus.x-w*.5)*.035,0,hall_z+4.22+(focus.y-hall_z-4)*.045)
	camera.position = center + camera.basis.z * 18.55

func _sync_terrain(focus: Vector2) -> void:
	super(focus)
	if town.map_id != GYM: return
	for actor in actors:
		var proxy: Node3D = actors[actor]
		var p := proxy.position
		if p.z < hall_z or p.z >= hall_z+HALL_DEPTH:
			proxy.visible = false
		elif hall_z == 0 and p.x > 2 and p.x < 7 and p.z < 4.65:
			# Step up to the raised leader's platform, including the contact shadow.
			proxy.position.y = .39*(1.0-smoothstep(3.65,4.65,p.z))
		elif hall_z > 0 and hall_z != rows-HALL_DEPTH:
			var over_mat := smoothstep(1.35,1.55,minf(p.x,w-p.x))
			over_mat *= smoothstep(2.9,3.19,p.z-hall_z)*(1.0-smoothstep(6.8,7.1,p.z-hall_z))
			proxy.position.y = .065*over_mat

func _hall() -> void:
	var lobby := hall_z == rows-HALL_DEPTH
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Only actual warp cells receive a door or a gap in the front rail.
	var north := []
	var south := []
	for warp in town.map_data.warp_events:
		var row := int(warp.cell.y)-hall_z
		if row==1: north.append(int(warp.cell.x))
		elif row==7: south.append(int(warp.cell.x))
	_hall_shell(lobby,south)
	_group("Shell")
	for x in north:
		_door(x)
	if lobby:
		_lobby()
	elif hall_z == 0:
		_leader()
	else:
		_training()

func _hall_shell(lobby: bool,south: Array) -> void:
	var z := hall_z
	_box(Vector3(4.5,-.18,z+4.66),Vector3(9.47,.34,6.97),OAK)
	_box(Vector3(4.5,-.075,z+8.15),Vector3(9.48,.09,.09),MAPLE)
	# Clean floor swatches from the same room, without the baked statue
	# shadows, platform or mats. Preserve the lobby's double-width exit.
	var floor_uv := Rect2(48,(z+4)*16,16,16) if lobby else Rect2(128,(z+4)*16,16,16)
	for row in range(1,8):
		for x in w:
			_top(floor_uv,x,z+row,1,1,0)
	if lobby: _top(Rect2(64,(z+7)*16,32,16),4,z+7,2,1,.012)
	_box(Vector3(4.5,1.37,z+1.46),Vector3(9.35,2.74,.47),OAK)
	# Individually laid chevron panels, joint strips and lintel.
	for i in 18:
		var x := .25+i*.5
		_box(Vector3(x,1.31,z+1.735),Vector3(.489,2.28,.13),CEDAR,Rect2(48,z*16+13,8,17))
	_box(Vector3(4.5,.12,z+1.79),Vector3(9.12,.24,.14),OAK)
	_box(Vector3(4.5,2.51,z+1.64),Vector3(9.47,.31,.54),OAK)
	_box(Vector3(4.5,2.75,z+1.57),Vector3(9.57,.19,.74),HONEY)
	for x in [-.09,9.09]:
		_box(Vector3(x,1.34,z+1.72),Vector3(.39,2.68,.5),MAPLE)
		_box(Vector3(x,1.31,z+1.97),Vector3(.18,2.48,.08),HONEY)
		for h in [.19,2.43]:
			_box(Vector3(x,h,z+1.72),Vector3(.46,.27,.61),OAK)
		for i in 3:
			var h := 2.18-i*.66
			_box(Vector3(x,h*.5,z+2.16+i*.32),Vector3(.24,h,.32),CEDAR)
			_box(Vector3(x,h,z+2.16+i*.32),Vector3(.29,.1,.33),HONEY)
		_box(Vector3(x,.2,z+5.49),Vector3(.25,.4,5.14),CEDAR)
		_box(Vector3(x,.42,z+5.49),Vector3(.29,.11,5.2),HONEY)
	for x in w:
		if x in south:
			_box(Vector3(x+.5,-.045,z+8.11),Vector3(1,.095,.28),HONEY)
			if not lobby:
				_box(Vector3(x+.5,.009,z+7.92),Vector3(1,.016,.14),OAK)
				_box(Vector3(x+.5,.018,z+7.9),Vector3(1,.012,.046),HONEY)
		else:
			_box(Vector3(x+.5,.06,z+8.035),Vector3(1,.16,.1),CEDAR)

func _door(col: int) -> void:
	var x := col+.5
	var z := hall_z+1.89
	_box(Vector3(x,1.09,z),Vector3(1.12,2.18,.21),SLATE)
	_box(Vector3(x,1.02,z+.115),Vector3(.92,2.04,.07),PEWTER,Rect2(col*16+2,hall_z*16+13,12,16))
	for offset in [-.55,.55]:
		_box(Vector3(x+offset,1.1,z+.08),Vector3(.095,2.2,.21),SLATE)
	_box(Vector3(x,2.18,z+.07),Vector3(1.27,.14,.25),SLATE)
	_box(Vector3(x,.032,z+.195),Vector3(1.02,.065,.32),MAPLE)
	_box(Vector3(x-.31,.95,z+.2),Vector3(.095,.22,.13),Color("f6a44a"))
	_group("Door"+str(col))

func _training() -> void:
	var z := hall_z
	# Each panel is a two-cell woven mat. Source edging switches between
	# green, blue and vermilion according to the individual room.
	var trim := art.get_pixel(24,(z+3)*16)
	for x in [1.5,2.5,5.5,6.5]:
		for row in ([3,5] if x==1.5 or x==6.5 else [4]):
			_mat(x,z+row,1,2,trim)
	for row in [3,6]:
		for x in [2.5,4.5]:
			_mat(x,z+row,2,1,trim)
	for row in [4,5]:
		_mat(3.5,z+row,2,1,trim)
	_group("Tatami")
	_box(Vector3(4.5,2.28,z+1.97),Vector3(2.1,.72,.23),Color("624a94"),Rect2(56,z*16+5,32,11))
	_group("Plaque")

func _mat(x: float,z: float,width: float,depth: float,trim: Color) -> void:
	_box(Vector3(x+width*.5,.029,z+depth*.5),Vector3(width-.012,.058,depth-.012),trim)
	_top(Rect2(x*16,z*16,width*16,depth*16),x+.008,z+.008,width-.016,depth-.016,.065)

func _lobby() -> void:
	var z := hall_z
	# The lobby's central tokonoma: stepped niche, contrasting inset shelf,
	# small ceramic vase and the light flower picked out in the tile art.
	_box(Vector3(4.5,1.14,z+1.815),Vector3(1.61,2.27,.051),OAK)
	_box(Vector3(4.5,.53,z+1.92),Vector3(1.69,.22,.28),CEDAR)
	_box(Vector3(4.5,.66,z+1.93),Vector3(1.64,.065,.33),Color("bd4a31"))
	for x in [3.66,5.34]:
		_box(Vector3(x,1.19,z+1.92),Vector3(.19,2.38,.26),SLATE)
		_box(Vector3(x,1.2,z+2.06),Vector3(.066,2.1,.04),PEWTER)
		for h in [.18,2.25]:
			_box(Vector3(x,h,z+1.92),Vector3(.25,.095,.31),PEWTER)
	_bevel(Vector3(4.5,.88,z+1.994),Vector3(.41,.39,.31),SLATE,.11)
	_bevel(Vector3(4.5,1.1,z+1.994),Vector3(.25,.1,.24),PEWTER,.07)
	_box(Vector3(4.5,1.35,z+2),Vector3(.055,.49,.08),Color("187b18"))
	for side in [-1,1]:
		_bevel(Vector3(4.5+side*.15,1.36-side*.12,z+2.02),Vector3(.28,.145,.21),Color("31b44a"),.065)
	for i in 6:
		var a := i*TAU/6
		_bevel(Vector3(4.5+.16*cos(a),1.71+.16*sin(a),z+2.016),Vector3(.21,.21,.14),Color.WHITE,.055)
	_bevel(Vector3(4.5,1.71,z+2.09),Vector3(.2,.2,.11),Color("f6e683"),.044)
	_group("FlowerAlcove")
	for x in [1,7]:
		var p := Vector3(x+.5,0,z+6.5)
		_bevel(p+Vector3.UP*.075,Vector3(.94,.15,.94),SLATE,.1)
		_bevel(p+Vector3.UP*.18,Vector3(.87,.1,.87),Color("bdbdcd"),.065)
		_box(p+Vector3.UP*.58,Vector3(.73,.77,.73),Color("949494"),Rect2(18,z*16+97,12,11))
		_bevel(p+Vector3.UP*1.01,Vector3(.92,.17,.91),SLATE,.1)
		_bevel(p+Vector3.UP*1.13,Vector3(.98,.16,.94),Color("cdcdc5"),.1)
		_stone_ball(p+Vector3.UP*1.5)
		_group("Statue"+str(x),Rect2(x-.04,z+4.35,1.08,1.65))

# Tilt the band and medallion toward the player as in the lobby artwork.
func _stone_ball(center: Vector3) -> void:
	var tilt := Basis(Vector3.RIGHT,-.55)
	var bands := [-PI*.5,-1.13,-.67,-.34,-.108,.108,.38,.79,1.16,PI*.5]
	for j in range(bands.size()-1):
		for i in 14:
			var a := TAU*i/14
			var b := TAU*(i+1)/14
			var tint := Color("bdbdcd") if j<4 else Color("7b7b62")
			if i==4 and j==6: tint = Color("b4b4a4")
			if i==4 and j==7: tint = Color.WHITE
			if j==4: tint = SLATE
			var low: float = bands[j]
			var high: float = bands[j+1]
			_patch(SOLID,center+tilt*_sphere_point(a,high),center+tilt*_sphere_point(b,high),
				center+tilt*_sphere_point(b,low),center+tilt*_sphere_point(a,low),tint)
	var pin := center+tilt*Vector3(0,0,.327)
	_box(pin,Vector3(.17,.17,.1),SLATE)
	_box(pin+tilt*Vector3(0,0,.047),Vector3(.1,.1,.055),Color.WHITE)

func _sphere_point(a: float, v: float) -> Vector3:
	return Vector3(cos(a)*cos(v),sin(v),sin(a)*cos(v))*.336

func _leader() -> void:
	# Raised tatami dais with slatted sides, recessed blue panel and stairs.
	_bevel(Vector3(4.5,.16,2.98),Vector3(4.87,.32,2.04),OAK,.13)
	_bevel(Vector3(4.5,.35,2.98),Vector3(4.85,.07,2.05),Color("cd8b62"),.12)
	_top(Rect2(38,37,68,16),2.28,2.15,4.44,1.66,.39)
	for side in [-1,1]:
		for i in 4:
			_box(Vector3(4.5+side*(1.56+i*.21),.17,4.015),Vector3(.105,.3,.085),CEDAR)
	for i in 3:
		var h := .3-.1*i
		_box(Vector3(4.5,h*.5,4.095+i*.18),Vector3(2.89,h,.18),OAK)
		_box(Vector3(4.5,h,4.095+i*.18),Vector3(2.91,.037,.18),MAPLE)
	_group("Dais")
	for x in [2,7]:
		_box(Vector3(x,1.79,1.914),Vector3(2.08,1.13,.23),OAK,Rect2(16,13,32,9))
		for i in 9:
			_box(Vector3(x-1+i*.25,1.79,2.053),Vector3(.09,1.12,.086),CEDAR)
		_box(Vector3(x,1.22,1.98),Vector3(2.18,.09,.33),MAPLE)
		_top(Rect2(16,42,16,12),1 if x==2 else 7,2.43,1,.9,.009)
	# Two linked iron rings and their highlights project from the central bay.
	for i in 2:
		var p := Vector3(4.5+(i*2-1)*.194,2.15-.23*i,1.964+i*.083)
		_bevel(p,Vector3(.4,.4,.21),SLATE,.12)
		_bevel(p+Vector3(0,0,.106),Vector3(.31,.31,.11),PEWTER,.09)
		_box(p+Vector3(0,0,.17),Vector3(.145,.145,.04),SLATE)
		_box(p+Vector3(-.086,.112,.175),Vector3(.083,.054,.04),Color.WHITE)
	_group("Clerestory")

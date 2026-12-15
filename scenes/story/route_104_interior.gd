extends "res://scenes/story/oldale_interior.gd"
## The tatami cabin and the flower shop each have a different floor plan,
## wall height, exit, set of furniture and palette. Only their joinery and
## camera conventions are shared with Oldale's interiors.
const NAVY := Color("414a6a")
const BRASS := Color("d5c54a")
const RUSH := Color("6a8b31")
const JADE := Color("629c62")
const PALE := Color("9cd59c")
const OAT := Color("e6e68b")
const HONEY := Color("e6a44a")
const CHESTNUT := Color("b47341")
const ROSE := Color("ee7b83")
const CORNFLOWER := Color("4173d5")
const PINK := Color("ffc5cd")
const ICE := Color("eef6ff")
var _florist := false

func _prepare_art() -> void:
	super()
	_florist = town.map_id == &"route_104_flower_shop"
	if not _florist:
		# Lift the cup out of the tabletop texture before we place the real one.
		art.fill_rect(Rect2i(126,70,9,12),art.get_pixel(122,74))
		# Trim the portholes to round faces, keeping the source glass intact.
		for u in [88,104]:
			for j in range(-7,7):
				for i in range(-7,7):
					if Vector2(i+.5,j+.5).length()>5.9:
						art.set_pixel(u+i,16+j,Color.TRANSPARENT)

func _position_camera(focus: Vector2) -> void:
	var middle := Vector3(w*.5,0,4.34)
	middle.x += (focus.x-w*.5)*.026
	middle.z += (focus.y-4.5)*.043
	camera.position = middle + camera.basis.z*(26.74 if _florist else 20.42)

func _shell() -> void:
	var panel := OAT if _florist else BRASS
	var trim := JADE if _florist else BEECH
	var edge := PALE if _florist else PINE
	var exit_x := int(town.map_data.warp_events[0].cell.x)
	_box(Vector3(w*.5,-.19,5),Vector3(w+.42,.35,8.36),trim)
	for z in range(1,rows):
		for x in w:
			var uv := Vector2(4,4)
			if not _florist and z>=7:
				uv = Vector2(x,z)
				if z==8 and x in [5,6]: uv.x = 4
			_top(Rect2(uv*16,Vector2(16,16)),x,z,1,1,0)
	if not _florist:
		_box(Vector3(w*.5,.031,7.08),Vector3(w,.061,.18),BRASS)
	_top(Rect2(16*exit_x,128,32,16),exit_x,8,2,1,.015)
	for cut in [[0,exit_x],[exit_x+2,w]]:
		_box(Vector3((cut[0]+cut[1])*.5,.05,9.06),Vector3(cut[1]-cut[0],.11,.17),edge)
	_box(Vector3(exit_x+1,-.065,9.1),Vector3(2,.14,.26),trim)
	# Source wall, wainscot and exposed timber posts. Taper side walls
	# toward the viewer so the entrance and the last display are visible.
	_box(Vector3(w*.5,1.38,.78),Vector3(w+.41,2.76,.45),panel)
	_box(Vector3(w*.5,.24,1.06),Vector3(w,.48,.13),trim)
	_box(Vector3(w*.5,.51,1.08),Vector3(w,.11,.14),edge)
	_box(Vector3(w*.5,2.68,.85),Vector3(w+.51,.21,.66),Color("ffffbd") if _florist else Color("d5b483"))
	_box(Vector3(w*.5,2.53,1.05),Vector3(w,.08,.16),Color("bdbd94") if _florist else BEECH)
	for x: float in [-.08,w+.08]:
		_box(Vector3(x,.23,5.6),Vector3(.24,.46,6.95),panel)
		_box(Vector3(x,.46,5.6),Vector3(.26,.09,6.95),trim)
		for i in 4:
			var h := 2.55-i*.59
			_box(Vector3(x,h*.5,1.16+.286*i),Vector3(.24,h,.31),panel)
			_box(Vector3(x,h,1.16+.286*i),Vector3(.27,.09,.32),trim)
	var columns := [.17,5.48,14.82] if _florist else [.2,4.2,7.8,11.8]
	for x: float in columns:
		var wood := Rect2(80,10,15,29) if _florist else Rect2(1,4,6,31)
		_box(Vector3(x,1.33,1.18),Vector3(.45,2.6,.32),panel if _florist else GRAIN,wood)
		_box(Vector3(x,2.65,1.17),Vector3(.49,.19,.39),panel)

func _house() -> void:
	if _florist:
		_flower_shop()
	else:
		_cabin()

func _cabin() -> void:
	# The two turquoise portholes are cut separately with round rims.
	for x in [5.5,6.5]:
		var center := Vector3(x,1.69,1.055)
		var uv := Vector2(x*16,16)
		for i in 16:
			var a := Vector2(cos(i*TAU/16),sin(i*TAU/16))
			var b := Vector2(cos((i+1)*TAU/16),sin((i+1)*TAU/16))
			var u := Vector3(a.x,a.y,0)
			var v := Vector3(b.x,b.y,0)
			var rim := center+Vector3.BACK*.04
			_patch(SOLID,center+u*.42,center+v*.42,rim+v*.365,rim+u*.365,Color("bdac52"))
			_patch(SOLID,rim+u*.38,rim+v*.38,rim+v*.345,rim+u*.345,LEMON if i<8 else BEECH)
		_strip(Rect2(uv-Vector2(6,6),Vector2(12,12)),x-.39,.78,Vector2(2.08,1.068),Vector2(1.30,1.068))
		_box(center+Vector3.BACK*.04,Vector3(.071,.68,.05),SAGE)
		_box(center+Vector3.BACK*.04,Vector3(.68,.071,.05),SAGE)
	_group("Portholes")
	# Three-drawer dresser, short drawer unit and glass cabinet, sampled
	# directly from the authored wall. Leave row 2 open for the actors.
	for item in [[1.75,1.41,1.72,Rect2(17,18,23,22)],[8.5,.94,1.25,Rect2(129,25,14,15)],[10,1.94,1.75,Rect2(144,19,32,21)]]:
		var x: float = item[0]
		var width: float = item[1]
		var h: float = item[2]
		_box(Vector3(x,h*.5,1.57),Vector3(width,h,.77),GRAIN,item[3])
		_box(Vector3(x,h+.065,1.56),Vector3(width+.04,.13,.86),LACQUER if x==10 else PINE)
		if x<10:
			for i in (3 if x<2 else 2):
				for dx: float in ([-.39,0,.39] if x<2 else [0]):
					_box(Vector3(x+dx,.43+i*.5,1.99),Vector3(.095,.08,.095),LEMON)
		else:
			_box(Vector3(x,1.2,1.97),Vector3(.06,.83,.06),BEECH)
			_box(Vector3(x,.67,1.97),Vector3(width,.085,.06),BEECH)
	_group("Cabinets")
	for cell in [Vector2(.5,3.5),Vector2(1.5,3.5),Vector2(.5,4.5)]:
		_jar(cell)
	_group("Jars",Rect2(0,1.9,2,1.15))
	_dining_table(8,true)
	_bevel(Vector3(9.5,.16,5.5),Vector3(.87,.32,.82),BEECH,.15)
	_bevel(Vector3(9.5,.36,5.5),Vector3(.83,.17,.78),BRASS,.17)
	_top(Rect2(147,84,10,8),9.19,5.23,.62,.54,.45)
	seats[Vector2i(9,5)] = true
	_group("Cushion")

func _jar(cell: Vector2) -> void:
	var center := Vector3(cell.x,0,cell.y)
	var radius := [.24,.4,.41,.26,.29,.195,.16]
	var levels := [0,.24,.49,.68,.76,.76,.52]
	var colors := [Color("9c6a10"),Color("bd8b31"),Color("deac52"),BRASS,PEACH,NAVY]
	for i in 12:
		var a := Vector3(sin(i*PI/6),0,cos(i*PI/6))
		var b := Vector3(sin((i+1)*PI/6),0,cos((i+1)*PI/6))
		for level in 6:
			var lo: Vector3 = center+Vector3.UP*levels[level]
			var hi: Vector3 = center+Vector3.UP*levels[level+1]
			var c: Color = colors[level]
			_patch(SOLID,lo+a*radius[level],lo+b*radius[level],hi+b*radius[level+1],hi+a*radius[level+1],c.darkened(.12+.1*a.x))
		var p := center+Vector3.UP*.52
		_patch(SOLID,p,p+a*.16,p+b*.16,p,NAVY)

func _flower_shop() -> void:
	# Framed flower print, window and four narrow clerestory panes.
	_box(Vector3(1.5,1.82,1.16),Vector3(.76,.98,.17),CHESTNUT,Rect2(18,10,12,13))
	_box(Vector3(4.5,1.8,1.16),Vector3(.9,1.05,.16),JADE,Rect2(65,10,14,14))
	for x in [7,8,11,12]:
		_box(Vector3(x+.5,2.16,1.16),Vector3(.86,.49,.16),NAVY,Rect2(x*16+1,10,13,5))
	_group("Windows")
	# L-counter at the three actual sales tiles, with till and pad.
	_bevel(Vector3(1.5,.45,4),Vector3(.89,.9,3.83),JADE,.13)
	_bevel(Vector3(1.5,.93,4),Vector3(.98,.16,3.96),HONEY,.15)
	_box(Vector3(.54,.51,5.5),Vector3(.93,.78,.74),CHESTNUT)
	_box(Vector3(.55,.93,5.5),Vector3(1,.16,.82),HONEY)
	_box(Vector3(1.52,1.18,2.55),Vector3(.78,.34,.6),Color("b4acb4"),Rect2(18,33,14,13))
	_box(Vector3(1.66,1.39,2.42),Vector3(.52,.19,.42),ICE)
	_box(Vector3(1.48,1.022,3.78),Vector3(.48,.024,.43),PEARL)
	_group("Checkout",Rect2(0,4.4,1,1.04))
	# The rear seed shelf stands between the ceramic flower vases.
	_box(Vector3(8,.88,2.45),Vector3(1.91,1.76,.8),NAVY,Rect2(113,20,30,27))
	for h: float in [.19,.95,1.75]:
		_box(Vector3(8,h,2.5),Vector3(2,.087,.91),ICE)
	for x: float in [7.055,8.945]:
		_box(Vector3(x,.9,2.47),Vector3(.095,1.79,.9),Color("a4a4ac"))
	_group("SeedShelf")
	for x: float in [2.21,2.73,6.72,9.73]:
		_bevel(Vector3(x,.36,1.77),Vector3(.37,.72,.35),ICE,.09)
		_bevel(Vector3(x,.74,1.77),Vector3(.41,.11,.41),PEARL,.1)
		_bevel(Vector3(x,.8,1.77),Vector3(.31,.025,.31),NAVY,.1)
		for i in 2:
			var flower := Vector3(x-.09+i*.18,1.23+i*.13,1.76+i*.12)
			_box(flower-Vector3.UP*.25,Vector3(.036,.56,.04),JADE)
			var pigment := Color("ffe359") if x<2.5 else CORNFLOWER if x<3 else PINK if x<7 else PALE
			_blossom(flower,pigment,.115)
	_group("Vases")
	# Orange stools: keep the stool occupied by the clerk, too.
	for x in [0,6,10]:
		var p := Vector3(x+.5,0,3.5)
		for dx: float in [-.21,.21]:
			for dz: float in [-.21,.21]:
				_box(p+Vector3(dx,.21,dz),Vector3(.08,.42,.08),CHESTNUT)
		_bevel(p+Vector3.UP*.39,Vector3(.75,.14,.75),CHESTNUT,.21)
		_bevel(p+Vector3.UP*.51,Vector3(.71,.13,.71),HONEY,.22)
		seats[Vector2i(x,3)] = true
	_group("Stools")
	# Match each end of the green stands and every wooden box by its own
	# footprint. The east stand deliberately runs to the cutaway wall.
	for bed in [Rect2i(10,2,4,1),Rect2i(6,5,2,3),Rect2i(14,5,1,3)]:
		_stand(bed)
		_group("FlowerStands",Rect2(bed.position.x,bed.position.y-1.48,bed.size.x,1.47))
	for bed in [Rect2i(11,3,2,1),Rect2i(5,6,1,2),Rect2i(8,6,1,2),Rect2i(12,5,2,3),Rect2i(0,7,1,2)]:
		_box_bed(bed)
		_group("Bouquets",Rect2(bed.position.x,bed.position.y-1.19,bed.size.x,1.18))

func _stand(bed: Rect2i) -> void:
	var mid := Vector2(bed.position)+Vector2(bed.size)*.5
	_box(Vector3(mid.x,.48,mid.y),Vector3(bed.size.x-.03,.15,bed.size.y-.03),PALE)
	for x in range(bed.position.x,bed.end.x):
		for z in range(bed.position.y,bed.end.y):
			for dx: float in [.11,.89]:
				for dz: float in [.11,.89]:
					_box(Vector3(x+dx,.22,z+dz),Vector3(.07,.44,.07),NAVY)
			var p := Vector3(x+.5,.56,z+.5)
			if z==2:
				# A miniature row of clay pots behind the four ceramic vases.
				for dx: float in [-.24,.24]:
					var pot := p+Vector3(dx,.14,-.29)
					_bevel(pot,Vector3(.34,.28,.34),CHESTNUT,.08)
					_bevel(pot+Vector3.UP*.24,Vector3(.4,.31,.41),JADE,.14)
					_bevel(pot+Vector3.UP*.38,Vector3(.21,.11,.26),PALE,.08)
				p.z += .19
			var clay := (ICE if x%2==0 else OAT) if z==2 else CHESTNUT
			_bevel(p+Vector3.UP*.18,Vector3(.54,.36,.54),clay,.11)
			_bevel(p+Vector3.UP*.39,Vector3(.62,.1,.62),clay.darkened(.12) if z==2 else Color("8b5252"),.13)
			_sprig(p+Vector3.UP*.44)
			if z==2:
				_blossom(p+Vector3.UP*.78,Color.WHITE if x%2==0 else ROSE,.22)

func _sprig(origin: Vector3) -> void:
	for n in 8:
		var axis := Vector3(sin(n*PI/4),0,cos(n*PI/4))
		var side := Vector3(axis.z,0,-axis.x)*.114
		var tip := origin+Vector3.UP*(.52 if n%2 else .32)+axis*.36
		var mid := origin.lerp(tip,.6)+Vector3.UP*.08
		_patch(SOLID,origin,mid-side,tip,mid,JADE)
		_patch(SOLID,origin,mid,tip,mid+side,PALE)

func _box_bed(bed: Rect2i) -> void:
	var colors := [PINK,CORNFLOWER,Color.WHITE,ROSE]
	for x in range(bed.position.x,bed.end.x):
		for z in range(bed.position.y,bed.end.y):
			var p := Vector3(x+.5,0,z+.5)
			_box(p+Vector3.UP*.245,Vector3(.86,.49,.95),CHESTNUT)
			for side: float in [-.39,.39]:
				_box(p+Vector3(side,.295,0),Vector3(.09,.59,.97),Color("8b5252"))
			for h: float in [.18,.45]:
				_box(p+Vector3(0,h,.475),Vector3(.8,.06,.06),HONEY)
			_sprig(p+Vector3.UP*.45)
			for n in 4:
				var flower := p+Vector3(-.19+(n%2)*.38,.84+.08*sin(n+x),-.2+(n>>1)*.41)
				_blossom(flower,colors[(n+z+x)%4],.167)

func _blossom(p: Vector3,color: Color,r: float) -> void:
	for i in 5:
		var a := i*TAU/5
		var pos := p+Vector3(sin(a),-.38*cos(a),.83*cos(a))*r*.71
		_bevel(pos,Vector3(r*.88,r*.57,r*.83),color,r*.29)
	_bevel(p+Vector3.UP*r*.17,Vector3(r*.86,r*.55,r*.82),Color("ffe751"),r*.28)

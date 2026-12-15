extends "res://scenes/story/petalburg_interior.gd"
## Five composites match earlier towns pixel for pixel. The bike shop,
## Game Corner and Gym use their own imported metatiles and solid fixtures.
## Collision, machine interactions and the Gym's switch state stay in DataMap.

const GYM_ID := &"mauville_gym"
const BIKE_ID := &"mauville_bike_shop"
const GAME_ID := &"mauville_game_corner"
const STEEL_GREEN := Color("acbdac")
const MOSS := Color("acac8b")
const TAUPE := Color("947b6a")
const TIGER := Color("f6c55a")
const INK_BLUE := Color("52526a")
const CYAN := Color("62accd")
const TEAL := Color("31839c")
const VERMILION := Color("f65252")
const BRICK_RED := Color("a44a41")
const SILVER := Color("d5deee")
const VIOLET := Color("bd94c5")
const PERIWINKLE := Color("9ca4de")
const LEMON_YELLOW := Color("f6e641")

func _prepare_art() -> void:
	if town.map_id == GYM_ID:
		art = Image.create(384,int(town.map_data.height)*16,false,Image.FORMAT_RGBA8)
	super()
	shop = town.map_id == &"mauville_mart"
	upper = town.map_id == &"mauville_center_2f"
	clinic = upper or town.map_id == &"mauville_center"

func _position_camera(focus: Vector2) -> void:
	if town.map_id == GYM_ID:
		var center := Vector3(w*.5+(focus.x-w*.5)*.21,0,clampf(focus.y-.65,5.85,16.25))
		camera.position = center + camera.basis.z*20.7
	elif town.map_id==GAME_ID:
		var center := Vector3(w*.5+(focus.x-w*.5)*.056,0,rows*.5+(focus.y-rows*.5)*.06)
		camera.position = center + camera.basis.z*37.2
	elif town.map_id==BIKE_ID:
		var center := Vector3(w*.5+(focus.x-w*.5)*.055,0,rows*.5+(focus.y-rows*.5)*.045)
		camera.position = center + camera.basis.z*23.15
	else:
		super(focus)

func _build_environment() -> void:
	if town.map_id not in [BIKE_ID,GAME_ID,GYM_ID]:
		super()
		return
	_setup_lighting()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	match town.map_id:
		BIKE_ID: _bike_shop()
		GAME_ID: _game_corner()
		GYM_ID: _electric_gym()

func _sync_terrain(focus: Vector2) -> void:
	super(focus)
	for actor in actors:
		var proxy: Node3D = actors[actor]
		if town.map_id==GYM_ID:
			var p := proxy.position
			if p.x >= 4 and p.x <= 6 and p.z >= 1.97 and p.z <= 4.45:
				proxy.position.y = .37*(1.0-smoothstep(3.66,4.45,p.z))
		elif town.map_id==GAME_ID and seats.has(actor.cell) and not actor.is_moving:
			var left: bool = actor.cell.x in [1,6]
			proxy.position.x += .055 if left else -.055

func _floor_sample(x: int, z: int, width: int, depth: int, uv: Vector2i) -> void:
	var swatch := Rect2(Vector2(uv)*16,Vector2(16,16))
	for col in range(x,x+width):
		for row in range(z,z+depth):
			_top(swatch,col,row,1,1,0)

func _lip(exit_x: int,color: Color) -> void:
	var z := rows+.055
	_box(Vector3(exit_x+1,-.066,z),Vector3(2,.15,.36),color)
	_box(Vector3(exit_x*.5,.048,z),Vector3(exit_x,.122,.115),color)
	_box(Vector3((exit_x+2+w)*.5,.048,z),Vector3(w-exit_x-2,.122,.115),color)
	_top(Rect2(exit_x*16,(rows-1)*16,32,16),exit_x,rows-1,2,1,.011)

func _cut_side(h: float,color: Color,trim: Color) -> void:
	for x in [-.14,w+.14]:
		for i in 3:
			var rise := h - .59*i
			_box(Vector3(x,rise*.5,1.32+i*.32),Vector3(.26,rise,.33),color)
			_box(Vector3(x,rise,1.32+i*.32),Vector3(.29,.11,.34),trim)
		var mid := (rows+2.12)*.5
		_box(Vector3(x,.19,mid),Vector3(.27,.38,rows-2.12),color)
		_box(Vector3(x,.39,mid),Vector3(.3,.105,rows-2.12),trim)

func _bike_shop() -> void:
	_box(Vector3(6,-.185,5),Vector3(12.45,.34,8.36),SLATE)
	_floor_sample(0,1,w,rows-1,Vector2i(8,6))
	_lip(3,Color("94c531"))
	_box(Vector3(6,1.24,.86),Vector3(12.39,2.48,.53),MOSS)
	_box(Vector3(6,2.52,.86),Vector3(12.45,.18,.61),Color("eeeede"))
	_box(Vector3(6,.168,1.16),Vector3(12.1,.336,.113),TAUPE)
	for x in [2.31,5.27,8.29,11.22]:
		_box(Vector3(x,1.3,1.154),Vector3(.054,2.31,.077),Color("cdcdb4"))
	_cut_side(2.45,MOSS,Color("eeeede"))
	_group("Shell")
	for col in [0,10]:
		var north := 2.48 if col==0 else 5.02
		var d := rows-north
		_box(Vector3(col+.9,.078,north+d*.5),Vector3(1.78,.155,d),STEEL_GREEN)
		_box(Vector3(col+.9,.142,north+d*.5),Vector3(1.73,.048,d-.04),Color("d5ded5"))
		var edge := 1.72 if col==0 else 10.08
		_box(Vector3(edge,.093,north+d*.5),Vector3(.138,.182,d),Color("83948b"))
		for k in range(ceili(north),rows):
			_box(Vector3(edge,.199,k+.4),Vector3(.146,.055,.56),Color("eeeede"))
	_group("DisplayPlatforms")
	_box(Vector3(3.47,.49,3.458),Vector3(2.85,.98,.91),Color("397b9c"),Rect2(32,62,48,9))
	_box(Vector3(2.49,.54,2.66),Vector3(.93,1.08,1.68),TAUPE)
	_box(Vector3(5.45,.35,3.46),Vector3(1.03,.69,.86),TAUPE)
	for x in [2.09,4.83]:
		_box(Vector3(x,.42,3.948),Vector3(.12,.84,.108),Color("739cb4"))
	_bevel(Vector3(3.5,1.02,3.46),Vector3(2.95,.14,.96),TIGER,.071)
	_bevel(Vector3(2.49,1.023,2.66),Vector3(.944,.14,1.7),TIGER,.071)
	_bevel(Vector3(5.45,.765,3.46),Vector3(1.029,.123,.967),TIGER,.09)
	_top(Rect2(33,48,45,9),2.04,3.0,2.91,.89,1.097)
	_top(Rect2(80,48,16,9),4.94,3.007,1.02,.9,.83)
	_bevel(Vector3(2.47,1.173,2.2),Vector3(.73,.18,.69),SLATE,.074)
	_box(Vector3(2.35,1.36,2.01),Vector3(.52,.48,.23),Color("eeeede"),Rect2(33,24,8,10))
	_top(Rect2(39,26,8,11),2.63,1.953,.23,.51,1.29)
	_group("SalesCounter")
	# Two low divider blocks and the one higher north dividing wall.
	_box(Vector3(6.5,1.17,2.46),Vector3(.58,2.34,2.78),MOSS)
	_box(Vector3(6.5,2.352,2.46),Vector3(.63,.112,2.79),Color("eeeede"))
	for x in [6.995,10.995]:
		_box(Vector3(x,.633,4.47),Vector3(1.97,1.266,1.28),TAUPE)
		_box(Vector3(x,1.294,4.47),Vector3(1.98,.098,1.29),Color("eeeede"))
		_box(Vector3(x,.69,5.12),Vector3(.98,.94,.035),MOSS)
		_box(Vector3(x-.08,.7,5.151),Vector3(.046,.923,.038),Color("cdcdb4"))
	_group("Partition",Rect2(6.15,1.84,1.12,2.01))
	for x in [8.0,11.0]:
		for dx in [-.81,.81]:
			for z in [1.31,1.94]:
				_box(Vector3(x+dx,.439,z),Vector3(.154,.88,.153),TAUPE)
		_bevel(Vector3(x,.94,1.65),Vector3(1.93,.14,.94),TAUPE,.1)
		_top(Rect2(112,20,29,11),x-.96,1.19,1.92,.93,1.02)
		_box(Vector3(x+.59,1.15,1.66),Vector3(.44,.27,.61),Color("c54a41"))
		_box(Vector3(x+.59,1.29,1.37),Vector3(.44,.12,.16),Color("ff7b4a"))
		_box(Vector3(x,1.65,1.153),Vector3(.94,.8,.164),SLATE,Rect2(113,12,14,8))
	_group("Workbenches")
	_box(Vector3(1,1.26,1.48),Vector3(1.94,2.51,.72),STEEL_GREEN,Rect2(1,11,30,27))
	for h in [.08,1.0,1.65,2.45]:
		_box(Vector3(1,h,1.77),Vector3(1.98,.073,.21),STEEL_GREEN)
	for x in [.08,1.92]:
		_box(Vector3(x,1.25,1.83),Vector3(.09,2.5,.17),Color("d5ded5"))
	for x in [3.48,4.48,5.52]:
		_box(Vector3(x,1.83,1.214),Vector3(.9,.47,.074),MOSS,Rect2(int(x)*16+1,10,14,11))
	_group("PartsShelf")
	for i in 6:
		_bicycle(.74,2.95+i,Color("4a4ad5") if i in [2,5] else Color("d5c541"))
	for i in 3:
		_bicycle(11.22,5.48+i,Color("c54a41") if i==0 else Color("d5c541"))
	_group("BikeBanks")

func _bicycle(x: float,z: float,paint: Color) -> void:
	var axle := Vector3(x,.455,z)
	var rear := axle+Vector3(-.42,0,.16)
	var front := axle+Vector3(.48,0,-.17)
	# Thin tyres with separate lighter rims, hubs and crossed spokes.
	for hub in [rear,front]:
		_wheel(hub)
	var crank := axle+Vector3(-.075,.022,-.03)
	var seat := axle+Vector3(-.22,.48,.034)
	var stem := axle+Vector3(.29,.525,-.1)
	for pair in [[rear,seat],[rear,crank],[crank,seat],[seat,stem],[stem,crank],[stem,front]]:
		_tube(pair[0],pair[1],.049,paint)
	_tube(front,stem+Vector3(.022,.11,.067),.049,PEWTER)
	_tube(seat,seat+Vector3(0,.098,0),.043,PEWTER)
	_bevel(seat+Vector3(-.055,.12,0),Vector3(.27,.065,.145),SLATE,.046)
	_tube(stem,stem+Vector3(.027,.146,.021),.038,PEWTER)
	_tube(stem+Vector3(.02,.14,-.137),stem+Vector3(.03,.14,.197),.045,SLATE)
	_tube(crank+Vector3(0,0,-.13),crank+Vector3(.12,.05,.13),.032,SLATE)

func _wheel(center: Vector3) -> void:
	# Wheel normals are oblique to the camera, like the source bike art.
	var along := Vector3(.935,0,-.354)
	var side := Vector3(.354,0,.935)
	for i in 14:
		var a := TAU*i/14
		var b := TAU*(i+1)/14
		var da := along*cos(a)+Vector3.UP*sin(a)
		var db := along*cos(b)+Vector3.UP*sin(b)
		var f := side*.043
		_patch(SOLID,center+da*.307+f,center+db*.307+f,center+db*.246+f,center+da*.246+f,SLATE)
		_patch(SOLID,center+db*.307-f,center+da*.307-f,center+da*.246-f,center+db*.246-f,INK_BLUE)
		_patch(SOLID,center+da*.307-f,center+db*.307-f,center+db*.307+f,center+da*.307+f,SLATE)
		_patch(SOLID,center+da*.266+f,center+db*.266+f,center+db*.242+f,center+da*.242+f,Color("cdcdb4"))
		if i%2==0: _tube(center+f,center+da*.245+f,.012,PEWTER)
	_bevel(center+side*.063,Vector3(.073,.078,.08),Color("eeeede"),.023)

func _tube(from: Vector3,to: Vector3,radius: float,tint: Color) -> void:
	var axis := (to-from).normalized()
	var u := axis.cross(Vector3.UP).normalized()
	if u.length_squared()<.4: u = Vector3.RIGHT
	var v := axis.cross(u).normalized()
	for i in 4:
		var a := PI*.5*i
		var b := PI*.5*(i+1)
		var p := (u*cos(a)+v*sin(a))*radius
		var q := (u*cos(b)+v*sin(b))*radius
		_patch(SOLID,from+p,to+p,to+q,from+q,tint)

func _game_corner() -> void:
	_box(Vector3(11,-.185,6),Vector3(22.42,.34,10.36),BRICK_RED)
	_floor_sample(0,1,w,rows-1,Vector2i(13,5))
	_lip(11,TEAL)
	# The step in the rear wall follows the recessed coin machines and
	# the shallower waiting bay, not a straight slab across both.
	_corner_wall(0,18,1)
	_corner_wall(18,22,2)
	_box(Vector3(18,1.32,1.5),Vector3(.31,2.64,1.37),TEAL)
	_box(Vector3(18,2.65,1.52),Vector3(.4,.12,1.45),INK_BLUE)
	_cut_side(2.49,TEAL,Color("bdcde6"))
	_group("Shell")
	_prize_counter()
	for x in [.5,1.5]:
		var tint := Color("73b473") if x<1 else Color("527bff")
		_bevel(Vector3(x,.91,1.32),Vector3(.89,1.82,.67),tint,.08)
		_box(Vector3(x,1.4,1.666),Vector3(.84,.8,.085),INK_BLUE,Rect2(int(x)*16+2,26,12,8))
		_box(Vector3(x,.235,1.687),Vector3(.63,.265,.074),INK_BLUE,Rect2(int(x)*16+2,40,12,5))
		_box(Vector3(x,1.84,1.37),Vector3(.9,.16,.79),Color("eee6f6"))
		_bevel(Vector3(x,.77,1.704),Vector3(.56,.055,.055),Color("ffffff"),.027)
	_group("CoinTerminals")
	for x in [5.5,6.5,7.5]: _plant(x,1.95)
	for p in [Vector2(2.5,2.51),Vector2(21.5,4.52)]:
		_bevel(Vector3(p.x,.245,p.y),Vector3(.54,.49,.52),Color("cdcdc5"),.17)
		_bevel(Vector3(p.x,.535,p.y),Vector3(.61,.11,.60),Color.WHITE,.17)
		_bevel(Vector3(p.x,.592,p.y),Vector3(.46,.025,.46),INK_BLUE,.15)
	_group("Bins")
	for x in [19.0,21.0]:
		_box(Vector3(x,.18,3.52),Vector3(1.83,.36,.59),INK_BLUE)
		_bevel(Vector3(x,.44,3.52),Vector3(1.89,.19,.79),Color("ffff62"),.095)
		_bevel(Vector3(x,.72,3.224),Vector3(1.89,.47,.24),Color("eee67b"),.09)
	_group("Benches")
	for col in [2,7]:
		for row in range(6,10):
			_slot(col,row,-1)
			_slot(col+1,row,1)
		_group("SlotBankA" if col==2 else "SlotBankB",Rect2(col-1.04,4.94,4.03,.97))
	for col in [1,4,6,9]:
		for row in range(6,10):
			_slot_stool(col,row,-1 if col in [1,6] else 1)
	_group("SlotStools")
	_roulette(14)
	_roulette(18)

func _corner_wall(left: int,right: int,row: int) -> void:
	var width := right-left
	var x := left+width*.5
	_box(Vector3(x,1.24,row-.13),Vector3(width,2.48,.43),TEAL)
	for i in range(left,right):
		var uv_x := i if row==2 else 3
		_strip(Rect2(uv_x*16,row*16-12,16,17),i,1,Vector2(2.35,row+.09),Vector2(.53,row+.09))
	_box(Vector3(x,.465,row+.1),Vector3(width,.135,.12),TEAL)
	_box(Vector3(x,.25,row+.111),Vector3(width,.32,.061),BRICK_RED)
	_box(Vector3(x,2.5,row-.13),Vector3(width,.11,.54),Color("bdcde6"))
	_box(Vector3(x,2.56,row-.13),Vector3(width,.09,.53),Color("7b7b8b"))

func _prize_counter() -> void:
	# Front and west/east returns are solid; the clerks still stand on the
	# original clear row behind the counter.
	_counter_segment(Vector3(12.5,0,3.57),Vector2(6.93,.91))
	for x in [9.48,15.52]: _counter_segment(Vector3(x,0,2.41),Vector2(.91,1.83))
	_top(Rect2(160,47,80,8),10,3.12,5,.9,1.127)
	_group("PrizeCounter")
	_box(Vector3(12.5,2.27,1.2),Vector3(6.82,.59,.65),INK_BLUE)
	_box(Vector3(12.5,2.27,1.558),Vector3(6.75,.47,.08),TEAL,Rect2(145,17,111,11))
	_box(Vector3(12.5,2.0,1.56),Vector3(6.88,.095,.125),VERMILION)
	_box(Vector3(12.5,2.58,1.23),Vector3(6.87,.088,.78),Color("bdcde6"))
	for x in [9.4,15.6]:
		_box(Vector3(x,1.62,1.16),Vector3(.17,1.84,.25),CYAN)
	_group("PrizeHeader")

func _counter_segment(p: Vector3,width: Vector2) -> void:
	for band in [[.11,.22,INK_BLUE],[.51,.59,TEAL],[.85,.163,CYAN],[.959,.085,VERMILION],[1.052,.142,Color("eee6f6")]]:
		_bevel(p+Vector3.UP*float(band[0]),Vector3(width.x,band[1],width.y),band[2],.23)

func _slot(col: int,row: int,side: int) -> void:
	var x := col+.5
	var z := row+.5
	var face := x+side*.465
	var gold := Color("b47b31")
	_bevel(Vector3(x,.125,z),Vector3(.88,.25,.94),INK_BLUE,.09)
	_bevel(Vector3(x,.665,z),Vector3(.89,.96,.93),gold,.075)
	_bevel(Vector3(x-side*.083,1.22,z),Vector3(.71,.64,.85),TIGER,.09)
	_bevel(Vector3(x-side*.08,1.57,z),Vector3(.66,.14,.89),Color("ffbd5a"),.07)
	# Raised monitor slants toward the stool. Side panels use the palette
	# and graphics from the same individual cabinet design.
	var top := x+side*.295
	var high := 1.442
	var low := .923
	_patch(SOLID,Vector3(top,high,z-.372),Vector3(top,high,z+.372),Vector3(face,low,z+.372),Vector3(face,low,z-.372),INK_BLUE)
	var dark := Color("31839c")
	_patch(SOLID,Vector3(top+side*.025,high-.1,z-.261),Vector3(top+side*.025,high-.1,z+.261),
		Vector3(face-side*.002,low+.09,z+.261),Vector3(face-side*.002,low+.09,z-.261),dark)
	for i in 3:
		var y := z-.155+i*.155
		_box(Vector3(x+side*.397,1.182,y),Vector3(.063,.145,.133),Color("eee6f6"))
		_box(Vector3(x+side*.433,1.18,y),Vector3(.032,.069,.078),[VERMILION,Color("ffff62"),Color("73b473")][(row+i)%3])
	_bevel(Vector3(x+side*.418,.884,z),Vector3(.229,.09,.7),Color("bdcde6"),.04)
	for i in 2:
		_bevel(Vector3(x+side*.455,.946,z-.08+i*.17),Vector3(.086,.049,.087),VERMILION if i==0 else Color("ffff62"),.028)
	_box(Vector3(face,.45,z),Vector3(.073,.34,.65),Color("7b7b8b"))

func _slot_stool(col: int,row: int,side: int) -> void:
	var p := Vector3(col+.5,0,row+.5)
	seats[Vector2i(col,row)] = true
	_bevel(p+Vector3.UP*.097,Vector3(.55,.193,.6),INK_BLUE,.11)
	_box(p+Vector3.UP*.271,Vector3(.15,.42,.15),Color("9c948b"))
	_bevel(p+Vector3.UP*.45,Vector3(.71,.145,.73),Color("7b94d5"),.117)
	_bevel(p+Vector3.UP*.52,Vector3(.66,.075,.67),Color("bdcde6"),.1)
	_box(p+Vector3(side*.287,.701,0),Vector3(.113,.452,.68),Color("7b94d5"))
	_bevel(p+Vector3(side*.288,.913,0),Vector3(.14,.096,.72),Color("bdcde6"),.048)

func _roulette(col: int) -> void:
	var x := col+1.0
	var tint := Color("c58352")
	for z in [6.35,8.62]:
		for dx in [-.73,.73]: _box(Vector3(x+dx,.45,z),Vector3(.22,.9,.22),INK_BLUE)
	_bevel(Vector3(x,.85,7.5),Vector3(1.91,.23,2.82),Color("b47b31"),.14)
	_bevel(Vector3(x,.991,7.5),Vector3(1.96,.15,2.82),tint,.12)
	_top(Rect2(col*16+2,96+3,28,42),x-.92,6.16,1.84,2.66,1.072)
	var p := Vector3(x-.445,1.098,6.55)
	_bevel(p,Vector3(.67,.13,.67),Color("b49c31"),.25)
	_bevel(p+Vector3.UP*.079,Vector3(.51,.085,.51),Color("ffff62"),.185)
	for i in 8:
		var a := TAU*i/8
		_bevel(p+Vector3(cos(a)*.193,.138,sin(a)*.193),Vector3(.091,.045,.09),VERMILION if i%2 else tint,.028)
	_bevel(p+Vector3.UP*.164,Vector3(.124,.123,.125),Color("f6f6a4"),.055)
	_group("Roulette"+str(1 if col==14 else 2),Rect2(col-.055,5.3,2.11,.67))

func _electric_gym() -> void:
	# A single winding, accessible hall; no new gaps where the electrical
	# grid blocks movement and no solid replacement on a traversable cell.
	for span in [[3,1,4,7],[0,8,10,9],[2,17,6,4]]:
		var x: int = span[0]
		var z: int = span[1]
		var width: int = span[2]
		var d: int = span[3]
		_box(Vector3(x+width*.5,-.175,z+d*.5),Vector3(width,.33,d),SLATE)
		_floor_sample(x,z,width,d,Vector2i(5,9))
	_box(Vector3(4.5,-.175,8.5),Vector3(9,.33,1),SLATE)
	_floor_sample(3,8,4,1,Vector2i(5,9))
	_top(Rect2(64,320,32,16),4,20,2,1,.012)
	for x in [2.93,7.07]:
		var d := 6.2 if x<3 else 5.0
		_box(Vector3(x,.59,1.75+d*.5),Vector3(.32,1.18,d),VIOLET)
		_box(Vector3(x,1.22,1.75+d*.5),Vector3(.39,.11,d),SILVER)
		_box(Vector3(x,.183,1.75+d*.5),Vector3(.39,.164,d),PERIWINKLE)
	for spec in [[0.0,2.97,8.94,1.1],[7.09,10.0,7.71,1.22],[7.02,10.0,14.89,1.47]]:
		_gym_wall(spec[0],spec[1],spec[2],spec[3])
	_gym_wall(2.68,7.32,1.84,2.66)
	for x in [1.91,8.09]:
		_box(Vector3(x,.22,19.08),Vector3(.24,.44,3.86),VIOLET)
		_box(Vector3(x,.46,19.08),Vector3(.29,.12,3.91),SILVER)
	for x in [3,7]:
		_box(Vector3(x,.044,21.035),Vector3(2,.134,.129),VIOLET)
	_box(Vector3(5,-.07,21.12),Vector3(2,.145,.33),PERIWINKLE)
	_box(Vector3(5,-.14,21.24),Vector3(2,.105,.21),VIOLET)
	_group("Shell")
	# The stage and its original lightning plaque face the entrance.
	_bevel(Vector3(5,.141,2.93),Vector3(3.78,.282,2.14),SLATE,.14)
	_bevel(Vector3(5,.325,2.93),Vector3(3.73,.093,2.09),PERIWINKLE,.13)
	_top(Rect2(51,34,58,23),3.16,1.945,3.68,2.005,.376)
	for i in 3:
		var h := .279-i*.093
		_box(Vector3(5,h*.5,4.013+i*.153),Vector3(1.93,h,.153),SLATE)
		_box(Vector3(5,h,4.013+i*.153),Vector3(1.94,.032,.155),SILVER)
	_box(Vector3(5,2.073,1.995),Vector3(.88,.86,.27),PERIWINKLE,Rect2(72,12,16,15))
	_group("LeaderDais")
	for x in [3,6]:
		var p := Vector3(x+.5,0,18.64)
		_bevel(p+Vector3.UP*.093,Vector3(.91,.19,.89),SLATE,.15)
		_bevel(p+Vector3.UP*.195,Vector3(.83,.12,.82),PEWTER,.072)
		_box(p+Vector3.UP*.584,Vector3(.727,.781,.712),Color("949494"),Rect2(x*16+1,18*16+3,14,13))
		_bevel(p+Vector3.UP*1.034,Vector3(.86,.15,.84),SLATE,.1)
		_bevel(p+Vector3.UP*1.15,Vector3(.923,.16,.92),SILVER,.15)
		_stone_ball(p+Vector3.UP*1.48)
		_group("EntryStatue"+str(x),Rect2(x,17.27,1,.79))
	for p in [Vector2(3.5,5.9),Vector2(6.5,5.9),Vector2(3.5,6.9),Vector2(6.5,6.9),Vector2(3.5,7.9),Vector2(6.5,7.9),
			Vector2(.5,10.91),Vector2(3.5,10.91),Vector2(6.5,10.91),Vector2(9.5,10.91),Vector2(3.5,13.92),Vector2(6.5,13.92)]:
		_pylon(p.x,p.y)
	_group("Pylons")
	for p in [Vector2(3.5,9.44),Vector2(8.5,9.44),Vector2(4.5,12.47),Vector2(.5,15.47)]:
		_switch(p)
	_group("Switches")
	_gym_arcs()

# Yellow lightning-shaped switches, following the original 16px outline.
func _switch(center: Vector2) -> void:
	var shape := PackedVector2Array([Vector2(-.29,-.36),Vector2(.27,-.36),Vector2(.34,-.16),
		Vector2(.085,.045),Vector2(.246,.2),Vector2(.155,.37),Vector2(-.33,.37),
		Vector2(-.104,.14),Vector2(-.31,-.075)])
	_switch_extrude(center,shape,.02,.109,Color("b4b483"),Color("ac9410"))
	_switch_extrude(center,shape,.11,.238,Color("f6ee83"),LEMON_YELLOW)
	_patch(SOLID,Vector3(center.x-.245,.242,center.y-.318),Vector3(center.x+.18,.242,center.y-.318),
		Vector3(center.x+.075,.242,center.y-.21),Vector3(center.x-.284,.242,center.y-.161),Color("ffff10"))

func _switch_extrude(center: Vector2,shape: PackedVector2Array,low: float,high: float,top: Color,edge: Color) -> void:
	for i in shape.size():
		var p := center+shape[i]
		var q := center+shape[(i+1)%shape.size()]
		_patch(SOLID,Vector3(q.x,high,q.y),Vector3(p.x,high,p.y),Vector3(p.x,low,p.y),Vector3(q.x,low,q.y),edge)
	var tris := Geometry2D.triangulate_polygon(shape)
	surface.set_color(top)
	surface.set_uv((SOLID.position+Vector2(.5,.5))/Vector2(art.get_size()))
	for i in tris.size():
		var p := center+shape[tris[i]]
		surface.add_vertex(Vector3(p.x,high,p.y))

func _gym_wall(left: float,right: float,z: float,h: float) -> void:
	var w_span := right-left
	var x := (left+right)*.5
	_box(Vector3(x,h*.5,z),Vector3(w_span,h,.35),VIOLET)
	for i in 4:
		var offset := h*(.2+i*.19)
		_box(Vector3(x,offset,z+.188),Vector3(w_span,.076,.05),SILVER if i in [1,3] else PERIWINKLE)
	_box(Vector3(x,h,z),Vector3(w_span+.07,.1,.43),Color("deb4ff"))
	_box(Vector3(x,.105,z+.189),Vector3(w_span,.146,.072),Color("9c7394"))

func _pylon(x: float,z: float) -> void:
	_bevel(Vector3(x,.08,z),Vector3(.97,.16,.96),SLATE,.164)
	_bevel(Vector3(x,.224,z),Vector3(.87,.19,.88),PERIWINKLE,.163)
	_bevel(Vector3(x,.402,z),Vector3(.68,.202,.67),SILVER,.12)
	_box(Vector3(x,.79,z),Vector3(.35,.68,.36),PEWTER)
	for i in 4:
		_bevel(Vector3(x,.57+i*.146,z),Vector3(.53-i*.025,.091,.52-i*.023),SILVER,.17)
	_bevel(Vector3(x,1.184,z),Vector3(.75,.206,.761),PERIWINKLE,.23)
	_bevel(Vector3(x,1.35,z),Vector3(.839,.176,.827),SILVER,.28)
	_bevel(Vector3(x,1.48,z),Vector3(.69,.132,.688),Color.WHITE,.224)
	_bevel(Vector3(x,1.632,z),Vector3(.299,.227,.297),SILVER,.09)
	_bevel(Vector3(x,1.768,z),Vector3(.173,.065,.17),Color.WHITE,.062)

func _gym_arcs() -> void:
	for pair in [[Vector2(3.5,7.66),Vector2(6.5,7.66)],[Vector2(.5,10.91),Vector2(3.5,10.91)],
			[Vector2(6.5,7.9),Vector2(6.5,10.91)],[Vector2(3.5,13.92),Vector2(6.5,13.92)]]:
		var left: Vector2 = pair[0]
		var right: Vector2 = pair[1]
		for layer in 3:
			var last := Vector3(left.x,1.18,left.y)
			for i in range(1,13):
				var t := i/12.0
				var p := left.lerp(right,t)
				var envelope := sin(t*PI)
				var y := 1.18+envelope*(.245*(1-layer)+(.12 if i%2==0 else -.13))
				var next := Vector3(p.x,y,p.y)
				_tube(last,next,.032 if layer!=1 else .06,Color.WHITE if layer==0 else Color("00ffff"))
				last = next
	var mesh := _finish()
	mesh.name = "ElectricArcs"
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled, unshaded;
void vertex() {
	VERTEX.y += sin(VERTEX.x*37.0 + VERTEX.z*16.0 + floor(TIME*15.0))*.033;
}
void fragment() {
	ALBEDO = mix(vec3(0.0, .62, .87), COLOR.rgb, .55 + .30*sin(TIME*23.0));
}
"""
	var emission := ShaderMaterial.new()
	emission.shader = shader
	mesh.material_override = emission

extends "res://scenes/story/oldale_interior.gd"
## Seashore House cutaway. Only the owner occupies a seat. The ten timber
## benches are obstacles, not chairs. GridActor and MapEvents own all logic.
const INDIGO := Color("414a6a")
const REED := Color("e6c562")
const SUN := Color("ffe67b")
const OCHRE := Color("bd9c4a")
const SEA := Color("7bc5b4")
const TEAL := Color("52ac94")
const MAPLE := Color("deac62")
const SHADE := Color("8b6a52")
const JOINERY := Color("b48b5a")
const SODA := Color("b4deff")
const LIME := Color("ffee31")
const MELON := Color("ffacac")
const GLACIER := Color("7bc5f6")
const SILVER := Color("d5d5d5")

func _position_camera(focus: Vector2) -> void:
	var center := Vector3(w*.5,0,5.15)
	center.x += (focus.x-center.x)*.026
	center.z += (focus.y-center.z)*.045
	camera.position = center + camera.basis.z*26.05

func _shell() -> void:
	_box(Vector3(7.5,-.21,5.94),Vector3(15.27,.4,8.32),INDIGO)
	# Plain samples come from the same row so the woven mat seams remain
	# continuous under the furniture, right through the two central aisles.
	for z in range(2,10):
		for x in w:
			var u := x
			if z==2 and x in [0,1,2,6,7,12,13,14]: u = 4
			if z in [4,6,8]: u = 2
			if z==9 and x in [6,7]: u = 5
			_top(Rect2(u*16,z*16,16,16),x,z,1,1,0)
	# Low framing makes the room's closed cutaway edges read as an
	# actual limit. The two original exit cells have no raised rail.
	for x in [-.025,15.025]:
		_box(Vector3(x,.116,6),Vector3(.18,.248,8.13),TEAL)
		_box(Vector3(x,.240,6),Vector3(.19,.041,8.15),SEA)
	for run: Vector2 in [Vector2(-.115,6),Vector2(8,15.115)]:
		var x := (run.x+run.y)*.5
		_box(Vector3(x,.116,10.046),Vector3(run.y-run.x,.248,.174),TEAL)
		_box(Vector3(x,.240,10.046),Vector3(run.y-run.x,.041,.184),SEA)
	_box(Vector3(7,-.046,10.087),Vector3(2,.078,.16),SEA)
	# Gold ribbed wall, bamboo dado, continuous rail and striped valance.
	_box(Vector3(7.5,1.37,1.72),Vector3(15.24,2.74,.48),REED)
	for i in 15:
		_box(Vector3(i+.5,1.072,1.965),Vector3(1,1.61,.05),SUN,Rect2(128,15,16,15))
		_box(Vector3(i+.5,2.24,1.96),Vector3(1,.73,.05),OCHRE,Rect2(132,8,8,4))
	_box(Vector3(7.5,2.742,1.73),Vector3(15,.121,.63),SODA)
	for i in 15:
		_box(Vector3(i+.5,2.747,1.73),Vector3(.5,.13,.64),SEA)
	_box(Vector3(7.5,.151,2),Vector3(15,.306,.19),TEAL)
	_box(Vector3(7.5,.295,2.026),Vector3(15,.092,.18),SEA)
	_box(Vector3(7.5,.646,2.01),Vector3(15,.081,.086),OCHRE)
	_box(Vector3(7.5,2.61,2.011),Vector3(15.2,.154,.173),INDIGO)
	for i in range(1,15):
		_box(Vector3(i,2.539,2.015),Vector3(.286,.253,.207),INDIGO)
		_box(Vector3(i,2.578,2.066),Vector3(.196,.144,.165),SUN)
	for x in [.035,14.965]:
		_box(Vector3(x,1.346,1.815),Vector3(.409,2.691,.435),OCHRE)
		_box(Vector3(x,1.345,2.035),Vector3(.255,2.186,.033),SUN)
		for y in [.16,2.536]:
			_bevel(Vector3(x,y,1.815),Vector3(.552,.329,.625),OCHRE,.054)
			_box(Vector3(x,y+.103,2.106),Vector3(.468,.096,.061),SUN)
	# Struts keep the tube rack clear of the cabinet lids and wall.
	for x in [3.379,6.552,10.374,11.883]:
		_rod(Vector3(x,2.402,1.96),Vector3(x,2.402,2.546),.042,.042,INDIGO)
	_rod(Vector3(3.294,2.402,2.5),Vector3(11.958,2.402,2.5),.052,.052,SILVER)

func _house() -> void:
	_box(Vector3(7,.013,9.5),Vector3(2,.026,1),TEAL)
	_top(Rect2(96,144,32,16),6,9,2,1,.028)
	_group("DoorMat")
	# Keep the texture's actual left/right end grain on short and long boards.
	for z in [4,6,8]:
		for x in [0,3,8,13]:
			if z==8 and x in [3,8]: continue
			_bench(x,z,2 if x in [0,13] else 3)
	for x in [1,12]: _cold_case(x)
	_folding_stool()
	_ice_stand()
	_ring(3.98,LIME)
	_ring(4.43,MELON)
	_ring(5.08,MELON)
	_ring(5.53,SODA,true)
	_ring(5.98,Color("f6c539"))
	_ring(10.98,LIME)
	_ring(11.43,MELON)
	_group("SwimRings")

func _bench(x: int,z: int,span: int) -> void:
	var mid := Vector3(x+span*.5,0,z+.515)
	for side: int in [-1,1]:
		var end := mid+Vector3.RIGHT*side*(span*.5-.244)
		for dz in [-.263,.263]:
			_box(end+Vector3(0,.209,dz),Vector3(.131,.418,.123),JOINERY)
			_box(end+Vector3(0,.042,dz),Vector3(.14,.078,.13),SHADE)
		_box(end+Vector3.UP*.234,Vector3(.107,.103,.578),SHADE)
	_box(mid+Vector3.UP*.348,Vector3(span-.454,.161,.142),JOINERY)
	_bevel(mid+Vector3.UP*.428,Vector3(span-.108,.129,.757),SHADE,.045)
	_bevel(mid+Vector3.UP*.505,Vector3(span-.091,.097,.785),JOINERY,.045)
	_top(Rect2(x*16+1,z*16+1,span*16-2,10),x+.07,z+.143,span-.14,.744,.557)
	_group("Bench%d_%d"%[x,z])

func _cold_case(left: int) -> void:
	var x := left+1.0
	for dx in [-.652,.652]:
		_box(Vector3(x+dx,.081,2.504),Vector3(.442,.163,.794),INDIGO)
	_bevel(Vector3(x,1.021,2.425),Vector3(1.922,1.876,.843),Color("c5c57b"),.068)
	_box(Vector3(x,.299,2.85),Vector3(1.86,.37,.136),REED,Rect2(left*16+1,40,30,6))
	_box(Vector3(x,1.472,2.85),Vector3(1.712,.317,.122),INDIGO,Rect2(left*16+3,24,26,5))
	# Two separate inset glass doors beneath the original cold-drink header.
	for side: int in [-1,1]:
		var cx := x+side*.42
		var u := left*16+(4 if side==-1 else 18)
		_box(Vector3(cx,.903,2.836),Vector3(.852,.925,.111),INDIGO)
		_box(Vector3(cx,.903,2.888),Vector3(.72,.78,.037),SEA,Rect2(u,29,10,10))
		_box(Vector3(cx-side*.339,.942,2.932),Vector3(.059,.294,.08),SILVER)
	_box(Vector3(x,1.91,2.439),Vector3(1.964,.144,.932),Color("e6e6b4"))
	_bevel(Vector3(x,1.996,2.438),Vector3(1.882,.082,.894),Color.WHITE,.063)
	_group("ColdCase"+str(left))

func _folding_stool() -> void:
	seats[Vector2i(6,2)] = true
	for z in [2.262,2.755]:
		for side: int in [-1,1]:
			_rod(Vector3(6.5+side*.296,.036,z),Vector3(6.5-side*.302,.491,z),.049,.049,JOINERY)
		_rod(Vector3(6.5,.261,z-.088),Vector3(6.5,.261,z+.088),.052,.052,SILVER)
	_bevel(Vector3(6.5,.505,2.504),Vector3(.786,.1,.676),Color("20bd20"),.036)
	for x in [6.189,6.811]:
		_box(Vector3(x,.562,2.504),Vector3(.056,.025,.665),Color("41ee41"))
	_group("FoldingStool")

func _ice_stand() -> void:
	for x in [7.14,7.86]:
		for z in [2.218,2.782]:
			_box(Vector3(x,.326,z),Vector3(.121,.652,.106),JOINERY)
	_box(Vector3(7.5,.476,2.782),Vector3(.773,.138,.078),SHADE)
	_bevel(Vector3(7.5,.68,2.5),Vector3(.986,.138,.895),JOINERY,.049)
	# Iron frame, hand crank, rounded chrome hopper and ice bowl.
	var p := Vector3(7.5,.75,2.46)
	for dx in [-.325,.325]:
		_rod(p+Vector3(dx,0,0),p+Vector3(dx,.873,0),.073,.047,STEEL)
		_rod(p+Vector3(dx,0,0),p+Vector3(dx,.079,0),.098,.098,SILVER)
	_rod(p+Vector3.UP*.54,p+Vector3.UP*.779,.152,.291,GLACIER)
	_rod(p+Vector3.UP*.779,p+Vector3.UP*.844,.324,.341,INDIGO)
	_rod(p+Vector3.UP*.844,p+Vector3.UP*1.086,.352,.312,Color("acacac"))
	_rod(p+Vector3.UP*1.086,p+Vector3.UP*1.209,.312,.177,SILVER)
	_rod(p+Vector3.UP*1.209,p+Vector3.UP*1.26,.177,.069,Color.WHITE)
	_rod(p+Vector3.UP*1.26,p+Vector3.UP*1.433,.065,.065,MAPLE)
	_rod(p+Vector3.UP*1.436,p+Vector3(-.32,1.436,0),.043,.043,SILVER)
	_rod(p+Vector3(-.32,1.436,0),p+Vector3(-.32,1.542,0),.062,.062,SHADE)
	_rod(p+Vector3(-.414,.935,0),p+Vector3(-.414,.935,.231),.141,.141,STEEL)
	p.z += .149
	_rod(p,p+Vector3.UP*.168,.143,.256,GLACIER)
	_rod(p+Vector3.UP*.168,p+Vector3.UP*.219,.256,.259,SODA)
	_rod(p+Vector3.UP*.219,p+Vector3.UP*.365,.222,.132,Color.WHITE)
	_rod(p+Vector3.UP*.365,p+Vector3.UP*.416,.132,.06,Color("ff6262"))
	_group("IceStand")

# Faceted tapered solid along an arbitrary axis, including both end caps.
func _rod(a: Vector3,b: Vector3,r0: float,r1: float,tint: Color) -> void:
	var axis := (b-a).normalized()
	var u := axis.cross(Vector3.UP if absf(axis.y)<.95 else Vector3.RIGHT).normalized()
	var v := axis.cross(u)
	var da := u
	for i in 12:
		var angle := TAU*(i+1)/12
		var db := u*cos(angle)+v*sin(angle)
		_patch(SOLID,a+da*r0,a+db*r0,b+db*r1,b+da*r1,tint.darkened(.19*maxf(0,da.x-da.y)))
		if i%2==0:
			var dc := u*cos(angle+TAU/12)+v*sin(angle+TAU/12)
			_patch(SOLID,b,b+da*r1,b+db*r1,b+dc*r1,tint)
			_patch(SOLID,a,a+dc*r0,a+db*r0,a+da*r0,tint.darkened(.17))
		da = db

# Circular tubes sit at an angle to the wall, threaded over the rack. The
# narrow profile is from their orientation rather than squeezing a sphere.
func _ring(x: float,tint: Color,striped := false) -> void:
	const SLICES := 20
	const SECTIONS := 8
	var center := Vector3(x,2.207,2.52)
	var vertical := Vector3(0,.78,-.626).normalized()
	var across := Vector3(.45,.557,.694).normalized()
	var front := across.cross(vertical)
	var bands := PackedVector3Array()
	for i in SLICES:
		var a := TAU*i/SLICES
		var radial := across*cos(a)+vertical*sin(a)
		for j in SECTIONS:
			var b := TAU*j/SECTIONS
			bands.append(center+.39*radial+.119*(radial*cos(b)+front*sin(b)))
	for i in SLICES:
		for j in SECTIONS:
			var p := i*SECTIONS+j
			var q := i*SECTIONS+(j+1)%SECTIONS
			var shade := tint if not striped or i%4<2 else Color("0062f6")
			if j==1 and i in [1,2]: shade = Color.WHITE
			elif j>=3 or i>=10: shade = shade.darkened(.207)
			_patch(SOLID,bands[p],bands[q],bands[(q+SECTIONS)%bands.size()],bands[(p+SECTIONS)%bands.size()],shade)

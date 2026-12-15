extends "res://scenes/story/oldale_interior.gd"
## Model the original room without baking the old counter and table into
## the blue parquet. Furniture stands on the authored blocked cells.
const BLUE_PAINT := Color("bdd5ee")
const BLUE_EDGE := Color("414a6a")
const IVORY_PAINT := Color("ffffb4")
const MAIZE := Color("e6c56a")
const AMBER := Color("d5a44a")
const AMBER_SHADE := Color("a48341")

func _position_camera(focus: Vector2) -> void:
	var center := Vector3(6 + (focus.x - 6) * .035, 0, 4.52 + (focus.y - 4.5) * .045)
	camera.position = center + camera.basis.z * 20.55

func _build_environment() -> void:
	_setup_lighting()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_daycare_shell()
	_exit()
	_counter_l()
	_cubbies()
	_terminal()
	_group("DaycarePC", Rect2(10.02,.88,.96,.36))
	_play_corner()
	_plant(.49,6.65)
	_plant(.49,8.54)

func _daycare_shell() -> void:
	_box(Vector3(6,-.188,4.86),Vector3(12.36,.36,8.35),BLUE_EDGE)
	for z in range(1,9):
		for x in 12:
			var src := Vector2(3,7) if (x + z) % 2 == 0 else Vector2(1,4)
			_top(Rect2(src*16,Vector2(16,16)),x,z,1,1,0)
	# Green checker rug, stitched edge. No chairs or plaster pixels in it.
	_bevel(Vector3(9.48,.012,6.47),Vector3(4.97,.03,4.95),Color("a4c562"),.048)
	for z in range(4,9):
		for x in range(7,12):
			_top(Rect2(128,80,16,16),x,z,1,1,.029)
	# Four independent spans leave the actual back recess open, rather
	# than painting a dark door over a wall block.
	for span: Vector2 in [Vector2(-.1,1.84),Vector2(3.16,12.11)]:
		var middle := (span.x+span.y)*.5
		var width := span.y-span.x
		_box(Vector3(middle,1.355,.77),Vector3(width,2.71,.46),BLUE_PAINT)
		_box(Vector3(middle,.265,1.015),Vector3(width,.53,.09),MAIZE)
		_box(Vector3(middle,.43,1.048),Vector3(width,.087,.065),AMBER)
		_box(Vector3(middle,2.52,1.007),Vector3(width,.10,.074),BLUE_EDGE)
		_box(Vector3(middle,2.74,.82),Vector3(width+.035,.105,.55),Color("dee6ee"))
		# Original checker edging used as a repeatable border, no stretching.
		for x in range(ceili(span.x),floori(span.y)):
			_strip(Rect2(64,20,16,4),x,1,Vector2(1.11,1.008),Vector2(.64,1.008))
	_box(Vector3(2.5,1.04,.54),Vector3(1.31,2.09,.178),BLUE_EDGE)
	_box(Vector3(2.5,2.43,.79),Vector3(1.44,.38,.43),BLUE_PAINT)
	for side: float in [1.82,3.18]:
		_box(Vector3(side,.96,1.012),Vector3(.135,1.92,.19),MAIZE)
	_box(Vector3(2.5,1.966,1.012),Vector3(1.415,.14,.19),AMBER)
	# Two panes and slim, golden mullion/sill of the original high window.
	_box(Vector3(7,1.64,1.048),Vector3(1.51,1.046,.18),BLUE_EDGE)
	_box(Vector3(7,1.64,1.151),Vector3(1.36,.91,.07),MAIZE,Rect2(100,10,24,13))
	_box(Vector3(7,1.64,1.197),Vector3(.076,.91,.056),AMBER)
	_box(Vector3(7,1.103,1.167),Vector3(1.65,.089,.28),MAIZE)
	for x: float in [-.09,12.09]:
		_box(Vector3(x,.23,5.01),Vector3(.20,.46,8.06),BLUE_PAINT)
		_box(Vector3(x,.50,5.01),Vector3(.233,.084,8.09),MAIZE)
		for i in 3:
			var h := 2.50 - i*.67
			_box(Vector3(x,.5*h,1.37+i*.38),Vector3(.206,h,.40),BLUE_PAINT)
			_box(Vector3(x,h,1.37+i*.38),Vector3(.24,.08,.40),MAIZE)
	for edge: Vector2 in [Vector2(0,2),Vector2(4,12)]:
		_box(Vector3(.5*(edge.x+edge.y),.042,9),Vector3(edge.y-edge.x,.102,.102),MAIZE)
	_group("DaycareShell")

# This terminal is one two-row sprite: beige CRT dome (8--18), olive
# screen (18--24), white keys (27--31) and heavy closed base (32--39).
func _terminal() -> void:
	const CASE := Color("cdcdc5")
	const RIM := Color("62627b")
	_box(Vector3(10.5,.34,1.51),Vector3(.86,.68,.76),CASE,Rect2(161,32,14,7))
	_bevel(Vector3(10.5,.725,1.53),Vector3(.92,.12,.84),RIM,.055)
	_bevel(Vector3(10.5,1.265,1.44),Vector3(.93,.99,.67),CASE,.123)
	_box(Vector3(10.5,1.537,1.801),Vector3(.83,.411,.09),CASE,Rect2(161,10,14,6))
	_box(Vector3(10.5,1.177,1.805),Vector3(.83,.322,.123),RIM,Rect2(161,17,14,8))
	_top(Rect2(161,27,14,4),10.07,1.742,.86,.31,.815)

func _exit() -> void:
	_top(Rect2(32,128,32,16),2,8,2,1,.035)
	_box(Vector3(3,-.027,8.99),Vector3(2,.035,.23),AMBER)
	_group("ExitMat")

func _counter_l() -> void:
	# One solid chamfered L. Joined at the corner so the continuous
	# lemon surface still runs around the turn toward the rear wall.
	var contour := PackedVector2Array([Vector2(.01,2.81),Vector2(4.04,2.81),Vector2(4.04,1.49),
		Vector2(4.91,1.49),Vector2(4.91,3.59),Vector2(4.55,3.97),Vector2(.01,3.97)])
	var tiers := [Vector2(0,.15),Vector2(.147,.42),Vector2(.40,.735),Vector2(.726,.842),Vector2(.842,1.012)]
	var inks := [BLUE_EDGE,Color("8b8b8b"),Color("cda46a"),Color("f6bd83"),Color("d5d541")]
	for i in contour.size():
		var a := contour[i]
		var b := contour[(i+1)%contour.size()]
		for j in tiers.size():
			var h: Vector2 = tiers[j]
			_patch(SOLID,Vector3(b.x,h.y,b.y),Vector3(a.x,h.y,a.y),Vector3(a.x,h.x,a.y),Vector3(b.x,h.x,b.y),inks[j])
	_patch(SOLID,Vector3(.01,1.012,2.81),Vector3(4.04,1.012,2.81),Vector3(4.55,1.012,3.97),Vector3(.01,1.012,3.97),IVORY_PAINT)
	_patch(SOLID,Vector3(4.04,1.012,1.49),Vector3(4.91,1.012,1.49),Vector3(4.91,1.012,3.59),Vector3(4.04,1.012,2.81),IVORY_PAINT)
	_patch(SOLID,Vector3(4.04,1.012,2.81),Vector3(4.91,1.012,3.59),Vector3(4.55,1.012,3.97),Vector3(4.55,1.012,3.97),IVORY_PAINT)
	# Green service medallion from the authentic front edge tile, now
	# resting on the actual countertop.
	_top(Rect2(33,45,14,9),2.025,3.06,.95,.53,1.016)
	_group("ReceptionDesk",Rect2(.18,2.01,3.83,.79))

func _cubbies() -> void:
	for x in [5.5,6.5]:
		_box(Vector3(x,.47,2.39),Vector3(.91,.94,.74),AMBER,Rect2(int(x)*16+1,38,14,10))
		_box(Vector3(x,.96,2.38),Vector3(.93,.095,.77),MAIZE)
		_box(Vector3(x,1.24,2.112),Vector3(.87,.51,.21),BLUE_EDGE,Rect2(int(x)*16+1,29,14,9))
		_box(Vector3(x,1.52,2.145),Vector3(.91,.091,.31),MAIZE)
		for dx: float in [-.436,.436]:
			_box(Vector3(x+dx,1.248,2.219),Vector3(.052,.498,.246),AMBER)
	_group("Cubbies",Rect2(5,1.43,2,.56))

func _play_corner() -> void:
	_daycare_chair(2.5,4.54)
	_daycare_chair(9.50,6.48)
	_daycare_chair(11.50,4.54)
	_group("WaitingChairs")
	for x: float in [10.17,11.83]:
		for z: float in [5.30,6.70]:
			_box(Vector3(x,.36,z),Vector3(.18,.72,.18),AMBER)
			_box(Vector3(x,.07,z),Vector3(.184,.14,.184),AMBER_SHADE)
	_box(Vector3(11,.67,6),Vector3(1.84,.23,1.56),AMBER)
	for i in 5:
		var z := 5.24 + .378*i
		_bevel(Vector3(11,.837,z),Vector3(1.92,.127,.376),MAIZE if i % 2 == 0 else MAIZE.darkened(.055),.034)
		for x: float in [10.13,11.87]:
			_box(Vector3(x,.908,z),Vector3(.05,.014,.05),IVORY_PAINT)
	_group("WaitingTable",Rect2(10.07,4.4,1.86,.58))
	_box(Vector3(9.32,.235,8.62),Vector3(5.27,.087,.126),AMBER_SHADE)
	_box(Vector3(9.32,.55,8.62),Vector3(5.27,.087,.126),AMBER_SHADE)
	_box(Vector3(6.72,.235,8.05),Vector3(.12,.087,1.3),AMBER_SHADE)
	_box(Vector3(6.72,.55,8.05),Vector3(.12,.087,1.3),AMBER_SHADE)
	for i in 11:
		var p := Vector3(6.72+i*.501,0,8.659)
		_rail_pick(p)
	_rail_pick(Vector3(6.72,0,7.67))
	_rail_pick(Vector3(6.72,0,8.17))
	_group("PlayAreaRail")

func _rail_pick(p: Vector3) -> void:
	_bevel(p+Vector3.UP*.37,Vector3(.18,.74,.24),AMBER,.048)
	_bevel(p+Vector3.UP*.748,Vector3(.16,.17,.22),MAIZE,.065)

func _daycare_chair(x: float,z: float) -> void:
	for dx: float in [-.27,.27]:
		for dz: float in [-.26,.26]:
			_box(Vector3(x+dx,.225,z+dz),Vector3(.132,.45,.13),AMBER_SHADE)
	_bevel(Vector3(x,.468,z),Vector3(.752,.135,.72),AMBER,.071)
	_bevel(Vector3(x,.55,z),Vector3(.694,.047,.66),MAIZE,.052)
	for dx: float in [-.259,.259]:
		_box(Vector3(x+dx,.719,z-.266),Vector3(.106,.435,.11),AMBER_SHADE)
	_box(Vector3(x,.904,z-.264),Vector3(.658,.208,.14),MAIZE)


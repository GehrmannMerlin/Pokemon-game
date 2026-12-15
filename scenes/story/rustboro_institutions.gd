extends "res://scenes/story/petalburg_interior.gd"
## Rustboro public interiors, in grid cells. Reuse the indoor light rig,
## seated actor pose and the stone sphere (the two Gym statues share the
## same pixels except for their background). No extra physics/warp state.
const ROCK_GYM := &"rustboro_gym"
const SCHOOL := &"rustboro_school"
const RECEPTION := &"rustboro_devon_1f"
const RESEARCH := &"rustboro_devon_2f"
const PRESIDENT := &"rustboro_devon_3f"

# Palette ramps from the Rustboro Gym, School and Devon metatiles.
const OCHRE := Color("cd9c52")
const CREAM := Color("eee6a4")
const ROSE := Color("d5a4a4")
const MARBLE := Color("e6e6e6")
const CHALK := Color("eeeebd")
const GREEN := Color("73ac6a")
const BRASS := Color("c59408")
const SUN := Color("e6b429")
const WALNUT := Color("835a31")
const TRIM := Color("e69c62")
const SMOKE := Color("9494a4")
const DENIM := Color("62627b")
const SKY := Color("d5def6")
const GILT := Color("e6bd6a")
const INLAY := Color("bdacb4")
const SOFA := Color("31314a")

func _build_environment() -> void:
	_setup_lighting()
	# Keep the original whites and wall shades out of highlight clipping.
	camera.environment.ambient_light_energy = .704
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	match town.map_id:
		ROCK_GYM: _rock_gym()
		SCHOOL: _school()
		RECEPTION, RESEARCH, PRESIDENT: _devon()

func _group(label: String,behind := Rect2()) -> void:
	super(label,behind)
	# Give adjacent facets independent normals. Otherwise the diagonal
	# triangulation of each flat coping slab becomes visible from above.
	surface.set_smooth_group(-1)

func _position_camera(focus: Vector2) -> void:
	var center := Vector3(w*.5,0,rows*.5)
	var distance := 22.8
	if town.map_id == ROCK_GYM:
		# A single hall twice as deep as the school. Follow it continuously.
		center.z = clampf(focus.y-.57,6.35,14.85)
		center.x += (focus.x-center.x)*.055
		distance = 21.5
	elif town.map_id == SCHOOL:
		center.x += (focus.x-center.x)*.045
		center.z += (focus.y-center.z)*.055
	else:
		# Keep both stairs and all 19 columns visible, even from the end
		# alcoves. The soft parallax matches other one-screen rooms.
		center.x += (focus.x-center.x)*.044
		center.z += (focus.y-center.z)*.045
		distance = 31.83
	camera.position = center + camera.basis.z*distance

func _sync_terrain(focus: Vector2) -> void:
	super(focus)
	for actor in actors:
		var proxy: Node3D = actors[actor]
		var pos := proxy.position
		if town.map_id == ROCK_GYM and pos.x>=4 and pos.x<=7:
			proxy.position.y = .39*(1.0-smoothstep(3.57,4.37,pos.z))
		elif town.map_id == SCHOOL:
			proxy.position.y = .103*(1.0-smoothstep(3.67,4.18,pos.z))
		elif town.map_id in [RECEPTION,RESEARCH,PRESIDENT] and pos.z<2.0:
			proxy.position.y = _stair_height(floori(pos.x),pos.z)

# Cutaway with stepped wall returns. On the 1F the two alcoves have real
# recesses: do not extend the carpet or a wall through the black voids.
func _slab(left: int,right: int,north: int,floor_uv: Rect2,edge: Color) -> void:
	var depth := rows-north
	_box(Vector3((left+right)*.5,-.187,north+depth*.5-.06),Vector3(right-left,.34,depth+.36),edge)
	for z in range(north,rows):
		for x in range(left,right):
			_top(floor_uv,x,z,1,1,0)

func _rim(north: int,wall: Color,trim: Color,exit_col := -1) -> void:
	for x in [-.1,w+.1]:
		for i in 4:
			var h := 2.61-i*.58
			_box(Vector3(x,h*.5,north-.05+i*.36),Vector3(.215,h,.36),wall)
			_box(Vector3(x,h,north-.05+i*.36),Vector3(.267,.095,.36),trim)
		var start := north+1.21
		_box(Vector3(x,.21,(rows+start)*.5),Vector3(.22,.42,rows-start),wall)
		_box(Vector3(x,.436,(rows+start)*.5),Vector3(.265,.078,rows-start),trim)
	_box(Vector3(w*.5,-.185,rows+.08),Vector3(w+.43,.35,.2),wall)
	for x in w:
		if x<exit_col or x>=exit_col+2 or exit_col<0:
			_box(Vector3(x+.5,.045,rows+.063),Vector3(1,.105,.13),trim)
	if exit_col>=0:
		_top(Rect2(exit_col*16,(rows-1)*16,32,16),exit_col,rows-1,2,1,.012)
		_box(Vector3(exit_col+1,-.047,rows+.126),Vector3(2,.11,.27),trim)

func _rock_gym() -> void:
	_slab(0,11,2,Rect2(32,64,16,16),SLATE)
	_rim(3,ROSE,SLATE,5)
	_group("Shell")
	_box(Vector3(5.5,1.32,1.66),Vector3(9.23,2.64,.5),ROSE)
	for x in [0,10]:
		_box(Vector3(x+.5,1.32,2.34),Vector3(1.12,2.64,1.14),ROSE)
		_box(Vector3(x+.5,2.69,2.32),Vector3(1.2,.19,1.31),Color("ffd5d5"))
	for x in 11:
		var z := 2.91 if x==0 or x==10 else 1.91
		_box(Vector3(x+.5,1.19,z),Vector3(1,2.38,.06),ROSE,Rect2(32,14,16,18))
		_box(Vector3(x+.5,.115,z+.04),Vector3(1,.23,.14),SLATE)
		for i in 2:
			_box(Vector3(x+.25+i*.5,2.5,z-.035),Vector3(.5,.48,.42),ROSE)
			_box(Vector3(x+.25+i*.5,2.48,z+.165),Vector3(.235,.46,.12),Color("cd7b6a"))
			_box(Vector3(x+.25+i*.5,2.758,z-.025),Vector3(.5,.075,.53),Color("ffd5d5"))
	# Interlocked twin stone badges and projecting trim.
	_box(Vector3(5.5,1.74,1.986),Vector3(1.14,.98,.17),ROSE,Rect2(80,15,16,13))
	for i in 2:
		_box(Vector3(5.41+i*.18,1.7+i*.13,2.08),Vector3(.175,.095,.07),OCHRE)
	_group("GymWall")

	_bevel(Vector3(5.5,.155,2.864),Vector3(4.87,.31,1.944),SLATE,.22)
	_bevel(Vector3(5.5,.32,2.864),Vector3(4.91,.13,1.944),MARBLE,.24)
	_top(Rect2(56,35,64,21),3.46,2,4.08,1.78,.39)
	for x in [3.37,7.63]:
		for i in 3:
			_bevel(Vector3(x,.265,2.33+i*.63),Vector3(.58,.53,.64),Color("7b839c"),.18)
			_bevel(Vector3(x,.54,2.33+i*.63),Vector3(.53,.075,.59),Color("d5d5cd"),.16)
	for i in 3:
		var h := .33-i*.11
		var z := 3.89+i*.17
		_box(Vector3(5.5,h*.5,z),Vector3(2.94,h,.18),Color("bdbdac"))
		_box(Vector3(5.5,h,z),Vector3(2.96,.044,.185),MARBLE)
	_group("Dais")
	# The tile image reaches into the row above each wall. Use the *actual*
	# blocked footprint and expose the bright coping only at its perimeter.
	for z in range(6,16):
		for x in w:
			if _partition(x,z): _maze_cell(x,z)
	_group("Maze")
	for x in [2,8]:
		var p := Vector3(x+.5,0,18.5)
		_bevel(p+Vector3.UP*.088,Vector3(.94,.175,.94),DENIM,.1)
		_bevel(p+Vector3.UP*.2,Vector3(.87,.1,.87),Color("cdcdc5"),.075)
		_box(p+Vector3.UP*.59,Vector3(.73,.76,.73),Color("949494"),Rect2(x*16+2,289,12,11))
		_bevel(p+Vector3.UP*1.01,Vector3(.93,.16,.91),DENIM,.095)
		_bevel(p+Vector3.UP*1.13,Vector3(.98,.16,.95),Color("cdcdc5"),.12)
		_stone_ball(p+Vector3.UP*1.5)
		_group("Statue"+str(x),Rect2(x-.04,16.35,1.08,1.65))

func _partition(x: int,z: int) -> bool:
	return x>=0 and x<w and z>=6 and z<=15 and town.map_data.grid[z][x].collision_blocked

func _maze_cell(x: int,z: int) -> void:
	var p := Vector3(x+.5,0,z+.5)
	_box(p+Vector3.UP*.39,Vector3(.994,.78,.994),SLATE)
	_box(p+Vector3.UP*.475,Vector3(.997,.405,.997),Color("839c94"))
	_box(p+Vector3.UP*.833,Vector3(.9999,.163,.9999),OCHRE)
	for side in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
		if _partition(x+side.x,z+side.y): continue
		var dir := Vector3(side.x,0,side.y)
		var span := Vector3(abs(side.y),0,abs(side.x))*.998
		var n := dir.abs()
		_box(p+dir*.464+Vector3.UP*.902,span+n*.07+Vector3.UP*.052,SLATE)
		var inset := p+dir*.397+Vector3.UP*.897
		var border := span
		for sign_x in [-1,1]:
			var along: Vector2i = Vector2i(abs(side.y),abs(side.x))*sign_x
			if not _partition(x+along.x,z+along.y):
				border -= span*.077
				inset -= span*.0385*sign_x
		_box(inset,border+n*.075+Vector3.UP*.064,CREAM)
		if side == Vector2i.DOWN:
			_strip(Rect2(64,116,16,12),x+.001,.998,Vector2(.868,z+.9998),Vector2(.03,z+.9998))

func _school() -> void:
	_slab(0,12,2,Rect2(32,64,16,16),SLATE)
	_rim(2,CHALK,GREEN,5)
	# Warm strip of wood between the tiled floor and classroom windows.
	_box(Vector3(6,.046,2.955),Vector3(12,.092,2.045),Color("cd8b62"))
	_box(Vector3(6,.088,3.903),Vector3(12,.058,.147),Color("eea46a"))
	for x in [1,9]:
		_top(Rect2(16*x,40,32,8),x,1.978,2,1.863,.104)
	_box(Vector3(6,1.405,1.628),Vector3(12.35,2.81,.48),CHALK)
	_box(Vector3(6,.29,1.889),Vector3(12,.55,.104),GREEN)
	_box(Vector3(6,2.81,1.66),Vector3(12.45,.177,.68),Color.WHITE)
	_group("Shell")
	for x in [.5,3.5,8.5,11.5]:
		_box(Vector3(x,1.43,1.866),Vector3(.725,2.71,.324),CHALK)
		_box(Vector3(x,.316,1.9),Vector3(.78,.51,.37),GREEN)
		_box(Vector3(x,2.748,1.926),Vector3(.81,.125,.44),Color.WHITE)
		_box(Vector3(x,.62,1.93),Vector3(.73,.111,.379),Color("acd5c5"))
	for x in [2,10]:
		_box(Vector3(x,1.48,1.887),Vector3(1.948,2.124,.106),GREEN)
		_box(Vector3(x,1.49,1.946),Vector3(1.727,1.927,.098),SLATE,Rect2(x*16-13,18,26,19))
		for h in [.56,1.25,2.008,2.45]:
			_box(Vector3(x,h,2.006),Vector3(1.76,.056,.061),Color("acacbd"))
		for dx in [-.934,.934]:
			_box(Vector3(x+dx,1.48,1.936),Vector3(.083,2.127,.159),GREEN)
		_box(Vector3(x,.467,1.955),Vector3(2,.115,.334),Color.WHITE)
	_box(Vector3(3.5,2.03,2.095),Vector3(.53,.47,.144),SLATE,Rect2(52,17,8,7))
	_group("Windows")
	_box(Vector3(6,1.937,2.021),Vector3(4,1.4,.301),SLATE,Rect2(64,16,64,18))
	for h in [1.292,2.581]:
		_box(Vector3(6,h,2.17),Vector3(3.90,.076,.121),BRASS)
	_box(Vector3(6,1.225,2.16),Vector3(4.08,.122,.4),Color("b4b45a"))
	_box(Vector3(7.272,1.352,2.286),Vector3(.331,.151,.144),CHALK)
	_box(Vector3(7.272,1.426,2.286),Vector3(.33,.051,.15),SLATE)
	_box(Vector3(6,.613,2.337),Vector3(3.955,1.114,.94),BRASS)
	for i in 4:
		_box(Vector3(6,.24+i*.24,2.823),Vector3(3.954,.178,.076),SUN if i>0 else Color("b47320"))
	_box(Vector3(6,1.134,2.367),Vector3(4,.122,1.02),SLATE)
	_group("Blackboard")
	_legs(6,4.49,1.68,.575,.902,BRASS,.155)
	_box(Vector3(6,.456,4.522),Vector3(1.56,.773,.145),SUN)
	_box(Vector3(6,.869,4.491),Vector3(2,.163,.912),SLATE)
	_box(Vector3(6,.982,4.491),Vector3(1.948,.142,.861),Color("b4b45a"))
	_top(Rect2(81,59,30,9),5.046,4.082,1.908,.807,1.061)
	_group("Lectern")
	for z in [5,7,9]:
		for x in [1,3,8,10]:
			_pupil_desk(x,z)
	for z in [6,8,10]:
		for x in [1,3,8,10]:
			_pupil_chair(x,z)
	_group("Chairs")

func _legs(x: float,z: float,width: float,depth: float,h: float,tint: Color,thickness := .094) -> void:
	for dx in [-.5,.5]:
		for dz in [-.5,.5]:
			_box(Vector3(x+dx*width,h*.5,z+dz*depth),Vector3(thickness,h,thickness),tint)

func _pupil_desk(x: int,z: int) -> void:
	var p := Vector3(x+.5,0,z+.464)
	_legs(p.x,p.z,.778,.51,.76,SLATE)
	_box(p+Vector3.UP*.634,Vector3(.873,.236,.583),SLATE)
	_box(p+Vector3.UP*.754,Vector3(.956,.102,.737),SLATE)
	_box(p+Vector3.UP*.81,Vector3(.876,.097,.672),BRASS)
	_top(Rect2(17,82,14,7),x+.064,z+.124,.872,.68,.865)
	# The book exists only at the StudentNotebook map event.
	if x==3 and z==5:
		_box(p+Vector3.UP*.886,Vector3(.712,.047,.471),Color("b4b45a"))
		for side in [-1,1]:
			var a := p+Vector3(.322*side,.954,-.22)
			var b := p+Vector3(0,.918,-.22)
			var depth := Vector3.BACK*.43
			_patch(SOLID,a,b,b+depth,a+depth,Color.WHITE if side==1 else Color("f6f6e6"))
			_box(a+Vector3(0,-.029,.215),Vector3(.045,.064,.432),CHALK)
		_box(p+Vector3.UP*.918,Vector3(.042,.035,.453),Color("b4b45a"))
	_group("Desk%d_%d" % [x,z])

func _pupil_chair(x: int,z: int) -> void:
	seats[Vector2i(x,z)] = true
	var p := Vector3(x+.5,0,z+.308)
	_legs(p.x,p.z,.484,.498,.435,SLATE,.069)
	_bevel(p+Vector3.UP*.41,Vector3(.618,.113,.636),SLATE,.064)
	_bevel(p+Vector3.UP*.487,Vector3(.585,.085,.588),Color("b47320"),.064)
	# One turned-out seat at (8,8), not a row of identical chairs.
	var tilted := x==8 and z==8
	for i in 5:
		var dz := (.093*(2-i)) if tilted else 0.0
		var back := p+Vector3((i-2)*.118,.694,.232+dz)
		if i in [0,4]:
			_box(back-Vector3.UP*.123,Vector3(.076,.57,.081),SLATE)
		_box(back,Vector3(.122,.264,.108),Color("b47320"))
		_box(back+Vector3.UP*.139,Vector3(.124,.052,.132),SUN)

func _devon() -> void:
	# Recessed lobby on the ground floor, square shoulder ends on 2F;
	# unobstructed full-width boardroom at the top.
	var cuts: Array
	var windows: Array
	match town.map_id:
		RECEPTION:
			cuts = [[0,3,5],[3,9,2],[9,13,5],[13,16,2],[16,19,5]]
			windows = [1,4,7,17]
		RESEARCH:
			cuts = [[0,1,3],[1,18,2],[18,19,3]]
			windows = [5,7,9,11,16]
		PRESIDENT:
			cuts = [[0,19,2]]
			windows = [5,7,9,11,13,15,17]
	var stairs := []
	for warp in town.map_data.warp_events:
		if int(warp.cell.y)==1:
			stairs.append(int(warp.cell.x))
	var north := int(cuts[0][2])
	for run in cuts:
		var z := int(run[2])
		_slab(run[0],run[1],z,Rect2(64,96,16,16),WALNUT)
		if z!=north:
			var len_z := absf(z-north)
			var x := int(run[0])
			var mid := (z+north)*.5-.19
			_box(Vector3(x,1.316,mid),Vector3(.195,2.632,len_z+.1),Color("acb494"))
			_box(Vector3(x,2.671,mid),Vector3(.225,.125,len_z+.19),TRIM)
			_box(Vector3(x,.338,mid),Vector3(.231,.677,len_z+.095),WALNUT)
			north = z
		for x in range(run[0],run[1]):
			if not stairs.has(x):
				_devon_panel(x,z,windows.has(x))
	_rim(cuts[0][2],WALNUT,TRIM,5 if town.map_id==RECEPTION else -1)
	_group("Shell")
	for x in stairs:
		_devon_stair(x,_goes_down(x))
	match town.map_id:
		RECEPTION:
			_showcase(3,2,true)
			_showcase(8,2,true)
			_gold_table(3,5,true)
		RESEARCH: _laboratory()
		PRESIDENT: _boardroom()

func _devon_panel(x: int,z: int,window: bool) -> void:
	# Clean swatches shared by all three storeys: trellis wallpaper from
	# this floor, rust-and-olive wainscot, projecting crown and sill.
	var tx := 80 if town.map_id==RECEPTION else 64
	var px := x+.5
	_box(Vector3(px,1.335,z-.352),Vector3(1,2.67,.378),WALNUT)
	_box(Vector3(px,1.578,z-.16),Vector3(1,1.57,.061),Color("acb494"),Rect2(tx,7,16,12))
	_box(Vector3(px,.383,z-.148),Vector3(1,.764,.126),WALNUT,Rect2(tx,22,16,10))
	_box(Vector3(px,.797,z-.127),Vector3(1,.093,.186),TRIM)
	_box(Vector3(px,2.435,z-.143),Vector3(1,.143,.13),Color("6a7b41"))
	_box(Vector3(px,2.592,z-.277),Vector3(1,.195,.626),TRIM)
	_box(Vector3(px,2.736,z-.277),Vector3(1,.11,.637),WALNUT)
	if window:
		_box(Vector3(px,1.627,z-.111),Vector3(.624,1.478,.159),DENIM)
		_box(Vector3(px,1.644,z-.021),Vector3(.479,1.297,.096),Color("9ccde6"))
		_box(Vector3(px,.896,z+.028),Vector3(.696,.092,.274),Color("dedec5"))

func _goes_down(x: int) -> bool:
	return town.map_id==PRESIDENT or (town.map_id==RESEARCH and x==14)

func _stair_height(x: int,z: float) -> float:
	return (.45 if _goes_down(x) else -1.04)*(z-2.0)

func _devon_stair(col: int,down: bool) -> void:
	var x := col+.5
	var bottom := -.72 if down else -.048
	# No floor inside the shaft. Set the rear panel a full cell back and
	# model both ascending and descending treads around the actual warp.
	_box(Vector3(x,1.30,.636),Vector3(1.323,2.65,.18),SLATE)
	for dx in [-.617,.617]:
		_box(Vector3(x+dx,1.236,1.279),Vector3(.257,2.471,1.242),SLATE)
		_box(Vector3(x+dx,1.116,1.938),Vector3(.24,2.268,.187),SMOKE)
		_box(Vector3(x+dx,1.128,2.046),Vector3(.14,2.246,.052),Color("9c8b94"))
	_box(Vector3(x,2.511,1.479),Vector3(1.525,.498,1.124),SLATE)
	_box(Vector3(x,2.33,2.01),Vector3(1.535,.184,.171),INLAY)
	_box(Vector3(x,2.594,1.858),Vector3(1.535,.206,.37),TRIM)
	_box(Vector3(x,2.735,1.341),Vector3(1.542,.112,1.44),WALNUT)
	_box(Vector3(x,2.386,2.099),Vector3(1.445,.082,.061),INLAY)
	for i in 7:
		var z := 1.93-i*.167
		var h := _stair_height(col,z)
		_box(Vector3(x,(bottom+h)*.5,z),Vector3(1.0,h-bottom,.169),Color("943918"))
		_box(Vector3(x,h,z),Vector3(.997,.041,.161),Color("cd3118"))
		_box(Vector3(x,h+.021,z+.051),Vector3(.989,.024,.052),Color("e66a39"))
		if down:
			_box(Vector3(x,h+.029,z-.019),Vector3(.974,.023,.076),Color("943918"))
	_group("Stairs"+str(col))

func _showcase(x: int,z: int,lobby: bool) -> void:
	var p := Vector3(x+.5,0,z+.516)
	var glass := Color("bdcde6")
	var label := OCHRE if lobby else Color("decd83")
	if lobby:
		_bevel(p+Vector3.UP*.323,Vector3(.891,.646,.785),SMOKE,.145)
		_box(p+Vector3.UP*.298+Vector3.BACK*.401,Vector3(.489,.392,.038),label)
	else:
		_legs(p.x,p.z,.708,.539,.46,SLATE,.088)
		_box(p+Vector3.UP*.499,Vector3(.967,.195,.764),SLATE)
		_box(p+Vector3(0,.5,.393),Vector3(.881,.104,.031),label)
	_bevel(p+Vector3.UP*.642,Vector3(.956,.098,.836),SLATE,.115)
	_bevel(p+Vector3.UP*1.079,Vector3(.87,.805,.771),glass,.123)
	var face := Rect2(x*16+2,30,12,10) if lobby else Rect2(17,69,14,16)
	_strip(face,p.x-.327,.654,Vector2(1.461,p.z+.388),Vector2(.696,p.z+.388))
	_bevel(p+Vector3.UP*1.493,Vector3(.917,.061,.812),Color("dee6ee"),.135)
	var cap := Rect2(x*16+4,25,8,6) if lobby else Rect2(17,68,14,6)
	_top(cap,p.x-.342,p.z-.333,.684,.666,1.53)
	for dx in [-.366,.366]:
		_box(p+Vector3(dx,1.108,.33),Vector3(.037,.749,.065),Color.WHITE)
	_group("Showcase"+str(x if lobby else z),Rect2(x,z-1.294,1,1.294))

func _gold_table(left: int,width: int,lobby: bool) -> void:
	var z := 4.516 if lobby else 5.49
	var x := left+width*.5
	var d := .916 if lobby else 2.897
	var edge := z+d*.5
	_legs(x,z,width-.413,d-.338,.784,INLAY,.16)
	for dx in [-1,1]:
		for dz in [-1,1]:
			var corner := Vector3(x+dx*(width*.5-.209),.109,z+dz*(d*.5-.169))
			_bevel(corner,Vector3(.226,.194,.213),GILT,.058)
			_bevel(corner+Vector3.UP*.511,Vector3(.244,.134,.23),Color.WHITE,.061)
	_box(Vector3(x,.736,z),Vector3(width-.226,.17,d-.181),BLUE_GRAY)
	_box(Vector3(x,.83,z),Vector3(width-.073,.108,d-.033),GILT)
	_box(Vector3(x,.927,z),Vector3(width-.047,.126,d),INLAY)
	_box(Vector3(x,1.012,z),Vector3(width-.056,.078,d-.013),Color.WHITE)
	# Corner ornaments, gold filigree and the two desk inserts are cropped
	# separately from their own source furniture, never from the floor.
	var top := Rect2(49,63,78,7) if lobby else Rect2(left*16+1,62,width*16-2,48)
	_top(top,left+.047,z-d*.5+.039,width-.094,d-.078,1.056)
	for i in width*2-1:
		_bevel(Vector3(left+.5+i*.5,.665,edge-.084),Vector3(.24,.119,.061),GILT,.037)
	_group("Reception" if lobby else ("Conference" if width==5 else "SideTable"))

func _laboratory() -> void:
	for row in [4,7]:
		for col in [6,10,14]:
			_terminal(col,row)
	_legs(3,5,1.61,1.49,.745,SMOKE,.155)
	_box(Vector3(3,.761,5),Vector3(1.885,.161,1.85),Color("6a7b7b"))
	_box(Vector3(3,.856,5),Vector3(1.903,.078,1.864),Color("acb4bd"))
	_top(Rect2(34,66,28,20),2.14,4.137,1.72,1.726,.902)
	for dx in [-.801,.801]:
		for dz in [-.805,.805]:
			_box(Vector3(3+dx,.909,5+dz),Vector3(.144,.042,.133),Color("6a7b7b"))
	_group("Blueprint")
	for cell in [Vector2i(1,4),Vector2i(7,5)]:
		var p := Vector3(cell.x+.5,0,cell.y+.5)
		_bevel(p+Vector3.UP*.33,Vector3(.59,.66,.59),Color("acb4bd"),.183)
		_bevel(p+Vector3.UP*.663,Vector3(.641,.11,.635),Color.WHITE,.206)
		_bevel(p+Vector3.UP*.727,Vector3(.43,.046,.423),Color("a4acde"),.134)
		_bevel(p+Vector3.UP*.751,Vector3(.34,.014,.34),DENIM,.122)
	_group("Bins")
	# Seat cells are walkable map tiles, including the three beside the plan.
	for z in rows:
		for x in w:
			if int(town.map_data.grid[z][x].metatile_id)!=0x3a7: continue
			seats[Vector2i(x,z)] = true
			var p := Vector3(x+.5,0,z+.487)
			_bevel(p+Vector3.UP*.069,Vector3(.465,.138,.458),SLATE,.151)
			_bevel(p+Vector3.UP*.235,Vector3(.234,.336,.23),SKY,.073)
			_bevel(p+Vector3.UP*.389,Vector3(.67,.129,.671),Color("bd6252"),.178)
			_bevel(p+Vector3.UP*.472,Vector3(.647,.104,.644),Color("eed5cd"),.178)
			_bevel(p+Vector3.UP*.528,Vector3(.396,.026,.391),Color("cd837b"),.098)
	_group("Stools")

func _terminal(x: int,z: int) -> void:
	var p := Vector3(x+.994,0,z+.493)
	_legs(p.x,p.z,1.624,.637,.784,SLATE,.104)
	_box(p+Vector3.UP*.721,Vector3(1.923,.157,.898),SLATE)
	_box(p+Vector3.UP*.828,Vector3(1.828,.128,.877),Color("a4acde"))
	_box(p+Vector3.UP*.898,Vector3(1.809,.052,.867),SKY)
	var screen := p+Vector3(-.445,1.297,-.177)
	_box(screen,Vector3(.85,.745,.438),DENIM)
	_box(screen+Vector3(0,.015,.189),Vector3(.773,.68,.123),SKY,Rect2(x*16+3,(z-1)*16+9,10,8))
	_box(screen+Vector3.UP*.356,Vector3(.83,.057,.414),Color.WHITE)
	_box(p+Vector3(-.445,.986,.267),Vector3(.86,.117,.272),DENIM)
	_top(Rect2(x*16+2,z*16+1,12,5),x+.142,z+.624,.814,.257,1.052)
	_group("PC%d_%d" % [x,z],Rect2(x+.04,z-1.25,.91,1.25))

func _boardroom() -> void:
	_showcase(1,5,false)
	_showcase(1,7,false)
	_gold_table(7,5,false)
	_gold_table(15,2,false)
	# A three-seat settee beneath the tall windows, flanked by armchairs
	# facing across the two tables. The seats are not collision blocks.
	_bevel(Vector3(9.5,.221,2.52),Vector3(2.955,.441,.926),SOFA,.137)
	_bevel(Vector3(9.5,.733,2.142),Vector3(2.922,1.162,.207),SLATE,.055)
	_bevel(Vector3(9.5,1.351,2.17),Vector3(2.96,.084,.247),Color("737ba4"),.059)
	for x in [8,9,10]:
		seats[Vector2i(x,2)] = true
		_bevel(Vector3(x+.5,.51,2.58),Vector3(.963,.17,.716),DENIM,.088)
		_bevel(Vector3(x+.5,1.002,2.307),Vector3(.943,.607,.197),BLUE_GRAY,.092)
	for x in [8.123,10.877]:
		_bevel(Vector3(x,.626,2.54),Vector3(.243,.639,.858),SLATE,.064)
		_bevel(Vector3(x,.978,2.54),Vector3(.24,.112,.842),DENIM,.06)
	for x in [5,17]:
		var offset := -.362 if x==5 else .362
		_bevel(Vector3(x+.5,.22,5.5),Vector3(.94,.44,1.86),SOFA,.115)
		_bevel(Vector3(x+.5+offset,.804,5.5),Vector3(.217,.987,1.847),SLATE,.083)
		_bevel(Vector3(x+.5+offset,1.311,5.5),Vector3(.225,.115,1.84),Color("737ba4"),.067)
		seats[Vector2i(x,5)] = true
		_bevel(Vector3(x+.5-offset*.215,.519,5.5),Vector3(.702,.192,1.353),DENIM,.107)
		for z in [4.72,6.28]:
			_bevel(Vector3(x+.5,.574,z),Vector3(.896,.594,.272),SLATE,.059)
			_bevel(Vector3(x+.5,.897,z),Vector3(.898,.122,.264),Color("737ba4"),.062)
	_group("Sofas")

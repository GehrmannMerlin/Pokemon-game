extends "res://scenes/story/interior_base.gd"

const SEA := Color("499d9c")
const JADE := Color("79d9bf")
const SNOW := Color("e9f7ff")
const NAVY := Color("414a73")
const LILAC := Color("989ccf")
const HONEY := Color("edbb62")
var w: int
var rows: int
var room: String

func _prepare_art() -> void:
	w=int(town.map_data.width)
	rows=int(town.map_data.height)
	room=String(town.map_id).trim_prefix("trainer_hill_")
	art=Image.create(512,384,false,Image.FORMAT_RGBA8)
	_map_pixels(w,rows)
	# InteriorBase uses a fixed white swatch inside the larger rooms.
	art.blit_rect(art.get_region(Rect2i(0,0,w*16,32)),Rect2i(0,0,w*16,32),Vector2i(0,352))
	art.fill_rect(Rect2i(220,0,4,4),Color.WHITE)

func _position_camera(focus: Vector2) -> void:
	var center := Vector2(w*.5,rows*.5)
	var distance := 26.0
	match room:
		"elevator":
			distance=16.0
			center.y=4.45
		"roof":
			center=Vector2(12.5,7.15)
			distance=33
		"entrance":
			center.y=clampf(focus.y,7,10)
			distance=31
		_:
			center.y=clampf(focus.y,6,15)
			center.x=lerpf(7.5,focus.x,.18)
	camera.position=Vector3(center.x,0,center.y)+camera.basis.z*distance

func _tile_rect(x:int,y:int,width:=1,height:=1) -> Rect2:
	return Rect2(x*16,352 if y==0 and height<=2 else y*16,width*16,height*16).grow(-.13)

func _build_environment() -> void:
	camera.rotation_degrees.x=-51
	camera.environment.background_color=Color("26283c") if room!="roof" else Color("93dcd8")
	camera.environment.ambient_light_color=Color.WHITE
	camera.environment.ambient_light_energy=.78
	for light in world.get_children():
		if light is DirectionalLight3D: light.light_energy*=.35
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	match room:
		"entrance": _lobby()
		"roof": _roof()
		"elevator": _lift()
		_: _course()
	_finish().name="TrainerHill_"+room

func _floor(x:int,y:int,tex:Rect2) -> void:
	_strip(tex,x,1,Vector2(0,y),Vector2(0,y+1))

func _panel(x:float,z:float,width:float,height:float,face:Rect2) -> void:
	_box(Vector3(x+width*.5,height*.5,z-.31),Vector3(width,height,.62),NAVY,face)
	_box(Vector3(x+width*.5,height+.03,z-.31),Vector3(width+.04,.08,.68),SNOW)

func _door(x:float,z:float,ascending:bool) -> void:
	_box(Vector3(x,.84,z-.15),Vector3(1.36,1.68,.32),NAVY)
	for side in [-1,1]:
		_box(Vector3(x+side*.61,.86,z+.05),Vector3(.12,1.72,.21),LILAC)
	_box(Vector3(x,1.73,z+.05),Vector3(1.36,.14,.22),SNOW)
	for k in 5:
		var h := .065+(4-k if ascending else k)*.09
		_box(Vector3(x,h*.5,z+.085+k*.16),Vector3(1.1,h,.16),STEEL if k%2 else SNOW)
	_box(Vector3(x,1.5,z+.035),Vector3(.54,.075,.06),HONEY if ascending else JADE)

# Eight-sided profile, with a separate bevel between the skirt and top.
func _tier(x:float,z:float,y:float,sx:float,sz:float,h:float,cut:float,tint:Color,inset:=0.0) -> void:
	var a := sx*.5
	var b := sz*.5
	var rim := PackedVector3Array()
	var cap := PackedVector3Array()
	var center := Vector3(x,y,z)
	var tex := Rect2(221,1,1,1)
	for v in [Vector3(-a+cut,0,-b),Vector3(a-cut,0,-b),Vector3(a,0,-b+cut),Vector3(a,0,b-cut),Vector3(a-cut,0,b),Vector3(-a+cut,0,b),Vector3(-a,0,b-cut),Vector3(-a,0,-b+cut)]:
		rim.append(center+v)
		cap.append(center+Vector3(v.x*(1-inset/a),h,v.z*(1-inset/b)))
	for i in 8:
		var j := (i+1)%8
		_patch(tex,cap[j],cap[i],rim[i],rim[j],tint.darkened([.2,.26,.22,.14,.09,.05,.12,.17][i]))
	for i in [1,3,5]:
		_patch(tex,cap[0],cap[i],cap[i+1],cap[i+2],tint)

func _post(x:float,z:float) -> void:
	_tier(x,z,0,.97,.97,.11,.27,NAVY)
	_tier(x,z,.11,.9,.9,.12,.25,LILAC)
	_tier(x,z,.23,.94,.94,.07,.26,SNOW)
	_tier(x,z,.30,.89,.89,.105,.25,Color("d98297"))
	_tier(x,z,.405,.91,.91,.105,.26,Color("a7c6ee"))
	_tier(x,z,.51,.97,.97,.09,.27,SNOW)
	_tier(x,z,.60,.97,.97,.11,.27,PAPER,.105)

func _counter(x:float,z:float,sx:float,sz:float) -> void:
	_tier(x,z,0,sx-.13,sz-.14,.16,.11,NAVY)
	_tier(x,z,.16,sx-.06,sz-.07,.13,.12,STEEL)
	_tier(x,z,.29,sx-.04,sz-.06,.4,.13,SEA)
	_tier(x,z,.69,sx-.02,sz-.03,.075,.13,SNOW)
	_tier(x,z,.765,sx,sz,.075,.14,NAVY)
	_tier(x,z,.84,sx,sz,.13,.14,Color("54c4ad"),.044)
	for i in int(sx):
		var px := x-sx*.5+i+.5
		_box(Vector3(px,.49,z+sz*.5-.024),Vector3(.73,.29,.023),Color("61b9ac"))
		_box(Vector3(px,.24,z+sz*.5-.03),Vector3(.66,.035,.025),SNOW)

func _terminal(x:float,z:float,high:bool) -> void:
	var h := 1.12 if high else .88
	_tier(x,z,0,.96,.91,.14,.11,NAVY)
	_tier(x,z,.14,.78,.72,h-.14,.09,STEEL)
	_tier(x,z,h-.26,.95,.96,.11,.1,SNOW)
	_box(Vector3(x,h-.14,z+.32),Vector3(.76,.05,.28),NAVY)
	for i in 5:
		_box(Vector3(x-.28+i*.14,h-.10,z+.36),Vector3(.09,.04,.095),HONEY if i==4 else LILAC)
	_tier(x,z-.14,h-.15,.94,.63,.68,.09,NAVY)
	_tier(x,z-.14,h+.53,.96,.65,.085,.1,SNOW,.045)
	_box(Vector3(x,h+.2,z+.19),Vector3(.83,.54,.05),STEEL)
	_box(Vector3(x,h+.2,z+.226),Vector3(.72,.43,.04),Color("234563"))
	for i in 3:
		_box(Vector3(x-.04*i,h+.32-.115*i,z+.253),Vector3(.53-.08*i,.047,.022),JADE if i!=2 else HONEY)
	_box(Vector3(x,.33,z+.37),Vector3(.55,.105,.04),NAVY)

func _healer() -> void:
	_tier(3,9.38,0,2,1.22,.69,.18,NAVY)
	_tier(3,9.38,.69,2,1.22,.24,.18,STEEL,.075)
	_tier(3,9.38,.93,1.62,1,.12,.19,Color("833952"))
	for s in [-1,1]:
		var x:float=3+s*.81
		_tier(x,9.38,.93,.38,1.16,.39,.12,SNOW,.065)
		_box(Vector3(x,1.33,9.37),Vector3(.12,.035,.54),HONEY)
	for i in 3:
		for j in 2:
			var x := 2.61+i*.39
			var z := 9.17+j*.42
			_tier(x,z,1.05,.34,.34,.076,.1,PAPER)
			_tier(x,z,1.126,.35,.35,.05,.1,NAVY)
			_tier(x,z,1.176,.34,.34,.135,.1,Color("ff575a"),.083)
			_box(Vector3(x,1.15,z+.176),Vector3(.078,.078,.035),SNOW)
	_box(Vector3(4.93,1.65,8.78),Vector3(1.46,.96,.24),STEEL)
	_box(Vector3(4.93,1.65,8.92),Vector3(1.29,.79,.08),NAVY)
	for i in 13:
		var v:float=[0,0,0,.07,-.08,.26,-.19,.05,0,0,.06,0,0][i]
		_box(Vector3(4.39+i*.09,1.65+v*.5,8.978),Vector3(.092,absf(v)+.05,.04),JADE)
	_tier(6.5,9.49,0,.94,.86,1.1,.11,STEEL)
	_tier(6.5,9.49,1.1,.98,.89,.24,.11,SNOW,.05)
	_tier(6.5,9.49,1.34,.35,.35,.08,.1,Color("ef6563"),.035)
	for j in 3: _box(Vector3(6.5,1.01-j*.09,9.93),Vector3(.59,.04,.05),NAVY)

func _lift_gate(x:float,z:float) -> void:
	_box(Vector3(x,1.14,z),Vector3(1.99,2.28,.29),NAVY)
	for side in [-1,1]:
		_box(Vector3(x+side*.357,1,z+.16),Vector3(.68,2,.1),SEA)
		_box(Vector3(x+side*.357,1.29,z+.224),Vector3(.57,1.25,.04),JADE)
		_box(Vector3(x+side*.87,1,z+.18),Vector3(.24,2,.21),STEEL)
	_box(Vector3(x,2.18,z+.18),Vector3(2.08,.19,.25),SNOW)
	for i in 3: _box(Vector3(x-.87,1.42-i*.24,z+.3),Vector3(.14,.14,.05),HONEY if i==0 else JADE)
	for i in 3: _box(Vector3(x,.045,z+.34+i*.126),Vector3(1.66,.09,.11),STEEL if i==1 else SNOW)

func _lobby() -> void:
	for y in range(2,17):
		for x in w:
			if y<7 and (x<7 or x>11): continue
			var rect := _tile_rect(x,y)
			if (y<=11 and x!=9) or (y==15 and x in [1,2,3,15,16,17]):
				rect=_tile_rect((x+y)%2,12)
			_floor(x,y,rect)
	_panel(6,2,7,2.1,_tile_rect(6,0,7,2))
	_door(9.5,2,true)
	for side in [-1,1]:
		var x: float = 9.5+side*6.5
		_panel(x-3,8.7,6,2.24,_tile_rect(1,7,3,1))
		for j in 6:
			var px:float=x-2.5+j
			_box(Vector3(px,1.28,8.72),Vector3(.93,1.33,.08),Color("89dfb7"))
			_box(Vector3(px,.49,8.72),Vector3(.93,.23,.09),SEA)
			_box(Vector3(px,1.88,8.77),Vector3(.92,.10,.04),SNOW)
		var edge:float=9.5+side*2.76
		_box(Vector3(edge,1,5.3),Vector3(.5,2,6.7),SEA)
		_box(Vector3(edge,2,5.3),Vector3(.54,.1,6.7),JADE)
		_counter(9.5+side,6.99,1,5.98)
		_counter(9.5+side*1.98,4.49,.96,.98)
		_counter(9.5+side*1.98,8.49,.96,.98)
		_counter(4.5 if side<0 else 14.0,10.5,7 if side<0 else 6,.99)
		for j in 3: _post(9.5+side*(6+j),15.5)
	_counter(1.5,9.36,.99,1.28)
	_counter(18.5,10.5,.98,.99)
	for x in [4.5,14.5]:
		_box(Vector3(x,.99,10.51),Vector3(.77,.04,.41),PAPER)
		for j in 2: _box(Vector3(x,1.015,10.42+j*.15),Vector3(.54,.012,.046),STEEL)
	_terminal(.5,10.47,true)
	_terminal(8.5,10.47,false)
	_healer()
	_box(Vector3(15.5,1.52,10.29),Vector3(.12,1.1,.16),NAVY)
	_box(Vector3(15.5,1.84,10.29),Vector3(.85,.7,.21),STEEL)
	_box(Vector3(15.5,1.84,10.41),Vector3(.72,.59,.05),NAVY)
	for i in 3: _box(Vector3(15.5,2-i*.16,10.45),Vector3(.5,.06,.05),JADE if i else HONEY)
	_lift_gate(17.49,8.77)

func _jump_bar(x:int,y:int,t:int) -> void:
	var left := .18 if t==50 else 0.0
	var right := .18 if t==48 else 0.0
	var length := 1-left-right
	var cx := x+.5+(left-right)*.5
	_box(Vector3(cx,.17,y+.5),Vector3(length,.34,.24),NAVY)
	_box(Vector3(cx,.32,y+.5),Vector3(length,.16,.31),SEA)
	_box(Vector3(cx,.415,y+.5),Vector3(length,.04,.22),JADE)
	_box(Vector3(cx,.26,y+.663),Vector3(length,.046,.024),SNOW)
	if t!=33:
		var end := x+(.18 if t==50 else .82)
		_tier(end,y+.5,0,.29,.45,.45,.07,NAVY)
		_tier(end,y+.5,.45,.29,.45,.07,.07,SNOW,.035)

func _pad(x:int,y:int,metal:bool) -> void:
	_box(Vector3(x+.5,.014,y+.5),Vector3(1,.028,1),NAVY if metal else SEA)
	_tier(x+.5,y+.5,.028,.98,.98,.044,.06,STEEL if metal else SNOW,.036)
	_strip(_tile_rect(x,y).grow(-.8),x+.06,.88,Vector2(.074,y+.06),Vector2(.074,y+.94))
	if metal:
		for p in [.13,.87]:
			_box(Vector3(x+p,.079,y+p),Vector3(.067,.014,.067),SNOW)

func _course() -> void:
	var floor_id := int(room.left(1))
	var base := _tile_rect(3,7) if floor_id==2 else _tile_rect(1,7)
	if floor_id==3: base=_tile_rect(3,7)
	if floor_id==4: base=_tile_rect(7,8)
	for y in range(2,rows):
		for x in 15:
			var cell: Dictionary=town.map_data.grid[y][x]
			var t := int(cell.metatile_id)-512
			if t==8 or (y<5 and x>=4 and x<=10): continue
			if y>=6 and cell.collision_blocked:
				_floor(x,y,base)
				if t in [33,48,50]: _jump_bar(x,y,t)
				else: _post(x+.5,y+.5)
			elif t in [23,31,64,65,66,67,74,75,223]:
				_pad(x,y,t in [23,31])
			else: _floor(x,y,_tile_rect(x,y))
	_panel(0,2,4,2.1,_tile_rect(0,0,4,2))
	_panel(11,2,4,2.1,_tile_rect(11,0,4,2))
	_panel(4,5.97,7,2.12,_tile_rect(4,3,7,3))
	for x in [4.35,10.65]:
		_box(Vector3(x,1,3.48),Vector3(.66,2,3.8),LILAC)
	_door(2.5,2,false)
	_door(12.5,2,true)
	for px in [4.5,5.5,9.5,10.5]:
		_box(Vector3(px,1.4,6),Vector3(.96,1.25,.14),HONEY)
		for j in 4: _box(Vector3(px,1.92-j*.26,6.082),Vector3(.9,.04,.04),IVORY)
	_box(Vector3(7.5,1.75,6),Vector3(2.8,.63,.24),NAVY)
	_box(Vector3(7.5,2.08,6),Vector3(2.97,.1,.31),SNOW)
	for k in floor_id:
		_box(Vector3(7.5+(k-(floor_id-1)*.5)*.31,1.77,6.14),Vector3(.19,.12,.09),HONEY)
	for x in [-.12,15.12]:
		_box(Vector3(x,.42,10.7),Vector3(.24,.84,19),NAVY)
		_box(Vector3(x,.88,10.7),Vector3(.28,.09,19),SNOW)
	_box(Vector3(7.5,.15,20),Vector3(15,.3,.22),LILAC)

func _lift() -> void:
	_box(Vector3(2.5,-.1,4.9),Vector3(5,.2,4.2),STEEL)
	for x in 5:
		for z in range(3,7):
			_box(Vector3(x+.5,0,z+.5),Vector3(.98,.035,.98),Color("ccdce9") if z<6 else NAVY)
		_box(Vector3(x+.5,1.36,2.81),Vector3(.98,2.72,.36),SEA if x in [0,4] else STEEL)
		_box(Vector3(x+.5,2.55,3.02),Vector3(.86,.13,.09),SNOW)
	for x in [.1,4.9]:
		_box(Vector3(x,.84,5),Vector3(.18,1.68,4),LILAC)
		_box(Vector3(x,.94,5),Vector3(.26,.12,4),JADE)
	_box(Vector3(2.5,1.89,3.03),Vector3(1.93,.61,.12),NAVY)
	for i in 5: _box(Vector3(1.84+i*.33,1.89,3.12),Vector3(.2,.24,.10),HONEY if i==4 else JADE)
	_box(Vector3(2,.034,6.63),Vector3(2,.05,.58),HONEY)

	for x in [.27,4.73]:
		_box(Vector3(x,1.11,5),Vector3(.13,.12,3.91),SNOW)
		for z in [3.4,4.9,6.6]:
			_box(Vector3(x,.94,z),Vector3(.135,.32,.14),NAVY)
	_box(Vector3(.68,1.45,3.06),Vector3(.74,1.67,.16),NAVY)
	for i in 6:
		_tier(.68,3.16,2.18-i*.24,.46,.13,.13,.05,HONEY if i==0 else JADE)
	for x in [1.85,3.15]:
		_box(Vector3(x,.74,3.03),Vector3(1.27,1.48,.072),Color("b6cfdf"))
		_box(Vector3(x,.22,3.08),Vector3(1.25,.18,.04),STEEL)

# The terrace lip and stair enclosure have separate projecting front profiles.
const ROOF_WHITE := Rect2(221,1,1,1)

func _roof_band(a:Vector3,b:Vector3,low:float,high:float,tint:Color) -> void:
	_patch(ROOF_WHITE,a+Vector3.UP*high,b+Vector3.UP*high,b+Vector3.UP*low,a+Vector3.UP*low,tint)

func _terrace_edge(x:float) -> float:
	return 10.85+.4*clampf(6.5-absf(x-12.5),0,6)

func _terrace() -> void:
	for x in 25:
		for z in range(3,10): _floor(x,z,_tile_rect(4,6))
	# Clip each half-tile against the diagonal lip without stretching the grid.
	for i in 50:
		var x := i*.5
		var a := Vector3(x,0,_terrace_edge(x))
		var b := Vector3(x+.5,0,_terrace_edge(x+.5))
		for z in range(10,14):
			var ha := clampf(a.z-z,0,1)
			var hb := clampf(b.z-z,0,1)
			if maxf(ha,hb)<=0: continue
			var uv := Vector2(64.13+(i%2)*7.87,96.13)
			surface.set_color(Color.WHITE)
			for v in [Vector2.ZERO,Vector2.RIGHT,Vector2(1,hb),Vector2.ZERO,Vector2(1,hb),Vector2(0,ha)]:
				surface.set_uv((uv+v*Vector2(7.87,15.74))/Vector2(art.get_size()))
				surface.add_vertex(Vector3(x+v.x*.5,0,z+v.y))
		var lip := Vector3(0,0,.42)
		_patch(ROOF_WHITE,a,b,b+lip,a+lip,SNOW)
		_roof_band(a+lip,b+lip,-.12,0,PAPER)
		_roof_band(a+lip,b+lip,-.32,-.12,LILAC)
		_roof_band(a+lip,b+lip,-.39,-.32,NAVY)
		_roof_band(a+lip,b+lip,-.56,-.39,STEEL)
		_roof_band(a,b,-.69,-.56,NAVY)
		_patch(ROOF_WHITE,a+lip-Vector3.UP*.56,b+lip-Vector3.UP*.56,b-Vector3.UP*.56,a-Vector3.UP*.56,NAVY)
		var shade := Color("b0b5d6")
		if x>=6 and x<19:
			shade=JADE if x<12.5 else SEA
			if i%6==0: shade=shade.lightened(.27)
			if x==12 or x==12.5: shade=Color("418c85")
		_roof_band(a,b,-4,-.69,shade)
	# Close the rear and sides of the terrace, including the overhanging trim.
	for x in 25:
		for z in range(-1,3): _floor(x,z,_tile_rect(4,6))
	_roof_band(Vector3(25,0,-1),Vector3(0,0,-1),-4,0,SEA)
	for x in [0,25]:
		var a := Vector3(x,0,-1)
		var b := Vector3(x,0,10.85)
		_roof_band(a if x==0 else b,b if x==0 else a,-4,0,LILAC)
		_box(Vector3(x,-.28,11.06),Vector3(.028,.56,.42),LILAC)
	for x in [3.5,21.5]:
		_box(Vector3(x,-2.03,10.87),Vector3(3,1.94,.08),Color("639bc9"))
		for j in 8:
			_box(Vector3(x,-1.2-j*.23,10.93),Vector3(3,.09,.09),Color("afe5ff"))

func _rail_post(x:float,z:float) -> void:
	_tier(x,z,0,.46,.46,.1,.095,NAVY)
	_tier(x,z,.1,.41,.41,.13,.075,STEEL,.06)
	_tier(x,z,.23,.245,.245,.76,.05,Color("cac7d5"))
	_box(Vector3(x,.6,z+.125),Vector3(.09,.72,.018),SNOW)
	_tier(x,z,.99,.31,.31,.07,.06,NAVY)
	_tier(x,z,1.06,.33,.33,.12,.07,SNOW,.04)

func _roof_rails() -> void:
	for x in [6.5,18.5]:
		for j in 7: _rail_post(x,4.5+j)
		for h in [.45,.88,1.08]:
			_box(Vector3(x,h,7.5),Vector3(.12,.09,6),SNOW if h>1 else STEEL)
	for j in 7: _rail_post(9.5+j,11.12)
	for h in [.46,.87,1.09]:
		_box(Vector3(12.5,h,11.12),Vector3(6,.085,.115),SNOW if h>1 else STEEL)
	for x in [.5,2.5,22.5,24.5]:
		_tier(x,7.65,0,.57,.57,.15,.16,NAVY)
		_tier(x,7.65,.15,.36,.36,1.24,.1,LILAC,.057)
		_tier(x,7.65,1.39,.29,.29,.12,.08,SNOW)

func _roof_lift() -> void:
	# Recessed twin sliding leaves, jambs, call station and grooved threshold.
	_box(Vector3(15.5,1.24,5.51),Vector3(2.83,2.48,.32),NAVY)
	for s in [-1,1]:
		var x:float=15.5+s*.452
		_box(Vector3(x,1.08,5.696),Vector3(.87,2.12,.08),SEA)
		_box(Vector3(x,1.21,5.746),Vector3(.76,1.72,.035),Color("67c7ba"))
		_box(Vector3(x-.26,1.22,5.77),Vector3(.065,1.67,.02),JADE)
		_box(Vector3(x,.18,5.76),Vector3(.86,.19,.04),STEEL)
		var jamb:float=15.5+s*1.058
		_box(Vector3(jamb,1.1,5.76),Vector3(.21,2.2,.31),LILAC)
		_box(Vector3(jamb,1.1,5.93),Vector3(.12,2.2,.04),SNOW)
		_box(Vector3(jamb,.16,5.92),Vector3(.27,.32,.09),STEEL)
	_box(Vector3(15.5,2.36,5.77),Vector3(2.92,.31,.48),STEEL)
	_box(Vector3(15.5,2.54,5.77),Vector3(3,.11,.54),SNOW)
	_box(Vector3(15.5,2.35,6.02),Vector3(1.8,.22,.04),NAVY)
	for i in 6:
		_box(Vector3(14.85+i*.26,2.35,6.05),Vector3(.15,.11,.035),HONEY if i==5 else JADE)
	_box(Vector3(14.17,1.21,5.78),Vector3(.29,1.04,.22),NAVY)
	for j in 3:
		_box(Vector3(14.17,1.53-j*.31,5.913),Vector3(.17,.17,.06),HONEY if j==0 else SNOW)
	for i in 4:
		_box(Vector3(15.5,.038,5.85+i*.14),Vector3(1.98,.076,.127),STEEL if i%2 else SNOW)

func _roof() -> void:
	_terrace()
	_roof_rails()
	# Front runs behind the two portals, then steps forward over the three blocked cells.
	var outline := PackedVector3Array([
		Vector3(7,0,3.95),Vector3(8.5,0,5.36),Vector3(10.5,0,5.36),
		Vector3(12.23,0,6.92),Vector3(12.77,0,6.92),Vector3(14.5,0,5.36),
		Vector3(16.5,0,5.36),Vector3(18,0,3.95),Vector3(18,0,-.4),Vector3(7,0,-.4)])
	for x in [8.0,15.0]:
		var a := Vector3(x,0,_terrace_edge(x)+.025)
		var b := Vector3(x+2,0,_terrace_edge(x+2)+.025)
		_roof_band(a,b,-3.62,-1.92,NAVY)
		for j in 6:
			_roof_band(a+Vector3.BACK*.02,b+Vector3.BACK*.02,-2.20-j*.24,-2.04-j*.24,Color("92d6ee"))
	var peak := Vector3(12.5,4.92,2.37)
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i+1)%outline.size()]
		var wall:Color=[SEA,JADE,Color("64cbb5"),SEA,Color("337e74"),SEA,Color("387e79"),SEA,SEA,JADE][i]
		_roof_band(a,b,0,.13,NAVY)
		_roof_band(a,b,.13,.24,LILAC)
		_roof_band(a,b,.24,2.59,wall)
		_roof_band(a,b,2.59,2.7,wall.darkened(.21))
		_roof_band(a,b,2.7,2.8,wall.lightened(.22))
		var top:Color=[JADE,JADE,Color("b7f4df"),JADE,Color("62c5ae"),SEA,SEA,SEA,JADE,JADE][i]
		_patch(ROOF_WHITE,a+Vector3.UP*2.8,peak,peak,b+Vector3.UP*2.8,top)
	_door(9.5,5.55,false)
	_roof_lift()

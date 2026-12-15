extends "res://scenes/story/interior_base.gd"
## Coordinates are in 16px cells. All art samples are taken from this floor.
var upstairs: bool
var east: bool
var w: int
var rows: int
const OAK := Color("bf8955")
const TRIM := Color("704e43")
const CREAM := Color("fff1cd")

func _prepare_art() -> void:
	upstairs = String(town.map_id).ends_with("_2f")
	east = String(town.map_id).begins_with("may_house")
	w = int(town.map_data.width)
	rows = int(town.map_data.height)
	_map_pixels(w,rows)
	art.fill_rect(Rect2i(220,0,4,4),Color.WHITE)

func _position_camera(focus:Vector2) -> void:
	var center := Vector3(w*.5,0,4.22 if upstairs else 5.05)
	center.x += (focus.x-w*.5)*.055
	center.z += (focus.y-rows*.5)*.05
	camera.position = center+camera.basis.z*(20.6 if upstairs else 22.6)

func _build_environment() -> void:
	camera.rotation_degrees.x = -48
	camera.environment.background_color = Color("242033")
	camera.environment.ambient_light_color = Color("fff0e6")
	camera.environment.ambient_light_energy = .83
	for node in world.get_children():
		if node is DirectionalLight3D:
			node.rotation_degrees = Vector3(-55,126 if east else -126,0)
			node.light_energy = .16
			node.directional_shadow_max_distance = 32
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_shell_room()
	_stairs()
	if upstairs: _bedroom()
	else: _kitchen()
	if upstairs:
		duvet = _finish()
	else:
		_finish()
		_dining()
	_register_furniture()

func _top(rect:Rect2,x:float,z:float,width:float,depth:float,h:float) -> void:
	_strip(rect.grow(-.09),x,width,Vector2(h,z),Vector2(h,z+depth))

func _shell_room() -> void:
	var back := 1.0
	var length := rows-back
	_box(Vector3(w*.5,-.18,back+length*.5),Vector3(w+.38,.32,length+.32),TRIM)
	_box(Vector3(w*.5,-.035,rows+.05),Vector3(w+.4,.09,.12),OAK)
	for y in range(1,rows):
		for x in w:
			var tile := int(town.map_data.grid[y][x].metatile_id)
			var src := Vector2(80 if east else 48,48) if upstairs else Vector2(80,64)
			if tile in [0x201,0x202,0x203]: src = Vector2(x,y)*16
			_top(Rect2(src,Vector2(16,16)),x,y,1,1,0)
	_box(Vector3(w*.5,1.36,.79),Vector3(w+.4,2.72,.4),IVORY)
	for h in [.14,2.57]:
		_box(Vector3(w*.5,h,1),Vector3(w,.19,.1),OAK)
	_box(Vector3(w*.5,2.73,.8),Vector3(w+.46,.13,.52),CREAM)
	for x in [-.1,w+.1]:
		_box(Vector3(x,.29,back+length*.5),Vector3(.2,.58,length),IVORY)
		_box(Vector3(x,.62,back+length*.5),Vector3(.23,.1,length),OAK)
		_box(Vector3(x,1.37,1.02),Vector3(.24,2.76,.22),OAK)
	var glow := OmniLight3D.new()
	glow.position=Vector3(w-2 if east else 2,2.45,2.25)
	glow.light_color=Color("ffebbd")
	glow.omni_range=4
	glow.light_energy=.22
	world.add_child(glow)

func _stairs() -> void:
	var x := (1.5 if east else 7.5) if upstairs else (2.5 if east else 8.5)
	var lip := 1.92 if upstairs else 2.92
	_box(Vector3(x,1.06,1.04),Vector3(1.51,2.12,.12),INK)
	for dx in [-.79,.79]:
		_box(Vector3(x+dx,1.11,1.1),Vector3(.14,2.22,.22),TRIM)
		_box(Vector3(x+dx,.38,(lip+1.1)/2),Vector3(.12,.76,lip-1.1),OAK)
	_box(Vector3(x,2.19,1.1),Vector3(1.78,.18,.22),OAK)
	var step := (lip-1.11)/6
	for i in 6:
		var h := .045+i*(.058 if upstairs else .213)
		var z := lip-step*(i+.5)
		_box(Vector3(x,h*.5,z),Vector3(1.44,h,step),TRIM)
		_box(Vector3(x,h,z),Vector3(1.46,.045,step+.015),OAK)

func _tv(x:float,z:float,uv:Vector2) -> void:
	_box(Vector3(x,.31,z),Vector3(.96,.62,.8),STEEL,Rect2(uv+Vector2(0,17),Vector2(16,8)))
	_box(Vector3(x,1.04,z),Vector3(.94,.86,.76),INK,Rect2(uv,Vector2(16,17)))

func _kitchen() -> void:
	for x in ([4,5,9] if east else [2,5,6]):
		_box(Vector3(x+.5,2.02,1.065),Vector3(.98,.78,.1),INK,Rect2(x*16,8,16,12))
		_box(Vector3(x+.5,1.59,1.14),Vector3(1,.08,.22),PAPER)
	var fridge := 10 if east else 0
	var cabinet := 6 if east else 3
	var sink := 8 if east else 1
	_box(Vector3(fridge+.5,1,2.2),Vector3(.97,2,1.46),IVORY,Rect2(fridge*16,24,16,24))
	_box(Vector3(fridge+.5,2.04,2.2),Vector3(.99,.09,1.48),PAPER)
	_box(Vector3(cabinet+1,.82,2.27),Vector3(1.93,1.64,1.34),OAK,Rect2(cabinet*16+(10 if east else 1),26,22,22))
	_box(Vector3(cabinet+1,1.67,2.27),Vector3(1.99,.12,1.41),CREAM)
	_box(Vector3(sink+1,.44,2.26),Vector3(1.98,.88,1.4),OAK,Rect2(sink*16,40,32,8))
	_box(Vector3(sink+1,.91,2.26),Vector3(2,.09,1.44),IVORY)
	_top(Rect2(sink*16,30,32,10),sink,1.62,2,1.27,.96)
	_box(Vector3(sink+.55,1.18,1.69),Vector3(.075,.49,.08),STEEL)
	_box(Vector3(sink+.55,1.42,1.87),Vector3(.08,.08,.43),PAPER)
	var counter := 7 if east else 2
	_box(Vector3(counter+1,.48,4.54),Vector3(1.94,.96,.87),IVORY,Rect2(counter*16,79,32,8))
	_box(Vector3(counter+1,1,4.54),Vector3(2,.11,.97),PAPER)
	var x := 6 if east else 4
	_tv(x+.5,4.56,Vector2(x*16,62))
	_rug(4 if east else 1,5,6,4)

func _rug(x:int,z:int,width:int,depth:int) -> void:
	if upstairs:
		_top(Rect2(x*16+3,z*16+3,width*16-6,depth*16-6),x+.18,z+.18,width-.36,depth-.36,.018)
		return
	var p := Vector3(x+width*.5,.016,z+depth*.5)
	var color := Color("d67dab") if east else Color("648bbb")
	_box(p,Vector3(width-.4,.03,depth-.4),color)
	_box(p+Vector3.UP*.021,Vector3(width-.6,.015,depth-.6),color.lightened(.48))
	_box(p+Vector3.UP*.031,Vector3(width-.74,.014,depth-.74),color)

func _dining() -> void:
	var x := 7 if east else 4
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for dx in [-.68,.68]:
		for dz in [-.73,.73]:
			_box(Vector3(x+dx,.43,7+dz),Vector3(.15,.78,.15),WOOD)
	_box(Vector3(x,.87,7),Vector3(1.77,.16,1.8),OAK)
	_top(Rect2((x-1)*16+2,96,28,27),x-.88,6.1,1.76,1.8,.96)
	occluders[_finish()]=Rect2(x-1,5.31,2,.69)
	for side in [-1,1]:
		for z in [6.5,7.5]:
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			var pos := Vector3(x+side*1.5,.42,z)
			for dx in [-.28,.28]:
				for dz in [-.25,.25]:
					_box(pos+Vector3(dx,-.21,dz),Vector3(.1,.42,.1),WOOD)
			_box(pos,Vector3(.77,.14,.7),TRIM)
			_box(pos+Vector3.UP*.105,Vector3(.68,.11,.61),Color("a3df6a"))
			_box(pos+Vector3(side*.37,.29,0),Vector3(.1,.57,.66),LEAF)
			_finish()

func _bedroom() -> void:
	_rug(1 if east else 4,3,4,4)
	var desk := 7 if east else 0
	var pc := 8 if east else 0
	var bed := 7.5 if east else 1.5
	var stool := Vector3(pc+.5,.42,2.53)
	for dx in [-.22,.22]:
		for dz in [-.2,.2]: _box(stool+Vector3(dx,-.21,dz),Vector3(.09,.42,.09),WOOD)
	_box(stool,Vector3(.66,.15,.56),Color("a078ac") if east else OAK)
	for dx in [.14,1.86]:
		_box(Vector3(desk+dx,.41,1.6),Vector3(.15,.82,.84),WOOD)
	_box(Vector3(desk+1,.84,1.6),Vector3(1.98,.12,1.04),OAK)
	_box(Vector3(pc+.5,1.43,1.53),Vector3(.87,1.06,.79),PAPER,Rect2(pc*16+1,9,14,22))
	_box(Vector3(2*desk+1.5-pc,1.01,1.69),Vector3(.78,.2,.52),PAPER,Rect2((2*desk+1-pc)*16,21,16,11))
	var clock := 3 if east else 5
	var picture := 6 if east else 2
	_box(Vector3(clock+.5,2,1.05),Vector3(.79,.79,.12),IVORY,Rect2(clock*16+2,8,13,13))
	_box(Vector3(picture+.5,1.88,1.06),Vector3(.96,.61,.14),WOOD,Rect2(picture*16,10,15,10))
	_tv(4.5,1.63,Vector2(64,13))
	var console_x := 5 if east else 3
	_box(Vector3(console_x+.5,.32,1.78),Vector3(.69,.64,.53),STEEL,Rect2(console_x*16+3,24,11,13))
	_box(Vector3(bed,.32,5.03),Vector3(1.42,.6,1.91),TRIM)
	_box(Vector3(bed,.68,5.03),Vector3(1.38,.24,1.88),PAPER)
	_box(Vector3(bed,.54,4.04),Vector3(1.46,1.08,.15),WOOD)
	_box(Vector3(bed,.89,4.41),Vector3(1.02,.19,.47),PAPER)
	_finish()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(Vector3(bed,.715,5.31),Vector3(1.44,.44,1.33),Color("aea8d7"))
	_top(Rect2((bed-1.5)*16+13,71,22,18),bed-.71,4.65,1.42,1.31,.945)
	_box(Vector3(bed,.966,4.72),Vector3(1.44,.075,.14),Color("be95de") if east else Color("ffbc61"))

var seats := {}
var bed_cell := Vector2i(-1,-1)
var duvet: MeshInstance3D
var resting := false
var released := false

func _register_furniture() -> void:
	if upstairs:
		bed_cell=Vector2i(7 if east else 1,5)
		seats[Vector2i(8 if east else 0,2)] = Vector2i.UP
	else:
		var x := 7 if east else 4
		for y in [6,7]:
			seats[Vector2i(x-2,y)]=Vector2i.RIGHT
			seats[Vector2i(x+1,y)]=Vector2i.LEFT
	var player: GridActor = get_parent().player
	player.move_finished.connect(_arrive)
	player.move_started.connect(_leave)
	_arrive(player.cell,player.cell)

func _arrive(_from:Vector2i,to:Vector2i) -> void:
	if seats.has(to):
		resting=true
		released=false
		get_parent().player.set_facing(seats[to])
	elif upstairs and to==bed_cell+Vector2i.UP:
		try_rest(to)

func _leave(_from:Vector2i,_to:Vector2i,_jump:bool) -> void:
	resting=false

func try_rest(cell:Vector2i) -> bool:
	if not upstairs or cell not in [bed_cell,bed_cell+Vector2i.UP]: return false
	get_parent().player.set_facing(Vector2i.DOWN)
	resting=true
	released=false
	return true

func hold_pose(direction:Vector2i) -> bool:
	if not resting: return false
	if direction==Vector2i.ZERO: released=true
	if not released or direction==Vector2i.ZERO: return true
	var player:GridActor = get_parent().player
	resting=false
	return not player.can_enter(player.cell,player.cell+direction)

func _process(delta:float) -> void:
	var player: GridActor = get_parent().player
	if player==null: return
	var asleep := upstairs and resting and not seats.has(player.cell)
	if duvet: duvet.position.y=.218 if asleep else 0.0
	for actor in actors:
		var seated:bool = seats.has(actor.cell) and not actor.is_moving and (actor!=player or resting)
		actors[actor].pose = 2 if actor==player and asleep else (1 if seated else 0)
		if seated and actor.facing!=seats[actor.cell]: actor.set_facing(seats[actor.cell])
	super(delta)
	for actor in actors:
		if upstairs and actor.cell==Vector2i(1 if east else 7,1):
			actors[actor].position.y=.23
		if actor!=player and actor.cell==player.cell:
			actors[actor].visible=false
		if seats.has(actor.cell) and not actor.is_moving and not upstairs:
			actors[actor].position.z+=-.16 if actor.cell.y==6 else .09
		if actor!=player and not upstairs and actor.cell.y==5:
			actors[actor].position.z+=.27
	if asleep and actors.has(player):
		actors[player].position.x=bed_cell.x+.5

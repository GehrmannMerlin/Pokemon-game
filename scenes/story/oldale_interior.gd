extends "res://scenes/story/interior_base.gd"
## The five Oldale rooms use the same grid, actors, encounters and warp cells
## as DataMap. Only their presentation changes here. One cell is 16 source px.

# Solid faces use the ramps from these rooms' imported metatiles. Detailed
# faces (windows, doors, screens, trim, floors) sample the live map composite.
const BLUE_GRAY := Color("52526a")
const GRAPE := Color("aca4bd")
const PEARL := Color("ded5e6")
const AQUA := Color("8bd5de")
const GLASS := Color("8bb4ac")
const MINT := Color("c5decd")
const PEACH := Color("f6b473")
const TANGERINE := Color("de7b31")
const LEMON := Color("ffffc5")
const LILAC := Color("b4acde")
const GRAIN := Color("ac8b39")
const PINE := Color("d5cd62")
const BEECH := Color("947329")
const LACQUER := Color("fff683")
const APRICOT := Color("f68b62")
const CERAMIC := Color("d5d5b4")
const SAGE := Color("629c8b")
const SOLID := Rect2(221,1,1,1)

var w: int
var rows: int
var clinic: bool
var shop: bool
var upper: bool
var seats: Dictionary = {}

func _prepare_art() -> void:
	w = int(town.map_data.width)
	rows = int(town.map_data.height)
	shop = town.map_id in [&"mart", &"petalburg_mart"]
	upper = town.map_id in [&"oldale_center_2f", &"petalburg_center_2f"]
	clinic = upper or town.map_id in [&"center", &"petalburg_center"]
	_map_pixels(w,rows)
	# White swatch expected by InteriorBase._box. In the 14-wide rooms
	# this overlaps only the unused black corner above the wall cornice.
	art.fill_rect(Rect2i(220,0,4,4),Color.WHITE)

func _position_camera(focus: Vector2) -> void:
	var center := Vector3(w*.5,0,rows*.5+(-.21 if w==10 else .04))
	center.x += (focus.x-w*.5)*.035
	center.z += (focus.y-rows*.5)*.045
	camera.position = center + camera.basis.z * (25.45 if clinic else 20.43 if w==10 else 20.75)

func _build_environment() -> void:
	_setup_lighting()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_shell()
	_group("Shell")
	if shop:
		_mart()
	elif clinic:
		_center()
	else:
		_house()

func _setup_lighting() -> void:
	camera.rotation_degrees.x = -48
	camera.environment.background_color = Color("242033")
	camera.environment.ambient_light_color = Color.WHITE
	camera.environment.ambient_light_energy = .831
	material.albedo_color = Color.WHITE
	for light in world.get_children():
		if light is DirectionalLight3D:
			light.rotation_degrees = Vector3(-47,-42,0) if light.shadow_enabled else Vector3(-28,37,0)
			light.light_color = Color.WHITE
			light.light_energy = .031 if light.shadow_enabled else .009
			light.directional_shadow_max_distance = 32

# One joined mesh per group, split only where furniture needs to fade
# independently as the player walks behind it.
func _group(label: String, behind := Rect2()) -> void:
	var model := _finish()
	model.name = label
	if behind.has_area():
		occluders[model] = behind
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func _top(region: Rect2, x: float, z: float, width: float, depth: float, h: float) -> void:
	_strip(region.grow(-.08),x,width,Vector2(h,z),Vector2(h,z+depth))

func _shell() -> void:
	var panel := PEACH if clinic else (Color("d5ded5") if shop else CERAMIC)
	var trim := TANGERINE if clinic else (AQUA if shop else SAGE)
	var edge := BLUE_GRAY if clinic or shop else BEECH
	var sample := Vector2(3,7) if clinic else (Vector2(4,4) if shop else Vector2(8,4))
	if town.map_id == &"petalburg_house_2":
		sample = Vector2(4,4) # Clear floor, not the table at (8,4).
	if upper:
		# Leave an opening under the actual downward treads, not a flat decal.
		_box(Vector3(w*.5,-.185,3.305),Vector3(w+.43,.34,4.99),edge)
		_box(Vector3(w*.5,-.185,8.69),Vector3(w+.43,.34,3.0),edge)
		_box(Vector3(8.1,-.185,6.5),Vector3(12.2,.34,1.4),edge)
	else:
		_box(Vector3(w*.5,-.185,(rows+1)*.5),Vector3(w+.43,.34,rows-.61),edge)
	# Clear all baked furniture and shadow tiles. Keep the source floor
	# emblems and exact two-cell exit mat, with no fictitious exit upstairs.
	for z in range(1,rows):
		for x in w:
			if upper and z == 6 and x < 2: continue
			var uv := sample
			if clinic and z >= 5:
				if not upper and x in range(5,9) and z <= 7: uv = Vector2(x,z)
				if upper and (x in range(4,7) or x in [9,10]) and z <= 6: uv = Vector2(x,z)
			_top(Rect2(uv*16,Vector2(16,16)),x,z,1,1,0)
	_box(Vector3(w*.5,1.39,.77),Vector3(w+.4,2.78,.45),panel)
	_box(Vector3(w*.5,.21,1.015),Vector3(w,.42,.1),trim)
	_box(Vector3(w*.5,.47,1.021),Vector3(w,.08,.11),Color("ffa47b") if shop else panel.darkened(.14))
	_box(Vector3(w*.5,2.58,1.01),Vector3(w,.24,.1),trim if shop or clinic else panel)
	_box(Vector3(w*.5,2.8,.79),Vector3(w+.5,.16,.59),Color.WHITE)
	if clinic:
		for x in range(1,w):
			_box(Vector3(x,1.49,1.003),Vector3(.05,1.95,.03),TANGERINE)
	# Taper down to a low cutaway on the three camera-facing edges.
	for x in [-.1,w+.1]:
		_box(Vector3(x,1.35,1.04),Vector3(.23,2.7,.24),trim)
		for i in 3:
			var h := 2.55-i*.69
			_box(Vector3(x,h*.5,1.38+i*.36),Vector3(.22,h,.37),panel)
			_box(Vector3(x,h,1.38+i*.36),Vector3(.25,.1,.38),trim)
		_box(Vector3(x,.24,(rows+2.28)*.5),Vector3(.22,.48,rows-2.28),panel)
		_box(Vector3(x,.49,(rows+2.28)*.5),Vector3(.25,.1,rows-2.28),trim)
	if not upper:
		var exit_x := 6 if clinic else 3
		_top(Rect2(16*exit_x,16*(rows-1),32,16),exit_x,rows-1,2,1,.012)
		_box(Vector3(exit_x+1,-.07,rows+.1),Vector3(2,.15,.24),trim)
		_box(Vector3(exit_x*.5,.045,rows+.06),Vector3(exit_x,.12,.12),trim)
		_box(Vector3((exit_x+2+w)*.5,.045,rows+.06),Vector3(w-exit_x-2,.12,.12),trim)
	else:
		_box(Vector3(w*.5,.045,rows+.06),Vector3(w,.12,.12),trim)

# Chamfered counter edges, cushions, planters and trays. Keep the same
# hand-picked solid palette as the square frames, with darker side facets.
func _bevel(p: Vector3, size: Vector3, color: Color, radius: float) -> void:
	var x := size.x*.5
	var z := size.z*.5
	var r := minf(radius,minf(x,z)*.97)
	var base := p - Vector3.UP*size.y*.5
	var h := Vector3.UP*size.y
	var rim := [
		base+Vector3(-x+r,0,-z), base+Vector3(x-r,0,-z),
		base+Vector3(x,0,-z+r), base+Vector3(x,0,z-r),
		base+Vector3(x-r,0,z), base+Vector3(-x+r,0,z),
		base+Vector3(-x,0,z-r), base+Vector3(-x,0,-z+r),
	]
	for i in 8:
		var a: Vector3 = rim[i]
		var b: Vector3 = rim[(i+1)%8]
		_patch(SOLID,b+h,a+h,a,b,color.darkened(.08+.13*absf(sin(i*PI*.25))))
		if i%2 == 0:
			var c: Vector3 = rim[(i+2)%8]
			_patch(SOLID,base+h,a+h,b+h,c+h,color)
			_patch(SOLID,base,c,b,a,color.darkened(.35))

func _plant(x: float, z: float) -> void:
	var home := not shop and not clinic
	var clay := Color("bdbda4") if home else Color("9494a4")
	_bevel(Vector3(x,.23,z),Vector3(.55,.46,.55),clay,.15)
	_bevel(Vector3(x,.47,z),Vector3(.66,.14,.66),Color.WHITE,.19)
	_bevel(Vector3(x,.545,z),Vector3(.52,.04,.52),BLUE_GRAY,.13)
	_box(Vector3(x,.83,z),Vector3(.14,.67,.14),Color("bd9431"))
	var green := Color("a4cd6a") if home else Color("9cc54a")
	var lime := Color("c5ffac") if home else Color("c5ee94")
	for layer in 2:
		for i in 5:
			var a := TAU*i/5.0 + layer*.64
			var v := Vector3(cos(a),0,sin(a))
			var side := Vector3(-v.z,0,v.x)
			var stem := Vector3(x,1.02+layer*.13,z)
			var fold := stem+v*(.26-layer*.075)+Vector3.UP*(.28+layer*.11)
			var point := stem+v*(.51-layer*.16)+Vector3.UP*(.01+layer*.26)
			for sign_x in [-1,1]:
				var edge: Vector3 = fold+side*.18*sign_x-Vector3.UP*.11
				_patch(SOLID,stem,fold,point,edge,green if sign_x < 0 else lime)
				_patch(SOLID,stem,edge,point,stem+v*.23,Color("6a8b31"))
	_bevel(Vector3(x,1.38,z),Vector3(.28,.34,.28),lime,.1)
	_group("Planter",Rect2(x-.53,z-1.75,1.06,1.55))

func _house() -> void:
	var first: bool = town.map_id in [&"oldale_house_1", &"petalburg_house_1", &"verdanturf_house", &"mauville_house_2"]
	# Glass-front hutch, divided panes, brass handles and matching window.
	_box(Vector3(1,.96,1.52),Vector3(1.92,1.92,.9),GRAIN,Rect2(1,20,30,20))
	_box(Vector3(1,1.96,1.53),Vector3(2,.15,.96),LACQUER)
	_box(Vector3(1,1.83,2),Vector3(1.94,.08,.07),Color("cd6a31"))
	_box(Vector3(1,1.21,2),Vector3(.055,.97,.07),BEECH)
	for x in [.79,1.21]:
		_box(Vector3(x,.35,2.02),Vector3(.06,.22,.08),PINE)
	_box(Vector3(5.5,1.61,1.085),Vector3(.98,1.34,.16),BLUE_GRAY,Rect2(80,8,16,16))
	_box(Vector3(5.5,.94,1.2),Vector3(1.06,.1,.31),Color.WHITE)
	_group("Cupboard")
	if first:
		_box(Vector3(2.78,.9,1.49),Vector3(1.33,1.8,.79),BEECH,Rect2(33,18,22,21))
		_box(Vector3(2.78,1.81,1.51),Vector3(1.41,.12,.87),PINE)
		for h in [.38,.88,1.36]:
			_box(Vector3(2.78,h,1.91),Vector3(1.26,.065,.11),GRAIN)
		# The rug has a double stitched edge. Do not bake the table or
		# orange seats into its middle when lifting them off the floor.
		_bevel(Vector3(4.5,.006,5),Vector3(6.72,.012,3.73),Color("ffcd8b"),.32)
		for row in [3,6]:
			_top(Rect2(16,16*row,112,16),1,row,7,1,.018)
		for col in [1,7]:
			_top(Rect2(16*col,64,16,32),col,4,1,2,.018)
		_top(Rect2(80,64,16,32),2,4,5,2,.018)
		_group("Bookshelf")
		_plant(8.5,2.5)
		_plant(9.5,2.5)
	else:
		_kitchen()
		_plant(.5,7.5)
	_plant(w-.5,rows-.5)
	_dining(3 if first else 6,first)

func _kitchen() -> void:
	# Screen and low stand against the west wall.
	_box(Vector3(2.5,.29,1.58),Vector3(.96,.58,.79),GLASS,Rect2(32,31,16,9))
	_bevel(Vector3(2.5,1.11,1.55),Vector3(.95,1.09,.83),Color("62627b"),.13)
	_box(Vector3(2.5,1.08,1.974),Vector3(.84,.81,.04),BLUE_GRAY,Rect2(33,20,14,11))
	_box(Vector3(7.5,.46,1.55),Vector3(.93,.92,.9),GRAIN,Rect2(112,25,16,14))
	_box(Vector3(7.5,.98,1.56),Vector3(.98,.12,.94),PINE)
	_box(Vector3(9,.44,1.54),Vector3(1.95,.88,.91),GRAIN,Rect2(128,32,32,7))
	_box(Vector3(9,.94,1.54),Vector3(2,.14,.96),CERAMIC)
	_bevel(Vector3(8.61,1.025,1.59),Vector3(.96,.04,.65),BLUE_GRAY,.085)
	_bevel(Vector3(8.61,1.05,1.59),Vector3(.83,.025,.54),Color("bdbda4"),.08)
	_box(Vector3(8.61,1.29,1.19),Vector3(.08,.58,.08),STEEL)
	_box(Vector3(8.61,1.55,1.35),Vector3(.09,.08,.35),Color.WHITE)
	_box(Vector3(8.61,1.48,1.5),Vector3(.09,.17,.09),STEEL)
	for i in 3:
		_bevel(Vector3(9.49,1.04+i*.057,1.6),Vector3(.43,.052,.43),Color.WHITE if i!=1 else STEEL,.15)
	_box(Vector3(10.5,1.1,1.54),Vector3(.94,2.2,.91),CERAMIC,Rect2(160,18,16,21))
	_box(Vector3(10.5,2.2,1.55),Vector3(.98,.08,.95),Color.WHITE)
	for h in [.68,1.68]:
		_box(Vector3(10.19,h,2.01),Vector3(.07,.33,.11),Color("7b7b83"))
	_group("Kitchen")

func _dining_table(x: float, tea: bool) -> void:
	for dx in [-.74,.74]:
		for dz in [-.73,.73]:
			_box(Vector3(x+dx,.42,5+dz),Vector3(.16,.84,.16),BEECH)
	_box(Vector3(x,.76,5),Vector3(1.63,.21,1.61),BEECH)
	_box(Vector3(x,.91,5),Vector3(1.76,.15,1.77),GRAIN)
	# The second map has a clean tabletop without the mug; sample its own
	# inlay. The first uses the plain half twice and a real raised teacup.
	var left := (x-1)*16+2
	_top(Rect2(left,64,14,23),x-.88,4.115,.88,1.77,.99)
	_top(Rect2(left+14,64,-14 if tea else 14,23),x,4.115,.88,1.77,.99)
	if tea:
		_bevel(Vector3(x+.32,1.13,5),Vector3(.34,.28,.34),Color.WHITE,.11)
		_bevel(Vector3(x+.32,1.27,5),Vector3(.25,.02,.25),BLUE_GRAY,.08)
		_box(Vector3(x+.54,1.14,5),Vector3(.15,.13,.08),Color.WHITE)
	_group("Dining",Rect2(x-.94,3.26,1.88,.72))

func _dining_chair(x: int, row: int, side: int) -> void:
	var pos := Vector3(x+.5,.41,row+.5)
	seats[Vector2i(x,row)] = true
	for dx in [-.24,.24]:
		for dz in [-.24,.24]:
			_box(pos+Vector3(dx,-.2,dz),Vector3(.09,.4,.09),BEECH)
	_bevel(pos,Vector3(.72,.14,.71),Color("cd6239"),.11)
	_bevel(pos+Vector3.UP*.11,Vector3(.67,.11,.65),APRICOT,.15)
	_box(pos+Vector3(.32*side,.39,0),Vector3(.11,.65,.65),APRICOT)
	_box(pos+Vector3(.32*side,.73,0),Vector3(.13,.07,.7),Color("ffcd8b"))

func _dining(x: float, tea: bool) -> void:
	_dining_table(x,tea)
	for side in ([1] if tea else [-1,1]):
		for row in [4,5]:
			_dining_chair(floori(x+side*1.5),row,side)
	_group("DiningChairs")

func _sync_terrain(focus: Vector2) -> void:
	# Do not change GridActor input, facing, walkability or NPC movement.
	# The same pose logic is used for a visitor and the seated residents.
	for actor in actors:
		actors[actor].pose = 1 if not actor.is_moving and seats.has(actor.cell) else 0
	super(focus)
	for actor in actors:
		if actors[actor].pose == 1:
			actors[actor].position.z -= .16

func _center() -> void:
	_escalator()
	if upper:
		_link_floor()
	else:
		_reception()

func _escalator() -> void:
	# Westbound stair at (1,6): up on 1F, recessed below the landing on
	# 2F. The opening between handrails remains centered on the warp.
	var rise := -.45 if upper else 1.07
	for i in 10:
		var h := rise*(9-i)/9.0+.025
		var x := .10+i*.2
		_box(Vector3(x,h*.5-.22,6.5),Vector3(.2,h+.44,1.23),BLUE_GRAY)
		_box(Vector3(x,h,6.5),Vector3(.193,.04,1.2),Color("9494a4"))
		_box(Vector3(x+.065,h+.025,6.5),Vector3(.05,.014,1.16),BLUE_GRAY)
	for z in [5.94,7.06]:
		var left := Vector3(0,.58+rise,z)
		var right := Vector3(2,.58,z)
		var depth := Vector3.BACK*.07
		_patch(SOLID,left+depth,right+depth,Vector3(2,-.06,z+.07),Vector3(0,-.06,z+.07),GLASS)
		_patch(SOLID,left-depth,right-depth,Vector3(2,-.06,z-.07),Vector3(0,-.06,z-.07),MINT)
		_patch(SOLID,left-depth,right-depth,right+depth,left+depth,MINT)
		_patch(SOLID,right+depth,right-depth,Vector3(2,-.06,z-.07),Vector3(2,-.06,z+.07),GLASS)
		_patch(SOLID,left+depth,right+depth,right+depth-Vector3.UP*.07,left+depth-Vector3.UP*.07,Color("c55a29"))
		_box(Vector3(1.95,.24,z),Vector3(.12,.5,.15),BLUE_GRAY)
	_group("Escalator")

func _counter(x: float, z: float, width: float, depth: float) -> void:
	_bevel(Vector3(x,.08,z),Vector3(width-.10,.16,depth-.11),BLUE_GRAY,.09)
	_bevel(Vector3(x,.42,z),Vector3(width-.06,.56,depth-.05),LILAC,.09)
	_bevel(Vector3(x,.72,z),Vector3(width-.02,.13,depth-.03),BLUE_GRAY,.09)
	_bevel(Vector3(x,.82,z),Vector3(width,.09,depth),Color("de9c62"),.1)
	_bevel(Vector3(x,.93,z),Vector3(width,.16,depth),LEMON,.12)

func _pc(x: float, z: float, src: Vector2) -> void:
	_box(Vector3(x,.32,z),Vector3(.9,.64,.72),GRAPE,Rect2(src+Vector2(0,21),Vector2(16,10)))
	_box(Vector3(x,.78,z),Vector3(.97,.28,.89),PEARL,Rect2(src+Vector2(0,17),Vector2(16,5)))
	_bevel(Vector3(x,1.43,z-.09),Vector3(.92,1.03,.64),Color("cdcdc5"),.1)
	_box(Vector3(x,1.42,z+.235),Vector3(.9,.88,.06),BLUE_GRAY,Rect2(src+Vector2(1,6),Vector2(14,12)))
	_top(Rect2(src.x+1,src.y+18,14,3),x-.4,z+.25,.8,.17,.93)

func _stool(x: int, z: int, yellow: bool) -> void:
	var p := Vector3(x+.5,0,z+.5)
	var cushion := Color("ffde41") if yellow else Color("ffac7b")
	_bevel(p+Vector3.UP*.12,Vector3(.67,.24,.66),BLUE_GRAY,.15)
	_bevel(p+Vector3.UP*.29,Vector3(.8,.13,.79),Color("c5a418") if yellow else Color("d57362"),.16)
	_bevel(p+Vector3.UP*.42,Vector3(.83,.16,.82),cushion,.18)
	_bevel(p+Vector3(-.13,.505,-.11),Vector3(.2,.015,.19),Color("ffee9c") if yellow else Color("ffd5ac"),.08)
	seats[Vector2i(x,z)] = true

func _reception() -> void:
	_counter(7,3.53,5.83,.9)
	for x in [4.56,9.44]:
		_counter(x,2.31,.96,1.64)
		_bevel(Vector3(x,1.09,3.38),Vector3(.67,.16,.64),BLUE_GRAY,.21)
		_bevel(Vector3(x,1.2,3.38),Vector3(.61,.12,.59),Color("c55a29"),.2)
		_bevel(Vector3(x,1.34,3.38),Vector3(.57,.19,.55),Color("ff6231"),.2)
		_bevel(Vector3(x,1.46,3.38),Vector3(.41,.08,.4),Color("f66a4a"),.13)
		_bevel(Vector3(x+.09,1.51,3.38),Vector3(.15,.025,.14),Color.WHITE,.04)
	_strip(Rect2(80,57,64,6),5,4,Vector2(.79,3.987),Vector2(.12,3.987))
	_top(Rect2(112,46,16,7),7,3.29,1,.43,1.018)
	_group("Reception")
	# Recessed healing bay, side columns, raised control lights and monitor.
	_box(Vector3(6,.62,2.18),Vector3(1.83,1.24,1.33),BLUE_GRAY)
	_box(Vector3(6,1.72,1.66),Vector3(1.83,1.04,.35),GRAPE,Rect2(81,18,30,13))
	_box(Vector3(6,2.27,1.69),Vector3(1.9,.15,.52),Color.WHITE)
	for dx in [-.77,.77]:
		_bevel(Vector3(6+dx,1.44,2.23),Vector3(.34,.63,1.28),Color.WHITE,.09)
		_box(Vector3(6+dx,1.78,2.22),Vector3(.16,.07,.55),PEACH)
	for x in [5.6,6,6.4]:
		for z in [2.09,2.53]:
			_bevel(Vector3(x,1.26,z),Vector3(.32,.095,.31),Color("9494a4"),.11)
			_bevel(Vector3(x,1.31,z),Vector3(.21,.025,.2),Color("62627b"),.07)
	_box(Vector3(7.74,2.03,1.22),Vector3(1.38,1.0,.27),BLUE_GRAY,Rect2(113,8,22,15))
	_box(Vector3(8.52,.54,2.5),Vector3(.86,1.08,.94),GRAPE)
	_box(Vector3(8.58,1.39,2.44),Vector3(.63,.66,.76),PEARL,Rect2(133,33,10,8))
	_top(Rect2(133,25,10,8),8.27,2.06,.62,.76,1.73)
	_group("HealingMachine")
	_pc(10.5,1.55,Vector2(160,8))
	_box(Vector3(12,1.78,1.12),Vector3(1.72,1.1,.12),GRAPE,Rect2(179,9,26,14))
	_box(Vector3(3,.74,1.52),Vector3(1.93,1.48,.83),GRAPE,Rect2(32,24,32,16))
	for h in [.1,.72,1.46]:
		_box(Vector3(3,h,1.55),Vector3(1.97,.085,.9),PEARL)
	_stool(1,3,false)
	_stool(2,3,true)
	_stool(10,6,true)
	_stool(10,7,false)
	_stool(11,8,false)
	_stool(12,8,true)
	_group("WaitingArea")
	_plant(1.5,1.58)
	for dx in [-.68,.68]:
		for dz in [-.66,.66]:
			_box(Vector3(12+dx,.4,7+dz),Vector3(.16,.8,.16),BLUE_GRAY)
	_bevel(Vector3(12,.79,7),Vector3(1.78,.17,1.8),GRAPE,.23)
	_bevel(Vector3(12,.89,7),Vector3(1.74,.08,1.76),MINT,.21)
	_top(Rect2(179,98,26,24),11.2,6.21,1.6,1.58,.939)
	_group("WaitingTable",Rect2(11.06,5.26,1.88,.7))

func _link_floor() -> void:
	for x in [5.5,9.5]:
		_box(Vector3(x,1.09,1.11),Vector3(1.11,2.18,.16),BLUE_GRAY)
		_box(Vector3(x,1.01,1.21),Vector3(.88,2.02,.09),Color("83b4d5"))
		_box(Vector3(x,.18,1.27),Vector3(.88,.25,.08),Color.WHITE)
	_counter(1.53,3.5,3.05,.88)
	for x in [4.5,8.5]:
		_counter(x,3.5,.97,.88)
		_bevel(Vector3(x+1,.39,3.5),Vector3(.98,.77,.84),GRAPE,.06)
		_box(Vector3(x+1,.83,3.5),Vector3(.99,.11,.83),Color.WHITE)
		_counter(x+2.5,3.5,1.98,.88)
	for x in [3.5,8.5,12.5]:
		_bevel(Vector3(x,1.03,2.19),Vector3(.84,2.06,1.87),TANGERINE,.12)
		_bevel(Vector3(x,1.11,2.22),Vector3(.7,2.08,1.9),Color.WHITE,.11)
		_bevel(Vector3(x,2.17,2.22),Vector3(.78,.12,1.96),PEACH,.11)
		_bevel(Vector3(x,2.23,2.22),Vector3(.62,.04,1.8),Color.WHITE,.1)
	_group("LinkDesks")
	_pc(3.5,3.53,Vector2(48,40))
	for x in [8.5,12.5]:
		_bevel(Vector3(x,.12,4.39),Vector3(.75,.24,.68),BLUE_GRAY,.1)
		_box(Vector3(x,.54,4.34),Vector3(.48,.91,.52),Color("949494"))
		_box(Vector3(x,1.29,4.27),Vector3(.98,.87,.46),BLUE_GRAY,Rect2(128,56,16,15))
		_box(Vector3(x,1.75,4.27),Vector3(.96,.07,.48),Color.WHITE)
	_group("LinkTerminals")
	for x in [3,7,8,11,12]:
		_stool(x,9,x in [3,7,12])
	_group("Seats")
	for x in [5.5,6.5,9.5,10.5]:
		_plant(x,9.5)

func _mart() -> void:
	# Glass L-counter wraps exactly the blocked edges of the cashier's bay.
	_box(Vector3(1,.46,4.5),Vector3(1.97,.91,.92),GLASS,Rect2(0,71,32,8))
	_box(Vector3(2.5,.46,3.5),Vector3(.93,.91,2.98),GLASS,Rect2(32,71,16,8))
	_box(Vector3(1,.94,4.5),Vector3(2,.11,.97),AQUA)
	_box(Vector3(2.5,.94,3.5),Vector3(1,.11,2.99),AQUA)
	_top(Rect2(0,61,32,10),0,4.015,2,.97,1.003)
	_top(Rect2(32,39,16,32),2,2.98,1,2.01,1.003)
	_box(Vector3(.55,1.048,4.48),Vector3(.5,.09,.71),PEARL)
	_top(Rect2(5,62,8,9),.30,4.125,.50,.71,1.099)
	_bevel(Vector3(2.53,1.16,2.57),Vector3(.89,.31,.75),BLUE_GRAY,.09)
	_top(Rect2(33,26,14,12),2.09,2.2,.88,.74,1.32)
	_box(Vector3(2.74,1.49,2.4),Vector3(.44,.45,.52),GRAPE,Rect2(40,24,7,9))
	_box(Vector3(2.64,1.71,2.39),Vector3(.53,.06,.56),Color.WHITE)
	_bevel(Vector3(2.5,1.03,3.71),Vector3(.39,.05,.44),Color("fff639"),.04)
	_box(Vector3(1.5,2.06,1.13),Vector3(.63,.72,.13),GRAPE,Rect2(18,9,11,11))
	_group("Checkout")
	# Backlit cold cases use the original product/window artwork. Shelves
	# next to them have projecting, individually stocked rows.
	for x in [3,4,5]:
		_box(Vector3(x+.5,1.09,1.54),Vector3(.99,2.18,.95),BLUE_GRAY,Rect2(x*16,8,16,24))
		_box(Vector3(x+.5,2.19,1.55),Vector3(.96,.09,.97),AQUA)
		_box(Vector3(x+.87,1.02,2.037),Vector3(.046,.38,.066),MINT)
	for x in [6,7,8,9]:
		_box(Vector3(x+.5,.94,1.25),Vector3(.96,1.88,.34),BLUE_GRAY,Rect2(x*16,15,16,25))
		_box(Vector3(x+.5,.33,1.57),Vector3(.94,.65,.86),GRAPE,Rect2(x*16,29,16,11))
		for h in [.68,1.25,1.87]:
			_box(Vector3(x+.5,h,1.59),Vector3(1,.085,.89),Color.WHITE)
		for dx in [.06,.94]:
			_box(Vector3(x+dx,1.3,1.58),Vector3(.09,1.24,.82),GRAPE)
		for row in 2:
			for i in 3:
				_product(Vector3(x+.24+i*.26,.72+row*.57,1.78),(x*2+row*2+i)%6)
	_group("Stock")
	_plant(10.5,3.5)
	_aisle(6,2)
	_aisle(10,1)

const PRODUCTS := [Color("fff639"),Color("ff8362"),Color("8b7bff"),Color("8bcde6"),Color("b4de8b"),Color("ff6231")]

func _product(foot: Vector3, variant: int) -> void:
	var color: Color = PRODUCTS[variant]
	var h := .24+.035*(variant%3)
	_bevel(foot+Vector3.UP*h*.5,Vector3(.205,h,.205),color,.045)
	if variant in [0,1,2,5]:
		_box(foot+Vector3.UP*(h+.052),Vector3(.116,.108,.116),Color.WHITE)
	else:
		_box(foot+Vector3.UP*h,Vector3(.21,.055,.21),color.lightened(.23))
	_box(foot+Vector3.UP*.13,Vector3(.21,.065,.209),Color.WHITE)

func _aisle(left: int, count: int) -> void:
	# A double-sided island and the matching half rack by the east wall.
	# Stepped shelving exposes each colour row from the gameplay camera.
	for side in count:
		var x := left+.5+side
		_box(Vector3(x,.28,5.5),Vector3(.97,.56,2.95),GRAPE)
		var partition := x+(.4 if side == 0 else -.4)
		_box(Vector3(partition,.82,5.5),Vector3(.15,1.54,2.88),BLUE_GRAY)
		_box(Vector3(partition,1.6,5.5),Vector3(.16,.06,2.88),Color.WHITE)
		for row in 5:
			var z := 4.32+row*.527
			var h := 1.08-row*.1
			_box(Vector3(x,h*.5,z),Vector3(.91,h,.51),BLUE_GRAY)
			_box(Vector3(x,h,z),Vector3(.94,.073,.525),PEARL)
			for col in 2:
				_product(Vector3(x-.23+.32*col+.15*side,h+.04,z),[0,1,5,2,3][row])
		_box(Vector3(x,.52,6.88),Vector3(.98,1.04,.24),GRAPE)
		_box(Vector3(x,1.06,6.88),Vector3(.98,.1,.24),PEARL)
		for row in [4.04,5.08,6.14]:
			_box(Vector3(x,.68,row),Vector3(.94,1.02,.08),GRAPE)
			_box(Vector3(x,1.21,row),Vector3(.97,.07,.09),Color.WHITE)
	_group("Aisle" if count==2 else "WallRack",Rect2(left,2.58,count,1.42))

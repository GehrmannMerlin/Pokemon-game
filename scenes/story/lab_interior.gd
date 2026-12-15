extends "res://scenes/story/interior_base.gd"
## Cutaway laboratory. Pixel rectangles refer to the composed 208px DataMap.
func _prepare_art() -> void:
	_map_pixels(13)
	art.fill_rect(Rect2i(220,0,4,4),Color.WHITE)
	# Key only the background colours of the plant tile.
	var floor_colors := {}
	for y in 16:
		for x in 16: floor_colors[art.get_pixel(80+x,80+y)] = true
	for y in 18:
		for x in 16:
			var c := art.get_pixel(48+x,190+y)
			if not floor_colors.has(c) and (c.g>c.r*1.12 or c.r>c.g*1.2 or c.r<.39):
				art.set_pixel(224+x,y,c)

func _position_camera(focus:Vector2) -> void:
	var target := Vector3(6.5+(focus.x-6.5)*.09,0,7.15+(focus.y-7)*.055)
	camera.position = target+camera.basis.z*22.5

func _build_environment() -> void:
	camera.rotation_degrees.x = -49
	camera.environment.background_color = Color("212538")
	camera.environment.ambient_light_energy = .91
	for child in world.get_children():
		if child is DirectionalLight3D:
			child.rotation_degrees = Vector3(-58,-128,0)
			child.light_energy = .135
			child.directional_shadow_max_distance = 34
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_room()
	_shelf(0,2, false)
	for x in [3,6,8]: _desk(x,2,2,1)
	_monitor(4,1.54,Rect2(58,10,13,18))
	_case(3.37,1.55,.84)
	_books(7.53,1.55,.84,true)
	_books(8.55,1.55,.84,true)
	_books(9.52,1.55,.84,false)
	for pos in [Vector2(11,2),Vector2(12,2),Vector2(12,3),Vector2(0,10),Vector2(0,11)]:
		_books(pos.x+.5,pos.y+.54,0,false)
	for pos in [Vector2(0,3),Vector2(9,4),Vector2(10,4),Vector2(12,11)]:
		_carton(pos.x+.5,pos.y+.5,0,1.27 if pos.x>=10 else .76)
	for pos in [Vector2(2,2),Vector2(12,9),Vector2(3,12)]:
		_strip(Rect2(224,0,16,18),pos.x,1,Vector2(1.22,pos.y+.36),Vector2(0,pos.y+.91))

	for x in [1,11]:
		_desk(x,12,1,3)
		_monitor(x+.5,9.66,Rect2(18,145,12,19))
		_box(Vector3(x+.5,.97,11.4),Vector3(.34,.26,.34),PAPER)
		_box(Vector3(x+.5,1.11,11.4),Vector3(.24,.025,.24),INK)
		_box(Vector3(x+.71,.99,11.4),Vector3(.11,.13,.12),IVORY)
	_case(12.27,7.55,0)
	_case(12.73,7.55,0)
	_machine()
	_finish()
	for pos in [Vector2(4,3),Vector2(2,10),Vector2(10,10)]:
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		_seat(pos)
		occluders[_finish()] = Rect2(pos-Vector2(0,.32),Vector2(1,1.32))
	for x in [0,2]:
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		_shelf(x,8,true)
		occluders[_finish()] = Rect2(x-.2,4.1,2.4,1.9)

func _room() -> void:
	_box(Vector3(6.5,-.19,7),Vector3(13.4,.36,12.4),INK)
	for y in range(1,13):
		for x in 13:
			var tile := Rect2(80.12,80.12,15.76,15.76)
			if y==12 and x in [6,7]: tile.position = Vector2(x*16+.12,192.12)
			_strip(tile,x,1,Vector2(0,y),Vector2(0,y+1))
	_box(Vector3(6.5,1.45,.76),Vector3(13.4,2.9,.46),IVORY)
	_box(Vector3(6.5,2.92,.76),Vector3(13.42,.13,.53),PAPER)
	_box(Vector3(6.5,.18,1),Vector3(13,.36,.12),STEEL)
	_box(Vector3(6.5,2.57,1),Vector3(13,.11,.08),STEEL)
	for x in [-.1,13.1]:
		_box(Vector3(x,.32,7),Vector3(.2,.64,12),STEEL)
		_box(Vector3(x,.68,7),Vector3(.24,.08,12),IVORY)
	for x in [7,8]:
		_box(Vector3(x+.5,1.98,1.04),Vector3(.98,.57,.06),PAPER,Rect2(x*16,8,16,9))
	for x in [3.6,10.5]:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(x,2.38,1.65)
		lamp.light_color = Color("fff3d4")
		lamp.light_energy = .32
		lamp.omni_range = 3.4
		world.add_child(lamp)
		_box(Vector3(x,2.52,1.12),Vector3(1.7,.23,.2),INK)
		_box(Vector3(x,2.52,1.24),Vector3(1.57,.14,.06),PAPER)

func _shelf(x:int,z:int,loaded:bool) -> void:
	var p := Vector3(x+1,1,z-.65)
	_box(p,Vector3(1.98,2,1.3),STEEL,Rect2(0,19,32,21))
	_box(p+Vector3.UP,Vector3(2,.12,1.36),PAPER)
	for h in [.42,1.06,1.92]:
		_box(Vector3(x+1,h,z+.025),Vector3(1.96,.055,.09),INK)
	if loaded: _carton(x+1,z-.68,2.06,.7)

func _carton(x:float,z:float,y:float,h:float) -> void:
	var p := Vector3(x,y+h*.5,z)
	_box(p,Vector3(.91,h,.89),GOLD,Rect2(145,66,14,14))
	_box(p+Vector3.UP*(h*.5),Vector3(.92,.045,.9),Color("f4e384"))
	_box(p+Vector3.UP*(h*.5+.03),Vector3(.14,.02,.91),Color("b8953d"))

func _desk(x:int,z:int,w:int,depth:int) -> void:
	var p := Vector3(x+w*.5,.76,z-depth*.5)
	_box(p,Vector3(w-.06,.16,depth-.06),WOOD)
	_strip(Rect2(100,21,8,9),x+.04,w-.08,Vector2(.85,z-depth+.04),Vector2(.85,z-.04))
	for dx in [.15,w-.15]:
		for dz in [.15,depth-.15]:
			_box(Vector3(x+dx,.34,z-dz),Vector3(.15,.68,.15),WOOD)
	if w>1: _box(Vector3(x+1.57,.36,z-.46),Vector3(.72,.65,.8),WOOD,Rect2(69,32,10,7))

func _monitor(x:float,z:float,face:Rect2) -> void:
	_box(Vector3(x,.92,z),Vector3(.69,.15,.55),STEEL)
	_box(Vector3(x,1.38,z),Vector3(.78,.84,.62),PAPER,face)

func _case(x:float,z:float,y:float) -> void:
	_box(Vector3(x,y+.54,z),Vector3(.42,1.08,.73),IVORY,Rect2(50,11,8,18))

func _books(x:float,z:float,y:float,red:bool) -> void:
	for i in 3:
		var p := Vector3(x+.04*(i%2),y+.08+i*.16,z)
		_box(p,Vector3(.62,.15,.67),IVORY)
		_box(p+Vector3.UP*.07,Vector3(.65,.05,.68),Color("bd5147") if red or i==1 else Color("555caa"))

func _seat(pos:Vector2) -> void:
	var p := Vector3(pos.x+.5,.43,pos.y+.5)
	for dx in [-.27,.27]:
		for dz in [-.24,.24]: _box(p+Vector3(dx,-.22,dz),Vector3(.09,.44,.09),INK)
	_box(p,Vector3(.76,.15,.72),INK)
	_box(p+Vector3.UP*.1,Vector3(.69,.13,.66),LEAF)
	var side := 0 if pos.x==2 else (1 if pos.x==4 else -1)
	_box(p+Vector3(.34*side,.37,-.32 if side==0 else 0),Vector3(.7,.59,.13) if side==0 else Vector3(.13,.59,.7),LEAF)

func _machine() -> void:
	var center := Vector3(11,0,7)
	var rings := [Vector2(.95,0),Vector2(1,.18),Vector2(1,.60),Vector2(.97,.68),Vector2(.78,.69),Vector2(.65,1.12),Vector2(.62,1.22),Vector2(.49,1.49),Vector2(.26,1.6),Vector2(0,1.61)]
	var colors := [INK,STEEL,IVORY,PAPER,STEEL,INK,Color("a53938"),Color("d84e3b"),Color("f27259")]
	for i in 8:
		var a := Vector3.BACK.rotated(Vector3.UP,(i-.5)*PI/4)
		var b := Vector3.BACK.rotated(Vector3.UP,(i+.5)*PI/4)
		for j in colors.size():
			var lo:Vector2 = rings[j]
			var hi:Vector2 = rings[j+1]
			var l := center+Vector3.UP*lo.y
			var h := center+Vector3.UP*hi.y
			_patch(Rect2(221,1,1,1),h+a*hi.x,h+b*hi.x,l+b*lo.x,l+a*lo.x,colors[j])
	_box(center+Vector3(0,.38,.94),Vector3(.83,.38,.09),INK,Rect2(169,118,14,7))
	_box(center+Vector3(-.12,1.61,0),Vector3(.24,.03,.14),PAPER)

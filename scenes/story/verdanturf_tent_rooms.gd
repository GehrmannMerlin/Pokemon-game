extends "res://scenes/story/verdanturf_rooms.gd"
## Debug-only backstage views. The original scripts choreograph both rooms;
## no fake story entry, combat, reward or extra player clone is spawned.
const GrassView := preload("res://scenes/story/route_01.gd")
const CORRIDOR := &"verdanturf_battle_tent_corridor"
const COURT := Rect2(3,3,8,5)
const RIM := Color("de4a20")
const LIT_RIM := Color("ff6231")
const SEAM := Color("cdbdc5")
const FLOOR_BLUE := Color("73bdf6")
const MAT_HEIGHT := .095
var narrow := false

func _prepare_art() -> void:
	super()
	narrow = town.map_id == CORRIDOR
	if narrow:
		# Both doors use the same six metatiles. Supply the existing lobby
		# model's UVs from this map, in the blank margin of its own atlas.
		art.blit_rect(art.get_region(Rect2i(16,0,48,32)),Rect2i(0,0,48,32),Vector2i(80,0))
		# The mesh already has raised handles. Remove the painted copy from
		# this private UV patch only, retaining both original panes.
		for y in range(18,22):
			for x in range(94,114):
				art.set_pixel(x,y,art.get_pixel(x,23))
	else:
		# Keep the Route 101 eight-leaf mesh, but not the olive field palette.
		# Dark edge, rib and glint are from the actual grass at (0,2).
		var inks := [art.get_pixel(4,33),Color("398b31"),art.get_pixel(2,33),
			art.get_pixel(3,32),art.get_pixel(3,34)]
		for i in inks.size():
			art.fill_rect(Rect2i(art_margin_x+i*3,38,3,3),inks[i])

func _position_camera(focus: Vector2) -> void:
	var center := Vector3(w*.5,0,3.41 if narrow else 4.24)
	if narrow: center.z += (focus.y-4)*.036
	# The battle stage is deliberately fixed, like the source entrance scene.
	camera.position = center + camera.basis.z * (19.54 if narrow else 24.0)

func _shell() -> void:
	_box(Vector3(w*.5,-.205,rows*.5+.38),Vector3(w+.34,.36,rows-.55),SLATE)
	_box(Vector3(w*.5,-.077,rows*.5+.48),Vector3(w+.22,.132,rows-.79),SEAM)
	_box(Vector3(w*.5,-.17,rows+.092),Vector3(w+.20,.062,.067),RIM)
	for z in range(1,rows):
		for x in w:
			# Empty turf under the raised court and every planted cell.
			var uv := Rect2(16,32,16,16)
			if narrow:
				var sample_z := 5 if z==7 else maxi(2,z)
				uv = Rect2(16*x,16*sample_z,16,16)
			_top(uv,x,z,1,1,0)

func _house() -> void:
	if narrow:
		_panels(-.08,1.49)
		_panels(3.51,5.08)
	else:
		_panels(-.08,10.08)
	_group("WallPanels")
	if narrow:
		_lobby_door()
		terrain.get_node("HallDoor").position.x = -4
		_walkway()
	else:
		_portal()
		_arena()
		_flora()
	var y := rows-1
	# Corridor spans pixels 24–55, straddling three metatiles. The
	# battle room uses a conventional tile-aligned two-cell mat instead.
	var center := 2.5 if narrow else 2.0
	_bevel(Vector3(center,.017,y+.49),Vector3(1.96,.034,.95),Color("9c83ee") if narrow else SCARLET,.12)
	_top(Rect2((center-1)*16,y*16,32,16),center-1,y,2,1,.037)
	_group("ArrivalMat")

func _panels(left: float, right: float) -> void:
	var length := right-left
	var x := (left+right)*.5
	_box(Vector3(x,1.47,.731),Vector3(length,2.94,.546),PEARL)
	# Cast trim and a recessed dark strip under the upper rail; segmentation
	# follows metatiles 517 / 525 and stays aligned through the entire run.
	_box(Vector3(x,2.695,1.048),Vector3(length,.18,.104),BLUE_GRAY)
	_box(Vector3(x,2.882,.848),Vector3(length,.192,.676),RIM)
	_box(Vector3(x,2.984,.826),Vector3(length,.075,.711),LIT_RIM)
	_box(Vector3(x,.15,1.052),Vector3(length,.263,.163),RIM)
	_box(Vector3(x,.272,1.088),Vector3(length,.058,.17),LIT_RIM)
	for n in range(ceili(left),floori(right)+1):
		_box(Vector3(n,1.448,1.028),Vector3(.084,2.295,.072),SEAM)
		_box(Vector3(n,.557,1.083),Vector3(.205,.513,.108),SEAM.darkened(.085))
		_box(Vector3(n,2.593,1.065),Vector3(.165,.186,.095),Color("9494a4"))
		_box(Vector3(n,2.917,.848),Vector3(.122,.211,.716),Color("bd2910"))

func _walkway() -> void:
	# Low cutaway side trims leave the actual five-cell-wide lane clear.
	for edge: float in [-.063,5.063]:
		_box(Vector3(edge,.146,4.55),Vector3(.139,.292,6.94),BLUE_GRAY)
		_box(Vector3(edge,.31,4.55),Vector3(.166,.062,6.94),SEAM)
		_box(Vector3(edge,.37,4.55),Vector3(.174,.087,6.94),PEARL)
		for z: float in [1.21,3.41,5.60,7.86]:
			_box(Vector3(edge,.25,z),Vector3(.227,.5,.18),CORAL)
			_box(Vector3(edge,.52,z),Vector3(.239,.059,.2),PEARL)
	_group("LaneRails")

func _portal() -> void:
	# Open recess in the original upper-right three cells, not a second
	# sliding door. The bright floor recedes into the dark grey throat.
	_box(Vector3(11.5,1.26,.216),Vector3(3,2.52,.19),BLUE_GRAY)
	_box(Vector3(11.5,.031,.92),Vector3(2.4,.078,1.38),SEAM)
	for side: float in [-1,1]:
		var x := 11.5+side*1.34
		_box(Vector3(x,1.38,.742),Vector3(.38,2.76,1.175),SEAM)
		_box(Vector3(x-side*.164,1.3,.75),Vector3(.132,2.6,1.043),Color("9494a4"))
		_box(Vector3(x,.132,1.19),Vector3(.4,.264,.36),RIM)
		_box(Vector3(x,2.54,1.098),Vector3(.447,.201,.57),BLUE_GRAY)
	_box(Vector3(11.5,2.72,.742),Vector3(3.095,.261,1.204),RIM)
	_box(Vector3(11.5,2.89,.77),Vector3(3.156,.139,1.249),LIT_RIM)
	_box(Vector3(11.5,2.74,1.333),Vector3(.942,.423,.243),RIM)
	_box(Vector3(11.5,2.946,1.296),Vector3(.97,.096,.33),LIT_RIM)
	_group("EntryPortal")

func _rounded_pad(inset: float) -> PackedVector2Array:
	var corners := PackedVector2Array([Vector2(10.53,3.47),Vector2(10.53,7.53),
		Vector2(3.47,7.53),Vector2(3.47,3.47)])
	var outline := PackedVector2Array()
	for i in 4:
		for step in 6:
			var angle := (i-1+step*.2)*PI*.5
			outline.append(corners[i]+Vector2.from_angle(angle)*(.47-inset))
	return outline

func _arena() -> void:
	# The court is half a square to the right of the room centre. The
	# rounded blue border is a real raised lip; the inlaid centre and rings
	# sample the exact 96x64 region of the source's connected metatiles.
	_extrude(_rounded_pad(0),.001,.05,Color("835a5a"),Color("624152"))
	_extrude(_rounded_pad(.047),.05,.088,FLOOR_BLUE,Color("62acee"))
	_top(Rect2(64,56,96,64),4,3.5,6,4,MAT_HEIGHT)
	_group("ArenaPad")

func _sync_terrain(focus: Vector2) -> void:
	super(focus)
	if narrow: return
	for actor: Node2D in actors:
		var feet := actor.position/16
		if COURT.has_point(feet):
			var edge := minf(minf(feet.x-3,11-feet.x),minf(feet.y-3,8-feet.y))
			actors[actor].position.y += MAT_HEIGHT*smoothstep(0,.19,edge)

func _flora() -> void:
	# Reuse only the geometry supplier, never attach a second outdoor world.
	var grass := GrassView.new()
	grass.town = town
	grass.material = material
	grass.art_margin_x = art_margin_x
	for z in rows:
		for x in w:
			var tile := int(town.map_data.grid[z][x].metatile_id)
			if tile==13:
				grass.grass_cells.append(Vector2i(x,z))
			elif tile==4:
				_bouquet(x,z)
	_group("BorderFlowers")
	grass._grass_field()
	for batch in grass.terrain.get_children():
		if batch.multimesh.instance_count>0:
			grass.terrain.remove_child(batch)
			terrain.add_child(batch)
	grass.terrain.free()
	grass.free()

func _bouquet(x: int, z: int) -> void:
	# Three salmon blossoms per original clump, one behind the front pair.
	for offset: Vector3 in [Vector3(.5,.55,.3),Vector3(.24,.31,.61),Vector3(.71,.35,.6)]:
		var top := Vector3(x,0,z)+offset
		_box(top-Vector3.UP*offset.y*.5,Vector3(.047,offset.y,.047),Color("398b31"))
		for i in 4:
			var d := Vector3.RIGHT.rotated(Vector3.UP,i*PI*.5)
			var across := d.cross(Vector3.UP)
			var leaf := top-Vector3.UP*offset.y*.7
			var ridge := leaf+d*.11+Vector3.UP*.081
			var tip := leaf+d*.231+Vector3.UP*.024
			_patch(SOLID,leaf,ridge+across*.092,tip,ridge,Color("398b31"))
			_patch(SOLID,leaf,ridge,tip,ridge-across*.097,Color("83c562"))
			var petal := top+d*.155+Vector3.UP*.061
			_patch(SOLID,top-across*.049,top+across*.049,petal+across*.076,petal-across*.076,Color("ffc594"))
		_bevel(top+Vector3.UP*.033,Vector3(.111,.061,.111),SCARLET,.025)

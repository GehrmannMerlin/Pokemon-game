extends "res://scenes/story/oldale_town.gd"
## Slateport's solid waterfront above the original General/Slateport grid.
## Models replace the painted object layers only: entrances, objects, terrain
## behavior, and the shoreline's navigable cells still belong to DataMap.

const BattleTent := preload("res://scenes/story/battle_tent_model.gd")
const Shore := preload("res://scenes/story/early_route.gd")
const Forest := preload("res://scenes/story/verdanturf_forest.gd")
const DOCKS_PATH := "res://scenes/story/slateport_docks.gd"
const CENTER := Rect2i(18,16,4,4)
const MART := Rect2i(12,23,4,4)
const FAN_CLUB := Rect2i(2,22,5,5)
const TENT := Rect2i(8,8,5,5)
const MUSEUM := Rect2i(28,22,6,5)
const RESIDENCES := [Rect2i(4,16,4,4), Rect2i(20,41,4,4), Rect2i(24,41,6,4)]
const FOUNTAIN := Rect2i(32,51,2,4)
const MARKET_ARCH := [Vector2i(16,7),Vector2i(8,30)]
const MARKET_CORNERS := [Vector2i(2,41),Vector2i(10,41),Vector2i(2,45),
	Vector2i(10,45),Vector2i(2,49),Vector2i(10,49)]
const GREY_FENCE := [307,313,314,320,321,322,328,329,330]
const POTS := [523,524,531,539,540,547,555,653,654,836]
const CRATES := [822,823,830,831]
const WHITE_WALL := [564,572,581,589,597,605,696,697,698,699,767]
const SAND := [292,629,630,700,708]
const SHORE_SAND := [285,291,293,299,300,301,325,326]
const REEFS := [336,337,338,339,344,345,346,347,356,364]
const SEA_Y := -.093
const SAND_Y := -.043
const SIDES := [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
const INKS := [
	"cdcddf","e6e6ee","8a8c95","5b585e","835a5a","bd948b","624152",
	"e69a75","ffd4a2","d05753","d7784e","6baccf","9bd7ed","324c75","dbf3f8",
	"91c6bc","c3e2c1","577a71","314e53","bec881","4b681e","92ac47","899a53",
	"8b734a","decd94","aca46a","414a6a","395200","83c562","398b31","ffc594",
	"ffffff","c5b4de","bdcde6","7b839c","29315a","a49ca4","83a4d5","415abd",
	"f7e3be","b77b46","cf926c","f38e6d","293956"
]
var clip_south := false
var _inks := {}
var _tent_glazing: MeshInstance3D
var _museum_paint := Rect2()
var _raw := {}
var _sources := {}
var _cover := {}
var _sea := {}
var _ground_cells := {}
var _saplings: Array[Vector2i] = []
var _flowers: Array[Vector2i] = []
var _fences: Array[Vector2i] = []
var _market_props: Array[Vector2i] = []
var _bollards: Array[Vector2i] = []
var _signs: Array[Vector2i] = []
var _hedges: Array[Vector2i] = []

func _collect_trees() -> void:
	# All authored woods are narrow-crown trees, not broad round canopies.
	trees.clear()
	shadows.clear()

func _prepare_art() -> void:
	super()
	for i in INKS.size():
		var at := Vector2i(art_margin_x+(i%16)*4,300+(i/16)*4)
		var color := Color(INKS[i])
		art.fill_rect(Rect2i(at,Vector2i(4,4)),color)
		_inks[INKS[i]] = Rect2(Vector2(at)+Vector2(1.4,1.4),Vector2(1.2,1.2))
	BattleTent.prepare_texture(art,TENT.position,_tent_badge_origin(),_tent_lens_origin())
	# Swatch beside a skylight (not the skylight itself). Repeat the
	# original perforated green plate over the true planar roof.
	_museum_paint=Rect2(Vector2(MUSEUM.position)*16+Vector2(22,23),Vector2(10,11)).grow(-.08)
	var raw := town.ground.tile_set.get_source(0) as TileSetAtlasSource
	var ground := raw.texture.get_image()
	if ground.is_compressed(): ground.decompress()
	ground.convert(Image.FORMAT_RGBA8)
	# Original lawn sits under all models. Use unkeyed samples of seawall
	# paving and forecourt where an overlaid object obscured those pixels.
	for y in map_height:
		for x in map_width:
			var p := Vector2i(x,y)
			var t := _id(p)
			if not _sources.has(t): _sources[t] = Vector2(p)*16
			if t in SAND or t in SHORE_SAND:
				var r := Rect2i(t%16*16,(t>>4)*16,16,16)
				art.blit_rect(ground,r,p*16)
	for i in [514,529,292,402,393,368]:
		_raw[i]=Rect2(_sources[i]+Vector2(.16,.16),Vector2(15.68,15.68))

func _id(p: Vector2i) -> int:
	return int(town.map_data.grid[p.y][p.x].metatile_id)

func _tile_paint(t: int) -> Rect2:
	return Rect2(_sources[t]+Vector2(.16,.16),Vector2(15.68,15.68))

func _ink(key: String) -> Rect2:
	return _inks[key]

func _cover_box(box: Rect2i, pavement := false) -> void:
	for y in range(box.position.y,box.end.y):
		for x in range(box.position.x,box.end.x):
			_cover[Vector2i(x,y)] = 514 if pavement else 1

func _build_environment() -> void:
	for area: Rect2i in [CENTER,MART,FAN_CLUB,TENT,MUSEUM,FOUNTAIN]:
		_cover_box(area)
	for area: Rect2i in RESIDENCES:
		_cover_box(area,area.position.y==41)
	_cover_box(Rect2i(25,7,7,6))
	_cover_box(Rect2i(24,32,8,7))
	_cover_box(Rect2i(21,35,3,2))
	for p: Vector2i in MARKET_ARCH:
		_cover_box(Rect2i(p,Vector2i(5,3)))
	# The native stone path seen through the fabric entrance remains.
	for p: Vector2i in MARKET_ARCH:
		for x in range(p.x+1,p.x+4):
			if p.y==30: _cover[Vector2i(x,p.y+2)]=529
	for p: Vector2i in MARKET_CORNERS:
		# Pots under the final row are separate props, not canopy artwork.
		_cover_box(Rect2i(p,Vector2i(5,3)),true)
	_market_ground()
	_slate_sea()
	_wharf_edge()
	if clip_south: _dry_quay_curbs()
	_city_details()
	_town_service("slateport_center",CENTER.position,true)
	_town_service("slateport_mart",MART.position,false)
	slate_block("slateport_name_rater",RESIDENCES[0].position,func(): _violet_home(4,true))
	slate_block("slateport_house",RESIDENCES[1].position,func(): _violet_home(4,true))
	slate_block("SlateportAnnex",RESIDENCES[2].position,func(): _violet_home(6,false))
	slate_block("slateport_fan_club",FAN_CLUB.position,_fan_club_building)
	slate_block("slateport_museum_1f",MUSEUM.position,_museum)
	_mount_cylindrical_tent()
	for p: Vector2i in MARKET_ARCH:
		slate_block("MarketEntry%d"%p.y,p,func(): _entry_canopy(4.0))
	for p: Vector2i in MARKET_CORNERS:
		slate_block("MarketStall%d_%d"%[p.x,p.y],p,func(): _blue_canopy())
	_fountain()
	Forest.build_small(self,_saplings,[],"SlateportBoundaryTrees","Unused")
	if ResourceLoader.exists(DOCKS_PATH):
		var docks := load(DOCKS_PATH) as Script
		if docks != null and docks.can_instantiate(): docks.build(self)

func _town_service(label: String, origin: Vector2i, center: bool) -> void:
	var model := slate_block(label,origin,func(): _public_building(center))
	# Oldale's shared shell terminates at z=3.24. Align the real porch
	# with Slateport's y19/y26 door cells before applying occlusion.
	model.position.z += .76
	var area: Rect2 = occluders[model]
	area.position.y += .76
	occluders[model] = area

func slate_block(label: String, origin: Vector2i, assemble: Callable) -> MeshInstance3D:
	_source=Vector2(origin)*16
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	assemble.call()
	var model := _finish()
	model.name=label
	model.position=Vector3(origin.x,0,origin.y)
	var a := model.mesh.get_aabb()
	var z0 := maxf(a.position.z-a.size.y*.77,-3.8)
	occluders[model]=Rect2(origin.x+a.position.x-.164,origin.y+z0,
		a.size.x+.328,a.end.z-z0+.10)
	return model

func _in_water(p: Vector2i,t: int) -> bool:
	if Rect2i(24,32,8,1).has_point(p): return true
	for box: Rect2i in [Rect2i(33,35,3,4),Rect2i(36,37,3,2),Rect2i(34,44,3,3),
		Rect2i(35,48,3,2),Rect2i(39,44,1,1)]:
		if box.has_point(p): return true
	return town.map_data.grid[p.y][p.x].behavior_name == "MB_OCEAN_WATER" or t in REEFS or t in [637,638,639,699]

func _market_ground() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in range(0 if clip_north else -10, map_height if clip_south else map_height+12):
		for x in range(-16,map_width+19):
			var p := Vector2i(x,y)
			var inside := x>=0 and x<map_width and y>=0 and y<map_height
			if not inside:
				if x<0 or x>=map_width or y>=map_height and (x<8 or x>36):
					_sea[p]=368
				else:
					_ground_cells[p] = SAND_Y if y>=map_height else 0.0
					_plane(p,_ground_cells[p],_raw[292] if y>=map_height else _lawn_tex())
				continue
			var t := _id(p)
			if _in_water(p,t):
				_sea[p]=t
				continue
			var is_sand := t in SAND
			var h := SAND_Y if is_sand else 0.0
			_ground_cells[p]=h
			if t in [198,199,22]:
				if not _cover.has(p): _saplings.append(p)
			elif t==4:
				_flowers.append(p)
			elif t in GREY_FENCE:
				_fences.append(p)
			elif t in POTS or t in CRATES or t in [814,815,870]:
				_market_props.append(p)
			elif t==813:
				_bollards.append(p)
			elif t==3:
				_signs.append(p)
			elif t in [733,734,843,844,845] or (t==579 and ((x in [7,13] and y>=10 and y<=12)
					or (x in [27,34] and y in [25,26]))):
				if t not in [844,845,843] or (x+y)%2==0: _hedges.append(p)
				_cover[p]=1
			var cover := int(_cover.get(p,-1))
			var tex := _lawn_tex()
			if cover==514:
				tex = _raw[529]
			elif cover<0:
				if is_sand:
					tex=_raw[292]
				elif t in [514,813,581,589,597,605,572,564]:
					tex=_raw[514]
				elif t in POTS or t in CRATES or t in [814,815,870,517,519,525,526,527,
						547,549,551,557,559,565,567,573,575,619,620,760,761,762]:
					tex=_raw[529]
				elif t not in GREY_FENCE and t not in [1,2,3,4,14,198,199,22,211,307,733,734,843,844]:
					tex=Rect2(Vector2(p)*16+Vector2(.11,.11),Vector2(15.78,15.78))
			_plane(p,h-.012,_lawn_tex(),Color(.83,.88,.89))
			_plane(p,h,tex,Color(.83,.88,.89) if tex==_lawn_tex() else Color(.92,.925,.95))
	_finish().name="SlateportPaving"

func _lawn_tex() -> Rect2:
	return Rect2(art_margin_x+.15,.15,15.7,15.7)

func _plane(p: Vector2i,h: float,uv: Rect2,tint := Color.WHITE) -> void:
	var a := Vector3(p.x,h,p.y)
	_patch(uv,a,a+Vector3.RIGHT,a+Vector3(1,0,1),a+Vector3.BACK,tint)

func _slate_sea() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector2i in _sea:
		var a := Vector3(p.x,SEA_Y,p.y)
		var edge := Color(0,0,0,0)
		for i in 4:
			var n: Vector2i = p+SIDES[i]
			if _ground_cells.has(n): edge[i]=1.0
		_patch(Rect2(Vector2.ZERO,Vector2(art.get_size())),a,a+Vector3.RIGHT,
			a+Vector3(1,0,1),a+Vector3.BACK,edge)
	var sea := _finish()
	sea.name="SlateportSea"
	sea.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var water := Shore._wave_material(material.albedo_texture,(_sources[368]+Vector2(.5,.5))/Vector2(art.get_size()),true)
	water.set_shader_parameter("wave_origin",Vector2(0,120))
	sea.material_override=water

func _wharf_edge() -> void:
	var rose := _ink("835a5a")
	var shade := _ink("624152")
	var cap := _ink("e6e6ee")
	var pale := _ink("cdcddf")
	var wet_apron: Array[Rect2] = []
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector2i in _ground_cells:
		var h: float = _ground_cells[p]
		for d: Vector2i in SIDES:
			if not _sea.has(p+d): continue
			var mid := Vector3(p.x+.5,h,p.y+.5) + Vector3(d.x,0,d.y)*.5
			var along := Vector3(-d.y,0,d.x)
			var end := along*.5
			_patch(rose,mid-end,mid+end,mid+end-Vector3.UP*.10,mid-end-Vector3.UP*.10)
			var a := mid-Vector3.UP*.10+Vector3(d.x,0,d.y)*.045
			_patch(shade,a-end,a+end,a+end-Vector3.UP*.32,a-end-Vector3.UP*.32)
			_patch(rose,mid-end-Vector3.UP*.10,mid+end-Vector3.UP*.10,a+end,a-end)
			if p.x<0 or p.x>=map_width or p.y<0 or p.y>=map_height: continue
			var t := _id(p)
			if _is_south_quay_curb(p, t): continue
			if t in SAND or (t in [1,198,199,22] and p.y<17): continue
			if t not in WHITE_WALL and t!=514 and p.y<22: continue
			var size := along.abs()*.957+Vector3(abs(d.x)*.17,.15,abs(d.y)*.17)
			_block(mid+Vector3.UP*.063-Vector3(d.x,0,d.y)*.044,size,cap,pale)
	for p: Vector2i in _sea:
		if p.x<0 or p.x>=map_width or p.y<0 or p.y>=map_height: continue
		var t := int(_sea[p])
		if t in [336,338,346,356]:
			var rock_ink := _ink("324c75") if t!=338 else _ink("835a5a")
			var tip := _ink("bdcde6") if t!=338 else _ink("bd948b")
			var center := Vector3(p.x+.98,SEA_Y,p.y+1.02)
			_rings(center,[Vector2(.64,-.02),Vector2(.61,.14),Vector2(.41,.39),Vector2(.14,.65),Vector2(0,.73)],
				[rock_ink,rock_ink,tip,tip],9,.83)
		if t not in SHORE_SAND: continue
		var uv: Vector2 = Vector2(p)*16
		for row in 16:
			var left := 16
			var right := 0
			for col in 16:
				var color := art.get_pixelv(Vector2i(uv)+Vector2i(col,row))
				if color.r>color.b*1.3:
					left=mini(left,col)
					right=col+1
			if right<=left: continue
			var z := p.y+row/16.0
			var x := p.x+left/16.0
			if clip_south and p.y >= map_height - 6:
				wet_apron.append(Rect2(x, z, (right - left) / 16.0, .0625))
			else:
				_strip(_raw[292].grow(-5.0),x,(right-left)/16.0,Vector2(SAND_Y,z),Vector2(SAND_Y,z+.0625))
	_finish().name="SlateportQuays"
	if not wet_apron.is_empty():
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for r: Rect2 in wet_apron:
			_strip(_raw[292].grow(-5.0), r.position.x, r.size.x,
				Vector2(SEA_Y + .002, r.position.y), Vector2(SEA_Y + .002, r.end.y))
		var shoal := _finish()
		shoal.name = "SlateportSubmergedSand"
		shoal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var wash := material.duplicate() as StandardMaterial3D
		wash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wash.albedo_color = Color(.49, .80, 1.0, .57)
		shoal.material_override = wash

func _is_south_quay_curb(p: Vector2i, tile: int) -> bool:
	return clip_south and p.x in range(16,38) and p.y in range(54, map_height - 2) 		and tile in [69,71,564,572] and int(town.map_data.grid[p.y][p.x].collision) != 0

func _dry_quay_curbs() -> void:
	# The original side-facing quay tiles blocked entry but were drawn flat.
	# Keep their white cap on exactly the native side of the tile; the south
	# stairs, front-facing curb tiles, and existing sea walls stay unchanged.
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in range(54, map_height - 2):
		for x in range(16, 38):
			var p := Vector2i(x, y)
			var tile := _id(p)
			if not _is_south_quay_curb(p, tile):
				continue
			var right := tile in [71, 572]
			var u := .75 if right else .25
			var center := Vector3(x + u, .103, y + .5)
			_block(center, Vector3(.485, .218, .998), _ink("835a5a"), _ink("624152"))
			_block(Vector3(center.x, .239, center.z), Vector3(.508, .057, .998), _ink("8a8c95"), _ink("8a8c95"))
			var cap := Rect2(Vector2(p) * 16 + Vector2(8 if right else 0, 0), Vector2(8, 16)).grow(-.14)
			_strip(cap, center.x - .254, .508, Vector2(.269, y), Vector2(.269, y + 1))
	_finish().name = "SouthQuayStoneCurbs"

func _city_details() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pale := _ink("bdcde6")
	var edge := _ink("8a8c95")
	var shade := _ink("414a6a")
	for p in _fences:
		var at := Vector3(p.x+.5,.34,p.y+.5)
		_block(at,Vector3(.16,.68,.16),edge,shade)
		_block(at+Vector3.UP*.365,Vector3(.175,.067,.175),pale,edge)
		for d: Vector2i in [Vector2i.RIGHT,Vector2i.DOWN]:
			if not _fences.has(p+d): continue
			var axis := Vector3(d.x,0,d.y)
			for y in [.18,.52]:
				_block(at+axis*.50+Vector3.UP*(y-.34),axis*.89+Vector3(.075,.075,.075),edge,pale)
	for p in _flowers:
		var at := Vector3(p.x+.5,.025,p.y+.5)
		_plant(at,.33,false)
	for p in _hedges:
		var at := Vector3(p.x+.5,.023,p.y+.53)
		_rings(at,[Vector2(.18,0),Vector2(.37,.26),Vector2(.338,.51),Vector2(.13,.66),Vector2(.0,.69)],
			[_ink("395200"),_ink("398b31"),_ink("83c562"),_ink("83c562")],10,.84)
	for p in _bollards:
		var at := Vector3(p.x+.5,0,p.y+.54)
		_rings(at,[Vector2(.27,0),Vector2(.28,.11),Vector2(.126,.14),Vector2(.12,.52),Vector2(.235,.61),Vector2(0,.64)],
			[pale,edge,pale,pale,_ink("ffffff")],10,1.0)
	for p in _signs:
		_sign(p.x,p.y)
	for p in _market_props:
		var t := _id(p)
		var at := Vector3(p.x+.5,0,p.y+.58)
		if t==814 or t==815: continue # upper half of crate stack
		if t in CRATES:
			_crate(at,t in [823,830],false)
		elif t==870:
			_crate(at,false,true)
		else:
			var paint := "e69a75" if t in [547,555,836] else ("83c562" if t in [539,540] else "decd94")
			_basket(at,paint,t in [523,653],t==836)
	for y in [43,47,51]:
		for x in [3,4,11,12]:
			var p := Vector2i(x,y)
			if _market_props.has(p): continue
			var t := _id(p)
			if t not in [645,620]: continue
			_basket(Vector3(x+.51,0,y+.54),"83c562" if y==47 else "decd94",true,false)
	_finish().name="MarketFixturesAndStreetFurniture"

func _plant(p: Vector3,h: float,produce: bool) -> void:
	var leafy := _ink("398b31")
	var light := _ink("83c562")
	var petals := _ink("ffc594") if not produce else _ink("e69a75")
	for j in 3:
		var f := TAU*j/3.0 + sin(p.x*.54+p.z*.32)*.33
		var d := Vector3(cos(f),0,sin(f))
		var across := Vector3(-d.z,0,d.x)*.12
		var root := p+d*.10
		var stem := root+Vector3.UP*(h*.7)+d*.07
		_patch(leafy,root-across,root+across,stem,stem)
		_patch(light,stem,stem+across+Vector3.UP*.04,stem+d*.20,stem+d*.14)
		for k in 4:
			var a := TAU*k*.25
			var u := Vector3(cos(a),.25,sin(a))
			var c := stem+Vector3.UP*.07
			_patch(petals,c,c+u*.095+Vector3.UP*.04,c+u*.18+Vector3.UP*.053,c+u*.12)
		_block(stem+Vector3.UP*.052,Vector3(.075,.03,.074),_ink("decd94"),_ink("8b734a"))

func _crate(p: Vector3,green: bool,sign_only: bool) -> void:
	var side := _ink("8b734a")
	var top := _ink("decd94")
	if sign_only:
		_block(p+Vector3.UP*.35,Vector3(.18,.68,.14),side,side)
		_block(p+Vector3.UP*.82,Vector3(.74,.47,.115),_tile_paint(870),top)
		return
	for h: float in [0.,.36]:
		var box := p+Vector3.UP*(h+.17)
		_block(box,Vector3(.70,.33,.67),top,side)
		for dy in [-.10,0.,.11]:
			_block(box+Vector3(0,dy,.342),Vector3(.65,.042,.038),side,top)
		if green:
			_block(box+Vector3.UP*.168,Vector3(.55,.038,.54),_ink("83c562"),side)
		for dx in [-.32,.32]:
			_block(box+Vector3(dx,0,.346),Vector3(.065,.35,.055),top,side)

func _basket(p: Vector3, key: String, lid: bool, flowers: bool) -> void:
	var wicker:=_ink("8b734a")
	var straw:=_ink("decd94")
	var dim:=_ink("aca46a")
	var wares:=_ink(key)
	_rings(p,[Vector2(.235,0),Vector2(.27,.055),Vector2(.38,.28),Vector2(.392,.33),Vector2(.36,.38),
		Vector2(.31,.38),Vector2(.305,.31),Vector2(0,.305)],[dim,wicker,dim,straw,straw,wicker,wares],12,.89)
	if lid:
		_rings(p,[Vector2(.31,.31),Vector2(.29,.38),Vector2(0,.415)],[dim,wares],12,.89)
	elif flowers: _plant(p+Vector3.UP*.30,.23,true)
	else:
		for i in 5:
			var a := i*TAU*.2 + p.x
			var at := p+Vector3(cos(a)*.20,.326,sin(a)*.18)
			_rings(at,[Vector2(.091,0),Vector2(.097,.042),Vector2(.048,.081),Vector2(0,.092)],
				[wares,wares,straw],6,.95)

func _rings(center: Vector3, profile: Array, paint: Array, cuts: int, depth: float) -> void:
	for j in profile.size()-1:
		var low: Vector2=profile[j]
		var high: Vector2=profile[j+1]
		for i in cuts:
			var a := TAU*i/cuts
			var b := TAU*(i+1)/cuts
			var d := Vector3(cos(a),0,sin(a)*depth)
			var e := Vector3(cos(b),0,sin(b)*depth)
			_patch(paint[j],center+d*high.x+Vector3.UP*high.y,center+e*high.x+Vector3.UP*high.y,
				center+e*low.x+Vector3.UP*low.y,center+d*low.x+Vector3.UP*low.y)

func _entry_canopy(w: float) -> void:
	var high := 2.09
	var low := 1.72
	var shift := .53
	var wood := _ink("b77b46")
	var dark := _ink("8b734a")
	for x in [.22+shift,w-.22+shift]:
		for z in [.32,2.64]:
			_block(Vector3(x,.91,z),Vector3(.09,1.82,.10),wood,dark)
			_block(Vector3(x,.041,z),Vector3(.15,.082,.14),dark,dark)
	_strip(_uv(8.9,3.0,int(w)*16-1.2,21),.025+shift,w-.05,Vector2(high,1.12),Vector2(low,2.74))
	_strip(_uv(8.9,3.0,int(w)*16-1.2,21),.025+shift,w-.05,Vector2(high,1.12),Vector2(1.83,.21))
	for x in [.02+shift,w-.02+shift]:
		_patch(_ink("e69a75"),Vector3(x,low,2.74),Vector3(x,high,1.12),Vector3(x,1.83,.21),Vector3(x,1.79,1.1))
	for i in int(w*4):
		var x := i*.25+shift
		var a := Vector3(x,low,2.74)
		_patch(_uv(3+(i%4)*4,25,4,6),a,a+Vector3.RIGHT*.25,
			a+Vector3(.25,-.21,.031),a+Vector3(0,-.21,.031))

func _blue_canopy() -> void:
	var w := 4.0
	var x0 := .49
	var x1 := x0+w
	var high := Vector2(2.20,1.12)
	var front := Vector2(1.73,2.10)
	var rear := Vector2(1.76,.17)
	# Both rows use the same original canopy. Source graphics of the
	# right row contain a path tile where the left row has opaque cloth.
	# Keep the common design, not that incidental transparent edge.
	var sample := Vector2(MARKET_CORNERS[0])*16
	var cloth := Rect2(sample+Vector2(9.2,2.2),Vector2(60.5,21.75))
	var border := Rect2(sample+Vector2(14.1,24.1),Vector2(48.8,3.8))
	var wood := _ink("8b734a")
	var cream := _ink("decd94")
	for x in [x0+.16,x1-.16]:
		for z in [.25,2.04]:
			_block(Vector3(x,.875,z),Vector3(.135,1.75,.135),wood,cream)
			_block(Vector3(x,.055,z),Vector3(.205,.11,.19),wood,wood)
	_strip(cloth,x0,w,high,front)
	_strip(_ink("83a4d5"),x0,w,high,rear)
	for x in [x0,x1]:
		_patch(_ink("415abd"),Vector3(x,front.x,front.y),Vector3(x,high.x,high.y),
			Vector3(x,rear.x,rear.y),Vector3(x,front.x-.035,high.y))
	_strip(border,x0,w,front,front+Vector2(-.245,.045))
	for i in 8:
		var x := x0 + i*.5 + .25
		_block(Vector3(x,1.482,2.137),Vector3(.445,.091,.05),_ink("83a4d5"),_ink("415abd"))
	_block(Vector3((x0+x1)*.5,.78,1.31),Vector3(w-.42,.13,.63),cream,wood)
	for x in [x0+.47,x1-.48]:
		_block(Vector3(x,.33,1.31),Vector3(.115,.66,.14),wood,wood)

func _violet_home(w: int,door: bool) -> void:
	var h := 1.69
	var foot := 3.92
	var px := w*16
	var wall := _uv(14,43)
	var beam := _uv(6,42)
	var shadow := _uv(1,34)
	_block(Vector3(w*.5,.825,2.43),Vector3(w-.23,1.65,2.87),
		_uv(1,38,px-2,26),wall)
	for x in [.114,w-.114]:
		for z in [1.0,3.81]:
			_block(Vector3(x,.82,z),Vector3(.143,1.64,.16),beam,wall)
			_block(Vector3(x,.12,z),Vector3(.178,.24,.198),shadow,wall)
	for k in (2 if w==6 else 1):
		var x := 2.55 + k*2.02 if door else 1.48+k*2.0
		var ux := x*16-7
		_block(Vector3(x,1.05,3.905),Vector3(.89,.68,.074),_uv(ux,42,14,14),beam)
		_block(Vector3(x,.71,3.962),Vector3(.98,.08,.15),wall,wall)
	if door:
		_block(Vector3(1.5,.58,foot),Vector3(.93,1.16,.074),_uv(17,44,15,20),beam)
		_block(Vector3(1.11,.70,foot+.048),Vector3(.031,.067,.034),_ink("cdcddf"),beam)
	# Rows 0–8 of the sprite are the foreshortened rear roof, then
	# its bright ridge (rows 9–15), then the long violet front pitch.
	# Build those as separate solids; never stretch the drawing over
	# both faces. The eaves and wall/door extents remain unchanged.
	var dorsal := Vector2(2.96,2.17)
	var face := Vector2(h,4.04)
	var back := Vector2(h,.90)
	_violet_gable(float(w),dorsal,face,back,wall)

func _violet_gable(w: float,ridge: Vector2,front: Vector2,rear: Vector2,wall: Rect2) -> void:
	var body := _uv(8,3) # exact violet 836aac
	var lead := _uv(4,3) # weathered a49ca4
	var shade := _uv(4,10) # deep 62627b
	var strap := _uv(4,4)
	var cap := _uv(5,11) # original bright ded5ee ridge
	var beam := _uv(4,37)
	var a := Vector3(.018,ridge.x,ridge.y)
	var b := Vector3(w-.018,ridge.x,ridge.y)
	for bank: Vector2 in [front,rear]:
		var edge_left := Vector3(.018,bank.x,bank.y)
		var edge_right := Vector3(w-.018,bank.x,bank.y)
		if bank==front:
			_terracotta_courses(a,b,edge_right,edge_left,7,roundi(w*2.15),[body,lead,shade],.101)
		else:
			_terracotta_courses(b,a,edge_left,edge_right,5,roundi(w*2.15),[body,strap,shade],.093)
		_drip_edge(edge_left,edge_right,beam,shade)
		for x: float in [.073,w-.073]:
			# Closed gable: a triangular wall panel rises between the
			# front and rear eaves. Tiles can be seen over it, no gap.
			var peak := Vector3(x,ridge.x-.016,ridge.y)
			var foot := Vector3(x,bank.x-.063,bank.y)
			_patch(wall,peak,Vector3(x,bank.x,bank.y),foot,
				Vector3(x,bank.x-.063,ridge.y),Color(.86,.87,.92))
			_drip_edge(peak,Vector3(x,bank.x,bank.y),shade,beam,.065)
	_capped_ridge(a,b,.145,[shade,strap,cap])

# Each visible course is laid from eave toward ridge. It has a bowed pan,
# three-stage transverse profile, a full bevel just above the next tile,
# and its own downturned nose. The dry gaps are covered by under-roofing.
func _terracotta_courses(a: Vector3,b: Vector3,c: Vector3,d: Vector3,
		rows: int,columns: int,colors: Array,lip: float) -> void:
	_patch(colors[2],a,b,c,d)
	for rank in range(rows-1,-1,-1):
		var t0 := rank/float(rows)
		var t1 := minf(1.0,(rank+1.16)/rows)
		var v0 := a.lerp(d,t0)
		var v1 := b.lerp(c,t0)
		var w0 := a.lerp(d,t1)
		var w1 := b.lerp(c,t1)
		var stagger := .5 if rank%2 else 0.0
		for tile in range(-1,columns):
			var left := maxf((tile+stagger)/columns,0.0)
			var right := minf((tile+1+stagger)/columns,1.0)
			if right-left<.001: continue
			# A narrow reveal prevents coplanar tile strips on the same
			# face. Only the terminal half-course touches a hip/rake.
			if left>0.0: left+=.0017
			if right<1.0: right-=.0017
			var rear := PackedVector3Array()
			var front := PackedVector3Array()
			var tint := .965 + .034*sin(tile*1.7+rank*2.81) + .020*cos(rank*3.37)
			for i in 6:
				var f: float = [0.0,.14,.34,.66,.87,1.0][i]
				var height: float = [.004,.031,.057,.062,.032,.004][i]
				var u := lerpf(left,right,f)
				rear.append(v0.lerp(v1,u)+Vector3.UP*(height*.55+.017))
				front.append(w0.lerp(w1,u)+Vector3.UP*(height+lip*.67))
			for i in 5:
				var which := [2,0,0,1,2][i] as int
				_patch(colors[which],rear[i],rear[i+1],front[i+1],front[i],Color(tint,tint,tint))
				var down := Vector3.UP*(lip*.70)
				_patch(colors[1 if i in [1,2] else 2],front[i],front[i+1],
					front[i+1]-down,front[i]-down,Color(.95,.93,.95))
			var side_drop := Vector3.UP*(lip*.62)
			for i in [0,5]:
				_patch(colors[2],rear[i],front[i],front[i]-side_drop,rear[i]-side_drop)

func _drip_edge(a: Vector3,b: Vector3,light: Rect2,dark: Rect2,height:=.126) -> void:
	var rail := (b-a).normalized()
	var flat := Vector3(-rail.z,0,rail.x).normalized()*.069
	var down := Vector3.UP*height
	_patch(light,a-flat,b-flat,b+flat,a+flat)
	_patch(dark,a+flat,b+flat,b+flat-down,a+flat-down)
	_patch(dark,b-flat,a-flat,a-flat-down,b-flat-down)
	_patch(dark,a-flat-down,a+flat-down,b+flat-down,b-flat-down)
	_patch(dark,a+flat,a-flat,a-flat-down,a+flat-down)
	_patch(dark,b-flat,b+flat,b+flat-down,b-flat-down)

func _capped_ridge(a: Vector3,b: Vector3,radius: float,paint: Array) -> void:
	var flat := (b-a).normalized()
	var right := Vector3(-flat.z,0,flat.x).normalized()
	var segments := maxi(1,ceili(a.distance_to(b)/.46))
	for i in segments:
		var start := a.lerp(b,i/float(segments))
		var end := a.lerp(b,minf(1.0,(i+1.037)/segments))
		for j in 7:
			var angle := PI*j/7.0
			var next := PI*(j+1)/7.0
			var r := (right*cos(angle)+Vector3.UP*sin(angle))*radius+Vector3.UP*.045
			var s := (right*cos(next)+Vector3.UP*sin(next))*radius+Vector3.UP*.045
			var q := r+Vector3.UP*.022
			var t := s+Vector3.UP*.022
			_patch(paint[2 if j in [2,3,4] else 1],start+r,end+q,end+t,start+s)
			_patch(paint[0],end+t,end+q,end+q*.82,end+t*.82)
			if i==0:
				_patch(paint[1],start+r,start+s,start+Vector3.UP*.045,start+Vector3.UP*.045)
			if i==segments-1:
				_patch(paint[0],end+t,end+q,end+Vector3.UP*.045,end+Vector3.UP*.045)

func _fan_club_building() -> void:
	var floor_z := 4.87
	var olive := _ink("899a53")
	var light := _ink("bec881")
	var beam := _ink("4b681e")
	var h := 2.03
	_block(Vector3(2.5,.95,3.27),Vector3(4.52,1.90,2.99),_uv(4,48,72,32),olive)
	for x in [.30,1.55,3.45,4.70]:
		_block(Vector3(x,.994,4.81),Vector3(.158,1.988,.211),olive,light)
		_block(Vector3(x,.12,4.84),Vector3(.214,.24,.287),beam,olive)
	for x in [1.13,3.85]:
		_block(Vector3(x,1.14,floor_z),Vector3(.92,.68,.082),_uv(x*16-7.1,50,14.2,12),beam)
	# The art's shadowed central opening sits behind its light trim.
	_block(Vector3(2.5,.51,floor_z),Vector3(1.20,1.02,.11),_uv(30,63,20,17),beam)
	for x in [1.85,3.15]:
		_block(Vector3(x,.61,floor_z+.11),Vector3(.25,1.22,.23),light,olive)
	_hp_roof(5.0,1.46,4.96,h,3.09)

func _hp_roof(w: float,z0: float,z1: float,low: float,high: float) -> void:
	# Fan Club keeps the original chamfered/hipped form, rather than
	# borrowing a gable. All four slopes meet one shorter raised ridge.
	var front_a := Vector3(.025,low,z1)
	var front_b := Vector3(w-.025,low,z1)
	var rear_a := Vector3(.025,low,z0)
	var rear_b := Vector3(w-.025,low,z0)
	var z := lerpf(z0,z1,.43)
	var a := Vector3(.84,high,z)
	var b := Vector3(w-.84,high,z)
	var colors := [_uv(12,10),_uv(67,10),_uv(66,10)]
	var caps := [_uv(66,10),_uv(67,10),_uv(12,10)]
	var beam := _uv(14,8)
	var crown := _uv(13,10)
	_terracotta_courses(a,b,front_b,front_a,8,11,colors,.097)
	_terracotta_courses(b,a,rear_a,rear_b,6,11,colors,.086)
	_terracotta_courses(a,a,front_a,rear_a,6,7,colors,.090)
	_terracotta_courses(b,b,rear_b,front_b,6,7,colors,.090)
	_capped_ridge(a,b,.139,[beam,caps[1],crown])
	for pair: Array in [[a,front_a],[a,rear_a],[b,front_b],[b,rear_b]]:
		_capped_ridge(pair[0],pair[1],.086,caps)
	for pair: Array in [[front_a,front_b],[front_b,rear_b],[rear_b,rear_a],[rear_a,front_a]]:
		_drip_edge(pair[0],pair[1],caps[1],beam,.137)

func _museum() -> void:
	var trim := _ink("577a71")
	var shadow := _ink("314e53")
	var stone := _ink("bec881")
	var glass := _ink("91c6bc")
	var light := _ink("c3e2c1")
	var dark := _ink("293956")
	var front := 4.88
	# Two equal entrance cells retain the original shared opening width.
	for x in [1.02,4.98]:
		_block(Vector3(x,1.20,3.30),Vector3(1.96,2.4,3.06),_uv(x*16-15,55,30,25),stone)
	_block(Vector3(3.0,1.23,2.15),Vector3(2.04,2.46,1.15),shadow,stone)
	_block(Vector3(3.0,.73,4.27),Vector3(2.01,1.46,.10),dark,shadow)
	for j in 3:
		var y := .115*(3-j)
		_block(Vector3(3,y*.5,4.38+j*.18),Vector3(2.11,y,.22),_ink("cdcddf"),_ink("8a8c95"))
	for x in [.20,1.78,4.22,5.80]:
		_block(Vector3(x,1.18,front),Vector3(.195,2.35,.22),trim,shadow)
		_block(Vector3(x,.09,front+.035),Vector3(.32,.18,.32),shadow,trim)
		_block(Vector3(x,2.30,front+.035),Vector3(.32,.18,.32),glass,trim)
	_block(Vector3(3,2.24,4.4),Vector3(5.82,.23,1.03),_uv(2,52,92,7),trim)
	for x in [2.25,2.76,3.25,3.76]:
		_block(Vector3(x,1.92,4.94),Vector3(.26,.28,.09),dark,shadow)
	# Raised corners and trim wrap the original shallow green roof.
	var z0 := 1.47
	var z1 := 4.98
	_block(Vector3(3,2.51,(z0+z1)*.5),Vector3(6.0,.31,z1-z0),glass,trim)
	for j in 6:
		var za := lerpf(z0+.12,z1-.12,j/6.0)
		var zb := lerpf(z0+.12,z1-.12,(j+1)/6.0)
		for i in 9:
			var width := 5.72/9.0
			_strip(_museum_paint,.14+i*width,width,Vector2(2.703,za),Vector2(2.703,zb))
	for x in [.071,5.929]:
		_block(Vector3(x,2.708,(z0+z1)*.5),Vector3(.125,.10,z1-z0-.07),light,trim)
	for z in [z0+.047,z1-.047]:
		_block(Vector3(3,2.706,z),Vector3(5.90,.106,.105),glass,trim)
	for item: Vector2 in [Vector2(.69,1.89), Vector2(1.66,1.89),Vector2(4.34,1.89),Vector2(5.31,1.89),
			Vector2(.69,4.51),Vector2(1.66,4.51),Vector2(4.34,4.51),Vector2(5.31,4.51),
			Vector2(2.79,2.90),Vector2(3.21,2.90),Vector2(2.79,3.37),Vector2(3.21,3.37)]:
		_rings(Vector3(item.x,2.70,item.y),[Vector2(.205,0),Vector2(.189,.088),Vector2(.13,.131),Vector2(0,.144)],
			[trim,glass,light],8,.89)

func _tent_badge_origin() -> Vector2i:
	return Vector2i(art_margin_x,328)

func _tent_lens_origin() -> Vector2i:
	# The city's atlas uses rows 300–311 for its named paint swatches.
	return Vector2i(art_margin_x+31,328)

func _mount_cylindrical_tent() -> void:
	var builder := BattleTent.new(self,_tent_lens_origin(),_tent_badge_origin())
	var model := slate_block("slateport_battle_tent_lobby",TENT.position,builder.draw)
	_tent_glazing = builder.mount_glazing(model)

func _fountain() -> void:
	var stone := _ink("e6e6ee")
	var lit := _ink("ffffff")
	var trim := _ink("c5b4de")
	var grey := _ink("7b839c")
	var shade := _ink("29315a")
	var aqua := _ink("9bd7ed")
	var p := Vector3(33,0,53.76)
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_rings(p,[Vector2(0,0),Vector2(.96,0),Vector2(.99,.16),Vector2(.95,.27),Vector2(.826,.34),
		Vector2(.753,.34),Vector2(.72,.245),Vector2(0,.245)],[shade,grey,trim,stone,lit,grey,aqua],24,.96)
	_rings(p,[Vector2(.57,.24),Vector2(.59,.39),Vector2(.39,.58),Vector2(.25,1.10),Vector2(.33,1.38),
		Vector2(.75,1.46),Vector2(.94,1.68),Vector2(.91,1.80),Vector2(.82,1.87),
		Vector2(.73,1.84),Vector2(.68,1.73),Vector2(0,1.73)],
		[grey,trim,stone,lit,stone,trim,stone,lit,lit,grey,aqua],28,.96)
	_rings(p,[Vector2(.13,1.72),Vector2(.20,2.15),Vector2(.50,2.21),Vector2(.53,2.47),
		Vector2(.43,2.68),Vector2(.22,2.82),Vector2(0,2.85)],
		[shade,trim,grey,trim,stone,lit],24,.96)
	for i in 8:
		var a:=i*TAU/8
		var d:=Vector3(cos(a),0,sin(a))
		var v:=Vector3(-sin(a),0,cos(a))
		var center:=p+d*.528+Vector3.UP*2.35
		_patch(shade,center-v*.072+Vector3.UP*.107,center+v*.072+Vector3.UP*.107,
			center+v*.072-Vector3.UP*.09,center-v*.072-Vector3.UP*.09)
	var fountain:=_finish()
	fountain.name="SlateportFountain"
	occluders[fountain]=Rect2(31.87,51.05,2.26,2.86)

func _sync_terrain(focus: Vector2) -> void:
	super(focus)
	BattleTent.sync_glazing(_tent_glazing,faded)
	for actor in town.entities.get_children():
		if not actors.has(actor) or not actors[actor].visible: continue
		var p: Vector2 = actor.position/16.0
		var cell := Vector2i(p.floor())
		# During a southbound step the actor still belongs to Slateport
		# for half a tile beyond the clipped apron. Stay on the same sand.
		if clip_south and cell.y == map_height:
			cell.y -= 1
		if _ground_cells.has(cell): actors[actor].position.y=float(_ground_cells[cell])

extends "res://scenes/story/early_route.gd"
## The two parts of Route 104 share one grid and one coastline. The Woods
## are a separate map, reached at the six original, unobstructed passage tiles.
## Everything here is render-only; terrain height never alters GridActor.
const BEACH := -.64
const CLIFF_FACES := [121,136,137,144,375,378,631,815]
const BEACH_EDGE := [283,291,299,300,325,338,339]
const RAMP := [175,207]
const BOARDWALK := [836,838,839,844,846,847,848,849]
const WHARF := [621,622,814,822]
const FOREST_GATE := [515,516,517,774,775,782,783,790,791]
const PATH_ART := [267,268,269,275,276,277,280,281,282,288,289,290,296,297,298,331,332,333,518,519]
var clearings := {}
var _sea := {}
var _lake := {}
var _cliffs := {}
var _islands := {}
var _grove: Array[Vector2i] = []
var _rock_steps: Array[Vector2i] = []
var _fences: Array[Vector2i] = []
var _front := Vector2.ZERO

func _padded_rows() -> Vector2i:
	return Vector2i(0, map_height + 14)

func _columns(y: int) -> Vector2i:
	# Petalburg starts at row 50. Its northern tree apron starts at row 30.
	return Vector2i(-18, map_width + (18 if y < 30 else 0))

func _water_extension(x: int, y: int) -> bool:
	return (x < 0 and y >= 39) or (x < 31 and y >= map_height)

func _collect_trees() -> void:
	# The Rustboro tileset adds half-trunks above saplings and interlocking
	# canopies. 468/469 are also visible behind the flower shop ridge.
	var grid: Array = town.map_data.grid
	for y in map_height-1:
		for x in map_width-1:
			if TREE_TOP_LEFT.has(int(grid[y][x].metatile_id)) and TREE_TOP_RIGHT.has(int(grid[y][x+1].metatile_id)):
				trees.append(Vector2i(x,y))
	var rows := _padded_rows()
	for y in range(rows.x,rows.y,2):
		var cols := _columns(y)
		for x in range(cols.x,cols.y,2):
			if x>=0 and x<map_width and y>=0 and y<map_height:
				continue
			if not _water_extension(x,y) and not _water_extension(x+1,y+1):
				trees.append(Vector2i(x,y))
	# A first-row 476/477 pair is the lower half of a tree rooted at
	# y=-1. In the Woods align the nearest apron tree with that pair.
	# Route 104 has no northern apron: Rustboro already draws the mesh.
	for x in map_width-1:
		if int(grid[0][x].metatile_id) != 476 or int(grid[0][x+1].metatile_id) != 477:
			continue
		var split := Vector2i(x,-1)
		var apron := trees.find(split+Vector2i.UP)
		if apron >= 0:
			trees[apron] = split
		else:
			shadows[Vector2i(x,0)] = split
			shadows[Vector2i(x+1,0)] = split
	for anchor in trees:
		for j in 2:
			for i in 2:
				shadows[anchor+Vector2i(i,j)] = anchor

func _build_environment() -> void:
	_trail()
	_coastline()
	_boardwalk()
	_house_at("route_104_flower_shop",Vector2i(3,15),6)
	_house_at("route_104_briney_house",Vector2i(15,47),5)
	_hedges(_grove)

func _trail() -> void:
	var ledges: Array[Vector2i] = []
	var rows := _padded_rows()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in range(rows.x,rows.y):
		var cols := _columns(y)
		for x in range(cols.x,cols.y):
			var cell := Vector2i(x,y)
			var inside := x>=0 and x<map_width and y>=0 and y<map_height
			if not inside and _water_extension(x,y):
				_sea[cell] = 368
				continue
			var info: Dictionary = town.map_data.grid[y][x] if inside else {}
			var tile := int(info.metatile_id) if inside else 1
			if x>=4 and x<=6 and (y in range(54,57) or y in range(68,71)) and town.map_id==&"route_104":
				_islands[cell] = tile
				_sea[cell] = 368
				continue
			if BOARDWALK.has(tile) or info.get("behavior_name")=="MB_POND_WATER":
				_lake[cell] = tile
				continue
			if WHARF.has(tile) or REEF.has(tile) or info.get("behavior_name")=="MB_OCEAN_WATER" or tile in [338,339]:
				_sea[cell] = tile
				continue
			if CLIFF_FACES.has(tile) or RAMP.has(tile):
				_cliffs[cell] = tile
				continue
			if tile in [292,317]:
				_strip(Rect2(_sources[tile],Vector2(16,16)).grow(-.14),x,1,Vector2(BEACH,y),Vector2(BEACH,y+1))
				continue
			var turf := Rect2(art_margin_x,0,16,16)
			if shadows.has(cell):
				turf.position = Vector2(art_margin_x,64)+Vector2(cell-shadows[cell])*16
			elif HEDGE.has(tile) or tile in [64,500,501]:
				# Keep the blocked line at 64, as on 117. 500/501 have
				# narrow trunks beneath the next two-cell tree's crown.
				_grove.append(cell)
				turf = Rect2(art_margin_x,64,32,32)
			elif FOREST_GATE.has(tile):
				clearings[cell] = true
			elif tile==329:
				_fences.append(cell)
			elif LEDGE.has(tile):
				ledges.append(cell)
			elif tile in [111,133,141,254]:
				_rock_steps.append(cell)
			elif tile==3:
				_sign(x,y)
			elif tile==27:
				_post(x,y)
			elif tile==4:
				_blooms(x,y)
			elif PATH_ART.has(tile) or info.get("behavior_name")=="MB_PUDDLE":
				_strip(Rect2(x*16,y*16,16,16).grow(-.06),x,1,Vector2(0,y),Vector2(0,y+1))
			var a := Vector3(x,-.012,y)
			var shade := _lawn(cell)
			_patch(turf.grow(-.29),a,a+Vector3.RIGHT,a+Vector3(1,0,1),a+Vector3.BACK,shade)
	_finish().name = "Trail"
	_ledges(ledges)
	_rails()
	_forest()
	_grass_field()

func _lawn(cell: Vector2i) -> Color:
	if clearings.has(cell):
		return Color(.59,.82,.63)
	return Color(.83,.88,.89)

func _post(x: int,z: int) -> void:
	var origin := Vector2(x,z)*16
	var oak := Rect2(origin+Vector2(7,12),Vector2.ONE)
	var dark := Rect2(origin+Vector2(7,2),Vector2.ONE)
	_block(Vector3(x+.5,.40,z+.53),Vector3(.19,.8,.16),oak,dark)
	_block(Vector3(x+.5,.9,z+.54),Vector3(.99,.65,.14),Rect2(origin+Vector2(0,1),Vector2(15,10)),oak)

func _blooms(x: int,z: int) -> void:
	# The drawing has three peach flowers at different depths. Split the
	# foreground lobes from the two back rows so the petals sit above the turf.
	var origin := Vector2(x,z)*16
	for part: Rect2 in [Rect2(1,2,14,5),Rect2(0,7,15,8)]:
		var top := .48 if part.position.y==2 else .34
		var depth := z+.14 if top>.4 else z+.49
		_strip(Rect2(origin+part.position,part.size),x+part.position.x/16,part.size.x/16,Vector2(top,depth),Vector2(.04,depth+.38))

func _rails() -> void:
	var source: Vector2 = _sources[329]
	var metal := Rect2(source+Vector2(3,7),Vector2.ONE)
	var glint := Rect2(source+Vector2(3,4),Vector2.ONE)
	var base := Rect2(source+Vector2(3,13),Vector2.ONE)
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell in _fences:
		var p := Vector3(cell.x+.5,0,cell.y+.58)
		for h: float in [.1,.46]:
			_block(p+Vector3.UP*h,Vector3(1,.105,.105),base if h<.2 else metal,glint)
		for dx: float in [-.25,.25]:
			_block(p+Vector3(dx,.29,.03),Vector3(.21,.58,.21),metal,base)
			_block(p+Vector3(dx,.59,.03),Vector3(.215,.075,.215),glint,glint)
	_finish().name = "BoundaryRails"

func _coastline() -> void:
	# One shallow blue pond and one deep ultramarine sea. Reuse the early
	# route ripple shader, with its two swatches from THIS map's atlas.
	_sources[161] = _sources[520]
	_sources[393] = _sources[292]
	_water_mesh(self,_lake,_sources,false)
	terrain.get_child(-2).name = "Pond"
	terrain.get_child(-1).name = "PondBank"
	_water_mesh(self,_sea,_sources,true)
	terrain.get_child(-2).name = "Ocean"
	terrain.get_child(-2).position.y = BEACH
	terrain.get_child(-1).name = "Surf"
	terrain.get_child(-1).position.y = BEACH
	var reefs := _sea.duplicate()
	# Tile 338 is the same blue reef rising through a strip of beach.
	for cell: Vector2i in reefs:
		if reefs[cell]==338:
			reefs[cell] = 336
	_reefs(reefs)
	terrain.get_child(-1).position.y = BEACH
	for tile in [145,169,124]:
		_sources[tile] = _sources[121]
	_bluffs(_islands)
	terrain.get_child(-1).position.y = BEACH+WATER_LEVEL
	# Shore tiles carry a jagged lip of sand. Keep the exact outline,
	# leaving water below it live rather than laying a blue square on top.
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell: Vector2i in _sea:
		var t := int(_sea[cell])
		if t not in BEACH_EDGE:
			continue
		var uv: Vector2 = _sources[t]
		for y in 16:
			var start := 16
			var end := 0
			for x in 16:
				var c := art.get_pixelv(Vector2i(uv)+Vector2i(x,y))
				if c.r>c.b and c.a>.5:
					start = mini(start,x)
					end = x+1
			if start>=end: continue
			var x0 := cell.x+start/16.0
			var z0 := cell.y+y/16.0
			var width := (end-start)/16.0
			var tex := Rect2(uv+Vector2(start,y),Vector2(end-start,1))
			_strip(tex.grow(-.06),x0,width,Vector2(BEACH,z0),Vector2(BEACH,z0+.0625))
			_strip(tex.grow(-.06),x0,width,Vector2(BEACH,z0+.0625),Vector2(BEACH-.22,z0+.0625))
			var a := Vector3(x0,BEACH,z0)
			var b := a+Vector3.BACK*.0625
			_patch(Rect2(uv+Vector2(start,y),Vector2.ONE),a,b,b+Vector3.DOWN*.22,a+Vector3.DOWN*.22)
	_finish().name = "Foreshore"
	_embankment()
	_west_ledges()

func _embankment() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell: Vector2i in _cliffs:
		var t := int(_cliffs[cell])
		var uv: Vector2 = _sources[t]
		var p := Vector3(cell.x,0,cell.y)
		if t in RAMP:
			for step in 4:
				var h := BEACH*step*.25
				var front := cell.y+(step+1)*.25
				_strip(Rect2(uv+Vector2(0,step*4),Vector2(16,3)),cell.x,1,Vector2(h,front-.25),Vector2(h,front))
				_strip(Rect2(uv+Vector2(0,step*4+3),Vector2(16,1)),cell.x,1,Vector2(h,front),Vector2(h+BEACH*.25,front))
			continue
		# 136 and 121 are the west and south runs; the north-east and
		# south-west corners have distinct mitres in 144 and 137.
		var top := Rect2(uv,Vector2(16,16)).grow(-.2)
		if t in [136,144,631,815]:
			# The first columns in the flat sprite belong to the lower beach.
			top = Rect2(uv+Vector2(3.5,.25),Vector2(12.25,13.25))
		_patch(top,p,p+Vector3.RIGHT,p+Vector3(1,0,1),p+Vector3.BACK)
		for step: Vector2i in [Vector2i.LEFT,Vector2i.DOWN,Vector2i.UP,Vector2i.RIGHT]:
			var n := cell+step
			if not _sea.has(n) and not RAMP.has(_cliffs.get(n,-1)) and not _sand(n):
				continue
			var normal := Vector3(step.x,0,step.y)
			var mid := p+Vector3(.5,0,.5)+normal*.5
			var side := Vector3(normal.z,0,-normal.x)*.5
			var dip := Vector3.DOWN*(-BEACH+.22)
			_patch(Rect2(_sources[121],Vector2(16,16)),mid-side,mid+side,mid+side+dip,mid-side+dip)
	_finish().name = "Cliffs"

func _sand(cell: Vector2i) -> bool:
	return cell.x>=0 and cell.x<map_width and cell.y>=0 and cell.y<map_height and int(town.map_data.grid[cell.y][cell.x].metatile_id) in [292,317]

func _west_ledges() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell in _rock_steps:
		var uv := Vector2(cell)*16
		var tile := int(town.map_data.grid[cell.y][cell.x].metatile_id)
		var corner := tile in [111,141]
		var lo := .55 if tile==111 else 0.0
		var hi := .64 if tile==141 else 1.0
		var a := Vector3(cell.x+.34,.42,cell.y+lo)
		var b := a+Vector3.RIGHT*.16
		var d := Vector3.BACK*(hi-lo)
		var h := Vector3.DOWN*.42
		_patch(Rect2(uv+Vector2(5,lo*16),Vector2(3,(hi-lo)*16)),a,b,b+d,a+d)
		_patch(Rect2(uv+Vector2(0,lo*16),Vector2(5,(hi-lo)*16)),a+h,a,a+d,a+h+d)
		_patch(Rect2(uv+Vector2(2,lo*16),Vector2(4,(hi-lo)*16)),b,b+h,b+h+d,b+d)
		if corner:
			var x := cell.x+(.34 if tile==141 else 0.0)
			var w := .66 if tile==141 else .5
			_strip(Rect2(_sources[135]+Vector2(0,8),Vector2(16,2)),x,w,Vector2(.42,cell.y+.48),Vector2(.42,cell.y+.64))
			_strip(Rect2(_sources[135]+Vector2(0,10),Vector2(16,6)),x,w,Vector2(.42,cell.y+.64),Vector2(0,cell.y+.64))
	_finish().name = "WestLedges"

func _sync_terrain(focus: Vector2) -> void:
	super(focus)
	if _cliffs.is_empty(): return
	for actor in town.entities.get_children():
		if not actors.has(actor) or not actors[actor].visible: continue
		var p: Vector2 = actor.position/16
		var cell := Vector2i(p.floor())
		if _sand(cell):
			actors[actor].position.y = BEACH
		elif RAMP.has(_cliffs.get(cell,-1)):
			actors[actor].position.y = BEACH*(p.y-cell.y)

func _boardwalk() -> void:
	# The Z-shaped bridge is two planks wide and turns the grain through
	# 90 degrees at the elbow. The cabin pier has its own honey-coloured oak.
	for pier in [false,true]:
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var spans := [Rect2i(11,51,4,2)] if pier else [Rect2i(24,9,2,8),Rect2i(26,15,4,2),Rect2i(30,15,2,7)]
		var timber := Rect2(_sources[621 if pier else 846]+Vector2(5,4),Vector2.ONE)
		var trim := Rect2(_sources[621 if pier else 846]+Vector2(7,7),Vector2.ONE)
		for span: Rect2i in spans:
			var across := span.size.x>span.size.y
			var count := maxi(span.size.x,span.size.y)*2
			var side := Vector3.BACK if across else Vector3.RIGHT
			var along := Vector3.RIGHT if across else Vector3.BACK
			var start := Vector3(span.position.x,0,span.position.y)
			for offset: float in [.14,1.86]:
				var mid := start+along*count*.25+side*offset
				_block(mid-Vector3.UP*.165,along*count*.5+side*.13+Vector3.UP*.11,trim,timber)
				for i in range(0,count+1,4):
					var h := 1.02 if pier else .32
					var post := start+side*offset+along*clampf(i*.5,.12,count*.5-.12)
					_block(post-Vector3.UP*(h*.5+.05),Vector3(.19,h,.19),timber,trim)
			for i in count:
				var uv: Vector2 = _sources[622 if pier else (836 if across else 846)]
				var top := Rect2(uv+Vector2((i%2)*8,0),Vector2(8,32)) if across else Rect2(uv+Vector2(0,(i%2)*8),Vector2(32,8))
				var p := start+along*(i*.5+.012)
				var x := Vector3.RIGHT*(.476 if across else 2.0)
				var z := Vector3.BACK*(2.0 if across else .476)
				_patch(top.grow(-.06),p,p+x,p+x+z,p+z)
				var h := Vector3.DOWN*.13
				for edge in [[p,p+x],[p+x,p+x+z],[p+x+z,p+z],[p+z,p]]:
					_patch(timber,edge[0],edge[1],edge[1]+h,edge[0]+h)
		_finish().name = "Pier" if pier else "Bridge"

# Facade measurements are local pixels of the two actual buildings on 104.
# Keep the door at x=40 px on both: the flower shop adds a bay to the right.
func _piece(x: float,y: float,w:=1.0,h:=1.0) -> Rect2:
	return Rect2(_front+Vector2(x+.04,y+.04),Vector2(w-.08,h-.08))

func _house_at(label: String, origin: Vector2i, width: int) -> void:
	_front = Vector2(origin)*16
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var petals := width==6
	var shadow := _piece(39,54)
	var side := _piece(6,40,2,22) if petals else _piece(8,50,8,10)
	var door := _piece(34,51,12,13)
	var height := 1.96
	var middle := width*.5
	# A true recessed threshold. Wall strips stop on either side of the
	# original one-tile trigger instead of stretching a painted doorway.
	_block(Vector3(middle,.98,1.32),Vector3(width-.22,height,2.35),side,side)
	for pair in [[2,30],[48,width*16-50]]:
		var size := float(pair[1])/16.0
		_block(Vector3(pair[0]/16.0+size*.5,.98,2.655),Vector3(size,height,.37),_piece(pair[0],38,pair[1],26),side)
	_block(Vector3(2.5,.75,2.5),Vector3(1.06,1.5,.035),door,shadow)
	_block(Vector3(2.5,1.73,2.68),Vector3(1.04,.46,.38),_piece(32,38,16,7),shadow)
	_block(Vector3(2.5,.022,2.76),Vector3(1.05,.044,.51),_piece(38,62),_piece(38,62))
	for x: int in [1,width*16-6]:
		var post := _piece(x,40,5,24)
		var cap := _piece(x+2,42)
		for z: float in [.16,1.46,2.79]:
			_block(Vector3((x+2.5)/16,.98,z),Vector3(.31,1.96,.23),post,cap)
			_block(Vector3((x+2.5)/16,.16,z),Vector3(.34,.32,.28),_piece(x,58,5,6),cap)
	if petals:
		_shop_front()
	else:
		_cabin_front()
	_roof(width,side)
	var model := _finish()
	model.name = label
	model.position = Vector3(origin.x,0,origin.y+1)
	occluders[model] = Rect2(origin.x-.35,origin.y-1.65,width+.7,2.66)

func _shop_front() -> void:
	var slate := _piece(9,42)
	var sill := _piece(12,51)
	for x: int in [8,64,80]:
		_block(Vector3((x+4)/16.0,1.19,2.9),Vector3(.5,1.01,.12),_piece(x,41,8,13),slate)
		_block(Vector3((x+4)/16.0,.7,2.945),Vector3(.54,.11,.21),_piece(x,52,8,2),sill)
	for x: int in [26,48]:
		_block(Vector3((x+3)/16.0,.73,2.91),Vector3(.37,1.46,.19),_piece(x,51,6,13),_piece(x+2,55))
	# Fold the striped awning away from the facade. Its scalloped edge
	# is a row of independent drops with alternating source stripe widths.
	for i in 23:
		var u := 17+i*2
		var x := u/16.0
		var h := 1.54 if i%2==0 else 1.47
		_strip(_piece(u,40,2,6),x,.125,Vector2(1.94,2.86),Vector2(1.72,3.54))
		_strip(_piece(u,46,2,4),x,.125,Vector2(1.72,3.54),Vector2(h,3.54))
	for pair in [[6,20],[54,36]]:
		var width := float(pair[1])/16
		_block(Vector3(pair[0]/16.0+width*.5,.25,2.93),Vector3(width,.49,.24),
			_piece(pair[0],55,pair[1],8),_piece(9,61))
		for i in range(pair[0]+4,pair[0]+pair[1],7):
			_block(Vector3(i/16.0,.54,2.96),Vector3(.16,.13,.16),_piece(10,57),_piece(10,57))

func _cabin_front() -> void:
	var slate := _piece(42,39)
	var brass := _piece(19,60)
	# Blue clerestory, slatted panels and the pair of long oars by the door.
	for i in 10:
		_block(Vector3(.3125+i*.486,1.605,2.901),Vector3(.47,.53,.13),_piece(2+i*7.6,40,7.6,7),slate)
	for i in [8,12,16,20,24,28,48,52,56,60,64,68]:
		_block(Vector3((i+1)/16.0,.6,2.886),Vector3(.102,1.07,.10),_piece(i,51,2,11),_piece(11,54))
	for x: float in [1.25,1.75]:
		_block(Vector3(x,.8,3.0),Vector3(.091,1.27,.13),slate,brass)
		_block(Vector3(x,.22,3.0),Vector3(.23,.39,.17),_piece(18,59,4,4),brass)

func _roof(width: int, side: Rect2) -> void:
	var petals := width==6
	var edge := _piece(3,33)
	var ridge := Vector2(3.22,.82)
	var lip := Vector2(1.99,3.10)
	var rear := Vector2(1.99,0)
	for e: Vector2 in [lip,rear]:
		_strip(edge,0,width,ridge,e)
		for x: float in [0,width]:
			_patch(side,Vector3(x,ridge.x,ridge.y),Vector3(x,e.x,e.y),Vector3(x,1.93,e.y),Vector3(x,1.93,ridge.y))
	_block(Vector3(width*.5,1.994,1.54),Vector3(width+.02,.188,3.11),_piece(1,35,width*16-2,4),_piece(2,36))
	# Raised standing seams on the red shop, wide wood shingles on the hut.
	# Individual nose folds and a steep rear slope hide the far eave.
	for end: Vector2 in [lip,rear]:
		var rows := 5 if petals else 4
		for row in rows:
			var a := ridge.lerp(end,float(row)/rows)+Vector2(.032,0)
			var b := ridge.lerp(end,float(row+1)/rows)+Vector2(.079,0)
			var v := 4+row*5 if petals else (1 if row==0 else 16+(row-1)*6)
			var stride := 4 if petals else 8
			for u in range(0,width*16,stride):
				var x := u/16.0
				var size := stride/16.0
				var tex := _piece(u,v,stride,5)
				var seam := _piece(u,v,1,5)
				_strip(tex,x,size,a,b)
				_strip(seam,x,.046,a+Vector2(.031,0),b+Vector2(.028,0))
				_strip(_piece(u,v+4,stride,1),x,size,b,b-Vector2(.074,0))
		if not petals:
			var rail := ridge.lerp(end,.25)
			_block(Vector3(width*.5,rail.x+.072,rail.y),Vector3(width+.02,.119,.1),_piece(1,10,78,5),_piece(3,11))
	_block(Vector3(width*.5,3.299,ridge.y),Vector3(width+.03,.145,.18),_piece(1,1,width*16-2,3),_piece(8,1))
	_block(Vector3(width*.5,1.95,3.092),Vector3(width+.035,.245,.16),_piece(0,29,width*16,9),edge)

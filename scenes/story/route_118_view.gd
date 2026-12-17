extends "res://scenes/story/early_route.gd"
## The mouth of the channel east of Mauville. This only draws geometry:
## water, jumps, events and the closed secret-base markings stay in DataMap.
const Forest := preload("res://scenes/story/verdanturf_forest.gd")
const SEA := -.093 # Same surface as the adjoining Mauville waterfront.
const FRINGE := [291,293,299,300,301,325,326,338,339,340,341,348,349]
const SHORE_ROCK := [224,226,945]
const PATH := [276,277,280,288,289,290,292,296,297,298,332,582,583,618]
const STEPS := [110,111,133,134,135,142,213,214,254,255,263,513,699]
const RIDGE := [112,113,114,115,116,117,120,121,122,123,124,125,137,145,169,206,416]
const ANNEX := Rect2i(0,14,4,4)
# Each outer point is a real 3x3 outcrop, not a door into Terra Cave.
const HEADLANDS := {
	Vector2i(17,5): "WestHeadland", Vector2i(28,3): "EastHeadland",
	Vector2i(46,12): "SouthHeadland"
}
# The narrow upper bench runs *behind* the second line of dark 124s.
# Bounds copied from the three stepped north ridges, inclusive at both ends.
const CREST := [
	[Vector2i(8,11),Vector2i(41,51),Vector2i(63,77)],
	[Vector2i(8,11),Vector2i(41,48),Vector2i(63,77)],
	[Vector2i(8,11),Vector2i(41,43),Vector2i(63,76)],
	[Vector2i(8,10),Vector2i(41,43),Vector2i(67,74)],
	[Vector2i(8,10),Vector2i(41,43),Vector2i(67,72)]
]

# Slot four (npc_3.pal) from the mature sitrus sprite. Its two pale
# leaf tiers, lateral green fruits and exposed roots differ from a hedge.
const BERRY_COLORS := [Color("cdcdde"),Color("9c9cbd"),Color("4a4a7b"),
	Color("73bd00"),Color("417b00"),Color("103900"),Color("cd624a"),Color("943929")]

func _prepare_art() -> void:
	super()
	for i in BERRY_COLORS.size():
		art.fill_rect(Rect2i(art_margin_x+3*i,301,3,3),BERRY_COLORS[i])

func _berry_ink(i: int) -> Rect2:
	return Rect2(art_margin_x+3*i+1,302,1,1)

func _sitrus(cell: Vector2i) -> void:
	# All three beds are solid; the middle one is intentionally empty.
	var p := _xyz(Vector2(cell)+Vector2(.5,.5),.0)
	_block(p+Vector3.UP*.34,Vector3(.16,.68,.16),_berry_ink(6),_berry_ink(7))
	for i in 5:
		var d := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/5.)
		var s := d.rotated(Vector3.UP,PI/2)*.062
		var heel := p+Vector3.UP*.24
		_patch(_berry_ink(7),heel-s,heel+s,p+d*.31+s,p+d*.31-s)
	for tier in 3:
		var h := .45+tier*.32
		var r := .49-tier*.065
		for i in 9:
			var d := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/9.+tier*.24)
			var s := d.rotated(Vector3.UP,PI/2)*r*.46
			var tip := p+d*r+Vector3.UP*(h+.057*sin(i*4.))
			var mid := p+d*r*.73+Vector3.UP*(h+.21)
			var apex := p+Vector3.UP*(h+.50)
			_patch(_berry_ink(tier%2),apex,mid-s,mid,mid+s)
			_patch(_berry_ink(i%2),mid-s,mid,tip,tip)
			_patch(_berry_ink(1),mid,mid+s,tip,tip)
			_patch(_berry_ink(2),mid-s,tip,mid+s,p+Vector3.UP*(h-.028))
	for side: float in [-1.,1.]:
		var fruit := p+Vector3(side*.31,.81-side*.11,.285)
		for i in 8:
			var a := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/8)*.153
			var b := Vector3.RIGHT.rotated(Vector3.UP,TAU*(i+1)/8)*.153
			_patch(_berry_ink(3),fruit+a*.54+Vector3.UP*.163,fruit+b*.54+Vector3.UP*.163,fruit+b,fruit+a)
			_patch(_berry_ink(4),fruit+a,fruit+b,fruit+b*.58-Vector3.UP*.151,fruit+a*.58-Vector3.UP*.151)
			_patch(_berry_ink(3),fruit+a*.54+Vector3.UP*.163,fruit+b*.54+Vector3.UP*.163,fruit+Vector3.UP*.188,fruit+Vector3.UP*.188)

func _collect_trees() -> void:
	# 14, 15 and 37 carry only overhanging leaves. The single broad
	# secret-base tree has its own two-cell anchor, not two saplings.
	trees.clear()
	shadows.clear()
	# 30/31 sit above the blocked 38/39 pair. Column 48 belongs to
	# the adjacent single-cell grove, not to this tree's trunk.
	trees.append(Vector2i(46,4))

func _tile(t: int) -> Rect2:
	return Rect2(_sources[t],Vector2(16,16)).grow(-.12)

func _sample(t: int, x: int, y: int) -> Rect2:
	return Rect2(_sources[t]+Vector2(x+.24,y+.24),Vector2(.52,.52))

func _tile_at(x: int, y: int) -> int:
	# Continue both open sea margins, never across Mauville's x=39.
	# Only the visual apron repeats; none of these are playable cells.
	if x >= map_width:
		return 1 if y in [9,10,11] else 199
	if y >= map_height:
		return 368 if x <= 56 else 199
	if y < 0:
		if x in [5,20,29]: return 199
		y = 0
	return int(town.map_data.grid[y][x].metatile_id)

func _build_environment() -> void:
	var grove: Array[Vector2i] = []
	var border: Array[Vector2i] = []
	var ledges: Array[Vector2i] = []
	var stones: Array[Vector2i] = []
	var bluffs := {}
	var water := {}
	var fringes := {}
	var reef := {}
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for y in range(-18, map_height+12):
		for x in range(map_width+18):
			var cell := Vector2i(x,y)
			var tile := _tile_at(x,y)
			var inside := x < map_width and y >= 0 and y < map_height
			if tile in [368,393,400,408] or REEF.has(tile) or FRINGE.has(tile):
				water[cell] = tile
				if FRINGE.has(tile): fringes[cell] = tile
				if tile in [336,338,340]: reef[cell] = 336
				continue
			var ground := Rect2(art_margin_x,0,16,16).grow(-.28)
			var under_sand := tile == 226 or Rect2i(17,5,3,3).has_point(cell) or Rect2i(28,3,3,3).has_point(cell) \
				or Rect2i(46,13,3,2).has_point(cell)
			if HEDGE.has(tile):
				if inside: grove.append(cell)
				else: border.append(cell)
				ground = Rect2(art_margin_x,64,32,32).grow(-.28)
			elif under_sand:
				ground = _tile(292)
			elif tile == 38 or tile == 39:
				ground = Rect2(art_margin_x + (tile-38)*16,75,16,20)
			elif inside and STEPS.has(tile):
				ledges.append(cell)
			elif tile == 3:
				_sign(x,y)
			elif tile == 4:
				_blossoms(cell)
			elif tile == 332 and x in [35,37]:
				_sitrus(cell)
			elif RIDGE.has(tile) and (x in range(6,14) or x >= 39 and y < 8):
				bluffs[cell] = _bench(cell,tile)
			if SHORE_ROCK.has(tile): stones.append(cell)
			var a := Vector3(x,-.004 if under_sand else -.017,y)
			var tint := Color(.98,1.04,1.01).lerp(Color(.83,.88,.89),smoothstep(0,7,x))
			_patch(ground,a,a+Vector3.RIGHT,a+Vector3(1,0,1),a+Vector3.BACK,Color.WHITE if under_sand else tint)
			if PATH.has(tile):
				_strip(_tile(tile),x,1,Vector2(-.004,y),Vector2(-.004,y+1))
	_finish().name = "Trail"
	_tide(water,fringes)
	_reefs(reef)
	terrain.get_child(-1).position.y = SEA-WATER_LEVEL
	_cliff_benches(bluffs)
	for p: Vector2i in HEADLANDS: _headland(p)
	_beach_stones(stones)
	_low_edges(ledges)
	_boathouse()
	_grass_field()
	Forest.build_small(self,grove,border,"RiverbankGrove","RiverbankBorder")
	Forest.build_broad(self,trees,"SecretBaseTree")

func _tide(water: Dictionary, fringe: Dictionary) -> void:
	# Reuse the moving ocean surface and the four original adjoining
	# quay cells. The rest of the channel has a soft, sandy intertidal lip.
	var atlas := Vector2(art.get_size())
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell: Vector2i in water:
		var p := Vector3(cell.x,SEA,cell.y)
		var mask := Color(0,0,0,0)
		if (cell.y == 18 and cell.x < 4) or cell == Vector2i(4,16): mask.b = 1.
		if cell.x==4 and cell.y in [16,17]: mask.r = 1.
		_patch(Rect2(Vector2.ZERO,atlas),p,p+Vector3.RIGHT,p+Vector3(1,0,1),p+Vector3.BACK,mask)
	var waves := _finish()
	waves.name = "RouteWater"
	waves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sea := _wave_material(material.albedo_texture,(_sources[368]+Vector2(.5,.5))/atlas,true)
	# Ripples continue in Mauville coordinates across the 40-cell seam.
	sea.set_shader_parameter("wave_origin",Vector2(40,0))
	waves.material_override = sea
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for cell: Vector2i in fringe:
		var tile := int(fringe[cell])
		# Trace the fractional edge at the centre of each half-wet tile.
		# The curve's tangent meets the next cell on the same grid line.
		var center := Vector2(cell)+Vector2(.5,.5)
		match tile:
			291,341,349: _beach_strip(center,Vector2.RIGHT)
			293,340,348: _beach_strip(center,Vector2.LEFT)
			300,338,339: _beach_strip(center,Vector2.UP)
			299,301,325,326: _beach_bend(center,tile)
	var edge := _finish()
	edge.name = "Foreshore"
	edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The quay is stone instead of beach.
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in 4:
		_strip(Rect2(_sources[393],Vector2(16,3)),x,1.,Vector2(.02,18.),Vector2(SEA,18.058))
	_strip(Rect2(_sources[393],Vector2(16,3)),4,1.5,Vector2(-.017,16.),Vector2(SEA,16.058))
	for y in [16,17]:
		var p := Vector3(4,.02,y)
		var lip := Vector3(.09,SEA-.02,0)
		_patch(Rect2(_sources[400],Vector2(4,16)),p,p+lip,p+lip+Vector3.BACK,p+Vector3.BACK)
	_finish().name = "Quay"

func _beach_strip(center: Vector2, inland: Vector2) -> void:
	var side := Vector2(-inland.y,inland.x)*.5
	_bank_profile(center-side,center+side,inland,inland)

func _beach_bend(center: Vector2, tile: int) -> void:
	var east := tile in [299,325]
	var convex := tile in [299,301]
	var horizontal := Vector2.RIGHT if east else Vector2.LEFT
	var corner := center+(horizontal+Vector2.UP)*(.5 if convex else -.5)
	for i in 4:
		var a := horizontal.rotated((PI/8)*i*(-1. if east else 1.))
		var b := horizontal.rotated((PI/8)*(i+1)*(-1. if east else 1.))
		var signum := 1. if convex else -1.
		_bank_profile(corner-a*.5*signum,corner-b*.5*signum,a,b)
		if not convex:
			# A concave corner is dry beyond the quarter-circle. Fill
			# out to the two long edges of the square, not into the sea.
			var distant := corner+horizontal+Vector2.UP
			_patch(_sample(292,3,3),_xyz(corner+a),_xyz(corner+b),_xyz(distant),_xyz(distant))

func _xyz(p: Vector2, h := -.004) -> Vector3:
	return Vector3(p.x,h,p.y)

func _bank_profile(a: Vector2, b: Vector2, na: Vector2, nb: Vector2) -> void:
	# Continuous sloped sand, a damp amber stripe and a narrow foam line.
	var dry_a := a+na*.5
	var dry_b := b+nb*.5
	var sa := _xyz(a+na*.135,-.024)
	var sb := _xyz(b+nb*.135,-.024)
	var wa := _xyz(a,-.076)
	var wb := _xyz(b,-.076)
	_patch(_sample(292,3,3),_xyz(dry_a),_xyz(dry_b),sb,sa)
	_patch(_sample(291,10,5),sa,sb,wb,wa,Color(.88,.81,.72))
	_patch(_sample(336,9,12),wa,wb,_xyz(b-nb*.066,SEA+.008),_xyz(a-na*.066,SEA+.008),
		Color(.81,.91,1.))

func _bench(cell: Vector2i, tile: int) -> float:
	cell.y = maxi(0,cell.y)
	if tile in [112,114,120,121,122,145,169,206,416]: return 1.12
	if cell.y < CREST.size():
		for band: Vector2i in CREST[cell.y]:
			if cell.x >= band.x and cell.x <= band.y: return 2.82
	return 1.96

func _cliff_benches(levels: Dictionary) -> void:
	# Three horizontal shelves. Keep every outer edge and every cap
	# exactly planar; the rock relief lives only on exposed vertical faces.
	const CORNER := [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.ONE,Vector2i.DOWN]
	const SIDE := [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for cell: Vector2i in levels:
		var high: float = levels[cell]
		var p := Vector3(cell.x,high,cell.y)
		var tint := Color(.85,.82,.82).lerp(Color(.98,.97,.96),high/2.82)
		_patch(_tile(113),p,p+Vector3.RIGHT,p+Vector3(1,0,1),p+Vector3.BACK,tint)
		for side in 4:
			var low: float = levels.get(cell+SIDE[side],-.018)
			if low >= high: continue
			var a: Vector2i = cell + CORNER[(side+1)%4]
			var b: Vector2i = cell + CORNER[side]
			var n: Vector2i = SIDE[side]
			var source := _tile_at(cell.x,cell.y)
			var paint := 145 if high <= 1.12 else 124
			if side == 2 and source == 416: paint = 416
			_rock_panel(_xyz(a,low),_xyz(b,low),_xyz(n,0),high-low,_tile(paint))
	_finish().name = "Bluffs"

func _rock_panel(a: Vector3,b: Vector3,n: Vector3,h: float,uv: Rect2) -> void:
	const PROFILE := [Vector2(0,0),Vector2(.12,.033),Vector2(.39,.076),
		Vector2(.57,.023),Vector2(.74,.053),Vector2(.95,.007),Vector2(1,0)]
	const CUTS := [0.,.19,.46,.71,1.]
	const DEPTH := [0.,.75,1.,.46,0.]
	for j in PROFILE.size()-1:
		var lo: Vector2 = PROFILE[j]
		var hi: Vector2 = PROFILE[j+1]
		for i in CUTS.size()-1:
			var u: float = CUTS[i]
			var v: float = CUTS[i+1]
			var left := a.lerp(b,u)
			var right := a.lerp(b,v)
			var r := Rect2(uv.position+uv.size*Vector2(u,1-hi.x),uv.size*Vector2(v-u,hi.x-lo.x))
			var shade := 1.-1.4*lo.y
			_patch(r,left+Vector3.UP*h*hi.x-n*hi.y*DEPTH[i],right+Vector3.UP*h*hi.x-n*hi.y*DEPTH[i+1],
				right+Vector3.UP*h*lo.x-n*lo.y*DEPTH[i+1],left+Vector3.UP*h*lo.x-n*lo.y*DEPTH[i],Color(shade,shade,shade))

func _headland(origin: Vector2i) -> void:
	# Three marginal outcrops have a narrow, flat summit, chamfered
	# shoulders and the original squared, closed recess on two fronts.
	var center := Vector3(origin.x+1.50,0,origin.y+1.5)
	const POLY := [Vector2(-.50,-1.44),Vector2(.50,-1.44),Vector2(1.19,-1.10),
		Vector2(1.44,-.50),Vector2(1.44,.50),Vector2(1.16,1.10),Vector2(.50,1.44),
		Vector2(-.50,1.44),Vector2(-1.16,1.10),Vector2(-1.44,.50),Vector2(-1.44,-.50),Vector2(-1.19,-1.10)]
	const SHELF := [Vector2(1.,-.018), Vector2(.99,.42), Vector2(.95,.93),
		Vector2(.84,1.23),Vector2(.59,1.65),Vector2(.46,1.745)]
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for i in POLY.size():
		var a := _xyz(POLY[i],0)
		var b := _xyz(POLY[(i+1)%POLY.size()],0)
		var inset := i==6 and origin.x != 17
		for k in SHELF.size()-1:
			var base: Vector2 = SHELF[k]
			var top: Vector2 = SHELF[k+1]
			var q := center+Vector3.UP*top.y
			var p := center+Vector3.UP*base.y
			var tex := _tile(145 if k<2 else (124 if k==2 else 113))
			if inset and k < 2:
				tex = Rect2(_sources[416]+Vector2(.16,8.0 if k==0 else .12),Vector2(15.68,7.84))
			_patch(tex,q+a*top.x,q+b*top.x,p+b*base.x,p+a*base.x)
		var summit := center+Vector3.UP*1.745
		_patch(_tile(113),summit+a*.46,summit+b*.46,summit,summit)
	var rock := _finish()
	rock.name = HEADLANDS[origin]
	occluders[rock] = Rect2(origin.x,origin.y-1.24,3,1.6)

func _beach_stones(stones: Array[Vector2i]) -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for cell in stones:
		var p := Vector3(cell.x+.5,-.021,cell.y+.51)
		var angle := sin(hash(cell))
		for i in 8:
			var a := Vector3.RIGHT.rotated(Vector3.UP,angle+i*TAU/8.)
			var b := Vector3.RIGHT.rotated(Vector3.UP,angle+(i+1)*TAU/8.)
			var shift := Vector3(-.063,.32+.06*angle,.023)
			var tip := p+Vector3(-.077,.66+.08*angle,-.069)
			var base := Rect2(_sources[226]+Vector2(5,9),Vector2(6,4))
			var cap := Rect2(_sources[226]+Vector2(5,3),Vector2(6,6))
			_patch(base,p+a*.46+shift,p+b*.46+shift,p+b*.48,p+a*.48)
			_patch(cap,tip+a*.23,tip+b*.23,p+b*.46+shift,p+a*.46+shift)
			_patch(_tile(113),tip+a*.23,tip+b*.23,tip,tip)
	_finish().name = "ShoreBoulders"

func _low_edges(ledges: Array[Vector2i]) -> void:
	# Fold the same rim as Route101, including the mirrored jump and
	# right-angle turns. Keep the one-way collision entirely in GridActor.
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in ledges:
		var t := _tile_at(p.x,p.y)
		var corner := t in [142,513,699]
		if t in [110,111,135,213,214] or corner:
			var x := p.x+(.51 if t==699 else 0.)
			var span := .49 if corner else 1.
			var tex: Vector2 = _sources[135 if corner else t]
			_strip(Rect2(tex+Vector2(0,8),Vector2(16,2)),x,span,Vector2(.42,p.y+.48),Vector2(.42,p.y+.64))
			_strip(Rect2(tex+Vector2(0,10),Vector2(16,6)),x,span,Vector2(.42,p.y+.64),Vector2(-.016,p.y+.64))
		if t in [133,134,254,255,263] or corner:
			var west := t in [133,254,699]
			var a := Vector3(p.x+(.52 if west else .48),.42,p.y)
			var b := a + Vector3.RIGHT*(-.16 if west else .16)
			var span := Vector3.BACK*(.64 if corner else 1.)
			var h := Vector3.DOWN*.436
			var tex: Vector2 = _sources[133 if west else 134]
			var rim := Rect2(tex+Vector2(6 if west else 8,0),Vector2(2,16))
			var side := Rect2(tex+Vector2(0 if west else 10,0),Vector2(6,16))
			_patch(rim,a,b,b+span,a+span)
			_patch(side,b,b+h,b+h+span,b+span)
			_patch(side,a+h,a,a+span,a+h+span)
	_finish().name = "CanalLedges"

func _blossoms(cell: Vector2i) -> void:
	var green := _sample(4,6,2)
	var leaf := _sample(4,3,5)
	var petal := _sample(4,6,3)
	var heart := _sample(4,7,4)
	for v: Vector2 in [Vector2(.5,.25),Vector2(.24,.67),Vector2(.74,.59)]:
		var root := _xyz(Vector2(cell)+v,0)
		var top := root+Vector3.UP*(.32 if v.y>.4 else .44)
		_block((root+top)*.5,Vector3(.036,top.y,.036),green,green)
		for j in 4:
			var dir := Vector3.RIGHT.rotated(Vector3.UP,j*PI*.5)
			var across := dir.rotated(Vector3.UP,PI*.5)
			var base := root+Vector3.UP*.05
			var mid := base+dir*.126+Vector3.UP*.105
			_patch(leaf,base,mid-across*.067,base+dir*.23+Vector3.UP*.085,mid+across*.067)
			_patch(petal,top-across*.057,top+across*.057,
				top+dir*.148+across*.05+Vector3.UP*.036,top+dir*.148-across*.05+Vector3.UP*.036)
		_block(top,Vector3(.114,.085,.115),heart,heart)

func _boathouse() -> void:
	# 643..669 occupy exactly four by four metatiles. Row 14 contains
	# overhanging roof pixels: leave it walkable behind the pink roof.
	var uv := Vector2(ANNEX.position)*16
	var trim := _sample(659,2,7)
	var gold := _sample(659,2,10)
	var beam := _sample(659,12,10)
	var pink := _sample(652,4,3)
	var dark := _sample(652,6,1)
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	_block(Vector3(2,.84,16.47),Vector3(3.82,1.70,2.89),
		Rect2(uv+Vector2(1,40),Vector2(62,24)),gold)
	_block(Vector3(2,.055,16.48),Vector3(3.92,.135,2.95),trim,trim)
	for x: float in [.53,3.48]:
		_block(Vector3(x,.84,17.922),Vector3(.218,1.55,.131),beam,gold)
	_block(Vector3(2.50,1.19,17.94),Vector3(.898,1.02,.118),
		Rect2(uv+Vector2(33,41),Vector2(14,14)),trim)
	_block(Vector3(2.50,.69,17.978),Vector3(.99,.086,.16),trim,pink)
	var ridge := Vector2(2.92,15.89)
	var front := Vector2(1.71,18.015)
	var rear := Vector2(1.71,14.97)
	for x: float in [.04,3.96]:
		_patch(pink,Vector3(x,ridge.x,ridge.y),Vector3(x,front.x,front.y),
			Vector3(x,1.66,front.y),Vector3(x,1.66,ridge.y))
		_patch(dark,Vector3(x,rear.x,rear.y),Vector3(x,ridge.x,ridge.y),
			Vector3(x,1.66,ridge.y),Vector3(x,1.66,rear.y))
	_strip(Rect2(uv+Vector2(1,15),Vector2(62,21)),.035,3.93,ridge,rear)
	for panel in 8:
		var x := panel*.5+.022
		for j in 4:
			var a := ridge.lerp(front,j*.25)
			var b := ridge.lerp(front,(j+1)*.25)
			var paint := Rect2(uv+Vector2(panel*8+.12,13+j*6+.08),Vector2(7.76,5.84))
			_strip(paint,x,.5,a,b+Vector2(.045,.035))
			_strip(dark,x,.5,b+Vector2(.045,.035),b-Vector2(.005,0))
		_strip(Rect2(uv+Vector2(panel*8+.12,1),Vector2(7.76,8)),x,.495,
			ridge+Vector2(.107,-.19),ridge+Vector2(.063,.235))
		_strip(dark,x,.495,ridge+Vector2(.063,.235),ridge-Vector2(.104,-.235))
	_block(Vector3(2,1.682,17.996),Vector3(3.99,.133,.128),trim,dark)
	var shell := _finish()
	shell.name = "WaterfrontAnnex"
	occluders[shell] = Rect2(.0,12.5,4.,2.73)

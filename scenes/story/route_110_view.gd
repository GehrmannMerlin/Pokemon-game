extends "res://scenes/story/early_route.gd"
## Route 110: original walking causeway at grade, and the independent
## Seaside Cycling Road above it. Models never create a second collision grid.
const Forest := preload("res://scenes/story/verdanturf_forest.gd")
const SEA := -.093
const DECK_Y := 2.64
const DECK_TILES := [709,710,718,724,725,726,733,741,742,757,758,759,762,763,765,766,767,770,1003,1004,1005]
const CURB := [61,62,63,69,71,77,78,79]
const FENCE := [306,307,308,312,313,320,321,322,328,329,330]
const PATH := [275,276,277,280,281,282,288,289,290,296,297,298,331,332,333]
const ROCK := [100,104,105,106,107,108,109,112,113,114,115,117,120,121,122,123,124,125,167,190,191,206,371]
const BANK := [372,376,377,392,393,394,400,402,408,410,909]
const NORTH_GATE := Rect2i(14,12,6,5)
const SOUTH_GATE := Rect2i(15,84,6,5)
const TRICK_HOUSE := Rect2i(9,61,5,6)
const CORNERS := [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.ONE,Vector2i.DOWN]
const SIDES := [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const FRAME_INKS := ["dee6ee","bdcde6","9cb4de","62a4de","528bc5","4a73ac","62627b",
	"835a5a","9c7373","413141","ffffff","a4a4a4","398b31","b4ff83","d5d541","eee6a4","de945a"]
const PYLONS := [
	[18.60,8.30],[33.40,8.30],[31.60,12.90],[25.84,20.45],[29.16,20.45],[26.24,25.45],[28.76,25.45],
	[8.80,31.62],[12.20,32.10],[16.30,31.62],[19.55,31.62],[25.20,31.62],[31.20,31.62],
	[11.09,35.38],[13.92,35.38],[11.10,43.65],[13.91,43.65],[11.12,49.75],[13.88,49.75],
	[7.91,54.90],[21.09,54.90],[11.48,57.89],[18.58,58.31],[16.04,64.56],[18.96,64.56],
	[16.06,73.95],[18.94,73.95],[13.78,78.60],[17.55,78.89],[22.55,78.89],[30.16,78.75],
	[27.09,82.72],[29.91,82.72],[21.91,86.25],[36.09,86.25],[23.50,87.82],[34.50,87.82]
]
var _deck := {}
var _underpasses := [Rect2i(10,38,5,4),Rect2i(15,68,5,4)]
var _bridge_sign := Vector2i(9,51)

func _prepare_art() -> void:
	super()
	for i in FRAME_INKS.size():
		art.fill_rect(Rect2i(art_margin_x+i*3,305,3,3),Color(FRAME_INKS[i]))
	# Read 28/518 straight from their layered palette, before a grass
	# colour-key can erase the low-lying grass/part of its flowers.
	var atlas := town.ground.tile_set.get_source(0) as TileSetAtlasSource
	var ground := atlas.texture.get_image()
	if ground.is_compressed(): ground.decompress()
	ground.convert(Image.FORMAT_RGBA8)
	art.blit_rect(ground,Rect2i(12*16,16,16,16),Vector2i(art_margin_x,285))
	# 626 is a clearing tile on Route 102 but the central front panel
	# of the Mauville Trick House in this atlas. Restore its upper
	# layer before extracting the window band.
	var upper_atlas := town.ground.tile_set.get_source(1) as TileSetAtlasSource
	var upper := upper_atlas.texture.get_image()
	if upper.is_compressed(): upper.decompress()
	upper.convert(Image.FORMAT_RGBA8)
	var face := Vector2i(11,64)*16
	var face_region := Rect2i((626%16)*16,(626>>4)*16,16,16)
	art.blit_rect(ground,face_region,face)
	art.blend_rect(upper,face_region,face)
	_deck.clear()
	for y in map_height:
		for x in map_width:
			var tile := _tile_id(Vector2i(x,y))
			var pos := Vector2i(x,y)
			if DECK_TILES.has(tile) or pos==_bridge_sign:
				_deck[pos] = tile
			if tile == 518: grass_cells.append(pos)

func _collect_trees() -> void:
	trees.clear()
	shadows.clear()
	# Only the two tile-wide secret-base tree on the original small island.
	trees.append(Vector2i(16,24))

func _tile_id(p: Vector2i) -> int:
	return int(town.map_data.grid[p.y][p.x].metatile_id)

func _tile(tile: int) -> Rect2:
	return Rect2(_sources[tile],Vector2(16,16)).grow(-.13)

func _paint(p: Vector2i) -> Rect2:
	return Rect2(Vector2(p*16),Vector2(16,16)).grow(-.13)

func _ink(i: int) -> Rect2:
	return Rect2(art_margin_x+i*3+1,306,1,1)

func _v(v: Vector2, h: float = 0) -> Vector3:
	return Vector3(v.x,h,v.y)

func _seen_cell(p: Vector2i) -> bool:
	return p.x>=0 and p.x<map_width and p.y>=0 and p.y<map_height

func _water_cell(p: Vector2i, tile: int) -> bool:
	if (p.y >= 20 and p.y < 38) or (p.y >= 42 and p.y < 68) or (p.y >= 73 and p.y < 86):
		# Blue side girders, piers and the pixel shadow that carries on
		# below the deck are not extra land. The two crossing rows are.
		if tile >= 700: return true
	return tile in [368,369] or BANK.has(tile) or REEF.has(tile) or tile in [346,347]

func _build_environment() -> void:
	var water := {}
	var stones := {}
	var ridge := {}
	var shrubs: Array[Vector2i] = []
	var walls: Array[Vector2i] = []
	var rails: Array[Vector2i] = []
	var coastal := {}
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for y in map_height:
		for x in map_width:
			var p := Vector2i(x,y)
			var tile := _tile_id(p)
			var building := NORTH_GATE.has_point(p) or SOUTH_GATE.has_point(p) or TRICK_HOUSE.has_point(p)
			if not building and _water_cell(p,tile):
				water[p]=tile
				if tile in [336,346]: stones[p]=336
				if BANK.has(tile) or tile in [346,347]: coastal[p]=tile
				continue
			if tile in [22,23,64,198,199,579,876,877,878,879,884,885,886,887,892,893,894,898,900] or (tile==206 and y>24):
				shrubs.append(p)
			if tile in ROCK and (tile!=206 or y<25):
				ridge[p] = _rock_level(p,tile)
			if CURB.has(tile): walls.append(p)
			if FENCE.has(tile): rails.append(p)
			var uv := Rect2(art_margin_x,0,16,16).grow(-.25)
			if tile==28: uv=Rect2(art_margin_x,285,16,16).grow(-.2)
			if shrubs.size()>0 and shrubs[-1]==p: uv=Rect2(art_margin_x,64,32,32).grow(-.25)
			var v := Vector3(x,-.017,y)
			var edge := minf(y,map_height-1-y)
			var pigment := Color(.98,1.04,1.01).lerp(Color(.83,.88,.89),smoothstep(0.,5.,edge))
			_patch(uv,v,v+Vector3.RIGHT,v+Vector3(1,0,1),v+Vector3.BACK,pigment)
			if PATH.has(tile): _strip(_paint(p),x,1.,Vector2(.0002,y),Vector2(.0002,y+1))
			if p==_bridge_sign: continue
			if tile == 3: _sign(x,y)
			if tile == 27: _wood_sign(p)
			if tile == 4: _flowers(p)
			if tile == 332: _nanab(p)
	_finish().name="WalkingCauseway"
	# The adjoining routes own their full y aprons. Open sea is renewed
	# here only at the lateral edge, with no overlap at Mauville/Slateport.
	for y in range(12,map_height):
		for x in range(map_width,map_width+18): water[Vector2i(x,y)]=368
	for y in range(14,38):
		for x in range(-17,0): water[Vector2i(x,y)]=368
	_seascape(water,coastal)
	_reefs(stones)
	terrain.get_child(-1).position.y=SEA-WATER_LEVEL
	_causeway_details(walls,rails)
	_ridges(ridge)
	_cycling_road()
	_gate(NORTH_GATE,"NorthCyclingGate")
	_gate(SOUTH_GATE,"SouthCyclingGate")
	_trick_house()
	_grass_field()
	Forest.build_small(self,shrubs,[],"CausewayGrove","CausewayMargin")
	Forest.build_broad(self,trees,"IslandTree")

func _seascape(water: Dictionary, coast: Dictionary) -> void:
	var atlas := Vector2(art.get_size())
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector2i in water:
		var base := Vector3(p.x,SEA,p.y)
		var mask := Color(0,0,0,0)
		for i in range(4):
			var j: Vector2i = [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN][i]
			var neighbor := p+j
			if _seen_cell(neighbor) and not water.has(neighbor): mask[i]=1.
		_patch(Rect2(Vector2.ZERO,atlas),base,base+Vector3.RIGHT,base+Vector3(1,0,1),base+Vector3.BACK,mask)
	var sea := _finish()
	sea.name="CausewayOcean"
	sea.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := _wave_material(material.albedo_texture,(_sources[368]+Vector2(.5,.5))/atlas,true)
	paint.set_shader_parameter("wave_origin",Vector2(0,20))
	sea.material_override=paint
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for p: Vector2i in water:
		if not _seen_cell(p): continue
		for i in 4:
			var n: Vector2i = SIDES[i]
			var next := p+n
			if not _seen_cell(next) or water.has(next): continue
			# The original masonry row is in the adjacent water cell.
			# Meet the causeway just under the bright stone coping.
			var a := _v(Vector2(p+CORNERS[i]),-.015)
			var b := _v(Vector2(p+CORNERS[(i+1)%4]),-.015)
			var r := _v(Vector2(n)*.10)
			if int(coast.get(p,368)) in [376,377,392,394]: r *= .56
			var tex := Rect2(_sources[393],Vector2(16,4)).grow(-.08)
			_patch(tex,b,a,a-r,b-r)
			_patch(tex,b-r,a-r,a-r+Vector3.DOWN*.105,b-r+Vector3.DOWN*.105,Color(.81,.82,.91))
	_finish().name="CausewayStoneFoot"

func _deck_h(p: Vector2) -> float:
	if p.x >= 21 and p.x <= 23 and p.y >= 10 and p.y <= 14:
		return lerpf(DECK_Y,.015,(p.y-10)*.25)
	if p.x >= 28 and p.x <= 30 and p.y >= 88 and p.y <= 92:
		return lerpf(DECK_Y,.015,(p.y-88)*.25)
	return DECK_Y

func _on_grade(p: Vector2i) -> bool:
	for area: Rect2i in _underpasses:
		if area.has_point(p): return true
	return false

func _sync_terrain(focus: Vector2) -> void:
	super(focus)
	# Cycling graphics have authored anchors on the upper road even
	# where a tile is shared by both floors. A ground trainer can walk
	# under without elevating their sprite or moving the camera.
	for actor in town.entities.get_children():
		if not actors.has(actor) or not "cell" in actor: continue
		var p: Vector2i = actor.cell
		if _deck.has(p) and (int(town.map_data.grid[p.y][p.x].elevation)==4
				or not _on_grade(p) and not actor.uses_pedestrian_limits):
			var body: Node3D = actors[actor]
			body.position.y += _deck_h(Vector2(actor.position)/16.0)
		elif p==Vector2i(10,39) and not actor.uses_pedestrian_limits:
			# This cyclist's metatile is the left edge girder. Keep
			# the event anchor intact but put the feet inside its rail.
			var cyclist: Node3D = actors[actor]
			cyclist.position += Vector3(.79,DECK_Y,0)

func _cycling_road() -> void:
	for part in 3:
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_smooth_group(-1)
		for p: Vector2i in _deck:
			var zone := 0
			for i in _underpasses.size():
				var window: Rect2i = _underpasses[i].grow(1)
				# The pitched camera can project a deck several cells in
				# front over the player; include those beams in the fade.
				window.size.y += 2
				if window.has_point(p): zone=i+1
			if zone != part: continue
			_deck_cell(p)
		var road := _finish()
		if part == 0: road.name="CyclingRoadViaduct"
		else:
			road.name="CyclingRoadOverpass%d"%part
			var cross: Rect2i = _underpasses[part-1]
			occluders[road]=Rect2(Vector2(cross.position)-Vector2(.25,1.2),Vector2(cross.size)+Vector2(.5,1.0))
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for d: Array in PYLONS:
		var p := Vector2(float(d[0]),float(d[1]))
		_trestle(p)
	_finish().name="ElevatedRoadTrestles"
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_sign(_bridge_sign.x,_bridge_sign.y)
	var sign_mesh := _finish()
	sign_mesh.name="CyclingNotice"
	sign_mesh.position.y = DECK_Y

func _deck_cell(p: Vector2i) -> void:
	var xz := Vector2(p)
	var tile := int(_deck[p])
	var uv := _tile(766) if tile==3 or tile in [757,759,765,767] else _paint(p)
	var perimeter: Array[Vector2] = []
	var sides: Array[bool] = []
	var center := xz+Vector2(.5,.5)
	# The tile art uses 45-degree mitres at the platform ends. Clip
	# just the coherent corners, not whole side rows (which are deck).
	for i in 4:
		var a: Vector2 = xz+Vector2(CORNERS[i])
		var prev := xz+Vector2(CORNERS[(i+3)%4])
		var next := xz+Vector2(CORNERS[(i+1)%4])
		var wall := not _deck.has(p+SIDES[i])
		var prev_wall := not _deck.has(p+SIDES[(i+3)%4])
		if wall and prev_wall and tile in [757,759,765,767,763]:
			perimeter.append(a.lerp(prev,.37))
			sides.append(true)
			perimeter.append(a.lerp(next,.37))
		else: perimeter.append(a)
		sides.append(wall)
	for i in range(perimeter.size()):
		var a := perimeter[i]
		var b := perimeter[(i+1)%perimeter.size()]
		_tri_deck(uv,xz,center,a,b)
		if sides[i]:
			var low_a := _deck_h(a)
			var low_b := _deck_h(b)
			var lip_a := _v(a,low_a)
			var lip_b := _v(b,low_b)
			var ramp_end := is_equal_approx(low_a,.015) and is_equal_approx(low_b,.015)
			if ramp_end: continue
			_deck_edge(lip_a,lip_b)

func _tri_deck(uv: Rect2, origin: Vector2,c: Vector2,a: Vector2,b: Vector2) -> void:
	surface.set_color(Color.WHITE)
	for p in [c,a,b]:
		var q: Vector2 = p-origin
		surface.set_uv((uv.position+q*uv.size)/Vector2(art.get_size()))
		surface.add_vertex(_v(p,_deck_h(p)))

func _deck_edge(a: Vector3,b: Vector3) -> void:
	# Three bands from the original blue box girder. They continue
	# in the same plane across all tiles, under the zinc top rail.
	var thickness := minf(.36,minf(a.y,b.y)+.07)
	var d := Vector3.DOWN*thickness
	_patch(_ink(5),b,a,a+d,b+d)
	_patch(_ink(4),b+Vector3.DOWN*thickness*.31,a+Vector3.DOWN*thickness*.31,
		a+Vector3.DOWN*thickness*.57,b+Vector3.DOWN*thickness*.57)
	var raise := Vector3.UP*.54
	var near := Vector3(b.z-a.z,0,a.x-b.x).normalized()*.066
	_patch(_ink(0),a+raise+near,b+raise+near,b+raise-near,a+raise-near)
	_patch(_ink(1),a+raise-near,b+raise-near,b+raise-near-Vector3.UP*.14,a+raise-near-Vector3.UP*.14)
	_patch(_ink(0),b+raise+near,a+raise+near,a+raise+near-Vector3.UP*.14,b+raise+near-Vector3.UP*.14)
	var mid := a.lerp(b,.50)
	var shadow := (b-a).normalized()*.08
	_patch(_ink(1),mid-shadow+near+raise,mid+shadow+near+raise,mid+shadow+near,mid-shadow+near)
	_patch(_ink(0),mid+shadow-near+raise,mid-shadow-near+raise,mid-shadow-near,mid+shadow-near)

func _trestle(p: Vector2) -> void:
	var h := _deck_h(p)-.22
	var a := _v(p,0)
	_block(a+Vector3.UP*(h+.035),Vector3(.82,.31,.67),_ink(5),_ink(4))
	for x: float in [-.25,.25]:
		var base := a+Vector3(x,-.19,0)
		_block(base+Vector3.UP*((h+.19)*.5),Vector3(.125,h+.19,.22),_ink(7),_ink(9))
		_block(base+Vector3.UP*(h*.28),Vector3(.18,.12,.245),_ink(8),_ink(7))
	for order: float in [-1.,1.]:
		_brace(a+Vector3(order*.28,-.073,.06),a+Vector3(-order*.27,h-.03,.06),.055,_ink(8))

func _brace(a: Vector3,b: Vector3,width: float,uv: Rect2) -> void:
	var cross := (b-a).normalized().cross(Vector3.BACK)*width
	var away := Vector3.BACK*width
	_patch(uv,a-cross+away,b-cross+away,b+cross+away,a+cross+away)
	_patch(_ink(7),a+cross+away,b+cross+away,b+cross-away,a+cross-away)
	_patch(uv,b-cross-away,a-cross-away,a+cross-away,b+cross-away)

func _causeway_details(walls: Array[Vector2i],rails: Array[Vector2i]) -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in walls:
		var t := _tile_id(p)
		var w := t in [69,61,77]
		var e := t in [71,63,79]
		var n := t in [61,62,63]
		var s := t in [77,78,79]
		if n: _coping(_v(Vector2(p)+Vector2(.5,.14)),Vector3(1.,.18,.26))
		if s: _coping(_v(Vector2(p)+Vector2(.5,.86)),Vector3(1.,.18,.26))
		if w: _coping(_v(Vector2(p)+Vector2(.14,.5)),Vector3(.26,.18,1.))
		if e: _coping(_v(Vector2(p)+Vector2(.86,.5)),Vector3(.26,.18,1.))
	for p in rails:
		var t := _tile_id(p)
		var xdir := t in [306,307,308,312,313,328,329,330]
		var zdir := t in [306,307,312,313,320,321,322,328,330]
		var at := _v(Vector2(p)+Vector2(.50,.54))
		if xdir: _rail_segment(at,Vector3.RIGHT)
		if zdir: _rail_segment(at,Vector3.BACK)
	_finish().name="WalkingPathBoundaries"

func _coping(at: Vector3,size: Vector3) -> void:
	var base := at+Vector3.UP*.045
	_block(base,size,_ink(11),_ink(10))
	_block(base+Vector3.UP*.085,size*Vector3(1,.316,1),_ink(0),_ink(10))

func _rail_segment(at: Vector3,dir: Vector3) -> void:
	for u: float in [-.33,.32]:
		var q := at+dir*u
		_block(q+Vector3.UP*.27,Vector3(.102,.54,.102),_ink(6),_ink(11))
		_block(q+Vector3.UP*.545,Vector3(.13,.050,.13),_ink(1),_ink(10))
	_block(at+Vector3.UP*.305,Vector3(.13,.114,.13)+dir*.84,_ink(11),_ink(0))

func _wood_sign(p: Vector2i) -> void:
	var center := _v(Vector2(p)+Vector2(.50,.56))
	_block(center+Vector3.UP*.35,Vector3(.132,.7,.155),_ink(7),_ink(8))
	_block(center+Vector3.UP*.84,Vector3(.975,.54,.13),Rect2(Vector2(p*16)+Vector2(0,0),Vector2(16,9)),_ink(7))

func _flowers(p: Vector2i) -> void:
	for i in 3:
		var root := _v(Vector2(p)+[Vector2(.45,.3),Vector2(.22,.71),Vector2(.74,.65)][i])
		var h := .31 if i else .42
		var stalk := root+Vector3.UP*h
		_block(root+Vector3.UP*h*.5,Vector3(.033,h,.034),_ink(12),_ink(12))
		for j in 4:
			var d := Vector3.RIGHT.rotated(Vector3.UP,j*PI/2.)
			var u := d.rotated(Vector3.UP,PI/2.)*.056
			_patch(_ink(12),root+u,root-u,root+d*.145-u+Vector3.UP*.15,root+d*.145+u+Vector3.UP*.15)
			_patch(_ink(16),stalk+u,stalk-u,stalk+d*.12-u+Vector3.UP*.045,stalk+d*.12+u+Vector3.UP*.045)
		_block(stalk,Vector3(.109,.068,.10),_ink(15),_ink(14))

func _nanab(p: Vector2i) -> void:
	# Keep the three authored objects on their blocked soil cells:
	# thin bark, slate-green leaves and two bunches of pink Nanab.
	var a := _v(Vector2(p)+Vector2(.5,.55))
	_block(a+Vector3.UP*.45,Vector3(.14,.91,.14),_ink(7),_ink(8))
	for i in 7:
		var direction := Vector3.RIGHT.rotated(Vector3.UP,float(i)*TAU/7.)
		var side := direction.rotated(Vector3.UP,PI/2)*.124
		var b := a+Vector3.UP*(.73+.14*sin(i*2.2))
		var mid := b+direction*.23+Vector3.UP*.32
		var tip := b+direction*.43+Vector3.UP*.155
		_patch(_ink(13),b,mid+side,tip,mid)
		_patch(_ink(12),b,mid,tip,mid-side)
		if i in [1,4,5]:
			for j in 3:
				var fruit := b + direction*.24 - Vector3.UP*j*.099
				_block(fruit,Vector3(.092,.133,.105),Rect2(_sources[649]+Vector2(5.37,3.43),Vector2(.42,.42)),_ink(16))

func _rock_level(p: Vector2i,tile: int) -> float:
	if tile in [145,206,100,167,120,121,122]: return 1.49
	if tile in [104,105,106,107,108,109,190,191,371]: return 2.48
	# No wavy or sloped caps: naturally stagger the original two
	# inked benches by deriving tiers from their actual source colors.
	if p.y <= 23 or p.y == 60: return 2.48
	return 1.49

func _ridges(rocks: Dictionary) -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for p: Vector2i in rocks:
		var h: float = rocks[p]
		var a := _v(Vector2(p),h)
		_patch(_tile(113),a,a+Vector3.RIGHT,a+Vector3(1,0,1),a+Vector3.BACK)
		for k in 4:
			var lo: float = rocks.get(p+SIDES[k],-.016)
			if lo>=h: continue
			var f := _v(Vector2(p+CORNERS[(k+1)%4]),lo)
			var l := _v(Vector2(p+CORNERS[k]),lo)
			var n := _v(Vector2(SIDES[k]),0)
			var uv := _tile(124 if k in [1,2] else 112)
			if _tile_id(p)==167 and k==2:
				# New Mauville's real portal: a recessed opening, not a
				# painted black rectangle floating on the promontory.
				_cave_mouth(f,l,n,lo,h,uv)
			else:
				_rock_face(f,l,n,h-lo,uv)
	_finish().name="OriginalHeadlands"

func _rock_face(a: Vector3,b: Vector3,n: Vector3,h: float,tex: Rect2) -> void:
	var rings := [Vector2(0,0),Vector2(.17,.018),Vector2(.54,.053),Vector2(.83,.025),Vector2(1,0)]
	for j in rings.size()-1:
		var bottom: Vector2 = rings[j]
		var top: Vector2 = rings[j+1]
		var paint := Rect2(tex.position+Vector2(0,(1-top.x)*tex.size.y),Vector2(tex.size.x,(top.x-bottom.x)*tex.size.y))
		var a1 := a+Vector3.UP*h*top.x
		var b1 := b+Vector3.UP*h*top.x
		var a2 := a+Vector3.UP*h*bottom.x
		var b2 := b+Vector3.UP*h*bottom.x
		var pivot1 := a1.lerp(b1,.51)-n*top.y
		var pivot2 := a2.lerp(b2,.51)-n*bottom.y
		_patch(Rect2(paint.position,Vector2(paint.size.x*.51,paint.size.y)),a1,pivot1,pivot2,a2)
		_patch(Rect2(paint.position+Vector2(paint.size.x*.51,0),Vector2(paint.size.x*.49,paint.size.y)),pivot1,b1,b2,pivot2)

func _cave_mouth(a: Vector3,b: Vector3,n: Vector3,lo: float,hi: float,tex: Rect2) -> void:
	var post_a := a.lerp(b,.12)
	var post_b := b.lerp(a,.12)
	var lintel := Vector3.UP*(hi-lo)*.73
	var d := -n*.55
	_rock_face(a,post_a,n,hi-lo,tex)
	_rock_face(post_b,b,n,hi-lo,tex)
	_rock_face(post_a+lintel,post_b+lintel,n,(hi-lo)*.27,tex)
	_patch(_ink(9),post_a+lintel+d,post_b+lintel+d,post_b+d,post_a+d)
	_patch(tex,post_a+lintel,post_a+lintel+d,post_a+d,post_a)
	_patch(tex,post_b+lintel+d,post_b+lintel,post_b,post_b+d)
	_patch(_ink(7),post_b+lintel,post_b+lintel+d,post_a+lintel+d,post_a+lintel)

func _gate(box: Rect2i,label: String) -> void:
	var q := Vector2(box.position)*16
	var x := float(box.position.x)
	var bottom := float(box.end.y)
	var along := Vector3(6,0,0)
	var left := Vector3(x,0,bottom-.035)
	var rear := Vector3(x,0,box.position.y+.42)
	var rise := Vector3.UP*1.83
	var r := Rect2(q+Vector2(0,48),Vector2(96,32)).grow(-.10)
	var roof_side := Rect2(q+Vector2(1,32),Vector2(94,8))
	var stone := Rect2(q+Vector2(5,20),Vector2(7,7))
	var gold := Rect2(q+Vector2(12,67),Vector2(4,7))
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	# Two doors and twin windows from a single façade texture. The
	# entire six-cell frontage lines up with the unshifted warp cells.
	_patch(r,left+rise,left+along+rise,left+along,left)
	_patch(gold,rear+rise,left+rise,left,rear)
	_patch(gold,left+along+rise,rear+along+rise,rear+along,left+along)
	_patch(gold,rear+along+rise,rear+rise,rear,rear+along)
	for i in 2:
		var a := Vector3(x+1.47+3*i,.52,bottom+.009)
		var tex := Rect2(q+Vector2(17+48*i,64),Vector2(14,15)).grow(-.12)
		_block(a,Vector3(.86,1.04,.091),tex,roof_side)
		_block(a+Vector3(0,.51,0),Vector3(.98,.11,.18),roof_side,roof_side)
	for i in 2:
		var pane := Vector3(x+2.5+i,1.08,bottom+.012)
		var pix := Rect2(q+Vector2(35+16*i,51),Vector2(10,13)).grow(-.20)
		_block(pane,Vector3(.60,.69,.087),pix,roof_side)
	for xx: float in [x+.106,x+5.89]:
		_block(Vector3(xx,.91,bottom-.019),Vector3(.18,1.82,.13),gold,gold)
	var cap_z := float(box.position.y)+.23
	var roof_end := bottom+.10
	var roof_raise := 2.13
	_patch(Rect2(q+Vector2(1,3),Vector2(94,35)),Vector3(x-.04,roof_raise,cap_z),Vector3(x+6.04,roof_raise,cap_z),
		Vector3(x+6.04,roof_raise,roof_end),Vector3(x-.04,roof_raise,roof_end))
	_block(Vector3(x+3,1.963,roof_end-.035),Vector3(6.10,.34,.19),roof_side,stone)
	_block(Vector3(x+3,1.96,cap_z),Vector3(6.10,.34,.19),roof_side,stone)
	for xx: float in [x+.035,x+5.965]:
		_block(Vector3(xx,1.98,(cap_z+roof_end)*.5),Vector3(.19,.31,roof_end-cap_z),stone,stone)
	# Parapet blocks on the flat roof sit distinct from the tiled slab.
	for i in 12:
		for z: float in [cap_z,roof_end]:
			_block(Vector3(x+.246+i*.501,2.176,z),Vector3(.30,.153,.145),stone,roof_side)
	for i in 6:
		for xx: float in [x+.005,x+5.995]:
			_block(Vector3(xx,2.176,lerpf(cap_z,roof_end,(i+.5)/6.)),Vector3(.15,.153,.28),stone,roof_side)
	var model := _finish()
	model.name=label
	occluders[model]=Rect2(x-.2,box.position.y-1.92,6.40,3.29)

func _trick_house() -> void:
	var box := TRICK_HOUSE
	var p := Vector2(box.position)*16
	var x := float(box.position.x)
	var z := float(box.end.y)-.05
	var gold := Rect2(p+Vector2(28,68),Vector2(3,4))
	var edge := Rect2(p+Vector2(15,88),Vector2(8,7))
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	_block(Vector3(x+2.5,.975,z-1.43),Vector3(4.92,1.95,2.86),
		Rect2(p+Vector2(1,64),Vector2(78,32)).grow(-.12),edge)
	for i in 2:
		_block(Vector3(x+.71+3.58*i,.96,z+.012),Vector3(.28,1.90,.16),gold,edge)
	_block(Vector3(x+2.5,.53,z+.061),Vector3(.858,1.06,.18),
		Rect2(p+Vector2(33,80),Vector2(14,16)).grow(-.1),edge)
	_block(Vector3(x+2.5,1.14,z+.08),Vector3(1.02,.14,.19),edge,edge)
	# Three stepped pink roof bays and a visible band of small windows.
	# Closed rear roof and joined fascia match the original tall center.
	_roof_bay(x,1.0,z,1.83,2.66,false)
	_roof_bay(x+4,1.0,z,1.83,2.66,false)
	_block(Vector3(x+2.5,2.20,z-1.10),Vector3(3.015,.57,2.23),
		Rect2(p+Vector2(17,51),Vector2(46,11)).grow(-.08),edge)
	_roof_bay(x+1.,3.,z-.12,2.44,3.48,true)
	var model := _finish()
	model.name="TrickHouse"
	occluders[model]=Rect2(x-.17,box.position.y-1.04,5.34,4.0)

func _roof_bay(x: float,w: float,z: float,base: float,hi: float,tall: bool) -> void:
	var p := Vector2(TRICK_HOUSE.position)*16
	var apex := Vector2(hi,z-1.47)
	var front := Vector2(base,z+.102)
	var back := Vector2(base,z-3.05)
	var shade := Rect2(p+Vector2(5,42),Vector2(4,4))
	var hue := Rect2(p+Vector2(22,32),Vector2(7,7))
	var bands := roundi(w*2)
	for i in bands:
		var dx := x+float(i)*.5
		var uu := (16 if tall else 0)+i*8.
		for j in 5:
			var a := apex.lerp(front,j*.2)
			var b := apex.lerp(front,(j+1)*.2)
			var tex := Rect2(p+Vector2(uu+.12,(14 if tall else 28)+j*5+.1),Vector2(7.75,4.8))
			_strip(tex,dx,.5,a,b+Vector2(.039,.035))
			_strip(shade,dx,.5,b+Vector2(.039,.035),b-Vector2(.031,0))
		_strip(hue,dx,.50,apex,back)
		_strip(shade,dx,.50,apex+Vector2(.08,-.15),apex+Vector2(.064,.15))
	for xx: float in [x,x+w]:
		_patch(hue,Vector3(xx,apex.x,apex.y),Vector3(xx,front.x,front.y),Vector3(xx,back.x,back.y),Vector3(xx,back.x,back.y))

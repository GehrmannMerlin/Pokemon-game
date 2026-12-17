extends "res://scenes/story/route_104_view.gd"
## 115's white limestone headland, the two tidal coves and Meteor Falls.
## Original General/Fallarbor metatiles provide paint; heights are presentation
## only. No new warp, collision, water crossing or substitute gameplay grid.

const Forest := preload("res://scenes/story/verdanturf_forest.gd")
const CoastalCliff := preload("res://scenes/story/coastal_cliff.gd")
const SAND := -.105
const SOUTH_SAND := -.025
const BANK := .44
# The authored 5/3 lookout has a single connected half-tile L-shaped crest.
# Reuse the shared ledge model above the level-5 grass, not under it.
const LOOKOUT_LIP_RISE := .24
const LOOKOUT_LIP_Z := 71
const STEP := .72
const MOUTH := Vector2i(27,37)
const SMALL := [22,23,198,199]
const RED_BANK := [124,128,136,137,144,375,378,416,424]
const PEAK := [520,563,568,569,571,572,573,576,577,579,580,581,584,585,587,588,589,
	595,596,597,601,603,604,609,611,612,613,810,811,818,819,232]
const SOUTH_COAST := [128,136,137,144,370,373,375,378]
const TIDAL := [338,339,341,349,840,841,848,849]
const SIDES := [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const CORNERS := [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.ONE,Vector2i.DOWN]
const SAND_ART := [284,292,317]
const RAIL := [313,320,328,329]
# Top and bottom of each two-wide flight. The NW stairs are two rows deep.
const FLIGHTS := [
	[18,12,BANK+2*STEP,BANK+STEP], [18,13,BANK+STEP,BANK],
	[27,12,BANK+2*STEP,BANK+STEP], [11,33,BANK,SAND],
	[24,42,STEP*2,STEP], [16,46,0.0,SAND], [26,48,STEP,0.0], [10,70,BANK,SOUTH_SAND],
]
var _stairs := {}
var _shelves := {}
var _limestone := {}
var _red := {}
var _southern_cliffs := {}
var _posts: Array[Vector2i] = []
var _stones: Array[Vector2i] = []
var _saplings: Array[Vector2i] = []
var _margin: Array[Vector2i] = []
var _fringe: Array[Vector2i] = []

func _collect_trees() -> void:
	# Rustboro already draws the overlapping half-crowns from the lower
	# 476/477 pairs in its first row. Do not instantiate those here twice.
	for y in map_height-1:
		for x in map_width-1:
			var row: Array = town.map_data.grid[y]
			if TREE_TOP_LEFT.has(int(row[x].metatile_id)) and TREE_TOP_RIGHT.has(int(row[x+1].metatile_id)):
				trees.append(Vector2i(x,y))
	for pair in trees:
		for n: Vector2i in CORNERS:
			shadows[pair+n] = pair

func _build_environment() -> void:
	for flight in FLIGHTS:
		for i in 2:
			_stairs[Vector2i(flight[0]+i,flight[1])] = Vector2(flight[2],flight[3])
	var ledges: Array[Vector2i] = []
	# Route 116 supplies the last fourteen rows of the eastern apron.
	# Rustboro begins immediately below the southern edge.
	for y in range(-14,map_height):
		var xmax := map_width if y >= map_height-14 else map_width+18
		for x in range(-18,xmax):
			var p := Vector2i(x,y)
			var inside := x>=0 and x<map_width and y>=0
			var data: Dictionary = town.map_data.grid[y][x] if inside else {}
			var t := int(data.get("metatile_id",_apron(p)))
			if inside and p.y >= 61 and p.x >= 9 and p.x <= 14 and t in SOUTH_COAST and int(data.get("collision", 0)) != 0:
				# 370 is a cut bank painted on water, not an open gap;
				# the last 373 is the same source cliff Rustboro uses.
				_southern_cliffs[p] = t
				_shelves[p] = BANK if p == Vector2i(9,70) else _land(p + Vector2i.RIGHT, 1)
			elif t == 368 or t in TIDAL or (inside and _wet_cell(data)):
				_sea[p] = t
			elif _stairs.has(p):
				continue
			elif t in PEAK or (t==3 and y==38):
				_limestone[p] = t
				_shelves[p] = _shelf(p,t)
				if inside and t in [595,597]: _stones.append(p)
			elif t in RED_BANK:
				_red[p] = t
				_shelves[p] = _bank_height(p)
			else:
				_shelves[p] = _land(p,t)
				if t in SMALL:
					if inside: _saplings.append(p)
					else: _margin.append(p)
				elif t in RAIL: _posts.append(p)
				elif t in LEDGE: ledges.append(p)
				elif t in [133,141,254]: _rock_steps.append(p)
				elif t==224: _stones.append(p)
				elif not inside and x>=map_width and y>=51 and y%2==1 and x%2==0:
					_fringe.append(p)
	_ground115()
	_heights()
	_south_cliff_mesh()
	_treads()
	_portal()
	_breakwater()
	_boulders()
	_walkway()
	ledges.append_array(_rock_steps)
	var lookout: Array[Vector2i] = []
	for idx in range(ledges.size() - 1, -1, -1):
		var p := ledges[idx]
		if _lookout_ledge(p):
			lookout.append(p)
			ledges.remove_at(idx)
	_ledges(ledges)
	if not lookout.is_empty():
		# The wall foot remains sunk below the lower landing while the west
		# arm is naturally buried up to the upper grass on both sides.
		_ledges(lookout, -.013 - LOOKOUT_LIP_RISE)
		var lip := terrain.get_child(-1) as MeshInstance3D
		lip.name = &"LookoutLedge"
		lip.position.y += LOOKOUT_LIP_RISE
	_grass_field()
	_trees115()

func _apron(p: Vector2i) -> int:
	if p.x<0 or (p.y<0 and p.x==0): return 368
	if p.y<0 and p.x==1: return 136
	if p.y<0 and p.x<16: return 198
	return 577 if p.y<50 else 1

func _sand_elevation(p: Vector2i) -> float:
	return SOUTH_SAND if p.y >= 60 and p.y <= 74 and p.x <= 14 else SAND

func _land(p: Vector2i,t: int) -> float:
	if t in SAND_ART: return _sand_elevation(p)
	if p.y<=32: return BANK
	if p.y>=61 and p.y<71 and p.x<=21:
		var row: Array = town.map_data.grid[p.y]
		if int(row[p.x].elevation)==5 or (p.x<21 and p.x>=12 and p.y<=68 and t not in [133,141,254]) or (p.x==15 and p.y>=68):
			return BANK
	return 0.0

func _bank_height(p: Vector2i) -> float:
	return BANK+.08 if p.y<=33 or (p.y>=61 and p.y<=70 and p.x<17) else .12

# Terrace breaks surveyed on the source. In particular neither the stair
# landing nor the smooth rock under the doorway may inherit a noisy height
# or a slope from a nearby, unwalkable hill. Keep all rims grid-aligned.
func _shelf(p: Vector2i,t: int) -> float:
	var x := p.x
	var y := p.y
	if y<13:
		var n := 2
		if x>=30 and x<=37 and y>=11: n=1
		if y<=9 and x>=24 and x<=31: n=3
		if x>=33 and y<=10: n=3
		if x>=30 and x<=34 and y<=5: n=4
		if x>=25 and x<=29 and y<=4: n=4
		if x<=26 and y<=6: n=3
		if x<=25 and y<=5: n=4
		if x<=24 and y<=4: n=5
		if x<=19 and y<=6: n+=1
		if x<=17 and y<=12: n=maxi(n,2)
		if x>=39: n=4
		if y==2 and t==572: n=4
		if x==32 and y>=7: n=3
		if x>=32 and y>=11 and x<=36: n=3
		if t==232: return BANK+STEP*2.0+STEP*(10-y)*.5
		if t in [810,811,818,819]: n=3
		if t==520 or (y in [7,8] and x in [22,23,24]): n=3
		return BANK+n*STEP
	if y<30:
		var n := 1
		if y>=17 and y<=18 and x in [20,21,22]: n=2
		if y>=14 and y<=15 and x in [25,26,27]: n=2
		if y>=23 and y<=24 and x in [24,25,26]: n=2
		if x>=29 and x<=31 and y<=17: n=3 if x==30 else 2
		if x>=37 or (x>=34 and y>=22): n=3
		if y<=29 and x>=23:
			var data: Dictionary = town.map_data.grid[y][x] if x<map_width else {}
			if int(data.get("elevation",0))==3 and not int(data.get("collision",1)):
				n=3
		if (y>=22 and x<23) or (y>=27 and x>24): n=3
		if y>=24 and x<20: n=2
		if y>=28 and x>=26: n=4
		if y==13 and x<=17: n=1
		return BANK+n*STEP
	if y<=37:
		# Reading south from the high country, each front rim stops at
		# the matching brown face in the sprite, including the two
		# long, staggered cuts forming the crown of the cave.
		if x<=18: return (2 if y>=31 else 3)*STEP
		if x<=22: return (3 if y>=34 else 4)*STEP
		if x<=25: return (4 if y>=32 else 5)*STEP
		if x<=31:
			if y<=33: return 6*STEP
			if y<=35: return 5*STEP
			return 4*STEP
		if x<=37: return (4 if y>=35 else 5)*STEP
		return 5*STEP
	if x<=22: return STEP if x<20 or y>=40 else 2*STEP
	if x>=33:
		if y>=49: return 2*STEP
		if y>=46: return 3*STEP
		return 4*STEP
	if x>=29 and y==38: return 2*STEP
	if y==39 and x>=28: return 2*STEP
	if y<=42 and x<=28: return 2*STEP
	if y in [45,46] and x>=31: return 2*STEP
	return STEP

func _height(p: Vector2i) -> float:
	return float(_shelves.get(p,WATER_LEVEL))

func _tile_paint(id: int) -> Rect2:
	return Rect2(_sources[id], Vector2(16,16)).grow(-.17)

# Two neutral elevation cells on the western lookout admit the trainer
# from either direction. Join them with one diagonal transition, not a
# teleport between the grass levels. Keep the crest and foot planar.
func _apron_ramp(p: Vector2i) -> bool:
	return p in [Vector2i(21,69),Vector2i(20,70),Vector2i(20,71),Vector2i(21,70)]

func _ramp_level(point: Vector2) -> float:
	return BANK*clampf(92.0-point.x-point.y,0.0,1.0)

func _draw_ramp(p: Vector2i,uv: Rect2,paint: Color) -> void:
	var corners := PackedVector3Array()
	for d: Vector2i in [Vector2i.RIGHT,Vector2i.ONE,Vector2i.DOWN,Vector2i.ZERO]:
		var q := p+d
		corners.append(Vector3(q.x,_ramp_level(Vector2(q))-.012,q.y))
	_patch(uv,corners[0],corners[1],corners[2],corners[3],paint)
	if p==Vector2i(21,69):
		_patch(_tile_paint(124),corners[0],corners[1],corners[1],corners[0]-Vector3.UP*BANK)
	if p==Vector2i(20,71):
		_patch(_tile_paint(124),corners[3],corners[2],corners[2],corners[3]-Vector3.UP*BANK)

# Coordinates are scoped to this original Emerald lookout, then checked
# against the same directional markers used by GridActor.
func _lookout_ledge(p: Vector2i) -> bool:
	var west_arm := p.x == 15 and p.y >= 68 and p.y < LOOKOUT_LIP_Z
	var south_arm := p.y == LOOKOUT_LIP_Z and p.x >= 15 and p.x <= 19
	if not west_arm and not south_arm:
		return false
	var data: Dictionary = town.map_data.grid[p.y][p.x]
	var behavior := String(data.get("behavior_name", ""))
	if west_arm and behavior != "MB_JUMP_WEST":
		return false
	if south_arm and behavior != "MB_JUMP_SOUTH" \
			and not (p.x == 15 and behavior == "MB_JUMP_SOUTHWEST"):
		return false
	return int(data.get("collision", 0)) != 0

func _lookout_grass(p: Vector2i, uv: Rect2, paint: Color) -> void:
	# Extend the upper floor to the shoulder inside the rock. This replaces
	# the old bare retaining wall a half-tile behind the rendered ledge.
	# Both halves are part of a blocked ledge cell, never a new landing.
	var crest := Vector3(p.x, BANK - .012, p.y)
	var foot := Vector3(p.x, -.012, p.y)
	var cut := Vector3.BACK * .5
	var high_uv := Rect2(uv.position, Vector2(uv.size.x, uv.size.y * .5))
	var low_uv := Rect2(uv.position + Vector2(0, uv.size.y * .5), high_uv.size)
	_patch(high_uv, crest, crest + Vector3.RIGHT, crest + Vector3.RIGHT + cut, crest + cut, paint)
	_patch(low_uv, foot + cut, foot + Vector3.RIGHT + cut, foot + Vector3.RIGHT + Vector3.BACK, foot + Vector3.BACK, paint)

# West of the L bend the source shows tree cover, not a continuation of
# the stone bank. Bring the two grass levels together inside the blocked
# tree margin rather than drawing another exposed retaining strip.
func _lookout_tree_margin(p: Vector2i) -> bool:
	if p.y != LOOKOUT_LIP_Z or p.x < 13 or p.x > 14:
		return false
	var tile: Dictionary = town.map_data.grid[p.y][p.x]
	return int(tile.get("collision", 0)) != 0 and int(tile.get("metatile_id", 0)) in [470,471]

func _lookout_tree_grade(p: Vector2i, uv: Rect2, paint: Color) -> void:
	for i in 4:
		var z0 := i * .25
		var z1 := (i + 1) * .25
		var h0 := BANK * (1.0 - smoothstep(0.0, 1.0, z0))
		var h1 := BANK * (1.0 - smoothstep(0.0, 1.0, z1))
		var a := Vector3(p.x, h0 - .012, p.y + z0)
		var b := Vector3(p.x, h1 - .012, p.y + z1)
		var ink := Rect2(uv.position + Vector2(0, uv.size.y * z0), Vector2(uv.size.x, uv.size.y * .25))
		_patch(ink, a, a + Vector3.RIGHT, b + Vector3.RIGHT, b, paint)

func _ground115() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector2i in _shelves:
		if _southern_cliffs.has(p): continue
		var high := _height(p)
		var a := Vector3(p.x,high-.012,p.y)
		var uv := Rect2(art_margin_x,0,16,16).grow(-.2)
		var paint := Color(.83,.88,.89)
		var t := int(town.map_data.grid[p.y][p.x].metatile_id) if p.y>=0 and p.x<map_width else _apron(p)
		if t==232:
			var z := float(p.y)
			_strip(_tile_paint(232),p.x,1,Vector2(high,z),Vector2(high-STEP*.5,z+1))
			continue
		if _apron_ramp(p):
			_draw_ramp(p,uv,paint)
			continue
		if _limestone.has(p):
			uv = _tile_paint(577)
			paint = Color(.975,.974,.981)
		elif _red.has(p):
			uv = _tile_paint(137)
			paint = Color.WHITE
		elif t in SAND_ART:
			uv = _tile_paint(t)
			paint = Color.WHITE
		elif t in SMALL:
			uv = Rect2(art_margin_x,64,32,32).grow(-.22)
		elif shadows.has(p):
			uv.position += Vector2(0,64)+Vector2(p-shadows[p])*16
		if _lookout_tree_margin(p):
			_lookout_tree_grade(p, uv, paint)
			continue
		if p.y == LOOKOUT_LIP_Z and _lookout_ledge(p):
			_lookout_grass(p, uv, paint)
			continue
		_patch(uv,a,a+Vector3.RIGHT,a+Vector3(1,0,1),a+Vector3.BACK,paint)
		if t in PATH_ART or t in [259,260,261]:
			_strip(_tile_paint(t),p.x,1.0,Vector2(high,p.y),Vector2(high,p.y+1))
	_finish().name = "CapeFloor"

func _heights() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for cell: Vector2i in _shelves:
		if _southern_cliffs.has(cell): continue
		var h := _height(cell)-.012
		for i in 4:
			var neighbor: Vector2i = cell+SIDES[i]
			var low := _height(neighbor)-.012
			if _limestone.get(neighbor,0)==232 and i in [1,3]:
				low-=STEP*.5
			if _stairs.has(neighbor):
				var ends: Vector2 = _stairs[neighbor]
				low = ends.y-.012
			if low>=h-.001 or (cell==MOUTH and i==2): continue
			if i == 2 and neighbor.y == LOOKOUT_LIP_Z:
				if _lookout_ledge(neighbor) or _lookout_tree_margin(neighbor):
					continue  # The ledge or the graded ground already closes the drop.
			if _apron_ramp(cell) and (_apron_ramp(neighbor) or i in [1,2]): continue
			if _apron_ramp(neighbor) and i==2: continue
			if _limestone.get(cell,0)==232 and i==2: continue
			var s: Vector2i = cell+CORNERS[(i+1)%4]
			var e: Vector2i = cell+CORNERS[i]
			var a := Vector3(s.x,h,s.y)
			var b := Vector3(e.x,h,e.y)
			var rock := 613 if _limestone.has(cell) else 124
			if _limestone.has(cell) and i in [1,3]: rock=579
			if cell in _red and i in [1,3]: rock=136
			if _sea.has(neighbor) and h<0: rock=292
			_rim(a,b,low,Vector3(SIDES[i].x,0,SIDES[i].y),rock)
	_finish().name = "Limestone"

func _rim(a: Vector3,b: Vector3,low: float,normal: Vector3,id: int) -> void:
	# Fixed corner vertices on each stone course; only the central folds
	# change depth. This gives the face relief without warping its crest.
	var courses := maxi(1,roundi((a.y-low)/STEP))
	var depth := (a.y-low)/courses
	var sample: Vector2 = _sources[id]
	for k in courses:
		var prev := PackedVector3Array()
		for j in 5:
			var f: float = [0.0,.14,.39,.80,1.0][j]
			var pull: float = [0.0,.04,-.025,.07,0.0][j]
			var drop := Vector3.DOWN*depth*(k+f)
			var row := PackedVector3Array([a+drop,(a+b)*.5+drop+normal*minf(depth*1.8,1.0)*pull,b+drop])
			if j>0:
				var shade: float = [1.0,1.12,.95,.88,.75][j]
				for side in 2:
					var ink := Rect2(sample+Vector2(side*8,(j-1)*4),Vector2(8,4)).grow(-.115)
					_patch(ink,prev[side],prev[side+1],row[side+1],row[side],Color(shade,shade,shade))
			prev=row

## This local preview uses two terrain courses, not a new wall prop on each
## blocked metatile. Adjacent sections share their rows all the way around
## the bends. Land-side filling returns to the original collision footprint.
func _south_coast_course(west: bool) -> void:
	var first := 64.0 if west else 70.0
	var last := 71.0 if west else float(map_height)
	var previous := PackedVector3Array()
	var count := roundi((last - first) * 8.0)
	var contour_depths := [0.0, .12, .40, .65, 1.0]
	var turns: Array[Vector2] = [Vector2(76, -1), Vector2(79, -1)]
	for i in range(count + 1):
		var z := first + float(i) / 8.0
		var seam := 0.0 if west else smoothstep(last - 1.0, last, z)
		var x := 9.0 if west else 12.0
		var floor_y := SOUTH_SAND
		var crest := BANK
		var back_y := BANK - .010
		var retreat := 0.0
		if west:
			retreat = smoothstep(70.30, 71.0, z)
			crest = lerpf(BANK, SOUTH_SAND + .004, retreat)
			back_y = lerpf(BANK - .010, SOUTH_SAND - .011, clampf(z - 70.0, 0.0, 1.0))
			back_y = minf(back_y, crest)
		else:
			floor_y = lerpf(BANK, SOUTH_SAND, clampf(z - 70.0, 0.0, 1.0))
			floor_y = lerpf(floor_y, WATER_LEVEL, smoothstep(73.65, 74.50, z))
			back_y = lerpf(BANK - .010, -.012, smoothstep(70.9, 71.65, z))
			crest = lerpf(crest, .46, seam)
		var toe := lerpf(floor_y - .025, -.23, seam)
		var relief := sin((z - first) * TAU * .95) * .018 * (1.0 - retreat) * (1.0 - seam)
		var ring := PackedVector3Array([
			Vector3(x + .29 * retreat - .08 * seam, toe, z),
			Vector3(x + lerpf(.12, .07, seam) + .22 * retreat,
				lerpf(lerpf(floor_y, crest, .28), .08, seam), z),
			Vector3(x + lerpf(.40, .42, seam) + .11 * retreat + relief,
				lerpf(lerpf(floor_y, crest, .76), .35, seam), z),
			Vector3(x + lerpf(.65, .67, seam) + .13 * retreat + relief, crest, z),
			Vector3(x + 1.0, lerpf(back_y, .018, seam), z),
		])
		if not west:
			for j in ring.size():
				ring[j] = CoastalCliff.course_point(ring[j], turns, contour_depths[j])
		if i > 0:
			var ink: Vector2 = _sources[378 if not west and z > 79.0 else 137]
			for j in 4:
				var uv := Rect2(ink + Vector2(3 + 3 * j, ((i - 1) % 8) * 2), Vector2(3, 2)).grow(-.06)
				_patch(uv, previous[j], previous[j + 1], ring[j + 1], ring[j])
			if west and retreat > 0.0:
				# The sculpted toe rounds back from a formerly all-rock tile.
				# Extend the adjoining sand to it so the corner cannot expose
				# the water plane or the clear background underneath.
				var sand_y := SOUTH_SAND - .012
				var sand_uv := Rect2(_sources[292] + Vector2(0, fposmod(previous[0].z, 1.0) * 16.0),
					Vector2((ring[0].x - x) * 16.0, 2.0)).grow(-.04)
				_patch(sand_uv, Vector3(x, sand_y, previous[0].z),
					Vector3(previous[0].x, sand_y, previous[0].z), Vector3(ring[0].x, sand_y, z),
					Vector3(x, sand_y, z))
			if not west:
				var row := floori(z - .06)
				var tile_x := 12 if row < 76 else (11 if row < 79 else 10)
				var edge := float(tile_x + 1)
				# Close from the curved rim to the full original ground grid,
				# using grass rather than an artificial separate cliff endcap.
				if minf(previous[4].x, ring[4].x) < edge - .0001:
					var grass_uv := Rect2(art_margin_x, 0, 16, 16).grow(-.2)
					var bank_floor := _height(Vector2i(tile_x + 1, row)) - .012
					var a := Vector3(edge, bank_floor, previous[4].z)
					var b := Vector3(edge, bank_floor, ring[4].z)
					_patch(grass_uv, previous[4], a, b, ring[4], Color(.83,.88,.89))
		if i == 0 and west:
			var ink: Vector2 = _sources[128]
			for j in 4:
				_patch(Rect2(ink + Vector2(4, 3), Vector2(3, 6)), ring[j], ring[j + 1],
					Vector3(ring[j + 1].x, toe, z), Vector3(ring[j].x, toe, z))
		previous = ring

func _coast_course_cell(p: Vector2i) -> bool:
	return (
		(p.x == 9 and p.y >= 64 and p.y <= 70)
		or (p.x == 12 and p.y >= 70 and p.y <= 75)
		or (p.x == 11 and p.y >= 76 and p.y <= 78)
		or (p.x == CoastalCliff.JOIN_X and p.y == map_height - 1)
	)

func _south_cliff_mesh() -> void:
	if _southern_cliffs.is_empty(): return
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector2i in _southern_cliffs:
		if _coast_course_cell(p): continue
		# Anchor the back of the buttress to the walkable inner shelf,
		# not the rock metatile’s wildcard elevation (0). The foot lines
		# up with the beach and reaches below water on exposed segments.
		var high := _height(p)
		var outer := p + Vector2i.LEFT
		var low := _height(outer) if _height(outer) < high and not _sea.has(outer) else WATER_LEVEL
		var sample: Vector2 = _sources[137]
		var relief := .55 if p.y < 79 else 1.0
		var lip := 0.0 if p.y < 79 else -.08
		var start := not _southern_cliffs.has(p + Vector2i.UP) or not is_equal_approx(_height(p + Vector2i.UP), high)
		var finish := not _southern_cliffs.has(p + Vector2i.DOWN) or not is_equal_approx(_height(p + Vector2i.DOWN), high)
		CoastalCliff.emit(_patch, Vector3(p.x, high, p.y), sample, low - .02 - high, relief, lip, start, finish)
	_south_coast_course(true)
	_south_coast_course(false)
	_finish().name = "SouthCoastalCliff"

func _treads() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector2i in _stairs:
		var ends: Vector2 = _stairs[p]
		var src: Vector2 = _sources[int(town.map_data.grid[p.y][p.x].metatile_id)]
		for i in 4:
			var y := lerpf(ends.x,ends.y,i*.25)
			var bottom := lerpf(ends.x,ends.y,(i+1)*.25)
			var z := p.y+i*.25
			_strip(Rect2(src+Vector2(0,i*4),Vector2(16,3)).grow(-.06),p.x,1,Vector2(y,z),Vector2(y,z+.25))
			_strip(Rect2(src+Vector2(0,i*4+3),Vector2(16,1)).grow(-.06),p.x,1,Vector2(y,z+.25),Vector2(bottom-.012,z+.25))
			for side: int in [-1,1]:
				if _stairs.has(p+Vector2i(side,0)): continue
				var a := Vector3(p.x+(.0 if side<0 else 1.0),y,z)
				var b := a+Vector3.BACK*.25
				var skirt := Vector3.DOWN*(y-ends.y+.05)
				_patch(_tile_paint(585),a,b,b+skirt,a+skirt)
	_finish().name = "Treads"

func _portal() -> void:
	# Deep trapezoidal cavity under the two source arch tiles 601/609.
	# Return the cut on the front face to the terrace, not onto its roof.
	var face := _tile_paint(613)
	var trim := _tile_paint(579)
	var black := Rect2(_sources[609]+Vector2(7.1,8.1),Vector2(.8,.8))
	var base := _height(MOUTH+Vector2i.DOWN)-.012
	var top := _height(MOUTH)-.012-base
	var foot := Vector3(MOUTH.x+.5,base,MOUTH.y+1)
	var arch := [Vector2(-.46,0),Vector2(-.46,.79),Vector2(-.32,1.08),Vector2(-.18,1.19),
		Vector2(.18,1.19),Vector2(.32,1.08),Vector2(.46,.79),Vector2(.46,0)]
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in arch.size()-1:
		var a: Vector2 = arch[i]
		var b: Vector2 = arch[i+1]
		var left := foot+Vector3(a.x,a.y,.008)
		var right := foot+Vector3(b.x,b.y,.008)
		var xl := clampf(a.x*1.32,-.5,.5)
		var xr := clampf(b.x*1.32,-.5,.5)
		var u := foot+Vector3(xl,0 if i==0 else top,.025)
		var v := foot+Vector3(xr,0 if i==6 else top,.025)
		_patch(trim,u,v,right,left,Color(1.10,1.07,1.01))
		_patch(face,left,right,right+Vector3.FORWARD*.69,left+Vector3.FORWARD*.69,Color(.58,.57,.62))
	_patch(black,foot+Vector3(-.51,top,-.63),foot+Vector3(.51,top,-.63),foot+Vector3(.51,0,-.63),foot+Vector3(-.51,0,-.63))
	_strip(black,MOUTH.x,1,Vector2(base,MOUTH.y),Vector2(base,MOUTH.y+.93))
	_strip(Rect2(_sources[609]+Vector2(.2,14.4),Vector2(15.6,1.5)),MOUTH.x,1,
		Vector2(base+.036,MOUTH.y+.93),Vector2(base+.016,MOUTH.y+1.04))
	# Let the stone frame carry the aperture, not a black texture
	# pasted on the cliff. Both cheeks are keyed out from its top rim.
	for side in [-1,1]:
		_block(foot+Vector3(.53*side,.39,.04),Vector3(.17,.81,.20),trim,face)
	for p: Vector2i in _limestone:
		if _limestone[p]!=520: continue
		var h := _height(p)
		var a := Vector3(p.x+.50,h-.43,p.y+1.03)
		_block(a,Vector3(.39,.43,.12),Rect2(_sources[520]+Vector2(5,7),Vector2(6,7)),trim)
	_finish().name = "MeteorFalls"

func _breakwater() -> void:
	# Same running sea shader and elevation as Rustboro. Remove the default
	# bank strip; this coast has an irregular, pixel-matched sand margin.
	_sources[393]=_sources[292]
	_water_mesh(self,_sea,_sources,true,CoastalCliff.ocean_apron(map_height))
	var sea := terrain.get_child(-2) as MeshInstance3D
	sea.name = "Ocean"
	(sea.material_override as ShaderMaterial).set_shader_parameter("wave_origin",Vector2(0,-map_height))
	terrain.get_child(-1).visible=false
	var reefs := _sea.duplicate()
	for p: Vector2i in reefs:
		if reefs[p]==338: reefs[p]=336
	_reefs(reefs)
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector2i in _sea:
		var t := int(_sea[p])
		if t==840:
			_rock(Vector3(p.x+1,WATER_LEVEL,p.y+1),.84,595,1.09)
		if t not in BEACH_EDGE and t not in [301,326,341,349]: continue
		var uv: Vector2 = _sources[t]
		# One closed strip per irregular sand pixel run. The tesselation
		# follows the GBA edge; wave shader remains visible below it.
		for z in 16:
			var l := 16
			var r := 0
			for x in 16:
				var color := art.get_pixelv(Vector2i(uv)+Vector2i(x,z))
				if color.r>color.b and color.a>.5:
					l=mini(l,x)
					r=x+1
			if r<=l: continue
			var sand := _sand_elevation(p)
			var a := Vector3(p.x+l/16.0,sand,p.y+z/16.0)
			var d := Vector3.BACK/16.0
			var b := a+Vector3.RIGHT*(r-l)/16.0
			var dip := Vector3.DOWN * maxf(.14, sand - WATER_LEVEL + .04)
			var paint := Rect2(uv+Vector2(l,z),Vector2(r-l,1)).grow(-.06)
			_patch(paint,a,b,b+d,a+d)
			_patch(paint,a+d,b+d,b+d+dip,a+d+dip)
			_patch(paint,a,b,b+dip,a+dip)
			_patch(paint,a,a+d,a+d+dip,a+dip)
			_patch(paint,b,b+d,b+d+dip,b+dip)
	_finish().name = "Coast"

func _rock(p: Vector3,r: float,t: int,h: float) -> void:
	var uv: Vector2 = _sources[t]
	var color := Rect2(uv+Vector2(4,5),Vector2(8,8))
	var prev := PackedVector3Array()
	for j in 4:
		var scale: float = [1.0,.94,.61,.27][j]
		var rise: float = [-.06,.29,.74,1.0][j]
		var row := PackedVector3Array()
		for k in 8:
			var phi := TAU*k/8+.25
			var radius := scale*r*(.94+.07*cos(k*1.92+p.x))
			row.append(p+Vector3(cos(phi)*radius-h*rise*.12,h*rise,sin(phi)*radius*.84))
		if j>0:
			for k in 8:
				var next := (k+1)%8
				var shade := .71+.11*j
				_patch(color,row[k],row[next],prev[next],prev[k],Color(shade,shade,shade))
		prev=row
	for k in 8:
		var apex := p+Vector3(-h*.12,h*1.03,0)
		_patch(color,prev[k],prev[(k+1)%8],apex,apex)

func _boulders() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in _stones:
		var t := int(town.map_data.grid[p.y][p.x].metatile_id)
		var large := t==595
		var offset := 1.0 if large else .5
		_rock(Vector3(p.x+offset,_height(p),p.y+offset),.92 if large else .48,t,.93 if large else .47)
	_finish().name = "Boulders"

func _walkway() -> void:
	var paint := Rect2(_sources[329]+Vector2(3,7),Vector2.ONE)
	var light := Rect2(_sources[329]+Vector2(3,4),Vector2.ONE)
	var foot := Rect2(_sources[329]+Vector2(3,13),Vector2.ONE)
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in _posts:
		var pos := Vector3(p.x+.5,0,p.y+.5)
		_block(pos+Vector3.UP*.33,Vector3(.20,.72,.20),paint,foot)
		_block(pos+Vector3.UP*.72,Vector3(.22,.065,.22),light,light)
		for dir: Vector2i in [Vector2i.RIGHT,Vector2i.DOWN]:
			if not _posts.has(p+dir): continue
			var v := Vector3(dir.x,0,dir.y)
			for h: float in [.14,.51]:
				_block(pos+v*.5+Vector3.UP*h,v*.92+Vector3(.10,.1,.10),paint,light)
	_finish().name="SteelFence"
	for sign_cell: Vector2i in [Vector2i(25,38),Vector2i(16,64)]:
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		_sign(sign_cell.x,sign_cell.y)
		var board := _finish()
		board.position.y=_height(sign_cell)
		board.name="TrailSign%d"%sign_cell.x
	for zone in [0.0,BANK]:
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p: Vector2i in _shelves:
			if _height(p)==zone and p.y>=0 and p.x<map_width and int(town.map_data.grid[p.y][p.x].metatile_id)==4:
				_blooms(p.x,p.y)
		_finish().position.y=zone

func _trees115() -> void:
	Forest.build_small(self,_saplings,_margin,"Narrow","NorthGrove")
	for child in terrain.get_children():
		if child is MultiMeshInstance3D and (child.name.begins_with("Narrow") or child.name.begins_with("NorthGrove")):
			child.position.y=BANK
	var upper: Array[Vector2i] = []
	var lower: Array[Vector2i] = []
	for p in trees:
		if _height(p)>0: upper.append(p)
		else: lower.append(p)
	Forest.build_broad(self,lower,"Round")
	Forest.build_broad(self,upper,"UpperRound")
	Forest.build_broad(self,_fringe,"Fringe")
	Forest.build_broad(self,[Vector2i(7,19)],"Hideaway")
	for child in terrain.get_children():
		if child is MultiMeshInstance3D and (child.name.begins_with("UpperRound") or child.name.begins_with("Hideaway")):
			child.position.y=BANK
	for child in terrain.get_children():
		if child is MultiMeshInstance3D and child.name.begins_with("Route101Grass"):
			child.position.y=BANK

func _sync_terrain(focus: Vector2) -> void:
	super(focus)
	for actor in town.entities.get_children():
		if not actors.has(actor) or not actors[actor].visible: continue
		var pos: Vector2 = actor.position/16.0
		var cell := Vector2i(pos.floor())
		if actor is GridActor and actor.is_jumping and _lookout_ledge((actor.cell + actor.target_cell) / 2):
			# The ledge tile isn't a standing surface. Interpolate the visual
			# baseline between the actual landings; the sprite still uses its
			# original Jump2 arc, distance, timing and collision checks.
			var origin := Vector2(actor.cell) + Vector2(.5, .5)
			var destination := Vector2(actor.target_cell) + Vector2(.5, .5)
			var t := clampf((pos - origin).dot(destination - origin) / origin.distance_squared_to(destination), 0.0, 1.0)
			actors[actor].position.y = lerpf(_height(actor.cell), _height(actor.target_cell), t)
		elif _stairs.has(cell):
			var flight: Vector2 = _stairs[cell]
			actors[actor].position.y=lerpf(flight.x,flight.y,fposmod(pos.y,1.0))
		elif _apron_ramp(cell):
			actors[actor].position.y=_ramp_level(pos)
		elif _limestone.get(cell,0)==232:
			actors[actor].position.y=_height(cell)-fposmod(pos.y,1.0)*STEP*.5
		elif cell==MOUTH:
			actors[actor].position.y=_height(MOUTH+Vector2i.DOWN)
		elif _shelves.has(cell):
			actors[actor].position.y=_height(cell)

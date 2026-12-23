extends "res://scenes/story/route_104_view.gd"
## 115's white limestone headland, the two tidal coves and Meteor Falls.
## Original General/Fallarbor metatiles provide paint; heights are presentation
## only. No new warp, collision, water crossing or substitute gameplay grid.

const Forest := preload("res://scenes/story/verdanturf_forest.gd")
const CoastalCliff := preload("res://scenes/story/coastal_cliff.gd")
const SAND := -.105
const SOUTH_SAND := -.025
const NORTH_BANK := .44
const BANK := .70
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
	[18,12,NORTH_BANK+2*STEP,NORTH_BANK+STEP], [18,13,NORTH_BANK+STEP,NORTH_BANK],
	[27,12,NORTH_BANK+2*STEP,NORTH_BANK+STEP], [11,33,NORTH_BANK,SAND],
	[24,42,BANK+STEP*2,BANK+STEP], [16,46,BANK,SAND], [26,48,BANK+STEP,BANK], [10,70,BANK,SOUTH_SAND],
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
				_shelves[p] = _shelf(p,t) + (BANK if y >= 30 else 0.0)
				if inside and t in [595,597]: _stones.append(p)
			elif t in RED_BANK and ((x >= 18 and x <= 21 and y >= 46 and y <= 60)
					or (x == 15 and y >= 39 and y <= 46)):
				# Sand under the opposing cape, including the two inside corners.
				_shelves[p] = _sand_elevation(p)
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
	var plateau: Array[Vector2i] = []
	var lookout: Array[Vector2i] = []
	for idx in range(ledges.size() - 1, -1, -1):
		var p := ledges[idx]
		if _lookout_ledge(p):
			lookout.append(p)
			ledges.remove_at(idx)
		elif _height(p) == BANK:
			plateau.append(p)
			ledges.remove_at(idx)
	_ledges(ledges)
	if not plateau.is_empty():
		_ledges(plateau,-.013)
		terrain.get_child(-1).position.y = BANK
	if not lookout.is_empty():
		_ledges(lookout, -.013)
		var lip := terrain.get_child(-1) as MeshInstance3D
		lip.name = &"LookoutLedge"
		lip.position.y = BANK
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
	if p.y<=32: return NORTH_BANK
	if p.x >= 16 and p.y >= 40 and p.y < 61: return BANK
	if p.y >= 61 and p.x >= 10:
		return _south_level(p.y+.5)
	return 0.0

func _bank_height(p: Vector2i) -> float:
	return NORTH_BANK+.08 if p.y<=33 else .12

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
		if t==232: return NORTH_BANK+STEP*2.0+STEP*(10-y)*.5
		if t in [810,811,818,819]: n=3
		if t==520 or (y in [7,8] and x in [22,23,24]): n=3
		return NORTH_BANK+n*STEP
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
		return NORTH_BANK+n*STEP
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

# Both sides of the jump ledges sit on the same lawn. Return to city
# grade between the last two rows of ledges, clear of their footprints.
func _south_level(z: float) -> float:
	return BANK * clampf((75.0-z)*.5,0.0,1.0)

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

func _ground115() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector2i in _shelves:
		if _southern_cliffs.has(p) and p.y >= 65: continue
		var high := _height(p)
		var a := Vector3(p.x,high-.012,p.y)
		var uv := Rect2(art_margin_x,0,16,16).grow(-.2)
		var paint := Color(.83,.88,.89)
		var t := int(town.map_data.grid[p.y][p.x].metatile_id) if p.y>=0 and p.x<map_width else _apron(p)
		if _southern_cliffs.has(p) or (t in RED_BANK and high < 0):
			high = _sand_elevation(p)
			a.y = high - .012
			t = 292
		if t==232:
			var z := float(p.y)
			_strip(_tile_paint(232),p.x,1,Vector2(high,z),Vector2(high-STEP*.5,z+1))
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
		if p.y in [73,74] and p.x >= 13:
			_strip(uv,p.x,1,Vector2(_south_level(p.y)-.012,p.y),
				Vector2(_south_level(p.y+1)-.012,p.y+1),paint)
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
			if i==2 and cell.x>=13 and cell.y in [72,73,74]: continue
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
	var first := 65.0 if west else 70.0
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
		var back_y := BANK - .012
		var retreat := 0.0
		if west:
			retreat = smoothstep(70.30, 71.0, z)
			crest = lerpf(BANK, SOUTH_SAND + .004, retreat)
			back_y = lerpf(BANK - .010, SOUTH_SAND - .011, clampf(z - 70.0, 0.0, 1.0))
			back_y = minf(back_y, crest)
		else:
			floor_y = lerpf(BANK, SOUTH_SAND, clampf(z - 70.0, 0.0, 1.0))
			floor_y = lerpf(floor_y, WATER_LEVEL, smoothstep(73.65, 74.50, z))
			back_y = _south_level(z) - .012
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
			if west:
				_sand_contact(previous[0], ring[0], Vector3.LEFT * .16)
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
		previous = ring

# A narrow two-tone contact shadow on dry sand. Follow the actual toe,
# including the rounded strip beside the bottom tread.
func _sand_contact(a: Vector3, b: Vector3, outward: Vector3) -> void:
	var sand := Rect2(_sources[292]+Vector2(5,5),Vector2(3,3))
	a.y += .016
	b.y += .016
	var mid := outward * .38
	_patch(sand,a+outward,a+mid,b+mid,b+outward,Color(.94,.90,.84))
	_patch(sand,a+mid,a,b,b+mid,Color(.80,.71,.67))

# Sweep from the sand to the exact polygon of the grass floor. Each bend
# follows a quadratic arc outside and converges to the grid corner inside.
# Offsets are diagonal so a horizontal shelf and a vertical face share
# the same vertices even where the source has no horizontal rock tiles.
func _cape_wall(path: PackedVector2Array, facing_south: bool) -> void:
	var previous := PackedVector3Array()
	var distance := 0.0
	var offset := Vector2(-1, 1 if facing_south else -.48)
	var depths := [0.0, .12, .40, .65, 1.0]
	var shades := [.62, .81, .97, 1.06]
	var ink: Vector2 = _sources[137]
	for k in range(path.size() - 1):
		var axis := (path[k + 1] - path[k]).normalized()
		var length := path[k].distance_to(path[k + 1])
		var incoming := (path[k] - path[k - 1]).normalized() if k > 0 else axis
		var steps := roundi(length * 8)
		# Extra samples around the elbow leave a straight middle even
		# on the one-cell return. The inner edge stays on the grass grid.
		for n in range(-5 if k > 0 else 0, steps + 1):
			var center := path[k] + axis * (maxi(n, 0) / 8.0)
			var toe := center + offset
			var radius := .40
			if n <= 0 and k > 0:
				var f := (n + 6) / 6.0
				toe += (-incoming * (1.0-f) * (1.0-f) + axis * f * f) * radius
			else:
				var start := radius if k > 0 else 0.0
				var end := length - (radius if k < path.size()-2 else 0.0)
				toe = path[k] + offset + axis * lerpf(start, end, float(n)/steps)
			if k == 0 and facing_south:
				toe.y -= 1.0 - smoothstep(46.0,48.0,center.y)
			elif k == 0:
				toe.x += maxf(0.0,1.0-(22.0-center.x)*.5)
			if k == path.size()-2:
				toe.y = lerpf(toe.y, center.y, smoothstep(length-1.0,length,center.y-path[k].y))
			var sand := lerpf(SAND, SOUTH_SAND, smoothstep(59.0,60.0,center.y))
			var top := BANK
			var back := BANK - .012
			if facing_south:
				var level := BANK
				if center.x == 16.0:
					level *= smoothstep(39.0,40.0,center.y)
					var turn := smoothstep(46.35,47.0,center.y)
					toe.x += turn*.34
					level = lerpf(level,SAND,turn)
				back = level-.012
				top = level + .035
			var ring := PackedVector3Array()
			var levels := [sand-.025, lerpf(sand,top,.28), lerpf(sand,top,.76), top, back]
			if not facing_south:
				# Keep a sunlit shoulder visible on the camera-away runs.
				var north := 1.0 - absf(axis.y) if n >= 0 else lerpf(absf(incoming.x),absf(axis.x),(n+6.0)/6.0)
				levels[2] = lerpf(levels[2],top-.018,north)
			for j in 5:
				var depth: float = depths[j]
				if facing_south:
					depth = [0.0,.075,.24,.61,1.0][j]
					if j in [2,3]: depth += .032*sin(distance*TAU)
				var pos := toe.lerp(center, depth)
				ring.append(Vector3(pos.x, levels[j], pos.y))
			# Break up the turf line in eighth-cell tufts, sharing the
			# underlying stone vertices instead of overlaying a decal.
			var fringe := .20 + .14 * sin(center.x*37.0 + center.y*23.0)
			ring.insert(4,ring[4].lerp(ring[3],fringe))
			if not previous.is_empty():
				var turf := Rect2(art_margin_x+2,2,2,2)
				_patch(turf,previous[4],previous[5],ring[5],ring[4],Color(.70,.78,.75))
				if not facing_south:
					_sand_contact(previous[0],ring[0],Vector3(-.16,0,-.08))
				elif center.y < 55.0:
					_sand_contact(previous[0],ring[0],Vector3(-.16,0,.16))
				var span := previous[2].distance_to(ring[2])
				for j in 4:
					var uv := Rect2(ink + Vector2(3+3*j, fposmod(distance,1.0)*13.0),
						Vector2(3,clampf(span*16.0,.3,3.0))).grow(-.06)
					var light: float = shades[j]
					_patch(uv,previous[j],previous[j+1],ring[j+1],ring[j],Color(light,light,light))
				distance += span
			if (k == 0 and n == 0) or (facing_south and k == path.size()-2 and n == steps):
				for j in range(ring.size()-1):
					var a := ring[j]
					var b := ring[j+1]
					_patch(Rect2(ink+Vector2(4,3),Vector2(3,6)),a,b,
						Vector3(b.x,sand-.025,b.z),Vector3(a.x,sand-.025,a.z))
			previous = ring

func _south_cliff_mesh() -> void:
	if _southern_cliffs.is_empty(): return
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_cape_wall(PackedVector2Array([Vector2(22,61),Vector2(15,61),Vector2(15,62),
		Vector2(12,62),Vector2(12,64),Vector2(10,64),Vector2(10,65)]),false)
	_cape_wall(PackedVector2Array([Vector2(16,39),Vector2(16,47)]),true)
	_cape_wall(PackedVector2Array([Vector2(19,46),Vector2(19,52),Vector2(20,52),
		Vector2(20,53),Vector2(22,53),Vector2(22,61)]),true)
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
			if p.y not in [42,46,48,70]:
				_strip(Rect2(src+Vector2(0,i*4),Vector2(16,3)).grow(-.06),p.x,1,Vector2(y,z),Vector2(y,z+.25))
				_strip(Rect2(src+Vector2(0,i*4+3),Vector2(16,1)).grow(-.06),p.x,1,Vector2(y,z+.25),Vector2(bottom-.012,z+.25))
			else:
				# Four stone slabs. Each nose projects past its recessed riser.
				var tread := Rect2(src+Vector2(0,i*4),Vector2(16,2)).grow(-.10)
				var face := Rect2(src+Vector2(0,i*4+2),Vector2(16,2)).grow(-.10)
				var edge := z+.25
				var lip := minf(.038,(y-bottom)*.28)
				_strip(tread,p.x,1,Vector2(y,z),Vector2(y,edge+.025))
				_strip(tread,p.x,1,Vector2(y,edge+.025),Vector2(y-lip,edge+.025),Color(.89,.88,.86))
				_strip(face,p.x,1,Vector2(y-lip,edge+.025),Vector2(y-lip,edge),Color(.46,.43,.43))
				_strip(face,p.x,1,Vector2(y-lip,edge),Vector2(bottom-.012,edge),Color(.81,.79,.78))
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
		var pos := Vector3(p.x+.5,_height(p),p.y+.5)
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
	for zone in [0.0,NORTH_BANK,BANK]:
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p: Vector2i in _shelves:
			if _height(p)==zone and p.y>=0 and p.x<map_width and int(town.map_data.grid[p.y][p.x].metatile_id)==4:
				_blooms(p.x,p.y)
		_finish().position.y=zone

func _trees115() -> void:
	Forest.build_small(self,_saplings,_margin,"Narrow","NorthGrove")
	for child in terrain.get_children():
		if child is MultiMeshInstance3D and (child.name.begins_with("Narrow") or child.name.begins_with("NorthGrove")):
			child.position.y=NORTH_BANK
	var upper: Array[Vector2i] = []
	var lower: Array[Vector2i] = []
	var lookout: Array[Vector2i] = []
	var slope: Array[Vector2i] = []
	for p in trees:
		if p.y == 73:
			slope.append(p)
			continue
		if p.y >= 74:
			lower.append(p)
			continue
		if _height(p)==BANK: lookout.append(p)
		elif _height(p)>0: upper.append(p)
		else: lower.append(p)
	Forest.build_broad(self,slope,"SouthGrade")
	Forest.build_broad(self,lookout,"LookoutRound")
	Forest.build_broad(self,lower,"Round")
	Forest.build_broad(self,upper,"UpperRound")
	Forest.build_broad(self,_fringe,"Fringe")
	Forest.build_broad(self,[Vector2i(7,19)],"Hideaway")
	for child in terrain.get_children():
		if child is MultiMeshInstance3D and child.name.begins_with("SouthGrade"):
			child.position.y=_south_level(74.5)
		elif child is MultiMeshInstance3D and child.name.begins_with("LookoutRound"):
			child.position.y=BANK
		elif child is MultiMeshInstance3D and (child.name.begins_with("UpperRound") or child.name.begins_with("Hideaway")):
			child.position.y=NORTH_BANK
	for child in terrain.get_children():
		if child is MultiMeshInstance3D and child.name.begins_with("Route101Grass"):
			child.position.y=NORTH_BANK

func _sync_terrain(focus: Vector2) -> void:
	super(focus)
	for actor in town.entities.get_children():
		if not actors.has(actor) or not actors[actor].visible: continue
		var pos: Vector2 = actor.position/16.0
		var cell := Vector2i(pos.floor())
		if actor is GridActor and actor.is_jumping and actor.cell.y >= 68:
			var origin := Vector2(actor.cell) + Vector2(.5, .5)
			var destination := Vector2(actor.target_cell) + Vector2(.5, .5)
			var t := clampf((pos - origin).dot(destination - origin) / origin.distance_squared_to(destination), 0.0, 1.0)
			actors[actor].position.y = lerpf(_height(actor.cell), _height(actor.target_cell), t)
		elif _stairs.has(cell):
			var flight: Vector2 = _stairs[cell]
			actors[actor].position.y=lerpf(flight.x,flight.y,fposmod(pos.y,1.0))
		elif cell.y in [73,74] and cell.x >= 13:
			actors[actor].position.y=_south_level(pos.y)
		elif _limestone.get(cell,0)==232:
			actors[actor].position.y=_height(cell)-fposmod(pos.y,1.0)*STEP*.5
		elif cell==MOUTH:
			actors[actor].position.y=_height(MOUTH+Vector2i.DOWN)
		elif _shelves.has(cell):
			actors[actor].position.y=_height(cell)

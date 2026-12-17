extends "res://scenes/story/petalburg_city.gd"
## Rustboro's stone buildings, seafront and ironwork. Positions and UVs are
## local to the existing 40 × 60 DataMap. No extra colliders or warp logic.
##
## Rectangles include the entire source drawing, not just the foundation.
## Devon has two warp cells but one portico; the east tower has no entrance.
const CoastalCliff := preload("res://scenes/story/coastal_cliff.gd")
const BLOCKS := {
	"rustboro_devon_1f": Rect2i(7, 7, 10, 9),
	"rustboro_gym": Rect2i(24, 15, 6, 5),
	"rustboro_house_1": Rect2i(31, 15, 5, 5),
	"rustboro_house_2": Rect2i(28, 24, 5, 5),
	"rustboro_flat_1_1f": Rect2i(9, 25, 9, 6),
	"rustboro_school": Rect2i(24, 30, 7, 5),
	"rustboro_cutters_house": Rect2i(7, 34, 5, 5),
	"rustboro_center": Rect2i(15, 35, 4, 4),
	"rustboro_tower": Rect2i(31, 39, 4, 8),
	"rustboro_mart": Rect2i(15, 42, 4, 4),
	"rustboro_house_3": Rect2i(24, 42, 6, 5),
	"rustboro_flat_2_1f": Rect2i(3, 43, 7, 9),
}
const PAVING := Vector2(19, 8) * 16
const STONE_PITCH := .076
const DEVON_PITCH := .074
const SEAWALL := [373, 378]
# The long natural west bank starts below the large source break at row 5.
# Leave x=10/rows 0–4 in its original mesh so the Route 115 edge stays exact.
const WEST_COURSE_FIRST := 6
const WEST_COURSE_LAST := 34
const WEST_COURSE_X := 5
const WEST_COURSE_TURNS: Array[Vector2] = [
	Vector2(18, -1), Vector2(23, -1), Vector2(27, -1), Vector2(30, -1),
]
const COAST_WATER := [336, 337, 344, 345, 368]
const FENCE := [679, 695, 702, 703, 710, 711, 717, 725, 727, 732, 734, 735,
	742, 743, 745, 748, 764, 789, 792, 793, 794, 795, 797, 800, 801, 812, 813,
	823, 830, 831, 850]
const ROAD := [94, 272, 274, 736, 737, 744, 746, 753, 754, 760, 761, 762, 768, 770, 776, 777, 778]
# Local half-open row interval occupied by Route 116 in the shared world.
# Standalone previews retain the original scenic east apron.
var clip_east_rows := Vector2i.ZERO
var _lights: Array[MeshInstance3D] = []
var _jet: MeshInstance3D

func _covered_by_route_116(y: int) -> bool:
	# The route already supplies its ground and paired trees for another
	# sixteen rows south of the seam. Never plant a second copy there.
	return clip_east_rows != Vector2i.ZERO and y >= clip_east_rows.x and y < clip_east_rows.y + 16

func _collect_trees() -> void:
	trees.clear()
	shadows.clear()
	var grid: Array = town.map_data.grid
	# The last row includes the top of a tree whose lower half belongs
	# to Route 104. Only the map with the top pair places the tree.
	for y in map_height:
		for x in map_width - 1:
			if TREE_TOP_LEFT.has(int(grid[y][x].metatile_id)) and TREE_TOP_RIGHT.has(int(grid[y][x + 1].metatile_id)):
				trees.append(Vector2i(x, y))
	# Staggered crowns at the north edge have only their lower half on-map.
	for x in map_width - 1:
		if int(grid[0][x].metatile_id) == 476:
			trees.append(Vector2i(x, -1))
	# Margins never cross Route 104 at the south edge. Leave both the
	# northern track and the Route 116 exit at the east free of trunks.
	for y in range(0 if clip_north else -20, map_height, 2):
		for x in range(-18, map_width + 18, 2):
			if y < 0:
				if x < 12 or (x >= 18 and x < 24) or (y == -2 and x >= 12 and x < 38):
					continue
			elif x < 0:
				if y < 34:
					continue
			elif x < map_width or y in [8, 10] or _covered_by_route_116(y):
				continue
			trees.append(Vector2i(x, y))
	for anchor in trees:
		for dy in 2:
			for dx in 2:
				shadows[anchor + Vector2i(dx, dy)] = anchor

func _build_environment() -> void:
	# Keep tall, overlapping parapets legible without whitening the actor.
	faded.albedo_color.a = .105
	for kind: String in BLOCKS:
		var area: Rect2i = BLOCKS[kind]
		_source = Vector2(area.position) * 16
		var model := MeshInstance3D.new() if kind == "rustboro_house_2" else null
		if model:
			model.mesh = terrain.get_node("rustboro_house_1").mesh
			model.material_override = material
			model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
			terrain.add_child(model)
		else:
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			match kind:
				"rustboro_gym": _gym()
				"rustboro_mart", "rustboro_center": _public_building(kind == "rustboro_center")
				"rustboro_devon_1f": _devon()
				_: _stone_building(area)
			model = _finish()
		model.name = kind
		var bounds := model.mesh.get_aabb()
		# Only the visible roof and facade take depth. In the tall sprites,
		# the upper rows are a projection above that facade, not more roof.
		var depth := 5.0 if kind == "rustboro_gym" else (3.0 if area.size.y == 4 else 4.0)
		model.position = Vector3(area.position.x, 0, area.end.y - depth)
		var rear := model.position.z - bounds.size.y * 1.08
		occluders[model] = Rect2(area.position.x - .24, rear, area.size.x + .48, model.position.z - rear + .12)
	_streets()
	_fountain()
	_forest()

# All stone houses use the same 48 pixel roof cut. The windows and entrance
# are independent of the roof width: e.g. the 7-bay south block has a door
# off-centre and four rows of windows with a blank course between pairs.
func _stone_building(area: Rect2i) -> void:
	var width := area.size.x
	var pixels := width * 16
	var rows := area.size.y * 16
	var high := (rows - 48) * STONE_PITCH
	var olive := _tile_at(area.position) == 544
	var wall := _uv(8, 48, 8, 16)
	var dark := _uv(1, 48)
	var stone := _uv(4, 48)
	var foot := _uv(10, rows - 5)
	var mid := width * .5
	_block(Vector3(mid, high * .5, 1.94), Vector3(width - .22, high, 3.63),
		_uv(2, 48, pixels - 4, rows - 48), wall)
	_block(Vector3(mid, .285, 1.96), Vector3(width - .045, .57, 3.73),
		_uv(1, rows - 8, pixels - 2, 8), foot)
	for side: int in [0, 1]:
		var x := width - .264 if side else .264
		var moulding := _uv(pixels - 8 if side else 1, 48, 7, 12)
		for z: float in [.24, 3.61]:
			_block(Vector3(x, high * .5 + .245, z), Vector3(.427, high - .49, .42), moulding, stone)
	# Wrap the same brickwork around the sides at the native pixel scale.
	for x: float in [.108, width - .108]:
		for row in range(3, area.size.y):
			var h := (area.size.y - row) * 16 * STONE_PITCH
			for column in 3:
				var upper := Vector3(x, h, .44 + column * 1.04)
				var lower := upper - Vector3.UP * (16 if row + 1 < area.size.y else 8) * STONE_PITCH
				_patch(wall, upper, upper + Vector3.BACK * 1.04, lower + Vector3.BACK * 1.04, lower)
	for y in range(3, area.size.y):
		for x in width:
			var tile := _tile_at(area.position + Vector2i(x, y))
			if tile in [570, 578]:
				var px := x * 16 + 2
				var py := y * 16
				_stone_detail(px, py, 12, 16, .093, rows, foot)
				if olive:
					_stone_detail(px + 1, py + 13, 10, 3, .17, rows, foot)
					_stone_detail(px + 2, py + 6, 8, 1, .135, rows, foot)
					for dx in [0, 10]:
						_stone_detail(px + dx, py + 4, 2, 10, .119, rows, stone)
				else:
					_stone_detail(px + 5, py + 5, 2, 10, .143, rows, dark)
					_stone_detail(px + 1, py + 9, 10, 1, .152, rows, dark)
					_stone_detail(px, py + 3, 12, 2, .18, rows, stone)
					_stone_detail(px + 2, py + 1, 8, 2, .145, rows, stone)
			elif tile in [559, 543]:
				_stone_detail(x * 16, rows - 20, 16, 20, .153, rows, dark)
				for jamb in [0, 13]:
					_stone_detail(x * 16 + jamb, rows - 20, 3, 20, .198, rows, foot)
				_stone_detail(x * 16, rows - 3, 16, 3, .243, rows, foot)
	if olive:
		_terrace(width, high, _tile_at(area.position + Vector2i(width - 1, 0)) == 547)
	else:
		_silver_roof(width, high)

func _stone_detail(x: int, y: int, w: int, h: int, depth: float, rows: int, edge: Rect2) -> void:
	var center := Vector3((x + w * .5) / 16, (rows - y - h * .5) * STONE_PITCH, 3.75 + depth * .5)
	_block(center, Vector3(w / 16.0, h * STONE_PITCH, depth), _uv(x, y, w, h), edge)

func _terrace(width: int, h: float, vent: bool) -> void:
	var dark := _uv(0, 4)
	var light := _uv(1, 6)
	var stone := _uv(4, 4)
	var trim := _uv(10, 41)
	var mid := width * .5
	_block(Vector3(mid, h + .19, 2), Vector3(width, .4, 3.95), _uv(0, 40, width * 16, 8), trim)
	# Tile in 8px diamonds across the whole deck, even beneath the chimney.
	# Do not sample the baked chimney shadow or flatten its drawing on top.
	for i in range(1, width * 2 - 1):
		var a := Vector3(i * .5, h + .395, .33)
		var b := a + Vector3.BACK * 3.29
		_patch(_uv(8, 8, 8, 26), a, a + Vector3.RIGHT * .5, b + Vector3.RIGHT * .5, b, Color(.907, .92, .94))
	for x: float in [.25, width - .25]:
		_block(Vector3(x, h + .45, 2), Vector3(.51, .15, 3.93), stone, stone)
		_block(Vector3(x, h + .52, 2), Vector3(.112, .073, 3.88), light, light)
	for z: float in [.22, 3.785]:
		_block(Vector3(mid, h + .464, z), Vector3(width - .04, .174, .39), _uv(2, 37, 18, 3), stone)
		_block(Vector3(mid, h + .559, z), Vector3(width - .33, .033, .092), light, light)
	if vent:
		var base := Vector3(width - .87, h + .4, 1.05)
		var metal := _uv(width * 16 - 13, 19)
		_block(base + Vector3.UP * .084, Vector3(1.05, .174, 1.09), dark, dark)
		_block(base + Vector3.UP * .385, Vector3(1.19, .535, 1.17), _uv(width * 16 - 24, 16, 20, 6), metal)
		_block(base + Vector3.UP * .657, Vector3(1.21, .082, 1.19), trim, dark)
		for side: int in [-1, 1]:
			_block(base + Vector3(side * .438, .80, 0), Vector3(.278, .285, 1.17), metal, stone)
			_block(base + Vector3(0, .8, side * .444), Vector3(.6, .285, .28), metal, stone)
			_block(base + Vector3(side * .44, .964, 0), Vector3(.071, .054, 1.04), light, light)
			_block(base + Vector3(0, .967, side * .485), Vector3(.85, .046, .071), light, light)

func _silver_roof(width: int, h: float) -> void:
	var dark := _uv(1, 45)
	var bright := _uv(8, 2)
	var zinc := _uv(5, 8)
	var edge := _uv(3, 42)
	var mid := width * .5
	_block(Vector3(mid, h + .12, 2), Vector3(width, .28, 4), _uv(0, 41, width * 16, 7), edge)
	# Shallow standing roof: eight stepped courses, a raised rolled edge and
	# individual eave brackets. The rear ridge is not a second front eave.
	for row in 8:
		var front := .33 + (row + 1) * .435
		var y := h + .28 + .046 * (7 - row)
		var a := Vector3(.287, y + .024, front - .435)
		var b := Vector3(.287, y, front)
		var span := Vector3.RIGHT * (width - .574)
		_patch(_uv(5, 6 + 4 * row, width * 16 - 10, 4), a, a + span, b + span, b,
			Color(.895, .91, .94))
		_strip(edge, .287, width - .574, Vector2(y, front), Vector2(y - .033, front))
	for x: float in [.153, width - .153]:
		_block(Vector3(x, h + .272, 2), Vector3(.306, .064, 3.98), dark, dark)
		var pos := Vector3(x, h + .504, 2)
		var slope := Vector3(0, -.199, 1.963)
		var span := Vector3.RIGHT * .15
		var left := pos - slope - span
		var right := pos + slope - span
		_patch(zinc, left, left + 2 * span, right + 2 * span, right)
		for dx in [Vector3.ZERO, 2 * span]:
			_patch(edge, left + dx, right + dx, right + dx - Vector3.UP * .036,
				left + dx - Vector3.UP * .42)
	_block(Vector3(mid, h + .45, .19), Vector3(width - .14, .512, .345), dark, zinc)
	_block(Vector3(mid, h + .221, 3.887), Vector3(width - .13, .192, .215), edge, zinc)
	for bay in range(1, width * 2 - 1):
		var x := bay * .5 + .25
		_block(Vector3(x, h + .18, 3.962), Vector3(.249, .326, .226), _uv(10, 40, 4, 6), edge)
		_block(Vector3(x, h + .707, .20), Vector3(.25, .11, .35), _uv(8, 3, 4, 3), bright)

# Devon has two recessed wings with lancets, an advanced two-bay portal
# and a raised central roof edged in blue, not a single giant rectangle.
func _devon() -> void:
	var ink := _uv(0, 43)
	var warm := _uv(8, 40)
	var cream := _uv(3, 16)
	var trim := _uv(4, 47)
	var brass := _uv(13, 42)
	var pale := _uv(16, 10)
	var middle := _uv(52, 1)
	const WING := 2.79
	var roof := 88 * DEVON_PITCH
	for x: int in [0, 112]:
		var center := x / 16.0 + 1.5
		_block(Vector3(center, roof * .5, 1.47), Vector3(2.90, roof, 2.64),
			_uv(x + 1, 40, 46, 88), _uv(8, 40, 8, 16))
		# Repeat the 8px brick motif instead of magnifying a single tile
		# across three storeys. Floor cornices wrap around each side.
		var side_x := .047 if x == 0 else 9.953
		for course in 11:
			for panel in 5:
				var a := Vector3(side_x, roof - course * 8 * DEVON_PITCH, .15 + .528 * panel)
				var b := a + Vector3.DOWN * (8 * DEVON_PITCH)
				_patch(_uv(8, 40, 8, 8), a, a + Vector3.BACK * .528, b + Vector3.BACK * .528,
					b, Color(.7, .75, .86))
		for row: int in [40, 72]:
			for bay: int in [16, 40] if x == 0 else [120, 136]:
				_devon_panel(bay, row, 8, 16, WING, .061, trim, 128)
				_devon_panel(bay, row + 15, 8, 2, WING, .104, brass, 128)
			_devon_panel(8 if x == 0 else 112, row + 16, 40, 6, WING, .096, trim, 128)
		for bay in range(8 if x == 0 else 112, 48 if x == 0 else 152, 8):
			_devon_panel(bay, 104, 8, 8, WING, .064, brass, 128)
		var col := x + (40 if x else 0)
		_devon_panel(col, 40, 8, 80, WING, .135, trim, 128)
		for row: int in [32, 64, 92, 119]:
			var y := (128 - row - 4) * DEVON_PITCH
			_block(Vector3(center, y, 1.51), Vector3(3, 8 * DEVON_PITCH, 2.89), _uv(x, row, 48, 8), trim)
		# White outer rim, honeycomb top and stepped ledge.
		_block(Vector3(center, roof + .57, 1.49), Vector3(3, .19, 2.93), trim, cream)
		_block(Vector3(center, roof + .665, 1.5), Vector3(2.64, .09, 2.47), pale, trim)
		_strip(_uv(7 if x == 0 else 113, 8, 40, 19), center - 1.22, 2.44,
			Vector2(roof + .718, .35), Vector2(roof + .718, 2.63))
		for side: int in [-1, 1]:
			_block(Vector3(center + 1.404 * side, roof + .691, 1.49), Vector3(.154, .104, 2.89), pale, cream)
			_block(Vector3(center, roof + .705, 1.49 + 1.328 * side), Vector3(2.744, .119, .179), trim, cream)
	const PORCH := 3.74
	# The dark double doorway sits a step behind the arch ring. The
	# arcade is open in front of each warp; no fake door in the middle.
	_block(Vector3(5, roof * .5, 1.817), Vector3(4, roof, 3.48), _uv(48, 56, 64, 88), warm)
	_block(Vector3(5, roof * .5 + .89, 3.638), Vector3(4, roof - 1.78, .204), _uv(48, 56, 64, 64), brass)
	for bay: int in [64, 80]:
		var center := bay / 16.0 + .5
		_block(Vector3(center, .91, 3.60), Vector3(1, 1.82, .096), _uv(bay, 120, 16, 24), ink)
		_block(Vector3(center, .066, 3.80), Vector3(.79, .132, .43), trim, trim)
		for side: int in [-1, 1]:
			var impost := Vector3(center + .435 * side, .623, 3.788)
			_block(impost, Vector3(.125, 1.246, .287), warm, brass)
			for i in 5:
				var a := (i * PI * .1)
				var b := ((i + 1) * PI * .1)
				var left := Vector3(center + side * .371 * cos(a), 1.242 + .444 * sin(a), 3.932)
				var right := Vector3(center + side * .371 * cos(b), 1.242 + .444 * sin(b), 3.932)
				var upper_a := Vector3(left.x, 1.793, left.z)
				var upper_b := Vector3(right.x, 1.793, right.z)
				_patch(warm, upper_a, upper_b, right, left)
				_patch(brass, left, right, right + Vector3.FORWARD * .29, left + Vector3.FORWARD * .29)
			_block(Vector3(center + side * .431, 1.51, 3.788), Vector3(.13, .57, .285), warm, brass)
	for x in [48, 96]:
		_devon_panel(x, 120, 16, 24, 3.544, .3, warm)
	for x in [48, 104]:
		_devon_panel(x, 56, 8, 88, 3.52, .424, trim)
	for row in [56, 88]:
		for x in [61, 77, 93]:
			_devon_panel(x, row, 7, 24, PORCH, .142, trim)
			_devon_panel(x - 1, row + 19, 9, 5, PORCH, .196, pale)
	for row in [48, 80, 112]:
		_devon_panel(48, row, 64, 8, PORCH, .273, trim)
	# Raised slate rim with moulded returns. The roof ornament is modelled
	# in relief at the front instead of stretching the crest across the deck.
	_block(Vector3(5, roof + .31, 1.98), Vector3(4.01, .62, 3.92), _uv(48, 48, 64, 8), trim)
	_block(Vector3(5, roof + .784, 2), Vector3(3.87, .37, 3.808), _uv(49, 42, 62, 6), ink)
	_strip(_uv(56, 8, 48, 24), 3.31, 3.38, Vector2(roof + .974, .366), Vector2(roof + .974, 3.59))
	for side: int in [-1, 1]:
		_block(Vector3(5 + side * 1.74, roof + 1, 2), Vector3(.245, .204, 3.694), ink, middle)
		_block(Vector3(5, roof + 1.018, 2 + side * 1.683), Vector3(3.58, .196, .256), ink, middle)
		_block(Vector3(5 + side * 1.76, roof + 1.104, 2), Vector3(.084, .053, 3.534), middle, middle)
		_block(Vector3(5, roof + 1.115, 2 + side * 1.71), Vector3(3.51, .061, .097), middle, middle)
	# The crest's two raised lobes leave a notch between them. Strip
	# widths follow the 16x16 stone relief, excluding the roof behind it.
	for left: int in [72, 82]:
		_block(Vector3((left + 3) / 16.0, roof + 1.258, 3.875), Vector3(.375, .29, .193),
			_uv(left, 34, 6, 5), trim)
		_block(Vector3((left + 3) / 16.0, roof + 1.447, 3.875), Vector3(.19, .11, .157),
			_uv(left + 1, 32, 3, 2), trim)
	_block(Vector3(5, roof + .92, 3.907), Vector3(.63, .607, .226), _uv(75, 37, 10, 10), brass)

func _devon_panel(x: int, y: int, w: int, h: int, z: float, depth: float, edge: Rect2, bottom := 144) -> void:
	var center := Vector3((x + w * .5) / 16, (bottom - y - h * .5) * DEVON_PITCH, z + depth * .5 - .005)
	_block(center, Vector3(w / 16.0, h * DEVON_PITCH, depth), _uv(x, y, w, h), edge)

func _tile_at(cell: Vector2i) -> int:
	return int(town.map_data.grid[cell.y][cell.x].metatile_id)

func _streets() -> void:
	var sea := {}
	var lights: Array[Vector2i] = []
	var blooms: Array[Vector2i] = []
	var boulders: Array[Vector2i] = []
	var cliffs: Array[Vector2i] = []
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in range(0 if clip_north else -20, map_height):
		var edge_x := map_width if _covered_by_route_116(y) else map_width + 18
		for x in range(-18, edge_x):
			var cell := Vector2i(x, y)
			var outside := x < 0 or y < 0 or x >= map_width
			var tile := 1 if outside else _tile_at(cell)
			if COAST_WATER.has(tile) or (outside and x < 10 and y < 34):
				sea[cell] = 368
				if tile == 336:
					boulders.append(cell)
				continue
			var a := Vector3(x, -.01, y)
			var grass := Rect2(art_margin_x + .16, .16, 15.68, 15.68)
			if shadows.has(cell):
				var anchor: Vector2i = shadows[cell]
				grass.position = Vector2(art_margin_x, 64) + Vector2(cell - anchor) * 16
			_patch(grass, a, a + Vector3.RIGHT, a + Vector3(1, 0, 1), a + Vector3.BACK, Color(.83, .88, .89))
			if outside:
				if x == 10 and y < 0:
					cliffs.append(cell)
				continue
			if SEAWALL.has(tile):
				cliffs.append(cell)
				continue
			if tile == 4:
				blooms.append(cell)
			if tile in [1, 2, 4, 211, 498, 499] or TREE_ART.has(tile):
				continue
			if tile == 538:
				lights.append(cell)
			elif tile == 3:
				_sign(x, y)
			elif tile == 724:
				_gym_sign(cell)
			# Use the original tiled roads, but remove 2D lamp shadows, roof
			# pixels, railings and the static fountain from the walking plane.
			if FENCE.has(tile) and (y == 59 or y in [57, 58] or (x == 24 and y in [26, 27, 28, 29])):
				continue
			var uv := Vector2(cell) * 16 if ROAD.has(tile) else PAVING
			a.y = 0
			_patch(Rect2(uv, Vector2(16, 16)), a, a + Vector3.RIGHT, a + Vector3(1, 0, 1),
				a + Vector3.BACK, Color(.86, .865, .878))
	_finish().name = "RustboroSquare"
	# Use the common animated ocean plane. The shoreline here is rock, not
	# sand: its narrow vertical lip samples our cut-bank palette.
	Ponds._water_mesh(self, sea, {368: Vector2(2, 0) * 16, 393: Vector2(5, 13) * 16}, true,
		CoastalCliff.ocean_apron(-1) if clip_north else {})
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var course := _west_course_cells(cliffs)
	if not course.is_empty():
		CoastalCliff.emit_course(_patch, WEST_COURSE_X, WEST_COURSE_FIRST, WEST_COURSE_LAST,
			Vector2(5, 13) * 16, WEST_COURSE_TURNS, _fill_west_course)
	for cell in cliffs:
		if not course.has(cell):
			_seawall(cell)
	for cell in boulders:
		_reef(cell)
	_finish().name = "RustboroBreakwater"
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell in blooms:
		_flowers(cell)
	_finish().name = "RustboroFlowers"
	_ironwork()
	_lanterns(lights)

func _west_course_x(row: int) -> int:
	var x := WEST_COURSE_X
	for turn: Vector2 in WEST_COURSE_TURNS:
		if row >= int(turn.x):
			x += int(turn.y)
	return x

func _west_course_cells(cliffs: Array[Vector2i]) -> Dictionary:
	var course := {}
	for y in range(WEST_COURSE_FIRST, WEST_COURSE_LAST):
		var cell := Vector2i(_west_course_x(y), y)
		# Only join the complete authored blocked run. Future map edits
		# that break the profile keep their own tiles as separate sections.
		if not cliffs.has(cell) or int(town.map_data.grid[y][cell.x].collision) == 0:
			return {}
		course[cell] = true
	return course

func _fill_west_course(previous: PackedVector3Array, current: PackedVector3Array, nominal_z: float) -> void:
	var row := floori(nominal_z - .06)
	var edge := float(_west_course_x(row) + 1)
	var a := previous[4]
	var b := current[4]
	if minf(a.x, b.x) >= edge - .0001:
		return
	var grass := Rect2(art_margin_x + .16, .16, 15.68, 15.68)
	_patch(grass, a, Vector3(edge, -.009, a.z), Vector3(edge, -.009, b.z), b, Color(.83, .88, .89))

# Preserve the isolated source step and the exact north seam profile.
func _seawall(cell: Vector2i) -> void:
	CoastalCliff.emit(_patch, Vector3(cell.x, 0, cell.y), Vector2(5, 13) * 16,
		-.24, 1.0, -.08, not (clip_north and cell == Vector2i(CoastalCliff.JOIN_X, 0)))

func _reef(cell: Vector2i) -> void:
	_source = Vector2(cell) * 16
	var base := Vector3(cell.x + 1, Ponds.WATER_LEVEL, cell.y + 1)
	for i in 10:
		var d := Vector3(sin(i * TAU / 10), 0, cos(i * TAU / 10))
		var e := Vector3(sin((i + 1) * TAU / 10), 0, cos((i + 1) * TAU / 10))
		var mid := base + Vector3(-.05, .36, 0)
		var tip := base + Vector3(.06, .71, -.07)
		_patch(_uv(13, 18, 5, 3), mid + d * .43, mid + e * .43, base + e * .5, base + d * .5)
		_patch(_uv(12 + i % 3, 10, 5, 6), tip + d * .22, tip + e * .22, mid + e * .43, mid + d * .43)
		_patch(_uv(16, 11), tip + d * .22, tip + e * .22, tip, tip)
		var swell := base + Vector3.UP * .012
		_patch(_uv(11, 22), swell + d * .47, swell + e * .47, swell + e * .555, swell + d * .555)

func _flowers(cell: Vector2i) -> void:
	_source = Vector2(cell) * 16
	for offset: Vector3 in [Vector3(.50, .47, .25), Vector3(.26, .37, .71), Vector3(.71, .44, .61)]:
		var base := Vector3(cell.x + offset.x, .02, cell.y + offset.z)
		var bloom := base + Vector3.UP * offset.y
		_block(base.lerp(bloom, .5), Vector3(.055, offset.y, .055), _uv(1, 8), _uv(7, 10))
		for i in 4:
			var dir := Vector3.RIGHT.rotated(Vector3.UP, PI * .5 * i + .31)
			var side := dir.cross(Vector3.UP)
			var half := base + dir * .14 + Vector3.UP * .16
			_patch(_uv(3, 5), base, half + side * .11, half + dir * .129 + Vector3.UP * .10, half - side * .11)
			var petal := bloom + dir * .087 + Vector3.UP * .03
			_patch(_uv(7, 2), bloom, petal + side * .093, petal + dir * .087, petal - side * .093)
		_block(bloom, Vector3(.14, .094, .14), _uv(7, 3), _uv(7, 4))

func _ironwork() -> void:
	_source = Vector2(25, 7) * 16
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Each pair of coordinates is an end post. A continuous cap bridges
	# the ornamental loops; intentional breaks coincide with crossings.
	for span: Vector3i in [Vector3i(24, 36, 7), Vector3i(6, 17, 8), Vector3i(24, 36, 13),
			Vector3i(16, 17, 19), Vector3i(6, 17, 23), Vector3i(24, 28, 25), Vector3i(32, 36, 25),
			Vector3i(34, 36, 31), Vector3i(2, 6, 40), Vector3i(31, 36, 50), Vector3i(2, 11, 54),
			Vector3i(20, 31, 54), Vector3i(6, 11, 59), Vector3i(20, 32, 59)]:
		_railing(Vector3(span.x + .5, 0, span.z + .5), span.y - span.x, false)
	for span: Vector3i in [Vector3i(6, 8, 40), Vector3i(17, 8, 19), Vector3i(24, 13, 15),
			Vector3i(36, 13, 50), Vector3i(24, 25, 30), Vector3i(2, 40, 54),
			Vector3i(31, 50, 54), Vector3i(11, 54, 59), Vector3i(20, 54, 59)]:
		_railing(Vector3(span.x + .5, 0, span.y + .5), span.z - span.y, true)
	_finish().name = "RustboroIronwork"

func _railing(start: Vector3, length: int, vertical: bool) -> void:
	var deep := _uv(3, 1)
	var iron := _uv(4, 0)
	var along := Vector3.BACK if vertical else Vector3.RIGHT
	var across := Vector3.RIGHT if vertical else Vector3.BACK
	var center := start + along * length * .5
	for h: float in [.16, .865]:
		_block(center + Vector3.UP * h, along * length + across * .096 + Vector3.UP * .086, deep, iron)
	for i in length + 1:
		var post := start + along * i
		_block(post + Vector3.UP * .455, Vector3(.093, .91, .093), deep, iron)
		if i % 3 == 0 or i == length:
			_block(post + Vector3.UP * .11, Vector3(.157, .22, .157), iron, deep)
			_block(post + Vector3.UP * .958, Vector3(.132, .105, .132), iron, iron)
		if i == length:
			continue
		for side: int in [-1, 1]:
			var top := post + along * (.50 + .145 * side) + Vector3.UP * .836
			var knee := top + along * (.087 * side) + Vector3.DOWN * .439
			var toe := post + along * (.50 + .089 * side) + Vector3.UP * .174
			for pair: Array in [[top, knee], [knee, toe]]:
				var a: Vector3 = pair[0]
				var b: Vector3 = pair[1]
				var u := along * .032
				var v := across * .033
				_patch(iron, a - u + v, a + u + v, b + u + v, b - u + v)
				_patch(deep, a - u - v, a + u - v, b + u - v, b - u - v)
				for dx in [-u, u]:
					_patch(deep, a + dx + v, a + dx - v, b + dx - v, b + dx + v)

func _lanterns(cells: Array[Vector2i]) -> void:
	_source = Vector2(19, 15) * 16
	var iron := _uv(7, 5)
	var navy := _uv(8, 4)
	var glow := _uv(7, 8)
	var glass := _uv(9, 9)
	var glint := _uv(8, 19)
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_block(Vector3(0, .19, 0), Vector3(.347, .38, .347), _uv(6, 24, 5, 5), iron)
	_block(Vector3(0, .416, 0), Vector3(.27, .09, .27), navy, glint)
	_block(Vector3(0, .886, 0), Vector3(.154, 1, .154), _uv(7, 17, 3, 6), iron)
	_block(Vector3(0, 1.377, 0), Vector3(.349, .126, .349), navy, iron)
	_block(Vector3(0, 1.52, 0), Vector3(.213, .23, .213), iron, navy)
	_block(Vector3(0, 1.782, 0), Vector3(.364, .369, .364), _uv(6, 8, 5, 3), glass)
	for side: int in [-1, 1]:
		for dx in [-1, 1]:
			_block(Vector3(dx * .18, 1.78, side * .18), Vector3(.043, .372, .043), navy, iron)
	_block(Vector3(0, 1.97, 0), Vector3(.563, .104, .563), navy, iron)
	for i in 4:
		var a := Vector3(.286, 2.018, .286).rotated(Vector3.UP, PI * i * .5)
		var b := a.rotated(Vector3.UP, PI * .5)
		var peak := Vector3.UP * 2.226
		_patch(glint if i == 1 else iron, peak, peak, a, b)
	_block(Vector3(0, 2.253, 0), Vector3(.12, .154, .12), navy, glow)
	var first := _finish()
	for i in cells.size():
		var model := first if i == 0 else first.duplicate() as MeshInstance3D
		if i > 0:
			terrain.add_child(model)
		model.name = "StreetLamp%02d" % i
		model.position = Vector3(cells[i].x + .5, 0, cells[i].y + .566)
		_lights.append(model)

func _fountain() -> void:
	_source = Vector2(27, 38) * 16
	var pale := _uv(4, 21)
	var stone := _uv(5, 20)
	var shade := _uv(7, 20)
	var edge := _uv(1, 12)
	var water := _uv(11, 21)
	var light := _uv(23, 9)
	var blue := _uv(23, 12)
	var origin := Vector3(28.5, 0, 39.5)
	# Octagonal stepped plinth, sunken pool and raised circular bowl.
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile := [Vector2(1.407, 0), Vector2(1.407, .21), Vector2(1.367, .252),
		Vector2(1.335, .267), Vector2(1.335, .357), Vector2(1.294, .434),
		Vector2(1.269, .453), Vector2(1.269, .502), Vector2(1.23, .556),
		Vector2(1.073, .556), Vector2(1.023, .49), Vector2(1.023, .379), Vector2(0, .379)]
	_lathe(8, profile, [stone, edge, pale, shade, pale, stone, shade, pale, pale, shade, stone, water])
	_lathe(16, [Vector2(.19, .375), Vector2(.192, .61), Vector2(.51, .798),
		Vector2(.541, .904), Vector2(.513, .965), Vector2(.421, .965), Vector2(.407, .925),
		Vector2(0, .925)], [shade, stone, shade, pale, pale, stone, water])
	var pool := _finish()
	pool.name = "RustboroFountain"
	pool.position = origin
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_lathe(8, [Vector2(.078, 0), Vector2(.038, .28), Vector2(.094, .39), Vector2(.054, .455),
		Vector2(0, .48)], [blue, light, light, pale])
	for i in 6:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 6)
		var width := dir.cross(Vector3.UP) * .02
		var previous := Vector3.UP * .287
		for j in range(1, 7):
			var t := j / 6.0
			var next := dir * t * .348 + Vector3.UP * ((1 - t) * (.287 + .551 * t))
			if j not in [4, 6]:
				_patch(light if j % 2 else blue, previous - width, previous + width, next + width, next - width)
			previous = next
		_block(dir * .358 + Vector3.UP * .035, Vector3(.065, .071, .065), light, blue)
	_jet = _finish()
	_jet.name = "FountainJet"
	_jet.position = origin + Vector3.UP * .916
	_jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _lathe(sides: int, profile: Array, paints: Array) -> void:
	for i in sides:
		var angle := TAU * (i + .5) / sides
		var a := Vector3.RIGHT.rotated(Vector3.UP, angle) / cos(PI / sides)
		var b := a.rotated(Vector3.UP, TAU / sides)
		for j in paints.size():
			var prev: Vector2 = profile[j]
			var next: Vector2 = profile[j + 1]
			_patch(paints[j], a * next.x + Vector3.UP * next.y, b * next.x + Vector3.UP * next.y,
				b * prev.x + Vector3.UP * prev.y, a * prev.x + Vector3.UP * prev.y)

func _sync_terrain(focus: Vector2) -> void:
	super._sync_terrain(focus)
	var local := focus - Vector2(terrain.position.x, terrain.position.z)
	# Keep the actor legible directly behind a lantern, without fading
	# the whole avenue. Only the water jet moves; the basin stays grounded.
	for lamp in _lights:
		var dz := lamp.position.z - local.y
		var hidden := absf(lamp.position.x - local.x) < .49 and dz > 0 and dz < 2.29
		lamp.material_override = faded if hidden else material
	if _jet and local.distance_squared_to(Vector2(28.5, 39.5)) < 400:
		var pulse := sin(Time.get_ticks_msec() * .006)
		_jet.scale = Vector3(1 - .067 * pulse, 1 + .20 * pulse, 1 - .067 * pulse)

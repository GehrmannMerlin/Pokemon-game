extends "res://scenes/story/oldale_town.gd"
## Petalburg: a 30 x 30 town with a recessed Gym frontage, two ponds,
## clipped gardens and a five-bay home. All art comes from this DataMap.

const Ponds := preload("res://scenes/story/early_route.gd")
const HEDGES := [575, 580, 581, 582, 588, 589, 590, 596, 597, 598, 612, 613, 614]
const HORIZONTAL := [580, 581, 582, 589, 590, 597, 598, 612, 613]

func _collect_trees() -> void:
	# Pairs of crowns are unambiguous here, even where the lower halves
	# are combined with the Mart, hedges or the bank of the south pond.
	trees.clear()
	shadows.clear()
	var grid: Array = town.map_data.grid
	for y in map_height - 1:
		for x in map_width - 1:
			var left := int(grid[y][x].metatile_id)
			var right := int(grid[y][x + 1].metatile_id)
			if (TREE_TOP_LEFT.has(left) and TREE_TOP_RIGHT.has(right)) or (left == 508 and right == 509):
				trees.append(Vector2i(x, y))
	# The east boundary is owned by Route 102. Keep both cells at the
	# western exit unobstructed all the way through the visible buffer.
	for y in range(-18, map_height + 12, 2):
		for x in range(0 if clip_west else -16, map_width, 2):
			if y >= 0 and y < map_height and (x >= 0 or y == 12):
				continue
			trees.append(Vector2i(x, y))
	for anchor in trees:
		for dy in 2:
			for dx in 2:
				shadows[anchor + Vector2i(dx, dy)] = anchor

func _build_environment() -> void:
	var footprints := {}
	var home: ArrayMesh
	for event: Dictionary in town.map_data.warp_events:
		var kind: String = event.target_map
		var entrance := Vector2i(event.cell.x, event.cell.y)
		var wally := kind == "petalburg_wally_house"
		var gym := kind == "petalburg_gym"
		var width := 6 if gym else (5 if wally else 4)
		var rows := 5 if gym else 4
		var origin := entrance - Vector2i(width - 3, rows - 1)
		for y in rows:
			for x in width:
				footprints[origin + Vector2i(x, y)] = true
		_source = Vector2(origin) * 16
		var building: MeshInstance3D
		var shared := kind.begins_with("petalburg_house_")
		if shared and home != null:
			building = MeshInstance3D.new()
			building.mesh = home
			building.material_override = material
			building.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
			terrain.add_child(building)
		else:
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			if gym:
				_gym()
			elif shared or wally:
				_residence(wally)
			else:
				_public_building(kind == "petalburg_center")
			building = _finish()
			if shared:
				home = building.mesh
		building.name = kind
		# The Gym uses all five rows. The other buildings have a decorative
		# first row, with the door on the third physical row.
		building.position = Vector3(origin.x, 0, origin.y + (0 if gym else 1))
		occluders[building] = Rect2(origin.x - .27, building.position.z - 2.70, width + .54, 2.75)
	_square(footprints)
	Ponds.build_ponds(self)
	_forest()

# The red roof's lower pans and salmon ribs are different pixels from
# Oldale's tan ones. Keep the pitched gables and individually lapped courses.
func _tile_paints(high: bool) -> Array[Rect2]:
	if high:
		return [_uv(8, 3), _uv(1, 2), _uv(5, 4), _uv(5, 3)]
	return [_uv(8, 15), _uv(1, 15), _uv(5, 16), _uv(5, 34)]

func _gym() -> void:
	# Local UVs refer to the complete 96 x 80 image. The shallow wings
	# stop a cell before the glass entry: their south row is walkable.
	var ink := _uv(2, 45)
	var steel := _uv(2, 43)
	var silver := _uv(3, 2)
	var wall := _uv(10, 56)
	var white := _uv(43, 62)
	_block(Vector3(3, 1.17, 1.98), Vector3(5.68, 2.34, 3.62), wall, wall)
	_block(Vector3(3, .09, 1.98), Vector3(5.78, .18, 3.74), steel, ink)
	_block(Vector3(3, .49, 1.98), Vector3(5.80, .15, 3.75), _uv(10, 64, 1, 2), silver)
	# Ribbed silver corner posts and matching shoes at the back.
	for x: float in [.31, 5.69]:
		for z: float in [.30, 3.68]:
			var col := _uv(2 if x < 3 else 88, 47, 6, 24)
			_block(Vector3(x, 1.22, z), Vector3(.36, 2.13, .39), col, steel)
			for h: float in [.28, .74, 1.54]:
				_block(Vector3(x, h, z), Vector3(.41, .075, .43), silver, silver)
	# Three individual ribbon windows, the raised badge and GYM lettering.
	for x: int in [9, 25, 73]:
		var cx := (x + 7) / 16.0
		_block(Vector3(cx, 1.78, 3.82), Vector3(.875, .52, .13), _uv(x, 49, 14, 6), silver)
		_block(Vector3(cx, 1.52, 3.85), Vector3(.91, .06, .17), silver, steel)
	_block(Vector3(.81, .98, 3.831), Vector3(.5, .57, .13), _uv(9, 57, 8, 7), steel)
	_block(Vector3(1.78, .98, 3.84), Vector3(1.31, .42, .14), _uv(18, 58, 21, 5), silver)
	# The sprite has a shallow splayed entrance rather than a long annex.
	# Keep the centered doorway and its walking trigger, but pull back the
	# side cheeks, double doors, sill and canopy together.
	const DOOR_Z := 4.58
	const DOOR_HEIGHT := 1.56
	const BACK_Z := 3.78
	var inside_front := DOOR_Z - .047
	_block(Vector3(3.5, 1.16, (BACK_Z + inside_front) * .5),
		Vector3(1, 2.32, inside_front - BACK_Z), _uv(48, 54, 16, 25), wall)
	for side: int in [-1, 1]:
		var a := Vector3(3.5 + side * .5, 0, DOOR_Z + .027)
		var b := Vector3(3.5 + side * .955, 0, 4.24)
		var c := Vector3(b.x, 0, BACK_Z)
		var up := Vector3.UP * 2.32
		if side < 0:
			_patch(_uv(41, 54, 7, 18), b + up, a + up, a, b)
		else:
			_patch(_uv(64, 54, 7, 18), a + up, b + up, b, a)
		_patch(white, b + up, c + up, c, b)
	var glass_center := DOOR_HEIGHT * .5 + .02
	_block(Vector3(3.5, glass_center, DOOR_Z), Vector3(1, DOOR_HEIGHT, .082), _uv(48, 60, 16, 18), ink)
	_block(Vector3(3.5, glass_center, DOOR_Z + .047), Vector3(.087, DOOR_HEIGHT - .035, .052), _uv(55, 61, 2, 16), steel)
	_block(Vector3(3.5, .063, DOOR_Z + .036), Vector3(1.12, .126, .144), steel, silver)
	# Leave the hall's original roof unchanged.
	_gym_roof(Vector2(3, 2), Vector2(6, 4), _uv(3, 3, 90, 38))
	_gym_roof(Vector2(3.5, 4.32), Vector2(2, .68), _uv(43, 41, 26, 8))

func _gym_roof(center: Vector2, span: Vector2, pattern: Rect2) -> void:
	var dark := _uv(2, 45)
	var metal := _uv(3, 43)
	var bright := _uv(4, 2)
	var gold := _uv(5, 5)
	var base := Vector3(center.x, 0, center.y)
	_block(base + Vector3.UP * 2.31, Vector3(span.x - .1, .18, span.y - .1), dark, dark)
	_block(base + Vector3.UP * 2.52, Vector3(span.x, .28, span.y), metal, metal)
	_block(base + Vector3.UP * 2.68, Vector3(span.x - .08, .075, span.y - .08), gold, gold)
	var left := center.x - span.x / 2
	var rear := center.y - span.y / 2
	var lip := center.y + span.y / 2
	_strip(pattern, left + .16, span.x - .32, Vector2(2.73, rear + .02), Vector2(2.73, lip - .04))
	for side: int in [-1, 1]:
		var x := center.x + (span.x * .5 - .09) * side
		_block(Vector3(x, 2.72, center.y), Vector3(.14, .12, span.y), bright if side < 0 else metal, metal)
	_block(Vector3(center.x, 2.715, lip - .052), Vector3(span.x - .25, .062, .104), gold, gold)

func _square(footprints: Dictionary) -> void:
	var gardens: Array[Vector2i] = []
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in range(-20, map_height + 14):
		for x in range(0 if clip_west else -18, map_width):
			var cell := Vector2i(x, y)
			var outside := x < 0 or y < 0 or y >= map_height
			if not outside and town.map_data.grid[y][x].behavior_name == "MB_POND_WATER":
				continue
			var ground := Rect2(art_margin_x + .16, .16, 15.68, 15.68)
			if shadows.has(cell):
				var anchor: Vector2i = shadows[cell]
				ground.position = Vector2(art_margin_x, 64) + Vector2(cell - anchor) * 16
			var a := Vector3(x, -.01, y)
			_patch(ground, a, a + Vector3.RIGHT, a + Vector3(1, 0, 1), a + Vector3.BACK, Color(.83, .88, .89))
			if outside or footprints.has(cell):
				continue
			var tile := int(town.map_data.grid[y][x].metatile_id)
			if tile == 7 or HEDGES.has(tile):
				gardens.append(cell)
			elif tile == 3:
				_sign(x, y)
			elif tile == 305:
				_gym_sign(cell)
			elif tile == 4:
				_strip(Rect2(x * 16, y * 16, 16, 16), x, 1, Vector2(.55, y + .22), Vector2(0, y + .98))
			elif (tile >= 280 and tile <= 298) or tile in [513, 594, 595]:
				# Two path cells carry painted treetops. Sample the clear
				# verge to the west; the forest provides those crowns in 3D.
				var u := 6 if tile in [594, 595] else x
				_strip(Rect2(u * 16, y * 16, 16, 16), x, 1, Vector2(0, y), Vector2(0, y + 1))
	_finish().name = "PetalburgSquare"
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell in gardens:
		if int(town.map_data.grid[cell.y][cell.x].metatile_id) == 7:
			_planters(cell)
		else:
			_hedge(cell)
	_finish().name = "PetalburgGardens"

func _gym_sign(cell: Vector2i) -> void:
	_source = Vector2(cell + Vector2i.UP) * 16
	var base := Vector3(cell.x + .5, 0, cell.y + .6)
	var dark := _uv(1, 18)
	var silver := _uv(2, 18)
	_block(base + Vector3.UP * .08, Vector3(.52, .16, .46), dark, dark)
	_block(base + Vector3.UP * .31, Vector3(.24, .54, .15), _uv(6, 27, 4, 3), dark)
	_block(base + Vector3.UP * 1.08, Vector3(.93, 1.29, .23), _uv(1, 10, 14, 17), dark)
	_block(base + Vector3.UP * 1.74, Vector3(.77, .07, .20), silver, silver)

func _hedge(cell: Vector2i) -> void:
	# Continuous runs share their bevels. Adjacent vertical hedges under
	# the Gym and Wally's house are separate, with a narrow channel.
	var grid: Array = town.map_data.grid
	var tile := int(grid[cell.y][cell.x].metatile_id)
	var across := HORIZONTAL.has(tile)
	var west := across and HORIZONTAL.has(int(grid[cell.y][cell.x - 1].metatile_id))
	var east := across and HORIZONTAL.has(int(grid[cell.y][cell.x + 1].metatile_id))
	var north := HEDGES.has(int(grid[cell.y - 1][cell.x].metatile_id))
	var south := HEDGES.has(int(grid[cell.y + 1][cell.x].metatile_id))
	_source = Vector2(9, 8) * 16 # clean end cap, including the dappled shaded skirt
	var shade := _uv(6, 22, 10, 8)
	var green := _uv(8, 20)
	var lime := _uv(7, 14)
	var size := Vector3(.84 + .08 * (int(west) + int(east)), .66, .84 + .08 * (int(north) + int(south)))
	var middle := Vector3(cell.x + .5 + .04 * (int(east) - int(west)), .32, cell.y + .5 + .04 * (int(south) - int(north)))
	_block(middle, size, shade, green)
	var top := middle + Vector3.UP * .33
	var corners := [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]
	var offsets := [Vector3.RIGHT * float(not west), Vector3.LEFT * float(not east)]
	var front := Vector3.FORWARD * float(not south)
	var back := Vector3.BACK * float(not north)
	var bevel := [offsets[0] + back, offsets[1] + back, offsets[1] + front, offsets[0] + front]
	var points: PackedVector3Array = []
	for i in 4:
		var a: Vector3 = top + corners[i] * size * .5
		points.append(a)
		points.append(a + bevel[i] * .075 + Vector3.UP * .12)
	for i in 4:
		if [north, east, south, west][i]:
			continue
		var j := ((i + 1) % 4) * 2
		_patch(lime if i == 0 else green, points[2*i], points[j], points[j + 1], points[2*i + 1])
	_patch(lime, points[1], points[3], points[5], points[7])

func _planters(cell: Vector2i) -> void:
	_source = Vector2(cell) * 16
	var soil := _uv(6, 5)
	var rim := _uv(2, 1)
	for z: float in [.25, .75]:
		var box := Vector3(cell.x + .5, .12, cell.y + z)
		_block(box, Vector3(.87, .25, .43), _uv(1, 5, 14, 2), soil)
		for side: float in [-1, 1]:
			_block(box + Vector3(0, .14, side * .19), Vector3(.89, .08, .065), _uv(1, 4, 14, 1), rim)
			_block(box + Vector3(.41 * side, .14, 0), Vector3(.07, .08, .36), rim, rim)
			var stem := box + Vector3(side * .165, .136, 0)
			for i in 4:
				var tip := Vector3.RIGHT.rotated(Vector3.UP, (i + .5) * PI / 2)
				var transverse := Vector3.UP.cross(tip) * .105
				var mid := stem + tip * .118 + Vector3.UP * .137
				_patch(_uv(4, 3), stem, mid - transverse, mid, mid + transverse)
				_patch(_uv(4, 1), mid - transverse, mid + tip * .106, mid + transverse, mid)

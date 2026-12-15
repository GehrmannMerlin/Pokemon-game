extends "res://scenes/story/route_01.gd"
## Oldale sits north of Route 101 in the same light, camera and actor space.
## A facade ends on the south edge of its original blocked warp cell. Its
## sprite covers four rows, but the back row is walkable, not a foundation.

# All model UVs below are local pixels in a building's 64x64 atlas region.
# Use the existing map as the texture: this also preserves the door glass,
# checker pattern and the tiny shop lettering without a duplicate asset.
var _source := Vector2.ZERO
var clip_west := false

func _is_tree(x: int, y: int, grid: Array) -> bool:
	# The lower left quarter at the shop is a combined tree/roof tile.
	return int(grid[y + 1][x].metatile_id) == 645 or super._is_tree(x, y, grid)

func _collect_trees() -> void:
	super._collect_trees()
	for tree: Vector2i in trees.duplicate():
		if not ((clip_west and tree.x < 0) or (clip_north and tree.x >= 26)):
			continue
		trees.erase(tree)
		for dx in 2:
			for dy in 2:
				shadows.erase(tree + Vector2i(dx, dy))
	# Leave the two-cell west exit open to the edge of the visible buffer.
	for x in range(-16, 0, 2):
		trees.erase(Vector2i(x, 10))
		for dx in 2:
			for dy in 2:
				shadows.erase(Vector2i(x + dx, 10 + dy))

func _build_environment() -> void:
	var footprints := {}
	var home: ArrayMesh
	for event: Dictionary in town.map_data.warp_events:
		var entrance := Vector2i(event.cell.x, event.cell.y)
		var origin := entrance - Vector2i(1, 3)
		for y in 4:
			for x in 4:
				footprints[origin + Vector2i(x, y)] = true
		var kind: String = event.target_map
		_source = Vector2(origin) * 16
		var building: MeshInstance3D
		if kind.begins_with("oldale_house") and home != null:
			building = MeshInstance3D.new()
			building.mesh = home
			building.material_override = material
			building.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
			terrain.add_child(building)
		else:
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			if kind.begins_with("oldale_house"):
				_residence()
			else:
				_public_building(kind == "center")
			building = _finish()
			if kind.begins_with("oldale_house"):
				home = building.mesh
		building.name = kind
		building.position = Vector3(origin.x, 0, origin.y + 1)
		occluders[building] = Rect2(origin.x - .27, origin.y - 1.70, 4.54, 2.75)
	_square(footprints)
	_forest()

func _square(footprints: Dictionary) -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# As on Route 101, use a single continuous lawn; never paint the
	# original flat roofs under the building or under the actor's feet.
	for y in range(0 if clip_north else -20, map_height):
		for x in range(0 if clip_west else -18, 26 if clip_north else 38):
			var cell := Vector2i(x, y)
			var ground := Rect2(art_margin_x + .16, .16, 15.68, 15.68)
			if shadows.has(cell):
				var anchor: Vector2i = shadows[cell]
				ground.position = Vector2(art_margin_x, 64) + Vector2(cell - anchor) * 16
			var a := Vector3(x, -.01, y)
			_patch(ground, a, a + Vector3.RIGHT, a + Vector3(1, 0, 1), a + Vector3.BACK, Color(.83, .88, .89))
			if footprints.has(cell):
				continue
			var sample := cell
			if y < 0 and x in [9, 10]:
				sample = Vector2i(8 if x == 9 else 11, 3)
			elif x < 0 and y in [10, 11]:
				sample.x = 0
			elif x < 0 or x >= map_width or y < 0:
				continue
			var tile := int(town.map_data.grid[sample.y][sample.x].metatile_id)
			# Tile 632 includes pixels of Route 101's tree on the path.
			# Sample the matching clear verge immediately to the north.
			if tile == 632:
				sample.y -= 1
			var rect := Rect2(Vector2(sample) * 16, Vector2(16, 16))
			if tile == 3:
				_sign(x, y)
			elif tile == 4:
				_strip(rect, x, 1, Vector2(.55, y + .22), Vector2(0, y + .98))
			elif tile != 1 and not TREE_ART.has(tile):
				_strip(rect, x, 1, Vector2(0, y), Vector2(0, y + 1))
	_finish().name = "OldaleSquare"

func _uv(x: float, y: float, w: float = 1, h: float = 1) -> Rect2:
	return Rect2(_source + Vector2(x + .04, y + .04), Vector2(w - .08, h - .08))

# A raised element of the facade, with its actual image bounds as its front.
func _relief(x: float, y: float, w: float, h: float, depth: float, edge: Rect2, pitch: float) -> void:
	var center := Vector3((x + .5 * w) / 16, (64 - y - .5 * h) * pitch, 2.87 + .5 * depth)
	_block(center, Vector3(w / 16, h * pitch, depth), _uv(x, y, w, h), edge)

# Wally's house in Petalburg adds a window bay to the left of the door.
# Keep the post, tile, window and door widths identical instead of stretching it.
func _residence(extra_bay := false) -> void:
	const PITCH := .076
	var width := 5 if extra_bay else 4
	var bay := 16 if extra_bay else 0
	var middle := width * .5
	var shadow := _uv(25, 36)
	var plaster := _uv(10, 40, 4, 23)
	var oak := _uv(10, 41)
	var clay := _uv(5, 19)
	_block(Vector3(middle, .98, 1.51), Vector3(width - .26, 1.96, 2.78), _uv(2, 38, 60 + bay, 26), plaster)
	# Two pairs of posts, chunky stone shoes, boxed window, sill and mullions.
	for x: int in [2, 8, 48 + bay, 56 + bay]:
		var w := 6 if x == 2 or x == 56 + bay else 8
		_relief(x, 39, w, 25, .11, oak, PITCH)
		_relief(x, 58, w, 6, .14, _uv(10, 60), PITCH)
	# Continue the exposed corner posts, footings and sill around the sides.
	for x: float in [.122, width - .122]:
		for z: float in [.196, 1.485, 2.813]:
			_block(Vector3(x, 1.105, z), Vector3(.099, 1.31, .17), oak, _uv(4, 42))
			_block(Vector3(x, .235, z), Vector3(.13, .47, .19), _uv(12, 59), _uv(12, 59))
		_block(Vector3(x, .48, 1.51), Vector3(.055, .068, 2.74), oak, oak)
	for x: int in ([16, 48] if extra_bay else [32]):
		_relief(x, 41, 16, 14, .115, clay, PITCH)
		_relief(x + 7, 42, 2, 12, .14, shadow, PITCH)
		_relief(x + 1, 49, 14, 1, .145, shadow, PITCH)
		_relief(x, 55, 16, 2, .165, oak, PITCH)
	_relief(16 + bay, 44, 16, 20, .087, shadow, PITCH)
	_relief(19 + bay, 47, 10, 6, .105, _uv(20 + bay, 47), PITCH)
	_relief(16 + bay, 54, 4, 4, .155, shadow, PITCH)
	_block(Vector3(middle, 1.865, 1.56), Vector3(width - .03, .19, 3.02), _uv(3, 36, 58 + bay, 4), shadow)

	# Closed pitched gables. A short steep rear slope hides the back eave
	# when the player faces the house, rather than showing two parallel lips.
	var ridge := Vector2(3.30, .89)
	var front := Vector2(1.96, 3.105)
	var back := Vector2(1.96, .005)
	for edge: Vector2 in [front, back]:
		_strip(clay, .03, width - .06, ridge, edge)
		for x: float in [.03, width - .03]:
			_patch(_uv(10, 40, 4, 16), Vector3(x, ridge.x, ridge.y), Vector3(x, edge.x, edge.y),
				Vector3(x, 1.91, edge.y), Vector3(x, 1.91, ridge.y))
	# Three sunlit short courses and five longer terracotta courses.
	# Each pan overlaps the next, with a barrel rib and a visible tile nose.
	for row in 8:
		var top := row * .1 if row < 3 else .3 + (row - 3) * .14
		var bottom := top + (.1 if row < 3 else .14)
		_course(ridge.lerp(front, top), ridge.lerp(front, bottom), row, width * 2)
		_course(ridge.lerp(back, row / 8.0), ridge.lerp(back, (row + 1) / 8.0), row, width * 2)
	var seam := ridge.lerp(front, .3)
	_block(Vector3(middle, seam.x + .071, seam.y), Vector3(width + .02, .105, .088), _uv(2, 11, 60 + bay, 2), _uv(1, 11))
	_block(Vector3(middle, 3.37, .89), Vector3(width + .02, .14, .115), _uv(1, 1, 62 + bay, 3), _uv(2, 2))

# Edge, raised rib, pan and overhanging lip, sampled from the local house.
func _tile_paints(high: bool) -> Array[Rect2]:
	return [_uv(1, 1 if high else 34), _uv(1, 2 if high else 15),
		_uv(5, 3 if high else 15), _uv(5, 4 if high else 33)]

func _course(top: Vector2, bottom: Vector2, row: int, columns: int) -> void:
	var high := row < 3
	var inks := _tile_paints(high)
	var edge := inks[0]
	var rib := inks[1]
	var pan := inks[2]
	var lip := inks[3]
	var overlap := (bottom - top).normalized() * .039
	for column in columns:
		var x := column * .5
		# Faceted half-round rib beside the wider concave pan.
		var profile := [Vector2(0, .011), Vector2(.045, .074), Vector2(.13, .074),
			Vector2(.184, .019), Vector2(.30, 0), Vector2(.5, .011)]
		var paints := [edge, rib, pan, pan, pan]
		for i in 5:
			var a: Vector2 = profile[i]
			var b: Vector2 = profile[i + 1]
			var start := Vector3(x, top.x + .013, top.y)
			var end := Vector3(x, bottom.x + overlap.x + .066, bottom.y + overlap.y)
			var p := Vector3(a.x, a.y, 0)
			var q := Vector3(b.x, b.y, 0)
			var drop := Vector3.DOWN * .082
			var heel := Vector3(end.x, end.y - .082, end.z)
			_patch(paints[i], start + p, start + q, end + q, end + p)
			_patch(lip if i > 2 and (high or row == 7) else edge, end + p, end + q,
				heel + Vector3.RIGHT * b.x, heel + Vector3.RIGHT * a.x)
			if column == 0 and i == 0:
				_patch(edge, start + p, end + p, end + p + drop, start + p + drop)
			if column == columns - 1 and i == 4:
				_patch(edge, end + q, start + q, start + q + drop, end + q + drop)

func _public_building(center: bool) -> void:
	# Both sprites have a clipped silver base, broad glass entry on the
	# left, raised wordmark on the right, and the same belted fascia.
	var dark := _uv(9, 62)
	var steel := _uv(9, 60)
	var wall := _uv(9, 55)
	var white := _uv(3, 48)
	var trim := _uv(10, 41)
	var deep := _uv(13, 28)
	var side := _uv(4, 30)
	_band(0, .07, .04, .04, dark, dark)
	_band(.07, .23, .04, .07, steel, wall)
	_band(.23, .46, .07, .07, wall, white)
	_band(.46, .46, .07, .05, dark, steel)
	_band(.46, .536, .05, .05, dark, steel)
	_band(.536, .536, .05, .10, dark, steel)
	_band(.536, 1.50, .10, .10, wall, white)
	for x: float in [.50, 3.50]:
		_block(Vector3(x, .98, 2.891), Vector3(.066, .99, .066), steel, steel)
	_relief(16, 45, 16, 18, .085, dark, .079)
	for x: float in [1.026, 1.974]:
		_block(Vector3(x, .80, 2.96), Vector3(.066, 1.40, .086), dark, steel)
	_block(Vector3(1.5, .203, 3.005), Vector3(.91, .123, .246), wall, steel)
	_block(Vector3(1.5, .065, 3.059), Vector3(.98, .13, .363), steel, _uv(22, 60))
	_relief(40, 44, 16, 12, .142, steel, .075)
	_relief(40, 44, 16, 2, .19, dark, .075)
	_band(1.50, 1.50, .10, .07, trim, trim)
	_band(1.50, 1.56, .07, .07, _uv(12, 44), steel)
	_band(1.56, 1.56, .07, .04, steel, steel)
	_band(1.56, 1.68, .04, .04, wall, white)
	_band(1.68, 1.76, .04, .02, steel, wall)
	_band(1.76, 1.86, .02, -.06, trim, trim)
	_band(1.86, 1.94, -.06, -.06, dark, dark)
	_band(1.94, 2.305, -.06, .068, deep, side)
	_band(2.305, 2.40, .068, .10, trim, trim)
	_band(2.40, 2.78, .10, .23, deep, side)
	_metal_roof(center)
	_badge()

# One course of the octagonal shell. The front is always 48 pixels wide,
# with a chamfer on each end. Rings step out at the cornice, back in at top.
func _ring(h: float, inset: float) -> PackedVector3Array:
	return PackedVector3Array([
		Vector3(.5, h, 3 - inset), Vector3(3.5, h, 3 - inset),
		Vector3(4 - inset, h, 2.5), Vector3(4 - inset, h, .5),
		Vector3(3.5, h, inset), Vector3(.5, h, inset),
		Vector3(inset, h, .5), Vector3(inset, h, 2.5)
	])

func _band(lo: float, hi: float, start: float, end: float, face: Rect2, edge: Rect2) -> void:
	var a := _ring(lo, start)
	var b := _ring(hi, end)
	for i in 8:
		var j := (i + 1) % 8
		_patch(face if i == 0 else edge, b[i], b[j], a[j], a[i])

# Raised longitudinal seams follow the barrel, including the Center's
# stepped central clerestory. The shop deliberately has a single level.
func _metal_roof(center: bool) -> void:
	var bright := _uv(9, 14)
	var warm := _uv(5, 16)
	var red_or_blue := _uv(12, 26)
	var rim := _uv(14, 40)
	var arch := [Vector2(.23, 2.78), Vector2(.52, 2.884), Vector2(1.31, 2.95),
		Vector2(2.32, 2.897), Vector2(2.77, 2.78)]
	# Chamfered outer shoulders land exactly on the top ring.
	for side_x: float in [.23, 3.77]:
		var inner_x := .5 if side_x < 2 else 3.5
		for i in 4:
			var u: Vector2 = arch[i]
			var v: Vector2 = arch[i + 1]
			_patch(warm, Vector3(side_x, 2.78, lerpf(.5, 2.5, i / 4.0)), Vector3(inner_x, u.y, u.x),
				Vector3(inner_x, v.y, v.x), Vector3(side_x, 2.78, lerpf(.5, 2.5, (i + 1) / 4.0)))
	for panel in 12:
		var x := .5 + .25 * panel
		var left := _hump(x) if center else 0.0
		var right := _hump(x + .25) if center else 0.0
		var paint := warm if center and left != right else bright
		for i in 4:
			var u: Vector2 = arch[i]
			var v: Vector2 = arch[i + 1]
			var a := Vector3(x, u.y + left, u.x)
			var b := Vector3(x + .25, u.y + right, u.x)
			var d := Vector3(x, v.y + left, v.x)
			var c := Vector3(x + .25, v.y + right, v.x)
			var p := a.lerp(b, .81)
			var q := d.lerp(c, .81)
			var raised := Vector3.UP * .026
			_patch(paint, a, p, q, d)
			_patch(red_or_blue, p, p + raised, q + raised, q)
			_patch(red_or_blue, p + raised, b + raised, c + raised, q + raised)
			_patch(red_or_blue, b + raised, b, c, c + raised)
			if i == 0:
				_patch(red_or_blue, b + raised, p + raised, p, b)
			if i == 3:
				_patch(red_or_blue, q + raised, c + raised, c, q)
		if left == 0 and right == 0:
			continue
		for z: float in [.23, 2.77]:
			var a := Vector3(x, 2.78 + left, z)
			var b := Vector3(x + .25, 2.78 + right, z)
			_patch(red_or_blue, a, b, Vector3(b.x, 2.76, z), Vector3(a.x, 2.76, z))
			var lift := Vector3.BACK * .004
			_patch(rim, a + lift, b + lift, b + lift + Vector3.DOWN * .037, a + lift + Vector3.DOWN * .037)

func _hump(x: float) -> float:
	return clampf((1.0 - absf(2 - x)) / .75, 0, 1) * .54

# Raised, bevelled badge: split enamel ring, coloured divider and inset hub.
# Use an inclined face to preserve a round silhouette from the story camera.
func _badge() -> void:
	var ink := _uv(10, 40)
	var paint := _uv(9, 28)
	var pearl := _uv(31, 26)
	var shade := _uv(31, 37)
	var shine := _uv(30, 30)
	var origin := Vector3(2, 2.36, 2.956)
	var up := Vector3(0, .945, -.326)
	var normal := Vector3(0, .326, .945)
	for i in 32:
		var angle := TAU * i / 32.0
		var next := TAU * (i + 1) / 32.0
		var a := Vector3.RIGHT * cos(angle) + up * sin(angle)
		var b := Vector3.RIGHT * cos(next) + up * sin(next)
		var enamel := pearl if i < 16 else shade
		var rings := [Vector2(.62, -.055), Vector2(.62, .019), Vector2(.572, .062),
			Vector2(.44, .062), Vector2(.401, .086), Vector2(.234, .086),
			Vector2(.205, .112), Vector2(.17, .133)]
		var paints := [ink, ink, paint, paint, paint if i % 16 in [0, 15] else enamel,
			paint, shine]
		for k in 7:
			var outer: Vector2 = rings[k]
			var inner: Vector2 = rings[k + 1]
			var start := origin + normal * outer.y
			var end := origin + normal * inner.y
			_patch(paints[k], start + a * outer.x, start + b * outer.x, end + b * inner.x, end + a * inner.x)
		# The solid hub ends with a fan, not a collapsed inner ring.
		surface.set_color(Color.WHITE)
		for v: Vector3 in [a * .17 + normal * .133, b * .17 + normal * .133, normal * .142]:
			surface.set_uv(enamel.get_center() / Vector2(art.get_size()))
			surface.add_vertex(origin + v)

extends "res://scenes/story/oldale_town.gd"
## Verdanturf's western bluff and tunnel, green houses, and Battle Tent.
## All dimensions are in the original DataMap's cells. No physical bodies.

const BUILDINGS := {
	"verdanturf_battle_tent_lobby": Rect2i(1, 3, 5, 5),
	"verdanturf_mart": Rect2i(11, 0, 4, 4),
	"verdanturf_center": Rect2i(15, 0, 4, 4),
	"verdanturf_friendship_house": Rect2i(0, 11, 4, 4),
	"verdanturf_wanda_house": Rect2i(8, 11, 5, 4),
	"verdanturf_house": Rect2i(16, 12, 4, 4),
}
const PORTAL := Vector2i(8, 1)
const BLUFF_UPPER_LEVEL := 2.97
const BLUFF_CAVE_LEVEL := 2.25
const BLUFF_LOWER_LEVEL := 1.59
const BLUFF_TOE_LEVEL := .49
const BattleTent := preload("res://scenes/story/battle_tent_model.gd")
# Stable aliases used by existing exterior-art probes.
const TENT_AXIS := BattleTent.TENT_AXIS
const TENT_RIB_COUNT := BattleTent.TENT_RIB_COUNT
const TENT_RIB_PHASE := BattleTent.TENT_RIB_PHASE
const TENT_GLAZE_RADIUS := BattleTent.TENT_GLAZE_RADIUS
const TENT_GLAZE_LOW := BattleTent.TENT_GLAZE_LOW
const TENT_GLAZE_HIGH := BattleTent.TENT_GLAZE_HIGH
const TENT_TOP := BattleTent.TENT_TOP
const TENT_LENS_EDGE := BattleTent.TENT_LENS_EDGE
const TENT_LENS_RADIUS := BattleTent.TENT_LENS_RADIUS
const PITCH := .075
const TREES := [199, 713]
const LUSH := [516, 517]
const WILD := [529, 530, 531, 532, 533, 534]
const BEDS := [691, 692, 700]
const STONE := [113, 114, 116, 117, 122, 124, 125, 145, 159, 167, 169, 206]
const WEST := -15
const SOUTH := 34
var _terrain_groups := {}
var _tent_glazing: MeshInstance3D

func _collect_trees() -> void:
	# The Verdanturf tileset uses individual clipped conifers, not the
	# two-cell Littleroot trees with round canopies.
	trees.clear()
	shadows.clear()

func _prepare_art() -> void:
	super._prepare_art()
	var atlas: Image = (town.ground.tile_set.get_source(0) as TileSetAtlasSource).texture.get_image()
	if atlas.is_compressed():
		atlas.decompress()
	atlas.convert(Image.FORMAT_RGBA8)
	# The base renderer keys out all grass pixels. Restore full texture
	# for the irregular dense meadow, including pixels shared with lawn.
	for y in map_height:
		for x in map_width:
			var cell := Vector2i(x, y)
			var tile := _tile(cell)
			if tile in LUSH:
				art.blit_rect(atlas, Rect2i(tile % 16 * 16, (tile >> 4) * 16, 16, 16), cell * 16)
	BattleTent.prepare_texture(art,Vector2i(1,3),_tent_badge_origin(),_tent_lens_origin())

func _tent_badge_origin() -> Vector2i:
	return Vector2i(art_margin_x,291)

func _tent_lens_origin() -> Vector2i:
	return Vector2i(art_margin_x+31,286)

func _tile(cell: Vector2i) -> int:
	return int(town.map_data.grid[cell.y][cell.x].metatile_id)

func _build_environment() -> void:
	var single: MeshInstance3D
	for label: String in BUILDINGS:
		var region: Rect2i = BUILDINGS[label]
		_source = Vector2(region.position) * 16.0
		var model: MeshInstance3D
		var tent := label == "verdanturf_battle_tent_lobby"
		var tent_builder := BattleTent.new(self,_tent_lens_origin(),_tent_badge_origin()) if tent else null
		if label == "verdanturf_house":
			model = single.duplicate() as MeshInstance3D
			terrain.add_child(model)
		else:
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			match label:
				"verdanturf_center", "verdanturf_mart": _public_building(label == "verdanturf_center")
				"verdanturf_battle_tent_lobby": tent_builder.draw()
				_: _green_house(region.size.x)
			model = _finish()
			if label == "verdanturf_friendship_house":
				single = model
		model.name = label
		if tent:
			_tent_glazing = tent_builder.mount_glazing(model)
		model.position = Vector3(region.position.x, 0, region.position.y + (0 if tent else 1))
		var box := model.mesh.get_aabb()
		occluders[model] = Rect2(model.position.x - .25, model.position.z - box.size.y * 1.07,
			region.size.x + .5, box.size.y * 1.07 + .22)
	_meadow()
	_ridge()
	_portal()
	_pickets()
	_planters()
	_wildflowers()
	preload("res://scenes/story/verdanturf_forest.gd").build(self, _terrain_groups.trees, WEST, SOUTH)

# Keep the bright green raised ridge, gold divider and closely spaced
# dark ribs, then the original yellow courses and glass blue door.
# Wanda's house has a single additional pane, not stretched sprites.
func _green_house(width: int) -> void:
	var wide := width == 5
	var bay := 16 if wide else 0
	var mid := width * .5
	var eave := 1.94
	var lip := 3.089
	var roof := 3.23
	var ridge := .78
	var shade := _uv(1, 11)
	var ochre := _uv(8, 45)
	var cream := _uv(11, 46)
	var paints := [_uv(3, 17), _uv(3, 22), _uv(6, 21), _uv(8, 16)]
	var timber := _uv(28, 56, 10, 3)
	var plinth := _uv(8, 61, 3, 2)
	_block(Vector3(mid, eave * .5, 1.52), Vector3(width - .24, eave, 2.74),
		_uv(3, 38, 58 + bay, 26), timber)
	for x: float in [.135, width - .135]:
		for row in 6:
			var h := .27 + row * .28
			_block(Vector3(x, h, 1.52), Vector3(.037, .25, 2.73), ochre, timber)
		for z: float in [.23, 1.58, 2.79]:
			_block(Vector3(x, 1.04, z), Vector3(.14, 1.84, .18), ochre, cream)
			_block(Vector3(x, .235, z), Vector3(.166, .37, .233), plinth, shade)
	_block(Vector3(mid, .236, 1.53), Vector3(width - .12, .47, 2.79),
		_uv(3, 57, 58 + bay, 7), plinth)
	for x: int in [7, 49 + bay]:
		_green_relief(x, 38, 8, 26, .167, ochre)
		_green_relief(x, 60, 8, 4, .206, shade)
	for x: int in ([17, 49] if wide else [33]):
		_green_relief(x, 40, 14, 15, .094, ochre)
		_green_relief(x + 3, 46, 8, 2, .121, shade)
		_green_relief(x, 53, 14, 2, .143, cream)
	_green_relief(16 + bay, 43, 16, 20, .122, shade)
	_green_relief(19 + bay, 47, 10, 13, .138, _uv(20 + bay, 47))
	for x: int in [16 + bay, 29 + bay]:
		_green_relief(x, 43, 3, 20, .175, ochre)
	_green_relief(16 + bay, 62, 16, 2, .235, shade)
	_block(Vector3(mid, eave - .055, 1.565), Vector3(width - .04, .205, 2.998),
		_uv(2, 37, 60 + bay, 3), shade)
	# Ridge slopes close against the side gables. Tread faces and tile
	# noses are modelled independently, not one unbroken green plane.
	for edge: Vector2 in [Vector2(eave, .005), Vector2(eave, lip)]:
		_strip(paints[0], .04, width - .08, Vector2(roof, ridge), edge)
		for x: float in [.042, width - .042]:
			_patch(timber, Vector3(x, roof, ridge), Vector3(x, edge.x, edge.y),
				Vector3(x, eave - .02, edge.y), Vector3(x, eave - .02, ridge))
		for row in 7:
			var start := Vector2(roof, ridge).lerp(edge, row / 7.0)
			var end := Vector2(roof, ridge).lerp(edge, (row + 1) / 7.0)
			_green_course(start, end, row, width, paints)
	_block(Vector3(mid, roof + .015, ridge + .186), Vector3(width + .024, .146, .29),
		_uv(1, 8, 62 + bay, 4), _uv(2, 8))
	_block(Vector3(mid, roof + .091, ridge + .209), Vector3(width + .029, .055, .25),
		_uv(1, 7, 62 + bay, 1), _uv(2, 8))
	_block(Vector3(mid, roof - .084, ridge + .222), Vector3(width + .023, .071, .193),
		_uv(1, 12, 62 + bay, 2), shade)
	for i in width * 2:
		var x := i * .5 + .25
		_block(Vector3(x, roof + .171, ridge - .015), Vector3(.386, .206, .397),
			_uv(1 + i % 2 * 8, 1, 7, 6), _uv(4, 2))
		_block(Vector3(x, roof + .295, ridge - .015), Vector3(.418, .055, .420), _uv(3, 1), _uv(5, 2))

func _green_relief(x: int, y: int, w: int, h: int, depth: float, side: Rect2) -> void:
	_block(Vector3((x + w * .5) / 16, (64 - y - h * .5) * PITCH, 2.891 + depth * .5),
		Vector3(w / 16.0, h * PITCH, depth), _uv(x, y, w, h), side)

func _green_course(a: Vector2, b: Vector2, row: int, width: int, paints: Array) -> void:
	for i in width * 2:
		var x := i * .5
		var stagger := .04 if (row + i) % 3 == 0 else 0.0
		var p := Vector3(x, a.x + .021, a.y)
		var q := Vector3(x, b.x + .082 + stagger * .29, b.y + signf(b.y - a.y) * .029)
		var u := Vector3(.10, .05, 0.0)
		var v := Vector3(.17, .01, 0.0)
		var w := Vector3(.499, .01, 0.0)
		_patch(paints[1], p, p + u, q + u, q)
		_patch(paints[2], p + u, p + v, q + v, q + u)
		_patch(paints[0], p + v, p + w, q + w, q + v)
		_patch(paints[3], q, q + w, q + w - Vector3.UP * .078, q - Vector3.UP * .078)
		if i in [0, width * 2 - 1]:
			var edge := Vector3.RIGHT * (.499 if i else 0.0)
			_patch(paints[3], p + edge, q + edge, q + edge - Vector3.UP * .078, p + edge - Vector3.UP * .06)

func _sync_terrain(focus: Vector2) -> void:
	super(focus)
	BattleTent.sync_glazing(_tent_glazing,faded)

func _meadow() -> void:
	_terrain_groups = {"trees": [], "flowers": [], "boxes": [], "cliffs": []}
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Top & right are exact boundaries of the shared outdoor world.
	# The west and south buffers are scenery only, to the edge of view.
	for y in range(0, SOUTH):
		for x in range(WEST, map_width):
			var cell := Vector2i(x, y)
			var border := x < 0 or y >= map_height
			var tile := 1 if border else _tile(cell)
			var ground := Rect2(art_margin_x + .12, .12, 15.76, 15.76)
			if tile in LUSH:
				ground.position = Vector2(cell) * 16 + Vector2(.12, .12)
			elif tile in WILD or (tile == 705 and y > 14):
				ground.position = Vector2(5, 10) * 16 + Vector2(.12, .12)
			var a := Vector3(x, -.008, y)
			# Route 116 owns this north-west scenic overlap.
			if not (x < 0 and y < 16):
				_patch(ground, a, a + Vector3.RIGHT, a + Vector3(1, 0, 1),
					a + Vector3.BACK, Color(.853, .878, .884))
			if border:
				continue
			if TREES.has(tile):
				_terrain_groups.trees.append(cell)
			elif WILD.has(tile):
				_terrain_groups.flowers.append(cell)
			elif BEDS.has(tile):
				if tile != 700:
					_terrain_groups.boxes.append(cell)
			elif STONE.has(tile):
				_terrain_groups.cliffs.append(cell)
			elif tile == 3:
				_sign(x, y)
	_finish().name = "VerdanturfTurf"

# Build the bluff as four fixed-height shelves. The source layout's rows
# define the ledges: one continuous upper ridge, the cave-bearing shelf,
# its lower western bench, and the small toe at the west edge. A shelf's
# height never changes with x, so its top remains a single plane through
# straight runs and turns. Rock folds live only on exposed faces.
func _ridge() -> void:
	var elevations := {}
	for cell: Vector2i in _terrain_groups.cliffs:
		elevations[cell] = _ridge_height(cell)
	for x in range(11, map_width):
		elevations[Vector2i(x, 0)] = _ridge_height(Vector2i(x, 0))
	for x in range(WEST, 0):
		for y in 3:
			elevations[Vector2i(x, y)] = _ridge_height(Vector2i(x, y))
	_source = Vector2.ZERO
	var face := _uv(0, 32, 16, 16)
	var crown := _uv(52, 19, 12, 11)
	var edges: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
	var corners: Array[Vector2i] = [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.ONE, Vector2i.DOWN]
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell: Vector2i in elevations:
		var height: float = elevations[cell]
		var cap := Vector3(cell.x, height, cell.y)
		_patch(crown, cap, cap + Vector3.RIGHT, cap + Vector3(1, 0, 1), cap + Vector3.BACK,
			Color(.862,.886,.885))
		for i in 4:
			var neighbor: float = elevations.get(cell + edges[i], 0.0)
			if neighbor >= height or (cell == PORTAL and i == 2):
				continue
			var a: Vector2i = cell + corners[(i + 1) % 4]
			var b: Vector2i = cell + corners[i]
			# Vary the rock's cut from the correct side of the map, choosing
			# from complete original metatile faces rather than single pixels.
			var paint := face
			if i == 2 and (cell.x + cell.y) % 3 == 1:
				paint = _uv(16, 0, 16, 16)
			elif i == 1:
				paint = _uv(80, 16, 16, 16)
			var outward := Vector3(edges[i].x, 0, edges[i].y)
			_cliff_face(a, b, outward, neighbor, height, paint)
	_finish().name = "VerdanturfBluffs"

func _ridge_height(cell: Vector2i) -> float:
	match cell.y:
		0:
			return BLUFF_UPPER_LEVEL
		1:
			return BLUFF_CAVE_LEVEL
		2:
			return BLUFF_LOWER_LEVEL
		3:
			if cell.x == 0:
				return BLUFF_TOE_LEVEL
	return 0.0

func _cliff_face(a: Vector2i, b: Vector2i, outward: Vector3, bottom: float, top: float, tex: Rect2) -> void:
	var origin := Vector3(a.x, bottom, a.y)
	var along := Vector3(b.x - a.x, 0, b.y - a.y)
	var span := top - bottom
	# Position along the lip is exact; the internal rib folds have
	# uneven heights and widths, giving shadows without wavy terrain.
	var cuts := [0.0, .19, .405, .69, .855, 1.0]
	var inward := [0.0, .041, .124, .082, .025, 0.0]
	var along_tier := [0.0, .12, .38, .72, .89, 1.0]
	var facets := [.0, .021, .066, .047, .025, .0]
	for i in range(1, cuts.size()):
		var lo: float = cuts[i-1]
		var hi: float = cuts[i]
		var u := origin + along * lo
		var v := origin + along * hi
		for j in range(1, along_tier.size()):
			var p := _rock_fold(u, outward, span, along_tier[j - 1], inward[i - 1], facets[j - 1], j)
			var q := _rock_fold(v, outward, span, along_tier[j - 1], inward[i], facets[j - 1], j)
			var r := _rock_fold(v, outward, span, along_tier[j], inward[i], facets[j], j + 1)
			var s := _rock_fold(u, outward, span, along_tier[j], inward[i - 1], facets[j], j + 1)
			var tp := tex.position + Vector2(lo * tex.size.x, (1 - along_tier[j]) * tex.size.y)
			var seg := Rect2(tp, Vector2((hi - lo) * tex.size.x, (along_tier[j] - along_tier[j - 1]) * tex.size.y))
			var shade: float = [1.0, .92, .97, .88, 1.034, 1.075][j]
			var variation := .97 + .034 * cos(a.x * 1.31 + a.y * 2.17 + i * 4)
			_patch(seg, s, r, q, p, Color(shade, shade, shade) * Color(variation, variation, variation))

func _rock_fold(point: Vector3, outward: Vector3, span: float, level: float,
		inset: float, ledge: float, tier: int) -> Vector3:
	# Shared cell-end seams form an exact vertical line at every height,
	# even if the adjoining face has fewer terraces or turns a corner.
	if level <= 0 or level >= 1 or is_zero_approx(inset):
		return point + Vector3.UP * (level * span)
	var variation := 1.0 + .13 * sin(point.x * 4.65 + point.z * 3.42 + tier)
	var offset := -(inset * .65 + ledge) * variation
	var rise := level * span
	return point + Vector3.UP * rise + outward * offset

func _portal() -> void:
	_source = Vector2(7, 1) * 16
	var shadow := _uv(23, 7)
	var body := _uv(0, 0, 16, 16)
	var edge := _uv(4, 3, 8, 11)
	var ochre := _uv(8, 5)
	var shade := _uv(5, 0)
	var left := PackedVector3Array([Vector3(8.055, 0, 1.999), Vector3(8.082, .39, 1.989),
		Vector3(8.062, .86, 1.976), Vector3(8.107, 1.22, 1.989),
		Vector3(8.169, 1.454, 1.988), Vector3(8.297, 1.646, 1.997), Vector3(8.48, 1.744, 1.985)])
	var right := PackedVector3Array([Vector3(8.947, 0, 1.996), Vector3(8.918, .38, 1.979),
		Vector3(8.93, .87, 1.981), Vector3(8.899, 1.21, 1.962),
		Vector3(8.824, 1.483, 1.977), Vector3(8.713, 1.652, 1.988), left[-1]])
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Continuous reveal: broad irregular mouth, lighter hewn front edge,
	# warm mid-wall, then dark side walls and floor receding beneath rock.
	for hand in [-1, 1]:
		var ring := left if hand < 0 else right
		for i in range(1, ring.size()):
			var a := ring[i - 1]
			var b := ring[i]
			var A := _mouth_reveal(a, .12)
			var B := _mouth_reveal(b, .12)
			var aa := _mouth_reveal(a, .38)
			var bb := _mouth_reveal(b, .38)
			var aaa := _mouth_reveal(a, .85)
			var bbb := _mouth_reveal(b, .85)
			_patch(edge, b, a, A, B, Color(1.05, 1.015, .965))
			_patch(body, B, A, aa, bb, Color(.648, .62, .658))
			_patch(shade, bb, aa, aaa, bbb, Color(.40, .393, .426))
			var outer_x := 8.0 if hand < 0 else 9.0
			var u := Vector3(outer_x, a.y, 2.0)
			var v := Vector3(outer_x, b.y, 2.0)
			var k := a.lerp(u, .61) + Vector3.FORWARD * (.032 if i % 2 else .014)
			var l := b.lerp(v, .63) + Vector3.FORWARD * (.023 if i % 2 else .036)
			_patch(ochre, b, l, k, a)
			_patch(body, l, v, u, k)
		var last := ring[-1]
		var side_x := 8.0 if hand < 0 else 9.0
		var w := Vector3(side_x, last.y, 2)
		var t := Vector3(side_x, 2.25, 2)
		var peak := Vector3(8.48, 2.25, 2)
		_patch(body, t, peak, last, w)
		_portal_cheek(float(hand), body, edge, ochre)
	# Dark cut is behind the entrance, not an opaque texture placed on it.
	var rear := _mouth_reveal(left[0], .85)
	var rear_right := _mouth_reveal(right[0], .85)
	_strip(shadow, rear.x - .11, rear_right.x - rear.x + .22,
		Vector2(1.86, rear.z), Vector2(.0, rear.z))
	var a := Vector3(8.06, .008, 1.996)
	var b := Vector3(8.95, .008, 1.996)
	_patch(edge, a, b, b + Vector3(-.086, 0, .178), a + Vector3(.108, 0, .169), Color(.786, .746, .727))
	_patch(body, _mouth_reveal(a, .43), _mouth_reveal(b, .43), b, a, Color(.55, .505, .511))
	_patch(shadow, rear + Vector3.UP * .006, rear_right + Vector3.UP * .006,
		_mouth_reveal(b, .43), _mouth_reveal(a, .43), Color(.79, .773, .789))
	_finish().name = "rusturf_tunnel"

# Faceted stone spurs break the cliff plane just at the dark opening.
# Foot and lintel don't move; the small projecting fold stays outside
# the free middle of the original walk-in tile.
func _portal_cheek(side: float, body: Rect2, edge: Rect2, ochre: Rect2) -> void:
	var px := 8.5 + .485 * side
	var south := 1.992
	var rows := [Vector3(.23, .005, south),Vector3(.242, .246,south+.062),
		Vector3(.219,.575,south+.088),Vector3(.247,.94,south+.079),
		Vector3(.216,1.172,south+.063),Vector3(.204,1.423,south+.033),
		Vector3(.187,1.594,south+.013),Vector3(.09,1.706,south)]
	var last := PackedVector3Array()
	for i in rows.size():
		var r: Vector3 = rows[i]
		var row := PackedVector3Array([Vector3(px + r.x * side,r.y,south-.014),
			Vector3(px + .57 * r.x * side,r.y + (.035 if i in [2,4] else 0),r.z),
			Vector3(px + .13 * r.x * side,r.y,r.z-.033),
			Vector3(px - r.x*.109*side,r.y,south-.014)])
		if i > 0:
			for j in 3:
				var tex := [body, edge, ochre][j] as Rect2
				var tone := .72 + .21 * sin(i * 1.21 + j * .661) * .5
				_patch(tex, row[j],row[j+1],last[j+1],last[j],Color(tone, tone * .979, tone * .973))
		last = row

func _mouth_reveal(p: Vector3, depth: float) -> Vector3:
	return Vector3(8.475 + (p.x - 8.475) * (1.0 - depth * .17), p.y * (1 - depth * .096), p.z - depth)

func _pickets() -> void:
	_source = Vector2(4, 12) * 16
	var post := _uv(3, 5)
	var high := _uv(3, 2)
	var shadow := _uv(2, 13)
	var pale := _uv(2, 1)
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for span: Array in [[Vector3(4.05, 0, 12.60), Vector3.RIGHT, 4.0],
			[Vector3(10.247, 0, 1.99), Vector3.BACK, 3.06]]:
		var a: Vector3 = span[0]
		var along: Vector3 = span[1]
		var length: float = span[2]
		var across := along.cross(Vector3.UP).abs()
		var size := along * length + across * .137 + Vector3.UP * .094
		for y: float in [.21, .58]:
			_block(a + along * length * .50 + Vector3.UP * y, size, shadow, high)
		for i in roundi(length * 2.0):
			var center := a + along * (.248 + .50 * i)
			_block(center + Vector3.UP * .375, Vector3(.226, .75, .226), post, shadow)
			_block(center + Vector3.UP * .066, Vector3(.266, .10, .266), shadow, post)
			_block(center + Vector3.UP * .772, Vector3(.237, .061, .237), high, pale)
			_block(center + Vector3.UP * .825, Vector3(.153, .047, .153), pale, pale)
	_finish().name = "VerdanturfPickets"

func _planters() -> void:
	_source = Vector2(0, 15) * 16
	var boards := _uv(1, 26, 14, 5)
	var pale := _uv(1, 27)
	var wood := _uv(0, 5)
	var dark := _uv(15, 8)
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell: Vector2i in _terrain_groups.boxes:
		var height := 2.0 if _tile(cell) == 692 else 1.0
		var center := Vector3(cell.x + .5, 0.0, cell.y + height * .5)
		_block(center + Vector3.UP * .254, Vector3(.98, .508, height - .026), boards, wood)
		_block(center + Vector3.UP * .076, Vector3(1, .139, height), dark, dark)
		for side: int in [-1, 1]:
			_block(center + Vector3(.448 * side, .53, 0), Vector3(.103, .103, height), pale, wood)
			_block(center + Vector3(0, .53, (height * .5 - .061) * side), Vector3(.922, .103, .128), pale, wood)
		for i in roundi(height * 3.0):
			for j in 3:
				var pos := center + Vector3(.248 * (j - 1) + .045 * sin(i * 9 + j), .50, -.5 * height + (i + .51) / 3.0)
				var size := .109 + .013 * sin(j + i * 8)
				_blossom(pos, .158 + .07 * cos(j + i * 5), size,
					_uv(3, 4), _uv(14, 1), _uv(5, 1), _uv(5, 8), float(i) + j)
	_finish().name = "VerdanturfPlanters"

func _wildflowers() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell: Vector2i in _terrain_groups.flowers:
		_source = Vector2(cell) * 16
		var ox := .12 * sin(cell.x + cell.y)
		var tint := _uv(7, 3)
		var petals := _uv(4, 2, 3, 2)
		var side := _uv(9, 8)
		var green := _uv(7, 10)
		_blossom(Vector3(cell.x + .38 + ox, .008, cell.y + .49), .555, .161,
			tint, petals, side, green, float(cell.x + cell.y))
		_blossom(Vector3(cell.x + .72, .009, cell.y + .45 + ox), .421, .13,
			_uv(12, 2), _uv(10, 2, 2, 2), side, green, float(cell.x - cell.y))
	_finish().name = "VerdanturfWildflowers"

func _blossom(pos: Vector3, h: float, radius: float, center: Rect2, petals: Rect2,
		accent: Rect2, green: Rect2, phase: float) -> void:
	var lean := Vector3(.08 * cos(phase), 0, .04 * sin(phase))
	var bud := pos + Vector3.UP * h + lean
	var stalk := Vector3.UP * (h * .51)
	var half := Vector3.RIGHT * .02
	_patch(green, bud - half, bud + half, pos + half, pos - half)
	half = Vector3.BACK * .02
	_patch(green, bud - half, bud + half, pos + half, pos - half)
	for i in 5:
		var out := Vector3.RIGHT.rotated(Vector3.UP, phase + i * TAU / 5)
		var side := out.cross(Vector3.UP)
		var leaf := pos + stalk * (.843 if i % 2 == 0 else .41) + lean * .45
		var tip := leaf + out * radius * 1.43 - Vector3.UP * .071
		_patch(green, leaf, tip + side * radius * .44 + Vector3.UP * .081,
			tip + out * radius * .31, tip - side * radius * .39)
		var lobe := bud + out * radius * .88 + Vector3.UP * .018
		_patch(petals, bud, lobe + side * radius * .39, lobe + out * radius * .51 + Vector3.UP * .022,
			lobe - side * radius * .39)
		_patch(accent, bud, lobe - side * radius * .39, lobe - side * radius * .33 - Vector3.UP * .023, bud)
	_block(bud, Vector3(radius * .78, .045, radius * .78), center, accent)

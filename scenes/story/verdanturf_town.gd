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
	# Cut the tent's actual badge silhouette for the inset on its pediment.
	# Sampling it this way holds the emblem's tiny blue and silver details.
	var plaque := Vector2i(1, 3) * 16 + Vector2i(27, 31)
	var bounds := [Vector2i(12, 14), Vector2i(10, 16), Vector2i(9, 17),
		Vector2i(7, 19), Vector2i(6, 20), Vector2i(6, 20), Vector2i(5, 21), Vector2i(5, 21),
		Vector2i(5, 21), Vector2i(4, 22), Vector2i(4, 22), Vector2i(4, 22),
		Vector2i(2, 24), Vector2i(1, 25), Vector2i(0, 26), Vector2i(0, 26),
		Vector2i(0, 26), Vector2i(0, 26), Vector2i(0, 26), Vector2i(0, 26),
		Vector2i(1, 25), Vector2i(2, 24), Vector2i(3, 23), Vector2i(4, 22)]
	for y in bounds.size():
		for x in 27:
			var out := Vector2i(art_margin_x + x, 291 + y)
			if x >= bounds[y].x and x <= bounds[y].y:
				var c := art.get_pixelv(plaque + Vector2i(x, y))
				if c.a > .25 and c.b >= c.r * .993 and c.b >= c.g * .993:
					art.set_pixelv(out, c)
	_make_tent_glass()

func _tile(cell: Vector2i) -> int:
	return int(town.map_data.grid[cell.y][cell.x].metatile_id)

func _build_environment() -> void:
	var single: MeshInstance3D
	for label: String in BUILDINGS:
		var region: Rect2i = BUILDINGS[label]
		_source = Vector2(region.position) * 16.0
		var model: MeshInstance3D
		var tent := label == "verdanturf_battle_tent_lobby"
		if label == "verdanturf_house":
			model = single.duplicate() as MeshInstance3D
			terrain.add_child(model)
		else:
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			match label:
				"verdanturf_center", "verdanturf_mart": _public_building(label == "verdanturf_center")
				"verdanturf_battle_tent_lobby": _battle_tent()
				_: _green_house(region.size.x)
			model = _finish()
			if label == "verdanturf_friendship_house":
				single = model
		model.name = label
		if tent:
			_mount_tent_glazing(model)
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

# Battle Tent: two solid white closures around a cylindrical glass band.
# The roof shoulder only rolls inward ABOVE the upper sill, not across the
# body; the ground outline remains circular in local map coordinates.
const TENT_AXIS := Vector3(2.5, 0.0, 2.321)
const TENT_RIB_COUNT := 8
const TENT_RIB_PHASE := PI / 8.0
const TENT_GLAZE_RADIUS := 2.296
const TENT_GLAZE_LOW := .853
const TENT_GLAZE_HIGH := 1.954
const TENT_TOP := 2.794
const TENT_LENS_EDGE := 2.951
const TENT_LENS_RADIUS := .605

func _battle_tent() -> void:
	var ink := _uv(2, 55)
	var base := _uv(14, 69, 5, 4)
	var blue := _uv(15, 48)
	var sky := _uv(62, 55)
	var white := _uv(38, 14)
	var frost := _uv(64, 42)
	var pale := _uv(20, 30)
	var deep := _uv(39, 11)
	var pink := _uv(71, 40)
	var vermilion := _uv(71, 45)
	var peach := _uv(62, 23)
	# White boot shell y=.24–.86, equal-radius blue glass y=.85–1.95,
	# and the solid white roof from the upper rim to the round skylight.
	var tiers := PackedVector2Array([
		Vector2(2.371,0),Vector2(2.435,.071),Vector2(2.438,.123),Vector2(2.395,.224),
		Vector2(2.343,.295),Vector2(2.337,.455),Vector2(2.354,.698),Vector2(2.367,.817),
		Vector2(2.331,.86),Vector2(TENT_GLAZE_RADIUS,.898),Vector2(TENT_GLAZE_RADIUS,1.047),
		Vector2(TENT_GLAZE_RADIUS,1.226),Vector2(TENT_GLAZE_RADIUS,1.451),
		Vector2(TENT_GLAZE_RADIUS,1.67),Vector2(TENT_GLAZE_RADIUS,1.787),
		Vector2(TENT_GLAZE_RADIUS,1.89),Vector2(2.340,1.953),Vector2(2.366,2.02),
		Vector2(2.337,2.101),Vector2(2.269,2.238),Vector2(2.143,2.389),
		Vector2(1.987,2.508),Vector2(1.754,2.614),Vector2(1.509,2.684),
		Vector2(1.171,2.753),Vector2(.905,TENT_TOP)])
	var paint := [ink,base,base,frost,frost,white,white,frost,pale,blue,blue,sky,sky,blue,blue,
		pale,pale,frost,white,white,white,white,white,frost,frost]
	for i in 80:
		var a := TAU * i / 80.0
		var b := TAU * (i + 1) / 80.0
		for j in range(1,tiers.size()):
			var lo := tiers[j - 1]
			var hi := tiers[j]
			var tex: Rect2 = paint[j - 1]
			var tint := Color.WHITE
			if j in [2,3] and i % 10 < 3:
				tex = _uv(11,70,3,4)
			# Dark inner wall sits inboard of the real semi-transparent
			# glazing. Thin lighter verticals show the small internal bays.
			if j in [10,11,12,13,14,15,16]:
				lo.x = 2.213
				hi.x = 2.213
				tex = _uv(36,58) if (i + 1) % 10 < 2 else blue
				tint = Color(.654,.733,.804) if j < 14 else Color(.806,.849,.886)
			if j == 9:
				hi.x = 2.215
			elif j == 17:
				lo.x = 2.215
			_patch(tex,_tent_point(a,hi),_tent_point(b,hi),_tent_point(b,lo),_tent_point(a,lo),tint)
		var c := TENT_AXIS
		_patch(base,_tent_point(b,tiers[0]),_tent_point(a,tiers[0]),c,c)
	for i in TENT_RIB_COUNT:
		var angle := TENT_RIB_PHASE + TAU * i / TENT_RIB_COUNT
		var width := [.445,.625,.586,.514,.514,.586,.625,.445][i] as float
		_tent_rib(angle,width,tiers,[deep,vermilion,pink,peach],i in [1,2,5,6])
	_tent_skylight([_uv(25,19),_uv(26,18),_uv(20,30),frost])

	# Boxed lobby sits forward of the shell. Glass is inset between the
	# wide striped red brick jambs, with separate cheeks, lintel and sill.
	# The shallow vestibule is an attached solid apron. Its side
	# cheeks cross into the cloth shell and the beveled roof ties them
	# together; all rails and the glass sit inside the resulting bay.
	_block(Vector3(2.5,.091,4.256),Vector3(2.32,.182,1.532),base,ink)
	_block(Vector3(2.5,1.585,4.239),Vector3(2.341,.218,1.599),frost,ink)
	for side: int in [-1,1]:
		var x := 2.5 + side*1.023
		_block(Vector3(x,.846,4.222),Vector3(.222,1.483,1.543),vermilion,blue)
		_block(Vector3(x,.313,4.228),Vector3(.236,.11,1.51),frost,base)
		_block(Vector3(x,.779,4.228),Vector3(.238,.084,1.51),pink,vermilion)
	for side: int in [-1, 1]:
		var x := 2.5 + side * .873
		var front := 5.038
		_block(Vector3(x, .776, 4.733), Vector3(.529, 1.552, .609), vermilion, deep)
		_tent_facade(22 if side < 0 else 49, 57, 9, 23, front + .011, .071)
		_tent_facade(23 if side < 0 else 50, 67, 7, 3, front + .024, .045)
		_tent_facade(23 if side < 0 else 50, 73, 7, 3, front + .024, .045)
		for h: float in [.314, .789]:
			_block(Vector3(x - side * .263, h, 4.731), Vector3(.031, .136, .600), frost, pink)
	_block(Vector3(2.5, .723, 4.865), Vector3(1.16, 1.405, .076), _uv(31, 58, 18, 21), deep)
	_tent_facade(32, 58, 16, 20, 4.966, .037)
	_tent_facade(39, 58, 2, 18, 4.979, .044)
	_tent_facade(33, 66, 5, 4, 4.998, .04)
	_tent_facade(42, 66, 5, 4, 4.998, .04)
	_block(Vector3(2.5, .059, 5.021), Vector3(1.145, .119, .224), _uv(33, 78, 14, 2), base)
	_block(Vector3(2.5, 1.605, 4.864), Vector3(2.620, .235, .515), _uv(21, 53), ink)
	_block(Vector3(2.5, 1.732, 4.891), Vector3(2.675, .066, .514), frost, base)
	# The steep triangular housing for the crest is narrow. Leave
	# the two nearby ground-to-sky ribs visible on its sides instead of
	# replacing them with a broad orange roof plane.
	# Short tapered tack joins the trailing visor to its canvas anchor.
	# It closes the undercut in the side view, rather than leaving a
	# floating plate above the casing.
	var neck_left := Vector3(2.168,2.709,3.548)
	var neck_right := Vector3(2.832,2.709,3.548)
	var wing_left := Vector3(1.959,2.682,4.106)
	var wing_right := Vector3(3.041,2.682,4.106)
	_patch(_uv(20,30),neck_left,neck_right,wing_right,wing_left)
	for side: int in [-1,1]:
		var a := neck_left if side < 0 else neck_right
		var b := wing_left if side < 0 else wing_right
		_patch(frost,a,b,Vector3(b.x,2.379,b.z),Vector3(a.x,2.379,a.z))
	var profiles := [Vector3(2.682,4.106,.541),Vector3(2.431,4.436,.752),
		Vector3(2.105,4.724,.949),Vector3(1.763,5.004,1.118)]
	for i in range(1,profiles.size()):
		var u: Vector3 = profiles[i-1]
		var v: Vector3 = profiles[i]
		for side: int in [-1,1]:
			var a := Vector3(2.5 + u.z*side,u.x,u.y)
			var b := Vector3(2.5 + v.z*side,v.x,v.y)
			var m := Vector3(2.5 + (u.z-.098)*side,u.x+.029,u.y+.015)
			var n := Vector3(2.5 + (v.z-.098)*side,v.x+.029,v.y+.015)
			var inner := Vector3(2.5,u.x+.017,u.y+.03)
			var next := Vector3(2.5,v.x+.017,v.y+.03)
			_patch(pink,m,a,b,n)
			_patch(_uv(20,30),inner,m,n,next)
			var soak_a := Vector3(a.x,1.622,a.z)
			var soak_b := Vector3(b.x,1.622,b.z)
			_patch(frost,a,b,soak_b,soak_a)
			_patch(ink,soak_a,soak_b,Vector3(2.5,1.622,b.z),Vector3(2.5,1.622,a.z))
	_block(Vector3(2.5,1.701,5.009), Vector3(2.236,.154,.132), frost, ink)
	var badge := Rect2(art_margin_x,291,27,24)
	var bands := [Vector2(2.623,4.291),Vector2(2.47,4.491),Vector2(2.144,4.779),Vector2(1.802,5.059)]
	var rows := [0.,4.81,14.27,24.0]
	for j in range(1,bands.size()):
		var from: Vector2 = bands[j-1]
		var to: Vector2 = bands[j]
		_strip(Rect2(badge.position+Vector2(0,rows[j-1]),Vector2(27,rows[j]-rows[j-1])),
			1.651,1.698,from,to)

# Rings share an exact polar origin; the small fore-aft squash is
# applied to both shell and ribs, not painted onto the front.
func _tent_point(angle: float, section: Vector2) -> Vector3:
	return TENT_AXIS + Vector3(sin(angle) * section.x, section.y, cos(angle) * section.x * .929)

func _tent_rib(angle: float, width: float, tiers: PackedVector2Array, paints: Array, side_flare: bool) -> void:
	if side_flare:
		_tent_flared_rib(angle,width,tiers,paints)
		return
	# The angular section is pinned to shell radius for the full run.
	# The cross section begins inside the body and finishes outside it.
	var shape := PackedVector2Array([Vector2(-.46,-.061),Vector2(-.52,.039),
		Vector2(-.374,.135),Vector2(-.21,.151),
		Vector2(.21,.151),Vector2(.374,.135),Vector2(.52,.039),Vector2(.46,-.061)])
	var previous := PackedVector3Array()
	var paints_by_face := [0,1,2,3,3,2,1,0]
	for j in tiers.size():
		var v := tiers[j]
		var weight := clampf((v.y - .38) / (TENT_TOP - .38),0,1)
		var span := width * lerpf(1.0,.53,weight*weight)
		var lo := tiers[maxi(0,j-1)]
		var hi := tiers[mini(tiers.size()-1,j+1)]
		var tangent := (hi-lo).normalized()
		var normal := Vector2(tangent.y,-tangent.x)
		if j < 3:
			normal = Vector2.RIGHT
		var row := PackedVector3Array()
		for p in shape:
			var r := v.x + p.y * lerpf(.83,.67,weight) * normal.x
			var y := v.y + p.y * lerpf(.83,.67,weight) * normal.y
			row.append(_tent_point(angle + p.x * span / maxf(v.x,.5),Vector2(r,y)))
		if j > 0:
			for k in row.size():
				var next := (k + 1) % row.size()
				var paint: Rect2 = paints[paints_by_face[k]]
				if j <= 5 and k in [2,3,4]:
					paint = paints[1]
				elif j == 6 and k in [2,3,4]:
					paint = paints[2]
				_patch(paint, row[k],row[next],previous[next],previous[k])
		if j == 0 or j == tiers.size() - 1:
			var center := _tent_point(angle,v)
			for k in row.size():
				_patch(paints[1], row[k], row[(k+1)%row.size()], center, center)
		previous = row

# Unlike the four unchanged centre ribs, the four side ribs widen and
# thicken as they descend. The horizontal cross section is not swept
# around the shell's changing normal: that would reintroduce a kink
# at the pane sills. The inward edge stays inside the same shell.
func _tent_flared_rib(angle: float, width: float, tiers: PackedVector2Array, paints: Array) -> void:
	var upper := PackedFloat32Array([2.41443,2.403,2.350,2.243,2.118,1.879,1.639,1.290,1.017])
	var section := PackedVector2Array([Vector2(-.46,0),Vector2(-.52,.41),
		Vector2(-.399,.86),Vector2(-.262,1),Vector2(.262,1),Vector2(.399,.86),
		Vector2(.52,.41),Vector2(.46,0)])
	var rad := Vector2(sin(angle),cos(angle))
	var tan := Vector2(cos(angle),-sin(angle))
	var paint_order := [0,1,2,3,3,2,1,0]
	var previous := PackedVector3Array()
	for j in tiers.size():
		var y := tiers[j].y
		# The shoulder approaches a single straight run down through both
		# glass rims to the foot. No local bulge or negative transition.
		var outer := 2.573 - .0785 * y if j < 17 else upper[j-17]
		var depth := .151 + .074 * (TENT_TOP - y)
		var span := width * lerpf(1.035,.49,y/TENT_TOP)
		var row := PackedVector3Array()
		for v in section:
			var p := rad * (outer - depth * (1.0 - v.y)) + tan * (span * v.x)
			row.append(TENT_AXIS + Vector3(p.x,y,p.y*.929))
		if j > 0:
			for k in row.size():
				var n := (k+1) % row.size()
				var ink: Rect2 = paints[paint_order[k]]
				if k in [2,3,4]:
					if j <= 5:
						ink = paints[1]
					elif j == 6:
						ink = paints[2]
				_patch(ink,row[k],row[n],previous[n],previous[k])
		if j == 0 or j == tiers.size()-1:
			var mid := rad * (outer - depth*.5)
			var core := TENT_AXIS + Vector3(mid.x,y,mid.y*.929)
			for k in row.size():
				_patch(paints[1],row[k],row[(k+1)%row.size()],core,core)
		previous = row

func _mount_tent_glazing(parent: MeshInstance3D) -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lo := Vector2(TENT_GLAZE_RADIUS,TENT_GLAZE_LOW)
	var hi := Vector2(TENT_GLAZE_RADIUS,TENT_GLAZE_HIGH)
	for i in 80:
		var a := TAU * i / 80.0
		var b := TAU * (i+1) / 80.0
		_patch(Rect2(0,0,1,1),_tent_point(a,hi),_tent_point(b,hi),_tent_point(b,lo),_tent_point(a,lo))
	surface.generate_normals()
	_tent_glazing = MeshInstance3D.new()
	_tent_glazing.name = "BluePanoramaGlass"
	_tent_glazing.mesh = surface.commit()
	_tent_glazing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://scenes/story/verdanturf_tent_glass.gdshader")
	_tent_glazing.material_override = paint
	parent.add_child(_tent_glazing)

func _sync_terrain(focus: Vector2) -> void:
	super._sync_terrain(focus)
	if is_instance_valid(_tent_glazing):
		var parent := _tent_glazing.get_parent() as MeshInstance3D
		var paint := _tent_glazing.material_override as ShaderMaterial
		var presence := .14 if parent.material_override == faded else 1.0
		if paint.get_shader_parameter("presence") != presence:
			paint.set_shader_parameter("presence",presence)

func _tent_skylight(paints: Array) -> void:
	# Truly circular (not elliptically compressed with the tent), with a
	# recessed blue lens seated against its raised round retaining gasket.
	var rings := PackedVector2Array([Vector2(.902,TENT_TOP-.063),Vector2(.992,TENT_TOP+.015),
		Vector2(1.014,TENT_TOP+.084),Vector2(.967,TENT_TOP+.164),Vector2(.913,TENT_TOP+.194),
		Vector2(.716,TENT_TOP+.194),Vector2(.654,TENT_TOP+.152),Vector2(.627,TENT_LENS_EDGE-.009),
		Vector2(TENT_LENS_RADIUS-.003,TENT_LENS_EDGE-.009)])
	var ink := [0,0,1,2,2,3,0,0]
	var lens_uv := Rect2(art_margin_x + 31.12, 286.12, 32.76, 32.76)
	for i in 64:
		var theta := TAU * i / 64.0
		var phi := TAU * (i + 1) / 64.0
		var a := Vector3(sin(theta),0,cos(theta))
		var b := Vector3(sin(phi),0,cos(phi))
		for j in range(1,rings.size()):
			var lo := rings[j - 1]
			var hi := rings[j]
			_patch(paints[ink[j - 1]], _lens_ring(a,hi), _lens_ring(b,hi),_lens_ring(b,lo),_lens_ring(a,lo))
		for j in range(1,9):
			var u := float(j-1)/8
			var v := float(j)/8
			_lens_patch(lens_uv, a*u,b*u,b*v,a*v)

func _lens_ring(d: Vector3, section: Vector2) -> Vector3:
	return TENT_AXIS + d * section.x + Vector3.UP * section.y

func _lens_patch(rect: Rect2, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var vertices := [a,b,c,d]
	surface.set_color(Color.WHITE)
	for i in [0,1,2,0,2,3]:
		var p: Vector3 = vertices[i]
		var glass_height := TENT_LENS_EDGE + .127 * (1.0 - p.length_squared())
		surface.set_uv((rect.position + (Vector2(p.x,p.z) * .5 + Vector2(.5,.5)) * rect.size) / Vector2(art.get_size()))
		surface.add_vertex(TENT_AXIS + p * TENT_LENS_RADIUS + Vector3.UP * glass_height)

# Preserve the original blue, silver and white swatches while giving the
# bent pane a reflected sky stripe, a pale edge catchlight and darker
# glass at grazing angles. The pattern applies to the pane only.
func _make_tent_glass() -> void:
	var start := Vector2i(art_margin_x + 31,286)
	var cool := Color("528bc5")
	var gray := Color("62627b")
	var light := Color("c5deee")
	var ice := Color("e6f2f8")
	for y in 34:
		for x in 33:
			var p := (Vector2(x+.5,y+.5)/Vector2(33,34))*2-Vector2.ONE
			var r := p.length()
			var focus := p.dot(Vector2(.54,-.84))
			var sweep := p.dot(Vector2(.42,.90)) + .218 + .13*r*r
			var skylight := (1-smoothstep(.112,.345,absf(sweep))) * (1-smoothstep(.73,.985,r))
			var glint := (1-smoothstep(.023,.06,absf(sweep-.078))) * smoothstep(-.53,-.21,focus) * (1-smoothstep(.42,.68,focus))
			var rim := smoothstep(.705,1.02,r) * (.78+.21*focus)
			var color := cool.lerp(light,clampf(.216+.23*focus+.52*skylight,0,1))
			color = color.lerp(gray,.42*rim).lerp(ice,.40*glint)
			art.set_pixelv(start+Vector2i(x,y),color)


func _tent_facade(x: int, y: int, w: int, h: int, z: float, depth: float) -> void:
	var center := Vector3((x + w * .5) / 16.0, (80 - y - h * .5) * .065, z - depth * .5)
	_block(center, Vector3(w / 16.0, h * .065, depth), _uv(x, y, w, h), _uv(4, 53))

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

# Treat the two authored elevations as actual shelves. The broad tile
# faces stay straight and level as in the source. Shallow rock wedges
# create relief inside each front line, never move a walkable edge.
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
	if cell.y == 0 and cell.x <= 2:
		return 2.97 # dark rise behind the pale west shelf
	if cell.x < 6 and cell.y <= 2:
		return 1.59
	if cell == Vector2i(0, 3):
		return .49
	if cell.x in [6, 7, 8, 9, 10] and cell.y <= 1:
		return 2.25 # full headroom over the original doorway
	if cell.x >= 11:
		return 1.59
	return 1.16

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

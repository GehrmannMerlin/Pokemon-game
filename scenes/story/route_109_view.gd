extends "res://scenes/story/early_route.gd"
## Route 109's north beach. One cell per world unit. All solids here are
## render geometry only; DataMap owns the shore, actors and indoor warp.
const HOUSE := Rect2i(10, 2, 5, 4)
const SEA_Y := -.093
const SAND_Y := -.043
const SAND_TINT := Color(.92, .925, .95)
const SHORE := [291, 293, 299, 300, 301, 325, 326]
const ISLET := [113, 116, 121, 180, 370, 372, 378, 379, 380, 386, 388]
const SIDES := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const RIDGE_Z := 2.45
const EAVE_Y := 2.10
const EAVE_RUN := 1.60
const PITCH_RISE := .695
var _furniture := {}

func _prepare_art() -> void:
	# No grass colour key: the yellow wall shares three pigments with the
	# sand and the pale roof edge also appears in the upper map layer.
	map_width = int(town.map_data.width)
	map_height = int(town.map_data.height)
	art = Image.create(map_width * 16, map_height * 16, false, Image.FORMAT_RGBA8)
	_map_pixels(map_width, map_height)
	for y in map_height:
		for x in map_width:
			var t := int(town.map_data.grid[y][x].metatile_id)
			if not _sources.has(t):
				_sources[t] = Vector2(x, y) * 16

func _uv(tile: int, x: float, y: float, w := 1.0, h := 1.0) -> Rect2:
	return Rect2(_sources[tile] + Vector2(x, y), Vector2(w, h)).grow(-.08)

func _build_environment() -> void:
	var wet := {}
	var umbrellas := {}
	var chairs: Array[Vector2i] = []
	var floats: Array[Vector2i] = []
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	# (20,2) has pure sand neighbours on all sides. Sampling the
	# first 292 at the atlas edge lets MSAA pick up a row of blue sea.
	var sand := Rect2(20 * 16, 2 * 16, 16, 16).grow(-.16)
	# Slateport owns every row north of this line, including its apron.
	for y in range(map_height + 14):
		for x in range(-16, map_width + 19):
			var p := Vector2i(x, y)
			var t := int(town.map_data.grid[y][x].metatile_id) if x >= 0 and x < map_width and y < map_height else 368
			if t == 368 or t in REEF or t in ISLET or t in SHORE:
				wet[p] = t
				continue
			var a := Vector3(x, SAND_Y, y)
			_patch(sand, a, a + Vector3.RIGHT, a + Vector3(1, 0, 1), a + Vector3.BACK, SAND_TINT)
			if t in [738, 740, 742]:
				umbrellas[p] = t
			elif t == 737:
				chairs.append(p)
			elif t == 736:
				floats.append(p)
	_finish().name = "Beach"
	_ocean(wet)
	_waterline(wet)
	_reefs(wet)
	terrain.get_node("Reefs").position.y = SEA_Y - WATER_LEVEL
	_outcrops()
	_house()
	_signs()
	_parasols(umbrellas)
	_furnish(chairs, true)
	_furnish(floats, false)

func _shoal(p: Vector2i, tile: int) -> void:
	# Submerged sand follows each native pixel run. The rest is moving
	# water, not a rectangular strip of the static blue tile artwork.
	for z in 16:
		var left := 16
		var right := 0
		for x in 16:
			var color := art.get_pixelv(Vector2i(_sources[tile]) + Vector2i(x, z))
			if color.r > color.b:
				left = mini(left, x)
				right = x + 1
		# The city's edge meets the bounds of the last walkable cell.
		if p.y == 0:
			if tile == 291: left = maxi(left, 15 - z)
			if tile == 293: right = mini(right, 1 + z)
		if right <= left: continue
		var a := Vector3(p.x + left / 16., SEA_Y + .002, p.y + z / 16.)
		var b := a + Vector3.RIGHT * (right - left) / 16.
		var step := Vector3.BACK / 16.
		var uv := _uv(tile, left, z, right - left)
		_patch(uv, a, b, b + step, a + step, SAND_TINT)

func _waterline(wet: Dictionary) -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector2i in wet:
		var t := int(wet[p])
		if t in SHORE:
			_shoal(p, t)
	var shoal := _finish()
	shoal.name = "SubmergedSand"
	shoal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var wash := material.duplicate() as StandardMaterial3D
	wash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wash.albedo_color = Color(.49, .80, 1.0, .57)
	shoal.material_override = wash

	# Broken foam only on the true dry/wet boundary. The city connection
	# lies across y=-1 and is deliberately omitted from the perimeter.
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector2i in wet:
		if int(wet[p]) not in SHORE:
			continue
		for side: Vector2i in SIDES:
			var land := p + side
			if land.y < 0 or land.y >= map_height or land.x < 0 or land.x >= map_width or wet.has(land):
				continue
			var inward := Vector3(side.x, 0, side.y)
			var across := Vector3(-side.y, 0, side.x)
			var lip := Vector3(p.x + .5, SEA_Y + .007, p.y + .5) + inward * .465
			for part in 3:
				var v := sin(p.x * 13.7 + p.y * 5.1 + part * 3.9 + side.x)
				var a := lip + across * (-.468 + part * .318)
				var b := a + across * (.21 + v * .052)
				var c := b - inward * (.026 + .020 * v)
				var d := a - inward * (.045 - .015 * v)
				_patch(Rect2(0, 0, 1, 1), a, b, c, d, Color(.72, .91, .96, .43 + .12 * v))
	var foam := _finish()
	foam.name = "BeachWaterline"
	foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var foam_paint := StandardMaterial3D.new()
	foam_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	foam_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	foam_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	foam_paint.vertex_color_use_as_albedo = true
	foam.material_override = foam_paint

func _ocean(wet: Dictionary) -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var atlas := Vector2(art.get_size())
	for p: Vector2i in wet:
		var a := Vector3(p.x, SEA_Y, p.y)
		var edge := Color(0, 0, 0, 0)
		for i in 4:
			var n: Vector2i = p + SIDES[i]
			if n.y >= 0 and not wet.has(n): edge[i] = 1.
		_patch(Rect2(Vector2.ZERO, atlas), a, a + Vector3.RIGHT, a + Vector3(1, 0, 1), a + Vector3.BACK, edge)
	var sea := _finish()
	sea.name = "Sea"
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var water := _wave_material(material.albedo_texture, (_sources[368] + Vector2(.5, .5)) / atlas, true)
	# Slateport's shader starts at 120 and the city is 60 rows high.
	water.set_shader_parameter("wave_origin", Vector2(0, 180))
	sea.material_override = water

func _outcrops() -> void:
	# Three larger formations interrupt the two rows of single reefs.
	# Shared lower shelves and slanted shoulders, with the light 113 top
	# and darker 121 face from the original rock, not the blue reef.
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for origin: Vector2 in [Vector2(3.47, 14.78), Vector2(37.48, 25.47), Vector2(5.6, 28.61)]:
		_crag(origin, 1.25, 1.62)
		_crag(origin + Vector2(.72, .48), .78, 1.12)
		if origin.x > 30:
			_crag(origin + Vector2(.75, -1.51), 1.45, 1.95)
	_finish().name = "RockShelves"

func _crag(origin: Vector2, width: float, height: float) -> void:
	var previous := PackedVector3Array()
	for tier: Vector2 in [Vector2(.92, -.05), Vector2(1., .26), Vector2(.72, .59), Vector2(.48, .88), Vector2(.18, 1.)]:
		var ring := PackedVector3Array()
		for i in 10:
			var a := TAU * i / 10. + .2
			var r := width * tier.x * (1. + .09 * sin(i * 2.3 + origin.y))
			ring.append(Vector3(origin.x + r * sin(a) - tier.y * .22,
					SEA_Y + tier.y * height + .045 * cos(i * 3.6), origin.y + r * cos(a) - .15 * tier.y))
		if not previous.is_empty():
			for i in 10:
				var j := (i + 1) % 10
				var uv := _uv(113 if tier.y > .75 else 121, i % 3 * 4, 1, 6., 10.)
				_patch(uv, ring[i], ring[j], previous[j], previous[i])
		previous = ring
	for i in range(1, 9):
		_patch(_uv(113, 4, 4, 4., 4.), previous[0], previous[i], previous[i + 1], previous[0])

func _house() -> void:
	# 80×64 sprite: rear slope 1–9, segmented crest 10–15, front
	# diamond shingles 16–34, fascia 35–39, facade 40–63 inclusive.
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	_walls()
	_slope(-1, 3)
	_slope(1, 5)
	_crest()
	var house := _finish()
	house.name = "route_109_seashore_house"
	house.position = Vector3(HOUSE.position.x, SAND_Y, HOUSE.position.y)
	occluders[house] = Rect2(9.84, .12, 5.32, 5.77)

func _walls() -> void:
	var outline := _uv(704, 0, 2)
	var stone := _uv(704, 36, 41)
	var trim := _uv(704, 12, 40)
	var yellow := _uv(704, 11, 40)
	var amber := _uv(704, 11, 60)
	var light := _uv(704, 9, 40)
	# Rear and side walls stop behind the two front bays, leaving an
	# actual gap through the center. The threshold is at (12, 5).
	_block(Vector3(2.5, .98, 2.2), Vector3(4.57, 1.99, 2.26), yellow, yellow)
	_block(Vector3(2.5, .18, 2.2), Vector3(4.59, .38, 2.29), amber, amber)
	for x: float in [1.10, 3.90]:
		_block(Vector3(x, .98, 3.58), Vector3(1.8, 1.99, .56), yellow, trim)
		_block(Vector3(x, .20, 3.58), Vector3(1.81, .43, .61), amber, amber)
		_block(Vector3(x, .044, 3.58), Vector3(1.81, .088, .62), outline, stone)
	# Wrap only the existing timber base, cap and pier trim around the
	# blind walls. No extra service door, windows or wall decals.
	_block(Vector3(2.5, .044, 2.16), Vector3(4.635, .088, 2.298), outline, outline)
	_block(Vector3(2.5, .422, 2.16), Vector3(4.622, .071, 2.258), light, light)
	_block(Vector3(2.5, 1.906, 2.409), Vector3(4.67, .12, 2.782), trim, trim)
	for side: int in [-1, 1]:
		var corner := 2.5 + side * 2.223
		_block(Vector3(corner, .044, 3.532), Vector3(.189, .088, .515), outline, outline)
		_block(Vector3(corner, .422, 3.527), Vector3(.176, .071, .51), light, light)
		_block(Vector3(corner, .98, 1.132), Vector3(.26, 1.96, .24), outline, outline)
		_block(Vector3(corner, 1.138, 1.013), Vector3(.138, 1.46, .042), yellow, yellow)
		_block(Vector3(corner + side * .133, 1.138, 1.142), Vector3(.04, 1.46, .132), yellow, yellow)
	# Deep lintel, dark inner sides and diagonally shaded opening.
	_block(Vector3(2.5, 1.78, 3.58), Vector3(1., .4, .61), stone, outline)
	_block(Vector3(2.5, 1.57, 3.6), Vector3(1., .088, .6), outline, outline)
	_block(Vector3(2.5, .77, 3.35), Vector3(1., 1.54, .06), _uv(704, 32, 44, 16., 18.), outline)
	_block(Vector3(2.5, .032, 3.67), Vector3(1.02, .076, .64), outline, stone)
	for x: float in [2.01, 2.99]:
		_block(Vector3(x, .81, 3.6), Vector3(.045, 1.48, .54), outline, outline)
	# Two six-pane windows. Frames, sill, panes and head trim are
	# separately proud of the ochre wall; no extra windows on the gables.
	for x: float in [1.5, 3.5]:
		_block(Vector3(x, 1.24, 3.878), Vector3(.99, 1.22, .064), amber, amber)
		_block(Vector3(x, 1.235, 3.924), Vector3(.88, 1.05, .059), outline, outline)
		for row in 3:
			var glass := _uv(704, 20, [43, 46, 50][row])
			for side: int in [-1, 1]:
				_block(Vector3(x + .216 * side, 1.235 + .319 * (1 - row), 3.955),
						Vector3(.33, .234, .018), glass, outline)
		_block(Vector3(x, .59, 3.91), Vector3(1., .1, .17), light, trim)
	# Narrow channelled piers behind stepped outer battens.
	for side: int in [-1, 1]:
		var x := 2.5 + side * 2.145
		_block(Vector3(x, .945, 3.89), Vector3(.45, 1.92, .145), outline, stone)
		_block(Vector3(x, 1., 3.97), Vector3(.32, 1.88, .072), yellow, stone)
		for row in 9:
			_block(Vector3(x, .55 + .158 * row, 4.014), Vector3(.29, .075, .039),
					_uv(704, 5, 42), trim)
		var inset := 2.5 + side * 1.738
		_block(Vector3(inset, .956, 3.87), Vector3(.456, 1.946, .176), trim, outline)
		_block(Vector3(inset, 1.14, 3.966), Vector3(.325, 1.575, .04), yellow, amber)
		_block(Vector3(inset - .128, 1.14, 3.99), Vector3(.058, 1.57, .024), light, yellow)
		_block(Vector3(inset, .19, 3.965), Vector3(.33, .34, .063), amber, trim)
	_block(Vector3(2.5, 1.976, 2.45), Vector3(4.84, .155, 3.06), trim, trim)

func _roof_point(x: float, side: int, up: float, lift := 0.0) -> Vector3:
	return Vector3(x, EAVE_Y + up * PITCH_RISE + lift, RIDGE_Z + side * EAVE_RUN * (1. - up))

func _slope(side: int, courses: int) -> void:
	var front := side == 1
	var shadow := _uv(704, 0, 2)
	var pale := _uv(704, 3, 2)
	var edge := _uv(704, 8, 16)
	var bed := edge if front else _uv(704, 4, 3)
	var z := RIDGE_Z + side * EAVE_RUN
	# Independent fascia and solid under-deck, closed at both gables.
	_block(Vector3(2.5, EAVE_Y - .082, z - .087 * side), Vector3(4.98, .169, .16), edge, edge)
	_block(Vector3(2.5, EAVE_Y - .123, z - .075 * side), Vector3(4.94, .048, .175), shadow, shadow)
	_patch(bed, _roof_point(0, side, 1.), _roof_point(5, side, 1.), _roof_point(5, side, 0.), _roof_point(0, side, 0.))
	for x: float in [.158, 4.842]:
		var a := _roof_point(x, side, 0.)
		var b := _roof_point(x, side, 1.)
		_patch(_uv(704, 10, 43), b, a, a - Vector3.UP * .12, Vector3(x, EAVE_Y - .12, RIDGE_Z))
	for x: float in [0., 4.83]:
		var a := _roof_point(x, side, 0., .092)
		var b := _roof_point(x, side, 1., .092)
		var step := Vector3.RIGHT * .17
		var drop := Vector3.DOWN * .196
		_patch(pale if x == 0 else edge, b, b + step, a + step, a)
		_patch(shadow, a, a + step, a + step + drop, a + drop)
		_patch(edge, b, a, a + drop, b + drop)
		_patch(edge, b + step, a + step, a + step + drop, b + step + drop)
		_patch(bed, b + drop, a + drop, a + step + drop, b + step + drop)
	# The two pigments are sampled in *opposite* directions from their
	# respective slopes, not projected over one panel. Each course covers
	# the uphill tail of the one below, with a convex face and a solid lip.
	for row in courses:
		var lo := float(row) / courses
		var hi := minf(1., float(row + 1) / courses + .037)
		var top := lerpf(35., 16., hi) if front else lerpf(1., 10., hi)
		var bottom := lerpf(35., 16., lo) if front else lerpf(1., 10., lo)
		for col in 10:
			var start := maxf(.17, .50 * col)
			var end := minf(4.83, .50 * (col + 1))
			for i in 4:
				var l := lerpf(start, end, i * .25)
				var r := lerpf(start, end, (i + 1) * .25)
				var dl := .042 * sin(PI * i * .25)
				var dr := .042 * sin(PI * (i + 1) * .25)
				var a := _roof_point(l, side, hi, .011 + dl)
				var b := _roof_point(r, side, hi, .011 + dr)
				var c := _roof_point(r, side, lo, .082 + dr)
				var d := _roof_point(l, side, lo, .082 + dl)
				var uv := Rect2(_sources[704] + Vector2(l * 16., top), Vector2((r - l) * 16., bottom - top))
				_patch(uv, a, b, c, d)
				_patch(bed, d, c, c - Vector3.UP * (.082 + dr), d - Vector3.UP * (.082 + dl))

func _crest() -> void:
	var light := _uv(704, 6, 11)
	var shade := _uv(704, 6, 13)
	var joint := _uv(704, 12, 11)
	var profile := [Vector2(-.168, -.035), Vector2(-.165, .075), Vector2(-.085, .162),
			Vector2(.075, .166), Vector2(.155, .098), Vector2(.172, -.036)]
	var origin := _roof_point(.098, 1, 1.)
	for i in 10:
		var a := origin + Vector3.RIGHT * (.48 * i)
		var b := a + Vector3.RIGHT * .48
		for k in profile.size() - 1:
			var u := Vector3(0, profile[k].y, profile[k].x)
			var v := Vector3(0, profile[k + 1].y, profile[k + 1].x)
			var seam := Vector3.RIGHT * .046
			var paint := light if k in [1, 2, 3] else shade
			_patch(paint, a + u, b + u - seam, b + v - seam, a + v)
			_patch(joint, b + u - seam, b + u, b + v, b + v - seam)
			if i == 0: _patch(shade, a, a + u, a + v, a)
			if i == 9: _patch(shade, b, b + v, b + u, b)

func _signs() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_sign(15, 5)
	var wood := _uv(660, 5, 1)
	var shade := _uv(660, 3, 2)
	_block(Vector3(29.5, .44, 10.5), Vector3(.165, .90, .155), wood, shade)
	_block(Vector3(29.5, .81, 10.6), Vector3(.91, .59, .16), _uv(660, 1, 1, 14., 10.), shade)
	_block(Vector3(29.5, 1.117, 10.6), Vector3(.94, .065, .2), wood, shade)
	_finish().name = "HouseAndRouteSigns"
	terrain.get_node("HouseAndRouteSigns").position.y = SAND_Y

func _parasols(umbrellas: Dictionary) -> void:
	var models := {}
	for p: Vector2i in umbrellas:
		var tile := int(umbrellas[p])
		var model: MeshInstance3D
		if models.has(tile):
			model = models[tile].duplicate()
			model.name = "Parasol%d_%d" % [p.x, p.y]
			terrain.add_child(model)
		else:
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			_canopy(tile)
			model = _finish()
			models[tile] = model
			model.name = "Parasol%d_%d" % [p.x, p.y]
		model.position = Vector3(p.x + 1, SAND_Y, p.y + 2.37)
		# Only the individual canopy in front of the hero is faded.
		occluders[model] = Rect2(p.x - .06, p.y - .36, 2.12, 3.03)

func _canopy(tile: int) -> void:
	var navy := _uv(tile, 15, 3)
	var pole := _uv(tile, 16, 35)
	var snow := _uv(tile, 5, 9)
	var color := _uv(tile, 15, 21)
	var hem := _uv(tile, 15, 29)
	var shade := _uv(tile, 6, 26)
	_block(Vector3(0, .97, 0), Vector3(.119, 1.96, .115), pole, navy)
	_block(Vector3(0, 1.99, 0), Vector3(.204, .165, .204), pole, navy)
	_block(Vector3(0, 2.08, 0), Vector3(.123, .035, .123), snow, snow)
	# Ten alternating textile gores, bowed between radial seams. Scalloped
	# valance is the dark band on the sprite, not a second flat disc.
	for i in 30:
		var a := TAU * (i - 1.5) / 30.
		var b := a + TAU / 30.
		var u := Vector3(sin(a), 0, cos(a))
		var v := Vector3(sin(b), 0, cos(b))
		var du := .045 if i % 3 else 0.
		var dv := .045 if (i + 1) % 3 else 0.
		var textile := color if (i / 3) % 2 == 0 else snow
		var border := hem if (i / 3) % 2 == 0 else shade
		var left := Vector3.UP * 2.03
		var right := left
		for pt: Vector2 in [Vector2(.36, 1.974), Vector2(.74, 1.796), Vector2(.985, 1.537), Vector2(.999, 1.386)]:
			var flap := pt.x > .99
			var bow := -1.0 if flap else .62
			var l := u * pt.x + Vector3.UP * (pt.y + du * bow)
			var r := v * pt.x + Vector3.UP * (pt.y + dv * bow)
			_patch(border if flap else textile, left, right, r, l)
			left = l
			right = r

func _furnish(cells: Array[Vector2i], chair: bool) -> void:
	# Reuse a single model for every instance of each type.
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	if chair:
		_lounger()
	else:
		_mattress()
	surface.generate_normals()
	var model := surface.commit()
	var label := "SunLoungers" if chair else "AirMattresses"
	var transforms := []
	for p in cells:
		var origin := Vector3(p.x + .5, SAND_Y, p.y + 1.5)
		transforms.append(Transform3D(Basis.IDENTITY, origin))
		for i in 3:
			_furniture[p + Vector2i(0, i)] = Vector2(p.y, 1. if chair else 0.)
	_batch(model, transforms, material, GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED)
	terrain.get_child(-1).name = label

func _lounger() -> void:
	var rim := _uv(737, 6, 9)
	var metal := _uv(737, 6, 10)
	for side: int in [-1, 1]:
		var x := .349 * side
		for z: float in [-.49, .69]:
			_block(Vector3(x, .138, z), Vector3(.084, .28, .098), metal, rim)
		_block(Vector3(x, .245, .18), Vector3(.078, .085, 1.382), metal, rim)
	for z: float in [-.484, .172, .846]:
		_block(Vector3(0, .263, z), Vector3(.82, .082, .071), rim, rim)
	# Three independently folded blue/white slatted panels.
	_strip(_uv(737, 3, 10, 10., 7.), -.34, .68, Vector2(.67, -.936), Vector2(.282, -.482))
	_strip(_uv(737, 2, 20, 12., 6.), -.34, .68, Vector2(.282, -.482), Vector2(.282, .17))
	_strip(_uv(737, 2, 29, 12., 5.), -.34, .68, Vector2(.282, .17), Vector2(.257, .85))
	for x: float in [-.39, .326]:
		_strip(rim, x, .065, Vector2(.69, -.95), Vector2(.3, -.465))
	_block(Vector3(0, .67, -.94), Vector3(.775, .077, .071), metal, rim)

func _mattress() -> void:
	var teal := _uv(736, 2, 21)
	var rim := _uv(736, 3, 15)
	var white := _uv(736, 1, 21)
	_block(Vector3(0, .052, 0), Vector3(.855, .097, 1.67), rim, rim)
	for x: float in [-.28, 0., .28]:
		_block(Vector3(x, .088, .12), Vector3(.249, .165, 1.479), teal, teal)
		_block(Vector3(x - .055, .178, .115), Vector3(.054, .018, 1.393), white, white)
	_block(Vector3(0, .145, -.69), Vector3(.85, .26, .32), teal, white)

func _sync_terrain(focus: Vector2) -> void:
	super(focus)
	for actor in town.entities.get_children():
		if not actors.has(actor) or not actors[actor].visible: continue
		var p: Vector2 = actor.position / 16.
		var cell := Vector2i(p.floor())
		var body: Node3D = actors[actor]
		body.position.y = SAND_Y
		if _furniture.has(cell):
			# The 0→4 transitions onto the original loungers are legal.
			# Raise the visual feet only, never move a GridActor or camera.
			var panel: Vector2 = _furniture[cell]
			var z := p.y - panel.x
			var support := lerpf(.67, .282, smoothstep(.564, 1.018, z)) if panel.y > .5 else .17
			var edge := smoothstep(.04, .39, .5 - absf(p.x - cell.x - .5))
			var near_edge := smoothstep(.43, .56, z)
			var far_edge := 1.0 - smoothstep(2.32, 2.47, z)
			body.position.y += support * edge * near_edge * far_edge

extends RefCounted
## Slateport waterfront. Coordinates for architectural details are local to
## each atlas footprint; one map cell spans sixteen source pixels.

static func build(view: CanvasLayer) -> void:
	view.slate_block("slateport_harbor", Vector2i(25, 7), _terminal.bind(view))
	view.slate_block("slateport_shipyard_1f", Vector2i(24, 32), _shipyard.bind(view))
	view.slate_block("ShoreRowboat", Vector2i(21, 35), _rowboat.bind(view))

	# The pair off the yard overlap in the atlas; the eastern vessel is
	# cropped at the map boundary. Take material samples from the intact
	# boat by the lighthouse and share the actual mesh across the moorings.
	var boat: MeshInstance3D = view.slate_block("Sailboat0", Vector2i(34, 44), _sloop.bind(view))
	var moorings := [Vector2(33, 35.32), Vector2(33, 36.67), Vector2(36, 36.72),
		Vector2(35, 47.72), Vector2(39, 43.12)]
	for i in moorings.size():
		var copy: MeshInstance3D = boat.duplicate()
		copy.name = "Sailboat%d" % (i + 1)
		copy.position = Vector3(moorings[i].x, 0, moorings[i].y)
		view.terrain.add_child(copy)

# Standing seams follow the roof profile, including the fold above the
# gutter. The plate ends close against the wall on both sides.
static func _sheet(view: CanvasLayer, x: float, width: float, profile: Array,
		faces: Array, edge: Rect2, base: float) -> void:
	for i in faces.size():
		var a: Vector2 = profile[i]
		var b: Vector2 = profile[i + 1]
		view._strip(faces[i], x, width, a, b)
		for end in [x, x + width]:
			view._patch(edge, Vector3(end, a.x, a.y), Vector3(end, b.x, b.y),
				Vector3(end, base, b.y), Vector3(end, base, a.y))

static func _seam(view: CanvasLayer, x: float, width: float, a: Vector2,
		b: Vector2, top: Rect2, side: Rect2, height: float) -> void:
	var rise := Vector2(height, 0)
	view._strip(top, x, width, a + rise, b + rise)
	for end in [x, x + width]:
		view._patch(side, Vector3(end, a.x + height, a.y), Vector3(end, b.x + height, b.y),
			Vector3(end, b.x, b.y), Vector3(end, a.x, a.y))
	view._strip(side, x, width, b + rise, b)

static func _terminal(view: CanvasLayer) -> void:
	var navy: Rect2 = view._uv(0, 24)
	var blue: Rect2 = view._uv(10, 64)
	var pearl: Rect2 = view._uv(4, 86)
	var coral: Rect2 = view._uv(11, 9)
	var orange: Rect2 = view._uv(107, 28)
	var silver: Rect2 = view._uv(4, 62)
	# Keep the open door centred on (28,12); two side wings, recessed
	# threshold, twin studded jambs and a projecting life-ring sign.
	for side in 2:
		var center := 1.54 + side * 3.92
		var start := 2 + side * 62
		view._block(Vector3(center, 1.25, 3.04), Vector3(2.92, 2.50, 5.52),
			view._uv(start, 62, 46, 34), blue)
		view._block(Vector3(center, .86, 5.826), Vector3(2.92, .58, .075),
			view._uv(start, 80, 46, 8), pearl)
		view._block(Vector3(center, .28, 5.83), Vector3(2.92, .56, .105),
			view._uv(start, 88, 46, 8), silver)
		view._block(Vector3(2.75 + side * 1.5, .62, 5.87), Vector3(.5, 1.24, .24),
			view._uv(40 + side * 24, 80, 8, 16), blue)
		view._block(Vector3(.115 + side * 6.77, 1.25, 5.82), Vector3(.12, 2.50, .13), pearl, navy)
		_porthole(view, Vector3(2 + side * 3, 1.84, 5.82))
	view._block(Vector3(3.5, 1.25, 2.63), Vector3(1, 2.5, 4.7), view._uv(50, 85), blue)
	view._block(Vector3(3.5, 1.87, 5.39), Vector3(1, 1.26, .82), view._uv(48, 62, 16, 18), navy)
	view._block(Vector3(3.5, .025, 5.49), Vector3(1, .05, 1.02), silver, view._uv(50, 85))
	view._block(Vector3(3.5, 1.50, 5.905), Vector3(1.98, .54, .27), view._uv(40, 72, 32, 8), blue)
	# Alternate red/white arcs around a recessed hub.
	var ring := Vector3(3.5, 1.50, 6.07)
	for i in 24:
		var a := Vector3.RIGHT.rotated(Vector3.BACK, TAU * (i - .5) / 24)
		var b := Vector3.RIGHT.rotated(Vector3.BACK, TAU * (i + .5) / 24)
		var color := pearl if i % 6 in [0, 1, 5] else coral
		view._patch(navy, ring + a * .29, ring + b * .29, ring + b * .29 + Vector3.FORWARD * .057,
			ring + a * .29 + Vector3.FORWARD * .057)
		view._patch(color, ring + a * .29, ring + b * .29, ring + b * .135, ring + a * .135)

	var roof := [Vector2(2.55, .12), Vector2(3.84, 1.33), Vector2(2.97, 5.64), Vector2(2.62, 6)]
	_sheet(view, 0, 7, roof, [orange, view._uv(0, 8, 112, 40), view._uv(0, 48, 112, 10)],
		orange, 2.46)
	for i in 12:
		var x := (11.0 + 8 * i) / 16
		_seam(view, x, .12, roof[1], roof[2], coral, orange, .054)
		_seam(view, x, .12, roof[2], roof[3], navy, coral, .054)
	view._block(Vector3(3.5, 3.84, 1.33), Vector3(7, .13, .14), orange, coral)
	view._block(Vector3(3.5, 2.53, 5.93), Vector3(7, .20, .17), view._uv(0, 58, 112, 4), navy)

static func _porthole(view: CanvasLayer, center: Vector3) -> void:
	var rim: Rect2 = view._uv(0, 24)
	var trim: Rect2 = view._uv(4, 62)
	var glass: Rect2 = view._uv(30, 69)
	var shine: Rect2 = view._uv(30, 72)
	for i in 20:
		var a := Vector3.RIGHT.rotated(Vector3.BACK, TAU * i / 20)
		var b := Vector3.RIGHT.rotated(Vector3.BACK, TAU * (i + 1) / 20)
		var front := center + Vector3.BACK * .09
		view._patch(trim, center + a * .405 + Vector3.FORWARD * .04,
			center + b * .405 + Vector3.FORWARD * .04, front + b * .38, front + a * .38)
		view._patch(rim, front + a * .38, front + b * .38, front + b * .31, front + a * .31)
		view._patch(glass if i < 10 else shine, front + a * .31, front + b * .31, front, front)
	view._block(center + Vector3(0, -.23, .095), Vector3(.225, .046, .032), view._uv(30, 75), shine)

static func _shipyard(view: CanvasLayer) -> void:
	var outline: Rect2 = view._uv(4, 40)
	var steel: Rect2 = view._uv(8, 24)
	var ridge: Rect2 = view._uv(10, 25)
	var pale: Rect2 = view._uv(33, 80)
	var white: Rect2 = view._uv(8, 4)
	var gold: Rect2 = view._uv(1, 17)
	var light_gold: Rect2 = view._uv(2, 6)
	var dark: Rect2 = view._uv(16, 12)
	# An asymmetric loading bay; both original entrance cells remain
	# inside the recess, rather than behind a full-width solid wall.
	view._block(Vector3(1.03, 1.36, 3.95), Vector3(1.94, 2.72, 5.8), view._uv(1, 72, 31, 40), steel)
	view._block(Vector3(5.47, 1.36, 3.95), Vector3(4.94, 2.72, 5.8), view._uv(48, 72, 79, 40), steel)
	view._block(Vector3(2.5, 1.36, 2.96), Vector3(1, 2.72, 3.82), outline, steel)
	view._block(Vector3(2.5, 2.06, 5.86), Vector3(1, 1.32, 1.98), view._uv(32, 72, 16, 20), ridge)
	view._block(Vector3(2.5, .018, 5.93), Vector3(1, .034, 2.12), steel, outline)
	for x in [.24, 7.76]:
		view._block(Vector3(x, 1.36, 6.84), Vector3(.42, 2.72, .18), view._uv(0, 72, 7, 40), ridge)
	for x in [4.5, 6.5]:
		view._block(Vector3(x, 2.56, 6.875), Vector3(1, .28, .075), outline, ridge)
		view._block(Vector3(x, 2.405, 6.90), Vector3(1, .055, .08), pale, steel)
	for i in 4:
		var y := .55 + .544 * i
		view._block(Vector3(1.21, y, 6.864), Vector3(1.57, .058, .058), pale, steel)
		view._block(Vector3(5.28, y, 6.864), Vector3(4.56, .058, .058), pale, steel)

	# Shallow corrugated apron below the white clerestory and two raised,
	# dark vent boxes. Each metal rib lines up with its source seam.
	var roof := [Vector2(2.74, .86), Vector2(3.75, 1.49), Vector2(3.68, 2.39),
		Vector2(3.43, 2.55), Vector2(2.94, 6.92)]
	_sheet(view, 0, 8, roof, [steel, view._uv(0, 3, 128, 10), view._uv(0, 13, 128, 8),
		view._uv(0, 33, 128, 31)], gold, 2.69)
	for i in 28:
		var x := (10.0 + 4 * i) / 16
		_seam(view, x, .0625, roof[3], roof[4], ridge, outline, .06)
	for x in [.055, 7.75]:
		_seam(view, x, .195, roof[1], roof[2], light_gold, ridge, .072)
		_seam(view, x, .195, roof[2], roof[3], light_gold, ridge, .072)
		_seam(view, x, .195, roof[3], roof[4], gold, ridge, .072)
	for x in [1.5, 6.5]:
		view._block(Vector3(x, 3.49, 2.53), Vector3(1, .50, 1.3), view._uv(16, 13, 16, 19), dark)
		view._block(Vector3(x, 3.78, 2.53), Vector3(1.04, .11, 1.36), ridge, steel)
		for dx in [-.33, -.21, .17, .29]:
			view._block(Vector3(x + dx, 3.56, 3.195), Vector3(.053, .33, .052), ridge, dark)
	view._block(Vector3(4, 3.74, 1.5), Vector3(8, .10, .14), steel, white)
	view._block(Vector3(4, 2.82, 6.896), Vector3(8, .32, .18), view._uv(0, 64, 128, 8), outline)

# Bow to port, squared-off transom to starboard. The deck sits below
# the gunwale. All six moored boats and the dry-docked hull share these
# cross-sections; only their paint samples and fittings differ.
static func _hull(view: CanvasLayer, offset: Vector3, ink: Rect2, ivory: Rect2,
		wood: Rect2, deck: Rect2, tan: Rect2) -> void:
	var plan := [Vector2(-1.41, 0), Vector2(-1.27, -.21), Vector2(-.92, -.41),
		Vector2(-.45, -.53), Vector2(.42, -.54), Vector2(1.17, -.49), Vector2(1.36, -.35),
		Vector2(1.36, .35), Vector2(1.17, .49), Vector2(.42, .54),
		Vector2(-.45, .53), Vector2(-.92, .41), Vector2(-1.27, .21)]
	var sections := [Vector2(.82, -.07), Vector2(.86, .025), Vector2(.95, .21),
		Vector2(.96, .25), Vector2(1, .344), Vector2(1, .377), Vector2(.86, .377), Vector2(.86, .18)]
	var paints := [ink, tan, wood, ivory, ink, ivory, wood]
	for i in plan.size():
		var a: Vector2 = plan[i]
		var b: Vector2 = plan[(i + 1) % plan.size()]
		var p := Vector3(a.x, 0, a.y)
		var q := Vector3(b.x, 0, b.y)
		for j in paints.size():
			var low: Vector2 = sections[j]
			var high: Vector2 = sections[j + 1]
			var bottom := offset + Vector3.UP * low.y
			var top := offset + Vector3.UP * high.y
			view._patch(paints[j], top + q * high.x, top + p * high.x,
				bottom + p * low.x, bottom + q * low.x)
		var floor_center := offset + Vector3.UP * .18
		view._patch(deck, floor_center + q * .86, floor_center + p * .86, floor_center, floor_center)
	for i in 5:
		view._block(offset + Vector3(.18, .191, (i - 2) * .148), Vector3(1.70, .022, .115), wood, wood)
	for x in [-.67, .84]:
		view._block(offset + Vector3(x, .327, 0), Vector3(.22, .079, .87), tan, ivory)

static func _rowboat(view: CanvasLayer) -> void:
	var ink: Rect2 = view._uv(1, 8)
	var ivory: Rect2 = view._uv(2, 8)
	var wood: Rect2 = view._uv(4, 10)
	var tan: Rect2 = view._uv(3, 13)
	_hull(view, Vector3(1.5, .26, 1), ink, ivory, wood, view._uv(4, 9), tan)
	for x in [.56, 2.37]:
		view._block(Vector3(x, .15, 1), Vector3(.12, .16, 1.26), wood, ink)
		for z in [.45, 1.55]:
			view._block(Vector3(x, .26, z), Vector3(.12, .52, .11), wood, ink)
	view._block(Vector3(2.38, .675, 1), Vector3(.12, .078, 1.18), ivory, tan)

static func _sloop(view: CanvasLayer) -> void:
	var ink: Rect2 = view._uv(1, 26)
	var ivory: Rect2 = view._uv(2, 26)
	var wood: Rect2 = view._uv(7, 29)
	var tan: Rect2 = view._uv(3, 31)
	var mint: Rect2 = view._uv(12, 20)
	var teal: Rect2 = view._uv(12, 21)
	var center := Vector3(1.5, -.093, 1.6)
	_hull(view, center, ink, ivory, wood, view._uv(4, 26), tan)
	var mast := center + Vector3(.38, 0, 0)
	view._block(mast + Vector3(0, 1.28, 0), Vector3(.105, 2.18, .105), ivory, tan)
	view._block(mast + Vector3(0, 2.37, 0), Vector3(.135, .073, .135), tan, ink)
	view._block(mast + Vector3(-.80, .52, 0), Vector3(1.72, .055, .073), wood, ink)
	for y in [.59, 1.43, 2.24]:
		view._block(mast + Vector3(0, y, 0), Vector3(.22, .035, .136), tan, ink)
	# The off-centre mast separates a striped sea-foam foresail and a
	# shorter cream sail. Vertical seams curve out across the bow.
	for side in [-1, 1]:
		var foot: float = 1.52 if side < 0 else .72
		var depth: float = .235 if side < 0 else .115
		var rows := [0.0, .325, .54, 1.0] if side < 0 else [0.0, 1.0]
		var colors := [mint, ivory, mint] if side < 0 else [ivory]
		for i in 6:
			var a := float(i) / 6
			var b := float(i + 1) / 6
			var lo := mast + Vector3(side * (.105 + foot * a), .57 + a * .20, sin(a * PI) * depth)
			var hi := mast + Vector3(side * (.105 + foot * b), .57 + b * .20, sin(b * PI) * depth)
			var tip := mast + Vector3(side * .063, 2.32, 0)
			for row in colors.size():
				var start: float = rows[row]
				var end: float = rows[row + 1]
				var face: Rect2 = colors[row]
				if side < 0 and i == 0:
					face = teal
				# Use the centre of the one-pixel colour sample, not an
				# entire texel on a folded sail near the sub-pixel tip.
				view._patch(face.grow(-.38), lo.lerp(tip, end), hi.lerp(tip, end),
					hi.lerp(tip, start), lo.lerp(tip, start))
			view._patch(ink, lo, hi, hi - Vector3.UP * .032, lo - Vector3.UP * .032)
			if i == 5:
				view._patch(ink, tip, tip + Vector3.UP * .04, hi + Vector3.UP * .04, hi)

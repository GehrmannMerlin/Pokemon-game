extends RefCounted
## The established Rustboro sea wall's buttressed section, expressed as
## an oriented render-only strip so the same profile can continue into Route 115.
const JOIN_X := 10
const PROFILE := [
	Vector2(-.08, -.23), Vector2(.07, .08), Vector2(.42, .35),
	Vector2(.67, .46), Vector2(1.0, .018),
]

static func ocean_apron(row: int) -> Dictionary:
	# Both meshes have an 18-cell western display margin. The matching
	# source sea across the common border ends at cliff column 10.
	var cells := {}
	for x in range(-18, JOIN_X):
		cells[Vector2i(x, row)] = true
	return cells

static func emit(patch: Callable, origin: Vector3, ink: Vector2, footing: float = -.24,
		relief: float = 1.0, outside: float = -.08, cap_start: bool = true, cap_end: bool = true) -> void:
	var last := PackedVector3Array()
	for i in 5:
		var delta := .038 * sin(PI * i * .5)
		var v := origin + Vector3.BACK * (.25 * i)
		var ring := PackedVector3Array()
		for j in PROFILE.size():
			var point: Vector2 = PROFILE[j]
			var x := point.x + (delta if j in [2, 3] else 0.0)
			var h := point.y
			if j == 0:
				x = outside
				h = footing + .01
			else:
				h *= relief
			ring.append(v + Vector3(x, h, 0))
		if i > 0:
			for j in 4:
				patch.call(Rect2(ink + Vector2(3 + j * 3, (i - 1) * 4), Vector2(3, 4)),
					last[j], last[j + 1], ring[j + 1], ring[j])
		if (i == 0 and cap_start) or (i == 4 and cap_end):
			for j in 4:
				patch.call(Rect2(ink + Vector2(4, 3), Vector2(3, 6)), ring[j], ring[j + 1],
					Vector3(ring[j + 1].x, origin.y + footing, v.z),
					Vector3(ring[j].x, origin.y + footing, v.z))
		last = ring

## Bend a terrain section without diagonal ramps between grid-aligned runs.
## Callers supply unstepped rings sampled every eighth of a cell, a sorted
## list of (turn row, signed X displacement), and the independent local
## cross-section depth, [0,1] from the toe to the turf. XZ changes only:
## the original face, stair, and shelf heights still belong to each map.
static func course_point(point: Vector3, turns: Array[Vector2], depth: float) -> Vector3:
	var result := point
	for step: Vector2 in turns:
		var start := step.x - .625
		if point.z <= start:
			break
		if point.z >= step.x:
			result.x += step.y
			continue
		var turn := step.x - .35 + .23 * (depth if step.y < 0.0 else 1.0 - depth)
		var xs := [0.0, .06, .22, .78, .94, 1.0]
		var zs := [start, turn - .052, turn, turn, turn + .052, step.x]
		var j := clampi(roundi((point.z - start) * 8.0), 0, 5)
		result.x += step.y * float(xs[j])
		result.z = float(zs[j])
		break
	return result

## One continuous course for maps using the existing Rustboro profile.
## Optional fill closes to the original land grid behind each strip;
## individual maps still own its elevation, collision, and ground art.
static func emit_course(patch: Callable, base_x: float, first: float, last: float,
		ink: Vector2, turns: Array[Vector2], fill: Callable = Callable()) -> void:
	var previous := PackedVector3Array()
	var count := roundi((last - first) * 8.0)
	for i in range(count + 1):
		var z := first + i * .125
		var relief := .038 * sin(PI * i * .25)
		var ring := PackedVector3Array()
		for j in PROFILE.size():
			var section: Vector2 = PROFILE[j]
			var x := base_x + section.x + (relief if j in [2, 3] else 0.0)
			ring.append(course_point(Vector3(x, section.y, z), turns, clampf(section.x, 0.0, 1.0)))
		if i > 0:
			for j in 4:
				var uv := Rect2(ink + Vector2(3 + j * 3, ((i - 1) % 8) * 2), Vector2(3, 2)).grow(-.06)
				patch.call(uv, previous[j], previous[j + 1], ring[j + 1], ring[j])
			if fill.is_valid():
				fill.call(previous, ring, z)
		if i == 0 or i == count:
			for j in 4:
				patch.call(Rect2(ink + Vector2(4, 3), Vector2(3, 6)), ring[j], ring[j + 1],
					Vector3(ring[j + 1].x, -.24, z), Vector3(ring[j].x, -.24, z))
		previous = ring

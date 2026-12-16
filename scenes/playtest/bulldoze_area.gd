extends RefCounted
## Shared disk geometry. Anchor at the caster for Bulldoze or the frozen landing for Body Slam.
## Only the part inside the movement bounds counts towards the area.
const Layout = preload("res://scenes/playtest/arena_art.gd")
const FLOOR := Layout.FLOOR


static func reach(move: Dictionary, origin: Vector2) -> float:
	if move.has("slam_leap"):
		return _quarter_radius(origin)
	var base := float(move.get("reach", 0.0))
	if move.get("close_vfx", "") != "bulldoze":
		return base
	# Allow for the 48-sided outline being slightly inside the hit circle.
	var low := ceili(maxf(base, sqrt(FLOOR.get_area() * 0.253 / PI)))
	var target := PI * low * low
	if FLOOR.grow(-low).has_point(origin):
		return low
	# At a corner a quarter disk fits, so twice the open-floor radius suffices.
	var high := low * 2
	while low < high:
		var r := (low + high) >> 1
		if covered_area(origin, r) >= target:
			high = r
		else:
			low = r + 1
	return low


# Solve once at the apex. Do not round or inflate the footprint for a faceted outline.
static func _quarter_radius(origin: Vector2) -> float:
	var target := FLOOR.get_area() * 0.25
	var low := sqrt(target / PI)
	if FLOOR.grow(-low).has_point(origin):
		return low
	var high := 2.0 * low
	for i in 23:
		var mid := (low + high) * 0.5
		if covered_area(origin, mid) < target:
			low = mid
		else:
			high = mid
	return high


static func covered_area(origin: Vector2, radius: float) -> float:
	var near := origin.clamp(FLOOR.position, FLOOR.end) - FLOOR.position
	var far := FLOOR.size - near
	return _quadrant(near.x, near.y, radius) + _quadrant(near.x, far.y, radius) \
		+ _quadrant(far.x, near.y, radius) + _quadrant(far.x, far.y, radius)


static func _quadrant(x: float, y: float, r: float) -> float:
	if x * x + y * y <= r * r:
		return x * y
	# If the corner is outside the disk the two clipped caps don't overlap.
	return PI * r * r * 0.25 - _cap(x, r) - _cap(y, r)


static func _cap(d: float, r: float) -> float:
	if d >= r:
		return 0.0
	return 0.5 * (r * r * acos(d / r) - d * sqrt(r * r - d * d))


static func project(view, origin: Vector2, radius: float) -> Dictionary:
	var rim := PackedVector2Array()
	for i in 48:
		rim.append(view.screen_point(origin + Vector2.from_angle(i * TAU / 48.0) * radius))
	var court := PackedVector2Array([
		view.screen_point(FLOOR.position), view.screen_point(Vector2(FLOOR.end.x, FLOOR.position.y)),
		view.screen_point(FLOOR.end), view.screen_point(Vector2(FLOOR.position.x, FLOOR.end.y))
	])
	return {"rim": rim, "court": court}

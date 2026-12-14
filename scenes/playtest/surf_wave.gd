extends RefCounted

const Fighter = preload("res://scenes/playtest/fighter.gd")
const Layout = preload("res://scenes/playtest/arena_art.gd")
const RECEDE_FRAMES := 32
const IMPACT_FRAMES := 24
const CREST_HEIGHT := 192.0

var source: Fighter
var target: Fighter
var move: Dictionary
var cast: Dictionary = {}
var origin: Vector2
var heading: Vector2
var side: Vector2
var half_width: float
var step: float
var release_frame: int
var source_speed: int
var end_distance: float
var end_frame: int
var spent := false
var hit_frame := -1
var hit_position := Vector2.ZERO
var held_front := -1.0
## Set when this wave wins a clash and keeps advancing. Ranged releases stay blocked
## until the wave lands or runs out of court.
var clash_followup := false
var _advance_frame: int
var _advance_distance := 0.0


func _init(caster: Fighter, opponent: Fighter, move_config: Dictionary, frame: int) -> void:
	source = caster
	target = opponent
	move = move_config
	origin = source.position
	heading = aim(source, target)
	side = heading.orthogonal()
	half_width = float(move.width) * 0.5
	step = float(move.wave_speed) / 60.0
	release_frame = frame
	_advance_frame = frame
	source_speed = source.panel[5]
	var low := 0.0
	var high := Layout.FLOOR.size.length()
	for iteration in range(18):
		var middle := (low + high) * 0.5
		var line := cross_section(origin + heading * middle, side, half_width)
		if line.x <= line.y:
			low = middle
		else:
			high = middle
	end_distance = high
	end_frame = release_frame + ceili(end_distance / step)


static func aim(caster: Fighter, opponent: Fighter) -> Vector2:
	var direction := caster.position.direction_to(opponent.position)
	return caster.facing if direction.is_zero_approx() else direction


static func cross_section(center: Vector2, across: Vector2, width: float) -> Vector2:
	var floor_start := Layout.FLOOR.position
	var floor_end := Layout.FLOOR.end
	var low := -width
	var high := width
	for axis in range(2):
		if is_zero_approx(across[axis]):
			if center[axis] < floor_start[axis] or center[axis] > floor_end[axis]:
				return Vector2(1.0, -1.0)
			continue
		var first: float = (floor_start[axis] - center[axis]) / across[axis]
		var last: float = (floor_end[axis] - center[axis]) / across[axis]
		low = maxf(low, minf(first, last))
		high = minf(high, maxf(first, last))
	return Vector2(low, high)


func front_at(frame: int) -> float:
	if holding():
		return held_front
	return clampf(_advance_distance + float(frame - _advance_frame) * step, 0.0, end_distance)


func holding() -> bool:
	return held_front >= 0.0


func can_sweep(frame: int) -> bool:
	return not spent and not holding() and frame > _advance_frame and frame <= end_frame


func hold(frame: int, fraction: float) -> void:
	held_front = lerpf(front_at(frame - 1), front_at(frame), fraction)


func finish_clash(frame: int, advance: bool) -> void:
	_advance_distance = held_front
	_advance_frame = frame
	held_front = -1.0
	if not advance:
		spent = true
		end_distance = _advance_distance
	end_frame = frame + ceili((end_distance - _advance_distance) / step)


func recede_age(frame: int) -> int:
	return 0 if holding() else maxi(0, frame - end_frame)


func frames_until_contact(frame: int, position: Vector2) -> float:
	var offset := position - origin
	if spent or holding() or absf(offset.dot(side)) > half_width:
		return -1.0
	return (offset.dot(heading) - front_at(frame)) / step


func contact_time(frame: int, previous: Vector2, position: Vector2) -> float:
	if not can_sweep(frame):
		return -1.0
	var before := (previous - origin).dot(heading) - front_at(frame - 1)
	var after := (position - origin).dot(heading) - front_at(frame)
	if (before < 0.0 and after < 0.0) or (before > 0.0 and after > 0.0):
		return -1.0
	var crossing := 0.0 if is_equal_approx(before, after) else clampf(before / (before - after), 0.0, 1.0)
	var contact := previous.lerp(position, crossing)
	if absf((contact - origin).dot(side)) > half_width:
		return -1.0
	return crossing


static func emergence(distance: float) -> float:
	return lerpf(0.16, 1.0, smoothstep(0.0, 178.0, distance))


func projectile_clash(frame: int, start: Vector2, end: Vector2, start_height: float, end_height: float,
		radius: float, height_tolerance: float) -> Dictionary:
	var old_front := front_at(frame - 1)
	var new_front := front_at(frame)
	var from := start - origin
	var to := end - origin
	var approach := _slab(from.dot(heading) - old_front, to.dot(heading) - new_front, radius)
	var lateral := _slab(from.dot(side), to.dot(side), half_width + radius)
	var window := Vector2(maxf(approach.x, lateral.x), minf(approach.y, lateral.y))
	if window.x > window.y:
		return {}
	var probe := _projectile_intersection(old_front, new_front, start, end, start_height, end_height,
		window.x, radius, height_tolerance)
	if not probe.is_empty():
		return probe
	# A descending shot can first reach the crest partway through its horizontal crossing.
	var low := window.x
	var high := window.y
	probe = _projectile_intersection(old_front, new_front, start, end, start_height, end_height,
		high, radius, height_tolerance)
	if probe.is_empty():
		high = (low + high) * 0.5
		probe = _projectile_intersection(old_front, new_front, start, end, start_height, end_height,
			high, radius, height_tolerance)
		if probe.is_empty():
			return {}
	for iteration in range(8):
		var middle := (low + high) * 0.5
		var sample := _projectile_intersection(old_front, new_front, start, end, start_height, end_height,
			middle, radius, height_tolerance)
		if sample.is_empty():
			low = middle
		else:
			high = middle
			probe = sample
	return probe


func _projectile_intersection(old_front: float, new_front: float, start: Vector2, end: Vector2,
		start_height: float, end_height: float, time: float, radius: float, tolerance: float) -> Dictionary:
	var distance := lerpf(old_front, new_front, time)
	var center := origin + heading * distance
	var section := cross_section(center, side, half_width)
	var projectile := start.lerp(end, time)
	var across := (projectile - center).dot(side)
	if section.x > section.y or across < section.x - radius or across > section.y + radius:
		return {}
	var lateral := clampf(across, section.x, section.y)
	var tip := center + side * lateral
	if projectile.distance_squared_to(tip) > radius * radius + 0.1:
		return {}
	var height := lerpf(start_height, end_height, time)
	if height > _crest_height(distance, lateral) + tolerance:
		return {}
	return {"time": time, "position": tip, "height": height}


func wave_clash(other: RefCounted, frame: int) -> Dictionary:
	var start := origin + heading * front_at(frame - 1)
	var finish := origin + heading * front_at(frame)
	var other_start: Vector2 = other.origin + other.heading * other.front_at(frame - 1)
	var other_finish: Vector2 = other.origin + other.heading * other.front_at(frame)
	var window := Vector2(0.0, 1.0)
	# The two moving front segments overlap only when both of their normal axes overlap.
	for axis: Vector2 in [heading, other.heading]:
		var span := half_width * absf(side.dot(axis)) + float(other.half_width) * absf(Vector2(other.side).dot(axis))
		var contact := _slab((start - other_start).dot(axis), (finish - other_finish).dot(axis), span + 0.05)
		window = Vector2(maxf(window.x, contact.x), minf(window.y, contact.y))
	if window.x > window.y:
		return {}
	for time: float in [window.x, (window.x + window.y) * 0.5, window.y]:
		var center := start.lerp(finish, time)
		var other_center := other_start.lerp(other_finish, time)
		var section := cross_section(center, side, half_width)
		var other_section := cross_section(other_center, other.side, other.half_width)
		if section.x > section.y or other_section.x > other_section.y:
			continue
		var point := _wave_intersection(center, section, other_center, other.side, other_section)
		if not point.is_finite():
			continue
		var relative := point - origin
		var other_relative := point - Vector2(other.origin)
		var height := minf(_crest_height(relative.dot(heading), relative.dot(side)),
			other._crest_height(other_relative.dot(other.heading), other_relative.dot(other.side)))
		return {"time": time, "position": point, "height": height * 0.36}
	return {}


func _wave_intersection(center: Vector2, span: Vector2, other_center: Vector2, other_side: Vector2,
		other_span: Vector2) -> Vector2:
	if absf(side.cross(other_side)) < 0.001:
		# Opposing parallel fronts meet along an interval. Center the splash on it.
		var offset := other_center - center
		var a := (offset + other_side * other_span.x).dot(side)
		var b := (offset + other_side * other_span.y).dot(side)
		var start := maxf(span.x, minf(a, b))
		var end := minf(span.y, maxf(a, b))
		if start > end or absf(offset.dot(heading)) > 0.5:
			return Vector2.INF
		return center + side * ((start + end) * 0.5) + heading * offset.dot(heading) * 0.5
	var segment := Geometry2D.get_closest_points_between_segments(center + side * span.x,
		center + side * span.y, other_center + other_side * other_span.x,
		other_center + other_side * other_span.y)
	return (segment[0] + segment[1]) * 0.5 if segment[0].distance_squared_to(segment[1]) <= 0.25 else Vector2.INF


func _crest_height(distance: float, lateral: float) -> float:
	var shoulder := pow(maxf(0.0, cos(clampf(absf(lateral) / half_width, 0.0, 1.0) * PI * 0.5)), 0.67)
	return CREST_HEIGHT * emergence(distance) * (0.16 + 0.84 * shoulder)


static func _slab(start: float, end: float, extent: float) -> Vector2:
	var travel := end - start
	if is_zero_approx(travel):
		return Vector2(0.0, 1.0) if absf(start) <= extent else Vector2(1.0, 0.0)
	var a := (-extent - start) / travel
	var b := (extent - start) / travel
	return Vector2(maxf(0.0, minf(a, b)), minf(1.0, maxf(a, b)))

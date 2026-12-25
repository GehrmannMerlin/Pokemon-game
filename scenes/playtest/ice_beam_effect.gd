extends RefCounted

const ArenaArt = preload("res://scenes/playtest/arena_art.gd")
const ProjectilePath = preload("res://scenes/playtest/projectile_path.gd")
const ICE := Color("#69c6ed")
const FROST := Color("#b7eafd")
const WHITE := Color("#efffff")
const STRIP_STEP := 22.0
const BLOCK_STEP := 45.0
const THAW_WAIT := 9
const THAW_WAVE := 30
const THAW_FADE := 33
const BEAM_FADE := 11
const IMPACT_FRAMES := 35
static var block_shape := PackedVector2Array([
	Vector2(-1.0, 0.0), Vector2(-0.76, -0.65), Vector2(-0.38, -1.0),
	Vector2(0.27, -0.96), Vector2(0.76, -0.63), Vector2(1.0, -0.04), Vector2(0.06, 0.08),
])
static var block_front := PackedVector2Array([
	Vector2(-1.0, 0.0), Vector2(-0.76, -0.65), Vector2(-0.38, -1.0), Vector2(0.13, -0.67), Vector2(0.06, 0.08),
])
static var block_cap := PackedVector2Array([Vector2(-0.38, -1.0), Vector2(0.27, -0.96), Vector2(0.13, -0.67)])
static var block_edge := PackedVector2Array([Vector2(-0.9, -0.03), Vector2(-0.76, -0.65),
	Vector2(-0.38, -1.0), Vector2(-0.30, -0.61), Vector2(0.06, 0.08)])

var direction: Vector2
var front: Vector2
var travel := 0.0
var launch_frame: int
var stop_frame := -1
var impact_frame := -1
var _joined_clash := false
var _lift: Vector2
var _muzzle: Vector2
var _floor: Rect2
var _path: ProjectilePath
var _step: float


func _init(start: Vector2, heading: Vector2, muzzle: Vector2, lift: Vector2, bounds: Rect2,
		height: float, step: float, frame: int) -> void:
	front = start
	direction = heading
	_lift = lift
	_muzzle = muzzle
	_floor = bounds
	_path = ProjectilePath.new(start, heading, height)
	_step = step
	launch_frame = frame


func move_front(point: Vector2, height: float) -> void:
	_path.add(point, height)
	travel = _path.length
	front = point


func stop(frame: int) -> void:
	if stop_frame < 0:
		stop_frame = frame


func hold_for_clash() -> void:
	_joined_clash = true


## Preserve the original muzzle and ice path when the tree wall yields.
func resume_from_tree_clash(point:Vector2,height:float)->void:
	_joined_clash=false
	stop_frame=-1
	move_front(point,height)


func expired(frame: int) -> bool:
	return stop_frame >= 0 and frame >= stop_frame + THAW_WAIT + THAW_WAVE + THAW_FADE


func frost_alpha(distance: float, frame: int) -> float:
	if stop_frame < 0:
		return 1.0
	var drift := (1.0 - distance / maxf(1.0, travel)) * THAW_WAVE
	return 1.0 - smoothstep(0.0, THAW_FADE, frame - stop_frame - THAW_WAIT - drift)


func draw_ground(canvas: CanvasItem, frame: int) -> void:
	for index in range(ceili(travel / STRIP_STEP)):
		var start := index * STRIP_STEP
		var end := minf(travel, start + STRIP_STEP)
		var center := (start + end) * 0.5
		var alpha := frost_alpha(center, frame)
		if alpha <= 0.01:
			continue
		var width_start := _strip_width(start)
		var width_end := _strip_width(end)
		var tint := ICE.lerp(FROST, 0.22 + 0.58 * _sample(index * 101))
		_draw_strip(canvas, start, end, width_start, width_end, Color(tint, alpha * 0.64))
		_draw_strip(canvas, start, end, width_start * 0.73, width_end * 0.73, Color(FROST, alpha * 0.23))
		if (index % 2) == 0 and end - start > 11.0:
			var crack := _floor_point(start, (_sample(index * 251) - 0.5) * width_start)
			var junction := _floor_point(center, (_sample(index * 263) - 0.5) * width_end * 1.35)
			var tip := _floor_point(end, (_sample(index * 271) - 0.5) * width_end)
			canvas.draw_polyline(PackedVector2Array([crack, junction, tip]), Color("#438bad", alpha * 0.53), 1.6)
			canvas.draw_line(junction, _floor_point(end, width_end * 0.55), Color(WHITE, alpha * 0.52), 1.25)


func draw_blocks(canvas: CanvasItem, frame: int, near: bool) -> void:
	var side := 1.0 if near else -1.0
	for index in range(maxi(0, floori((travel - 22.0) / BLOCK_STEP) + 1)):
		var distance := 22.0 + index * BLOCK_STEP
		var seed := index * 47 + (911 if near else 13)
		var grown := smoothstep(1.0, 11.0, frame - launch_frame - distance / _step)
		var alpha := frost_alpha(distance, frame)
		if grown <= 0.0 or alpha <= 0.01:
			continue
		var point := _floor_point(distance + 8.0 * (_sample(seed + 1) - 0.5), side * (46.0 + 8.0 * _sample(seed + 3)))
		var along: Vector2 = _path.sample(distance).direction
		var width := lerpf(15.0, 24.0, _sample(seed + 4))
		var height := lerpf(37.0, 69.0, _sample(seed + 5)) * grown * lerpf(0.42, 1.0, alpha)
		var lean := lerpf(-0.15, 0.15, _sample(seed + 6))
		draw_block(canvas, _clamp_ground(point - along * width * 0.67), width * 0.55, height * 0.50, -lean, alpha * 0.85)
		draw_block(canvas, _clamp_ground(point + along * width * 0.64), width * 0.47, height * 0.40, lean, alpha * 0.84)
		draw_block(canvas, point, width, height, lean, alpha)
		if grown < 0.98 or alpha < 0.88:
			var fleck := point - ArenaArt.visual_lift(height * 1.18) + _side(along) * (_sample(seed + 7) - 0.5) * width
			_diamond(canvas, fleck, along, 2.3, 3.8, Color(WHITE, alpha * 0.66))


func draw_beam(canvas: CanvasItem, frame: int) -> void:
	if _joined_clash:
		return
	var age := frame - launch_frame
	var alpha := 1.0 if stop_frame < 0 else 1.0 - smoothstep(0.0, BEAM_FADE, frame - stop_frame)
	if age <= 5:
		var flash := 1.0 - float(age) / 6.0
		canvas.draw_circle(_muzzle, 8.0 + age * 1.2, Color(ICE, flash * 0.39))
		_diamond(canvas, _muzzle, direction, 13.0, 5.0, Color(WHITE, flash))
	if travel > 0.0 and alpha > 0.0:
		var head := _head()
		var heading: Vector2 = _path.sample(travel).direction
		var beam := PackedVector2Array([_muzzle])
		for distance: float in _path.distances:
			if distance > 0.0:
				beam.append(_beam_point(distance))
		_draw_light(canvas, beam, 1.0, alpha)
		if stop_frame < 0:
			_diamond(canvas, head, heading, 14.0, 9.0, Color(ICE, alpha * 0.78))
			_diamond(canvas, head, heading, 10.0, 4.5, Color(WHITE, alpha))
		for index in range(10):
			var phase := fposmod(age * 0.078 + _sample(index * 181), 1.0)
			var distance := maxf(0.0, travel - phase * 230.0)
			var point := _beam_point(distance)
			point += _side(_path.sample(distance).direction) * (_sample(index * 337 + 37) - 0.5) * (15.0 + phase * 15.0)
			_diamond(canvas, point, heading, 3.0, 2.1, Color(FROST, alpha * (1.0 - phase) * 0.86))
	_draw_impact(canvas, frame)


static func draw_clash_beam(canvas: CanvasItem, muzzle: Vector2, head: Vector2, scale: float, age: int) -> void:
	var heading := muzzle.direction_to(head)
	if heading.is_zero_approx():
		return
	var length := muzzle.distance_to(head)
	var intensity := 0.94 + sin(float(age) * 0.25) * 0.06
	_draw_light(canvas, PackedVector2Array([muzzle, head]), scale, intensity)
	_diamond(canvas, head, heading, 14.0 * scale, 9.0 * scale, Color(ICE, 0.78))
	_diamond(canvas, head, heading, 10.0 * scale, 4.5 * scale, WHITE)
	for index in range(10):
		var phase := fposmod(age * 0.078 + _sample(index * 181), 1.0)
		var point := head - heading * minf(length, phase * 230.0 * scale)
		point += _side(heading) * (_sample(index * 337 + 37) - 0.5) * (15.0 + phase * 15.0) * scale
		_diamond(canvas, point, heading, 3.0 * scale, 2.1 * scale, Color(FROST, (1.0 - phase) * 0.86))


static func _draw_light(canvas: CanvasItem, beam: PackedVector2Array, scale: float, alpha: float) -> void:
	canvas.draw_polyline(beam, Color(ICE, alpha * 0.23), 32.0 * scale, true)
	canvas.draw_polyline(beam, Color(ICE, alpha * 0.59), 17.0 * scale, true)
	canvas.draw_polyline(beam, Color(FROST, alpha * 0.77), 8.0 * scale, true)
	canvas.draw_polyline(beam, Color(WHITE, alpha * 0.80), 3.1 * scale, true)


static func draw_charge(canvas: CanvasItem, point: Vector2, heading: Vector2, age: int, duration: int) -> void:
	var power := smoothstep(0.0, maxf(1.0, duration - 2.0), float(age))
	canvas.draw_circle(point, 3.0 + 10.0 * power, Color(ICE, power * 0.31))
	canvas.draw_circle(point, 2.0 + 4.0 * power, Color(WHITE, power * 0.96))
	for index in range(10):
		var phase := fposmod(age * 0.065 + _sample(index * 119), 1.0)
		var angle := _sample(index * 9389 + 21) * TAU + age * 0.03
		var particle := point + Vector2.from_angle(angle) * lerpf(31.0, 5.0, phase)
		_diamond(canvas, particle, heading, 2.5, 3.2, Color(FROST, power * phase))


func _draw_impact(canvas: CanvasItem, frame: int) -> void:
	var age := float(frame - impact_frame)
	if impact_frame < 0 or age >= IMPACT_FRAMES:
		return
	var point := _head()
	var flash := 1.0 - smoothstep(0.0, 7.0, age)
	canvas.draw_circle(point, 23.0 + age * 0.7, Color(ICE, flash * 0.38))
	_diamond(canvas, point, direction, 52.0 + age * 0.6, 13.0, Color(WHITE, flash * 0.91))
	for index in range(22):
		var seed := _sample(index * 287 + 13)
		var axis := Vector2.from_angle(_sample(index * 483 + 29) * TAU)
		var distance := age * lerpf(2.0, 9.0, seed) * (1.0 - age * 0.013)
		var chip := point + axis * distance + direction * age
		chip += ArenaArt.visual_lift(age * (age * 0.027 - 0.74))
		var alpha := (1.0 - smoothstep(12.0, float(IMPACT_FRAMES), age)) * lerpf(0.42, 0.98, seed)
		var size := lerpf(1.5, 10.0, seed) * lerpf(1.0, 0.34, smoothstep(9.0, 35.0, age))
		_diamond(canvas, chip, axis.rotated(age * 0.065), size, size * 0.40, Color(ICE, alpha))
		_diamond(canvas, chip, axis.rotated(age * 0.065), size * 0.62, size * 0.21, Color(WHITE, alpha))


func _draw_strip(canvas: CanvasItem, start: float, end: float, width_start: float, width_end: float, color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([
		_floor_point(start, -width_start), _floor_point(end, -width_end),
		_floor_point(end, width_end), _floor_point(start, width_start),
	]), color)


static func draw_block(canvas: CanvasItem, point: Vector2, width: float, height: float, lean: float, alpha: float) -> void:
	canvas.draw_set_transform(point, lean, Vector2(width, height / ArenaArt.GROUND_PROJECTION.y))
	canvas.draw_colored_polygon(block_shape, Color("#4292c3", alpha * 0.92))
	canvas.draw_colored_polygon(block_front, Color("#75c4e8", alpha))
	canvas.draw_colored_polygon(block_cap, Color("#d4f8ff", alpha))
	canvas.draw_colored_polygon(block_edge, Color("#aadff2", alpha * 0.65))
	canvas.draw_line(Vector2(-0.38, -1.0), Vector2(0.13, -0.67), Color(WHITE, alpha * 0.92))
	canvas.draw_line(Vector2(0.13, -0.67), Vector2(0.06, 0.08), Color(FROST, alpha * 0.84))
	canvas.draw_set_transform(Vector2.ZERO)


static func _diamond(canvas: CanvasItem, point: Vector2, axis: Vector2, length: float, width: float, color: Color) -> void:
	var side := axis.orthogonal() * width
	var along := axis * length
	canvas.draw_colored_polygon(PackedVector2Array([point + along, point + side, point - along, point - side]), color)


func _head() -> Vector2:
	return _beam_point(travel)


func _beam_point(distance: float) -> Vector2:
	var piece := _path.sample(distance)
	var elevated: Vector2 = piece.point - _lift - ArenaArt.visual_lift(piece.height)
	return _muzzle.lerp(elevated, smoothstep(0.0, 72.0, distance))


func _strip_width(distance: float) -> float:
	return 65.0 + sin(distance * 0.044) * 6.0 + sin(distance * 0.103 + 1.8) * 4.0


func _floor_point(distance: float, lateral: float) -> Vector2:
	var piece := _path.sample(distance)
	return _clamp_ground(Vector2(piece.point) + _side(piece.direction) * lateral)


static func _side(heading: Vector2) -> Vector2:
	var normal := heading.orthogonal()
	return -normal if normal.y < 0.0 else normal


func _clamp_ground(point: Vector2) -> Vector2:
	return point.clamp(_floor.position, _floor.end)


static func _sample(seed: int) -> float:
	return fposmod(sin(float(seed) * 17.175 + 8.13) * 43758.52, 1.0)

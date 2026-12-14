extends RefCounted

const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const Layout = preload("res://scenes/playtest/arena_art.gd")
const ProjectilePath = preload("res://scenes/playtest/projectile_path.gd")
const DUST = preload("res://assets/pokemon/vfx/earthquake-dust.png")
const LIFT_PHASE := 0.43
const LIFT_FRAMES := 20
const IMPACT_FRAMES := 26
const MISS_FRAMES := 30
const BASE_LIFT := 48.0
const RADIUS := 53.0
const OUTLINE := Color("#282627")
const SHADE := Color("#54483f")
const STONE := Color("#99816a")
const SUN := Color("#e1c7a0")
const SPARK := Color("#fff1c8")
const FACE_LIGHT := Vector3(-0.48, 0.73, 0.48)
# Unit icosahedron, deformed per stone so the rotating facets have uneven lengths.
const VERTICES := [
	Vector3(-0.526, 0.851, 0), Vector3(0.526, 0.851, 0), Vector3(-0.526, -0.851, 0), Vector3(0.526, -0.851, 0),
	Vector3(0, -0.526, 0.851), Vector3(0, 0.526, 0.851), Vector3(0, -0.526, -0.851), Vector3(0, 0.526, -0.851),
	Vector3(0.851, 0, -0.526), Vector3(0.851, 0, 0.526), Vector3(-0.851, 0, -0.526), Vector3(-0.851, 0, 0.526),
]
const FACES := [
	[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11],
	[1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
	[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9],
	[4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1],
]


static func charge_point(source: Fighter, target: Fighter) -> Vector2:
	return source.position + source.facing * minf(68.0, source.position.distance_to(target.position) * 0.66)


static func flight_rotation(distance: float) -> float:
	return 1.7 + distance * 0.004


static func draw_charge(canvas: CanvasItem, view: Arena, source: Fighter, target: Fighter, progress: float) -> void:
	var lift := smoothstep(LIFT_PHASE - 0.07, 0.97, progress)
	if lift <= 0.0:
		return
	var paw := source.position + source.facing * 18.0
	var ground := paw.lerp(charge_point(source, target), lift)
	var height := source.height + lerpf(8.0, BASE_LIFT, lift)
	var radius := RADIUS * lerpf(0.19, 1.0, lift)
	for index in range(2):
		var side := -1.0 if index == 0 else 1.0
		var offset := source.facing * lerpf(-10.0, -35.0 - index * 17.0, lift)
		offset += source.facing.orthogonal() * side * lerpf(16.0, 34.0, lift)
		var stone_height := height + lerpf(4.0, side * 25.0, lift)
		_draw_boulder(canvas, view.screen_point(ground + offset, stone_height),
			radius * view.screen_scale(ground + offset) * (0.53 - 0.06 * index), progress * 1.7 + index, 31.0 + index)
	_draw_boulder(canvas, view.screen_point(ground, height), radius * view.screen_scale(ground), progress * 1.7, 7.0)


static func draw_flight(canvas: CanvasItem, view: Arena, effect: Dictionary, age: int) -> void:
	var path: ProjectilePath = effect.path
	var target: Fighter = effect.target
	var position: Vector2 = effect.position
	var room := maxf(0.0, position.distance_to(target.position) - float(effect.move.width) * 0.5)
	var offset: Vector2 = effect.rock_launch_offset
	# Ease from the visible launch position onto the shared flight path.
	var shift := (offset * (1.0 - smoothstep(0.0, 176.0, path.length))).limit_length(room)
	var point := position + shift
	var total := path.length + room
	var arch := _arc_height(path.length, total)
	var lift := float(effect.height) + BASE_LIFT + arch
	var rotation := flight_rotation(path.length)
	_draw_floor_shadow(canvas, view, point, lift)
	for index in range(8):
		var gap := 37.0 + float(index) * 13.0
		if path.length < gap:
			break
		var sample := path.sample(path.length - gap)
		var direction: Vector2 = sample.direction
		var jitter := _sample(float(index) + 3.0)
		var crumb := Vector2(sample.point) + shift + direction.orthogonal() * lerpf(-35.0, 35.0, jitter)
		var height := float(sample.height) + BASE_LIFT + _arc_height(path.length - gap, total) - 36.0 * jitter
		var pulse := 0.66 + 0.20 * sin(float(age) * 0.23 + index * 2.1)
		_draw_chip(canvas, view.screen_point(crumb, maxf(6.0, height)),
			(3.5 + 5.4 * jitter) * view.screen_scale(crumb), rotation + index, pulse * (1.0 - float(index) * 0.066))
	for index in range(2):
		var side := -1.0 if index == 0 else 1.0
		var gap := 35.0 + 17.0 * index
		var sample := path.sample(path.length - gap)
		var stone := Vector2(sample.point) + shift + Vector2(sample.direction).orthogonal() * side * 34.0
		var height := float(sample.height) + BASE_LIFT + arch * 0.88 + side * 25.0
		height += sin(float(age) * 0.21 + index * 2.5) * 6.0
		_draw_boulder(canvas, view.screen_point(stone, height),
			RADIUS * view.screen_scale(stone) * (0.53 - 0.06 * index), rotation * (1.0 + index * 0.24) + index, 31.0 + index)
	_draw_boulder(canvas, view.screen_point(point, lift), RADIUS * view.screen_scale(point), rotation, 7.0)


static func draw_lift(canvas: CanvasItem, view: Arena, burst: Dictionary) -> void:
	var point: Vector2 = burst.position
	var age := _age(burst)
	_draw_dust(canvas, view, point, burst.direction, age, 0.75)
	for index in range(7):
		var seed := _sample(float(index) + 13.0)
		var t := clampf((age - float(index % 3)) / lerpf(12.0, 17.0, seed), 0.0, 1.0)
		var ray := Vector2(burst.direction).rotated(lerpf(-1.30, 1.30, seed))
		var drift := point + ray * t * lerpf(35.0, 78.0, seed)
		var y := sin(t * PI) * lerpf(13.0, 44.0, seed)
		_draw_chip(canvas, view.screen_point(drift, y), lerpf(4.0, 10.0, seed) * view.screen_scale(drift),
			age * 0.24 + seed, 1.0 - smoothstep(0.72, 1.0, t))


static func draw_impact(canvas: CanvasItem, view: Arena, burst: Dictionary) -> void:
	var point: Vector2 = burst.position
	var direction: Vector2 = burst.direction
	var age := _age(burst)
	var height := float(burst.height) + BASE_LIFT
	if burst.grounded:
		_draw_dust(canvas, view, point, direction, age, 1.0)
	_draw_fragments(canvas, view, point, direction, height, age, 1.0)
	var center := view.screen_point(point, height)
	var scale := view.screen_scale(point)
	var glow := 1.0 - smoothstep(0.0, 4.0, age)
	if glow > 0.0:
		var axis := center.direction_to(view.screen_point(point + direction * 56.0, height))
		canvas.draw_circle(center, (48.0 + 7.0 * age) * scale, Color(SUN, glow * 0.42), true, -1.0, true)
		for i in range(6):
			var ray := axis.rotated(float(i) * TAU / 6.0 + 0.18)
			var along := 46.0 * scale * glow
			canvas.draw_colored_polygon(PackedVector2Array([center - ray.orthogonal() * 6.5 * scale,
				center + ray * along, center + ray.orthogonal() * 6.5 * scale]), Color(SPARK, glow * 0.88))


static func draw_miss(canvas: CanvasItem, view: Arena, burst: Dictionary) -> void:
	var origin: Vector2 = burst.position
	var direction: Vector2 = burst.direction
	var age := _age(burst)
	var skid := minf(age, 10.0) * 7.2
	var projected := origin + direction * skid
	var point := _on_court(projected)
	if not point.is_equal_approx(projected):
		var side := direction.orthogonal()
		if side.dot(Layout.FLOOR.get_center() - point) < 0.0:
			side = -side
		point = _on_court(point + side * projected.distance_to(point) * 0.85)
	var spin := float(burst.spin) + age * 0.16
	if age < 10.0:
		var t := age / 10.0
		var lift := lerpf(BASE_LIFT + float(burst.height), 22.0, t * t)
		for index in range(2):
			var side := -1.0 if index == 0 else 1.0
			var stone := _on_court(point - direction * (35.0 + index * 17.0) + direction.orthogonal() * side * 34.0)
			_draw_boulder(canvas, view.screen_point(stone, maxf(12.0, lift + side * 22.0)),
				RADIUS * 0.48 * view.screen_scale(stone), spin + index, 31.0 + index)
		_draw_boulder(canvas, view.screen_point(point, lift), RADIUS * view.screen_scale(point), spin, 7.0)
	else:
		_draw_dust(canvas, view, point, direction, age - 10.0, 0.46)
		_draw_fragments(canvas, view, point, direction, 23.0, age - 10.0, 0.66)


static func draw_held(canvas: CanvasItem, center: Vector2, scale: float, age: float, heading: Vector2) -> void:
	var across := heading.orthogonal()
	_draw_boulder(canvas, center - heading * 27.0 * scale - across * 28.0 * scale, 22.0 * scale, age * 0.075, 31.0)
	_draw_boulder(canvas, center - heading * 37.0 * scale + across * 29.0 * scale, 19.0 * scale, age * 0.091, 32.0)
	_draw_boulder(canvas, center, 44.0 * scale, age * 0.063 + 1.7, 7.0)


static func camera_offset(burst: Dictionary) -> Vector2:
	var age := _age(burst)
	var decay := 1.0 - smoothstep(0.0, 8.0, age)
	var direction: Vector2 = burst.direction
	return Vector2(direction.x * 9.0 * cos(age * 1.60), 7.0 * cos(age * 1.9)) * decay


static func _draw_boulder(canvas: CanvasItem, center: Vector2, radius: float, rotation: float, seed: float) -> void:
	var roll := Basis(Vector3(0.46, 0.71, 0.45).normalized(), rotation)
	var turned := Basis(Vector3.BACK, rotation * 0.38 + seed * 0.17) * roll
	var geometry := PackedVector3Array()
	var points := PackedVector2Array()
	for index in range(VERTICES.size()):
		var stretch := lerpf(0.81, 1.17, _sample(seed + index * 6.3))
		var vertex: Vector3 = turned * (VERTICES[index] * Vector3(1.12, 0.94, 0.96) * stretch)
		geometry.append(vertex)
		points.append(center + Vector2(vertex.x, -vertex.y) * radius)
	var silhouette := Geometry2D.convex_hull(points)
	canvas.draw_colored_polygon(silhouette.slice(0, silhouette.size() - 1), OUTLINE)
	for index in range(FACES.size()):
		var face: Array = FACES[index]
		var normal := (geometry[face[1]] - geometry[face[0]]).cross(geometry[face[2]] - geometry[face[0]]).normalized()
		if normal.z <= 0.0:
			continue
		var face_points := PackedVector2Array([points[face[0]], points[face[1]], points[face[2]]])
		var brightness := clampf(0.24 + normal.dot(FACE_LIGHT) * 0.66 + _sample(seed + index * 4.7) * 0.18, 0.0, 1.0)
		var tint := SHADE.lerp(STONE, smoothstep(0.0, 0.65, brightness)).lerp(SUN, smoothstep(0.58, 1.0, brightness))
		canvas.draw_colored_polygon(face_points, tint)
		if radius >= 10.0 and index % 3 == 1:
			var mark := face_points[0] * 0.29 + face_points[1] * 0.39 + face_points[2] * 0.32
			var chip := face_points[1].lerp(face_points[2], 0.48)
			canvas.draw_line(mark, mark.lerp(chip, 0.62), Color(tint.lerp(SHADE, 0.63), 0.72), maxf(1.0, radius * 0.036), true)
	canvas.draw_polyline(silhouette, OUTLINE, maxf(1.0, radius * 0.058), true)


static func _draw_fragments(canvas: CanvasItem, view: Arena, point: Vector2, direction: Vector2,
		height: float, age: float, strength: float) -> void:
	for index in range(18):
		var seed := _sample(9.0 + index * 14.3)
		var duration := lerpf(13.0, 24.0, _sample(21.0 + index * 7.4))
		var t := clampf(age / duration, 0.0, 1.0)
		var side := -1.0 if index % 2 == 0 else 1.0
		var ray := direction.rotated(side * lerpf(0.18, 2.44, seed))
		var spread := 1.0 - (1.0 - t) ** 1.65
		var slab := index < 5
		var separation := lerpf(10.0, 32.0, seed) if slab else 0.0
		var distance := (separation + lerpf(64.0, 166.0, seed) * spread) * strength
		var ground := _on_court(point + ray * distance)
		var loft := height * (1.0 - t * t) + sin(t * PI) * lerpf(9.0, 69.0, seed) * strength
		var width := (lerpf(19.0, 32.0, seed) if slab else lerpf(3.0, 13.0, seed)) * strength
		var appear := lerpf(0.62 if slab else 0.0, 1.0, smoothstep(0.0, 2.0, age))
		var alpha := (1.0 - smoothstep(0.56, 1.0, t)) * appear
		_draw_chip(canvas, view.screen_point(ground, loft), width * view.screen_scale(ground),
			age * lerpf(-0.31, 0.35, seed) + index, alpha)


static func _draw_chip(canvas: CanvasItem, center: Vector2, radius: float, rotation: float, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var points := PackedVector2Array()
	for vertex: Vector2 in [Vector2(-0.86, 0.23), Vector2(-0.54, -0.74), Vector2(0.57, -0.47),
			Vector2(0.91, 0.18), Vector2(0.12, 0.62)]:
		points.append(center + vertex.rotated(rotation) * radius)
	canvas.draw_colored_polygon(points, Color(STONE, alpha))
	canvas.draw_colored_polygon(PackedVector2Array([points[0], points[1], points[2], center]), Color(SUN, alpha * 0.88))
	canvas.draw_colored_polygon(PackedVector2Array([center, points[2], points[3], points[4]]), Color(SHADE, alpha * 0.87))


static func _draw_dust(canvas: CanvasItem, view: Arena, origin: Vector2, direction: Vector2,
		age: float, strength: float) -> void:
	var spread := 1.0 - exp(-age * 0.15)
	var opacity := smoothstep(0.0, 3.0, age) * (1.0 - smoothstep(9.0, 23.0, age)) * strength
	if opacity <= 0.0:
		return
	for index in range(7):
		var seed := _sample(39.0 + index * 8.3)
		var ray := direction.rotated(float(index) * TAU / 7.0)
		var point := _on_court(origin + ray * lerpf(28.0, 104.0, seed) * spread * strength)
		var size := Vector2(1.15, 0.68) * (23.0 + 55.0 * spread) * view.screen_scale(point) * strength
		var center := view.screen_point(point, 4.0 + 15.0 * spread * seed)
		canvas.draw_texture_rect_region(DUST, Rect2(center - size * 0.5, size),
			Rect2(Vector2((index % 4) * 128.0, 0), Vector2(128.0, 128.0)), Color(SUN, opacity * (0.49 + seed * 0.32)))


static func _draw_floor_shadow(canvas: CanvasItem, view: Arena, point: Vector2, lift: float) -> void:
	if not Layout.FLOOR.has_point(point):
		return
	var center := view.screen_point(point, 1.0)
	var scale := view.screen_scale(point)
	canvas.draw_set_transform(center, 0.0, Vector2(1.0, 0.39))
	canvas.draw_circle(Vector2.ZERO, 38.0 * scale, Color(0.10, 0.09, 0.085, 0.34 / (1.0 + lift * 0.013)), true, -1.0, true)
	canvas.draw_set_transform(Vector2.ZERO)


static func _arc_height(distance: float, total: float) -> float:
	var phase := clampf(distance / maxf(1.0, total), 0.0, 1.0)
	return sin(phase * PI) * minf(105.0, total * 0.23)


static func _on_court(point: Vector2) -> Vector2:
	return point.clamp(Layout.FLOOR.position, Layout.FLOOR.end)


static func _age(burst: Dictionary) -> float:
	return float(int(burst.max) - int(burst.left))


static func _sample(seed: float) -> float:
	return fposmod(sin(seed * 12.9898) * 43758.5453, 1.0)

extends RefCounted

const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const ProjectilePath = preload("res://scenes/playtest/projectile_path.gd")
const RADIUS := 62.0
const HELD_RADIUS := RADIUS * 0.85
const LIFT := 49.0
const CHARGE_DISTANCE := 106.0
const IMPACT_FRAMES := 13
const IMPACT_RADIUS := 148.0
const NAVY := Color("#081537")
const DEEP_BLUE := Color("#143a93")
const BLUE := Color("#397df1")
const PALE := Color("#a9e7ff")
const WHITE := Color("#f6fdff")


static func charge_point(source: Fighter, target: Fighter) -> Vector2:
	var reach := minf(CHARGE_DISTANCE, source.position.distance_to(target.position) * 0.72)
	return source.position + source.facing * reach


static func charge_radius(progress: float) -> float:
	return RADIUS * lerpf(0.16, 1.0, smoothstep(0.0, 0.80, progress))


static func flight_radius(age: float) -> float:
	return RADIUS * (1.0 + 0.075 * (1.0 - smoothstep(0.0, 5.0, age)))


static func flight_point(effect: Dictionary, age: float) -> Vector2:
	var position: Vector2 = effect.position
	var offset: Vector2 = effect.orb_launch_offset
	var target: Fighter = effect.target
	var room := maxf(0.0, position.distance_to(target.position) - float(effect.move.width) * 0.5)
	return position + (offset * (1.0 - smoothstep(0.0, 5.0, age))).limit_length(room)


static func draw_charge(canvas: CanvasItem, view: Arena, source: Fighter, target: Fighter,
		age: float, progress: float) -> void:
	var point := charge_point(source, target)
	var center := view.screen_point(point, source.height + LIFT)
	var scale := view.screen_scale(point)
	var radius := charge_radius(progress) * scale
	for index in range(8):
		var seed := float(index) / 8.0
		var phase := fposmod(progress * 1.75 + seed, 1.0)
		var angle := seed * TAU + age * (0.085 + 0.065 * seed)
		var radial := Vector2.from_angle(angle) * Vector2(1.0, 0.74)
		var distance := lerpf(RADIUS * (1.45 + 0.44 * seed) * scale, radius * 0.70, phase)
		var point_on_orbit := center + radial * distance
		var strength := sin(phase * PI) * smoothstep(0.0, 0.25, progress)
		var tail := radial.rotated(-0.44) * lerpf(19.0, 7.0, phase) * scale
		canvas.draw_line(point_on_orbit + tail, point_on_orbit, Color(BLUE, strength * 0.70),
			maxf(1.1, 4.8 * scale * strength), true)
		canvas.draw_circle(point_on_orbit, maxf(0.7, 4.1 * scale * strength),
			Color(PALE.lerp(WHITE, seed), strength), true, -1.0, true)
	_draw_orb(canvas, center, radius, age * 0.18)


static func draw_flight(canvas: CanvasItem, view: Arena, effect: Dictionary, age: float) -> void:
	var point := flight_point(effect, age)
	var scale := view.screen_scale(point)
	var center := view.screen_point(point, LIFT + float(effect.height))
	var path: ProjectilePath = effect.path
	if path.length > RADIUS:
		var extent := minf(163.0, path.length)
		for side in [-1.0, 1.0]:
			var last := center
			for index in range(1, 9):
				var t := float(index) / 8.0
				var sample := path.sample(path.length - extent * t)
				var point_on_path: Vector2 = sample.point
				var across := Vector2(sample.direction).orthogonal()
				var bend := float(side) * sin(t * PI) * (18.0 + 9.0 * sin(age * 0.45 - t * 4.0))
				var next := view.screen_point(point_on_path + across * bend, LIFT + float(sample.height) - 12.0 * t)
				var fade := 1.0 - t
				canvas.draw_line(last, next, Color(BLUE, fade * 0.44), maxf(1.0, (5.0 + 15.0 * fade) * scale), true)
				canvas.draw_line(last, next, Color(PALE, fade * 0.81), maxf(1.0, 5.2 * scale * fade), true)
				last = next
	_draw_orb(canvas, center, flight_radius(age) * scale, age * 0.24)


static func draw_held(canvas: CanvasItem, center: Vector2, scale: float, age: float) -> void:
	_draw_orb(canvas, center, HELD_RADIUS * scale, age * 0.24)


static func draw_impact(canvas: CanvasItem, view: Arena, burst: Dictionary) -> void:
	var point: Vector2 = burst.position
	var lift := LIFT + float(burst.height)
	var center := view.screen_point(point, lift)
	var scale := view.screen_scale(point)
	var axis := center.direction_to(view.screen_point(point + Vector2(burst.direction) * 48.0, lift))
	if axis.is_zero_approx():
		axis = Vector2.RIGHT
	var age := float(int(burst.max) - int(burst.left))
	var release := 1.0 - (1.0 - clampf(age / 10.0, 0.0, 1.0)) ** 2.25
	var intensity := 1.0 - smoothstep(4.0, float(IMPACT_FRAMES) - 1.0, age)
	var radius := lerpf(47.0, IMPACT_RADIUS, release) * scale
	var across := axis.orthogonal()
	var wave_center := center + axis * 17.0 * scale * release
	var radii := Vector2(radius * 0.58, radius)
	var outline := PackedVector2Array()
	for segment in range(49):
		var angle := TAU * float(segment) / 48.0
		outline.append(wave_center + axis * cos(angle) * radii.x + across * sin(angle) * radii.y)
	canvas.draw_polyline(outline, Color(NAVY, intensity * 0.58), maxf(1.0, 20.0 * scale), true)
	canvas.draw_polyline(outline, Color(BLUE, intensity * 0.77), maxf(1.0, 14.0 * scale), true)
	canvas.draw_polyline(outline, Color(PALE.lerp(WHITE, 0.54), intensity), maxf(1.0, 6.5 * scale), true)
	# The two hot arcs peel away from the main ring on opposite sides of the strike.
	for side in [-1.0, 1.0]:
		var arc := PackedVector2Array()
		for segment in range(17):
			var angle := float(side) * (PI * 0.5 + lerpf(-0.72, 0.57, float(segment) / 16.0))
			arc.append(wave_center + (axis * cos(angle) * radii.x + across * sin(angle) * radii.y)
				* lerpf(1.13, 1.23, release))
		canvas.draw_polyline(arc, Color(BLUE, intensity * 0.59), maxf(1.0, 9.0 * scale), true)
		canvas.draw_polyline(arc, Color(PALE, intensity * 0.93), maxf(1.0, 3.6 * scale), true)

	var spark_alpha := smoothstep(0.0, 2.0, age) * (1.0 - smoothstep(6.0, float(IMPACT_FRAMES), age))
	for index in range(12):
		var seed := float(index) / 11.0
		var side := -1.0 if index % 2 == 0 else 1.0
		var ray := (axis * lerpf(0.22, 1.18, seed) + across * side * lerpf(1.0, 0.38, seed)).normalized()
		var travel := lerpf(51.0, 202.0 - 34.0 * seed, release)
		var drift := axis * 19.0 * release * release
		var tip := center + (ray * travel + drift) * scale
		var length := lerpf(48.0, 11.0, release) * scale
		var root := tip - ray * length
		var edge := ray.orthogonal() * lerpf(7.0, 2.3, release) * scale
		draw_shard(canvas, root, tip, ray, length, edge, scale, Color(BLUE, spark_alpha * 0.91),
			Color(PALE.lerp(WHITE, seed), spark_alpha))

	if age < 2.0:
		# Flatten the existing sphere along its flight direction for the two-frame flash.
		canvas.draw_set_transform(center, axis.angle(), Vector2(0.53 - age * 0.18, 1.10 + age * 0.17))
		_draw_orb(canvas, Vector2.ZERO, RADIUS * scale, age * 0.45)
		canvas.draw_circle(Vector2.ZERO, RADIUS * scale * 0.85, Color(WHITE, 0.90 - age * 0.20), true, -1.0, true)
		canvas.draw_set_transform(Vector2.ZERO)


static func _draw_orb(canvas: CanvasItem, center: Vector2, radius: float, spin: float) -> void:
	canvas.draw_circle(center, radius * 1.29, Color(BLUE, 0.10), true, -1.0, true)
	canvas.draw_circle(center, radius * 1.12, Color(BLUE, 0.23), true, -1.0, true)
	canvas.draw_circle(center, radius, NAVY, true, -1.0, true)
	# The bright core is off-center, leaving a deep-blue rim and a darker underside.
	for layer in range(16):
		var t := float(layer) / 15.0
		var shell := DEEP_BLUE.lerp(BLUE, smoothstep(0.0, 0.61, t))
		var color := shell.lerp(WHITE, smoothstep(0.42, 1.0, t))
		var light_center := center + Vector2(-0.17, -0.22) * radius * t
		canvas.draw_circle(light_center, radius * lerpf(0.95, 0.12, t), color, true, -1.0, true)
	for index in range(3):
		var points := PackedVector2Array()
		var phase := spin * (-1.0 if index == 1 else 1.0) + float(index) * TAU / 3.0
		var tilt := lerpf(-0.74, 0.61, float(index) / 2.0) + 0.25 * sin(spin * 0.73 + index)
		for sample in range(17):
			var angle := phase + float(sample) * 0.126
			var ellipse := Vector2(cos(angle) * 0.87, sin(angle) * (0.37 + 0.14 * index))
			points.append(center + ellipse.rotated(tilt) * radius)
		canvas.draw_polyline(points, Color(PALE, 0.19), maxf(1.0, radius * 0.16), true)
		canvas.draw_polyline(points, Color(PALE, 0.75), maxf(1.0, radius * 0.051), true)
	canvas.draw_arc(center, radius * 0.92, -2.74 + 0.22 * sin(spin), -1.03, 20,
		Color(PALE, 0.73), maxf(1.0, radius * 0.043), true)



static func draw_shard(canvas: CanvasItem, root: Vector2, tip: Vector2, ray: Vector2, length: float,
		edge: Vector2, scale: float, outer: Color, core: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([root, tip - ray * length * 0.33 + edge,
		tip, tip - ray * length * 0.42 - edge]), outer)
	canvas.draw_line(tip - ray * length * 0.68, tip, core,
		maxf(1.0, 3.4 * scale), true)

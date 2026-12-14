extends RefCounted

const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const ProjectilePath = preload("res://scenes/playtest/projectile_path.gd")
const LEAVES = preload("res://assets/pokemon/vfx/leaf-storm-frames.png")
const RETRACT_FRAMES := 17
const IMPACT_FRAMES := 21
const LIFT := 30.0
const VINE_DARK := Color("#223525")
const VINE_FAR := Color("#456739")
const VINE_NEAR := Color("#648843")
const VINE_RIB := Color("#a2b963")
const VINE_BANDS := [-1.0, -0.81, -0.37, 0.22, 0.69, 1.0]
const LEAF_REGION := Rect2(30, 413, 68, 73)
const VINE_LIGHT := Color("#c5df71")
const CUT_LIGHT := Color("#f5ffd6")


static func draw_charge(canvas: CanvasItem, view: Arena, fighter: Fighter, age: int) -> void:
	var progress := float(age + 1) / float(age + fighter.windup_left)
	var scale := view.screen_scale(fighter.position)
	var center := _emergence(view, fighter)
	var forward := _projected_axis(view, fighter.position, fighter.facing, fighter.height + LIFT)
	for side: float in [-1.0, 1.0]:
		var root := center + forward.orthogonal() * side * 10.0 * scale
		var uncoil := smoothstep(0.08 if side < 0.0 else 0.22, 1.0, progress)
		var curl := PackedVector2Array()
		for i in range(17):
			var t := float(i) / 16.0
			var angle := t * lerpf(4.2, 2.2, uncoil)
			var radius := uncoil * (9.0 + t * (24.0 if side < 0.0 else 18.0))
			var local := forward * (sin(angle) * radius + t * uncoil * 14.0)
			local += forward.orthogonal() * side * (1.0 - cos(angle)) * radius * 0.42
			curl.append(root + (local + Vector2.UP * t * 12.0) * scale)
		_draw_vine(canvas, curl, scale, side, smoothstep(0.08, 0.43, progress))


static func draw_flight(canvas: CanvasItem, view: Arena, shot: Dictionary, frame: int) -> void:
	var path: ProjectilePath = shot.path
	var tip := view.screen_point(shot.position, float(shot.height) + LIFT)
	var target: Fighter = shot.target
	var head_gap := Vector2(shot.position).distance_to(target.position)
	var delay := 32.0 * smoothstep(38.0, 190.0, head_gap)
	_draw_pair(canvas, view, shot, path.length, tip, float(frame - int(shot.release_frame)), 1.0, 1.0, delay)


static func draw_hold(canvas: CanvasItem, view: Arena, shot: Dictionary, center: Vector2,
		incoming: Vector2, scale: float, age: int) -> void:
	var path: ProjectilePath = shot.path
	var time := 60.0 * path.length / float(shot.speed) + float(age) * 0.46
	_draw_pair(canvas, view, shot, path.length, center, time, 0.44, 1.0)
	_scatter_leaves(canvas, center, incoming, scale, float(age % 24) / 24.0)


static func draw_retract(canvas: CanvasItem, view: Arena, burst: Dictionary) -> void:
	var shot: Dictionary = burst.whip
	var path: ProjectilePath = shot.path
	var age := int(burst.max) - int(burst.left)
	var progress := float(age) / float(burst.max)
	var remaining := path.length * (1.0 - pow(smoothstep(0.04, 1.0, progress), 0.83))
	var sample := path.sample(remaining)
	var tip := view.screen_point(sample.point, float(sample.height) + LIFT)
	var tension := 0.79 + sin(PI * progress) * 0.38
	var time := float(age) + 60.0 * path.length / float(shot.speed)
	_draw_pair(canvas, view, shot, remaining, tip, time, tension,
		1.0 - smoothstep(0.62, 1.0, progress), 25.0 * sin(PI * progress))


static func draw_impact(canvas: CanvasItem, view: Arena, burst: Dictionary) -> void:
	var age := int(burst.max) - int(burst.left)
	var phase := float(age) / float(burst.max)
	var point: Vector2 = burst.position
	var scale := view.screen_scale(point)
	var lift := float(burst.height)
	var axis := _projected_axis(view, point, burst.direction, lift)
	var center := view.screen_point(point, lift + LIFT)
	var ground := view.screen_point(point, lift + 2.0)
	var ring_radius := lerpf(20.0, 113.0, smoothstep(0.0, 0.9, phase)) * scale
	canvas.draw_set_transform(ground, 0.0, Vector2(1.0, 0.27))
	canvas.draw_arc(Vector2.ZERO, ring_radius, 0.0, TAU, 36,
		Color(VINE_LIGHT, (1.0 - phase) * 0.66), maxf(1.0, 3.0 * scale), true)
	canvas.draw_set_transform(Vector2.ZERO)
	for side: float in [-1.0, 1.0]:
		var time := clampf((float(age) - (2.0 if side > 0.0 else 0.0)) / 11.0, 0.0, 1.0)
		if side > 0.0 and age < 2:
			continue
		var cutting := axis.rotated(side * 0.92)
		var flash := 1.0 - smoothstep(0.12, 1.0, time)
		var length := lerpf(100.0, 141.0, time) * scale
		var start := center - cutting * length * 0.55
		var end := center + cutting * length * 0.74
		var cross := cutting.orthogonal() * lerpf(14.0, 4.0, time) * scale
		canvas.draw_colored_polygon(PackedVector2Array([start, center + cross, end, center - cross * 0.46]),
			Color(VINE_LIGHT, flash * 0.86))
		canvas.draw_colored_polygon(PackedVector2Array([start, center + cross * 0.29, end, center - cross * 0.18]),
			Color(CUT_LIGHT, flash))
	_scatter_leaves(canvas, center, axis, scale, phase)


static func _draw_pair(canvas: CanvasItem, view: Arena, shot: Dictionary, length: float,
		tip: Vector2, time: float, tension: float, opacity: float, delay := 0.0) -> void:
	var source: Fighter = shot.source
	var path: ProjectilePath = shot.path
	var start := _emergence(view, source)
	var original := view.screen_point(path.points[0], float(path.heights[0]) + LIFT)
	var scale := view.screen_scale(source.position.lerp(Vector2(shot.position), 0.5))
	for side: float in [-1.0, 1.0]:
		var length_on_path := maxf(0.0, length - (delay if side > 0.0 else 0.0))
		var end_sample := path.sample(length_on_path)
		var end := view.screen_point(end_sample.point, float(end_sample.height) + LIFT)
		var tip_shift := tip - end if is_equal_approx(length_on_path, length) else Vector2.ZERO
		var across := start.direction_to(end + tip_shift).orthogonal()
		var reach := smoothstep(0.0, 165.0, length_on_path)
		var vine := PackedVector2Array()
		for i in range(41):
			var t := float(i) / 40.0
			var sample := path.sample(length_on_path * t)
			var point := view.screen_point(sample.point, float(sample.height) + LIFT)
			var envelope := sin(t * PI)
			# A bend travels towards the tip, with an offset between the two vines.
			var wave := sin(t * (7.0 if side < 0.0 else 5.7) - time * 0.30 + side * 1.2)
			var spread := lerpf(10.0, 4.0, t) + envelope * reach * (26.0 + wave * 25.0 * tension)
			var coil := sin(t * 13.0 - time * 0.39 + side) * smoothstep(0.47, 1.0, t)
			var lift := envelope * (15.0 + reach * (coil * 12.0 + (7.0 if side < 0.0 else 0.0)))
			var offset := across * side * spread + Vector2.UP * lift * tension
			point += (start - original) * pow(1.0 - t, 3.0)
			vine.append(point + tip_shift * smoothstep(0.69, 1.0, t) + offset * scale)
		_draw_vine(canvas, vine, scale, side, opacity)


static func _draw_vine(canvas: CanvasItem, points: PackedVector2Array, scale: float,
		side: float, opacity: float) -> void:
	if opacity <= 0.01 or points[0].distance_squared_to(points[-1]) < 1.0:
		return
	var body := VINE_NEAR if side > 0.0 else VINE_FAR
	var edge_colors := [VINE_DARK, body.darkened(0.28), body, body.lerp(VINE_RIB, 0.43), body, VINE_DARK]
	var vertices := PackedVector2Array()
	var colors := PackedColorArray()
	var triangles := PackedInt32Array()
	var band_count := VINE_BANDS.size()
	for i in range(points.size()):
		var t := float(i) / float(points.size() - 1)
		var tangent := points[maxi(0, i - 1)].direction_to(points[mini(points.size() - 1, i + 1)])
		var normal := tangent.orthogonal()
		var rib := sin(t * 37.0 + side * 3.0) * 0.11 + sin(t * 16.0 - side) * 0.09
		var radius := lerpf(14.0, 0.65, pow(t, 1.22)) * (1.0 + rib) * scale
		for band in range(band_count):
			var offset: float = VINE_BANDS[band]
			vertices.append(points[i] + normal * offset * radius * (1.0 + side * offset * 0.11))
			var shade: Color = edge_colors[band]
			shade = shade.lerp(VINE_DARK, 0.11 + rib * 0.43)
			colors.append(Color(shade, opacity))
			if i > 0 and band > 0:
				var here := i * band_count + band
				var above := here - band_count
				triangles.append_array([above - 1, above, here - 1, above, here, here - 1])
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), triangles, vertices, colors)
	_draw_leaf_nodes(canvas, points, side, scale, opacity)


static func _draw_leaf_nodes(canvas: CanvasItem, points: PackedVector2Array, side: float,
		scale: float, opacity: float) -> void:
	var stride := points[0].distance_to(points[-1])
	if stride < 87.0 * scale:
		return
	var spacing := [0.21, 0.45, 0.71] if side < 0.0 else [0.14, 0.38, 0.59, 0.74]
	for fraction: float in spacing:
		var index := roundi((fraction + side * 0.037) * float(points.size() - 1))
		var axis := points[index - 1].direction_to(points[index + 1])
		var outward := axis.orthogonal() * side
		var joint := points[index] + outward * lerpf(8.0, 4.0, fraction) * scale
		var size := Vector2(24.0, 23.0) * (1.0 - fraction * 0.63) * scale
		var direction := axis * 0.54 + outward * 0.83
		var notch := axis * 2.5 * scale
		canvas.draw_line(joint - outward * 4.0 * scale, joint + notch,
			Color(VINE_RIB, opacity * 0.50), maxf(1.0, scale * 1.9), true)
		canvas.draw_set_transform(joint + direction * size.x * 0.42, direction.angle() + PI * 0.25)
		canvas.draw_texture_rect_region(LEAVES, Rect2(-size * 0.5, size),
			LEAF_REGION, Color(Color.WHITE, opacity * 0.90), false, true)
	canvas.draw_set_transform(Vector2.ZERO)


static func _scatter_leaves(canvas: CanvasItem, center: Vector2, axis: Vector2,
		scale: float, phase: float) -> void:
	for i in range(13):
		var seed := float(i) / 12.0
		var ray := axis.rotated(-2.28 + seed * 4.56)
		var offset := ray * (11.0 + phase * (65.0 + i % 4 * 17.0))
		offset.y += -sin(phase * PI) * (27.0 + i % 3 * 12.0) + phase * phase * 13.0
		var size := Vector2.ONE * (24.0 + i % 4 * 3.0) * (1.0 - phase * 0.30) * scale
		canvas.draw_set_transform(center + offset * scale, ray.angle() + phase * (i % 4 + 1))
		var region := Rect2(Vector2((i % 2) * 128, 384), Vector2(128, 128))
		canvas.draw_texture_rect_region(LEAVES, Rect2(-size * 0.5, size), region,
			Color(Color.WHITE, (1.0 - phase) * 0.94), false, true)
	canvas.draw_set_transform(Vector2.ZERO)


static func _emergence(view: Arena, fighter: Fighter) -> Vector2:
	return view.screen_point(fighter.position - fighter.facing * 4.0 * fighter.sprite_scale,
		fighter.height + 31.0 * fighter.sprite_scale)


static func _projected_axis(view: Arena, point: Vector2, direction: Vector2, height: float) -> Vector2:
	return view.screen_point(point, height).direction_to(view.screen_point(point + direction * 48.0, height))

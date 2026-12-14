extends RefCounted

const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const Layout = preload("res://scenes/playtest/arena_art.gd")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const Aura = preload("res://scenes/playtest/aura_sphere_effect.gd")
const Quake = preload("res://scenes/playtest/earthquake_effect.gd")
const RIM = preload("res://assets/pokemon/vfx/spark-rim.gdshader")
const GOLD := Color("#ffae16")
const SUN := Color("#ffe934")
const ICE := Color("#65edff")
const VIOLET := Color("#9171ff")
const CORE := Color("#fffede")
const LIFE := {"thunder_shock": 8, "spark": 13, "shock_wave": 12, "thunderbolt": 16, "thunder": 27}
var rims: Array[Sprite2D] = []


func sync(layer: Node2D, view: Arena, fighters: Array, frame: int) -> void:
	while rims.size() < fighters.size():
		var rim := Sprite2D.new()
		rim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		rim.centered = false
		var mat := ShaderMaterial.new()
		mat.shader = RIM
		rim.material = mat
		layer.add_child(rim)
		rims.append(rim)
	for i in fighters.size():
		var f: Fighter = fighters[i]
		var rim := rims[i]
		rim.visible = f.visible and f.action_slot >= 0 and f.move_at(f.action_slot).get("electric_fx", "") == "spark"
		if not rim.visible:
			continue
		var scale := view.screen_scale(f.position)
		var shift := f.visual.transform * Fighter.ANCHOR + Layout.visual_lift(f.height)
		rim.texture = f.frame
		rim.flip_h = f.visual.flip_h
		rim.scale = f.visual.scale * Layout.GROUND_PROJECTION * scale
		rim.position = view.screen_point(f.position, f.height) + shift * Layout.GROUND_PROJECTION * scale - Fighter.ANCHOR * rim.scale
		rim.material.set_shader_parameter("phase", float(frame >> 1) * 1.65)
		rim.material.set_shader_parameter("charge", clampf(1.0 - f.windup_left * 0.05, 0.25, 1.0))


# Frame-seeded noise leaves the battle RNG untouched, including during hit stop.
static func noise(k: float) -> float:
	return fposmod(sin(k * 13.723) * 4129.31, 1.0)


static func stroke(c: CanvasItem, points: PackedVector2Array, w: float, tint: Color, alpha: float) -> void:
	if alpha <= 0.01 or points.size() < 2:
		return
	c.draw_polyline(points, Color(tint, alpha * 0.16), w * 2.1 + 2.0)
	c.draw_polyline(points, Color(tint, alpha), maxf(1.6, w))
	c.draw_polyline(points, Color(CORE, alpha), maxf(1.0, w * 0.44))


static func bolt(c: CanvasItem, a: Vector2, b: Vector2, w: float, seed: float, tint: Color,
		alpha := 1.0, forks := 0) -> void:
	var span := a.distance_to(b)
	if span < 2.0 or alpha <= 0.01:
		return
	var axis := a.direction_to(b)
	var cross := axis.orthogonal()
	var count := clampi(ceili(span / maxf(5.0, w * 2.6)), 4, 48)
	var points := PackedVector2Array([a.round()])
	var amp := minf(span * 0.18, 4.0 + w * 2.1)
	for i in range(1, count):
		var t := float(i) / count
		var bend := (noise(seed + i) - 0.5) * 1.7 + 0.5 * sin(t * 12.0 + seed)
		var p := a.lerp(b, t) + cross * bend * amp * sin(PI * t)
		points.append(p.round())
	points.append(b.round())
	for j in forks:
		var start := points[1 + int(noise(seed + 42 + j) * (count - 2))]
		var sign_x := -1.0 if j % 2 else 1.0
		var reach := minf(span * 0.42, 16.0 + w * 10.0) * (0.5 + noise(seed + j) * 0.6)
		bolt(c, start, start + (axis + cross * sign_x * 0.7) * reach, w * 0.35, seed + j + 7, tint, alpha * 0.8)
	stroke(c, points, w, tint, alpha)


static func ring(c: CanvasItem, center: Vector2, axis: Vector2, radius: float, squash: float,
		seed: int, color: Color, alpha: float) -> void:
	var points := PackedVector2Array()
	for i in 32:
		var angle := TAU * i / 32.0
		var ray := axis * cos(angle) * squash + axis.orthogonal() * sin(angle)
		points.append((center + ray * radius * (0.87 + noise(i + seed) * 0.24)).round())
	points.append(points[0])
	stroke(c, points, clampf(radius * 0.13, 1.5, 5.0), color, alpha)


static func sparks(c: CanvasItem, p: Vector2, radius: float, count: int, seed: int, alpha: float) -> void:
	for i in count:
		var ray := Vector2.from_angle(i * 2.4 + noise(seed + i) * 0.5)
		var tip := p + ray * radius * (0.58 + noise(i + 23) * 0.63)
		var length := maxf(2.0, radius * (0.07 + noise(i) * 0.27))
		Aura.draw_shard(c, tip - ray * length, tip, ray, length, ray.orthogonal() * maxf(1.0, length * 0.15),
			0.4, Color(GOLD, alpha), Color(CORE, alpha))


static func body(view: Arena, f: Fighter) -> Vector2:
	return view.screen_point(f.position, f.height) + Vector2.UP * 26.0 * f.sprite_scale * view.screen_scale(f.position)


static func charge(c: CanvasItem, view: Arena, f: Fighter, key: String, age: int) -> void:
	var k := view.screen_scale(f.position) * f.sprite_scale
	var p := body(view, f)
	var axis := p.direction_to(body_at_offset(view, f))
	var t := clampf(float(age + 1) / maxf(1.0, age + f.windup_left), 0.0, 1.0)
	var r := (19.0 + t * 14.0) * k
	var seed := age >> 1
	if key == "thunder":
		c.draw_rect(c.get_viewport_rect(), Color(0.09, 0.04, 0.25, t * 0.19))
		for i in 3:
			bolt(c, p, p + Vector2((i - 1) * r, -r * (1.6 + noise(seed + i))), 3 * k, seed + i, VIOLET, t)
	if key == "shock_wave":
		ring(c, p + axis * r, axis, r * 0.75, 0.48, seed, ICE, t)
	var count := 2 if key == "thunder_shock" else 6
	for i in count:
		var ray := Vector2.from_angle(TAU * i / count + age * 0.085)
		var a := p + ray * r
		var b := p + ray.rotated(0.87) * r * (0.74 + noise(seed + i) * 0.5)
		bolt(c, a, b, k * 3.4, seed + i, SUN, 0.46 + t * 0.54)
		if key == "thunderbolt":
			c.draw_circle(p + ray * r * (2.0 - t), 1.8, CORE)
	if key == "spark" and f.windup_left == 0:
		bolt(c, p + axis.orthogonal() * r, p + axis * r * 1.7, 5 * k, seed, GOLD)
		bolt(c, p - axis.orthogonal() * r, p + axis * r * 1.7, 5 * k, seed + 5, SUN)


static func body_at_offset(view: Arena, f: Fighter) -> Vector2:
	return body(view, f) + view.screen_point(f.position + f.facing * 60, f.height) - view.screen_point(f.position, f.height)


static func lightning(c: CanvasItem, p: Vector2, k: float, seed: int, alpha: float) -> void:
	var sky := Vector2(p.x + (noise(seed) - 0.5) * 65 * k, -12)
	for i in [-1, 1]:
		bolt(c, sky + Vector2.RIGHT * i * 78 * k, p, 5 * k, seed + i, VIOLET, alpha * 0.82, 3)
	bolt(c, sky, p, 22 * k, seed, GOLD, alpha, 6)
	bolt(c, sky, p, 12 * k, seed, SUN, alpha)


static func flight(c: CanvasItem, view: Arena, shot: Dictionary, age: int, held := false,
		center := Vector2.ZERO) -> void:
	var key: String = shot.move.electric_fx
	var point: Vector2 = shot.position
	var h := float(shot.height) + 32.0
	var p := center if held else view.screen_point(point, h)
	var k := view.screen_scale(point)
	var seed := age >> 1
	var axis := view.screen_point(point, h).direction_to(view.screen_point(point + Vector2(shot.direction) * 40.0, h))
	var origin := body(view, shot.source)
	match key:
		"shock_wave":
			for i in range(2, -1, -1):
				var q := p - axis * i * 24.0 * k
				if not held and i > 0:
					if shot.path.length < 24.0 * i:
						continue
					var sample: Dictionary = shot.path.sample(shot.path.length - i * 24.0)
					q = view.screen_point(sample.point, float(sample.height) + 32.0)
				ring(c, q, axis, (28 - 4 * i) * k, 0.43, seed + i, ICE if i else SUN, 1.0 - i * 0.31)
			bolt(c, p - axis.orthogonal() * 24 * k, p + axis.orthogonal() * 24 * k, 3 * k, seed, ICE)
		"thunderbolt":
			for i in [-1, 1]:
				var mid: Vector2 = origin.lerp(p, 0.56) + axis.orthogonal() * i * minf(35 * k, origin.distance_to(p) * 0.14)
				bolt(c, origin, mid, 3.5 * k, seed + i, SUN, 0.85, 2)
				bolt(c, mid, p, 3.5 * k, seed - i, SUN, 0.85, 2)
			bolt(c, origin, p, 12 * k, seed, GOLD, 1.0, 5)
			sparks(c, p, 28 * k, 9, seed, 1.0)
		"thunder":
			if held:
				lightning(c, p, k * 0.72, seed, 0.88)
			else:
				var tail := p - axis * minf(120 * k, origin.distance_to(p))
				bolt(c, tail, p, 5 * k, seed, VIOLET, 1.0, 3)
				bolt(c, p, p + Vector2.UP * 80 * k, 5 * k, seed + 9, SUN, 1.0, 2)
				sparks(c, p, 21 * k, 8, seed, 1.0)
		"thunder_shock":
			bolt(c, p.move_toward(origin, 156 * k), p, 4 * k, seed, SUN, 1.0, 2)
			c.draw_circle(p, maxf(2, 5 * k), CORE)


static func impact(c: CanvasItem, view: Arena, burst: Dictionary) -> void:
	var p := view.screen_point(burst.position, burst.height)
	var k := view.screen_scale(burst.position)
	var age := int(burst.max) - int(burst.left)
	var seed := age >> 1
	var t := float(age) / float(burst.max)
	var alpha := 1.0 - smoothstep(0.24, 1.0, t)
	if burst.kind == "spark_wake":
		var end := view.screen_point(burst.position + burst.direction * burst.span, burst.height)
		for i in [-1, 0, 1]:
			var offset: Vector2 = p.direction_to(end).orthogonal() * k * 17 * i
			bolt(c, p + offset, end + offset, 3 * k, seed + i, SUN, alpha)
		return
	var key: String = burst.electric_fx
	var r := k * (26.0 + float(burst.max) * 2.8) * (1.0 - 0.68 * pow(1.0 - t, 4))
	if key == "thunder":
		var flash := 1.0 - smoothstep(0.0, 0.45, t)
		c.draw_rect(c.get_viewport_rect(), Color(0.13, 0.06, 0.32, 0.18 * alpha))
		if flash > 0.0:
			lightning(c, p, k, seed, flash)
		if burst.grounded:
			var floor_point := view.screen_point(burst.position)
			for i in [-1, 1]:
				Quake.draw_dust_puff(c, floor_point + Vector2(i * r * 0.75, -r * t * 0.35),
					Vector2(r, r * 0.53), mini(3, age / 6), Color("#ffe9be", alpha * 0.8))
			ring(c, floor_point, Vector2.DOWN, r, 0.43, seed, VIOLET, alpha)
	elif key == "shock_wave":
		ring(c, p, Vector2.RIGHT, r, 0.88, seed, ICE, alpha)
	elif key in ["thunderbolt", "thunder_shock"] and age < 4:
		bolt(c, view.screen_point(burst.origin, burst.origin_lift), p, (10 if key == "thunderbolt" else 3) * k, seed, GOLD, 1.0 - age * 0.25, 3)
	for i in (3 if key == "thunder_shock" else 7):
		var ray := Vector2.from_angle(i * 2.4 + seed * 0.17)
		bolt(c, p + ray * r * 0.25, p + ray.rotated(0.46) * r, 4 * k, seed + i, SUN, alpha)
	sparks(c, p, r * 1.23, int(burst.max) + 2, 14, alpha)
	c.draw_circle(p, r * 0.48, Color(CORE, 0.76 * (1.0 - smoothstep(0.0, 0.38, t))))


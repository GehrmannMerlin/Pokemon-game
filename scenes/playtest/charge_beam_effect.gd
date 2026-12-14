extends RefCounted

const E = preload("res://scenes/playtest/electric_effect.gd")

static func gather(c: CanvasItem, p: Vector2, axis: Vector2, k: float, age: int, t: float) -> void:
	var core := p + axis * 40.0 * k
	for i in 16:
		var ray := Vector2.from_angle(i * 2.4 + t * 1.6)
		var pos := core + ray * (1.0 - t) * k * (48 + 48 * E.noise(i))
		c.draw_line(pos, pos + ray * 9 * k, E.ICE if i % 2 else E.SUN, 1.5)
	for side in [-1, 1]:
		E.ring(c, core, axis.rotated(side * t * 3.4), (46 - t * 25) * k, 0.48, age + side,
			E.SUN if side == 1 else E.ICE, 0.9)
	c.draw_circle(core, k * (5 + 12 * t), E.GOLD)
	c.draw_circle(core, k * (3 + 9 * t), E.CORE)


static func beam(c: CanvasItem, start: Vector2, end: Vector2, k: float, age: int, alpha := 1.0) -> void:
	var length := start.distance_to(end)
	if length < 1:
		return
	var normal := start.direction_to(end).orthogonal()
	var count := maxi(5, ceili(length / 3.0))
	for side in [-1, 1]:
		var helix := PackedVector2Array()
		for i in range(count + 1):
			var t := float(i) / count
			var turn := t * length / maxf(2.8, 11 * k) - age * 0.5
			helix.append((start.lerp(end, t) + normal * sin(turn) * side * 14 * k).round())
		c.draw_polyline(helix, Color(E.ICE, alpha * 0.88), maxf(1.0, 3.0 * k))
	E.stroke(c, PackedVector2Array([start, end]), maxf(3, 11 * k), E.SUN, alpha)
	c.draw_circle(end, 10 * k, Color(E.CORE, alpha))
	E.ring(c, end, normal.orthogonal(), 17 * k, 0.4, age >> 1, E.ICE, alpha)


static func boost(c: CanvasItem, p: Vector2, k: float, t: float) -> void:
	var alpha := 1.0 - smoothstep(0.7, 1.0, t)
	for i in 20:
		var ray := Vector2.from_angle(i * 2.4 + t * 2.9)
		var r := maxf(0, 1 - t * 1.72) * (80 + E.noise(i) * 45) * k
		if r > 0:
			c.draw_line(p + ray * r, p + ray.rotated(-0.12) * (r + 9 * k), Color(E.SUN, alpha), 2)
	var q := p + Vector2.UP * k * (t * 116 - 44)
	E.ring(c, q, Vector2.DOWN, 54 * k, 0.32, int(t * 12), E.GOLD, alpha)
	for i in [-1, 0, 1]:
		var tip := q + Vector2(i * 32, -20) * k
		E.bolt(c, tip + Vector2.DOWN * 38 * k, tip, 3 * k, i + floorf(t * 10), E.SUN, alpha)
		c.draw_polyline(PackedVector2Array([tip + Vector2(-7, 9)*k, tip, tip + Vector2(7, 9)*k]), Color(E.CORE,alpha), 2)

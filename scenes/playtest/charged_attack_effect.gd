extends RefCounted

const Element = preload("res://scenes/playtest/elemental_melee.gd")
const E = preload("res://scenes/playtest/electric_effect.gd")
const Punch = preload("res://scenes/playtest/punch_effect.gd")
const Fang = preload("res://scenes/playtest/fang_effect.gd")
const Beam = preload("res://scenes/playtest/charge_beam_effect.gd")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const Arena = preload("res://scenes/playtest/arena_perspective.gd")


static func cast(c: CanvasItem, view: Arena, f: Fighter, target: Fighter, key: String, frame: int, delay: int) -> void:
	var p := E.body(view, f)
	var axis := p.direction_to(E.body_at_offset(view, f))
	var k := view.screen_scale(f.position)
	var age := frame - f.action_started
	var t: float = clampf(float(age + 1) / maxf(1, age + f.windup_left), 0, 1)
	if key == "charge_beam":
		Beam.gather(c, p, axis, k, age, t)
		return
	var close := f.lock_dash_pose == Fighter.LockDashPose.CLOSE
	var ready := clampf(1.0 - float(f.lock_dash_strike_frame - frame) / delay, 0.0, 1.0) if close else 0.0
	var strike := smoothstep(0.66, 1.0, ready)
	var seed := age >> 1
	var q := E.body(view, target)
	if key.ends_with("_punch"):
		var back := p - axis * (27 + 24 * ready) * k + axis.orthogonal() * 22 * k
		var hand := back.lerp(q, strike)
		var size := (41 + 22 * t + ready * 18) * k
		if key != "thunder_punch":
			Element.fist(c, hand, back, axis, size, t, strike, age, key)
			return
		if strike > 0:
			for i in [0.25, 0.55]:
				Punch.draw(c, back.lerp(hand, i), axis, size, 0.32)
		for i in 5:
			var ray := Vector2.from_angle(i * TAU / 5 + age * 0.21)
			E.bolt(c, hand + ray * size * 0.45, hand + ray.rotated(1.18) * size * 0.5,
				3 * k, seed + i, E.SUN, t)
		Punch.draw(c, hand, axis, size, 0.45 + 0.55 * t)
		if ready > 0.45:
			E.sparks(c, hand, size * 0.65, 9, seed, 0.9)
	else:
		var jaw := (p + axis * k * 32).lerp(q, smoothstep(0, 0.45, ready))
		var gap := (9 + 10 * t + 18 * sin(PI * ready)) * (1.0 - strike) * k
		var size := (45 + 28 * t + 18 * ready) * k
		if key != "thunder_fang":
			Element.jaws(c, jaw, axis, size, gap, t, ready, age, key)
			return
		for i in [-1, 1]:
			var tip: Vector2 = jaw + Vector2.UP * i * (gap + size * 0.34)
			E.bolt(c, p - axis * k * 16, tip, 4 * k, seed + i, E.SUN, t * 0.8)
			var tooth: Vector2 = jaw + Vector2.RIGHT * i * size * 0.32
			E.bolt(c, tooth - Vector2.UP * gap, tooth + Vector2.UP * gap, 3 * k, seed - i, E.ICE, t)
		Fang.draw(c, jaw, axis, size, gap, 0.48 + 0.52 * t)


static func trail(c: CanvasItem, view: Arena, b: Dictionary) -> void:
	var a := view.screen_point(b.position, b.height)
	var end := view.screen_point(b.position + b.direction * b.span, b.height)
	var k := view.screen_scale(b.position)
	var axis := a.direction_to(end)
	var t: float = float(b.left) / b.max
	if Element.LIFE.has(b.style):
		Element.wake(c, view, b, a, end, axis, k, t)
		return
	var punch: bool = b.style == "thunder_punch"
	if punch:
		a += (axis.orthogonal() * 22 - axis * 27) * k
		end += (axis.orthogonal() * 22 - axis * 27) * k
	for side in [-1, 1]:
		var shift: Vector2 = axis.orthogonal() * side * (10 if punch else 28) * k
		E.bolt(c, a + shift * t, end + shift * minf(1, t + 0.16), (6 if punch else 3) * k,
			b.left + side, E.GOLD if punch else E.ICE, t, 1 if punch else 0)
	c.draw_circle(a + axis.orthogonal() * sin(b.left * 1.7) * 18 * k, 1.4, Color(E.SUN, t))


static func finish(c: CanvasItem, view: Arena, b: Dictionary) -> void:
	var age := int(b.max) - int(b.left)
	var t: float = float(age) / b.max
	var p := view.screen_point(b.position, b.height)
	var k := view.screen_scale(b.position)
	var axis := p.direction_to(view.screen_point(b.position + b.direction * 60, b.height))
	var alpha := 1.0 - smoothstep(0.12, 1.0, t)
	if Element.LIFE.has(b.style):
		Element.finish(c, p, axis, k, b.style, age, t, b.kind == "charged_hit")
		return
	if b.style == "charge_beam":
		if age < 4:
			Beam.beam(c, view.screen_point(b.origin, b.origin_lift), p, k, age, 1 - age * 0.25)
		for i in 2:
			E.ring(c, p, axis, (23 + 43 * t + 14 * i) * k, 0.65, age, E.ICE if i else E.SUN, alpha)
	elif b.style == "thunder_punch":
		Punch.draw(c, p - axis * k * 19, axis, 82 * k, alpha)
		if b.kind == "charged_hit":
			E.ring(c, p, axis, (33 + 67 * t) * k, 0.57, age, E.GOLD, alpha)
			for i in 8:
				var ray := Vector2.from_angle(i * PI / 4 + 0.12)
				E.bolt(c, p, p + ray * (62 + 42 * t) * k, 5 * k, i + (age >> 1), E.SUN, alpha, 1)
	else:
		Fang.draw(c, p, axis, (94 + t * 14) * k, (t * 18 - 7) * k, alpha)
		if b.kind == "charged_hit":
			for i in [-1, 1]:
				E.bolt(c, p + Vector2(68 * i, 0) * k, p, 6 * k, age + i, E.ICE, alpha, 2)
	if b.kind == "charged_hit":
		E.sparks(c, p, (42 + 66 * t) * k, 20, 3, alpha)
		c.draw_circle(p, 18 * k, Color(E.CORE, maxf(0, 1 - t * 4)))


static func feedback(c: CanvasItem, view: Arena, b: Dictionary) -> void:
	if not is_instance_valid(b.owner_fighter) or not b.owner_fighter.visible:
		return
	var p := E.body(view, b.owner_fighter)
	var k := view.screen_scale(b.owner_fighter.position)
	var t: float = 1.0 - float(b.left) / b.max
	if b.kind in ["armor_drop", "burn_flare"]:
		Element.status(c, p, k, t, b.kind)
	elif b.kind == "charge_boost":
		Beam.boost(c, p, k, t)
	elif b.kind == "fang_flinch":
		E.sparks(c, p + Vector2.UP * 59 * k, 37 * k, 7, 2, 1.0 - t)
	else:
		for i in 4:
			var ray := Vector2.from_angle(i * PI * 0.5 + t * 3)
			E.bolt(c, p + ray * 40 * k, p + ray.rotated(0.94) * 42 * k, 4 * k, b.left + i, E.SUN, 1.0 - t)


extends RefCounted

const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const Mist = preload("res://scenes/playtest/blizzard_effect.gd")
# Tackle, Take Down, Double-Edge, Giga Impact. Visual parameters only.
const LIFE := [10, 15, 19, 27]
const COLOR := [Color("#fff4d9"), Color("#ffc06b"), Color("#ff8147"), Color("#c48aff")]


static func draw(c: CanvasItem, view: Arena, b: Dictionary) -> void:
	var rank := int(b.span)
	var t := 1.0 - float(b.left) / float(b.max)
	var a := 1.0 - t
	var k := view.screen_scale(b.position)
	var p := view.screen_point(b.position, b.height)
	var d := p.direction_to(view.screen_point(b.position + b.direction * 40.0, b.height))
	if d.is_zero_approx(): return
	var n := d.orthogonal()
	var col: Color = COLOR[rank]
	if b.kind == "ram_wake":
		var f = b.actor
		if not is_instance_valid(f): return
		var front := view.screen_point(f.position, f.height + 25.0 * f.sprite_scale)
		var age := int(b.max - b.left)
		if b.height < 2:
			for i in 3 + rank:
				var q := p + (n * sin(i * 4.0) * 38 - d * (18 + i * 8)) * k * sqrt(t)
				Mist._draw_cloud(c, q, Vector2(72, 39) * k * (0.6 + t), d.angle() + i * 0.3, Color("#efdac3"), a * 0.65)
		if age > 9 or f.action_slot < 0 or f.moves[f.action_slot].get("ram_fx") != rank: return
		var r := k * (30 + rank * 6)
		for signum: int in [-1, 1]:
			for i in 2 + rank:
				var u := fposmod(i * 0.39 + age * 0.09, 1)
				var q := front + n * signum * r * (0.65 + u * 0.55) - d * u * r
				var tail := q - d * r * (1 + rank * 0.55) - n * signum * r * 0.28
				c.draw_line(q, tail, Color(col, 0.27), k * 10, true)
				c.draw_line(q, tail, Color(Color.WHITE, sin(PI * u)), k * 3, true)
		if rank > 0:
			c.draw_arc(front, r, d.angle()-1.25, d.angle()+1.25, 23, Color(col, 0.4), k*13, true)
			c.draw_arc(front, r, d.angle()-1.2, d.angle()+1.2, 23, Color.WHITE, k*3, true)
		if rank == 3:
			for side: int in [-1, 1]:
				var last := front + d * r
				for i in range(1, 32):
					var u := i / 31.0
					var q := front + d*r*(1-4*u) + n*r*side*sin(u*7-age*0.51)*sqrt(u)*1.6
					c.draw_line(last, q, Color(Color("#ffce57"), 1-u), k*(10-8*u), true)
					last = q
		return

	var reverse: bool = b.kind == "ram_recoil"
	if reverse:
		if t < 0.15: return
		k *= 0.52
		col = Color("#ff835b")
	var r := k * (49 + rank * 29)
	var grow := 1 - pow(a, 3)
	var center := p - d * k * 15
	if not reverse:
		Mist._draw_cloud(c, center, Vector2(2.7, 2.3)*r, d.angle(), col, a*a)
		if rank > 0:
			for i in (2 if rank == 3 else 1):
				var radius := r * (0.22 + grow) * (1 - i * 0.28)
				for j in 5:
					var angle := d.angle() + j * TAU / 5 + t * 0.6
					c.draw_arc(center, radius, angle, angle + 1.21*a, 13, Color(col if i == 0 else Color.WHITE, a), k*(2+6*a), true)
	for i in 8 + rank * 4:
		var ray := d.rotated(sin(i*17.1)*1.3 if reverse else i*2.4)
		var length := r * (0.65 + 0.27*sin(i*7.4) + 0.42*grow)
		var tip := center + ray * length + d * grow * r * 0.36
		var base := center.lerp(tip, grow * 0.91)
		var w := ray.orthogonal() * k * (3 + rank*2) * a
		c.draw_colored_polygon(PackedVector2Array([base-w, tip, base+w]), Color(col, a))
		c.draw_line(base, tip, Color(Color.WHITE, a*a), k*3*a, true)


static func charge(c: CanvasItem, view: Arena, f, age: int) -> void:
	var rank := int(f.moves[f.action_slot].ram_fx)
	var u := float(age + 1) / (age + float(f.windup_left))
	var k := view.screen_scale(f.position)
	var p := view.screen_point(f.position, f.height + 25.0*f.sprite_scale)
	var col: Color = COLOR[rank]
	for i in 4 + rank * 3:
		var phase := fposmod(u * 1.7 + i * 0.37, 1)
		var ray := Vector2.RIGHT.rotated(i * 2.4 + (u * 1.9 if rank == 3 else 0.0))
		var q := p + ray * k * (31 + (1-phase) * (32+rank*21))
		c.draw_line(q, q+ray*k*(9+rank*6), Color(col, sin(PI*phase)*u), k*4, true)
	if rank == 3:
		for i in 2:
			var angle := i*PI + u*6
			c.draw_arc(p, k*(75-39*u), angle, angle+2.5, 24, Color(col if i else Color("#ffce57"),u), k*6, true)

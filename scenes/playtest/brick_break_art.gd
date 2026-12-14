extends RefCounted
## Brick Break V3: wake and contact art are independent of battle outcome logic.

const IMAGE := "res://assets/pokemon/vfx/brick_break_v3_impact.png"
const GRID := 128.0
const EMBER := Color("#a73538")
const SOLAR := Color("#ffb448")
const PALE := Color("#fff3c4")
const SCREEN := Color("#84eeff")


static func _shape(points: Array, color: Color) -> Dictionary:
	return {"kind": "poly", "points": PackedVector2Array(points), "color": color}


static func _line(a: Vector2, b: Vector2, color: Color, width: float) -> Dictionary:
	return {"kind": "line", "a": a, "b": b, "color": color, "width": width}


static func wake(a: Vector2, b: Vector2, k: float, t: float, phase: int) -> Array:
	var d := a.direction_to(b)
	if a.distance_squared_to(b) < 0.5:
		return []
	var n := d.orthogonal()
	var v := pow(1.0 - t, 1.26)
	var effects: Array = []
	# Twin streamers hug the actual motion segment. Alternating cut-outs read as fabric
	# and wake, never as a weapon ahead of the body or a tracer to the target.
	for direction in [-1.0, 1.0]:
		var side := float(direction)
		var bass: bool = side > 0.0
		var spread := k * (17.0 if bass else 11.0)
		var u := a + n * side * spread
		var q := b + n * side * spread
		var taper := n * side * (10.0 + 8.0*v) * k
		effects.append(_shape([u - taper * 0.38, q - taper * 0.62, q + taper * 0.44, u + taper * 0.22],
			Color(EMBER if bass else Color("#c44e36"), v * 0.77)))
		effects.append(_shape([u + taper * 0.09, q - taper * 0.21, q + taper * 0.05, u + taper * 0.25],
			Color(Color("#ff783c") if bass else SOLAR, v * 0.90)))
		if not bass or phase % 3 != 0:
			effects.append(_line(u.lerp(q, 0.29 if bass else 0.0), q, Color(PALE if not bass else SOLAR, v * 0.88), maxf(1.0, k * (3.6 if not bass else 2.6) * v)))
		if phase % 2 == 0:
			var fleck := u.lerp(q, 0.36) + n * side * k * (13.0 + 26.0*t) - d*k*32.0*t
			effects.append(_shape([fleck - d*k*7.0, fleck + d*k*10.0, fleck+n*side*k*3.5], Color(SOLAR if bass else PALE, v * 0.79)))
	# Little dry tiles, not sparks coming from the attacker's hand.
	if phase % 2 == 1:
		for j in 2:
			var p := a.lerp(b, 0.2+j*0.28) + Vector2(-d.x*k*17.0*t, k*(19.0+j*7.0-9.0*sin(t*PI)))
			effects.append(_shape([p + Vector2(-3,-2)*k,p+Vector2(4,-3)*k,p+Vector2(2,3)*k,p+Vector2(-3,3)*k], Color(Color("#cd9b68") if j else EMBER, v * 0.62)))
	return effects


static func impact(p: Vector2, d: Vector2, k: float, age: int, broken: bool) -> Array:
	var t := float(age) / 19.0
	var life := maxf(0.0, 1.0-t)
	var effects: Array = []
	var s := k * 1.99
	var sign_x := -1.0 if d.x < 0.0 else 1.0
	# Split oval pressure mark and one directional line into the floor, tied to the contact center.
	for side in [0, 1, 2, 3]:
		for j in 5:
			var angle0 := float(side) * TAU / 4.0 + 0.09 + j * 0.18
			var angle1 := angle0 + 0.18
			var r := k * (14.0 + 93.0 * (1.0 - pow(life, 2.0)))
			var q := p + Vector2(0, 17.0*k)
			effects.append(_line(q+Vector2(cos(angle0),0.33*sin(angle0))*r,q+Vector2(cos(angle1),0.33*sin(angle1))*r,
				Color(SOLAR if side % 2 == 0 else PALE,life * 0.77),maxf(0.75,k*3.3*life)))
	var cel := mini(8, int(floor(age / 2.0)))
	effects.append({"kind":"sprite","p":p,"frame":cel,"scale":s,"mirror":sign_x<0.0,
		"alpha":1.0 if age<=12 else clampf((19-age)/7.0,0.0,1.0)})
	if broken:
		if age < 5:
			var q := p + Vector2(0,-6*k)
			var gap := 3.0*age*k
			var v := PackedVector2Array()
			for i in 7:
				var aa := PI / 6.0 + float(i)*TAU/6.0
				v.append(q + Vector2(cos(aa),sin(aa))*k*46.0)
			for i in 6:
				effects.append(_line(v[i], v[i+1],Color(SCREEN,life*0.88),k*2.6))
			for pt in [Vector2(-29,-32),Vector2(29,-33),Vector2(44,3),Vector2(-26,33)]:
				effects.append(_line(q+pt*k,q+Vector2(gap-5.0*k,-gap*.4),Color(Color.WHITE,life*.83),k*1.7))
		for j in 15:
			var a := float(j)*2.39996
			var radial := Vector2(cos(a),sin(a))
			var q := p + radial*k*(27.0 + 12.0*t + t*(105.0+j*3)) + Vector2(0,k*30*t*t)
			var edge := radial.rotated(0.4+t*(1.0 if j%2 == 0 else -1.0))*k*(4.0+float(j%4)*2.2)*maxf(0.4,life)
			var wedge := edge.orthogonal()
			effects.append(_shape([q-edge,q+edge,q+wedge*0.72,q-wedge*0.30],Color(Color("#458eb6"),life*0.91)))
			effects.append(_line(q-edge,q+wedge*0.72,Color(SCREEN,life*0.95),maxf(1.0,k*1.7)))
	return effects


static func paint(canvas: CanvasItem, fx: Array) -> void:
	for op in fx:
		match op.kind:
			"poly":
				canvas.draw_colored_polygon(op.points, op.color)
			"line":
				canvas.draw_line(op.a, op.b, op.color, op.width, false)
			"sprite":
				var tex := load(IMAGE) as Texture2D
				var size: float = GRID * op.scale
				var dst := Rect2(op.p - Vector2.ONE*size*0.5, Vector2.ONE*size)
				if op.mirror:
					canvas.draw_set_transform(op.p,0.0,Vector2(-1,1))
					dst.position = -Vector2.ONE*size*0.5
				canvas.draw_texture_rect_region(tex, dst, Rect2(op.frame*GRID,0,GRID,GRID),
					Color(1,1,1,op.alpha),false,true)
				if op.mirror:
					canvas.draw_set_transform(Vector2.ZERO)

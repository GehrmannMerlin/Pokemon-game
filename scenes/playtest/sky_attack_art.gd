extends RefCounted

# A broad sun-gold bird with layered hollow wings. The body belongs only to stage two.
const DARK := Color("#943c26")
const EMBER := Color("#ef6828")
const GOLD := Color("#ffbb43")
const PALE := Color("#ffebaa")
const WHITE := Color("#fffde9")


static func _ink(col: Color, alpha: float) -> Color:
	return Color(col, clampf(alpha, 0.0, 1.0))


static func _at(point: Vector2, origin: Vector2, forward: Vector2, normal: Vector2, s: float) -> Vector2:
	return origin + (forward * point.x + normal * point.y) * s


static func _path(c: CanvasItem, points: Array[Vector2], origin: Vector2, forward: Vector2,
		normal: Vector2, s: float, opacity: float, thickness: float, bright := PALE) -> void:
	var path := PackedVector2Array()
	for point in points:
		path.append(_at(point, origin, forward, normal, s))
	c.draw_polyline(path, _ink(DARK, 0.52 * opacity), (thickness + 7.4) * s, true)
	c.draw_polyline(path, _ink(EMBER, 0.71 * opacity), (thickness + 4.2) * s, true)
	c.draw_polyline(path, _ink(GOLD, 0.94 * opacity), (thickness + 1.25) * s, true)
	c.draw_polyline(path, _ink(bright, opacity), thickness * s, true)


static func _banner(c: CanvasItem, points: Array[Vector2], origin: Vector2, forward: Vector2,
		normal: Vector2, s: float, tint: Color, opacity: float) -> void:
	var shape := PackedVector2Array()
	for point in points:
		shape.append(_at(point, origin, forward, normal, s))
	c.draw_colored_polygon(shape, _ink(tint, opacity))


static func draw(c: CanvasItem, origin: Vector2, heading: Vector2, scale: float, t: float,
		morph: float, dive: float) -> void:
	if morph <= 0.002:
		return
	var forward := heading if not heading.is_zero_approx() else Vector2.RIGHT
	forward = forward.normalized()
	var normal := forward.orthogonal()
	var s := maxf(0.22, scale)
	var wind := sin(t * 14.0) * 0.090
	var spread := lerpf(1.13, 0.66, smoothstep(0.10, 1.0, dive))
	var opacity := morph * 0.97
	for side: float in [-1.0, 1.0]:
		var w := normal * side * spread * (1.0 + side * wind)
		var scythe: Array[Vector2] = [
			Vector2(28,4),Vector2(20,16),Vector2(8,35),Vector2(0,52),Vector2(-12,64),
			Vector2(-26,75),Vector2(-53,89),Vector2(-80,93),Vector2(-65,77),
			Vector2(-93,83),Vector2(-72,64),Vector2(-91,68),Vector2(-63,52),
			Vector2(-78,54),Vector2(-48,40),Vector2(-59,41),Vector2(-31,23),Vector2(-15,11)]
		_path(c,scythe,origin,forward,w,s,opacity,2.75,WHITE)
		var cap: Array[Vector2] = [Vector2(18,10),Vector2(7,34),Vector2(-11,57),Vector2(-30,70),Vector2(-65,83)]
		_path(c,cap,origin,forward,w,s,opacity*0.83,1.5)
		var membrane: Array[Vector2] = [Vector2(21,9),Vector2(9,34),Vector2(-18,57),Vector2(-61,75),
			Vector2(-46,47),Vector2(-32,29),Vector2(-12,13)]
		_banner(c,membrane,origin,forward,w,s,EMBER,opacity*0.33)
		for i in range(6):
			var f := float(i)
			var rib: Array[Vector2] = [Vector2(7.0 - 5.3*f, 21.0 + 7.1*f),
				Vector2(-11.0 - 5.2*f,19.0 + 7.5*f),Vector2(-45.0-6.1*f,10.0+10.1*f)]
			_path(c,rib,origin,forward,w,s,opacity*(0.47 + 0.065*f),1.1)
		var streamer: Array[Vector2] = [Vector2(-40,16),Vector2(-62,31),Vector2(-105,28+6.0*sin(t*15.0+side)),
			Vector2(-146.0-27.0*dive,16+13.0*cos(t*11.0+side))]
		_path(c,streamer,origin,forward,w,s,opacity*0.51,1.4)
	var breast: Array[Vector2] = [Vector2(-52,0),Vector2(-27,-5),Vector2(0,-10),Vector2(14,-7),Vector2(25,-10),
		Vector2(40,-6),Vector2(53,-1),Vector2(46,3),Vector2(43,10),Vector2(35,5),Vector2(25,9),
		Vector2(11,13),Vector2(-8,9),Vector2(-52,0)]
	_banner(c,breast,origin,forward,normal,s,GOLD,opacity*0.45)
	_path(c,breast,origin,forward,normal,s,opacity,2.8,WHITE)
	var crest: Array[Vector2] = [Vector2(34,-7),Vector2(28,-17),Vector2(17,-16),Vector2(25,-10)]
	_path(c,crest,origin,forward,normal,s,opacity*0.85,1.6)
	var nose := _at(Vector2(45,-2),origin,forward,normal,s)
	c.draw_circle(nose,(3.4 + 0.8*sin(t*20.0))*s,_ink(WHITE,opacity),true,-1.0,true)
	var eye := _at(Vector2(32,1),origin,forward,normal,s)
	c.draw_circle(eye,2.0*s,_ink(DARK,opacity),true,-1.0,true)
	for i in range(12):
		var q := float(i)
		var flow := fposmod(t*3.6 + q*0.137,1.0)
		var glow := sin(PI*flow)*opacity
		var wing_len := (sin(q*5.1)*57.0 + 11.0*cos(t*5.3 + q))*spread
		var at := _at(Vector2(2.0 - flow*135.0, wing_len),origin,forward,normal,s)
		c.draw_line(at,at-forward*(5.0+19.0*flow)*s,_ink(GOLD,glow*0.68),maxf(0.72,s*1.5),true)

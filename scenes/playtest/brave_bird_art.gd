extends RefCounted

const SILVER := Color("#a7c7e8")
const ICE := Color("#def6ff")
const MIST := Color("#657eb7")
const WHITE := Color("#fffdfa")
const LILAC := Color("#dad5ff")

static func _alpha(tint: Color, opacity: float) -> Color:
	return Color(tint, clampf(opacity, 0.0, 1.0))


static func _polyline(c: CanvasItem, points: Array[Vector2], color: Color, width: float) -> void:
	c.draw_polyline(PackedVector2Array(points), color, width, true)


static func _wing_space(point: Vector2, at: Vector2, forward: Vector2, side: Vector2, scale: float) -> Vector2:
	return at + (forward * point.x + side * point.y) * scale


static func _stroke(c: CanvasItem, at: Vector2, forward: Vector2, side: Vector2, scale: float,
		path: Array[Vector2], opacity: float, width := 2.15, highlight := ICE) -> void:
	var points: Array[Vector2] = []
	for local in path:
		points.append(_wing_space(local, at, forward, side, scale))
	_polyline(c, points, _alpha(MIST, opacity * 0.26), (width + 6.0) * scale)
	_polyline(c, points, _alpha(SILVER, opacity * 0.62), (width + 2.2) * scale)
	_polyline(c, points, _alpha(highlight, opacity), width * scale)


static func draw_bird(c: CanvasItem, at: Vector2, facing: Vector2, scale: float, age: float, morph: float,
		dive: float) -> void:
	if morph <= 0.002:
		return
	var d := facing.normalized()
	if d.is_zero_approx():
		d = Vector2.RIGHT
	var n := d.orthogonal()
	var flutter := sin(age * 22.0) * 0.10
	var spread := lerpf(0.80, 1.06, morph)
	var size := maxf(scale, 0.24)
	var pale := 0.85 * morph
	for sign_: float in [-1.0, 1.0]:
		var side_span := spread * (1.0 + sign_ * flutter) * (1.0 - 0.19 * dive)
		var side := n * sign_ * side_span
		# Swept wrists and fingered primary feathers, no filled body.
		var outline: Array[Vector2] = [
			Vector2(24, 5), Vector2(17, 15), Vector2(6, 31), Vector2(-11, 50),
			Vector2(-31, 62), Vector2(-65, 73), Vector2(-52, 59),
			Vector2(-73, 59), Vector2(-54, 47), Vector2(-72, 47),
			Vector2(-47, 36), Vector2(-62, 36), Vector2(-35, 23),
			Vector2(-43, 22), Vector2(-22, 13), Vector2(-13, 5)]
		_stroke(c, at, d, side, size, outline, pale, 2.1, WHITE)
		var lead: Array[Vector2] = [Vector2(22, 7), Vector2(8, 21), Vector2(-4, 37), Vector2(-27, 55), Vector2(-58, 67)]
		_stroke(c, at, d, side, size, lead, morph * 0.70, 1.35)
		for i in range(5):
			var f := float(i)
			var ribs: Array[Vector2] = [
				Vector2(4.0-5.8*f, 26.0+4.6*f), Vector2(-15.0-5.7*f,28.0+5.4*f), Vector2(-45.0-3.8*f,19.0+7.1*f)]
			_stroke(c, at, d, side, size, ribs, morph * (0.38 + 0.08 * f), 0.9, LILAC)
		var tail: Array[Vector2] = [Vector2(-13, 5), Vector2(-38, 6), Vector2(-65, 12), Vector2(-49, 2), Vector2(-36, 0)]
		_stroke(c, at, d, side, size, tail, morph * 0.77, 1.4)
		var filament: Array[Vector2] = [
			Vector2(-31, 20), Vector2(-65, 31 + 5.0 * sin(age*17.0+sign_)),
			Vector2(-118.0 - dive * 21.0, 18 + 4.0 * cos(age*13.0+sign_))]
		_stroke(c, at, d, side, size, filament, morph * 0.46, 1.1)
	# Curved raptor beak and arrow-sharp central white spine.
	var spine: Array[Vector2] = [
		Vector2(-50, 0), Vector2(-23, -3.5), Vector2(4,-6.0), Vector2(22,-3.8),
		Vector2(28,-7), Vector2(34,-6), Vector2(43,-1.8), Vector2(37, 1.3),
		Vector2(35, 4.8), Vector2(28, 3.0), Vector2(21,5.6), Vector2(2,5.2), Vector2(-50,0)]
	_stroke(c, at, d, n, size, spine, morph, 2.6, WHITE)
	var nose := _wing_space(Vector2(38,-1), at, d, n, size)
	c.draw_circle(nose, (3.0 + 0.7 * sin(age * 28.0)) * size, _alpha(WHITE, morph), true, -1.0, true)
	c.draw_line(at - d * 68.0 * size, nose, _alpha(ICE, 0.75 * morph), 1.5 * size, true)


static func _arc(c: CanvasItem, at: Vector2, d: Vector2, radius: float, aspect: float, offset: float,
		fraction: float, color: Color, thickness: float) -> void:
	var points: Array[Vector2] = []
	var n := d.orthogonal()
	for i in range(41):
		var a := offset + float(i) / 40.0 * TAU * fraction
		points.append(at + d * cos(a) * radius + n * sin(a) * radius * aspect)
	_polyline(c, points, color, thickness)


static func _spark(c: CanvasItem, p: Vector2, d: Vector2, length: float, t: float, alpha: float) -> void:
	var n := d.orthogonal()
	var pts := PackedVector2Array([p+d*length,p+n*t,p-d*length*0.38,p-n*t])
	c.draw_colored_polygon(pts, _alpha(WHITE, alpha))
	c.draw_line(p-n*t*2.5,p+n*t*2.5,_alpha(LILAC,alpha*0.65),maxf(0.65,t*0.45),true)


static func _feather(c: CanvasItem, at: Vector2, d: Vector2, length: float, fade: float) -> void:
	var n := d.orthogonal()
	var p0 := at - d * length * 0.55
	var p1 := at + d * length * 0.52
	var inner := at + d * length * 0.08
	var points: Array[Vector2] = [p0, inner + n*length*0.20, p1,
		at+d*length*0.19-n*length*0.24, at-d*length*0.12-n*length*0.12, p0]
	c.draw_colored_polygon(PackedVector2Array(points), _alpha(SILVER, fade*0.33))
	_polyline(c,points,_alpha(WHITE,fade),maxf(0.85,length*0.055))
	c.draw_line(p0,p1,_alpha(ICE,fade*0.78),maxf(0.8,length*0.041),true)
	for i in range(3):
		var f := float(i)
		var rib := at + d*length*(f*0.14-0.06)
		c.draw_line(rib,rib-d*length*0.22+n*length*(0.12+0.018*f),_alpha(WHITE,fade*0.72),0.9,true)


static func draw_impact(c: CanvasItem, center: Vector2, source: Vector2, scale: float, t: float) -> void:
	if t >= 1.0:
		return
	var s := maxf(scale, 0.24) * 1.57
	var fade := pow(1.0-t, 0.68)
	var force := 1.0-pow(1.0-t,3.8)
	var d := source.direction_to(center)
	if d.is_zero_approx():
		d = Vector2.RIGHT
	var n := d.orthogonal()
	var hot := clampf(1.0-t*6.5,0.0,1.0)
	# Short core flare with no full-screen flash; this stays rooted to real contact.
	if hot > 0.0:
		c.draw_circle(center, (17.0+20.0*t)*s,_alpha(MIST,0.22*hot),true,-1.0,true)
		c.draw_circle(center, (8.0+12.0*t)*s,_alpha(WHITE,0.90*hot),true,-1.0,true)
		_spark(c,center,d,75.0*s*hot,5.2*s,hot)
		_spark(c,center,n,49.0*s*hot,3.8*s,hot)
	for i in range(3):
		var ring := float(i)
		var age := clampf((t-ring*0.064)/maxf(0.01,1.0-ring*0.064),0.0,1.0)
		if age <= 0.0:
			continue
		var r := (12.0 + 88.0 * (1.0-pow(1.0-age,3.0)) - ring*8.0) * s
		var a := pow(1.0-age,1.28)*0.91
		var tilt := n.rotated((ring-1.0)*0.45)
		var pivot := center+d*((7.0+ring*9.0)*force)*s
		_arc(c,pivot,tilt,r,0.43+ring*0.10,0.35+age*PI+ring*0.92,0.79,_alpha(MIST,a*0.38),5.0*s)
		_arc(c,pivot,tilt,r,0.43+ring*0.10,0.35+age*PI+ring*0.92,0.79,_alpha(ICE,a),1.75*s)
		_arc(c,pivot,tilt,r+3.1*s,0.43+ring*0.10,0.28+age*PI+ring*0.92,0.27,_alpha(WHITE,a*0.77),1.1*s)
	# Two fast, tapered impact wakes open like a crown around the contact point.
	var crown := sin(PI * clampf(t * 2.15, 0.0, 1.0)) * fade
	if crown > 0.003:
		for side: float in [-1.0,1.0]:
			for k in range(4):
				var strip := float(k)
				var wing := PackedVector2Array()
				var angle := d.rotated(side * (0.63+strip*0.12))
				var out := angle.orthogonal() * side
				for i in range(13):
					var f := float(i)/12.0
					var p := center + angle * ((17.0+f*111.0*force)*s) + out*((sin(f*PI)*22.0+strip*5.5)*force*s)
					wing.append(p)
				c.draw_polyline(wing,_alpha(MIST,crown*0.44),maxf(1.0,5.9*s-strip*0.5),true)
				c.draw_polyline(wing,_alpha(WHITE,crown*(0.93-strip*0.11)),maxf(0.8,2.7*s-strip*0.34),true)
	# Mirrored silver feather fans, with wider high feathers and longer tip travel.
	for side: float in [-1.0,1.0]:
		for i in range(10):
			var u := float(i)/9.0
			var ray := d.rotated(side * lerpf(0.18,1.90,u))
			var glint := 0.68+0.32*sin(float(i)*12.3+0.8)
			var distance := (12.0+force*(43.0+u*51.0)*glint)*s
			var at := center + ray*distance + Vector2(0,-7.0*t*t)*s
			var sweep := ray.rotated(side * (t*0.61+u*0.17))
			_feather(c,at,sweep,(13.0+17.0*sin(PI*u))*s,fade*(0.86+glint*0.12))
			if i % 2 == 0:
				var f := (1.0-t)*0.75
				c.draw_line(center+ray*distance*0.28,at-ray*7.0*s,_alpha(LILAC,f),1.0*s,true)
	for i in range(16):
		var q := float(i)
		var ray := d.rotated(q * 2.399963)
		var dist := (12.0+force*(72.0+39.0*sin(q*7.21)))*s
		var flicker := 0.55+0.45*sin(t*25.0+q*5.3)
		_spark(c,center+ray*dist,ray,(5.0+13.0*hot)*s,1.3*s,fade*flicker)

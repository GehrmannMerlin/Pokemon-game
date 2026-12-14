extends RefCounted
## One acoustic packet and one chromatic ray. All shapes are in projected
## travel space: +X faces forward, x=0 is the hit-test head during flight.

const KEYS := ["bug_buzz", "psybeam"]
const PINE := Color("#114c54")
const JADE := Color("#21d794")
const MINT := Color("#68ffbc")
const CITRON := Color("#d2ff42")
const LEMON := Color("#fffda6")
const INK := Color("#361866")
const IRIS := Color("#8650ef")
const BLUE := Color("#4adfff")
const ROSE := Color("#ff52b9")
const LILAC := Color("#e3b3ff")
const WHITE := Color("#fffffa")


class Pen:
	var ops: Array = []
	var basis: Transform2D
	var scale: float

	func _init(p: Vector2, d: Vector2, k: float) -> void:
		scale = maxf(k, 0.001)
		var axis := (Vector2.RIGHT if d.is_zero_approx() else d.normalized()) * scale
		basis = Transform2D(axis, axis.orthogonal(), p)

	func line(a: Vector2, b: Vector2, w: float, color: Color) -> void:
		if color.a < .025 or a.is_equal_approx(b):
			return
		ops.append({"kind":"line", "a":basis*a, "b":basis*b,
			"width":maxf(1.0, w*scale), "color":color})

	func poly(pts: PackedVector2Array, color: Color) -> void:
		if color.a >= .025:
			ops.append({"kind":"poly", "points":basis*pts, "color":color})

	func gem(at: Vector2, x: float, y: float, color: Color, angle := 0.0) -> void:
		var u := Vector2.from_angle(angle)
		var v := u.orthogonal()*y
		u *= x
		poly(PackedVector2Array([at-u, at+v, at+u, at-v]), color)


# Each arc has a tapered inner cut and an independently travelling comb of
# pressure bars. No complete circle, hit disk or multiple projectile cores.
static func _echo(c: Pen, x: float, r: float, depth: float, sx: float,
		pulse: float, alpha: float, chrome: Color) -> void:
	for layer in 3:
		var pts := PackedVector2Array()
		var inset := layer*1.35
		var width := 10.0-layer*3.6
		for j in range(-10,11):
			var t := j/10.0
			var cut := 1.0-t*t
			pts.append(Vector2(x-sx*(depth*t*t + inset*cut), r*t))
		for j in range(9,-10,-1):
			var t := j/10.0
			pts.append(Vector2(x-sx*(depth*t*t+(inset+width)*(1.0-t*t)), r*t))
		var shade: Color = [PINE,chrome,LEMON][layer]
		c.poly(pts, Color(shade, alpha))
	for j in range(-5,6):
		var t := j*.165
		var u := Vector2(x-sx*(depth*t*t+12.0-9.0*t*t), r*t)
		var fret := (4.0+4.3*(1.0+sin(pulse+abs(j)*1.7)))*sx
		c.line(u, u+Vector2(-fret,t*2.5), 2.2, Color(chrome,alpha*.85))


static func _buzz_charge(c: Pen, t: float, age: int) -> void:
	var tighten := smoothstep(.42, 1.0, t)
	var a := .35+.65*t
	for side: float in [-1.0,1.0]:
		var flutter := sin(age*1.35+side*1.1*(1.0-tighten))
		var inner := Vector2(10.0+14.0*tighten,side*(13.0-10.0*tighten))
		var peak := inner+Vector2(-14.0+flutter*7.0,side*(18.0+t*14.0))
		var tip := peak+Vector2(-23.0-flutter*6.0,side*6.0)
		var heel := inner+Vector2(-20.0,side*4.0)
		c.poly(PackedVector2Array([inner,peak,tip,heel]), Color(JADE,a*.30))
		c.line(inner,peak,4.5,Color(MINT,a))
		c.line(peak,tip,2.0,Color(LEMON,a))
		for j in 4:
			var vein := heel.lerp(tip,.20+j*.23)
			var spark := inner.lerp(vein, 1.0-fposmod(age*.13+j*.25,1.0))
			c.line(inner,vein,1.5,Color(MINT,a*.63))
			c.gem(spark,3.0,1.8,Color(LEMON,a))
		for j in 6:
			var u := inner+Vector2(4.0+j*2.0,side*(5.0+j*4.3))
			var vibration := 2.0+5.0*(1.0+sin(j+age*1.25))
			c.line(u,u+Vector2(vibration,side*2.0),2.4,Color(CITRON,a))
	if tighten>.04:
		_echo(c,39.0,8.0+14.0*tighten,12.0,.71,age, tighten,CITRON)


static func _prism_charge(c: Pen, t: float, age: int) -> void:
	var eye := Vector2(39.0,0.0)
	var converge := smoothstep(.08,.94,t)
	var a := .35+.65*t
	for side: float in [-1.0,1.0]:
		var col := BLUE if side<0 else ROSE
		var axis := Vector2.from_angle(side*(1.0-converge)*1.22)
		var v := axis.orthogonal()*side
		var q := eye+v*(6.0+24.0*(1.0-converge))
		var left := q-axis*15.0
		var tip := q+axis*16.0
		var apex := q+v*12.0
		c.poly(PackedVector2Array([left,apex,tip]),Color(IRIS,a*.63))
		c.poly(PackedVector2Array([left,apex,q+axis*2.0]),Color(col,a))
		c.line(left,tip,2.2,Color(col,a))
		c.line(apex,tip,1.8,Color(WHITE,a))
		for i in 3:
			var ph := age*.12+i*1.08
			var ray := Vector2(cos(ph),sin(ph))*side
			c.gem(eye+ray*(41.0-23.0*t),3.8,1.6,Color(col,.68*a),ph)
	c.gem(eye,9.0,7.0,Color(INK,a))
	c.gem(eye,7.0+12.0*t,3.0,Color(LILAC,a))
	c.gem(eye,2.7,5.0+10.0*t,Color(WHITE,a))
	c.gem(eye,6.0+21.0*t*t,1.5,Color(WHITE,a))


static func cast(key: String, p: Vector2, d: Vector2, k: float, t: float, age: int) -> Array:
	var c := Pen.new(p,d,k)
	match key:
		"bug_buzz": _buzz_charge(c,t,age)
		"psybeam": _prism_charge(c,t,age)
	return c.ops


static func _buzz_flight(c: Pen, age: int, length: float) -> void:
	var sx := minf(1.0,length/146.0)
	var expansion := .58+.42*smoothstep(0.0,1.0,sx)
	for i in range(2,-1,-1):
		var pulse := age*1.26+i*1.66
		var r := (30.0+12.0*i+sin(pulse)*2.6)*expansion
		var x: float = -[0.0,30.0,73.0][i]*sx
		var chroma: Color = [CITRON,MINT,JADE][i]
		_echo(c,x,r,18.0+i*9.0,sx,pulse,1.0-i*.14,chroma)
		# Off-axis spark pairs echo vibrating wing veins at each crest.
		for side: float in [-1.0,1.0]:
			var u := Vector2(x-(15.0+9.0*i)*sx,side*r*.94)
			c.line(u,u+Vector2(-9.0*sx,side*5.0),1.6,Color(LEMON,.9-i*.14))
			c.gem(u+Vector2(-16.0*sx,side*7.0),4.0*sx,2.2,Color(chroma,.87))


static func _ray(c: Pen, age: int, length: float) -> void:
	var span := minf(265.0,length)
	# Only the two spectral edges exchange depth. The hot core stays straight.
	var back := Vector2(-span,0.0)
	c.gem(back*.5,span*.5,11.0,Color(INK,.80))
	c.gem(back*.5,span*.5,7.0,Color(IRIS,.84))
	for side: float in [-1.0,1.0]:
		var col := BLUE if side<0 else ROSE
		var prev := Vector2.ZERO
		for j in range(1,19):
			var f := j/18.0
			var a := f*span*.054-age*.46
			var separation := (7.0+3.5*sin(a*.5))*cos(a)*side
			var envelope := sin(f*PI)
			var point := Vector2(-span*f,separation*envelope)
			var depth := .5+.5*sin(a)*side
			c.line(prev,point,(2.2+3.7*depth)*envelope,Color(col,.58+.4*depth))
			prev = point
	# Alternating open facets sit on the spine rather than independent beads.
	for i in 4:
		var f := fposmod(i*.25+age*.031,1.0)
		if f<.08 or f>.92 or span<62.0:
			continue
		var center := back*f
		var rx := minf(9.0,span*.075)
		var ry := 10.0+6.0*sin(f*PI)
		var v := Vector2(rx*.35*cos(age*.31+i),ry)
		var u := Vector2(rx,0.0)
		for s: float in [-1.0,1.0]:
			var tint := BLUE if s>0 else ROSE
			c.line(center+u,center+v*s,2.4,Color(tint,.94))
			c.line(center+v*s,center-u,1.4,Color(LILAC,.75))
	c.gem(back*.5,span*.5,3.8,Color(LILAC,.98))
	c.gem(back*.46,span*.46,2.1,WHITE)
	var x := minf(22.0,span*.32)
	c.gem(Vector2(-x,0),x,8.3,IRIS)
	c.gem(Vector2(-x*.96,-1.8),x*.9,4.0,BLUE)
	c.gem(Vector2(-x*.96,1.8),x*.9,4.0,ROSE)
	c.gem(Vector2(-x,0),x,2.5,WHITE)


static func flight(key: String, p: Vector2, d: Vector2, k: float, age: int, tail: float) -> Array:
	var c := Pen.new(p,d,k)
	if key not in KEYS:
		return []
	var length := maxf(0.0,tail)/c.scale
	if length<4.0:
		# Point-blank launch: no geometry can run behind the muzzle.
		c.line(Vector2(0,-6),Vector2(0,6),2.0,LEMON if key=="bug_buzz" else WHITE)
	elif key=="bug_buzz":
		_buzz_flight(c,age,length)
	else:
		_ray(c,age,length)
	return c.ops


static func _resonate(c: Pen, t: float, age: int) -> void:
	var split := smoothstep(.11,.84,t)
	var alpha := 1.0-smoothstep(.47,1.0,t)
	if t<.34:
		c.gem(Vector2.ZERO,16.0-34.0*t,38.0,CITRON)
		c.gem(Vector2.ZERO,6.0,45.0,WHITE)
	for signum: float in [-1.0,1.0]:
		_echo(c,signum*(8.0+47.0*split),23.0+19.0*split,18.0,signum,
			age*1.73,alpha,JADE if signum<0.0 else CITRON)
		for i in 7:
			var angle := i*.39-1.17
			var ray := Vector2(cos(angle)*signum,sin(angle))
			var q := ray*(21.0+split*(34.0+i%3*7.0))
			c.gem(q,4.0+5.0*alpha,2.2,Color(MINT if i%2==0 else LEMON,alpha),ray.angle())


static func _refraction(c: Pen, t: float, age: int) -> void:
	var alpha := 1.0-smoothstep(.55,1.0,t)
	var offset := 29.0*sin(t*PI)
	for i in 3:
		var tone: Color = [BLUE,ROSE,LILAC][i]
		var axis := Vector2.from_angle(i*TAU/3.0+.27+t*.56)
		var normal := axis.orthogonal()
		var hub := axis*offset
		var tip := hub+axis*(26.0-11.0*t)
		var base := hub-axis*12.0
		c.poly(PackedVector2Array([tip,base+normal*14.0,base-normal*14.0]),Color(INK,alpha*.66))
		c.poly(PackedVector2Array([tip,base+normal*14.0,hub]),Color(tone,alpha*.90))
		c.line(tip,base-normal*14.0,2.7,Color(tone,alpha))
		c.line(tip,base+normal*14.0,1.5,Color(WHITE,alpha))
		for j in 3:
			var angle := axis.angle()+(j-1)*.51
			var r := 28.0+(15.0+j*8.0)*smoothstep(.0,.66,t)
			var at := Vector2.from_angle(angle)*r
			c.gem(at,4.0+alpha*5.0,2.4,Color(tone,alpha),angle+age*.10)
	if t<.52:
		var flare := 1.0-smoothstep(.12,.52,t)
		c.gem(Vector2.ZERO,49.0,5.7,Color(ROSE,flare))
		c.gem(Vector2.ZERO,4.6,40.0,Color(BLUE,flare),.29)
		c.gem(Vector2.ZERO,36.0,2.4,Color(WHITE,flare))
		c.gem(Vector2.ZERO,2.0,31.0,Color(WHITE,flare),.29)


static func impact(key: String, p: Vector2, d: Vector2, k: float, t: float, age: int) -> Array:
	var c := Pen.new(p,d,k)
	match key:
		"bug_buzz": _resonate(c,t,age)
		"psybeam": _refraction(c,t,age)
	return c.ops


static func fade(key: String, p: Vector2, d: Vector2, k: float, t: float, age: int) -> Array:
	# Spent packets unravel behind the actual end point, never a hit flash.
	var c := Pen.new(p,d,k)
	var a := (1.0-t)*.76
	match key:
		"bug_buzz":
			for side: float in [-1.0,1.0]:
				for i in 7:
					var x := -3.0-i*3.0-t*13.0
					var y := side*(7.0+i*4.0+12.0*t)
					c.line(Vector2(x,y),Vector2(x-8.0*a,y+side*2.0),2.0,
						Color(MINT if i%2==0 else CITRON,a))
		"psybeam":
			for side: float in [-1.0,1.0]:
				var col := BLUE if side<0.0 else ROSE
				for j in 4:
					var q := Vector2(-5.0-j*15.0-t*9.0,side*(4.0+t*(8.0+j)+sin(age*.24)))
					c.line(q,q-Vector2.RIGHT*14.0*a,2.5,Color(col,a))
	return c.ops



# One uninterrupted, source-anchored optical stream. The wave phase runs from
# muzzle toward the advancing contact; it is not a train of independent bolts.
static func stream(origin: Vector2, tip: Vector2, scale: float, age: int, opacity := 1.0, thickness := 1.0) -> Array:
	var out: Array = []
	var gap := origin.distance_to(tip)
	var k := maxf(scale, 0.14) * thickness
	if gap < 0.7 or opacity < 0.015:
		return out
	var d := origin.direction_to(tip)
	var n := d.orthogonal()
	var pulse := 0.9 + 0.10 * sin(float(age) * 0.89)
	# Full-length layers never leave a gap, even during the oscillation.
	for layer in [[38.0, Color(0.59, 0.19, 0.97, 0.19)], [26.0, Color(0.48, 0.20, 0.90, 0.80)],
		[19.0, Color(0.77, 0.52, 1.0, 0.96)], [11.0, Color(0.88, 0.91, 1.0, 1.0)],
		[5.0, Color(1.0, 1.0, 1.0, 1.0)]]:
		var color: Color = layer[1]
		color.a *= opacity
		out.append({"kind":"line", "a":origin, "b":tip, "color":color, "width":maxf(1.0, float(layer[0]) * k * pulse)})
	var divisions := clampi(ceili(gap / maxf(3.0, 15.0 * scale)), 8, 84)
	for polarity: float in [-1.0, 1.0]:
		var prev := origin
		var tint := BLUE if polarity > 0 else ROSE
		for i in range(1, divisions + 1):
			var t := float(i) / divisions
			var arc := sin(t * PI)
			var phase := (gap * t / maxf(10.0, 22.0 * scale)) - age * 0.62
			var off := polarity * k * arc * (10.0 + 8.5 * sin(phase))
			var at := origin.lerp(tip, t) + n * off
			var color := Color(tint, opacity * (0.72 + 0.24 * cos(phase)))
			out.append({"kind":"line", "a":prev, "b":at, "color":color, "width":maxf(1.0, 4.3 * k)})
			prev = at
	var mouth := Pen.new(origin, d, k)
	mouth.gem(Vector2.ZERO, 10.5, 12.0 * pulse, Color(ROSE, opacity * 0.68))
	mouth.gem(Vector2.ZERO, 7.0, 7.0 * pulse, Color(WHITE, opacity))
	out.append_array(mouth.ops)
	return out

extends RefCounted
## Screen-space art only. Combat supplies positions and confirmed event phases.
## Primitive geometry is authored in layers, not tied to collision.
const HOT := Color("#ff55ad")
const PETAL := Color("#ffabc8")
const WHITE := Color("#fff5f8")
const WINE := Color("#82105a")
const PURPLE := Color("#9872ff")
const INK := Color("#170d2c")
const ICE := Color("#85cffd")
const BLUE := Color("#426bd8")
const GOLD := Color("#ffd077")
const ORANGE := Color("#ff7133")
const COAL := Color("#332036")
const MIRE := Color("#523052")
const ACID := Color("#d1d574")
const GLASS := Color("#75b494")

const PSY_GLASS := preload("res://assets/art/vfx/six_moves/pink_prison_glass.png")
const FEATHER := preload("res://assets/art/vfx/six_moves/brave_white_feather.png")
const TRASH := [
	preload("res://assets/art/vfx/six_moves/gunk_crushed_can.png"),
	preload("res://assets/art/vfx/six_moves/gunk_torn_wrapper.png"),
	preload("res://assets/art/vfx/six_moves/gunk_torn_purple_bag.png"),
]
const FLAMES := [
	preload("res://assets/art/vfx/six_moves/fire_tongue_left.png"),
	preload("res://assets/art/vfx/six_moves/fire_tongue_straight.png"),
	preload("res://assets/art/vfx/six_moves/fire_tongue_right.png"),
]
const GUNK_GLOW := preload("res://assets/art/vfx/six_moves/gunk_violet_glow.png")
const PUNCH_FLASH := preload("res://assets/art/vfx/six_moves/amber_punch_flash.png")
const MOLTEN_FLASH := preload("res://assets/art/vfx/six_moves/red_molten_core.png")

## Shared source anchor for flight, clash, and the confirmed-hit connection.
static func muzzle(view, source, toward: Vector2) -> Vector2:
	var position: Vector2 = source.position
	return view.screen_point(position + position.direction_to(toward) * (16.0 * source.sprite_scale),
		source.height + 35.0 * source.sprite_scale)

static func draw_fx(c: Node2D, id: int, phase: StringName, a: Vector2, b: Vector2, age: float, progress: float = 0.0, scale: float = 1.0, trail: PackedVector2Array = PackedVector2Array()) -> void:
	var p := clampf(progress, 0.0, 1.0)
	var s := clampf(scale, 0.18, 4.5)
	match id:
		326:
			if phase == &"flight" or phase == &"hold":
				_psy_line(c, a, b, age, s, p if phase == &"hold" else -1.0)
				if phase == &"hold":
					_prison(c, b, age, p, s)
			elif phase == &"clash_end":
				# A defeated beam retracts without a contact/prison event.
				_psy_line(c, a, a.lerp(b, 1.0 - smoothstep(0.0, 1.0, p)), age, s, lerpf(0.84, 1.0, p))
			elif phase == &"hit":
				_psy_shatter(c,a,b,p,s)
			elif phase == &"land":
				_ripples(c,a,p,s,PETAL,28.0)
		566:
			if phase == &"enter" or phase == &"exit":
				_shadow(c,a,b,age,p,s,phase == &"exit")
			elif phase == &"trail":
				_rush(c,trail,a,b,age,s,INK,PURPLE,3)
			elif phase == &"hit":
				_slash(c,a,b,p,s)
			elif phase == &"whiff":
				_whiff(c,a,b,p,s,PURPLE)
		413:
			if phase == &"trail":
				_rush(c,trail,a,b,age,s,BLUE,ICE,2)
			elif phase == &"hit":
				_feathers(c,a,b,p,s,false)
			elif phase == &"recoil":
				_feathers(c,a,b,p,s,true)
		223:
			if phase == &"trail":
				_rush(c,trail,a,b,age,s,ORANGE,GOLD,1)
			elif phase == &"hit":
				_punch(c,a,b,p,s)
			elif phase == &"whiff":
				_whiff(c,a,b,p,s,GOLD)
		441:
			if phase == &"flight":
				_gunk_wave(c,a,b,age,s)
			elif phase == &"sustain":
				_gunk_wave(c,a,b,age,s,1.0-smoothstep(0.64,1.0,p))
			elif phase == &"hit":
				_gunk_hit(c,a,b,p,s)
			elif phase == &"poison":
				_poison(c,a,p,s)
		463:
			if phase == &"flight":
				_magma_flight(c,a,b,age,s)
			elif phase == &"hit":
				_eruption(c,a,p,s)
			elif phase == &"bind" or phase == &"tick":
				_vortex(c,a,age,p,s,phase == &"tick")

static func _line(c: Node2D, pts: PackedVector2Array, col: Color, w: float) -> void:
	if pts.size() >= 2 and col.a > 0.0:
		c.draw_polyline(pts,col,maxf(w,0.7),true)

static func _stamp(c: Node2D, tex: Texture2D, a: Vector2, span: float, angle: float, alpha: float) -> void:
	if alpha <= 0.0 or span <= 0.0:
		return
	c.draw_set_transform(a,angle)
	c.draw_texture_rect(tex,Rect2(Vector2(-span,-span)*0.5,Vector2(span,span)),false,Color(1,1,1,alpha))
	c.draw_set_transform(Vector2.ZERO)

static func _ellipse(c: Node2D, center: Vector2, rx: float, ry: float, color: Color, width: float, from: float = 0.0, span: float = TAU, tilt: float = 0.0) -> void:
	var shape := PackedVector2Array()
	for i in range(31):
		var angle := from + span * float(i) / 30.0
		shape.append(center + Vector2(cos(angle) * rx,sin(angle) * ry).rotated(tilt))
	_line(c,shape,color,width)

static func _dir(a: Vector2,b: Vector2) -> Vector2:
	return a.direction_to(b) if a.distance_squared_to(b) > 0.01 else Vector2.RIGHT

static func _alpha(k: Color, a: float) -> Color:
	return Color(k.r,k.g,k.b,clampf(a,0.0,1.0))

static func _diamond(c: Node2D, at: Vector2, dir: Vector2, length: float, half: float, col: Color) -> void:
	var n := dir.orthogonal()
	c.draw_colored_polygon(PackedVector2Array([at+dir*length,at+n*half,at-dir*length*0.55,at-n*half]),col)

static func _triangle(c: Node2D, a: Vector2, b: Vector2, d: Vector2, col: Color) -> void:
	if absf((b-a).cross(d-a)) > 0.01:
		c.draw_primitive(PackedVector2Array([a,b,d]),PackedColorArray([col,col,col]),PackedVector2Array())

static func _quad(c: Node2D, a: Vector2, b: Vector2, d: Vector2, e: Vector2, col: Color) -> void:
	_triangle(c,a,b,d,col)
	_triangle(c,a,d,e,col)

static func _ribbon(c: Node2D, pts: PackedVector2Array, widths: PackedFloat32Array, col: Color) -> void:
	if pts.size() < 2 or col.a <= 0.0:
		return
	var mesh := PackedVector2Array()
	for i in range(pts.size()):
		var tangent := _dir(pts[maxi(0,i-1)],pts[mini(i+1,pts.size()-1)])
		mesh.append(pts[i]+tangent.orthogonal()*widths[i])
	for i in range(pts.size()-1,-1,-1):
		var tangent := _dir(pts[maxi(0,i-1)],pts[mini(i+1,pts.size()-1)])
		mesh.append(pts[i]-tangent.orthogonal()*widths[i])
	# A sharply bending homing trail can self-overlap. Emit pairs of triangles.
	var half := pts.size()
	for i in range(half-1):
		var ai := mesh[i]
		var bi := mesh[i+1]
		var ci := mesh[2*half-i-2]
		var di := mesh[2*half-i-1]
		_quad(c,ai,bi,ci,di,col)

static func _psy_line(c: Node2D,a: Vector2,b: Vector2,t: float,s: float,p: float) -> void:
	var n := _dir(a,b).orthogonal()
	var fade := 1.0 if p < 0.0 else (1.0-smoothstep(0.84,1.0,p))
	var strands: Array[PackedVector2Array] = [PackedVector2Array(),PackedVector2Array(),PackedVector2Array()]
	var count := clampi(int(a.distance_to(b)/6.0),18,62)
	for i in range(count+1):
		var u := float(i)/float(count)
		var env := pow(sin(PI*u),0.48)
		var base := a.lerp(b,u) + n * (sin(u*23.0-t*17.0)*5.5 + sin(u*11.0+t*10.0)*3.3)*env*s
		for j in range(3):
			strands[j].append(base + n*sin(u*45.0-t*24.0+TAU*float(j)/3.0)*env*(4.0+4.8*sin(PI*u))*s)
	_line(c,strands[0],_alpha(WINE,0.29*fade),22.0*s)
	_line(c,strands[0],_alpha(HOT,0.18*fade),31.0*s)
	_line(c,strands[1],_alpha(HOT,0.62*fade),10.0*s)
	_line(c,strands[2],_alpha(PETAL,0.78*fade),5.2*s)
	_line(c,strands[0],_alpha(WHITE,0.98*fade),2.7*s)
	for i in range(12):
		var u := fposmod(t*2.4+float(i)/12.0,1.0)
		var at := strands[0][clampi(int(u*float(count)),0,count)]
		_diamond(c,at,_dir(a,b),6.0*s,1.6*s,_alpha(WHITE,0.44*fade*sin(PI*u)))
	c.draw_circle(a,5.0*s,_alpha(WHITE,0.92*fade),true,-1.0,true)

static func _prison(c: Node2D,a: Vector2,t: float,p: float,s: float) -> void:
	var bloom := maxf(0.25,smoothstep(0.0,0.16,p))
	var fade := 1.0-smoothstep(0.87,1.0,p)
	var r := (45.0+2.0*sin(t*12.0))*s*bloom
	# Translucent center and dense rim keep the animated sprite visible.
	_stamp(c,PSY_GLASS,a,r*2.40,0.0,fade)
	c.draw_circle(a,r*1.19,_alpha(HOT,0.095*fade),true,-1.0,true)
	c.draw_circle(a,r*0.99,_alpha(PETAL,0.12*fade),true,-1.0,true)
	for i in range(5):
		var over := float(i)/4.0
		c.draw_arc(a,r*(0.92+0.025*over),0.0,TAU,48,_alpha(HOT,(0.045+0.08*over)*fade),maxf(1.0,3.0*s),true)
	c.draw_arc(a,r,0.0,TAU,56,_alpha(PETAL,0.86*fade),maxf(1.0,2.2*s),true)
	c.draw_arc(a,r*0.97,3.51,5.08,25,_alpha(WHITE,fade),maxf(1.0,3.6*s),true)
	c.draw_arc(a,r*0.90,0.38,1.66,20,_alpha(WHITE,0.62*fade),maxf(0.8,1.3*s),true)
	_ellipse(c,a,r*0.992,r*0.31,_alpha(WHITE,0.44*fade),1.5*s,t*2.5,2.8,-0.29)
	_ellipse(c,a,r*0.993,r*0.56,_alpha(HOT,0.62*fade),2.1*s,-t*2.8,2.55,0.42)
	for i in range(12):
		var theta := float(i)*TAU/12.0+t*(2.0 if i%2 == 0 else -1.3)
		var loc := a+Vector2.from_angle(theta)*r*(1.07+0.10*sin(float(i)*12.0+t*8.0))
		_diamond(c,loc,Vector2.from_angle(theta).orthogonal(),2.8*s,1.2*s,_alpha(WHITE,0.72*fade))

static func _psy_shatter(c: Node2D,a: Vector2,b: Vector2,p: float,s: float) -> void:
	var f := pow(1.0-p,1.6)
	var direction := _dir(b,a)
	_ellipse(c,a,(8.0+34.0*p)*s,(9.0+23.0*p)*s,_alpha(HOT,0.85*f),3.3*s,0.2,TAU-0.73,direction.angle()+0.42)
	_ellipse(c,a,(10.0+36.0*p)*s,(7.0+25.0*p)*s,_alpha(WHITE,0.69*f),1.4*s,2.9,2.7,direction.angle()-0.24)
	for i in range(11):
		var d := direction.rotated(TAU*float(i)/11.0)
		var at := a+d*(7.0+(25.0+10.0*sin(float(i)*6.1))*p)*s
		_diamond(c,at,d,(3.0+2.0*(i%2))*s,1.4*s,_alpha(WHITE if i%3==0 else PETAL,0.92*f))

static func _whiff(c: Node2D,a: Vector2,b: Vector2,p: float,s: float,hue: Color) -> void:
	var f := (1.0-p)*0.55
	var d := _dir(b,a)
	var head := a+d*(5.0+10.0*p)*s
	_ellipse(c,head,(10.0+7.0*p)*s,(5.0+6.0*p)*s,_alpha(hue,f),1.8*s,-1.12,2.23,d.angle())
	for i in range(5):
		var v := d.rotated(lerpf(-1.05,1.05,float(i)/4.0))
		var at := head+v*(10.0+12.0*p)*s
		c.draw_line(at-v*(5.0+3.0*p)*s,at,_alpha(hue,f*0.64),1.2*s,true)

static func _ripples(c: Node2D,a: Vector2,p: float,s: float,col: Color,r: float) -> void:
	var f := 1.0-p
	for i in range(3):
		var rad := ((r-i*3.0)*p+4.0+i*3.0)*s
		_ellipse(c,a,rad,rad*0.35,_alpha(col,0.64*f),2.3*s,0.37*i,TAU-0.36)
	for i in range(8):
		var theta := TAU*float(i)/8.0
		var d := Vector2(cos(theta),sin(theta)*0.4)
		_diamond(c,a+d*r*p*s,d.normalized(),3.0*s,1.25*s,_alpha(WHITE,f*0.68))

static func _shadow(c: Node2D,a: Vector2,b: Vector2,t: float,p: float,s: float,out: bool) -> void:
	var f := 1.0-smoothstep(0.64,1.0,p)
	var open := maxf(0.1,sin(PI*p*0.89))
	var d := _dir(a,b) if out else Vector2(0.95,-0.28).normalized()
	var n := d.orthogonal()
	var length := (25.0+13.0*open)*s
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	var center := PackedVector2Array()
	for i in range(17):
		var u := float(i)/16.0
		var width := sin(PI*u)*open*s
		var at := a+d*lerpf(-length,length,u)+n*sin(float(i)*2.7)*3.7*s
		top.append(at-n*width*(8.0+4.0*sin(float(i)*4.0)))
		bottom.append(at+n*width*(6.0+3.0*cos(float(i)*5.0)))
		center.append(at)
	for i in range(16):
		_quad(c,center[i],top[i],top[i+1],center[i+1],_alpha(INK,0.94*f))
		_quad(c,center[i],bottom[i],bottom[i+1],center[i+1],_alpha(INK,0.94*f))
	_line(c,top,_alpha(PURPLE,0.30*f),7.0*s)
	_line(c,top,_alpha(PURPLE,0.95*f),2.1*s)
	_line(c,bottom,_alpha(PURPLE,0.69*f),1.6*s)
	for i in range(9):
		var q := fposmod(t*1.8+float(i)/9.0,1.0)
		var ht := (q if out else 1.0-q)*(37.0 if out else 29.0)*s
		var at := a+d*(sin(float(i)*7.9)*(10.0+q*20.0)*s)-Vector2(0.0,ht)
		_diamond(c,at,Vector2.UP,(2.0+5.0*q)*s,1.2*s,_alpha(PURPLE,f*sin(PI*q)*0.74))
	if out:
		_ellipse(c,a,s*(13.0+21.0*p),s*(3.0+5.0*p),_alpha(PURPLE,0.41*f),2.8*s,0.0,TAU,-0.10)

static func _rush(c: Node2D,history: PackedVector2Array,a: Vector2,b: Vector2,t: float,s: float,outer: Color,inner: Color,style: int) -> void:
	var pts := history.duplicate()
	if pts.size() < 2:
		pts = PackedVector2Array([a-_dir(a,b)*26.0*s,a])
	var strips := [-1,1] if style == 2 else [0]
	for side in strips:
		var ribbon := PackedVector2Array()
		var widths := PackedFloat32Array()
		var edge := PackedVector2Array()
		for i in range(pts.size()):
			var u := float(i)/float(pts.size()-1)
			var tangent := _dir(pts[maxi(i-1,0)],pts[mini(i+1,pts.size()-1)])
			var n := tangent.orthogonal()
			var spread := (4.0+13.0*pow(u,0.8)+sin(u*10.0+t*11.0+float(side))*2.6)*float(side)*s
			var current := pts[i]+n*spread
			ribbon.append(current)
			widths.append((0.15+(7.0 if style == 3 else 4.0)*pow(u,0.9))*s)
			edge.append(current+n*s*sin(u*8.0+t*18.0)*2.0)
			if i > 0 and i%2 == 0:
				var at := current+n*s*(7.0+u*4.0)*(-1.0 if i%4 == 0 else 1.0)
				_diamond(c,at,tangent,(4.0+u*7.0)*s,1.3*s,_alpha(inner,(0.62 if style==2 else 0.5)*u))
		_ribbon(c,ribbon,widths,_alpha(outer,0.54))
		_line(c,edge,_alpha(inner,0.81),2.1*s)
		if style == 2:
			_line(c,ribbon,_alpha(WHITE,0.83),1.0*s)

static func _slash(c: Node2D,a: Vector2,b: Vector2,p: float,s: float) -> void:
	var f := 1.0-p
	var d := _dir(b,a)
	var origin := a-Vector2(0.0,13.0*s)
	var sl := d.rotated(-0.71 if d.x >= 0.0 else 0.71)
	var n := sl.orthogonal()
	var line := PackedVector2Array()
	var widths := PackedFloat32Array()
	for i in range(24):
		var u := float(i)/23.0
		line.append(origin + sl*(u-0.56)*82.0*s + n*(pow(u-0.56,2.0)*65.0-5.0)*s)
		widths.append((0.1+sin(PI*u)*13.0)*f*s)
	_ribbon(c,line,widths,_alpha(INK,0.82*f))
	_line(c,line,_alpha(PURPLE,0.89*f),6.5*f*s)
	_line(c,line,_alpha(WHITE,0.94*f),1.8*f*s)
	for i in range(11):
		var v := sl.rotated(sin(i*3.7)*1.1)
		_diamond(c,origin+v*(10.0+i*2.1)*(p+0.2)*s,v,(5.0+i%3)*s,1.8*s,_alpha(PURPLE,f*0.83))

static func _feathers(c: Node2D,a: Vector2,b: Vector2,p: float,s: float,recoil: bool) -> void:
	var f := pow(1.0-p,0.78)
	var d := _dir(b,a)
	if recoil:
		d = -d
	var count := 7 if recoil else 13
	var spread := 0.88 if recoil else 1.36
	for i in range(count):
		var u := float(i)/float(count-1)
		var v := d.rotated(lerpf(-spread,spread,u))
		var distance := (8.0+p*(28.0+sin(float(i)*7.2)*15.0))*s
		var at := a+v*distance-Vector2(0.0,5.0*s)
		var l := (13.0+9.0*sin(PI*u))*s
		_stamp(c,FEATHER,at,l,v.angle()+sin(i*5.0)*0.48,0.96*f)
	if not recoil:
		_ellipse(c,a,(12.0+37.0*p)*s,(7.0+18.0*p)*s,_alpha(ICE,0.75*f),2.7*s,0.45,4.8,d.angle())
		c.draw_circle(a,9.0*(1.0-p)*s,_alpha(WHITE,0.78*f),true,-1.0,true)

static func _punch(c: Node2D,a: Vector2,b: Vector2,p: float,s: float) -> void:
	s *= 1.25
	var f := 1.0-p
	var d := _dir(b,a)
	var early := 1.0-smoothstep(0.13,0.62,p)
	var grow := 1.0-pow(f,3.4)
	var r := (13.0+93.0*grow)*s
	# Expanding pressure shell; a high-value flash lasts only briefly, not an entire screen fill.
	_stamp(c,PUNCH_FLASH,a,(126.0+176.0*grow)*s,0.0,0.71*pow(f,1.3))
	_blossom(c,a,r,24,d.angle()+0.12,0.65,_alpha(COAL,0.76*f))
	_blossom(c,a+d*r*0.08,r*0.84,18,d.angle()+p*0.7,0.55,_alpha(ORANGE,0.98*f))
	_blossom(c,a-d*r*0.045,r*0.61,20,d.angle()+0.13-p*0.8,0.54,_alpha(GOLD,0.93*f))
	_blossom(c,a,r*0.44,14,d.angle()-0.12,0.45,_alpha(WHITE,0.95*early))
	for i in range(5):
		var n := float(i)
		var q := d.angle()+n*TAU/5.0+(0.13*sin(n*4.1))
		var v := Vector2.from_angle(q)
		var lobe_time := clampf((p-n*0.035)/0.83,0.0,1.0)
		var flare := sin(PI*lobe_time)*pow(1.0-lobe_time,0.55)
		var center := a+v*(14.0+(53.0+n*3.0)*(1.0-pow(1.0-lobe_time,2.6)))*s
		_blossom(c,center,(12.0+22.0*lobe_time)*s,10,q,lobe_time*0.25+0.55,_alpha(ORANGE,0.93*flare))
		_blossom(c,center,(10.0+9.0*lobe_time)*s,8,q+0.2,0.51,_alpha(GOLD,0.89*flare))
		_diamond(c,center+v*18.0*s,v,(5.0+18.0*early)*s,(2.0+2.0*early)*s,_alpha(WHITE,0.79*flare))
	for i in range(3):
		var q := clampf((p-float(i)*0.09)/(1.0-float(i)*0.10),0.0,1.0)
		var ring := (22.0+118.0*(1.0-pow(1.0-q,2.5)))*s
		var fade := smoothstep(0.0,0.13,q)*pow(1.0-q,1.32)
		_ellipse(c,a,ring,ring*(0.51+0.06*i),_alpha(ORANGE,fade*0.61),5.2*s,d.angle()+1.43*i,4.80,d.angle()*0.34)
		_ellipse(c,a,ring*0.96,ring*(0.47+0.06*i),_alpha(WHITE if i==0 else GOLD,fade*0.82),2.1*s,d.angle()+1.43*i+0.2,3.35,d.angle()*0.34)
	for i in range(26):
		var q := (float(i)*TAU/26.0)+d.angle()+0.37*sin(float(i)*7.1)
		var v := Vector2.from_angle(q)
		var at := a+v*(19.0+(53.0+38.0*cos(float(i)*3.41))*grow)*s
		var span := (7.0+15.0*early+float(i%3)*3.1)*s
		_diamond(c,at,v,span,(1.5+i%3)*s,_alpha(WHITE if i%4==0 else GOLD if i%3==0 else ORANGE,pow(f,1.38)))
		if i%2 == 0:
			c.draw_line(at-v*(8.0+24.0*early)*s,at,_alpha(ORANGE,0.59*f),maxf(0.8,2.6*s),true)
	var nucleus := (10.0+26.0*grow)*s
	c.draw_circle(a,nucleus,_alpha(GOLD,pow(f,2.0)),true,-1,true)
	c.draw_circle(a,nucleus*0.68,_alpha(WHITE,early),true,-1,true)

static func _blossom(c: Node2D,a: Vector2,r: float,count: int,rot: float,jag: float,col: Color) -> void:
	if col.a < 0.018:
		return
	var next := a+Vector2.from_angle(rot)*r
	for i in range(count):
		var q := float(i+1)*TAU/float(count)
		var rad := r*(1.0-jag*float((i+1)%2))*(0.94+sin(float(i+1)*7.8)*0.06)
		var tip := a+Vector2.from_angle(rot+q)*rad
		_triangle(c,a,next,tip,col)
		next = tip

static func _gunk_wave(c: Node2D,a: Vector2,b: Vector2,t: float,s: float,fade: float = 1.0) -> void:
	if fade < 0.018 or a.distance_squared_to(b) < 2.0:
		return
	var d := _dir(a,b)
	var n := d.orthogonal()
	var body := PackedVector2Array()
	var w := PackedFloat32Array()
	var inner := PackedFloat32Array()
	var narrow := PackedFloat32Array()
	var steps := clampi(int(a.distance_to(b)/6.0),15,70)
	var power := smoothstep(1.0,53.0,a.distance_to(b))
	_stamp(c,GUNK_GLOW,a,(43.0+29.0*power)*s,d.angle(),0.70*fade)
	for i in range(steps+1):
		var u := float(i)/float(steps)
		var scale := lerpf(0.65,1.0,power)*s
		var flare := smoothstep(0.0,0.16,u)*(1.0-0.27*smoothstep(0.81,1.0,u))
		var turbulence := sin(u*19.0-t*13.0)*3.8+sin(u*39.0-t*23.0)*2.4
		body.append(a.lerp(b,u)+n*turbulence*flare*scale)
		var width := (4.0+flare*(29.0+5.1*sin(u*31.0-t*17.0)+3.7*sin(u*61.0-t*30.0)))*scale
		w.append(width)
		inner.append(width*0.69)
		narrow.append(width*0.33)
	_ribbon(c,body,w,_alpha(Color("#392444"),0.84*fade))
	_ribbon(c,body,inner,_alpha(MIRE,0.81*fade))
	_ribbon(c,body,narrow,_alpha(Color("#967154"),0.45*fade))
	# Counter-flowing turbulence is a continuous wave front rather than a string of shots.
	for lane in range(5):
		var streak := PackedVector2Array()
		var side := float(lane-2)*0.51
		for i in range(body.size()):
			var u := float(i)/float(steps)
			var ripple := sin(u*47.0-t*(19.0+float(lane))+lane*1.8)*0.17+sin(u*19.0-t*9.0+lane)*0.073
			streak.append(body[i]+n*w[i]*(side+ripple*sin(PI*u)))
		var edge := lane==0 or lane==4
		var tint := PURPLE if edge else (ACID if lane%2 else GOLD)
		_line(c,streak,_alpha(tint,(0.18 if edge else 0.055)*fade),(6.5 if edge else 4.0)*s)
		_line(c,streak,_alpha(tint,(0.93 if edge else 0.39)*fade),(2.4 if edge else 1.7)*s)
	for lane in range(4):
		var curl := PackedVector2Array()
		var extent := float(lane)
		for i in range(19):
			var v := lerpf(-1.0,1.0,float(i)/18.0)
			var wave := sin(v*5.0+t*11.0+lane)*2.5
			var cross := (0.6+0.4*power)*(24.0+extent*6.7)
			curl.append(b-d*((1-v*v)*(10.0+3.0*extent)+extent*11.0)*s+n*(v*cross+wave)*s)
		_line(c,curl,_alpha(ACID,0.18*fade),7.0*s)
		_line(c,curl,_alpha(ACID,(0.91-extent*0.12)*fade),2.9*s)
	var scraps := clampi(int(a.distance_to(b)/13.0),12,31)
	for i in range(scraps):
		var ratio := float(i)/float(scraps)
		var u := fposmod(ratio+t*(1.48+float(i%3)*0.09),1.0)
		var k := clampi(int(u*float(steps)),0,steps)
		var flow := sin(float(i)*7.31+t*8.7+u*7.0)*0.80
		var at := body[k]+n*w[k]*flow
		var opacity := fade*smoothstep(0.0,0.12,u)*(1.0-0.52*smoothstep(0.91,1.0,u))
		var angular := t*(4.0+float(i%4))*(-1.0 if i%2==0 else 1.0)+float(i)
		_stamp(c,TRASH[i%3],at,s*(16.0+8.5*pow(sin(float(i)*6.31),2.0)+6.0*u),angular,opacity*0.98)
		_diamond(c,at-d*14.0*s,d,(3.0+float(i%4)*2.0)*s,1.2*s,_alpha(ACID,opacity*0.67))
	# Grit and fibers moving inside rather than falling out of a detached projectile.
	for i in range(18):
		var u := fposmod(float(i)*0.059+t*2.61,1.0)
		var k := clampi(int(u*float(steps)),0,steps)
		var point := body[k]+n*w[k]*(sin(float(i)*12.13+t*14.0)*0.73)
		c.draw_line(point-d*(7.0+float(i%4)*2.7)*s,point,_alpha(GOLD,0.49*fade*sin(PI*u)),maxf(0.8,1.3*s),true)

static func _trash(c: Node2D,a: Vector2,s: float,angle: float,style: int) -> void:
	_stamp(c,TRASH[style%3],a,19.0*s,angle,0.97)

static func _gunk_hit(c: Node2D,a: Vector2,b: Vector2,p: float,s: float) -> void:
	var f := 1.0-p
	var d := _dir(b,a)
	for i in range(16):
		var v := d.rotated(lerpf(-1.65,1.65,float(i)/15.0))
		var at := a+v*(6.0+p*(26.0+10.0*sin(i*13.0)))*s-Vector2(0.0,sin(PI*p)*(5.0+float(i%5)*3.0)*s)
		if i%3 == 0 and p<0.84:
			_trash(c,at,(0.8+float(i%4)*0.15)*s*f,i+p*9.0,i)
		else:
			_diamond(c,at,v,(3.0+4.0*f)*s,(1.2+i%4)*s,_alpha(MIRE if i%3==1 else ACID,0.81*f))
	_ellipse(c,a,(9.0+43.0*p)*s,(4.0+19.0*p)*s,_alpha(MIRE,0.72*f),3.8*s,0.36,4.8)
	if p < 0.34:
		c.draw_circle(a,12.0*(1.0-p)*s,_alpha(ACID,0.48*f),true,-1,true)

static func _poison(c: Node2D,a: Vector2,p: float,s: float) -> void:
	var fade := 1.0-p
	for i in range(8):
		var u := fposmod(float(i)/8.0+p,1.0)
		var rise := (7.0+29.0*u)*s
		var at := a+Vector2(sin(float(i)*6.1+p*7.0)*(9.0+u*12.0)*s,-rise)
		var r := (2.0+i%3)*s*(0.72+0.28*u)
		c.draw_circle(at,r,_alpha(MIRE,0.51*fade),true,-1,true)
		c.draw_arc(at,r,2.0,6.2,11,_alpha(ACID,0.79*fade),maxf(0.7,1.1*s),true)

static func _magma_flight(c: Node2D,a: Vector2,b: Vector2,t: float,s: float) -> void:
	if a.distance_squared_to(b)<1.0:
		return
	var dir := _dir(a,b)
	var n := dir.orthogonal()
	var back := b-dir*minf(174.0*s,a.distance_to(b))
	var r := b.distance_to(back)
	_stamp(c,MOLTEN_FLASH,b,(64.0+minf(53.0,r/s))*s,dir.angle(),0.92)
	for j in range(2):
		var track := PackedVector2Array()
		var widths := PackedFloat32Array()
		for i in range(34):
			var u := float(i)/33.0
			var phase := u*TAU*1.65-t*19.0+j*PI
			var wave := sin(phase)
			var heat := smoothstep(0.0,0.34,u)
			track.append(back.lerp(b,u)+n*wave*(7.0+sin(PI*u)*23.0)*s)
			widths.append((0.5+heat*(6.0+6.5*sin(PI*u)))*s)
		_ribbon(c,track,widths,_alpha(ORANGE,0.39))
		_line(c,track,_alpha(GOLD,0.71),3.4*s)
	for j in range(2):
		for i in range(13):
			var u := fposmod(float(i)/13.0+t*2.0,1.0)
			var phase := u*TAU*1.65-t*19.0+j*PI
			var cross := (7.0+sin(PI*u)*23.0)*s
			var at := back.lerp(b,u)+n*sin(phase)*cross
			var angle := dir.angle()-PI*0.5+0.58*cos(phase)
			var f := smoothstep(0.0,0.2,u)*(1.0-0.55*smoothstep(0.84,1.0,u))
			_stamp(c,FLAMES[(i+j)%3],at,(25.0+42.0*u)*s,angle,0.94*f)
			if i%2==0:
				_diamond(c,at-dir*13.0*s,dir,8.0*s,2.0*s,_alpha(GOLD,f*0.83))
	_diamond(c,b,dir,19.0*s,12.5*s,_alpha(ORANGE,0.96))
	_diamond(c,b,dir,12.0*s,7.5*s,_alpha(GOLD,0.94))
	_diamond(c,b,dir,8.0*s,4.2*s,WHITE)

static func _eruption(c: Node2D,a: Vector2,p: float,s: float) -> void:
	var f := 1.0-p
	var grow := 1.0-pow(f,2.3)
	var hot := 1.0-smoothstep(0.13,0.50,p)
	_stamp(c,MOLTEN_FLASH,a,(112.0+93.0*grow)*s,0.0,0.98*f)
	_blossom(c,a,(15.0+60.0*grow)*s,22,p,0.50,_alpha(ORANGE,0.81*f))
	_blossom(c,a,(10.0+41.0*grow)*s,18,-p,0.56,_alpha(GOLD,0.90*f))
	_blossom(c,a,(6.0+30.0*grow)*s,15,p+0.2,0.49,_alpha(WHITE,0.92*hot))
	_ripples(c,a+Vector2(0.0,16.0*s),p,s,ORANGE,95.0)
	for i in range(21):
		var q := TAU*float(i)/21.0
		var d := Vector2(cos(q),sin(q)*0.66)
		var at := a+d*(10.0+grow*(48.0+20.0*sin(i*6.6)))*s-Vector2(0.0,p*(15.0+i%5*4.0)*s)
		var angle := d.angle()+PI*0.5
		_stamp(c,FLAMES[i%3],at,(29.0+float(i%5)*7.0)*s,angle,0.91*f)
		_diamond(c,at,d.normalized(),(4.0+8.0*f)*s,(1.4+i%4)*s,_alpha(GOLD if i%4==0 else ORANGE,0.94*f))
	if p<0.24:
		c.draw_circle(a,(10.0+9.0*grow)*s,_alpha(WHITE,0.77*hot),true,-1,true)

static func _vortex(c: Node2D,a: Vector2,t: float,p: float,s: float,tick: bool) -> void:
	s *= 1.20
	var pulse := 1.0-p if tick else 0.0
	var onset := smoothstep(0.0,0.28,t) if not tick else 1.0
	var surge := onset*(1.0-smoothstep(0.58,1.90,t)) if not tick else 0.0
	var fade := 1.0-smoothstep(0.89,1.0,p) if not tick else pulse
	var height := (110.0+62.0*surge+18.0*pulse)*s
	var radius := (36.0+21.0*surge+10.0*pulse)*s
	var base := a+Vector2(0.0,6.0*s)
	var top := base-Vector2(0.0,height*0.46)
	_stamp(c,MOLTEN_FLASH,top,(97.0+77.0*surge)*s,0.0,(0.55+0.27*pulse)*onset*fade)
	_ellipse(c,base,radius*0.96,radius*0.32,_alpha(ORANGE,0.47*fade*onset),7.8*s,t,5.8)
	var turns := 1.35+0.41*surge
	# Back and front passes give flames depth. Larger tongues rise around the
	# silhouette with a breathing core, rather than drawing wireframe rings.
	for front in range(2):
		for strand in range(2):
			for i in range(22):
				var u := float(i)/21.0
				var q := u*TAU*turns+t*6.8+strand*PI
				var depth := sin(q)
				if (depth>0.0) != (front==1):
					continue
				var tangent := cos(q)
				var flicker := 0.85+0.26*sin(t*19.0+float(i)*6.2+strand*2.6)+0.08*sin(t*31.0+i*2.1)
				var flare := pow(u,0.64)
				var radial := radius*(0.56+0.61*flare+0.12*sin(u*9.5+t*3.7+strand))*(0.82+0.18*flicker)
				var center := base+Vector2(tangent*radial,-u*height+depth*radial*0.32)
				var width := (34.0+20.0*sin(u*PI*0.75)+27.0*surge+12.0*pulse)*s*flicker
				var angle := 0.55*tangent+0.30*sin(t*9.0+i*3.15)
				var alpha := (0.55 if front==0 else 0.86)*fade*onset*(0.62+0.38*flicker)*(1.0-0.20*smoothstep(0.84,1.0,u))
				_stamp(c,FLAMES[(i+strand)%3],center,width,angle,alpha)
				if i%3==0:
					_stamp(c,MOLTEN_FLASH,center,width*1.2,angle,alpha*0.29)
	# Flecks drift up and across the actual position of the still-bound target.
	for i in range(17):
		var u := fposmod(t*(0.52+0.036*float(i%5))+float(i)/17.0,1.0)
		var q := i*2.17+t*6.2
		var x := cos(q)*(radius*(0.71+u*0.64))
		var at := base+Vector2(x,-u*height*1.25+sin(q)*radius*0.33)
		var strength := sin(PI*u)*fade*onset
		_diamond(c,at,Vector2(sin(q)*0.42,-1.0).normalized(),(4.0+float(i%4)*1.4)*s,1.6*s,_alpha(GOLD,strength*0.86))
	if tick:
		_ripples(c,base,p,s,GOLD,58.0)

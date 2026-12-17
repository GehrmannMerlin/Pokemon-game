extends RefCounted
## Screen-space effects only. Phases are emitted by gameplay hooks.
const IVORY := Color("#fff6e7")
const CREAM := Color("#f3deba")
const MIST := Color("#c4e5e9")
const BRASS := Color("#d58d3f")
const GOLD := Color("#ffc44f")
const WHITE := Color("#fffdee")
const INDIGO := Color("#363269")
const NAVY := Color("#25476f")
const BLUE := Color("#529cfb")
const ICE := Color("#b6eeff")
const AQUA := Color("#59d3df")
const PEARL := Color("#f2f4fe")

const CONCH := preload("res://assets/art/vfx/four_attacks/conch_blade.png")
const FEATHER := preload("res://assets/art/vfx/four_attacks/gold_indigo_feather.png")
const AIR_GLOW := preload("res://assets/art/vfx/four_attacks/air_glow.png")
const STORM_GLOW := preload("res://assets/art/vfx/four_attacks/storm_glow.png")

static func draw_fx(c:Node2D,id:int,phase:StringName,a:Vector2,b:Vector2,age:float,p:float,s:float,trail:PackedVector2Array=PackedVector2Array(),params:Dictionary={}) -> void:
	p = clampf(p,0.0,1.0)
	s = clampf(s,0.18,3.7)
	match id:
		304:
			if phase == &"flight":
				_voice(c,a,b,age,s,float(params.get("half_width",86.0)),params.get("axis",Vector2.ZERO))
			elif phase == &"ground":
				_airfloor(c,a,b,age,s)
			elif phase == &"hit":
				_airy_hit(c,a,b,p,s,false)
			elif phase == &"immune":
				_airy_hit(c,a,b,p,s,true)
		534:
			if phase == &"charge":
				_shell_charge(c,a,b,age,p,s)
			elif phase == &"trail":
				_shell_trail(c,a,b,age,p,s,trail)
			elif phase in [&"hit",&"whiff"]:
				_shell_slice(c,a,b,p,s,phase==&"hit")
			elif phase == &"defense":
				_shell_crack(c,a,p,s)
		143:
			if phase in [&"charge",&"ready"]:
				_sky_charge(c,a,b,age,1.0 if phase==&"ready" else p,s)
			elif phase == &"trail":
				_sky_wake(c,a,b,age,p,s,trail,bool(params.get("rig_active",true)))
			elif phase == &"hit":
				_sky_impact(c,a,b,p,s,bool(params.get("critical",false)))
			elif phase == &"flinch":
				_sky_star(c,a,p,s)
			elif phase in [&"whiff",&"interrupt"]:
				_sky_whiff(c,a,b,p,s)
		528:
			if phase == &"charge":
				_charge_electric(c,a,b,age,p,s)
			elif phase == &"trail":
				_thunder_trail(c,a,b,age,p,s,trail,params.get("ground_trail",PackedVector2Array()))
			elif phase == &"hit":
				_electric_crash(c,a,b,age,p,s,false)
			elif phase == &"recoil":
				_electric_crash(c,a,b,age,p,s,true)
			elif phase == &"whiff":
				_sky_whiff(c,a,b,p,s)

static func _tint(k:Color,f:float) -> Color:
	return Color(k.r,k.g,k.b,clampf(f,0.0,1.0))

static func _dir(a:Vector2,b:Vector2) -> Vector2:
	return a.direction_to(b) if a.distance_squared_to(b)>0.01 else Vector2.RIGHT

static func _line(c:Node2D,pts:PackedVector2Array,k:Color,w:float) -> void:
	if k.a>0.012 and pts.size()>1:
		c.draw_polyline(pts,k,maxf(0.65,w),true)

static func _triangle(c:Node2D,a:Vector2,b:Vector2,d:Vector2,k:Color) -> void:
	if k.a>0.011 and absf((b-a).cross(d-a))>0.013:
		c.draw_primitive(PackedVector2Array([a,b,d]),PackedColorArray([k,k,k]),PackedVector2Array())

static func _ellipse(c:Node2D,a:Vector2,r:Vector2,q:float,span:float,heading:float,k:Color,w:float) -> void:
	var pts := PackedVector2Array()
	for i in range(29):
		var t := q+span*float(i)/28.0
		pts.append(a+Vector2(cos(t)*r.x,sin(t)*r.y).rotated(heading))
	_line(c,pts,k,w)

static func _diamond(c:Node2D,a:Vector2,d:Vector2,l:float,w:float,k:Color) -> void:
	var n := d.orthogonal()
	_triangle(c,a+d*l,a+n*w,a-d*l*0.59,k)
	_triangle(c,a+d*l,a-d*l*0.59,a-n*w,k)

static func _band(c:Node2D,pts:PackedVector2Array,widths:PackedFloat32Array,k:Color) -> void:
	if pts.size()<2 or k.a<0.014:
		return
	var last1 := Vector2.ZERO
	var last2 := Vector2.ZERO
	for i in range(pts.size()):
		var n := _dir(pts[maxi(0,i-1)],pts[mini(i+1,pts.size()-1)]).orthogonal()
		var v1 := pts[i]+n*widths[i]
		var v2 := pts[i]-n*widths[i]
		if i>0:
			_triangle(c,last1,v1,v2,k)
			_triangle(c,last1,v2,last2,k)
		last1=v1
		last2=v2

static func _stamp(c:Node2D,tex:Texture2D,a:Vector2,span:float,q:float,k:Color) -> void:
	if k.a<0.012 or span<0.25:
		return
	c.draw_set_transform(a,q)
	c.draw_texture_rect(tex,Rect2(-Vector2.ONE*span*0.5,Vector2.ONE*span),false,k)
	c.draw_set_transform(Vector2.ZERO)

static func _airwall(c:Node2D,z:Vector2,d:Vector2,r:float,depth:float,alpha:float,s:float) -> void:
	var n := d.orthogonal()
	var crease := PackedVector2Array()
	var widths := PackedFloat32Array()
	for i in range(33):
		var u := lerpf(-1.0,1.0,float(i)/32.0)
		crease.append(z+n*r*u+d*depth*(1.0-u*u)+Vector2(0.0,-r*0.09*(1.0-u*u)))
		widths.append((0.40+pow(maxf(0.0,1.0-u*u),0.48)*7.5)*s)
	_band(c,crease,widths,_tint(CREAM,alpha*0.25))
	_line(c,crease,_tint(MIST,alpha*0.19),10.5*s)
	_line(c,crease,_tint(IVORY,alpha*0.98),(3.6 if alpha>0.77 else 2.7)*s)
	var lip := PackedVector2Array()
	for i in range(2,31):
		var u := lerpf(-1.0,1.0,float(i)/32.0)
		lip.append(crease[i]-d*(4.0+3.1*(1.0-u*u))*s)
	_line(c,lip,_tint(IVORY,alpha*0.59),1.4*s)

static func _voice(c:Node2D,a:Vector2,b:Vector2,t:float,s:float,half_width:float,axis:Vector2) -> void:
	var dist := a.distance_to(b)
	if dist<1.0:
		return
	var d := _dir(a,b)
	var widen := smoothstep(3.0,86.0,dist)
	var mouth := a-d*5.0*s
	_stamp(c,AIR_GLOW,mouth,(23.0+26.0*widen)*s,0.0,_tint(IVORY,0.72))
	var n := d.orthogonal()
	# Discrete broad compression fronts with alternating gaps and scaled echoes.
	for k in range(3):
		var u := 1.0-float(k)*0.295
		u -= fposmod(t*1.51,0.105) * (0.0 if k==0 else 0.66)
		var heading := d
		if axis.length_squared()>0.01:
			var ease := pow(u,1.75)
			var blended := d.lerp(axis.normalized(),ease)
			heading = blended.normalized() if blended.length_squared()>0.01 else axis.normalized()
		var depth := (3.0+14.0*u)*s*widen
		var radius := maxf(7.0,clampf(half_width,15.0,97.0)*pow(u,1.07))*s
		var alpha := (0.98 if k==0 else (0.35+u*0.46))
		_airwall(c,a.lerp(b,u)-heading*depth,heading,radius,depth,alpha,s)
		if k%2==0:
			for side: float in [-1.0,1.0]:
				var pos := a.lerp(b,u)+heading.orthogonal()*side*radius
				_diamond(c,pos,heading,(9.0+13.0*u)*s,1.3*s,_tint(MIST,alpha*0.65))
	for i in range(22):
		var u := fposmod(t*(0.94+0.22*(i%4))+float(i)/22.0,1.0)
		var slit := n*sin(i*11.0+t*4.0)
		var pos := a.lerp(b,u)+slit*(5.0+half_width*u)*s
		_diamond(c,pos,d,(3.0+14.0*u)*s,(0.8+float(i%3)*0.5)*s,_tint(IVORY,0.68*sin(PI*u)))

static func _airfloor(c:Node2D,a:Vector2,b:Vector2,t:float,s:float) -> void:
	var d := _dir(a,b)
	var dist := a.distance_to(b)
	for i in range(3):
		var u := maxf(0.0,1.0-float(i)*0.23)
		var r := (14.0+55.0*u*smoothstep(8.0,85.0,dist))*s
		_ellipse(c,a.lerp(b,u),Vector2(r,r*0.32),-1.24+i*0.18,4.6,d.angle()*0.26,
			_tint(IVORY,(0.46-0.07*i)*(0.81+0.19*sin(11.0*t+i))),2.6*s)

static func _airy_hit(c:Node2D,a:Vector2,b:Vector2,p:float,s:float,immune:bool) -> void:
	var f := 1.0-p
	var d := _dir(b,a)
	var n := d.orthogonal()
	var r := (13.0+(67.0 if immune else 100.0)*(1.0-f*f))*s
	if immune:
		# Wavefront splits around the resistant listener, without a flash or hit star.
		for side: float in [-1.0,1.0]:
			_ellipse(c,a+n*side*r*0.39,Vector2(r*0.60,r*0.25),-0.94,2.68,d.angle()+side*0.55,_tint(MIST,0.66*f),2.4*s)
		return
	_stamp(c,AIR_GLOW,a,r*1.81,0.0,_tint(IVORY,f*0.60))
	for i in range(3):
		var k := float(i)
		var radius := r*(0.64+0.15*k)
		_airwall(c,a+d*k*7.0*s,d,radius,(4.0+5.5*p)*s,0.84*f*(1.0-0.15*k),s)
	_airfloor(c,a-d*18.0*s,a+d*18.0*s,p*0.68,s*(0.54+0.64*p))
	for i in range(14):
		var v := d.rotated(lerpf(-1.62,1.62,float(i)/13.0))
		var at := a+v*(10.0+65.0*p)*s
		_diamond(c,at,v,(6.0+14.0*f)*s,1.6*s,_tint(IVORY,0.79*f))

static func _shell_charge(c:Node2D,a:Vector2,b:Vector2,t:float,p:float,s:float) -> void:
	var d := _dir(a,b)
	var hand := a+d*(10.0+p*7.0)*s
	_stamp(c,CONCH,hand,(37.0+29.0*p)*s,d.angle()-0.43,_tint(WHITE,0.65+0.35*p))
	for i in range(7):
		var u := fposmod(t*1.98+float(i)/7.0,1.0)
		var v := d.rotated(0.74*sin(i*3.8))
		var at := hand-v*(30.0-21.0*u)*s
		_diamond(c,at,v,(4.0+4.0*u)*s,1.7*s,_tint(ICE,0.79*sin(PI*u)))

static func _shell_trail(c:Node2D,a:Vector2,b:Vector2,t:float,p:float,s:float,history:PackedVector2Array) -> void:
	var pts := history
	var d := _dir(a,b)
	if pts.size()<2:
		pts = PackedVector2Array([a-d*40.0*s,a])
	for side: float in [-1.0,1.0]:
		var stream := PackedVector2Array()
		var core := PackedVector2Array()
		var widths := PackedFloat32Array()
		for i in range(pts.size()):
			var u := float(i)/float(pts.size()-1)
			var v := _dir(pts[maxi(0,i-1)],pts[mini(i+1,pts.size()-1)])
			var n := v.orthogonal()
			var at := pts[i]+n*side*(5.0+14.0*u+2.6*sin(t*19.0+u*11.0+side))*s
			stream.append(at)
			core.append(at+n*side*2.1*s)
			widths.append((0.30+(4.0+3.8*u)*pow(u,0.74))*s)
			if i%3==0:
				var drop := at+n*side*(5.0+8.0*u)*s
				_diamond(c,drop,v,6.7*s,1.9*s,_tint(ICE,0.63*u))
		_band(c,stream,widths,_tint(NAVY,0.59))
		_line(c,stream,_tint(AQUA,0.73),3.1*s)
		_line(c,core,_tint(ICE,0.91),1.14*s)
	if p<0.86:
		var blade := a+d*15.0*s
		_stamp(c,CONCH,blade,65.0*s,d.angle()+0.19*sin(t*16.0),_tint(WHITE,0.99-smoothstep(0.63,0.88,p)))
		_stamp(c,AIR_GLOW,blade,25.0*s,0.0,_tint(ICE,0.74*(1.0-p)))

static func _shell_slice(c:Node2D,a:Vector2,b:Vector2,p:float,s:float,confirmed:bool) -> void:
	var d := _dir(b,a)
	var base := a if confirmed else a-d*8.0*s
	var f := 1.0-p
	var bend := d.rotated(-0.70 if d.x>=0.0 else 0.70)
	var n := bend.orthogonal()
	var blade := PackedVector2Array()
	var widths := PackedFloat32Array()
	var reach := 1.0-pow(f,3.8)
	var span := (44.0+62.0*reach)*s*(1.0 if confirmed else 0.58)
	for i in range(37):
		var u := float(i)/36.0
		var corner := (u-0.42)*span
		var roll := (sin(PI*u)*(-11.0-11.0*reach)+8.0*pow(u,2.0))*s
		blade.append(base+bend*corner+n*roll)
		widths.append((0.2+11.5*pow(sin(PI*u),0.67))*s*f)
	var alpha := (1.0 if confirmed else 0.47)*f
	_band(c,blade,widths,_tint(NAVY,0.68*alpha))
	_line(c,blade,_tint(AQUA,0.89*alpha),7.5*s*f)
	_line(c,blade,_tint(PEARL,0.97*alpha),2.8*s*f)
	if not confirmed:
		return
	_stamp(c,AIR_GLOW,a,(32.0+28.0*reach)*s,0.0,_tint(ICE,0.65*f))
	for i in range(15):
		var u := float(i)/14.0
		var v := bend.rotated(lerpf(-1.31,1.31,u))
		var at := a+v*(13.0+57.0*p)*s-Vector2(0.0,sin(PI*p)*13.0*s)
		_diamond(c,at,v,(3.0+9.0*f)*s,1.6*s,_tint(ICE,0.84*f*sin(PI*u)))
		if i%3==0:
			_ellipse(c,at,Vector2(3.8,2.5)*s,-1.4,3.2,v.angle(),_tint(AQUA,0.71*f),1.15*s)

static func _shell_crack(c:Node2D,a:Vector2,p:float,s:float) -> void:
	var f := 1.0-p
	for side: float in [-1.0,1.0]:
		var center := a+Vector2(side*(11.0+31.0*p)*s,-(12.0+11.0*p)*s)
		_stamp(c,CONCH,center,(20.0+14.0*f)*s,side*(1.4+1.1*p),_tint(PEARL,0.72*f))
		var tips := PackedVector2Array([center+Vector2(1.0,-10.0)*s,center+Vector2(-4.0,-3.0)*s,center+Vector2(1.0,1.0)*s,center+Vector2(-3.0,10.0)*s])
		_line(c,tips,_tint(WHITE,0.90*f),2.0*s)
	_ellipse(c,a,Vector2(23.0+26.0*p,9.0+7.0*p)*s,-0.64,3.91,-0.08,_tint(PEARL,0.78*f),2.1*s)

static func _sky_charge(c:Node2D,a:Vector2,b:Vector2,t:float,p:float,s:float) -> void:
	var d := _dir(a,b)
	var grow := 0.34+0.66*smoothstep(0.06,0.85,p)
	var yaw := d.angle()*0.22
	var focus := a+Vector2(0.0,-7.0*grow*s)
	_stamp(c,AIR_GLOW,focus,(35.0+65.0*grow)*s,0.0,_tint(GOLD,0.62*grow))
	for side: float in [-1.0,1.0]:
		var wing := PackedVector2Array()
		var high := PackedFloat32Array()
		for i in range(17):
			var u := float(i)/16.0
			var at := focus+Vector2(side*(7.0+90.0*u)*grow,-(10.0+38.0*sin(PI*u*0.74)+19.0*u)*grow).rotated(yaw)*s
			wing.append(at)
			high.append((0.2+17.0*pow(sin(PI*u),0.71))*grow*s)
		_band(c,wing,high,_tint(INDIGO,0.43*grow))
		_line(c,wing,_tint(GOLD,0.82*grow),3.9*s)
		for i in range(9):
			var u := float(i)/8.0
			var k := clampi(i*2,0,16)
			var at := wing[k]+Vector2(side*3.0,5.0+8.0*u).rotated(yaw)*s
			_stamp(c,FEATHER,at,(18.0+16.0*u)*grow*s,yaw+side*(-0.38-0.56*u),_tint(WHITE,0.58*grow*(0.73+0.27*sin(t*21.0+i))))
	_ellipse(c,a,Vector2(24.0+34.0*grow,12.0+8.0*grow)*s,-1.07+t*2.0,4.8,yaw,_tint(GOLD,0.52*grow),2.5*s)

static func _sky_wake(c:Node2D,a:Vector2,b:Vector2,t:float,p:float,s:float,history:PackedVector2Array,rig_active:bool) -> void:
	var d := _dir(a,b)
	var pts := history
	if pts.size()<2:
		pts = PackedVector2Array([a-d*43.0*s,a])
	for side: float in [-1.0,1.0]:
		var stream := PackedVector2Array()
		for i in range(pts.size()):
			var u := float(i)/float(pts.size()-1)
			var v := _dir(pts[maxi(0,i-1)],pts[mini(i+1,pts.size()-1)])
			var spread := side*(7.0+29.0*pow(u,0.89))*s
			var at := pts[i]+v.orthogonal()*spread
			stream.append(at)
			if i%2==0:
				var drift := 0.70*sin(t*15.0+i*1.4)
				_stamp(c,FEATHER,at-v*14.0*s,(12.0+18.0*u)*s,v.angle()+side*2.1+drift,_tint(WHITE,0.83*pow(u,0.84)))
		_line(c,stream,_tint(INDIGO,0.42),8.7*s)
		_line(c,stream,_tint(GOLD,0.67),3.8*s)
	if not rig_active:
		# Standalone preview / fallback; the normal battle uses its visible Phoenix rig.
		_sky_charge(c,a,b,t,0.72,s*0.56)

static func _sky_impact(c:Node2D,a:Vector2,b:Vector2,p:float,s:float,critical:bool) -> void:
	var d := _dir(b,a)
	var n := d.orthogonal()
	var f := 1.0-p
	var bloom := 1.0-pow(f,2.8)
	var span := (16.0+111.0*bloom)*s
	_stamp(c,AIR_GLOW,a,(66.0+93.0*bloom)*s,0.0,_tint(GOLD,0.96*f))
	for side: float in [-1.0,1.0]:
		var wing := PackedVector2Array()
		var under := PackedFloat32Array()
		var whisk := PackedVector2Array()
		for i in range(24):
			var u := float(i)/23.0
			var at := a+n*side*span*u+d*span*(sin(PI*u)*0.43+u*0.26)-Vector2(0.0,u*span*0.30)
			wing.append(at)
			under.append((0.33+16.0*u+3.0*sin(PI*u))*s*f)
			whisk.append(at+Vector2(0.0,5.1*s))
		_band(c,whisk,under,_tint(INDIGO,0.69*f))
		_line(c,wing,_tint(GOLD,0.97*f),6.6*f*s)
		_line(c,wing,_tint(WHITE,0.96*f),2.8*s)
		for i in range(11):
			var u := float(i)/10.0
			var k := clampi(int(u*23.0),0,23)
			var at := wing[k]+n*side*(6.0+19.0*bloom)*sin(PI*u)*s
			_stamp(c,FEATHER,at,(13.0+33.0*sin(PI*u))*s,d.angle()+side*(1.23+0.48*u),_tint(WHITE,0.93*f))
	_ellipse(c,a,Vector2(span*0.88,span*0.36),-0.74,5.73,d.angle(),_tint(GOLD,0.70*f),4.2*s)
	_ellipse(c,a,Vector2(span*0.76,span*0.30),1.3,4.62,d.angle(),_tint(IVORY,0.79*f),2.0*s)
	c.draw_circle(a,(9.0+14.0*bloom)*s,_tint(WHITE,f*f*0.91),true,-1.0,true)
	if critical:
		var flash := 1.0-smoothstep(0.12,0.60,p)
		var tip := a-Vector2(0.0,8.0*s)
		_diamond(c,tip,d.rotated(0.37),(17.0+40.0*bloom)*s,4.4*s,_tint(WHITE,0.93*flash))
		_diamond(c,tip,d.rotated(PI*0.5+0.37),(15.0+31.0*bloom)*s,4.4*s,_tint(WHITE,0.93*flash))


static func _sky_star(c:Node2D,a:Vector2,p:float,s:float) -> void:
	var f := 1.0-p
	var center := a-Vector2(0.0,(12.0+16.0*p)*s)
	for i in range(6):
		var q := float(i)*TAU/6.0+p*3.7
		var d := Vector2.from_angle(q)
		var at := center+Vector2(d.x,d.y*0.48)*(12.0+24.0*p)*s
		_diamond(c,at,d,5.5*s,3.0*s,_tint(GOLD,0.89*f))
		_diamond(c,at,d.orthogonal(),3.8*s,1.3*s,_tint(WHITE,0.79*f))

static func _sky_whiff(c:Node2D,a:Vector2,b:Vector2,p:float,s:float) -> void:
	var d := _dir(b,a)
	_ellipse(c,a+d*p*22.0*s,Vector2(16.0+26.0*p,8.0+6.0*p)*s,-0.84,2.24,d.angle(),_tint(MIST,0.52*(1.0-p)),2.2*s)

static func _lightning(c:Node2D,a:Vector2,b:Vector2,t:float,seed:float,s:float,k:Color,alpha:float,branched:bool) -> void:
	var d := _dir(a,b)
	var n := d.orthogonal()
	var length := a.distance_to(b)
	if length<0.5 or alpha<0.015:
		return
	var bolt := PackedVector2Array()
	for i in range(8):
		var u := float(i)/7.0
		var snap := floorf(t*34.0)
		var jitter := sin(seed*4.4+i*12.7+snap*7.2)*(3.0+0.20*length/s)*sin(PI*u)*s
		var at := a.lerp(b,u)+n*jitter
		bolt.append(at)
		if branched and (i==2 or i==4):
			var side := 1.0 if i==2 else -1.0
			var rise := 5.0+7.0*(0.5+0.5*sin(seed*15.0+snap))
			var branch := PackedVector2Array([at,at+d*4.0*s+n*side*rise*s,at+d*11.0*s+n*side*rise*1.48*s])
			_line(c,branch,_tint(k,0.76*alpha),2.1*s)
			_line(c,branch,_tint(WHITE,0.44*alpha),0.82*s)
	_line(c,bolt,_tint(k,0.24*alpha),10.5*s)
	_line(c,bolt,_tint(k,0.93*alpha),3.75*s)
	_line(c,bolt,_tint(WHITE,0.97*alpha),1.43*s)

static func _charge_electric(c:Node2D,a:Vector2,b:Vector2,t:float,p:float,s:float) -> void:
	var d := _dir(a,b)
	var grow := 0.35+0.65*smoothstep(0.06,0.81,p)
	var radius := (26.0+14.0*grow)*s
	_stamp(c,STORM_GLOW,a,(44.0+31.0*grow)*s,0.0,_tint(ICE,0.39*grow))
	for i in range(6):
		var q := d.angle()+float(i)*TAU/6.0 + t*3.6
		var v := Vector2.from_angle(q)
		var w := Vector2.from_angle(q+0.73)
		var start := a+Vector2(v.x,v.y*0.73)*radius*0.88
		var end := a+Vector2(w.x,w.y*0.81)*radius*(0.91+0.23*sin(t*29.0+i))
		_lightning(c,start,end,t,i,s,BLUE,0.91*grow,true)

static func _thunder_trail(c:Node2D,a:Vector2,b:Vector2,t:float,p:float,s:float,history:PackedVector2Array,ground_history:PackedVector2Array) -> void:
	var d := _dir(a,b)
	var points := history
	if points.size()<2:
		points=PackedVector2Array([a-d*48.0*s,a])
	for i in range(1,points.size(),2):
		var u := float(i)/float(points.size()-1)
		var v := _dir(points[i-1],points[i])
		var n := v.orthogonal()
		var at := points[i]+n*sin(t*27.0+i*2.7)*s*(14.0+14.0*u)
		var gain := 0.69*pow(u,0.77)
		_lightning(c,points[i-1],at,t,i,s,ICE,gain,i%4==1)
	var floor_path := ground_history
	if floor_path.size()<2:
		floor_path = PackedVector2Array()
		for point in points:
			floor_path.append(point+Vector2(0.0,15.0*s))
	for side: float in [-1.0,1.0]:
		var low := PackedVector2Array()
		for i in range(floor_path.size()):
			var u := float(i)/float(floor_path.size()-1)
			var v := _dir(floor_path[maxi(0,i-1)],floor_path[mini(i+1,floor_path.size()-1)])
			var cross := side*(5.0+u*23.0)*s
			var at := floor_path[i]+v.orthogonal()*cross + v*sin(i*9.1+floorf(t*20.0))*s*3.1
			low.append(at)
			if i%3==0 and i>1:
				_lightning(c,at,at+v.orthogonal()*side*15.0*s,t,i,s,GOLD,u*0.65,false)
		_line(c,low,_tint(GOLD,0.22),7.4*s)
		_line(c,low,_tint(GOLD,0.82),2.1*s)
	if p<0.92:
		_charge_electric(c,a,b,t,1.0-smoothstep(0.59,0.94,p),s*1.13)

static func _electric_crash(c:Node2D,a:Vector2,b:Vector2,t:float,p:float,s:float,recoil:bool) -> void:
	var d := _dir(b,a)
	var f := 1.0-p
	var extend := 1.0-pow(f,2.9)
	var r := (13.0+(41.0 if recoil else 81.0)*extend)*s
	var flash := 1.0-smoothstep(0.13,0.48,p)
	_stamp(c,STORM_GLOW,a,(42.0+109.0*extend)*s*(0.56 if recoil else 1.0),0.0,_tint(ICE,(0.47 if recoil else 0.83)*f))
	var spokes := 8 if recoil else 15
	for i in range(spokes):
		var q := float(i)*TAU/float(spokes)
		var v := d.rotated(q+0.22*sin(i*6.4))
		var ratio := 0.58+0.42*(0.5+0.5*sin(i*4.8))
		var at := a+Vector2(v.x,v.y*0.77)*r*ratio
		var energy := maxf(0.0,(1.0-pow(p,0.77)))*(0.70+0.30*ratio)
		_lightning(c,a+v*7.0*s,at,t,i*1.1,s,ICE if i%4!=0 else BLUE,energy,i%2==0 and not recoil)
		if not recoil and i%3==0:
			_diamond(c,at,Vector2(v.x,v.y*0.79).normalized(),(6.0+11.0*f)*s,2.7*s,_tint(WHITE,0.89*f))
	if not recoil:
		_ellipse(c,a+Vector2(0.0,10.0*s),Vector2(r*0.96,r*0.31),0.12,TAU-0.51,d.angle()*0.25,_tint(GOLD,0.72*f),4.1*s)
		_ellipse(c,a+Vector2(0.0,10.0*s),Vector2(r*0.79,r*0.21),0.40,TAU-0.72,d.angle()*0.25,_tint(IVORY,0.68*f),2.1*s)
	c.draw_circle(a,r*0.29,_tint(WHITE,flash*(0.63 if recoil else 0.92)),true,-1.0,true)

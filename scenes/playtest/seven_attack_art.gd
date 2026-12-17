extends RefCounted
## Screen-projected attacks. The battle decides when a phase is real.
const ICE := Color("#c7f3ff")
const CYAN := Color("#65d7fb")
const DEEP := Color("#4449ba")
const VIOLET := Color("#b682ff")
const ROSE := Color("#ff6ea9")
const PINK := Color("#ffb9d0")
const WHITE := Color("#fff8e9")
const GOLD := Color("#ffc96d")
const AMBER := Color("#ef9141")
const FIRE := Color("#ff7435")
const EMBER := Color("#a84435")
const COAL := Color("#463238")
const EMERALD := Color("#2eca97")
const MINT := Color("#c8ffe3")
const TEAL := Color("#126f76")
const SILVER := Color("#bfd4e7")
const STEEL := Color("#53788e")

const LIP := preload("res://assets/art/vfx/seven_attacks/rose_lip.png")
const STAR := preload("res://assets/art/vfx/seven_attacks/metal_star.png")
const PEARL := preload("res://assets/art/vfx/seven_attacks/opal_particle.png")
const WARM := preload("res://assets/art/vfx/seven_attacks/amber_nucleus.png")
const COOLFIRE := preload("res://assets/art/vfx/seven_attacks/orchid_flame.png")
const FLAMES := [
	preload("res://assets/art/vfx/six_moves/fire_tongue_left.png"),
	preload("res://assets/art/vfx/six_moves/fire_tongue_straight.png"),
	preload("res://assets/art/vfx/six_moves/fire_tongue_right.png"),
]

static func draw_fx(c: Node2D, id: int, phase: StringName, a: Vector2, b: Vector2, age: float, p: float, s: float, trail: PackedVector2Array = PackedVector2Array(), params: Dictionary = {}) -> void:
	p = clampf(p,0.0,1.0)
	s = clampf(s,0.18,3.7)
	match id:
		225:
			if phase in [&"flight",&"sustain"]:
				_breath(c,a,b,age,s,1.0-smoothstep(0.68,1.0,p) if phase==&"sustain" else 1.0)
			elif phase == &"hit":
				_breath_hit(c,a,b,p,s)
			elif phase == &"paralysis":
				_sparks(c,a,p,s)
		284:
			var hp := clampf(float(params.get("hp_ratio",1.0)),0.0,1.0)
			if phase == &"charge":
				_eruption_charge(c,a,b,age,p,s,hp)
			elif phase == &"plume":
				_eruption_plume(c,a,b,age,s,hp,1.0-smoothstep(0.60,1.0,p))
			elif phase in [&"flight",&"sustain"]:
				_eruption_flight(c,a,b,age,s,hp,1.0-smoothstep(0.70,1.0,p) if phase==&"sustain" else 1.0)
			elif phase == &"hit":
				_eruption_hit(c,a,b,p,s,hp)
			elif phase == &"impact_follow":
				_eruption_follow(c,a,b,p,s,hp)
		264:
			if phase == &"charge":
				_focus(c,a,b,age,p,s)
			elif phase == &"trail":
				_metal_trail(c,trail,a,b,age,s,false)
			elif phase == &"hit":
				_focus_hit(c,a,b,p,s)
			elif phase in [&"whiff",&"interrupt"]:
				_focus_fizzle(c,a,b,p,s,phase==&"interrupt")
		525:
			if phase == &"trail":
				_tail(c,a,b,age,p,s,trail,false)
			elif phase == &"hit":
				_tail(c,a,b,age,p,s,trail,true)
			elif phase == &"switch":
				_tail_depart(c,a,b,p,s)
			elif phase == &"whiff":
				_focus_fizzle(c,a,b,p,s,false)
		577:
			if phase == &"flight":
				_kiss(c,a,b,age,s)
			elif phase == &"hit":
				_kiss_pop(c,a,b,p,s)
			elif phase == &"drain":
				_kiss_return(c,a,b,p,s)
			elif phase == &"heal":
				_kiss_halo(c,a,p,s)
		309:
			if phase == &"trail":
				_metal_trail(c,trail,a,b,age,s,true)
			elif phase == &"hit":
				_meteor(c,a,b,p,s)
			elif phase == &"boost":
				_meteor_return(c,a,b,p,s)
			elif phase == &"whiff":
				_focus_fizzle(c,a,b,p,s,false)
		595:
			if phase in [&"flight",&"sustain"]:
				_mystical(c,a,b,age,s,1.0-smoothstep(0.64,1.0,p) if phase==&"sustain" else 1.0)
			elif phase == &"hit":
				_mystical_hit(c,a,b,p,s)
			elif phase == &"debuff":
				_mystical_drop(c,a,p,s)

static func _alpha(color: Color,a: float) -> Color:
	return Color(color.r,color.g,color.b,clampf(a,0.0,1.0))

static func _direction(a: Vector2,b: Vector2) -> Vector2:
	return a.direction_to(b) if a.distance_squared_to(b)>0.01 else Vector2.RIGHT

static func _line(c: Node2D,pts: PackedVector2Array,col:Color,w:float) -> void:
	if pts.size()>1 and col.a>0.012:
		c.draw_polyline(pts,col,maxf(0.7,w),true)

static func _arc(c: Node2D,a:Vector2,rx:float,ry:float,start:float,length:float,angle:float,col:Color,width:float) -> void:
	var path := PackedVector2Array()
	for i in range(29):
		var q := start+length*float(i)/28.0
		path.append(a+Vector2(rx*cos(q),ry*sin(q)).rotated(angle))
	_line(c,path,col,width)

static func _tri(c: Node2D,a: Vector2,b: Vector2,d: Vector2,col:Color) -> void:
	if col.a>0.008 and absf((b-a).cross(d-a))>0.012:
		c.draw_primitive(PackedVector2Array([a,b,d]),PackedColorArray([col,col,col]),PackedVector2Array())

static func _diamond(c:Node2D,a:Vector2,d:Vector2,l:float,w:float,col:Color) -> void:
	var n := d.orthogonal()
	_tri(c,a+d*l,a+n*w,a-d*l*0.53,col)
	_tri(c,a+d*l,a-d*l*0.53,a-n*w,col)

static func _band(c:Node2D, path:PackedVector2Array,widths:PackedFloat32Array,col:Color) -> void:
	if path.size()<2 or col.a<0.015:
		return
	var last_a := Vector2.ZERO
	var last_b := Vector2.ZERO
	for i in range(path.size()):
		var v := _direction(path[maxi(0,i-1)],path[mini(i+1,path.size()-1)]).orthogonal()
		var a := path[i]+v*widths[i]
		var b := path[i]-v*widths[i]
		if i>0:
			_tri(c,last_a,a,b,col)
			_tri(c,last_a,b,last_b,col)
		last_a = a
		last_b = b

static func _stamp(c:Node2D,tex:Texture2D,a:Vector2,span:float,rotation:float,col:Color) -> void:
	if col.a<0.012 or span<0.2:
		return
	c.draw_set_transform(a,rotation)
	c.draw_texture_rect(tex,Rect2(-Vector2.ONE*span*0.5,Vector2.ONE*span),false,col)
	c.draw_set_transform(Vector2.ZERO)

static func _widths(source:PackedFloat32Array,fit:float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in source:
		out.append(i*fit)
	return out

static func _shatter(c:Node2D,a:Vector2,d:Vector2,p:float,s:float,count:int,col:Color,range_:float) -> void:
	var f := 1.0-p
	for i in range(count):
		var v := d.rotated(TAU*float(i)/float(count)+0.22*sin(float(i)*5.7))
		var at := a+v*(7.0+(range_+sin(float(i)*8.1)*range_*0.30)*(1.0-f*f))*s
		_diamond(c,at,v,(4.0+9.3*f)*s,(1.0+float(i%4))*s,_alpha(col,0.90*pow(f,1.14)))

static func _breath(c: Node2D,a:Vector2,b:Vector2,t:float,s:float,fade:float) -> void:
	var span := a.distance_to(b)
	if span<0.8 or fade<0.018:
		return
	var d := _direction(a,b)
	var n := d.orthogonal()
	var points := PackedVector2Array()
	var widths := PackedFloat32Array()
	var count := clampi(int(span/6.0),15,64)
	var reach := smoothstep(3.0,75.0,span)
	for i in range(count+1):
		var u := float(i)/float(count)
		var cone := smoothstep(0.0,0.30,u)*reach
		var wind := sin(u*23.0-t*16.3)*4.0+sin(u*44.0-t*23.0)*1.8
		points.append(a.lerp(b,u)+n*wind*cone*s)
		widths.append((2.8+cone*(16.5+8.0*u+2.1*sin(u*32.0-t*20.0)))*s)
	_band(c,points,widths,_alpha(DEEP,0.53*fade))
	_band(c,points,_widths(widths,0.67),_alpha(VIOLET,0.37*fade))
	_band(c,points,_widths(widths,0.36),_alpha(CYAN,0.36*fade))
	for j in range(5):
		var path := PackedVector2Array()
		var side := float(j-2)*0.48
		for i in range(count+1):
			var u := float(i)/float(count)
			var ripple := sin(u*36.0-t*(17.0+j)+float(j))*0.18
			path.append(points[i]+n*widths[i]*(side+ripple))
		_line(c,path,_alpha(CYAN if j%2==0 else VIOLET,0.20*fade),5.2*s)
		_line(c,path,_alpha(ICE if j==2 else CYAN if j%2==0 else VIOLET,(0.89 if j==2 else 0.65)*fade),2.0*s)
	for i in range(13):
		var u := fposmod(float(i)/13.0+t*1.95,1.0)
		var slot := clampi(int(u*count),0,count)
		var at := points[slot]+n*widths[slot]*0.84*sin(float(i)*6.7+t*8.0)
		var alpha := sin(PI*u)*fade
		_diamond(c,at,d,(4.0+u*13.5)*s,(1.0+float(i%3))*s,_alpha(ICE,0.83*alpha))
		if i%3==0:
			_arc(c,at,widths[slot]*0.78,widths[slot]*0.34,-1.2,2.4,d.angle()+PI*0.5,_alpha(VIOLET,0.62*alpha),2.4*s)
	_stamp(c,PEARL,a,(28.0+12.0*reach)*s,0.0,_alpha(CYAN,0.8*fade))

static func _breath_hit(c:Node2D,a:Vector2,b:Vector2,p:float,s:float) -> void:
	var d := _direction(b,a)
	var f := 1.0-p
	var r := (12.0+55.0*(1.0-f*f))*s
	_stamp(c,PEARL,a,r*1.4,0.0,_alpha(VIOLET,0.84*f))
	for i in range(3):
		_arc(c,a+d*float(i)*4.0*s,r*lerpf(0.72,1.1,float(i)/2.0),r*0.52,-1.35,2.9,d.angle(),_alpha(ICE if i==0 else VIOLET,0.84*f),2.4*s)
	_shatter(c,a,d,p,s,14,ICE,58.0)

static func _sparks(c:Node2D,a:Vector2,p:float,s:float) -> void:
	var fade := 1.0-p
	for i in range(5):
		var q := i*TAU/5.0+p*7.0
		var d := Vector2.from_angle(q)
		var at := a+d*(12.0+26.0*p)*s
		var pts := PackedVector2Array([at,at+d*10.0*s+d.orthogonal()*4.0*s,at+d*13.0*s-d.orthogonal()*3.0*s,at+d*22.0*s])
		_line(c,pts,_alpha(GOLD,0.91*fade),2.2*s)

static func _eruption_charge(c:Node2D,a:Vector2,b:Vector2,t:float,p:float,s:float,hp:float) -> void:
	var d := _direction(a,b)
	var power := 0.21+0.79*pow(hp,1.06)
	var len := (21.0+48.0*smoothstep(0.0,1.0,p))*power*s
	_stamp(c,WARM,a,len*1.7,0.0,_alpha(FIRE,0.47*p))
	for i in range(4):
		var r := len*(0.38+0.18*i)
		_arc(c,a,r,r*0.28,t*2.0+i*0.8,4.6,0.0,_alpha(AMBER,(0.18+0.11*i)*p),3.3*s)
	for i in range(10):
		var v := d.rotated(i*TAU/10.0+0.29*sin(i*6.9))
		var at := a+Vector2(v.x,v.y*0.55)*len*0.68
		var u := fposmod(t*(1.4+0.08*(i%4))+i*0.11,1.0)
		var peak := power*pow(sin(PI*u),0.58)*smoothstep(0.04,0.80,p)
		_diamond(c,at+Vector2(0.0,-u*25.0*power*s),Vector2.UP,(3+i%3)*s,1.4*s,_alpha(GOLD,0.88*peak))
		if i%4==0:
			_stamp(c,FLAMES[i%3],at-Vector2(0.0,9.0*power*s),29.0*power*s,v.x*0.45,_alpha(FIRE,0.54*peak))

static func _eruption_plume(c:Node2D,a:Vector2,b:Vector2,t:float,s:float,hp:float,fade:float) -> void:
	var d := _direction(a,b)
	var power := lerpf(0.15,1.0,pow(hp,1.12))
	var cone := (35.0+152.0*power)*s
	var wind := (15.0+51.0*power)*s
	var flourish := smoothstep(0.0,0.14,t)*(1.0-smoothstep(0.61,0.94,t))
	var trunk := fade*(0.58+0.42*flourish)
	var hot := a-Vector2(0.0,cone*0.35)
	var rim := (18.0+52.0*power)*s
	_stamp(c,WARM,a,(35.0+83.0*power)*s,0.0,_alpha(AMBER,0.70*trunk))
	_arc(c,a,rim,rim*0.35,t*3.0,5.55,0.0,_alpha(FIRE,0.55*trunk),5.4*s)
	_arc(c,a,rim*0.81,rim*0.30,2.1+t*2.7,4.8,0.0,_alpha(GOLD,0.66*trunk),2.6*s)
	# Distinct vent mouths and a soft white-hot throat connect the rising tongues.
	for vent in range(3):
		var side := float(vent-1)
		var spread := (9.0+26.0*power)*s
		var origin := a+Vector2(side*spread,2.0-4.0*absf(side))
		var vent_height := cone*(0.33+0.24*(1.0-absf(side)))
		for tier in range(4):
			var u := float(tier)/3.0
			var at := origin+Vector2(d.x*3.0*s+side*u*10.0*power*s,-(vent_height*u+10.0*power*s))
			var pulse := 0.76+0.24*sin(t*19.0+vent*2.1+tier*1.9)
			_stamp(c,FLAMES[(tier+vent)%3],at,(28.0+51.0*power)*(1.0-0.21*u)*s,
				-side*(0.19+0.34*u)-d.x*0.16,_alpha(WHITE,trunk*pulse*(0.69 if vent==1 else 0.60)))
	_stamp(c,WARM,hot,cone*1.27,-0.11*d.x,_alpha(FIRE,0.71*trunk))
	for i in range(16):
		var u := float(i)/15.0
		var time := fposmod(t*(1.9+0.32*(i%4))+u,1.0)
		var at := a+Vector2(d.x*cone*pow(u,1.54)*0.27,-cone*u)
		at += Vector2(sin(float(i)*9.4+t*13.0)*wind*(0.25+0.91*u),sin(t*17.0+i)*3.8*s)
		var sprite := (29.0+21.0*u+42.0*power)*s*(0.78+time*0.39)
		var opacity := (0.63+0.37*sin(PI*time))*trunk*(0.76+0.24*power)
		_stamp(c,FLAMES[i%3],at,sprite,-0.16*d.x+0.68*sin(float(i)*3.2+u),_alpha(WHITE,opacity))
		if i%3==0:
			_diamond(c,at+Vector2(time*wind*0.60,-time*38.0*s),Vector2(d.x*0.37,-1.0).normalized(),(4.0+9.0*power)*s,(1.0+float(i%4))*s,_alpha(GOLD,0.91*opacity))
	# Broad crown leans downrange from the plume top for the entire launch effect.
	var head := a+Vector2(d.x*cone*0.37,-cone*0.88)
	for i in range(10):
		var u := float(i)/9.0
		var shift := Vector2(cos(u*PI*0.93),sin(u*PI*0.93)*-0.52)*wind*(1.19+0.65*power)
		var at := head+shift.rotated(d.angle()*0.21)+Vector2(sin(t*13.0+i)*6.0*s,0.0)
		_stamp(c,FLAMES[(i+1)%3],at,(28.0+72.0*power)*s,-d.x*(0.35+0.82*u),_alpha(WHITE,(0.49+0.44*sin(PI*u))*trunk))
		if i%2==0:
			_diamond(c,at,Vector2(d.x,-0.74).normalized(),(4.5+8.0*power)*s,2.9*s,_alpha(GOLD,0.81*trunk))

static func _eruption_flight(c:Node2D,a:Vector2,b:Vector2,t:float,s:float,hp:float,fade:float) -> void:
	var d := _direction(a,b)
	var n := d.orthogonal()
	var power := lerpf(0.15,1.0,pow(hp,1.12))
	var wind := (18.0+46.0*power)*s
	for i in range(9):
		var u := float(i)/8.0
		var time := fposmod(float(i)*0.12+t*2.14,1.0)
		var crest := b-d*(1.0-u)*(38.0+56.0*power)*s - Vector2(0.0,sin(PI*u)*(26.0+32.0*power)*s)
		var at := crest+n*pow(sin(PI*u),0.60)*sin(float(i)*7.9+t*16.0)*wind*0.34
		_stamp(c,FLAMES[(i+1)%3],at,(25.0+49.0*power)*(0.67+0.34*time)*s,d.angle()-PI*0.5+(0.38*sin(float(i))),_alpha(WHITE,fade*(0.45+time*0.47)))
		if i%2==0:
			_diamond(c,at+n*8.0*s,d,(4.0+12.0*power)*s,(2.0+4.0*power)*s,_alpha(GOLD,0.94*fade))
	_stamp(c,WARM,b,(46.0+42.0*power)*s,d.angle(),_alpha(WHITE,0.90*fade))

static func _eruption_hit(c:Node2D,a:Vector2,b:Vector2,p:float,s:float,hp:float) -> void:
	var power := lerpf(0.18,1.0,pow(hp,0.91))
	var f := 1.0-p
	var expansion := 1.0-pow(f,2.6)
	var d := _direction(b,a)
	var rad := power*(19.0+137.0*expansion)*s
	var hot := 1.0-smoothstep(0.13,0.58,p)
	var foot := a+Vector2(0.0,(13.0+7.0*power)*s)
	# The first short flash yields into a wide, grounded crown, not a second shot.
	_stamp(c,WARM,a,(32.0+244.0*power*expansion)*s,0.0,_alpha(FIRE,0.78*f))
	_stamp(c,WARM,a-Vector2(0.0,6.0*s),rad*1.32,0.0,_alpha(WHITE,0.89*hot))
	for ring in range(3):
		var k := float(ring)
		var phase := clampf((p-0.056*k)/(1.0-0.056*k),0.0,1.0)
		var r := (18.0+144.0*(1.0-pow(1.0-phase,2.25)))*power*s*(1.0-0.08*k)
		var rim := pow(1.0-phase,1.55)*smoothstep(0.0,0.10,phase)
		_arc(c,foot,r,r*(0.23+0.042*k),0.37+k*1.71,5.25,0.0,_alpha(FIRE,rim*0.44),7.0*s)
		_arc(c,foot,r*0.97,r*(0.19+0.044*k),0.19+k*1.7,4.69,0.0,_alpha(GOLD if ring>0 else WHITE,rim*0.91),2.7*s)
	# Three tiers of rising petals form the lip and vertical scallops of the fire crown.
	# Draw the far half first; the front remains semi-transparent across the fighter.
	for front in range(2):
		for i in range(20):
			var phase_shift := 0.23*sin(float(i)*11.27)
			var theta := d.angle()+TAU*float(i)/20.0+phase_shift
			var v := Vector2.from_angle(theta)
			if (v.y>0.0)!=(front==1):
				continue
			var tier := float(i%3)
			var lifted := (18.0+tier*17.0+8.0*sin(float(i)*8.1))*sin(PI*p)
			var k := 0.40+0.16*tier+0.10*sin(float(i)*6.7)
			var at := a+Vector2(v.x,v.y*0.60)*rad*k-Vector2(0.0,lifted*power*s)
			var span := (21.0+62.0*power)*(0.79+0.11*tier)*s*(0.84+0.24*expansion)
			var alpha := pow(f,1.06)*(0.68 if front==1 else 0.86)
			var tip := v.x*(0.45+0.63*expansion)+0.18*sin(float(i)*7.2)
			_stamp(c,FLAMES[i%3],at,span,tip,_alpha(WHITE,alpha))
			if i%2==0:
				var corner := at+Vector2(v.x*17.0,-22.0-tier*4.0)*s*power
				_diamond(c,corner,Vector2(v.x*0.56,-1.0).normalized(),s*(5.0+11.0*power),
					(1.4+0.8*tier)*s,_alpha(WHITE if tier==1.0 else GOLD,0.72*alpha))
	for i in range(12):
		var q := d.angle()+float(i)*TAU/12.0
		var v := Vector2.from_angle(q)
		var at := foot+Vector2(v.x,v.y*0.54)*rad*(0.67+0.18*sin(float(i)*11.0))
		var warm := _alpha(AMBER,0.52*pow(f,1.4))
		var rise := (9.0+25.0*sin(PI*p))*s*power
		_stamp(c,WARM,at-Vector2(0.0,rise),(29.0+25.0*power)*s,q,warm)
		_diamond(c,at-Vector2(0.0,rise),v,(4.0+9.0*power)*s,2.0*s,_alpha(GOLD,0.86*f))
	_shatter(c,a,d,p,s*power,24,FIRE,145.0)
	if hot>0.055:
		c.draw_circle(a,(10.0+24.0*power*expansion)*s,_alpha(WHITE,0.94*hot),true,-1.0,true)
		_diamond(c,a,d,(14.0+37.0*power*expansion)*s,(8.0+12.0*power*expansion)*s,_alpha(WHITE,0.73*hot))

static func _eruption_follow(c:Node2D,a:Vector2,b:Vector2,p:float,s:float,hp:float) -> void:
	# Only the short cinder spray rides the hit actor; the main crown stays on the contact.
	var strength := lerpf(0.23,1.0,hp)
	var fade := pow(1.0-p,1.2) * smoothstep(0.0,0.18,p)
	var back := _direction(a,b)
	var span := (16.0+34.0*strength)*s
	_stamp(c,WARM,a,span*1.4,0.0,_alpha(AMBER,0.56*fade))
	for i in range(6):
		var flight := back.rotated(lerpf(-1.25,1.25,float(i)/5.0))
		var at := a+flight*span*(0.28+0.66*p)+Vector2.UP*span*(0.08+float(i%3)*0.13)
		_stamp(c,FLAMES[i%3],at,span*(0.62+float(i%3)*0.19),flight.angle()-PI/2.0,_alpha(WHITE,fade*0.66))
		_diamond(c,at+flight*8.0*s,flight,(3.2+5.0*strength)*s,1.45*s,_alpha(GOLD,fade*0.95))

static func _focus(c:Node2D,a:Vector2,b:Vector2,t:float,p:float,s:float) -> void:
	var d := _direction(a,b)
	var hand := a+d*11.0*s
	var heat := smoothstep(0.0,0.75,p)
	_stamp(c,WARM,hand,(24.0+46.0*heat)*s,0.0,_alpha(WHITE,0.38+0.61*heat))
	for i in range(4):
		var u := fposmod(t*1.78+float(i)/4.0,1.0)
		var r := (62.0-45.0*u)*s*(0.64+0.36*heat)
		_arc(c,hand,r,r*0.65,i+t*2.2,TAU-0.88,d.angle()*0.31,_alpha(GOLD if i%2==0 else AMBER,0.83*sin(PI*u)),2.2*s)
	for i in range(10):
		var u := fposmod(t*1.71+float(i)/10.0,1.0)
		var v := Vector2.from_angle(i*TAU/10.0+t*1.5)
		var at := hand+v*(65.0-54.0*u)*s*(0.75+0.25*heat)
		_diamond(c,at,-v,(5.0+9.0*u)*s,1.6*s,_alpha(GOLD,sin(PI*u)*0.93))
	_diamond(c,hand,d,(5.0+8.0*heat)*s,(4.0+6.0*heat)*s,_alpha(WHITE,0.56+0.39*heat))

static func _focus_hit(c:Node2D,a:Vector2,b:Vector2,p:float,s:float) -> void:
	var d := _direction(b,a)
	var n := d.orthogonal()
	var f := 1.0-p
	var grow := 1.0-f*f*f
	var disk := (17.0+99.0*grow)*s
	_stamp(c,WARM,a,(45.0+79.0*grow)*s,d.angle(),_alpha(WHITE,0.94*f))
	for i in range(4):
		var cool := pow(f,1.0+0.22*i)
		var r := disk*(0.63+0.12*i)
		var at := a+d*(2.0+13.0*i)*grow*s
		_arc(c,at,r,r*(0.17+0.055*i),-1.25+0.56*i,4.72,n.angle(),_alpha(GOLD if i%2==0 else WHITE,0.98*cool),4.25*s)
	for i in range(13):
		var v := n.rotated(lerpf(-0.32,0.35,sin(i*2.7)*0.5+0.5))*(-1.0 if i%2 else 1.0)
		var at := a+v*(14.0+grow*(42.0+23.0*sin(i*6.3+0.4)))*s+d*sin(i*4.2)*16.0*s
		_diamond(c,at,v,(7.0+20.0*f)*s,(1.0+float(i%4))*s,_alpha(WHITE if i%3==0 else GOLD,0.94*f))
	var flash := 1.0-smoothstep(0.12,0.49,p)
	var span := disk*0.83
	for i in range(16):
		var q := TAU*float(i)/16.0
		var next := TAU*float(i+1)/16.0
		var edge1 := a+n*cos(q)*span+d*sin(q)*span*0.23
		var edge2 := a+n*cos(next)*span+d*sin(next)*span*0.23
		_tri(c,a,edge1,edge2,_alpha(GOLD,(0.29*flash+0.14*f)))
	_diamond(c,a,d,(31.0+25.0*grow)*s,(8.0+12.0*grow)*s,_alpha(WHITE,0.95*flash))

static func _focus_fizzle(c:Node2D,a:Vector2,b:Vector2,p:float,s:float,interrupt:bool) -> void:
	var d := _direction(a,b)
	var alpha := (1.0-p)*0.76
	if interrupt:
		for i in range(4):
			var u := float(i)/3.0
			var r := (17.0+26.0*p)*s
			_arc(c,a+d*6.0*s,r,r*0.62,u*TAU+0.7*p,0.92+p*0.35,d.angle(),_alpha(AMBER,alpha),2.3*s)
		_shatter(c,a,d,p,s,7,GOLD,35.0)
	else:
		_arc(c,a+d*25.0*s,(11.0+23.0*p)*s,(8.0+7.0*p)*s,-1.0,2.0,d.angle(),_alpha(AMBER,alpha*0.60),2.1*s)

static func _tail(c:Node2D,a:Vector2,b:Vector2,t:float,p:float,s:float,trail:PackedVector2Array,hit:bool) -> void:
	var d := _direction(b,a) if hit else _direction(a,b)
	var root := b.lerp(a,0.31) if hit else a-d*11.0*s
	if hit and root.distance_to(a)>62.0*s:
		root = a-d*62.0*s
	var time := 0.28+0.68*p if hit else fposmod(t*2.7,1.0)
	var fade := 1.0-p if hit else 1.0
	var channels := PackedVector2Array()
	var widths := PackedFloat32Array()
	var tail_angle := d.angle()+lerpf(1.6,-0.72,time)
	for i in range(30):
		var u := float(i)/29.0
		var q := tail_angle + lerpf(1.78,-0.78,u)
		var dir := Vector2.from_angle(q)
		var grow := (25.0 + 67.0*pow(u,0.79))*s
		var point := root+Vector2(dir.x,dir.y*0.73)*grow
		channels.append(point)
		widths.append((0.6+pow(sin(PI*u),0.71)*(12.2 if hit else 7.2))*s)
	_band(c,channels,widths,_alpha(TEAL,0.70*fade))
	_band(c,channels,_widths(widths,0.72),_alpha(EMERALD,0.89*fade))
	_line(c,channels,_alpha(MINT,0.94*fade),2.6*s)
	for i in range(8):
		var u := float(i)/7.0
		var index := clampi(int(u*25.0)+2,0,29)
		var at := channels[index]
		var arrow := _direction(channels[maxi(0,index-2)],at)
		_diamond(c,at+arrow.orthogonal()*widths[index]*0.78,arrow,(6.0+u*10.0)*s,2.3*s,_alpha(MINT,0.77*fade*sin(PI*u)))
	if hit:
		_shatter(c,a,d,p,s,12,MINT,64.0)
		_arc(c,a,(17.0+46.0*p)*s,(8.0+12.0*p)*s,0.84,4.3,d.angle(),_alpha(EMERALD,0.78*fade),2.4*s)
	elif trail.size()>1:
		var weight := PackedFloat32Array()
		for i in range(trail.size()):
			weight.append(4.4*s*float(i)/float(trail.size()-1))
		_band(c,trail,weight,_alpha(TEAL,0.36))

static func _tail_depart(c:Node2D,a:Vector2,b:Vector2,p:float,s:float) -> void:
	var d := _direction(b,a)
	var f := 1.0-p
	for i in range(6):
		var u := fposmod(p*1.9+float(i)/6.0,1.0)
		var pos := a+d*(18.0+71.0*u)*s
		var n := d.orthogonal()
		var arc := PackedVector2Array([pos-n*(11.0+8.0*u)*s,pos+d*(10.0+8.0*u)*s,pos+n*(11.0+8.0*u)*s])
		_line(c,arc,_alpha(MINT,f*sin(PI*u)*0.84),2.3*s)
	_shatter(c,a,d,p,s,10,EMERALD,46.0)

static func _kiss(c:Node2D,a:Vector2,b:Vector2,t:float,s:float) -> void:
	var d := _direction(a,b)
	var n := d.orthogonal()
	var span := minf(a.distance_to(b),93.0*s)
	for i in range(9):
		var u := float(i)/9.0
		var point := b-d*(span*u)+n*sin(t*11.0+u*TAU*1.51)*u*9.0*s
		_stamp(c,PEARL,point,(9.0+12.0*(1.0-u))*s,0.0,_alpha(ROSE,pow(1.0-u,1.7)*0.67))
	_stamp(c,PEARL,b,55.0*s,0.0,_alpha(ROSE,0.62))
	_stamp(c,LIP,b,57.0*s,d.angle()*0.23+sin(t*14.0)*0.16,WHITE)
	for i in range(6):
		var u := fposmod(float(i)/6.0+t*1.83,1.0)
		var at := b-d*span*u+n*sin(float(i)*7.1+t*9.0)*u*13.0*s
		_diamond(c,at,d,(3.0+(1.0-u)*5.0)*s,1.1*s,_alpha(WHITE,0.80*(1.0-u)))

static func _kiss_pop(c:Node2D,a:Vector2,b:Vector2,p:float,s:float) -> void:
	var f := 1.0-p
	var d := _direction(b,a)
	_stamp(c,PEARL,a,(38.0+41.0*p)*s,0.0,_alpha(PINK,0.91*f))
	for i in range(3):
		var n := d.rotated(TAU*float(i)/3.0+0.35)
		var at := a+n*(31.0*p)*s-Vector2(0.0,p*17.0*s)
		_stamp(c,LIP,at,(42.0-float(i)*7.0)*s,n.angle()*0.35,_alpha(PINK,0.82*f))
	_shatter(c,a,d,p,s,9,ROSE,43.0)

static func _kiss_return(c:Node2D,a:Vector2,b:Vector2,p:float,s:float) -> void:
	var d := _direction(a,b)
	var n := d.orthogonal()
	var f := 1.0-smoothstep(0.86,1.0,p)
	for i in range(8):
		var off := float(i)*0.066
		var u := clampf((p-off)/(1.0-off),0.0,1.0)
		var flow := smoothstep(0.0,1.0,u)
		var at := a.lerp(b,flow)+n*sin(PI*flow)*(13.0+9.0*sin(float(i)*2.7))*s
		var strength := f*smoothstep(0.0,0.14,u)*(1.0-smoothstep(0.93,1.0,u))
		_stamp(c,PEARL,at,(19.0+(i%3)*5.0)*s,0.0,_alpha(ROSE,0.96*strength))
		_diamond(c,at,d,(3.0+(i%4))*s,(1.0+i%3)*s,_alpha(WHITE,0.93*strength))
	if p>0.68:
		_kiss_halo(c,b,(p-0.68)/0.32,s)

static func _kiss_halo(c:Node2D,a:Vector2,p:float,s:float) -> void:
	var f := 1.0-p
	var r := (10.0+32.0*p)*s
	_stamp(c,PEARL,a,72.0*s,0.0,_alpha(PINK,f*0.72))
	_arc(c,a,r,r*0.67,-1.33,TAU-0.49,0.13,_alpha(PINK,0.87*f),2.8*s)
	for i in range(7):
		var d := Vector2.from_angle(i*TAU/7.0)
		var at := a+Vector2(d.x,d.y*0.71)*r-Vector2(0.0,p*21.0*s)
		_diamond(c,at,Vector2.UP,5.0*s,1.7*s,_alpha(WHITE,0.83*f))

static func _metal_trail(c:Node2D,trail:PackedVector2Array,a:Vector2,b:Vector2,t:float,s:float,meteor:bool) -> void:
	var path := trail
	if path.size()<2:
		path = PackedVector2Array([a-_direction(a,b)*27.0*s,a])
	var widths := PackedFloat32Array()
	for i in range(path.size()):
		var u := float(i)/float(path.size()-1)
		widths.append((0.45+pow(u,1.15)*(9.7 if meteor else 5.5))*s)
	_band(c,path,widths,_alpha(STEEL if meteor else AMBER,0.59))
	_line(c,path,_alpha(SILVER if meteor else GOLD,0.90),(3.3 if meteor else 2.25)*s)
	for i in range(1,path.size(),2):
		var u := float(i)/float(path.size()-1)
		var d := _direction(path[i-1],path[i])
		var at := path[i]+d.orthogonal()*sin(float(i)*4.7+t*17.0)*(6.0+10.0*u)*s
		if meteor:
			_stamp(c,STAR,at,(9.0+14.0*u)*s,t*9.0+i,_alpha(SILVER,u*0.90))
		else:
			_diamond(c,at,d,(4.0+6.0*u)*s,1.5*s,_alpha(WHITE,0.74*u))

static func _meteor(c:Node2D,a:Vector2,b:Vector2,p:float,s:float) -> void:
	var d := _direction(b,a)
	var f := 1.0-p
	var grow := 1.0-f*f
	var core := (26.0+82.0*grow)*s
	_stamp(c,PEARL,a,core*1.77,0.0,_alpha(SILVER,0.89*f))
	_stamp(c,STAR,a,core,d.angle()+grow*1.6,_alpha(WHITE,0.91*f))
	for i in range(8):
		var q := TAU*float(i)/8.0+d.angle()
		var v := Vector2.from_angle(q)
		var point := a+v*core*(0.30+0.20*grow)
		var petal_len := s*(15.0+27.0*grow)
		_diamond(c,point,v,petal_len,7.3*s,_alpha(STEEL,0.67*f))
		_diamond(c,point+v*4.0*s,v,petal_len*0.78,4.1*s,_alpha(SILVER,0.94*f))
		_diamond(c,point+v*6.0*s,v,petal_len*0.44,1.9*s,_alpha(WHITE,0.90*f))
		if i%2 == 0:
			_stamp(c,STAR,point+v*18.0*s,(13.0+13.0*f)*s,q+2.1*p,_alpha(SILVER,0.94*f))
	_arc(c,a,core*0.83,core*0.46,-0.69,5.45,d.angle(),_alpha(WHITE,0.81*f),2.8*s)
	_shatter(c,a,d,p,s,18,SILVER,86.0)

static func _meteor_return(c:Node2D,a:Vector2,b:Vector2,p:float,s:float) -> void:
	var d := _direction(a,b)
	var flow := smoothstep(0.0,0.92,p)
	var at := a.lerp(b,flow)-Vector2(0.0,sin(PI*flow)*51.0*s)
	var f := 1.0-smoothstep(0.88,1.0,p)
	_stamp(c,WARM,at,49.0*s,0.0,_alpha(GOLD,f*0.66))
	_stamp(c,STAR,at,(34.0+15.0*sin(PI*p))*s,p*TAU,_alpha(GOLD,0.98*f))
	for i in range(6):
		var u := maxf(0.0,p-i*0.058)
		var q := smoothstep(0.0,0.92,u)
		var loc := a.lerp(b,q)-Vector2(0.0,sin(PI*q)*51.0*s)
		_diamond(c,loc,d,(2.0+2.0*float(i%3))*s,1.7*s,_alpha(GOLD,f*(0.82-0.09*i)))
	if p>0.73:
		_kiss_halo(c,b,(p-0.73)/0.27,s)

static func _mystical(c:Node2D,a:Vector2,b:Vector2,t:float,s:float,fade:float) -> void:
	var length := a.distance_to(b)
	if length<1.0 or fade<0.015:
		return
	var d := _direction(a,b)
	var n := d.orthogonal()
	var count := clampi(int(length/6.0),17,74)
	var grow := smoothstep(4.0,93.0,length)
	_stamp(c,WARM,a,(31.0+23.0*grow)*s,0.0,_alpha(GOLD,0.67*fade))
	for lane in range(2):
		var path := PackedVector2Array()
		var widths := PackedFloat32Array()
		for i in range(count+1):
			var u := float(i)/float(count)
			var q := u*TAU*3.2-t*19.0+PI*lane
			var envelope := smoothstep(0.0,0.22,u)*sin(PI*(0.12+0.83*u))
			var flicker := sin(u*67.0-t*24.0)*1.8
			path.append(a.lerp(b,u)+n*(sin(q)*(5.0+13.0*grow)+flicker)*envelope*s)
			widths.append((2.5+6.4*envelope+2.1*grow)*s)
		var hue := GOLD if lane==0 else ROSE
		_band(c,path,widths,_alpha(FIRE if lane==0 else VIOLET,0.49*fade))
		_band(c,path,_widths(widths,0.52),_alpha(hue,0.75*fade))
		_line(c,path,_alpha(WHITE if lane==0 else PINK,0.87*fade),2.2*s)
		for j in range(12):
			var u := fposmod(t*(1.68+lane*0.18)+float(j)/12.0,1.0)
			var index := clampi(int(u*count),0,count)
			var at := path[index]
			var alpha := fade*sin(PI*u)
			var spun := d.angle()-PI*0.5 + 0.44*sin(u*25.0-t*20.0+lane*PI)
			_stamp(c,FLAMES[j%3] if lane==0 else COOLFIRE,at,(19.0+15.0*grow+u*8.0)*s,spun,_alpha(WHITE,alpha*0.71))
			if j%3==0:
				_diamond(c,at+n*6.0*s,d,7.0*s,1.4*s,_alpha(hue,0.86*alpha))
	_stamp(c,COOLFIRE,b,(31.0+17.0*grow)*s,d.angle()-PI*0.5,_alpha(WHITE,0.87*fade))

static func _mystical_hit(c:Node2D,a:Vector2,b:Vector2,p:float,s:float) -> void:
	var f := 1.0-p
	var d := _direction(b,a)
	var r := (16.0+54.0*(1.0-f*f))*s
	_stamp(c,WARM,a,r*1.48,0.0,_alpha(ROSE,0.85*f))
	for i in range(10):
		var theta := TAU*float(i)/10.0+0.50*p
		var v := d.rotated(theta)
		var at := a+Vector2(v.x,v.y*0.79)*r*0.67-Vector2(0.0,p*19.0*s)
		_stamp(c,FLAMES[i%3] if i%2==0 else COOLFIRE,at,(29.0+17.0*f)*s,theta+PI*0.5,_alpha(WHITE,0.90*f))
	_arc(c,a,r,r*0.45,-0.64,5.61,d.angle()*0.43,_alpha(PINK,0.79*f),2.8*s)
	_shatter(c,a,d,p,s,11,GOLD,64.0)

static func _mystical_drop(c:Node2D,a:Vector2,p:float,s:float) -> void:
	var f := (1.0-p)*smoothstep(0.0,0.14,p)
	# Broken descending light petals indicate a real stage drop, not lingering fire.
	for i in range(8):
		var u := float(i)/8.0
		var angle := u*TAU+p*2.1
		var ring := (18.0+20.0*p)*s
		var at := a+Vector2(cos(angle)*ring,sin(angle)*ring*0.28+(p-0.52)*40.0*s)
		_diamond(c,at,Vector2.DOWN,6.2*s,(2.0+i%3)*s,_alpha(PINK if i%3==0 else VIOLET,f*0.93))
	_arc(c,a+Vector2(0.0,(p-0.5)*42.0*s),31.0*s,10.0*s,1.1+p*2.0,4.55,0.0,_alpha(VIOLET,0.71*f),2.5*s)

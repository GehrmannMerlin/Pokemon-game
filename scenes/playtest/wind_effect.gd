extends RefCounted

const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const Snow = preload("res://scenes/playtest/blizzard_effect.gd")
const Cutter = preload("res://scenes/playtest/air_cutter_effect.gd")
const Storm = preload("res://scenes/playtest/leaf_storm_effect.gd")
const ATLAS = preload("res://assets/pokemon/vfx/air-cutter-frames.png")
const WARP = preload("res://scenes/playtest/volley_warp.gdshader")
const KEYS := ["gust","twister","icy_wind","air_slash"]
const SIZE := {"gust":Vector2(225,134),"icy_wind":Vector2(384,201),
	"air_slash":Vector2(145,280),"twister":Vector2(260,340)}
const WHITE := Color("#edffff")
const AQUA := Color("#63fbdc")


static func volume(c: CanvasItem) -> bool:
	return c.material is ShaderMaterial and c.material.shader==WARP


static func rand01(i: int) -> float:
	return fposmod(sin(i*17.4+5.6)*16731.3,1.0)


static func heading(v: Arena, p: Vector2, h: float, d: Vector2) -> Vector2:
	return v.screen_point(p,h).direction_to(v.screen_point(p+d*64,h))


# Project each volume along the live shot. Green selects the dragon palette
# on vertical columns. Blue selects a horizontal field with ice or shear.
static func field(c: CanvasItem, p: Vector2, d: Vector2, key: String, k: float,
		age: int, opacity: float, shape:=Vector2.ONE) -> void:
	var size: Vector2 = SIZE[key]*k*shape
	if key=="twister":
		c.draw_set_transform(p,Storm._lean(d,age),Vector2(Storm._side(d),1))
		c.draw_rect(Rect2(-size*Vector2(0.62,0.98),size*Vector2(1.24,1.11)),Color(0,1,0,opacity))
	else:
		c.draw_set_transform(p,d.angle())
		c.draw_rect(Rect2(-size*0.5,size),Color(float(key=="air_slash"),float(key=="icy_wind"),1,opacity))
	c.draw_set_transform(Vector2.ZERO)


static func charge(c: CanvasItem, v: Arena, f, key: String, age: int, t: float) -> void:
	var h: float = f.height+(3 if key=="twister" else 36*f.sprite_scale)
	var p := v.screen_point(f.position,h)
	var d := heading(v,f.position,h,f.facing)
	var k := v.screen_scale(f.position)
	var n := d.orthogonal()
	var tip := p+d*40*k
	if volume(c):
		field(c,tip,d,key,k*(0.25+0.43*t),age,t,Vector2(0.35+0.65*t,1))
		return
	match key:
		"gust","air_slash":
			for side in [-1,1]:
				var q: Vector2 = p+n*side*k*(66-44*t)+d*k*31*t
				Cutter._draw_cel(c,ATLAS,mini(3,int(t*4)),q,Vector2.ONE*103*k,d.angle()+side*0.41,Color(WHITE,0.65))
			if key=="air_slash":
				c.draw_line(tip-n*72*k*t,tip+n*72*k*t,Color(WHITE,t),1.2)
		"icy_wind":
			Snow._draw_cloud(c,tip,Vector2(128,80)*k,d.angle(),WHITE,t*0.72)
			for i in 4:
				var q: Vector2 = tip+Vector2.from_angle(i*1.57+age*0.25)*k*(46-27*t)
				Snow._draw_flake(c,q,k*9,i+age*0.1,t)
		"twister":
			spiral(c,tip,k*0.64,age,t)


static func spiral(c: CanvasItem, p: Vector2, k: float, age: int, a: float) -> void:
	for i in 25:
		var u := fposmod(rand01(i)+age*(0.023+rand01(i+21)*0.024),1)
		var angle := i*2.4-age*0.34+u*3
		var r := (27+u*u*114)*k
		var q: Vector2 = p+Vector2(cos(angle)*r,-u*265*k+sin(angle)*r*0.22)
		var ray := Vector2(sin(angle),-0.32).normalized()
		var col := AQUA if i%3==0 else Color("#dfc3ff")
		c.draw_line(q-ray*(8+rand01(i)*19)*k,q,Color(col,a*sin(PI*u)),1.2)
	for i in 3:
		var streak := PackedVector2Array()
		for j in 15:
			var u := fposmod(age*0.052+i/3.0,1)*0.74+j*0.016
			var angle := i*2.1-age*0.33+j*0.23
			streak.append(p+Vector2(cos(angle)*(27+99*u*u),-u*260+sin(angle)*10)*k)
		c.draw_polyline(streak,Color(AQUA,0.49*a),1.1,true)


static func mist(c: CanvasItem, p: Vector2, d: Vector2, k: float, age: int, ice: bool, a: float) -> void:
	var n := d.orthogonal()
	for i in (24 if ice else 12):
		var u := fposmod(rand01(i)+age*(0.045+0.04*rand01(i+9)),1)
		var angle := i*2.4+age*0.32+u*3
		var q: Vector2 = p+d*(u-0.5)*(263 if ice else 151)*k+n*sin(angle)*(67 if ice else 44)*k
		var strength := sin(u*PI)*a
		if ice and i%4==0:
			Snow._draw_flake(c,q,(6+rand01(i+4)*6)*k,angle*0.28,strength)
		elif ice:
			Snow.draw_crystal(c,q,(11+9*rand01(i))*k,d.angle()+1.2+sin(angle)*0.5,strength)
		else:
			var ray := (d+n*cos(angle)*0.56).normalized()
			var arc := PackedVector2Array()
			for j in 6:
				arc.append(q-ray*k*j*6+n*k*sin(angle+j*0.39)*5)
			c.draw_polyline(arc,Color(WHITE,strength*0.77),1,true)
			if i%4==0:
				var cross := ray.orthogonal()*4*k
				c.draw_colored_polygon(PackedVector2Array([q-ray*10*k,q+cross,q+ray*10*k,q-cross]),Color("#bddd78",strength))


static func edge(c: CanvasItem, p: Vector2, d: Vector2, k: float, age: int, a: float) -> void:
	var n := d.orthogonal()
	var points := PackedVector2Array()
	for i in 33:
		var u := (i-16)/18.0
		points.append(p+k*(n*u*140+d*(34-98*u*u)))
	c.draw_polyline(points,Color("#84ffff",0.33*a),maxf(1,11*k),true)
	c.draw_polyline(points.slice(1,32),Color(WHITE,a),maxf(1,4*k),true)
	for side in [-1,1]:
		var q: Vector2 = points[2 if side<0 else 30]
		var trail := PackedVector2Array()
		for i in 12:
			trail.append(q-d*k*i*8+n*k*side*(i*2+sin(i*0.5+age*0.51)*6))
		c.draw_polyline(trail,Color(WHITE,0.64*a),1,true)


static func flight(c: CanvasItem,v: Arena,shot: Dictionary,d: Vector2,k: float,age: int) -> void:
	var key: String = shot.move.volley_fx
	var lift := 3 if key=="twister" else 36
	var p := v.screen_point(shot.position,shot.height+lift)
	var grow := smoothstep(0,135,shot.path.length)
	k *= 0.66+0.34*grow
	if key=="icy_wind" or key=="gust": p -= d*38*k
	if volume(c):
		field(c,p,d,key,k,age,1)
	elif key=="twister":
		spiral(c,p,k,age,1)
	elif key=="air_slash":
		edge(c,p,d,k,age,1)
		for i in 3:
			var gap := (i+1)*40
			if gap>shot.path.length: break
			var sample: Dictionary = shot.path.sample(shot.path.length-gap)
			var q: Vector2 = v.screen_point(sample.point,sample.height+lift)
			Cutter._draw_cel(c,ATLAS,14+i%2,q,Vector2(133,220)*k,d.angle(),Color(WHITE,0.38-i*0.11))
	else:
		mist(c,p,d,k,age,key=="icy_wind",1)


static func held(c: CanvasItem, center: Vector2, d: Vector2,k: float,key: String,age: int) -> void:
	var p := center-d*(26 if key=="air_slash" else 92)*k
	if key=="twister": p+=Vector2.DOWN*30*k
	var pressure := 0.84+sin(age*0.3)*0.08
	if volume(c):
		field(c,p,d,key,k*pressure if key=="air_slash" else k,age,1,Vector2.ONE if key=="air_slash" else Vector2(pressure,1))
	elif key=="twister":
		spiral(c,p,k,age,1)
	elif key=="air_slash":
		edge(c,p,d,k*pressure,age,1)
		for i in 10:
			var t := fposmod(age*0.11+rand01(i),1)
			var ray := d.rotated(i*2.4)
			c.draw_line(center+ray*t*53*k,center+ray*(t*53+15)*k,Color(WHITE,1-t),1.2)
	else:
		mist(c,p,d,k,age,key=="icy_wind",1)


static func impact(c: CanvasItem,v: Arena,b: Dictionary,age: int,t: float,a: float) -> void:
	var key: String = b.style
	var point: Vector2 = b.position
	var h := float(b.height)
	if key=="twister" and is_instance_valid(b.victim):
		point = b.victim.position
		h = b.victim.height+3
	var p := v.screen_point(point,h)
	var d := heading(v,point,h,b.direction)
	var k := v.screen_scale(point)
	var u := 1.0-pow(1-t,3)
	if key=="twister":
		p.y-=k*t*t*128
		if volume(c): field(c,p,d,key,k,age,a,Vector2(1-0.34*t,1))
		else: spiral(c,p,k,age,a)
	elif key=="air_slash":
		if volume(c): field(c,p+d*138*u*k,d,key,k,age,a)
		else:
			var axis := Vector2(0.69*signf(d.x if d.x!=0 else 1.0),-0.73)
			var r := (73+69*u)*k
			c.draw_line(p-axis*r,p+axis*r,Color("#81ffff",a*0.48),7*a+0.1)
			c.draw_line(p-axis*r,p+axis*r,Color(WHITE,a),2)
			edge(c,p+d*138*u*k,d,k,age,a*0.68)
	else:
		var ice := key=="icy_wind"
		p+=d*53*u*k
		if volume(c): field(c,p,d,key,k,age,a,Vector2(1,1+0.67*u))
		else:
			mist(c,p,d,k*(1+0.6*u),age,ice,a)
			if ice: Snow._draw_cloud(c,p,Vector2(250,180)*k,d.angle(),WHITE,a*0.47)
			else: c.draw_arc(p,85*k*u,0,TAU,36,Color(WHITE,a*0.55),1,true)


static func fade(c: CanvasItem,v: Arena,b: Dictionary,t: float) -> void:
	var k := v.screen_scale(b.position)
	var d := heading(v,b.position,b.height,b.direction)
	var p := v.screen_point(b.position,b.height-(24 if b.storm=="twister" else 0))
	field(c,p+d*(1-t)*72*k,d,b.storm,k,0,t*t,Vector2(1.4-0.4*t,t))


static func frost(c: CanvasItem,b: Dictionary,t: float) -> void:
	var d: Vector2 = b.direction
	var p: Vector2 = b.position+d*float(b.span)*0.5
	var a := (1-smoothstep(0.23,1,t))*0.65
	Snow._draw_cloud(c,p,Vector2(122,91),d.angle(),Color("#baffff"),a)
	for i in 5:
		var ray := d.rotated(i*2.4+p.x*0.032)
		var q: Vector2 = p+ray*rand01(i)*30
		c.draw_line(q,q+ray*19,Color(WHITE,a),1.6)
		c.draw_line(q+ray*10,q+ray.rotated(0.39)*18,Color(WHITE,a),1.3)


static func slow(c: CanvasItem,v: Arena,b: Dictionary) -> void:
	var f = b.owner_fighter
	if not is_instance_valid(f): return
	var p := v.screen_point(f.position,f.height)
	var k := v.screen_scale(f.position)
	var t := 1-float(b.left)/float(b.max)
	for side in [-1,1]:
		var q: Vector2 = p+Vector2(side*38,-66+63*t)*k
		Snow._draw_flake(c,q,11*k,t*2,sin(t*PI))
		c.draw_polyline(PackedVector2Array([q-Vector2(12,0)*k,q+Vector2.DOWN*12*k,q+Vector2(12,0)*k]),Color(WHITE,sin(PI*t)),1.6)

extends RefCounted

const Mist = preload("res://scenes/playtest/blizzard_effect.gd")
const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const Aura = preload("res://scenes/playtest/aura_sphere_effect.gd")
const Energy = preload("res://scenes/playtest/energy_ball_effect.gd")
const Psy = preload("res://scenes/playtest/psyshock_effect.gd")
const WARP = preload("res://scenes/playtest/volley_warp.gdshader")
const KEYS := ["shadow_ball","focus_blast","power_gem","flash_cannon","psychic"]
const BEAMS := ["power_gem","flash_cannon"]
const TINT := {"shadow_ball":Color("#bf6aff"),"focus_blast":Color("#ffbc3b"),
	"power_gem":Color("#ff91bd"),"flash_cannon":Color("#83d8ff"),"psychic":Color("#ff82ed")}
const RAD := {"shadow_ball":73.0,"focus_blast":92.0,"power_gem":37.0,"flash_cannon":39.0,"psychic":87.0}
const PRISM := [Color("#ff739f"),Color("#ffd67a"),Color("#b698ff"),Color("#81f2ff"),Color("#ffbfee")]
const WHITE := Color("#fffaff")


static func volume(c: CanvasItem) -> bool:
	return c.material is ShaderMaterial and c.material.shader==WARP


static func noise(i: int) -> float:
	return fposmod(sin(i*55.31+4.91)*12531.72,1.0)


static func star(c: CanvasItem,p: Vector2,r: float,col: Color) -> void:
	if r<0.7 or col.a<0.02: return
	for j in 3: c.draw_circle(p,r*(1.1-j*0.29),Color(col,col.a*0.085))
	for d in [Vector2.UP,Vector2.RIGHT*0.71]:
		c.draw_line(p-d*r,p+d*r,col,1.15,true)
	c.draw_circle(p,maxf(0.8,r*0.2),Color(WHITE,col.a))


# Ellipses drawn as separate far and near arcs, with a moving highlight.
static func ring(c: CanvasItem,p: Vector2,r: float,tilt: float,flat: float,col: Color,
		phase: float,near: bool,thickness:=1.25) -> void:
	if r<1 or col.a<0.02: return
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for i in 29:
		var u := PI*i/28.0+(0.0 if near else PI)
		var turn := Vector2(cos(u),sin(u)*flat).rotated(tilt)
		points.append(p+turn*r*(1+0.024*sin(phase+u*4)))
		var shine := pow(0.5+0.5*cos(u-phase),4)
		colors.append(Color(col.lerp(WHITE,shine),col.a*(0.57+shine*0.43)*(1.0 if near else 0.39)))
	c.draw_polyline(points,Color(col,col.a*(0.22 if near else 0.08)),thickness*3.1,true)
	c.draw_polyline_colors(points,colors,thickness,true)


# An octagonal prism with an asymmetric crown. Rotate vertices in depth
# and shade only camera-facing facets to avoid a flat, spinning icon.
static func gem(c: CanvasItem,p: Vector2,r: float,spin: float,a: float) -> void:
	if r<1.1 or a<0.025: return
	var tilt := sin(spin*0.64)*0.35
	var top := p+Vector2.UP.rotated(tilt)*r
	var base := p+Vector2.DOWN.rotated(tilt)*r*1.14
	for i in 8:
		var u := spin+i*PI/4
		var depth := sin(u+PI/8)
		if depth<0.055: continue
		var l := p+Vector2(cos(u)*0.85,sin(u)*0.29-0.12).rotated(tilt)*r
		var h := p+Vector2(cos(u+PI/4)*0.85,sin(u+PI/4)*0.29-0.12).rotated(tilt)*r
		var light := pow(maxf(0,cos(u-0.59)),5)
		var tint: Color = PRISM[i%5]
		for peak in [top,base]:
			if absf((l-peak).cross(h-peak))<0.08: continue
			var col := tint.lerp(WHITE,light*0.9) if peak==top else Color("#882274").lerp(tint,depth)
			c.draw_colored_polygon(PackedVector2Array([peak,l,h]),Color(col,a))
		c.draw_line(l,h,Color(WHITE,0.86*a),1,true)
		c.draw_line(l,top,Color(WHITE,(0.25+light*0.7)*a),1,true)
		if light>0.48: star(c,l,r*0.68,Color(WHITE,a*light))


static func lens(c: CanvasItem,p: Vector2,r: float,key: String,a: float) -> void:
	var code := 0.0 if key=="shadow_ball" else (1.0 if key=="focus_blast" else 0.5)
	c.draw_rect(Rect2(p-Vector2.ONE*r*1.75,Vector2.ONE*r*3.5),Color(1,1,code,a))


static func core(c: CanvasItem,p: Vector2,r: float,key: String,age: int,a: float) -> void:
	if r<0.5 or a<=0.01: return
	if volume(c):
		if key not in BEAMS: lens(c,p,r,key,a)
		return
	var phase := age*0.24
	var col := Color(TINT[key],a)
	match key:
		"shadow_ball":
			for j in 5:
				var pts := PackedVector2Array()
				for i in 15:
					var u := i/14.0
					var angle := phase+j*TAU/5+u*1.86+sin(phase+u*5)*0.13
					pts.append(p+Vector2.from_angle(angle)*r*(1.41-0.63*u))
				c.draw_polyline(pts,Color("#561382",0.33*a),r*0.08+0.4,true)
				c.draw_polyline(pts.slice(6,14),Color(col,a*0.8),1,true)
		"focus_blast":
			for j in 3:
				var tilt := phase*0.47+j*PI/3.0
				ring(c,p,r*1.09,tilt,0.4+0.17*sin(phase+j),col,phase*2+j,true,1.5)
				star(c,p+Vector2.from_angle(tilt)*r*1.06,r*0.25,Color(WHITE,a))
		"power_gem":
			gem(c,p,r,phase,a)
		"flash_cannon":
			for i in 7: c.draw_circle(p,r*(1.4-i*0.15),Color(col,0.14*a))
			c.draw_circle(p,r*0.49,Color(WHITE,a))
			star(c,p,r*1.36,Color(WHITE,a))
		"psychic":
			for near in [false,true]:
				for j in 3:
					ring(c,p,r,phase*0.31+j*PI/3,0.43+0.18*sin(phase+j),col,phase+j,near)
			star(c,p,r*0.28,Color(WHITE,a*0.86))


static func charge(c: CanvasItem,v: Arena,f,target,key: String,age: int,t: float) -> void:
	var place := Aura.charge_point(f,target)
	var k := v.screen_scale(place)
	var p := v.screen_point(place,f.height+Energy.HEIGHT)
	var from := v.screen_point(f.position,f.height+Energy.HEIGHT)
	var radius := Aura.charge_radius(t)*k*float(RAD[key])/Energy.RADIUS
	var col: Color = TINT[key]
	var phase := age*0.22
	var focus := key=="focus_blast"
	if focus: radius*=1.0-0.17*smoothstep(0.84,1,t)
	core(c,p,radius,key,age,smoothstep(0,0.22,t))
	if volume(c): return
	if key=="power_gem":
		for i in 5:
			var ray := Vector2.from_angle(phase*0.59+i*TAU/5)
			var q := p+ray*k*(82-44*t)
			gem(c,q,k*(13+11*t),phase+i,t)
			c.draw_line(q,q.lerp(p,smoothstep(0.35,0.9,t)),Color(PRISM[i],t*0.93),1.4,true)
	elif key=="psychic":
		for j in 3:
			Psy._draw_local(c,from.lerp(p,0.45+j*0.12),Vector2.RIGHT,j,136*k,18*k,phase*3,t*0.7,k)
	else:
		for i in 19:
			var u := fposmod(t*1.48+noise(i),1)
			var ray := Vector2.from_angle(i*2.4+phase*0.32)
			var q := p.lerp(from,1-u) if key=="flash_cannon" else p
			q += ray*(1-u)*(83 if key=="flash_cannon" else 155)*k
			c.draw_line(q,q+ray*(1-u)*28*k,Color(col,sin(PI*u)),1.6,true)
		if key=="flash_cannon" or focus:
			for j in 2:
				var r := (115+38*j)*(1-t)*k
				ring(c,p,r,phase*0.4+j,0.67,Color(col,t),phase,true)
				ring(c,p,r,phase*0.4+j,0.67,Color(col,t),phase,false)
		if focus:
			var foot := v.screen_point(f.position,f.height)
			for near in [false,true]: ring(c,foot,(70+40*t)*k,0,0.29,Color(col,t),phase,near)
			for i in 11:
				var u := fposmod(phase*0.18+noise(i),1)
				var q := foot+Vector2((noise(i+4)-0.5)*109,-u*112)*k
				c.draw_line(q,q+Vector2.UP*24*k,Color(col,sin(PI*u)),1.6,true)


# The illuminated segment ends at the real projectile, never at its target.
static func beam(c: CanvasItem,points: PackedVector2Array,key: String,k: float,age: int) -> void:
	if points.size()<2: return
	var steel := key=="flash_cannon"
	var width := (78 if steel else 42)*k
	var col: Color = TINT[key]
	for layer in 7:
		var w := width*(1.5-layer*0.22)
		c.draw_polyline(points,Color(col,0.055+0.021*layer),maxf(1,w),true)
	var phase := age*0.54
	if steel:
		c.draw_polyline(points,Color("#657aaa"),width*0.68,true)
		c.draw_polyline(points,Color("#ceefff"),width*0.5,true)
	else:
		for j in 4:
			var stripe := PackedVector2Array()
			for i in points.size():
				var d := points[maxi(0,i-1)].direction_to(points[mini(i+1,points.size()-1)])
				var offset := sin(i*0.28+j*1.5-phase)*0.45*width
				stripe.append(points[i]+d.orthogonal()*offset)
			c.draw_polyline(stripe,Color(PRISM[j],0.84),maxf(1,k*7),true)
	c.draw_polyline(points,WHITE,width*0.25,true)
	for j in (4 if steel else 9):
		var u := fposmod(age*0.057+j*(0.25 if steel else 0.111),1)
		var f := u*(points.size()-1)
		var i := mini(int(f),points.size()-2)
		var q := points[i].lerp(points[i+1],f-i)
		var d := points[i].direction_to(points[i+1])
		if steel:
			for near in [false,true]:
				ring(c,q,width*(0.65+u*0.21),d.angle()+PI/2,0.28,Color(WHITE,sin(PI*u)),phase,near,1.35)
		else:
			var ray := d.orthogonal()*(-1 if j%2 else 1)
			var glint := q+ray*k*(29+noise(j)*36)*sin(PI*u)
			c.draw_line(q,glint,Color(PRISM[j%5],0.6*sin(PI*u)),1,true)
			star(c,glint,(7+12*noise(j))*k,Color(WHITE,sin(PI*u)))


static func _draw_path(c: CanvasItem,v: Arena,shot: Dictionary,p: Vector2,length: float,key: String,k: float,age: int) -> void:
	var points := PackedVector2Array([p])
	for j in range(1,23):
		var sample: Dictionary = shot.path.sample(shot.path.length-length*j/22.0)
		var q := v.screen_point(sample.point,Energy.HEIGHT+float(sample.height))
		if points[-1].distance_to(q)>0.4: points.append(q)
	beam(c,points,key,k,age)


static func flight(c: CanvasItem,v: Arena,shot: Dictionary,age: int) -> void:
	var key: String = shot.move.volley_fx
	var point := Aura.flight_point(shot,age)
	var k := v.screen_scale(point)
	var h := Energy.HEIGHT+float(shot.height)
	var p := v.screen_point(point,h)
	var d := Psy._axis(v,point,shot.direction,h)
	var r := float(RAD[key])*k*Aura.flight_radius(age)/Aura.RADIUS
	var length := minf(shot.path.length,530 if key=="flash_cannon" else 337)
	if volume(c):
		core(c,p,r,key,age,1)
		return
	var col: Color = TINT[key]
	if key in BEAMS:
		_draw_path(c,v,shot,p,length,key,k,age)
	elif key=="psychic":
		for j in 3:
			var gap := 58+j*65
			if gap>length: break
			var sample: Dictionary = shot.path.sample(shot.path.length-gap)
			var q := v.screen_point(sample.point,Energy.HEIGHT+float(sample.height))
			var tilt := d.angle()+PI/2+0.2*Psy._signal(j,age*0.5)
			for near in [false,true]:
				ring(c,q,r*(0.83-j*0.14),tilt,0.34,Color(Psy.COLORS[j],0.86-j*0.15),age*0.31,near)
	else:
		var shadow := key=="shadow_ball"
		for j in 21:
			var u := fposmod(age*0.053+noise(j),1)
			var gap := float(RAD[key])*0.71+u*186
			if gap>length: continue
			var sample: Dictionary = shot.path.sample(shot.path.length-gap)
			var q := v.screen_point(sample.point,Energy.HEIGHT+float(sample.height))
			q += d.orthogonal()*sin(j*2.4+u*3.4)*r*(0.58+u*0.32)
			if shadow:
				Mist._draw_cloud(c,q,Vector2(2.05,1.12)*r*(1-u*0.55),d.angle()+sin(age*0.13+j)*0.25,Color("#240538"),0.68*(1-u))
				c.draw_line(q,q+d*34*k,Color(col,(1-u)*0.7),1.3,true)
			else:
				c.draw_line(q,q+d*(16+noise(j)*58)*k,Color(col,1-u),k*5,true)
	core(c,p,r,key,age,1)


static func held(c: CanvasItem,v: Arena,shot: Dictionary,p: Vector2,d: Vector2,k: float,age: int) -> void:
	var key: String = shot.move.volley_fx
	var r := float(RAD[key])*k*(0.86+0.073*sin(age*0.33))
	var center := p-d*r*0.76
	if key in BEAMS:
		center=p-d*r*0.27
		if not volume(c):
			_draw_path(c,v,shot,p,minf(shot.path.length,530 if key=="flash_cannon" else 337),key,k,age)
	core(c,center,r,key,age,1)
	if volume(c): return
	var col: Color = TINT[key]
	for i in 14:
		var u := fposmod(age*0.059+noise(i),1)
		var ray := d.orthogonal().rotated(sin(i)*0.53)*(-1 if i%2 else 1)
		var q := p+ray*u*113*k
		if key=="power_gem":
			star(c,q,10*k,Color(PRISM[i%5],1-u))
		else:
			c.draw_line(q,q+ray*16*k,Color(col,1-u),1.2,true)


static func impact(c: CanvasItem,v: Arena,b: Dictionary,age: int,t: float,a: float) -> void:
	var key: String = b.style
	var point: Vector2 = b.position
	var lift := float(b.height)
	var mind := key=="psychic"
	var shade := key=="shadow_ball"
	if mind and is_instance_valid(b.victim):
		point=b.victim.position
		lift=b.victim.height+34*b.victim.sprite_scale
	var p := v.screen_point(point,lift)
	var k := v.screen_scale(point)
	var d := Psy._axis(v,point,b.direction,lift)
	var col: Color = TINT[key]
	var u := smoothstep(0.0,1.0,clampf((t-0.22)/0.78,0,1)) if mind or shade else t
	var grow := 1.0-pow(1-u,3)
	var radius := k*float(RAD[key])
	var pinch := 1-0.65*smoothstep(0,0.24,t)+1.19*grow
	if volume(c):
		if key not in BEAMS:
			lens(c,p,radius*(pinch if shade or mind else 1.0+grow),key,a*(1-u))
		return
	if mind or shade:
		core(c,p,radius*pinch,key,age,a)
		if t<0.22: return
	if key=="power_gem":
		gem(c,p,(67-52*grow)*k,age*0.3,a)
	elif key=="flash_cannon":
		c.draw_line(p-d*60*k,p+d*(40+140*grow)*k,Color(WHITE,a*0.76),maxf(1,k*18*a),true)
		star(c,p,111*k*a,Color(WHITE,a))
	elif key=="focus_blast":
		star(c,p,157*k*a,Color(WHITE,a))
	if not shade:
		for i in 2:
			var r := k*(19+grow*(213 if key=="focus_blast" else 131))*(1-0.27*i)
			for near in [false,true]:
				ring(c,p,r,d.angle()+PI/2,0.5+i*0.4,Color(col,a),age*0.37,near,1.9)
	for i in 19:
		var ray := Vector2.from_angle(i*2.4)
		var q := p+ray*k*(23+grow*(73+noise(i)*87))
		if key=="power_gem":
			c.draw_line(p,q,Color(PRISM[i%5],a*0.49),1.3,true)
			gem(c,q,(8+noise(i)*15)*k,age*0.23+i,a)
		elif shade:
			Mist._draw_cloud(c,q,Vector2(115,69)*k*(0.54+noise(i)),ray.angle()+grow*1.7,Color("#290742"),a*0.76)
			c.draw_line(q,q+ray.rotated(0.49)*22*k,Color(col,a),1.8,true)
		elif mind:
			star(c,q,13*k,Color(col,a))
		else:
			var len := (24+noise(i)*34)*k
			Aura.draw_shard(c,q-ray*len,q,ray,len,ray.orthogonal()*3*k,k,Color(col,a),Color(WHITE,a))


static func fade(c: CanvasItem,v: Arena,b: Dictionary,t: float) -> void:
	if b.storm in BEAMS: return
	var k := v.screen_scale(b.position)
	var p := v.screen_point(b.position,b.height)
	lens(c,p,float(RAD[b.storm])*k*(1.5-0.5*t),b.storm,t*t)


static func barrier(c: CanvasItem,v: Arena,b: Dictionary) -> void:
	var f = b.owner_fighter
	if not is_instance_valid(f): return
	var k := v.screen_scale(f.position)
	var p := v.screen_point(f.position,f.height+32*f.sprite_scale)
	var t := 1.0-float(b.left)/float(b.max)
	var radius := (56+14*t)*k
	var col: Color = TINT[b.style]
	var a := 1-smoothstep(0.38,0.95,t)
	c.draw_circle(p,radius,Color(col,0.2*a))
	for near in [false,true]: ring(c,p,radius,0,0.94,Color(col,a),t*6,near)
	for i in 9:
		var ray := Vector2.from_angle(i*TAU/9+0.31)
		var mid := p+ray.rotated(0.22)*radius*0.5
		var tip := p+ray*radius
		if t<0.58:
			c.draw_polyline(PackedVector2Array([p+ray*radius*0.19,mid,tip]),Color(WHITE,a),1,true)
		else:
			var u := (t-0.58)/0.42
			var q := tip+ray*12*k*u+Vector2.DOWN*78*k*u*u
			Energy._draw_leaf(c,q,i-u*3,13*k,Color(col,1-u))

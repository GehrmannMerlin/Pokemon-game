extends RefCounted

const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const Storm = preload("res://scenes/playtest/leaf_storm_effect.gd")
const Fire = preload("res://scenes/playtest/elemental_melee.gd")
const Leaves = preload("res://scenes/playtest/magical_leaf_effect.gd")
const Seed = preload("res://scenes/playtest/seed_bomb_effect.gd")
const Water = preload("res://scenes/playtest/water_gun_effect.gd")
const SEEDS = preload("res://assets/pokemon/vfx/seed-bomb-frames.png")
const DROPS = preload("res://assets/pokemon/vfx/water-gun-frames.png")
const WARP = preload("res://scenes/playtest/volley_warp.gdshader")
const Arcane = preload("res://scenes/playtest/arcane_effect.gd")
const Wind = preload("res://scenes/playtest/wind_effect.gd")
const SludgeArt = preload("res://scenes/playtest/sludge_volley_art.gd")
const ResonanceArt = preload("res://scenes/playtest/resonance_volley_art.gd")
const PsychoCutArt = preload("res://scenes/playtest/psycho_cut_art.gd")
const SHOWCASE_KEYS := ["sludge_bomb", "sludge_wave", "bug_buzz", "psybeam", "psycho_cut"]
const VOLUMES := ["shadow_ball","focus_blast","psychic","heat_wave","hurricane","twister","gust","icy_wind","air_slash"]
const LIFE := {"sludge_bomb":16,"sludge_wave":18,"bug_buzz":16,"psybeam":16,"psycho_cut":16,"shadow_ball":23,"focus_blast":22,"power_gem":20,"flash_cannon":16,"psychic":25,"gust":15,"twister":20,"icy_wind":24,"air_slash":15,"ember":16,"heat_wave":22,"brine":21,"bubble_beam":23,"bullet_seed":10,"razor_leaf":16,"hurricane":31}
const HOT := Color("#ff7734")
const GOLD := Color("#ffdf72")
const ICE := Color("#a2fff9")
const FOAM := Color("#f4ffff")
const WAVE := Color("#349df2")
const GRASS := Color("#aefa50")
const WIND := Color("#69efdc")



# These styles use the same geometry for battle drawing and the trace replay.
static func showcase_cast(view: Arena, f, key: String, age: int, t: float, target) -> Array:
	var h: float = f.height + 32.0 * f.sprite_scale
	var aim: Vector2 = f.facing
	if is_instance_valid(target) and not f.position.is_equal_approx(target.position):
		aim = f.position.direction_to(target.position)
	return _showcase(key).cast(key, view.screen_point(f.position, h), axis(view, f.position, h, aim),
		view.screen_scale(f.position), clampf(t, 0.0, 1.0), age)


static func showcase_flight(view: Arena, shot: Dictionary, age: int) -> Array:
	var key: String = shot.move.volley_fx
	var point: Vector2 = shot.position
	var h := float(shot.height) + 34.0
	var p := view.screen_point(point, h)
	if key == "psybeam" and shot.has("psybeam_origin"):
		return showcase_psybeam(view, shot, p, age)
	var heading: Vector2 = shot.direction
	var k := view.screen_scale(point)
	var tail_world := clampf(float(shot.get("showcase_travel", 0.0)), 0.0, 220.0)
	var tail := p.distance_to(view.screen_point(point - heading * tail_world, h))
	return _showcase(key).flight(key, p, axis(view, point, h, heading), k, age, tail)


static func showcase_psybeam(view: Arena, shot: Dictionary, tip: Vector2, age: int) -> Array:
	var origin: Vector2 = shot.psybeam_origin
	var start := view.screen_point(origin, float(shot.psybeam_lift))
	return ResonanceArt.stream(start, tip, view.screen_scale(origin), age)


static func showcase_event(view: Arena, b: Dictionary) -> Array:
	var key: String = b.style
	var age := int(b.max) - int(b.left)
	var t := clampf(float(age) / maxf(1.0, float(b.max)), 0.0, 1.0)
	var p := view.screen_point(b.position, b.height)
	var d := axis(view, b.position, b.height, b.direction)
	var k := view.screen_scale(b.position)
	match b.kind:
		"psybeam_stream_end":
			var origin: Vector2 = b.psybeam_origin
			var start := view.screen_point(origin, float(b.psybeam_lift))
			var retract := smoothstep(0.24, 1.0, t)
			return ResonanceArt.stream(start, p.lerp(start, retract), view.screen_scale(origin), age,
				1.0 - smoothstep(0.08, 1.0, t), lerpf(1.0, 0.40, retract))
		"volley_hit":
			if key == "psycho_cut":
				return PsychoCutArt.impact(key, p, d, k, t, age, b.get("critical", false))
			return _showcase(key).impact(key, p, d, k, t, age)
		"volley_showcase_fade": return _showcase(key).fade(key, p, d, k, t, age)
		"volley_showcase_status":
			var victim = b.get("victim")
			if not is_instance_valid(victim) or not victim.visible or victim.hp <= 0:
				return []
			var point: Vector2 = victim.position
			return _showcase_status(key, view.screen_point(point, victim.height + 31.0 * victim.sprite_scale),
				view.screen_scale(point), t)
	return []


static func _showcase(key: String) -> GDScript:
	if key == "psycho_cut": return PsychoCutArt
	return SludgeArt if key in ["sludge_bomb", "sludge_wave"] else ResonanceArt


static func _showcase_status(key: String, p: Vector2, k: float, t: float) -> Array:
	var ops: Array = []
	var a := sin(PI * t)
	if key == "bug_buzz":
		for i in 2:
			var at := p + Vector2((i * 2 - 1) * 26.0, -26.0 + 47.0 * t) * k
			var c := Color(0.44, 0.80, 0.30, a)
			for side: float in [-1.0, 1.0]:
				ops.append({"kind": "line", "a": at + Vector2(9.0 * side, -7.0) * k,
					"b": at + Vector2.DOWN * 3.0 * k, "color": c, "width": maxf(1.0, 3.0 * k)})
	elif key in ["sludge_bomb", "sludge_wave"]:
		for i in 6:
			var r := (4.0 + float(i % 3) * 1.8) * k * a
			if r < 0.55: continue
			var at := p + Vector2((i - 2.5) * 11.0 + sin(t * 7.0 + i) * 6.0,
				7.0 - t * (43.0 + (i % 3) * 12.0)) * k
			var pts := PackedVector2Array()
			for n in 8: pts.append(at + Vector2.from_angle(float(n) * TAU / 8.0) * r)
			ops.append({"kind": "poly", "points": pts, "color": Color(0.64, 0.22, 0.77, a * 0.88)})
			ops.append({"kind": "line", "a": at + Vector2(-0.55, -0.40) * r, "b": at + Vector2(0.2, -0.70) * r,
				"color": Color(0.92, 0.71, 1.0, a * 0.83), "width": maxf(1.0, 2.0 * k)})
	return ops


static func paint_showcase(c: CanvasItem, ops: Array) -> void:
	for op in ops:
		if op.kind == "poly":
			c.draw_colored_polygon(op.points, op.color)
		elif op.kind == "line":
			c.draw_line(op.a, op.b, op.color, op.width, false)


static func noise(i: int) -> float:
	return fposmod(sin(i*82.13+0.79)*43758.54,1.0)


static func axis(view: Arena, p: Vector2, h: float, dir: Vector2) -> Vector2:
	var d := view.screen_point(p,h).direction_to(view.screen_point(p+dir*65,h))
	return Vector2.RIGHT if d.is_zero_approx() else d


static func fleck(c: CanvasItem, p: Vector2, d: Vector2, r: float, col: Color) -> void:
	if r<0.65 or col.a<0.025: return
	var u := d*r
	var v := u.orthogonal()*0.42
	c.draw_colored_polygon(PackedVector2Array([p+u,p+v,p-u,p-v]),col)


# Tapered crescent, drawn in projected pixels. A narrow highlight rides its leading edge.
static func crescent(c: CanvasItem, p: Vector2, d: Vector2, r: float, depth: float, col: Color) -> void:
	var n := d.orthogonal()
	var pts := PackedVector2Array()
	for i in 19:
		var s := (i-9)/9.0
		pts.append(p+n*r*s-d*r*0.48*s*s)
	for i in range(17,0,-1):
		var s := (i-9)/9.0
		pts.append(p+n*r*s-d*(r*0.48*s*s+depth*(1-s*s)))
	c.draw_colored_polygon(pts,col)
	c.draw_polyline(pts.slice(2,17),Color(FOAM,col.a*0.88),1.1)


static func bubble(c: CanvasItem, p: Vector2, r: float, a: float) -> void:
	r = maxf(1.6,r)
	c.draw_circle(p,r,Color("#409dff",0.38*a))
	c.draw_arc(p,r,0,TAU,16,Color(ICE,a),1.0)
	c.draw_arc(p,r*0.82,0.35,1.95,8,Color("#ffb9fc",a),1.3)
	c.draw_arc(p,r*0.82,1.95,2.8,5,Color("#ffffb2",a),1.0)
	c.draw_circle(p-Vector2(0.36,0.4)*r,maxf(0.9,r*0.22),Color(FOAM,a))


static func leaf(c: CanvasItem, p: Vector2, angle: float, r: float, a: float) -> void:
	var d := Vector2.from_angle(angle)
	Leaves._draw_leaf(c,p,d,Vector2(2.8,1.65)*r,false,a)
	c.draw_line(p-d*r*0.82,p+d*r*0.83,Color(GRASS,a),1.1)


static func cast(c: CanvasItem, view: Arena, f, key: String, age: int, t: float, target) -> void:
	if key in SHOWCASE_KEYS:
		paint_showcase(c, showcase_cast(view, f, key, age, t, target))
		return
	if key in Arcane.KEYS:
		Arcane.charge(c,view,f,target,key,age,t)
		return
	if key in Wind.KEYS:
		Wind.charge(c,view,f,key,age,t)
		return
	var k := view.screen_scale(f.position)
	var h: float = f.height+34*f.sprite_scale
	var d := axis(view,f.position,h,f.facing)
	var center := view.screen_point(f.position,h)
	var p: Vector2 = center+d*38*k*f.sprite_scale
	var radius := (55-34*t)*k
	match key:
		"ember":
			for i in 8:
				var ray := Vector2.from_angle(i*TAU/8+age*0.1)
				fleck(c,p+ray*radius,ray,6*k,GOLD)
			Fire.Fire.draw_flame(c,p,Vector2(68,78)*k*t,0,age,1)
		"bubble_beam","brine":
			for i in 6:
				var ray := Vector2.from_angle(i*TAU/6+age*0.23)
				if key == "bubble_beam":
					bubble(c,p+ray*radius*(0.55+noise(i)),(7+i*2)*k,0.95)
				else:
					fleck(c,p+ray*radius,ray,10*k,FOAM)
			if key == "brine":
				Water._draw_cel(c,DROPS,age%4,p,Vector2.ONE*95*k*t,0)
		"bullet_seed","razor_leaf":
			for i in (5 if key=="razor_leaf" else 3):
				var angle := age*0.2+i*TAU/5
				var q := center+Vector2.from_angle(angle)*k*76 if key=="razor_leaf" else p+Vector2.from_angle(angle)*radius
				leaf(c,q,angle+1.1,k*(19 if key=="razor_leaf" else 10),t)
				fleck(c,q,d,9*k*t,FOAM)
		"heat_wave","hurricane":
			var foot: Vector2 = f.position+f.facing*23.0*f.sprite_scale
			var size := Vector2(lerpf(215,294,t),340*t)*view.screen_scale(foot)
			tornado(c,view.screen_point(foot,f.height+3),d,size,key,age,"",0.48+t*0.52)


static func flight(c: CanvasItem, view: Arena, shot: Dictionary, age: int, weather: String) -> void:
	if shot.move.volley_fx in SHOWCASE_KEYS:
		paint_showcase(c, showcase_flight(view, shot, age))
		return
	var h := float(shot.height)+34
	var k := view.screen_scale(shot.position)
	var p := view.screen_point(shot.position,h)
	var d := axis(view,shot.position,h,shot.direction)
	if shot.move.volley_fx in Arcane.KEYS:
		Arcane.flight(c,view,shot,age)
		return
	if shot.move.volley_fx in Wind.KEYS:
		Wind.flight(c,view,shot,d,k,age)
		return
	if shot.move.volley_fx in ["heat_wave","hurricane"]:
		var sweep := smoothstep(0,130,shot.path.length)
		var size := Storm.COLUMN_SIZE*k*Vector2(lerpf(0.78,1,sweep),lerpf(0.52,1,sweep))
		tornado(c,view.screen_point(shot.position,shot.height+3),d,size,shot.move.volley_fx,age,weather,1)
		return
	if shot.move.volley_fx=="bubble_beam":
		for i in range(19,-1,-1):
			var dist := i*10.5
			if dist>shot.path.length: continue
			var sample: Dictionary = shot.path.sample(shot.path.length-dist)
			var q := view.screen_point(sample.point,sample.height+34)
			q += d.orthogonal()*sin(i*2.36+age*0.42)*(12+noise(i)*13)*k
			bubble(c,q,(8+noise(i)*12)*k,1.0-dist/320.0)
		return
	var gap: float = shot.position.distance_to(shot.target.position)
	body(c,p,d,k,shot.move.volley_fx,age,false,weather,smoothstep(0,240,gap))


static func body(c: CanvasItem, p: Vector2, d: Vector2, k: float, key: String, age: int,
		held: bool, weather: String, spread:=1.0) -> void:
	if key in SHOWCASE_KEYS:
		# Held clash fronts stay local rather than projecting a beam through the opponent.
		paint_showcase(c, _showcase(key).flight(key, p - d * 9.0 * k, d, k * 0.77, age, (30.0 if held else 0.0) * k))
		return
	var n := d.orthogonal()
	var phase := age*0.32
	if key in Wind.KEYS:
		Wind.held(c,p,d,k,key,age)
		return
	if key in ["heat_wave","hurricane"]:
		var pressure := 0.5+0.5*sin(phase)
		var size := Storm.COLUMN_SIZE*k*Vector2(lerpf(0.94,0.78,pressure),lerpf(0.88,0.97,pressure))
		tornado(c,p-d*80*k+Vector2.DOWN*16*k,d,size,key,age,weather,1)
		return
	if held: p -= d*(10 if key in ["bullet_seed","ember"] else 32)*k
	match key:
		"ember":
			for i in range(-1,2):
				var q := p+n*(i*23+sin(phase+i)*5)*k-d*absf(i)*25*k
				var size := (1-0.35*absf(i))*k
				Fire.flame(c,q,-d,65*size,15*size,phase+i,1.0)
				Fire.Fire.draw_flame(c,q,Vector2(51,67)*size,d.angle()-PI/2,age+i,1.0)
			for i in 10:
				var t := fposmod(age*0.07+noise(i),1.0)
				fleck(c,p-d*t*106*k+n*(noise(i+22)-0.5)*65*k,d,(10-7*t)*k,Color(GOLD,1-t))
		"brine":
			for i in 2:
				var strip := PackedVector2Array()
				for j in 19:
					strip.append(p-d*j*7*k+n*sin(j*0.48+phase+i*PI)*(17+j*0.5)*k)
				c.draw_polyline(strip,Color(WAVE,0.79),10*k)
				c.draw_polyline(strip,ICE,3*k)
			Water._draw_cel(c,DROPS,4+age%4,p,Vector2(118,110)*k,d.angle())
			crescent(c,p+d*28*k,d,32*k,10*k,FOAM)
			for i in 12:
				var t := fposmod(noise(i)+age*0.065,1.0)
				fleck(c,p-d*t*137*k+n*(noise(30+i)-0.5)*86*k,Vector2.from_angle(phase+i),9*k,FOAM)
		"bubble_beam":
			for i in 22:
				var t := fposmod(noise(i)+age*0.032,1)
				var q := p+d*(30-128*t*t)*k+n*(noise(40+i)-0.5)*(96-61*t)*k
				bubble(c,q,(7+noise(i+13)*12)*k,1-t*0.55)
		"bullet_seed":
			for i in range(-1,2):
				var q := p+n*i*9*k
				c.draw_line(q-d*96*k,q,Color(GRASS,0.46),4*k)
			c.draw_line(p-d*86*k,p-d*10*k,Color(GOLD,0.66),6*k)
			c.draw_line(p-d*57*k,p-d*10*k,FOAM,2*k)
			Seed._draw_cel(c,SEEDS,4+(age >> 1)%4,p,68*k,d.angle())
			fleck(c,p+d*15*k,n,11*k,FOAM)
		"razor_leaf":
			for i in range(-2,3):
				var v := float(i)
				var q := p+n*(v*31*spread+sin(phase+i)*6)*k-d*absf(v)*26*k
				var a := phase*1.8+i*1.6
				if held: q = p+Vector2.from_angle(a)*36*k
				c.draw_line(q-d*53*k,q,Color(GRASS,0.55),3*k)
				crescent(c,q+Vector2.from_angle(a)*17*k,Vector2.from_angle(a),21*k,6*k,GRASS)
				leaf(c,q,a+1.3,18*k,1)
	if held:
		for i in 9:
			var t := fposmod(phase*0.15+noise(i),1.0)
			var ray := n.rotated(sin(i*12.4)*0.65)*(-1 if i%2 else 1)
			var col := GOLD if key=="ember" else (GRASS if key in ["razor_leaf","bullet_seed"] else ICE)
			fleck(c,p+d*25*k+ray*95*k*t,ray,k*11*(1-t),Color(col,1-t))


static func impact(c: CanvasItem, view: Arena, b: Dictionary) -> void:
	if b.style in SHOWCASE_KEYS:
		paint_showcase(c, showcase_event(view, b))
		return
	var age := int(b.max)-int(b.left)
	var t := age/float(b.max)
	var a := 1-smoothstep(0.35,1,t)
	var p := view.screen_point(b.position,b.height)
	if b.style in Arcane.KEYS:
		Arcane.impact(c,view,b,age,t,a)
		return
	if b.style in Wind.KEYS:
		Wind.impact(c,view,b,age,t,a)
		return
	if b.style in ["heat_wave","hurricane"]:
		var point: Vector2 = b.position
		var lift := float(b.height)
		if is_instance_valid(b.get("victim")):
			point = b.victim.position
			lift = b.victim.height
		var foot := view.screen_point(point,lift+3)
		var size := Storm.COLUMN_SIZE*view.screen_scale(point)*(0.96+0.17*smoothstep(0,0.45,t))
		foot.y -= size.y*smoothstep(0.55,1,t)*0.22
		tornado(c,foot,axis(view,point,lift,b.direction),size,b.style,age+7,b.weather,a)
		return
	var d := axis(view,b.position,b.height,b.direction)
	var k := view.screen_scale(b.position)
	var expand := 1.0-pow(1.0-t,3)
	match b.style:
		"ember":
			for i in 9:
				var ray := Vector2.from_angle(i*2.4)
				var q := p+ray*(24+noise(i)*72)*expand*k
				Fire.flame(c,q,Vector2.UP.rotated(sin(i)*0.7),k*(21+noise(i)*32),9*k,age*0.5+i,a)
				fleck(c,q+ray*16*k,ray,9*k,Color(GOLD,a))
		"brine":
			if b.strong: k*=1.5
			Water._draw_cel(c,DROPS,8+mini(5,int(t*6)),p,Vector2.ONE*195*k,d.angle(),Color(FOAM,a))
			for i in (2 if b.strong else 1):
				var u := maxf(0,t-i*0.19)
				c.draw_arc(p,(18+83*(1-pow(1-u,3)))*k,0,TAU,32,Color(ICE,a),maxf(1,6*k*a))
			for i in (23 if b.strong else 10):
				var ray := Vector2.from_angle(i*2.4)
				var q := p+ray*expand*(64+noise(i)*54)*k+Vector2.DOWN*t*t*63*k
				fleck(c,q,ray,16*k,Color(WAVE,a))
				fleck(c,q,ray,12*k,Color(FOAM,a))
		"bubble_beam":
			for i in 19:
				var q := p+Vector2.from_angle(i*2.4)*(26+noise(i)*53)*k*(0.5+expand)-Vector2.DOWN*t*42*k
				var r := k*(8+noise(i+4)*16)
				var u := (t-0.06-noise(i+9)*0.6)*3.2
				if u<0:
					bubble(c,q,r,1)
				elif u<1:
					c.draw_arc(q,r*(1+u),0,TAU,14,Color(FOAM,1-u),1.6)
					for j in 4:
						var ray := Vector2.from_angle(j*PI/2+i)
						fleck(c,q+ray*r*(1+2*u),ray,6*k,Color(ICE,1-u))
		"bullet_seed":
			Seed._draw_cel(c,SEEDS,12+mini(3,int(t*4)),p,89*k,age*0.1,Color(FOAM,a))
			for i in 8:
				var ray := Vector2.from_angle(i*2.4)
				fleck(c,p+ray*(9+expand*47)*k,ray,16*k,Color(GRASS if i%2 else GOLD,a))
		"razor_leaf":
			for i in [-1,1]:
				var dir := Vector2.from_angle(i*0.82)
				var q := p+dir.orthogonal()*k*18
				crescent(c,q,dir.orthogonal(),(62+41*expand)*k,14*k,Color(GRASS,a))
			for i in 12:
				var ray := Vector2.from_angle(i*2.4)
				leaf(c,p+ray*expand*(54+65*noise(i))*k,i+age*0.39,k*11,a)


static func slow(c: CanvasItem, view: Arena, b: Dictionary) -> void:
	var f = b.owner_fighter
	if not is_instance_valid(f): return
	var k := view.screen_scale(f.position)
	var p := view.screen_point(f.position,f.height)
	var t := 1-float(b.left)/float(b.max)
	for side in [-1,1]:
		for i in 2:
			var u := fposmod(t*1.35+0.5*i,1)
			var q := p+Vector2(side*38,-52+51*u)*k
			var a := sin(PI*u)*(1-t*t)
			c.draw_polyline(PackedVector2Array([q-Vector2(12,12)*k,q,q+Vector2(12,-12)*k]),Color(ICE,a),3)
			bubble(c,q-Vector2(0,18)*k,6*k,a)


# Leaf Storm's projected footprint and tilt are shared by the volume and its airborne particles.
static func tornado(c: CanvasItem, foot: Vector2, d: Vector2, size: Vector2, key: String,
		age: int, weather: String, opacity: float) -> void:
	if opacity<0.01 or size.y<2: return
	var hot := key=="heat_wave"
	var lean := Storm._lean(d,age)*0.67
	var phase := age*0.23
	if c.material is ShaderMaterial and c.material.shader==WARP:
		c.draw_set_transform(foot,lean,Vector2(Storm._side(d),1))
		c.draw_rect(Rect2(-size*Vector2(0.62,0.98),size*Vector2(1.24,1.11)),Color(float(hot),0,0,opacity))
		c.draw_set_transform(Vector2.ZERO)
		return
	var k := size.x/Storm.COLUMN_SIZE.x
	var tint: Color = {"rain":Color("#8acfff"),"sand":Color("#ffcc81"),"snow":FOAM,"sun":GOLD}.get(weather,ICE)
	for i in (42 if hot or weather!="" else 15):
		var h := fposmod(age*(0.018+noise(i)*0.017)+noise(i+60),1)
		var orbit := i*2.4-phase+h*2.7
		var offset := Storm._orbit_offset(h,orbit,size)
		offset.x *= 1.06+noise(i+15)*0.25
		var pos := foot+offset.rotated(lean)
		var ray := Vector2(sin(orbit),-0.48).normalized()
		var fade := opacity*(1-smoothstep(0.72,1,h))*(0.42+0.48*noise(i+54))
		if not hot and weather=="rain": ray = Vector2.DOWN
		c.draw_line(pos,pos+ray*(4+noise(i)*10)*k,Color(GOLD if hot else tint,fade),1.0)

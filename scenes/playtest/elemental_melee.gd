extends RefCounted

const Punch = preload("res://scenes/playtest/punch_effect.gd")
const Fang = preload("res://scenes/playtest/fang_effect.gd")
const Fire = preload("res://scenes/playtest/blaze_kick_effect.gd")
const Ice = preload("res://scenes/playtest/ice_beam_effect.gd")
const E = preload("res://scenes/playtest/electric_effect.gd")
const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const LIFE := {"fire_punch":22, "ice_punch":23, "fire_fang":20, "bite":10, "crunch":21}
const PURPLE := Color("#ad52fd")
const INK := Color("#291339")
const FROST := Color("#94eeff")


# Three nested, wind-swept flame tongues behind the shared pixel art.
static func flame(c: CanvasItem, base: Vector2, direction: Vector2, length: float,
		width: float, phase: float, opacity: float) -> void:
	var n := direction.orthogonal()
	for i in 3:
		var w := width * (1.0 - 0.26*i)
		var h := length * (1.0 - 0.23*i)
		var tip := base + direction*h + n*w*sin(phase)*0.86
		var mid := base + direction*h*0.48 - n*w*0.32*sin(phase)
		var points := PackedVector2Array([base-n*w, mid-n*w*0.62, tip,
			mid+n*w*0.61, base+n*w])
		c.draw_colored_polygon(points,Color([Fire.SCARLET,Fire.ORANGE,Fire.GOLD][i],opacity))


static func fist(c: CanvasItem, p: Vector2, back: Vector2, axis: Vector2, size: float,
		t: float, strike: float, age: int, key: String) -> void:
	var fire := key == "fire_punch"
	var palette := "fire" if fire else "ice"
	if strike > 0:
		for i in [0.25, 0.58]:
			Punch.draw(c, back.lerp(p,i), axis, size, 0.32, palette)
	if fire:
		for j in range(-1, 2):
			flame(c,p+Vector2.RIGHT*j*size*0.27,Vector2.UP,size*(1.18-absf(j)*0.29),size*0.28,age*0.44+j,t)
		Fire.draw_flame(c, p + Vector2.UP * size * 0.32, Vector2(1.45, 1.95) * size, axis.x * -0.4, age >> 1, t)
	else:
		for i in 6:
			var v := Vector2.from_angle(i * PI / 3 + age * 0.09)
			Ice.draw_block(c, p + v * size * (0.94 - 0.59*t), size * 0.21, size * 0.28, v.angle()+PI/2, t)
	Punch.draw(c,p,axis,size,0.48 + t * 0.52,palette)
	if not fire:
		for i in range(-1,2):
			Ice.draw_block(c,p + (axis * 0.33 + axis.orthogonal() * i * 0.21) * size,
				size * 0.19, size * 0.24, axis.angle()+PI/2, t)


static func jaws(c: CanvasItem, p: Vector2, axis: Vector2, size: float, gap: float,
		t: float, ready: float, age: int, key: String) -> void:
	var heavy := key == "crunch"
	var fire := key == "fire_fang"
	size *= 1.22 if heavy else (1.0 if fire else 0.85)
	if heavy:
		gap *= 1.15
		c.draw_circle(p, size * 0.62, Color(INK, t * 0.34))
		for i in 9:
			var ray := Vector2.from_angle(i * 2.4 + age * 0.07)
			var d := fposmod(age * 0.06 + i * 0.27, 1.0)
			c.draw_rect(Rect2(p + ray * size * (1.1 - d * 0.58), Vector2.ONE * 3), Color(PURPLE, d))
	elif fire:
		for i in [-1,1]:
			var lip: Vector2 = p + Vector2.UP * i * (gap + size * 0.26)
			flame(c,lip,-axis,1.12*size,0.26*size,age*0.47+i,t)
			Fire.draw_flame(c, lip - axis * size * 0.2, size * Vector2(0.78,1.65), axis.angle() - PI/2, (age >> 1)+i, t)
	Fang.draw(c,p,axis,size,gap,0.54+0.46*t,"fire" if fire else key)
	if ready > 0.36 and ready < 0.82:
		for i in [-1,1]:
			var tip := p + Vector2(size * 0.33 * i, gap * i)
			c.draw_line(tip - Vector2.RIGHT*7,tip+Vector2.RIGHT*7,Color.WHITE,1.4)
			c.draw_line(tip - Vector2.UP*5,tip+Vector2.UP*5,Color.WHITE,1.4)


static func wake(c: CanvasItem, view: Arena, b: Dictionary, a: Vector2, end: Vector2,
		axis: Vector2, k: float, t: float) -> void:
	var key: String = b.style
	var side := axis.orthogonal()
	var age := int(b.max)-int(b.left)
	var seed := E.noise(b.position.x + b.position.y * 0.67)
	if key.ends_with("_punch"):
		var offset := (side * 22 - axis * 27) * k
		a += offset
		end += offset
	if key.begins_with("fire"):
		for i in ([0] if key == "fire_punch" else [-1,1]):
			var shift := side * float(i) * (36 - 13*t) * k
			var size := Vector2(50 if i == 0 else 34,94) * k * (0.32 + 0.68*t)
			flame(c,end+shift,-axis,(54+seed*35)*k,(20 if i==0 else 14)*k*t,age+seed,t*0.86)
			Fire.draw_flame(c,a+shift,size,axis.angle()-PI/2,age+int(seed*8),t)
			c.draw_line(a+shift,end+shift,Color(Fire.ORANGE,t),maxf(1, 11*k*t))
			c.draw_circle(a+shift+Vector2(0,-seed*age*3),1.5,Color(Fire.GOLD,t))
	elif key == "ice_punch":
		c.draw_circle(a, 22*k, Color(FROST,t*0.25))
		c.draw_line(a,end,Color(FROST,t*0.78), 10*k)
		Ice.draw_block(c,a + side * (seed-0.5)*60*k,13*k,16*k,age*0.34,t)
		if b.on_floor:
			var ground := view.screen_point(b.position)
			c.draw_line(ground,ground+end-a,Color(FROST,t*0.6),4*k)
			c.draw_line(ground-side*12*k,ground+side*12*k,Color(Color.WHITE,t*0.7),1)
	else:
		var heavy := key == "crunch"
		for i in [-1,1]:
			var shift: Vector2 = side * i * (31 if heavy else 20) * k
			var q := a + shift * t
			var r := end + shift * minf(1,t+1.0/float(b.max))
			c.draw_line(q,r,Color(INK,t*0.92),maxf(1,(29 if heavy else 10)*k*t))
			c.draw_line(q+shift*0.2,r+shift*0.2,Color(PURPLE,t),2)
			if heavy:
				c.draw_rect(Rect2(a+shift*(1.2+seed),Vector2.ONE*4),Color(INK,t))


static func finish(c: CanvasItem, p: Vector2, axis: Vector2, k: float, key: String, age: int, t: float, hit: bool) -> void:
	var alpha := 1.0-smoothstep(0.1,1.0,t)
	var spread := 1.0-pow(1.0-t,3.0)
	var fire := key.begins_with("fire")
	var heavy := key == "crunch"
	var punch := key.ends_with("_punch")
	var fade := 1.0-smoothstep(0.12,0.56,t)
	if punch:
		Punch.draw(c,p-axis*17*k,axis,82*k,fade,"fire" if fire else "ice")
	else:
		Fang.draw(c,p,axis,(112 if heavy else (90 if fire else 76))*k,(t*22-6)*k,fade,"fire" if fire else key)
	if not hit:
		return
	if fire:
		for i in 9:
			var ray := axis.rotated((i-4)*0.25) if punch else Vector2.RIGHT.rotated(PI*(i%2)+(i-4)*0.15)
			var tip := p + (ray * spread * (54 + E.noise(i)*78) + Vector2.UP*t*t*66)*k
			var root := p.lerp(tip,smoothstep(0.08,0.8,t))
			flame(c,root,ray,root.distance_to(tip)+25*k,(17+E.noise(i)*10)*k,age*0.4+i,alpha)
			Fire.draw_flame(c,tip,Vector2(55,88)*k*(1.1-t*0.65),ray.angle()+PI/2-t*ray.x,age/2+i,alpha)
			c.draw_circle(tip + ray*16*k, 1.6, Color(Fire.GOLD,alpha))
		if punch:
			c.draw_arc(p, (16+80*spread)*k,0,TAU,30,Color(Fire.ORANGE,alpha),2)
		else:
			c.draw_line(p-Vector2.RIGHT*55*k,p+Vector2.RIGHT*55*k,Color(Fire.WHITE,fade),3)
	elif punch:
		for i in 16:
			var ray := Vector2.from_angle(i*2.4)
			var pos := p + (ray*spread*(44+E.noise(i)*86)+Vector2.DOWN*96*t*t)*k
			Ice.draw_block(c,pos,(9+E.noise(i)*18)*k,(14+E.noise(i)*25)*k,ray.angle()+PI/2+t*3,alpha)
			c.draw_circle(pos+ray*6,1.4,Color(Color.WHITE,alpha))
		c.draw_circle(p, 65*k*spread,Color(FROST,0.25*alpha))
	else:
		var radius := (110 if heavy else 64)*spread*k
		if heavy:
			c.draw_arc(p,radius,0,TAU,32,Color(PURPLE,alpha),4)
		for i in 10:
			var ray := Vector2.from_angle(i*2.4)
			var tip := p+ray*radius*(0.7+E.noise(i)*0.55)
			if heavy:
				var path := PackedVector2Array([p,p.lerp(tip,0.46)+ray.orthogonal()*6,p.lerp(tip,0.64),tip])
				c.draw_polyline(path,Color(INK,alpha),4)
				c.draw_polyline(path,Color(PURPLE,alpha),1.4)
				tip.y += 32*t*t
				c.draw_colored_polygon(PackedVector2Array([tip,tip+ray*9,tip+ray.orthogonal()*6]),Color(INK,alpha))
			else:
				c.draw_line(tip,tip-ray*8,Color(PURPLE,alpha),2)
				c.draw_line(tip,tip-ray*5,Color(Color.WHITE,alpha),1)
		c.draw_line(p-Vector2.RIGHT*42*k,p+Vector2.RIGHT*42*k,Color(Color.WHITE,fade),2)
	c.draw_circle(p, (30 if heavy else 19)*k,Color(E.CORE,maxf(0,1-t*5)))


static func frozen(c: CanvasItem, p: Vector2, k: float) -> void:
	for i in range(-2,3):
		Ice.draw_block(c,p+Vector2(i*16,31)*k,25*k,(82-abs(i)*14)*k,i*0.12,0.34)


static func status(c: CanvasItem, p: Vector2, k: float, t: float, kind: String) -> void:
	if kind == "burn_flare":
		for i in [-1,1]:
			Fire.draw_flame(c,p+Vector2(i*25,-t*47)*k,Vector2(34,56)*k,0,int(t*15)+i,1-t)
		return
	var split := smoothstep(0.35,1.0,t)
	var alpha := 1.0-smoothstep(0.76,1.0,t)
	for side in [-1,1]:
		var q := p + Vector2(side*split*24,-64+split*split*50)*k
		c.draw_set_transform(q,side*split*0.6,Vector2(side,1)*maxf(0.55,k))
		var plate := PackedVector2Array([Vector2(0,-22),Vector2(20,-15),Vector2(17,8),Vector2(0,23),Vector2(5,2),Vector2(-3,-3)])
		c.draw_colored_polygon(plate,Color("#3865af",alpha))
		plate.append(plate[0])
		c.draw_polyline(plate,Color("#daffff",alpha),2.5)
		c.draw_set_transform(Vector2.ZERO)


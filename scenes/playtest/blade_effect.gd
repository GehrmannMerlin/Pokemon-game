extends RefCounted

const E = preload("res://scenes/playtest/electric_effect.gd")
const Pixel = preload("res://scenes/playtest/punch_effect.gd")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const ECHO = preload("res://scenes/playtest/cut_echo.gdshader")
const LIFE := {"dragon_claw":18, "shadow_claw":18, "scratch":9, "slash":15, "cut":16}
const TINT := {"dragon_claw":Color("#27ffc0"), "shadow_claw":Color("#bf65ff"),
	"scratch":Color("#fff3da"), "slash":Color("#b9e2ff"), "cut":Color("#dbfbff")}
const DRAGON := [
	"...........ooooooo......",
	"........oooWWWWWYYooo...",
	"......ooWYYYYyyyyaaaao..",
	".....oWYYyyaaoooooooo...",
	"...ooYYyyaoo............",
	"..oWYYayao....oooooooo..",
	".oWYyayyaoooooWWWWWWYYoo",
	"oWYyyyooyyWYYYYYYYYyyyao",
	"oyyYYyaoyyyyyyaaaaaaaaao",
	"oyYYyaoyyaaoooooooooooo.",
	"oayyyooyyyo.............",
	".oaayyyyaaoooooo........",
	"..ooaaayyyWYYYYYoooo....",
	"....ooaayyyyyyyWWYYYo...",
	"......oooaaaayyyyyyyo...",
	".........ooooaaayyo.....",
	".............ooooo......"]
const GHOST := [
	".............ooooo......",
	"..........oooWWYYyooo...",
	"........ooWyyyaaaaaaao..",
	"......ooYyaaaoooooooo...",
	".....oYyaaooo...........",
	"....oYyaoo..............",
	"...oYyao.....oooooooo...",
	"..oyyao..ooooWWYYYYYYooo",
	".oyaaooooYyyyaaaaaaaayyo",
	"oaaayyyaaaaaooooooooooo.",
	".oaayaoooooo............",
	"..oayyo.................",
	"...oaayoooo.............",
	".....oaayyYoooooooo.....",
	".......ooaaayyyWWYYoo...",
	".........oooaaayyyYYyo..",
	"............ooooooaao...",
	"..................oo...."]
static var art := {}


static func glint(c: CanvasItem, p: Vector2, r: float, tint: Color) -> void:
	for axis in [Vector2.RIGHT,Vector2.UP]:
		c.draw_line(p-axis*r,p+axis*r,tint,1.5)
	c.draw_circle(p, r*0.25,Color.WHITE)


static func diamond(c: CanvasItem, p: Vector2, axis: Vector2, r: float, color: Color) -> void:
	var side := axis.orthogonal()*r*0.48
	c.draw_colored_polygon(PackedVector2Array([p-axis*r,p-side,p+axis*r,p+side]),color)


static func moon(c: CanvasItem, p: Vector2, axis: Vector2, size: float, width: float, tint: Color) -> void:
	var front := PackedVector2Array()
	var back := PackedVector2Array()
	for i in 21:
		var t := i/20.0
		var arc := sin(t*PI)
		var mid := p + axis*(t-0.5)*size - axis.orthogonal()*arc*size*0.18
		front.append(mid-axis.orthogonal()*width*arc)
		if i > 0 and i < 20:
			back.append(mid+axis.orthogonal()*width*arc*0.6)
	back.reverse()
	var shape := front.duplicate()
	shape.append_array(back)
	c.draw_colored_polygon(shape,tint)
	c.draw_polyline(front,Color(Color.WHITE,tint.a),maxf(1.0,width*0.3))


static func cast(c: CanvasItem, view: Arena, f: Fighter, key: String, frame: int, delay: int) -> void:
	var p := E.body(view,f)
	var axis := p.direction_to(E.body_at_offset(view,f))
	var k := view.screen_scale(f.position)
	var age := frame-f.action_started
	var t := clampf(float(age+1)/maxf(1,age+f.windup_left),0,1)
	var close := f.lock_dash_pose == Fighter.LockDashPose.CLOSE
	var ready := 1.0 - float(f.lock_dash_strike_frame-frame)/delay if close else 0.0
	var tint: Color = TINT[key]
	var forward := smoothstep(0.68,1.0,ready)
	var wrist := p + axis * (forward*70-29)*k + Vector2.UP*(14+ready*31)*k
	match key:
		"cut":
			var point := p - axis*22*k + Vector2.DOWN*13*k
			c.draw_line(point-axis*38*k*(1-t),point,tint,2)
			glint(c,point,(6+ready*26)*k,tint)
		"slash":
			var aim := axis.rotated(-1.0 + forward*1.7)
			moon(c,wrist+aim*29*k,aim,(40+46*t)*k,9*k,tint)
			if ready > 0.4:
				glint(c,wrist+aim*63*k,14*k,tint)
		"dragon_claw","shadow_claw":
			var ghost := key == "shadow_claw"
			if not art.has(key):
				var colors := {"o":Color("#115776"),"a":Color("#148e8f"),"y":Color("#1ed7a4"),"Y":tint,"W":Color.WHITE}
				if ghost:
					colors = {"o":Color("#c06aff"),"a":Color("#201038"),"y":Color("#59268f"),"Y":tint,"W":Color("#ffb7fa")}
				art[key] = Pixel.texture(GHOST if ghost else DRAGON,colors)
			var scale := (0.58+0.42*t+ready*0.31)*k
			var angle := axis.angle()+(-0.45*ready+forward*1.0)*signf(axis.x)
			c.draw_set_transform(wrist.round(),angle)
			c.draw_texture_rect(art[key],Rect2(Vector2(-39,-33)*scale,Vector2(89,66)*scale),false,Color(Color.WHITE,0.5+t*0.48))
			if ready > 0.48:
				for i in range(-1,2):
					glint(c,Vector2(42-abs(i)*9,22*i)*scale,9*scale,tint)
			c.draw_set_transform(Vector2.ZERO)


static func wake(c: CanvasItem, view: Arena, b: Dictionary) -> void:
	var k := view.screen_scale(b.position)
	var a := view.screen_point(b.position,b.height)
	var end := view.screen_point(b.position+b.direction*b.span,b.height)
	var axis := a.direction_to(end)
	var t := float(b.left)/float(b.max)
	var key: String = b.style
	var tint: Color = TINT[key]
	var seed := E.noise(b.position.x+b.position.y)
	var claw := key.ends_with("_claw")
	if key == "shadow_claw":
		var wisp := a + Vector2(0,-32*(1-t)-seed*11)
		c.draw_circle(wisp,4*t,Color(tint,t*0.45))
		diamond(c,wisp,Vector2.UP.rotated(seed-0.5),9*t,Color(tint,t))
	if key == "dragon_claw":
		diamond(c,a+axis.orthogonal()*(seed-0.5)*55,axis.rotated(seed*3),5*t,Color(tint,t))
	for i in range(-1,2):
		var offset := axis.orthogonal()*i*(18 if claw else 12)*k
		if claw:
			offset += Vector2.UP*14*k-axis*29*k
			c.draw_line(a+offset,end+offset,Color(tint,t*0.42),maxf(1,12*k*t))
		c.draw_line(a+offset,end+offset,Color(tint,t*0.83),maxf(1,4*k*t))


static func swing(c: CanvasItem, view: Arena, b: Dictionary) -> void:
	var p := view.screen_point(b.position,b.height)
	var k := view.screen_scale(b.position)
	var t := 1.0-float(b.left)/float(b.max)
	var key: String = b.style
	var tint: Color = TINT[key]
	var alpha := (1.0-smoothstep(0.16,1.0,t))*(1.0 if b.hit else 0.4)
	var mirror := -1.0 if b.direction.x < 0 else 1.0
	var axis := Vector2(mirror, -1.1 if key == "shadow_claw" else 1.15).normalized()
	var open := smoothstep(-0.12,0.22,t)
	var width := 0.55+open*0.45
	if key == "cut":
		var r := 118*k*width
		c.draw_line(p-Vector2.RIGHT*r,p+Vector2.RIGHT*r,Color("#74d8ff",0.37*alpha),6)
		c.draw_line(p-Vector2.RIGHT*r,p+Vector2.RIGHT*r,Color(Color.WHITE,alpha),2)
		if t < 0.32:
			glint(c,p+Vector2.RIGHT*r*mirror,12*k,tint)
	elif key == "slash":
		moon(c,p+axis.orthogonal()*20*k,axis,163*k*width,19*k,Color(tint,alpha))
	else:
		var small := key == "scratch"
		if key != "shadow_claw" or not b.hit or t < 0.18:
			for i in range(-1,2):
				var offset := axis.orthogonal() * (i*(12 if small else 30)+9)*k
				moon(c,p+offset,axis,(60 if small else 138)*width*k,(3.6 if small else 7.5)*k,Color(tint,alpha))
	if not b.hit:
		return
	var count := 4 if key == "cut" else 6 if key == "scratch" else 16
	for i in count:
		var ray := Vector2.from_angle(i*2.4)
		var radius := (30 if key == "scratch" else 77)*(0.4+E.noise(i)*0.7)
		var tip := p+ray*radius*(1.0-0.65*pow(1-t,3))*k
		diamond(c,tip,ray,3*alpha,Color(tint,alpha*0.8))


# Frame snapshot is drawn in screen space only. Never change the fighter's position.
static func echo(c: CanvasItem, view: Arena, b: Dictionary) -> void:
	var age := int(b.max)-int(b.left)
	var k := view.screen_scale(b.position)
	var size: Vector2 = b.size*k*Vector2(1.0,0.8660254)
	for lag in [0,3]:
		var t := clampf((age-float(lag))/12.0,0,1)
		if t <= 0 or t >= 1:
			continue
		var ground: Vector2 = b.start.lerp(b.position+b.direction*140.0,1-pow(1-t,2))
		var center := view.screen_point(ground,b.height)
		c.draw_set_transform(center,0,Vector2(-1 if b.mirror else 1,1))
		c.draw_texture_rect_region(b.texture,Rect2(-size*0.5,size),b.region,Color(Color.WHITE,(0.83 if lag == 0 else 0.4)*(1.0-smoothstep(0.44,1.0,t))))
	c.draw_set_transform(Vector2.ZERO)

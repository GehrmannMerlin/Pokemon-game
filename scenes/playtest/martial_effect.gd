extends RefCounted

const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const Punch = preload("res://scenes/playtest/punch_effect.gd")
const Mist = preload("res://scenes/playtest/blizzard_effect.gd")
const Brick = preload("res://scenes/playtest/brick_break_art.gd")
const COLORS := {
	"brick_break":Color("#ffb448"), "cross_chop":Color("#ff6039"),
	"double_kick":Color("#ffe581"), "low_sweep":Color("#f6aa4a"),
	"force_palm":Color("#ffdf70"), "mach_punch":Color("#68ddff"),
	"drain_punch":Color("#51f2a1")
}


static func axis(v: Arena, pos: Vector2, h: float, dir: Vector2) -> Vector2:
	var d := v.screen_point(pos,h).direction_to(v.screen_point(pos+dir*30,h))
	return Vector2.RIGHT if d.is_zero_approx() else d


# Variable-width trails taper along the actual screen-space trajectory.
static func ribbon(c: CanvasItem, path: PackedVector2Array, w: float, tint: Color) -> void:
	for i in range(1,path.size()):
		var u := float(i)/float(path.size()-1)
		var width := w*sin(PI*(0.04+0.91*u))
		c.draw_line(path[i-1],path[i],Color(tint,tint.a*0.24),width*1.6,true)
		c.draw_line(path[i-1],path[i],tint,width,true)
		c.draw_line(path[i-1],path[i],Color(Color.WHITE,tint.a),maxf(0.8,width*0.32),true)


static func cone(c: CanvasItem, p: Vector2, d: Vector2, r: float, tint: Color) -> void:
	var path := PackedVector2Array()
	for i in 29:
		var u := i/14.0-1.0
		path.append(p + r*(d*(0.36-u*u*0.65)+d.orthogonal()*u))
	ribbon(c,path,maxf(1,r*0.085),tint)


static func limb(c: CanvasItem,p: Vector2,d: Vector2,key: String,k: float,a: float) -> void:
	if a <= 0.01: return
	if key in ["mach_punch","drain_punch"]:
		Punch.draw(c,p,d,72*k,a,key)
		return
	var n := d.orthogonal()
	var col := Color(COLORS[key],a)
	if key in ["low_sweep","double_kick"]:
		var knee := p-d*40*k-Vector2.UP*8*k
		c.draw_line(knee,p,col,17*k,true)
		c.draw_line(p-d*8*k,p+d*18*k-Vector2.UP*k*7,col,23*k,true)
		c.draw_line(knee,p+d*16*k,Color(Color.WHITE,a),6*k,true)
		return
	var palm := key=="force_palm"
	var spread := 1.0 if palm else 0.56
	c.draw_line(p-d*25*k,p+d*5*k,col,k*30*spread,true)
	for i in 4:
		var off := (i-1.5)*k*8*spread
		var end := p+d*(31-absf(i-1.3)*6)*k+n*off*(1.5 if palm else 1.0)
		c.draw_line(p+n*off,end,col,k*9,true)
		c.draw_line(p+n*off,end,Color(Color.WHITE,a*0.82),k*4,true)
	c.draw_line(p-d*k*13,p+n*k*23*spread,col,9*k,true)


static func cast(c: CanvasItem,v: Arena,f: Fighter,frame: int) -> void:
	var m := f.move_at(f.action_slot)
	var key: String = m.martial_fx
	# The chop has no pre-contact energy limb; movement is communicated by its wake.
	if key == "brick_break":
		return
	var k := v.screen_scale(f.position)
	var h := f.height+(10 if key=="low_sweep" else 32)
	var p := v.screen_point(f.position,h)
	var d := axis(v,f.position,h,f.facing)
	var age := frame-f.action_started
	var u := minf(1.0,(age+1.0)/maxf(1,age+f.windup_left))
	var close := f.lock_dash_pose == Fighter.LockDashPose.CLOSE
	var swing := 1.0-clampf(float(f.lock_dash_strike_frame-frame)/m.strike_delay_frames,0,1) if close else 0.0
	var q := p+d*k*(24+24*swing)
	var col: Color = COLORS[key]
	if key=="cross_chop":
		for side in 2:
			var slant := (side*2-1)*0.78
			var blade := Vector2.DOWN.rotated(slant)
			limb(c,q-blade*k*(54-54*swing),blade,key,k*u,0.9*u)
	else:
		limb(c,q,d,key,k*(0.48+0.44*u),0.85*u)
	if f.windup_left > 0:
		for i in 9:
			var phase := fposmod(i*0.38+u,1.0)
			var ray := Vector2.RIGHT.rotated(i*2.4+u*0.48)
			var point := q+ray*k*(24+47*(1-phase))
			c.draw_line(point,point+ray*k*15,Color(col,sin(PI*phase)*u),k*4,true)
	elif key=="mach_punch":
		cone(c,q,d,51*k,col)


static func follow(c: CanvasItem,v: Arena,f: Fighter,wait: int) -> void:
	var d := axis(v,f.position,f.height,f.attack_direction)
	var u := clampf(1.0-wait/10.0,0,1)
	var p := v.screen_point(f.position,f.height+34)
	var foot := d.rotated(-1.2*(1-u))
	limb(c,p+foot*42*v.screen_scale(f.position),foot,"double_kick",v.screen_scale(f.position),u)


static func heal(c: CanvasItem,v: Arena,b: Dictionary,p: Vector2,k: float,t: float) -> void:
	if not is_instance_valid(b.actor): return
	var q := v.screen_point(b.actor.position,b.actor.height+28)
	for i in 12:
		var u := clampf(t*1.85-i*0.051,0,1)
		var pos := p.lerp(q,u)+Vector2(sin(i*4.3)*41,-36-i*5)*k*sin(PI*u)
		var col := Color(b.color,sin(PI*u))
		c.draw_circle(pos,k*7,col,true,-1,true)
		c.draw_circle(pos,k*3,Color(Color.WHITE,col.a),true,-1,true)
	if t < 0.45: return
	var phase := (t-0.45)/0.55
	for i in 4:
		var pos := q+Vector2((i-1.5)*29,-65*phase+13*sin(i*4))*k
		for d in [Vector2.RIGHT,Vector2.UP]:
			c.draw_line(pos-d*k*8,pos+d*k*8,Color(b.color,sin(phase*PI)),4*k,true)


static func draw(c: CanvasItem,v: Arena,b: Dictionary) -> void:
	var t := 1.0-float(b.left)/float(b.max)
	var k := v.screen_scale(b.position)
	var p := v.screen_point(b.position,b.height)
	if b.kind=="martial_heal":
		heal(c,v,b,p,k,t)
		return
	var key: String = b.style
	var d := axis(v,b.position,b.height,b.direction)
	var n := d.orthogonal()
	var a := 1.0-t
	var tint := Color(b.color,a)
	if key == "brick_break":
		if b.kind == "martial_wake":
			var end := v.screen_point(b.position + b.direction * b.span, float(b.end_height))
			Brick.paint(c, Brick.wake(p, end, k, t, int(b.tick)))
		else:
			Brick.paint(c, Brick.impact(p, d, k, int(b.max) - int(b.left), bool(b.wall)))
		return
	if b.kind=="martial_wake":
		for i in [-1,1]:
			var q := p+n*k*float(i)*31
			var end := v.screen_point(b.position+b.direction*b.span,b.height)
			c.draw_line(q-d*32*k,end+n*float(i)*22*k,Color(tint,a*0.54),k*6*a,true)
		if key=="low_sweep" and b.height<15:
			Mist._draw_cloud(c,p,Vector2(95,47)*k,d.angle(),Color("#efcb8f"),a*0.63)
		elif key=="mach_punch":
			cone(c,p,d,(29+t*36)*k,Color(tint,a*0.46))
		return

	var first: bool = key=="double_kick" and not b.second
	var grow := 1-pow(a,3)
	var r := k*(68 if first else (138 if b.critical else 96))
	if key=="cross_chop": r *= 1.18
	Mist._draw_cloud(c,p,Vector2(2.3,1.6)*r,d.angle(),tint,a*a)
	if key in ["brick_break","cross_chop"]:
		for i in range(2 if key=="cross_chop" else 1):
			var blade := Vector2.DOWN.rotated((2*i-1)*0.8 if key=="cross_chop" else 0.0)
			var path := PackedVector2Array()
			for j in 21:
				var u := j/10.0-1
				path.append(p+blade*r*u*(0.9+grow*0.6)+d*r*(1-u*u)*0.13)
			ribbon(c,path,k*(26 if key=="cross_chop" else 17)*a,tint)
			limb(c,p+blade*r*grow,blade,key,k,a*a)
		if b.wall:
			for i in 16:
				var ray := Vector2.RIGHT.rotated(i*2.4)
				var q := p+ray*k*(41+grow*(65+i*5))
				var edge := ray.rotated(t*7)*k*15
				c.draw_colored_polygon(PackedVector2Array([q-edge,q+edge,q+edge.orthogonal()*0.8]),Color("#bafaff",a))
	elif key in ["double_kick","low_sweep"]:
		var path := PackedVector2Array()
		var side := -1 if first else 1
		for i in 25:
			var u := i/12.0-1
			var offset := d*(0.35-u*u*0.86)+n*u*side
			if key=="low_sweep":
				offset = Vector2(u*1.24,0.27*(1-u*u))
			elif not first:
				offset = d*u*1.14+n*(0.32-u*u*0.64)
			path.append(p+offset*r)
		ribbon(c,path,21*k*a,tint)
		limb(c,path[12+int(grow*10)],d,key,k,a)
		if key=="low_sweep" and b.height<20:
			for i in 5:
				Mist._draw_cloud(c,p+Vector2(i-2,0)*r*grow*0.59,Vector2(78,36)*k,0.0,tint,a*0.53)
	elif key=="force_palm":
		limb(c,p-d*18*k,d,key,k,a*a)
		for i in 3:
			var u := clampf(t*1.45-i*0.18,0,1)
			if u>0 and u<1:
				cone(c,p+d*r*u*1.68,d,r*(0.4+u),Color("#b4f9ff" if i==1 else "#ffdb75",1-u))
	else:
		limb(c,p-d*17*k,d,key,k,a*a)
		if key=="mach_punch": cone(c,p+d*grow*r,d,r*grow+2,tint)
	for i in (6 if first else 12):
		var ray := d.rotated((i-5.5)*0.09 if key=="mach_punch" else i*2.4)
		var q := p+ray*r*(grow+0.24)*(0.6+0.4*sin(i*7.5))
		c.draw_line(q,q+ray*r*a*0.32,Color(Color.WHITE,a*a),k*4*a,true)



static func screen(c: CanvasItem,v: Arena,f: Fighter) -> void:
	var p := v.screen_point(f.position, f.height+36)
	var k := v.screen_scale(f.position)
	var vertices := PackedVector2Array()
	for i in 6:
		vertices.append(p+Vector2.from_angle(i*TAU/6.0+PI/6.0)*k*67)
	c.draw_colored_polygon(vertices,Color("#84e4ff",0.2))
	vertices.append(vertices[0])
	c.draw_polyline(vertices,Color("#c6faff",0.8),k*4,true)

extends RefCounted
## Deterministic combat artwork. Positions, contour, strike point and the
## hit/miss decision are all provided by the simulation, never inferred here.
const GLOW := preload("res://scenes/playtest/legendary_radiance.tres")
const GOLD := Color("#ffbd35")
const HONEY := Color("#ff8d20")
const IVORY := Color("#fff8c0")
const WHITE := Color("#fffef8")
const INK := Color("#211540")
const OCEAN := Color("#071c62")
const COBALT := Color("#0d53cd")
const LAGOON := Color("#11b7f6")
const AQUA := Color("#56f9ff")
const MIST := Color("#e8ffff")


class Paint:
	var canvas
	var opacity: float
	var k: float
	var area: Rect2
	var src: Vector2
	var dst: Vector2
	var axis: Vector2
	var tint: Color
	var t: float
	var age: float

	func _init(c, fx: Dictionary) -> void:
		canvas = c
		opacity = clampf(fx.get("alpha",1.0),0,1)
		k = maxf(.44,fx.scale)  # Keep stars and foam above the one-pixel threshold in overview.
		area = fx.bounds
		src = fx.origin
		dst = fx.head
		axis = fx.dir
		axis = axis.normalized() if axis.length_squared() > .001 else Vector2.RIGHT
		t = clampf(fx.t,0,1)
		age = float(fx.age)
		tint = fx.get("color", GOLD)
		# A neutral Normal colour otherwise reads as grey ash instead of gold.
		if tint.is_equal_approx(Color("#eff4e5")):
			tint = GOLD
		else:
			tint = Color.from_hsv(tint.h,minf(1,tint.s*1.61),tint.v)

	func line(points: PackedVector2Array, width: float, col: Color, a := 1.0) -> void:
		if opacity*a < .008 or points.size() < 2 or width <= .02: return
		canvas.draw_polyline(points, Color(col,opacity*a), maxf(.68,width), true)

	func disc(p: Vector2, r: float, col: Color, a := 1.0) -> void:
		if opacity*a < .008 or r < .25: return
		canvas.draw_circle(p, r, Color(col,opacity*a), true, -1.0, true)

	func glow(p: Vector2, rx: float, ry: float, col: Color, a: float) -> void:
		if opacity*a < .008 or minf(rx,ry) < .45: return
		var half := Vector2(rx,ry)
		canvas.draw_texture_rect(GLOW, Rect2(p-half,half*2), false, Color(col,opacity*a))

	func arc(p: Vector2, r: float, y: float, start: float, sweep: float,
			width: float, col: Color, a := 1.0) -> void:
		if minf(r,y) < .35 or opacity*a < .008: return
		var n := maxi(6, ceili(absf(sweep)*7))
		var points := PackedVector2Array()
		for i in n+1:
			points.append(p+Vector2.from_angle(start+sweep*i/n)*Vector2(r,y))
		line(points, width, col, a)

	# Vertex-gradient ribbons, including shafts that fade into the environment.
	func band(p: Vector2, q: Vector2, left: float, right: float,
			a_col: Color, b_col: Color, a: float, b: float) -> void:
		if p.distance_squared_to(q) < .03 or maxf(a,b)*opacity < .008: return
		var v := p.direction_to(q).orthogonal()
		var u := v*maxf(.17,left)
		var w := v*maxf(.17,right)
		var first := Color(a_col,a*opacity)
		var last := Color(b_col,b*opacity)
		canvas.draw_polygon(PackedVector2Array([p-u,p+u,q+w,q-w]),PackedColorArray([first,first,last,last]))

	func film(p: Vector2, q: Vector2, r: Vector2, p_tint: Color, q_tint: Color, r_tint: Color, a: float) -> void:
		if absf((q-p).cross(r-p)) < .03 or opacity*a < .008: return
		canvas.draw_polygon(PackedVector2Array([p,q,r]), PackedColorArray([
			Color(p_tint,p_tint.a*opacity*a), Color(q_tint,q_tint.a*opacity*a), Color(r_tint,r_tint.a*opacity*a)]))


	func shard(p: Vector2, axis_dir: Vector2, r: float, half: float, col: Color, a := 1.0) -> void:
		if opacity*a < .008 or minf(r,half) < .18: return
		var u := axis_dir*r
		var v := axis_dir.orthogonal()*half
		canvas.draw_colored_polygon(PackedVector2Array([p-u,p+v,p+u,p-v]),Color(col,opacity*a))

	func star(p: Vector2, r: float, col: Color, a := 1.0) -> void:
		shard(p,Vector2.DOWN,r,r*.12,col,a)
		shard(p,Vector2.RIGHT,r*.72,r*.115,col,a)


static func draw_fx(canvas, fx: Dictionary) -> void:
	if float(fx.get("alpha",1.0)) <= .008: return
	var c := Paint.new(canvas,fx)
	var phase: String = fx.phase
	var wind := phase == "windup"
	var hit := phase == "hit"
	var miss := phase == "miss"
	var fading := hit or miss
	var energy := (.24 + .76*smoothstep(0,.69,c.t)) if wind else 1.0
	if fading: energy = 1.0-smoothstep(0,.9,c.t)
	if fx.key == "judgment":
		_firmament(c,energy,wind)
		if not fading: _warning(c,fx.get("shape",PackedVector2Array()),wind)
		if wind: _ascent(c)
		elif hit: _impact(c,fx.get("target_center",c.dst))
		elif miss: _spear(c,c.dst,1.0,energy*.31)
		else: _rain(c)
	elif fx.key == "origin_pulse":
		_abyss(c,energy)
		if wind: _draw_in(c)
		elif not fading: _volley(c,fx,1.0)
		else:
			_volley(c,fx,(1.0-smoothstep(0,.49,c.t))*(1.0 if hit else .55))
			if hit: _crown(c,fx.get("target_center",c.dst),fx.get("pulse_ground",c.dst+Vector2.DOWN*14*c.k))


# The edge of a vast suspended vault. The stars are the launch points of
# the smaller oblique shards. Centre screen remains clear while charging.
static func _vault(c: Paint, i: int) -> Vector2:
	var f := (i+.5)/15.0
	return c.area.position + c.area.size*Vector2(f,.156+.083*sin(PI*f))


static func _firmament(c: Paint, energy: float, wind: bool) -> void:
	if energy < .01: return
	var a := c.area
	var w := a.size.x
	var h := a.size.y
	var top := Vector2(a.get_center().x,a.position.y)
	c.band(top,top+Vector2.DOWN*h,w*.5,w*.5,INK,INK,.83*energy,.20*energy)
	c.glow(top+Vector2.DOWN*h*.16,w*.75,h*.24,Color("#9454df"),.25*energy)
	for i in 54:
		var star := a.position+a.size*Vector2(fposmod(.618*i+.20,1),.08+fposmod(.127*i+.008, .42))
		c.disc(star,(1.3+sin(i*5.51+c.age*.11))*.82,IVORY,.71*energy)
	var stars := PackedVector2Array()
	var tier := PackedVector2Array()
	for i in 15:
		var u := _vault(c,i)
		var r := (24.0 if i%2 == 1 else 12.0)*c.k
		var light := (.35+.65*smoothstep(.05,.77,c.t-.11*sin(i*2.6))) if wind else .84
		stars.append(u)
		tier.append(u-Vector2.DOWN*(26+8*sin(i*PI*.5))*c.k)
		c.band(u,u+Vector2(sin(i*.83)*w*.12,h*(.45+.16*sin(i*2.7))),
			r*.42,r*5.5,IVORY,GOLD,.29*energy*light,0)
		c.glow(u,r*4.9,r*3.3,c.tint,energy*light*.78)
		c.shard(u,Vector2.DOWN,r*2.4,r*.81,c.tint,energy*light)
		c.star(u,r*2.0,WHITE,energy*light)
	c.line(stars,4.6*c.k,GOLD,energy*.87)
	c.line(tier,2.2*c.k,IVORY,energy*.75)


static func _ascent(c: Paint) -> void:
	var p := c.src-Vector2.DOWN*(22+20*c.t)*c.k
	var f := smoothstep(0,.7,c.t)
	var r := (53+55*f)*c.k
	c.glow(p,r*1.8,r*1.65,GOLD,.32)
	for i in 12:
		var angle := TAU*i/12-.25+.24*f
		var axis := Vector2.from_angle(angle)
		var a := .23+.77*smoothstep(.02,.48,c.t-.035*(i%4))
		var length := 1.55 if i%3 == 0 else 1.13
		var normal := axis.orthogonal()
		var tip := p+axis*r*length
		var crest := p+axis*r*.88
		c.arc(p,r*.96,r*.96,angle-.24,.48,9*c.k,HONEY,a*.74)
		c.arc(p,r*.97,r*.97,angle-.22,.44,3.2*c.k,IVORY,a)
		c.arc(p,r*.79,r*.79,angle-.19,.38,1.7*c.k,WHITE,a*.84)
		c.line(PackedVector2Array([crest-normal*r*.18,tip,crest+normal*r*.18]),3*c.k,GOLD,a)
		c.shard(crest,axis,17*c.k,8*c.k,c.tint,a)
		c.star(tip,(19 if i%3 == 0 else 9)*c.k,IVORY,a)
	# Rising light is released into the sky, not towards the victim.
	for i in 15:
		var u := clampf((c.t-.025*(i%6))*1.19,0,1)
		var from := p+Vector2.from_angle(i*2.4)*r
		var dest := _vault(c,i)
		var q := from.lerp(dest,u*u) + Vector2.UP*sin(u*PI)*c.area.size.y*.16
		var v := from.direction_to(dest)
		c.band(q,q-v*minf(53*c.k,(q-from).length()),3*c.k,.5*c.k,IVORY,c.tint,.92,0)
		c.star(q,14*c.k,WHITE)


static func _warning(c: Paint, raw: PackedVector2Array, wind: bool) -> void:
	if raw.size() < 3: return
	var loop := raw.duplicate()
	loop.append(loop[0])
	var a := .27+.53*c.t if wind else .94
	c.line(loop,9*c.k,INK,a*.53)
	c.line(loop,4.1*c.k,c.tint,a)
	c.line(loop,1.5*c.k,IVORY,a)
	for i in 8:
		var tip := raw[floori(i/8.*raw.size())]
		var u := c.dst.direction_to(tip)
		var q := tip + u*(((1-c.t)*35 if wind else (1-c.t)*12)+5)*c.k
		c.shard(q,u,10*c.k,5*c.k,IVORY,a)


static func _spear(c: Paint, p: Vector2, amount: float, energy: float) -> void:
	var k := c.k
	var h := maxf(175*k,p.y-c.area.position.y+25*k)
	var q := p - Vector2.DOWN*h*(1-amount)
	var tail := p-Vector2.DOWN*h
	c.band(q,tail,19*k,76*k,c.tint,c.tint,.79*energy,.22*energy)
	c.band(q,tail,8*k,23*k,WHITE,IVORY,energy*.85,.60*energy)
	c.glow(q,116*k,168*k,GOLD,energy*.83)
	c.glow((q+tail)*.5,107*k,q.distance_to(tail)*.67,c.tint,.48*energy)
	for j in [-1,1]:
		var side := Vector2.RIGHT*float(j)
		c.band(q+side*27*k,tail+side*54*k,1.9*k,.5*k,WHITE,GOLD,.94*energy,.28*energy)
		c.band(q+side*46*k,tail+side*118*k,7*k,13*k,c.tint,GOLD,.34*energy,0)
	c.shard(q-Vector2.DOWN*28*k,Vector2.DOWN,38*k,15*k,GOLD,energy)
	c.shard(q-Vector2.DOWN*26*k,Vector2.DOWN,29*k,9*k,WHITE,energy)
	c.star(q,49*k,IVORY,energy)


static func _rain(c: Paint) -> void:
	for i in 15:
		if i == 7: continue
		var seed := _vault(c,i)
		var f := clampf((c.t-.05*(i%6))*1.26,0,1)
		var tip := c.dst + Vector2.from_angle(i*2.4)*Vector2(102,39)*c.k
		var q := seed.lerp(tip,f*f)
		var axis := seed.direction_to(tip)
		var len := minf((q-seed).length(),(217+63*sin(i*2.59))*c.k)
		var a := 1.0-smoothstep(.86,1,f)*.78
		c.band(q,q-axis*len,9.5*c.k,1.5*c.k,c.tint,GOLD,a,.025)
		c.band(q,q-axis*len*.82,4.9*c.k,.8*c.k,WHITE,IVORY,a,0)
		c.shard(q,axis,19*c.k,7*c.k,IVORY,a)
		c.glow(q,47*c.k,47*c.k,GOLD,.87*a)
	_spear(c,c.dst,pow(clampf((c.t-.045)/.955,0,1),2.25),1)


static func _impact(c: Paint, center: Vector2) -> void:
	var k := c.k
	var ring := smoothstep(.075,.64,c.t)
	var collapse := 1.0-smoothstep(0,.155,c.t)
	var a := 1.0-smoothstep(.40,1,c.t)
	_spear(c,c.dst,1,(1-smoothstep(.045,.35,c.t))*.83)
	c.glow(center,(155+235*ring)*k,(110+180*ring)*k,c.tint,.46*a)
	var radius := (79+collapse*48+ring*450)*k
	c.glow(c.dst+Vector2.DOWN*14*k,radius*1.42,28*k,IVORY,.53*a)
	c.arc(c.dst,radius,.43*radius,0,TAU,14*k,HONEY,.42*a)
	c.arc(c.dst,radius,.43*radius,0,TAU,5*k,IVORY,.92*a)
	c.arc(c.dst,radius*.91,.40*radius,0,TAU,2.1*k,WHITE,.87*a)
	for i in 12:
		var start := Vector2.from_angle(TAU*i/12.0)
		var end := center + start*radius*Vector2(1.28,.88)
		var near := center+start*minf(radius*.67,55*k)
		c.band(near,end,17*k,1*k,IVORY,c.tint,.83*a,0)
	c.glow(center,(41+55*ring)*k,94*k,IVORY,.28*a)
	for i in 16:
		var d := Vector2.from_angle(TAU*i/16.0-.07)
		var spread := (42+collapse*82+ring*(489+125*sin(i*4.8)))*k
		var tip := c.dst+d*Vector2(1,.46)*spread
		var dir := c.dst.direction_to(tip)
		c.band(tip,tip-dir*minf(spread,117*k),4*k,14*k,IVORY,c.tint,.86*a,0)
		c.shard(tip,dir,17*k,7.5*k,IVORY,a)
		c.star(tip,15*k,WHITE,a)
		var r := spread*.85
		c.arc(c.dst,r,r*.46,d.angle()-.16,.30,5*k,c.tint,a*.85)
	for i in 27:
		var axis := Vector2.from_angle(i*2.4)
		var q := center+axis*k*(28+c.t*(308+140*sin(i*1.81)))
		q.y += (c.t*c.t*114-c.t*95)*k
		c.shard(q,axis,11*k,3.8*k,GOLD if i%2 == 0 else IVORY,a)
		if i%3 == 0: c.star(q,24*k,WHITE,a)


# Water is drawn as suspended, back-lit volumes. The launch points form a
# shallow crescent perpendicular to the actual projected direction of travel.
static func _abyss(c: Paint, energy: float) -> void:
	if energy < .01: return
	var box := c.area
	var w := box.size.x
	var h := box.size.y
	var top := Vector2(box.get_center().x,box.position.y)
	c.band(top,top+Vector2.DOWN*h,w*.5,w*.5,OCEAN,OCEAN,.51*energy,.54*energy)
	for i in 12:
		var x := (i+.5)/12.0
		var spread := .016+.026*sin(i*7.1)*sin(i*7.1)
		var p := box.position+Vector2(w*x,-.12*h)
		var q := p+Vector2((-x+.6)*w*.37,h*.86)
		c.band(p,q,w*spread,w*spread*.16,AQUA,LAGOON,.28*energy,0)
	for i in 32:
		var u := fposmod(i*.616+.018*c.age,1)
		var p := box.position+box.size*Vector2(.50+.49*cos(29*i+.002*c.age),1-u)
		var a := sin(PI*u)*energy
		var r := (3+fposmod(i*3.35,12))*c.k
		c.disc(p,r,LAGOON,a*.35)
		c.arc(p,r,r,-2.8,1.61,2*c.k,MIST,a*.79)


static func _port(c: Paint, i: int, amount: float) -> Vector2:
	var d := c.axis
	var side := d.orthogonal()
	var j := i-3.0
	var p := c.src + (side*j*30*amount + d*(107-j*j*8.6-17*(i%2)))*c.k
	return p-Vector2.DOWN*(8+3*sin(i*2.3)+8*amount)*c.k


static func _pearl(c: Paint, p: Vector2, r: float, age: float, a: float) -> void:
	c.glow(p,r*2.85,r*2.85,LAGOON,a*.83)
	c.disc(p,r*1.04,OCEAN,a*.88)
	c.disc(p,r*.94,COBALT,a)
	c.disc(p+Vector2.DOWN*r*.12,r*.78,LAGOON,a*.94)
	c.glow(p+Vector2(-.25,.13)*r,r*.97,r*.97,AQUA,a)
	c.arc(p,r*.96,r*.96,.52,1.81,3*c.k,AQUA,a)
	c.arc(p,r*.80,r*.80,-2.85,1.57,4.1*c.k,MIST,a)
	c.arc(p,r*.61,r*.61,age*.15,1.8,c.k*1.9,MIST,.87*a)
	c.disc(p+Vector2(-.45,-.41)*r,r*.14,WHITE,a)


static func _draw_in(c: Paint) -> void:
	var f := smoothstep(0,.84,c.t)
	for i in 7:
		var p := _port(c,i,.45+.55*f)
		var r := (17+4*sin(i*4.6))*c.k
		var u := (i+.5)/7.
		var start := c.area.position+c.area.size*Vector2(.5+.46*sin(i*2.49+.27),.70+.31*cos(i*1.52))
		var turn := p.lerp(start,.52)+p.direction_to(start).orthogonal()*(246*c.k)
		var pts := PackedVector2Array()
		for j in 13:
			var v := clampf(.14+1.04*c.t-.025*sin(i*3.41)-(12-j)*.047,0,1)
			var pt := start.bezier_interpolate(turn,turn,p,v)
			if pts.is_empty() or pts[-1].distance_to(pt) > .7: pts.append(pt)
		c.line(pts,18*c.k,LAGOON,.23)
		c.line(pts,7*c.k,AQUA,.64)
		c.line(pts.slice(7),3*c.k,MIST,.88)
		if pts.size() > 5:
			c.disc(pts[4]+Vector2(6,5)*c.k,3*c.k,AQUA,.7)
			c.disc(pts[5]-Vector2(7,4)*c.k,6*c.k,MIST,.9)
		c.glow(pts[-1],18*c.k,21*c.k,AQUA,.97)
		_pearl(c,p,r*(.30+.70*f),c.age+i,.53+.47*f)


## Space samples evenly along the actual trace, even when the physics steps
## bunch up on hit or clash. Force the terminal sample onto the visual focus.
static func _pulse_trace(c: Paint, fx: Dictionary, focus: Vector2) -> PackedVector2Array:
	var source: PackedVector2Array = fx.get("path", PackedVector2Array())
	var dist := PackedFloat32Array([0.0])
	var points := PackedVector2Array([c.src])
	for j in range(1,source.size()-1):
		var pt := source[j]
		var span := points[-1].distance_to(pt)
		if span < .12: continue
		points.append(pt)
		dist.append(dist[-1]+span)
	var span := points[-1].distance_to(c.dst)
	if span >= .12 or points.size() < 2:
		dist.append(dist[-1]+span)
		points.append(c.dst)
	var result := PackedVector2Array()
	var cursor := 0
	for step in 25:
		var f := step/24.0
		var u := dist[-1]*f
		while cursor+1 < dist.size()-1 and u > dist[cursor+1]: cursor += 1
		var m := (u-dist[cursor])/maxf(.001,dist[cursor+1]-dist[cursor])
		var pt := points[cursor].lerp(points[cursor+1],m)
		result.append(pt+(focus-c.dst)*smoothstep(.60,1,f))
	result[-1] = focus
	return result


static func _volley(c: Paint, fx: Dictionary, a: float) -> void:
	if c.opacity*a < .012: return
	var pin: bool = fx.phase == "hit" or fx.phase == "clash"
	var focus: Vector2 = fx.get("target_center",c.dst) if fx.phase == "hit" else fx.get("pulse_focus",c.dst)
	var converge := 1.0 if pin else clampf(fx.get("convergence",c.t),0,1)
	var normal := c.axis.orthogonal()
	var remaining := pow(1.0-converge,1.67)
	var travel_factor := smoothstep(20,115,c.src.distance_to(focus))
	var radius := (17.0+56.0*travel_factor)*c.k*remaining
	var path := _pulse_trace(c,fx,focus)
	var rate := .092*c.age
	for i in 7:
		var launch := _port(c,i,1)
		var root := launch-c.src
		var lane := (i-3)/3.0
		var q := focus + normal*(lane*radius) - c.axis*(absf(lane)*radius*.17)
		var points := PackedVector2Array()
		var eddy := PackedVector2Array()
		var k := c.k*(1.22 if i == 3 else .91+.105*sin(i*1.9))
		for j in path.size():
			var f := j/24.0
			# The opening crescent initially holds its spacing; then every
			# lane arcs inward with a soft tangent into the common strike.
			var close := smoothstep(.15,.999,f)
			var pt := path[j] + root*(1-close) + (q-focus)*close
			var ribbon := sin(PI*f) * sin(TAU*(f*2.9+.06*c.age)+2.6*i)
			pt += normal*(ribbon*k*(5.5-2.1*converge))
			if j == 24: pt = q
			if points.is_empty() or pt.distance_squared_to(points[-1]) > .017 or j == 24:
				points.append(pt)
				eddy.append(pt + normal*(sin(23*f-rate+i*1.9)*11*k*sin(PI*f)))
		c.line(eddy,27*k,LAGOON,.20*a)
		c.line(points,29*k,COBALT,.26*a)
		c.line(points,17*k,OCEAN,.64*a)
		c.line(points,12*k,LAGOON,.91*a)
		c.line(points,7.5*k,AQUA,a)
		c.line(points,4.1*k,MIST,a)
		c.line(eddy,2.4*k,AQUA,.85*a)
		for j in 3:
			var pos := fposmod(rate+.31*j+.142*i,.93)*(points.size()-1)
			var n := mini(points.size()-2,floori(pos))
			var p := points[n].lerp(points[n+1],pos-n)
			var axis := points[n].direction_to(points[n+1])
			if axis.is_zero_approx(): continue
			var v := axis.orthogonal()
			var throat := 1.0-.57*smoothstep(.58,1,pos/(points.size()-1))*converge
			c.line(PackedVector2Array([p-(axis*12+v*12)*k*throat,
				p-(axis*3+v*8)*k*throat,p+(axis*4+v*6)*k*throat,
				p+(-axis*2+v*10)*k*throat]),2.6*k,MIST,a*.75)
			c.disc(p+v*13*k*throat,2.5*k,MIST,a*.9)
		_pearl(c,launch,(16+4*sin(i*4.6))*c.k,c.age+i,a)
		if not pin:
			c.glow(q,24*k,22*k,AQUA,a*(.60-.37*converge))
			c.shard(q,c.axis,11*k,3.8*k,MIST,a*(1.0-.6*converge))
	c.glow(focus,57*c.k,39*c.k,LAGOON,a*.75*converge)
	c.glow(focus,24*c.k,20*c.k,MIST,a*.65*converge)


# Water sheet in flattened world perspective, then ballistic lift in screen
# space. A few smooth overlapping lobes, never independent straight pillars.
static func _crown(c: Paint, p: Vector2, ground: Vector2) -> void:
	var k := c.k
	var t := c.t
	var fade := 1.0-smoothstep(.57,1,t)
	var rise := smoothstep(0,.16,t)
	var collapse := smoothstep(.34,.91,t)
	var r := (37+338*(1.0-pow(1.0-t,2.2)))*k
	var center := ground + c.axis*(r*.14*t)
	var lift := (22+168*rise)*k*(1-collapse)
	var veil := fade*(1-smoothstep(.50,.97,t))
	var root := PackedVector2Array()
	var lip := PackedVector2Array()
	var roll := PackedVector2Array()
	var light := PackedFloat32Array()
	const SEG := 40
	for i in SEG+1:
		var angle := TAU*float(i)/SEG
		var ring := Vector2.from_angle(angle)
		var dir := ring*Vector2(1,.38)
		var side := ring.dot(c.axis)
		var w := 1.0+.12*sin(3*angle+.68)+.074*cos(6*angle-.52)+.08*side
		# Near sheet remains low, keeping the opponent's body legible.
		var lobes := .74+.31*sin(3*angle+.8)+.16*cos(5*angle-1.1)
		var fray := (.064*sin(9*angle+t*8.0)+.032*cos(17*angle-t*12.0))*rise
		var relief := (lobes+fray) * (1-.60*maxf(0,ring.y))
		var lean := c.axis*lift*.22*(.82+.36*side)
		var base := center + dir*(r*w*.70)
		var rim := center + dir*(r*w*.89 + lift*.31) + lean + Vector2.UP*(lift*maxf(.20,relief))
		var curl := (9+10*sin(5*angle-1.2)+8*sin(2*angle+.38))*k
		var over := rim + dir*(12*k+lift*.16+curl) + lean*.25 + Vector2.DOWN*(4+13*rise)*k*(1-.58*collapse)
		root.append(base)
		lip.append(rim)
		roll.append(over)
		light.append(.61+.22*cos(angle+.6)+.14*sin(angle*5-.5))
	c.glow(center, r*1.42, r*.52, LAGOON, .59*fade)
	c.glow(p.lerp(ground,collapse), (55+105*rise)*k, (40+40*rise)*k, AQUA, .31*fade)
	var pulse := 1.0-smoothstep(.05,.40,t)
	c.glow(p,40*k,32*k,MIST,.81*pulse)
	for i in 3:
		var e := r*(.78+i*.18)+(12+i*9)*k
		var lead := c.axis*e*(.14+.05*i)
		c.arc(center+lead,e,e*.36,PI*(.14+.58*i),TAU*(.87-i*.10),
			(4.8-1.1*i)*k, AQUA if i%2==0 else MIST, fade*(.45-i*.06))
	for i in SEG:
		var weight := light[i]
		var a := veil*(.7+.22*weight)
		var glass := Color(COBALT.lerp(LAGOON,weight), .18+.13*weight)
		var rim := Color(LAGOON.lerp(AQUA,weight),.58+.29*weight)
		var next_rim := Color(LAGOON.lerp(AQUA,light[i+1]),.58+.29*light[i+1])
		c.film(root[i],root[i+1],lip[i+1],glass,glass,next_rim,a)
		c.film(root[i],lip[i+1],lip[i],glass,next_rim,rim,a)
		var hem := Color(AQUA.lerp(MIST,weight), .22+.33*weight)
		c.film(lip[i],lip[i+1],roll[i+1],rim,next_rim,hem,a*.84)
		c.film(lip[i],roll[i+1],roll[i],rim,hem,hem,a*.84)
	# Interrupted surf along the actual folded lip.
	for i in 12:
		var j := (i*11+2)%SEG
		var n := 2+i%4
		var edge := PackedVector2Array()
		for m in n:
			var sample := (j+m)%SEG
			edge.append(roll[sample].lerp(lip[sample],.24+.23*sin(sample*3.61)))
		c.line(edge,7.4*k,AQUA,veil*.43)
		c.line(edge,(2.5+i%3)*k,MIST,veil*(.60+.31*light[j]))
		var crease := PackedVector2Array()
		for m in n+2:
			var sample := (j+m)%SEG
			var u := .18+.54*sin(PI*m/(n+1.0))
			crease.append(lip[sample].lerp(root[sample],u))
		c.line(crease,(1.1+i%3*.6)*k,AQUA,veil*(.12+.30*light[j]))
	for i in 32:
		var j := (i*17+7)%SEG
		var direction := Vector2.from_angle(TAU*float(j)/SEG)
		var seed := (1+sin(i*2.799))*.5
		var start := .10+.11*seed
		var age := maxf(0,t-start)
		var u := age/(.59+.22*seed)
		var burst := smoothstep(0,.15,u)*(1.0-smoothstep(.67,1,u))*fade
		if burst <= .01: continue
		# From the lip at detachment, not a cloud of uniform raindrops.
		var outward := direction*Vector2(1,.41)
		var spot := center + outward*(r*.79+age*(115+93*seed)*k)
		var h := lift*(.37+.48*light[j]) + (246*age-473*age*age)*k
		spot += c.axis*(28+77*seed)*age*k + Vector2.UP*maxf(0,h)
		var sz := (2.3+seed*4.1)*k
		if i%5==0: c.glow(spot,sz*5.5,sz*3.3,AQUA,burst*.31)
		if h <= 0:
			c.arc(spot,12*k,4.3*k,0,PI*1.34,2*k,MIST,burst*.51)
		else:
			c.disc(spot,sz, AQUA if i%3==0 else MIST,burst*(.55+.4*seed))
			if i%4==0: c.disc(spot-outward*10*k,sz*.61,MIST,burst*.62)

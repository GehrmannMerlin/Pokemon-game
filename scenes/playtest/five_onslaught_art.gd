extends RefCounted
## All angles and particles are visual. Never look up HP, run a hit roll, or
## modify a real target: the battle supplies resolved positions and phases.
const BLADE := preload("res://assets/art/vfx/five_onslaught/shale_blade.png")
const STONE := [
	preload("res://assets/art/vfx/five_onslaught/round_cobble_0.png"),
	preload("res://assets/art/vfx/five_onslaught/round_cobble_1.png"),
	preload("res://assets/art/vfx/five_onslaught/round_cobble_2.png"),
]
const ROCK_BLAST_CHUNK := [
	preload("res://assets/art/vfx/five_onslaught/flight_stone_0.png"),
	preload("res://assets/art/vfx/five_onslaught/flight_stone_1.png"),
	preload("res://assets/art/vfx/five_onslaught/flight_stone_2.png"),
]
const ORB := preload("res://assets/art/vfx/five_onslaught/cannon_nucleus.png")
const SCALE := preload("res://assets/art/vfx/five_onslaught/wrath_scale.png")
const NODES := [
	preload("res://assets/art/vfx/five_onslaught/tri_plasma.png"),
	preload("res://assets/art/vfx/five_onslaught/tri_ice.png"),
	preload("res://assets/art/vfx/five_onslaught/tri_spark.png"),
]

const SHADE := Color("#362924")
const DUST := Color("#ba947a")
const SAND := Color("#f5ca91")
const WHITE := Color("#fff8e6")
const BLUE := Color("#53bbff")
const DEEP := Color("#5164ec")
const YELLOW := Color("#ffdc65")
const CRIMSON := Color("#db2757")
const RED := Color("#ff7456")
const PLUM := Color("#67203c")
const LILAC := Color("#eeb1f4")
const TRI := [Color("#ff8544"), Color("#7bdefa"), Color("#ffdf62")]
const TRI_SHADE := [Color("#b94535"), Color("#406bc2"), Color("#d59a37")]


static func render(c: Node2D, world, key: String, phase: String, a: Vector2, b: Vector2, p: float, params: Dictionary = {}) -> void:
	var h := float(params.get("height", params.get("lift", 0.0)))
	var ha := float(params.get("from_height", h))
	var hb := float(params.get("to_height", h))
	var ta := PackedVector2Array()
	var src = params.get("trail", [])
	var heights = params.get("trail_heights", [])
	var i := 0
	for pos: Vector2 in src:
		ta.append(world.screen_point(pos, heights[i] if i < heights.size() else h))
		i += 1
	draw_fx(c, key, phase, world.screen_point(a, ha), world.screen_point(b, hb),
		float(params.get("age", p*24.0)), p, world.screen_scale(b), ta, params)


static func draw_fx(c: Node2D, key: String, phase: String, a: Vector2, b: Vector2, age: float, p: float, s: float, trail: PackedVector2Array = PackedVector2Array(), params: Dictionary = {}) -> void:
	p = clampf(p, 0.0, 1.0)
	s = clampf(s, .17, 3.6)
	var seed := float(params.get("seed", params.get("variant", 0)))
	var variant := int(params.get("variant", params.get("index", 0)))
	match key:
		"stone_edge":
			match phase:
				"cast", "charge":
					_seam(c, a, a + _axis(a,b)*22.0*s*p, 1.0, s, seed)
				"seam", "ground", "flight", "spines":
					var travel := float(params.get("travel", params.get("seam_extent", p)))
					var travel_frames := float(params.get("travel_frames",22.0))
					var elapsed := age if params.has("travel_frames") else travel*travel_frames
					_stone_wave(c, a, b, travel, elapsed, travel_frames, s, seed, float(params.get("fade",1.0)))
				"impact", "hit", "miss", "whiff", "spike", "blocked":
					_rockblade(c, a, b, p, s, seed, phase in ["impact", "hit"], bool(params.get("critical", false)))
		"tri_attack":
			match phase:
				"cast", "charge": _tri_charge(c, a, b, age, p, s)
				"flight": _tri_stream(c, a, b, age, s, 1.0)
				"sustain": _tri_stream(c, a, b, age+31.0, s, 1.0-smoothstep(.62,1.0,p))
				"impact", "hit": _tri_parallel_impact(c, a, b, age, p, s)
				"miss", "whiff": _tri_slip(c, a, b, p, s)
				"blocked": _tri_slip(c, a, b, p, s)
				"status": _after_status(c, a, age, p, s, str(params.get("status", "")))
		"zap_cannon":
			match phase:
				"cast", "charge": _zap_charge(c, a + _axis(a,b)*17.0*s, b, age, p, s)
				"flight": _cannon(c, b, b + _axis(a,b)*20.0*s, age, 1.0, s, true)
				"impact", "hit": _cannon_burst(c, a, b, age, p, s, 1.0)
				"miss", "whiff": _rock_motes(c, a, _axis(a,b), p, s, BLUE, seed, .4)
				"blocked": _cannon_burst(c, a, b, age, p, s, .55)
				"status": _after_status(c, a, age, p, s, str(params.get("status", "paralysis")))
		"outrage":
			var round_no := int(params.get("round", 1))
			var total := int(params.get("total", 2))
			match phase:
				"cast", "charge": _rage_cast(c, a, b, age, p, s, round_no)
				"trail", "flight", "wake": _rage_wake(c, a, b, trail, age, s, round_no, float(params.get("opacity",1.0)))
				"impact", "hit": _rage_fan(c, a, b, p, s, round_no, total, 1.0)
				"miss", "whiff", "blocked": _rage_fan(c, a, b, p, s, round_no, total, .42)
				"status": _after_status(c, a, age, p, s, str(params.get("status", "confusion")))
		"rock_blast":
			match phase:
				"cast", "charge": _rock_load(c, a, b, age, p, s)
				"flight": _rock_shot(c, a, b, age, s, variant)
				"impact", "hit": _rock_contact(c, a, b, p, s, variant, 1.0)
				"miss", "whiff": _rock_slip(c, a, b, p, s, variant)
				"blocked": _rock_contact(c, a, b, p, s, variant, .48)


static func _tint(color: Color, alpha: float) -> Color:
	return Color(color, clampf(alpha, 0.0, 1.0))


static func _axis(a: Vector2, b: Vector2) -> Vector2:
	return a.direction_to(b) if a.distance_squared_to(b) > .01 else Vector2.RIGHT


static func _line(c: Node2D, pts: PackedVector2Array, color: Color, width: float) -> void:
	if pts.size() >= 2 and color.a > .012 and pts[0].is_finite() and pts[-1].is_finite():
		c.draw_polyline(pts, color, maxf(.55, width), true)


static func _arc(c: Node2D, center: Vector2, rx: float, ry: float, angle: float, start: float, span: float, color: Color, w: float) -> void:
	var ps := PackedVector2Array()
	for i in range(25):
		var q := start + span * float(i)/24.0
		ps.append(center + Vector2(cos(q)*rx, sin(q)*ry).rotated(angle))
	_line(c, ps, color, w)


static func _dart(c: Node2D, p: Vector2, d: Vector2, length: float, width: float, color: Color) -> void:
	if absf(length*width) > .02 and color.a > .012:
		var n := d.orthogonal()
		c.draw_colored_polygon(PackedVector2Array([p+d*length,p+n*width,p-d*length*.45,p-n*width]), color)


static func _stamp(c: Node2D, texture: Texture2D, pos: Vector2, size: Vector2, angle: float, alpha: float, anchor := Vector2(.5,.5), flips := false) -> void:
	if alpha < .012 or minf(size.x, size.y) < .35:
		return
	c.draw_set_transform(pos, angle, Vector2(-1.0,1.0) if flips else Vector2.ONE)
	c.draw_texture_rect(texture, Rect2(-size*anchor, size), false, _tint(Color.WHITE,alpha))
	c.draw_set_transform(Vector2.ZERO)


static func _seam(c: Node2D, a: Vector2, b: Vector2, extent: float, s: float, seed: float, ink := 1.0) -> void:
	# Broken seams are projected onto the floor. They are never a dotted aim line.
	var run := a.distance_to(b) * clampf(extent,0.0,1.0)
	if run < 2.0: return
	var d := _axis(a,b)
	var n := d.orthogonal()
	var count := clampi(ceili(run/(24.0*s)), 3, 28)
	var ps := PackedVector2Array([a])
	for i in range(1,count+1):
		var k := float(i)/count
		var p := a + d*(run*k) + n*sin(i*4.77+seed)*6.0*s
		ps.append(p)
		if i % 2 == 0 and i < count:
			var side := 1.0 if i % 4 == 0 else -1.0
			var off := n*side*minf(run*.12, 23.0*s)
			_line(c, PackedVector2Array([p, p+off*.58-d*4.0*s,p+off+d*5.0*s]), _tint(SHADE,.94*ink), 2.2*s)
			var q := p + off*.75 - Vector2(0,5)*s
			_stamp(c, STONE[i % 3], q, Vector2(14,13)*s, i*.74+seed, .77*ink)
	_line(c, ps, _tint(DUST,.48*ink), 5.0*s)
	_line(c, ps, _tint(SHADE,ink), 2.7*s)
	_line(c, ps, _tint(SAND,.72*ink), .81*s)
	_dart(c, ps[-1], d, 5.5*s, 1.7*s, _tint(SAND,ink))


# Deterministic floor contact coordinates remain fixed as the wave advances.
# No event in this renderer propagates a damage check.
static func _stone_wave(c: Node2D, a: Vector2, b: Vector2, progress: float, age: float, travel_frames: float, s: float, seed: float, fade: float) -> void:
	var d := _axis(a,b)
	var n := d.orthogonal()
	var len := a.distance_to(b)
	if len < 2.0 or fade < .012: return
	var travel := clampf(progress,0.0,1.0)
	var head := a.lerp(b,travel)
	var first := a + d*minf(16.0*s,len*.075)
	var keep := first.lerp(head, clampf(1.0-46.0*s/maxf(50.0*s,len),.48,.96))
	var crack_fade := fade*(1.0-smoothstep(travel_frames+.7,travel_frames+15.0,age))
	if progress > .02 and crack_fade > .012 and first.distance_to(head)>3.0:
		_seam(c,first,keep,1.0,s,seed,crack_fade*.79)
		_seam(c,keep,head,1.0,s,seed+1,crack_fade)
	var count := clampi(ceili(len/maxf(12.0,64.0*s)),4,13)
	for i in range(1,count+1):
		var at := lerpf(.061,.938,float(i-1)/maxf(1,count-1))
		var elapsed := age-at*travel_frames
		if elapsed <= 0.0 or elapsed >= 16.0: continue
		var appear := smoothstep(0.0,2.7,elapsed)
		var die := smoothstep(6.0,16.0,elapsed)
		var ink := (1.0-die)*fade
		var angle := i*2.11+seed
		var q := a.lerp(b,at)+n*sin(angle)*7.0*s
		var part := float(posmod(i,5))/4.0
		var w := (41.0+23.0*part)*(0.83+0.25*at)*s
		var h := (65.0+42.0*part)*(0.84+0.33*at)*s
		_arc(c,q,12.0*s+die*9.0*s,4.7*s+die*4.0*s,d.angle(),0.0,TAU,_tint(DUST,ink*.68),2.4*s)
		_stamp(c,BLADE,q,Vector2(w,h*appear*(1.0-die*.56)),.17*sin(angle)+d.y*.12,ink,Vector2(.25,.9),d.x<0.0)
		for k in range(2):
			var side := 1.0 if k==0 else -1.0
			var offset := n*side*(9.0+7.0*elapsed)*s+d*(5.0+sin(angle+k)*7.0)*s
			offset.y -= sin(elapsed*.47)*13.0*s*appear
			_stamp(c,STONE[(i+k)%3],q+offset,Vector2.ONE*(10.0+4.0*part)*s,angle+elapsed,ink*.83)
	var dirt := .86*crack_fade*(1.0-smoothstep(.86,1.0,progress))
	for j in range(4):
		var dir := n*float(j-1.5)*.49+d
		_dart(c,head+dir*(4.0+j*4.0)*s,dir.normalized(),(6.0+j*3.0)*s,2.2*s,_tint(SAND,dirt))


static func _rockblade(c: Node2D, a: Vector2, b: Vector2, p: float, s: float, seed: float, hit: bool, crit: bool) -> void:
	var d := _axis(a,b)
	var n := d.orthogonal()
	var rise := smoothstep(0.0,.19,p)
	var break_down := smoothstep(.48,1.0,p)
	var alive := (1.0-smoothstep(.59,1.0,p))
	var foot := a + Vector2.DOWN*2.0*s
	var flip := d.x < 0.0
	_arc(c,foot,(19.0+89.0*p)*s,(5.0+22.0*p)*s,0.0,0.0,TAU,_tint(DUST,alive*.86),2.5*s)
	for i in 6:
		var theta := i*TAU/6.0 + seed
		var dir := Vector2.from_angle(theta)
		dir.y *= .4
		var corner := foot + dir*(31.0+34.0*p)*s
		_line(c,PackedVector2Array([foot,foot.lerp(corner,.73)+Vector2(-dir.y,dir.x)*3.0*s,corner]),_tint(SHADE,alive*.81),2.0*s)
	var lean := .13*d.y - .09
	var shape := Vector2(171.0,155.0*maxf(.07,rise)*(1.0-break_down*.47))*s
	_stamp(c,BLADE,foot,shape,lean,alive,Vector2(.24,.895),flip)
	for i in range(11):
		var q := i*2.39996+seed
		var v := Vector2(cos(q),sin(q)*.32)
		var radius := (12.0 + 25.0*(i%4)*p + 30.0*p) * s
		var lift := sin(PI*p)*(15.0+float(i%5)*13.0)*s
		var origin := a + v*radius - Vector2(0,lift)
		var size := (12.0+float(i%4)*3.5)*(1.0-break_down*.38)*s
		_stamp(c, STONE[i%3], origin, Vector2(size,size), q+p*3.5, alive*.92)
	if hit:
		var glow := 1.0-smoothstep(.06,.41,p)
		var p0 := foot - Vector2(0,65.0*rise)*s + d*15.0*s
		_dart(c, p0, d, 32.0*s, 4.5*s, _tint(WHITE,glow*.80))
		if crit:
			var tips := PackedVector2Array([p0-d*35.0*s,p0-n*14.0*s,p0+d*12.0*s,p0+n*21.0*s,p0+d*47.0*s])
			_line(c,tips,_tint(YELLOW,glow*.92),8.0*s)
			_line(c,tips,_tint(WHITE,glow),3.4*s)
	_rock_motes(c,a,d,p,s,SAND,seed,.87)


# A rigid projected cross-section. Longitudinal stagger makes both endpoint
# triplets triangles; unequal normal offsets keep all three rails visible
# instead of stacking the two lower colors on the same pixel path.
static func tri_rails(a: Vector2, b: Vector2, s: float) -> Array[PackedVector2Array]:
	var d := _axis(a,b)
	var n := d.orthogonal()
	var offsets := [(-d*23.0-n*24.0)*s, (d*22.0-n*4.0)*s, (d+n*28.0)*s]
	var rails: Array[PackedVector2Array] = []
	for offset: Vector2 in offsets:
		rails.append(PackedVector2Array([a+offset,b+offset]))
	return rails


static func _tri_charge(c: Node2D, a: Vector2, b: Vector2, age: float, p: float, s: float) -> void:
	var d := _axis(a,b)
	var rails := tri_rails(a,b,s)
	var outline := PackedVector2Array([rails[0][0],rails[1][0],rails[2][0],rails[0][0]])
	_line(c,outline,_tint(WHITE,.32+p*.51),1.8*s)
	for i in range(3):
		var o := rails[i][0]
		_arc(c,o,12.6*s,9.4*s,d.angle(),i*2.5-age*.11,4.9,_tint(TRI[i],.47+p*.36),2.25*s)
		_stamp(c,NODES[i],o,Vector2.ONE*(21.0+9.0*p)*s,age*.12+i*TAU/3.0,.55+p*.44)


# Each current strip starts at its own emitter, flies along the same exact
# direction and remains at its own tip while the one real contact holds.
static func _tri_stream(c: Node2D, a: Vector2, b: Vector2, age: float, s: float, opacity: float) -> void:
	var span := a.distance_to(b)
	if span < .5 or opacity <= .01:
		return
	var d := _axis(a,b)
	var rails := tri_rails(a,b,s)
	var pulse := .89+.11*sin(age*.51)
	for i in range(3):
		var rail := rails[i]
		var shade: Color = TRI_SHADE[i]
		var ink: Color = TRI[i]
		_line(c,rail,_tint(shade,opacity*.39),18.2*s)
		_line(c,rail,_tint(ink,opacity*.96),10.9*s)
		_line(c,rail,_tint(ink.lightened(.56),opacity*pulse),5.8*s)
		_line(c,rail,_tint(WHITE,opacity*.89),2.25*s)
		var motes := clampi(floori(span/(46.0*s)),1,12)
		for j in range(motes):
			var k := fposmod(float(j)/float(motes)+age*.081+i*.173,1.0)
			var pos := rail[0].lerp(rail[1],k)
			_dart(c,pos,d,minf(span*.52,18.5*s),1.65*s,_tint(WHITE,opacity*.87))
			if j%2 == 0:
				_stamp(c,NODES[i],pos,Vector2.ONE*12.9*s,d.angle(),opacity*.77)
		_stamp(c,NODES[i],rail[0],Vector2.ONE*21.5*s,d.angle()+i*.31,opacity*.88)
		_stamp(c,NODES[i],rail[1],Vector2.ONE*17.5*s,d.angle()+i*.38,opacity*.96)


# Three small, separate tips answer a single shared HP receipt. There is no
# center blossom, nexus, area ring, or damage gameplay at the accents.
static func _tri_parallel_impact(c: Node2D, a: Vector2, b: Vector2, age: float, p: float, s: float) -> void:
	var d := _axis(a,b)
	var n := d.orthogonal()
	var rails := tri_rails(a,b,s)
	var alpha := 1.0-smoothstep(.18,1.0,p)
	for i in range(3):
		var o := rails[i][0]
		var ink: Color = TRI[i]
		_stamp(c,NODES[i],o,Vector2.ONE*(14.0+6.2*sin(PI*p))*s,d.angle()+i*.8,alpha)
		_dart(c,o,d,(18.0+8.0*p)*s,4.1*s,_tint(ink,alpha*.94))
		for k in range(3):
			var ray := (d + n*(k-1)*.48).normalized()
			var pos := o+ray*(6.5+18.5*p+3.2*k)*s
			_dart(c,pos,ray,(5.0+3.0*sin(age*.21+k))*s,1.55*s,_tint(ink,alpha*.91))


static func _tri_slip(c: Node2D, a: Vector2, b: Vector2, p: float, s: float) -> void:
	var d := _axis(a,b)
	var tip := a+d*(12.0+46.0*p)*s
	var tail := tip-d*(37.0-23.0*p)*s
	var opacity := .80*(1.0-smoothstep(.1,1.0,p))
	var rails := tri_rails(tail,tip,s)
	for i in range(3):
		_line(c,rails[i],_tint(TRI_SHADE[i],opacity*.54),(7.4-4.0*p)*s)
		_line(c,rails[i],_tint(TRI[i],opacity),(3.6-1.8*p)*s)


static func _arc_bolt(c: Node2D, a: Vector2, b: Vector2, wiggle: float, seed: float, edge: Color, ink: Color, width: float) -> void:
	var n := _axis(a,b).orthogonal()
	var ps := PackedVector2Array([a])
	for i in range(1,6):
		var f := float(i)/6.0
		ps.append(a.lerp(b,f) + n*wiggle*sin(i*3.59+seed))
	ps.append(b)
	_line(c,ps,edge,width*2.8)
	_line(c,ps,ink,width)


static func _cannon(c: Node2D, o: Vector2, b: Vector2, age: float, intensity: float, s: float, live: bool) -> void:
	var d := _axis(o,b)
	var n := d.orthogonal()
	var r := (15.0+24.0*intensity)*s
	if live:
		var length := r*2.43
		_dart(c,o-d*length*.53,d,length, r*.47, _tint(DEEP,.58))
		_dart(c,o-d*length*.44,d,length*.86,r*.29,_tint(BLUE,.78))
		for i in range(4):
			var v := float(i)
			_arc_bolt(c,o-d*(22.0+v*18.0)*s+n*sin(v*2.2+age*.44)*r*.5,o,
				(2.0+v*1.3)*s,age*.77+v*2.6,_tint(DEEP,.6),_tint(BLUE,.88),2.2*s)
	for i in range(2):
		var q := d.angle()+float(i)*PI/2.0+age*.037
		var reach := r*(1.12+float(i)*.20)*(1.0+(.47 if not live else 0.0)*(1.0-intensity))
		_arc(c,o,reach,r*.67,q,float(i)*1.75+age*.19,3.52,_tint(DEEP,.52),6.0*s)
	_stamp(c,ORB,o,Vector2.ONE*2.78*r,age*.041, .85+intensity*.15)
	for i in range(2):
		var q := d.angle()+float(i)*PI/2.0+age*.037
		var reach := r*(1.12+float(i)*.20)*(1.0+(.47 if not live else 0.0)*(1.0-intensity))
		_arc(c,o,reach,r*.67,q,float(i)*1.75+age*.19-PI,2.71,_tint(BLUE,.73),3.2*s)
	for i in range(7):
		var q := .69*i+age*.23
		var v := Vector2.from_angle(q)
		var outer := o+v*(r*(1.09+float(i%3)*.31))
		if live:
			_arc_bolt(c,o+v*r*.77,outer,2.7*s,age+i*3.2,_tint(DEEP,.49),_tint(WHITE,.85),1.75*s)
		else:
			var k := 1.0-fposmod(age*.052 + i*.213,1.0)
			_dart(c,o+v*r*(.67+1.63*k),v,9.8*s*k,1.9*s,_tint(BLUE,.55+k*.4))


# An inward electric storm, not merely a scaled-up flight sprite.
static func _zap_charge(c: Node2D, o: Vector2, b: Vector2, age: float, p: float, s: float) -> void:
	var d := _axis(o,b)
	var pressure := smoothstep(.04,1.0,p)
	var core := (15.0+41.0*pressure)*s
	var reach := (124.0-22.0*pressure)*s
	var flare := smoothstep(.43,.97,p) * (.77+.23*sin(age*1.13))
	c.draw_circle(o,core*1.23,_tint(BLUE,.075+pressure*.12),true,-1.0,true)
	for i in range(10):
		var f := float(i)
		var q := f*TAU/10.0 + sin(age*.19+f)*.15 - age*.061
		var axis := Vector2.from_angle(q)
		var to := o + axis*core*.73
		var origin := o + axis*reach*(.84+fmod(f,3.0)*.22)
		var intake := fposmod(age*.12+f*.213,1.0)
		var frac := smoothstep(.0,1.0,intake)
		var start := origin.lerp(to,frac*.59)
		var side := axis.orthogonal()
		var a0 := .24+pressure*.5 + (fmod(f,2.0)*.15)
		_arc_bolt(c,start,to, (8.0+fmod(f,3.0)*4.0)*s,age*.91+f*4.1,
			_tint(DEEP,a0*.72),_tint(BLUE.lerp(YELLOW,fmod(f,3.0)*.30),a0), (1.2+pressure*1.64)*s)
		if i%2 == 0:
			var fork := start.lerp(to,.35)
			_arc_bolt(c,fork,start+side*(21.0+10.0*pressure)*s,9.0*s,f*3.35+age,
				_tint(DEEP,a0*.42),_tint(WHITE,a0*.75),1.65*s)
		_dart(c,origin.lerp(to,frac),-axis, (12.0+18.0*pressure)*s,3.0*s,_tint(WHITE,a0))
	for k in range(3):
		var arc_age := age*(.38+float(k)*.09)
		var ring := core*(1.32+float(k)*.24)
		var az := d.angle()+float(k)*TAU/3.0
		_arc(c,o,ring,ring*.63,az,arc_age+float(k),4.2,_tint(DEEP,.54),8.2*s)
		_arc(c,o,ring,ring*.63,az,arc_age+float(k),3.5,
			_tint(BLUE.lerp(YELLOW,float(k)*.43),.57+pressure*.38),3.25*s)
	_stamp(c,ORB,o,Vector2.ONE*2.64*core,age*.071,.83+.17*pressure)
	_dart(c,o,d,(25.0+55.0*flare)*s,(7.0+15.0*flare)*s,_tint(WHITE,.53+flare*.45))
	_dart(c,o,d.orthogonal(),(18.0+40.0*flare)*s,(4.0+8.0*flare)*s,_tint(BLUE,.47+flare*.42))


static func _cannon_burst(c: Node2D, a: Vector2, b: Vector2, age: float, p: float, s: float, ink := 1.0) -> void:
	var d := _axis(a,b)
	var vanish := (1.0-smoothstep(.32,1.0,p))*ink
	var squash := 1.0-smoothstep(.05,.25,p)
	var expansion := 1.0-pow(1.0-clampf(p/.63,0.0,1.0),3.0)
	var rad := (47.0+137.0*expansion)*s
	if p < .48:
		_stamp(c,ORB,a,Vector2(166.0-75.0*squash,80.0+54.0*squash)*s,d.angle(),
			vanish*(1.0-smoothstep(.09,.48,p)))
		_dart(c,a,d,(55.0+124.0*expansion)*s,(15.0+25.0*squash)*s,_tint(WHITE,vanish*squash))
	for j in range(3):
		var k := float(j)
		var radius := rad*(.52+k*.24)
		var ellipse := .61 + .05*k
		var q := d.angle()+k*.41
		_arc(c,a,radius,radius*ellipse,q,-2.7+p*k,5.21,_tint(DEEP,.39*vanish),10.0*s)
		_arc(c,a,radius,radius*ellipse,q,-2.3+p*k,4.51,
			_tint(BLUE.lerp(YELLOW,k*.45),.85*vanish),3.5*s)
	for i in range(11):
		var f := float(i)
		var q := f*TAU/11.0 + d.angle()*.21 + p*.16
		var v := Vector2.from_angle(q)
		var n := v.orthogonal()
		var tip := a + v*rad*(.83+fmod(f,4.0)*.145) + d*rad*.115
		var root := a + v*rad*.11
		var mid := root.lerp(tip,.43) + n*(8.0+fmod(f,2.0)*7.0)*s
		var amp := (5.0+fmod(f,4.0)*3.8)*s
		var flash := vanish*(.79+.21*sin(age*.8+f*3.22))
		_arc_bolt(c,root,mid,amp*.68,age*.92+f*4.81,_tint(DEEP,.67*flash),_tint(WHITE,.95*flash),4.1*s)
		_arc_bolt(c,mid,tip,amp,age*.68+f*3.71,_tint(BLUE,.71*flash),_tint(YELLOW,flash),3.6*s)
		for j in range(2):
			var dir := v.rotated(float(j*2-1)*(.26+.09*fmod(f,3.0)))
			_arc_bolt(c,mid.lerp(tip,.25),mid+dir*rad*(.56+float(j)*.17),amp*.67,
				age*.86+f*3.91+float(j),_tint(DEEP,.55*flash),_tint(BLUE,.91*flash),2.2*s)
		_dart(c,tip+v*(5.0+31.0*p)*s,v,(13.0+7.0*fmod(f,3.0))*s,3.7*s,_tint(WHITE,.86*flash))


static func _rock_load(c: Node2D, a: Vector2, b: Vector2, age: float, p: float, s: float) -> void:
	var d := _axis(a,b)
	var n := d.orthogonal()
	for i in range(4):
		var q := i*TAU/4.0+age*.2
		var c0 := a + (d*(15.0 + cos(q)*22.0) + n*sin(q)*15.0 - Vector2(0,(i%3)*4))*s
		var size := Vector2.ONE*(13.0+float(i%3)*3)*s*(.6+p*.4)
		_stamp(c,STONE[i%3],c0,size,q,.30 + .6*p)


static func _rock_shot(c: Node2D, a: Vector2, b: Vector2, age: float, s: float, i: int) -> void:
	var d := _axis(a,b)
	var n := d.orthogonal()
	var variety := posmod(i,3)
	var spin := age*(.155+float(variety)*.035) + i*1.71
	# Match Aura Sphere's settled 124-world-unit opaque body, not its blue halo.
	# The narrow slab keeps comparable core area while having a shorter side.
	# This scale is visual only: the ranged collision width stays 25.
	var stamp_diameter := (146.0 if variety == 2 else 142.0)*s
	var traveled := a.distance_to(b)
	var trailing := smoothstep(8.0, 66.0*s, traveled)
	for j in range(8,0,-1):
		var q := float(j)/8.0
		var run := minf(traveled, (33.0+q*99.0)*s)
		var prev := b-d*run+n*sin(j*2.07+i)*(7.0+18.0*q)*s
		c.draw_circle(prev,maxf(.85,9.0-float(j)*.85)*s,_tint(DUST,trailing*(.40-q*.34)))
		_dart(c,prev,d,(11.0-j*.72)*s,(1.4+q*1.7)*s,_tint(SAND,trailing*(.53-q*.42)))
		if j % 3 == 0:
			var chip := (6.0 + float(j % 4)*1.8)*s
			_stamp(c,STONE[(variety+j)%STONE.size()],prev+n*cos(j*2.6)*10.0*s,
				Vector2(chip,chip),spin*.8+j, trailing*(.68-q*.41))
	_stamp(c,ROCK_BLAST_CHUNK[variety],b,Vector2.ONE*stamp_diameter,spin,1.0)

static func _rock_contact(c: Node2D, a: Vector2, b: Vector2, p: float, s: float, i: int, alpha: float) -> void:
	var d := _axis(a,b)
	var f := (1.0-smoothstep(.07,1.0,p))*alpha
	var r := (11.0+32.0*smoothstep(.0,.55,p))*s
	_arc(c,a,r,r*.53,d.angle(),-.93,5.10,_tint(DUST,f),4.0*s)
	for j in range(7):
		var q := float(j)*2.39996+float(i)*3.1
		var v := Vector2.from_angle(q)
		var c0 := a+(v+d*.25)*(11.0+35.0*p)*s-Vector2.UP*(-sin(PI*p)*float(j%3)*8.0*s)
		var size := Vector2.ONE*(11.0+float(j%3)*2.9)*s
		_stamp(c,STONE[j%3],c0,size,q+p*5.0,f)
	_dart(c,a,d,(20.0+p*8.0)*s,6.0*s,_tint(WHITE,f*(1.0-smoothstep(.02,.43,p))))
	_rock_motes(c,a,d,p,s,DUST, float(i), alpha*.82)


# Material crossing the endpoint drifts in the projectile direction rather
# than implying a creature or guard stopped it.
static func _rock_slip(c: Node2D, a: Vector2, b: Vector2, p: float, s: float, i: int) -> void:
	var d := _axis(a,b)
	var n := d.orthogonal()
	var fade := .72*(1.0-smoothstep(.06,1.0,p))
	for j in range(5):
		var q := float(j)
		var pos := a+d*(23.0+42.0*p-q*7.0)*s+n*sin(q*2.41+i)*(3.0+9.0*p)*s
		var r := (3.0+q*.72+4.0*p)*s
		c.draw_circle(pos,r,_tint(DUST,fade*(.35+q*.035)))
		_dart(c,pos,d,(6.0+q*.53)*s,1.9*s,_tint(SAND,fade*.67))
	for j in range(2):
		var side := float(j*2-1)
		var pos := a+d*(17.0+36.0*p+j*7.0)*s+n*side*(6.0+11.0*p)*s
		_stamp(c,STONE[posmod(i+j,STONE.size())],pos,Vector2.ONE*(10.0+j*4.0)*s,j+p*3.0,fade)


static func _rock_motes(c: Node2D, a: Vector2, d: Vector2, p: float, s: float, tone: Color, seed: float, alpha: float) -> void:
	var fade := (1.0-smoothstep(.22,1.0,p))*alpha
	for i in range(10):
		var q := i*2.39996+seed
		var dir := Vector2.from_angle(q)
		var v := Vector2(dir.x,dir.y*.65)+d*.25
		var pos := a+v*(15.0+float(i%4)*6.6+58.0*p)*s
		_dart(c,pos,dir,(4.0+float(i%3)*2.4)*s,2.2*s,_tint(tone,fade))


static func _rage_cast(c: Node2D, a: Vector2, b: Vector2, age: float, p: float, s: float, round_no: int) -> void:
	var d := _axis(a,b)
	var steps := (12.0+17.0*p)*s
	_arc(c,a,steps*2.2,steps*.52,d.angle(),age*.12,TAU*.87,_tint(PLUM,.74),6.0*s)
	_arc(c,a,steps*2.2,steps*.52,d.angle(),age*.12+PI,PI*.82,_tint(RED,.72),2.7*s)
	for i in 7:
		var q := i*TAU/7.0+age*.097
		var mid := a+Vector2(cos(q)*steps*1.75,sin(q)*steps*.53).rotated(d.angle())-Vector2(0,13.0)*s
		var w := (21.0+float(round_no)*3.0)*s
		_stamp(c,SCALE,mid,Vector2(w,w),q,.61+p*.33)


static func _rage_ribbon(c: Node2D, pts: PackedVector2Array, normals: PackedVector2Array, widths: PackedFloat32Array, ratio: float, tone: Color, opacity: float) -> void:
	var count := pts.size()
	for i in range(1,count):
		var u := float(i)/maxf(1.0,count-1)
		var from_u := float(i-1)/maxf(1.0,count-1)
		var from := pts[i-1]
		var hit := pts[i]
		if from.distance_squared_to(hit)<.01: continue
		var edge_a := normals[i-1]*widths[i-1]*ratio
		var edge_b := normals[i]*widths[i]*ratio
		var x := from+edge_a
		var y := from-edge_a
		var v := hit+edge_b
		var w := hit-edge_b
		var start := _tint(tone,opacity*pow(from_u,.83))
		var end := _tint(tone,opacity*pow(u,.83))
		if absf((v-x).cross(y-x))>.05:
			c.draw_primitive(PackedVector2Array([x,y,v]),PackedColorArray([start,start,end]),PackedVector2Array())
		if absf((v-y).cross(w-y))>.05:
			c.draw_primitive(PackedVector2Array([y,w,v]),PackedColorArray([start,end,end]),PackedVector2Array())


# Split tapered ribbons are built directly from the path samples; never
# interpolate the target as a source of trail geometry.
static func _rage_wake(c: Node2D, a: Vector2, b: Vector2, trail: PackedVector2Array, age: float, s: float, round_no: int, alpha: float) -> void:
	var ps := trail.duplicate()
	if ps.size() < 2: ps = PackedVector2Array([a,b])
	var count := ps.size()
	var red_dark := Color("#47112b")
	var red_hot := Color("#ff4565")
	var pink_hot := Color("#ffae9b")
	var baselines := [PackedVector2Array(), PackedVector2Array()]
	var contour := PackedVector2Array()
	var normals := PackedVector2Array()
	var widths := PackedFloat32Array()
	for i in range(count):
		var u := float(i)/maxf(1.0,count-1)
		var d := _axis(ps[maxi(0,i-1)],ps[mini(count-1,i+1)])
		var n := d.orthogonal()
		var width := (2.0 + 29.0*pow(u,.72) + round_no*1.9*u)*s
		var pos := ps[i] + Vector2.DOWN*4.0*s
		contour.append(pos)
		normals.append(n)
		widths.append(width)
		for k in range(2):
			var side := float(k*2-1)
			baselines[k].append(pos + n*side*width*(.76+.17*sin(age*.22+u*8.3+k*1.35)))
	_rage_ribbon(c,contour,normals,widths,1.12,red_dark,alpha*.96)
	_rage_ribbon(c,contour,normals,widths,.78,CRIMSON,alpha*.95)
	_rage_ribbon(c,contour,normals,widths,.44,red_hot,alpha*.94)
	_rage_ribbon(c,contour,normals,widths,.19,pink_hot,alpha*.96)
	_rage_ribbon(c,contour,normals,widths,.072,WHITE,alpha*.85)
	for k in range(2):
		var side := float(k*2-1)
		var edge: PackedVector2Array = baselines[k]
		for i in range(1,count):
			var u := float(i)/maxf(1.0,count-1)
			var d := _axis(edge[i-1],edge[i])
			var heat := alpha*u
			_line(c,PackedVector2Array([edge[i-1],edge[i]]),_tint(red_hot,heat*.85),(2.3+3.4*u)*s)
			if i%2 == k or i==count-1:
				var mid := edge[i].lerp(edge[i-1],.41) + d.orthogonal()*side*6.7*s
				var w := (31.0+24.0*u+round_no*3.0)*s
				_stamp(c,SCALE,mid,Vector2(w,w*.72),d.angle()+side*(.27+.19*sin(age*.50+i)),heat*.95)
				_dart(c,mid+d.orthogonal()*side*(12.0+6.0*sin(i*2.1))*s,d.rotated(side*.31),16.0*s,2.3*s,_tint(WHITE,heat*.76))
	var lead := _axis(ps[-2],b)
	_dart(c,b-lead*17.0*s+Vector2.DOWN*4.0*s,lead,29.0*s,5.9*s,_tint(WHITE,alpha*.84))


static func _rage_fan(c: Node2D, a: Vector2, b: Vector2, p: float, s: float, round_no: int, total: int, ink: float) -> void:
	var d := _axis(a,b)
	var alpha := ink*(1.0-smoothstep(.29,1.0,p))
	var finishing := round_no >= total and total >= 2
	var true_hit := ink>.75
	var span := 1.91 if finishing else 1.29
	var k := 1.36 if finishing else 1.0
	var r := (34.0+118.0*smoothstep(0.0,.7,p))*s*k*(1.0 if true_hit else .68)
	_arc(c,a,r,r*.51,d.angle(),-span,span*2.0,_tint(PLUM,.91*alpha),20.0*s*k)
	_arc(c,a,r,r*.51,d.angle(),-span*.91,span*1.82,_tint(CRIMSON,.98*alpha),9.2*s*k)
	_arc(c,a,r,r*.51,d.angle(),-span*.76,span*1.52,_tint(RED,.97*alpha),4.0*s*k)
	if true_hit:
		var pressure := smoothstep(0.0,.44,p)
		var blast := alpha*(1.0-smoothstep(.18,.73,p))
		_arc(c,a,r*1.13,r*.38,d.angle(),-PI,TAU,_tint(CRIMSON,blast*.46),6.0*s*k)
		_arc(c,a,r*.70,r*.34,d.angle(),-span*.84,span*1.68,_tint(WHITE,.86*blast),3.1*s*k)
		_arc(c,a,r*.79,r*.37,d.angle(),-span,span*2.0,_tint(RED,.93*blast),5.4*s*k)
		_dart(c,a,d,(26.0+16.0*pressure)*s*k,(12.0-5.0*pressure)*s*k,_tint(WHITE,blast))
	var count := 15 if finishing else 11
	for i in range(count):
		var q := -span+2.0*span*float(i)/maxf(1,count-1)
		var ud := d.rotated(q)
		var rise := (8.0+16.0*float(i%3))*sin(p*PI)
		var p0 := a+ud*(r*.78+float(i%3)*11.0*s)-Vector2(0,rise)*s
		var w := (29.0+float(i%3)*7.0)*s*k
		_stamp(c,SCALE,p0,Vector2(w,w*.78),ud.angle()+.25*(i%3-1),alpha)
		_dart(c,p0+ud*(18.0+float(i%3)*5.0)*s,ud,(17.0+float(i%3)*3.0)*s,3.5*s,_tint(RED,alpha*.85))
		if true_hit and i%2 == 0:
			_dart(c,p0+ud*30.0*s-Vector2(0,rise)*s,ud,(15.0+10.0*p)*s,2.5*s,_tint(WHITE,alpha*.8))


static func _after_status(c: Node2D, a: Vector2, age: float, p: float, s: float, status: String) -> void:
	var alpha := (1.0-smoothstep(.34,1.0,p))
	match status.to_lower():
		"paralysis", "paralyze", "paralyzed", "par", "麻痹", "麻痺":
			for i in range(5):
				var t := age*.27 + i*1.74
				var n := Vector2.from_angle(t)
				var point := a+n*(15.0+8.0*sin(t*2.3))*s
				_arc_bolt(c,point,point+n.rotated(.66)*18.0*s,3.0*s,t,_tint(BLUE,.43*alpha),_tint(YELLOW,alpha*.9),1.65*s)
		"burn", "burned", "brn", "灼伤", "灼傷":
			for i in range(7):
				var shift := fposmod(age*.065 + i*.166,1.0)
				var pos := a+Vector2(sin(age*.2+i*2.51)*(22.0-shift*7.0),-8.0-shift*29.0)*s
				_stamp(c,NODES[0],pos,Vector2(15,15)*s,shift-.4,alpha*(1.0-shift))
		"freeze", "frozen", "frz", "冰冻", "冰凍":
			for i in range(6):
				var q := i*TAU/6.0-.3
				var v := Vector2.from_angle(q)
				_stamp(c,NODES[1],a+v*22.0*s,Vector2(22,24)*s,q+PI/2.0,alpha*.88)
		"confusion", "confuse", "confused", "混乱", "混亂":
			for i in range(8):
				var q := i*TAU/8.0+age*.12
				var dir := Vector2.from_angle(q)
				var point := a+Vector2(dir.x*34,dir.y*14)*s-Vector2(0,19)*s*(1.0-p)
				_stamp(c,SCALE,point+Vector2(dir.x,-dir.y)*5.0*s,Vector2(21,21)*s,q,alpha*.36)
				_dart(c,point,dir,9.0*s,3.0*s,_tint(LILAC,alpha*.74))
			_arc(c,a,31.0*s,12.0*s,.09,age*.16,3.7,_tint(CRIMSON,alpha*.67),2.1*s)

extends RefCounted
## All positions are projected battle-canvas pixels. No retained timers,
## mutable RNG, hit detection or extra effect nodes. Each stamp resets its
## CanvasItem transform, so it also works in arena/clash presentation passes.
const MOTIFS: Texture2D = preload("res://assets/effects/starter_signature/motifs.png")
const ARROW := 662
const LARIAT := 663
const ARIA := 664
const DRUM := 778
const PYRO := 780
const SNIPE := 745
const GHOST := Color("#9768bf")
const MINT := Color("#aae7bd")
const DARK := Color("#47233f")
const RED := Color("#ec5755")
const GOLD := Color("#ffce78")
const AQUA := Color("#74e0e6")
const PINK := Color("#f9cbe7")
const WOOD := Color("#ac8654")
const LEAF := Color("#adcb74")
const FIRE := Color("#ff743c")
const ICE := Color("#c2fff7")
const BLUE := Color("#369fbc")

static func _hash(i: int, salt: int = 0) -> float:
	return fposmod(sin(float(i * 47 + salt * 137 + 13) * 1.617) * 19348.17, 1.0)

static func _col(c: Color, a: float) -> Color:
	return Color(c, clampf(a, 0.0, 1.0))

static func _stamp(c: CanvasItem, i: int, pos: Vector2, size: Vector2, rot: float = 0.0, tint: Color = Color.WHITE) -> void:
	if absf(size.x) < 0.4 or absf(size.y) < 0.4 or tint.a < 0.015:
		return
	c.draw_set_transform(pos, rot, Vector2(signf(size.x), signf(size.y)))
	var sz := size.abs()
	c.draw_texture_rect_region(MOTIFS, Rect2(-sz * 0.5, sz), Rect2((i % 4)*96, floori(i / 4.0)*96, 96, 96), tint)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func _poly(c: CanvasItem, pts: PackedVector2Array, color: Color) -> void:
	if color.a > 0.015:
		c.draw_colored_polygon(pts, color)

static func _arc(c: CanvasItem, o: Vector2, r: Vector2, start: float, span: float, col: Color, w: float, rot: float = 0.0) -> void:
	if r.x < 1.0 or r.y < 0.55 or col.a < 0.015:
		return
	var pts := PackedVector2Array()
	var steps := clampi(ceili(absf(span)*r.x/9.0), 6, 42)
	pts.resize(steps+1)
	for j in range(steps+1):
		var theta := start + span * j / steps
		pts[j] = o + (Vector2.from_angle(theta)*r).rotated(rot)
	c.draw_polyline(pts, col, maxf(0.8,w), true)

static func _ribbon(c: CanvasItem, pts: PackedVector2Array, width: float, tint: Color) -> void:
	if pts.size() < 2 or tint.a < 0.015:
		return
	# Quads rather than one polygon: tight turns in the recorded path can
	# fold over, but each segment still triangulates correctly.
	var prev := pts[0]
	for j in range(1,pts.size()):
		var now := pts[j]
		var seg := now-prev
		if seg.length_squared() > 0.3:
			var n := seg.normalized().orthogonal() * width
			var lo := float(j-1)/(pts.size()-1)
			var hi := float(j)/(pts.size()-1)
			_poly(c, PackedVector2Array([prev+n*(0.04+lo),now+n*(0.04+hi),now-n*(0.04+hi),prev-n*(0.04+lo)]), _col(tint,tint.a*(0.2+0.8*hi)))
		prev=now

static func _spikes(c: CanvasItem, o: Vector2, s: float, p: float, a: Color, b: Color, count: int, length: float, salt: int) -> void:
	var fade := (1.0-smoothstep(0.58,1.0,p))
	for i in range(count):
		var v := Vector2.from_angle(TAU*(i+_hash(i,salt)*0.55)/count)
		var z := _hash(i,salt+1)
		var dist := s*(5+length*(0.2+p*0.72)*(0.30+0.70*z))
		var base := o+v*dist
		var n := v.orthogonal()*s*(1.2+2.8*(1.0-p))*(0.6+z)
		var vlen := v * s*(0.38+0.62*z)*(3+length*0.55*(1-p))
		_poly(c,PackedVector2Array([base-n,base+vlen,base+n,base-vlen*0.23]),_col(a if i%3 else b, fade*(0.55+z*0.45)))

static func _motes(c: CanvasItem, i: int, pos: Vector2, s: float, p: float, count: int, reach: float, salt: int, tint: Color=Color.WHITE) -> void:
	var fade := (1.0-smoothstep(0.55,1.0,p))*tint.a
	for j in range(count):
		var ang := TAU*(j+_hash(j,salt)*0.7)/count
		var unit := Vector2.from_angle(ang)
		unit.y*=0.73
		var z := _hash(j,salt+2)
		var ctr := pos + unit*s*reach*(0.15+p*0.85)*(0.44+0.7*z)
		ctr.y+=s*(28*p*p-22*p)
		var size := s*(5.0+10.0*z)*(0.5+0.5*fade)
		_stamp(c,i,ctr,Vector2(size,size),ang+1.8*p,_col(tint,fade))

static func _after(c: CanvasItem, a: Vector2, b: Vector2, v: Vector2, s: float, t: float, color: Color, edge: Color, long: float) -> void:
	var d := minf(long*s, a.distance_to(b))
	if d < 2:
		return
	var n := v.orthogonal()
	var p := PackedVector2Array([b-v*d,b-v*d*0.7+n*(sin(t*10.0)*2.5*s),b-v*d*0.33-n*2*s,b])
	_ribbon(c,p,3*s,_col(color,0.70))
	c.draw_line(b-v*d*0.62+n*1.4*s,b-v*4*s,edge,maxf(1.0,s),true)

# Coarse dust puffs have an uneven lithographic silhouette and cool underside.
static func _dust(c:CanvasItem,o:Vector2,s:float,t:float,fade:float,salt:int,ink:Color) -> void:
	for j in range(5):
		var a := TAU*_hash(j,salt)
		var r := s*(3+6*_hash(j,salt+1))
		var drift := Vector2(cos(a)*(6+8*t),sin(a)*(2+4*t)-9*t)*s
		var q := o+drift
		var pts := PackedVector2Array()
		for k in range(7):
			pts.append(q+Vector2.from_angle(TAU*k/7)*r*(0.80+0.2*_hash(k,salt+j))*Vector2(1,0.62))
		_poly(c,pts,_col(ink,fade*(0.50+0.34*_hash(j,salt+3))))

static func _music_note(c:CanvasItem,o:Vector2,s:float,tint:Color) -> void:
	var col := _col(tint,tint.a*0.87)
	c.draw_set_transform(o,-0.12,Vector2(s,s))
	c.draw_circle(Vector2(-4,4),2.2,col)
	c.draw_circle(Vector2(2,3),2.1,col)
	c.draw_polyline(PackedVector2Array([Vector2(-2.3,4),Vector2(-2.3,-4),Vector2(3.7,-5.5),Vector2(3.7,3)]),col,1.5,true)
	c.draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)

static func _arrow(c: CanvasItem, phase:String, o: Vector2, h: Vector2, s: float, t: float, p: float, v: Vector2) -> void:
	var n := v.orthogonal()
	match phase:
		"cast":
			var hand := o+v*s*16
			_dust(c,o+Vector2.DOWN*13*s,s*(1.5-p*0.4),1-p,0.5,24,Color("#594066"))
			_stamp(c,0,hand-v*s*5,Vector2(37+14*p,32)*s,v.angle(),_col(Color.WHITE,0.45+0.5*p))
			for k in range(3):
				var ctr := hand-v*s*(26+8*k)*(1.0-p)+n*s*(k-1)*(14-10*p)
				_stamp(c,0,ctr,Vector2(41,24)*s*(0.6+0.25*p),v.angle()+(k-1)*(1.0-p)*0.45,_col(MINT,0.35+0.3*p))
			_arc(c,hand,Vector2(10+10*p,26)*s,-1.34,2.68,_col(GHOST,0.8),2*s,v.angle())
			c.draw_polyline(PackedVector2Array([hand+n*22*s,hand-v*(8+13*p)*s,hand-n*22*s]),_col(MINT,0.8),maxf(1.0,s),true)
		"flight","clash":
			_after(c,o,h,v,s,t,GHOST,MINT,86)
			for strand in range(2):
				var twist := PackedVector2Array()
				for k in range(13):
					var u := float(k)/12
					var wiggle := sin(u*TAU*1.1-t*15+strand*PI)*(2+4*sin(PI*u))*sin(PI*u)
					twist.append(h-v*(63-54*u)*s+n*wiggle*s)
				_ribbon(c,twist,s*(1.15 if strand else 2.0),_col(MINT if strand else GHOST,0.79))
			for j in range(4):
				var b := fposmod(t*3.1+j*0.25,1)
				var q := h-v*(14+48*b)*s+n*sin(b*5+j)*9*s
				_poly(c,PackedVector2Array([q,q+n*2*s,q-v*4*s,q-n*s]),_col(Color("#44304c"),0.8*(1-b)))
			for j in range(5):
				var k := fposmod(t*4.3+j*0.2,1.0)
				var ctr := h-v*(17+52*k)*s+n*sin(k*5+t*13+j)*6*s
				_stamp(c,0,ctr,Vector2(12,8)*s*(1-k*0.55),v.angle()-0.26,_col(MINT,(1-k)*0.65))
			_stamp(c,0,h-v*18*s,Vector2(62,48)*s,v.angle())
		"hit":
			_spikes(c,h,s,p,MINT,GHOST,12,52,16)
			_motes(c,0,h,s,p,8,71,12,_col(Color.WHITE,0.9))
			_dust(c,h+Vector2.DOWN*11*s,s*(1+1.3*p),p,0.7*(1-p),33,Color("#382740"))
			for j in range(4):
				var a := TAU*j/4+0.3
				var q := h+Vector2.from_angle(a)*s*(10+15*p)
				_stamp(c,6,q,Vector2(10,18)*s*(1.0-p),0.2*sin(t*12+j),_col(Color("#c692fc"),0.65*(1-p)))
			_stamp(c,11,h,Vector2(38,66)*s*(1-p),v.angle()+0.4,_col(MINT,1-p))
		"bound":
			# Three sutures pin the actual ground shadow; no detached status
			# crosshair on targets which are free to switch.
			var pulse := 0.76+0.13*sin(t*6)
			_arc(c,h,Vector2(24,7)*s,0,TAU,_col(DARK,0.84),3*s)
			for j in range(3):
				var q := h+Vector2((j-1)*11,1.4*absf(j-1))*s
				c.draw_line(q+Vector2(-3,4)*s,q+Vector2(4,-4)*s,_col(GHOST,pulse),3*s,true)
				c.draw_line(q+Vector2(-2,2)*s,q+Vector2(3,-3)*s,_col(MINT,pulse),s,true)
			_stamp(c,0,h+Vector2(8,-9)*s,Vector2(35,20)*s,2.2,_col(Color.WHITE,pulse))

static func _lariat(c:CanvasItem,phase:String,o:Vector2,h:Vector2,s:float,t:float,p:float,v:Vector2,history:PackedVector2Array) -> void:
	match phase:
		"cast":
			for sign_ in [-1,1]:
				var signf_ := float(sign_)
				_stamp(c,1,o+Vector2(signf_*16,-4)*s,Vector2(46*signf_,43)*s,-signf_*0.24,_col(Color.WHITE,0.45+0.5*p))
				_arc(c,o,Vector2(22+9*p,9)*s,signf_*PI/4,PI*0.7,_col(GOLD,0.75),2*s,-signf_*0.28)
		"dash","flight","clash":
			var trail := history.duplicate()
			if trail.size() > 16: trail=trail.slice(trail.size()-16)
			if trail.size() < 2: trail=PackedVector2Array([h-v*minf(65*s,o.distance_to(h)),h])
			elif trail[trail.size()-1].distance_squared_to(h)>1: trail.append(h)
			_ribbon(c,trail,8*s,_col(DARK,0.9))
			_ribbon(c,trail,3*s,_col(RED,0.82))
			for j in range(0,trail.size(),maxi(2,ceili(trail.size()/4.0))):
				var q := trail[j]+Vector2.DOWN*14*s
				var k := float(j)/maxi(1,trail.size())
				_dust(c,q,s*(0.5+0.32*k),1.0-k,0.42*(0.4+0.6*k),j,Color("#66504b"))
				_stamp(c,11,q+Vector2(3,-4)*s,Vector2(5,9)*s,v.angle(),_col(GOLD,0.78*k))
			var spin := t*15.0
			for j in range(2):
				var ang := spin+j*PI
				var r := Vector2(42,14)*s
				var top := Vector2.from_angle(ang)*r
				_arc(c,h,r,ang-2.27,2.2,_col(DARK,0.97),8*s,-0.22)
				_arc(c,h,r+Vector2(3,2)*s,ang-1.94,1.86,RED,3.5*s,-0.22)
				_arc(c,h,r+Vector2(5,1)*s,ang-0.77,0.68,GOLD,1.5*s,-0.22)
				_stamp(c,1,h+top.rotated(-0.22),Vector2(30,20)*s,ang+0.9)
		"hit":
			_dust(c,h+Vector2.DOWN*9*s,s*(1.2+2*p),p,0.85*(1-p),44,Color("#483943"))
			_spikes(c,h,s,p,RED,GOLD,22,88,41)
			for j in range(2):
				var r := (26+53*p-j*9)*s
				_arc(c,h,Vector2(r,r*(0.35+0.1*j)),t*4+j*PI,PI*1.72,_col(RED if j else GOLD,1-p),maxf(1,5*(1-p))*s,0.3-j*0.65)
				_stamp(c,1,h+Vector2((j*2-1)*(16+26*p),-4+8*j)*s,Vector2(64*(-1 if j else 1),57)*s*(1-p*0.34),0.14-j*0.25,_col(Color.WHITE,1-p))
			_stamp(c,11,h,Vector2(48,77)*s*(1-p),-0.36,_col(GOLD,1-p))

static func _aria(c:CanvasItem,phase:String,o:Vector2,h:Vector2,s:float,t:float,p:float,v:Vector2) -> void:
	match phase:
		"cast":
			for j in range(7):
				var a := t*1.8+j*TAU/7
				var pos := o+Vector2(cos(a)*(21+14*p),sin(a)*8-11-j%3*4)*s
				_stamp(c,2,pos,Vector2.ONE*s*(9+7*_hash(j,6))*(0.65+p*0.45))
			_arc(c,o,Vector2(24+12*p,8+4*p)*s,0.2+t,PI*1.67,_col(PINK,0.82),2*s)
		"area":
			var r := h.abs()
			if r.x < 2 or r.y < 1:return
			# h is the projection of the CURRENT wavefront radius, not the
			# maximum range; animation never implies volume outside it.
			var fade := 1.0-smoothstep(38.0,48.0,t*60.0)
			for j in range(3):
				var rr := r*(1-j*0.105)
				_arc(c,o,rr,t*0.45+j*0.71,TAU*0.994,_col([AQUA,PINK,ICE][j],fade*(0.89-j*0.19)),s*(3.0 if j==0 else 1.8))
			var count := clampi(int(r.x/(11*s)),6,21)
			for j in range(count):
				var a := TAU*(j+0.5)/count
				var k := _hash(j,86)
				var bp := o+Vector2.from_angle(a)*r*(0.91+0.055*sin(t*2+j))
				bp.y-=s*(3+8*k+3*sin(t*5+j))
				_stamp(c,2,bp,Vector2.ONE*s*(8+13*k),0,_col(Color.WHITE,0.78*fade))
				if j%4==1: _stamp(c,11,bp+Vector2(3,-6)*s,Vector2.ONE*10*s,0,_col(PINK,fade))
		"flight","clash":
			for j in range(8):
				var k := float(j)/8.0
				var q := h-v*s*k*75+v.orthogonal()*sin(k*8+t*5)*s*k*19
				_stamp(c,2,q,Vector2.ONE*s*(30-19*k),0,_col(Color.WHITE,1-k*0.65))
		"hit","cure":
			var color := PINK if phase=="cure" else AQUA
			for j in range(3):
				var delay := 0.10*j
				var phase_p := clampf((p-delay)/0.55,0,1)
				if phase_p>0.0 and phase_p<1.0:
					var pos := h+Vector2((j-1)*20,-j%2*11)*s
					_arc(c,pos,Vector2.ONE*(3+14*phase_p)*s,0,TAU,_col([AQUA,PINK,ICE][j],1-phase_p),1.8*s)
			if phase=="cure":
				for j in range(4):
					var q := h+Vector2((j-1.5)*7,4-16*p)*s
					_stamp(c,6,q,Vector2(10,14)*s*maxf(0,1-2.1*p),0,_col(GOLD,1-p))
					_stamp(c,10,q-Vector2.UP*(3-11*p)*s,Vector2(6,11)*s,PI,_col(ICE,1-p))
			for j in range(4):
				var u := (j-1.5)*0.52
				var q := h+Vector2(sin(u)*(21+23*p),-9-15*sin(p*PI)+absf(u)*7)*s
				_stamp(c,8,q,Vector2((28+18*sin(PI*p))*(-1 if j%2 else 1),36+19*sin(PI*p))*s,u*0.72,_col(Color.WHITE,(1-smoothstep(0.45,1.0,p))*0.89))
			var r := (16+43*p)*s
			_arc(c,h+Vector2.DOWN*8*s,Vector2(r,r*0.31),0,TAU,_col(color,1-p),2.6*s)
			_motes(c,2,h,s,p,10,75,91)
			if phase=="cure":_motes(c,11,h,s,p,5,46,48,PINK)

static func _drum(c:CanvasItem,phase:String,o:Vector2,h:Vector2,s:float,t:float,p:float,v:Vector2) -> void:
	match phase:
		"cast":
			var pos := o+v*19*s+Vector2.DOWN*9*s
			_stamp(c,9,pos,Vector2(42,30)*s*(0.8+p*0.25),0,_col(Color.WHITE,0.6+p*0.4))
			for j in range(2):
				var r := (12+21*fposmod(t*3+j*0.5,1))*s
				_arc(c,pos,Vector2(r,r*0.32),0,TAU,_col(LEAF,0.8-j*0.2),1.8*s)
		"flight","clash":
			var d := o.distance_to(h)
			var n := v.orthogonal()
			# Two bark-covered leaders wind along the ground under the emerging
			# forked roots. Their forks rise off the same low, moving root bed.
			var span := minf(d,141*s)
			for side in [-1.0,1.0]:
				var path := PackedVector2Array()
				for k in range(16):
					var u := float(k)/15
					var along := d-span*(1-u)
					var lateral:float = (sin(along/(19*s)+side*0.77)*5.0+6.0*side)*sin(PI*u)
					path.append(o+v*along+n*lateral*s)
				_ribbon(c,path,6.5*s,_col(Color("#44372f"),0.94))
				_ribbon(c,path,3.8*s,_col(Color("#9b784e"),0.94))
				for j in range(3):
					var idx := 3+j*4
					c.draw_line(path[idx]-Vector2.DOWN*s,path[idx+2]-Vector2.DOWN*s,_col(Color("#d1ac70"),0.85),maxf(1,1.45*s),true)
			# Older roots sink behind the advancing front rather than creating
			# a field of permanent pillars/false collision.
			var gap := 28*s
			var head_index := int(d/gap)
			for j in range(maxi(0,head_index-5),head_index+1):
				var q := o+v*((j+0.25)*gap)
				if (q-o).length()>d: continue
				var z := _hash(j,31)
				var life := clampf((d-(j+0.25)*gap)/(gap*5.2),0,1)
				var tall := minf(life*12,1.0)*(1.0-smoothstep(0.37,1.0,life))
				if tall<0.04:continue
				var next := q+v*gap
				if (next-o).length()>d:next=h
				var crack := PackedVector2Array([q,next.lerp(q,0.69)+n*(z-0.5)*8*s,next.lerp(q,0.31)-n*(z-0.5)*5*s,next])
				c.draw_polyline(crack,_col(Color("#514433"),0.7*(1-life)),2.4*s,true)
				_arc(c,q,Vector2(13+6*tall,3+2*tall)*s,0,TAU,_col(WOOD,0.6*tall),2*s)
				var ht := (42+20*z)*s*tall
				_stamp(c,3,q+Vector2.UP*0.41*ht,Vector2((30+14*z)*(-1 if j%2 else 1)*s,ht),0.16*(z-0.5),_col(Color.WHITE,0.7+0.3*tall))
				for k in range(2):
					var off := Vector2((k*2-1)*(4+10*life),-4-15*sin(life*PI))*s
					_stamp(c,7,q+off,Vector2(9,8)*s,life*3+k,_col(LEAF,tall))
			_dust(c,h,s*0.78,t*0.25,0.8,53,Color("#826b49"))
			_motes(c,7,h,s,0.3+0.18*sin(t*4),4,19,32)
		"hit":
			var swell := 1.0-smoothstep(0.42,1.0,p)
			_dust(c,h,s*(1.4+1.4*p),p,0.85*(1-p),53,Color("#816845"))
			_arc(c,h,Vector2(22+31*p,7+10*p)*s,0,TAU,_col(LEAF,0.82*(1-p)),2.4*s)
			var zc := h+Vector2(-21,7)*s
			c.draw_polyline(PackedVector2Array([zc,zc+Vector2(10,-4)*s,zc+Vector2(13,-1)*s,zc+Vector2(25,-5)*s,zc+Vector2(43,0)*s]),_col(Color("#413630"),swell),2.6*s,true)
			for j in range(3):
				var height := (62+28*int(j==1))*s*(0.72+0.28*sin(PI*p))
				_stamp(c,3,h+Vector2((j-1)*17,-20)*s,Vector2((43+10*int(j==1))*(-1 if j==0 else 1)*s,height),-0.50*(j-1),_col(Color.WHITE,swell))
			_spikes(c,h,s,p,WOOD,LEAF,10,49,71)
			_motes(c,7,h,s,p,11,73,72)
		"slow":
			_arc(c,h+Vector2.DOWN*3*s,Vector2(20,6)*s,0,TAU,_col(LEAF,1-p),2*s)
			for j in range(3):
				var q := h+Vector2((j-1)*8,7+13*p)*s
				_stamp(c,7,q,Vector2(17,14)*s,2.1,_col(LEAF,1-p))

static func _pyro(c:CanvasItem,phase:String,o:Vector2,h:Vector2,s:float,t:float,p:float,v:Vector2) -> void:
	var n := v.orthogonal()
	match phase:
		"cast":
			var q := o+v*s*(12+11*p)+Vector2.DOWN*s*(17-24*absf(sin(p*PI*1.64)))
			# The kick starts with a chipped, dark pebble. Ignition builds
			# around it instead of replacing it with a generic orange sphere.
			_stamp(c,4,q,Vector2.ONE*s*(14+17*p),t*4,_col(Color("#6b8091").lerp(Color.WHITE,smoothstep(0.25,0.95,p)),1))
			for j in range(3):
				var a := t*10+j*TAU/3
				var offset := Vector2.from_angle(a)*s*(7+8*p)
				_stamp(c,6,q+offset,Vector2(10,18)*s*(0.3+0.9*p),a+0.6,_col(Color.WHITE,0.4+0.6*p))
			_arc(c,q,Vector2(10+13*p,6+10*p)*s,-2.6+p,1.8,_col(GOLD,0.9),2*s)
			if p>0.55:
				var kick := (p-0.55)/0.45
				_arc(c,o+Vector2.DOWN*13*s,Vector2(20+10*kick,11+5*kick)*s,-2.5,2.3*kick,_col(GOLD,kick),3*s,v.angle()-0.3)
				_stamp(c,11,q,Vector2(19,31)*s*kick,v.angle()+0.25,_col(GOLD,kick))
		"flight","clash":
			var spin := t*10.3
			var core := 74.0*s # Solid stone ~189 world units vs Aura Sphere opaque diameter 124.
			var back := h-v*core*0.17
			_after(c,o,back,v,s,t,Color("#e95638"),GOLD,96)
			for strand in range(2):
				var wake := PackedVector2Array()
				for k in range(12):
					var life := float(k)/11
					var flare := sin(life*7.3-spin*1.10+strand*PI)*(3+8*life)
					wake.append(back-v*(100-78*life)*s+n*(flare+(strand*2-1)*3)*s)
				_ribbon(c,wake,3.4*s,_col(FIRE,0.85))
				_ribbon(c,wake,1.1*s,_col(GOLD,0.95))
			for j in range(7):
				var life := fposmod(t*3.4+j/7.0,1.0)
				var q := back-v*s*(14+56*life)+n*s*(sin(life*5+4*j+spin)*11*life)
				_stamp(c,6,q,Vector2(21*(1-life)+8,34*(1-life)+14)*s,v.angle()-PI/2+sin(spin+j)*0.20,_col(Color.WHITE,(1-life)*0.82))
			for j in range(4):
				var a := spin+j*TAU/4
				var q := back+Vector2.from_angle(a)*s*28
				_stamp(c,6,q,Vector2(28,42)*s,a-0.25)
			_stamp(c,4,back,Vector2.ONE*core,spin*0.64)
			_arc(c,back,Vector2(28,22)*s,spin-0.7,1.5,GOLD,2.8*s,spin*0.64)
			var braid := PackedVector2Array()
			for k in range(12):
				var a := -2.35+float(k)*0.24
				var skew := sin(spin*0.62)*0.36+0.44
				braid.append(back+(Vector2(cos(a)*29,sin(a)*13+2)*s).rotated(skew))
			_ribbon(c,braid,2.7*s,Color("#ff8c3d"))
			_ribbon(c,braid,1.1*s,Color("#ffe69a"))
			_stamp(c,11,braid[7],Vector2(8,13)*s,spin*0.36,_col(Color.WHITE,0.81))
			for j in range(8):
				var k := fposmod(t*3.2+_hash(j,72),1.0)
				var q := back-v*s*(24+69*k)+n*s*(sin(j*3.4)*(8+17*k))
				_stamp(c,11,q,Vector2(6,9)*s*(1-k*0.55),v.angle(),_col(GOLD,(1-k)*0.82))
		"hit":
			var fade := 1.0-smoothstep(0.52,1.0,p)
			var r := (15+45*(1-pow(1-p,2.0)))*s
			_dust(c,h,s*(1.5+1.8*p),p,0.7*(1-p),85,Color("#644147"))
			_motes(c,4,h,s,p,6,75,65,_col(Color.WHITE,0.83))
			_arc(c,h+Vector2.DOWN*6*s,Vector2(r,r*0.38),0,TAU,_col(FIRE,fade),4.6*s)
			_arc(c,h+Vector2.DOWN*6*s,Vector2(r*1.08,r*0.41),0.2,TAU*0.87,_col(GOLD,fade),1.6*s)
			for j in range(9):
				var a := TAU*j/9
				var z := _hash(j,45)
				var q := h+Vector2(cos(a)*r*0.7,sin(a)*r*0.25-8*s)
				var tall := (28+24*z+33*sin(PI*p))*s
				_stamp(c,6,q+Vector2.UP*tall*0.32,Vector2(0.53*tall,tall),cos(a)*0.72+0.20*sin(t*16+j),_col(Color.WHITE,fade*(0.75+0.25*z)))
			_spikes(c,h,s,p,GOLD,FIRE,16,80,49)
			_motes(c,11,h,s,p,10,80,63,GOLD)
			_stamp(c,11,h,Vector2(66,48)*s*(1-p),0.22,_col(Color.WHITE,1-p))
		"burn":
			for j in range(4):
				var z := _hash(j,12)
				var q := h+Vector2((j-1.5)*7,5-15*p-7*z)*s
				_stamp(c,6,q,Vector2(16,24)*s,0.15*sin(t*11+j),_col(Color.WHITE,1-p))

static func _snipe(c:CanvasItem,phase:String,o:Vector2,h:Vector2,s:float,t:float,p:float,v:Vector2) -> void:
	var n := v.orthogonal()
	match phase:
		"cast":
			var q := o+v*20*s
			for j in range(2):
				var r := (8+8*(1-p)+5*j)*s
				_arc(c,q-v*s*(3+j*3),Vector2(r*0.35,r*0.9),0,TAU,_col(AQUA if j==0 else ICE,0.65+0.2*p),1.25*s,v.angle())
			for j in range(4):
				var a := t*4+j*TAU/4
				var ctr := q+Vector2.from_angle(a)*s*(4+14*(1-p))
				_stamp(c,10,ctr,Vector2(8,13)*s,a-PI/2,_col(ICE,0.8))
			_stamp(c,2,q,Vector2.ONE*s*(16-6*p),0,ICE)
			_stamp(c,11,q,Vector2(14,19)*s*(0.4+0.6*p),0,_col(Color.WHITE,0.85))
		"flight","clash":
			_after(c,o,h,v,s,t,BLUE,ICE,116)
			_stamp(c,5,h-v*23*s,Vector2(74,40)*s,v.angle())
			for j in range(6):
				var k := fposmod(t*4+j/6.0,1.0)
				var q := h-v*(24+64*k)*s+n*(j%2*2-1)*(1+8*k)*s
				_stamp(c,10,q,Vector2(4,10-3*k)*s,v.angle()-PI/2,_col(AQUA,1-k))
		"hit","crit":
			var peak := 1.0-smoothstep(0.40,1.0,p)
			var r := (10+34*p)*s
			_arc(c,h,Vector2(r*0.38,r),0,TAU,_col(ICE,0.84*(1-p)),2*s,v.angle())
			for j in range(13):
				var z := _hash(j,71)
				var ray := v.rotated((j-6)*0.22 + (z-0.5)*0.12)
				var q := h+ray*(6+51*p)*(0.5+0.9*z)*s
				_stamp(c,10,q,Vector2(4+5*z,12+16*z)*s,ray.angle()+PI/2,_col(ICE,1-p))
			_stamp(c,11,h,Vector2(70,42)*s*(1.0-p*0.55),v.angle()-0.36,_col(Color.WHITE,peak))
			if phase=="crit":
				_spikes(c,h,s,p,GOLD,ICE,9,44,61)
				_stamp(c,11,h,Vector2(48,77)*s*(1-p),v.angle()+0.52,_col(Color.WHITE,1-p))

static func _area_outline(c:CanvasItem,o:Vector2,s:float,t:float,p:float,hist:PackedVector2Array) -> void:
	var fade := 1.0-smoothstep(38.0,48.0,t*60.0)
	if p<0.005 or fade<0.015:return
	for j in range(3):
		var pts := PackedVector2Array()
		pts.resize(hist.size()+1)
		var ratio := 1-j*0.08
		for k in range(hist.size()):
			pts[k]=o.lerp(hist[k],ratio)
		pts[hist.size()]=pts[0]
		c.draw_polyline(pts,_col([AQUA,PINK,ICE][j],fade*(0.92-0.18*j)),maxf(1,s*(3.1 if j==0 else 1.7)),true)
	var stride := maxi(2,ceili(hist.size()/16.0))
	for k in range(0,hist.size(),stride):
		var z := _hash(k,86)
		var bp := o.lerp(hist[k],0.925+0.04*sin(t*3+k))
		bp.y-=s*(4+7*z+3*sin(t*5+k))
		_stamp(c,2,bp,Vector2.ONE*s*(8+16*z)*(0.6+0.4*p),0,_col(Color.WHITE,0.86*fade))
		if k%(stride*4)==0:
			_stamp(c,11,bp+Vector2(3,-6)*s,Vector2.ONE*12*s,0,_col(PINK,fade))
		elif k%(stride*4)==stride*2:
			_music_note(c,bp+Vector2(3,-6)*s,s*(0.67+0.23*z),_col(PINK,0.88*fade))

## age_ticks follows battle's 60 Hz clock. start/end are already projected.
## area uses history=projected CURRENT gameplay-radius circumference, p=front fraction.
## dash uses real projected actor history; flight uses impactor's real head.
static func draw_fx(c: CanvasItem, id: int, phase: String, start:Vector2, end:Vector2, scale_factor: float, age_ticks:int, progress:float, direction:Vector2, history:PackedVector2Array=PackedVector2Array()) -> void:
	if not (id in [ARROW,LARIAT,ARIA,DRUM,PYRO,SNIPE]):return
	# One original atlas-art unit spans three world units in the arena.
	var s := maxf(0.035,scale_factor)*3.0
	var t := age_ticks/60.0
	var p := clampf(progress,0.0,1.0)
	var v := direction.normalized()
	if v.is_zero_approx():v=start.direction_to(end)
	if v.is_zero_approx():v=Vector2.RIGHT
	if phase=="miss":
		var color:Color={ARROW:GHOST,LARIAT:RED,ARIA:AQUA,DRUM:LEAF,PYRO:FIRE,SNIPE:ICE}[id]
		# Miss disperses off-axis, never a full-size impact/secondary.
		_motes(c,7 if id==DRUM else (2 if id==ARIA else 11),end,s*0.7,p,4,25,id,_col(color,0.61))
		return
	match id:
		ARROW:_arrow(c,phase,start,end,s,t,p,v)
		LARIAT:_lariat(c,phase,start,end,s,t,p,v,history)
		ARIA:
			if phase=="area" and history.size()>=4: _area_outline(c,start,s,t,p,history)
			elif phase=="area": _aria(c,phase,start,Vector2(start.distance_to(end),start.distance_to(end)*0.52),s,t,p,v)
			else: _aria(c,phase,start,end,s,t,p,v)
		DRUM:_drum(c,phase,start,end,s,t,p,v)
		PYRO:_pyro(c,phase,start,end,s,t,p,v)
		SNIPE:_snipe(c,phase,start,end,s,t,p,v)

static func paint(c: CanvasItem, id: int, phase:String, src:Vector2,dst:Vector2,progress:float,age:float,scale_factor:float=1.0,history:PackedVector2Array=PackedVector2Array()) -> void:
	var key := phase
	if key=="travel":key="dash" if id==LARIAT else "flight"
	if key=="impact":key="hit"
	if key=="secondary":
		match id:
			ARROW:key="bound"
			ARIA:key="cure"
			DRUM:key="slow"
			PYRO:key="burn"
			_:return
	draw_fx(c,id,key,src,dst,scale_factor,roundi(age*60),progress,src.direction_to(dst),history)

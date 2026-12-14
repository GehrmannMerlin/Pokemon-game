extends RefCounted
## Screen-space cels for Sludge Bomb and Sludge Wave. No timing, status or
## contact logic here. +X is the shot axis, +Y is local down in a side view.

const INK := Color("#210f37")
const TAR := Color("#491246")
const JAM := Color("#821862")
const GRAPE := Color("#8735bd")
const SKIN := Color("#cf46b8")
const ROSE := Color("#ff83c4")
const GLAZE := Color("#f2baff")
const LIGHT := Color("#fff0f8")
const OIL := Color("#cff470")
const BOMB := "sludge_bomb"
const WAVE := "sludge_wave"


class Cel:
	var out: Array
	var basis: Transform2D
	var alpha: float

	func _init(ops: Array, space: Transform2D, opacity := 1.0) -> void:
		out = ops
		basis = space
		alpha = opacity

	func fill(tint: Color, shape: Array, opacity := 1.0) -> void:
		var points := PackedVector2Array()
		for j in range(0, shape.size(), 2):
			points.append(basis * Vector2(shape[j], shape[j+1]))
		out.append({"kind":"poly", "points":points, "color":Color(tint, opacity*alpha)})


static func _space(p: Vector2, d: Vector2, k: float) -> Transform2D:
	var n := Vector2(-d.y,d.x)
	if d.x < 0: n = -n
	return Transform2D(d*k,n*k,p)


static func _cord(ops: Array, p: Vector2, q: Vector2, size: float, tint: Color, a: float) -> void:
	if a < .018 or size < .22 or p.distance_squared_to(q) < .04: return
	ops.append({"kind":"line","a":p,"b":q,"width":maxf(.82,size),"color":Color(tint,a)})


static func _bead(ops: Array, p: Vector2, size: float, tint: Color, alpha: float) -> void:
	if size < .53 or alpha < .022: return
	var paint := Cel.new(ops,Transform2D(Vector2.RIGHT*size,Vector2.DOWN*size,p),alpha)
	paint.fill(INK,[-1,-.4, -.45,-1, .42,-1, 1,-.43, 1,.38, .39,1, -.4,1, -1,.37])
	paint.fill(tint,[-.8,-.3, -.33,-.83, .4,-.83, .76,-.32, .63,.37, .1,.55, -.64,.26])
	if size > 1.55:
		paint.fill(LIGHT,[-.59,-.27, -.32,-.68, .12,-.68, -.12,-.26])


# Pinched back, rounded front. The dark skin keeps the specular edge readable
# over both the lawn and the arena's pale stone.
static func _drop(ops: Array, p: Vector2, dir: Vector2, r: float, length: float,
		alpha: float, tint := SKIN) -> void:
	if r < .46 or length < .6 or alpha < .022: return
	var cel := Cel.new(ops,Transform2D(dir*length,dir.orthogonal()*r,p),alpha)
	cel.fill(INK,[-1,0, -.26,-.53, -.03,-1, .32,-.9, .52,-.48, .54,.33, .28,.9, -.05,1, -.33,.43])
	cel.fill(tint,[-.78,0, -.14,-.37, .13,-.65, .39,-.25, .38,.35, .15,.78, -.09,.69, -.28,.24])
	cel.fill(GLAZE,[-.2,.21, .06,.59, .26,.51, .1,.16])


# One irregular heavy lob with an oil slick, two blisters and a sliding glint.
static func _lob(ops: Array, base: Transform2D, phase: float, alpha: float) -> void:
	var c := Cel.new(ops,base,alpha)
	c.fill(INK,[-31,-1, -19,-6, -17,-11, -11,-15, -3,-14, 2,-18, 10,-17,
		15,-13, 16,-8, 20,-5, 21,2, 18,8, 13,10, 10,15, 2,18, -6,16,
		-10,12, -16,12, -21,7, -20,4])
	c.fill(TAR,[-26,-1, -17,-5, -15,-10, -10,-13, -1,-12, 3,-16, 10,-14, 14,-10,
		14,-7, 18,-4, 18,3, 15,7, 10,9, 7,14, 0,15, -9,10, -15,9, -17,3])
	c.fill(GRAPE,[-26,-1, -12,-5, -11,-9, -5,-11, 4,-10, 8,-14, 14,-9, 12,-5, 17,-2,
		15,4, 7,7, 8,10, 2,13, -3,11, -7,5, -16,5, -14,2])
	c.fill(SKIN,[-19,-2, -7,-7, -5,-10, 4,-9, 8,-13, 13,-10, 10,-6, 3,-4, -4,-4, -11,0])
	c.fill(GLAZE,[-8,-7, -4,-11, 4,-10, 8,-14, 12,-10, 8,-9, 3,-7])
	c.fill(LIGHT,[2,-10, 7,-14, 10,-12, 7,-11])
	c.fill(SKIN,[5,6, 8,2, 15,0, 13,4])
	c.fill(ROSE,[-7,7, -1,10, 5,10, 1,13, -4,11])
	c.fill(OIL,[10,-4, 14,-6, 17,-3, 16,0, 14,-2, 9,-2])
	var s := base.x.length()
	_bead(ops,base*Vector2(-8,2.3*sin(phase)),4.5*s,GRAPE,alpha)
	_bead(ops,base*Vector2(2,4+1.5*cos(phase)),2.65*s,OIL,alpha)


# A thick, torn sheet folds over a hollow throat. The lower edge and side
# wash trail the actual contact point instead of suggesting a wide hitbox.
static func _crest(ops: Array, base: Transform2D, phase: float, a: float) -> void:
	var c := Cel.new(ops,base,a)
	c.fill(INK,[-61,20, -45,12, -38,4, -32,-11, -29,-24, -23,-34, -18,-35,
		-12,-43, -4,-46, 2,-44, 5,-40, 12,-39, 17,-32, 16,-26, 12,-23, 12,-16,
		8,-13, 5,-15, 3,-24, -2,-25, -7,-20, -10,-11, -8,-2, -4,4, 4,6,
		8,3, 10,1, 15,2, 18,8, 16,14, 8,19, -7,23, -24,23, -29,21, -40,24, -48,22])
	c.fill(TAR,[-55,19, -41,12, -34,1, -28,-20, -23,-30, -17,-32, -10,-41,
		-3,-44, 3,-38, 10,-37, 15,-31, 12,-27, 8,-26, 8,-18, 5,-25, 0,-28,
		-6,-25, -11,-16, -13,-8, -9,3, -3,8, 7,9, 12,4, 15,8, 13,13, 2,17,
		-13,21, -27,18, -39,22])
	c.fill(JAM,[-52,19, -37,11, -32,-3, -26,-23, -16,-33, -10,-39, -3,-40, 6,-37,
		13,-31, 9,-27, 2,-31, -8,-29, -16,-20, -19,-9, -17,3, -12,9, -20,6,
		-17,14, -5,18, -22,16, -30,14, -38,19])
	c.fill(SKIN,[-41,14, -34,7, -28,-14, -25,-23, -19,-29, -15,-34, -9,-39, 0,-40,
		8,-36, 13,-31, 9,-28, 6,-33, -4,-34, -12,-31, -18,-25, -24,-13, -26,-3, -31,9])
	c.fill(ROSE,[-32,4, -26,-19, -20,-29, -15,-30, -11,-38, -4,-42, 1,-39, 10,-36,
		14,-31, 12,-29, 8,-34, -2,-35, -10,-33, -13,-27, -19,-26, -24,-17])
	c.fill(LIGHT,[-23,-24, -17,-32, -13,-32, -10,-38, -4,-41, -1,-39, -6,-37, -12,-30, -17,-29])
	c.fill(GLAZE,[0,-39, 9,-36, 13,-31, 8,-34, 3,-34])
	c.fill(ROSE,[-8,-24, -3,-29, 4,-27, 7,-22, 2,-25, -2,-26])
	c.fill(SKIN,[-15,2, -11,7, -3,12, 5,11, 12,5, 14,9, 9,14, 0,16, -9,13])
	c.fill(GLAZE,[-9,10, 0,12, 6,10, 11,6, 9,11, 3,13, -1,14])
	c.fill(OIL,[-31,10, -26,-6, -23,-9, -26,2, -25,7])
	c.fill(ROSE,[-51,19, -41,16, -36,15, -31,11, -32,15, -40,18])
	var s := minf(base.x.length(),base.y.length())
	_bead(ops,base*Vector2(-16,-32+sin(phase)*3),4.1*s,ROSE,a)
	_bead(ops,base*Vector2(-30,5+cos(phase)*4),3.25*s,OIL,a)
	_bead(ops,base*Vector2(7,-21+sin(phase)*2),3.4*s,SKIN,a)


static func cast(key: String, p: Vector2, d: Vector2, k: float, t: float, age: int) -> Array:
	var out := []
	if k <= 0 or d.is_zero_approx(): return out
	var phase := age*.32
	if key == BOMB:
		var joint := p+d*(16+8*t)*k
		var tighten := smoothstep(.12,.89,t)
		for i in 3:
			var angle := i*TAU/3+2.8*t
			var arm := Vector2.from_angle(angle)
			var tip := joint+arm*(35-28*tighten)*k
			var middle := joint+arm.rotated(.62)*(19-13*tighten)*k
			_cord(out,joint,middle,k*(3+4*t),TAR,.95)
			_cord(out,middle,tip,k*(2+3*t),GRAPE,.92)
			_drop(out,tip,arm.rotated(-.7),(3+4*t)*k,13*k,.92,GRAPE)
		var size := (.17+.82*smoothstep(0,.92,t)+.065*sin(phase))*k
		_lob(out,_space(joint,d,size),phase,1)
	elif key == WAVE:
		var root := p+Vector2.DOWN*22*k
		# A shallow eddy, not an attack-range preview. Its back dissolves first.
		for i in 12:
			var a := i*TAU/12 + .95*t
			var radius := (20+13*sin(t*PI)+5*t)*k
			var u := Vector2.from_angle(a)*Vector2(1,.34)
			var v := Vector2.from_angle(a+.48)*Vector2(1,.34)
			var keep := (1-smoothstep(.43,1,t))*(.64+.26*sin(a))
			var q := root+u*radius-Vector2.DOWN*k*2.7*sin(i*2+phase)
			_cord(out,q,root+v*radius,(3+4*t)*k,INK,keep)
			_cord(out,q-Vector2.DOWN*2*k,root+v*radius,(2+2*t)*k,ROSE,keep)
			if i%2==0: _bead(out,q,(3+2*sin(a))*k,SKIN,keep)
		var rise := smoothstep(.10,1,t)
		var front := root+d*(14+12*rise)*k-Vector2.DOWN*18*k*rise
		var base := _space(front,d,k).scaled_local(Vector2(.42+.38*rise,.16+.79*rise))
		_crest(out,base,phase,.55+.45*rise)
	return out


static func flight(key: String, p: Vector2, d: Vector2, k: float, age: int, tail: float) -> Array:
	var out := []
	if k <= 0 or d.is_zero_approx(): return out
	var phase := age*.53
	var n := d.orthogonal()
	# tail is a projected distance, not a second speed or an unscaled world length.
	var span := clampf(tail,0,118*k)
	if key == BOMB:
		for i in 3:
			var side := float(i-1)
			var end := p-d*span*(.64-.18*absf(side)+.08*sin(phase+i))
			var thick := 1.0-.4*absf(side)
			end += n*k*(side*14+sin(phase+i)*4)
			if span>16*k:
				var origin := p+n*8*k*side
				_cord(out,origin,end,8*k*thick,TAR,.88)
				_cord(out,origin+n*2*k,end,3.6*k*thick,SKIN,.95)
				_bead(out,end,(3.5+1.5*sin(phase+i))*k,GRAPE,.97)
		for i in 7:
			var u := fposmod(i*.37+age*.063,1)
			var where := span*(.25+.66*u)
			if where<23*k: continue
			var q := p-d*where+n*k*(8+13*u)*sin(1.6*i+.15*age)
			_drop(out,q,d,k*(4.8-3*u),minf(k*(10-4*u),span-where),1-.65*u,GRAPE)
		var body := _space(p,d,k).scaled_local(Vector2(1.04+.085*sin(phase),1-.08*sin(phase)))
		_lob(out,body,phase,1)
	elif key == WAVE:
		var grow := smoothstep(0,68*k,span)
		var base := _space(p,d,k)
		# Low lips curl backwards. A single opaque crest carries the attack.
		for side: float in [-1.,1.]:
			var q := p-d*.44*span+n*side*k*(8+18*grow)
			var r := p-d*.83*span+n*side*k*(9+25*grow)
			var amp := (.44+.08*side)*grow
			_cord(out,p-d*k*5,q,12*k,JAM,amp)
			_cord(out,q,r,7*k,SKIN,amp*.68)
			_drop(out,r,-d,k*3.2,minf(span*.32,k*11),amp,ROSE)
		var squash := .34+.66*grow
		var roll := base.scaled_local(Vector2(squash,1.04+.065*sin(phase)))
		_crest(out,roll,phase,1)
		for i in 6:
			var u := fposmod(i*.39+age*.054,1)
			var off := Vector2(-8-u*46,-37-18*sin(PI*u)+9*u)
			var q := roll*off
			_drop(out,q,-d,k*(3.7-u*2),k*(6+3*u),(.98-u*.70)*grow,ROSE)
	return out


static func _splat(out: Array, p: Vector2, d: Vector2, k: float, t: float, age: int) -> void:
	var keep := 1-smoothstep(.38,1,t)
	var spread := 1-pow(1-t,3)
	var squish := smoothstep(0,.14,t)
	var n := d.orthogonal()
	if t < .54:
		var size := Vector2(.58+.35*squish,1.36+.54*squish)
		_lob(out,_space(p,d,k).scaled_local(size),age*.28,1-smoothstep(.17,.54,t))
	# Blunt, asymmetrical fingers split off into heavy droplets. After the
	# strings break, gravity acts in screen space even for a vertical hit.
	for i in 11:
		var a := i*TAU/11+.16*sin(i*19.3)
		var ray := d.rotated(a)
		var envelope := .5+.5*sin(i*13.72+1.5)
		var reach := 23+29*envelope+maxf(0,ray.dot(d))*28
		var tip := p+(ray*(11+reach*spread)+d*spread*12+Vector2.DOWN*37*t*t)*k
		var width := k*(4+6*envelope)*(1-.7*t)
		var thread := 1-smoothstep(.22+.09*envelope,.52+.08*envelope,t)
		var start := p.lerp(tip,.08+.86*(1-thread))
		_cord(out,start,tip,width*1.6,TAR,thread)
		_cord(out,start,tip,width*.93,GRAPE,thread)
		_cord(out,start,tip,width*.33,ROSE,thread)
		var motion := (ray+Vector2.DOWN*t*t*.90).normalized()
		_drop(out,tip,motion,width,width*(1.3+thread*1.55),keep,GRAPE if i%3 else SKIN)
		if i%2==0:
			_bead(out,tip+ray.rotated(.42)*(8+10*spread)*k,width*.40,OIL if i%4==0 else SKIN,keep)
	if age < 3:
		_cord(out,p-d*k*24,p+d*k*33,4.5*k,LIGHT,1-age*.30)
		_cord(out,p-n*k*20,p+n*k*20,2*k,GLAZE,1-age*.3)


static func _collapse(out: Array, p: Vector2, d: Vector2, k: float, t: float, age: int) -> void:
	var phase := age*.37
	var snap := smoothstep(0,.41,t)
	var tear := smoothstep(.32,.82,t)
	var keep := 1-smoothstep(.52,1.,t)
	var base := _space(p,d,k)
	# Offset lips fold inward. Their shared belly opens from the middle;
	# the growing negative space reveals the fighter before the drips fall.
	for side: float in [-1.,1.]:
		var x := -9+28*snap+8*side
		var y := side*(23-16*snap+18*tear)
		var half := base.translated_local(Vector2(x,y)).scaled_local(
			Vector2((1-.56*tear)*(.93+.16*side),-side*(.9+.22*snap-.57*tear)))
		half.origin += Vector2.DOWN*35*k*t*t
		_crest(out,half,phase+side,keep)
	for i in 9:
		var u := float(i-4)/4
		var lift := (1-u*u)*sin(t*PI)*27
		var q := base*Vector2(7+31*snap+lift+sin(i*7.3)*8,u*(25+34*snap))
		q += Vector2.DOWN*k*t*t*(29+14*cos(i*5))
		var radius := (4+1.6*cos(i*8.7))*k
		var width := radius*(1.7-tear*.9)
		var start := q-d*k*(12+13*sin(i*5.1)+12*snap)
		_cord(out,start,q,width,TAR,1-tear)
		_cord(out,start,q,width*.52,ROSE,1-tear)
		_drop(out,q,(d+Vector2.DOWN*1.45*t*t).normalized(),radius,width*1.55,keep,SKIN)


static func impact(key: String, p: Vector2, d: Vector2, k: float, t: float, age: int) -> Array:
	var out := []
	if k <= 0 or t >= 1 or d.is_zero_approx(): return out
	if key == BOMB:
		_splat(out,p,d,k,t,age)
	elif key == WAVE:
		_collapse(out,p,d,k,t,age)
	return out


static func fade(key: String, p: Vector2, d: Vector2, k: float, t: float, age: int) -> Array:
	var out := []
	if k <= 0 or t >= 1 or d.is_zero_approx() or key not in [BOMB,WAVE]: return out
	# A miss is a thinning wake, never a second hit or a puddle.
	var wave := key == WAVE
	for i in (8 if wave else 5):
		var side := sin(i*4.17)
		var q := p-d*k*(5+4*i+17*t)
		q += d.orthogonal()*k*side*(23 if wave else 11)
		q += Vector2.DOWN*k*(28*t*t+sin(age*.28+i)*2)
		_drop(out,q,d,(4+i%3)*(1-t)*k,(10+i%4)*(1-t)*k,.78*(1-t),SKIN if wave else GRAPE)
	return out

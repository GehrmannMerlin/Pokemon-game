extends RefCounted
## Three hand-drawn attacks in the fighter's local frame (x = travel).
## Only "hit" can draw at the contact point. No prediction or hit detection.

const AZURE := Color("#5ce5ff")
const ABYSS := Color("#234098")
const FROST := Color("#ecffff")
const GLACIER := Color("#219ee5")
const INDIGO := Color("#472483")
const VIOLET := Color("#ae72ff")
const PINK := Color("#ff85ee")
const PEARL := Color("#fff2ff")
const BASALT := Color("#412737")
const CLAY := Color("#995335")
const OCHRE := Color("#ec9937")
const BRASS := Color("#ffd05f")
const FLARE := Color("#fff5ac")
const SCAR := Color("#eb2944")
const SIDES := [-1.0, 1.0]


static func _fill(out: Array, m: Transform2D, xy: Array, c: Color, a: float) -> void:
	if a <= 0: return
	var points := PackedVector2Array()
	for i in range(0, xy.size(), 2):
		points.append(m * Vector2(xy[i], xy[i+1]))
	out.append({"kind":"poly", "points":points, "color":Color(c, a)})


static func _line(out: Array, p: Vector2, q: Vector2, c: Color, w: float, a: float) -> void:
	if a <= 0 or p.is_equal_approx(q): return
	out.append({"kind":"line", "a":p, "b":q, "color":Color(c, a), "width":maxf(w, 1.0)})


static func _shard(out: Array, p: Vector2, turn: float, size: float, c: Color, light: Color, a: float) -> void:
	var m := Transform2D(turn, Vector2.ONE * size * .1, 0, p)
	_fill(out, m, [-10,0, -3,-5, 9,0, 0,4], c, a)
	_fill(out, m, [-10,0, -3,-5, 9,0, -2,-1], light, a)


static func _spark(out: Array, m: Transform2D, c: Color, a: float) -> void:
	_fill(out, m, [-15,0, -4,-3, 0,-14, 3,-3, 15,0, 3,3, 0,14, -3,3], c, a)
	_fill(out, m, [-9,0, -2,-2, 0,-10, 2,-2, 9,0, 2,2, 0,10, -2,2], Color.WHITE, a)


# Thin, split-colour crescent around a translucent lens. The long axis is
# perpendicular to the dash; even the last echo stays in its original plane.
static func _lens(out: Array, m: Transform2D, a: float) -> void:
	_fill(out, m, [0,-42, 7,-30, 12,-13, 12,11, 7,29, 0,42, -8,30, -12,12, -12,-12, -8,-29], INDIGO, .22*a)
	for s: float in SIDES:
		var face := m.scaled_local(Vector2(s, s))
		var edge := PINK if s > 0 else VIOLET
		_fill(out, face, [-2,-42, 5,-38, 11,-26, 15,-7, 13,15, 6,34, -1,42,
			5,26, 8,11, 9,-7, 7,-22, 3,-34], INDIGO, .86*a)
		_fill(out, face, [-2,-42, 5,-37, 10,-26, 13,-7, 11,14, 6,32, -1,42,
			5,26, 8,11, 9,-7, 7,-22, 3,-34], edge, a)
		_fill(out, face, [4,-33, 9,-23, 12,-6, 10,11, 7,22, 9,10, 10,-7, 8,-22], PEARL, a)
		_fill(out, face, [-1,-39, 2,-32, 1,-26, -3,-33], PEARL, a)


static func _stone(out: Array, p: Vector2, turn: float, size: float, a: float) -> void:
	var m := Transform2D(turn, Vector2.ONE * size * .1, 0, p)
	_fill(out, m, [-11,-1, -6,-9, 6,-8, 11,-2, 8,7, -2,10, -9,6], BASALT, a)
	_fill(out, m, [-10,-1, -6,-8, 6,-8, 9,-3, 5,3, -4,5], CLAY, a)
	_fill(out, m, [-10,-1, -6,-9, 6,-8, 9,-3, 0,-1, -6,-3], OCHRE, a)
	_fill(out, m, [-6,-9, 6,-8, -2,-6, -9,-4], BRASS, a)


# Real travelled segments. Place individual motifs by distance, not tick, so
# changes in speed never bunch up the lenses, teeth and gravel.
static func wake(style: String, p: Vector2, q: Vector2, k: float, t: float,
		phase: float, span: float) -> Array:
	var out := []
	if span <= 0 or k <= 0 or t >= 1 or p.is_equal_approx(q): return out
	var d := p.direction_to(q)
	var n := -d.orthogonal()
	var a := (1.0-t) * (1.0-.55*t)
	var pitch := 24.0
	for s: float in SIDES:
		var offset := n*k*s
		match style:
			"ice_fang":
				var l := p + offset * (19.0 + sin(phase*.039)*4.0 + 9*t)
				var r := q + offset * (19.0 + sin((phase+span)*.039)*4.0 + 9*t)
				_line(out,l,r,ABYSS,13*k,a*.6)
				_line(out,l,r,GLACIER,10*k,a)
				_line(out,l+offset*2,r+offset*2,AZURE,6*k,a)
				_line(out,l+offset*3,r+offset*3,FROST,2*k,a)
			"zen_headbutt":
				pitch = 75.0
				var edge := offset * (14.0 + 13*t)
				_line(out,p+edge,q+edge,INDIGO,k*5,a*.45)
				_line(out,p+edge,q+edge,PINK if s < 0 else VIOLET,k*2.8,a)
			"head_smash":
				pitch = 30.0
				var edge := offset * (14.0 + t*12)
				_line(out,p+edge,q+edge,BASALT,k*9,a*.83)
				_line(out,p+edge+offset*2,q+edge+offset*2,OCHRE,k*4,a*.9)
				_line(out,p+edge-offset*2,q+edge-offset*2,BRASS,k*2,a*.8)
	for i in range(ceili(phase/pitch), ceili((phase+span)/pitch)):
		var at := p.lerp(q, (i*pitch-phase)/span)
		var m := Transform2D(d*k, n*k, at)
		var alt := 1.0 if i%2 == 0 else -1.0
		match style:
			"ice_fang":
				for s: float in SIDES:
					var edge := 19 + sin(i*pitch*.039)*4 + 9*t
					var ice := m.scaled_local(Vector2(1,s)).translated_local(Vector2(0,edge))
					_fill(out,ice,[-24,14, -16,3, 3,-3, -2,3],GLACIER,a)
					_fill(out,ice,[-24,14, -12,4, 3,-3, -5,6],FROST,a)
					if s == alt:
						_shard(out,ice*Vector2(-10,16+8*t),d.angle()+s*t*2,k*6,AZURE,FROST,a)
			"zen_headbutt":
				_lens(out,m.scaled_local(Vector2(.64+t*.35,.7+t*.64)),a*.89)
				_shard(out,m*Vector2(-12,alt*(32+28*t)), d.angle(), 9*k,VIOLET,PEARL,a)
			"head_smash":
				var gravel := m.scaled_local(Vector2(1,alt))
				_fill(out,gravel,[-25,23, -4,12, 5,12, -9,23, -17,23, -23,27],CLAY,a*.92)
				_fill(out,gravel,[-25,23, -4,12, 5,12, -13,20],BRASS,a)
				_stone(out,gravel*Vector2(-5,24+26*t),d.angle()+i+5*t,k*(8-3*t),a)
				_stone(out,gravel*Vector2(-16,-27-14*t),i-3*t,k*4,a)
	return out


# Icy slipstream hugging the actor. Even point-blank there are no jaws here.
static func _chill(out: Array, m: Transform2D, t: float, winding: bool, a: float) -> void:
	var breath := cos(TAU*t)
	for s: float in SIDES:
		var edge := m.scaled_local(Vector2(1,s))
		var curl := edge.translated_local(Vector2(0, (1-t)*16 if winding else breath*2))
		_fill(out,curl,[-49,23, -22,15, 12,17, 29,9, 20,23, -14,34, -8,27],ABYSS,.66*a)
		_fill(out,curl,[-56,25, -16,18, 15,18, 29,9, 20,21, -13,31, -6,25],GLACIER,a)
		_fill(out,curl,[-50,25, -16,19, 12,19, 22,16, 15,21, -9,28, -4,24],AZURE,a)
		_fill(out,curl,[-34,21, 14,17, 29,9, 22,17, 8,20],FROST,a)
		for i in 3:
			var x := 19 - 25*i - t*13
			_shard(out,curl*Vector2(x,27+sin(i+s+t*TAU)*6),m.x.angle()+s*.4,
				m.x.length()*(5+2*i),AZURE,FROST,a)


# Broad roots, bevelled enamel and a hooked, longer outer pair.
static func _tooth(out: Array, m: Transform2D, a: float) -> void:
	_fill(out,m,[-12,1, -8,-6, 6,-6, 12,2, 6,22, -4,35, -6,15],ABYSS,.85*a)
	_fill(out,m,[-10,0, -7,-5, 6,-5, 10,2, 5,20, -4,35, -4,14],AZURE,.92*a)
	_fill(out,m,[2,3, 10,2, 5,20, -4,35],GLACIER,.86*a)
	_fill(out,m,[-10,0, -7,-5, 6,-5, 2,3, -4,30, -4,14],FROST,.96*a)
	_fill(out,m,[-7,-5, 6,-5, 10,2, 2,3],AZURE,.88*a)


static func _bite(out: Array, m: Transform2D, t: float) -> void:
	var snap := smoothstep(.025,.26,t)
	var break_up := smoothstep(.31,.65,t)
	var a := 1.0-break_up
	var k := m.x.length()
	for s: float in SIDES:
		var jaw := m.scaled_local(Vector2(1.32,1.32*s)).translated_local(
			Vector2(3*s, -55+29*snap-14*break_up)).rotated_local(.07*s*(1-snap))
		_fill(out,jaw,[-65,13, -55,-6, -28,-17, 12,-19, 46,-12, 63,3, 57,18,
			38,7, -3,3, -39,8, -54,18],ABYSS,.78*a)
		_fill(out,jaw,[-65,13, -53,-4, -27,-15, 13,-16, 46,-10, 61,3, 57,13,
			36,4, -3,1, -39,6, -54,14],GLACIER,.85*a)
		_fill(out,jaw,[-61,8, -53,-4, -27,-15, 13,-16, 46,-10, 61,3, 33,-5,
			-3,1, -25,-7],AZURE,.95*a)
		_fill(out,jaw,[-52,-4, -28,-15, 13,-16, 28,-13, -19,-10],FROST,a)
		for i in 5:
			var x := (i-2)*21.0
			var long := i == 0 or i == 4
			var high := 1.10 if long else (.72 if i == 2 else .57)
			var tooth := jaw.translated_local(Vector2(x,4 if long else 0)).scaled_local(
				Vector2(-1 if i < 2 else 1,high))
			_tooth(out,tooth,a)
		_spark(out,jaw.translated_local(Vector2(34*s,-10)),AZURE,a)
	var flash := snap*(1-smoothstep(.29,.52,t))
	_fill(out,m,[-96,0, -19,-6, 7,-16, 21,-4, 98,0, 17,7, -8,18, -21,4],AZURE,flash)
	_fill(out,m,[-88,0, -12,-3, 6,-9, 15,-2, 90,0, 13,4, -8,9, -21,2],FROST,flash)
	var travel := smoothstep(.17,1,t)
	for i in 16:
		var angle := i*2.4+.15
		var v := Vector2.from_angle(angle)
		var point := m * (v*(28+travel*(51+i%5*11))) + Vector2.DOWN*k*travel*travel*21
		_shard(out,point,angle+m.x.angle()+i*.07+travel*4,k*(7+i%4*3),
			AZURE if i%3 != 0 else GLACIER,FROST,(1-travel)*snap)


# The pair converges to the brow, never to the target. Release dims them
# in place; a successful collision gets its own larger compressed plane.
static func _focus(out: Array, m: Transform2D, t: float, winding: bool, a: float) -> void:
	var gap := 31.0*(1-smoothstep(.0,1.0,t)) if winding else 4.0+cos(t*TAU)*2
	var brow := m.translated_local(Vector2(30,0))
	for s: float in SIDES:
		var mirror := brow.scaled_local(Vector2(1,s))
		_lens(out,mirror.translated_local(Vector2(gap*s,0)).scaled_local(Vector2(.7,.87+s*.11)),.92*a)
		_fill(out,mirror,[-64,25, -30,15, 1,19, -11,23, -35,20],INDIGO,a*.61)
		_fill(out,mirror,[-72,24, -31,16, 1,19, -33,19],PINK if s>0 else VIOLET,a)
		_shard(out,mirror*Vector2(-20,28+gap*.5),m.x.angle(),m.x.length()*9,VIOLET,PEARL,a)
	_spark(out,brow.scaled_local(Vector2.ONE*(1.06-.02*gap)),PINK,a)


static func _compression(out: Array, m: Transform2D, t: float) -> void:
	var a := 1.0-smoothstep(.22,1,t)
	var opening := 1.0-(1.0-t)*(1.0-t)
	var plane := m.scaled_local(Vector2(1.38-.68*opening, 1.06+.87*opening))
	_lens(out,plane,a)
	_lens(out,plane.scaled_local(Vector2(1.6,1.14)),.69*a)
	_fill(out,plane,[0,-56, 7,-23, 9,0, 3,29, 0,57, -6,24, -9,2, -7,-16],VIOLET,.85*a)
	_fill(out,plane,[0,-50, 2,-20, 5,-2, 0,50, -3,16, -5,1],PEARL,a)
	for s: float in SIDES:
		var half := m.scaled_local(Vector2(1,s))
		var split := half.translated_local(Vector2(6+22*opening,12+24*opening))
		_fill(out,split,[-9,2, 33,27, 12,24, 10,15],INDIGO,.84*a)
		_fill(out,split,[-9,2, 33,27, 16,23],PINK,a)
		_fill(out,split,[-9,2, 16,23, 10,15],PEARL,a)
		_spark(out,half.translated_local(Vector2(0,39+43*opening)),PINK,a)
		for i in 5:
			var angle := (i+.42)*.62
			var pos := half * (Vector2.from_angle(angle)*(26+opening*(79-i%3*21)))
			_shard(out,pos,m.x.angle()+s*(angle+1.65*opening),m.x.length()*(6+i%3*4),
				PINK if i%2 else VIOLET, PEARL,a)
	var flash := 1-smoothstep(.14,.62,t)
	_fill(out,m,[-50,0, -11,-5, 0,-26, 9,-5, 57,0, 6,8, 0,25, -8,6],PINK,flash)
	_fill(out,m,[-44,0, -5,-3, 0,-19, 6,-3, 48,0, 4,4, 0,20, -5,4],PEARL,flash)


# The blunt leading faces are deliberately deep. There is no blade point.
static func _plate(out: Array, m: Transform2D, a: float) -> void:
	_fill(out,m,[-22,21, -4,6, 11,6, 20,0, 38,1, 43,7, 41,21, 25,34, 6,32,
		-2,26, -16,30],BASALT,a)
	_fill(out,m,[-17,21, -3,8, 12,9, 20,2, 34,3, 27,16, 14,20, -3,18],CLAY,a)
	_fill(out,m,[16,9, 20,2, 37,3, 41,7, 39,20, 25,30, 20,24, 28,17, 29,10],OCHRE,a)
	_fill(out,m,[25,30, 28,17, 39,20],CLAY,a)
	_fill(out,m,[29,10, 37,3, 41,7, 39,20, 34,19],BRASS,a)
	_fill(out,m,[-10,18, -3,8, 12,9, 20,2, 37,3, 30,6, 21,6, 16,13, 1,11],BRASS,a)
	_fill(out,m,[37,3, 41,7, 39,20, 37,9, 32,6],FLARE,a)
	_fill(out,m,[-16,25, 3,20, 15,23, 10,29, 5,24, -7,23],OCHRE,a)
	_fill(out,m,[19,8, 16,16, 23,17, 14,26, 17,19, 11,18],BASALT,a)


static func _helm(out: Array, m: Transform2D, t: float, winding: bool, a: float) -> void:
	var open := 1-smoothstep(.02,.97,t) if winding else 0.0
	for s: float in SIDES:
		var side := m.scaled_local(Vector2(1,s))
		var half := side.translated_local(Vector2(-12*open,12*open))
		_fill(out,half,[-62,31, -7,18, 13,22, -24,30],BASALT,a*.76)
		_fill(out,half,[-67,28, -7,18, 13,22, -29,26],BRASS,a)
		_plate(out,half,a)
		for i in 2:
			_stone(out,half*Vector2(-24-18*i,14+9*i+sin(t*TAU+s)*4),
				t*3.8+i,m.x.length()*(7-2*i),a)
	_line(out,m*Vector2(17,0),m*Vector2(41,0),FLARE,m.x.length()*2,(1-open)*a)


static func _shatter(out: Array, m: Transform2D, t: float) -> void:
	var a := 1.0-smoothstep(.32,1,t)
	var fly := 1.0-(1-t)*(1-t)
	var flash := 1-smoothstep(.06,.46,t)
	var k := m.x.length()
	# Single split silhouette at impact. Each half peels away from the seam.
	for s: float in SIDES:
		var side := m.scaled_local(Vector2(1,s))
		var face := side.translated_local(Vector2(-7+18*fly, 3+48*fly)).rotated_local(.65*fly)
		_fill(out,face,[-28,6, 1,-4, 14,4, 37,1, 29,25, 10,41, 2,35, -8,44,
			-23,30, -20,19],BASALT,a)
		_fill(out,face,[-24,6, 1,-4, 14,4, 34,3, 25,19, 8,25, -3,35, -19,26, -13,15],CLAY,a)
		_fill(out,face,[-24,6, 1,-4, 14,4, 34,3, 15,14, 2,12, -13,15],OCHRE,a)
		_fill(out,face,[-24,6, 1,-4, 14,4, 34,3, 22,7, 9,7, -2,2],BRASS,a)
		_fill(out,face,[1,-4, 5,11, -4,17, 2,23, -8,40, -3,26, -11,19, -3,10],BASALT,a)
		_fill(out,face,[1,-4, 2,11, -8,17, -2,24, -8,35, -5,25, -12,17, -2,10],FLARE,a)
		_fill(out,side,[-63,1, -17,10, -38,53, -12,30, 5,75, 20,24, 72,41, 43,12, 95,0],OCHRE,flash)
		_fill(out,side,[-60,0, -12,7, -27,38, -4,21, 5,63, 10,18, 61,33, 32,7, 81,0],FLARE,flash)
		for i in 7:
			var angle := i*.46+.12*s
			var ray := Vector2.from_angle(angle)
			var pos := side*(ray*(33+fly*(45+i%4*13))) + Vector2.DOWN*k*(38*t*t-17*t)
			var size := k*(6+(i*7)%10)
			_stone(out,pos,m.x.angle()+s*(i+4*fly),size,a)
			_shard(out,pos+ray.rotated(m.x.angle())*k*13,angle*s+m.x.angle(),k*8,BRASS,FLARE,a)


# Reserved for recoil HP actually spent; the runtime attaches this to the
# user, not the victim or the floor. The crack runs backwards from the brow.
static func _recoil(out: Array, m: Transform2D, t: float) -> void:
	var a := 1.0-smoothstep(.37,1,t)
	var crack := m.translated_local(Vector2(-t*18,0))
	_fill(out,crack,[39,-9, 9,9, 10,0, -15,18, -14,6, -47,19, -6,-8, -6,2, 17,-15, 17,-5],BASALT,a)
	_fill(out,crack,[38,-9, 12,5, 12,-3, -13,14, -12,4, -47,19, -7,-5, -7,5, 16,-12, 16,-3],SCAR,a)
	_fill(out,crack,[26,-5, 13,2, 13,-5, -11,11, -10,2, -32,11, -9,-2, -9,7, 15,-9, 15,-2],FLARE,a)
	for s: float in SIDES:
		var side := m.scaled_local(Vector2(1,s)).translated_local(Vector2(-t*21,15+t*10))
		_fill(out,side,[23,-4, -10,4, -4,9, -39,21, -14,9, -20,4],SCAR,a)
		_shard(out,side*Vector2(-25,1),m.x.angle()-.6*s,m.x.length()*10,SCAR,FLARE,a)


static func _status(out: Array, p: Vector2, k: float, t: float, style: String, marker: String) -> void:
	var a := 1.0-smoothstep(.55,1,t)
	if marker == "冰冻" and style == "ice_fang":
		# Six forked branches grow into a lasting rime. A regular bite cannot draw this.
		for i in 6:
			var branch := Transform2D(i*PI/3+.1,Vector2.ONE*k,0,p)
			var twig := branch.translated_local(Vector2(30+36*smoothstep(0,.45,t),0))
			_fill(out,twig,[-15,0, -4,-4, -9,-13, 0,-5, 11,-17, 4,-4, 15,0,
				4,4, 11,17, 0,5, -9,13, -4,4],GLACIER,a)
			_fill(out,twig,[-15,0, 0,-2, 11,-17, 2,-2, 14,0, 2,2, 11,17, 0,2],FROST,a)
	elif marker == "畏缩" and style in ["ice_fang", "zen_headbutt"]:
		var c := AZURE if style == "ice_fang" else PINK
		var ink := ABYSS if style == "ice_fang" else INDIGO
		for i in range(-1,2):
			var m := Transform2D(i*.61, Vector2.ONE*k, 0, p).translated_local(Vector2(0,-31-15*t))
			_fill(out,m,[-2,0, -8,-9, -4,-10, -7,-21, 8,-12, 2,-10, 7,-3],ink,a)
			_fill(out,m,[-2,0, -5,-8, -1,-10, -7,-21, 5,-13, 0,-10, 4,-4],c,a)
			_fill(out,m,[-1,-4, -4,-8, -1,-8, -3,-15, 2,-11, 0,-9],PEARL,a)


static func geometry(fx: Dictionary) -> Array:
	var out := []
	var phase: String = fx.phase
	var style: String = fx.style
	var k: float = fx.scale
	var t := clampf(fx.progress,0,1)
	if k <= 0 or (t >= 1 and phase != "windup"): return out
	var d: Vector2 = fx.forward.normalized()
	if d.is_zero_approx(): d = Vector2.RIGHT
	var m := Transform2D(d*k,-d.orthogonal()*k,fx.target if phase == "hit" else fx.origin)
	match phase:
		"windup", "rush", "cast":
			var winding := phase == "windup"
			var a := .49+.51*t if winding else (1.0-t if phase == "cast" else 1.0)
			match style:
				"ice_fang": _chill(out,m,t,winding,a)
				"zen_headbutt": _focus(out,m,t,winding,a)
				"head_smash": _helm(out,m,t,winding,a)
		"hit":
			match style:
				"ice_fang": _bite(out,m,t)
				"zen_headbutt": _compression(out,m,t)
				"head_smash": _shatter(out,m,t)
		"status":
			_status(out,fx.target,k,t,style,fx.get("marker",""))
		"recoil":
			if style == "head_smash": _recoil(out,m,t)
	return out

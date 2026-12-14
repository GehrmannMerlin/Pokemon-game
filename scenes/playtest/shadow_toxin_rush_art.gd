extends RefCounted
## Screen-space cels only. The battle chooses the hit, failure and poison events;
## neither the wake nor the second Cross Poison cut can trigger an extra hit.

const PoisonJab := preload("res://scenes/playtest/poison_jab_art.gd")
const BLACK := Color("#130d27")
const SHADE := Color("#3c2457")
const EDGE := Color("#8467bc")
const SCARLET := Color("#ff4063")
const ICE := Color("#d3f6ff")
const PLUM := Color("#53145f")
const GRAPE := Color("#af29ba")
const PINK := Color("#ff66ce")
const PETAL := Color("#ffddf5")
const ACID := Color("#cfff67")
const WHITE := Color("#fffefa")


static func geometry(fx: Dictionary) -> Array:
	var ops := []
	var k := float(fx.get("scale", 1.0))
	var t := clampf(fx.progress, 0.0, 1.0)
	if k <= 0.0 or (t >= 1.0 and fx.phase not in ["windup", "rush"]): return ops
	var d := Vector2(fx.forward).normalized()
	if d.is_zero_approx(): d = Vector2.RIGHT
	var side := Vector2(-d.y, d.x)
	if d.x < 0.0: side = -side
	var b := Transform2D(d*k, side*k, fx.origin)
	if fx.phase == "rush":
		_mantle(ops, b, fx.style, fx.get("run", 0.0), fx.get("close", 0.0))
		return ops
	match fx.style:
		"sucker_punch":
			match fx.phase:
				"windup", "fail":
					_ambush(ops, fx.origin, fx.get("ground",fx.origin), k, t, fx.phase == "fail")
				"cast": _feint(ops, b, t)
				"hit":
					b.origin = fx.target
					_intercept(ops, b, t)
		"cross_poison":
			match fx.phase:
				"windup", "cast": _prime(ops, b, t, fx.phase == "cast")
				"hit":
					# Read as an X even for a diagonal approach. Mirror the lead
					# blade by facing; only the tilt follows the vertical component.
					var x := Vector2(signf(d.x) if absf(d.x) > .01 else 1.0, .15*d.y).normalized()
					var y := Vector2(-x.y,x.x) * signf(x.x)
					_cross(ops, Transform2D(x*k, y*k, fx.target), t, fx.get("critical", false))
				"status":
					# Only the confirmed new-poison event emits liquid, never the cut.
					return PoisonJab.geometry(fx)
	return ops


static func _fill(ops: Array, b: Transform2D, color: Color, a: float, xy: Array) -> void:
	if a < .02: return
	var pts := PackedVector2Array()
	for i in range(0, xy.size(), 2):
		pts.append(b * Vector2(xy[i], xy[i+1]))
	ops.append({"kind":"poly", "points":pts, "color":Color(color,a)})


static func _line(ops: Array, p: Vector2, q: Vector2, color: Color, a: float, width: float) -> void:
	if a < 1.0 / 255.0 or p == q: return
	ops.append({"kind":"line", "a":p, "b":q, "color":Color(color,a), "width":maxf(1.0,width)})


# A pair of watchful red slits banks into the fighter's shadow. On a failed
# counter they fold shut and sink into the feet instead of firing at the foe.
static func _ambush(ops: Array, origin: Vector2, ground: Vector2, k: float, t: float, fail: bool) -> void:
	var u := 1.0-smoothstep(.0,.95,t) if fail else smoothstep(.0,.86,t)
	var a := u if fail else .45+.55*u
	var center := ground.lerp(origin, .8*u if fail else .53+.27*u)
	var b := Transform2D(Vector2.RIGHT*k*(.6+.4*u), Vector2.DOWN*k*(.22+.78*u), center)
	for s: float in [-1.0,1.0]:
		var c := b.scaled_local(Vector2(s,1))
		_fill(ops,c,BLACK,a*.88,[0,5, 6,-4, 21,-9, 18,-3, 31,-7, 21,4, 10,7])
		_fill(ops,c,SHADE,a,[3,4, 10,-3, 25,-5, 19,0, 12,5])
		_fill(ops,c,SCARLET,a,[2,4, 7,-1, 20,-5, 13,2, 8,4])
		_fill(ops,c,WHITE,a*u,[4,3, 9,-1, 14,-2, 9,2])


# Wrap the edges of the moving sprite, leaving its center clear. The leading
# hooks tuck in for the close, driven by the same travelled distance as the wake.
static func _mantle(ops: Array, b: Transform2D, style: String, run: float, close: float) -> void:
	for s: float in [-1.0,1.0]:
		var wave := s*sin(run*.052)
		var c := b.translated_local(Vector2(6*close, s*(18+4*wave-5*close)))
		c = c.scaled_local(Vector2(1.0+.11*wave,s))
		match style:
			"sucker_punch":
				_fill(ops,c,BLACK,.89,[-38,9,-19,-2,-7,-2,10,-6,20,-11,12,0,-4,6,-25,13,-19,7])
				_fill(ops,c,SHADE,.97,[-31,7,-18,0,-4,-1,14,-6,5,0,-6,4,-13,3])
				_fill(ops,c,SCARLET,.98,[-6,2,5,-4,17,-8,11,-3,5,0])
				_fill(ops,c,ICE,.98,[6,-2,15,-7,11,-4])
			"cross_poison":
				_fill(ops,c,PLUM,.98,[-38,-4,-16,1,1,1,18,-7,25,-12,18,-1,6,6,-10,10,-26,6])
				_fill(ops,c,GRAPE,1,[-33,-2,-11,3,2,2,22,-9,17,-2,3,6,-11,8,-21,5])
				_fill(ops,c,PINK,1,[-23,2,-8,4,5,1,19,-6,7,3,-8,7])
				_fill(ops,c,PETAL if s < 0 else ACID,1,[-16,4,0,4,13,-2,3,4,-4,6])


static func _feint(ops: Array, b: Transform2D, t: float) -> void:
	var a := 1.0-smoothstep(.15,1.0,t)
	var c := b.translated_local(Vector2(10+10*a,0)).scaled_local(Vector2(1,.42+.58*a))
	_fill(ops,c,BLACK,a,[-34,-5,-8,-10,9,-6,16,1,6,8,-13,7,-28,3,-17,1])
	_fill(ops,c,SHADE,a,[-21,-5,6,-7,13,1,2,6,-18,4,-6,1])
	_fill(ops,c,SCARLET,a,[-21,0,3,-3,11,-1,3,1])
	_fill(ops,c,ICE,a,[-6,-1,4,-2,9,-1,2,0])


static func _intercept(ops: Array, b: Transform2D, t: float) -> void:
	var a := 1.0-smoothstep(.15,.95,t)
	var burst := 1.0-smoothstep(.02,.57,t)
	var c := b.scaled_local(Vector2.ONE*(.90+.18*burst))
	# Short, faceted backhand and cold edge flash. No line to the caster.
	_fill(ops,c,BLACK,a,[-34,10,-23,-1,-32,-6,-15,-8,-16,-14,-1,-16,10,-9,
		15,3,10,12,-2,16,-17,11,-25,16,-21,10])
	_fill(ops,c,SHADE,a,[-23,6,-7,-8,-11,-12,0,-13,9,-6,12,3,7,9,-5,11,-14,7])
	_fill(ops,c,EDGE,a,[-21,9,-9,1,4,-1,11,3,3,4,-2,7,-12,7])
	_fill(ops,c,SCARLET,a,[-23,-4,-7,-7,4,-8,-2,-5,6,-6,-5,-1,-3,-4])
	_fill(ops,c,ICE,burst,[-9,-1,3,-4,4,-21,9,-5,22,-13,14,-3,32,0,13,4,20,15,9,8,
		6,20,3,6,-11,8,1,2])
	_fill(ops,c,WHITE,burst,[-4,0,5,-2,7,-9,10,-2,24,0,9,3,7,12,4,3])
	for i in 7:
		var angle := -.94+i*.91
		var shard := b.rotated_local(angle).translated_local(Vector2(12+(25+4*(i%3))*(1.0-a*a),0))
		_fill(ops,shard,BLACK,a,[-6,0,2,-4,10,0,1,2])
		_fill(ops,shard,SCARLET if i%2 else ICE,a,[-3,0,2,-2,7,0,2,1])


# The two edges cock independently, then whip forward along opposite flanks.
# Do not close them into an X until a confirmed hit arrives.
static func _prime(ops: Array, b: Transform2D, t: float, cast: bool) -> void:
	var a := 1.0-smoothstep(.26,1.0,t) if cast else .44+.56*t
	for s: float in [-1.0,1.0]:
		var u := smoothstep(.0 if s < 0.0 else .12,.7,t)
		var p := Vector2(6+19*u, s*(17-11*u)) if cast else Vector2(5-9*u,s*(22-5*u))
		var c := b.translated_local(p).scaled_local(Vector2(1.0 if cast else .56+.44*u,s))
		_fill(ops,c,PLUM,a,[-26,0,-11,4,2,2,18,-6,9,3,-5,9,-20,7])
		_fill(ops,c,GRAPE,a,[-24,1,-7,5,5,1,16,-4,6,4,-8,8,-17,6])
		_fill(ops,c,PINK,a,[-21,2,-8,5,5,2,11,0,4,4,-8,7])
		_fill(ops,c,ACID if s < 0 else PETAL,a,[-18,3,-8,5,5,2,0,4,-8,6])


static func _cross(ops: Array, b: Transform2D, t: float, critical: bool) -> void:
	for i in 2:
		# Stagger by ~2 frames. Both strokes occupy the same contact event.
		var local := t - i*.12
		if local < 0: continue
		var stroke := smoothstep(0,.22,local)
		var fade := 1.0-smoothstep(.31,.86,local)
		var s := -1.0 if i == 0 else 1.0
		var cut := b.rotated_local(s*.78).scaled_local(Vector2(.63+.37*stroke,s*(.64+.36*fade)))
		cut = cut.translated_local(Vector2(-20*(1.0-stroke),-3))
		_fill(ops,cut,PLUM,fade,[-56,-8,-39,-5,-19,-5,3,-8,31,-7,58,-16,46,-4,22,7,
			-2,13,-24,10,-39,4])
		_fill(ops,cut,GRAPE,fade,[-50,-6,-28,-2,-2,-6,31,-5,54,-13,35,0,11,9,-10,10,-30,6])
		_fill(ops,cut,PINK,fade,[-47,-5,-22,0,6,-4,31,-4,52,-12,34,-1,12,6,-13,8,-27,5])
		_fill(ops,cut,PETAL,fade,[-43,-4,-21,1,10,-2,29,-3,48,-10,30,-1,9,4,-18,5])
		_fill(ops,cut,ACID,fade,[-37,6,-20,10,2,12,29,4,12,11,-9,15,-25,12])
		_fill(ops,cut,PINK,fade,[-37,-9,-13,-14,6,-11,-19,-11])
		for end: float in [-1.0,1.0]:
			var f := cut.translated_local(Vector2(end*(28+22*(1-fade)),8+14*local))
			_fill(ops,f,PLUM,fade,[-8,0,0,-5,8,0,0,4])
			_fill(ops,f,ACID,fade,[-5,0,0,-3,6,0,0,2])
	if critical:
		var glint := 1.0-smoothstep(.17,.55,t)
		_fill(ops,b,WHITE,glint,[-48,0,-4,-3,0,-32,4,-3,48,0,4,3,0,32,-4,3])
		_fill(ops,b,WHITE,glint,[17,-12,22,-14,24,-22,26,-14,33,-12,26,-10,24,-3,22,-10])


static func wake(style: String, p: Vector2, q: Vector2, k: float, t: float, phase: float, span: float) -> Array:
	var ops := []
	if k <= 0.0 or p == q or span <= 0.0 or t >= 1.0: return ops
	var d := p.direction_to(q)
	var n := d.orthogonal()
	var keep := (1.0-t)*(1.0-t)
	if style == "sucker_punch":
		# Cut-out shadow with a razor-red seam and alternating feather barbs.
		var s := 1.0 if sin(phase*.099) > 0.0 else -1.0
		var off := n*k*s
		# Each strip tapers towards its older end rather than leaving square steps.
		var ribbon := Transform2D(q-p+d*k*.6,n*k,p-d*k*.3)
		var l := 2+7*keep
		var r := 3+8.5*keep
		_fill(ops,ribbon,BLACK,.94*keep,[0,-l,1,-r,1,r,0,l])
		_fill(ops,ribbon,SHADE,.88*keep,[0,-l*.42,1,-r*.45,1,r*.45,0,l*.42])
		_line(ops,p+off*2,q+off*2,SCARLET,keep,k*2.5)
		var barb := Transform2D(d*k,off,p+off*(7+3*cos(phase*.13)+8*t))
		_fill(ops,barb,BLACK,keep,[-27,10,-12,0,8,-5,1,5,-9,10,-6,6])
		_fill(ops,barb,EDGE,keep,[-22,8,-9,1,4,-3,-7,3])
		_fill(ops,barb,SCARLET,keep,[-14,12,-4,10,1,8,-4,12])
	elif style == "cross_poison":
		# Braid around the actual path, sampling by distance so the two strands
		# stay joined across a bend or a short final sweep.
		var steps := maxi(1,ceili(span/12.0))
		var radius := (13+5*t)*k
		for i in steps:
			var u := float(i)/steps
			var v := float(i+1)/steps
			var left := sin((phase+span*u)*.052)
			var right := sin((phase+span*v)*.052)
			for s: float in [-1.0,1.0]:
				var l := p.lerp(q,u)+n*s*left*radius
				var r := p.lerp(q,v)+n*s*right*radius
				# A narrow overlap closes cracks between successive projected chords.
				var seam := l.direction_to(r)*k
				_line(ops,l-seam,r+seam,PLUM,keep*.96,k*(3+7*keep))
				_line(ops,l-seam,r+seam,PINK if s < 0 else GRAPE,keep,k*(2+4*keep))
				_line(ops,l-seam,r+seam,PETAL if s < 0 else ACID,keep,k*2.2)
		var side := 1.0 if cos(phase*.052) > 0.0 else -1.0
		var flake := Transform2D(d*k,n*k*side,p+n*k*side*(14+10*t))
		_fill(ops,flake,PLUM,keep,[-14,2,-3,-4,7,-2,-2,4])
		_fill(ops,flake,PINK,keep,[-12,2,-3,-2,5,-2,-2,2])
	return ops

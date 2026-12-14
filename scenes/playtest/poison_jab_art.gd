extends RefCounted
## Screen-space ink cels for Poison Jab. The battle chooses which phases occur;
## this renderer never queries targets, changes their state or rolls for poison.

const INK := Color("#240d3c")
const PLUM := Color("#541273")
const VENOM := Color("#a129bd")
const ORCHID := Color("#ef5bcc")
const LILAC := Color("#ffc4ff")
const HOT := Color("#fff9fe")


static func draw(canvas: CanvasItem, fx: Dictionary) -> void:
	for op in geometry(fx):
		canvas.draw_colored_polygon(op.points, op.color)


static func geometry(fx: Dictionary) -> Array:
	var ops := []
	var t := clampf(fx.progress, 0.0, 1.0)
	var k := float(fx.get("scale", 1.0))
	if k <= 0.0 or (t >= 1.0 and fx.phase != "windup"): return ops
	var d := Vector2(fx.forward).normalized()
	if d.is_zero_approx(): d = Vector2.RIGHT
	var side := Vector2(-d.y, d.x)
	if d.x < 0: side = -side
	match fx.phase:
		"windup":
			_prime(ops, Transform2D(d*k, side*k, fx.origin), t)
		"cast":
			# Even a missed jab stays attached to the limb and retracts along it.
			var dist := (Vector2(fx.target) - Vector2(fx.origin)).dot(d) / k
			_thread(ops, Transform2D(d*k, side*k, fx.origin), clampf(dist, 12, 54), t)
		"hit":
			_impact(ops, Transform2D(d*k, side*k, fx.target), t)
		"status":
			_stain(ops, fx.target, k, t)
	return ops


static func _fill(ops: Array, basis: Transform2D, col: Color, coords: Array, a: float) -> void:
	if a < .025: return
	var points := PackedVector2Array()
	for i in range(0, coords.size(), 2):
		points.append(basis * Vector2(coords[i], coords[i+1]))
	ops.append({"kind":"poly", "points":points, "color":Color(col, a)})


# A tapered tail, dark underside and offset glossy facet give each bead a liquid
# profile. The axis is its velocity (or gravity once the bead starts to fall).
static func _drop(ops: Array, p: Vector2, axis: Vector2, r: float, stretch: float, a: float) -> void:
	if r < .4 or a < .025 or axis.is_zero_approx(): return
	var b := Transform2D(axis*r*stretch, axis.orthogonal()*r, p)
	_fill(ops,b,INK,[-1.7,0, -.7,-.44, -.38,-.95, .36,-1, .86,-.52, 1,.21, .52,.92, -.19,1, -.72,.51],a)
	_fill(ops,b,PLUM,[-1.15,0, -.26,-.63, .51,-.53, .78,.1, .4,.72, -.19,.74],a)
	_fill(ops,b,VENOM,[-1.3,0, -.18,-.32, .43,-.15, .31,.55, -.16,.79, -.65,.37],a)
	_fill(ops,b,LILAC,[-.61,.26, -.12,.26, .11,.52, -.27,.7],a)


static func _prime(ops: Array, b: Transform2D, t: float) -> void:
	# Two thin rivulets race down the arm, then meet at a single lit tip.
	var u := smoothstep(.0,.86,t)
	for side in [-1.0,1.0]:
		var flow := b.translated_local(Vector2(-19+19*u, float(side)*(6-6*u)))
		var a := .36+.61*t
		_fill(ops,flow,PLUM,[-10,0, -3,-2, 3,-1, 5,0, -1,2],a)
		_fill(ops,flow,ORCHID,[-8,0, -2,-1, 5,0, -1,.88],a)
	var tip := b.translated_local(Vector2(-13+16*u,0))
	_drop(ops,tip.origin,b.x.normalized(),(.95+4.2*u)*b.x.length(),1.3,.52+.48*u)
	if t > .55:
		var gleam := tip.scaled_local(Vector2.ONE*(.5+.5*smoothstep(.55,.9,t)))
		_fill(ops,gleam,LILAC,[-9,0, -2,-2, 0,-10, 2,-2, 10,0, 2,2, 0,7, -2,2],u)
		_fill(ops,gleam,HOT,[-5,0, 0,-3, 6,0, 0,3],u)


static func _thread(ops: Array, b: Transform2D, reach: float, t: float) -> void:
	# The lit edge peaks on the gameplay tick, never after a wind-up on a hit.
	var a := 1.0-smoothstep(.18,1.0,t)
	var x := reach * (1.0-.74*smoothstep(.20,1.0,t))
	var core := b.scaled_local(Vector2(x, .45+.55*a))
	_fill(ops,core,INK,[-.28,0, -.05,-6, .34,-4, 1,0, .34,4, .1,6],a*.86)
	_fill(ops,core,VENOM,[-.21,0, 0,-4.5, .59,-2, 1,0, .39,2, .14,4.6],a)
	_fill(ops,core,LILAC,[-.16,0, .12,-2.7, 1,0, .24,2.6],a)
	_fill(ops,core,HOT,[-.03,0, .15,-1.2, 1,0, .16,1.3],a)
	_fill(ops,core,ORCHID,[-.23,-8, .02,-10, .61,-5],a)
	_fill(ops,core,LILAC,[-.13,9, .18,6, .61,6],a*.8)


static func _impact(ops: Array, b: Transform2D, t: float) -> void:
	# Kick the dark droplets off both edges of the contact, then let gravity
	# bend their paths in screen space even when the fighter faces up or down.
	var k := b.x.length()
	var rise := 1.0-(1.0-t)*(1.0-t)
	var a := 1.0-smoothstep(.58,1.0,t)
	for spec: Vector3 in [Vector3(25,-26,5.5),Vector3(13,28,4.7),Vector3(-14,-24,3.4),
			Vector3(32,13,3.0),Vector3(3,-38,2.7),Vector3(-11,15,2.4), Vector3(27,20,2.0)]:
		var thrust := b.basis_xform(Vector2(spec.x,spec.y))
		var fall := Vector2.DOWN*k*14
		var p := b.origin+thrust*(.22+.78*rise)+fall*t*t
		var v := (thrust*(1.0-t)+fall*t).normalized()
		_drop(ops,p,v,spec.z*k*(.48+.52*a),1.0+1.1*(1.0-rise),a)
	# A white needle punches through a small dark violet pressure collar. Keep
	# this burst on the point of contact; no outward shockwave or splash disk.
	var flash := 1.0-smoothstep(.05,.48,t)
	if flash > .025:
		var c := b.scaled_local(Vector2(.74+.3*flash, .64+.36*flash))
		_fill(ops,c,INK,[-17,0,-7,-6,-5,-14,2,-9, 12,-12, 8,-4, 29,0, 9,4,
			14,12, 3,9, -3,16, -6,6],flash)
		_fill(ops,c,ORCHID,[-19,0,-6,-4,-5,-11,1,-7, 9,-10,7,-2, 25,0, 6,3,
			11,9, 2,6,-3,13,-4,5],flash)
		_fill(ops,c,LILAC,[-19,0,-4,-4, -4,-22, 2,-5, 34,0, 2,4, 0,20, -4,5],flash)
		_fill(ops,c,HOT,[-20,0,-3,-3,-3,-12,1,-3,31,0,1,3,0,10,-3,3],flash)


static func _stain(ops: Array, center: Vector2, k: float, t: float) -> void:
	# Only actual poison application emits this slow necklace of drips. It
	# follows the target; the impact itself remains at the original contact.
	var a := smoothstep(.06,.26,t)*(1.0-smoothstep(.64,1.0,t))
	if a <= .025: return
	for i in 6:
		var angle := TAU*i/6.0 + t*.72
		var drip := smoothstep(.22+.08*(i%3),1.0,t)
		var p := center + Vector2(cos(angle)*(20+4*a),sin(angle)*12-8+drip*(18+3*(i%3)))*k
		var r := (3.9+1.2*(i%2))*k
		_drop(ops,p,Vector2.DOWN,r,1.0+.65*drip,a)

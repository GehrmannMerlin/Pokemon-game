extends RefCounted
## Dragon Rush's projected double-winged form. Everything is relative to the
## moving caster, not a second actor. The native sprite owns the inverse fade.

const NIGHT := Color("#1d103c")
const SHADE := Color("#3a166c")
const PLUM := Color("#6929b0")
const VIOLET := Color("#9846ee")
const LILAC := Color("#c68aff")
const PEARL := Color("#f3dcff")
const ICE := Color("#86f9ff")


# Stylized, unfiltered facets in the local space of the spine, wrist or tail.
# Preserve the concave cutouts between wing fingers rather than taking a hull.
class Cel:
	var ops: Array
	var transform: Transform2D
	var opacity: float

	func _init(commands: Array, basis: Transform2D, alpha: float) -> void:
		ops = commands
		transform = basis
		opacity = alpha

	func fill(tone: Color, xy: Array) -> void:
		var pts := PackedVector2Array()
		for i in range(0,xy.size(),2):
			pts.append(transform * Vector2(xy[i],xy[i+1]))
		ops.append({"kind":"poly", "points":pts, "color":Color(tone,opacity)})


static func _wing(w: Cel) -> void:
	# The long spars make three scalloped bays and a recurved thumb.
	w.fill(NIGHT,[0,0, 15,12, 32,44, 42,73, 33,65, 21,78, -11,96, -47,104,
		-88,109, -61,94, -47,80, -46,73, -62,66, -43,59, -38,51, -39,45,
		-54,37, -35,34, -24,27, -18,18, -27,7])
	w.fill(PLUM,[-18,10, 6,6, 23,44, 29,61, 15,77, -15,93, -45,100, -70,104,
		-54,95, -43,81, -42,71, -54,66, -40,60, -34,51, -35,43, -45,38,
		-32,36, -21,28])
	w.fill(SHADE,[24,59, -21,87, -43,93, -57,99, -44,85, -41,74])
	w.fill(SHADE,[21,57, -43,67, -33,54, -31,45])
	w.fill(SHADE,[15,51, -33,37, -21,29, -19,17])
	w.fill(VIOLET,[22,68, -11,90, -36,96, -10,84])
	w.fill(VIOLET,[16,63, -27,75, -39,83, -33,73])
	w.fill(VIOLET,[9,54, -30,50, -25,56])
	# Wrist to individual tips. Unequal highlights keep a dark membrane.
	w.fill(NIGHT,[29,58, -60,67, -31,59, 12,56, -51,38, 1,44, -17,19])
	w.fill(VIOLET,[29,59, -58,66, -18,59])
	w.fill(LILAC,[26,59, -52,66, 4,60])
	w.fill(LILAC,[21,56, -47,38, -21,42])
	w.fill(LILAC,[24,62, -16,87, -78,106, -16,92])
	w.fill(VIOLET,[33,57, 18,76, -14,95, -41,101, -17,91, 12,72])
	w.fill(PEARL,[31,62, 18,78, -17,96, 12,76])
	w.fill(SHADE,[-11,1, 12,14, 34,57, 19,63, 4,44, -13,31])
	w.fill(VIOLET,[-7,4, 11,15, 33,57, 22,61, 8,37])
	w.fill(LILAC,[2,6, 14,15, 32,51, 10,25])
	w.fill(PEARL,[1,4, 13,13, 25,37, 10,16])
	w.fill(LILAC,[20,55, 29,49, 35,56, 31,66, 22,64])
	w.fill(PEARL,[24,55, 30,49, 38,68, 31,59])
	w.fill(ICE,[32,48, 41,72, 34,61])
	w.fill(VIOLET,[-31,103, -56,106, -83,108, -58,103])


static func _tail(body: Cel, beat: float, plunge: float) -> void:
	# Segments overlap along the spine; the tip lags behind the wingbeat.
	var prev := Vector2(-18,0)
	var width := 14.0
	for i in range(1,11):
		var t := float(i)/10.0
		var tip := Vector2(-18.0-92.0*t,sin(t*5.1-beat)*t*17.0*(1.0-plunge*.66))
		var w := 2.5 + 11.5 * (1.0-t)*(1.0-t)
		var a := prev.x + 0.4
		var b := prev.y
		body.fill(NIGHT,[a,b-width, tip.x,tip.y-w, tip.x,tip.y+w, a,b+width])
		body.fill(PLUM,[a,b-width*.7, tip.x,tip.y-w*.6, tip.x,tip.y+w*.65, a,b+width*.64])
		body.fill(LILAC,[a,b-width*.6, tip.x,tip.y-w*.4, tip.x,tip.y, a,b-.1*width])
		if i%2==1:
			body.fill(VIOLET,[a,b-width*.48, a-w*1.75,b-width*1.32, a-w*.70,b])
		prev = tip
		width = w
	var dart := Cel.new(body.ops,body.transform.translated_local(prev),body.opacity)
	dart.fill(NIGHT,[5,-1, 0,-8, -19,0, 0,8, 5,2])
	dart.fill(VIOLET,[5,0, -1,-5, -16,0, 0,5])
	dart.fill(PEARL,[3,-1, -1,-5, -15,0])


static func _claws(c: Cel) -> void:
	c.fill(NIGHT,[-14,6, -18,22, -38,21, -44,28, -41,18, -31,14, -30,6])
	c.fill(PLUM,[-18,8, -20,19, -37,19, -30,15, -28,8])
	c.fill(LILAC,[-30,17, -41,20, -43,25, -39,21])
	c.fill(NIGHT,[4,8, 12,23, 28,27, 33,31, 46,27, 40,24, 47,20,
		34,18, 29,21, 23,18, 20,6])
	c.fill(PLUM,[9,10, 14,20, 32,25, 33,21, 21,19, 19,9])
	c.fill(VIOLET,[11,13, 19,6, 19,19, 30,23, 17,20])
	c.fill(LILAC,[16,17, 23,7, 20,18, 27,20])
	c.fill(PEARL,[31,22, 36,19, 46,20, 37,22])
	c.fill(LILAC,[31,26, 37,24, 44,27, 35,27])


static func _body(c: Cel) -> void:
	c.fill(NIGHT,[-40,-7, -17,-16, 4,-19, 24,-13, 42,-10, 45,10, 24,13,
		4,19, -17,16, -40,7])
	c.fill(SHADE,[-35,-6, 1,-16, 40,-10, 40,9, 1,15, -35,6])
	c.fill(PLUM,[-37,0, -5,-14, 22,-8, 34,0, 16,12, -5,12])
	c.fill(VIOLET,[-29,-3, 3,-14, 30,-5, 10,1])
	c.fill(LILAC,[-32,-5, -8,-14, 0,-13, -8,-11])
	# Raised V-shaped plates run from the tail to the neck.
	for i in 4:
		var x := -28+i*13
		var w := 7+i
		c.fill(SHADE,[x-11,0, x+7,-w, x+4,0, x+7,w])
		c.fill(VIOLET,[x-8,0, x+6,-w, x+2,0, x+6,w])
		c.fill(LILAC,[x-8,0, x+6,-w, x+3,-2])
	c.fill(PEARL,[5,0, 16,-4, 21,0, 16,4])


static func _head(h: Cel) -> void:
	# Three-quarter snout. Negative mouth space and ivory teeth survive at 1x.
	h.fill(NIGHT,[14,-6, 5,-24, 31,-14, 18,-28, 46,-17, 54,-12,
		62,-12, 76,-5, 76,3, 68,6, 58,4, 52,7, 69,10, 74,7, 69,15,
		54,17, 41,13, 27,15, 14,23, 21,10, 5,14, 19,1, 3,-8])
	h.fill(SHADE,[20,-8, 11,-18, 31,-12, 51,-9, 71,-3, 74,1, 66,3, 46,1,
		40,7, 30,12, 20,18, 26,5, 13,9, 28,-2])
	h.fill(PLUM,[22,-5, 29,-12, 52,-9, 60,-5, 45,-4, 36,5, 24,12, 29,2])
	h.fill(VIOLET,[9,-20, 30,-12, 46,-12, 55,-9, 39,-7, 30,-9])
	h.fill(LILAC,[20,-26, 44,-17, 53,-11, 39,-15])
	h.fill(PEARL,[20,-26, 43,-18, 48,-15, 36,-18])
	h.fill(LILAC,[12,-5, 36,-6, 47,-4, 32,-2])
	h.fill(NIGHT,[32,-5, 53,-2, 48,4, 40,3])
	h.fill(ICE,[34,-4, 51,-2, 47,2, 41,1])
	h.fill(PEARL,[38,-4, 50,-2, 46,0])
	h.fill(VIOLET,[52,-5, 61,-10, 74,-4, 73,2, 64,1])
	h.fill(LILAC,[51,-6, 61,-11, 73,-5, 62,-7])
	h.fill(NIGHT,[63,-5, 70,-4, 68,-1])
	h.fill(LILAC,[17,9, 38,3, 27,11])
	h.fill(VIOLET,[23,16, 43,6, 36,12])
	h.fill(PLUM,[42,9, 60,12, 71,10, 65,14, 54,15])
	h.fill(LILAC,[44,11, 59,14, 68,13, 58,16])
	h.fill(PEARL,[62,3, 68,3, 65,9])
	h.fill(PEARL,[52,2, 56,3, 54,6])
	h.fill(PEARL,[57,11, 61,7, 62,11])


static func _spirals(out: Array, p: Vector2, k: float, age: int, lift: float, morph: float) -> void:
	var rise := clampf(lift/132.0,0.0,1.0)
	var alpha := (1.0-morph*.77)*minf(1.0,(age+1)/4.0)
	for arm in 2:
		for i in 15:
			var t := float(i)/15.0
			var a := age*.36 + t*5.0 + arm*PI
			var r := (15.0+26.0*t+rise*17.0)*k
			var y := k*(22.0+lift-(47.0+lift)*t)
			var u := p+Vector2(cos(a)*r,y+sin(a)*r*.29)
			var v := p+Vector2(cos(a+.34)*(r+k*1.7),y-k*(47.0+lift)/15.0+sin(a+.34)*r*.29)
			var strength := alpha*sin(PI*(t+.03))
			var w := maxf(1.0,strength*7.0*k)
			out.append({"kind":"line","a":u,"b":v,"width":w,"color":Color(VIOLET,strength)})
			if sin(a)>.0:
				out.append({"kind":"line","a":u,"b":v,"width":maxf(1.0,w*.42),
					"color":Color(PEARL,strength)})


static func pose(p: Vector2, d: Vector2, k: float, age: int, lift: float, dive: float,
		morph: float, windup: bool) -> Array:
	var ops: Array = []
	if windup:
		_spirals(ops,p,k,age,lift,morph)
	if morph < .012 or k<=0.0:
		return ops
	var beat := (age-14.0)*TAU/21.0
	var sweep := smoothstep(.03,.84,dive)
	var size := k*lerpf(.45,1.0,morph)*(1.0-.18*sweep)
	var axis := d.normalized() if not d.is_zero_approx() else Vector2.RIGHT
	var side := Vector2(-axis.y,axis.x)
	if axis.x<0.0:
		side = -side
	var spine := Transform2D(axis*size,side*size,p)
	var body := Cel.new(ops,spine,morph)
	_tail(body,beat*.67,sweep)
	for signum: float in [-1.0,1.0]:
		var bank := signum*(.11*sin(beat-.32)+.17*sin(sweep*PI))
		var spread := (.86+.14*cos(beat)+bank)*(.30+.70*morph)*(1.0-sweep*.61)
		var fold := -.10-sweep*.54-(1.0-morph)*.45+.09*cos(beat-.55)
		var base := Transform2D(Vector2.RIGHT,Vector2(fold,signum*spread),Vector2.ZERO)
		_wing(Cel.new(ops,spine*base,morph))
		_claws(Cel.new(ops,spine.scaled_local(Vector2(1,signum)),morph))
	_body(body)
	_head(body)
	return ops


extends RefCounted
## Frenzy Plant V2: two separate grounded sigils, a closed cage of bare
## continually deforming trunks, and actual combat-event-only particles.
## Coordinates supplied by battle are already projected. No new damage logic.
const BARK:Texture2D=preload("res://assets/effects/frenzy_enclosure/bark-grain.png")
const ATLAS:Texture2D=preload("res://assets/effects/frenzy_enclosure/motifs.png")
const UMBER=Color("#473023")
const DARK=Color("#34241e")
const BARK_LIT=Color("#ad8356")
const WOOD=Color("#6b482f")
const HONEY=Color("#e8c17e")
const DEEP=Color("#436948")
const GREEN=Color("#a4da6e")
const BRIGHT=Color("#d8ee8c")
const GOLD=Color("#ffe7a2")
const WHITE=Color("#fffbd5")
const DIRT=Color("#8b6b49")
static func _c(color:Color,a:float)->Color:return Color(color,clampf(a,0,1))
static func _rand(j:int,seedv:int)->float:return fposmod(sin((j*37+seedv*83+5)*1.54)*5031.28,1.0)
static func _stamp(c:CanvasItem,id:int,o:Vector2,z:Vector2,rot:float=0.0,alpha:float=1.0)->void:
	if minf(z.x,z.y)<0.3 or alpha<0.009:return
	c.draw_set_transform(o,rot,Vector2.ONE)
	c.draw_texture_rect_region(ATLAS,Rect2(-z*.5,z),Rect2((id%3)*96,floori(id/3.0)*96,96,96),_c(Color.WHITE,alpha))
	c.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
static func _quad(c:CanvasItem,a:Vector2,b:Vector2,bb:Vector2,aa:Vector2,col:Color)->void:
	c.draw_primitive(PackedVector2Array([a,b,bb,aa]),PackedColorArray([col,col,col,col]),PackedVector2Array())
static func _ray(c:CanvasItem,o:Vector2,v:Vector2,back:float,front:float,w:float,col:Color)->void:
	if minf(w,back+front)<0.08 or col.a<0.01:return
	var n:=v.orthogonal()*w
	_quad(c,o-v*back,o+n,o+v*front,o-n,col)
static func _arc(c:CanvasItem,o:Vector2,r:Vector2,a:float,span:float,col:Color,w:float,rot:float=0)->void:
	if minf(r.x,r.y)<0.5 or col.a<0.009:return
	var pts:=PackedVector2Array()
	for j in range(37):pts.append(o+(Vector2.from_angle(a+span*j/36.0)*r).rotated(rot))
	c.draw_polyline(pts,col,maxf(.65,w),true)
static func _disc(c:CanvasItem,o:Vector2,r:Vector2,col:Color,rot:float=0)->void:
	if minf(r.x,r.y)<0.45 or col.a<0.009:return
	var pts:=PackedVector2Array()
	for j in range(24):pts.append(o+(Vector2.from_angle(TAU*j/24)*r).rotated(rot))
	c.draw_colored_polygon(pts,col)
static func _curve(a:Vector2,b:Vector2,d:Vector2,e:Vector2,n:int)->PackedVector2Array:
	var r:=PackedVector2Array()
	for i in range(n+1):
		var t:=float(i)/n;var u:=1-t
		r.append(a*u*u*u+b*3*u*u*t+d*3*u*t*t+e*t*t*t)
	return r
static func _ring(o:Vector2,s:float,rim:PackedVector2Array)->PackedVector2Array:
	if rim.size()>=10:return rim
	var pts:=PackedVector2Array()
	for j in range(24):pts.append(o+Vector2.from_angle(TAU*j/24)*Vector2(43,23)*s)
	return pts
static func _scaled_ring(c:CanvasItem,o:Vector2,rim:PackedVector2Array,f:float,col:Color,w:float)->void:
	if f<.01 or col.a<.01:return
	var pts:=PackedVector2Array()
	for q in rim:pts.append(o.lerp(q,f))
	pts.append(pts[0])
	c.draw_polyline(pts,col,maxf(.7,w),true)
static func _sigil(c:CanvasItem,o:Vector2,rim:PackedVector2Array,s:float,p:float,t:float,fade:float)->void:
	# Designed carved-leaf glyphs, angular forked wood motifs and paired
	# inner lattice; no loading symbol. The target outer ring uses live boundary.
	if fade<.01 or rim.is_empty():return
	var growth:=lerpf(.18,1.0,smoothstep(.02,.71,p))
	var pts:=PackedVector2Array()
	for q in rim:pts.append(o.lerp(q,growth))
	# A low, translucent green ground seal, not a screen-wide tint.
	c.draw_colored_polygon(pts,_c(DEEP,.14*fade))
	_scaled_ring(c,o,pts,1.0,_c(GREEN,fade*.82),3.2*s)
	_scaled_ring(c,o,pts,.99,_c(BRIGHT,fade*.97),1.45*s)
	_scaled_ring(c,o,pts,.82,_c(GREEN,fade*.79),1.3*s)
	_scaled_ring(c,o,pts,.59,_c(GREEN,fade*.45),1.25*s)
	for j in range(0,pts.size(),2):
		var q:=pts[j]
		var dir:=o.direction_to(q)
		var q2:=o.lerp(q,.81)
		var n:=dir.orthogonal()
		# Radiating diamond runes joined to the seal, detailed leaf-shaped ends.
		_ray(c,o.lerp(q,.90),dir,4.3*s,5.2*s,2.5*s,_c(GOLD,fade*.79))
		_quad(c,q2-n*s*1.5,q-n*s*1.7,q,q2+n*s*1.5,_c(GREEN,fade*.48))
		if j%6==0:
			var leaf:=o.lerp(q,.46)
			_stamp(c,5,leaf,Vector2(18,25)*s,dir.angle()+PI/2,fade*.81)
			var tip:=o.lerp(q,.73)
			c.draw_line(leaf,tip,_c(BRIGHT,fade*.77),1.7*s,true)
	# Eight diamond petals form an open inner rosette, not a filled glyph.
	for j in range(8):
		var idx:=mini(pts.size()-1,floori(j*pts.size()/8.0))
		var d:=o.direction_to(pts[idx])
		_ray(c,o.lerp(pts[idx],.30),d,2.3*s,5*s,2.1*s,_c(BRIGHT,.64*fade))
	_ray(c,o,Vector2.UP,6*s,6*s,3*s,_c(GOLD,.94*fade))
static func _trunk_mesh(c:CanvasItem,path:PackedVector2Array,width:float,tip_width:float,alpha:float,seedv:int)->void:
	# Real bark UVs rest on continuous bowed cross-sections. Three rounded
	# cylindrical sides carry independent lighting and the same distorted grain.
	if path.size()<2 or width<0.3 or alpha<0.009:return
	var sections:=PackedFloat32Array([-1,-.57,.37,1])
	var shades:=[Color("#817565"),Color("#f1dfc2"),Color("#b5a28b"),Color("#7e6d5b")]
	var normal:=Vector2.ZERO
	var prev_n:=Vector2.ZERO
	var last_dir:=Vector2.UP
	for j in range(path.size()-1):
		var a:=path[j];var b:=path[j+1]
		var v:=a.direction_to(b)
		if v.is_zero_approx():continue
		last_dir=v
		normal=v.orthogonal()
		var m:=(normal+prev_n).normalized() if j>0 else normal
		if m.is_zero_approx():m=normal
		prev_n=normal
		var f:=float(j)/(path.size()-1)
		var g:=float(j+1)/(path.size()-1)
		# A broadened root flare, tighter waist and uneven taper preserve a real
		# woody silhouette, rather than a single uniformly tapered spike.
		var w0:=lerpf(width,tip_width,pow(f,.89))*(1+.14*sin(PI*f)*sin(9*f+seedv))
		var w1:=lerpf(width,tip_width,pow(g,.89))*(1+.14*sin(PI*g)*sin(9*g+seedv))
		var texture_shift:=.03*sin(seedv*.9)
		for face in range(3):
			var l0:=sections[face];var l1:=sections[face+1]
			var a0:=a+m*w0*l0;var a1:=a+m*w0*l1
			var b0:=b+normal*w1*l0;var b1:=b+normal*w1*l1
			var u0:=clampf((l0+1)*.5+texture_shift,0,1)
			var u1:=clampf((l1+1)*.5+texture_shift,0,1)
			var col0:Color=shades[face]
			var col1:Color=shades[face+1]
			c.draw_primitive(PackedVector2Array([a0,b0,b1,a1]),PackedColorArray([_c(col0,alpha),_c(col0,alpha),_c(col1,alpha),_c(col1,alpha)]),PackedVector2Array([Vector2(u0,f),Vector2(u0,g),Vector2(u1,g),Vector2(u1,f)]),BARK)
		if j==0 or j==path.size()-2:
			c.draw_line(a-m*w0,a+m*w0,_c(UMBER,alpha*.74),maxf(.65,width*.065),true)
	# Uneven rounded woody tip and end-grain notch. No crowns/foliage.
	var end:=path[-1]
	var cap:=tip_width*.92
	_disc(c,end,Vector2(cap,cap*.47),_c(WOOD,alpha),last_dir.angle()-PI/2)
	_arc(c,end,Vector2(cap*.65,cap*.27),.3,4.9,_c(BARK_LIT,alpha*.73),maxf(.65,cap*.16),last_dir.angle()-PI/2)
static func _root(c:CanvasItem,o:Vector2,direction:Vector2,s:float,grow:float,alpha:float,seedv:int)->void:
	var v:=direction.normalized()
	if v.is_zero_approx():v=Vector2.RIGHT
	var length:=(16+12*_rand(seedv,15))*s*grow
	var n:=v.orthogonal()
	var end:=o+v*length
	var path:=_curve(o,o+v*length*.36+n*2*s,o+v*length*.74-n*2*s,end,6)
	_trunk_mesh(c,path,s*(4.8+1.8*_rand(seedv,17))*grow,s*.37,alpha,seedv)
static func _tree(c:CanvasItem,o:Vector2,center:Vector2,target:Vector2,s:float,grow:float,swing:float,fade:float,seedv:int)->void:
	if grow<.02 or fade<.01:return
	var outward:=center.direction_to(o)
	if outward.is_zero_approx():outward=Vector2.RIGHT
	var radial:=o.distance_to(center)
	# Foreground bare trunks are slightly shorter, so the trapped Pokémon is
	# visible through the whipping branches rather than behind opaque cards.
	var rear:=clampf(.55-outward.y*.45,0.0,1.0)
	var height:=s*(48+31*rear+8*_rand(seedv,8))*grow
	var width:=s*(10.5+3.1*_rand(seedv,11))*(.45+.55*grow)
	var root_alpha:=fade*.95
	_disc(c,o,Vector2(width*1.55,width*.46),_c(DARK,.36*fade))
	for j in range(3):
		var rv:=outward.rotated((j-1)*.96)*Vector2(1,.64)
		_root(c,o,rv,s*.84,grow,root_alpha,seedv*3+j)
	# swing <0 bends away during the pronounced windup; >0 swings inward
	# from the base through a continuous flexible-wood cubic.
	var toward:=o.direction_to(target)
	if toward.is_zero_approx():toward=-outward
	var lean:=outward*(-swing)*(1 if swing<=0 else 0)+toward*maxf(0,swing)
	var reach:=(radial+10*s)*(0.85+0.15*_rand(seedv,26)) if swing>0 else (radial*.49+17*s)
	var curl:=maxf(0.0,swing)
	var first:=o+Vector2.UP*height*(.39-.04*absf(swing))+lean*height*.055
	var second:=o+Vector2.UP*height*(.82-.41*curl)+lean*reach*.41
	var tip:=o+Vector2.UP*height*(.99-.76*curl)+lean*reach*.91
	var n:=outward.orthogonal()
	# Unique natural stem deviations, retained during bending and rebound.
	second+=n*s*(3.6*_rand(seedv,21)-1.8)
	tip+=n*s*(7*_rand(seedv,22)-3.5)
	var path:=_curve(o,first,second,tip,16)
	# Branch remnants taper from real points on the trunk. They bend with
	# the trunk, not through disconnected triangular add-ons.
	for j in range(2):
		var idx:=8+j*4
		var at:=path[idx]
		var side:=1.0 if (seedv+j)%2 else -1.0
		var tangent:=path[idx-1].direction_to(path[idx+1])
		var branch_dir:=tangent.rotated(side*(.88+j*.18))
		var length:=(10+j*3+5*_rand(seedv+j,16))*s*grow*(1-.38*curl)
		var fork:=_curve(at,at+branch_dir*length*.30,at+branch_dir*length*.70+tangent*2*s,at+branch_dir*length,5)
		_trunk_mesh(c,fork,width*(.27-.04*j),width*.052,fade,seedv+j)
	_trunk_mesh(c,path,width,width*.32,fade,seedv)
	# Rough overlapping bark shoulders at the buttress, attached to the base.
	for j in range(2):
		var q:=o+outward.rotated((j-.5)*1.4)*width*.68+Vector2.UP*width*.3
		_stamp(c,0,q,Vector2(width*1.50,width*.70),outward.angle()+.21,fade*.76)
static func _burst(c:CanvasItem,id:int,o:Vector2,s:float,p:float,count:int,r:Vector2,seedv:int,alpha:float)->void:
	if alpha<.01:return
	for j in range(count):
		var k:=_rand(j,seedv)
		var theta:=TAU*(j+.60*k)/count
		var e:=Vector2.from_angle(theta)
		var q:=o+e*r*s*(.12+p*.88)*(.52+.48*k)+Vector2.DOWN*s*(30*p*p-(19+16*k)*p)
		var size:=(8+15*k)*s*(1-p*.53)
		if id==3:size*=.68
		_stamp(c,id,q,Vector2(size,size*(.65+.23*k)),theta+p*(1+4*k),alpha*(.62+.38*k))
static func _cage(c:CanvasItem,phase:String,o:Vector2,target:Vector2,s:float,t:float,p:float,rim:PackedVector2Array)->void:
	var pts:=_ring(o,s,rim)
	# Eliminate only a repeated closing sample, retaining the physical boundary.
	if pts.size()>10 and pts[-1].distance_to(pts[0])<0.2:pts=pts.slice(0,pts.size()-1)
	var fade:=1.0
	if phase=="dissolve":fade=1.0-p
	var grow:=smoothstep(0.02,.87,p) if phase=="rise" else 1.0
	if phase=="dissolve":grow=1.0-smoothstep(.38,1,p)
	_sigil(c,o,pts,s,1.0,t,.67*fade)
	# The continuous root fence precisely follows the supplied collision rim.
	# Separate interlocking root joints are drawn along the true ring, not inside.
	var root_path:=pts.duplicate()
	root_path.append(pts[0])
	_trunk_mesh(c,root_path,s*(3.0+grow*1.4),s*3.5,maxf(.02,fade)*(.80+.16*grow),19)
	var trees:Array[Dictionary]=[]
	const TREE_COUNT:=9
	for j in range(TREE_COUNT):
		var idx:=floori(j*pts.size()/float(TREE_COUNT))
		var q:=pts[idx]
		trees.append({"point":q,"idx":j})
	trees.sort_custom(func(a,b):return a.point.y<b.point.y)
	for item in trees:
		var j:int=item.idx
		var q:Vector2=item.point
		var seedv:=35+j
		var g:=grow
		var opacity:=fade
		var swing:=0.0
		if phase=="whip":
			# All trunks undergo the full clearly readable backswing, then a
			# heavy bend inward. Small per-stem timing staggers preserve natural
			# dynamics within the same true 80f attack, not independent strikes.
			var local:=clampf(p+(float(j%3)-1)*.044,0.0,1.0)
			if local<.42:swing=-.93*smoothstep(.02,.42,local)
			elif local<.84:swing=lerpf(-.93,1.07,smoothstep(.42,.84,local))
			else:swing=lerpf(1.07,.89,smoothstep(.84,1.0,local))
		elif phase=="closed":
			swing=-.035-.04*sin(t*5.3+j*.7)
		elif phase=="rise":
			g=smoothstep(.04+float(j%3)*.035,.87+float(j%3)*.035,p)
			swing=-.1*smoothstep(.05,.90,p)
			var ringdust:=1.0-smoothstep(.54,1,p)
			_stamp(c,4,q,Vector2(36,20)*s*(.55+.7*p),0.12*j,ringdust*.72)
			_burst(c,1,q,s,p,3,Vector2(20,17),seedv,ringdust)
		elif phase=="dissolve":
			# Breaks visibly progress around the enclosure, splitting into chips,
			# then leaves and light; roots recede with the final fallback.
			var start:=float(j)/TREE_COUNT*.37
			var d:=clampf((p-start)/maxf(.1,1-start),0,1)
			g=1.0-smoothstep(.05,.87,d)
			opacity=1.0-smoothstep(.0,.95,d)
			swing=0.31*sin(PI*d)
			var spark:=sin(PI*d)
			for k in range(4):
				var f:=_rand(k,seedv+17)
				var pos:=q+Vector2.from_angle(TAU*k/4)*s*(8+33*d)+Vector2.UP*s*(14+28*f)*(1-.44*d)
				_stamp(c,0 if k%2 else 2,pos,Vector2(17,12)*s*(1-d*.4),d*3+k,spark*.86)
			_burst(c,3,q+Vector2.UP*18*s,s,d,6,Vector2(49,43),seedv,spark)
		_tree(c,q,o,target,s,g,swing,opacity,seedv)
static func _yearrings(c:CanvasItem,o:Vector2,s:float,p:float,alpha:float)->void:
	# Open gold/green tree-ring shockwaves. Spacing and radius perturbations
	# resemble growth rings; they are visual pressure only and have no hit area.
	for k in range(4):
		var radius:=s*(13+(196+15*k)*pow(p,.69))
		var pts:=PackedVector2Array()
		for i in range(48):
			var a:=TAU*i/48.0
			var r:=radius*(1+.028*sin(a*7+k)+.014*sin(a*12+k*.68))
			pts.append(o+Vector2(cos(a)*r,sin(a)*r*.32))
		pts.append(pts[0])
		c.draw_polyline(pts,_c(DEEP,alpha*(.70-.1*k)),maxf(1,s*(4.9-.65*k)),true)
		c.draw_polyline(pts,_c(BRIGHT if k%2==0 else HONEY,alpha*(.79-.12*k)),maxf(.8,s*(2.65-.38*k)),true)
		if k<2:
			for j in range(0,48,7):
				var q:=pts[j]
				_stamp(c,3,q,Vector2(10+4*k,9)*s,0,alpha*.56)
static func _impact(c:CanvasItem,o:Vector2,s:float,p:float,v:Vector2)->void:
	var fade:=1-smoothstep(.46,1,p)
	_yearrings(c,o,s,p,fade)
	_burst(c,0,o,s,p,26,Vector2(208,125),37,fade)
	_burst(c,1,o,s,p,19,Vector2(170,107),53,fade)
	_burst(c,2,o,s,p,36,Vector2(298,179),337,fade)
	_burst(c,3,o,s,p,27,Vector2(266,174),338,fade)
	# Huge core flash remains a localized hit, with foreground leaf cloud
	# and directed gold green glints, never an opaque screen-wide flash.
	_stamp(c,3,o+Vector2.UP*19*s,Vector2(78,80)*s*(1-p*.80),.1,fade)
	for j in range(14):
		var k:=_rand(j,18)
		var e:=Vector2.from_angle(TAU*j/14+.18)
		var q:=o+e*Vector2(137,63)*s*(.2+.8*p)*(.64+.36*k)
		_ray(c,q,e,s*(5+9*k)*(1-p),s*(14+16*k)*(1-p),s*(1.3+k)*(1-p),_c(GOLD if j%3==0 else GREEN,fade))
	for j in range(6):
		var e:=Vector2.from_angle(j*TAU/6+.17)
		_stamp(c,4,o+e*Vector2(65,27)*s*(.34+.66*p),Vector2(88,41)*s,0,fade*.52)
static func _block(c:CanvasItem,a:Vector2,b:Vector2,s:float,p:float,v:Vector2)->void:
	var fade:=1-smoothstep(.34,1,p)
	# A single adjacent defensive trunk flexes toward the actual rebounding
	# attacker. It is not an independent damage event.
	var center:=a-v*42*s
	_tree(c,a,center,a+v*47*s,s*.84,1,.85*(1-smoothstep(.25,1,p)),fade,73)
	_burst(c,0,a,s,p,8,Vector2(40,26),51,fade)
	_burst(c,1,a,s,p,7,Vector2(36,19),53,fade)
	_stamp(c,3,a+v*5*s+Vector2.UP*8*s,Vector2(49,39)*s*(1-p*.59),v.angle(),fade*.82)
	_arc(c,a,Vector2(11+32*p,17+23*p)*s,-1.08,2.16,_c(GREEN,fade*.73),2*s,v.angle())
static func _clash(c:CanvasItem,a:Vector2,b:Vector2,s:float,t:float,p:float,v:Vector2)->void:
	# Real opposing projectile is rendered by its own native clash painter.
	# This is only the wood contact face at its actual collision point.
	var fade:=1.0-smoothstep(.64,1,p)
	var q:=b
	_stamp(c,3,q,Vector2(32+8*sin(t*25),36)*s,v.angle(),fade)
	_arc(c,q,Vector2(15+5*sin(t*14),21+4*sin(t*17))*s,0.0,TAU,_c(GREEN,fade*.91),s*2.1,v.angle())
	for j in range(12):
		var f:=fposmod(t*2.7+_rand(j,55),1.)
		var d:=v.rotated(PI+(j-5.5)*.19)
		var o:=q+d*s*(4+30*f)
		_stamp(c,0 if j%3 else 3,o,Vector2(8+8*_rand(j,76),9)*s,t*3+j,fade*(1-f))
static func draw_fx(c:CanvasItem,id:int,phase:String,from:Vector2,to:Vector2,scale_factor:float,age_ticks:int,progress:float,direction:Vector2,history:PackedVector2Array=PackedVector2Array())->void:
	if id!=338:return
	var s:=maxf(.035,scale_factor)*3.0
	var t:=age_ticks/60.0
	var p:=clampf(progress,0,1)
	var v:=direction.normalized()
	if v.is_zero_approx():v=from.direction_to(to)
	if v.is_zero_approx():v=Vector2.RIGHT
	match phase:
		"sigil","cast":
			_sigil(c,from,_ring(from,s*1.26,PackedVector2Array()),s,p,t,1.0)
			_sigil(c,to,_ring(to,s,history),s,p,t,1.0)
		"rise","closed","whip","dissolve":
			_cage(c,phase,from,to,s,t,p,history)
		"hit":
			_impact(c,to,s,p,v)
		"block":
			_block(c,from,to,s,p,v)
		"clash":
			_clash(c,from,to,s,t,p,v)
		"recovery","miss":
			var fade:=1-smoothstep(.1,1,p)
			_burst(c,2,to,s,p,5,Vector2(25,17),16,fade*.63)

extends RefCounted
## Three independent starter ultimate renderers. Geometry comes from the real
## combat event and never spawns additional attacks, area checks or cooldowns.
const ATLAS:Texture2D=preload("res://assets/effects/starter_ultimates/motifs.png")
const WOOD=Color("#705035")
const DARKWOOD=Color("#4c3527")
const LIGHTWOOD=Color("#b68c55")
const GOLDWOOD=Color("#d8b579")
const GOLDGREEN=Color("#e9e992")
const GREEN=Color("#6a9d47")
const BRIGHTLEAF=Color("#bcda7a")
const COPPER=Color("#ad4832")
const RED=Color("#702d2e")
const ORANGE=Color("#ec7335")
const AMBER=Color("#ffab4f")
const CREAM=Color("#fff3cb")
const BLACKRED=Color("#552932")
const ASH=Color("#8d7775")
const NAVY=Color("#143c79")
const DEEP=Color("#145aa4")
const BLUE=Color("#398ecd")
const WATER=Color("#64c5e8")
const CYAN=Color("#9fe4f3")
const FOAM=Color("#eefdf5")
static func _c(col:Color,alpha:float)->Color:return Color(col,clampf(alpha,0,1))
static func _rand(j:int,seedv:int)->float:return fposmod(sin((j*37+seedv*57+5)*1.54)*5489.311,1.0)
static func _stamp(c:CanvasItem,id:int,o:Vector2,z:Vector2,rot:float=0.0,alpha:float=1.0,tint:Color=Color.WHITE)->void:
	if minf(z.x,z.y)<0.3 or alpha<0.009:return
	c.draw_set_transform(o,rot,Vector2.ONE)
	c.draw_texture_rect_region(ATLAS,Rect2(-z*0.5,z),Rect2((id%4)*128,floori(id/4.0)*128,128,128),_c(tint,alpha))
	c.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
static func _quad(c:CanvasItem,a:Vector2,b:Vector2,bb:Vector2,aa:Vector2,ca:Color,cb:Color)->void:
	c.draw_primitive(PackedVector2Array([a,b,bb,aa]),PackedColorArray([ca,cb,cb,ca]),PackedVector2Array())
static func _quad2(c:CanvasItem,a:Vector2,b:Vector2,bb:Vector2,aa:Vector2,ca:Color,cb:Color)->void:
	c.draw_primitive(PackedVector2Array([a,b,bb,aa]),PackedColorArray([ca,ca,cb,cb]),PackedVector2Array())
static func _disc(c:CanvasItem,o:Vector2,r:Vector2,col:Color,rot:float=0)->void:
	if minf(r.x,r.y)<0.4 or col.a<0.01:return
	var ps:=PackedVector2Array()
	for j in range(32):ps.append(o+(Vector2.from_angle(TAU*j/32)*r).rotated(rot))
	c.draw_colored_polygon(ps,col)
static func _arc(c:CanvasItem,o:Vector2,r:Vector2,start:float,span:float,col:Color,w:float,rot:float=0.0)->void:
	if minf(r.x,r.y)<0.4 or col.a<0.009:return
	var pts:=PackedVector2Array()
	var count:=clampi(ceili(maxf(r.x,r.y)*absf(span)/8),10,48)
	for j in range(count+1):pts.append(o+(Vector2.from_angle(start+span*j/count)*r).rotated(rot))
	c.draw_polyline(pts,col,maxf(0.7,w),true)
static func _ray(c:CanvasItem,o:Vector2,v:Vector2,back:float,forward:float,w:float,col:Color)->void:
	if minf(w,back+forward)<0.08 or col.a<0.01:return
	var n:=v.orthogonal()*w
	_quad(c,o-v*back,o+n,o+v*forward,o-n,col,col)
static func _curve(a:Vector2,b:Vector2,d:Vector2,e:Vector2,n:int)->PackedVector2Array:
	var result:=PackedVector2Array()
	for i in range(n+1):
		var t:=float(i)/n;var u:=1-t
		result.append(a*u*u*u+b*3*u*u*t+d*3*u*t*t+e*t*t*t)
	return result
static func _motes(c:CanvasItem,id:int,o:Vector2,s:float,p:float,count:int,r:Vector2,seedv:int,alpha:float,tint:Color=Color.WHITE)->void:
	if alpha<0.02:return
	for j in range(count):
		var k:=_rand(j,seedv)
		var theta:=TAU*(j+0.67*k)/count
		var d:=Vector2.from_angle(theta)*r
		var q:=o+d*s*(0.16+p*0.84)*(0.46+k*0.54)+Vector2.DOWN*s*(26*p*p-(17+15*k)*p)
		var sz:=s*(8+12*k)*(1-p*0.52)
		_stamp(c,id,q,Vector2(sz,sz*(0.66+0.23*k)),theta+p*(1+4*k),alpha*(0.63+0.37*k),tint)
static func _ribs(c:CanvasItem,pts:PackedVector2Array,width:float,tip_width:float,alpha:float,seedv:int)->void:
	if pts.size()<2 or alpha<0.01:return
	# Physically contiguous trunk: smoothly tapered curved cross-sections,
	# differently shaded longitudinal faces and grain tied to the local tangent.
	var old:=Vector2.ZERO
	for i in range(pts.size()-1):
		var a:=pts[i];var b:=pts[i+1];var v:=a.direction_to(b)
		if v.is_zero_approx():continue
		var n:=v.orthogonal()
		var m:=(old+n).normalized() if i>0 else n
		if m.is_zero_approx():m=n
		old=n
		var f:=float(i)/(pts.size()-1);var g:=float(i+1)/(pts.size()-1)
		var w0:=lerpf(width,tip_width,pow(f,0.72))*(0.95+0.07*sin(15*f))
		var w1:=lerpf(width,tip_width,pow(g,0.72))*(0.95+0.07*sin(15*g))
		if w0<0.2:continue
		_quad2(c,a+m*w0,b+n*w1,b-n*w1,a-m*w0,_c(DARKWOOD,alpha),_c(WOOD,alpha))
		_quad2(c,a+m*w0*0.55,b+n*w1*0.55,b-n*w1*0.48,a-m*w0*0.48,_c(WOOD,alpha),_c(LIGHTWOOD,alpha))
		_quad2(c,a-m*w0*0.45,b-n*w1*0.45,b-n*w1*0.72,a-m*w0*0.72,_c(GOLDWOOD,alpha*0.83),_c(LIGHTWOOD,alpha))
		for j in range(3):
			var shift:=(-0.44+j*0.43+0.08*sin(f*17+j*2))
			var nextshift:=(-0.44+j*0.43+0.08*sin(g*17+j*2))
			var q0:=a+m*w0*shift;var q1:=b+n*w1*nextshift
			if j!=0:c.draw_line(q0,q1,_c(DARKWOOD,alpha*0.54),maxf(0.68,w0*0.065),true)
			else:c.draw_line(q0,q1,_c(GOLDWOOD,alpha*0.73),maxf(0.68,w0*0.066),true)
		if i%4==1 and w0>=4.0:
			var root_k:=_rand(i,seedv)
			var q:=a+m*w0*(root_k*0.9-0.45)
			_arc(c,q,Vector2(w0*0.13,w0*0.25),0.1,5.4,_c(DARKWOOD,alpha*0.81),maxf(.7,w0*.055),v.angle()-PI/2)
static func _roots(c:CanvasItem,a:Vector2,b:Vector2,s:float,p:float,alpha:float,v:Vector2,h:PackedVector2Array)->void:
	var n:=v.orthogonal()
	var path:=h
	if path.size()<3:
		path=PackedVector2Array()
		var length:=a.distance_to(b)
		if length<1:return
		for i in range(25):
			var f:=i/24.0
			path.append(a.lerp(b,f)+n*s*9*sin(f*PI)*sin(f*TAU*1.3))
	_ribs(c,path,7*s,1.2*s,alpha,32)
	# Branching woody joints continuously connected to the main root.
	for j in range(1,7):
		var idx:=clampi(roundi(float(j)*(path.size()-1)/7),0,path.size()-1)
		var o:=path[idx]
		var dir:=v.rotated((0.66+0.42*_rand(j,16))*(1 if j%2 else -1))
		var len_:=s*(22+20*_rand(j,17))
		var end:=o-dir*len_*0.8+v*7*s
		var r:=_curve(o,o-dir*len_*0.24,o-dir*len_*0.57+Vector2.DOWN*3*s,end,8)
		_ribs(c,r,4.6*s,0.5*s,alpha*0.94,j+18)
		if j%2==0:
			_stamp(c,4,o+Vector2.UP*3*s,Vector2(18,11)*s,v.angle()+0.2,alpha*0.81)
			_stamp(c,11,o,Vector2(37,19)*s,0,alpha*0.64)
static func _tree(c:CanvasItem,o:Vector2,s:float,v:Vector2,bend:float,grow:float,fade:float,seedv:int)->void:
	if grow<0.015 or fade<0.01:return
	var tree_height:=s*(85+18*_rand(seedv,71))*grow
	var w:=s*(12+4*_rand(seedv,73))*(0.38+0.62*grow)
	var n:=Vector2(v.x,v.y*0.68)
	# A rooting, broad buttressed tree base.
	_disc(c,o,Vector2(w*1.7,w*0.54),_c(DARKWOOD,0.37*fade))
	for j in range(3):
		var e:=Vector2.from_angle(j*TAU/3+seedv)*Vector2(1,0.36)*w*2.0
		var r:=_curve(o+Vector2.UP*3*s,o+e*0.38+Vector2.UP*2*s,o+e*0.67,o+e,7)
		_ribs(c,r,w*0.5,w*0.065,fade,seedv+j)
	var p1:=o+Vector2.UP*tree_height*0.48+n*tree_height*bend*0.04
	var tip:=o+Vector2.UP*tree_height*(0.93-0.58*bend)+n*tree_height*bend*1.11
	var p2:=o+Vector2.UP*tree_height*(0.87-0.42*bend)+n*tree_height*bend*0.53
	var trunk:=_curve(o,p1,p2,tip,14)
	# Real junctions from the trunk support distinct foliage masses.
	var branch_ends:=PackedVector2Array()
	for j in range(3):
		var pos:=trunk[6+2*j]
		var side:float=(-1 if j%2==0 else 1)
		var e:=pos+Vector2(side*0.28,-0.22)*tree_height+n*tree_height*bend*(0.40+0.15*j)
		var r:=_curve(pos,pos.lerp(e,0.25)+Vector2.UP*tree_height*.07,pos.lerp(e,.76),e,8)
		_ribs(c,r,w*(0.38-0.065*j),w*.095,fade,seedv*3+j)
		branch_ends.append(e)
	_ribs(c,trunk,w,w*0.23,fade,seedv)
	# Each canopy clump is leafy, shaded and opaque only on its actual leaves.
	# Branch bodies and the clear stem remain visible beneath.
	for j in range(branch_ends.size()):
		var k:=_rand(j,seedv)
		var q:=branch_ends[j]+Vector2.UP*tree_height*.12
		var size:=tree_height*(0.47+k*.15)
		_stamp(c,(seedv+j)%3,q,Vector2(size,size*.81),0.03*(j-1)+v.x*bend*.16,fade)
	var crown_size:=tree_height*(0.69+0.10*_rand(seedv,44))
	_stamp(c,seedv%3,tip+Vector2.UP*tree_height*.12,Vector2(crown_size,crown_size*.88),v.x*bend*.10,fade)
static func _rings(c:CanvasItem,o:Vector2,s:float,p:float,fade:float,scale_:float,out:Color,inside:Color)->void:
	for j in range(3):
		var rr:=s*(10+(scale_+j*11)*p)
		_arc(c,o,Vector2(rr,rr*(.25+.013*j)),j*1.15+0.35,TAU-.22*j,_c(out,fade*(.72-.12*j)),s*(3.5-j*.68))
		_arc(c,o,Vector2(rr*.98,rr*(.25+.013*j)*.98),j*.87+.38,4.8,_c(inside,fade*(.84-.12*j)),s*(1.2-j*.22))
static func _plant(c:CanvasItem,ph:String,a:Vector2,b:Vector2,s:float,t:float,p:float,v:Vector2,h:PackedVector2Array)->void:
	if ph=="cast":
		_disc(c,a,Vector2(34,11)*s,_c(WOOD,.33))
		_roots(c,a,a+v*(26+35*p)*s,s,p,.90,v,PackedVector2Array())
		for j in range(13):
			var d:=Vector2.from_angle(j*TAU/13+t)
			_stamp(c,3,a+d*(17+20*p)*s-Vector2.UP*s*(5+13*p),Vector2(18,11)*s,d.angle(),.81)
		_rings(c,a,s,p,.77,48,GREEN,GOLDGREEN)
		return
	if ph=="flight" or ph=="clash":
		_roots(c,a,b,s,p,.92,v,h)
		var span:=a.distance_to(b)
		# First mature trunks rise behind the real propagating root head.
		for j in range(3):
			var f:=0.23+j*.26
			var grow:=smoothstep(10*s,120*s,span)*(0.70+0.30*f)
			var q:=a.lerp(b,f)+v.orthogonal()*s*(j-1)*8
			_tree(c,q,s*.62,v,.10+f*.14,grow,.92,j+31)
		return
	if ph=="recovery":return
	if ph!="hit":return
	var fade:=1-smoothstep(.56,1,p)
	var emerge:=.91+.09*smoothstep(0,.2,p)
	var n:=v.orthogonal()
	var bases:=[b-v*69*s+n*38*s,b-v*59*s-n*36*s,b-v*30*s+n*54*s,b-v*12*s-n*47*s]
	# 3-4 supporting trunks around the point of contact only; the visible
	# attack remains the central sweeping trunk, not four new collisions.
	for j in range(4):
		var q:Vector2=bases[j]
		_tree(c,q,s*(.77+.11*_rand(j,7)),v,.07+.12*p,emerge,fade*.90,11+j)
	var o:=b-v*(82+6*p)*s+Vector2.DOWN*6*s
	# The main trunk starts already pressing through the real impact and bends
	# horizontally toward the target. It slowly springs back as leaves scatter.
	_tree(c,o,s*1.13,v,.72+.24*sin(PI*(1-p)),emerge,fade,37)
	_rings(c,b,s,p,fade,142,WOOD,GOLDGREEN)
	for j in range(9):
		var d:=Vector2.from_angle(j*TAU/9)
		_stamp(c,11,b+d*Vector2(76,29)*s*(.20+p*.8),Vector2(54+18*_rand(j,29),30)*s,0,fade*.54)
	_motes(c,3,b,s,p,38,Vector2(160,100),43,fade)
	_motes(c,4,b,s,p,15,Vector2(115,63),15,fade)
static func _flame_column(c:CanvasItem,o:Vector2,s:float,p:float,t:float,fade:float)->void:
	# Broad convex arrangement of low dark fire under the orange-white rising
	# hot front; tongues are bent and uneven, not radial triangles.
	var lift:=sin(PI*pow(p,.58))
	var front:=(.48+.52*smoothstep(.015,.18,p))
	var radius:=s*(40+55*p)
	var height:=s*(58+54*lift)
	_disc(c,o+Vector2.DOWN*9*s,Vector2(radius,radius*.31),_c(RED,fade*.45))
	for j in range(2):
		_arc(c,o+Vector2.DOWN*11*s,Vector2(radius*(.93+j*.21),radius*(.27+.046*j)),.08+j*PI,5.7,_c(AMBER if j else COPPER,fade*.63),s*(3.0-j*.9))
	# rear darker tongues
	for j in range(8):
		var f:=j/7.0
		var k:=_rand(j,13)
		var q:=o+Vector2((f-.5)*radius*1.74,-height*(.38+.24*sin(f*PI))*(.86+.14*k))
		var z:=Vector2(height*(.55+.10*k),height*(.90+.32*sin(f*PI)))*front
		_stamp(c,6 if j%2 else 5,q,z,(f-.5)*.78+.09*sin(t*9+j),fade*.84)
	# White-hot core bursts as the low, hot shell opens; never fills view solid.
	var core:=(1-smoothstep(.30,.77,p))*fade
	_stamp(c,5,o+Vector2.UP*height*.42,Vector2(height*.82,height*1.23)*front,0,fade)
	_disc(c,o+Vector2.UP*height*.35,Vector2(height*.30,height*.43),_c(AMBER,core*.68))
	_disc(c,o+Vector2.UP*height*.29,Vector2(height*.18,height*.29),_c(CREAM,core*.91))
	for j in range(5):
		var f:=j/4.0
		if j==2:continue
		var k:=_rand(j,132)
		var q:=o+Vector2((f-.5)*radius*1.89,-height*(.12+.19*k))
		_stamp(c,5 if j%2==0 else 6,q,Vector2(height*.50,height*(.64+.17*k)),(f-.5)*.93,fade*(.81+.13*k))
static func _burn(c:CanvasItem,ph:String,a:Vector2,b:Vector2,s:float,t:float,p:float,v:Vector2)->void:
	if ph=="cast":
		var r:=s*(22+29*p)
		var q:=a+Vector2.UP*s*(7+8*p)
		_disc(c,a,Vector2(r*1.17,r*.35),_c(BLACKRED,.52))
		_disc(c,q,Vector2(r*.51,r*.54),_c(RED,.32+.29*p))
		for j in range(3):
			_arc(c,a,Vector2(r*(1-.12*j),r*(.3-.026*j)),j*1.8+t*3,3.95,_c(COPPER if j else RED,.89),s*(3.9-j*.75))
		_stamp(c,6,q-v*5*s,Vector2(47,57)*s*(.58+.42*p),-.24,0.92)
		for j in range(17):
			var k:=_rand(j,16)
			var d:=Vector2.from_angle(j*TAU/17+t*3)
			var pos:=q+d*s*(15+25*(1-p))*Vector2(1,.7)
			_stamp(c,7,pos,Vector2(10+8*k,17+9*k)*s,d.angle(),.81)
		return
	if ph in ["flight","clash"]:
		# A low moving pressure front on the ground, flames hugging the crest.
		# No full-length recoloured flame beam. The very front is anchored at b.
		var n:=v.orthogonal()
		var reach:=minf(40*s,a.distance_to(b))
		var q:=b-v*2*s
		var width:=s*(30+6*sin(t*16))
		_disc(c,q-v*9*s,Vector2(18*s,width),_c(RED,.65),v.angle())
		_arc(c,q-v*6*s,Vector2(13*s,width),-1.22,2.44,_c(RED,.95),3.4*s,v.angle())
		_arc(c,q,Vector2(10*s,width*.89),-1.06,2.12,_c(ORANGE,.95),2.4*s,v.angle())
		for j in range(7):
			var side:float=j-3
			var k:=_rand(j,45)
			var pos:=q-v*(8+minf(reach/s,16)*k)*s+n*side*9*s-Vector2.UP*4*s
			_stamp(c,6,pos,Vector2(28+8*k,30+9*k)*s,v.angle()-PI*.5+.27*sin(t*13+j),.87)
		for j in range(12):
			var k:=_rand(j,9)
			var f:=fposmod(t*3+k,1.0)
			var pos:=q-v*(7*s+reach*f)+n*(j-5.5)*s*5.1
			_stamp(c,7,pos,Vector2(9+7*k,7+7*k)*s,v.angle(),(1-f)*.85)
		return
	if ph=="recovery":return
	if ph!="hit":return
	var fade:=1-smoothstep(.49,1,p)
	# Small dark bulge in the real contact frame, then erupt upwards.
	if p<.19:
		var swell:=smoothstep(0,.13,p)
		var q:=b+Vector2.UP*10*s
		_disc(c,q,Vector2(34+22*swell,9+21*swell)*s,_c(RED,1.0-smoothstep(.09,.23,p)))
		_arc(c,q,Vector2(33+24*swell,11+18*swell)*s,0,TAU,_c(COPPER,.92),3*s)
	var explode:=smoothstep(0,.16,p)
	if explode>0.06:_flame_column(c,b,s*explode,p,t,fade)
	_rings(c,b,s,p,fade*.94,170,COPPER,AMBER)
	# Ember sheet and softer billowing smoke; do not obscure the whole screen.
	_motes(c,7,b,s,p,45,Vector2(189,130),11,fade)
	_motes(c,11,b+Vector2.UP*32*s,s,p,10,Vector2(84,83),16,fade*.31,ASH)
	for j in range(17):
		var k:=_rand(j,98)
		var d:=Vector2.from_angle(TAU*j/17)
		var q:=b+d*Vector2(164,53)*s*(.1+p*.90)*(.65+.35*k)
		_ray(c,q,d,s*(9+11*k)*(1-p),s*(6+17*k)*(1-p),s*(1.2+1.3*k)*(1-p),_c(CREAM if j%2 else AMBER,fade))
static func _stream(c:CanvasItem,a:Vector2,b:Vector2,s:float,t:float,alpha:float,drain:float=0.0)->void:
	var dist:=a.distance_to(b)
	if dist<1.0 or alpha<0.01:return
	var axis:=a.direction_to(b)
	var n:=axis.orthogonal()
	var steps:=clampi(ceili(dist/maxf(7,9*s)),12,42)
	var nodes:=PackedVector2Array()
	var radii:=PackedFloat32Array()
	for j in range(steps+1):
		var f:=float(j)/steps
		var radius:=s*(12+21.4*smoothstep(0,.26,f)+2.8*sin(f*33-t*33)+1.9*sin(f*58-t*28))
		radius*=1-.64*drain
		# Constrain the visible front to the actual projectile/clash endpoint.
		var shift:=sin(PI*f)*s*(1.7*sin(f*24-t*27)+1.0*sin(f*39+t*22))
		nodes.append(a.lerp(b,f)+n*shift);radii.append(radius)
	for layer in range(5):
		var factor:float=[1.0,.86,.65,.40,.18][layer]
		var col:Color=[NAVY,DEEP,BLUE,CYAN,FOAM][layer]
		var op:float=[.91,.94,.95,.87,.93][layer]
		for j in range(steps):
			var w0:=radii[j]*factor;var w1:=radii[j+1]*factor
			var bias0:=radii[j]*sin(j*.6-t*20)*.035*layer
			var bias1:=radii[j+1]*sin((j+1)*.6-t*20)*.035*layer
			_quad(c,nodes[j]+n*(w0+bias0),nodes[j+1]+n*(w1+bias1),nodes[j+1]+n*(-w1+bias1),nodes[j]+n*(-w0+bias0),_c(col,op*alpha),_c(col,op*alpha))
	# Dense long currents on the center and thick rolling sleeves; cream-white
	# fluid remains continuous rather than a train of detached circles.
	for layer in range(8):
		var pts:=PackedVector2Array()
		var offset:=(layer-3.5)*.18
		for j in range(steps+1):
			var f:=float(j)/steps
			var w:=sin(f*32-t*35+layer*1.4)*.085
			pts.append(nodes[j]+n*radii[j]*(offset+w))
		c.draw_polyline(pts,_c(FOAM if layer%2 else WATER,alpha*(.37 if layer%3 else .67)),maxf(.8,s*(1.3 if layer%2 else 2.1)),true)
	# Curling foam and pressure wash rolling across both refractive sleeves.
	for j in range(0,steps,2):
		var g:=fposmod(t*4.4+_rand(j,71),1.0)
		var k:=mini(steps,j+1)
		var q:=nodes[j].lerp(nodes[k],g)
		var r:=lerpf(radii[j],radii[k],g)
		for side in [-1,1]:
			var pos:Vector2=q+n*side*r*(.76+.10*sin(t*24+j*1.3))
			_stamp(c,8,pos,Vector2(r*1.84,r*.81),axis.angle()+side*.23+sin(t*14+j)*.12,.83*alpha)
			var spray:Vector2=q+n*side*r*(.87+.34*g)
			_stamp(c,10,spray,Vector2(r*.94,r*.60),axis.angle()+side*.25,.59*alpha)
		if j%4==0:
			_ray(c,q,axis,s*(5+9*g),s*(10+17*g),s*(1.1+g),_c(FOAM,alpha*.86))
	# Contact cap drawn mostly BEFORE the given end, preserving true clash center.
	var radius:=radii[-1]
	_disc(c,b-axis*radius*.14,Vector2(radius*.19,radius),_c(WATER,alpha*.83),axis.angle())
	for j in range(4):
		var side:float=j-1.5
		_stamp(c,8,b-axis*radius*.21+n*radius*side*.42,Vector2(radius*.56,radius*.83),axis.angle()-PI*.5+side*.23,alpha*.85)
static func _water_crown(c:CanvasItem,o:Vector2,s:float,p:float,t:float,alpha:float,v:Vector2)->void:
	var r:=s*(26+100*pow(p,.68))
	var peak:=s*(27+84*sin(PI*pow(p,.68)))
	var fade:=alpha*(1-smoothstep(.57,1,p))
	_disc(c,o,Vector2(r,r*.32),_c(DEEP,.37*fade))
	for j in range(3):
		var rad:=r*(.77+j*.18)
		_arc(c,o,Vector2(rad,rad*(.25+j*.031)),j*.85,TAU-.36*j,_c(CYAN if j%2==0 else BLUE,fade*(.7-.09*j)),s*(2.9-j*.56))
	# Concave sheet first; irregular curls peel back instead of rigid spikes.
	# The front surface is more translucent so the impact target stays readable.
	var sections:=[0.0,.29,.66,1.0]
	for half in [1,0]:
		for layer in range(3):
			var f0:float=sections[layer];var f1:float=sections[layer+1]
			for j in range(24):
				var angle:float=PI*(half+j/24.0)
				var next_angle:float=PI*(half+(j+1)/24.0)
				var d0:=Vector2(cos(angle),sin(angle)*.32)
				var d1:=Vector2(cos(next_angle),sin(next_angle)*.32)
				var k0:=.76+.19*sin(angle*5+.63)+.12*sin(angle*3+t*1.5)
				var k1:=.76+.19*sin(next_angle*5+.63)+.12*sin(next_angle*3+t*1.5)
				var z0:=r*(.71+.29*f0+.19*f0*f0)
				var z1:=r*(.71+.29*f1+.19*f1*f1)
				var lo0:=o+d0*z0+Vector2.UP*peak*k0*f0
				var lo1:=o+d1*z0+Vector2.UP*peak*k1*f0
				var hi0:=o+d0*z1+Vector2.UP*peak*k0*f1
				var hi1:=o+d1*z1+Vector2.UP*peak*k1*f1
				var col:Color=[DEEP,BLUE,WATER][layer]
				var hi:Color=[BLUE,WATER,CYAN][layer]
				var op:=fade*(.47 if half==0 else .66)
				_quad2(c,lo0,lo1,hi1,hi0,_c(col,op),_c(hi,op*.83))
				if layer==2:
					c.draw_line(hi0,hi1,_c(FOAM,fade*(.57+.35*k0)),maxf(1,s*(2.0+.6*k0)),true)
					if j%4==1:
						var k:=_rand(j+half*24,18)
						var curl:=hi0+d0*s*(3+6*k)+Vector2.UP*peak*(.08+.19*k)
						_quad(c,hi0,hi1,curl+d0*s*4,curl,_c(WATER,fade*.61),_c(CYAN,fade*.72))
						_stamp(c,8,hi0+Vector2.UP*3*s,Vector2(r*(.25+.09*k),r*.17),angle*.21-.20,fade*.91)
						_stamp(c,9,curl+d0*s*(4+15*p)+Vector2.UP*s*(5+11*k),Vector2(9+7*k,15+12*k)*s,angle*.48,fade)
	# The membrane splits, sending two uneven rolling splashes away from the
	# actual target in visual strata; it does not define another hurt box.
	for j in range(6):
		var k:=_rand(j,53)
		var side:float=(-1 if j%2 else 1)
		var q:=o+Vector2(side*(29+19*k),-10+4*k)*s*(.66+p*.65)+v*r*(.13+.15*k)
		var sz:=Vector2(55+35*k,26+19*k)*s*(.78+.22*sin(PI*p))
		_stamp(c,8,q,sz,side*.24+v.angle()*.18,fade*.85)
	_motes(c,9,o,s,p,32,Vector2(179,111),73,fade)
	_motes(c,10,o+Vector2.UP*12*s,s,p,10,Vector2(144,92),75,fade*.82)
static func _hydro(c:CanvasItem,ph:String,a:Vector2,b:Vector2,s:float,t:float,p:float,v:Vector2)->void:
	if ph=="cast":
		var n:=v.orthogonal()
		for j in range(21):
			var k:=_rand(j,61)
			var f:=fposmod(t*1.05+k,1.0)
			var d:=Vector2.from_angle(j*TAU/21+t*1.8)
			var q:=a+d*Vector2(53,40)*s*(1-f)*(.64+.36*(1-p))
			_stamp(c,9,q,Vector2(8+8*k,10+9*k)*s*(1-f*.53),d.angle()+PI/2,(0.45+0.55*sin(PI*f))*.87)
			_ray(c,q,-d,s*(1+8*(1-f)),s*2,s*(.8+1.4*k),_c(CYAN,.70))
		var r:=s*(10+17*p)
		_disc(c,a,Vector2(r*.38,r),_c(DEEP,.83),v.angle())
		_disc(c,a+v*2*s,Vector2(r*.29,r*.83),_c(WATER,.86),v.angle())
		_disc(c,a+v*3*s,Vector2(r*.14,r*.64),_c(FOAM,.93),v.angle())
		_arc(c,a+n*s*2,Vector2(r*.47,r),-1.1,2.3,_c(CYAN,.95),s*2.2,v.angle())
		return
	if ph in ["flight","clash"]:
		_stream(c,a,b,s,t,1.0)
		return
	if ph=="retract":
		var fade:=1-smoothstep(.01,1,p)
		_stream(c,a,b,s,t,fade,p)
		for j in range(8):
			var f:float=j/7.0
			var q:=a.lerp(b,f)+Vector2.DOWN*s*(6+19*p)*_rand(j,11)
			_stamp(c,9,q,Vector2(8+9*_rand(j,17),12)*s,.24,fade)
		return
	if ph=="recovery":return
	if ph!="hit":return
	_water_crown(c,b,s,p,t,1.0,v)
static func _rest(c:CanvasItem,id:int,b:Vector2,s:float,p:float,t:float)->void:
	# Recovery is enforced by combat. These are quiet initial shed particles
	# only; no spinning icon, progress marker or persistent overlay.
	var fade:=1-smoothstep(0.05,1,p)
	for j in range(6):
		var k:=_rand(j,id)
		var q:=b+Vector2((j-2.5)*(5+4*p),-4-16*p)*s
		if id==338:_stamp(c,3,q,Vector2(11,8)*s,t+j,fade*.54)
		elif id==307:_stamp(c,11,q,Vector2(18,14)*s,.18*sin(j),fade*.22,ASH)
		else:_stamp(c,9,q+Vector2.DOWN*14*s*p*p,Vector2(8,12)*s,0,fade*.64)
static func draw_fx(c:CanvasItem,id:int,phase:String,from:Vector2,to:Vector2,scale_factor:float,age_ticks:int,progress:float,direction:Vector2,history:PackedVector2Array=PackedVector2Array())->void:
	var s:=maxf(.035,scale_factor)*3.0
	var t:=age_ticks/60.0
	var p:=clampf(progress,0,1)
	var v:=direction.normalized()
	if v.is_zero_approx():v=from.direction_to(to)
	if v.is_zero_approx():v=Vector2.RIGHT
	if phase=="recovery":
		_rest(c,id,to,s,p,t);return
	if phase=="miss":
		var idx:int={338:4,307:7,308:9}.get(id,0)
		_stamp(c,idx,to,Vector2(21,12)*s,v.angle(),.56*(1-p))
		return
	match id:
		338:_plant(c,phase,from,to,s,t,p,v,history)
		307:_burn(c,phase,from,to,s,t,p,v)
		308:_hydro(c,phase,from,to,s,t,p,v)

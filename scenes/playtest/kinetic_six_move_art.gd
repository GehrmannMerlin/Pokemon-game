extends RefCounted
## Original compact motif atlas; deterministic render-only particles.
## Every phase is supplied by the actual battle, not an independent hit timer.
const ATLAS:Texture2D=preload("res://assets/effects/kinetic_six/motifs.png")
const DEEP=Color("#28578d")
const BLUE=Color("#468ac0")
const AQUA=Color("#83cbdc")
const FOAM=Color("#eef9ed")
const DARK=Color("#382848")
const INK=Color("#261a3c")
const LILAC=Color("#c7a2f4")
const VIOLET=Color("#815fbb")
const WARM=Color("#ffe0a0")
const IVORY=Color("#fff8de")
const RED=Color("#953b32")
const COPPER=Color("#c8734a")
const ORANGE=Color("#ff9d4b")
const BEIGE=Color("#bba18e")
const PINK=Color("#eea0b5")
const PLUM=Color("#b45980")
const LEAF=Color("#b2cf8e")
const CREAM=Color("#fff0d8")
static func _c(color:Color,a:float)->Color:return Color(color,clampf(a,0,1))
static func _rand(i:int,seedv:int)->float:return fposmod(sin((i*39+seedv*71+3)*1.31)*4717.33,1.0)
static func _stamp(c:CanvasItem,id:int,o:Vector2,z:Vector2,rot:float=0.0,alpha:float=1.0)->void:
	if minf(z.x,z.y)<0.3 or alpha<0.008:return
	c.draw_set_transform(o,rot,Vector2.ONE)
	c.draw_texture_rect_region(ATLAS,Rect2(-z*0.5,z),Rect2((id%4)*96,floori(id/4.0)*96,96,96),_c(Color.WHITE,alpha))
	c.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
static func _quad(c:CanvasItem,a:Vector2,b:Vector2,bb:Vector2,aa:Vector2,ca:Color,cb:Color)->void:
	c.draw_primitive(PackedVector2Array([a,b,bb,aa]),PackedColorArray([ca,cb,cb,ca]),PackedVector2Array())
static func _arc(c:CanvasItem,o:Vector2,r:Vector2,a:float,span:float,col:Color,w:float,rot:float=0)->void:
	if minf(r.x,r.y)<0.5 or col.a<0.01:return
	var pts:=PackedVector2Array()
	var count:=clampi(ceili(maxf(r.x,r.y)*absf(span)/6.0),10,48)
	for j in range(count+1):pts.append(o+(Vector2.from_angle(a+span*j/count)*r).rotated(rot))
	c.draw_polyline(pts,col,maxf(0.65,w),true)
static func _ray(c:CanvasItem,o:Vector2,v:Vector2,back:float,front:float,w:float,col:Color)->void:
	if w<=0.04 or back+front<=0.1 or col.a<0.01:return
	var n:=v.orthogonal()*w
	_quad(c,o-v*back,o+n,o+v*front,o-n,col,col)
static func _disc(c:CanvasItem,o:Vector2,r:Vector2,color:Color,rot:float=0)->void:
	if minf(r.x,r.y)<0.5:return
	var pts:=PackedVector2Array()
	for j in range(32):pts.append(o+(Vector2.from_angle(TAU*j/32)*r).rotated(rot))
	c.draw_colored_polygon(pts,color)
static func _points(a:Vector2,b:Vector2,v:Vector2,hist:PackedVector2Array,s:float,max_length:float)->PackedVector2Array:
	var p:=PackedVector2Array([b])
	var next:=b
	var distance:=0.0
	for j in range(hist.size()-1,-1,-1):
		var d:=next.distance_to(hist[j])
		if d<0.45:continue
		if distance+d>max_length*s:
			p.append(next.lerp(hist[j],(max_length*s-distance)/d))
			break
		p.append(hist[j]);next=hist[j];distance+=d
		if p.size()>=14:break
	if p.size()<2 and a.distance_to(b)>1:
		p.append(b-v*minf(9*s,a.distance_to(b)))
	p.reverse()
	return p
static func _ribbon(c:CanvasItem,path:PackedVector2Array,width:float,col:Color,offset:float=0.0,pct:float=1.0)->void:
	if path.size()<2:return
	var old_n:=Vector2.ZERO
	for j in range(path.size()-1):
		var a:=path[j]
		var b:=path[j+1]
		var dir:=a.direction_to(b)
		if dir.is_zero_approx():continue
		var n:=dir.orthogonal()
		var m:=(n+old_n).normalized() if j!=0 else n
		if m.is_zero_approx():m=n
		old_n=n
		var f:=float(j)/(path.size()-1)
		var g:=float(j+1)/(path.size()-1)
		var w1:=width*(0.07+0.93*pow(f,0.8))*pct
		var w2:=width*(0.07+0.93*pow(g,0.8))*pct
		_quad(c,a+m*(offset*f+w1),b+n*(offset*g+w2),b+n*(offset*g-w2),a+m*(offset*f-w1),_c(col,col.a*f),_c(col,col.a*g))
static func _motes(c:CanvasItem,id:int,o:Vector2,s:float,p:float,count:int,r:Vector2,seedv:int,alpha:float=1.0)->void:
	for j in range(count):
		var k:=_rand(j,seedv)
		var theta:=TAU*(j+0.42*k)/count
		var q:=o+Vector2.from_angle(theta)*r*s*(0.17+p*0.83)*(0.5+0.5*k)+Vector2.DOWN*s*(12*p*p-10*p)
		var size:=s*(7+11*k)*(1-p*0.55)
		_stamp(c,id,q,Vector2(size,size*(0.53+0.32*k)),theta+2.4*p,alpha*(1-smoothstep(0.5,1.0,p)))
static func _shards(c:CanvasItem,o:Vector2,s:float,p:float,seedv:int,n:int,rr:float,a:Color,b:Color,v:Vector2=Vector2.RIGHT,cone:float=TAU)->void:
	for j in range(n):
		var k:=_rand(j,seedv)
		var d:=v.rotated(cone*((j+0.65*k)/n-0.5))
		var q:=o+d*(4+rr*p)*s*(0.55+0.45*k)
		_ray(c,q,d,s*(2+7*k)*(1-p),s*(5+15*k)*(1-p),s*(1+1.9*k)*(1-p),_c(a if j%3 else b,1-smoothstep(0.38,1,p)))
static func _splash(c:CanvasItem,o:Vector2,s:float,p:float,alpha:float,wide:float,seedv:int)->void:
	# Irregular continuous curtain: a cupped ring of real connected segments,
	# not a set of parallel columns. Thick base, curled taper and gravity fall.
	var fade:=alpha*(1-smoothstep(0.65,1,p))
	var r:=s*wide*(0.29+0.71*pow(p,0.63))
	var h:=s*wide*0.61*sin(PI*pow(p,0.68))
	var drop:=s*wide*0.10*p*p
	_disc(c,o,Vector2(r,r*0.31),_c(DEEP,fade*0.48))
	for j in range(3):
		_arc(c,o,Vector2(r*(0.84+0.22*j),r*(0.28+0.071*j)),0.0,TAU,_c(AQUA if j else FOAM,fade*(0.69-0.12*j)),1.7*s)
	# Continuous rear and forward veils: four bowed profiles flare outwards
	# like the opening of a thrown splash; softly varying, curling wet lip.
	var layers:=[0.0,0.34,0.72,1.0]
	for half in [1,0]:
		for layer in range(3):
			var f0:float=layers[layer];var f1:float=layers[layer+1]
			for j in range(26):
				var a:float=PI*(half+j/26.0);var b:float=PI*(half+(j+1)/26.0)
				var k0:=0.71+0.20*sin(3*a+seedv)+0.14*sin(5*a+0.3)+0.09*cos(a*8.0)
				var k1:=0.71+0.20*sin(3*b+seedv)+0.14*sin(5*b+0.3)+0.09*cos(b*8.0)
				var d0:=Vector2(cos(a),sin(a)*0.31)
				var d1:=Vector2(cos(b),sin(b)*0.31)
				var z0:=r*(1.0+0.08*f0+0.37*f0*f0)
				var z1:=r*(1.0+0.08*f1+0.37*f1*f1)
				var lo0:=o+d0*z0+Vector2.UP*(h*k0*f0-drop*f0)
				var lo1:=o+d1*z0+Vector2.UP*(h*k1*f0-drop*f0)
				var hi0:=o+d0*z1+Vector2.UP*(h*k0*f1-drop*f1)
				var hi1:=o+d1*z1+Vector2.UP*(h*k1*f1-drop*f1)
				var colors:=[BLUE,AQUA,AQUA if layer<2 else FOAM]
				var col:Color=colors[layer]
				var op:float=fade*(0.52 if half==0 else 0.57)
				_quad(c,lo0,lo1,hi1,hi0,_c(col,op*(0.9+0.10*k0)),_c(col,op*(0.9+0.10*k1)))
				if layer==2:
					c.draw_line(hi0,hi1,_c(FOAM,fade*(0.58+0.36*k0)),maxf(1,s*(1.1+0.8*k0)),true)
					if j%4==0:
						var f:=_rand(j+half*26,seedv)
						var apex:=hi0+d0*s*(2.4+5*f)+Vector2.UP*h*(0.13+0.29*f)
						_quad(c,hi0-d0*s*1.4,hi1,apex+d0*s*2.4,apex,_c(AQUA,fade*0.53),_c(FOAM,fade*0.63))
						_stamp(c,0,hi0+Vector2.UP*s*2,Vector2(r*(0.28+0.06*f),maxf(4*s,r*0.21)),a*0.34-0.23,fade*0.82)
						_stamp(c,2,apex+d0*s*(4+12*p)-Vector2.DOWN*s*(3+5*f),Vector2(5+6*f,9+6*f)*s,a*0.4,fade*0.88)

	_motes(c,2,o,s,p,20,Vector2(wide*1.33,wide*0.76),seedv,fade)
static func _water(c:CanvasItem,ph:String,a:Vector2,b:Vector2,s:float,t:float,p:float,v:Vector2,hist:PackedVector2Array)->void:
	var n:=v.orthogonal()
	if ph=="cast":
		var radius:=(11+20*p)*s
		_disc(c,a+Vector2.DOWN*9*s,Vector2(radius,radius*0.37),_c(DEEP,0.44))
		_arc(c,a+Vector2.DOWN*10*s,Vector2(radius,radius*0.37),0,TAU,_c(AQUA,0.87),2*s)
		_stamp(c,0,a-v*9*s+Vector2.DOWN*3*s,Vector2(42,23)*s,v.angle()+0.30,0.88)
		_stamp(c,0,a+v*7*s+Vector2.DOWN*4*s,Vector2(34,19)*s,v.angle()-0.1,0.79)
		return
	if ph=="dash":
		var path:=_points(a,b,v,hist,s,99)
		_ribbon(c,path,21*s,_c(DEEP,0.86))
		_ribbon(c,path,13*s,_c(BLUE,0.88))
		_ribbon(c,path,5*s,_c(AQUA,0.71),10*s)
		_ribbon(c,path,5*s,_c(AQUA,0.71),-10*s)
		_ribbon(c,path,1.7*s,_c(FOAM,0.91),13*s)
		_ribbon(c,path,1.7*s,_c(FOAM,0.91),-13*s)
		for j in range(path.size()):
			var f:=float(j)/maxi(1,path.size()-1)
			if j%2==0:
				for side in [-1,1]:
					_stamp(c,0,path[j]+n*side*(8+7*f)*s,Vector2(21+12*f,13+5*f)*s,v.angle()+side*0.3+0.11*sin(t*12+j),0.55+0.39*f)
			if j%3==0:_stamp(c,2,path[j]-n*10*s,Vector2(8,11)*s,t*3+j,0.56*f)
		# The large, asymmetrical forward curling mantle surrounds the live actor.
		# Transparent underside and two curling flanks keep its original frame legible.
		_stamp(c,1,b-v*6*s+n*10*s,Vector2(43,47)*s,v.angle()+0.32,0.82)
		_stamp(c,1,b-v*8*s-n*10*s,Vector2(44,42)*s,v.angle()-0.38,0.75)
		_stamp(c,0,b+v*14*s+Vector2.UP*5*s,Vector2(48,26)*s,v.angle()-0.22,0.96)
		return
	if ph=="hit":
		_splash(c,b,s,p,1.0,58,44)
		return
	if ph=="recoil":
		var fade:=1-smoothstep(0.3,1,p)
		_stamp(c,0,b-v*(7+12*p)*s,Vector2(44,23)*s,v.angle()+PI,fade)
		_motes(c,2,b,s,p,8,Vector2(36,19),51,fade)
		return
static func _shadow(c:CanvasItem,ph:String,a:Vector2,b:Vector2,s:float,t:float,p:float,v:Vector2,hist:PackedVector2Array)->void:
	if ph=="cast":
		var o:=a
		_disc(c,o,Vector2(11+14*p,6+8*p)*s,_c(INK,0.75))
		_arc(c,o,Vector2(12+15*p,6+8*p)*s,0.2,4.9,_c(VIOLET,0.65),2*s)
		return
	if ph in ["flight","retract"]:
		var fade:=1-p if ph=="retract" else 1.0
		var path:=hist
		if path.size()<2:
			path=PackedVector2Array()
			for j in range(23):
				var f:=j/22.0
				# The visible shadow never turns into a straight purple ray or orb.
				var q:=a.lerp(b,f)+v.orthogonal()*s*13*sin(f*PI)
				path.append(q)
		var back:=PackedVector2Array()
		for j in range(path.size()):back.append(path[path.size()-1-j])
		# Organic, ground-hugging wedge: taper towards the extending branch.
		_ribbon(c,back,10*s,_c(INK,0.82*fade))
		_ribbon(c,back,6*s,_c(DARK,0.87*fade),-2*s)
		_ribbon(c,back,1.2*s,_c(VIOLET,0.69*fade),-4*s)
		for j in range(0,path.size(),3):
			var f:=float(j)/maxi(path.size()-1,1)
			var q:=path[j]+v.orthogonal()*s*4*sin(j*2.1+t*3)
			_stamp(c,4,q,Vector2(17,12)*s*(1.0-0.34*f),v.angle(),0.38*fade)
		_disc(c,b,Vector2(8,4.2)*s,_c(INK,0.81*fade))
		return
	if ph!="hit":return
	var fade:=1-smoothstep(0.34,1,p)
	_disc(c,b+Vector2.DOWN*8*s,Vector2(27+6*p,9+5*p)*s,_c(INK,0.72*fade))
	for j in range(6):
		var angle:=j*TAU/6
		var q:=b+Vector2.from_angle(angle)*s*(13+22*p)-Vector2.UP*s*9*p
		_stamp(c,4,q,Vector2(24,19)*s,angle+0.6*p,0.58*fade)
	_stamp(c,3,b+Vector2.UP*6*s,Vector2(70,67)*s*(0.74+0.25*sin(PI*p)),v.angle()-0.22+0.30*p,fade)
	_shards(c,b,s,p,17,9,43,LILAC,VIOLET,v,TAU*0.82)
static func _fake(c:CanvasItem,ph:String,a:Vector2,b:Vector2,s:float,t:float,p:float,v:Vector2)->void:
	if ph=="cast" or ph in ["warp_out","warp_in"]:
		var q:=b if ph=="warp_in" else a
		var fade:=1-smoothstep(0.42,1,p) if ph!="cast" else 0.83
		var radius:=s*(7+15*p) if ph=="warp_in" else s*(19-12*p)
		_arc(c,q+Vector2.DOWN*6*s,Vector2(radius,radius*0.38),0,4.9,_c(WARM,0.81*fade),1.8*s)
		for j in range(9):
			var k:=_rand(j,90)
			var dir:=Vector2.from_angle(TAU*j/9)
			var pt:=q+dir*(11+15*p)*s*(0.54+k*0.46)
			_ray(c,pt,dir,(4+7*k)*(1-p)*s,s*3,0.8*s,_c(IVORY,fade))
		# Short white glint at each local endpoint, unlike the long silver speed burst.
		_stamp(c,10,q,Vector2(23,15)*s,0.0,0.76*fade)
		return
	if ph!="hit":return
	var fade:=1-smoothstep(0.45,1.0,p)
	var n:=v.orthogonal()
	var gap:=(5+15*(1-p))*s
	for side in [-1,1]:
		var pt:Vector2=b+n*side*gap-v*1.5*s
		# Open hands meet inward exactly at target center; one collision.
		_stamp(c,5,pt,Vector2(41,46)*s,n.angle()-PI/2+PI*float(side==-1),0.82*fade)
		_arc(c,pt,Vector2(18+17*p,8+5*p)*s,1.2+PI*float(side==1),2.5,_c(WARM,0.71*fade),2.3*s,n.angle())
	_stamp(c,10,b,Vector2(54,48)*s*(1-p*0.7),v.angle(),fade)
	_shards(c,b,s,p,122,15,61,IVORY,WARM,v)
	var radius:=s*(10+35*p)
	_arc(c,b,Vector2(radius*0.73,radius),0.25,4.8,_c(WARM,0.58*fade),1.7*s,v.angle())
static func _fire(c:CanvasItem,ph:String,a:Vector2,b:Vector2,s:float,t:float,p:float,v:Vector2)->void:
	var n:=v.orthogonal()
	if ph=="cast":
		var center:=a+v*10*s
		var r:=s*(15+19*p)
		_disc(c,center,Vector2(r*0.7,r),_c(RED,0.37+0.17*p),v.angle())
		for j in range(3):
			_arc(c,center,Vector2(r*(0.8-0.14*j),r*(1-0.14*j)),0.1+j*1.9+t*3,2.9,_c(ORANGE if j%2 else RED,0.83),2.5*s,v.angle())
		for j in range(7):
			var d:=Vector2.from_angle(TAU*j/7+t*4)
			var q:=center+d*r*(0.9-0.45*p)
			_stamp(c,7,q,Vector2(13+5*p,19)*s,d.angle()-0.7,0.9)
		_stamp(c,6,center,Vector2(29+16*p,37+10*p)*s,v.angle(),0.77)
		return
	if ph in ["flight","clash"]:
		var reach:=minf(72*s,a.distance_to(b)) if ph=="flight" else 64*s
		reach=maxf(reach,12*s)
		# Compressed convex flame front: white-hot copper at the head, turbulent
		# torn tongues trail briefly behind. Never a continuously-connected beam.
		var pts:=PackedVector2Array()
		var inner:=PackedVector2Array()
		for j in range(18):
			var f:=j/17.0
			var theta:=lerpf(-1.19,1.19,f)
			var d:=v.rotated(theta)
			var wav:=sin(f*TAU*4+t*21)
			pts.append(b-v*9*s+d*(23+3*wav)*s)
			inner.append(b-v*14*s+d*(16+wav*2)*s)
			if j>0:_quad(c,pts[j-1],pts[j],inner[j],inner[j-1],_c(COPPER,0.85),_c(ORANGE,0.92))
		for j in range(7):
			var k:=_rand(j,67)
			var f:=fposmod(t*2.6+k,1.0)
			var offset:=(j-3)*5.2*s*(1.0-0.61*f)
			var q:=b-v*(12+reach/s*f)*s+n*offset
			_stamp(c,6,q,Vector2(33+19*(1-f),25+11*k)*s*(1-f*0.6),v.angle()-0.57+0.32*sin(t*11+j),0.92-f*0.43)
		_disc(c,b+v*3*s,Vector2(14.2,17)*s,_c(ORANGE,0.91),v.angle())
		_stamp(c,6,b+v*7*s,Vector2(38,48)*s,v.angle()-0.35)
		_disc(c,b+v*6*s,Vector2(8.3,10.7)*s,_c(IVORY,0.90),v.angle())
		for j in range(14):
			var k:=_rand(j,66)
			var f:=fposmod(t*3.6+k,1.0)
			var q:=b-v*(10+f*reach/s)*s+n*(j-6.5)*3.3*s*(0.56+f*0.35)
			_stamp(c,7,q,Vector2(8+6*k,6+5*k)*s,v.angle()+0.7*sin(j),0.82*(1-f))
		return
	if ph=="debuff":
		var fade:=1-smoothstep(0.35,1,p)
		for j in range(5):
			var k:=_rand(j,17)
			var q:=b+Vector2((j-2)*(7+2*p),-9-21*p-7*k)*s
			_disc(c,q,Vector2(4+7*p,6+6*p)*s,_c(BEIGE,fade*0.28))
			_stamp(c,4,q,Vector2(14+9*p,20+8*p)*s,0.2*sin(j+p*4),fade*0.26)
		return
	if ph!="hit":return
	var fade:=1-smoothstep(0.45,1,p)
	var rr:=s*(18+45*p)
	_disc(c,b+Vector2.DOWN*12*s,Vector2(rr,rr*0.34),_c(RED,fade*0.38))
	for j in range(2):
		_arc(c,b+Vector2.DOWN*12*s,Vector2(rr*(1+0.15*j),rr*(0.32+0.08*j)),0.04+j*PI,5.0,_c(COPPER if j else ORANGE,fade*0.62),2*s)
	for j in range(9):
		var theta:=PI*(j+0.25)/9
		var k:=_rand(j,104)
		var height:=s*(32+43*k)*(0.45+0.55*sin(PI*pow(p,0.58)))
		var q:=b+Vector2(cos(theta)*rr*0.91,-sin(theta)*rr*0.31-height*0.35)
		_stamp(c,6,q,Vector2(height*0.82,height*1.30),-0.26+0.55*cos(theta),fade*(0.86+0.13*k))
	_stamp(c,10,b,Vector2(63,54)*s*(1-p*0.8),v.angle(),fade*0.93)
	_motes(c,7,b,s,p,23,Vector2(88,70),316,fade)
	for j in range(6):
		var q:=b+Vector2((j-2.5)*(8+6*p),-24-16*p)*s
		_disc(c,q,Vector2(7+9*p,5+7*p)*s,_c(BEIGE,0.19*(1-p)))
static func _petal_spiral(c:CanvasItem,o:Vector2,s:float,t:float,p:float,stage:int,opacity:float)->void:
	var side:=1.0 if stage%2==1 else -1.0
	# Three continuous translucent silk sheets of a changing, broad tornado.
	# Lower turns tighter, inflorescence wider at top.
	for layer in range(3):
		var r:=(16+9*layer+13*p)*s
		var rise:=s*(5+layer*13+5*p)
		var twist:=t*10*side+layer*1.7+stage*0.8
		var pts:=PackedVector2Array()
		var off:=PackedVector2Array()
		for j in range(26):
			var f:=j/25.0
			var theta:=twist+f*4.05
			var e:=Vector2.from_angle(theta)*Vector2(1,0.39)
			pts.append(o+e*r-Vector2.DOWN*(f*2*s)+Vector2.UP*rise)
			off.append(pts[j]+Vector2.UP*s*(1.4+4.1*sin(PI*f)))
			if j>0:_quad(c,pts[j-1],pts[j],off[j],off[j-1],_c(PINK,opacity*0.31),_c(CREAM,opacity*0.49))
		_arc(c,o+Vector2.UP*rise,Vector2(r,r*0.39),twist,2.7,_c(PINK if layer%2 else CREAM,opacity*0.62),s*1.65)
	for j in range(36):
		var k:=_rand(j,82+stage)
		var h:=fposmod(float(j)/36+t*0.17,1.0)
		var theta:=side*(TAU*h*2.7+t*8.7)+stage*0.5
		var radius:=s*(13+23*h+14*p)*(0.84+0.29*k)
		var q:=o+Vector2(cos(theta)*radius,sin(theta)*radius*0.42-h*48*s)
		var size:=s*(9+15*k)*(0.78+0.24*sin(t*6+j))
		var alpha:=opacity*(0.56+0.41*k)*(0.65+0.35*absf(sin(theta)))
		_stamp(c,9 if j%6==0 else 8,q,Vector2(size,size*(0.61+0.25*absf(sin(theta*2)))),theta+side*0.9+h*2.4,alpha)
static func _petal(c:CanvasItem,ph:String,a:Vector2,b:Vector2,s:float,t:float,p:float,v:Vector2,hist:PackedVector2Array)->void:
	if ph=="cast":
		_petal_spiral(c,a,s*0.6,t,p,1,0.52+0.40*p);return
	if ph=="dash":
		var path:=_points(a,b,v,hist,s,74)
		_ribbon(c,path,4.2*s,_c(PINK,0.47),6.5*s)
		_ribbon(c,path,3.2*s,_c(CREAM,0.50),-6.5*s)
		for j in range(path.size()):
			if j%2==0:
				var q:=path[j]+v.orthogonal()*s*8*sin(j*1.5+t*3)
				_stamp(c,8,q,Vector2(13,10)*s,t*4+j,0.67)
		_petal_spiral(c,b,s*0.83,t,p,1+floori(t*4)%3,0.88);return
	if ph=="confusion":
		# Real confusion event only, an ephemeral small pinwheel of petals,
		# not a progress bar, loading spinner or looping status icon.
		var fade:=1-smoothstep(0.4,1,p)
		for j in range(5):
			var theta:=j*TAU/5+1.6*p
			var q:=b+Vector2.from_angle(theta)*Vector2(22+9*p,9+4*p)*s+Vector2.UP*30*s
			_stamp(c,8 if j%2==0 else 9,q,Vector2(13,10)*s,theta,fade)
		return
	if ph not in ["hit","hit_1","hit_2","hit_3","final"]:return
	var stage:=int(ph.substr(4)) if ph.begins_with("hit_") else 3
	var strong:=ph=="hit_3" or ph=="final"
	var fade:=1-smoothstep(0.4,1,p)
	var z:=s*(1.16 if strong else 0.92)
	_petal_spiral(c,b,z,t,p,stage,fade)
	_stamp(c,10,b,Vector2(36,31)*s*(1-p),v.angle(),fade*0.59)
	_motes(c,8,b,z,p,17 if strong else 11,Vector2(67,42),83+stage,fade)
	_motes(c,9,b,z,p,5,Vector2(62,32),182,fade*0.79)
static func _counter(c:CanvasItem,ph:String,a:Vector2,b:Vector2,s:float,t:float,p:float,v:Vector2,hist:PackedVector2Array)->void:
	var n:=v.orthogonal()
	if ph=="mark":
		var fade:=1-smoothstep(0.22,1,p)
		_stamp(c,11,b,Vector2(35,36)*s*(0.72+0.28*p),0.15,fade*0.84)
		_arc(c,b,Vector2(16+11*p,12+7*p)*s,0.1,3.12,_c(COPPER,0.74*fade),2.2*s,-0.21)
		return
	if ph=="cast":
		# Transfer along the actual stored hit direction ONLY during invocation:
		# local particles converge on the current caster from the enemy-facing side.
		var dir:=a.direction_to(b)
		if dir.is_zero_approx():dir=v
		var radius:=(28-17*p)*s
		_disc(c,b,Vector2(radius,radius*0.74),_c(RED,0.31))
		for j in range(11):
			var f:=fposmod(t*2.1+_rand(j,110),1.0)
			var d:=dir.rotated((j-5)*0.19)
			var q:=b-d*s*(6+31*(1-f)) + d.orthogonal()*s*4*sin(t*6+j)
			_ray(c,q,d,(4+9*(1-f))*s,s*3,s*1.4,_c(ORANGE if j%3 else IVORY,0.82*f))
		_stamp(c,11,b,Vector2(31+14*p,31+14*p)*s,0.34*p,0.88)
		return
	if ph=="dash":
		var path:=_points(a,b,v,hist,s,90)
		_ribbon(c,path,11*s,_c(RED,0.73))
		_ribbon(c,path,5*s,_c(COPPER,0.88),8*s)
		_ribbon(c,path,2.1*s,_c(WARM,0.91),-7.0*s)
		for j in range(4):
			_ray(c,b-v*s*(9+j*6)+n*s*((j%2)*2-1)*(8+3*j),v,s*(13+j*3),s*3,s*(2.3-j*0.3),_c(ORANGE if j%2 else WARM,0.84))
		_stamp(c,11,b+v*9*s,Vector2(36,42)*s,v.angle(),0.77)
		return
	if ph!="hit":return
	var fade:=1-smoothstep(0.42,1,p)
	_stamp(c,10,b,Vector2(79,77)*s*(1-p*0.68),v.angle()-0.17,fade)
	# Two outward-moving pressure fronts ONLY, both part of the same 2x receipt.
	for j in range(2):
		var r:=s*(12+(55+j*16)*p)
		_arc(c,b+v*s*3*p,Vector2(r*0.65,r),0,TAU,_c(RED,fade*0.77),s*(5.6-j*1.1),v.angle())
		_arc(c,b+v*s*3*p,Vector2(r*0.65,r),0,TAU,_c(ORANGE if j==1 else IVORY,fade*0.88),s*(2.8-j*0.7),v.angle())
	_shards(c,b,s,p,75,19,78,WARM,COPPER,v)
static func draw_fx(c:CanvasItem,id:int,phase:String,from:Vector2,to:Vector2,scale_factor:float,age_ticks:int,progress:float,direction:Vector2,history:PackedVector2Array=PackedVector2Array())->void:
	var s:=maxf(0.035,scale_factor)*3.0
	var t:=age_ticks/60.0
	var p:=clampf(progress,0.0,1.0)
	var v:=direction.normalized()
	if v.is_zero_approx():v=from.direction_to(to)
	if v.is_zero_approx():v=Vector2.RIGHT
	if phase=="miss":
		var idx:int={834:2,425:4,252:5,315:7,80:8,68:11}.get(id,0)
		_stamp(c,idx,to,Vector2(19,13)*s,v.angle(),0.55*(1-p))
		if id==425:_arc(c,to,Vector2(8,3.5)*s*(1-0.5*p),0.2,4.8,_c(VIOLET,0.65*(1-p)),1.45*s)
		return
	match id:
		834:_water(c,phase,from,to,s,t,p,v,history)
		425:_shadow(c,phase,from,to,s,t,p,v,history)
		252:_fake(c,phase,from,to,s,t,p,v)
		315:_fire(c,phase,from,to,s,t,p,v)
		80:_petal(c,phase,from,to,s,t,p,v,history)
		68:_counter(c,phase,from,to,s,t,p,v,history)

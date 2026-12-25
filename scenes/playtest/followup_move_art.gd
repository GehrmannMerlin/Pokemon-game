extends RefCounted
## Original 96px motifs animated from projected battlefield positions. No RNG,
## hurtboxes, healing, node spawns or independent timers in this renderer.
const ATLAS:Texture2D=preload("res://assets/effects/followup_moves/motifs.png")
const GRASS=Color("#648d54")
const LEAF=Color("#bcda7e")
const GOLD=Color("#f6d37f")
const BARK=Color("#674938")
const HONEY=Color("#b69361")
const HOT=Color("#ff9242")
const RED=Color("#ca4f3d")
const SEA=Color("#59c6c7")
const FOAM=Color("#daf4e9")
const DEEP=Color("#304f78")
const OOZE=Color("#b171c5")
static func _C(c:Color,a:float)->Color:return Color(c,clampf(a,0.0,1.0))
static func _n(i:int,salt:int)->float:return fposmod(sin((i*32+salt*11+7)*1.03)*4279.421,1.0)
static func _stamp(c:CanvasItem,idx:int,o:Vector2,sz:Vector2,rot:float=0.0,tint:Color=Color.WHITE)->void:
	if absf(sz.x)<0.4 or absf(sz.y)<0.4 or tint.a<0.012:return
	c.draw_set_transform(o,rot,Vector2(signf(sz.x),signf(sz.y)))
	var z:=sz.abs()
	c.draw_texture_rect_region(ATLAS,Rect2(-z*0.5,z),Rect2(96*(idx%4),96*floori(idx/4.0),96,96),tint)
	c.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
static func _arc(c:CanvasItem,o:Vector2,r:Vector2,a:float,span:float,color:Color,w:float,rot:float=0.0)->void:
	if color.a<0.012 or minf(r.x,r.y)<0.5:return
	var count:=clampi(ceili(absf(span)*maxf(r.x,r.y)/7),6,48)
	var pts:=PackedVector2Array()
	for j in range(count+1):pts.append(o+(Vector2.from_angle(a+span*j/count)*r).rotated(rot))
	c.draw_polyline(pts,color,maxf(0.75,w),true)
## Directly emit a fixed pair of triangles: at grazing camera angles projected
## shell faces can fold, which should not depend on polygon ear clipping.
static func _quad(c:CanvasItem,points:PackedVector2Array,color:Color)->void:
	c.draw_primitive(points,PackedColorArray([color,color,color,color]),PackedVector2Array())
static func _path(c:CanvasItem,pts:PackedVector2Array,widths:PackedFloat32Array,col:Color)->void:
	if col.a<0.013 or pts.size()<2:return
	var na:=Vector2.DOWN
	var prev:=pts[0]
	for k in range(1,pts.size()):
		var q:=pts[k]
		var d:=q-prev
		if d.length_squared()>0.0001:
			var nb:=d.normalized().orthogonal()
			if k==1:na=nb
			var m:=(na+nb).normalized()
			if m.length_squared()<0.01:m=nb
			_quad(c,PackedVector2Array([prev+m*widths[k-1],q+nb*widths[k],q-nb*widths[k],prev-m*widths[k-1]]),col)
			na=nb
		prev=q
static func _dust(c:CanvasItem,o:Vector2,s:float,p:float,span:float,color:Color,alpha:float,seed_:int)->void:
	for i in range(7):
		var a:=TAU*i/7+_n(i,seed_)*0.5
		var k:=_n(i,seed_+1)
		var at:=o+Vector2(cos(a)*span*(0.3+p)*s,sin(a)*s*span*(0.1+p*0.22)-p*s*7)
		var r:=s*(3+6*k)*(1+p*0.4)
		var pts:=PackedVector2Array()
		for j in range(8):
			pts.append(at+Vector2.from_angle(j*TAU/8)*Vector2(r,r*0.59)*(0.79+0.21*_n(j,i)))
		c.draw_colored_polygon(pts,_C(color,alpha*(1-0.4*p)*(0.45+0.3*k)))
static func _motes(c:CanvasItem,idx:int,o:Vector2,s:float,p:float,count:int,reach:float,seed_:int,tint:Color=Color.WHITE)->void:
	var fade:=1.0-smoothstep(0.58,1.0,p)
	for i in range(count):
		var k:=_n(i,seed_)
		var rv:=Vector2.from_angle(TAU*(i+0.58*k)/count)*Vector2(1,0.73)
		var q:=o+rv*s*(0.4+0.6*_n(i,seed_+7))*reach*(0.16+p*0.84)+Vector2.DOWN*s*(22*p*p-18*p)
		_stamp(c,idx,q,Vector2(8+14*k,8+12*k)*s*(1-0.3*p),k*4+p*(2+3*k),_C(tint,fade*tint.a))
static func _shards(c:CanvasItem,o:Vector2,s:float,p:float,count:int,reach:float,seed_:int,bright:Color,low:Color)->void:
	for i in range(count):
		var k:=_n(i,seed_)
		var v:=Vector2.from_angle(TAU*(i+0.5*k)/count)
		var n:=v.orthogonal()
		var q:=o+v*s*reach*(0.08+p*0.72)*(0.4+0.6*k)
		var len_:=s*reach*(0.17+0.29*k)*(1.0-p)
		var w:=s*(1.3+2.3*k)*(1.0-p)
		if minf(w,len_)<0.04:continue
		c.draw_colored_polygon(PackedVector2Array([q-v*len_*0.32,q+n*w,q+v*len_,q-n*w]),_C(bright if i%3 else low,1-p))
static func _oval_pt(o:Vector2,rx:float,ry:float,a:float)->Vector2:return o+Vector2(cos(a)*rx,sin(a)*ry)
static func _trail(c:CanvasItem,old:Vector2,head:Vector2,v:Vector2,s:float,t:float,hist:PackedVector2Array,wood:bool)->void:
	var path:=hist.duplicate()
	if path.size()>18:path=path.slice(path.size()-18)
	if path.size()<2:path=PackedVector2Array([head-v*minf(68*s,old.distance_to(head)),head])
	elif path[-1].distance_squared_to(head)>0.15:path.append(head)
	if path[0].distance_squared_to(path[-1])<0.1:return
	var widths:=PackedFloat32Array()
	for j in range(path.size()):widths.append((0.18+float(j)/maxi(path.size()-1,1))*s*(6.7 if wood else 2.4))
	_path(c,path,widths,_C(BARK if wood else GRASS,0.66))
	var stride:=maxi(1,ceili(path.size()/6.0))
	for j in range(0,path.size(),stride):
		var k:=float(j)/maxi(1,path.size()-1)
		var q:=path[j]+Vector2.UP*(2+sin(t*6+j)*5)*s
		_stamp(c,7 if wood and j%2==0 else 0,q,Vector2(9+8*k,9+8*k)*s,t*2+j*2.1,_C(Color.WHITE,0.38+0.52*k))
		if wood and j%(2*stride)==0:_dust(c,q+Vector2.DOWN*11*s,s*0.5,1-k,8,BARK,0.65,52+j)

## A tapered cubic pair with growth/withdrawal. These are never ropes tying
## the fighters together. Taper and folded leaves distinguish them from beams.
static func _whip(c:CanvasItem,phase:String,a:Vector2,b:Vector2,s:float,t:float,p:float,v:Vector2,hist:PackedVector2Array)->void:
	var n:=v.orthogonal()
	if phase=="dash":
		_trail(c,a,b,v,s,t,hist,false)
		for j in range(2):
			_arc(c,b,Vector2(20+6*j,8)*s,2.3+PI*j,2.0,_C(GRASS,0.73),2.8*s,v.angle()-0.18)
		return
	if phase=="cast":
		for j in range(2):
			var side:=j*2-1
			var q:=a+n*side*(10+5*p)*s
			_arc(c,q,Vector2(9+5*p,5+4*p)*s,2.7+t*4+side,4.2,GRASS,2.4*s,v.angle()+side*0.32)
			_stamp(c,0,q+n*side*7*s,Vector2(17,13)*s,-0.58*side)
		return
	if phase!="hit":return
	var reach:=clampf(a.distance_to(b)/s,14.0,133.0)*s
	var start:=b-v*reach
	var env:=smoothstep(0,0.14,p)*(1-smoothstep(0.50,1,p))
	# The first receipt frame catches an already extending lash.
	env=maxf(env,maxf(0,0.65-2.4*p))
	for j in range(2):
		var side:float=j*2-1
		var pts:=PackedVector2Array();var ws:=PackedFloat32Array()
		var edge:=PackedVector2Array();var ew:=PackedFloat32Array()
		var from:=start+n*side*8*s
		var end:=b+n*side*5*s+v*6*s
		for k in range(24):
			var u:=env*k/23.0
			var wig:=sin(u*TAU-0.25*side+0.52*t)*sin(PI*u)*14+sin(PI*u)*(8+5*j)
			var q:=from.lerp(end,u)+n*side*s*wig
			var w:=s*(0.27+4.15*pow(1-k/23.0,0.78))
			pts.append(q);ws.append(w)
			edge.append(q+n*(side*0.38)*w);ew.append(w*0.26)
		_path(c,pts,ws,Color("#375e43") if j==0 else Color("#538550"))
		_path(c,edge,ew,Color("#a6cb75"))
		for k in [5,11,16]:
			var angle:float=(pts[k+1]-pts[k]).angle()+side*(0.43+0.08*j)
			_stamp(c,0,pts[k],Vector2(16-k*0.32,12-k*0.14)*s,angle)
	_arc(c,b,Vector2(16+22*p,9+10*p)*s,0.3+4*p,3.1,_C(GOLD,1-p),2.5*s,v.angle()+0.54)
	_shards(c,b,s,p,8,45,21,LEAF,GOLD);_motes(c,0,b,s,p,7,49,19)

static func _giga(c:CanvasItem,phase:String,a:Vector2,b:Vector2,s:float,t:float,p:float,v:Vector2)->void:
	var n:=v.orthogonal()
	if phase=="cast":
		for j in range(5):
			var k:=j*TAU/5+t*1.8
			var q:=a+Vector2.from_angle(k)*Vector2(24-9*p,12-4*p)*s
			_stamp(c,0,q,Vector2(15,12)*s,k+0.45,_C(Color.WHITE,0.65+p*0.3))
		_arc(c,a,Vector2(14+3*p,7)*s,0.5+t,4.9,_C(GOLD,0.8),1.7*s)
		return
	if phase=="hit":
		var r:float=(37*(1-p)+4)*s
		for j in range(2):_arc(c,b,Vector2(r*(1-0.12*j),r*0.73)*1.0,-p*2+j*PI,PI*1.62,_C(LEAF if j==0 else GOLD,1-p),s*(3-j))
		for j in range(7):
			var dir:=Vector2.from_angle(TAU*j/7+0.37)
			var q:=b+dir*r
			_stamp(c,6,q,Vector2(9,17)*s*(1.0-0.6*p),dir.angle()-PI/2,_C(LEAF,1-p))
		return
	if not phase in ["flight","clash"]:return
	var length_:float=minf(83*s,maxf(19*s,a.distance_to(b)))
	var spine:=PackedVector2Array();var ws:=PackedFloat32Array()
	for k in range(18):
		var u:=k/17.0
		var q:=b-v*length_*(1-u)+n*sin(u*TAU+t*6)*s*2.4*sin(u*PI)
		spine.append(q);ws.append((0.35+2.3*sin(u*PI))*s)
	_path(c,spine,ws,GRASS)
	c.draw_polyline(spine,GOLD,maxf(0.95,s*1.0),true)
	for j in range(5):
		var at:=spine[4+j*2]
		var spread:=s*(16+8*sin((j+1)*PI/6))
		for side in [-1.0,1.0]:
			var leaf_tip:Vector2=at-v*spread+n*side*spread*(0.47+j*0.03)
			var branch:=PackedVector2Array([at,at.lerp(leaf_tip,0.54)+n*side*2*s,leaf_tip])
			_path(c,branch,PackedFloat32Array([1.8*s,1.2*s,0.25*s]),_C(LEAF,0.91))
	_stamp(c,6,b-v*5*s,Vector2(15,28)*s,v.angle()+PI/2)
	_motes(c,0,b-v*length_*0.55,s*0.64,0.28+0.11*sin(t*6),4,17,28)

## This is the sole energy-return painter, shared by confirmed Giga Drain
## healing and the 10 s Leech Seed clock. Positive HP and Liquid Ooze use
## identical trajectories. Do not call for a full/Heal Block/zero-damage receipt.
static func draw_return(c:CanvasItem,victim:Vector2,receiver:Vector2,scale_factor:float,age_ticks:int,progress:float,ooze:bool=false)->void:
	var s:=maxf(0.035,scale_factor)*3.0
	var p:=clampf(progress,0,1)
	var dist:=victim.distance_to(receiver)
	var axis:=victim.direction_to(receiver)
	if axis.is_zero_approx():axis=Vector2.RIGHT
	var n:=axis.orthogonal()
	var leaf:=OOZE if ooze else LEAF
	var sun:=Color("#d6a0d1") if ooze else GOLD
	var dark:=Color("#452f54") if ooze else Color("#689950")
	var arc:=minf(47*s,dist*0.27)
	for j in range(3):
		var head:=clampf(p*1.30-j*0.10,0,1)
		if head<=0 or head>=1:continue
		var trail:=PackedVector2Array();var ws:=PackedFloat32Array()
		for k in range(12):
			var u:=maxf(0,head-0.42*(1.0-k/11.0))
			var bend:=sin(PI*u)*(j-1)*arc+sin(u*TAU+j*2.1)*sin(PI*u)*arc*0.22
			trail.append(victim.lerp(receiver,u)+n*bend+Vector2.UP*arc*sin(PI*u)*0.35)
			ws.append(s*(0.32+3.1*pow(k/11.0,0.83)))
		_path(c,trail,ws,dark);c.draw_polyline(trail,_C(sun,0.96),maxf(1.2,1.35*s),true)
		for qidx in [6,9]:
			var dotp:=trail[qidx]
			c.draw_circle(dotp,(1.2+0.09*qidx)*s,_C(sun,0.77),true,-1,true)
		var h:=trail[-1];var dir:Vector2=(h-trail[-2]).normalized()
		c.draw_circle(h,5.3*s,_C(leaf,0.18),true,-1,true)
		_stamp(c,6,h,Vector2(10,17)*s,dir.angle()+PI/2,_C(Color("#ba86d1") if ooze else Color.WHITE,1))
		c.draw_circle(h,s*2.3,_C(sun,1),true,-1,true)
	if p<0.24:_arc(c,victim,Vector2(21-37*p,13-24*p)*s,0,TAU,_C(leaf,(1-p/0.24)*0.78),2*s)
	if 0.20<p and p<0.96:
		var r:=s*(8+4*sin(age_ticks*0.23))
		_arc(c,receiver,Vector2(r,r*0.52),age_ticks*0.07,PI*1.6,_C(sun,0.62*sin(p*PI)),1.6*s)
	if p>0.70:
		var k:=(p-0.70)/0.30
		_arc(c,receiver,Vector2(13+13*k,7+7*k)*s,0,TAU,_C(leaf,1-k),2.3*s)
		for j in range(3):
			var q:=receiver+Vector2((j-1)*9,-4-15*k)*s
			_stamp(c,6,q,Vector2(5,10)*s*(1-0.5*k),0,_C(sun,1-k))

static func _seed(c:CanvasItem,phase:String,a:Vector2,b:Vector2,s:float,t:float,p:float,v:Vector2)->void:
	match phase:
		"cast":
			var q:=a+v*s*(6+6*p)
			_stamp(c,1,q,Vector2(17,20)*s,0.35+t*1.7);_arc(c,q,Vector2(10,6)*s,t*4,4.2,_C(LEAF,0.7),1.3*s)
		"flight","clash":
			var arch:=sin(p*PI)*21*s if phase=="flight" else 0.0
			var q:=b+Vector2.UP*arch
			var n:=v.orthogonal()
			for j in range(4):
				var u:=float(j+1)/5
				var ctr:=q-v*(5+21*u)*s+n*sin(u*PI+t*8)*3*s
				_stamp(c,0,ctr,Vector2(9-5*u,9-5*u)*s,t*3+j,_C(LEAF,0.8-u*0.55))
			_stamp(c,1,q,Vector2(28,30)*s,v.angle()+t*8)
		"hit","plant":
			var spr:=smoothstep(0,0.55,p)
			_stamp(c,1,b-Vector2.UP*2*s,Vector2(16,10)*s,0,_C(Color.WHITE,1-p))
			_motes(c,7,b,s*0.64,p,6,25,31)
			_arc(c,b,Vector2(8+14*p,3+5*p)*s,0,TAU,_C(HONEY,0.75*(1-p)),1.5*s)
			_stamp(c,2,b-Vector2.DOWN*(7*spr)*s,Vector2(23,23*spr)*s,0,_C(Color.WHITE,0.75))
		"idle","tick","end":
			var alpha:float=1-p if phase=="end" else 1.0
			var pulse:=sin(PI*p) if phase=="tick" else 0.0
			var sway:=sin(t*2.4)*0.055
			var off:=Vector2(7,-8)*s
			_stamp(c,2,b+off,Vector2(32,32+pulse*7)*s,sway,_C(Color.WHITE,alpha))
			if phase=="tick":
				_arc(c,b,Vector2(12+14*p,4+5*p)*s,0,TAU,_C(LEAF,1-p),1.8*s)
				_stamp(c,6,b+Vector2(10,-19-8*p)*s,Vector2(8,12)*s,0,_C(GOLD,1-p))

static func _wood(c:CanvasItem,phase:String,a:Vector2,b:Vector2,s:float,t:float,p:float,v:Vector2,hist:PackedVector2Array)->void:
	if phase=="cast" or phase=="dash":
		var o:=a if phase=="cast" else b
		if phase=="dash":_trail(c,a,b,v,s,t,hist,true)
		var strength:float=0.71+0.29*p if phase=="cast" else 1.0
		# The middle stays open: these scales fit the moving body and do
		# not replace the actual Pokémon with a floating hammer.
		for j in range(4):
			var side:float=-1 if j<2 else 1
			var upper:bool=j%2==0
			var q:=o+Vector2(side*(12 if upper else 15),-6 if upper else 8)*s
			_stamp(c,3,q,Vector2(side*(19 if upper else 16),25 if upper else 23)*s*strength,-side*(0.5 if upper else 0.18),_C(Color.WHITE,0.55+0.33*strength))
		if phase=="cast":
			_arc(c,o+Vector2.DOWN*14*s,Vector2(16+12*p,5+5*p)*s,0,TAU,_C(HONEY,0.85),2.5*s)
			_dust(c,o+Vector2.DOWN*14*s,s*0.7,p,12,BARK,0.7,46)
		return
	if phase=="recoil":
		var peak:=1.0-smoothstep(0.40,1,p)
		for i in range(3):
			var off:=Vector2((i-1)*8,-6)*s
			var pts:=PackedVector2Array([b+off+Vector2(-1,-6)*s,b+off+Vector2(3,-1)*s,b+off+Vector2(0,2)*s,b+off+Vector2(4,7)*s])
			c.draw_polyline(pts,_C(GOLD,peak),maxf(1,s*1.7),true)
		_motes(c,7,b,s*0.65,p,5,29,48)
		return
	if phase!="hit":return
	var fade:=1-smoothstep(0.48,1,p)
	_dust(c,b+Vector2.DOWN*11*s,s*(1.1+1.3*p),p,27,BARK,fade,56)
	for j in range(4):
		var r:float=(12+58*(1-pow(1-p,2))) * (1-0.13*j)*s
		var bias:=v*(j*1.6)*s+Vector2.DOWN*(7+j)*s
		_arc(c,b+bias,Vector2(r,r*(0.39+0.018*j)),0.38*j+0.24*p,TAU*(0.94-j*0.045),_C(GOLD if j%2==0 else LEAF,fade*(0.97-j*0.10)),s*(3.4-j*0.40),v.angle()*0.15-0.14)
	_shards(c,b,s,p,18,83,47,GOLD,LEAF)
	_motes(c,7,b,s,p,14,86,49)
	_motes(c,0,b,s,p,8,71,52)
	# Brief asymmetric compression flash. No second damage, knockback or
	# recoil is implied by this target-side flourish.
	var flash:=maxf(0,1-p*3.0)
	if flash>0:
		var n:=v.orthogonal()
		var f:float=(7+15*flash)*s
		c.draw_colored_polygon(PackedVector2Array([b-v*f,b+n*f*0.22,b+n*f*1.7,b+v*f*0.25,b+v*f,b-n*f*0.17,b-n*f,b-v*f*0.16]),_C(Color("#fff3b6"),flash))

static func _fire_vol(c:CanvasItem,o:Vector2,s:float,t:float,p:float,phase:String)->void:
	var fade:float=1-p if phase=="end" else 1.0
	if fade<0.015:return
	var kick:float=sin(p*PI) if phase in ["hit","tick"] else 0
	var collapse:float=1-0.70*p if phase=="end" else 1.0
	var rx:float=(29+6*kick+sin(t*3)*1.1)*s
	var ry:float=(8.8+2.0*kick)*s
	var spin:=t*4.3
	# Back semicircle is solid and thicker. Front side has an open center
	# and transparent flame tongues, leaving feet and body readable.
	for row in range(2):
		var back:=row==0
		var start:float=PI if back else 0.0
		var pts:=PackedVector2Array()
		for j in range(22):
			var a:=start+PI*j/21.0
			var q:=_oval_pt(o,rx,ry,a)
			q.y-=s*(2.5+sin(a*5-spin)*1.2)*collapse
			pts.append(q)
		for j in range(21,-1,-1):
			var a:=start+PI*j/21.0
			var q:=_oval_pt(o,rx,ry,a)
			var flame:float=absf(sin(a*5.0-spin*0.8))*4.4+absf(sin(a*3.0+spin))*2.4
			q.y-=s*(6+flame+4*kick)*collapse
			pts.append(q)
		if fade>0.03:c.draw_colored_polygon(pts,_C(RED,(0.93 if back else 0.43)*fade))
		_arc(c,o-Vector2.DOWN*s*(3*collapse),Vector2(rx,ry),start,PI,_C(HOT,(0.94 if back else 0.62)*fade),s*(2.3 if back else 1.35))
		for j in range(7):
			var a:=start+PI*(j+0.3+0.31*sin(t*2+j))/7
			var z:=0.5+0.5*sin(3*a-spin)
			var q:=_oval_pt(o,rx,ry,a)
			var h:float=(13+12*z+8*kick)*s*collapse
			_stamp(c,4,q+Vector2.UP*0.45*h,Vector2(signf(cos(a)+0.0001)*(12+6*z)*s,h),0.12*cos(a),_C(Color.WHITE,(0.94 if back else 0.53)*fade))
	# Hot moving islands under the back rim, never a rectangle of flat light.
	for j in range(3):
		var aa:=PI*(1.06+float(j)*0.3)+0.18*sin(spin+j)
		var qq:=_oval_pt(o,rx,ry,aa)
		_arc(c,qq-Vector2.DOWN*(6+2*kick)*s,Vector2(4.9,1.5)*s,0.15,3.7,_C(GOLD,0.63*fade),s*1.35,0.2*cos(aa))
	for j in range(10):
		var z:=fposmod(t*0.9+_n(j,57),1)
		var a:=TAU*j/10+spin*0.36+z*0.3
		var q:=_oval_pt(o,rx*(0.95+z*0.14),ry,a)+Vector2.UP*s*(7+20*z)*collapse
		var w:float=(0.9+1.1*_n(j,58))*s
		if w>0.3:c.draw_line(q,q+Vector2(1,-3)*s,_C(GOLD,(1-z)*fade),maxf(0.8,w),true)
	if kick>0.05:_motes(c,4,o-Vector2.DOWN*5*s,s*0.66,p,6,49,61)

static func _water_vol(c:CanvasItem,o:Vector2,s:float,t:float,p:float,phase:String)->void:
	var fade:float=1-p if phase=="end" else 1.0
	if fade<0.02:return
	var kick:float=sin(PI*p) if phase in ["tick","hit"] else 0.0
	var collapse:float=1-p*0.86 if phase=="end" else 1.0
	var rx:float=(32+5*kick)*s;var ry:float=(10+2*kick)*s
	var top:=o-Vector2.DOWN*(11.5+3*kick)*s*collapse
	var floor_:=o+Vector2.DOWN*4*s
	var spin:=t*3.4
	# Banks of quadrilateral water faces define a thick elliptical lip,
	# descending outer surface, and darker inset cone. Opacity depends on
	# front/back and ripples travel around the rim rather than blinking.
	for row in range(2):
		for j in range(20):
			var a:=PI*(j/20.0+row+1)
			var b:=a+PI/20
			var qa:=_oval_pt(top,rx,ry,a)
			var qb:=_oval_pt(top,rx,ry,b)
			var wa:=s*(1.8*sin(a*4-spin)+sin(a*7+spin))*collapse
			var wb:=s*(1.8*sin(b*4-spin)+sin(b*7+spin))*collapse
			qa.y-=wa;qb.y-=wb
			var ba:=_oval_pt(floor_,rx*0.76,ry*0.70,a);var bb:=_oval_pt(floor_,rx*0.76,ry*0.70,b)
			var ia:=_oval_pt(top,rx*0.78,ry*0.70,a)-Vector2.DOWN*wa*0.68
			var ib:=_oval_pt(top,rx*0.78,ry*0.70,b)-Vector2.DOWN*wb*0.68
			var inner_a:=_oval_pt(floor_,rx*0.24,ry*0.27,a);var inner_b:=_oval_pt(floor_,rx*0.24,ry*0.27,b)
			var light:=0.48+sin(a*3.0-spin)*0.30+cos(a)*0.13
			var alpha:float=(0.88 if row==0 else 0.63)*fade
			_quad(c,PackedVector2Array([ia,ib,inner_b,inner_a]),_C(DEEP.lerp(Color("#337d96"),light),alpha*0.92))
			_quad(c,PackedVector2Array([qa,qb,bb,ba]),_C(Color("#377d98").lerp(SEA,light),alpha))
			_quad(c,PackedVector2Array([qa,qb,ib,ia]),_C(SEA.lerp(FOAM,light*0.65),alpha))
		for j in range(5):
			var a:=PI*(row+1+(j+0.16)/5.0)
			var q:=_oval_pt(top,rx,ry,a)
			var crest:=sin(a*4-spin)
			var h:float=(11+7*crest+7*kick)*s*collapse
			_stamp(c,5,q+Vector2(0,-h*0.3),Vector2((19+6*kick)*s*(1 if j%2 else -1),h),0.19*cos(a),_C(Color.WHITE,fade*(0.86 if row==0 else 0.70)))
	for j in range(3):
		var a:=spin+j*TAU/3
		_arc(c,o+Vector2.UP*3*s*collapse,Vector2(rx*0.54,ry*0.47),a,0.93,_C(FOAM,0.69*fade),1.4*s)
	for j in range(9):
		var z:=fposmod(t*0.60+_n(j,63),1)
		var a:=j*TAU/9+spin*0.48
		var q:=_oval_pt(top,rx*(0.98-0.5*z),ry*(1-0.5*z),a)+Vector2.DOWN*s*(8*z-6*sin(z*PI))
		var r:=s*(1.8+1.5*_n(j,62))*(1-z*0.6)
		_arc(c,q,Vector2(r,r),0.3,5.15,_C(FOAM,(1-z)*fade),1.1*s)
	if phase=="end":
		_arc(c,floor_,Vector2(rx*(1+p*0.6),ry*(1+p*0.6)),0,TAU,_C(FOAM,fade*0.86),1.7*s)
	if kick>0.06:_motes(c,5,top,s*0.59,p,6,41,66,FOAM)

static func _element(c:CanvasItem,id:int,phase:String,a:Vector2,b:Vector2,s:float,t:float,p:float,v:Vector2)->void:
	var water:=id==250
	var idx:=5 if water else 4
	var col:=SEA if water else HOT
	if phase=="cast":
		var q:=a+v*s*(12+3*p)
		for j in range(3):
			var ang:=t*6+j*TAU/3
			var at:=q+Vector2.from_angle(ang)*Vector2(7+4*p,4+2*p)*s
			_stamp(c,idx,at,Vector2(15+8*p,15+6*p)*s,ang+0.75,_C(Color.WHITE,0.58+0.39*p))
		return
	if phase in ["flight","clash"]:
		if water:
			var phase_:=t*8.3
			for j in range(3):
				var k:=float(j)/3
				var pos:=b-v*(8+19*j)*s+v.orthogonal()*sin(phase_-j)*2*s
				_stamp(c,5,pos,Vector2(52-17*j,43-13*j)*s,v.angle()+0.39*sin(phase_-j*0.3),_C(Color.WHITE,1-k*1.07))
			for j in range(6):
				var k:=fposmod(t*3+j/6.0,1)
				var at:=b-v*(13+46*k)*s+v.orthogonal()*sin(j*2.2)*s*(4+10*k)
				_arc(c,at,Vector2.ONE*(1.2+1.4*k)*s,0.1,4.8,_C(FOAM,0.92*(1-k)),1.25*s)
		else:
			for j in range(2):
				var pts:=PackedVector2Array();var widths:=PackedFloat32Array()
				for k in range(17):
					var u:=k/16.0
					pts.append(b-v*(66.0*(1.0-u))*s+v.orthogonal()*sin(u*8.3-t*8.9+j*PI)*s*(3+6*sin(PI*u)))
					widths.append(s*(0.32+3.5*sin(PI*u)+1.2*u))
				_path(c,pts,widths,RED if j==0 else HOT)
				c.draw_polyline(pts,_C(GOLD,0.84),maxf(0.85,1.25*s),true)
				_stamp(c,4,pts[13],Vector2(30,39)*s,v.angle()+0.8+j*0.56)
			for j in range(5):
				var k:=fposmod(t*3.1+j*0.2,1.0)
				var at:=b-v*(20+53*k)*s+v.orthogonal()*sin(j*1.4)*k*12*s
				c.draw_line(at,at-v*(3+4*k)*s,_C(GOLD,1-k),1.4*s,true)
		return
	if phase=="hit":
		# Initial contact does not imply successful trapping; only the actual
		# status path below draws the continuous body-following volume.
		_shards(c,b,s,p,9,42,73,col,FOAM if water else GOLD)
		_motes(c,idx,b,s*0.76,p,7,47,78)
		_arc(c,b,Vector2(9+22*p,8+15*p)*s,0,TAU,_C(col,1-p),2.1*s)
		return
	if phase in ["idle","tick","end"]:
		if water:_water_vol(c,b,s,t,p,phase)
		else:_fire_vol(c,b,s,t,p,phase)

static func draw_fx(c:CanvasItem,id:int,phase:String,from:Vector2,to:Vector2,scale_factor:float,age_ticks:int,progress:float,direction:Vector2,history:PackedVector2Array=PackedVector2Array())->void:
	var s:=maxf(0.035,scale_factor)*3.0
	var t:=age_ticks/60.0
	var p:=clampf(progress,0,1)
	var v:=direction.normalized()
	if v.is_zero_approx():v=from.direction_to(to)
	if v.is_zero_approx():v=Vector2.RIGHT
	if phase in ["drain","ooze"]:
		if id in [202,73]:draw_return(c,from,to,scale_factor,age_ticks,p,phase=="ooze")
		return
	if phase=="miss":
		var idx:int={22:0,202:6,73:1,452:7,83:4,250:5}.get(id,0)
		_motes(c,idx,to,s*0.53,p,4,28,id,_C(Color.WHITE,0.61));return
	match id:
		22:_whip(c,phase,from,to,s,t,p,v,history)
		202:_giga(c,phase,from,to,s,t,p,v)
		73:_seed(c,phase,from,to,s,t,p,v)
		452:_wood(c,phase,from,to,s,t,p,v,history)
		83,250:_element(c,id,phase,from,to,s,t,p,v)

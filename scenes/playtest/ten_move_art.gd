## Stateless camera-space effects. Body coatings are sampled from the actual current frame.
## All contact/status results and projected circles are supplied by the battle, not this painter.
extends RefCounted
const Coat=preload("res://scenes/playtest/ten_actor_finish.gd")
const Sacred=preload("res://scenes/playtest/ten_sacred_sword_art.gd")
const SIL=Color("#a9d9ff")
const WHITE=Color("#f7feff")
const STEEL=Color("#44789e")
const BRONZE=Color("#ba7042")
const AMBER=Color("#ffcc70")
const GOLD=Color("#fff2a8")
const RED=Color("#ff513e")
const AQUA=Color("#69eeb4")
const MINT=Color("#d5ffcb")
const DARK=Color("#562f78")
const PURPLE=Color("#d489ff")
const ICE=Color("#97eaff")
static func sync_actor(view,f,id:int,age:int,strength:float)->void:Coat.sync_actor(view,f,id,age,strength)
static func anchors(view,f)->Dictionary:return Coat.anchors(view,f)
static func _a(col:Color,a:float)->Color:return Color(col,clampf(a,0,1))
static func _h(i:int,j:int)->float:return fposmod(sin(i*91.71+j*37.17+16.37)*3281.171,1)
static func _tri(c:CanvasItem,a:Vector2,b:Vector2,d:Vector2,col:Color)->void:
	if absf((b-a).cross(d-a))<.02:return
	c.draw_primitive(PackedVector2Array([a,b,d]),PackedColorArray([col]),PackedVector2Array())
static func _tri3(c:CanvasItem,a:Vector2,b:Vector2,d:Vector2,ca:Color,cb:Color,cd:Color)->void:
	if absf((b-a).cross(d-a))<.02:return
	c.draw_primitive(PackedVector2Array([a,b,d]),PackedColorArray([ca,cb,cd]),PackedVector2Array())
static func _glint(c:CanvasItem,o:Vector2,r:float,col:Color,ang:float=0)->void:
	if r<.2:return
	var u:=Vector2.from_angle(ang);var n:=u.orthogonal()
	_tri(c,o+u*r,o+n*r*.13,o-n*r*.13,col);_tri(c,o-u*r,o-n*r*.13,o+n*r*.13,col)
	_tri(c,o+n*r*.70,o-u*r*.13,o+u*r*.13,col);_tri(c,o-n*r*.70,o+u*r*.13,o-u*r*.13,col)
static func _arc(c:CanvasItem,o:Vector2,r:Vector2,rot:float,start:float,span:float,w:float,col:Color)->void:
	var n:=maxi(7,ceili(absf(span)*9))
	var old:=Vector2.ZERO;var edge:=Vector2.ZERO
	for i in range(n+1):
		var z:=float(i)/n;var theta:=start+z*span
		var radial:=Vector2.from_angle(theta)
		var cur:=o+(radial*r).rotated(rot)
		var off:=Vector2(radial.x*r.y,radial.y*r.x).normalized().rotated(rot)*w*pow(maxf(.0,sin(PI*z)),.63)
		if i>0:
			_tri(c,old,cur,cur+off,col);_tri(c,old,cur+off,old+edge,col)
		old=cur;edge=off
static func _ring(c:CanvasItem,o:Vector2,r:Vector2,w:float,col:Color)->void:
	_arc(c,o,r,0,-.02,PI+0.04,w,col);_arc(c,o,r,0,PI-.02,PI+.04,w,col)
static func _kite(c:CanvasItem,o:Vector2,u:Vector2,l:float,w:float,lit:Color,shade:Color)->void:
	var n:=u.orthogonal()
	_tri(c,o-u*l*.60,o+u*l*.62,o+n*w,shade);_tri(c,o-u*l*.60,o-n*w*.78,o+u*l*.62,lit)
static func _burst(c:CanvasItem,o:Vector2,u:Vector2,s:float,p:float,seedv:int,n:int,reach:float,spread:float,lit:Color,dark:Color,gravity:float=0)->void:
	var al:=pow(1.-p,.65)
	for i in n:
		var k:=_h(i,seedv);var angle:=u.angle()+(_h(i,seedv+1)-.5)*spread
		var v:=Vector2.from_angle(angle)
		var distance:=reach*(.20+.8*_h(i,seedv+2))*(.13+1.21*p-.42*p*p)
		var at:=o+(v*distance+Vector2.DOWN*gravity*p*p)*s
		_kite(c,at,v.rotated(p*(k-.5)),s*(2+13*k)*(1.-p*.60),s*(.7+3.0*k),_a(lit,al),_a(dark,al))
		if i%5==0:_glint(c,at,s*(2.+k*6)*(1.-p),_a(WHITE,al),angle*.3)
static func _path(c:CanvasItem,hist:PackedVector2Array,w:float,col:Color,offset:float=0)->void:
	if hist.size()<2:return
	var old:=hist[0];var prev:=old;var edge:=Vector2.ZERO
	for i in range(1,hist.size()):
		var z:=float(i)/(hist.size()-1);var cur:=hist[i]
		if cur.distance_squared_to(old)<.04:continue
		var n:=(cur-old).normalized().orthogonal()
		var a:=cur+n*offset;var b:=a+n*w*pow(z,.70)
		if i==1:prev=old+n*offset;edge=prev
		_tri3(c,prev,a,b,_a(col,col.a*z*.45),_a(col,col.a*z),_a(col,col.a*z*.15))
		_tri3(c,prev,b,edge,_a(col,col.a*z*.45),_a(col,col.a*z*.12),_a(col,col.a*z*.1))
		old=cur;prev=a;edge=b
static func _speed(c:CanvasItem,o:Vector2,u:Vector2,s:float,t:float,n:int,col:Color,seedv:int)->void:
	var per:=u.orthogonal()
	for i in n:
		var z:=fposmod(t*.036+_h(i,seedv),1)
		var d:=(-11-41*z)*u+(2*_h(i,seedv+2)-1)*per*(7.+17*z)
		_kite(c,o+d*s,u,s*(3.+19*z),s*(.22+.8*(1.-z)),_a(col,.66*(1.-z)),_a(col,.17*(1.-z)))
static func _ground(c:CanvasItem,o:Vector2,s:float,p:float,u:Vector2,tint:Color,reach:float)->void:
	# Loose chips inherit gravity rather than emerging as a permanent crater.
	var ground:=o+Vector2.DOWN*13*s
	for j in 2:
		var rr:=(.18+.80*p+float(j)*.15)*reach*s
		_arc(c,ground,Vector2(rr,rr*.27),-.06,-.32,PI*.93,3*s*(1-p),_a(tint,.88*(1-p)))
		_arc(c,ground,Vector2(rr,rr*.27),-.06,PI+.11,PI*.79,2*s*(1-p),_a(tint,.6*(1-p)))
	_burst(c,ground,Vector2.UP,s,p,22,18,reach*.80,PI*1.07,tint,BRONZE,47)
static func _tail(c:CanvasItem,ph:String,a:Vector2,b:Vector2,s:float,t:float,p:float,v:Vector2,hist:PackedVector2Array,ctx:Dictionary)->void:
	var n:=v.orthogonal();var signx:=1. if v.x>=0 else -1.
	if ph=="cast":
		# Glints originate on the rear side; the actual metal is on pose pixels, not painted here.
		_glint(c,ctx.get("joint",a-v*10*s+n*sin(t*.24)*4*s),s*(4+6*absf(sin(t*.22))),_a(WHITE,.9),-.45)
	elif ph=="rush":
		var tip:Vector2=ctx.get("joint",b-v*12*s-n*7*s);var trace:PackedVector2Array=ctx.get("joint_trace",hist)
		_path(c,trace,8.8*s,_a(SIL,.83),-2*s);_path(c,trace,2*s,_a(WHITE,.85))
		_speed(c,tip,v,s,t,7,SIL,12)
		_arc(c,b-v*9*s,Vector2(34,16)*s,v.angle()-.28,-.86+sin(t*.16)*.28,PI*.88,5*s,_a(SIL,.70))
		_glint(c,tip,6*s,WHITE)
	elif ph=="hit":
		var aa:=.35+p*.50;var r:=(43+31*p)*s
		for j in 3:
			var rr:=r*(1.-j*.085)
			_arc(c,b,Vector2(rr,rr*(.55+j*.015)),-.49*signx,v.angle()-.5+aa,PI*(1.34-.11*j),(10-3*j)*s*(1-p),_a([STEEL,SIL,WHITE][j],(1-p)*(.73+j*.09)))
		_burst(c,b,v.rotated(-.23*signx),s,p,21,26,96,PI*1.7,WHITE,SIL,13)
		_glint(c,b,23*s*(1-p),WHITE,-.57)
static func _head(c:CanvasItem,ph:String,a:Vector2,b:Vector2,s:float,t:float,p:float,v:Vector2,hist:PackedVector2Array,ctx:Dictionary)->void:
	if ph=="cast":
		var o:Vector2=ctx.get("joint",a+v*9*s-Vector2.DOWN*6*s);_glint(c,o,s*(6+4*sin(t*.34)),WHITE,-.54)
		_arc(c,o,Vector2(8,15)*s,v.angle(),-.9,1.9,2*s,SIL)
	elif ph=="rush":
		_path(c,hist,9*s,_a(STEEL,.43));_speed(c,b,v,s,t,12,SIL,27)
		for j in 3:
			var o:Vector2=Vector2(ctx.get("joint",b+v*10*s))+v*(2+4*j)*s
			_arc(c,o,Vector2(6+j*1.5,12+j*5)*s,v.angle(),-1.33,2.66,(3-.57*j)*s,_a([WHITE,SIL,STEEL][j],.86-.2*j))
	elif ph=="hit":
		for j in 3:
			var rr:=(.26+p*.77)*(32+j*13)*s
			_arc(c,b+v*j*6*s,Vector2(rr*.27,rr),v.angle(),-1.49,3.1,(10-j*2)*s*(1-p),_a([WHITE,SIL,STEEL][j],1.-p))
			_arc(c,b+v*j*6*s,Vector2(rr*.27,rr),v.angle(),1.66,2.74,2*s*(1-p),_a(SIL,.64*(1-p)))
		_burst(c,b,v,s,p,15,26,91,PI*.83,WHITE,STEEL)
		_glint(c,b,24*s*(1-p),WHITE,v.angle()-.28)
static func _hammer(c:CanvasItem,ph:String,a:Vector2,b:Vector2,s:float,t:float,p:float,v:Vector2,hist:PackedVector2Array,air:bool)->void:
	var side:=1. if v.x>=0 else -1.
	if ph=="cast" or ph=="rush":
		var o:=a if ph=="cast" else b
		o+=Vector2(side*6,-13)*s;var rise:=clampf(p*1.5,0,1)
		var fist:=o+Vector2(-side*(2+5*rise),-3-9*rise)*s
		# Amber bracer is a short, bent striking-arm echo, never a free-flying fist.
		var elbow:=o+Vector2(-side*8,-3)*s
		_kite(c,o.lerp(elbow,.5),o.direction_to(elbow),o.distance_to(elbow),4*s,_a(AMBER,.9),BRONZE)
		_kite(c,elbow.lerp(fist,.5),elbow.direction_to(fist),fist.distance_to(elbow),5*s,GOLD,BRONZE)
		for i in 4:_kite(c,fist+Vector2(side*(i-1.5)*2,-1)*s,v,5*s,2*s,AMBER,BRONZE)
		if ph=="rush":_path(c,hist,8*s,_a(AMBER,.48));_speed(c,b,v,s,t,7,AMBER,18)
	elif ph=="hit":
		var q:=1.-p
		for j in 3:
			var o:=b+Vector2(-side*4,-8-j*3)*s
			_arc(c,o,Vector2(28+j*5,48+j*5)*s,-side*.28,-2.70+.17*j,PI*(.81+.056*j),(9-j*2)*s*q,_a([BRONZE,AMBER,GOLD][j],q))
		if not air:_ground(c,b,s,p,v,AMBER,79)
		_burst(c,b,Vector2.DOWN.rotated(-side*.22),s,p,63,22,81,PI*1.15,GOLD,BRONZE,11)
		_glint(c,b,s*22*q,GOLD,-.27)
static func _power(c:CanvasItem,ph:String,a:Vector2,b:Vector2,s:float,t:float,p:float,v:Vector2,hist:PackedVector2Array,air:bool)->void:
	if ph=="cast" or ph=="rush":
		var o:=a if ph=="cast" else b
		for j in 5:
			var start:=j*TAU/5.+t*.096
			_arc(c,o,Vector2(20+3*j,15+j)*s,v.angle()*.25,start,1.65,(3.+j*.38)*s,_a(RED,.40+.095*j))
			_arc(c,o,Vector2(19+3*j,14+j)*s,v.angle()*.25,start+.47,.93,1.8*s,_a(GOLD,.86))
		if ph=="rush":_path(c,hist,17*s,_a(RED,.7),-6*s);_speed(c,b,v,s,t,14,AMBER,55)
	elif ph=="hit":
		var q:=1.-p;var rad:=(19+53*p)*s
		for side in [-1,1]:
			var o:Vector2=b+v.orthogonal()*side*(4+22*p)*s
			var ang:float=v.angle()+side*.95
			_arc(c,o,Vector2(rad,rad*.47),ang,-.56+side*.15,4.62,13*s*q,_a(RED,.93*q))
			_arc(c,o,Vector2(rad*.98,rad*.47),ang,-.11,3.61,5*s*q,_a(AMBER,q))
			_burst(c,b,v.rotated(side*.85),s,p,87+side,14,100,.83*PI,GOLD,RED,7)
		_glint(c,b,37*s*q,GOLD,.25)
		if not air:_ground(c,b,s,p,v,BRONZE,76)
static func _horn(c:CanvasItem,ph:String,a:Vector2,b:Vector2,s:float,t:float,p:float,v:Vector2,hist:PackedVector2Array,ctx:Dictionary)->void:
	var n:=v.orthogonal()
	if ph=="cast" or ph=="rush":
		var o:=a if ph=="cast" else b
		var nose:Vector2=Vector2(ctx.get("joint",o+v*20*s))+v*(2.+2*sin(t*.32))*s
		for side in [-1,1]:
			var wing:Vector2=o-v*11*s+n*side*15*s
			_tri3(c,nose,wing,o-v*4*s+n*side*7*s,_a(MINT,.8),_a(AQUA,.02),_a(AQUA,.58))
			c.draw_line(nose,nose.lerp(wing,.61),_a(GOLD,.71),1.3*s,true)
		_glint(c,nose,6*s,GOLD)
		if ph=="rush":_path(c,hist,9*s,_a(AQUA,.70),-5*s);_speed(c,o,v,s,t,11,MINT,34)
	elif ph=="hit":
		for i in 9:
			var alpha:=1.-p;var ray:=v.rotated((i-4)*.105);var rr:=(29+52*p+11*sin(i*1.7))*s
			_tri3(c,b,b+ray*rr-ray.orthogonal()*3*s*alpha,b+ray*(rr+12*s),_a(WHITE,.86*alpha),_a(AQUA,.59*alpha),_a(GOLD,alpha))
		_burst(c,b,v,s,p,52,28,110,PI*.95,GOLD,AQUA,9)
		_arc(c,b,Vector2(15+13*p,24+28*p)*s,v.angle(),-1.3,2.6,5*s*(1-p),_a(MINT,1.-p))
static func _spin(c:CanvasItem,ph:String,a:Vector2,b:Vector2,s:float,t:float,p:float,v:Vector2,hist:PackedVector2Array,ctx:Dictionary)->void:
	if ph in ["rush","cast","hit"]:
		var o:=a if ph=="cast" else b
		var rad:=(18.+(35.*p if ph=="hit" else 9.))*s;var q:=1.-p if ph=="hit" else 1.
		for j in 5:
			var angle:=t*.26+j*1.42
			var r:=Vector2(rad*(.81+j*.072),rad*(.24+j*.028))
			var where:=o+Vector2(0,(j-2)*3.3*s)
			_arc(c,where,r,-.15,angle,2.4,3.6*s*q,_a([WHITE,AMBER,STEEL,SIL,GOLD][j],.76*q))
			_arc(c,where,r*1.07,-.15,angle+.37,1.09,1.0*s*q,_a(WHITE,.76*q))
		if ph=="hit":_burst(c,o,v,s,p,32,19,71,TAU,GOLD,STEEL,11)
		if ph=="rush":_path(c,hist,5*s,_a(SIL,.55));_speed(c,b,v,s,t,8,SIL,44)
	elif ph=="cleanse":
		var keys=ctx.get("removed",[])
		# No invented hazard icons. The palette represents the materials truly removed.
		for j in range(keys.size()):
			var tag:=str(keys[j]).to_lower();var col:=Color("#abbfca")
			if "seed" in tag or "grass" in tag or "寄生" in tag:col=Color("#84bd68")
			elif "fire" in tag:col=Color("#ff8738")
			elif "water" in tag or "whirl" in tag:col=Color("#60d6ed")
			elif "poison" in tag or "toxic" in tag:col=PURPLE
			elif "bind" in tag or "束缚" in tag:col=AMBER
			_burst(c,b,Vector2.from_angle(j*2.7-1),s,p,97+j,8,61,.9,col,WHITE,18)
static func _turn(c:CanvasItem,ph:String,a:Vector2,b:Vector2,s:float,t:float,p:float,v:Vector2,hist:PackedVector2Array)->void:
	if ph=="rush" or ph=="cast":
		var o:=a if ph=="cast" else b
		for j in 3:
			var head:=o+v*(13-j*6)*s;var wing:=v.orthogonal()*(5+j*1.5)*s;var rear:=-v*(10+j*2)*s
			_tri(c,head,head+rear+wing,head-v*4*s,_a(MINT,.82-j*.16))
			_tri(c,head,head-v*4*s,head+rear-wing,_a(AQUA,.88-j*.16))
		if ph=="rush":_path(c,hist,7*s,_a(AQUA,.78));_speed(c,b,v,s,t,9,MINT,74)
	elif ph=="hit":
		_glint(c,b,27*s*(1-p),MINT,v.angle()+.29);_burst(c,b,v,s,p,77,19,74,PI*1.65,MINT,AQUA)
		_arc(c,b,Vector2(13+30*p,11+15*p)*s,v.angle()-.6,-.75,PI,5*s*(1-p),_a(MINT,1-p))
	elif ph=="return":
		var path:=hist
		if path.size()<2:path=PackedVector2Array([a,a.lerp(b,.39)+Vector2.UP*16*s,b])
		_path(c,path,12*s,_a(AQUA,.92*(1.-p*.25)));_path(c,path,2*s,_a(WHITE,.91),-2*s)
		_speed(c,b,v,s,t,9,AQUA,67)
static func _knock(c:CanvasItem,ph:String,a:Vector2,b:Vector2,s:float,t:float,p:float,v:Vector2,hist:PackedVector2Array,ctx:Dictionary)->void:
	var n:=v.orthogonal()
	if ph=="cast" or ph=="rush":
		var o:=(a if ph=="cast" else b)+v*9*s-n*5*s
		var pivot:=o+v*3*s
		_kite(c,pivot,v,16*s,6*s,_a(PURPLE,.93),_a(DARK,.97))
		for j in 4:
			var start:=pivot+n*(j-1.65)*2.8*s
			var ray:=v.rotated((j-1.6)*.19-.2)
			_kite(c,start+ray*5*s,ray,(10+3*sin(j))*s,1.9*s,PURPLE,DARK)
		if ph=="rush":_path(c,hist,7*s,_a(PURPLE,.59));_speed(c,b,v,s,t,7,PURPLE,95)
	elif ph=="hit":
		for j in 4:
			var rad:=(32+25*p-j*4)*s
			_arc(c,b+n*(j-1.5)*4*s,Vector2(rad,rad*.46),v.angle()-.37,-1.87+j*.13,2.91-j*.17,(6.8-j*.9)*s*(1-p),_a(PURPLE if j%2==0 else DARK,1-p))
		_burst(c,b,v.rotated(-.61),s,p,83,21,79,PI*1.15,PURPLE,DARK,13)
	elif ph=="drop":
		var tex=ctx.get("item_texture");var pos:=b+Vector2(v.x*(11+31*p),-8-32*sin(PI*p)+11*p)*s
		if tex is Texture2D:
			var size:=Vector2.ONE*19*s;c.draw_texture_rect(tex,Rect2(pos-size*.5,size),false,_a(WHITE,1.-p*.60))
		_glint(c,pos,7*s*(1-p),GOLD);_burst(c,pos,Vector2.UP,s,p,55,7,22,PI,GOLD,AMBER)
# Authored uneven six-sided ice flake. Asymmetric silhouette, cleavage and cool shadow.
static func _ice_chunk(c:CanvasItem,o:Vector2,ang:float,size:float,alpha:float)->void:
	const P=[Vector2(-.96,-.23),Vector2(-.58,-.63),Vector2(.13,-.76),Vector2(1.,-.32),Vector2(.65,.43),Vector2(-.40,.67),Vector2(-.80,.39)]
	var ring:=PackedVector2Array()
	for q in P:ring.append(o+(q*size).rotated(ang))
	var ridge:=o+(Vector2(.16,-.17)*size).rotated(ang)
	var cols:=[Color("#578bb1"),Color("#ddf9ff"),Color("#a9e9fb"),Color("#63bbdf"),Color("#326994"),Color("#58a9ce"),Color("#88c9e0")]
	for i in ring.size():
		_tri(c,ring[i],ring[(i+1)%ring.size()],ridge,_a(cols[i],alpha))
	c.draw_line(ring[1],ring[2],_a(WHITE,alpha),maxf(1.,size*.075),true)
	c.draw_line(ridge,ring[3],_a(WHITE,.92*alpha),maxf(.55,size*.055),true)
	c.draw_line(ring[6].lerp(ring[0],.26),ridge.lerp(ring[6],.43),_a(ICE,.89*alpha),maxf(.5,size*.05),true)
static func _ice(c:CanvasItem,ph:String,a:Vector2,b:Vector2,s:float,t:float,p:float,v:Vector2,hist:PackedVector2Array)->void:
	if ph=="cast":
		var loc:=a+v*14*s
		_ice_chunk(c,loc,v.angle()-.32,(5+10*p)*s,.38+.6*p)
		for i in 8:
			var a0:=i*TAU/8.+p*.5
			_glint(c,loc+Vector2.from_angle(a0)*(20-15*p)*s,s*(2+3*p),_a(WHITE,.85))
	elif ph=="flight" or ph=="clash":
		if hist.size()>1:_path(c,hist,6*s,_a(ICE,.64),-2*s)
		for j in 6:
			var off:=v.orthogonal()*(_h(j,31)-.5)*17*s
			var pos:=b-v*(11+j*5)*s+off
			_kite(c,pos,v,(11.+_h(j,24)*9.)*s,(1.3-.12*j)*s,_a(WHITE,.75-j*.08),_a(ICE,.28))
		_ice_chunk(c,b,v.angle()-.36+sin(t*.22)*.14,18*s,1)
		_glint(c,b+Vector2(-3,-8)*s,(3.5+2*absf(sin(t*.24)))*s,WHITE,.26)
	elif ph=="hit":
		for i in 16:
			var ray:=v.rotated((_h(i,44)-.5)*TAU);var k:=_h(i,67);var d:=(8+(19+48*k)*p)*s
			_ice_chunk(c,b+ray*d+Vector2.DOWN*10*p*p*s,ray.angle()+p*(k-.5)*2.8,(3+8*k)*s*(1.-p*.64),1.-p)
		_glint(c,b,28*s*(1-p),WHITE,v.angle()+.53);_burst(c,b,v,s,p,89,24,86,TAU,WHITE,ICE,9)
static func draw_fx(c:CanvasItem,id:int,phase:String,src:Vector2,to:Vector2,scale_factor:float,age_ticks:int,progress:float,direction:Vector2,history:PackedVector2Array=PackedVector2Array(),ctx:Dictionary={})->void:
	var s:=clampf(scale_factor,.16,4.0);var p:=clampf(progress,0,1);var v:=direction.normalized()
	if v.length_squared()<.1:v=src.direction_to(to)
	if v.length_squared()<.1:v=Vector2.RIGHT
	var ph:="rush" if phase=="dash" else phase;var t:=float(age_ticks)
	if ph=="miss":return # Never flash an impact on a miss.
	if id==533:Sacred.draw_fx(c,ph,src,to,s,t,p,v,ctx);return
	if ph=="drop_def" or ph=="stagger": # true-event only, understated rather than a second hit
		var col:=SIL if id in [231,442] else AMBER
		for j in 3:
			var pos:=to+Vector2((j-1)*7,-11+(p*13 if ph=="drop_def" else sin(t*.46+j)*2))*s
			if ph=="drop_def":_kite(c,pos,Vector2.DOWN,7*s,2*s,_a(col,1.-p),_a(WHITE,.65*(1-p)))
			else:_glint(c,pos,4*s*(1-p),_a(col,1.-p),j*.34)
		return
	match id:
		231:_tail(c,ph,src,to,s,t,p,v,history,ctx)
		442:_head(c,ph,src,to,s,t,p,v,history,ctx)
		359:_hammer(c,ph,src,to,s,t,p,v,history,bool(ctx.get("airborne",false)))
		276:_power(c,ph,src,to,s,t,p,v,history,bool(ctx.get("airborne",false)))
		224:_horn(c,ph,src,to,s,t,p,v,history,ctx)
		229:_spin(c,ph,src,to,s,t,p,v,history,ctx)
		369:_turn(c,ph,src,to,s,t,p,v,history)
		282:_knock(c,ph,src,to,s,t,p,v,history,ctx)
		420:_ice(c,ph,src,to,s,t,p,v,history)

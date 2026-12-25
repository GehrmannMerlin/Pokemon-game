extends RefCounted
## Render-only: positions and event phase come from the real battle. All particles
## are deterministic; drawing a fade, miss or clash never settles a hit.
const ATLAS:Texture2D=preload("res://assets/effects/voice_vacuum_speed/motifs.png")
const ROSE=Color("#ea789c")
const PLUM=Color("#984d7a")
const BLUSH=Color("#ffc6cd")
const SHELL=Color("#fff4e0")
const HONEY=Color("#ffda90")
const STEEL=Color("#7190a4")
const SILK=Color("#cef0ed")
const PEARL=Color("#f6f7dc")
const GOLD=Color("#ffcc78")
const SILVER=Color("#d1e8fa")
const SMOKE=Color("#8d827d")
static func _col(c:Color,a:float)->Color:return Color(c,clampf(a,0,1))
static func _noise(i:int,j:int)->float:return fposmod(sin((i*37+j*67+2)*1.36)*2857.41,1.0)
static func _stamp(c:CanvasItem,id:int,o:Vector2,z:Vector2,angle:float=0,alpha:float=1.0)->void:
	if minf(z.x,z.y)<0.3 or alpha<0.008:return
	c.draw_set_transform(o,angle,Vector2.ONE)
	c.draw_texture_rect_region(ATLAS,Rect2(-z*0.5,z),Rect2(64*(id%4),64*floori(id/4.0),64,64),_col(Color.WHITE,alpha))
	c.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
static func _quad(c:CanvasItem,a:Vector2,b:Vector2,bb:Vector2,aa:Vector2,c1:Color,c2:Color)->void:
	c.draw_primitive(PackedVector2Array([a,b,bb,aa]),PackedColorArray([c1,c2,c2,c1]),PackedVector2Array())
static func _ray(c:CanvasItem,o:Vector2,v:Vector2,back:float,front:float,w:float,col:Color)->void:
	if minf(w,back+front)<0.1 or col.a<0.015:return
	var n:=v.orthogonal()*w
	_quad(c,o-v*back,o+n,o+v*front,o-n,col,col)
static func _line(c:CanvasItem,points:PackedVector2Array,col:Color,width:float)->void:
	if points.size()>1 and col.a>=0.01:c.draw_polyline(points,col,maxf(0.72,width),true)
static func _ellipse(c:CanvasItem,o:Vector2,r:Vector2,start:float,span:float,col:Color,w:float,rot:float=0)->void:
	var a:=PackedVector2Array()
	for j in range(21):a.append(o+(Vector2.from_angle(start+span*j/20.0)*r).rotated(rot))
	_line(c,a,col,w)
static func _curve(c:CanvasItem,pts:PackedVector2Array,width:float,col:Color)->void:
	if pts.size()<2:return
	var pieces:=pts.size()-1
	var last:=Vector2.ZERO
	for j in range(pieces):
		var v:=pts[j].direction_to(pts[j+1])
		if v.is_zero_approx():continue
		var f:=float(j)/pieces
		var g:=float(j+1)/pieces
		var nb:=v.orthogonal()
		var na:=(last+nb).normalized() if last!=Vector2.ZERO else nb
		_quad(c,pts[j]-na*width*(0.12+0.88*f),pts[j+1]-nb*width*(0.12+0.88*g),pts[j+1]+nb*width*(0.12+0.88*g),pts[j]+na*width*(0.12+0.88*f),_col(col,col.a*f),_col(col,col.a*g))
		last=nb
static func _diamonds(c:CanvasItem,o:Vector2,s:float,p:float,count:int,span:float,seedv:int,bright:Color,tint:Color,rot:float=0.0,aperture:float=TAU)->void:
	for j in range(count):
		var k:=_noise(j,seedv)
		var theta:=rot+aperture*((j+0.64*k+0.18)/count-0.5)
		var v:=Vector2.from_angle(theta)
		var q:=o+v*(4+p*span)*(0.55+k*0.45)*s
		_ray(c,q,v,(3+6*k)*(1-p)*s,(4+9*k)*(1-p)*s,(0.8+1.8*k)*(1-p)*s,_col(tint if j%3==0 else bright,(1-smoothstep(0.45,1.0,p))*0.91))
static func _dust(c:CanvasItem,o:Vector2,s:float,p:float,count:int,seedv:int)->void:
	for j in range(count):
		var k:=_noise(j,seedv)
		var side:=-1.0 if j%2==0 else 1.0
		var q:=o+Vector2(side*(7+(12+19*k)*p),-(2+11*k)*sin(p*PI))*s
		var r:=s*(1.3+3.2*k)*(1-p*0.72)
		c.draw_circle(q,r,_col(SMOKE,(1-p)*0.4),true,-1,true)
		_ray(c,q+Vector2(-r,-r),Vector2.RIGHT,r,r*1.7,0.65*r,_col(PEARL,(1-p)*0.69))
static func _fan(c:CanvasItem,a:Vector2,b:Vector2,s:float,t:float,p:float,v:Vector2,contour:PackedVector2Array)->void:
	var pts:=contour
	var span:=a.distance_to(b)
	if span<1:return
	if pts.size()<3:
		pts=PackedVector2Array()
		for j in range(25):pts.append(a+v.rotated(-0.56+1.12*j/24.0)*span)
	var last:=pts.size()-1
	# Narrow strips of pearly colour with gold piping, not closed circles.
	# Every vertex is interpolated from the real projected fan's angular stations.
	var gap:=clampf(21*s/maxf(span,1),0.055,0.27)
	for layer in range(3):
		var factor:=1.0-layer*gap
		var thickness:=minf(0.05,4.6*s/maxf(span,1.0))*(1-0.17*layer)
		var lace:=PackedVector2Array()
		var lace2:=PackedVector2Array()
		var prev:=a.lerp(pts[0],factor)
		var innerprev:=a.lerp(pts[0],factor-thickness*2.5)
		for j in range(1,pts.size()):
			var f:=float(j)/last
			var g:=float(j-1)/last
			var lip:=a.lerp(pts[j],factor)
			var cp:=sin(f*PI)
			var cp0:=sin(g*PI)
			var inner:=a.lerp(pts[j],factor-thickness*(1.1+1.4*cp))
			var k:=(1.0-0.21*layer)
			_quad(c,prev,lip,inner,innerprev,_col(ROSE,(0.22+0.51*cp0)*k),_col(ROSE,(0.22+0.51*cp)*k))
			if j==1:
				lace.append(prev);lace2.append(a.lerp(pts[0],factor-thickness*0.44))
			lace.append(lip);lace2.append(a.lerp(pts[j],factor-thickness*0.44))
			prev=lip;innerprev=inner
		_line(c,lace,_col(PLUM,0.75-layer*0.16),maxf(1.2,3.7*s-layer*0.35))
		_line(c,lace,_col(BLUSH if layer==1 else SHELL,0.97-layer*0.17),maxf(1,1.9*s-layer*0.25))
		if layer==0:_line(c,lace2,_col(HONEY,0.79),1.0*s)
	# Curling notes have real stems/linked beams. Only two hearts appear.
	for j in range(7):
		var f:=clampf((j+0.55+0.16*sin(t*6+j*2))/7,0.02,0.98)
		var idx:=clampi(roundi(f*last),0,last)
		var phase:=t*4.4+j*2.7
		var q:=a.lerp(pts[idx],1.0-gap*(0.24+1.91*_noise(j,19)))
		var size:=s*(14+7*_noise(j,116))*smoothstep(0,17*s,span)
		if j%3==1:_stamp(c,3,q,Vector2(size*0.63,size*0.66),sin(phase)*0.28,0.86)
		else:_stamp(c,0 if j%2 else 1,q,Vector2(size*(0.78+0.22*absf(cos(phase))),size),sin(phase)*0.46)
	for j in range(13):
		var idx:=clampi(roundi(_noise(j,10)*last),0,last)
		var f:=fposmod(t*0.7+_noise(j,342),1.0)
		var q:=a.lerp(pts[idx],1.0-gap*(0.12+2.8*f))
		var rr:=s*(2+5*sin(PI*f))
		_stamp(c,7,q,Vector2.ONE*rr,0.0,0.65*sin(PI*f))
static func _voice(c:CanvasItem,ph:String,a:Vector2,b:Vector2,s:float,t:float,p:float,v:Vector2,h:PackedVector2Array)->void:
	if ph=="flight" or ph=="clash":
		_fan(c,a,b,s,t,p,v,h);return
	if ph=="cast":
		for j in range(3):
			var side:=float(j-1)
			var q:=a+v*(6+13*p)*s+Vector2(side*(7+7*p),-6-13*p+4*side*side)*s
			_stamp(c,1 if j==1 else (3 if j==2 else 0),q,Vector2.ONE*(13+4*(1-absf(side)))*s,side*0.34+sin(t*8.0+j)*0.15,0.65+0.32*p)
		_ellipse(c,a,Vector2(12+7*p,9+7*p)*s,-0.8,1.6,_col(BLUSH,0.86),1.6*s,v.angle())
		return
	if ph!="hit":return
	var fade:=1.0-smoothstep(0.38,1.0,p)
	var radius:=(8+49*p)*s
	# Petals fold around the hit, leaving the target readable through the center.
	for j in range(7):
		var theta:=TAU*(j+0.16)/7+0.15*p
		var e:=Vector2.from_angle(theta)
		var q:=b+e*radius*(0.72+0.26*_noise(j,145))
		_stamp(c,2,q,Vector2(22+9*p,15+7*p)*s,theta+0.72+0.35*p,fade)
	for j in range(10):
		var k:=_noise(j,114)
		var q:=b+Vector2.from_angle(TAU*(j+0.42*k)/10)*s*(6+65*p)*(0.66+0.33*k)
		_stamp(c,7 if j%4 else 0,q,Vector2.ONE*(6+7*k)*s,j*0.68,fade)
	_stamp(c,7,b,Vector2(54*(1-p),50*(1-p))*s,0.13,fade)
	_diamonds(c,b,s,p,10,56,12,HONEY,BLUSH)
static func _vacuum(c:CanvasItem,ph:String,a:Vector2,b:Vector2,s:float,t:float,p:float,v:Vector2)->void:
	var n:=v.orthogonal()
	if ph=="cast":
		# Two short hooking knuckle sweeps, the lead knuckle accented in warm ivory.
		for j in range(2):
			var q:=a+v*s*(9+8*p-j*5)+n*s*(3*j-1.5)
			_ellipse(c,q,Vector2(9+6*p,12+6*p)*s,1.92+0.23*p,2.4,_col(STEEL,0.75-0.15*j),2.6*s,v.angle())
			_ellipse(c,q,Vector2(9+6*p,12+6*p)*s,2.0+0.23*p,2.05,_col(PEARL,0.91-0.15*j),1.3*s,v.angle())
		_stamp(c,5,a+v*(12+11*p)*s,Vector2(31,16)*s,v.angle(),0.9);return
	if ph=="flight" or ph=="clash":
		# A broad asymmetric, hollow crescent; no orb, even when held in a clash.
		var breathe:=1.0+0.045*sin(t*13)
		var reach:=minf(a.distance_to(b),51*s) if ph=="flight" else 49*s
		for j in range(6):
			var lateral:=float(j)-2.5
			var ends:=b+n*lateral*4.4*s-v*s*(6+1.7*absf(lateral))
			var ribbon:=PackedVector2Array()
			for k in range(7):
				var u:=k/6.0
				ribbon.append(ends-v*reach*(1-u)*(0.54+0.33*_noise(j,60))+n*s*sin(u*PI)*(3.4+lateral)*(1+0.35*sin(t*6+j)))
			_curve(c,ribbon,s*(0.5+0.8*_noise(j,62)),_col(SILK if j%2==0 else STEEL,0.8))
		_stamp(c,4,b-v*s*1.8,Vector2(37,53)*s*breathe,v.angle()+0.045*sin(t*8))
		_stamp(c,4,b-v*s*6.5+n*s*0.8,Vector2(25,43)*s*breathe,v.angle()-0.05,0.48)
		for j in range(6):
			var u:=fposmod(t*2+_noise(j,246),1.0)
			var q:=b-v*s*(6+u*31)+n*s*(j-2.5)*(3.1+1.4*u)
			_ray(c,q,v,4.2*s*(1-u),2.0*s,0.9*s,_col(PEARL,(1-u)*0.87))
		return
	if ph!="hit":return
	var fade:=1.0-smoothstep(0.30,1.0,p)
	# A three-frame bright pinch opens to a curved pressure curtain and dust.
	_stamp(c,7,b,Vector2(38*(1-p),56*(1-p))*s,v.angle()+0.04,fade)
	for j in range(3):
		var speed:=(10+38*p-j*4)*s
		var ridge:=PackedVector2Array()
		var lower:=PackedVector2Array()
		for k in range(21):
			var theta:=lerpf(-1.13,1.01,k/20.0)
			var e:=v.rotated(theta)
			ridge.append(b+e*speed)
			lower.append(b+e*(speed-s*(2.4+3.3*sin(k*PI/20.0))*(1-p)))
			if k>0:_quad(c,ridge[k-1],ridge[k],lower[k],lower[k-1],_col(SILK,0.16*fade),_col(SILK,0.16*fade))
		_line(c,ridge,_col(STEEL,0.67*fade/(1+0.36*j)),2.1*s)
		_line(c,ridge,_col(PEARL,0.85*fade/(1+0.3*j)),0.95*s)
	for j in range(5):
		var k:=_noise(j,19)
		var e:=v.rotated(-1.51+(j+k*0.6)*0.62)
		var q:=b+e*(12+30*p)*(0.71+0.29*k)*s
		_stamp(c,5,q,Vector2(20,10)*s,e.angle()+0.18,fade*0.78)
	_diamonds(c,b,s,p,12,62,102,PEARL,SILK,v.angle(),3.1)
	_dust(c,b+Vector2.DOWN*13*s,s*0.8,p,7,63)

## Draw the real current caster frame. Offsets are scaled and anchored to the
## fighter's projected FOOT, exactly like its live sprite (never a fixed species).
static func draw_afterimages(c:CanvasItem,texture:Texture2D,source:Rect2,relative_dest:Rect2,projected_feet:PackedVector2Array,flip_h:bool=false,opacity:float=1.0)->void:
	if not texture or projected_feet.size()<3 or relative_dest.size.x<=0 or relative_dest.size.y<=0:return
	var tail:=projected_feet.size()-1
	var distance:=0.0
	var places:=PackedVector2Array()
	var last:=projected_feet[tail]
	var min_gap:=maxf(6.0,relative_dest.size.x*0.15)
	var goal:=min_gap
	for i in range(tail-1,-1,-1):
		var q:=projected_feet[i]
		distance+=last.distance_to(q)
		if distance>=goal:
			places.append(q)
			goal=distance+min_gap
			if places.size()==3:break
		last=q
	for j in range(places.size()-1,-1,-1):
		var op:=(0.46-0.11*j)*opacity
		var dr:=Rect2(places[j]+relative_dest.position,relative_dest.size)
		if flip_h:
			c.draw_set_transform(dr.get_center(),0.0,Vector2(-1,1))
			dr=Rect2(-dr.size*0.5,dr.size)
		c.draw_texture_rect_region(texture,dr,source,_col(Color("#ecdbee") if j==2 else (Color("#f7ddb4") if j==1 else Color("#d8ecff")),op))
		if flip_h:c.draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)
## Extreme Speed is now an instantaneous relocation followed by five real
## single-settlement strikes. Only local FX around the actual departure/landing
## points, never an interpolation between the two separated positions.
static func _speed_transfer(c:CanvasItem,ph:String,o:Vector2,s:float,p:float,v:Vector2)->void:
	var departing:=ph=="warp_out"
	var n:=v.orthogonal()
	var alpha:=1.0-smoothstep(0.63,1.0,p)
	var pulse:=lerpf(1.0,0.095,p) if departing else lerpf(0.19,1.42,p)
	var foot:=o+Vector2.DOWN*11*s
	# Flattened pressure rim stays under the original or actual landing sprite.
	for j in range(2):
		var radius:=(20-6*j)*s*pulse
		_ellipse(c,foot,Vector2(radius,radius*0.36),0.17+j*PI,2.64,_col(STEEL,alpha*0.68),s*2.8)
		_ellipse(c,foot,Vector2(radius,radius*0.36),0.17+j*PI,2.64,_col(PEARL if j else GOLD,alpha*0.98),s*1.65)
	# A local white slit contracts at departure; a short, vertical white-gold
	# apparition fans out at the landing. Neither stretches towards the other end.
	var core:=sin(PI*pow(p,0.7)) if departing else 1.0-smoothstep(0.06,0.85,p)
	var height:=s*(18+30*core)
	var width:=s*(2.0+6*core)
	_ray(c,o,Vector2.UP,height*0.45,height*0.65,width,_col(GOLD,alpha*core*0.82))
	_ray(c,o,Vector2.UP,height*0.36,height*0.59,width*0.38,_col(SHELL,alpha*core))
	# Scatter compact pixel fragments close to the caster silhouette, deliberately
	# not a moving line of particles. The real sprite opacity is owned by battle.
	for j in range(13):
		var k:=_noise(j,417 if departing else 418)
		var theta:=TAU*(j+0.55*k)/13
		var off:=Vector2.from_angle(theta)*Vector2(1.06,1.0)
		var extent:=(8+24*p)*(0.52+0.48*k)*s
		var q:=o+off*extent+n*(j%3-1)*(1+2*p)*s
		var live:=alpha*(0.44+0.56*k)*(0.45+0.55*sin(p*PI))
		var size:=s*(1.3+2.6*k)*(1.0-p*0.65)
		c.draw_rect(Rect2(q-Vector2(size,size)*0.5,Vector2(size,size)),_col(SHELL if j%3 else GOLD,live))
		if j%3==0:_ray(c,q,off,5*s*(1-p),2*s,size*0.45,_col(SILVER,live*0.7))
	# Arrival is a distinct brief flash/ground ring, not a substitute hit spark.
	if not departing:_stamp(c,7,o,Vector2(32,43)*s*(0.5+0.5*core),0.0,core*0.91)

## Each attack gets one concise alternating directional arc + single focal
## impact. No autonomous particles causing damage or fake repeated contacts.
static func _speed_combo_hit(c:CanvasItem,stage:int,_a:Vector2,b:Vector2,s:float,p:float,v:Vector2)->void:
	var odd:=stage%2==1
	var k:=1.0 if odd else -1.0
	var rot:float=[-0.49,0.63,-0.91,0.28][stage-1]
	var axis:=v.rotated(rot)
	var tangent:=axis.orthogonal()
	var fade:=1.0-smoothstep(0.24,1.0,p)
	var strength:=1.08 if stage==4 else 1.0
	# Thick silver slash with a narrow white interior; each strike is pinned
	# within a target-sized radius of the real damage event.
	var radius:=(12+21*p)*s*strength
	var shift:=b+v*s*(1+3*p)+tangent*k*s*(4-3*p)
	var outer:=PackedVector2Array()
	var inner:=PackedVector2Array()
	for j in range(16):
		var f:=j/15.0
		var theta:=(-1.3+2.60*f)*k
		var d:=Vector2.from_angle(theta)
		var edge:=(d*Vector2(radius*0.66,radius)).rotated(axis.angle())
		outer.append(shift+edge)
		inner.append(shift+edge*(1.0-sin(PI*f)*(0.25+0.18*(1-p))))
		if j>0:
			_quad(c,outer[j-1],outer[j],inner[j],inner[j-1],_col(GOLD if stage%2==0 else SILVER,fade*0.9),_col(SILVER if stage%2==0 else GOLD,fade*0.93))
	_line(c,outer,_col(STEEL,fade*0.55),s*2.3)
	_line(c,outer,_col(SHELL,fade*0.99),s*1.2)
	# Reuse the sharp Extreme Speed flash with a tighter alternating tilt.
	var flare:=(1.0-smoothstep(0.30,1.0,p))*strength
	_stamp(c,6,b,Vector2(48,41)*s*flare,axis.angle(),fade)
	_stamp(c,7,b,Vector2(27,25)*s*flare,axis.angle()+0.18,fade)
	_diamonds(c,b,s*strength,p,7,34,stage+71,PEARL,GOLD,axis.angle()+k*0.25)
	# Two slender tangential streaks travel only across the local contact.
	for j in range(2):
		var q:=b-axis*(7+15*p)*s+tangent*k*(8+j*3)*s
		_ray(c,q,axis,(7+7*j)*(1-p)*s,7*s*(1-p),s*(0.72+0.31*j),_col(SILVER if j else GOLD,fade))
static func _speed(c:CanvasItem,ph:String,a:Vector2,b:Vector2,s:float,_t:float,p:float,v:Vector2,_history:PackedVector2Array)->void:
	if ph=="cast":
		# Brief compression at the caster, before disappearing.
		var radius:=s*(23-9*p)
		var foot:=a+Vector2.DOWN*10*s
		for j in range(2):
			_ellipse(c,foot,Vector2(radius*(1-0.21*j),radius*(0.28+0.07*j)),0.15+PI*j,2.6,_col(PEARL if j else GOLD,0.84),s*(1.9-0.38*j))
		for j in range(5):
			var d:=Vector2.from_angle(j*TAU/5)
			var q:=a+d*s*(17-10*p)
			_ray(c,q,-d,s*(5+5*_noise(j,11)),2*s,s*(0.62+0.40*p),_col(GOLD if j%2 else SILVER,0.78))
		return
	if ph in ["warp_out","warp_in"]:
		_speed_transfer(c,ph,a if ph=="warp_out" else b,s,p,v)
		return
	if ph in ["hit_1","hit_2","hit_3","hit_4"]:
		_speed_combo_hit(c,int(ph.substr(4)),a,b,s,p,v)
		return
	# No legacy dash trails; the movement is one instantaneous state change.
	if ph not in ["hit","hit_5"]:return
	if ph=="hit_5":s*=1.25
	var fade:=1.0-smoothstep(0.4,1.0,p)
	# One directional collision, not electricity; asymmetry follows the real dash.
	for j in range(2):
		var r:=(9+(42+12*j)*p)*s
		_ellipse(c,b+v*(3+5*p)*s,Vector2(r*0.44,r),0.2+j*PI,2.5,_col(SILVER if j else GOLD,0.71*fade),s*(2.1-j*0.7),v.angle()-0.23)
	for j in range(12):
		var k:=_noise(j,70)
		var e:=v.rotated((j+0.55*k)/12*TAU+0.12)
		var directional:=0.52+0.48*absf(e.dot(v))
		var length:=s*(25+33*k)*directional*(1-p)
		var q:=b+e*(4+40*p)*s*(0.7+0.3*k)
		_ray(c,q,e,3*s,length,s*(1.4+3.1*k)*(1-p*0.6),_col(GOLD if j%2 else SILVER,fade))
		_ray(c,q+e*0.5*s,e,2*s,length*0.85,s*(0.65+1.1*k)*(1-p*0.6),_col(SHELL,fade))
	_stamp(c,6,b,Vector2(76*(1-p),70*(1-p))*s,v.angle()+0.02,fade)
	_stamp(c,7,b,Vector2(38,42)*s*(1-p),v.angle()-0.19,fade)
	_diamonds(c,b,s,p,15,87,71,PEARL,GOLD,v.angle()+0.15)
	_dust(c,b+Vector2.DOWN*17*s,s,p,9,76)
static func draw_fx(c:CanvasItem,id:int,phase:String,from:Vector2,to:Vector2,scale_factor:float,age_ticks:int,progress:float,direction:Vector2,history:PackedVector2Array=PackedVector2Array())->void:
	var s:=maxf(0.035,scale_factor)*3.0
	var t:=age_ticks/60.0
	var p:=clampf(progress,0,1)
	var v:=direction.normalized()
	if v.is_zero_approx():v=from.direction_to(to)
	if v.is_zero_approx():v=Vector2.RIGHT
	if phase=="miss":
		# Small vanishing traces only, intentionally no target impact or screen flash.
		if id==574:_stamp(c,2,to,Vector2(12,9)*s,0.4+p,0.52*(1-p))
		if id==410:_stamp(c,5,to,Vector2(18,9)*s,v.angle(),0.55*(1-p))
		return
	match id:
		574:_voice(c,phase,from,to,s,t,p,v,history)
		410:_vacuum(c,phase,from,to,s,t,p,v)
		245:_speed(c,phase,from,to,s,t,p,v,history)

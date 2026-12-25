extends RefCounted
## Cosmetic seals only. Their world-plane area is independent of the native
## Frenzy Plant collision enclosure (and never influences damage or collision).
## In edge/corner positions, adapt radius to actual disk∩floor area.
const AREA_SHARE:=0.355
const INTEGRATION_SLICES:=96
const WARM:=Color("#c6e68d")
const WARM_LIGHT:=Color("#fff0ae")
const JADE:=Color("#74d9a2")
const JADE_LIGHT:=Color("#cef7aa")
const DARK:=Color("#3b7754")
static func _c(color:Color,a:float)->Color:return Color(color,clampf(a,0,1))
static func disk_floor_fraction(center:Vector2,radius:float,floor_rect:Rect2)->float:
	# Midpoint chord integral in world space. Clip both horizontal extent and
	# vertical chord to the actual playable floor, not the projected screen.
	if radius<=0 or floor_rect.get_area()<=0:return 0.0
	var x0:=maxf(center.x-radius,floor_rect.position.x)
	var x1:=minf(center.x+radius,floor_rect.end.x)
	if x1<=x0:return 0.0
	var span:=x1-x0
	var dx:=span/INTEGRATION_SLICES
	var area:=0.0
	for j in range(INTEGRATION_SLICES):
		var x:=x0+(j+0.5)*dx
		var h:=sqrt(maxf(0,radius*radius-(x-center.x)*(x-center.x)))
		var lo:=maxf(floor_rect.position.y,center.y-h)
		var hi:=minf(floor_rect.end.y,center.y+h)
		area+=maxf(0.0,hi-lo)*dx
	return clampf(area/floor_rect.get_area(),0.0,1.0)
static func radius_for_floor(center:Vector2,floor_rect:Rect2)->float:
	if floor_rect.get_area()<=0:return 0.0
	var lo:=sqrt(floor_rect.get_area()*AREA_SHARE/PI)*0.985
	var hi:=maxf(maxf(center.distance_to(floor_rect.position),center.distance_to(floor_rect.end)),maxf(center.distance_to(Vector2(floor_rect.position.x,floor_rect.end.y)),center.distance_to(Vector2(floor_rect.end.x,floor_rect.position.y))))
	for i in range(16):
		var mid:=(lo+hi)*0.5
		if disk_floor_fraction(center,mid,floor_rect)<AREA_SHARE:lo=mid
		else:hi=mid
	return hi
static func _clip_segment(a:Vector2,b:Vector2,r:Rect2)->PackedVector2Array:
	# Liang-Barsky clip against the authentic floor. Segments outside the
	# rectangle do not appear on spectator stands or the arena perimeter.
	var delta:=b-a
	var lower:=0.0
	var upper:=1.0
	var p:=PackedFloat32Array([-delta.x,delta.x,-delta.y,delta.y])
	var q:=PackedFloat32Array([a.x-r.position.x,r.end.x-a.x,a.y-r.position.y,r.end.y-a.y])
	for i in range(4):
		if absf(p[i])<=0.00001:
			if q[i]<0.0:return PackedVector2Array()
			continue
		var t:=q[i]/p[i]
		if p[i]<0:lower=maxf(lower,t)
		else:upper=minf(upper,t)
		if lower>upper:return PackedVector2Array()
	return PackedVector2Array([a+delta*lower,a+delta*upper])
static func _point(view,p:Vector2)->Vector2:
	return p if view==null else view.screen_point(p,1.0)
static func _poly(c:CanvasItem,view,world:PackedVector2Array,r:Rect2,col:Color,w:float,close:bool=false)->void:
	if world.size()<2 or col.a<.012:return
	# Gather contiguous inside runs, reducing draw calls while preserving
	# clean thin channels at the exact projected field boundary.
	var run:=PackedVector2Array()
	if view==null:w*=3.0
	var segments:=world.size() if close else world.size()-1
	for j in range(segments):
		var a:=world[j]
		var b:=world[(j+1)%world.size()]
		var q:=_clip_segment(a,b,r)
		if q.is_empty():
			if run.size()>=2:c.draw_polyline(run,col,w,true)
			run.clear()
			continue
		var p0:Vector2=_point(view,q[0])
		var p1:Vector2=_point(view,q[1])
		if not run.is_empty() and run[-1].distance_squared_to(p0)>0.02:
			if run.size()>=2:c.draw_polyline(run,col,w,true)
			run.clear()
		if run.is_empty():run.append(p0)
		run.append(p1)
	if run.size()>=2:c.draw_polyline(run,col,w,true)
static func _ring(c:CanvasItem,view,center:Vector2,radius:float,start:float,span:float,floor_rect:Rect2,col:Color,w:float)->void:
	if radius<.1:return
	var pts:=PackedVector2Array()
	var steps:=clampi(ceili(absf(span)*radius/24.0),12,160)
	for j in range(steps+1):pts.append(center+Vector2.from_angle(start+span*j/steps)*radius)
	_poly(c,view,pts,floor_rect,col,w,false)
static func _clip_polygon(poly:PackedVector2Array,r:Rect2)->PackedVector2Array:
	var result:=poly
	for edge in range(4):
		if result.is_empty():return result
		var src:=result
		result=PackedVector2Array()
		var axis:=floori(edge/2.0)
		var bound:float=(r.position if edge%2==0 else r.end)[axis]
		for j in range(src.size()):
			var a:=src[j]
			var b:=src[(j+1)%src.size()]
			var ia:=a[axis]>=bound if edge%2==0 else a[axis]<=bound
			var ib:=b[axis]>=bound if edge%2==0 else b[axis]<=bound
			if ia:result.append(a)
			if ia!=ib:
				var denom:=b[axis]-a[axis]
				if absf(denom)>0.00001:result.append(a.lerp(b,(bound-a[axis])/denom))
	return result
static func _fill(c:CanvasItem,view,world:PackedVector2Array,r:Rect2,col:Color)->void:
	if col.a<.008:return
	var clipped:=_clip_polygon(world,r)
	if clipped.size()<3:return
	var p:=PackedVector2Array()
	for q in clipped:p.append(_point(view,q))
	# Tiny, clipped triangles are skipped to avoid zero-area triangulation;
	# all source shapes are convex, and clipping preserves convexity.
	for j in range(1,p.size()-1):
		if absf((p[j]-p[0]).cross(p[j+1]-p[0]))<.04:continue
		c.draw_primitive(PackedVector2Array([p[0],p[j],p[j+1]]),PackedColorArray([col,col,col]),PackedVector2Array())
static func _channel(c:CanvasItem,view,o:Vector2,r0:float,r1:float,a:float,span:float,rect:Rect2,col:Color)->void:
	var count:=maxi(5,ceili(absf(span)*r1/62.0))
	for j in range(count):
		var v0:=Vector2.from_angle(a+span*j/count)
		var v1:=Vector2.from_angle(a+span*(j+1)/count)
		_fill(c,view,PackedVector2Array([o+v0*r0,o+v1*r0,o+v1*r1,o+v0*r1]),rect,col)
static func _leaf(c:CanvasItem,view,o:Vector2,axis:Vector2,length:float,w:float,rect:Rect2,color:Color,bright:Color,alpha:float)->void:
	var n:=axis.orthogonal()
	var tip:=o+axis*length
	var p0:=o+axis*length*.46+n*w
	var p1:=o+axis*length*.72+n*w*.65
	var p2:=o+axis*length*.73-n*w*.67
	var p3:=o+axis*length*.38-n*w*.78
	var outline:=PackedVector2Array([o,p0,p1,tip,p2,p3])
	_fill(c,view,outline,rect,_c(color,.18*alpha))
	_poly(c,view,outline,rect,_c(color,.86*alpha),1.25,true)
	_poly(c,view,PackedVector2Array([o,o+axis*length*.57+n*w*.12,tip]),rect,_c(bright,.89*alpha),.93)
	_poly(c,view,PackedVector2Array([o+axis*length*.24,p0]),rect,_c(color,.66*alpha),.75)
	_poly(c,view,PackedVector2Array([o+axis*length*.40,p2]),rect,_c(color,.66*alpha),.75)
static func _fork(c:CanvasItem,view,o:Vector2,axis:Vector2,length:float,rect:Rect2,bright:Color,base:Color,alpha:float)->void:
	# Forked leaf veins evoke the original magic seal's wood glyphs.
	var n:=axis.orthogonal()
	var end:=o+axis*length
	var joint:=o+axis*length*.42
	_poly(c,view,PackedVector2Array([o,joint,end]),rect,_c(bright,.79*alpha),1.55)
	for side in [-1.0,1.0]:
		var branch:Vector2=joint+axis*length*.28+n*length*.21*side
		_poly(c,view,PackedVector2Array([joint,branch,end+n*length*.26*side]),rect,_c(base,.76*alpha),1.3)
		_leaf(c,view,branch,axis.rotated(side*.57),length*.39,length*.09,rect,base,bright,alpha)
static func _seal(c:CanvasItem,view,center:Vector2,rect:Rect2,radius:float,t:float,p:float,fade:float,is_caster:bool)->void:
	if radius<=0 or fade<=.01:return
	var base:=WARM if is_caster else JADE
	var bright:=WARM_LIGHT if is_caster else JADE_LIGHT
	var turn:=0.0 if is_caster else PI/12
	var alpha:=fade*(.52+.48*smoothstep(0,.2,p))
	# The physical-sized outer ring is always present (brightness, not radius,
	# animates), so each completed seal has the specified usable footprint.
	var w:=1.65 if view==null else clampf(float(view.screen_scale(center))*4.9,1.25,2.65)
	_ring(c,view,center,radius,0,TAU,rect,_c(base,.89*alpha),w)
	_ring(c,view,center,radius*.985,0,TAU,rect,_c(bright,.76*alpha),w*.67)
	_ring(c,view,center,radius*.76,0,TAU,rect,_c(base,.47*alpha),w*.75)
	_ring(c,view,center,radius*.72,0,TAU,rect,_c(base,.33*alpha),w*.67)
	_ring(c,view,center,radius*.435,0,TAU,rect,_c(base,.74*alpha),w*.73)
	# Distinct leaf garlands/segmentation for the two centers: a warm solid
	# outer trim and a jade broken inner trim remain legible where they overlap.
	for j in range(12):
		var a:=j*TAU/12+turn
		var u:=Vector2.from_angle(a)
		var arc_start:=a+.055
		var arc_span:=TAU/12-.11
		_channel(c,view,center,radius*.92,radius*.97,arc_start,arc_span,rect,_c(base,.080*alpha))
		_ring(c,view,center,radius*.92,arc_start,arc_span,rect,_c(bright,.68*alpha),w*.72)
		_ring(c,view,center,radius*.79,arc_start+.038,arc_span*.75,rect,_c(base,.57*alpha),w*.71)
		var p0:=center+u*radius*.95
		var p1:=center+u*radius*.78
		_poly(c,view,PackedVector2Array([p0,p1]),rect,_c(base,.46*alpha),w*.6)
		# Outer paired leaves laid tangentially along the world-space ring.
		for side in [-1.0,1.0]:
			var start:Vector2=center+u*radius*.856-u.orthogonal()*side*radius*.016
			var axis:Vector2=u.orthogonal()*side
			_leaf(c,view,start,axis.rotated(-side*.24),radius*.092,radius*.023,rect,base,bright,alpha)
		if j%3==0:
			# Pronounced branching medallions on four directions. Since each
			# ring is centered at its actor, even clipped portions read as a
			# separate spell design, not a large collision area.
			_fork(c,view,center+u*radius*.10,u,radius*.31,rect,bright,base,alpha)
			_fork(c,view,center+u*radius*.46,u,radius*.23,rect,bright,base,alpha*.88)
		if j%2==0:
			var q0:=center+u*radius*.54
			var len_:=radius*.082
			var n:=u.orthogonal()
			_poly(c,view,PackedVector2Array([q0-u*len_*.43,q0+n*len_*.25,q0+u*len_*.50,q0-n*len_*.25]),rect,_c(bright,.67*alpha),1.25,true)
		# Short moving glow segments slide around the original arc without a
		# spinning loader icon or filling the floor with opaque light.
		var f:=fposmod(t*.68+j*.131,1.0)
		var theta:=a+arc_span*f
		_ring(c,view,center,radius*.987,theta,minf(.09,arc_span*.16),rect,_c(bright,.76*alpha),w*.94)
	# Center rosette, completely planar; does not occlude the real sprite.
	_ring(c,view,center,radius*.10,0,TAU,rect,_c(bright,.90*alpha),w*.80)
	for j in range(4):
		var d:=Vector2.from_angle(j*PI/2+turn)
		_leaf(c,view,center+d*radius*.012,d,radius*.076,radius*.014,rect,base,bright,alpha)
static func draw_large_sigils(c:CanvasItem,view,caster:Vector2,target:Vector2,floor_rect:Rect2,age_ticks:int,progress:float,fade:float=1.0)->void:
	if floor_rect.get_area()<=0 or fade<=0.01:return
	var t:=float(age_ticks)/60.0
	var p:=clampf(progress,0,1)
	# Actual world-center positions; each ring independently satisfies area.
	var rc:=radius_for_floor(caster,floor_rect)
	var rt:=radius_for_floor(target,floor_rect)
	_seal(c,view,caster,floor_rect,rc,t,p,clampf(fade,0,1),true)
	_seal(c,view,target,floor_rect,rt,t,p,clampf(fade,0,1),false)

## Layered, perspective-like weapon model. All vertices attach to one rigid blade;
## its pommel stays near the caster while the blade swings through the ground-facing plane.
extends RefCounted
const IVORY=Color("#fffee7")
const GOLD=Color("#ffd575")
const PALE=Color("#fff2bf")
const EDGE=Color("#ac7954")
const STEEL=Color("#a5b9c7")
static func _a(col:Color,w:float)->Color:return Color(col,clampf(w,0,1))
static func _tri(c:CanvasItem,a:Vector2,b:Vector2,d:Vector2,col:Color)->void:
	if col.a<.002 or absf((b-a).cross(d-a))<.02:return
	c.draw_primitive(PackedVector2Array([a,b,d]),PackedColorArray([col]),PackedVector2Array())
static func _glint(c:CanvasItem,o:Vector2,u:Vector2,r:float,col:Color)->void:
	var n:=u.orthogonal();var w:=r*.13
	_tri(c,o+u*r,o+n*w,o-n*w,col);_tri(c,o-u*r,o-n*w,o+n*w,col)
	_tri(c,o+n*r*.76,o-u*w,o+u*w,col);_tri(c,o-n*r*.76,o+u*w,o-u*w,col)
static func _line(c:CanvasItem,line:PackedVector2Array,col:Color,w:float)->void:
	if line.size()>1 and col.a>.005:c.draw_polyline(line,col,maxf(.7,w),true)
static func _oval(c:CanvasItem,o:Vector2,r:Vector2,ang:float,st:float,span:float,col:Color,w:float)->void:
	var line:=PackedVector2Array()
	for j in range(41):line.append(o+(Vector2.from_angle(st+span*j/40.)*r).rotated(ang))
	_line(c,line,col,w)
static func _sword(c:CanvasItem,guard:Vector2,tip:Vector2,width:float,alpha:float,clock:float,ghost:=false)->void:
	var u:=guard.direction_to(tip);var n:=u.orthogonal();var z:=guard.distance_to(tip)
	if z<1 or alpha<.008:return
	var shoulder:=guard+u*z*.12;var middle:=guard+u*z*.64;var root:=guard+u*z*.025
	var a:=shoulder+n*width;var b:=shoulder-n*width*.84;var aa:=middle+n*width*.53;var bb:=middle-n*width*.44
	if ghost:
		_tri(c,guard,a,tip,_a(GOLD,alpha));_tri(c,guard,tip,b,_a(IVORY,alpha*.86));return
	# Outer bloom is translucent, while the bevel has separate gold, silver and ivory planes.
	_tri(c,guard-n*width*1.70,guard+n*width*1.70,tip+u*8.,_a(GOLD,alpha*.14))
	_tri(c,guard-n*width*1.36,guard+n*width*1.36,tip+u*3.,_a(GOLD,alpha*.27))
	var ridge:=shoulder+n*width*.09;var knee:=middle-n*width*.04
	_tri(c,root,a,ridge,_a(PALE,alpha));_tri(c,root,ridge,b,_a(EDGE,alpha))
	_tri(c,a,aa,ridge,_a(IVORY,alpha));_tri(c,aa,knee,ridge,_a(PALE,alpha))
	_tri(c,ridge,knee,bb,_a(STEEL,alpha));_tri(c,ridge,bb,b,_a(GOLD,alpha))
	_tri(c,aa,tip,knee,_a(IVORY,alpha));_tri(c,knee,tip,bb,_a(GOLD,alpha))
	c.draw_line(root,a,_a(IVORY,alpha),maxf(1.,width*.10),true)
	_line(c,PackedVector2Array([a,aa,tip]),_a(IVORY,alpha),maxf(.8,width*.085))
	_line(c,PackedVector2Array([b,bb,tip]),_a(PALE,alpha),maxf(.8,width*.068))
	c.draw_line(ridge,knee,_a(IVORY,alpha),maxf(1.,width*.089),true)
	# A narrow inlaid fuller and alternating bevel marks, tapering into the blade's tip.
	for j in 4:
		var p0:=root+u*z*(.15+j*.099);var rr:=width*(.21-j*.025)
		_tri(c,p0-u*rr*1.85,p0+n*rr,p0+u*rr*1.85,_a(EDGE,alpha*.78));_tri(c,p0-u*rr*1.85,p0+u*rr*1.85,p0-n*rr,_a(IVORY,alpha))
	# Open-wing pommel guard: bent quillons with polished upper faces.
	for side in [-1,1]:
		var g0:Vector2=guard+n*width*.32*side;var g1:Vector2=guard+n*width*2.08*side-u*width*.24
		var g2:Vector2=guard+n*width*2.71*side-u*width*1.07;var g3:Vector2=g1+u*width*.55
		_tri(c,g0-u*width*.23,g1,g3,_a(PALE,alpha))
		_tri(c,g0-u*width*.23,g3,g0+u*width*.49,_a(EDGE,alpha))
		_tri(c,g1,g2,g3,_a(GOLD,alpha));c.draw_line(g1,g2,_a(IVORY,alpha),maxf(1.,width*.11),true)
	var h0:=guard-u*width*.42;var h1:=guard-u*width*2.18;var hw:=n*width*.29
	_tri(c,h0-hw,h1-hw,h1+hw,_a(EDGE,alpha));_tri(c,h0-hw,h1+hw,h0+hw,_a(GOLD,alpha))
	for k in 4:
		var cc:=h0.lerp(h1,k/4.);c.draw_line(cc-hw,cc+hw-u*width*.13,_a(PALE,alpha),maxf(1.,width*.115),true)
	var gem:=h1-u*width*.27
	_tri(c,gem-u*width*.57,gem+n*width*.39,gem+u*width*.42,_a(IVORY,alpha))
	_tri(c,gem-u*width*.57,gem+u*width*.42,gem-n*width*.39,_a(GOLD,alpha))
	_glint(c,guard,n,width*(.89+.17*sin(clock*.20)),_a(IVORY,alpha))
static func _h(i:int,s:int)->float:return fposmod(sin(i*89.17+s*52.03+1.97)*4173.17,1.)

const CUT_ANG := 1.01
static func _basis(ground:Vector2,v:Vector2,s:float,ctx:Dictionary)->Array[Vector2]:
	# Runtime provides true projected world endpoints for the full affected radius.
	# Fallback is useful for previews and old callers that only have the outline.
	var fwd:Vector2=ctx.get("forward_ground",ground)
	var flank:Vector2=ctx.get("side_ground",ground)
	fwd-=ground;flank-=ground
	if fwd.length()<1.:
		var major:=106.*s;var minor:=53.*s
		var hull:PackedVector2Array=ctx.get("outline",PackedVector2Array())
		for q in hull:major=maxf(major,absf(q.x-ground.x));minor=maxf(minor,absf(q.y-ground.y))
		fwd=v.normalized()*major
		flank=v.orthogonal().normalized()*Vector2(major,minor)
	if flank.length()<1.:flank=fwd.orthogonal()*.7
	return [fwd,flank]

static func blade_pose(src:Vector2,ground:Vector2,v:Vector2,s:float,p:float,phase:String,ctx:Dictionary)->Dictionary:
	# Hilt, including its pommel, stays at the caster's body height.
	# Condense ahead; draw back to a shoulder-height side; swing in the facing plane.
	var basis:=_basis(ground,v,s,ctx)
	var fwd:=basis[0];var flank:=basis[1]
	var fore:=fwd.normalized()
	var form:=smoothstep(.07,.84,p) if phase=="warn" else 1.
	var sweep:=smoothstep(.04,.91,p) if phase=="swing" else (1. if phase=="after" else 0.)
	var theta:=(-CUT_ANG*smoothstep(.62,1.,p) if phase=="warn" else lerpf(-CUT_ANG,CUT_ANG,sweep))
	# Both angles live in the arena ground plane rather than the UI plane.
	var axis:=fwd*cos(theta)+flank*sin(theta)
	var u:=axis.normalized()
	var reach:=clampf(axis.length()*.94,106.*s,388.*s)
	# Physical length includes hilt. The blade itself extends almost a whole radius.
	var width0:=clampf(reach*.072,5.*s,28.*s);var width:=width0*(.20+.80*form)
	var length0:=reach*.81*(.075+.925*form)
	var hand:=src+fore*8.*s+u*2.*s
	var guard:=hand+u*width*2.54
	var tip:=guard+u*length0
	var alpha:=smoothstep(.015,.28,form)
	if phase=="after":alpha*=1.-smoothstep(.03,.70,p)
	return {"pommel":hand,"guard":guard,"tip":tip,"width":width,"form":form,"alpha":alpha,"theta":theta,"axis":axis,"u":u,"sweep":sweep,"reach":reach}

static func _slash_wake(c:CanvasItem,src:Vector2,g:Vector2,v:Vector2,s:float,p:float,phase:String,ctx:Dictionary)->void:
	# A smooth golden-white pressure sheet spans the already-traversed part of the
	# actual blade-tip arc. Unlike multiple flying copies, it is rooted to the same
	# moving hilt and reads as one broad, physical sword stroke.
	if phase=="warn":return
	var end:=p if phase=="swing" else 1.
	var begin:=maxf(0.,end-.35) if phase=="swing" else minf(.96,.56+p*.40)
	if end-begin<.009:return
	var fade:=1. if phase=="swing" else 1.-smoothstep(.16,.88,p)
	var prev:Dictionary={}
	for j in range(31):
		var q:=float(j)/30.
		var pose:=blade_pose(src,g,v,s,lerpf(begin,end,q),"swing",ctx)
		var h:Vector2=pose.guard;var tip:Vector2=pose.tip;var axis:Vector2=pose.u
		var inner:=h.lerp(tip,.25)
		var edge:=tip+axis*3.*s
		var lip:=tip-axis*4.*s
		var al:=fade*pow(q,.85)
		if not prev.is_empty():
			_tri(c,prev.inner,inner,edge,_a(GOLD,.15*al));_tri(c,prev.inner,edge,prev.edge,_a(PALE,.19*al))
			_tri(c,prev.lip,lip,edge,_a(IVORY,.95*al));_tri(c,prev.lip,edge,prev.edge,_a(GOLD,.89*al))
		prev={"inner":inner,"edge":edge,"lip":lip}

static func _field(c:CanvasItem,hull:PackedVector2Array,g:Vector2,s:float,intensity:float,p:float,phase:String)->void:
	if hull.size()<3:return
	var line:=hull.duplicate();line.append(hull[0])
	# Use the physical caster centre, not the clipping polygon's geometric centroid.
	# It is always inside its own disk. At corners this avoids a drifting origin.
	for j in hull.size():
		_tri(c,g,hull[j],hull[(j+1)%hull.size()],_a(GOLD,intensity*.071))
	var width:=maxf(.8,2.*s)
	_line(c,line,_a(GOLD,intensity*.76),width)
	for j in range(0,hull.size(),3):
		var at:=hull[j];var inn:=at.lerp(g,.043)
		c.draw_line(at,inn,_a(PALE,.80*intensity),maxf(.7,1.3*s),true)
	if phase=="after":
		# Full-circle contact shock is paired to the one native damage settlement.
		# It never replaces the visible blade and never exceeds the collision radius.
		for k in 3:
			var r:=clampf(.13+p*1.08-k*.11,0.,1.)
			if r<.04:continue
			var outside:=PackedVector2Array()
			var inside:=PackedVector2Array()
			for point in line:
				outside.append(g.lerp(point,r))
				inside.append(g.lerp(point,maxf(.0,r-.035)))
			for j in range(outside.size()-1):
				_tri(c,outside[j],outside[j+1],inside[j],_a(GOLD,(1.-p)*(.16-.03*k)))
				_tri(c,inside[j],outside[j+1],inside[j+1],_a(PALE,(1.-p)*(.25-.05*k)))
			_line(c,outside,_a(IVORY,(1.-p)*(.92-.19*k)),maxf(.65,(3-k)*s))

static func _formation(c:CanvasItem,src:Vector2,pose:Dictionary,s:float,t:float,p:float)->void:
	# Seed light is near the holder's chest. Motes flow into the root and trace
	# a blade-shaped spine, never collect from a remote location above the target.
	var h:Vector2=pose.guard;var tip:Vector2=pose.tip;var u:Vector2=pose.u;var n:=u.orthogonal()
	var form:float=pose.form;var reach:float=pose.reach
	var focus:=src+u*10.*s
	_oval(c,focus,Vector2(12,6)*s,u.angle(),t*.11,TAU*.93,_a(GOLD,.75),1.4*s)
	_glint(c,focus,u,(6+8*form)*s,_a(IVORY,.9))
	for j in 35:
		var k:=_h(j,14);var tick:=fposmod(_h(j,36)+t*(.023+k*.014),1.)
		var anchor:=src.lerp(tip,_h(j,73))
		var slip:=Vector2.from_angle(_h(j,21)*TAU+t*.04)
		var dist:float=(11.+22.*k)*(1.-tick)*s
		var at:=anchor+slip*dist+u*(reach*.20*(1.-tick)*(1.-form))
		_glint(c,at,n,(1.6+3.8*k)*s*(.35+.65*sin(PI*tick)),_a(PALE,(1.-form*.59)*sin(PI*tick)))
		if k>.66:c.draw_line(at,at+at.direction_to(anchor)*dist*.25,_a(IVORY,.55*sin(PI*tick)),maxf(.7,s),true)
	# Deliberately portray a physical blade-length hardening sheen.
	if form>.05:
		var light:=h.lerp(tip,form)
		_glint(c,light,n,(4.+pose.width*.55)*sin(PI*form),_a(IVORY,.96))

static func draw_fx(c:CanvasItem,ph:String,src:Vector2,dst:Vector2,s:float,t:float,p:float,v:Vector2,ctx:Dictionary)->void:
	var g:Vector2=ctx.get("center_ground",dst)
	var hull:PackedVector2Array=ctx.get("outline",PackedVector2Array())
	if ph=="cast":
		for j in 2:
			_oval(c,src-Vector2.DOWN*(8+3*j)*s,Vector2(11+j*6,5+j*3)*s,-.19,j*.6+t*.07,PI*1.60,_a(GOLD,.68-j*.13),s*1.5)
		_glint(c,src+Vector2(2,-14)*s,Vector2(.93,-.36),9*s*(.45+.55*absf(sin(t*.1))),PALE)
		return
	if ph=="hit":
		for j in 26:
			var q:=Vector2.from_angle(TAU*_h(j,12));var k:=_h(j,82);var pos:=dst+q*s*(7.+(22.+56*k)*p)+Vector2.DOWN*12*s*p*p
			_glint(c,pos,q,(2.7+6*k)*s*(1.-p),_a(IVORY if j%3 else GOLD,.94*(1.-p)))
		_glint(c,dst,v.rotated(-.56),31*s*(1.-p),_a(IVORY,1.-p))
		return
	if ph!="area":return
	var stage:=str(ctx.get("sword_phase",""))
	if stage not in ["warn","swing","after"]:
		if p<.50:stage="warn";p/= .50
		elif p<.74:stage="swing";p=(p-.50)/.24
		else:stage="after";p=(p-.74)/.26
	var warn:=stage=="warn";var swing:=stage=="swing";var after:=stage=="after"
	var intensity:=(.36+.51*smoothstep(.02,.67,p) if warn else (1.-.85*p if after else .95))
	_field(c,hull,g,s,intensity,p,stage)
	var pose:=blade_pose(src,g,v,s,p,stage,ctx)
	var h:Vector2=pose.guard;var tip:Vector2=pose.tip;var u:Vector2=pose.u
	var alpha:float=pose.alpha
	if warn:_formation(c,src,pose,s,t,p)
	if swing or after:_slash_wake(c,src,g,v,s,p,stage,ctx)
	# A restrained halo stays at the hilt, not at a floating sword's origin.
	if alpha>.03:
		var halo:Vector2=pose.pommel;var r:float=pose.width
		_oval(c,halo,Vector2(r*2.5,r*.91),u.angle(),t*.045,TAU*.91,_a(GOLD,.51*alpha),maxf(.65,1.6*s))
		_oval(c,halo,Vector2(r*2.1,r*.74),u.angle(),-t*.047,TAU*.76,_a(IVORY,.63*alpha),maxf(.64,s))
		_sword(c,h,tip,pose.width,alpha,t)
	if not warn:
		for j in range(45 if after else 28):
			var k:=_h(j,30);var tick:=fposmod(_h(j,16)+t*(.012+.011*k),1.)
			var o:Vector2;var opacity:float
			if after:
				var rr:Vector2=Vector2.ZERO
				if hull.size()>2:
					var pt:=hull[(j*13)%hull.size()]
					rr=(pt-g)*p*(.22+.78*k)
				else:rr=Vector2.from_angle(j*2.39996)*pose.reach*(.2+.68*k)*p
				o=g+rr-Vector2.DOWN*(4.+22*sin(PI*p)*k)*s
				opacity=(1.-p)*sin(PI*tick)
			else:
				var prior:=blade_pose(src,g,v,s,maxf(0.,p-_h(j,94)*.29),"swing",ctx)
				o=Vector2(prior.guard).lerp(prior.tip,.20+.80*_h(j,87))
				o+=u.orthogonal()*sin(j*5.71)*s*(3.+12*tick)
				opacity=alpha*sin(PI*tick)
			_glint(c,o,Vector2.from_angle(-.59),s*(2.+5.*k)*sin(PI*tick),_a(PALE,opacity))

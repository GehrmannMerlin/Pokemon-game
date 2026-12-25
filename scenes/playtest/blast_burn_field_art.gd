extends RefCounted
## Native arena-plane cracks and continuously deformed solid-color flame
## geometry. No fire sprites/textures. Shader samples the actual framebuffer.
const HEAT_SHADER:Shader=preload("res://scenes/playtest/blast_burn_heat.gdshader")
const COAL=Color("#612728")
const WINE=Color("#9b2935")
const RED=Color("#dd3c31")
const SCARLET=Color("#fb6135")
const AMBER=Color("#ffab50")
const GOLD=Color("#ffe095")
const IVORY=Color("#fff9d2")
static var _floor:=Rect2()
static var _cells:Array[Dictionary]=[]
static var _edges:Array[Dictionary]=[]
static var _sources:Array[Dictionary]=[]
static func _c(color:Color,a:float)->Color:return Color(color,clampf(a,0,1))
static func _n(i:int,j:int)->float:return fposmod(sin((i*57+j*131+3)*1.33)*4279.411,1.0)
static func _wave(x:float,t:float,k:float)->float:return sin(x*5.1-t*4.2+k)+.32*sin(x*9.5+t*5.3+k*2.7)+.16*cos(x*15.8-t*7.1-k)
static func _disc(c:CanvasItem,o:Vector2,r:Vector2,color:Color)->void:
	if minf(r.x,r.y)<.4 or color.a<.008:return
	var pts:=PackedVector2Array()
	for j in range(24):pts.append(o+Vector2.from_angle(TAU*j/24)*r)
	c.draw_colored_polygon(pts,color)
static func _quad(c:CanvasItem,a:Vector2,b:Vector2,bb:Vector2,aa:Vector2,c0:Color,c1:Color,c2:Color,c3:Color)->void:
	c.draw_primitive(PackedVector2Array([a,b,bb,aa]),PackedColorArray([c0,c1,c2,c3]),PackedVector2Array())
static func _ray(c:CanvasItem,o:Vector2,v:Vector2,back:float,front:float,w:float,col:Color)->void:
	if minf(w,back+front)<.1 or col.a<.01:return
	var n:=v.orthogonal()*w
	_quad(c,o-v*back,o+n,o+v*front,o-n,col,col,col,col)
static func _depth(p:Vector2,r:Rect2)->float:return maxf(0,minf(minf(p.x-r.position.x,r.end.x-p.x),minf(p.y-r.position.y,r.end.y-p.y)))
static func _half(poly:PackedVector2Array,mid:Vector2,n:Vector2)->PackedVector2Array:
	var out:=PackedVector2Array()
	for i in range(poly.size()):
		var a:=poly[i];var b:=poly[(i+1)%poly.size()]
		var pa:=(a-mid).dot(n);var pb:=(b-mid).dot(n)
		var ia:=pa<=.0001;var ib:=pb<=.0001
		if ia:out.append(a)
		if ia!=ib and absf(pa-pb)>.00001:out.append(a.lerp(b,pa/(pa-pb)))
	return out
static func _key(a:Vector2,b:Vector2)->String:
	var x:=Vector2i(roundi(a.x*2),roundi(a.y*2))
	var y:=Vector2i(roundi(b.x*2),roundi(b.y*2))
	if x.x>y.x or (x.x==y.x and x.y>y.y):
		var temp:=x;x=y;y=temp
	return str(x)+":"+str(y)
static func _crack(a:Vector2,b:Vector2,r:Rect2,seedv:int)->PackedVector2Array:
	var d:=a.distance_to(b)
	var v:=a.direction_to(b)
	if d<=.01:return PackedVector2Array([a,b])
	var count:=clampi(ceili(d/38),2,8)
	var result:=PackedVector2Array([a])
	for j in range(1,count):
		var f:=float(j)/count
		var offset:=(2*_n(j,seedv)-1)*minf(20.0,d*.13)*(.48+.52*sin(PI*f))
		result.append((a.lerp(b,f)+v.orthogonal()*offset).clamp(r.position,r.end))
	result.append(b)
	return result
static func _prepare(r:Rect2)->void:
	if r==_floor and not _edges.is_empty():return
	_floor=r;_cells.clear();_edges.clear();_sources.clear()
	if r.get_area()<=0:return
	var sites:=PackedVector2Array()
	for y in range(5):
		for x in range(8):
			var id:=y*8+x
			var f:=Vector2((x+.5+(_n(id,82)-.5)*.90)/8.,(y+.5+(_n(id,83)-.5)*.94)/5.)
			sites.append(r.position+f*r.size)
	var bounds:=PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
	var seen:Dictionary={}
	for j in range(sites.size()):
		var o:=sites[j]
		var poly:=bounds.duplicate()
		for i in range(sites.size()):
			if i==j:continue
			poly=_half(poly,(o+sites[i])*.5,sites[i]-o)
			if poly.size()<3:break
		if poly.size()<3:continue
		_cells.append({"site":o,"poly":poly,"seed":j})
		var candidates:Array[Dictionary]=[]
		for i in range(poly.size()):
			var a:=poly[i];var b:=poly[(i+1)%poly.size()]
			var length:=a.distance_to(b)
			if length<2:continue
			var key:=_key(a,b);var m:=(a+b)*.5
			var depth:=_depth(m,r);var border:=depth<1.1
			if _depth(a,r)>_depth(b,r):
				var temp:=a;a=b;b=temp
			if not seen.has(key):
				var seedv:=_edges.size()+147
				seen[key]=true
				_edges.append({"path":_crack(a,b,r,seedv),"mid":m,"depth":depth,"seed":seedv,"border":border})
			if length>58 and not border:candidates.append({"a":a,"b":b,"mid":m,"length":length})
		if candidates.is_empty():continue
		var pick:=candidates[floori(_n(j,28)*candidates.size())]
		for candidate in candidates:
			if float(candidate.length)>float(pick.length)*1.42:pick=candidate
		var source:Vector2=pick.mid
		var dup:=false
		for last in _sources:
			if source.distance_to(last.pos)<78:dup=true;break
		if dup:
			for candidate in candidates:
				var valid:=true
				for last in _sources:
					if Vector2(candidate.mid).distance_to(last.pos)<72:valid=false;break
				if valid:pick=candidate;source=pick.mid;dup=false;break
		if dup:continue
		var axis:=Vector2(pick.a).direction_to(pick.b)
		_sources.append({"pos":source,"axis":axis,"seed":j,"length":pick.length})
	_sources.sort_custom(func(a,b):return a.pos.y<b.pos.y)
static func fracture_count(rect:Rect2)->int:
	_prepare(rect);return _edges.size()
static func emission_positions(rect:Rect2)->PackedVector2Array:
	_prepare(rect)
	var out:=PackedVector2Array()
	for source in _sources:out.append(source.pos)
	return out
static func warm_light(phase:String,p:float,fade:float=1.0)->float:
	match phase:
		"charge":return fade*(.18+.42*smoothstep(.14,1,p))
		"fracture":return fade*lerpf(.60,.93,p)
		"eruption":return fade*(.86+.14*sin(PI*p))
		"collapse":return fade*.87*(1-smoothstep(.05,1,p))
		_:return 0.0
static func update_heat(rect:ColorRect,view,caster:Vector2,height:float,phase:String,age_ticks:int,progress:float,fade:float=1.0)->void:
	if rect==null:return
	var p:=clampf(progress,0,1)
	var power:=0.
	if phase=="charge":power=smoothstep(.02,.75,p)*.94
	elif phase=="fracture":power=.86+.12*sin(PI*p)
	elif phase=="eruption":power=.86*(1-smoothstep(.03,.47,p))
	power*=fade
	if power<=.005 or view==null:rect.hide();return
	if not rect.material is ShaderMaterial:
		var mat:=ShaderMaterial.new();mat.shader=HEAT_SHADER;rect.material=mat
	rect.mouse_filter=Control.MOUSE_FILTER_IGNORE;rect.color=Color.WHITE
	var s:=maxf(.12,float(view.screen_scale(caster)))
	var center:Vector2=view.screen_point(caster,height+43)
	rect.size=Vector2(268,238)*s;rect.position=center-rect.size*.5
	var mat:ShaderMaterial=rect.material
	mat.set_shader_parameter("clock_s",float(age_ticks)/60.)
	mat.set_shader_parameter("strength",power);rect.show()
static func _partial(path:PackedVector2Array,p:float)->PackedVector2Array:
	if path.size()<2 or p>=.999:return path
	var f:=clampf(p,0,1)*(path.size()-1);var count:=floori(f)
	var out:=PackedVector2Array()
	for i in range(count+1):out.append(path[i])
	if count<path.size()-1:out.append(path[count].lerp(path[count+1],f-count))
	return out
static func _edge_start(r:Rect2,k:float)->Vector2:
	var pos:=fposmod(k,1)*2*(r.size.x+r.size.y)
	if pos<r.size.x:return r.position+Vector2(pos,0)
	pos-=r.size.x
	if pos<r.size.y:return Vector2(r.end.x,r.position.y+pos)
	pos-=r.size.y
	if pos<r.size.x:return Vector2(r.end.x-pos,r.end.y)
	pos-=r.size.x
	return Vector2(r.position.x,r.end.y-pos)
static func _inward(r:Rect2,caster:Vector2,start:Vector2,f:float,seedv:int)->Vector2:
	var v:=start.direction_to(caster)
	var bend:=sin(PI*f)*(.45+.55*sin(PI*f*1.4))
	var q:=start.lerp(caster,pow(f,.79))+v.orthogonal()*start.distance_to(caster)*.15*bend*(1 if seedv%2==0 else -1)
	q+=Vector2.from_angle(seedv*1.7+f*TAU*1.3)*34*pow(1-f,.45)*smoothstep(.64,.9,f)
	return q.clamp(r.position,r.end)
static func _cracks(c:CanvasItem,r:Rect2,phase:String,t:float,p:float,fade:float)->void:
	var alpha:=1.
	var reveal:=1.
	match phase:
		"charge":reveal=smoothstep(.68,1,p)*.18;alpha=.48
		"fracture":reveal=p;alpha=.82+.18*p
		"eruption":alpha=.92+.08*sin(t*5)
		"collapse":alpha=1-smoothstep(.05,1,p)
		"recovery":alpha=.17*(1-p)
		_:return
	alpha*=fade
	if alpha<.009 or reveal<=.002:return
	var max_depth:=r.size.y*.5
	for cell in _cells:
		var delay:=_depth(cell.site,r)/max_depth*.49
		var local:=smoothstep(delay,minf(1,delay+.39),reveal)
		if local<.015:continue
		var poly:PackedVector2Array=cell.poly
		var ring:=PackedVector2Array()
		for q in poly:ring.append(Vector2(cell.site).lerp(q,.993))
		c.draw_colored_polygon(ring,_c(COAL,local*alpha*(.055+.065*_n(int(cell.seed),62))))
	for edge in _edges:
		var delay:float=float(edge.depth)/max_depth*.62
		if bool(edge.border):delay=0.
		var f:=smoothstep(delay,minf(.995,delay+.33),reveal)
		if f<.012:continue
		var path:=_partial(edge.path,f)
		if path.size()<2:continue
		var k:=_n(int(edge.seed),11)
		var intensity:=alpha*(.75+.25*sin(t*4.7+k*TAU))*(.7+.3*f)
		var z:=.86+.36*k
		if bool(edge.border):z*=1.34
		c.draw_polyline(path,_c(COAL,.27*intensity),22*z,true)
		c.draw_polyline(path,_c(WINE,.30*intensity),13*z,true)
		c.draw_polyline(path,_c(RED,.67*intensity),7*z,true)
		var core:=AMBER.lerp(RED,.75*smoothstep(.08,.68,p)) if phase=="collapse" else SCARLET.lerp(GOLD,.28+.30*k)
		c.draw_polyline(path,_c(core,.98*intensity),2.8*z,true)
		if phase=="fracture" or phase=="eruption":
			_disc(c,path[-1],Vector2(6+7*k,5+4*k),_c(RED,.35*intensity))
			if k>.73:_disc(c,path[-1],Vector2(3.2,2.4),_c(GOLD,.67*intensity))
static func draw_ground(c:CanvasItem,floor_rect:Rect2,caster:Vector2,phase:String,age:int,p:float,fade:float=1.0)->void:
	if floor_rect.get_area()<=0 or fade<.01:return
	var t:=float(age)/60.
	_prepare(floor_rect)
	if phase=="charge":
		var power:=smoothstep(.04,.30,p)*fade
		for j in range(36):
			var k:=_n(j,41);var f:=fposmod(t*.70+k,1)
			var a:=_edge_start(floor_rect,(j+.33*k)/36.)
			var q:=_inward(floor_rect,caster,a,f,j);var old:=_inward(floor_rect,caster,a,maxf(0,f-.04-.02*k),j)
			var dir:=old.direction_to(q)
			var a0:=power*sin(PI*f)*(.7+.3*k)
			c.draw_line(old,q,_c(RED,a0*.68),3.9+2.6*k,true)
			_ray(c,q,dir,6+10*sqrt(1-f),2+5*k,2.3+1.8*k,_c(SCARLET if f<.74 else GOLD,a0))
		for j in range(4):
			var rr:=48+33*p+22*j
			_disc(c,caster,Vector2(rr,rr*.69),_c(AMBER,power*(.055-.009*j)))
	_cracks(c,floor_rect,phase,t,p,fade)
	if phase in ["eruption","collapse"]:
		var env:=smoothstep(.005,.18,p) if phase=="eruption" else 1-smoothstep(.01,1,p)
		for source in _sources:
			var k:=_n(int(source.seed),91);var rr:=37+30*k
			_disc(c,source.pos,Vector2(rr*1.32,rr*.88),_c(RED,.105*fade*env))
			_disc(c,source.pos,Vector2(rr*.77,rr*.57),_c(AMBER,.11*fade*env))
static func _gather(c:CanvasItem,view,r:Rect2,caster:Vector2,t:float,p:float,fade:float)->void:
	var alpha:=fade*smoothstep(.025,.25,p);var s:=float(view.screen_scale(caster))
	var q:Vector2=view.screen_point(caster,32)
	for j in range(44):
		var k:=_n(j,91);var f:=fposmod(t*.73+k,1)
		var a:=_edge_start(r,(j+.48*k)/44.)
		var pos:=_inward(r,caster,a,f,j);var old:=_inward(r,caster,a,maxf(0,f-.035),j)
		var lift:=13+24*k+smoothstep(.55,.98,f)*(46+16*k)
		var o:Vector2=view.screen_point(pos,lift)
		var before:Vector2=view.screen_point(old,lift-7)
		var dir:=before.direction_to(o)
		if dir.is_zero_approx():dir=Vector2.UP
		var col:=WINE.lerp(AMBER,smoothstep(.36,.87,f)).lerp(IVORY,smoothstep(.84,1,f)*p)
		var light:=alpha*sin(PI*f)*(.76+.24*k)
		_ray(c,o,dir,(8+12*k)*s,4*s,(1.8+1.8*k)*s,_c(col,light))
		c.draw_line(before,o,_c(SCARLET,light*.64),maxf(.72,(2.3+2*k)*s),true)
	var core:=smoothstep(.29,1,p)
	for j in range(4):
		var rr:=(18+9*j+9*core)*s
		_disc(c,q,Vector2(rr,rr*.91),_c(AMBER,alpha*core*(.105-.019*j)))
	_disc(c,q+Vector2.UP*7*s,Vector2(11+10*core,16+8*core)*s,_c(GOLD,alpha*core*.39))
	if p>.68:_disc(c,q+Vector2.UP*6*s,Vector2(6,9.4)*s,_c(IVORY,alpha*smoothstep(.68,1,p)*.89))
static func _flame_color(layer:int,f:float,cooling:float)->Color:
	var col:Color
	match layer:
		0:col=RED.lerp(WINE,smoothstep(.20,.98,f))
		1:col=GOLD.lerp(AMBER,smoothstep(0,.18,f)).lerp(SCARLET,smoothstep(.18,.70,f)).lerp(RED,smoothstep(.60,1.0,f))
		_:col=IVORY.lerp(GOLD,smoothstep(.05,.78,f))
	return col.lerp(WINE if layer==0 else SCARLET,cooling*(.75 if layer==0 else .93))
static func _tongue(c:CanvasItem,view,pos:Vector2,axis:Vector2,j:int,t:float,h:float,w:float,grow:float,cut:float,fade:float,cooling:float,wind:float)->void:
	if h*grow*cut<3 or fade<.012:return
	var s:=float(view.screen_scale(pos))
	var root:Vector2=view.screen_point(pos,1)
	var side:Vector2=root.direction_to(view.screen_point(pos+axis*100,1))
	if side.is_zero_approx():side=Vector2.RIGHT
	if side.x<0:side=-side
	side=(side*.42+Vector2.RIGHT*.58).normalized()
	var seed_:float=j*.93
	var flutter:=.93+.07*sin(t*4.1+seed_)
	for layer in range(3):
		var hmul:float=[1.,.83,.27][layer];var wm:float=[1.,.66,.24][layer]
		var shell:float=[.73,.89,.94][layer]
		var cap:=minf(1.,cut/hmul)
		if cap<.015:continue
		var n:=clampi(ceili(18*cap),5,18)
		var left:=PackedVector2Array();var right:=PackedVector2Array()
		var cols:=PackedColorArray();var lits:=PackedColorArray()
		for i in range(n+1):
			var f:=float(i)/n*cap
			var u:=f*hmul
			var curl:=pow(u,1.38)*w*clampf(wind+.31*_wave(u,t,seed_)+.10*sin(u*10.7+t*4+seed_),-.85,.85)
			var center:Vector2=view.screen_point(pos+axis*curl*.42,h*grow*flutter*u)
			center+=side*curl*s*.62
			var swell:=pow(maxf(0,1-f),.86)*(.84+.15*sin(f*5.8+seed_)+.10*sin(f*9.1-t*2.7))
			swell=maxf(.014,swell+sin(f*PI)*.15)
			if i==n:swell*=.09 if cap>=.985 else .36
			var lw:=maxf(.15,w*s*wm*swell*(.45+.11*sin(f*10+t*3.7+seed_)))
			var rw:=maxf(.15,w*s*wm*swell*(.50+.13*sin(f*9.2-t*3.2+seed_*1.7)))
			left.append(center-side*lw);right.append(center+side*rw)
			var col:=_flame_color(layer,u,cooling)
			var op:=fade*shell*(.98-.34*pow(f,1.4))*(1-.38*cooling)
			if i==n:op*=.38
			cols.append(_c(col,op));lits.append(_c(col.lerp(AMBER,.11 if layer==0 else .18),op*.89))
		for i in range(n):_quad(c,left[i],left[i+1],right[i+1],right[i],cols[i],cols[i+1],lits[i+1],lits[i])
static func _embers(c:CanvasItem,view,r:Rect2,t:float,p:float,phase:String,fade:float)->void:
	var fall:=phase=="collapse"
	var env:=smoothstep(.01,.19,p) if not fall else 1-smoothstep(.28,1,p)
	for j in range(79):
		var k:=_n(j,101);var m:=_n(j,102)
		var source:Dictionary=_sources[(j*7+3)%_sources.size()]
		var theta:=TAU*_n(j,103)
		var d:=Vector2.from_angle(theta)
		var f:=fposmod(t*(.51+.37*m)+k,1)
		var life:=f if not fall else p
		var lift:float=(22+160*f)*(.44+.56*k) if not fall else (110+220*k)*(1-p*p)
		var pos:Vector2=(Vector2(source.pos)+d*(19+46*k)*life+Vector2(sin(t*3+j)*13,cos(t*2+j)*7)).clamp(r.position,r.end)
		var s:=float(view.screen_scale(pos));var o:Vector2=view.screen_point(pos,lift)
		var trail:=Vector2(cos(theta)*.45,-1 if not fall else .86).normalized()
		var col:=AMBER.lerp(SCARLET,smoothstep(0,.38,p)).lerp(COAL,smoothstep(.2,.91,p)) if fall else SCARLET.lerp(GOLD,k*.75)
		var alpha:=fade*env*(.58+.40*k)*(sin(PI*f)*.49+.51)
		_ray(c,o,trail,(5.6+10.5*k)*s,3.4*s,(1.3+1.8*k)*s,_c(col,alpha))
		if j%4==0:c.draw_circle(o,(1.6+1.9*k)*s,_c(col,alpha*.91))
static func _fire_seam(c:CanvasItem,view,edge:Dictionary,caster:Vector2,t:float,grow:float,cut:float,fade:float,cooling:float)->void:
	if grow*cut<.015:return
	var path:PackedVector2Array=edge.path
	var seedv:int=edge.seed
	var n:=path.size()
	if n<2:return
	# A joined flowing sheet spans the actual cracked edge. Height ripples
	# smoothly, and the low tongues form the base connecting tall crowns.
	var lower:=PackedVector2Array();var upper:=PackedVector2Array();var inner:=PackedVector2Array()
	var center:Vector2=edge.mid
	var near:=smoothstep(40,185,center.distance_to(caster))
	var op:=fade*(.44+.45*near)*(.65+.35*cut)
	for j in range(n):
		var pos:=path[j]
		var f:=float(j)/(n-1)
		var envelope:=.57+.43*sin(PI*f)
		var height:=(34+25*_n(j,seedv)+18*sin(f*5.4-t*4.6+seedv))*grow*cut*envelope
		height=maxf(2,height*(.54+.46*near))
		var wav:=_wave(f,t,float(seedv))*.95
		lower.append(view.screen_point(pos,1.5))
		upper.append(view.screen_point(pos+Vector2(8*wav,-3*wav),height))
		inner.append(view.screen_point(pos+Vector2(2*wav,-1*wav),height*.35))
		if j>0:
			var base_color:=SCARLET.lerp(WINE,cooling*.75)
			var top_color:=RED.lerp(WINE,.55+cooling*.4)
			_quad(c,lower[j-1],lower[j],upper[j],upper[j-1],_c(base_color,op*.88),_c(base_color,op*.88),_c(top_color,op*.45),_c(top_color,op*.45))
			var core:=GOLD.lerp(SCARLET,cooling)
			_quad(c,lower[j-1],lower[j],inner[j],inner[j-1],_c(core,op*.71),_c(core,op*.71),_c(AMBER.lerp(RED,cooling),op*.40),_c(AMBER.lerp(RED,cooling),op*.40))
static func _field(c:CanvasItem,view,r:Rect2,caster:Vector2,t:float,p:float,phase:String,fade:float)->void:
	if _sources.is_empty():return
	var collapse:=phase=="collapse"
	var cut:=1-smoothstep(.02,.97,p) if collapse else 1.
	var cooling:=smoothstep(.03,.91,p) if collapse else 0.
	var growth:=1.0 if collapse else smoothstep(0,.24,p)
	for edge in _edges:
		if not edge.border and _n(int(edge.seed),73)>.36:
			_fire_seam(c,view,edge,caster,t,growth,cut,fade,cooling)
	for source in _sources:
		var j:int=source.seed;var k:=_n(j,53)
		var pos:Vector2=source.pos;var axis:Vector2=source.axis
		var near:=smoothstep(40,220,pos.distance_to(caster))
		var h:float=(135+235*k)*(.52+.48*near)
		var w:=clampf(float(source.length)*1.06,106,196)*(.89+.17*_n(j,47))
		var start:=.11*_n(j,40)
		var g:=1.0 if collapse else smoothstep(start,.24+start,p)
		var op:=fade*(.52+.48*near)
		var local_cut:=clampf(cut+sin(PI*p)*(.07*_n(j,73)-.035),0,1) if collapse else 1.
		if g<.008:continue
		var wind:=.61*sin(j*2.31+t*1.6)
		_tongue(c,view,pos-axis*w*.19,axis,j*3,t+.023*j,h*.75,w*.78,g,local_cut,op*.80,cooling,wind-.26)
		_tongue(c,view,pos+axis*w*.08,axis,j*3+1,t,h*(.93+.07*sin(t*3.4+j*.69)),w,g,local_cut,op,cooling,wind)
		if k>.65:_tongue(c,view,pos+axis*w*.28,axis,j*3+2,t+.17,h*(.36+.20*k),w*.56,g,local_cut,op*.72,cooling,-wind*.58)
	_embers(c,view,r,t,p,phase,fade)
static func draw_air(c:CanvasItem,view,floor_rect:Rect2,caster:Vector2,phase:String,age:int,p:float,fade:float=1.0)->void:
	if floor_rect.get_area()<=0 or fade<.01 or view==null:return
	_prepare(floor_rect)
	var t:=float(age)/60.
	match phase:
		"charge":_gather(c,view,floor_rect,caster,t,p,fade)
		"fracture":
			if p>.52:
				for j in range(_sources.size()):
					var data:Dictionary=_sources[j]
					var f:=fposmod(t*.72+_n(j,41),1)
					var pos:Vector2=data.pos;var o:Vector2=view.screen_point(pos,5+38*f);var s:=float(view.screen_scale(pos))
					_ray(c,o,Vector2.UP,7*s,2*s,1.7*s,_c(AMBER,fade*sin(PI*f)*smoothstep(.52,.91,p)))
		"eruption","collapse":_field(c,view,floor_rect,caster,t,p,phase,fade)
		"recovery":
			for j in range(7):
				var d:=Vector2.from_angle(j*TAU/7+t)*Vector2(24,16)
				var pos:=caster+d*(.46+.54*p)
				var o:Vector2=view.screen_point(pos,(13+13*_n(j,28))*(1-p))
				var s:=float(view.screen_scale(pos))
				c.draw_circle(o,2.1*s,_c(COAL,(1-p)*fade*.72))

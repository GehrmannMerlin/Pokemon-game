extends Node3D
## Native world-space volumetric Blast Burn. Ray integration inside actual
## 3D box proxies, true opaque depth clipping, irregular flat-facet 3D rocks.
## No flame images, billboards or painted 2D sheet.
const VolumeShader:Shader=preload("res://scenes/playtest/blast_burn_volume.gdshader")
const RockShader:Shader=preload("res://scenes/playtest/blast_burn_rock.gdshader")
var _volume_pool:Array[MeshInstance3D]=[]
var _rock_pool:Array[MeshInstance3D]=[]
var _rock_meshes:Array[ArrayMesh]=[]
var _mesh:BoxMesh
var _columns:PackedVector2Array=PackedVector2Array()
var _floor:=Rect2()
var _vol_index:=0
var _rock_index:=0
var _active_hit_points:=PackedVector2Array()
var _field_source:Script
static func _n(i:int,j:int)->float:return fposmod(sin((i*41+j*87+5)*1.37)*4827.35,1.0)
func _init()->void:
	name="BlastBurnVolumetricEffects"
	_mesh=BoxMesh.new()
	_mesh.size=Vector3.ONE
func reset()->void:
	for v in _volume_pool:v.hide()
	for r in _rock_pool:r.hide()
	_vol_index=0;_rock_index=0
func _volume()->MeshInstance3D:
	var instance:MeshInstance3D
	if _vol_index>=_volume_pool.size():
		instance=MeshInstance3D.new()
		instance.name="FireVolume"+str(_volume_pool.size())
		instance.mesh=_mesh
		instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat:=ShaderMaterial.new()
		mat.shader=VolumeShader
		instance.material_override=mat
		add_child(instance);_volume_pool.append(instance)
	else:instance=_volume_pool[_vol_index]
	_vol_index+=1;instance.show()
	return instance
func _set_volume(pos:Vector3,size:Vector3,strength:float,t:float,seed_:float,cool:float,shape_:float=0.0,morph_:float=0.0,reveal_:float=0.0)->void:
	if strength<.012 or minf(size.x,minf(size.y,size.z))<2:return
	var v:=_volume()
	v.position=pos;v.scale=size
	var mat:ShaderMaterial=v.material_override
	mat.set_shader_parameter("clock_s",t)
	mat.set_shader_parameter("seed_v",seed_)
	mat.set_shader_parameter("strength",clampf(strength,0,1))
	mat.set_shader_parameter("cool",clampf(cool,0,1))
	mat.set_shader_parameter("shape",shape_)
	mat.set_shader_parameter("morph",morph_)
	mat.set_shader_parameter("reveal",reveal_)
	mat.render_priority=2 if shape_>.5 else 0
func _rock_mesh(seed_:int)->ArrayMesh:
	# Authored irregular low-poly boulders, not billboards, planes or cubes.
	var phi:float=(1+sqrt(5.0))*.5
	var raw:=[Vector3(-1,phi,0),Vector3(1,phi,0),Vector3(-1,-phi,0),Vector3(1,-phi,0),Vector3(0,-1,phi),Vector3(0,1,phi),Vector3(0,-1,-phi),Vector3(0,1,-phi),Vector3(phi,0,-1),Vector3(phi,0,1),Vector3(-phi,0,-1),Vector3(-phi,0,1)]
	var verts:=PackedVector3Array()
	for j in range(raw.size()):
		var v:Vector3=raw[j]
		var k:=.82+.33*_n(j,seed_)
		var scale_:=Vector3(.76+.46*_n(seed_,5),.83+.43*_n(seed_,7),.76+.45*_n(seed_,9))
		verts.append(v.normalized()*k*scale_)
	var faces:=[[0,11,5],[0,5,1],[0,1,7],[0,7,10],[0,10,11],[1,5,9],[5,11,4],[11,10,2],[10,7,6],[7,1,8],[3,9,4],[3,4,2],[3,2,6],[3,6,8],[3,8,9],[4,9,5],[2,4,11],[6,2,10],[8,6,7],[9,8,1]]
	var pos:=PackedVector3Array()
	var normals:=PackedVector3Array()
	for face in faces:
		var a:=verts[face[0]];var b:=verts[face[1]];var c:=verts[face[2]]
		var normal:=(b-a).cross(c-a).normalized()
		if normal.dot((a+b+c)/3)<0:normal=-normal
		# Clockwise winding as viewed from the exterior.
		if (b-a).cross(c-a).dot(normal)>0:
			var temp:=b;b=c;c=temp
		pos.append(a);pos.append(b);pos.append(c)
		for j in range(3):normals.append(normal)
	var arrays:Array=[];arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=pos;arrays[Mesh.ARRAY_NORMAL]=normals
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh
func _set_rock(pos:Vector3,size:float,t:float,seed_:int,heat:float,alpha:float)->void:
	if size<1.0 or alpha<.08:return
	if _rock_meshes.is_empty():
		for j in range(7):_rock_meshes.append(_rock_mesh(20+j))
	var r:MeshInstance3D
	if _rock_index>=_rock_pool.size():
		r=MeshInstance3D.new()
		r.name="EjectedStone"+str(_rock_pool.size())
		r.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat:=ShaderMaterial.new();mat.shader=RockShader;r.material_override=mat
		add_child(r);_rock_pool.append(r)
	else:r=_rock_pool[_rock_index]
	_rock_index+=1
	r.mesh=_rock_meshes[seed_%_rock_meshes.size()]
	r.position=pos
	r.scale=Vector3.ONE*size*clampf(alpha*.80+.2,0,1)
	r.rotation=Vector3(t*(.5+_n(seed_,12))+seed_,t*(-.9+_n(seed_,16))*1.7+seed_*2,t*(.65+_n(seed_,18))+seed_*.7)
	var mat:ShaderMaterial=r.material_override
	mat.set_shader_parameter("heat",clampf(heat,0,1));mat.set_shader_parameter("clock_s",t)
	mat.set_shader_parameter("seed_v",float(seed_));r.show()
func _prepare(floor_rect:Rect2)->void:
	if floor_rect==_floor and not _columns.is_empty():return
	_floor=floor_rect;_columns.clear()
	var positions:=PackedVector2Array()
	# Reuse exact actual crack geometry from V2, never invent disconnected
	# column placements over spectator stands. Fallback only for standalone art QA.
	if _field_source==null and ResourceLoader.exists("res://scenes/playtest/blast_burn_field_art.gd"):
		_field_source=load("res://scenes/playtest/blast_burn_field_art.gd")
	if _field_source!=null:positions=_field_source.emission_positions(floor_rect)
	if positions.is_empty():
		for j in range(5):
			for k in range(7):
				var i:=j*7+k
				positions.append(floor_rect.position+Vector2((k+.5+.7*(_n(i,11)-.5))/7.,(j+.5+.75*(_n(i,12)-.5))/5.)*floor_rect.size)
	# Select well-separated fissures across the real field for larger,
	# non-identical vertical volumes. Preserve irregular spacing.
	var quadrants:=[0,0,0,0]
	for i in range(positions.size()):
		var p:=positions[(i*17)%positions.size()]
		var q:=int(p.x>floor_rect.get_center().x)+2*int(p.y>floor_rect.get_center().y)
		if quadrants[q]>=4:continue
		var good:=true
		for existing in _columns:
			if p.distance_to(existing)<177:good=false;break
		if not good:continue
		_columns.append(p);quadrants[q]+=1
	# If a sparse quadrant has fewer than 3, choose additional authentic cracks.
	for i in range(positions.size()):
		var p:=positions[i]
		var q:=int(p.x>floor_rect.get_center().x)+2*int(p.y>floor_rect.get_center().y)
		if quadrants[q]>=3:continue
		var good:=true
		for existing in _columns:
			if p.distance_to(existing)<136:good=false;break
		if good:_columns.append(p);quadrants[q]+=1
func column_points(floor_rect:Rect2)->PackedVector2Array:
	_prepare(floor_rect);return _columns.duplicate()
func _field(floor_rect:Rect2,caster:Vector2,phase:String,age:int,p:float,fade:float)->void:
	if phase not in ["eruption","collapse"]:return
	_prepare(floor_rect)
	var t:=age/60.
	var collapsing:=phase=="collapse"
	var cooling:=smoothstep(.06,.98,p) if collapsing else .0
	var cut:=1-smoothstep(.05,.99,p) if collapsing else 1.0
	for j in range(_columns.size()):
		var o:=_columns[j]
		var seed_:int=j+16
		var k:=_n(j,45)
		var near:=smoothstep(60.,200.,o.distance_to(caster))
		var g:=1.0 if collapsing else smoothstep(.10*_n(j,70),.22+.10*_n(j,70),p)
		var local_cut:=clampf(cut+sin(PI*p)*(.05*_n(j,60)-.025),0.,1.) if collapsing else 1.0
		var alpha:=fade*(.48+.52*near)*g*(1.-cooling*.72)
		for target_point in _active_hit_points:
			alpha*=lerpf(.06,1.0,smoothstep(130.0,350.0,o.distance_to(target_point)))
		if g*local_cut<.02:continue
		var h:float=(365+285*k)*(.63+.37*near)*g*local_cut
		var w:=206+99*_n(j,17)
		var radius:=w*.52
		var depth:=w*(.74+.22*_n(j,74))
		var offset:=Vector2(sin(t*2.1+j)*7*cos(PI*p),cos(t*1.4+j)*7)
		_set_volume(Vector3(o.x+offset.x,h*.5,o.y+offset.y),Vector3(w,h,depth),alpha,t,seed_*.542,cooling)
		# Large irregular native 3D rocks launch, tumble and circle INSIDE
		# the bright columns, not a decal stamped over light.
		for k2 in range(3):
			var f:=_n(seed_,k2+8)
			var life:float=clampf(p*(1.37+.35*f)+.02*f,0,1) if not collapsing else p
			var lift:float=h*(.22+.53*f)*smoothstep(0,.24,p) if not collapsing else (365+285*k)*(.22+.53*f)*(1-p*p)
			var angle:=t*(1.7+f*1.25)+j*1.47+k2*TAU/3
			var r:=radius*(.29+.31*f)
			var q:=o+Vector2.from_angle(angle)*r*(.82+.18*sin(t*3+k2))
			var size:float=29+31*f
			_set_rock(Vector3(q.x,maxf(size*.7,lift),q.y),size,t,seed_*4+k2,(1-cooling)*.91,alpha*(1.-.83*smoothstep(.66,1,p) if collapsing else 1.))
func _hit(hit:Dictionary)->void:
	var state:String=hit.get("state","")
	if state not in ["fireball","morph","tornado","reveal"]:return
	var pos:Vector2=hit.get("point",Vector2.ZERO)
	var t:=float(hit.get("age",0))/60.
	var p:=clampf(float(hit.get("p",0.0)),0,1)
	var fade:=clampf(float(hit.get("fade",1.0)),0,1)
	var h:=float(hit.get("height",0.0))/cos(deg_to_rad(46.))
	var sprite_scale:=clampf(float(hit.get("sprite_scale",1.0)),.7,1.6)
	var s:=sqrt(sprite_scale)
	var growth:=1.0
	var morph:=0.0
	var reveal:=0.0
	var cooling:=0.0
	var dim:=Vector3(468,468,468)*s
	match state:
		"fireball":
			growth=lerpf(.57,1.0,smoothstep(0.,.43,p))
			dim*=growth*(.98+.02*sin(t*9))
		"morph":
			morph=smoothstep(0.,1.,p)
			dim=dim.lerp(Vector3(432,645,432)*s,morph)
		"tornado":
			morph=1.
			reveal=.08+.54*smoothstep(.18,1.,p)
			dim=Vector3(432+10*sin(t*4),645+16*sin(t*3),432+10*sin(t*4))*s
		"reveal":
			morph=1.
			reveal=.62+.38*smoothstep(0.,1.,p)
			cooling=.45*smoothstep(0,1,p)
			dim=Vector3(432-90*p,645*(1-.73*smoothstep(.02,1,p)),432-90*p)*s
			fade*=1-smoothstep(.47,1,p)
	var anchor_y:=h+20.
	var center_y:=anchor_y+dim.y*.46
	_set_volume(Vector3(pos.x,center_y,pos.y),dim,fade,t,8.63,cooling,1.0,morph,reveal)
	# Large stones orbit the volumetric morph; during reveal fall away with
	# the shrinking envelope. Opaque depth makes dark fragments legible.
	for j in range(7):
		var k:=_n(j,39)
		var angle:=t*(2.2+1.3*k)+j*TAU/7
		var radius:=dim.x*(.26+.12*k)
		var q:=pos+Vector2.from_angle(angle)*radius
		var lift:=dim.y*(.19+.54*_n(j,40))*(.91+.09*sin(t*4+j))
		_set_rock(Vector3(q.x,anchor_y+lift,q.y),(15+20*k)*s,t,80+j,1-cooling,fade*(.72 if state=="reveal" else 1.))
## Integration contract. Visual dictionaries come only from actual battle; the
## hit envelope list contains only true HP receipts and tracks the live target.
func update(b,visuals:Array[Dictionary],hit_visuals:Array[Dictionary])->void:
	reset();_active_hit_points.clear()
	for fx in hit_visuals:_active_hit_points.append(fx.get("point",Vector2.ZERO))
	for fx in visuals:
		var phase:String=fx.get("state","")
		var caster:Vector2=fx.get("origin",Vector2.ZERO)
		_field(b.FLOOR,caster,phase,int(fx.get("age",0)),float(fx.get("p",0.)),float(fx.get("fade",1.)))
	for fx in hit_visuals:_hit(fx)
## Isolated native 3D QA hook; same scene node and materials as game integration.
func preview(floor_rect:Rect2,caster:Vector2,phase:String,age:int,p:float,hits:Array[Dictionary])->void:
	reset();_active_hit_points.clear()
	for hit in hits:_active_hit_points.append(hit.get("point",Vector2.ZERO))
	_field(floor_rect,caster,phase,age,p,1.)
	for hit in hits:_hit(hit)

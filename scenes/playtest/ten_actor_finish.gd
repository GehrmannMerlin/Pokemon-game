extends RefCounted
const SHADER := preload("res://scenes/playtest/ten_actor_finish.gdshader")
static var _images := {}
static var _metrics := {}
static func _info(f) -> Dictionary:
	var tex:AtlasTexture=f.frame
	var key:=str(tex.atlas.get_instance_id())+str(tex.region)
	if _metrics.has(key):return _metrics[key]
	var aid:=tex.atlas.get_instance_id()
	if not _images.has(aid):
		if _images.size()>=32:_images.clear()
		_images[aid]=tex.atlas.get_image()
	var atlas:Image=_images[aid]
	var rect:=Rect2(Vector2(45,44),Vector2(38,40));var flame:=Vector2.ZERO
	var eyes:=PackedVector2Array();var crown:=PackedVector2Array();var leaves:=PackedVector2Array();var species_id:=int(f.species.get("id",0))
	if atlas and not atlas.is_empty():
		var crop:=atlas.get_region(Rect2i(tex.region))
		var r:=crop.get_used_rect()
		if r.has_area():rect=Rect2(r)
		if r.has_area() and species_id in [389,503,495,496,497]:
			for y in range(r.position.y,r.end.y):
				for x in range(r.position.x,r.end.x):
					var pix:=crop.get_pixel(x,y)
					if pix.a<.6:continue
					if species_id==389 and pix.r>.53 and pix.g<.11 and pix.b<.12:eyes.append(Vector2(x,y))
					elif species_id==503 and y<r.position.y+r.size.y*.51 and pix.r>pix.b*1.44 and pix.g>pix.b*1.34 and pix.r>.52:crown.append(Vector2(x,y))
					elif species_id in [495,496,497] and pix.g>pix.r*1.12 and pix.g>pix.b*1.20:leaves.append(Vector2(x,y))
		if species_id in [4,5,6]:
			var first:=Vector2i(-1,-1);var sum:=Vector2.ZERO;var n:=0
			for y in range(r.position.y,r.end.y):
				if first.y>=0 and y>first.y+5:break
				for x in range(r.position.x,r.end.x):
					var col:=crop.get_pixel(x,y)
					if col.a>.6 and col.r>.84 and col.g>.75 and col.b<.24:
						if first.y<0:first=Vector2i(x,y)
						if abs(x-first.x)<8:sum+=Vector2(x,y);n+=1
			if n>0:flame=sum/float(n)
	# Cache silhouette extrema separately for left/right. Never scan image pixels per render tick.
	var poles:={}
	for key0 in ["eye","horn","leaf"]:
		var samples:PackedVector2Array=eyes if key0=="eye" else (crown if key0=="horn" else leaves)
		var anchors:=PackedVector2Array()
		if not samples.is_empty():
			for sign0:float in [-1.,0.,1.]:
				var best:=-INF;var found:=Vector2.ZERO
				for q in samples:
					var score:=q.x*sign0-q.y*(.38 if key0=="horn" else .12)
					if score>best:best=score;found=q
				anchors.append(found)
		poles[key0]=anchors
	var info:={"rect":rect,"flame":flame,"poles":poles}
	if _metrics.size()>=1024:_metrics.clear()
	_metrics[key]=info
	return info

static func sync_actor(view,f,id:int,age:int,strength:float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(f):return
	var proxy:Sprite3D=view.sprite_for(f)
	if not is_instance_valid(proxy):return
	var m:ShaderMaterial=proxy.get_meta("ten_move_finish",null) if proxy.has_meta("ten_move_finish") else null
	if id not in [231,442,224,229] or strength<=0.001 or not f.visible:
		if m!=null and proxy.material_override==m:proxy.material_override=null
		if proxy.has_meta("ten_attachment_trace"):proxy.remove_meta("ten_attachment_trace")
		return
	if proxy.material_override!=null and proxy.material_override!=m:return
	if not f.frame is AtlasTexture or f.frame.atlas==null:return
	if m==null:
		m=ShaderMaterial.new();m.shader=SHADER;proxy.set_meta("ten_move_finish",m)
	proxy.material_override=m
	var data:=_info(f);var r:Rect2=data.rect;var tip:Vector2=data.flame
	var dir:=float(f.facing.x)
	if f.visual.flip_h:dir=-dir
	# A rear-view tail recedes towards centre; never paint the entire back as a tail.
	if absf(dir)<.15:dir=.36 if f.facing.y>=0 else -.28
	dir=clampf(dir*1.2,-1,1)
	var back:=-dir
	var small:=minf(r.size.x,r.size.y)
	var a:=r.position+r.size*Vector2(.5+back*.10,.69)
	var b:=r.position+r.size*Vector2(.5+back*.29,.77)
	var c:=r.position+r.size*Vector2(.5+back*.45,.52)
	if tip!=Vector2.ZERO:
		c=tip+Vector2(0,maxf(3,small*.12));var side:=signf(c.x-a.x)
		b=Vector2(c.x-side*small*.055,maxf(c.y+2,r.position.y+r.size.y*.733))
	var index:=0 if dir<-.58 else (2 if dir>.58 else 1)
	var poles:Dictionary=data.poles
	var eyes:PackedVector2Array=poles.eye;var horn:PackedVector2Array=poles.horn;var leaf:PackedVector2Array=poles.leaf
	if id==231 and leaf.size()==3:
		c=leaf[2-index]
		var rear:=r.position+r.size*Vector2(.5+back*.15,.69)
		a=rear;b=c.lerp(rear,.32)+Vector2.DOWN*small*.08
	if id==442:
		a=r.position+r.size*Vector2(.5+dir*.205,.25)
		if eyes.size()==3:
			# Torterra's head is much lower than the tree growing from its shell.
			a=eyes[index]+Vector2(-dir*small*.025,-small*.105)
		elif int(f.species.get("id",0))==389:
			a=r.position+r.size*Vector2(.5+dir*.34,.64)
	if id==224:
		a=r.position+r.size*Vector2(.5+dir*.05,.31)
		b=r.position+r.size*Vector2(.5+dir*.23,.035)
		if horn.size()==3:
			b=horn[index]
			a=b+Vector2(-dir*small*.31,small*.22)
	m.set_shader_parameter("pose_atlas",f.frame.atlas)
	m.set_shader_parameter("cell_origin",f.frame.region.position)
	m.set_shader_parameter("cell_size",f.frame.region.size)
	m.set_shader_parameter("bbox_min",r.position);m.set_shader_parameter("bbox_size",r.size)
	m.set_shader_parameter("a",a);m.set_shader_parameter("b",b);m.set_shader_parameter("c",c)
	m.set_shader_parameter("mirrored",f.visual.flip_h)
	m.set_shader_parameter("flame",tip!=Vector2.ZERO);m.set_shader_parameter("flame_center",tip)
	m.set_shader_parameter("turtle_shell",int(f.species.get("id",0)) in [7,8,9])
	m.set_shader_parameter("move_id",id);m.set_shader_parameter("clock",float(age))
	m.set_shader_parameter("strength",clampf(strength,0,1))

	# Points are stored in world space, so a changing game camera cannot shear the tail trail.
	if id in [231,442,224]:
		var anchor:Vector2=c if id==231 else (a if id==442 else b)
		if f.visual.flip_h:anchor.x=f.frame.region.size.x-anchor.x
		var world:=proxy.to_global(Vector3(anchor.x-64.,83.-anchor.y,0))
		var rec:Dictionary=proxy.get_meta("ten_attachment_trace") if proxy.has_meta("ten_attachment_trace") else {}
		var arr:PackedVector3Array=rec.get("history",PackedVector3Array())
		if rec.get("id",-1)!=id or age<int(rec.get("age",-1)):arr.clear()
		if arr.is_empty() or arr[arr.size()-1].distance_squared_to(world)>.06:
			arr.append(world)
			if arr.size()>12:arr.remove_at(0)
		proxy.set_meta("ten_attachment_trace",{"id":id,"age":age,"anchor":world,"history":arr})

static func anchors(view,f)->Dictionary:
	if not is_instance_valid(view) or not is_instance_valid(f):return {}
	var proxy:Sprite3D=view.sprite_for(f)
	if not is_instance_valid(proxy) or not proxy.has_meta("ten_attachment_trace"):return {}
	var camera:=proxy.get_viewport().get_camera_3d()
	if not is_instance_valid(camera):return {}
	var rec:Dictionary=proxy.get_meta("ten_attachment_trace");var path:=PackedVector2Array()
	for world in rec.history:path.append(camera.unproject_position(world))
	return {"joint":camera.unproject_position(rec.anchor),"joint_trace":path}

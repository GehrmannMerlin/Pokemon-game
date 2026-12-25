extends RefCounted
## General sprite presentation, isolated from the 16 manually adapted moves.
## Events are visual only: never mutate HP, PP, statuses, accuracy or collision.
const Defs=preload("res://scripts/playtest/pac_bulk_defs.gd")
const ROOT:="res://assets/art/pac_bulk/"
var events:Array[Dictionary]=[]
var cache:Dictionary={}
var draws:Dictionary={}

func reset()->void:
	events.clear()
	draws.clear()

func spec(key:String)->Dictionary:
	return Defs.spec(key)

func sequence(group:String)->Array:
	if cache.has(group):return cache[group]
	var info:=Defs.group(group)
	var list:Array[Texture2D]=[]
	for f in info.get("files",[]):
		var path:String=ROOT+group+"/"+str(f.frame)
		var tex:Texture2D
		if ResourceLoader.exists(path):
			tex=load(path)
		else:
			var raw:=Image.load_from_file(path)
			if raw!=null and not raw.is_empty():tex=ImageTexture.create_from_image(raw)
		list.append(tex)
	cache[group]=list
	return list

func frame_index(group:String,age:int)->int:
	var g:=Defs.group(group)
	var n:int=int(g.get("count",1))
	var fps:float=float(g.get("fps",20.0))
	var tick:=maxi(0,age)
	if g.get("kind","sequence")=="sprites":
		return mini(n-1, tick/3)
	var i:=floori(float(tick)*fps/60.0)
	return clampi(i,0,n-1)

func lifetime(group:String)->int:
	var g:=Defs.group(group)
	if g.is_empty():return 0
	var n:int=int(g.get("count",1))
	if g.get("kind","sequence")=="sprites":return 54
	return maxi(20,ceili(float(n)*60.0/maxf(1.,float(g.get("fps",20.)))))

func _duration(groups:Array)->int:
	var total:=0
	for g in groups:total=maxi(total,lifetime(str(g)))
	return maxi(20,total)

func _live(b,f)->bool:
	return is_instance_valid(f) and b.fighters.has(f) and not b._absent(b.fighters.find(f)) and f.hp>0

func _groups_for(s:Dictionary,phase:String)->Array:
	var groups:Array=s.get("groups",[])
	if phase in ["flight","cue"]:
		return s.get("flight_groups",groups)
	if phase in ["hit","status","target_attempt","cast_target"]:
		return s.get("impact_groups",groups)
	return groups

func event(b,key:String,phase:String,source,target)->void:
	var s:=spec(key)
	if s.is_empty() or not is_instance_valid(source):return
	var actor=target if phase in ["hit","status","target_attempt","cast_target"] or (phase=="cast" and s.get("target_field",false)) else source
	if not is_instance_valid(actor):return
	# A single event can be supported by both a real marker and a real stage
	# change in the same tick. They must not draw twice.
	for e in events:
		if e.key==key and e.actor==actor and int(e.start)==b.frame_number:
			if e.phase==phase:return
			if e.phase=="target_attempt" and phase=="status":e.phase="status";return
			if e.phase=="status" and phase=="target_attempt":return
	var groups:Array=_groups_for(s,phase)
	var life:int=_duration(groups)
	if phase=="cue":life=12
	var ordinal:=0
	if key=="triple_kick" and phase=="hit":
		for prior in events:
			if prior.key==key and prior.actor==actor:ordinal+=1
	var at:Vector2=actor.position
	var h:float=actor.height
	var heading:Vector2=source.facing
	if is_instance_valid(target) and target!=source and target.position!=source.position:
		heading=source.position.direction_to(target.position)
	events.append({"key":key,"phase":phase,"source":source,"target":target,"actor":actor,
		"point":at,"height":h,"start":int(b.frame_number),"life":life,"groups":groups,
		"source_point":source.position,"source_height":source.height,"heading":heading,"ordinal":ordinal})
	draws[key]=int(draws.get(key,0))+1

func release_status(b,f,target,move:Dictionary)->void:
	var key:=String(move.get("pac_bulk_key",""))
	var s:=spec(key)
	if s.is_empty():return
	var mode:=String(s.get("mode","self"))
	# For targeted statuses, do not falsely depict the target affected at
	# release. A short caster cue precedes the actual stage/marker receipt.
	if mode=="target_status":
		event(b,key,"cue",f,target)
	elif mode=="target_cast":
		event(b,key,"cast_target",f,target)
	else:
		event(b,key,"cast",f,target)

func expire(b)->void:
	for i in range(events.size()-1,-1,-1):
		if b.frame_number-int(events[i].start)>=int(events[i].life):events.remove_at(i)

func _factor(view,at:Vector2)->float:
	return clampf(view.screen_scale(at)/0.48,.82,1.35)

func _scale(group:String,factor:float,wanted:float)->float:
	var g:=Defs.group(group)
	var largest:=1.0
	for xy in g.get("sizes",[]):
		largest=maxf(largest,maxf(float(xy[0]),float(xy[1])))
	return clampf(wanted/largest,.36,4.3)*factor

func _paint(c:CanvasItem,group:String,index:int,at:Vector2,factor:float,wanted:float,pivot:Vector2,alpha:float,angle:=0.0,tint:=Color.WHITE)->void:
	var frames:=sequence(group)
	if frames.is_empty():return
	var tex:Texture2D=frames[clampi(index,0,frames.size()-1)]
	if tex==null:return
	var size:Vector2=tex.get_size()*_scale(group,factor,wanted)
	if absf(angle)>.001:
		c.draw_set_transform(at,angle)
		c.draw_texture_rect(tex,Rect2(-size*pivot,size),false,Color(tint,alpha))
		c.draw_set_transform(Vector2.ZERO)
	else:
		c.draw_texture_rect(tex,Rect2(at-size*pivot,size),false,Color(tint,alpha))

func _paint_group(c:CanvasItem,group:String,age:int,life:int,at:Vector2,factor:float,wanted:float,pivot:Vector2,alpha:float,angle:=0.0,tint:=Color.WHITE)->void:
	var g:=Defs.group(group)
	if g.get("kind","sequence")=="sprites":
		var n:int=int(g.get("count",1))
		var p:=clampf(float(age)/maxf(1.,float(life)),0.,1.)
		for i in n:
			var a:=float(i)*TAU/maxf(1.,float(n))+p*2.1
			var q:=Vector2(cos(a)*32.,sin(a)*18.-18.)*factor
			_paint(c,group,i,at+q,factor,wanted*.48,Vector2(.5,.5),alpha,a*.12,tint)
	else:
		_paint(c,group,frame_index(group,age),at,factor,wanted,pivot,alpha,angle,tint)

func _tint(s:Dictionary,phase:String)->Color:
	var key:="flight_tint" if phase in ["flight","cue"] else "impact_tint" if phase in ["hit","status","target_attempt","cast_target"] else "tint"
	return Color(String(s.get(key,s.get("tint","#ffffff"))))

func draw(b,c:CanvasItem)->void:
	var concluded:bool=not b.result.is_empty()
	var view=b.world_view
	for f in b.fighters:
		if concluded or not _live(b,f) or f.action_slot<0:continue
		var m:Dictionary=f.move_at(f.action_slot)
		var key:=String(m.get("pac_bulk_key",""))
		var s:=spec(key)
		if s.is_empty():continue
		var groups:Array=_groups_for(s,"flight" if m.kind in ["projectile","homing"] or key in ["toxic","roar"] else "cast")
		if groups.is_empty():continue
		var age:int=b.frame_number-f.action_started
		var p:Vector2=view.screen_point(f.position,f.height+28.0*f.sprite_scale)
		if key in ["toxic","roar"]:
			var side:int=b.fighters.find(f)
			var other=b.fighters[1-side]
			if _live(b,other):
				var z:Vector2=view.screen_point(other.position,other.height+24.)
				p=p.lerp(z,clampf(float(age)/maxf(1.,float(age+f.windup_left)),0.,1.)*.86)
		_paint(c,str(groups[0]),frame_index(str(groups[0]),mini(age,12)),p,_factor(view,f.position),46.,Vector2(.5,.5),.65,0.,_tint(s,"flight"))
	for shot in b.projectiles:
		var key:=String(shot.move.get("pac_bulk_key",""))
		var s:=spec(key)
		if concluded or s.is_empty() or shot.frame>b.frame_number:continue
		var p:Vector2=view.screen_point(shot.position,shot.height+24.0)
		var age:int=b.frame_number-int(shot.release_frame)
		var factor:=_factor(view,shot.position)
		var heading:Vector2=view.screen_point(shot.position+Vector2(shot.direction)*50,shot.height+24.0)-p
		var groups:Array=_groups_for(s,"flight")
		for i in groups.size():
			var g:=String(groups[i])
			var ang:float=heading.angle()+float(s.get("rotation_offset",0.)) if bool(s.get("oriented",false)) else 0.
			_paint(c,g,frame_index(g,age+7),p-heading.normalized()*float(i)*12.,factor,64.,Vector2(.5,.5),.96,ang,_tint(s,"flight"))
	for e in events:
		var age:int=b.frame_number-int(e.start)
		if age<0 or age>=int(e.life):continue
		var s:=spec(String(e.key))
		var actor=e.actor
		var live:bool=_live(b,actor)
		var phase:String=e.phase
		if not live and phase in ["cast","status","cue"]:continue
		var at:Vector2=e.point
		var h:float=e.height
		# Impact decals stay at the physically hit point. Self and debuff
		# effects follow the live actor. Drain trails travel back to caster.
		if live and phase!="hit" and String(s.get("mode",""))!="field":at=actor.position;h=actor.height
		var factor:=_factor(view,at)
		var p:Vector2=view.screen_point(at,h+24.0)
		var mode:=String(s.get("mode","hit"))
		if mode=="drain" and phase=="hit":
			var part:=clampf(float(age)/maxf(1.,float(e.life)),0.,1.)
			p=p.lerp(view.screen_point(e.source_point,e.source_height+24.0),part)
		var pivot:=Vector2(.5,.5)
		var wanted:=float(s.get("size",110.0))
		if s.get("anchor","center")=="ground":
			p=view.screen_point(at,h+1.0);pivot=Vector2(.5,.80)
		if mode=="field":
			wanted=maxf(wanted,128.)
		var alpha:=1.0-smoothstep(.82,1.,float(age)/float(e.life))*.78
		if phase=="cue":wanted=44.;alpha=.6*(1.-float(age)/float(e.life))
		if bool(s.get("pop",false)):
			wanted*=lerpf(.25,1.0,smoothstep(0.,.42,float(age)/float(e.life)))
		if e.key=="triple_kick" and phase=="hit":
			var offsets:=[Vector2(38,0),Vector2(-32,18),Vector2(0,-30)]
			p+=Vector2(offsets[int(e.ordinal)%3])*factor
		var heading:Vector2=view.screen_point(at+Vector2(e.heading)*50.,h)-view.screen_point(at,h)
		var angle:float=heading.angle()+float(s.get("rotation_offset",0.)) if s.get("oriented",false) else 0.
		for i in e.groups.size():
			var g:=String(e.groups[i])
			_paint_group(c,g,age,int(e.life),p+Vector2(i*18.0,0)*factor,factor,wanted,pivot,alpha,angle,_tint(s,phase))

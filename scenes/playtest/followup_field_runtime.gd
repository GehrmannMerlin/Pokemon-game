extends RefCounted
## Drawing and receipts only. Status duration and HP belong to BattleStatus/battle.gd.
const Art = preload("res://scenes/playtest/followup_move_art.gd")
const Sfx = preload("res://scripts/audio/move_sfx.gd")
var flashes: Array[Dictionary] = []
var attached: Dictionary = {}

func reset()->void:
	flashes.clear()
	attached.clear()

## The target and the condition are both significant: one Pokémon may be
## seeded by this painter and simultaneously trapped by an unrelated move.
func has_attached_art(holder, key: String) -> bool:
	return attached.has(holder) and attached[holder].has(key)

func event(b,id:int,phase:String,source,target,life:int)->void:
	flashes.append({"id":id,"phase":phase,"source":source,"target":target,
		"a":source.position,"z":target.position,
		"ah":source.height+26.0*source.sprite_scale,"zh":target.height+26.0*target.sprite_scale,
		"start":b.frame_number,"life":life})

func transfer(b,id:int,victim,receiver,ooze:bool)->void:
	event(b,id,"ooze" if ooze else "drain",victim,receiver,42)
	Sfx.play_field_detail(b,id,&"ooze" if ooze else &"heal")

func applied(b,holder,key:String,source,context:Dictionary)->void:
	var move:Dictionary=context.get("move",{})
	if not move.get("followup_field",false):return
	var id:=int(move.official_move_id)
	if not ((id==73 and key=="寄生种子") or (id in [83,250] and key=="束缚")):return
	var records:Dictionary=attached.get(holder,{})
	records[key]={"id":id,"start":b.frame_number}
	attached[holder]=records
	if id==73:
		event(b,id,"hit",source,holder,32)
		Sfx.play_field_detail(b,id,&"plant")

func cleared(b,holder,key:String)->void:
	if not attached.has(holder) or not attached[holder].has(key):return
	var id:=int(attached[holder][key].id)
	attached[holder].erase(key)
	if attached[holder].is_empty():attached.erase(holder)
	event(b,id,"end",holder,holder,24)

func pulse(b,holder,other,key:String,loss:int,healed:int,reversed_loss:int)->void:
	if loss<=0 or not attached.has(holder) or not attached[holder].has(key):return
	var id:=int(attached[holder][key].id)
	event(b,id,"tick",holder,holder,35)
	if key=="寄生种子":
		if reversed_loss>0: transfer(b,73,holder,other,true)
		elif healed>0: transfer(b,73,holder,other,false)
		else: Sfx.play_field_detail(b,73,&"tick")
	else: Sfx.play_field_detail(b,id,&"tick")

func step(b)->void:
	for i in range(flashes.size()-1,-1,-1):
		if b.frame_number-int(flashes[i].start)>=int(flashes[i].life):
			flashes.remove_at(i)
	for actor in attached.keys():
		if not b.fighters.has(actor) or actor.hp<=0:
			attached.erase(actor)
			continue
		for key in attached[actor].keys():
			if not actor.effects.has(key):cleared(b,actor,key)

func draw(b,canvas:CanvasItem)->void:
	var view=b.world_view
	for f in b.fighters:
		if f.action_slot<0 or f.hp<=0 or b._absent(b.fighters.find(f)):continue
		var m:Dictionary=f.move_at(f.action_slot)
		if not m.get("followup_field",false):continue
		var target=f.pending_cast.get("field_target")
		if target==null:continue
		var id:=int(m.official_move_id)
		var lift:float=f.height+26.0*f.sprite_scale
		var a:Vector2=view.screen_point(f.position,lift)
		var z:Vector2=view.screen_point(target.position,target.height+26.0*target.sprite_scale)
		var age:int=b.frame_number-f.action_started
		var s:float=view.screen_scale(f.position)
		if m.kind=="dash" and f.pending_cast.has("rush_launch_frame"):
			var history:=PackedVector2Array()
			for pt:Vector2 in f.pending_cast.get("signature_trace",PackedVector2Array()):
				history.append(view.screen_point(pt,lift))
			var direction:Vector2=a.direction_to(z)
			if history.size()>1:direction=history[-2].direction_to(a)
			Art.draw_fx(canvas,id,"dash",history[0] if not history.is_empty() else a,a,s,age,0.65,direction,history)
		else:
			Art.draw_fx(canvas,id,"cast",a,z,s,age,clampf(float(age)/maxf(1.0,age+f.windup_left),0,1),a.direction_to(z))
	for shot in b.projectiles:
		if not shot.move.get("followup_field",false) or shot.frame>b.frame_number:continue
		var point:Vector2=shot.position
		var origin:Vector2=shot.get("field_origin",shot.source.position)
		var goal:Vector2=shot.get("field_goal",shot.target.position)
		var lift:float=shot.height+28.0
		var a:Vector2=view.screen_point(origin,lift)
		var z:Vector2=view.screen_point(point,lift)
		var v:Vector2=z.direction_to(view.screen_point(point+Vector2(shot.direction)*42.0,lift))
		Art.draw_fx(canvas,int(shot.move.official_move_id),"flight",a,z,view.screen_scale(point),
			b.frame_number-int(shot.release_frame),clampf(point.distance_to(origin)/maxf(1,goal.distance_to(origin)),0,1),v)
	if b.result.is_empty():
		for actor in attached:
			var side:int=b.fighters.find(actor)
			if side<0 or b._absent(side) or actor.hp<=0:continue
			var p:Vector2=view.screen_point(actor.position,actor.height+2.0)
			for key in attached[actor]:
				if not actor.effects.has(key):continue
				var mark:Dictionary=attached[actor][key]
				var ticking:=false
				if int(mark.id) in [83,250]:
					for fx:Dictionary in flashes:
						if fx.target==actor and fx.id==mark.id and fx.phase=="tick" and b.frame_number-int(fx.start)<int(fx.life):
							ticking=true
							break
				if not ticking:
					Art.draw_fx(canvas,int(mark.id),"idle",p,p,view.screen_scale(actor.position),b.frame_number-int(mark.start),0.65,Vector2.RIGHT)
	for fx in flashes:
		var age:=int(b.frame_number)-int(fx.start)
		if age>=int(fx.life):continue
		var p:=float(age)/float(fx.life)
		var a:Vector2=view.screen_point(fx.a,fx.ah)
		var z:Vector2=view.screen_point(fx.z,fx.zh)
		var s:float=view.screen_scale(fx.z)
		var target=fx.target
		var phase:String=fx.phase
		if phase in ["drain","ooze"]:
			if b.fighters.has(target) and not b._absent(b.fighters.find(target)):
				z=view.screen_point(target.position,target.height+26.0*target.sprite_scale)
			Art.draw_return(canvas,a,z,s,age,p,phase=="ooze")
		else:
			if phase in ["tick","end","recoil"] or (phase=="hit" and int(fx.id)==73):
				if b.fighters.has(target):
					z=view.screen_point(target.position,target.height+(26.0*target.sprite_scale if phase=="recoil" else 2.0))
				else:
					z=view.screen_point(fx.z,2.0)
				if phase in ["tick","end","recoil"]:a=z
			var art_age:=age
			if phase=="tick" and int(fx.id) in [83,250] and attached.has(target) and attached[target].has("束缚"):
				art_age=b.frame_number-int(attached[target]["束缚"].start)
			Art.draw_fx(canvas,int(fx.id),phase,a,z,s,art_age,p,a.direction_to(z))

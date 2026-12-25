extends RefCounted
## These moves are ordinary paid native projectiles with distinct world-space
## delivery geometry. Art never determines PP, damage or recharge.
const Art=preload("res://scenes/playtest/starter_ultimate_art.gd")
const LIFT:=31.0
var flashes:Array[Dictionary]=[]

func reset()->void:flashes.clear()
func expire(b)->void:
	for i in range(flashes.size()-1,-1,-1):
		if b.frame_number-int(flashes[i].start)>=int(flashes[i].life):flashes.remove_at(i)
func active(b,f)->bool:
	if not is_instance_valid(f) or f.hp<=0:return false
	var side:int=b.fighters.find(f)
	return side>=0 and not b._absent(side) and b._trainer_entrance.swaps[side].is_empty()
func valid_shot(b,shot:Dictionary)->bool:
	return active(b,shot.target) and (not shot.move.get("ultimate_stream",false) or active(b,shot.source))

func prepare(shot:Dictionary,resumed:bool)->void:
	var src=shot.source
	if not resumed:
		shot["ultimate_origin"]=src.position
		shot["ultimate_origin_height"]=src.height
		shot.position=src.position+Vector2(shot.direction)*minf(14.0,src.position.distance_to(shot.target.position)*0.5)
		if shot.move.get("ultimate_ground",false):shot.height=0.0
		shot["ultimate_trace"]=PackedVector2Array([src.position,shot.position])
	else:
		note_path(shot,shot.position)

func note_path(shot:Dictionary,point:Vector2)->void:
	var path:PackedVector2Array=shot.get("ultimate_trace",PackedVector2Array())
	if path.is_empty() or point.distance_squared_to(path[-1])>0.01:path.append(point)
	if path.size()>64:path.remove_at(0)
	shot["ultimate_trace"]=path

func advance_front(b,shot:Dictionary,previous_target:Vector2,previous_height:float,allow_hits:bool)->Dictionary:
	var start:Vector2=shot.position
	var dist:=float(shot.speed)/60.0
	var target=shot.target
	var id:=int(shot.move.official_move_id)
	var ground:bool=shot.move.get("ultimate_ground",false)
	var from_h:=float(shot.height)
	var next_h:=0.0 if ground else from_h
	var next:=start+Vector2(shot.direction)*dist
	var time:=-1.0
	var terminal:=false
	if allow_hits and target.hp>0:
		if id in [338,308]:
			var target_motion:Vector2=target.position-previous_target
			var aim:Vector2=b._clamp_position(target.position+target_motion*clampf((start.distance_to(target.position)-dist)/maxf(dist,1.0)*0.34,0,6))
			next=start.move_toward(aim,dist)
		if not ground:next_h=lerpf(from_h,float(target.height),0.36)
		var h0:=float(target.height) if is_inf(previous_height) else previous_height
		var radius:float=b._projectile_radius(shot)
		var a:Vector2=start-previous_target
		var z:Vector2=next-Vector2(target.position)
		time=b._swept_height_contact(a,z,from_h-h0,next_h-float(target.height),radius,24.0)
		if ground and time<0.0 and b._swept_circle_contact(a,z,radius)>=0.0:
			# A wave that passed under the enemy cannot silently camp until it lands.
			terminal=true
	return {"next":next,"height":next_h,"hit_time":time,"ultimate_terminal":terminal}

func event(b,id:int,phase:String,origin:Vector2,point:Vector2,height:float,source,life:int)->void:
	flashes.append({"id":id,"phase":phase,"origin":origin,"point":point,"height":height,
		"source":source,"start":int(b.frame_number),"life":life})

func end_shot(b,shot:Dictionary,point:Vector2=Vector2.INF,height:float=INF)->void:
	if shot.get("ultimate_ended",false):return
	shot["ultimate_ended"]=true
	var id:=int(shot.move.official_move_id)
	var at:Vector2=point if point.is_finite() else Vector2(shot.position)
	var lift:float=float(shot.height) if is_inf(height) else height
	if not shot.get("ultimate_confirmed",false) or id==308:
		event(b,id,"retract" if id==308 else "miss",shot.ultimate_origin,at,lift,shot.source,14 if id==308 else 12)
	b._move_audio.contact(shot.cast)

func settle(b,hit:Dictionary)->void:
	var shot:Dictionary=hit.get("ultimate_shot",{})
	if shot.is_empty():return
	var target=hit.target
	var src=hit.source
	var id:=int(hit.move.official_move_id)
	var connected:bool=int(hit.get("hp_lost",0))>0 or hit.get("ultimate_substitute",false)
	shot["ultimate_confirmed"]=connected
	end_shot(b,shot)
	if connected:
		# Terminal tree/explosion/crown is frozen at the actual contact footprint:
		# native hit retreat may subsequently move the target.
		event(b,id,"hit",shot.ultimate_origin,target.position,target.height,src,44 if id!=308 else 36)

func draw(b,c:CanvasItem)->void:
	var v=b.world_view
	for f in b.fighters:
		if f.hp<=0:continue
		if f.action_slot>=0:
			var move:Dictionary=f.move_at(f.action_slot)
			if move.get("starter_ultimate",false) and not move.get("frenzy_enclosure",false) and not move.get("blast_burn_field",false):
				var target=f.pending_cast.get("ultimate_target")
				if is_instance_valid(target):
					var id:=int(move.official_move_id)
					var h:=LIFT if id==308 else 1.0
					var a:Vector2=v.screen_point(f.position,f.height+h)
					var z:Vector2=v.screen_point(target.position,target.height+h)
					var age:int=b.frame_number-int(f.action_started)
					Art.draw_fx(c,id,"cast",a,z,v.screen_scale(f.position),age,clampf(float(age)/maxf(1.0,age+f.windup_left),0,1),a.direction_to(z))
		elif f.recharge_left>0 and f.released_slot>=0:
			var move:Dictionary=f.move_at(f.released_slot)
			if move.get("starter_ultimate",false) and not move.get("frenzy_enclosure",false) and not move.get("blast_burn_field",false):
				var elapsed:=int(move.recharge_frames)-int(f.recharge_left)
				# Art dissipates quickly; the full real 10s counter remains on HUD.
				if elapsed<42:
					var a:Vector2=v.screen_point(f.position,f.height+2.0)
					Art.draw_fx(c,int(move.official_move_id),"recovery",a,a,v.screen_scale(f.position),elapsed,float(elapsed)/42.0,Vector2.RIGHT)
	for shot:Dictionary in b.projectiles:
		if not shot.move.get("starter_ultimate",false) or shot.frame>b.frame_number:continue
		var id:=int(shot.move.official_move_id)
		var head:Vector2=shot.position
		var a:Vector2=shot.ultimate_origin
		var ah:=float(shot.ultimate_origin_height)
		if id==308 and active(b,shot.source):a=shot.source.position;ah=shot.source.height
		var raise:=LIFT if id==308 else 1.0
		var from:Vector2=v.screen_point(a,ah+raise)
		var to:Vector2=v.screen_point(head,float(shot.height)+raise)
		var history:=PackedVector2Array()
		for pos in shot.get("ultimate_trace",PackedVector2Array()):history.append(v.screen_point(pos,1.0))
		var d:Vector2=v.screen_point(head+Vector2(shot.direction)*34.0,float(shot.height)+raise)-to
		var age:int=b.frame_number-int(shot.release_frame)
		var p:=clampf(a.distance_to(head)/maxf(1.0,a.distance_to(shot.target.position)),0,1)
		Art.draw_fx(c,id,"flight",from,to,v.screen_scale(head),age,p,d.normalized(),history)
	for e:Dictionary in flashes:
		var id:int=e.id
		var point:Vector2=e.point
		var origin:Vector2=e.origin
		var ah:=0.0
		if id==308 and active(b,e.source):origin=e.source.position;ah=e.source.height
		var raise:=LIFT if id==308 else 1.0
		var from:Vector2=v.screen_point(origin,ah+raise)
		var to:Vector2=v.screen_point(point,float(e.height)+raise)
		var age:int=b.frame_number-int(e.start)
		Art.draw_fx(c,id,e.phase,from,to,v.screen_scale(point),age,clampf(float(age)/float(e.life),0,1),from.direction_to(to))

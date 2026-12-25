extends RefCounted
## Shared Battle hit resolver owns every actual HP/PP/status receipt.
const Art=preload("res://scenes/playtest/kinetic_six_move_art.gd")
const LIFT:=31.0
var flashes:Array[Dictionary]=[]
var shadows:Array[Dictionary]=[]
var receipts:Dictionary={}
var entry_spent:Dictionary={}

func reset()->void:
	flashes.clear();shadows.clear();receipts.clear();entry_spent.clear()

func event(b,id:int,phase:String,origin:Vector2,point:Vector2,height:float,target,life:int)->void:
	flashes.append({"id":id,"phase":phase,"origin":origin,"point":point,"height":height,"target":target,
		"start":int(b.frame_number),"life":life})

func withdraw(actor)->void:
	entry_spent.erase(actor)
	for holder in receipts.keys():
		if holder==actor or receipts[holder].attacker==actor:receipts.erase(holder)
	for i in range(shadows.size()-1,-1,-1):
		if shadows[i].source==actor or shadows[i].target==actor:shadows.remove_at(i)

func active(b,actor)->bool:
	if not is_instance_valid(actor) or actor.hp<=0:return false
	var side:int=b.fighters.find(actor)
	return side>=0 and not b._absent(side) and b._trainer_entrance.swaps[side].is_empty()

func available(b,fighter,move:Dictionary)->bool:
	if move.get("first_entry_action",false):return not entry_spent.has(fighter)
	if not move.get("counter_receipt",false):return true
	var r:Dictionary=receipts.get(fighter,{})
	return not r.is_empty() and int(r.amount)>0 and active(b,fighter) and active(b,r.attacker) and r.attacker!=fighter

func record(b,source,target,loss:int,move:Dictionary)->void:
	if loss<=0 or source==target or move.get("category","")=="status" or not active(b,source) or not active(b,target):return
	receipts[target]={"attacker":source,"amount":loss,"frame":int(b.frame_number)}
	for slot in target.moves:
		if slot.get("counter_receipt",false):
			event(b,68,"mark",source.position,target.position,target.height,target,23)
			break

func start(b,source,target,move:Dictionary)->void:
	var cast:Dictionary=source.pending_cast
	var id:=int(move.official_move_id)
	cast["kinetic_target"]=target
	if move.kind=="dash":cast["rush_target"]=target
	if not source.position.is_equal_approx(target.position):source.facing=source.position.direction_to(target.position)
	if id==252:
		cast["vvs_target"]=target;cast["vvs_hidden"]=true
		event(b,252,"warp_out",source.position,source.position+source.facing*34,source.height,null,8)
	elif id==80:
		cast.merge({"outrage_round":1,"outrage_total":b.condition_rng.randi_range(2,3),"rush_target":target})
	elif id==68:
		var r:Dictionary=receipts.get(source,{})
		cast["counter_value"]=int(r.get("amount",0))*2
		cast["counter_hitter"]=r.get("attacker")
		receipts.erase(source)

func launch_shadow(b,source,target,move:Dictionary,cast:Dictionary)->void:
	var aim:Vector2=source.position.direction_to(target.position)
	if aim.is_zero_approx():aim=source.facing
	shadows.append({"id":425,"move":move,"cast":cast,"source":source,"target":target,"origin":source.position,
		"position":source.position,"direction":aim,"height":source.height,"start":int(b.frame_number),"stage":0,"side":0.0})

func owns_shadow(fighter)->bool:
	for s in shadows:
		if s.source==fighter:return true
	return false

func expire(b)->void:
	for j in range(flashes.size()-1,-1,-1):
		if int(b.frame_number)-int(flashes[j].start)>=int(flashes[j].life):flashes.remove_at(j)

func finish(b)->void:
	shadows.clear()
	expire(b)

func step(b,hits:Array[Dictionary],previous:Array[Vector2],heights:Array[float])->void:
	expire(b)
	for i in range(shadows.size()-1,-1,-1):
		var s:Dictionary=shadows[i]
		var age:int=b.frame_number-int(s.start)
		if age<1:continue
		var a=s.source;var z=s.target
		if not active(b,a) or not active(b,z) or age>110:
			event(b,425,"retract",s.origin,s.position,s.height,null,10)
			shadows.remove_at(i)
			continue
		var here:Vector2=s.position
		var bound:Vector2=z.position
		var facing:Vector2=z.facing.normalized()
		if facing.is_zero_approx():facing=bound.direction_to(s.origin)
		if facing.is_zero_approx():facing=Vector2.RIGHT
		var lateral:=facing.orthogonal()
		var rear:Vector2=b._clamp_position(bound-facing*46.0)
		var left:Vector2=b._clamp_position(bound+lateral*83.0-facing*20.0)
		var right:Vector2=b._clamp_position(bound-lateral*83.0-facing*20.0)
		if int(s.stage)==0:
			if here.distance_to(bound)>155.0:
				s.position=here.move_toward(bound,minf(float(s.move.speed)/60.0,here.distance_to(bound)-130.0))
				s.direction=here.direction_to(s.position)
				continue
			s.side=1.0 if left.distance_to(bound)*2.0-here.distance_to(left)>=right.distance_to(bound)*2.0-here.distance_to(right) else -1.0
			s.stage=1
		var side_point:=left if s.side>0 else right
		var goal:=side_point if s.stage==1 else rear if s.stage==2 else bound
		var next:=here.move_toward(goal,float(s.move.speed)/60.0)
		if not next.is_equal_approx(here):s.direction=here.direction_to(next)
		s.position=next
		if int(s.stage)<3:
			if next.distance_to(goal)<2.0:s.stage=int(s.stage)+1
			continue
		var side:int=b.fighters.find(z)
		var t:float=b._swept_height_contact(here-previous[side],next-bound,float(s.height)-heights[side],float(s.height)-z.height,17.0,24.0)
		if t>=0.0:
			hits.append({"source":a,"target":z,"move":s.move,"cast":s.cast,"toward_impact":-Vector2(s.direction),
				"impact_point":here.lerp(next,t),"impact_height":z.height+LIFT})
			event(b,425,"retract",s.origin,here.lerp(next,t),s.height,null,10)
			shadows.remove_at(i)
		elif next.distance_to(bound)<1.0:
			event(b,425,"retract",s.origin,next,s.height,null,10)
			event(b,425,"miss",here,next,s.height,null,12)
			shadows.remove_at(i)

func settle(b,hit:Dictionary,_applied:bool)->void:
	var id:=int(hit.move.official_move_id)
	var src=hit.source;var target=hit.target
	var cast:Dictionary=hit.get("cast",{})
	var connected:bool=int(hit.get("hp_lost",0))>0 or hit.get("kinetic_substitute",false)
	if connected:
		var phase:="hit"
		if id==80:phase="final" if int(cast.get("outrage_round",1))==int(cast.get("outrage_total",2)) else "hit_%d"%int(cast.get("outrage_round",1))
		event(b,id,phase,src.position,target.position,target.height,target,26 if id==834 or id==68 else 21)
	elif not hit.get("protected",false):
		event(b,id,"miss",src.position,target.position,target.height,null,12)
	if id!=80:return
	if not connected or not active(b,src):
		b._outrage_runs.erase(src);return
	var round_number:=int(cast.outrage_round)
	var total:=int(cast.outrage_total)
	if round_number==total:
		b._outrage_runs.erase(src)
		b._pending_markers.append({"fighter":src,"source":src,"marker":"混乱","kinetic_petal":true})
		return
	if not active(b,target):
		b._outrage_runs.erase(src);return
	var axis:Vector2=src.position.direction_to(target.position)
	if axis.is_zero_approx():axis=src.facing
	var peel:Vector2=b._clamp_position(src.position-axis*58.0+axis.orthogonal()*95.0*(1.0 if round_number%2==1 else -1.0))
	b._outrage_runs[src]={"cast":cast,"target":target,"slot":int(cast.held_item_cast_slot),"next_round":round_number+1,
		"total":total,"wait":maxi(1,int(src.cooldown_totals[int(cast.held_item_cast_slot)])),"peel_point":peel,"petal":true}

func draw(b,c:CanvasItem)->void:
	var view=b.world_view
	for f in b.fighters:
		if f.action_slot<0 or f.hp<=0:continue
		var move:Dictionary=f.move_at(f.action_slot)
		if not move.get("kinetic_six",false) or f.pending_cast.get("vvs_hidden",false):continue
		var id:=int(move.official_move_id)
		var target=f.pending_cast.get("kinetic_target")
		if not is_instance_valid(target):continue
		var h:float=f.height+LIFT
		var a:Vector2=view.screen_point(f.position,h)
		var z:Vector2=view.screen_point(target.position,target.height+LIFT)
		var age:int=b.frame_number-int(f.action_started)
		var sc:float=view.screen_scale(f.position)
		if f.pending_cast.has("rush_launch_frame") and id in [834,80,68]:
			var trail:=PackedVector2Array()
			for q in f.pending_cast.get("signature_trace",PackedVector2Array()):trail.append(view.screen_point(q,h))
			if trail.size()>1:Art.draw_fx(c,id,"dash",trail[0],a,sc,age,0.65,trail[-2].direction_to(a),trail)
			continue
		var p:=clampf(float(age)/maxf(1.0,float(age+f.windup_left)),0,1)
		if id==68:Art.draw_fx(c,id,"cast",z,a,sc,age,p,z.direction_to(a))
		else:Art.draw_fx(c,id,"cast",a,z,sc,age,p,a.direction_to(z))
	for s:Dictionary in shadows:
		var at:Vector2=s.position
		var p:Vector2=view.screen_point(at,3.0)
		var a:Vector2=view.screen_point(s.origin,3.0)
		var z:Vector2=view.screen_point(at+Vector2(s.direction)*25,3.0)
		Art.draw_fx(c,425,"flight",a,p,view.screen_scale(at),b.frame_number-int(s.start),float(s.stage)/3.0,p.direction_to(z))
	for shot:Dictionary in b.projectiles:
		if not shot.move.get("kinetic_six",false) or shot.frame>b.frame_number:continue
		var at:Vector2=shot.position
		var a:Vector2=view.screen_point(shot.get("kinetic_origin",shot.source.position),shot.source.height+LIFT)
		var p:Vector2=view.screen_point(at,shot.height+LIFT)
		var d:Vector2=view.screen_point(at+Vector2(shot.direction)*30,shot.height+LIFT)-p
		Art.draw_fx(c,315,"flight",a,p,view.screen_scale(at),b.frame_number-int(shot.release_frame),0.6,d.normalized())
	for e:Dictionary in flashes:
		var p:Vector2=e.point
		var h:=float(e.height)+(3.0 if e.id==425 and e.phase in ["miss","retract"] else LIFT)
		if is_instance_valid(e.target):
			p=e.target.position;h=e.target.height+LIFT
		var a:Vector2=view.screen_point(e.origin,h)
		var z:Vector2=view.screen_point(p,h)
		var age:int=b.frame_number-int(e.start)
		Art.draw_fx(c,e.id,e.phase,a,z,view.screen_scale(p),age,clampf(float(age)/float(e.life),0,1),a.direction_to(z))

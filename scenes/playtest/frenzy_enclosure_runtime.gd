extends RefCounted
## A real, temporary world-space boundary; render geometry reads this state.
## One paid move, one final native HP resolution. Trees are not damage hitboxes.
const Art=preload("res://scenes/playtest/frenzy_enclosure_art.gd")
const SigilArt=preload("res://scenes/playtest/frenzy_large_sigil_art.gd")
const SIGIL:=16
const RISE:=14
const WHIP:=96
const TOTAL:=SIGIL+RISE+WHIP
const RADIUS:=150.0
const INNER:=132.0
const BOUNCE:=28.0
var rings:Array[Dictionary]=[]
var flashes:Array[Dictionary]=[]

func reset()->void:rings.clear();flashes.clear()
func active(b,f)->bool:
	if not is_instance_valid(f) or f.hp<=0:return false
	var side:int=b.fighters.find(f)
	return side>=0 and not b._absent(side) and b._trainer_entrance.swaps[side].is_empty()
func valid(b,r:Dictionary)->bool:return active(b,r.source) and active(b,r.target)
func ring_for(f)->Dictionary:
	for r in rings:
		if r.target==f and r.closed:return r
	return {}
func is_closed_for(f)->bool:return not ring_for(f).is_empty()
func allows_position(f,p:Vector2)->bool:
	var r:=ring_for(f)
	return r.is_empty() or p.distance_squared_to(Vector2(r.center))<=float(r.inner)*float(r.inner)+0.1
func move_allowed(f,move:Dictionary)->bool:
	if move.get("frenzy_enclosure",false):
		for r in rings:
			if r.source==f:return false
	return not is_closed_for(f) or not (move.get("six_lunge","")=="phantom_force" or move.get("frenzy_enclosure",false))
func can_start(b,f,move:Dictionary)->bool:
	if not move_allowed(f,move):
		b._show_feedback(f,"树壁封锁",Color("#e0ca91"))
		return false
	return true

## For an arena corner keep the body inside a complete logical disk, and
## intersect with arena bounds. Tree anchors are clipped to exactly that floor.
static func center_for(floor:Rect2,point:Vector2)->Vector2:
	var margin:=RADIUS*0.54
	return point.clamp(floor.position+Vector2.ONE*margin,floor.end-Vector2.ONE*margin)

func launch(b,source,target,move:Dictionary,cast:Dictionary)->void:
	var center:=center_for(b.FLOOR,target.position)
	rings.append({"id":338,"source":source,"target":target,"move":move,"cast":cast,"center":center,
		"radius":RADIUS,"inner":INNER,"start":int(b.frame_number),"release_frame":int(b.frame_number),
		"source_speed":source.panel[5],"age":0,"state":"sigil","closed":false,"closed_frame":-1,
		"origin":source.position,"sigil_target":target.position,"last_block":-10000})
func add_fx(b,r:Dictionary,phase:String,origin:Vector2,point:Vector2,life:int,skill:=false)->void:
	flashes.append({"id":338,"phase":phase,"start":int(b.frame_number),"life":life,"origin":origin,
		"point":point,"center":r.center,"radius":r.radius,"target":r.target,"skill":skill})
func expire(b)->void:
	for i in range(flashes.size()-1,-1,-1):
		if b.frame_number-int(flashes[i].start)>=int(flashes[i].life):flashes.remove_at(i)

func cleanup_clash(b,r:Dictionary)->void:
	for i in range(b.ranged_clashes.size()-1,-1,-1):
		var c:Dictionary=b.ranged_clashes[i]
		if c.has("frenzy_ring") and is_same(c.frenzy_ring,r):
			finish_counter_shot(b,c.first,c.position)
			b._note_cast_failure(c.first.get("cast",{}),"target_lost")
			b.ranged_clashes.remove_at(i)
			if b.ranged_clashes.is_empty():b._move_audio.resolve_clash(b,true)
func dissolve(b,r:Dictionary,reason:String="")->void:
	if not reason.is_empty():b._note_cast_failure(r.cast,reason)
	cleanup_clash(b,r)
	r.closed=false;r.state="dissolve"
	add_fx(b,r,"dissolve",r.center,r.center,26)
	rings.erase(r)
func withdraw(b,f)->void:
	for r in rings.duplicate():
		if r.source==f or r.target==f:dissolve(b,r,"target_lost")
func finish(b)->void:
	for r in rings.duplicate():dissolve(b,r,"target_lost")
	expire(b)
func begin_frame(b)->void:
	expire(b)
	for r in rings.duplicate():
		if not valid(b,r):
			dissolve(b,r,"target_lost")
			continue
		if r.state=="clash":continue
		r.age=int(r.age)+1
		if r.age<SIGIL:r.state="sigil"
		elif r.age<SIGIL+RISE:r.state="rise"
		elif not r.closed:
			var z=r.target
			# No pulling a target back into a telegraph it escaped before closure.
			if z.position.distance_to(r.center)>float(r.inner)+0.1 or z.height>=24.0:
				dissolve(b,r,"frenzy_escaped")
				continue
			r.closed=true;r.closed_frame=int(b.frame_number);r.state="whip"
			if z.phantom_phase!=&"":b._cancel(z)

## Robust continuous exit from inside a disk, independent of direction or dash speed.
## Returns -1 when no exit occurs; t=0 for an outward segment on the rim.
static func exit_fraction(a:Vector2,z:Vector2,c:Vector2,rad:float)->float:
	var q:=a-c
	var endq:=z-c
	if endq.length_squared()<=rad*rad+0.0001:return -1.0
	if q.length_squared()>rad*rad+0.1:return 0.0
	var d:=z-a
	var h:=d.length_squared()
	if h<0.000001:return 0.0
	var k:=2.0*q.dot(d)
	var g:=q.length_squared()-rad*rad
	var disc:=maxf(0.0,k*k-4.0*h*g)
	return clampf((-k+sqrt(disc))/(2.0*h),0.0,1.0)

func displacement_move(m:Dictionary)->bool:
	return m.kind=="dash" or m.has("slam_leap") or m.get("speed_blink",false)
func should_block_attack(f,target,m:Dictionary)->bool:
	return not f.pending_cast.get("frenzy_wall_blocked",false) and displacement_move(m) and is_closed_for(f) and not allows_position(f,target.position)
func wall_attack(b,f,p:Vector2)->void:
	var r:=ring_for(f)
	if r.is_empty() or f.pending_cast.get("frenzy_wall_blocked",false):return
	var center:Vector2=r.center
	var outward:=center.direction_to(p)
	if outward.is_zero_approx():outward=f.facing
	if outward.is_zero_approx():outward=Vector2.RIGHT
	var near:=center+outward*float(r.inner)
	var contact:Vector2=b._clamp_position(center+outward*float(r.radius))
	var endpoint:Vector2=near-outward*BOUNCE if f.position.distance_to(near)<100.0 else f.position-outward*BOUNCE
	if endpoint.distance_to(center)>float(r.inner):endpoint=center+center.direction_to(endpoint)*(float(r.inner)-BOUNCE)
	f.position=b._clamp_position(endpoint)
	f.pending_cast["frenzy_wall_blocked"]=true
	f.pending_cast["vvs_hidden"]=false
	if f.pending_cast.has("slam"):f.height=0.0
	f.dash_left=0.0
	f.lock_dash_pose=0
	f.hit_retreat_pending=false
	f.hit_retreat_left=0
	add_fx(b,r,"block",contact,f.position,18,true)
	b._show_feedback(f,"树壁阻挡",Color("#e8c982"))

func block_blink(b,f,point:Vector2)->bool:
	if is_closed_for(f) and not allows_position(f,point):
		wall_attack(b,f,point)
		return true
	return false

func constrain(b,f,previous:Vector2,allow_skill:bool)->bool:
	var r:=ring_for(f)
	if r.is_empty() or allows_position(f,f.position):return false
	var attempted:Vector2=f.position
	var center:Vector2=r.center
	var t:=exit_fraction(previous,attempted,center,float(r.inner))
	var contact:=previous.lerp(attempted,maxf(t,0.0)) if t>=0 and previous.distance_to(center)<=float(r.inner)+0.1 else center+center.direction_to(attempted)*float(r.inner)
	var outward:=center.direction_to(contact)
	if outward.is_zero_approx():outward=center.direction_to(attempted)
	if outward.is_zero_approx():outward=Vector2.RIGHT
	f.position=b._clamp_position(center+outward*(float(r.inner)-0.15))
	if allow_skill and f.action_slot>=0 and displacement_move(f.move_at(f.action_slot)) and (f.windup_left<=0 or f.pending_cast.has("slam")):
		wall_attack(b,f,center+outward*float(r.radius))
		return true
	# Walking, Shift and passive push can move within the ring but cannot exit it.
	# Do not cancel the original dodge i-frames just because its feet hit a wall.
	if not allow_skill:
		f.hit_retreat_left=0;f.hit_retreat_pending=false
		if f.ace_return_clock>=0:f.ace_return_clock=-1
	if b.frame_number-int(r.last_block)>=12:
		r.last_block=b.frame_number
		add_fx(b,r,"block",b._clamp_position(center+outward*float(r.radius)),f.position,12)
	return false

func block_direct(b,hit:Dictionary)->bool:
	if hit.has("frenzy_ring") or hit.source==hit.target or hit.get("frenzy_bypass",false):return false
	var r:=ring_for(hit.source)
	if r.is_empty() or allows_position(hit.source,hit.target.position):return false
	# Non-projectile effects which have no valid tree clash path cannot damage
	# through the enclosed wall. Their existing PP was spent at real release.
	b._note_cast_failure(hit.get("cast",{}),"frenzy_wall")
	b._move_audio.contact(hit.get("cast",{}))
	add_fx(b,r,"block",b._clamp_position(Vector2(r.center)+Vector2(r.center).direction_to(hit.target.position)*float(r.radius)),hit.source.position,15)
	return true

## Redirect actual in-ring shots to the first tree boundary (even when an
## opponent is also within the disk). Preclosure shots already outside continue.
func route_plan(b,plan:Dictionary)->void:
	var shot:Dictionary=plan.shot
	var r:=ring_for(shot.source)
	if r.is_empty():return
	var here:Vector2=shot.position
	if here.distance_to(r.center)>float(r.radius)+0.5 and int(shot.release_frame)<int(r.closed_frame):
		shot["frenzy_bypass"]=true
		return
	if shot.get("frenzy_bypass",false):return
	plan["frenzy_route"]=r
	plan["hit_time"]=-1.0
	if shot.has("wave"):
		plan["frenzy_next"]=shot.wave.origin+shot.wave.heading*shot.wave.front_at(b.frame_number)
		return
	var heading:Vector2=shot.get("frenzy_heading",here.direction_to(plan.next))
	if heading.is_zero_approx():heading=shot.direction
	if heading.is_zero_approx():heading=Vector2(r.center).direction_to(here)
	if heading.is_zero_approx():heading=Vector2.RIGHT
	shot["frenzy_heading"]=heading
	plan.next=here+heading*float(shot.speed)*b.STEP
	plan["ultimate_terminal"]=false

func plan_contact(b,plan:Dictionary)->Dictionary:
	var r:Dictionary=plan.get("frenzy_route",{})
	if r.is_empty() or not r.closed:return {}
	var shot:Dictionary=plan.shot
	var here:Vector2=shot.position
	var next:Vector2=plan.get("frenzy_next",plan.get("next",here))
	var padding:=minf(36.0,float(shot.move.get("width",28.0))*0.5)
	var effective:=float(r.radius)-padding
	var t:=exit_fraction(here,next,r.center,effective)
	# Rim anchors are clipped to the arena, so its true wall is the circle
	# intersected with FLOOR. Its visible straight edge portions are solid too.
	var floor:Rect2=b.FLOOR
	var velocity:=next-here
	var wall_t:float=INF
	if velocity.x>0.00001 and next.x>floor.end.x:wall_t=minf(wall_t,(floor.end.x-here.x)/velocity.x)
	elif velocity.x<-0.00001 and next.x<floor.position.x:wall_t=minf(wall_t,(floor.position.x-here.x)/velocity.x)
	if velocity.y>0.00001 and next.y>floor.end.y:wall_t=minf(wall_t,(floor.end.y-here.y)/velocity.y)
	elif velocity.y<-0.00001 and next.y<floor.position.y:wall_t=minf(wall_t,(floor.position.y-here.y)/velocity.y)
	var clipped:=wall_t<INF and (t<0.0 or wall_t<t)
	if clipped:t=clampf(wall_t,0.0,1.0)
	if t<0.0:return {}
	var point:=here.lerp(next,t)
	var axis:=Vector2(r.center).direction_to(point)
	if axis.is_zero_approx():axis=here.direction_to(next)
	if axis.is_zero_approx():axis=Vector2.RIGHT
	var at:Vector2=b._clamp_position(point if clipped else Vector2(r.center)+axis*float(r.radius))
	return {"frenzy_tree":true,"ring":r,"time":t,"position":at,"height":float(shot.get("height",0.0)),"axis":axis}

func finish_counter_shot(b,shot:Dictionary,point:Vector2)->void:
	var cast:Dictionary=shot.get("cast",{})
	if shot.has("wave"):
		shot.wave.finish_clash(b.frame_number,false)
		shot.wave.clash_followup=false
		shot.wave.spent=true
	else:
		b._clear_clash_followup(shot)
		if shot.move.get("starter_ultimate",false):b._ultimate.end_shot(b,shot,point,float(shot.height))
		b._finish_legendary(shot)
		b._finish_five_stream(shot)
		b._finish_lens_beam(shot)
		b._end_psybeam_stream(shot)
		if shot.has("ice_effect"):shot.ice_effect.stop(b.frame_number)
	b._move_audio.contact(cast)
func intercept(b,plan:Dictionary,contact:Dictionary)->void:
	var r:Dictionary=contact.ring
	if not r.closed or not valid(b,r):return
	var shot:Dictionary=plan.shot
	# Native hold places the real projectile head exactly at its swept collision.
	b._hold_ranged_attack(plan,float(contact.time))
	var at:Vector2=contact.position
	var eligible:bool=shot.move.get("category","")!="status" and float(shot.move.get("power",0))>0.0
	if not eligible or r.state=="clash":
		b._note_cast_failure(shot.get("cast",{}),"frenzy_wall")
		finish_counter_shot(b,shot,at)
		add_fx(b,r,"block",at,shot.source.position,12)
		return
	var acc:Dictionary={"source":shot.source,"target":r.source,"move":shot.move,"cast":shot.get("cast",{})}
	b._ensure_held_item_hit_ids(acc)
	if not b._passes_accuracy(acc):
		b._report_attack_accuracy_miss(acc,1.0)
		finish_counter_shot(b,shot,at)
		add_fx(b,r,"block",at,shot.source.position,14)
		return
	# Virtual participant represents the existing paid ring, not a projectile:
	# use the exact native elemental / power / time / speed winner calculation.
	var wall:Dictionary={"source":r.source,"target":r.target,"move":r.move,"cast":r.cast,
		"position":at,"height":float(contact.height),"direction":-Vector2(contact.axis),
		"color":b.type_color(r.move.type),"release_frame":r.release_frame,"source_speed":r.source_speed}
	var winner:int=b._clash_winner(shot,wall)
	if b.ranged_clashes.is_empty():b._move_audio.begin_clash(b,shot.move,r.move)
	r.state="clash"
	b.ranged_clashes.append({"frenzy_ring":r,"first":shot,"second":wall,"position":at,
		"height":contact.height,"axis":contact.axis,"start":int(b.frame_number),"winner":winner})
	add_fx(b,r,"clash",shot.source.position,at,18)
	b.last_notice="树壁对波";b.notice_left=70
## The defender already paid for the original attack. A win breaks the
## ring and returns that exact attack to the native flight/contact pipeline;
## no second cast, HP fabrication, hit-audio trigger, or target replacement.
func resume_counter_shot(b,shot:Dictionary,clash:Dictionary)->void:
	if shot.has("wave"):
		shot.wave.cast["frenzy_resumed_wave"]=true
		shot.wave.finish_clash(b.frame_number,true)
		shot.wave.clash_followup=true
	else:
		shot["frenzy_resumed"]=true
		shot["frenzy_accuracy_passed"]=true
		shot.erase("frenzy_heading")
		shot.erase("frenzy_bypass")
		b._resume_ranged_clash_projectile(shot,clash,true)
	# Match normal winner feedback and impact burst. Actual contact remains
	# deferred until the resumed attack reaches the original caster.
	var axis:Vector2=Vector2(clash.position).direction_to(shot.target.position)
	b._start_camera_shake(axis,8,12.0,b.SHAKE_CLASH)
	b._burst(clash.position,shot.color,"ranged_clash_break",clash.axis,24,clash.height)
	b.last_notice="%s  对波胜出 · 破阵追击"%shot.move.name
	b.notice_left=65
	b._show_feedback_at(clash.position,float(clash.height)+58.0,"破阵追击",Color("#ffe07a"))
func resolve_clash(b,clash:Dictionary)->void:
	var r:Dictionary=clash.frenzy_ring
	var shot:Dictionary=clash.first
	if not valid(b,r) or shot.source!=r.target or shot.target!=r.source:
		b._note_cast_failure(shot.get("cast",{}),"target_lost")
		finish_counter_shot(b,shot,clash.position)
		dissolve(b,r,"target_lost")
	elif clash.winner==0:
		b._show_feedback(r.target,"破阵成功",Color("#ffe4a0"))
		dissolve(b,r,"clash_dissipated")
		resume_counter_shot(b,shot,clash)
	else:
		b._note_cast_failure(shot.get("cast",{}),"clash_dissipated")
		finish_counter_shot(b,shot,clash.position)
		if clash.winner<0:
			b._show_feedback(r.target,"对波平局  树壁消散",Color("#ffe4a0"))
			dissolve(b,r,"clash_dissipated")
		else:
			# Continue the actual whip animation and original final hit when
			# the trees win. A melee wall-bounce never cancels this ring either.
			r.state="whip"
			r.age=mini(int(r.age),TOTAL-12)
			b._show_feedback(r.target,"树壁守住",Color("#d2dfab"))

func settle_due(b,hits:Array[Dictionary])->void:
	for r in rings.duplicate():
		if r.state=="clash" or int(r.age)<TOTAL:continue
		if not valid(b,r) or not r.closed:
			dissolve(b,r,"target_lost");continue
		var t=r.target;var src=r.source
		if t.height>=24.0 or Vector2(t.position).distance_to(r.center)>float(r.inner)+0.1:
			dissolve(b,r,"frenzy_escaped");continue
		r.closed=false;r.state="finishing"
		rings.erase(r)
		hits.append({"source":src,"target":t,"move":r.move,"cast":r.cast,"frenzy_ring":r,
			"toward_impact":Vector2(t.position).direction_to(src.position),
			"impact_point":t.position,"impact_height":t.height+26.0})
func settle(b,hit:Dictionary)->void:
	var r:Dictionary=hit.frenzy_ring
	add_fx(b,r,"dissolve",r.center,r.center,30)
	if int(hit.get("hp_lost",0))>0 or hit.get("ultimate_substitute",false):
		add_fx(b,r,"hit",r.center,hit.target.position,35)

func rim(b,v,c:Vector2,rad:float)->PackedVector2Array:
	var pts:=PackedVector2Array()
	for i in 24:pts.append(v.screen_point(b._clamp_position(c+Vector2.from_angle(TAU*i/24.0)*rad),1.0))
	return pts
func draw_sigils(b,c:CanvasItem)->void:
	for f in b.fighters:
		if f.hp<=0:continue
		if f.action_slot>=0 and f.move_at(f.action_slot).get("frenzy_enclosure",false):
			var target=f.pending_cast.get("ultimate_target")
			if not is_instance_valid(target):continue
			var age:int=b.frame_number-int(f.action_started)
			SigilArt.draw_large_sigils(c,null,f.position,target.position,b.FLOOR,age,clampf(float(age)/maxf(1.0,age+f.windup_left),0,1),1.0)
	for r in rings:
		if r.state=="sigil":
			SigilArt.draw_large_sigils(c,null,r.origin,r.sigil_target,b.FLOOR,int(r.age),1.0,1.0)
		elif r.state=="rise":
			var grow:=clampf(float(int(r.age)-SIGIL)/RISE,0,1)
			SigilArt.draw_large_sigils(c,null,r.origin,r.sigil_target,b.FLOOR,int(r.age),1.0,1.0-grow)
func draw(b,c:CanvasItem)->void:
	var view=b.world_view
	for r:Dictionary in rings:
		var center:Vector2=r.center
		var p:Vector2=view.screen_point(center,1)
		var target:Vector2=view.screen_point(r.target.position,1)
		var sc:float=view.screen_scale(center)
		var pts:=rim(b,view,center,float(r.radius))
		var age:=int(r.age)
		if r.state=="sigil":continue
		elif r.state=="rise":Art.draw_fx(c,338,"rise",p,p,sc,age,float(age-SIGIL)/RISE,Vector2.RIGHT,pts)
		elif r.state=="clash":Art.draw_fx(c,338,"closed",p,p,sc,b.frame_number,1.0,p.direction_to(target),pts)
		else:Art.draw_fx(c,338,"whip",p,target,sc,age,clampf(float(age-SIGIL-RISE)/WHIP,0,1),p.direction_to(target),pts)
	for e:Dictionary in flashes:
		if e.phase=="clash":continue # native hold painter keeps the real enemy projectile and tree point connected
		var center:Vector2=e.center
		var a:Vector2=view.screen_point(e.origin,1)
		var z:Vector2=view.screen_point(e.point,1)
		var age:int=b.frame_number-int(e.start)
		Art.draw_fx(c,338,e.phase,a,z,view.screen_scale(center),age,clampf(float(age)/float(e.life),0,1),a.direction_to(z),rim(b,view,center,float(e.radius)))

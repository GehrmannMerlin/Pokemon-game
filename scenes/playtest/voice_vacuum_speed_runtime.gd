extends RefCounted
## Screen particles never deal damage. All three are resolved by Battle._apply_hit.
const Art = preload("res://scenes/playtest/voice_vacuum_speed_art.gd")
const FloorArt = preload("res://scenes/playtest/arena_art.gd")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const LIFT := 31.0
var waves: Array[Dictionary] = []
var flashes: Array[Dictionary] = []

func reset() -> void:
	waves.clear()
	flashes.clear()

func event(b, move:Dictionary, phase:String, start:Vector2, finish:Vector2, height:float, target, life:int)->void:
	flashes.append({"id":int(move.official_move_id),"phase":phase,"origin":start,"point":finish,"height":height,
		"start":int(b.frame_number),"target":target,"life":life})

## Cumulative floors sum to the exact original integer damage (including very
## small budgets). For a normal 40-HP attack: 6 + 6 + 6 + 6 + 16.
static func share(budget:int,index:int)->int:
	var before:=floori(budget*0.15*float(index-1)+0.00001)
	var after:=budget if index==5 else floori(budget*0.15*float(index)+0.00001)
	return maxi(0,after-before)

## Real one-frame relocation on the flat battle navigation rectangle. Try the
## victim's front first; rotate around an arena edge rather than cross its wall.
## Never change physical height or _absent: incoming attacks still affect us.
func blink(b,source,target,point:Vector2,move:Dictionary)->bool:
	source.pending_cast["vvs_hidden"]=false
	var side:int=b.fighters.find(target)
	if side<0 or source.pending_cast.get("vvs_target")!=target or target.hp<=0 or b._absent(side) or not b._trainer_entrance.swaps[side].is_empty():
		return false
	if not b._height_contact(source,target):return false
	var front:Vector2=target.facing.normalized()
	if front.is_zero_approx():front=point.direction_to(source.position)
	if front.is_zero_approx():front=Vector2.RIGHT
	for degrees in [0,30,-30,60,-60,90,-90,120,-120,150,-150,180]:
		var candidate:Vector2=point+front.rotated(deg_to_rad(degrees))*35.0
		if not b.FLOOR.grow(-0.1).has_point(candidate) or not b._frenzy.allows_position(source,candidate):continue
		source.position=candidate
		source.facing=candidate.direction_to(point)
		source.attack_direction=source.facing
		source.pending_cast["vvs_arrived"]=true
		if move.get("kinetic_six",false):
			b._kinetic.event(b,252,"warp_in",candidate-source.facing*30.0,candidate,source.height,null,9)
		else:event(b,move,"warp_in",candidate-source.facing*30.0,candidate,source.height,null,9)
		return true
	if b._frenzy.is_closed_for(source):b._frenzy.wall_attack(b,source,point)
	return false

func launch(b,source,target,move:Dictionary,cast:Dictionary)->void:
	var axis:Vector2=source.position.direction_to(target.position)
	if axis.is_zero_approx(): axis=source.facing
	source.facing=axis
	waves.append({"id":574,"move":move,"cast":cast,"source":source,"target":target,"origin":source.position,
		"axis":axis,"height":source.height,"reach":float(move.reach),"half":deg_to_rad(float(move.voice_half_angle)),
		"start":int(b.frame_number),"frames":int(move.voice_travel_frames),"age":0,"spent":false})

## Solve |previous + t*motion| = radius + t*growth; test angle and height at crossing,
## not only at frame boundaries (fast sidesteps and dodges remain predictable).
static func crossing(a:Vector2,z:Vector2,r0:float,r1:float,axis:Vector2,half:float,h0:float,h1:float)->float:
	var m:=z-a
	var growth:=r1-r0
	var q:=m.length_squared()-growth*growth
	var r:=2.0*(a.dot(m)-r0*growth)
	var s:=a.length_squared()-r0*r0
	var roots:=PackedFloat32Array()
	if absf(q)<0.0001:
		if absf(r)>0.0001: roots.append(-s/r)
		elif absf(s)<0.0001: roots.append(0)
	else:
		var d:=r*r-4.0*q*s
		if d<0.0: return -1
		var root:=sqrt(d)
		roots.append((-r-root)/(2.0*q))
		roots.append((-r+root)/(2.0*q))
	roots.sort()
	for t:float in roots:
		if t< -0.00001 or t>1.00001: continue
		t=clampf(t,0,1)
		var p:=a.lerp(z,t)
		if absf(lerpf(h0,h1,t))<24.0 and (p.is_zero_approx() or axis.dot(p.normalized())>=cos(half)-0.0001):
			return t
	return -1

## A decisive hit may end the round before the fan reaches its far edge.
## Do not leave a still wave on the result screen, but let its true hit fade out.
func finish(b)->void:
	waves.clear()
	_expire_flashes(b)

func _expire_flashes(b)->void:
	for i in range(flashes.size()-1,-1,-1):
		if b.frame_number-flashes[i].start >= flashes[i].life: flashes.remove_at(i)

func step(b,hits:Array[Dictionary],old_pos:Array[Vector2],old_height:Array[float])->void:
	_expire_flashes(b)
	for i in range(waves.size()-1,-1,-1):
		var w:Dictionary=waves[i]
		w.age=int(b.frame_number)-int(w.start)
		if int(w.age)>int(w.frames):
			waves.remove_at(i)
			continue
		if w.spent or w.age<1:continue
		var target=w.target
		var side:int=b.fighters.find(target)
		if side<0 or b._absent(side) or not b._trainer_entrance.swaps[side].is_empty() or target.hp<=0:
			w.spent=true
			continue
		var dr:=float(w.reach)/float(w.frames)
		var t:=crossing(old_pos[side]-Vector2(w.origin),Vector2(target.position)-Vector2(w.origin),
			dr*(int(w.age)-1),dr*int(w.age),w.axis,w.half,old_height[side]-float(w.height),float(target.height)-float(w.height))
		if t>=0:
			w.spent=true
			hits.append({"source":w.source,"target":target,"move":w.move,"cast":w.cast,
				"toward_impact":Vector2(target.position).direction_to(w.origin)})
		elif w.age==w.frames:
			event(b,w.move,"miss",w.origin,Vector2(w.origin)+Vector2(w.axis)*float(w.reach),w.height,null,12)

func draw(b,canvas:CanvasItem)->void:
	var v=b.world_view
	for f in b.fighters:
		if f.hp<=0 or f.action_slot<0:continue
		var move:Dictionary=f.move_at(f.action_slot)
		if not move.get("voice_vacuum_speed",false):continue
		var target=f.pending_cast.get("vvs_target")
		if not is_instance_valid(target):continue
		var id:=int(move.official_move_id)
		var scale:float=v.screen_scale(f.position)
		var lift:=float(f.height)+LIFT
		var p:Vector2=v.screen_point(f.position,lift)
		var aim:Vector2=v.screen_point(target.position,float(target.height)+LIFT)
		var age:=int(b.frame_number)-int(f.action_started)
		if id==245 and f.pending_cast.get("vvs_hidden",false):continue
		Art.draw_fx(canvas,id,"cast",p,aim,scale,age,clampf(float(age)/maxf(1.0,float(age+f.windup_left)),0,1),p.direction_to(aim))
	for w:Dictionary in waves:
		var u:=clampf(float(w.age)/float(w.frames),0,1)
		var r:=float(w.reach)*u
		if r<0.01:continue
		var origin:Vector2=w.origin
		var axis:Vector2=w.axis
		var lift:=float(w.height)+LIFT
		var start:Vector2=v.screen_point(origin,lift)
		var center:Vector2=v.screen_point(origin+axis*r,lift)
		var arc:=PackedVector2Array()
		for j in 25:
			arc.append(v.screen_point(origin+axis.rotated(lerpf(-float(w.half),float(w.half),j/24.0))*r,lift))
		Art.draw_fx(canvas,574,"flight",start,center,v.screen_scale(origin+axis*r),w.age,u,start.direction_to(center),arc)
	for shot:Dictionary in b.projectiles:
		if not shot.move.get("voice_vacuum_speed",false) or shot.frame>b.frame_number:continue
		var xy:Vector2=shot.position
		var origin:Vector2=shot.vvs_origin
		var p:Vector2=v.screen_point(xy,shot.height+LIFT)
		var start:Vector2=v.screen_point(origin,shot.source.height+LIFT)
		var axis:Vector2=v.screen_point(xy+Vector2(shot.direction)*30.0,shot.height+LIFT)-p
		Art.draw_fx(canvas,410,"flight",start,p,v.screen_scale(xy),b.frame_number-int(shot.release_frame),
			clampf(xy.distance_to(origin)/maxf(1.0,origin.distance_to(shot.target.position)),0,1),axis.normalized())
	for e:Dictionary in flashes:
		var xy:Vector2=e.point
		var lift:=float(e.height)+LIFT
		if is_instance_valid(e.target):
			xy=e.target.position
			lift=e.target.height+LIFT
		var start:Vector2=v.screen_point(e.origin,lift)
		var finish:Vector2=v.screen_point(xy,lift)
		var age:=int(b.frame_number)-int(e.start)
		Art.draw_fx(canvas,e.id,e.phase,start,finish,v.screen_scale(xy),age,clampf(float(age)/float(e.life),0,1),start.direction_to(finish))

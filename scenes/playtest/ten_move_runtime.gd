extends RefCounted
## Presentation consumes real casts, position history and settlement receipts.
## Sacred Sword uses the exact caster-centered polygon for preview and collision.
## Ordinary movement is locked by Battle; genuine displacement refreshes the footprint.
const Art=preload("res://scenes/playtest/ten_move_art.gd")
const Disk=preload("res://scenes/playtest/bulldoze_area.gd")
const FRACTION:=0.30
const LIFT:=31.0
var flashes:Array[Dictionary]=[]

func reset()->void: flashes.clear()

static func radius_for(at:Vector2)->float:
	var floor_rect:Rect2=Disk.FLOOR
	var target:=floor_rect.get_area()*FRACTION
	var lo:=sqrt(target/PI)
	var hi:=3.0*lo
	for i in 22:
		var mid:float=(lo+hi)*0.5
		if Disk.covered_area(at,mid)<target:lo=mid
		else:hi=mid
	return hi

static func footprint(at:Vector2,radius:float=-1.0)->PackedVector2Array:
	var floor_rect:Rect2=Disk.FLOOR
	if radius<=0.0:radius=radius_for(at)
	var ring:=PackedVector2Array()
	for i in 96:ring.append(at+Vector2.from_angle(TAU*float(i)/96.0)*radius)
	var bounds:=PackedVector2Array([floor_rect.position,Vector2(floor_rect.end.x,floor_rect.position.y),floor_rect.end,Vector2(floor_rect.position.x,floor_rect.end.y)])
	var clipped:=Geometry2D.intersect_polygons(ring,bounds)
	return clipped[0] if not clipped.is_empty() else PackedVector2Array()

func start(b,f,t,m:Dictionary)->void:
	var cast:Dictionary=f.pending_cast
	cast["ten_target"]=t
	if not f.position.is_equal_approx(t.position):f.facing=f.position.direction_to(t.position)
	if m.kind=="dash":cast["rush_target"]=t
	if m.get("sacred_area",false):
		cast["ten_duration"]=maxi(1,f.windup_left)
		cast["ten_direction"]=f.facing
		if Vector2(cast.ten_direction).is_zero_approx():cast["ten_direction"]=Vector2.RIGHT
		refresh_caster(f,cast)

# Shared geometry refresh. Only real displacement can move the ring centre; the target
# cannot drag the area or change the sword's chosen orientation after casting.
func refresh_caster(f,cast:Dictionary)->void:
	if not cast.has("ten_direction"):return
	var at:Vector2=f.position
	if not cast.has("ten_polygon") or cast.get("ten_center")!=at:
		var radius:=radius_for(at)
		cast["ten_center"]=at
		cast["ten_radius"]=radius
		cast["ten_polygon"]=footprint(at,radius)
	cast["ten_height"]=f.height

func event(b,id:int,phase:String,source,target,life:int,extras:Dictionary={})->void:
	var p:Vector2=target.position
	flashes.append({"id":id,"phase":phase,"origin":source.position,"point":p,"height":target.height,
		"direction":source.facing,"start":int(b.frame_number),"life":life,
		"ctx":{"airborne":not target.grounded()}.merged(extras,true)})

func recall(b,f)->void:
	var side:int=b.fighters.find(f)
	if side<0 or side>=b._trainer_entrance.trainers.size():return
	var swap:Dictionary=b._trainer_entrance.swaps[side]
	if swap.is_empty():return
	flashes.append({"id":369,"phase":"return","origin":swap.origin,"origin_height":swap.lift,
		"point":b._trainer_entrance.trainers[side],"height":b._trainer_entrance._throw_lift(side),
		"start":int(b.frame_number),"life":int(b._trainer_entrance.RECALL),"direction":f.facing,"ctx":{}})

func sword(b,source,target,move:Dictionary,cast:Dictionary,hits:Array[Dictionary])->void:
	refresh_caster(source,cast) # authoritative settlement, independent of redraw timing
	var outline:PackedVector2Array=cast.ten_polygon
	var can_hit:bool=b._height_contact(source,target) and Geometry2D.is_point_in_polygon(target.position,outline)
	flashes.append({"id":533,"phase":"after","point":cast.ten_center,"height":cast.ten_height,"origin":source.position,
		"direction":cast.ten_direction,"start":int(b.frame_number),"life":26,"polygon":outline,"radius":cast.ten_radius})
	if can_hit:
		var incoming:Vector2=target.position.direction_to(source.position)
		if incoming.is_zero_approx():incoming=-Vector2(cast.ten_direction)
		hits.append({"source":source,"target":target,"move":move,"cast":cast,"power_multiplier":source.action_power_multiplier,
			"toward_impact":incoming})
	else:
		event(b,533,"miss",source,target,12)

func expire(b)->void:
	for i in range(flashes.size()-1,-1,-1):
		if b.frame_number-int(flashes[i].start)>=int(flashes[i].life):flashes.remove_at(i)

func prepare_actor(b,f)->void:
	var proxy:Sprite3D=b.world_view.sprite_for(f)
	if not is_instance_valid(proxy) or not proxy.has_meta("ten_move_finish"):return
	if proxy.material_override!=proxy.get_meta("ten_move_finish"):return
	for hit:Dictionary in b.bursts:
		if hit.get("kind","")=="lb_hit" and hit.get("style","")=="confusion" and hit.get("victim")==f and int(hit.left)>0:
			Art.sync_actor(b.world_view,f,0,0,0)
			return

func actor(b,f)->void:
	var id:=0;var strength:=0.0;var age:=0
	if f.hp>0 and b.fighters.has(f) and not b._absent(b.fighters.find(f)):
		var slot:int=f.action_slot if f.action_slot>=0 else f.released_slot if f.attack_flash>0 else -1
		if slot>=0 and f.move_at(slot).get("ten_move",false):
			id=int(f.move_at(slot).official_move_id);age=int(b.frame_number-f.action_started)
			strength=clampf((age+1)/7.0,0.1,1.0) if f.action_slot>=0 else clampf(f.attack_flash/6.0,0.0,1.0)
	Art.sync_actor(b.world_view,f,id if id in [231,442,224,229] else 0,age,strength)

func area_draw(c,view,center:Vector2,poly:PackedVector2Array,radius:float,h:float,dir:Vector2,age:int,p:float,phase:String)->void:
	var edge:=PackedVector2Array()
	for point in poly:edge.append(view.screen_point(point,1.5))
	var g:Vector2=view.screen_point(center,1.5)
	var chest:Vector2=view.screen_point(center,h+LIFT)
	var forward_ground:Vector2=view.screen_point(center+dir*radius,1.5)
	var side_ground:Vector2=view.screen_point(center+dir.orthogonal()*radius,1.5)
	var projected_dir:Vector2=view.screen_point(center+dir*50.0,1.5)-g
	Art.draw_fx(c,533,"area",chest,g,view.screen_scale(center),age,p,projected_dir.normalized(),PackedVector2Array(),
		{"outline":edge,"center_ground":g,"sword_phase":phase,"forward_ground":forward_ground,"side_ground":side_ground})

func draw(b,c:CanvasItem)->void:
	var view=b.world_view
	for f in b.fighters:
		if f.action_slot<0 or f.hp<=0:continue
		var m:Dictionary=f.move_at(f.action_slot)
		if not m.get("ten_move",false):continue
		var cast:Dictionary=f.pending_cast
		var target=cast.get("ten_target")
		if not is_instance_valid(target):continue
		var id:=int(m.official_move_id)
		var age:int=b.frame_number-f.action_started
		if id==533:
			var total:int=cast.ten_duration
			var p:=clampf(float(age)/maxf(1,total),0,1)
			var phase:="warn" if p<0.52 else "swing"
			var part:float=p/0.52 if p<0.52 else (p-0.52)/0.48
			area_draw(c,view,cast.ten_center,cast.ten_polygon,cast.ten_radius,cast.ten_height,cast.ten_direction,age,part,phase)
			continue
		var sc:float=view.screen_scale(f.position)
		var a:Vector2=view.screen_point(f.position,f.height+LIFT)
		var z:Vector2=view.screen_point(target.position,target.height+LIFT)
		var dir:Vector2=a.direction_to(z)
		var ctx:={"airborne":not f.grounded()}
		if id in [231,442,224]:ctx.merge(Art.anchors(view,f),true)
		if cast.has("rush_launch_frame"):
			var trail:=PackedVector2Array()
			for q in cast.get("signature_trace",PackedVector2Array()):trail.append(view.screen_point(q,f.height+LIFT))
			if trail.size()>0:Art.draw_fx(c,id,"rush",trail[0],a,sc,age,0.65,dir,trail,ctx)
		else:Art.draw_fx(c,id,"cast",a,z,sc,age,clampf(float(age)/maxf(1,age+f.windup_left),0,1),dir,PackedVector2Array(),ctx)
	for s:Dictionary in b.projectiles:
		if not s.move.get("ten_move",false) or s.frame>b.frame_number:continue
		var p:Vector2=view.screen_point(s.position,s.height+LIFT)
		var a:Vector2=view.screen_point(s.get("ten_origin",s.source.position),s.source.height+LIFT)
		var dir:Vector2=view.screen_point(s.position+Vector2(s.direction)*20,s.height+LIFT)-p
		Art.draw_fx(c,420,"flight",a,p,view.screen_scale(s.position),b.frame_number-int(s.release_frame),0.6,dir.normalized())
	for e:Dictionary in flashes:
		var age:int=b.frame_number-int(e.start)
		var p:=clampf(float(age)/float(e.life),0,1)
		if e.phase=="return":
			var hand:Vector2=view.screen_point(e.point,e.height)
			var start:Vector2=view.screen_point(e.origin,e.origin_height)
			var progress:=smoothstep(0.0,1.0,p)
			var path:=PackedVector2Array()
			for j in 9:
				var q:=clampf(progress-(8-j)*.038,0.0,1.0)
				path.append(start.lerp(hand,q)+Vector2.UP*13.0*sin(PI*q))
			Art.draw_fx(c,369,"return",path[0],path[-1],view.screen_scale(e.origin),age,p,start.direction_to(hand),path)
			continue
		if e.phase=="after":
			area_draw(c,view,e.point,e.polygon,e.radius,e.height,e.direction,age,p,"after")
			continue
		var a:Vector2=view.screen_point(e.origin,e.height+LIFT)
		var z:Vector2=view.screen_point(e.point,e.height+LIFT)
		var dir:Vector2=view.screen_point(e.point+Vector2(e.direction)*20,e.height+LIFT)-z
		Art.draw_fx(c,e.id,e.phase,a,z,view.screen_scale(e.point),age,p,dir.normalized(),PackedVector2Array(),e.ctx)

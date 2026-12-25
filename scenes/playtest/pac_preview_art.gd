extends RefCounted
## Local evaluation of the unchanged PNG animations from Pokemon Auto Chess.
## The effects consume real battle events; they do not apply damage, statuses or stats.
## Source provenance and rights caveat: assets/art/pac_preview/manifest.json.
const GROUPS := {
	275:["ingrain",46],861:["ice_spinner",41],95:["hypnosis",39],506:["hex",37],
	491:["acid_spray",32],417:["nasty_plot",30],317:["rock_tomb",22],115:["reflect",14],
	517:["inferno",11],246:["ancient_power",21],101:["night_shade",34],484:["heavy_slam",12],
	328:["sand_tomb",14],297:["feather_dance",7],339:["bulk_up",9],366:["tailwind",25]
}
const FRAME_TICKS:=3 # original 20 FPS, simulation 60 Hz
var sequences:Dictionary={}
var events:Array[Dictionary]=[]
var sand_bound:Dictionary={}

static func lifetime(id:int)->int:
	if not GROUPS.has(id):return 0
	if id==297:return 75 # seven independent feather sprites, not a sequential atlas
	if id==517:return ceili(float(GROUPS[id][1])*60.0/16.0)
	return int(GROUPS[id][1])*FRAME_TICKS

static func frame_index(id:int,age:int)->int:
	if not GROUPS.has(id):return 0
	var fps:float=16.0 if id==517 else 20.0
	return clampi(floori(float(age)*fps/60.0),0,int(GROUPS[id][1])-1)

static func contains(move:Dictionary)->bool:
	return GROUPS.has(int(move.get("official_move_id",0)))

func reset()->void:
	events.clear()
	sand_bound.clear()

func sequence(id:int)->Array:
	if sequences.has(id):return sequences[id]
	var list:Array[Texture2D]=[]
	if not GROUPS.has(id):return list
	var spec:Array=GROUPS[id]
	for i in int(spec[1]):
		var path:String="res://assets/art/pac_preview/%s/%03d.png" % [spec[0],i]
		var t:Texture2D
		if ResourceLoader.exists(path):
			t=load(path)
		else:
			# Local preview also works before the editor has imported the exact PNGs.
			var raw:=Image.load_from_file(path)
			if raw!=null and not raw.is_empty():t=ImageTexture.create_from_image(raw)
		list.append(t)
	sequences[id]=list
	return list

func event(b,id:int,actor,source=null)->void:
	if not GROUPS.has(id) or not is_instance_valid(actor):return
	# Replaces the recent event on the same live member, not the actual battle effect.
	for i in range(events.size()-1,-1,-1):
		if events[i].id==id and events[i].actor==actor:events.remove_at(i)
	events.append({"id":id,"actor":actor,"source":source,"point":actor.position,"height":actor.height,
		"start":int(b.frame_number),"life":lifetime(id)})

func mark_sand(b,actor)->void:
	sand_bound[actor]=int(b.frame_number)

func expire(b)->void:
	for actor in sand_bound.keys():
		if not _live(b,actor) or not actor.effects.has("束缚"):sand_bound.erase(actor)
	for i in range(events.size()-1,-1,-1):
		if int(b.frame_number)-int(events[i].start)>=int(events[i].life):events.remove_at(i)

func recent(b,id:int,actor)->bool:
	for e in events:
		if e.id==id and e.actor==actor and b.frame_number-e.start<e.life:return true
	return false

func paint(c,id:int,index:int,anchor:Vector2,pixel:float,pivot:=Vector2(.5,.5),alpha:=1.0)->void:
	var seq:Array=sequence(id)
	if seq.is_empty():return
	var texture:Texture2D=seq[clampi(index,0,seq.size()-1)]
	if texture==null:return
	var size:Vector2=texture.get_size()*pixel
	c.draw_texture_rect(texture,Rect2(anchor-size*pivot,size),false,Color(1,1,1,alpha))

func feather_cloud(c,at:Vector2,factor:float,age:int)->void:
	var p:=clampf(float(age)/74.,0.,1.)
	# Each PNG is an independent original feather, not a chronological frame.
	for i in 7:
		var q:=clampf((p-float(i)*.028)*1.25,0.,1.)
		var angle:=TAU*float(i)/7.0+q*3.0
		var drift:=Vector2(cos(angle)*lerpf(16.,58.,q),sin(angle)*22.+lerpf(-48.,23.,q))*factor
		c.draw_set_transform(at+drift, sin(angle+q*3.0)*.72)
		paint(c,297,i,Vector2.ZERO,.73*factor,Vector2(.5,.5),smoothstep(0.,.1,q)*(1.-smoothstep(.77,1.,q)))
	c.draw_set_transform(Vector2.ZERO)

func wind(c,at:Vector2,heading:Vector2,factor:float,index:int,alpha:float)->void:
	var dir:=heading.normalized()
	if dir.is_zero_approx():dir=Vector2.RIGHT
	# The source atlas consists of slender white strokes. Rotate it into the
	# actual battlefield direction, using staggered spatial copies.
	for i in 5:
		var across:=float(i-2)*23.*factor
		var along:=float((i*19)%63-31)*factor
		var point:=at+dir*along+dir.orthogonal()*across
		c.draw_set_transform(point,dir.angle()+PI*.5)
		paint(c,366,(index+i*3)%25,Vector2.ZERO,2.0*factor,Vector2(.5,.5),alpha)
	c.draw_set_transform(Vector2.ZERO)

func _live(b,f)->bool:
	if not is_instance_valid(f):return false
	var side:int=b.fighters.find(f)
	return side>=0 and not b._absent(side) and f.hp>0

func _body(view,f)->Vector2:
	return view.screen_point(f.position,f.height+25.0*f.sprite_scale)

func _factor(view,at:Vector2)->float:
	return clampf(view.screen_scale(at)/0.48,0.82,1.35)

func draw(b,c:CanvasItem)->void:
	if not b.result.is_empty():return
	var view=b.world_view
	# Pixel-art source textures remain unaltered and use nearest filtering.
	c.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	for f in b.fighters:
		if not _live(b,f):continue
		var side:int=b.fighters.find(f)
		var base:Vector2=view.screen_point(f.position,f.height)
		var body:Vector2=_body(view,f)
		var factor:float=_factor(view,f.position)
		# Persistent roots and barrier are shown only for true runtime states.
		if f.effects.has("扎根") and not recent(b,275,f):
			paint(c,275,45,base+Vector2(0,5),1.8*factor,Vector2(.5,.95),.88)
		if b._screens[side].has("反射壁") and not recent(b,115,f):
			var age:int=int(b._screen_totals[side].get("反射壁",3000))-int(b._screens[side]["反射壁"])
			paint(c,115,(age/FRAME_TICKS)%14,body,2.8*factor,Vector2(.5,.5),.72)
		if sand_bound.has(f) and f.effects.has("束缚") and not recent(b,328,f):
			var idx_sand:=7+(int(b.frame_number-sand_bound[f])/FRAME_TICKS)%7
			paint(c,328,idx_sand,base+Vector2(0,2),1.12*factor,Vector2(.5,.6),.66)
		if b._tailwind_until[side]>b.frame_number and not recent(b,366,f):
			var other=b.fighters[1-side]
			var heading:Vector2=body.direction_to(_body(view,other))
			var a:int=(b.frame_number%132)
			if a<75:wind(c,body,heading,factor,frame_index(366,a),.48)
		if f.action_slot<0:continue
		var move:Dictionary=f.move_at(f.action_slot)
		var id:int=int(move.get("official_move_id",0))
		var age:int=b.frame_number-f.action_started
		var target=b.fighters[1-side]
		if id==861:
			# The original ice sparks follow the live moving caster, never lead the hit.
			var idx:int=(age/FRAME_TICKS)%17
			paint(c,id,idx,body,1.7*factor)
		elif id==95:
			# Cast rings travel only while the real cast is active; the full impact
			# sequence is created only by the sleep settlement.
			if _live(b,target):
				var p:float=clampf(float(age)/maxf(1,age+f.windup_left),0.,1.)
				paint(c,id,mini(12,age/FRAME_TICKS),body.lerp(_body(view,target),p*.88),2.5*factor)
		elif id in [491,506]:
			paint(c,id,mini(8,age/FRAME_TICKS),body+Vector2(0,-6),1.25*factor)
		elif id in [246,101,328,517]:
			paint(c,id,mini(4,frame_index(id,age)),body+Vector2(0,-6),.92*factor)
		elif id==484:
			paint(c,id,mini(3,frame_index(id,age)),base,1.25*factor,Vector2(.5,.5),.85)
		elif id==297 and _live(b,target):
			# Windup cue near caster, not the eventual target debuff.
			paint(c,id,4,body+Vector2(12,-22)*factor,.58*factor)

	# The native projectile position is authoritative, including clash continuation.
	for shot in b.projectiles:
		var id:int=int(shot.move.get("official_move_id",0))
		if not id in [491,506,317,246,101,328,517] or shot.frame>b.frame_number:continue
		var at:Vector2=shot.position
		var point:Vector2=view.screen_point(at,shot.height+24.0)
		var age:int=b.frame_number-int(shot.release_frame)
		if id==317:
			# Use the lowest original falling stone frame as a compact flight cue;
			# the entire pillar animation is placed at the actual contact position.
			paint(c,id,21,point,1.6*_factor(view,at),Vector2(.5,.95))
		elif id in [246,101,328,517]:
			var index:=mini(int(GROUPS[id][1])-1, frame_index(id,age)+3)
			paint(c,id,index,point,1.15*_factor(view,at))
		else:
			paint(c,id,mini(15,age/FRAME_TICKS+4),point,1.7*_factor(view,at))
	for e in events:
		var age:int=b.frame_number-int(e.start)
		if age<0 or age>=int(e.life):continue
		var id:int=e.id
		var actor=e.actor
		var live:bool=_live(b,actor)
		if id in [275,115,417,95,297,339,366] and not live:continue
		if id==275 and not actor.effects.has("扎根"):continue
		if id==115 and not b._screens[b.fighters.find(actor)].has("反射壁"):continue
		var at:Vector2=actor.position if live and not id in [317,484] else e.point
		var h:float=actor.height if live and not id in [317,484] else e.height
		var g:Vector2=view.screen_point(at,h)
		var body:Vector2=view.screen_point(at,h+25.0*(actor.sprite_scale if is_instance_valid(actor) else 1.0))
		var factor:float=_factor(view,at)
		var idx:int=frame_index(id,age)
		# Keep source animation scale proportional, rather than stretching its pixels.
		match id:
			275: paint(c,id,idx,g+Vector2(0,5),1.85*factor,Vector2(.5,.95))
			861: paint(c,id,idx,body,2.0*factor)
			95: paint(c,id,idx,body,2.9*factor,Vector2(.5,.5),.9 if actor.major=="睡眠" else .5)
			506,491: paint(c,id,idx,body,2.05*factor)
			417: paint(c,id,idx,body-Vector2(0,26*factor),1.85*factor,Vector2(.5,.64))
			317: paint(c,id,idx,g+Vector2(0,5),.70*factor,Vector2(.5,.98))
			115: paint(c,id,idx,body,2.8*factor)
			517: paint(c,id,idx,g+Vector2(0,8),1.7*factor,Vector2(.5,.88),1.0-smoothstep(.80,1.,float(age)/float(e.life))*.65)
			246: paint(c,id,idx,body,1.75*factor)
			101: paint(c,id,idx,body,2.0*factor)
			484: paint(c,id,idx,g,1.3*factor,Vector2(.5,.5))
			328: paint(c,id,idx,g+Vector2(0,1),1.45*factor,Vector2(.5,.60))
			297: feather_cloud(c,body,factor,age)
			339: paint(c,id,idx,body,3.1*factor)
			366:
				var target=b.fighters[1-b.fighters.find(actor)]
				var heading:Vector2=body.direction_to(_body(view,target))
				wind(c,body,heading,factor,idx,.90)

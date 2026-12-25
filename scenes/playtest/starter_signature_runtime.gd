extends RefCounted
## Six signature moves share only presentation/receipts; no sprite or particle deals damage.
const Art = preload("res://scenes/playtest/starter_signature_art.gd")
const Area = preload("res://scenes/playtest/bulldoze_area.gd")
const Status = preload("res://scripts/playtest/battle_status.gd")
const Trap = preload("res://scripts/playtest/switch_trap_rules.gd")
const Items = preload("res://scripts/playtest/held_items.gd")
const Rules = preload("res://scripts/playtest/advanced_abilities.gd")
const ARIA_FRAMES := 38
var waves: Array[Dictionary] = []
var flashes: Array[Dictionary] = []
var pins: Dictionary = {}

func reset() -> void:
	waves.clear()
	flashes.clear()
	pins.clear()

func withdraw(actor) -> void:
	pins.erase(actor)
	for recipient in pins.keys():
		if pins[recipient] == actor:
			pins.erase(recipient)

func is_bound(b, actor) -> bool:
	if not pins.has(actor) or Trap.is_ghost(actor) or Trap.shed_shell_active(actor):
		return false
	var holder = pins[actor]
	return is_instance_valid(holder) and holder.hp > 0 and actor.hp > 0 and not b._absent(b.fighters.find(holder)) and not b._absent(b.fighters.find(actor))

func trace(actor, prev:Vector2, pos:Vector2) -> void:
	var path:PackedVector2Array = actor.pending_cast.get("signature_trace", PackedVector2Array([prev]))
	if path.is_empty() or pos.distance_squared_to(path[-1]) > 0.1:
		path.append(pos)
	if path.size() > 16:
		path.remove_at(0)
	actor.pending_cast["signature_trace"] = path

func event(b, id:int, phase:String, a:Vector2, z:Vector2, target, life:int) -> void:
	flashes.append({"id":id,"phase":phase,"origin":a,"at":z,"target":target,"start":b.frame_number,"life":life})

func confirm_hit(b, hit:Dictionary, source, target, defense:int) -> void:
	var id := int(hit.move.official_move_id)
	event(b,id,"hit",source.position,target.position,target,30 if id != 663 else 35)
	if id == 662 and target.hp > 0 and source.hp > 0 and not Trap.is_ghost(target) and b.fighters.has(source):
		pins[target] = source
		if is_bound(b,target):
			event(b,id,"bound",source.position,target.position,target,33)
	elif id == 664 and target.hp > 0 and target.major == "灼伤" and defense != 19 and Items.effect(target) != "covert_cloak" and not Rules.forced(source.ability_id,hit.move):
		Status.clear(b,target,"灼伤")
		event(b,id,"cure",source.position,target.position,target,33)
	elif id == 745 and hit.get("critical",false):
		event(b,id,"crit",source.position,target.position,target,25)

func launch_area(b, source, target, move:Dictionary, cast:Dictionary) -> void:
	var start:Vector2 = source.position
	var aim:Vector2 = target.position
	var aria := int(move.official_move_id) == 664
	var duration := ARIA_FRAMES if aria else clampi(ceili(start.distance_to(aim)/26.0),9,60)
	waves.append({"id":int(move.official_move_id),"move":move,"cast":cast,"source":source,"target":target,
		"origin":start,"goal":aim,"radius":Area.quarter_radius(start) if aria else float(move.reach),
		"start":b.frame_number,"frames":duration,"spent":{},"age":0})

func step(b, hits:Array[Dictionary], old_positions:Array[Vector2]) -> void:
	# In singles the field contains two active actors. This enumeration intentionally
	# uses identity, not enemy team, so future on-field partners can also be hit by Aria.
	for i in range(waves.size()-1,-1,-1):
		var w:Dictionary = waves[i]
		var age := int(b.frame_number)-int(w.start)
		var total := int(w.frames)
		w.age = age
		if age > total+10:
			waves.remove_at(i)
			continue
		if age < 1 or age > total:
			continue
		var source = w.source
		if int(w.id) == 778:
			if age == total:
				var target = w.target
				var side:int = b.fighters.find(target)
				if side >= 0 and not b._absent(side) and target.hp > 0 and target.grounded() and Vector2(w.goal).distance_to(target.position) <= float(w.radius):
					hits.append({"move":w.move,"cast":w.cast,"source":source,"target":target,"toward_impact":Vector2(w.goal).direction_to(w.origin)})
				else:
					event(b,778,"miss",w.origin,w.goal,null,14)
			continue
		var r_prev := float(w.radius) * (age-1)/total
		var r_now := float(w.radius) * age/total
		var center:Vector2 = w.origin
		for side in b.fighters.size():
			var actor = b.fighters[side]
			if actor == source or actor.hp <= 0 or b._absent(side) or w.spent.has(actor):
				continue
			var d0 := center.distance_to(old_positions[side])
			var d1 := center.distance_to(actor.position)
			if (d1 <= r_now+0.0001 and d0 >= r_prev-0.0001) or (d1 >= r_now and d0 <= r_prev):
				w.spent[actor] = true
				# Shared cast identity is required for the sound/item lifecycle. Each
				# participant gets a separate accuracy roll via multi_accuracy.
				hits.append({"source":source,"target":actor,"move":w.move,"cast":w.cast,"toward_impact":Vector2(actor.position).direction_to(center)})
	for j in range(flashes.size()-1,-1,-1):
		if int(b.frame_number)-int(flashes[j].start) >= int(flashes[j].life):
			flashes.remove_at(j)
	for recipient in pins.keys():
		var owner = pins[recipient]
		if not is_instance_valid(owner) or owner.hp <= 0 or recipient.hp <= 0 or not b.fighters.has(recipient) or not b.fighters.has(owner):
			pins.erase(recipient)

func draw(b, canvas:CanvasItem) -> void:
	var view = b.world_view
	for f in b.fighters:
		if f.action_slot < 0 or f.hp <= 0:
			continue
		var move:Dictionary = f.move_at(f.action_slot)
		if not move.get("starter_signature",false):
			continue
		var target = f.pending_cast.get("signature_target")
		if target == null: continue
		var id := int(move.official_move_id)
		var dash:bool = id == 663 and f.pending_cast.has("rush_launch_frame")
		var height:float = f.height + (7.0 if id == 778 else 31.0)*f.sprite_scale
		var from:Vector2 = view.screen_point(f.position,height)
		var to:Vector2 = view.screen_point(target.position,target.height+27.0*target.sprite_scale)
		var age:int = b.frame_number - f.action_started
		var history := PackedVector2Array()
		if dash:
			for point in f.pending_cast.get("signature_trace",PackedVector2Array()):
				history.append(view.screen_point(point,height))
			if history.size() > 1:
				Art.draw_fx(canvas,id,"dash",history[0],from,view.screen_scale(f.position),age,
					clampf(float(age)/36.0,0,1),history[-2].direction_to(from),history)
		else:
			Art.draw_fx(canvas,id,"cast",from,to,view.screen_scale(f.position),age,
				clampf(float(age)/maxf(1.0,age+f.windup_left),0,1),from.direction_to(to))
	for shot:Dictionary in b.projectiles:
		if not shot.move.get("starter_signature",false) or shot.frame > b.frame_number: continue
		var xy:Vector2 = shot.position
		var pos:Vector2 = view.screen_point(xy,shot.height+28.0)
		var origin:Vector2 = shot.get("signature_origin",shot.source.position)
		var start:Vector2 = view.screen_point(origin,shot.source.height+28.0)
		var dir:Vector2 = view.screen_point(xy+Vector2(shot.direction)*30.0,shot.height+28.0)-pos
		Art.draw_fx(canvas,int(shot.move.official_move_id),"flight",start,pos,view.screen_scale(xy),
			b.frame_number-int(shot.release_frame),clampf(xy.distance_to(origin)/maxf(1.0,origin.distance_to(shot.target.position)),0,1),dir.normalized())
	for w:Dictionary in waves:
		var u := clampf(float(w.age)/float(w.frames),0,1)
		var origin:Vector2 = w.origin
		var base:Vector2 = view.screen_point(origin,1.5)
		if w.id == 664:
			var full := PackedVector2Array()
			for j in 64:
				full.append(view.screen_point(origin+Vector2.from_angle(TAU*j/64.0)*float(w.radius)*u,1.5))
			Art.draw_fx(canvas,664,"area",base,full[0],view.screen_scale(origin),w.age,u,Vector2.RIGHT,full)
		else:
			var front:Vector2 = origin.lerp(w.goal,u)
			var p:Vector2 = view.screen_point(front,1.5)
			Art.draw_fx(canvas,778,"flight",base,p,view.screen_scale(front),w.age,u,base.direction_to(p))
	for target in pins.keys():
		if not is_bound(b,target): continue
		var p:Vector2 = view.screen_point(target.position,2.0)
		Art.draw_fx(canvas,662,"bound",p-Vector2.UP*8,p,view.screen_scale(target.position),b.frame_number,0.62,Vector2.RIGHT)
	for fx:Dictionary in flashes:
		var actor = fx.target
		var pos:Vector2 = fx.at
		var lift := 23.0
		if actor != null:
			if not b.fighters.has(actor): continue
			if fx.phase in ["cure","slow","burn","crit","bound"]: pos = actor.position
			lift = actor.height + (3.0 if fx.phase in ["bound","slow"] else 26.0*actor.sprite_scale)
		var a:Vector2 = view.screen_point(fx.origin,lift)
		var z:Vector2 = view.screen_point(pos,lift)
		var age:int = b.frame_number-int(fx.start)
		Art.draw_fx(canvas,int(fx.id),fx.phase,a,z,view.screen_scale(pos),age,float(age)/int(fx.life),a.direction_to(z))

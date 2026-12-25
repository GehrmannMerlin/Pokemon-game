extends RefCounted
## A real paid field, not a traveling projectile. Visual flames never deal HP.
const Art=preload("res://scenes/playtest/blast_burn_field_art.gd")
const Volume=preload("res://scenes/playtest/blast_burn_volume.gd")
const FRACTURE:=40
const ERUPTION:=88
const COLLAPSE:=68
const RESIDUE:=25
const HIT_AT:=FRACTURE+14
const TOTAL:=FRACTURE+ERUPTION+COLLAPSE+RESIDUE
const MAX_CONTACT_HEIGHT:=24.0
# Independent true-body visual lifetime. No extra hit or lift follows these phases.
const FIREBALL:=26
const MORPH_END:=44
const TORNADO_END:=86
const REVEAL_END:=118
const TERMINAL_BURST:=18
var fields:Array[Dictionary]=[]
var flashes:Array[Dictionary]=[]
var hit_effects:Array[Dictionary]=[]
var _volume
var _heat:Array[ColorRect]=[]
var _light:DirectionalLight3D
var _base_light_color:=Color.WHITE
var _base_light_energy:=1.0

func setup(b)->void:
	_volume=Volume.new()
	_volume.name="BlastBurnVolumeV3"
	b.world_view.add_child(_volume)
	var layer:CanvasLayer=b.get_node("Interface")
	for i in 2:
		var panel:=ColorRect.new()
		panel.name="BlastHeat%d"%i
		panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
		panel.z_index=0
		panel.visible=false
		layer.add_child(panel)
		layer.move_child(panel,i)
		_heat.append(panel)
func reset()->void:
	fields.clear();flashes.clear();hit_effects.clear()
	if is_instance_valid(_volume):_volume.reset()
	for h in _heat:
		if is_instance_valid(h):h.hide()
	restore_light()
func restore_light()->void:
	if is_instance_valid(_light):
		_light.light_color=_base_light_color
		_light.light_energy=_base_light_energy
func active(b,f)->bool:
	if not is_instance_valid(f) or f.hp<=0:return false
	var side:int=b.fighters.find(f)
	return side>=0 and not b._absent(side) and b._trainer_entrance.swaps[side].is_empty()
func opponents(b,source)->Array:
	# Current engine has two active actors. Party allegiance prevents friendly,
	# reserve, and self hits; enumerate only genuinely active opposing actors.
	var opposing:Array=b.enemy_party if b.player_party.has(source) else b.player_party if b.enemy_party.has(source) else []
	var res:Array=[]
	for actor in b.fighters:
		if actor!=source and opposing.has(actor) and active(b,actor) and not res.has(actor):res.append(actor)
	return res
func can_release(b,source,cast:Dictionary)->bool:
	if not active(b,source) or not source.grounded():return false
	var eligible:=opponents(b,source)
	for target in cast.get("blast_targets",[]):
		if eligible.has(target):return true
	return false
func launch(b,source,move:Dictionary,cast:Dictionary)->void:
	var actual:Array=[]
	var eligible:=opponents(b,source)
	for target in cast.get("blast_targets",[]):
		if eligible.has(target) and not actual.has(target):actual.append(target)
	fields.append({"id":307,"source":source,"targets":actual,"move":move,"cast":cast,
		"origin":source.position,"start":int(b.frame_number),"charge_ticks":int(b.frame_number)-int(source.action_started),
		"age":0,"state":"fracture","damage_committed":false,"aborted":false,"abort_age":-1,
		"abort_phase":"recovery","receipts":[],"retired":[]})
func hit_actor_valid(b,e:Dictionary)->bool:
	if not active(b,e.source):return false
	if not e.get("terminal",false):return active(b,e.target)
	# Lethal true impacts may briefly flash, frozen to contact only while the
	# defeated object remains on court and no replacement transition begins.
	var side:int=b.fighters.find(e.target)
	# The native faint/recall prelude still presents this defeated object.
	# Permit that short frozen flash, but never follow the replacement.
	return side>=0 and not b._absent(side)
func expire(b)->void:
	for i in range(hit_effects.size()-1,-1,-1):
		var e:Dictionary=hit_effects[i]
		if int(b.frame_number)-int(e.start)>=(TERMINAL_BURST if e.get("terminal",false) else REVEAL_END) or not hit_actor_valid(b,e):hit_effects.remove_at(i)
	for i in range(flashes.size()-1,-1,-1):
		if b.frame_number-int(flashes[i].start)>=32:flashes.remove_at(i)
func abort(b,f:Dictionary,reason:String)->void:
	if f.damage_committed or f.aborted:return
	b._note_cast_failure(f.cast,reason)
	b._move_audio.contact(f.cast)
	f.aborted=true
	f.abort_age=int(b.frame_number)-int(f.start)
	f.abort_phase="collapse" if f.age>=FRACTURE else "recovery"
	f.state=f.abort_phase
func withdraw(b,fighter)->void:
	# Do not leave an envelope attached to a withdrawn or fainted actor, even
	# if its object is later reused; never look up a replacement by slot.
	for i in range(hit_effects.size()-1,-1,-1):
		if hit_effects[i].source==fighter or (hit_effects[i].target==fighter and not (hit_effects[i].get("terminal",false) and fighter.hp<=0)):hit_effects.remove_at(i)
	# Even the exact same Fighter object cannot re-enter and become eligible
	# for an old cast; retain immutable snapshots, separately retire identities.
	for actor in b.fighters:
		if actor.pending_cast.has("blast_targets"):actor.pending_cast.blast_targets.erase(fighter)
	for field in fields:
		if field.source==fighter:abort(b,field,"source_lost")
		elif field.targets.has(fighter) and not field.retired.has(fighter):field.retired.append(fighter)
func state_for(age:int)->String:
	if age<FRACTURE:return "fracture"
	if age<FRACTURE+ERUPTION:return "eruption"
	if age<FRACTURE+ERUPTION+COLLAPSE:return "collapse"
	return "recovery"
func progress_for(age:int,phase:String)->float:
	match phase:
		"fracture":return clampf(float(age)/FRACTURE,0,1)
		"eruption":return clampf(float(age-FRACTURE)/ERUPTION,0,1)
		"collapse":return clampf(float(age-FRACTURE-ERUPTION)/COLLAPSE,0,1)
		_:return clampf(float(age-FRACTURE-ERUPTION-COLLAPSE)/RESIDUE,0,1)
func _update_clock(b,f:Dictionary)->bool:
	f.age=int(b.frame_number)-int(f.start)
	if f.aborted:return int(f.age)-int(f.abort_age)<(COLLAPSE if f.abort_phase=="collapse" else RESIDUE)
	f.state=state_for(f.age)
	return int(f.age)<TOTAL
func finish(b)->void:
	expire(b)
	for f:Dictionary in fields.duplicate():
		if not f.damage_committed:abort(b,f,"battle_ended")
		if not _update_clock(b,f):fields.erase(f)
func step(b,hits:Array[Dictionary])->void:
	expire(b)
	for f:Dictionary in fields.duplicate():
		if not _update_clock(b,f):fields.erase(f);continue
		if not f.damage_committed and not active(b,f.source):abort(b,f,"source_lost")
		if f.aborted or f.damage_committed or int(f.age)<HIT_AT:continue
		f.damage_committed=true
		var candidates:=opponents(b,f.source)
		var count:=0
		for target in f.targets:
			if field_retired(f,target) or not candidates.has(target):continue
			if absf(float(target.height))>=MAX_CONTACT_HEIGHT:continue
			if not b.FLOOR.grow(0.1).has_point(target.position):continue
			var source=f.source
			var axis:Vector2=Vector2(target.position).direction_to(f.origin)
			if axis.is_zero_approx():axis=-source.facing
			hits.append({"source":source,"target":target,"move":f.move,"cast":f.cast,
				"blast_field":f,"blast_independent_accuracy":true,"toward_impact":axis,
				"impact_point":target.position,"impact_height":target.height+26.0})
			count+=1
		if count==0:
			b._note_cast_failure(f.cast,"no_eligible_target")
			b._move_audio.contact(f.cast)
func field_retired(f:Dictionary,target)->bool:return f.retired.has(target)
func settle(b,hit:Dictionary)->void:
	var f:Dictionary=hit.blast_field
	if int(hit.get("hp_lost",0))>0 or hit.get("ultimate_substitute",false):
		f.receipts.append({"target":hit.target,"hp":int(hit.get("hp_lost",0)),"frame":int(b.frame_number)})
		flashes.append({"id":307,"phase":"hit","target":hit.target,"start":int(b.frame_number),"hp":int(hit.get("hp_lost",0))})
	# A substitute contact can still be a legitimate move receipt, but only
	# real HP loss to the original actor starts the body-enveloping V3 art.
	if int(hit.get("hp_lost",0))>0 and b.fighters.has(hit.target) and active(b,hit.source):
		var point:Vector2=hit.get("impact_point",hit.target.position)
		hit_effects.append({"id":307,"target":hit.target,"source":hit.source,"origin":point,
			"point":hit.target.position,"height":hit.target.height,"sprite_scale":hit.target.sprite_scale,
			"start":int(b.frame_number),"age":0,"state":"fireball","p":0.0,"fade":1.0,
			"hp":int(hit.hp_lost),"terminal":hit.target.hp<=0})
func hit_state_for(age:int)->String:
	if age<FIREBALL:return "fireball"
	if age<MORPH_END:return "morph"
	if age<TORNADO_END:return "tornado"
	return "reveal"
func hit_progress_for(age:int,state:String)->float:
	match state:
		"fireball":return clampf(float(age)/FIREBALL,0,1)
		"morph":return clampf(float(age-FIREBALL)/(MORPH_END-FIREBALL),0,1)
		"tornado":return clampf(float(age-MORPH_END)/(TORNADO_END-MORPH_END),0,1)
		_:return clampf(float(age-TORNADO_END)/(REVEAL_END-TORNADO_END),0,1)
func hit_visuals(b)->Array[Dictionary]:
	var res:Array[Dictionary]=[]
	for e in hit_effects:
		if not hit_actor_valid(b,e):continue
		var age:int=int(b.frame_number)-int(e.start)
		if e.get("terminal",false):
			if age>=TERMINAL_BURST:continue
			e.age=age;e.state="fireball";e.p=clampf(float(age)/8.0,0,1)
			e.fade=1.0-smoothstep(5.0,float(TERMINAL_BURST),float(age))
			e.point=e.origin
			res.append(e)
			continue
		if age>=REVEAL_END:continue
		e.age=age
		e.state=hit_state_for(age)
		e.p=hit_progress_for(age,e.state)
		e.fade=1.0-smoothstep(0.64,1.0,float(age)/REVEAL_END)
		# Read the native actor's position after all actual hit-retreat motion.
		# The fire volume never modifies visibility, altitude or collision.
		e.point=e.target.position
		e.height=e.target.height
		e.sprite_scale=e.target.sprite_scale
		res.append(e)
	return res
func visuals(b)->Array[Dictionary]:
	var res:Array[Dictionary]=[]
	for f in b.fighters:
		if f.hp>0 and f.action_slot>=0 and f.move_at(f.action_slot).get("blast_burn_field",false):
			var age:int=int(b.frame_number)-int(f.action_started)
			res.append({"source":f,"origin":f.position,"state":"charge","age":age,
				"p":clampf(float(age)/maxf(1.0,age+int(f.windup_left)),0,1),"fade":1.0,"field_age":0})
	for f in fields:
		var p:=progress_for(int(f.age),f.state)
		if f.aborted:p=clampf(float(int(f.age)-int(f.abort_age))/(COLLAPSE if f.abort_phase=="collapse" else RESIDUE),0,1)
		res.append({"source":f.source,"origin":f.origin,"state":f.state,"age":int(f.charge_ticks)+int(f.age),"p":p,"fade":1.0,"field_age":int(f.age)})
	return res
func draw_ground(b,c:CanvasItem)->void:
	for v in visuals(b):Art.draw_ground(c,b.FLOOR,v.origin,v.state,v.age,v.p,v.fade)
func draw_air(b,c:CanvasItem)->void:
	# The V3 eruption and collapse are world-space raymarched volumes, not
	# V2 pointy screen overlays. Keep the established early heat/embers only.
	for v in visuals(b):
		if v.state in ["charge","fracture","recovery"]:Art.draw_air(c,b.world_view,b.FLOOR,v.origin,v.state,v.age,v.p,v.fade)
func update_scene(b)->void:
	var view_states:=visuals(b)
	if is_instance_valid(_volume):_volume.update(b,view_states,hit_visuals(b))
	var warm:=0.0
	for h in _heat:
		if is_instance_valid(h):h.hide()
	for v in view_states:
		warm=maxf(warm,Art.warm_light(v.state,v.p,v.fade))
		var idx:int=b.fighters.find(v.source)
		if idx>=0 and idx<_heat.size() and active(b,v.source):
			Art.update_heat(_heat[idx],b.world_view,v.source.position,v.source.height,v.state,v.age,v.p,v.fade)
	# Real per-instance light; never mutate shared cached Environment resources.
	var key:=b.arena.get_node_or_null("ArenaLight") as DirectionalLight3D
	if is_instance_valid(key):
		if _light!=key:
			restore_light()
			_light=key;_base_light_color=key.light_color;_base_light_energy=key.light_energy
		key.light_color=_base_light_color.lerp(Color("#ffb66f"),clampf(warm*.67,0,1))
		key.light_energy=_base_light_energy*(1.0+warm*.16)

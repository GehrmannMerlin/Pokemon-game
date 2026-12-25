extends RefCounted
## Secondary effects for three real contacts. No timing, damage, PP or accuracy rolls
## live here. Every entry comes from the normal battle hit pipeline.
const Items = preload("res://scripts/playtest/held_items.gd")
const ItemRules = preload("res://scripts/playtest/item_ability_rules.gd")
const Status = preload("res://scripts/playtest/battle_status.gd")
const Advanced = preload("res://scripts/playtest/advanced_abilities.gd")
const OWN_HAZARDS := ["spikes","toxic_spikes","stealth_rock"]
var pivots := {}
var choice := {}

func reset()->void:
	pivots.clear()
	choice.clear()

func power_factor(target,move:Dictionary,hit:Dictionary)->float:
	if int(move.get("official_move_id",0))!=282:return 1.0
	var id:=Items.normalize_id(target.held_item)
	if id.is_empty() or ItemRules.item_binding_blocks(id,target,null):return 1.0
	# This is the actual unconsumed item, independent of Sticky Hold, Klutz and room.
	# A berry/balloon can disappear during resolution; never generate a drop then.
	hit["ten_knock_item"]=id
	return 1.5

func after_contact(b,hit:Dictionary,substitute_hit:bool)->Dictionary:
	var m:Dictionary=hit.move
	var id:=int(m.get("official_move_id",0))
	if id not in [229,282,369]:return {}
	if not substitute_hit and int(hit.get("hp_lost",0))<=0:return {}
	if hit.get("ten_secondary_complete",false):return {}
	hit["ten_secondary_complete"]=true
	var source=hit.source
	var target=hit.target
	match id:
		229:
			# Rapid Spin loses both its speed bonus (native) and clearing on Sheer Force.
			if source.hp<=0 or Advanced.forced(source.ability_id,m):return {}
			var side:int=b.fighters.find(source)
			if side<0:return {}
			var removed:Array[String]=Status.clear_many(b,source,["寄生种子","束缚"],false)
			var own:Dictionary=b._hazards[side]
			for key:String in OWN_HAZARDS:
				if own.has(key):
					own.erase(key);removed.append(key)
			# Speed is a separate, single native hit-stage result (also vs substitute).
			return {"spin_removed":removed}
		282:
			if substitute_hit:return {}
			var item:=String(hit.get("ten_knock_item",""))
			if item.is_empty() or Items.normalize_id(target.held_item)!=item:return {}
			if ItemRules.item_binding_blocks(item,target,null) or ItemRules.sticky_hold_blocks(target,{"allow_mold_breaker":true,"move_source":source}):return {}
			var name:=String(Items.entry(item).get("name",item))
			target.held_item=""
			b._clear_item_runtime_state(target,item)
			if target.ability_id==84 and not target.unburden_active:
				target.unburden_active=true;b._announce_passive(target)
			b._update_effective_speed(target);b._refresh_item_holder(target)
			# Removal is not a consumption: don't feed Pickup, Harvest or berry memory.
			var cast:Dictionary=hit.get("cast",{})
			var life:Dictionary=b.item_ability_rules.record_transfer("knock_off",target,null,item,b.frame_number,b._current_item_window(),"knock_off_removed",0,{"cast_id":int(cast.get("held_item_cast_id",0))})
			b._log_held_item(target,source,target,m,cast,"knock_off_removed",{"item_id":item,"holder_item_id":item,"triggered_item_id":item,"committed":true,"item_lifecycle_event_id":life.event_id})
			b._show_feedback(target,"拍落 · "+name,Color("#f6cd89"))
			return {"knocked_item":item,"knocked_item_name":name}
		369:
			var side:int=b.fighters.find(source)
			if side<0 or source.hp<=0:return {}
			var party:Array=b._party_for_side(side)
			if b._next_living_slot_cyclic(party,party.find(source))<0:return {}
			# Let native contact retaliation, KO, Red Card/Eject Button and any
			# same-frame forced swap finish before choosing a real party slot.
			pivots[side]={"source":source,"target":target,"side":side,"cast":hit.get("cast",{})}
			return {"pivot":"pending"}
	return {}

func _eligible(b,state:Dictionary)->bool:
	if state.is_empty() or not b.result.is_empty():return false
	var f=state.get("source");var other=state.get("target");var side:=int(state.get("side",-1))
	if not is_instance_valid(f) or not is_instance_valid(other) or side<0 or b.fighters.size()!=2:return false
	if b.fighters[side]!=f or f.hp<=0 or b.is_showing_entrance() or f.phantom_hidden:return false
	if not b._trainer_entrance.swaps[side].is_empty():return false
	var party:Array=b._party_for_side(side)
	if b._next_living_slot_cyclic(party,party.find(f))<0:return false
	if b._first_living_slot(b._party_for_side(1-side))<0:return false
	return true

func _ejected_by_this_cast(b,state:Dictionary)->bool:
	# A qualifying Eject Button suppresses the attacker's pivot; an ordinary
	# faint/replacement of the target must NOT suppress it when a foe remains.
	var target=state.target
	if b.fighters[1-int(state.side)]!=target:return false
	var sw:Dictionary=b._trainer_entrance.swaps[1-int(state.side)]
	if sw.is_empty():return false
	var cid:=int(state.cast.get("held_item_cast_id",0))
	for i in range(b.held_item_event_log.size()-1,-1,-1):
		var e:Dictionary=b.held_item_event_log[i]
		if int(e.get("frame_number",-999)) < b.frame_number-2:break
		if e.get("cause","")=="eject_button_switch" and int(e.get("cast_id",-1))==cid:return true
	return false

func tick(b)->void:
	if not choice.is_empty() and not _eligible(b,choice):choice.clear()
	for side in pivots.keys():
		var state:Dictionary=pivots[side]
		if not _eligible(b,state) or _ejected_by_this_cast(b,state):
			pivots.erase(side);continue
		# The native red-card/button queue can outlive the contact frame.
		var waiting:=false
		for request in b._item_swap_requests:
			if is_same(request.get("cast"),state.cast):waiting=true;break
		if waiting:continue
		pivots.erase(side)
		if int(side)==0:
			choice=state
			b.last_notice="急速折返：选择上场的宝可梦（点队伍栏或按数字键）"
			b.notice_left=180
			if b.hud!=null:b.hud.refresh()
		else:
			var p:Array=b._party_for_side(1)
			_commit(b,state,b._next_living_slot_cyclic(p,p.find(state.source)))

func has_choice(b)->bool:
	return _eligible(b,choice)

func select_slot(b,slot:int)->bool:
	if not has_choice(b):return false
	var p:Array=b._party_for_side(0)
	if slot<0 or slot>=p.size() or p[slot]==choice.source or p[slot].hp<=0:return false
	var state:=choice.duplicate()
	choice.clear()
	_commit(b,state,slot)
	return true

func _commit(b,state:Dictionary,slot:int)->void:
	if slot<0:return
	var source=state.source;var target=state.target
	var away:Vector2=target.position.direction_to(source.position)
	if away.length_squared()<0.01:away=-source.facing
	b._begin_swap(int(state.side),slot,away)
	if int(state.side)==0:b.switch_left=b.SWITCH_COOLDOWN
	if b.has_method("_ten_pivot_committed"):b._ten_pivot_committed(source,target)
	if b.hud!=null:b.hud.refresh()

extends SceneTree
const B=preload("res://scenes/playtest/battle.tscn")
const R=preload("res://scripts/playtest/roster.gd")
const C=preload("res://scripts/save/initial_catalog.gd")
const VVS=preload("res://scenes/playtest/voice_vacuum_speed_runtime.gd")
var checks:=0
var fails:=0
func _initialize()->void:run.call_deferred()
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:fails+=1;printerr("FAIL ",label)
func battle(old:bool=false):
	var b=B.instantiate()
	root.add_child(b);b.set_physics_process(false)
	var us:Array[int]=[448,9];var them:Array[int]=[143,9];var ab:Array[int]=[]
	b.setup_teams(us,them,R.DEFAULT_NATURE,ab,ab,{},{},[{"species_id":448,"uid":"blink-test","level":100,"moves":{"equipped":["extreme_speed"]}}])
	b.finish_entrance()
	b.player.position=Vector2(560,560)
	b.enemy.position=Vector2(1010,560)
	b.player.facing=Vector2.RIGHT;b.enemy.facing=Vector2.LEFT
	b.player.ability_id=0;b.enemy.ability_id=0
	b.crit_rng.seed=311;b.hit_rng.seed=222;b.condition_rng.seed=42
	if old:
		var m:Dictionary=b.player.moves[0].duplicate()
		m.erase("speed_blink")
		m.merge({"kind":"dash","locked_dash":true,"dash_tracking":true,"dash_style":"extreme_speed","dash_speed":3320.0,
			"strike_delay_frames":1,"requires_height_contact":true},true)
		b.player.moves[0]=m
	return b
func step(b,press:bool=false,dodge:bool=false,direction:=Vector2.ZERO)->void:
	while b.impact_beat.step():pass
	b.advance(Vector2.ZERO,false,[0] if press else [],direction,[],false,false,dodge)
func run_cast(b,mode:String="")->Dictionary:
	var src=b.player;var target=b.enemy
	var start:Vector2=src.position
	var position0:Vector2=target.position
	var orig_hp:int=target.hp
	var orig_self:int=src.hp
	var orig_pp:int=src.pp_left[0]
	var stamina0:float=target.stamina
	var landed:Array[int]=[]
	var losses:Array[int]=[]
	var phases:Array[String]=[]
	var hidden:=0
	var nonabsent:=true
	var coast:=0
	var first_phase_frame:=-1
	var last_hit_frame:=-1
	var first_contact:=-1
	var retreat_before_last:=false
	var acted:=false
	var moved_before_arrival:=false
	var arrived_near:=false
	var caster_step_count:=0
	var destination_gap:=0.0
	var first_crit_state:=0
	var final_crit_state:=0
	var replacement_hp:=-1
	for i in 150:
		var past:int=target.hp
		var past_position:Vector2=src.position
		var old_target:Vector2=target.position
		var dodge:=false
		if mode=="dodge" and not acted and src.pending_cast.get("vvs_hidden",false):
			dodge=true;acted=true
		if mode=="swap" and not acted and losses.size()==1:
			acted=true;b._begin_swap(1,1)
		if mode=="pre_swap" and not acted and src.pending_cast.get("vvs_hidden",false):
			acted=true;b._begin_swap(1,1)
		if mode=="leave" and not acted and losses.size()==1:
			acted=true;target.position.y+=200
		if mode=="guard_mid" and not acted and losses.size()==2:
			acted=true;b._status_guards[target]={"start":0,"until":2000,"locked_until":2000,"hit":-10,"direction":Vector2.LEFT}
		step(b,i==0,dodge,Vector2.DOWN if dodge else Vector2.ZERO)
		if src.pending_cast.get("vvs_hidden",false):
			hidden+=1
			nonabsent=nonabsent and not b._absent(0) and not src.visual.visible and not src.casts_shadow
			if src.position.distance_to(start)>0.1:moved_before_arrival=true
		if src.position.distance_to(past_position)>0.1:
			caster_step_count+=1
			destination_gap=src.position.distance_to(target.position)
		if src.position.distance_to(start)>0.1:coast+=1
		for e in b._vvs.flashes:
			if e.start==b.frame_number and e.phase!="miss":
				phases.append(e.phase)
				if e.phase=="warp_out":first_phase_frame=b.frame_number
				if e.phase=="warp_in":
					first_contact=b.frame_number;arrived_near=src.position.distance_to(target.position)<54 and src.visual.visible
		if past>target.hp:
			losses.append(past-int(target.hp));landed.append(b.frame_number)
			if losses.size()==1:first_crit_state=b.crit_rng.state
			last_hit_frame=b.frame_number
			if losses.size()<5 and (target.position.distance_to(old_target)>0.05 or target.hit_retreat_pending or target.hit_retreat_left>0):
				retreat_before_last=true
			final_crit_state=b.crit_rng.state
		if b.enemy!=target and replacement_hp<0:replacement_hp=b.enemy.hp
		if i==54:stamina0-=target.stamina
	var replacement_hurt:bool=b.enemy!=target and b.enemy.hp!=replacement_hp
	return {"total":orig_hp-int(target.hp),"parts":losses,"frames":landed,"phases":phases,"pp":orig_pp-int(src.pp_left[0]),
		"hidden":hidden,"targetable":nonabsent,"arrive":arrived_near,"steps":caster_step_count,"moved_hidden":moved_before_arrival,
		"gap":destination_gap,"pre_retreat":retreat_before_last,"retreat":target.position.distance_to(position0),
		"first_crit_state":first_crit_state,"final_crit_state":final_crit_state,"self_loss":orig_self-int(src.hp),
		"target_stamina_delta":stamina0,"acted":acted,"replacement_hurt":replacement_hurt,"phase_frame":first_phase_frame,"arrival_frame":first_contact}
func condition(b,mode:String)->void:
	if mode=="burn":b.player.major="灼伤"
	if mode=="crit":
		b.player.moves[0]=b.player.moves[0].duplicate()
		b.player.moves[0]["always_crit"]=true
	if mode=="gem":b.player.held_item="normalgem"
	if mode=="life":b.player.held_item="lifeorb"
	if mode=="guard":b._status_guards[b.enemy]={"start":0,"until":2000,"locked_until":2000,"hit":-10,"direction":Vector2.LEFT}
	if mode=="immune":b.enemy.changed_type="ghost"
	if mode=="miss":
		b.player.moves[0]=b.player.moves[0].duplicate()
		b.player.moves[0]["accuracy"]=1
		b.player.stages.accuracy=-6;b.enemy.stages.evasion=6
	if mode=="edge":
		b.enemy.position=b.FLOOR.position+Vector2(2,2);b.enemy.facing=Vector2(-1,-1).normalized()
	if mode=="sub":b.enemy.substitute_hp=6
func run()->void:
	var m:=R.get_move("extreme_speed")
	ck(C.validate_loadout(448,["extreme_speed"]).ok and C.validate_loadout(59,["extreme_speed"]).ok,"legal level-up users")
	ck(m.get("speed_blink",false) and m.kind=="melee" and not m.has("locked_dash") and not m.has("dash_speed"),"no pursuit route")
	ck(m.power==80 and m.priority==2 and m.pp==5 and m.accuracy==100,"official stats")
	for budget in 241:
		var sum:=0
		for i in range(1,6):sum+=VVS.share(budget,i)
		ck(sum==budget,"integer partition "+str(budget))
	for mode in ["normal","burn","crit","gem","life"]:
		var old=battle(true);condition(old,mode);var before:=run_cast(old)
		old.free()
		var b=battle();condition(b,mode);var after:=run_cast(b)
		print(mode," former=",before.total," revised=",after)
		ck(before.parts.size()==1 and after.parts.size()==5 and before.total==after.total and before.total>0,mode+" exact old budget equals five")
		ck(after.pp==1 and after.hidden>=3 and after.targetable and after.arrive and after.steps==1 and not after.moved_hidden,mode+" instant visible relocation without invuln")
		ck(after.phases==["warp_out","warp_in","hit_1","hit_2","hit_3","hit_4","hit_5"],mode+" ordered real phases")
		ck(not after.pre_retreat and after.retreat>4,mode+" last hit only retreat")
		ck(after.first_crit_state==after.final_crit_state and before.final_crit_state==after.final_crit_state,mode+" single crit roll")
		ck(before.self_loss==after.self_loss,mode+" single cast item/body cost")
		ck(after.parts[-1]>after.parts[0],mode+" last strongest")
		b.free()
	for mode in ["guard","immune","miss","dodge","pre_swap","swap","leave","guard_mid","edge","sub"]:
		var b=battle();condition(b,mode)
		var result:=run_cast(b,mode)
		print(mode," -> ",result)
		if mode in ["guard","immune","miss","dodge","pre_swap"]:ck(result.total==0 and result.parts.is_empty(),mode+" no fake hit")
		elif mode in ["swap","leave","guard_mid"]:ck(result.acted and result.parts.size()>0 and result.parts.size()<5 and not result.replacement_hurt,mode+" interrupted with no late damage")
		elif mode=="edge":ck(result.parts.size()==5 and result.steps==1 and b.FLOOR.has_point(b.player.position),"corner legal blink")
		elif mode=="sub":ck(result.parts.size()==4 and b.enemy.substitute_hp==0,"real substitute consumes first share, four body hits")
		if mode!="pre_swap":ck(result.pp==1,mode+" one PP")
		b.free()
	# The vanishing actor is still an actual target at its last position; a true
	# incoming ordinary contact interrupts it before reappearance.
	var cancel=battle()
	step(cancel,true)
	ck(cancel.player.pending_cast.get("vvs_hidden",false) and not cancel._absent(0),"actor hidden but active")
	var hp:int=cancel.player.hp
	var hit={"source":cancel.enemy,"target":cancel.player,"move":R.get_move("tackle"),"cast":{},"toward_impact":Vector2.RIGHT}
	cancel._apply_hit(hit,false,cancel.enemy.hp)
	ck(cancel.player.hp<hp and not cancel.player.pending_cast.get("vvs_hidden",false) and cancel.player.action_slot<0,"real incoming hit interrupts disappearance")
	cancel.free()
	var locked=battle()
	step(locked,true)
	ck(locked.player.pending_cast.get("vvs_hidden",false),"vanish began")
	ck(not locked._move_fighter(locked.player,Vector2.ZERO,locked.enemy.position,true) and locked.player.action_slot<0 and locked.player.pp_left[0]==5,"held ranged clash interrupts hidden preparation without teleport")
	locked.free()
	print("EXTREME SPEED COMBO: ",checks," checks; ",fails," failures")
	quit(1 if fails else 0)

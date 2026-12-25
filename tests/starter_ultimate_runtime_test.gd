extends SceneTree
const B=preload("res://scenes/playtest/battle.tscn")
const R=preload("res://scripts/playtest/roster.gd")
const C=preload("res://scripts/save/initial_catalog.gd")
const LS=preload("res://scripts/save/battle_learnsets.gd")
const A=preload("res://scripts/playtest/advanced_abilities.gd")
const Sfx=preload("res://scripts/audio/move_sfx.gd")
const Clash=preload("res://scenes/playtest/ranged_clash_effect.gd")
const CASES={"frenzy_plant":[3,338],"blast_burn":[6,307],"hydro_cannon":[9,308]}
var checks:=0
var failures:=0
func _initialize()->void:run.call_deferred()
func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",msg)
func battle(k:String,enemy_id:int=143):
	var b=B.instantiate()
	root.add_child(b);b.set_physics_process(false)
	var owner:int=CASES[k][0]
	var us:Array[int]=[owner,260];var them:Array[int]=[enemy_id,260];var ab:Array[int]=[]
	# Normal production catalog remains locked. Only replace a fixture's in-memory
	# slot after legally entering battle with an ordinary free move.
	var starter:="scratch" if owner==6 else "tackle"
	var moves:Array[String]=[starter,"growl"]
	if not C.validate_loadout(owner,moves).ok:moves=[starter]
	b.setup_teams(us,them,R.DEFAULT_NATURE,ab,ab,{},{},[{"species_id":owner,"uid":"ultimate-tm-fixture","level":100,"moves":{"equipped":moves}}])
	b.finish_entrance()
	if b.player.moves.size()<2:
		# Secondary slot is a test-only ordinary attack, never a save mutation.
		b.player.moves.append(R.get_move(starter))
	b.player.moves[0]=R.get_move(k).duplicate(true);b.player.reset_pp()
	b.player.position=Vector2(470,650);b.enemy.position=Vector2(1100,650)
	b.player.facing=Vector2.RIGHT;b.enemy.facing=Vector2.LEFT;b.player.ability_id=0;b.enemy.ability_id=0
	b.crit_rng.seed=311;b.condition_rng.seed=42
	for seed_value in 100:
		b.hit_rng.seed=seed_value
		if b.hit_rng.randi_range(1,100)<75:b.hit_rng.seed=seed_value;break
	return b
func tick(b,slots:Array=[],foe:Array=[],direction:=Vector2.ZERO,jump:=false,dodge:=false,foe_direction:=Vector2.ZERO,foe_dodge:=false)->void:
	while b.impact_beat.step():pass
	b.advance(direction,jump,slots,foe_direction,foe,false,dodge,foe_dodge)
func equip(actor,k:String)->void:
	var m:Dictionary=R.get_move(k).duplicate(true)
	actor.moves[0]=m;actor.pp_left[0]=m.pp;actor.pp_max[0]=m.pp
func guard(b)->void:b._status_guards[b.enemy]={"start":0,"until":2000,"locked_until":2000,"hit":-10,"direction":Vector2.LEFT}
func cast(b,k:String,mode:String="",duration:int=690)->Dictionary:
	var f=b.player;var z=b.enemy
	var hp0:int=z.hp;var pp0:int=f.pp_left[0];var alt0:int=f.pp_left[1]
	var start:Vector2=f.position
	var last_recharge:=0
	var release_frame:=-1;var first_recharge:=-1;var unlock:=-1
	var one_tick:=true;var all_locked:=true;var no_move:=true;var alt_unchanged:=true;var no_switch:=true
	var contact_count:=0;var loss_frames:Array[int]=[];var phases:Array[String]=[]
	var in_air:=false;var path:=false;var dodge_issued:=false;var new_hp:=-1;var switched:=false
	var launch_pos:Vector2
	for t in duration:
		var hp:int=z.hp
		var was_locked:bool=f.recharge_left>0
		var attempt:bool=was_locked and f.recharge_left>1
		var target_dodge:=false
		if mode=="dodge" and not dodge_issued:
			for shot in b.projectiles:
				if Vector2(shot.position).distance_to(z.position) <= float(shot.speed)*0.065:
					target_dodge=true;dodge_issued=true;break
		if mode=="swap" and not switched and (not b.projectiles.is_empty() or not b._frenzy.rings.is_empty() or not b._blast.fields.is_empty()):
			switched=true;b._begin_swap(1,1)
		tick(b,[0] if t==0 else [1,0] if attempt else [],[],Vector2.UP if attempt else Vector2.ZERO,attempt,attempt,Vector2.DOWN if target_dodge else Vector2.ZERO,target_dodge)
		if f.pp_left[0]<pp0 and release_frame<0:
			release_frame=b.frame_number;first_recharge=f.recharge_left;launch_pos=f.position
		if release_frame>=0 and unlock<0:
			var delta:int=b.frame_number-release_frame
			if delta>0:
				if delta<600:
					one_tick=one_tick and f.recharge_left==600-delta
					all_locked=all_locked and f.action_slot<0 and f.dodge_clock<0 and f.jump_clock<0
					no_move=no_move and f.position.distance_to(launch_pos)<0.1
					alt_unchanged=alt_unchanged and f.pp_left[1]==alt0
					no_switch=no_switch and b.voluntary_switch_block_reason(0)=="recharge"
				elif f.recharge_left==0:unlock=b.frame_number
		if f.position.distance_to(start)>0.1 and release_frame<0:in_air=true
		for shot in b.projectiles:
			if int(shot.move.official_move_id)==int(CASES[k][1]):
				path=path or Vector2(shot.position).distance_to(start)>100
		if k=="frenzy_plant":path=path or not b._frenzy.rings.is_empty()
		if k=="blast_burn":path=path or not b._blast.fields.is_empty()
		if hp>z.hp:
			contact_count+=1;loss_frames.append(b.frame_number)
		for e in b._ultimate.flashes+b._frenzy.flashes+b._blast.flashes:
			if int(e.start)==b.frame_number:phases.append(e.phase)
		if b.enemy!=z and new_hp<0:new_hp=b.enemy.hp
		last_recharge=f.recharge_left
	return {"damage":hp0-int(z.hp),"pp":pp0-int(f.pp_left[0]),"alt":alt0-int(f.pp_left[1]),"hits":contact_count,
		"frames":loss_frames,"first_recharge":first_recharge,"elapsed":unlock-release_frame if unlock>=0 else -1,"exact":one_tick,
		"locked":all_locked,"stationary":no_move and not in_air,"switch_locked":no_switch,"alt_unchanged":alt_unchanged,
		"phases":phases,"path":path,"dodged":dodge_issued,"replacement_hurt":new_hp>=0 and b.enemy.hp!=new_hp}
func clash_trial(k:String,rival:String,tie:=false)->Dictionary:
	var b=battle(k,9 if tie else 143)
	equip(b.enemy,rival)
	if tie:
		b.enemy.windup_multiplier=b.player.windup_multiplier
		b.enemy.panel[5]=b.player.panel[5]
	var initial:int=b.enemy.hp
	var held:=0;var verdict:=-2;var hits:=0;var crown:=0;var started:=-1;var unlock:=-1
	var no_early:=true
	for t in 710:
		var before:int=b.enemy.hp
		tick(b,[0] if t==0 else [],[0] if t==(16 if rival=="water_gun" else 0) else [])
		if started<0 and b.player.recharge_left>0:started=b.frame_number
		if started>=0 and b.player.recharge_left==0 and unlock<0:unlock=b.frame_number
		if not b.ranged_clashes.is_empty():
			held+=1
			verdict=int(b.ranged_clashes[0].winner)
			if (b.ranged_clashes[0].first.source!=b.player) and verdict>=0:verdict=1-verdict
			no_early=no_early and b.enemy.hp==initial
		if b.enemy.hp<before:hits+=1
		for f in b._ultimate.flashes:
			if f.id==int(CASES[k][1]) and f.phase=="hit" and f.start==b.frame_number:crown+=1
	var r={"held":held,"winner":verdict,"hits":hits,"crown":crown,"damage":initial-int(b.enemy.hp),"early":no_early,"lock":unlock-started,"pp":b.player.pp_left[0]}
	b.free()
	return r
func run()->void:
	for k:String in CASES:
		var owner:int=CASES[k][0];var m:=R.get_move(k);var pool:=LS.pool_for(owner)
		ck(pool.tm_locked.has(k) and C.validate_loadout(owner,[k]).code=="not_free",k+" legitimate TM lock preserved")
		ck(m.get("starter_ultimate",false) and not m.has("placeholder_fx") and [int(m.official_move_id),int(m.power),int(m.accuracy),int(m.pp),int(m.recharge_frames)]==[CASES[k][1],150,90,5,600],k+" official data + native 10s")
		ck(not A.contact(0,m) and Sfx.stream_for(m).resource_path.contains("move_cc0"),k+" noncontact, project-owned CC0")
		var b=battle(k)
		var r:=cast(b,k)
		print(k," -> ",r)
		ck(r.pp==1 and r.hits==1 and r.damage>0 and r.path and r.phases.count("hit")==1,k+" real paid single hit")
		ck(r.first_recharge==600 and r.elapsed==600 and r.exact and r.locked and r.stationary and r.alt_unchanged and r.switch_locked,k+" 600 actual action/position/other slots/switch lock")
		ck(C.validate_loadout(owner,[k]).code=="not_free",k+" test didn't unlock production")
		b.free()
		b=battle(k);guard(b);r=cast(b,k,"",680)
		ck(r.pp==1 and r.damage==0 and r.first_recharge==600 and r.elapsed==600 and not r.phases.has("hit"),k+" Protect still pays full recovery")
		b.free()
		b=battle(k);b.player.moves[0].accuracy=1;b.player.stages.accuracy=-6;b.enemy.stages.evasion=6;r=cast(b,k,"",680)
		ck(r.pp==1 and r.damage==0 and r.elapsed==600 and not r.phases.has("hit"),k+" miss still pays full recovery")
		b.free()
		b=battle(k);r=cast(b,k,"swap",110)
		ck(r.pp==1 and not r.replacement_hurt and r.damage==0 and not r.phases.has("hit"),k+" in-flight target recall cannot retarget")
		b.free()
		b=battle(k);tick(b,[0])
		var hp:int=b.player.hp
		var incoming:Dictionary=R.get_move("tackle").duplicate()
		incoming["fixed_damage"]=9
		b._apply_hit({"source":b.enemy,"target":b.player,"move":incoming,"cast":{},"toward_impact":Vector2.RIGHT},false,b.enemy.hp)
		ck(b.player.hp<hp and b.player.action_slot<0 and b.player.pp_left[0]==5 and b.player.recharge_left==0,k+" interrupted windup no emission or recovery")
		b.free()
		if k!="hydro_cannon":
			b=battle(k);b.enemy.height=96.0;r=cast(b,k,"",680)
			ck(r.damage==0 and r.pp==1 and r.elapsed==600 and not r.phases.has("hit"),k+" ground path cannot hit high airborne target")
			b.free()
	var b=battle("hydro_cannon")
	var r:=cast(b,"hydro_cannon","dodge",680)
	ck(r.dodged and r.damage==0 and r.elapsed==600 and not r.phases.has("hit"),"real Shift avoids continuous attack only once")
	b.free()
	ck(Clash._is_sustained(R.get_move("hydro_cannon")),"clash painter uses sustained beam not rebound ball")
	for row in [["hydro_cannon","water_gun",false,0],["hydro_cannon","thunder",false,1],["hydro_cannon","hydro_cannon",true,-1]]:
		r=clash_trial(row[0],row[1],row[2])
		print("CLASH ",row," -> ",r)
		ck(r.held==150 and r.winner==row[3] and r.early and r.lock==600 and r.pp==4,"native 150-tick clash & unrestarted recovery "+str(row))
		ck(r.hits==1 and r.crown==1 if row[3]==0 else r.hits==0 and r.crown==0,"only actual clash winner can hit "+str(row))
	# Recharge blocks voluntary switch, but never protection from real enemy damage
	# or the engine's forced replacement route.
	b=battle("hydro_cannon")
	tick(b,[0])
	for i in 50:
		tick(b)
		if b.player.recharge_left>0:break
	var outgoing=b.player;var timer:int=outgoing.recharge_left;var hp:int=outgoing.hp
	var incoming:Dictionary=R.get_move("tackle").duplicate()
	incoming["fixed_damage"]=17
	b._apply_hit({"source":b.enemy,"target":outgoing,"move":incoming,"cast":{},"toward_impact":Vector2.RIGHT},false,b.enemy.hp)
	ck(outgoing.hp==hp-17 and outgoing.recharge_left==timer and b.voluntary_switch_block_reason(0)=="recharge","recovery is not invulnerability and normal hit does not clear timer")
	b._begin_swap(0,1);b._trainer_entrance.swaps[0].forced=true
	for i in 160:tick(b)
	ck(b.player!=outgoing and b.player.hp>0 and b.player.recharge_left==0,"forced replacement allowed; new actor does not inherit recharge")
	b.free()
	print("STARTER ULTIMATE: ",checks," checks; ",failures," failures")
	quit(1 if failures else 0)

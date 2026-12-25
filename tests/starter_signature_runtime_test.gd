extends SceneTree
## Uses the real stored-profile move resolver and the playable arena frame loop.
const B = preload("res://scenes/playtest/battle.tscn")
const C = preload("res://scripts/save/initial_catalog.gd")
const R = preload("res://scripts/playtest/roster.gd")
const A = preload("res://scenes/playtest/bulldoze_area.gd")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const S = preload("res://scripts/playtest/battle_status.gd")
const Crit = preload("res://scripts/playtest/critical_hit_rules.gd")
const Rules = preload("res://scripts/playtest/advanced_abilities.gd")
const Reg = preload("res://scripts/playtest/ability_registry.gd")
const CASES := {"spirit_shackle":[724,662,80,100,10],"darkest_lariat":[727,663,85,100,10],
	"sparkling_aria":[730,664,90,100,10],"drum_beating":[812,778,80,100,10],
	"pyro_ball":[815,780,120,90,5],"snipe_shot":[818,745,80,100,15]}
var checks := 0
var failures := 0
func _initialize() -> void: _run.call_deferred()
func ck(test:bool,msg:String) -> void:
	checks += 1
	if not test:
		failures += 1
		printerr("FAIL: ",msg)
func fixture(k:String, defender:=9):
	var b = B.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var owner:int = CASES[k][0]
	var ours:Array[int] = [owner]
	var opp:Array[int] = [defender,143]
	var abilities:Array[int]=[]
	b.setup_teams(ours,opp,R.DEFAULT_NATURE,abilities,abilities,{},{},[{"species_id":owner,"uid":"signature-test",
		"level":100,"moves":{"equipped":[k]}}])
	b.finish_entrance()
	b.player.position = Vector2(580,500)
	b.enemy.position = b.player.position+Vector2(270 if k=="sparkling_aria" else 610,0)
	b.player.ability_id = 0
	b.enemy.ability_id = 0
	for seed_value in 100:
		b.hit_rng.seed = seed_value
		if b.hit_rng.randi_range(1,100) <= 89:
			b.hit_rng.seed = seed_value
			break
	b.condition_rng.seed = 23
	b.crit_rng.seed = 311
	return b
func run_cast(b,k:String,mode:="") -> Dictionary:
	var initial:int=b.enemy.hp
	var pp:int=b.player.pp_left[0]
	var pos:Vector2=b.player.position
	var target=b.enemy
	var damage_ticks:=0
	var vfx:={}
	var move:Dictionary=b.player.moves[0]
	var changing:=false
	var turned:=false
	var seen_head:=false
	var trail_seen:=false
	var moving_after_pin:=false
	for t in 160:
		var before:int=target.hp
		var target_before:Vector2=target.position
		var orig:Vector2=b.player.position
		if k=="darkest_lariat" and b.player.pending_cast.has("rush_launch_frame") and mode!="guard":
			changing=true
		var opt:=Vector2.DOWN if changing or k=="spirit_shackle" and t>80 or mode=="sidestep" and seen_head else Vector2.ZERO
		if t==1 and mode=="guard":
			b._status_guards[target]={"start":0,"until":1000,"locked_until":1000,"hit":-10,"direction":Vector2.RIGHT}
		if mode=="swap" and seen_head and b.enemy==target and b._trainer_entrance.swaps[1].is_empty():
			b._begin_swap(1,1)
		var shift:bool = mode=="dodge" and b.player.lock_dash_pose == Fighter.LockDashPose.CLOSE and b.frame_number+3==b.player.lock_dash_strike_frame
		b.advance(Vector2.ZERO,false,[0] if t==0 else [],opt,[],false,false,shift)
		while b.impact_beat.step():pass
		for shot in b.projectiles:
			if shot.move.get("official_move_id")==int(move.official_move_id): seen_head=true
		for w in b._signature.waves:
			if w.id == int(move.official_move_id): seen_head=true
		if b.player.pending_cast.has("signature_trace"):
			trail_seen = trail_seen or b.player.pending_cast.signature_trace.size()>2
		if changing and absf(b.player.position.y-orig.y)>0.2: turned=true
		if target.hp<before: damage_ticks+=1
		for e in b._signature.flashes:
			if e.start==b.frame_number: vfx[e.phase]=int(vfx.get(e.phase,0))+1
		if k=="spirit_shackle" and b._signature.is_bound(b,target) and target.position.distance_to(target_before)>0.1:
			moving_after_pin=true
	return {"damage":initial-target.hp,"receipts":damage_ticks,"pp":pp-int(b.player.pp_left[0]),
		"travel":pos.distance_to(b.player.position),"turn":turned,"trace":trail_seen,"visual":vfx,
		"head":seen_head,"pin_walk":moving_after_pin}
func discard(b) -> void:
	root.remove_child(b)
	b.free()
func _run() -> void:
	for k:String in CASES:
		var stat:Array=CASES[k]
		var m:=R.get_move(k)
		ck(C.validate_loadout(int(stat[0]),[k]).ok,k+" legal in formal move editor")
		ck(m.get("starter_signature",false) and not m.get("placeholder_fx",false),k+" dedicated runtime")
		ck([int(m.official_move_id),int(m.power),int(m.accuracy),int(m.pp)]==stat.slice(1),k+" preserves official values")
		ck(Rules.contact(0,m)==(k=="darkest_lariat"),k+" contact convention")
	if failures:
		done()
		return
	for k:String in CASES:
		var b=fixture(k)
		if k=="sparkling_aria":
			S.apply(b,b.enemy,"灼伤",b.player)
			b.enemy.substitute_hp=80
		var res:=run_cast(b,k)
		print(k," -> ",res)
		ck(res.damage>0 and res.receipts==1 and res.pp==1,k+" exactly one paid hit")
		ck(int(res.visual.get("hit",0))==1,k+" true impact presentation")
		if k=="spirit_shackle":
			ck(b.switch_trap_reason(1)=="spirit_shackle" and res.pin_walk,"Spirit Shackle blocks voluntary switch, not walking")
			b._signature.withdraw(b.player)
			ck(b.switch_trap_reason(1)=="","switching caster releases target")
		elif k=="darkest_lariat":
			ck(res.travel>400 and res.turn and res.trace,"Lariat follows moving target with real trail")
		else:
			ck(res.travel<1 and res.head,k+" sends actual grounded/ranged effect instead of moving caster")
		if k=="sparkling_aria":
			ck(b.enemy.major=="" and b.enemy.substitute_hp==80 and res.visual.has("cure"),"Aria bypasses substitute and clears the real burn")
		if k=="drum_beating":
			ck(b.enemy.stages.speed==-1 and res.visual.has("slow"),"roots reduce one real speed level")
		discard(b)
		var guarded=fixture(k)
		var shield:=run_cast(guarded,k,"guard")
		ck(shield.damage==0 and shield.pp==1 and not shield.visual.has("hit") and guarded.enemy.stages.speed==0 and not guarded._signature.is_bound(guarded,guarded.enemy),k+" Protect suppresses damage, impact and secondary")
		discard(guarded)
	var outside=fixture("sparkling_aria")
	outside.enemy.position=outside.player.position+Vector2(A.quarter_radius(outside.player.position)+4,0)
	var outer:=run_cast(outside,"sparkling_aria")
	ck(outer.damage==0 and outer.pp==1,"Aria outside disk")
	discard(outside)
	for center:Vector2 in [A.FLOOR.get_center(),A.FLOOR.position,A.FLOOR.end]:
		ck(absf(A.covered_area(center,A.quarter_radius(center))/A.FLOOR.get_area()-0.25)<0.0001,"quarter floor including at corner")
	for k:String in ["sparkling_aria","pyro_ball"]:
		var immune=fixture(k)
		immune.enemy.ability_id=43 if k=="sparkling_aria" else 171
		var result:=run_cast(immune,k)
		ck(result.damage==0 and not result.visual.has("hit"),k+" native Soundproof / Bulletproof")
		discard(immune)
	var lariat=fixture("darkest_lariat")
	var actor=lariat.player
	var victim=lariat.enemy
	var lm=actor.moves[0]
	victim.stages.defense=6
	var ignored:float=lariat._resolve_hit_defense(victim,"defense",actor,0,true,false,true)
	var staged:float=lariat._resolve_hit_defense(victim,"defense",actor,0,true,false,false)
	ck(staged>ignored*3.9 and victim.stages.defense==6,"Lariat ignores stage for this hit only")
	victim.stages.evasion=6
	for i in 12:ck(lariat._passes_accuracy({"source":actor,"target":victim,"move":lm,"cast":{}}),"Lariat ignores evasion, not physical dodging")
	discard(lariat)
	var evasive=fixture("darkest_lariat")
	var dodged:=run_cast(evasive,"darkest_lariat","dodge")
	ck(dodged.damage==0 and not dodged.visual.has("hit"),"Raised accuracy cannot hit the real Shift invulnerability window")
	discard(evasive)
	var chance_b=fixture("pyro_ball")
	for seed_value in 200:
		chance_b.condition_rng.seed=seed_value
		if chance_b.condition_rng.randi_range(1,100)<=10:
			chance_b.condition_rng.seed=seed_value
			break
	var fire_result:=run_cast(chance_b,"pyro_ball")
	ck(chance_b.enemy.major=="灼伤" and fire_result.visual.has("burn"),"Pyro Ball native secondary roll raised real burn")
	discard(chance_b)
	var miss_b=fixture("pyro_ball")
	for seed_value in 200:
		miss_b.hit_rng.seed=seed_value
		if miss_b.hit_rng.randi_range(1,100)>90:
			miss_b.hit_rng.seed=seed_value
			break
	var miss:=run_cast(miss_b,"pyro_ball")
	ck(miss.damage==0 and not miss.visual.has("hit") and miss_b.enemy.major=="","90% Pyro accuracy miss, no false impact/burn")
	discard(miss_b)
	var movement=fixture("snipe_shot")
	var snipe:Dictionary = movement.player.moves[0]
	ck(Crit.move_rank(snipe)==1 and int(Crit.resolve(snipe,0,75,movement.crit_rng).crit_rank)==1 and not Crit.resolve(snipe,0,75,movement.crit_rng).critical,"Snipe Shot high-crit, never pierces Shell Armor")
	var side:=run_cast(movement,"snipe_shot","sidestep")
	ck(side.damage==0,"Snipe Shot line does not home after firing")
	discard(movement)
	var replacement=fixture("spirit_shackle")
	var lost:=run_cast(replacement,"spirit_shackle","swap")
	ck(replacement.enemy!=replacement.enemy_party[0] and replacement.enemy.hp==replacement.enemy.panel[0],"Original arrow never changes targets")
	discard(replacement)
	for k:String in ["spirit_shackle","pyro_ball","snipe_shot"]:
		var duel=fixture(k,int(CASES[k][0]))
		var m:=R.get_move(k)
		duel.enemy.moves[0]=m
		duel.enemy.pp_left[0]=m.pp
		duel.enemy.pp_max[0]=m.pp
		duel.player.position=Vector2(310,490)
		duel.enemy.position=Vector2(1440,490)
		var hp:int=duel.enemy.hp
		var held:=0
		var consistent:=true
		for i in 305:
			duel.advance(Vector2.ZERO,false,[0] if i==1 else [],Vector2.ZERO,[0] if i==1 else [])
			if not duel.ranged_clashes.is_empty():
				var row:Dictionary=duel.ranged_clashes[0]
				consistent=consistent and row.first.move.get("starter_signature",false) and row.second.move.get("starter_signature",false)
				held+=1
			while duel.impact_beat.step():pass
		ck(held>20 and consistent and duel.enemy.hp==hp and duel.player.pp_left[0]==int(m.pp)-1 and duel.enemy.pp_left[0]==int(m.pp)-1,k+" real shot/shot tied clash: no premature hit, both pay one PP")
		discard(duel)
	done()
func done() -> void:
	print("STARTER SIGNATURES: ",checks," checks; ",failures," failures")
	quit(0 if failures==0 else 1)

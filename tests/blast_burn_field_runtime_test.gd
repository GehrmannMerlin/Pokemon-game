extends SceneTree
const B=preload("res://scenes/playtest/battle.tscn")
const R=preload("res://scripts/playtest/roster.gd")
const C=preload("res://scripts/save/initial_catalog.gd")
const LS=preload("res://scripts/save/battle_learnsets.gd")
const Sfx=preload("res://scripts/audio/move_sfx.gd")
const Field=preload("res://scenes/playtest/blast_burn_field_runtime.gd")
var checks:=0
var failures:=0
func _initialize()->void:run.call_deferred()
func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",msg)
func battle(foe_move:String="water_gun"):
	var b=B.instantiate();root.add_child(b);b.set_physics_process(false)
	var us:Array[int]=[6,260];var them:Array[int]=[9,260];var ab:Array[int]=[]
	var loadout:Array[String]=["scratch","growl"]
	ck(C.validate_loadout(6,loadout).ok and C.validate_loadout(9,[foe_move]).ok,"formal free loadouts")
	b.setup_teams(us,them,R.DEFAULT_NATURE,ab,ab,{},{},[{"species_id":6,"uid":"blast-burn-tm-test","level":100,"moves":{"equipped":loadout}}])
	b.finish_entrance()
	# Only this isolated battle receives the already compatible TM; no save writes.
	b.player.moves[0]=R.get_move("blast_burn").duplicate(true);b.player.reset_pp()
	b.enemy.moves[0]=R.get_move(foe_move).duplicate(true);b.enemy.reset_pp()
	b.player.position=Vector2(420,360);b.enemy.position=Vector2(1450,820)
	b.player.facing=Vector2.RIGHT;b.enemy.facing=Vector2.LEFT
	b.player.ability_id=0;b.enemy.ability_id=0
	b.crit_rng.seed=311;b.condition_rng.seed=42
	for i in 100:
		b.hit_rng.seed=i
		if b.hit_rng.randi_range(1,100)<75:b.hit_rng.seed=i;break
	return b
func tick(b,us:Array=[],foe:Array=[],d:=Vector2.ZERO,dodge:=false,jump:=false,move_us:=false)->void:
	while b.impact_beat.step():pass
	b.advance(Vector2.RIGHT if move_us else Vector2.ZERO,move_us,us,d,foe,jump,move_us,dodge)
func trial(mode:String)->Dictionary:
	var b=battle("protect" if mode=="protect" else "water_gun")
	if mode=="substitute":
		ck(LS.pool_for(9).tm_locked.has("substitute") or C.validate_loadout(9,["substitute"]).ok,"compatible isolated substitute")
		b.enemy.moves[0]=R.get_move("substitute").duplicate(true);b.enemy.reset_pp()
		tick(b,[],[0])
		for i in 140:
			tick(b)
			if b.enemy.action_slot<0 and b.enemy.substitute_hp>0:break
		ck(b.enemy.substitute_hp>0,"genuine native Substitute created before trial")
	var a=b.player;var z=b.enemy
	if mode=="source_ko":a.hp=10 # Initial fixture only; incoming water gun supplies the actual KO.
	if mode=="target_ko":z.hp=10 # Actual field damage supplies the target KO.
	var hp:int=z.hp;var ap:int=a.hp;var pp:int=a.pp_left[0];var alt:int=a.pp_left[1]
	var enemy_pp:int=z.pp_left[0];var reserves:Array[int]=[b.player_party[1].hp,b.enemy_party[1].hp]
	if mode=="edge":a.position=b.FLOOR.position+Vector2(3,3);z.position=b.FLOOR.end-Vector2(3,3)
	elif mode=="near":z.position=a.position+Vector2(45,0)
	elif mode=="miss":
		a.moves[0].accuracy=1;a.stages.accuracy=-6;z.stages.evasion=6
	elif mode=="immune":z.ability_id=18
	var initial_gap:float=a.position.distance_to(z.position)
	var start_frame:=-1;var hit_frame:=-1;var unlock:=-1;var first_lock:=-1
	var hits:=0;var source_hits:=0;var no_linear:=true;var same_identity:=true;var exact:=true
	var seen:Array[String]=[];var locks:=true;var base:Vector2=a.position
	var age:=-1;var fired:=false;var before_peak_hp:=true
	var replacement_hp:=-1;var phase_starts:Dictionary={}
	var confirmed:=0;var input_issued:=false;var clash_frames:=0;var retired:=false
	var hit_states:Array[String]=[];var hit_timing:Dictionary={};var hit_track:=true
	var body_age:=-1;var body_ticks:=0;var native_retreat_visible:=false;var any_premature_ball:=false
	var light:DirectionalLight3D=b.arena.get_node("ArenaLight")
	var normal:Color=light.light_color;var energy:=light.light_energy;var warmed:=false
	for i in 805:
		var before:int=z.hp;var before_a:int=a.hp
		var enemy_slots:Array=[];var d:=Vector2.ZERO;var shift:=false;var jump:=false
		if mode=="walk":d=Vector2.UP if i<100 else Vector2.DOWN
		if fired and not input_issued:
			if mode=="protect" and age>=35:enemy_slots=[0];input_issued=true
			elif mode=="dodge" and age>=Field.HIT_AT-3:d=Vector2.LEFT;shift=true;input_issued=true
			elif mode=="jump" and age>=Field.HIT_AT-18:jump=true;input_issued=true
			elif mode in ["ranged","source_ko"] and age>=0:enemy_slots=[0];input_issued=true
			elif mode=="swap" and age>=3:
				input_issued=true;b._begin_swap(1,1);b._trainer_entrance.swaps[1].forced=true
			elif mode=="source_swap" and age>=3:
				input_issued=true;b._begin_swap(0,1);b._trainer_entrance.swaps[0].forced=true
		var locked:bool=fired and a==b.player and a.recharge_left>1
		tick(b,[0] if i<=0 else [1,0] if locked else [],enemy_slots,d,shift,jump,locked)
		warmed=warmed or light.light_color!=normal
		if a.pp_left[0]<pp and not fired:
			fired=true;start_frame=b.frame_number;first_lock=a.recharge_left;base=a.position
		if a==b.player and fired and unlock<0:
			var dt:int=b.frame_number-start_frame
			if dt<600:
				exact=exact and a.recharge_left==600-dt
				locks=locks and a.action_slot<0 and a.jump_clock<0 and a.dodge_clock<0 and a.pp_left[1]==alt
				if mode not in ["ranged","source_ko"]:locks=locks and a.position.distance_to(base)<0.1
			elif a.recharge_left==0:unlock=b.frame_number
		for shot in b.projectiles:
			no_linear=no_linear and int(shot.move.official_move_id)!=307
		if not b.ranged_clashes.is_empty():clash_frames+=1
		if not b._blast.fields.is_empty():
			var e:Dictionary=b._blast.fields[0];age=int(e.age)
			retired=retired or e.retired.has(z)
			same_identity=same_identity and e.source==a and e.targets.has(z) and not e.targets.has(a) and not e.targets.has(b.player_party[1]) and not e.targets.has(b.enemy_party[1])
			if not seen.has(e.state):seen.append(e.state);phase_starts[e.state]=age
			if age<Field.HIT_AT:before_peak_hp=before_peak_hp and z.hp==hp
		if z.hp<before:hits+=1;hit_frame=b.frame_number
		if a.hp<before_a:source_hits+=1
		if b.enemy!=z and replacement_hp<0:replacement_hp=b.enemy.hp
		if b.player!=a and replacement_hp<0:replacement_hp=b.player.hp
		for e in b._blast.hit_effects:
			body_ticks+=1
			if not hit_states.has(e.state):hit_states.append(e.state);hit_timing[e.state]=e.age
			hit_track=hit_track and e.target==z and e.source==a and e.point.distance_to(z.position)<0.1 and is_equal_approx(e.height,z.height)
			if body_age<0:body_age=int(e.start)-start_frame
			native_retreat_visible=native_retreat_visible or Vector2(e.point).distance_to(e.origin)>1.0
			any_premature_ball=any_premature_ball or z.hp==hp
		for e in b._blast.flashes:
			if e.phase=="hit" and e.start==b.frame_number:confirmed+=1
	var o={"mode":mode,"gap":initial_gap,"hp":hp-z.hp,"caster_hp":ap-a.hp,"hits":hits,"source_hits":source_hits,"confirmed":confirmed,
		"pp":pp-a.pp_left[0],"foe_pp":enemy_pp-z.pp_left[0],"first_lock":first_lock,"duration":unlock-start_frame if unlock>=0 else -1,
		"exact":exact,"locks":locks,"phases":seen,"phase_starts":phase_starts,"damage_age":hit_frame-start_frame if hit_frame>=0 else -1,
		"no_linear":no_linear,"no_early":before_peak_hp,"identity":same_identity,"clash_frames":clash_frames,
		"reserves":b.player_party[1].hp==reserves[0] and b.enemy_party[1].hp==reserves[1],
		"replacement_hurt":replacement_hp>=0 and (b.enemy.hp!=replacement_hp if mode in ["swap","target_ko"] else b.player.hp!=replacement_hp),
		"retired":retired,"body_age":body_age,"body_ticks":body_ticks,"hit_states":hit_states,"hit_timing":hit_timing,"hit_track":hit_track,"retreat_visible":native_retreat_visible,"premature_ball":any_premature_ball,"empty_body_fx":b._blast.hit_effects.is_empty(),"warmed":warmed,"light_restored":light.light_color==normal and is_equal_approx(light.light_energy,energy)}
	print(o);b.free();return o
func run()->void:
	var m:=R.get_move("blast_burn")
	ck(m.kind=="ground" and m.blast_burn_field and m.arena_wide and [int(m.official_move_id),int(m.power),int(m.accuracy),int(m.pp),int(m.recharge_frames)]==[307,150,90,5,600],"field-only official attributes")
	ck(LS.pool_for(6).tm_locked.has("blast_burn") and C.validate_loadout(6,["blast_burn"]).code=="not_free","production TM unchanged")
	ck(Sfx.stream_for(m).resource_path.contains("move_cc0"),"existing project CC0 cue")
	for mode in ["far","near","edge","walk","protect","substitute","dodge","jump","miss","immune","swap","source_swap","source_ko","target_ko","ranged"]:
		var r:=trial(mode)
		ck(r.pp==1 and r.first_lock==600 and r.no_linear and r.no_early and r.identity and r.clash_frames==0,mode+" one paid field/no projectile/clash/early HP/retarget")
		if mode not in ["source_swap","source_ko"]:ck(r.duration==600 and r.exact and r.locks,mode+" exact 600 native recovery")
		ck(r.warmed and r.light_restored,mode+" actual directional warmth restored")
		if mode in ["far","near","edge","walk","ranged"]:
			ck(r.hp>0 and r.hits==1 and r.confirmed==1 and r.damage_age==Field.HIT_AT and r.reserves,mode+" one true damage only to active opponent")
			ck(r.phases==["fracture","eruption","collapse","recovery"] and r.phase_starts.collapse==128 and r.phase_starts.recovery==196,mode+" deliberate V3 environmental stages")
			ck(r.hit_states==["fireball","morph","tornado","reveal"] and r.hit_timing.fireball==0 and r.hit_timing.morph==26 and r.hit_timing.tornado==44 and r.hit_timing.reveal==86,mode+" actual body hit drives continuous four stage volume")
			ck(r.body_age==Field.HIT_AT and r.body_ticks==Field.REVEAL_END and r.hit_track and r.retreat_visible and not r.premature_ball and r.empty_body_fx,mode+" tracks only original actual retreat, then clears envelope")
		elif mode=="target_ko":
			ck(r.hp==10 and r.hits==1 and r.confirmed==1 and not r.replacement_hurt and r.empty_body_fx and r.hit_states==["fireball"] and r.body_age==Field.HIT_AT and r.body_ticks==Field.TERMINAL_BURST,"real lethal field attack with only terminal burst and no replacement envelope")
		else:
			ck(r.hp==0 and r.hits==0 and not r.replacement_hurt and (r.confirmed==0 or mode=="substitute"),mode+" defense/air/miss/immune/departure")
			ck(r.hit_states.is_empty() and r.empty_body_fx,mode+" no false body fireball or tornado")
		if mode=="ranged":ck(r.caster_hp>0 and r.source_hits==1 and r.foe_pp==1,"remote enemy shot normally flies; no fake clash")
		elif mode=="protect":ck(r.foe_pp==1,"native real Protect PP")
		elif mode=="swap":ck(r.retired,"withdrawal permanently retires original target identity")
		elif mode=="source_ko":ck(r.caster_hp==10 and r.source_hits==1 and r.foe_pp==1,"real enemy water gun causes caster KO, field does not hurt target")
	var b=battle();tick(b,[0])
	for i in 240:
		tick(b)
		if not b._blast.hit_effects.is_empty():break
	ck(not b._blast.hit_effects.is_empty(),"true received attack starts volume before withdrawal")
	var original=b.enemy
	b._begin_swap(1,1);b._trainer_entrance.swaps[1].forced=true
	ck(b._blast.hit_effects.is_empty(),"actual post-hit target withdrawal immediately clears original envelope")
	for i in 180:tick(b)
	ck(b.enemy!=original and b._blast.hit_effects.is_empty(),"replacement never inherits volume")
	b.free()
	b=battle();tick(b,[0]);var incoming:Dictionary=R.get_move("tackle").duplicate()
	incoming["fixed_damage"]=9
	b._apply_hit({"source":b.enemy,"target":b.player,"move":incoming,"cast":{},"toward_impact":Vector2.RIGHT},false,b.enemy.hp)
	ck(b.player.action_slot<0 and b.player.pp_left[0]==5 and b.player.recharge_left==0 and b._blast.fields.is_empty(),"interrupted windup no PP or field")
	b.free()
	print("BLAST BURN FIELD: ",checks," checks; ",failures," failures")
	quit(1 if failures else 0)

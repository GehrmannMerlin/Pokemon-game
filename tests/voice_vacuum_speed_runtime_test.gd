extends SceneTree
const B=preload("res://scenes/playtest/battle.tscn")
const R=preload("res://scripts/playtest/roster.gd")
const C=preload("res://scripts/save/initial_catalog.gd")
const F=preload("res://scenes/playtest/fighter.gd")
const A=preload("res://scripts/playtest/advanced_abilities.gd")
const SFX=preload("res://scripts/audio/move_sfx.gd")
const Runtime=preload("res://scenes/playtest/voice_vacuum_speed_runtime.gd")
const CASES={"disarming_voice":[730,574,40,15,0],"vacuum_wave":[448,410,40,30,1],"extreme_speed":[448,245,80,5,2]}
var checks:=0
var fail:=0
func _initialize()->void:run.call_deferred()
func ck(ok:bool,s:String)->void:
	checks+=1
	if not ok:fail+=1;printerr("FAIL ",s)
func create(k:String):
	var row:Array=CASES[k]
	var b=B.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var us:Array[int]=[int(row[0]),9]
	var foe:Array[int]=[143,9]
	var none:Array[int]=[]
	b.setup_teams(us,foe,R.DEFAULT_NATURE,none,none,{},{},[{"species_id":row[0],"uid":"vvs-test","level":100,"moves":{"equipped":[k]}}])
	b.finish_entrance()
	b.player.position=Vector2(560,560)
	b.enemy.position=Vector2(1010,560)
	b.player.ability_id=0
	b.enemy.ability_id=0
	b.hit_rng.seed=222
	return b
func tick(b,buttons:Array=[],dir:=Vector2.ZERO,dodge:=false,foe_buttons:Array=[])->void:
	while b.impact_beat.step():pass
	b.advance(Vector2.ZERO,false,buttons,dir,foe_buttons,false,false,dodge)
func act(b,k:String,mode:="")->Dictionary:
	var target=b.enemy
	var source=b.player
	var hp:int=target.hp
	var pp:int=source.pp_left[0]
	var origin:Vector2=source.position
	var travel:=0.0
	var steps:=0
	var turns:=false
	var trace:=false
	var damped:=false
	var launch:=false
	var spent:=false
	var landing:=0
	var loss_frames:=0
	if mode=="guard": b._status_guards[target]={"start":0,"until":2000,"locked_until":2000,"hit":-10,"direction":Vector2.RIGHT}
	if mode in ["soundproof","sub"]:target.ability_id=43 if mode=="soundproof" else 0
	if mode=="sub":target.substitute_hp=120
	if mode=="accuracy":
		source.stages.accuracy=-6;target.stages.evasion=6
		for seed_value in 256:
			b.hit_rng.seed=seed_value
			if b.hit_rng.randi_range(1,100)>80:b.hit_rng.seed=seed_value;break
	for t in 115:
		var before:int=target.hp
		var pos:Vector2=source.position
		var dash:bool=source.pending_cast.has("rush_launch_frame")
		if mode=="swap" and dash and not damped:
			damped=true
			# The authoritative opponent identity is no longer this cast's target.
			b._begin_swap(1,1)
		if mode=="leave" and launch and not damped:
			damped=true
			target.position.y+=340
		var dodge:=false
		if mode=="dodge" and not spent:
			if k=="disarming_voice" and not b._vvs.waves.is_empty():
				var w:Dictionary=b._vvs.waves[0]
				dodge=absf(float(w.reach)*float(w.age)/float(w.frames)-origin.distance_to(target.position))<150
			if k=="vacuum_wave" and not b.projectiles.is_empty():dodge=Vector2(b.projectiles[0].position).distance_to(target.position)<135
			if k=="extreme_speed":dodge=source.position.distance_to(target.position)<280 and dash
			if dodge:spent=true
		tick(b,[0] if t==0 else [],Vector2.DOWN if (mode=="track" and dash) or dodge else Vector2.ZERO,dodge)
		travel=maxf(travel,source.position.distance_to(origin))
		if source.position.distance_to(pos)>0.1:steps+=1
		if absf(source.position.y-pos.y)>0.1 and dash:turns=true
		trace=trace or source.pending_cast.get("signature_trace",PackedVector2Array()).size()>2
		if not b.projectiles.is_empty() or not b._vvs.waves.is_empty():launch=true
		for fx in b._vvs.flashes:
			if fx.start==b.frame_number and fx.phase=="hit":landing+=1
		if target.hp<before:loss_frames+=1
	return {"hp":hp-int(target.hp),"pp":pp-int(source.pp_left[0]),"hits":landing,"receipts":loss_frames,
		"trace":trace,"travel":travel,"steps":steps,"turns":turns,"released":launch,"dodge":spent}
func cleanup(b)->void:b.free()
func run()->void:
	for k:String in CASES:
		var row:Array=CASES[k]
		var move:=R.get_move(k)
		ck(C.validate_loadout(row[0],[k]).ok,k+" legal user")
		ck(move.get("voice_vacuum_speed",false) and not move.has("pulse_frames") and not move.has("placeholder_fx"),k+" dedicated")
		ck([int(move.official_move_id),int(move.power),int(move.pp),int(move.get("priority",0))]==row.slice(1),k+" stats/priority")
		ck(A.contact(0,move)==(k=="extreme_speed"),k+" contact")
		ck(SFX.stream_for(move)!=null and SFX.stream_for(move).resource_path.contains("move_cc0"),k+" CC0 release")
		if k=="extreme_speed":continue # Detailed combo tests live in extreme_speed_combo_runtime_test.gd.
		var b=create(k)
		var receipt:=act(b,k,"track")
		print(k," -> ",receipt)
		ck(receipt.pp==1 and receipt.hp>0 and receipt.hits==1 and receipt.receipts==1,k+" actual single HP/PP")
		if k=="extreme_speed":
			ck(receipt.steps>5 and receipt.trace and receipt.turns and receipt.travel>300,k+" actual homing positions")
		else:ck(receipt.travel<1 and receipt.released,k+" stationary non-contact")
		cleanup(b)
		for mode in ["guard","dodge","accuracy"]:
			b=create(k)
			receipt=act(b,k,mode)
			ck(receipt.pp==1 and (receipt.hp>0 if mode=="accuracy" and k=="disarming_voice" else receipt.hp==0),k+" "+mode)
			if mode=="dodge":ck(receipt.dodge,k+" actual dodge input")
			if receipt.hp==0:ck(receipt.hits==0,k+" no false impact "+mode)
			cleanup(b)
	for mode in ["soundproof","sub","leave"]:
		var b=create("disarming_voice")
		var r:=act(b,"disarming_voice",mode)
		ck(r.pp==1 and (r.hp>0 and b.enemy.substitute_hp==120 if mode=="sub" else r.hp==0 and r.hits==0),"voice "+mode)
		cleanup(b)
	var b=create("vacuum_wave")
	var r:=act(b,"vacuum_wave","leave")
	ck(r.pp==1 and r.hp==0 and r.hits==0,"vacuum shot stays on launch line")
	cleanup(b)
	var angle:=deg_to_rad(32.0)
	ck(Runtime.crossing(Vector2(100,0),Vector2(100,0),98,110,Vector2.RIGHT,angle,0,0)>=0,"cone geometry center")
	ck(Runtime.crossing(Vector2(100,0).rotated(angle*.97),Vector2(100,0).rotated(angle*.97),98,110,Vector2.RIGHT,angle,0,0)>=0,"cone geometry lateral")
	ck(Runtime.crossing(Vector2(100,0).rotated(angle*1.1),Vector2(100,0).rotated(angle*1.1),98,110,Vector2.RIGHT,angle,0,0)<0,"outside angle")
	ck(Runtime.crossing(Vector2(-100,0),Vector2(-100,0),98,110,Vector2.RIGHT,angle,0,0)<0,"behind")
	ck(Runtime.crossing(Vector2(100,0),Vector2(100,0),98,110,Vector2.RIGHT,angle,40,40)<0,"height mismatch")
	# Test scheduling at the same actor speed and base windup; compare native priorities directly.
	var delays:=[]
	for prio:int in [0,1,2]:
		b=create("vacuum_wave")
		b.player.moves[0]=b.player.moves[0].duplicate()
		b.player.moves[0].priority=prio
		b.player.moves[0].windup=0.36
		tick(b,[0]);delays.append(b.player.windup_left);cleanup(b)
	ck(delays[0]>delays[1] and delays[1]>delays[2],"native priority scheduler 0/+1/+2: "+str(delays))
	# Equal-power vacuum waves meet in the native clash; neither bypasses the hold to deal damage.
	b=create("vacuum_wave")
	var m:=R.get_move("vacuum_wave")
	b.enemy.moves[0]=m;b.enemy.pp_left[0]=m.pp;b.enemy.pp_max[0]=m.pp
	var start_hp:int=b.enemy.hp
	var incoming:=false
	var held:=0
	for j in 225:
		tick(b,[0] if j==0 else [],Vector2.ZERO,false,[0] if j==0 else [])
		if not b.ranged_clashes.is_empty():
			held+=1
			incoming=incoming or b.ranged_clashes[0].first.move.official_move_id==410
			if held==1:ck(b.enemy.hp==start_hp,"no damage in clash")
	ck(incoming and held==b.RANGED_CLASH_FRAMES,"vacuum art bound to real 150-tick clash")
	cleanup(b)
	print("VVS: ",checks," checks; ",fail," failures")
	quit(1 if fail else 0)

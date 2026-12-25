extends SceneTree
const B = preload("res://scenes/playtest/battle.tscn")
const R = preload("res://scripts/playtest/roster.gd")
const C = preload("res://scripts/save/initial_catalog.gd")
const S = preload("res://scripts/playtest/battle_status.gd")
const A = preload("res://scripts/playtest/advanced_abilities.gd")
const Fighter=preload("res://scenes/playtest/fighter.gd")
const CASES := {"vine_whip":[3,22,45,100,25],"giga_drain":[389,202,75,100,10],
	"leech_seed":[3,73,0,90,10],"wood_hammer":[812,452,120,100,15],
	"fire_spin":[6,83,35,85,15],"whirlpool":[395,250,35,85,15]}
var checks:=0
var failures:=0
func _initialize() -> void: _run.call_deferred()
func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",msg)
func done()->void:
	print("FOLLOWUP: ",checks," checks; ",failures," failures.")
	quit(1 if failures else 0)
func _run()->void:
	for k:String in CASES:
		var row:Array=CASES[k]
		var m:=R.get_move(k)
		ck(C.validate_loadout(row[0],[k]).ok,k+" legal loadout")
		ck([int(m.official_move_id),int(m.power),int(m.accuracy),int(m.pp)]==row.slice(1),k+" official values")
		ck(m.get("followup_field",false),k+" dedicated presentation")
		var contact:=k in ["vine_whip","wood_hammer"]
		ck(A.contact(0,m)==contact,k+" correct contact")
		ck(m.kind==("dash" if contact else "projectile"),k+" real delivery")
	ck(is_equal_approx(float(R.get_move("giga_drain").get("drain_fraction",0.0)),0.5),"Giga actual heal")
	ck(is_equal_approx(float(R.get_move("wood_hammer").get("recoil_fraction",0.0)),1.0/3.0),"Wood actual recoil")
	if failures==0: functional()
	done()

func fixture(k:String,defender:=143):
	var b=B.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var owner:int=CASES[k][0]
	var ours:Array[int]=[owner,9]
	var opp:Array[int]=[defender,9]
	var ab:Array[int]=[]
	b.setup_teams(ours,opp,R.DEFAULT_NATURE,ab,ab,{},{},[{"species_id":owner,
		"uid":"field-move-runtime-test","level":100,"moves":{"equipped":[k]}}])
	b.finish_entrance()
	b.player.position=Vector2(550,490)
	b.enemy.position=Vector2(1160,490)
	b.player.ability_id=0
	b.enemy.ability_id=0
	for i in 100:
		b.hit_rng.seed=i
		if b.hit_rng.randi_range(1,100)<=75:
			b.hit_rng.seed=i
			break
	b.condition_rng.seed=42
	b.crit_rng.seed=311
	return b

func advance(b,ours:Array=[],enemy_dir:=Vector2.ZERO,enemy_dodge:=false,enemy_slots:Array=[])->void:
	while b.impact_beat.step():pass
	b.advance(Vector2.ZERO,false,ours,enemy_dir,enemy_slots,false,false,enemy_dodge)

func cast(b,k:String,mode:="")->Dictionary:
	var actor=b.player
	var victim=b.enemy
	var i0:int=victim.hp
	var p0:int=actor.hp
	var pp0:int=actor.pp_left[0]
	var origin:Vector2=actor.position
	var count:=0
	var stages:Dictionary={}
	var seen_trace:=false
	var turn:=false
	var launched:=false
	var apply_tick:=-1
	var applied_key:="寄生种子" if k=="leech_seed" else ("束缚" if k in ["fire_spin","whirlpool"] else "")
	if mode=="guard":b._status_guards[victim]={"start":0,"until":1000,"locked_until":1000,"hit":-10,"direction":Vector2.RIGHT}
	for t in 145:
		var v0:int=victim.hp
		var a0:Vector2=actor.position
		var dash:bool=actor.pending_cast.has("rush_launch_frame")
		var movement:=Vector2.DOWN*.65 if dash and mode=="track" else Vector2.ZERO
		var dodge:bool=mode=="dodge" and actor.lock_dash_pose==Fighter.LockDashPose.CLOSE and b.frame_number+3==actor.lock_dash_strike_frame
		advance(b,[0] if t==0 else [],movement,dodge)
		if absf(actor.position.y-a0.y)>0.1 and dash:turn=true
		seen_trace=seen_trace or actor.pending_cast.get("signature_trace",PackedVector2Array()).size()>2
		for e in b.projectiles:
			if int(e.move.official_move_id)==int(CASES[k][1]):launched=true
		if victim.hp<v0:count+=1
		if applied_key!="" and apply_tick<0 and victim.effects.has(applied_key):
			apply_tick=b.frame_number
		for e in b._field_moves.flashes:
			if e.start==b.frame_number:stages[e.phase]=int(stages.get(e.phase,0))+1
	return {"damage":i0-victim.hp,"self":actor.hp-p0,"count":count,"pp":pp0-int(actor.pp_left[0]),
		"phases":stages,"trace":seen_trace,"turned":turn,"travel":origin.distance_to(actor.position),"launch":launched,"application":apply_tick}

func dispose(b)->void:
	root.remove_child(b)
	b.free()

func wait_tick(b,key:String,application:int)->Dictionary:
	var before:int=b.enemy.hp
	var p0:int=b.player.hp
	var time:=-1
	var phases:={}
	var early:=false
	for i in 650:
		if b.frame_number<application+599 and b.enemy.hp<before:early=true
		advance(b)
		if b.enemy.hp<before:
			if time<0:time=b.frame_number
		for e in b._field_moves.flashes:
			if e.start==b.frame_number: phases[e.phase]=true
		if time>=0:break
	return {"loss":before-int(b.enemy.hp),"heal":int(b.player.hp)-p0,"frame":time,"early":early,"phases":phases}

func functional()->void:
	for k:String in CASES:
		var b=fixture(k)
		var actor=b.player
		var target=b.enemy
		actor.hp-=100
		var initial:int=actor.hp
		var result:=cast(b,k,"track")
		print(k," -> ",result)
		ck(result.pp==1,k+" one paid PP")
		var seed_move:=k=="leech_seed"
		ck((result.damage>0 and result.count==1) if not seed_move else result.damage==0,k+" one true hit or no initial seed damage")
		ck(result.phases.get("hit",0)==1,k+" true receipt draws hit once")
		if k in ["vine_whip","wood_hammer"]:
			ck(result.travel>350 and result.trace and result.turned,k+" follows moving target with real history")
			ck(not target.effects.has("束缚") and not target.effects.has("寄生种子"),k+" no invented binding")
		else:
			ck(result.travel<1 and result.launch,k+" no caster rush, actual projectile")
		if k=="giga_drain":
			ck(result.self==maxi(1,roundi(result.damage*.5)) and result.phases.has("drain"),"Giga returns half HP actually lost")
		if k=="wood_hammer":
			ck(-result.self==maxi(1,roundi(result.damage/3.0)) and result.phases.has("recoil"),"Wood real one-third loss")
		if seed_move or k in ["fire_spin","whirlpool"]:
			var key:="寄生种子" if seed_move else "束缚"
			ck(result.application>0 and b._field_moves.attached.has(target) and b._field_moves.attached[target][key].id==int(CASES[k][1]),k+" actual status, single visual owner")
			if result.application>0:
				var duration:int=target.effects[key]
				ck(duration==-1 if seed_move else duration+int(b.frame_number)-result.application in [2400,3000],k+" native status duration")
				ck(b.switch_trap_reason(1)==("" if seed_move else "bind"),k+" only binding prevents swap")
				var pos:Vector2=target.position
				for i in 10:advance(b,[],Vector2.DOWN)
				ck(target.position.distance_to(pos)>1,k+" target still walks")
				var pulse:=wait_tick(b,key,result.application)
				print(k," pulse -> ",pulse)
				ck(pulse.frame-result.application==600 and not pulse.early,k+" true 10-second period")
				ck(pulse.loss==maxi(1,floori(float(target.panel[0])/8.0)) and pulse.phases.has("tick"),k+" real max HP 1/8 pulse")
				if seed_move:ck(pulse.heal==mini(pulse.loss,100) and pulse.phases.has("drain"),"seed uses true life return receipt")
				else:ck(pulse.heal==0 and not pulse.phases.has("drain"),k+" bind never heals")
				S.clear(b,target,key,false)
				ck(not b._field_moves.attached.has(target) and not target.pulses.has(key),k+" real cleanse stops visual and timer")
		dispose(b)
		b=fixture(k)
		b.player.hp-=100
		var protected:=cast(b,k,"guard")
		ck(protected.pp==1 and protected.damage==0 and not protected.phases.has("hit") and not b._field_moves.attached.has(b.enemy) and protected.self==0,k+" Protect no true effect")
		dispose(b)
	# Actual misses and immunity.
	var grass=fixture("leech_seed",3)
	var outcome:=cast(grass,"leech_seed")
	ck(outcome.pp==1 and outcome.damage==0 and not grass.enemy.effects.has("寄生种子") and not outcome.phases.has("hit"),"Leech Seed Grass immunity")
	dispose(grass)
	var bulletproof=fixture("leech_seed",143)
	bulletproof.enemy.ability_id=171
	var planted:=cast(bulletproof,"leech_seed")
	ck(planted.pp==1 and bulletproof.enemy.effects.has("寄生种子") and planted.phases.has("hit"),"Leech Seed is not a Bulletproof-blocked bomb")
	dispose(bulletproof)
	for k in ["fire_spin","whirlpool"]:
		ck(not A.forced(125,R.get_move(k)),k+" primary binding does not receive Sheer Force power")
	var sub=fixture("leech_seed")
	sub.enemy.substitute_hp=100
	ck(not cast(sub,"leech_seed").phases.has("hit") and not sub.enemy.effects.has("寄生种子") and sub.enemy.substitute_hp==100,"Seed does not bypass substitute")
	dispose(sub)
	for k in ["fire_spin","whirlpool","leech_seed"]:
		var miss=fixture(k)
		for i in 500:
			miss.hit_rng.seed=i
			if miss.hit_rng.randi_range(1,100)>90:
				miss.hit_rng.seed=i
				break
		var mv:=cast(miss,k)
		ck(mv.damage==0 and not mv.phases.has("hit") and miss._field_moves.attached.is_empty(),k+" accuracy miss")
		dispose(miss)
	for k in ["vine_whip","wood_hammer"]:
		var dodge=fixture(k)
		var mv:=cast(dodge,k,"dodge")
		ck(mv.damage==0 and not mv.phases.has("hit"),k+" actual Shift dodge")
		dispose(dodge)
	for ability in [69,98]:
		var b=fixture("wood_hammer")
		b.player.ability_id=ability
		var mv:=cast(b,"wood_hammer")
		ck(mv.damage>0 and mv.self==0 and not mv.phases.has("recoil"),"native recoil immunity %d" % ability)
		dispose(b)
	for mode in ["full","big_root","locked","ooze"]:
		var b=fixture("giga_drain")
		if mode!="full":b.player.hp-=150
		if mode=="big_root":b.player.held_item="大根茎"
		if mode=="locked":S.apply(b,b.player,"回复封锁",b.enemy)
		if mode=="ooze":b.enemy.ability_id=64
		var mv:=cast(b,"giga_drain")
		var base:=maxi(1,roundi(mv.damage*.5))
		var expected:=maxi(1,floori(base*1.3)) if mode=="big_root" else (-base if mode=="ooze" else 0)
		ck(mv.damage>0 and mv.self==expected,"Giga "+mode+" HP actual "+str(mv))
		ck(mv.phases.has("drain")== (mode=="big_root") and mv.phases.has("ooze")== (mode=="ooze"),"Giga "+mode+" receipt truthful")
		dispose(b)
	# Seed follows current active beneficiary, not original seeder. Simulate party change.
	var relay=fixture("leech_seed")
	var r:=cast(relay,"leech_seed")
	var beneficiary=relay.player_party[1]
	relay._switch_party_member(0,1,relay.player.position)
	beneficiary.hp-=120
	ck(relay.enemy.effects.has("寄生种子"),"Seeder leaving does not clear planted target")
	var pulse:=wait_tick(relay,"寄生种子",r.application)
	print("seed replacement -> ",pulse)
	ck(pulse.frame-r.application==600 and pulse.heal>0 and pulse.heal==mini(pulse.loss,120),"Seed transfers actual life to replacement")
	dispose(relay)
	# Both sides cast the same move with matching speed/power. The clash cannot
	# install seed/bind, damage or heal until a real winning hit.
	for k in ["leech_seed","giga_drain","fire_spin","whirlpool"]:
		var d=fixture(k,int(CASES[k][0]))
		var m:=R.get_move(k)
		d.enemy.moves[0]=m
		d.enemy.pp_left[0]=m.pp
		d.enemy.pp_max[0]=m.pp
		d.player.position=Vector2(310,490)
		d.enemy.position=Vector2(1440,490)
		var hp0:int=d.enemy.hp
		var hp1:int=d.player.hp
		var held:=0
		var dedicated:=true
		for i in 300:
			advance(d,[0] if i==1 else [],Vector2.ZERO,false,[0] if i==1 else [])
			if not d.ranged_clashes.is_empty():
				var record:Dictionary=d.ranged_clashes[0]
				held+=1
				dedicated=dedicated and record.first.move.get("followup_field",false) and record.second.move.get("followup_field",false)
		ck(held>20 and dedicated and d.enemy.hp==hp0 and d.player.hp==hp1 and d._field_moves.attached.is_empty()
			and d.player.pp_left[0]==int(m.pp)-1 and d.enemy.pp_left[0]==int(m.pp)-1,k+" exact tied clash never applies status or HP")
		dispose(d)
	var reflected=fixture("leech_seed",143)
	reflected.enemy.ability_id=156
	# An actually reflected seed is still Grass-immune on Venusaur, and never
	# treats either the reflect or the failed planting as an HP hit.
	var refl:=cast(reflected,"leech_seed")
	ck(refl.pp==1 and reflected._field_moves.attached.is_empty() and not refl.phases.has("hit"),"Magic Bounce reflects seed without false hit")
	dispose(reflected)

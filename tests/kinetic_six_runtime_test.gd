extends SceneTree
const B=preload("res://scenes/playtest/battle.tscn")
const R=preload("res://scripts/playtest/roster.gd")
const C=preload("res://scripts/save/initial_catalog.gd")
const A=preload("res://scripts/playtest/advanced_abilities.gd")
const Sfx=preload("res://scripts/audio/move_sfx.gd")
const CASES={"wave_crash":[395,834,120,100,10,0,true],"shadow_sneak":[724,425,40,100,30,1,true],
	"fake_out":[7,252,40,100,10,3,true],"overheat":[157,315,130,90,5,0,false],
	"petal_dance":[3,80,120,100,10,0,true],"counter":[258,68,0,100,20,-5,true]}
var checks:=0
var failures:=0
func _initialize()->void:run.call_deferred()
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",label)
func battle(k:String):
	var b=B.instantiate()
	root.add_child(b);b.set_physics_process(false)
	var owner:int=CASES[k][0]
	var us:Array[int]=[owner,9];var foe:Array[int]=[260 if k=="shadow_sneak" else 143,9];var ab:Array[int]=[]
	b.setup_teams(us,foe,R.DEFAULT_NATURE,ab,ab,{},{},[{"species_id":owner,"uid":"kinetic-test","level":100,"moves":{"equipped":[k]}}])
	b.finish_entrance()
	b.player.position=Vector2(560,560);b.enemy.position=Vector2(1010,560)
	b.player.facing=Vector2.RIGHT;b.enemy.facing=Vector2.LEFT;b.player.ability_id=0;b.enemy.ability_id=0
	b.crit_rng.seed=311;b.condition_rng.seed=42
	for seed_value in 100:
		b.hit_rng.seed=seed_value
		if b.hit_rng.randi_range(1,100)<80:b.hit_rng.seed=seed_value;break
	return b
func tick(b,buttons:Array=[],enemy_buttons:Array=[],direction:=Vector2.ZERO,enemy_direction:=Vector2.ZERO,dodge:=false)->void:
	while b.impact_beat.step():pass
	b.advance(direction,false,buttons,enemy_direction,enemy_buttons,false,false,dodge)
func guard(b)->void:
	b._status_guards[b.enemy]={"start":0,"until":9999,"locked_until":9999,"hit":-10,"direction":Vector2.LEFT}
func equip(actor,k:String)->void:
	var m:Dictionary=R.get_move(k).duplicate()
	actor.moves[0]=m;actor.pp_left[0]=m.pp;actor.pp_max[0]=m.pp
func cast(b,k:String,ticks:int=125,mode:String="")->Dictionary:
	var source=b.player;var target=b.enemy
	var hp0:int=target.hp;var self0:int=source.hp;var pp0:int=source.pp_left[0]
	var at:Vector2=source.position
	var parts:Array[int]=[];var frames:Array[int]=[];var phases:Array[String]=[]
	var trace:=false;var shadow:=false;var hidden:=0;var flinch:=false;var confusion_tick:=-1
	var travelled:=0.0;var travel_at_hit:=-1.0;var acted:=false;var mid_retreat:=false;var new_hp:=-1
	var base_cd:=0
	for i in ticks:
		var hp:int=target.hp
		if mode=="swap" and parts.size()==1 and not acted:
			b._begin_swap(1,1);acted=true
		var dodge:=false
		if mode=="dodge" and not acted:
			if k=="fake_out" and source.pending_cast.get("vvs_hidden",false):dodge=true
			if k=="shadow_sneak" and not b._kinetic.shadows.is_empty():
				var s:Dictionary=b._kinetic.shadows[0]
				if s.stage==2 and Vector2(s.position).distance_to(target.position)<100:dodge=true
			if k=="overheat" and not b.projectiles.is_empty() and Vector2(b.projectiles[0].position).distance_to(target.position)<135:dodge=true
			if dodge:acted=true
		tick(b,[0] if i==0 else [],[],Vector2.ZERO,Vector2.DOWN if dodge or mode=="track" else Vector2.ZERO,dodge)
		trace=trace or source.pending_cast.get("signature_trace",PackedVector2Array()).size()>2
		shadow=shadow or not b._kinetic.shadows.is_empty()
		if not source.visual.visible:hidden+=1
		flinch=flinch or target.effects.has("畏缩")
		if confusion_tick<0 and source.effects.has("混乱"):confusion_tick=b.frame_number
		for e in b._kinetic.flashes:
			if e.start==b.frame_number:phases.append(e.phase)
		if hp>target.hp:
			parts.append(hp-int(target.hp));frames.append(b.frame_number)
			if travel_at_hit<0:travel_at_hit=source.position.distance_to(at)
			if k=="petal_dance" and b._outrage_runs.has(source):mid_retreat=mid_retreat or target.hit_retreat_pending or target.hit_retreat_left>0
		if source.cooldown_totals[0]>0:base_cd=int(source.cooldown_totals[0])
		travelled=maxf(travelled,source.position.distance_to(at))
		if b.enemy!=target and new_hp<0:new_hp=b.enemy.hp
	return {"parts":parts,"frames":frames,"damage":hp0-int(target.hp),"self":self0-int(source.hp),"pp":pp0-int(source.pp_left[0]),
		"phases":phases,"trace":trace,"shadow":shadow,"hidden":hidden,"flinch":flinch,"confusion":confusion_tick,
		"travel":travelled,"travel_at_hit":travel_at_hit,"stage":int(source.stages.special_attack),"mid_retreat":mid_retreat,"cooldown":base_cd,
		"replacement_hurt":new_hp>=0 and b.enemy.hp!=new_hp}
func inbound(b,amount:int,key:String)->int:
	# Real hit resolver with exact deterministic incoming attack power. No direct HP assignment.
	var m:Dictionary=R.get_move(key).duplicate()
	m["fixed_damage"]=amount;m["interrupt"]=false
	var hp:int=b.player.hp
	var h={"source":b.enemy,"target":b.player,"move":m,"cast":{},"toward_impact":Vector2.RIGHT}
	b._apply_hit(h,false,b.enemy.hp)
	return hp-int(b.player.hp)
func idle(b,n:int)->void:
	for i in n:tick(b)
func run()->void:
	for k:String in CASES:
		var row:Array=CASES[k];var m:=R.get_move(k)
		ck(C.validate_loadout(row[0],[k]).ok,k+" legal")
		ck(m.get("kinetic_six",false) and not m.get("placeholder_fx",false),k+" dedicated")
		ck([int(m.official_move_id),int(m.power),int(m.accuracy),int(m.pp),int(m.get("priority",0)),A.contact(0,m)]==row.slice(1),k+" values")
		ck(Sfx.stream_for(m).resource_path.contains("move_cc0"),k+" licensed existing audio")
		if k=="counter":continue
		var b=battle(k)
		var result:=cast(b,k,1900 if k=="petal_dance" else 150,"" if k in ["petal_dance","shadow_sneak","overheat","fake_out"] else "track")
		print(k," -> ",result)
		ck(result.pp==1 and result.damage>0,k+" one use and true damage")
		if k=="wave_crash":
			ck(result.parts.size()==1 and result.trace and result.travel>330,k+" actual soft lock")
			ck(result.self==maxi(1,roundi(result.damage/3.0)) and result.phases.has("recoil"),k+" one third actual recoil")
		if k=="shadow_sneak":ck(result.travel_at_hit<0.1 and result.shadow and result.parts.size()==1,k+" same stationary caster, real shadow head")
		if k=="fake_out":ck(result.hidden>=3 and result.flinch and result.parts.size()==1 and result.travel>300,k+" visible blink true flinch")
		if k=="overheat":ck(result.stage==-2 and result.parts.size()==1 and result.phases.has("debuff"),k+" true lowered special attack")
		if k=="petal_dance":
			ck(result.parts.size() in [2,3] and result.confusion>=result.frames[-1] and result.phases.has("final") and not result.mid_retreat,k+" true rounds and confusion only at completion")
			for i in range(1,result.frames.size()):ck(result.frames[i]-result.frames[i-1]>=result.cooldown,"full native cooldown between independent rounds")
		b.free()
		b=battle(k);guard(b);result=cast(b,k,90)
		ck(result.damage==0 and result.pp==1 and result.self==0 and result.stage==0 and result.confusion<0,k+" Protect no false effect")
		b.free()
	# Full auxiliary mechanics.
	var b=battle("wave_crash");b.player.ability_id=69
	var res:=cast(b,"wave_crash")
	ck(res.damage>0 and res.self==0 and not res.phases.has("recoil"),"Rock Head stops real recoil")
	b.free()
	b=battle("overheat");b.player.ability_id=126
	res=cast(b,"overheat");ck(res.damage>0 and res.stage==2 and not res.phases.has("debuff"),"Contrary reverses self drop")
	b.free()
	b=battle("overheat");b.enemy.substitute_hp=250
	res=cast(b,"overheat");ck(res.damage==0 and res.stage==-2 and b.enemy.substitute_hp<250,"Overheat hitting substitute triggers actual drop")
	b.free()
	b=battle("overheat");b.player.stages.accuracy=-6;b.enemy.stages.evasion=6;b.player.moves[0]=b.player.moves[0].duplicate();b.player.moves[0].accuracy=1
	res=cast(b,"overheat");ck(res.damage==0 and res.stage==0,"Overheat accuracy miss no penalty")
	b.free()
	b=battle("fake_out");idle(b,120);res=cast(b,"fake_out")
	ck(res.damage>0 and not b._slot_item_usable(b.player,0),"entry action is not a timer; second Fake Out disabled")
	b.free()
	for ability in [39,19]:
		b=battle("fake_out")
		b.enemy.ability_id=ability; equip(b.enemy,"overheat")
		tick(b,[0],[0])
		var hp:int=b.enemy.hp
		for i in 18:
			tick(b)
			if b.enemy.hp<hp:break
		ck(b.enemy.hp<hp and not b.enemy.effects.has("畏缩") and b.enemy.action_slot>=0,"flinch immunity preserves active windup ability "+str(ability))
		b.free()
	b=battle("fake_out");b.enemy.held_item="covertcloak";equip(b.enemy,"overheat")
	tick(b,[0],[0]);var p0:int=b.enemy.hp
	for i in 18:
		tick(b)
		if b.enemy.hp<p0:break
	ck(b.enemy.hp<p0 and not b.enemy.effects.has("畏缩") and b.enemy.action_slot>=0,"Covert Cloak does not let fake-out interrupt protected windup")
	b.free()
	b=battle("fake_out");equip(b.player,"tackle")
	tick(b,[0]);idle(b,70);equip(b.player,"fake_out");b.player.cooldowns[0]=0
	ck(not b._slot_item_usable(b.player,0),"prior effective action consumes first entry")
	b._begin_swap(0,1);ck(not b._kinetic.entry_spent.has(b.player),"entry eligibility clears on recall")
	b.free()
	b=battle("petal_dance");b.player.ability_id=20
	res=cast(b,"petal_dance",1950)
	ck(res.parts.size() in [2,3] and res.confusion<0 and not res.phases.has("confusion"),"Own Tempo prevents real confusion")
	b.free()
	b=battle("petal_dance");res=cast(b,"petal_dance",1400,"swap")
	ck(res.parts.size()==1 and not res.replacement_hurt and res.confusion<0 and res.pp==1,"interrupted dance never tracks replacement or invents confusion")
	b.free()
	# Independent two-round duration and actual dodge / clash gates.
	b=battle("petal_dance")
	for seed_value in 100:
		b.condition_rng.seed=seed_value
		if b.condition_rng.randi_range(2,3)==2:b.condition_rng.seed=seed_value;break
	res=cast(b,"petal_dance",1400)
	ck(res.parts.size()==2 and res.frames[1]-res.frames[0]>=res.cooldown and res.confusion==res.frames[-1],"two-round dance, native cooldown, real completion")
	b.free()
	b=battle("fake_out");res=cast(b,"fake_out",125,"dodge")
	ck(res.damage==0 and res.pp==1 and not res.flinch,"real Shift avoids blink contact")
	b.free()
	b=battle("overheat");res=cast(b,"overheat",125,"dodge")
	ck(res.damage==0 and res.pp==1 and res.stage==0,"real Shift avoids overheat penalty")
	b.free()
	b=battle("shadow_sneak")
	# It remains a grounded shadow at the recorded launch height, not a supernaturally
	# unavoidable target lock. Simulate a target held high by a flight fixture.
	b.enemy.height=100
	res=cast(b,"shadow_sneak",130)
	ck(res.damage==0 and res.shadow,"shadow passes harmlessly below aerial target")
	b.free()
	b=battle("shadow_sneak")
	b.enemy.changed_type="normal"
	res=cast(b,"shadow_sneak")
	ck(res.damage==0 and res.pp==1 and not res.phases.has("hit"),"normal type immune to shadow")
	b.free()
	b=battle("overheat");equip(b.enemy,"overheat")
	var hold:=0
	var before_hp:int=b.enemy.hp
	for t in 260:
		tick(b,[0] if t==0 else [],[0] if t==0 else [])
		if not b.ranged_clashes.is_empty():
			hold+=1
			if hold==1:ck(b.enemy.hp==before_hp and b.player.stages.special_attack==0,"no early damage or stat drop during clash")
	ck(hold==b.RANGED_CLASH_FRAMES,"overheat native projectile clash 150 ticks")
	b.free()
	# Counter's latest single hit budget, actual direct HP, one-time use and immunity.
	b=battle("counter")
	ck(not b._slot_item_usable(b.player,0) and not b._start_move(b.player,b.enemy,Vector2.ZERO,0) and b.player.pp_left[0]==20,"no receipt disables Counter before spending")
	ck(inbound(b,31,"tackle")==31 and b._kinetic.receipts[b.player].amount==31,"first physical direct 31")
	ck(inbound(b,17,"water_gun")==17 and b._kinetic.receipts[b.player].amount==17,"new special direct overwrites with 17, not 48")
	b.player.substitute_hp=100
	ck(inbound(b,60,"tackle")==0 and b._kinetic.receipts[b.player].amount==17,"substitute-only damage leaves true receipt")
	b.player.substitute_hp=0
	b._apply_weather_pulse("sand")
	ck(b._kinetic.receipts[b.player].amount==17,"weather damage cannot become Counter receipt")
	idle(b,100);b.enemy.held_item="weaknesspolicy"
	ck(b._slot_item_usable(b.player,0),"genuine receipt opens move")
	var old_frame:int=b.frame_number;b.frame_number+=12000
	ck(b._slot_item_usable(b.player,0),"no arbitrary expiry on last direct attack")
	b.frame_number=old_frame
	res=cast(b,"counter",150)
	print("COUNTER 31 then 17 -> ",res)
	ck(res.damage==34 and res.pp==1 and res.parts.size()==1 and res.trace,"Counter deals exactly 34 independent of stats/type")
	ck(b.enemy.held_item=="weaknesspolicy" and b.enemy.stages.attack==0,"Counter cannot activate weakness policy")
	ck(not b._kinetic.receipts.has(b.player) and not b._slot_item_usable(b.player,0),"one-shot record consumed")
	b.free()
	b=battle("counter");inbound(b,17,"tackle");idle(b,90);b.enemy.changed_type="ghost"
	res=cast(b,"counter",150);ck(res.damage==0 and res.pp==1 and not b._kinetic.receipts.has(b.player),"ghost immune, paid attempt consumed")
	b.free()
	b=battle("counter");inbound(b,17,"tackle");idle(b,90);guard(b)
	res=cast(b,"counter",150);ck(res.damage==0 and res.pp==1 and not b._kinetic.receipts.has(b.player),"guard blocks Counter; no damage")
	b.free()
	b=battle("counter");inbound(b,17,"tackle");b._begin_swap(1,1)
	ck(not b._kinetic.receipts.has(b.player),"enemy recall invalidates old receipt")
	b.free()
	b=battle("counter");inbound(b,17,"tackle");b._begin_swap(0,1)
	ck(not b._kinetic.receipts.has(b.player),"caster recall invalidates old receipt")
	b.free()
	print("KINETIC SIX: ",checks," checks; ",failures," failures")
	quit(1 if failures else 0)

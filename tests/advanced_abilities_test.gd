extends SceneTree
const Scene = preload("res://scenes/playtest/battle.tscn")
const R = preload("res://scripts/playtest/roster.gd")
const A = preload("res://scripts/playtest/ability_registry.gd")
const Rules = preload("res://scripts/playtest/advanced_abilities.gd")
const Status = preload("res://scripts/playtest/battle_status.gd")
var errors := []
var b
var f
var t

func _initialize():
	run.call_deferred()

func check(ok,label):
	if not ok: errors.append(label)

func setup(ours:=252,theirs:=152,own:=0,other:=0):
	if b: b.queue_free()
	b = Scene.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var team: Array[int] = [ours,179]
	var foe: Array[int] = [theirs,255]
	var one: Array[int] = [own]
	var two: Array[int] = [other]
	b.setup_teams(team,foe,R.DEFAULT_NATURE,one,two)
	b.finish_entrance()
	f = b.player
	t = b.enemy
	b.hit_rng.seed = 51
	b.condition_rng.seed = 52

func run():
	var available := {}
	for species in R.all():
		for id in A.slots_for(species).values(): available[id] = true
	check(Rules.DETAILS.size()==47,"count")
	for id in Rules.DETAILS:
		check(available.has(id) and A.detail_for(id) == Rules.DETAILS[id],"registered %d" % id)
	setup()
	check(stages(),"stages")
	check(power(),"power")
	check(guard(),"guard")
	check(special(),"special")
	check(entries(),"entries")
	check(field_checks(),"field checks")
	b.queue_free()
	await create_timer(0.5).timeout
	for item in errors: push_error(item)
	if errors.is_empty(): print("46 ability checks and entry interactions passed.")
	quit(0 if errors.is_empty() else 1)

func reset(own:=0,other:=0):
	for member in [f,t]:
		for key in member.effects.keys(): Status.clear(b,member,key,false)
		member.changed_type = ""
		member.hp = member.panel[0]
		member.stamina = member.max_stamina
		member.substitute_hp = 0
		member.gas_suppressed = false
		for stat in member.stages: member.stages[stat]=0
	f.ability_id=own
	t.ability_id=other
	b.weather.clear()
	b._screens[1].clear()

func move(name:="拍击",kind:="normal"):
	return {"name":name,"type":kind,"category":"physical","kind":"melee","accuracy":0,"power":50,"interrupt":false}

func hit(m):
	var event={"source":f,"target":t,"move":m,"cast":{},"critical_result":_no_crit()}
	var before=t.hp
	if b._apply_hit(event,false,f.hp): b._queue_hit_stages(event)
	b._apply_frame_effects()
	return before-t.hp

func stages():
	for id in [0,12,39,20,113,29,52,126,128,155,172]:
		reset(22,id)
		b._on_ability_entry(f,t)
		b._apply_frame_effects()
		var expected = 0 if id in [12,39,20,113,29,52] else (1 if id in [126,128] else -1)
		check(t.stages.attack == expected,"intimidate %d" % id)
		if id == 155: check(t.stages.speed==1,"rattled")
		if id == 172: check(t.stages.special_attack==2,"competitive")
	for id in [35,51,145,29]:
		reset(0,id)
		var stat="accuracy" if id in [35,51] else "defense"
		var changes={}
		changes[stat]=-1
		b._apply_attack_stage_changes(t,changes,true)
		check(t.stages[stat]==0,"guard %d" % id)
		b._apply_attack_stage_changes(t,changes,false)
		check(t.stages[stat]==-1,"self drop %d" % id)
		if id in [35,51]:
			f.stages.evasion=4
			check(Rules.inaccurate_stage(t,f,0)==-1,"ignore evasion")
	reset(126,0)
	b._apply_attack_stage_changes(f,{"special_attack":-2})
	check(f.stages.special_attack==2,"contrary")
	reset()
	var base=hit(move())
	reset(109)
	t.stages.defense=6
	check(hit(move())==base,"unaware defense")
	reset(0,109)
	f.stages.attack=6
	check(hit(move())==base,"unaware attack")
	reset(113)
	t.changed_type="ghost"
	check(hit(move())>0,"scrappy")
	return true

func power():
	for id in [37,55]:
		reset(id)
		check(f.effective_attack("attack")==floori(f.panel[1]*(2.0 if id==37 else 1.5)),"physical stat %d" % id)
	reset()
	var regular=hit(move())
	for id in [89,120,125,181,292,101]:
		reset(id)
		var name={89:"音速拳",120:"舍身冲撞",125:"火花",181:"拍击",292:"叶刃",101:"拍击"}[id]
		check(hit(move(name))>regular,"power %d" % id)
		reset(id)
		var m=move("普通招式")
		check(Rules.power(id,m,61)==1.0,"not eligible %d" % id)
	for id in [91,110,252]:
		var kind={91:"grass",110:"water",252:"steel"}[id]
		reset()
		var baseline=hit(move("测试",kind))
		reset(id)
		check(hit(move("测试",kind))>baseline,"effect %d" % id)
	for id in [19,125]:
		reset(125 if id==125 else 0,19 if id==19 else 0)
		var m=move("火花")
		m.ailment="灼伤"
		m.target_stages={"defense":-1}
		hit(m)
		check(t.major=="" and t.stages.defense==0,"blocked secondary %d" % id)
	check(b._projectile_count({"hit_weights":{2:100,5:0}},92)==5,"skill link")
	return true

func guard():
	reset(0,87)
	t.hp=10
	check(hit(move("水枪","water")) == -floori(t.panel[0]/4.0) and t.hp==10+floori(t.panel[0]/4.0),"dry water")
	var hp=t.hp
	b._weather_abilities("sun")
	check(hp-t.hp==floori(t.panel[0]/8.0),"dry sun")
	b._weather_abilities("rain")
	check(t.hp==hp,"dry rain")
	reset()
	var flame=hit(move("火花","fire"))
	reset(0,87)
	check(hit(move("火花","fire"))>flame,"dry fire")
	for id in [43,78,171]:
		reset(0,id)
		var m=move({43:"虫鸣",78:"电击",171:"暗影球"}[id],"electric" if id==78 else "normal")
		check(hit(m)==0 and t.stamina==t.max_stamina,"immune %d" % id)
		if id==78: check(t.stages.speed==1,"motor drive")
		check(hit(move("水枪","water"))>0,"not immune %d" % id)
	reset(0,102)
	b.weather.start("sun",0)
	check(not Status.apply(b,t,"中毒",f),"leaf guard")
	f.ability_id=104
	check(Status.apply(b,t,"中毒",f),"breaker vs leaf guard")
	reset(0,6)
	check(b._damp_blocks(f,t,move("大爆炸")),"damp")
	for id in [0,203,6,98]:
		reset(id,106)
		t.hp=1
		var e={"source":f,"target":t,"move":move(),"critical_result":_no_crit()}
		b._apply_hit(e,false,f.hp)
		check(e.has("indirect") == (id==0),"aftermath %d" % id)
	reset(0,64)
	var drain=move()
	drain.drain_fraction=0.5
	var e={"source":f,"target":t,"move":drain,"critical_result":_no_crit()}
	b._apply_hit(e,false,f.hp)
	check(e.has("indirect") and not e.has("drained_hp"),"ooze")
	reset(156,156)
	var debuff=move("撒娇")
	debuff.category="status"
	debuff.target_stages={"attack":-2}
	hit(debuff)
	check(f.stages.attack==-2 and t.stages.attack==0,"reflect only once")
	reset()
	var base=hit(move())
	reset()
	var status_hits: Array[Dictionary] = []
	b._release_status(t,f,{"name":"反射壁"},status_hits)
	check(hit(move())==floori(base/2.0),"wall")
	b._release_status(t,f,{"name":"替身"},status_hits)
	var shield = t.substitute_hp
	check(shield>0 and hit(move())==0 and t.substitute_hp<shield,"substitute")
	f.ability_id=151
	check(hit(move())==base,"infiltrate")
	return true

func special():
	for id in [10,26,171,43,5,136,156]:
		check(Rules.defender(104,id)==0,"breaker %d" % id)
	reset(104,26)
	check(hit(move("地震","ground"))>0,"breaker levitate")
	reset(99)
	var m=move()
	m.accuracy=1
	m.kind="projectile"
	check(hit(m)>0,"no guard")
	check(not b._apply_hit({"source":f,"target":t,"move":m,"critical_result":_no_crit()},false,f.hp,true),"dodge survives")
	reset(0,147)
	m.category="status"
	m.accuracy=100
	var count=0
	for i in 300:
		if b._passes_accuracy({"source":f,"target":t,"move":m}): count+=1
	check(count>110 and count<190,"wonder skin")
	for id in [168,236]:
		reset(id)
		var hits: Array[Dictionary]=[]
		var probe=R.get_move("pound").duplicate()
		for kind in ["fire","water"]:
			f.action_slot=0
			probe.type=kind
			b._release(f,t,probe,false,hits)
		check(f.battle_types==["fire"] and f.species.types==["grass"],"once %d" % id)
		b._switch_party_member(0,1,f.position)
		b._switch_party_member(0,0,f.position)
		check(f.battle_types==["grass"],"reset %d" % id)
	var original=move("魅惑之声")
	check(Rules.converted(182,original).type=="fairy" and Rules.converted(204,original).type=="water" and original.type=="normal","conversion")
	return true

func entries():
	setup(109,183,256,37)
	check(f.ability_id==256 and t.ability_id==0 and t.native_ability==37,"gas entry")
	b._switch_party_member(0,1,f.position)
	check(t.ability_id==37 and t.effective_attack("attack")==t.panel[1]*2,"gas restored")
	setup(137,183,36,37)
	check(f.ability_id==37,"trace")
	b._switch_party_member(0,1,f.position)
	check(f.ability_id==36,"trace restore")
	setup(132,183,150,37)
	check(f.species.id==183 and f.ability_id==37 and f.pp_left[0]<=5,"imposter")
	var hp=f.hp
	b._switch_party_member(0,1,f.position)
	check(f.species.id==132 and f.ability_id==150 and f.moves[0].name=="变身" and f.hp==hp,"imposter restored")
	return true

func field_checks():
	const Layout = preload("res://scenes/playtest/arena_art.gd")
	setup(65802,252)
	check(f.moves[3].has('pulse_frames'),'pulse move fixture')
	b.enemy_party[1].hp=0
	t.hp=1
	b.advance(Vector2.ZERO,false,[3])
	for i in 70:
		if not b.result.is_empty(): break
		b.advance(Vector2.ZERO,false,[])
	check(not b.result.is_empty() and b.projectiles.size()==1,"pulse KO "+str(f.moves[3].name))
	var wanted=["吐丝","热风","暴风"]
	for species in R.all():
		for slot in species.moves.size():
			var m=R.get_move(species.moves[slot])
			if m.name not in wanted: continue
			wanted.erase(m.name)
			setup(R.playtest_id(species),256)
			f.position=Layout.FLOOR.position
			t.position=Layout.FLOOR.end
			var hp=t.hp
			b.advance(Vector2.ZERO,false,[slot])
			for i in 140: b.advance(Vector2.ZERO,false,[])
			check(t.stages.speed<0 if m.name=="吐丝" else t.hp<hp,"range "+m.name)
	check(wanted.is_empty(),"all range fixtures present")
	for kick in [true,false]:
		var attacker := 256 if kick else 447
		for dodge in [false,true]:
			setup(attacker,254 if kick else 258)
			f.position=Layout.FLOOR.position if kick else Vector2(300,410)
			t.position=Layout.FLOOR.end if kick else Vector2(1340,410)
			var before=t.hp
			var move_slot := 0
			for index in f.moves.size():
				if f.moves[index].name == ("火焰踢" if kick else "金属爪"):
					move_slot = index
					break
			b.advance(Vector2.ZERO,false,[move_slot])
			for i in 140:
				if f.action_slot < 0: break
				b.advance(Vector2.ZERO,false,[],Vector2.UP,[],false,false,dodge and b.frame_number+1==f.lock_dash_strike_frame-4)
			var impact = "blaze_kick_impact" if kick else "metal_claw_impact"
			check((t.hp<before)==(not dodge) and b.bursts.any(func(event): return event.kind==impact)==(not dodge),"contact "+impact+str(dodge))
	setup(109,497,256,126)
	check(t.ability_id==0,"suppressed Contrary")
	b._begin_swap(0,1)
	for i in 120: b.advance(Vector2.ZERO,false,[])
	check(t.ability_id==126,"normal gas switch")
	b._apply_attack_stage_changes(t,{"special_attack":-2})
	check(t.stages.special_attack==2,"restored Contrary")
	return true


func _no_crit() -> Dictionary:
	return {"eligible": true, "critical": false, "crit_rank": 0, "crit_multiplier": 1.0,
		"crit_blocked": false, "rolled": false, "roll": 0}

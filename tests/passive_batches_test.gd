extends SceneTree
const Battle = preload("res://scenes/playtest/battle.tscn")
const A = preload("res://scripts/playtest/ability_registry.gd")
const S = preload("res://scripts/playtest/battle_status.gd")
var b
var f
var t
var errors := []

func _initialize():
	run.call_deferred()

func check(ok,reason):
	if not ok: errors.append(reason)

func run():
	b = Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var us: Array[int] = [252,179]
	var them: Array[int] = [152,255]
	b.setup_teams(us,them)
	b.finish_entrance()
	b.condition_rng.seed = 123
	f = b.player
	t = b.enemy
	for id in [1,5,10,11,18,26,28,30,31,32,44,47,61,69,93,98,111,114,115,116,130,136,143,144,157]:
		check(A.id_from_label(A.label_for(id)) == id and not A.detail_for(id).contains("未接入"),"registry %d" % id)
	check(recovery(),"recovery section")
	check(reactions(),"reaction section")
	check(absorb(),"absorption section")
	check(defenses(),"defense section")
	b.queue_free()
	check(ranged_checks(),"range section")
	await create_timer(0.5).timeout
	for message in errors: push_error(message)
	if errors.is_empty(): print("All four ability batches passed.")
	quit(0 if errors.is_empty() else 1)

func move(kind := "normal",power := 40):
	return {"name":"拍击","type":kind,"category":"physical","kind":"melee","power":power,"accuracy":0,"interrupt":false}

func reset():
	for who in [f,t]:
		for k in who.effects.keys(): S.clear(b,who,k,false)
		for key in who.stages: who.stages[key] = 0
		who.hp = who.panel[0]
		who.ability_id = 0
		who.stamina = who.max_stamina
		who.flinch_guard = 0
		who.flash_fire_active = false
	b.weather.clear()

func recovery():
	reset()
	for pair in [[44,"rain"],[115,"snow"]]:
		f.ability_id = pair[0]
		f.hp = 10
		b.weather.start(pair[1],0)
		b.frame_number = 598
		b.advance(Vector2.ZERO,false,[])
		check(f.hp == 10,"early heal")
		b.advance(Vector2.ZERO,false,[])
		var gain := floori(f.panel[0]/16.0)
		check(f.hp == 10+gain,"weather heal")
		t.ability_id = 13
		b.frame_number = 1199
		b.advance(Vector2.ZERO,false,[])
		check(f.hp == 10+gain,"suppressed")
		t.ability_id = 0
		b.frame_number = 2999
		b.advance(Vector2.ZERO,false,[])
		check(f.hp == 10+2*gain and b.weather.kind == "","last tick")
		reset()
	f.ability_id = 93
	S.apply(b,f,"中毒",t)
	b._weather_abilities("sun")
	check(f.major == "中毒","dry")
	b._weather_abilities("rain")
	check(f.major == "","hydration")
	f.ability_id = 61
	S.apply(b,f,"中毒",t)
	for i in 599: b._tick_conditions()
	check(f.major == "中毒","shed interval")
	for i in 30:
		f.condition_frames = 599
		b._tick_conditions()
		if f.major == "": break
	check(f.major == "","shed")
	for id in [30,144]:
		reset()
		f.ability_id = id
		f.hp = 10
		S.apply(b,f,"灼伤",t)
		b._switch_party_member(0,1,f.position)
		check(f.major == "" if id == 30 else f.hp == 10+floori(f.panel[0]/3.0),"switch %d" % id)
		b._switch_party_member(0,0,f.position)
	return true

func reactions():
	reset()
	for key in ["中毒","剧毒","麻痹","灼伤"]:
		f.ability_id = 28
		t.ability_id = 28
		S.apply(b,f,key,t)
		check(f.major == key and t.major == key,"reflect "+key)
		reset()
	t.ability_id = 17
	f.ability_id = 28
	S.apply(b,f,"中毒",t)
	check(t.major == "","reflect immunity")
	reset()
	f.ability_id = 32
	var m = move()
	m.official_secondary = {"meta_ailment_id":4,"ailment_chance":50,"flinch_chance":50}
	m.target_stages = {"defense":-1}
	m.stage_chance = 50
	check(A.secondary_chance(32,m,30) == 60,"grace chance")
	S.queue_hit(b,f,t,m,{})
	b._queue_hit_stages({"source":f,"target":t,"move":m})
	b._apply_frame_effects()
	check(t.major == "灼伤" and t.effects.has("畏缩") and t.stages.defense == -1,"grace")
	reset()
	f.ability_id = 143
	m = move()
	m.contact = false
	for i in 60: S.queue_hit(b,f,t,m,{})
	check(b._pending_markers.is_empty(),"poison touch noncontact")
	m.contact = true
	for i in 60: S.queue_hit(b,f,t,m,{})
	b._apply_frame_effects()
	check(t.major == "中毒","poison touch")
	reset()
	f.ability_id = 1
	var cast := {}
	for i in 100: S.queue_hit(b,f,t,m,cast)
	check(b._pending_markers.size() <= 1,"stench per cast")
	for i in 100: S.queue_hit(b,f,t,m,{})
	b._apply_frame_effects()
	check(t.effects.has("畏缩"),"stench")
	reset()
	t.ability_id = 130
	f.last_move = "其他招式"
	for i in 60: S.queue_hit(b,f,t,m,{})
	b._apply_frame_effects()
	check(f.effects.get("定身法") == 900 and S.blocked(f,m) == "定身法","disable actual move")
	return true

func absorb():
	for id in [10,11,18,26,31,114,157]:
		reset()
		t.ability_id = id
		t.hp = 10
		var m = move(A.IMMUNE_TYPES[id])
		m.interrupt = true
		m.ailment = "混乱"
		var cast := {}
		t.action_slot = 0
		for i in 3:
			check(not b._apply_hit({"source":f,"target":t,"move":m,"cast":cast,"critical_result":_no_crit()},false,f.hp),"immune")
		b._apply_frame_effects()
		check(t.action_slot == 0 and t.stamina == t.max_stamina and t.effects.is_empty(),"no side effects")
		t.action_slot = -1
		check(t.hp == 10+(floori(t.panel[0]/4.0) if id in [10,11] else 0),"absorb heal")
		check(t.stages.special_attack == (1 if id in [31,114] else 0),"special")
		check(t.stages.attack == (1 if id == 157 else 0),"attack")
		check(t.flash_fire_active == (id == 18),"fire")
		if id == 18:
			var hp = f.hp
			b._apply_hit({"source":t,"target":f,"move":move("fire"),"critical_result":_no_crit()},false,t.hp)
			var boosted = hp-f.hp
			b._switch_party_member(1,1,t.position)
			b._switch_party_member(1,0,t.position)
			hp = f.hp
			b._apply_hit({"source":t,"target":f,"move":move("fire"),"critical_result":_no_crit()},false,t.hp)
			check(not t.flash_fire_active and boosted > hp-f.hp,"fire expires")
	reset()
	t.ability_id = 11
	t.hp = 1
	S.apply(b,t,"回复封锁",f)
	b._apply_hit({"source":f,"target":t,"move":move("water"),"critical_result":_no_crit()},false,f.hp)
	check(t.hp == 1,"heal block still immune")
	return true

func damage(id,kind):
	reset()
	t.ability_id = id
	b._apply_hit({"source":f,"target":t,"move":move(kind),"critical_result":_no_crit()},false,f.hp)
	return t.panel[0]-t.hp

func defenses():
	var normal = damage(0,"normal")
	for id in [111,116]:
		check(damage(id,"fire") < damage(0,"fire") and damage(id,"normal") == normal,"filter")
	for kind in ["ice","fire"]:
		check(damage(47,kind) < damage(0,kind),"fat")
	check(damage(136,"normal") == floori(normal/2.0),"scale")
	var before = t.hp
	b._apply_hit({"source":f,"target":t,"move":move(),"critical_result":_no_crit()},false,f.hp)
	check(before-t.hp == normal,"scale second")
	reset()
	t.ability_id = 5
	var hit = {"source":f,"target":t,"move":move("normal",9000),"critical_result":_no_crit()}
	b._apply_hit(hit,false,f.hp)
	check(t.hp == 1,"sturdy")
	b._apply_hit(hit,false,f.hp)
	check(t.hp == 0,"sturdy second")
	for id in [0,69,98]:
		reset()
		f.ability_id = id
		hit = {"source":f,"target":t,"move":move(),"critical_result":_no_crit()}
		hit.move.recoil_fraction = 0.33
		b._apply_hit(hit,false,f.hp)
		check(hit.has("recoil_hp") == (id == 0),"recoil")
		hit.move.struggle = true
		b._apply_hit(hit,false,f.hp)
		check(hit.has("recoil_hp"),"struggle")
	S.apply(b,f,"剧毒",t)
	S.pulse(b,f,t,"剧毒")
	check(f.hp == f.panel[0] and f.toxic == 2,"magic guard")
	return true

# Test real loadouts and paths with reproducible accuracy rolls, including the immune variant.
func ranged_checks():
	const Arena = preload("res://scenes/playtest/arena_art.gd")
	for attacker in [497,2,3]:
		for immune in [false,true]:
			var fight = Battle.instantiate()
			root.add_child(fight)
			fight.set_physics_process(false)
			fight.setup(attacker,183 if immune else (4 if attacker == 497 else 252))
			fight.finish_entrance()
			fight.hit_rng.seed = 51
			if immune: fight.enemy.ability_id = 157
			fight.player.position = Arena.FLOOR.position + Vector2(30,30)
			fight.enemy.position = Arena.FLOOR.end - Vector2(30,30)
			var slot = 3 if attacker == 497 else fight.player.species.moves.find("power_whip")
			var hp = fight.enemy.hp
			fight.advance(Vector2.ZERO,false,[slot])
			for frame in 105:
				fight.advance(Vector2.ZERO,false,[])
				if fight.enemy.hp < hp or fight.enemy.stages.attack > 0: break
			if immune:
				check(fight.enemy.hp == hp and fight.enemy.stages.attack == 1,"real sap sipper %d" % attacker)
			else:
				check(fight.enemy.hp < hp,"diagonal hit %d" % attacker)
				if attacker != 497:
					for kind in ["power_whip_impact","power_whip_retract"]:
						check(fight.bursts.any(func(event): return event.kind == kind),kind)
			fight.queue_free()
	return true


func _no_crit() -> Dictionary:
	return {"eligible": true, "critical": false, "crit_rank": 0, "crit_multiplier": 1.0,
		"crit_blocked": false, "rolled": false, "roll": 0}

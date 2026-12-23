extends SceneTree
const R = preload("res://scripts/playtest/roster.gd")
const A = preload("res://scripts/playtest/ability_registry.gd")
const C = preload("res://scripts/playtest/conditional_abilities.gd")
const Battle = preload("res://scenes/playtest/battle.tscn")
var failed: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		failed.append(label)


func _run() -> void:
	var b = Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var ours: Array[int] = [252, 179, 180]
	var foes: Array[int] = [255, 258]
	b.setup_teams(ours, foes)
	b.condition_rng.seed = 932
	check(_rules(b), "rule checks incomplete")
	check(_conditions(b), "battle checks incomplete")
	check(_damage_tests(b), "damage checks incomplete")
	b.queue_free()
	await create_timer(0.6).timeout
	for reason in failed:
		push_error(reason)
	if failed.is_empty():
		print("All 29 conditional ability checks passed.")
	quit(0 if failed.is_empty() else 1)


func _rules(b) -> bool:
	var all_ids := A.LOW_HP_BOOSTS.keys() + A.WEATHER_SPEED.keys() + C.DETAILS.keys()
	var available := {}
	for s in R.all():
		for id in A.slots_for(s).values():
			available[id] = true
	# Slush Rush is reserved in the registry but has no holder in this roster.
	all_ids.erase(202)
	check(all_ids.size() == 29, "ability count")
	for id in all_ids:
		check(available.has(id) and not A.detail_for(id).contains("未接入"), "missing ability %d" % id)
	for id in A.LOW_HP_BOOSTS:
		var element: String = A.LOW_HP_BOOSTS[id].type
		check(A.modify_attack(id, element, 101, 100, 300) == 151, "low HP")
		check(A.modify_attack(id, element, 101, 101, 300) == 101, "above HP threshold")
		check(A.modify_attack(id, "normal", 101, 1, 300) == 101, "wrong move")
	for id in A.WEATHER_SPEED:
		check(A.modify_speed(id, 128, A.WEATHER_SPEED[id]) == 256, "weather speed")
		check(A.modify_speed(id, 128, "") == 128, "weather speed removed")
	check(C.power(159, "steel", "sand", "", "", false) == 1.3, "sand force")
	check(C.power(159, "fire", "sand", "", "", false) == 1.0, "unaffected type")
	check(C.power(79, "", "", "♀", "♀", false) == 1.25 and C.power(79, "", "", "♀", "♂", false) == 0.75, "rivalry")
	check(C.power(79, "", "", "♀", "", false) == 1.0, "genderless")
	check(C.roll_gender(29,b.condition_rng) == "♀" and C.roll_gender(32,b.condition_rng) == "♂" and C.roll_gender(81,b.condition_rng) == "", "fixed genders")
	check(C.power(148, "", "", "", "", true) == 1.3, "analytic")
	return true


func _conditions(b) -> bool:
	var f = b.player
	var t = b.enemy
	var base: int = f.panel[5]
	f.ability_id = 3
	for tick in 599:
		b._tick_conditions()
	b._apply_frame_effects()
	check(f.stages.speed == 0, "speed boost early")
	b._tick_conditions()
	b._apply_frame_effects()
	check(f.stages.speed == 1 and f.panel[5] == floori(base * 1.5), "speed boost")
	f.ability_id = 141
	f.condition_frames = 599
	b._tick_conditions()
	check(b._pending_stages.size() == 1 and b._pending_stages[0].changes.values().has(2) and b._pending_stages[0].changes.values().has(-1), "moody")
	b._apply_frame_effects()
	reset(f)
	f.ability_id = 88
	t.stages.defense = -6
	b._on_ability_entry(f,t)
	b._apply_frame_effects()
	check(f.stages.attack == 1, "download attack")
	t.stages.defense = 6
	b._on_ability_entry(f,t)
	b._apply_frame_effects()
	check(f.stages.special_attack == 1, "download special")
	reset(t)
	for id in [128,172]:
		reset(f)
		f.ability_id = id
		var key := "attack" if id == 128 else "special_attack"
		b._apply_attack_stage_changes(f, {"defense":-1})
		check(f.stages[key] == 0, "self drop")
		b._apply_attack_stage_changes(f, {"defense":-1, "speed":-1}, true)
		check(f.stages[key] == 2, "opponent drop")
		f.stages.defense = -6
		b._apply_attack_stage_changes(f, {"defense":-1}, true)
		check(f.stages[key] == 2, "no effective drop")
	var move := {"name":"测试攻击","type":"dark","category":"physical","kind":"melee","power":50,
		"accuracy":100,"official_secondary":{"flinch_chance":100,"crit_rate":3}}
	for id in [80,133,154,155]:
		reset(f)
		f.ability_id = id
		b._queue_condition_hit(t, f, move)
		check(f.stages.attack == 0 and f.stages.speed == 0, "changes must wait for end of frame")
		b._apply_frame_effects()
		match id:
			80,155: check(f.stages.speed == 1, "flinch or dark")
			133: check(f.stages.defense == -1 and f.stages.speed == 2, "weak armor")
			154: check(f.stages.attack == 1, "justified")
	# Anger Point now consumes the real critical-hit result from the hit path.
	reset(f)
	f.ability_id = 83
	b.crit_rng.seed = 7
	var critical_hit := {"source": t, "target": f, "move": move, "cast": {}}
	b._apply_hit(critical_hit, false, t.hp)
	check(bool(critical_hit.get("critical", false)) and f.stages.attack == 0, "anger point must wait for end of frame")
	b._apply_frame_effects()
	check(f.stages.attack == 6, "anger point real critical")
	for id in [62,63,95,77]:
		reset(f)
		f.ability_id = id
		move.official_secondary = {"meta_ailment_id":6 if id == 77 else 4,"ailment_chance":100}
		b._queue_condition_hit(t,f,move)
		b._apply_frame_effects()
		check(f.effects.has("混乱" if id == 77 else "灼伤"), "status onset")
		match id:
			62: check(f.effective_attack("attack") == floori(f.panel[1]*1.5), "guts")
			63: check(f.staged_stat("defense") == floori(f.panel[2]*1.5), "marvel scale")
			95: check(f.panel[5] == floori(base*1.5), "quick feet")
			77:
				b.hit_rng.seed = 51
				var hits := 0
				for trial in 200:
					if b._passes_accuracy({"source":t,"target":f,"move":{"accuracy":100,"name":"撞击"}}):
						hits += 1
				check(hits > 60 and hits < 140, "tangled feet")
		b.Status.clear(b,f,"混乱" if id == 77 else "灼伤")
		check(f.major == "" and f.panel[5] == base, "status cure")
	f.ability_id = 84
	f.held_item = C.BERRY
	f.hp = floori(f.panel[0] / 2.0)
	b._tick_conditions()
	check(f.held_item == "" and f.panel[5] == base * 2, "unburden")
	b._switch_party_member(0,1,f.position)
	b._switch_party_member(0,0,f.position)
	check(not f.unburden_active and f.panel[5] == base, "unburden return")
	f.ability_id = 57
	b.player_party[1].ability_id = 57
	b.player_party[2].ability_id = 0
	check(b._has_plus_partner(f), "plus teammate")
	b.player_party[1].hp = 0
	check(not b._has_plus_partner(f), "fainted teammate")
	return true


func reset(f) -> void:
	for key in f.stages:
		f.stages[key] = 0
	f.hp = f.panel[0]
	f.stamina = f.max_stamina


func _damage_tests(b) -> bool:
	var f = b.player
	var t = b.enemy
	reset(f)
	reset(t)
	f.ability_id = 94
	b.weather.start("sun",0)
	b.frame_number = 599
	b.advance(Vector2.ZERO,false,[])
	check(f.hp == f.panel[0] - floori(f.panel[0]/8.0), "solar HP")
	var move := R.get_move("pound").duplicate()
	move["always_hits"] = true
	move["category"] = "special"
	move["type"] = "normal"
	var normal := damage(b,0,move)
	check(damage(b,94,move) > normal, "solar damage")
	b.player_party[1].hp = 100
	check(damage(b,57,move) > normal, "plus damage")
	check(damage(b,148,move,true) > normal and damage(b,148,move,false) == normal, "analytic damage")
	var probe := move.duplicate()
	probe.kind = "ground"
	probe.arena_wide = true
	var hits: Array[Dictionary] = []
	f.ability_id = 148
	f.action_slot = 0
	t.action_slot = 0
	t.last_release_frame = b.frame_number - 1
	f.last_release_frame = b.frame_number - 5
	b._release(f,t,probe,false,hits)
	check(hits[0].cast.get("analytic",false), "later release bonus")
	b._release(t,f,probe,false,hits)
	check(not hits[0].cast.get("analytic",false), "simultaneous release cancels bonus")
	b.weather.start("sand",601)
	move.type = "rock"
	var without_sand := damage(b,0,move)
	check(damage(b,159,move) > without_sand, "sand force damage")
	for id in [153,210]:
		reset(f)
		f.ability_id = id
		for count in 2:
			t.hp = 1
			b._apply_hit({"source":f,"target":t,"move":move,"cast":{}},false,f.hp)
			b._apply_frame_effects()
		check(f.stages.attack == (2 if id == 153 else 1), "knockout count")
		if id == 210:
			check(f.stages.speed == 1 and f.stages.special_attack == 1, "battle bond")
	return true


func damage(b,id: int,move: Dictionary,late := false) -> int:
	reset(b.enemy)
	b.player.ability_id = id
	b._apply_hit({"source":b.player,"target":b.enemy,"move":move,"cast":{"analytic":late}},false,b.player.hp)
	return b.enemy.panel[0]-b.enemy.hp

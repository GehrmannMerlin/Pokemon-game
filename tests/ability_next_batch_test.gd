extends SceneTree

const Scene = preload("res://scenes/playtest/battle.tscn")
const A = preload("res://scripts/playtest/ability_registry.gd")
const Rules = preload("res://scripts/playtest/advanced_abilities.gd")
const C = preload("res://scripts/playtest/conditional_abilities.gd")
const Status = preload("res://scripts/playtest/battle_status.gd")
const Weather = preload("res://scenes/playtest/battle_weather.gd")

var errors: Array[String] = []
var b
var f
var t


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		errors.append(label)


func run() -> void:
	b = Scene.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var team: Array[int] = [252, 179]
	var foes: Array[int] = [152, 255]
	b.setup_teams(team, foes)
	b.finish_entrance()
	f = b.player
	t = b.enemy
	b.hit_rng.seed = 51
	b.condition_rng.seed = 52
	check(details(), "ability details incomplete")
	check(modifiers(), "modifier rules incomplete")
	check(damage_modifiers(), "damage modifier rules incomplete")
	check(hit_rules(), "hit rules incomplete")
	check(item_rules(), "item rules incomplete")
	check(status_rules(), "status rules incomplete")
	b.queue_free()
	await create_timer(0.4).timeout
	for item in errors:
		push_error(item)
	if errors.is_empty():
		print("All next-wave ability checks passed.")
	quit(0 if errors.is_empty() else 1)


func reset(own := 0, other := 0) -> void:
	for who in [f, t]:
		for key in who.effects.keys():
			Status.clear(b, who, key, false)
		who.effects.clear()
		who.pulses.clear()
		who.major = ""
		who.major_age = 0
		who.toxic = 1
		who.control_guard = 0
		who.flinch_guard = 0
		who.fail_left = 0
		who.bind_slow = 0
		who.hp = who.panel[0]
		who.stamina = who.max_stamina
		who.substitute_hp = 0
		who.changed_type = ""
		who.held_item = ""
		who.flash_fire_active = false
		who.unburden_active = false
		who.bond_triggered = false
		who.bad_dreams_clock = 0
		who.item_block_reason = ""
		for stat in who.stages:
			who.stages[stat] = 0
	f.ability_id = own
	t.ability_id = other
	b.weather.clear()
	b._pending_stages.clear()
	b._pending_markers.clear()
	b._pending_weather.clear()
	b._pending_transforms.clear()


func make_move(name := "测试招式", kind := "normal", power := 50.0, category := "physical") -> Dictionary:
	return {"name": name, "type": kind, "category": category, "kind": "melee",
		"accuracy": 0, "power": power, "always_hits": true, "interrupt": false}


func apply(source, target, move: Dictionary, flags := {}) -> Dictionary:
	var event := {"source": source, "target": target, "move": move, "cast": {}, "critical_result": _no_crit()}
	event.merge(flags)
	b._apply_hit(event, false, source.hp)
	return event


func damage(source, target, move: Dictionary) -> int:
	var before: int = target.hp
	apply(source, target, move)
	return before - target.hp


func details() -> bool:
	for id in [7, 9, 15, 17, 27, 38, 40, 41, 48, 49, 56, 72, 76, 85,
			58, 74, 73, 86, 137, 138, 96, 127, 103, 25, 24, 16, 90, 123]:
		check(not A.detail_for(id).is_empty() and not A.detail_for(id).contains("未接入"),
			"detail missing for %d" % id)
	check(not A.detail_for(4).contains("未接入") and A.detail_for(4).contains("要害"),
		"implemented Battle Armor detail describes critical immunity")
	return true


func modifiers() -> bool:
	reset(74)
	check(f.effective_attack("attack") == f.panel[1] * 2, "pure power attack")
	check(f.effective_attack("special_attack") == f.panel[3], "pure power special")

	reset(137)
	f.major = "中毒"
	check(f.effective_attack("attack") == floori(f.panel[1] * 1.5), "toxic boost poison")
	f.major = "剧毒"
	check(f.effective_attack("attack") == floori(f.panel[1] * 1.5), "toxic boost toxic")
	f.major = "灼伤"
	check(f.effective_attack("attack") == f.panel[1], "toxic boost wrong status")

	reset(138)
	f.major = "灼伤"
	check(f.effective_attack("special_attack") == floori(f.panel[3] * 1.5), "flare boost special")
	check(f.effective_attack("attack") == f.panel[1], "flare boost physical")

	reset(0, 73)
	b._apply_attack_stage_changes(t, {"attack": -1}, true)
	b._apply_attack_stage_changes(t, {"defense": -1}, false)
	check(t.stages.attack == 0 and t.stages.defense == -1, "white smoke guard")

	reset(0, 86)
	b._apply_attack_stage_changes(t, {"attack": -1}, true)
	b._apply_attack_stage_changes(t, {"special_attack": 1}, false)
	check(t.stages.attack == -2 and t.stages.special_attack == 2, "simple stages")

	var original := {"name": "火花", "type": "fire", "category": "special", "power": 40.0, "accuracy": 100}
	var converted: Dictionary = Rules.converted(96, original)
	check(converted.type == "normal" and converted.get("normalize", false) and original.type == "fire",
		"normalize conversion")
	check(is_equal_approx(Rules.power(96, converted, 40.0), 1.2), "normalize power")
	var status_move := {"name": "电磁波", "type": "electric", "category": "status", "power": 0.0}
	check(Rules.converted(96, status_move).type == "normal", "normalize status move")
	var struggle := {"name": "挣扎", "type": "normal", "category": "physical", "power": 50.0, "struggle": true}
	check(not Rules.converted(96, struggle).has("normalize"), "normalize struggle")
	return true


func damage_modifiers() -> bool:
	var fire := make_move("测试火", "fire", 60.0, "special")
	reset(0, 0)
	var fire_base := damage(f, t, fire)
	reset(0, 85)
	var fire_reduced := damage(f, t, fire)
	check(fire_reduced > 0 and fire_reduced < fire_base, "heatproof fire")

	var ice := make_move("测试冰", "ice", 60.0, "special")
	reset(0, 0)
	var ice_base := damage(f, t, ice)
	reset(0, 85)
	check(damage(f, t, ice) == ice_base, "heatproof ice")

	reset(0, 85)
	var before_burn: int = t.hp
	Status.pulse(b, t, f, "灼伤")
	var reduced_burn: int = before_burn - t.hp
	reset(0, 0)
	before_burn = t.hp
	Status.pulse(b, t, f, "灼伤")
	var normal_burn: int = before_burn - t.hp
	check(reduced_burn > 0 and reduced_burn < normal_burn, "heatproof burn")

	reset(104, 85)
	check(damage(f, t, fire) > fire_reduced, "heatproof mold breaker")

	var special := make_move("测试水", "water", 60.0, "special")
	reset(0, 0)
	b.player_party[1].ability_id = 57
	b.player_party[1].hp = b.player_party[1].panel[0]
	var special_base := damage(f, t, special)
	reset(58, 0)
	var minus_damage := damage(f, t, special)
	check(b.player_party[1].hp > 0 and minus_damage > special_base, "minus partner bonus")
	reset(58, 0)
	b.player_party[1].hp = 0
	check(damage(f, t, special) == special_base, "minus needs living partner")
	b.player_party[1].hp = b.player_party[1].panel[0]
	return true


func hit_rules() -> bool:
	# Wonder Guard: only super-effective damaging moves land, except Struggle.
	reset(0, 25)
	t.changed_type = "water"
	var before: int = t.hp
	apply(f, t, make_move("测试火", "fire", 60.0, "special"))
	check(t.hp == before, "wonder guard resists")
	apply(f, t, make_move("测试电", "electric", 60.0, "special"))
	check(t.hp < before, "wonder guard super effective")
	reset(0, 25)
	t.changed_type = "water"
	var struggle := make_move("挣扎", "normal", 50.0)
	struggle["struggle"] = true
	before = t.hp
	apply(f, t, struggle)
	check(t.hp < before, "wonder guard struggle")
	reset(0, 25)
	t.changed_type = "water"
	var status_move := make_move("电磁波", "electric", 0.0, "status")
	status_move["kind"] = "status"
	status_move["ailment"] = "麻痹"
	status_move["effect_chance"] = 100
	before = t.hp
	apply(f, t, status_move)
	b._apply_frame_effects()
	check(t.major == "麻痹" and t.hp == before, "wonder guard status")
	reset(0, 25)
	check(Status.apply(b, t, "灼伤", f), "wonder guard indirect status")
	reset(104, 25)
	t.changed_type = "water"
	check(damage(f, t, make_move("测试火", "fire", 60.0, "special")) > 0, "wonder guard mold breaker")

	# Rough Skin: each damaging contact hit flags 1/8 recoil; Magic Guard and Long Reach stop it.
	reset(0, 24)
	var contact := apply(f, t, make_move("拍击", "normal", 40.0))
	check(contact.get("indirect", 0) == maxi(1, floori(f.panel[0] / 8.0)), "rough skin contact")
	reset(98, 24)
	check(not apply(f, t, make_move("拍击", "normal", 40.0)).has("indirect"), "rough skin magic guard")
	reset(203, 24)
	check(not apply(f, t, make_move("拍击", "normal", 40.0)).has("indirect"), "rough skin long reach")
	reset(0, 24)
	check(not apply(f, t, make_move("测试水枪", "water", 40.0, "special")).has("indirect"), "rough skin noncontact")
	reset(0, 24)
	t.substitute_hp = 9999
	check(not apply(f, t, make_move("拍击", "normal", 40.0)).has("indirect"), "rough skin substitute")

	# Color Change: after all hits, once; status, Struggle, and Sheer Force do not trigger it.
	reset(0, 16)
	apply(f, t, make_move("测试火", "fire", 20.0, "special"))
	check(t.changed_type == "fire", "color change")
	reset(0, 16)
	apply(f, t, make_move("测试接触", "normal", 10.0), {"intermediate": true})
	check(t.changed_type == "", "color change waits for final hit")
	apply(f, t, make_move("测试接触", "normal", 10.0), {"intermediate": false})
	check(t.changed_type == "normal", "color change final hit")
	reset(0, 16)
	apply(f, t, status_move)
	check(t.changed_type == "", "color change ignores status")
	reset(0, 16)
	apply(f, t, struggle)
	check(t.changed_type == "", "color change ignores struggle")
	reset(125, 16)
	apply(f, t, make_move("火花", "fire", 40.0, "special"))
	check(t.changed_type == "", "color change ignores sheer force")
	return true


func item_rules() -> bool:
	reset(127, 0)
	t.held_item = C.BERRY
	t.hp = floori(t.panel[0] / 2.0)
	var before: int = t.hp
	b._tick_conditions()
	check(t.held_item == C.BERRY and t.hp == before, "unnerve blocks berry")
	f.ability_id = 0
	b._tick_conditions()
	check(t.held_item == "" and t.hp > before, "berry usable without unnerve")

	reset(127, 0)
	f.held_item = C.BERRY
	f.hp = floori(f.panel[0] / 2.0)
	b._tick_conditions()
	check(f.held_item == "", "unnerve does not block own berry")

	reset(103, 0)
	f.held_item = C.BERRY
	f.hp = floori(f.panel[0] / 2.0)
	b._tick_conditions()
	check(f.held_item == C.BERRY, "klutz blocks berry")
	f.ability_id = 0
	b._tick_conditions()
	check(f.held_item == "", "berry usable after klutz ends")

	reset(103, 0)
	f.held_item = Weather.ROCKS["sand"]
	b._queue_weather(f, "sand")
	b._apply_frame_effects()
	check(b.weather.kind == "sand" and b.weather.expires - b.frame_number == Weather.DURATION,
		"klutz blocks weather rock")
	reset(0, 0)
	f.held_item = Weather.ROCKS["sand"]
	b._queue_weather(f, "sand")
	b._apply_frame_effects()
	check(b.weather.expires - b.frame_number == Weather.EXTENDED_DURATION, "weather rock extends")
	return true


func status_rules() -> bool:
	reset(90, 0)
	f.major = "中毒"
	f.hp = 1
	var max_hp: int = f.panel[0]
	Status.pulse(b, f, t, "中毒")
	check(f.hp == 1 + floori(max_hp / 8.0), "poison heal")
	reset(90, 0)
	f.major = "剧毒"
	f.toxic = 3
	f.hp = 1
	Status.pulse(b, f, t, "剧毒")
	check(f.hp == 1 + floori(max_hp / 8.0) and f.toxic == 4, "poison heal toxic counter")
	reset(90, 0)
	f.major = "中毒"
	f.hp = 1
	f.effects["回复封锁"] = 600
	Status.pulse(b, f, t, "中毒")
	check(f.hp == 1, "poison heal blocked")

	reset(123, 0)
	check(Status.apply(b, t, "睡眠", f, 600), "sleep applied")
	var before: int = t.hp
	for i in 120:
		b._tick_conditions()
	var loss := maxi(1, floori(t.panel[0] * C.BAD_DREAMS_FRACTION))
	check(t.hp == before - loss, "bad dreams first pulse")
	t.ability_id = 98
	before = t.hp
	for i in 120:
		b._tick_conditions()
	check(t.hp == before, "bad dreams magic guard")
	return true


func _no_crit() -> Dictionary:
	return {"eligible": true, "critical": false, "crit_rank": 0, "crit_multiplier": 1.0,
		"crit_blocked": false, "rolled": false, "roll": 0}

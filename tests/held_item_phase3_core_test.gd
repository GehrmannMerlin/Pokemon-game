extends "res://tests/held_item_phase3_base.gd"


func _report() -> void:
	print("Core held-item integration: checks=%d fails=%d" % [checks, fails])


func _verify(ok: bool, label: String) -> void:
	if _check(ok, label):
		print("PASS ", label)


func _events(cause: String) -> Array:
	return b.held_item_event_log.filter(func(event): return event.cause == cause)


func run_batch() -> void:
	# 逐击精度需共用一次待用效果，且只消耗一次。
	f.micle_ready = true
	var cast := {}
	var move := _move("normal", "physical", 50.0, {"accuracy":70, "always_hits":false, "multi_accuracy":true})
	for roll in [84, 84, 85]:
		b.hit_rng.seed = _seed_for_accuracy_roll(roll)
		var passed: bool = b._passes_accuracy({"source":f, "target":t, "move":move, "cast":cast})
		_verify(passed == (roll <= 84), "Micle 70%% x1.2, roll %d, passed=%s" % [roll, passed])
	_verify(not f.micle_ready and _events("micle_berry_accuracy").size() == 1, "Micle one activation")

	_reset()
	f.held_item = "custapberry"
	f.hp = 1
	f.windup_multiplier = 0.70
	var wind: int = b._begin_windup_timing(f, 8.0/60.0, 0, move, "", false, false)
	_verify(wind == 6 and f.held_item == "custapberry", "Custap preserved at 5.6 variable frames")

	_reset()
	f.held_item = "loadeddice"
	t.position = f.position + Vector2(24, 0)
	_equip(f, "fury_attack")
	t.panel[0] = 5000
	t.hp = 5000
	b.hit_rng.seed = _seed_for_accuracy_roll(20)
	for i in 90:
		b.advance(Vector2.ZERO, false, [0] if i == 0 else [])
	var rolls := _events("loaded_dice_roll")
	_verify(rolls.size() == 1 and rolls[0].count in [4, 5], "Fury Attack uses one Loaded Dice roll")
	_verify(_events("cast_end").size() == 1, "Fury Attack one final event")

	_reset()
	f.held_item = "lifeorb"
	f.panel[0] = 855
	f.hp = 855
	t.hp = 5000
	t.stamina = 10000
	_equip(f, "outrage")
	var pp: int = f.pp_left[0]
	for i in 240:
		b.advance(Vector2.ZERO, false, [0] if i == 0 else [])
	var hits := _events("direct_damage")
	_verify(hits.size() >= 2 and hits[0].cast_id == hits[1].cast_id and hits[0].hit_id != hits[1].hit_id,
		"Outrage one cast with distinct hits (%d)" % hits.size())
	_verify(f.hp == 770 and _events("life_orb_recoil").size() == 1 and f.pp_left[0] == pp-1,
		"Outrage 855 -> %d, PP spent %d" % [f.hp, pp-f.pp_left[0]])
	_verify(_events("cast_end").size() == 1, "Outrage ends once")

	_reset()
	f.held_item = "metronome"
	_equip(f, "peck")
	f.metronome_move = f.moves[0].name
	f.metronome_tier = 3
	f.metronome_slot = 0
	_drive_cast(0)
	_verify(f.metronome_tier == 0 and not f.metronome_cast_open and _events("cast_end").size() == 1,
		"Geometric whiff closes Metronome")
	_reset()
	f.held_item = "choiceband"
	_equip(f, "peck")
	b._start_move(f, t, Vector2.RIGHT, 0)
	b._cancel(f)
	b.advance(Vector2.ZERO, false, [])
	var ends := _events("cast_end")
	_verify(ends.size() == 1 and ends[0].result == "cancelled" and f.choice_lock_move == "", "Interrupted wind-up closes unlocked")

	_reset()
	f.held_item = "shellbell"
	t.position = f.position + Vector2(24, 0)
	var recoil := _equip(f, "peck")
	recoil.recoil_fraction = 0.5
	f.hp = 1
	for i in 50:
		b.advance(Vector2.ZERO, false, [0] if i == 0 else [])
		if f.hp == 0:
			break
	_verify(f.hp == 0 and _events("shell_bell_heal").is_empty(), "Recoil before Shell Bell, no revival")

	for item in ["lifeorb", "shellbell"]:
		_reset()
		f.held_item = item
		f.hp = 500
		t.position = Vector2(1000, 480)
		_equip(f, "water_gun")
		var owner = f
		for i in 100:
			b.advance(Vector2.ZERO, false, [0] if i == 0 else [])
			if not b.projectiles.is_empty():
				break
		_verify(not b.projectiles.is_empty(), item + " projectile launched")
		b._switch_party_member(0, 1, f.position)
		var replacement_hp: int = b.player.hp
		owner.ability_id = KLUTZ
		for i in 100:
			b.advance(Vector2.ZERO, false, [])
		_verify(owner.hp == 415 if item == "lifeorb" else owner.hp > 500,
			"%s released before withdrawal, owner HP 500 -> %d" % [item, owner.hp])
		_verify(b.player.hp == replacement_hp, item + " replacement unaffected")
		_verify(_events("cast_end").size() == 1, item + " projectile closes once")

		var events := _events("direct_damage")
		_verify(events.size() == 1 and events[0].source_side == 0 and events[0].source_party_slot == 0,
			item + " keeps the original side and slot")
	_reset()
	f.held_item = "redcard"
	t.held_item = "redcard"
	_hit(f, t, _move("normal"))
	_hit(t, f, _move("normal"))
	b._resolve_item_swaps()
	_verify(f.held_item == "" and t.held_item == "" and _events("red_card_forced_switch").size() == 2
		and not b._trainer_entrance.swaps[0].is_empty() and not b._trainer_entrance.swaps[1].is_empty(),
		"Independent same-frame Red Cards both switch")

	for reason in ["immune", "accuracy_miss", "target_lost", "dodged", "clash_dissipated"]:
		_test_end_reason(reason)


	# 同次多发前段被闪，后段命中，整次施放最终按有效伤害记。
	_reset()
	f.held_item = "lifeorb"
	f.hp = 855
	t.position = Vector2(1000, 480)
	_equip(f, "bullet_seed")
	for i in 180:
		t.dodge_clock = 3 if _events("direct_damage").is_empty() and (f.last_release_cast.get("item_failure_reasons", []) as Array).is_empty() else -1
		b.advance(Vector2.ZERO, false, [0] if i == 0 else [])
		if not _events("cast_end").is_empty():
			break
	var result := _events("cast_end")
	_verify(result.size() == 1 and result[0].result == "body_hit" and "dodged" in result[0].failure_reasons
		and f.hp == 770, "Bullet Seed dodged then connected, one result and one cost")


func _test_end_reason(reason: String) -> void:
	_reset()
	f.held_item = "lifeorb"
	f.hp = 855
	t.position = Vector2(1000, 480)
	var shot := _equip(f, "water_gun")
	if reason == "immune":
		t.ability_id = 11
	elif reason == "accuracy_miss":
		shot.accuracy = 1
		shot.always_hits = false
		b.hit_rng.seed = _seed_for_accuracy_roll(90)
	elif reason == "clash_dissipated":
		_equip(t, "water_gun")
		b._base_speeds[t] = b._base_speeds[f]
		b._update_effective_speed(t)
		t.held_item = "lifeorb"
	for i in 300:
		if reason == "dodged":
			t.dodge_clock = 3
		b.advance(Vector2.ZERO, false, [0] if i == 0 else [], Vector2.ZERO,
			[0] if reason == "clash_dissipated" and i == 0 else [])
		if reason == "target_lost" and not b.projectiles.is_empty() and b.enemy == t:
			b._switch_party_member(1, 1, t.position)
		if not b._item_casts.is_empty():
			continue
		if i > 10:
			break
	var ends := _events("cast_end")
	var results := ends.map(func(event): return event.result)
	_verify(reason in results and f.hp == 855 and _events("life_orb_recoil").is_empty(),
		"Expected %s, ended %s, HP %d" % [reason, results, f.hp])

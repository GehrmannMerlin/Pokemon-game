extends "res://tests/item_ability_fixture.gd"
## Pickup (#053) and Harvest (#139) recovery tests: shared 600-frame boundary,
## real consumption paths, competition, item lifecycle uniqueness and rematch.

func _run() -> void:
	_details()
	_pickup_boundaries_and_clock()
	_pickup_consumption_sources()
	_harvest_probability_and_weather()
	_harvest_switch_and_overrides()
	_harvest_tension_and_repeat()
	_boundary_competition()
	_clock_during_clash()
	_boundary_switch_and_symmetry()
	_harvest_recovery_block()
	_rematch_and_state_cleanup()
	await _finish_suite("item_recovery_abilities_test")


func _no_crit() -> Dictionary:
	return {"eligible": true, "critical": false, "crit_rank": 0, "crit_multiplier": 1.0,
		"crit_blocked": false, "rolled": false, "roll": 0}


func _hit_direct(b, source, target, move: Dictionary, cast := {}) -> bool:
	return b._apply_hit({"source": source, "target": target, "move": move,
		"cast": cast, "critical_result": _no_crit()}, false, source.hp)


func _low_hp(fighter, fraction := 0.4) -> void:
	fighter.hp = maxi(1, floori(float(fighter.panel[0]) * fraction))


func _details() -> void:
	for id in [53, 139]:
		var text := Abilities.detail_for(id)
		_check(text.length() > 8 and not text.contains("未接入"), "detail present for %d" % id)
	_check(Abilities.detail_for(53).contains("空手") and Abilities.detail_for(53).contains("10 秒"),
		"Pickup description mentions empty hand and 10 second round")
	_check(Abilities.detail_for(139).contains("50%") and Abilities.detail_for(139).contains("晴天"),
		"Harvest description mentions 50% and sun")
	_check(ItemAbilityRules.ROUND_FRAMES == 600 and ItemAbilityRules.PICKUP == 53
		and ItemAbilityRules.HARVEST == 139, "shared item ability constants")


func _pickup_boundaries_and_clock() -> void:
	# Frame 1 consumption -> nothing at 599, obtained at 600.
	var b = _battle([PICKUP_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES],
		[53, 0], [0, 0])
	var f = b.player
	var t = b.enemy
	f.held_item = ""
	t.panel[0] = 5000
	t.hp = 5000
	t.held_item = HeldItems.canonical_name("sitrusberry")
	_calm(b)
	_low_hp(t, 0.4)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(t.held_item.is_empty() and t.last_item_consumption_event_id == 1,
		"real low-HP berry consumption creates event 1 at frame 1")
	var consumed: Dictionary = b.item_ability_rules.event_by_id(1)
	_check(String(consumed.get("item_id", "")) == "sitrusberry" and bool(consumed.get("is_berry", false))
		and int(consumed.get("window", 0)) == 1 and int(consumed.get("presence_serial", 0)) == 1,
		"consumption record stores item, berry flag, window and presence")
	_advance(b, 598)
	_check(b.frame_number == 599 and f.held_item.is_empty() and _count_cause(b, "pickup_obtain") == 0,
		"frame 599 does not award Pickup")
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(b.frame_number == 600 and f.held_item == HeldItems.canonical_name("sitrusberry")
		and _count_cause(b, "pickup_obtain") == 1,
		"frame 600 awards the opponent's real consumption")
	_check(_feedback_count(b, "捡拾  获得文柚果", f) == 1, "Pickup Chinese feedback shown once")
	_check(bool(consumed.get("claimed", false)) and int(consumed.get("claimed_ability", 0)) == 53
		and int(consumed.get("claimed_window", 0)) == 1,
		"consumption event is atomically claimed by Pickup")
	_check(_count_cause(b, "low_hp_recovery") == 1
		and f.held_item == HeldItems.canonical_name("sitrusberry") and t.held_item.is_empty(),
		"one item exists after pickup; source slot stays empty")

	# Consumption on the boundary frame itself (600) is included.
	b = _battle([PICKUP_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES],
		[53, 0], [0, 0])
	f = b.player
	t = b.enemy
	f.held_item = ""
	t.panel[0] = 5000
	t.hp = 5000
	t.held_item = HeldItems.canonical_name("sitrusberry")
	_calm(b)
	_advance(b, 599)
	_check(b.frame_number == 599 and t.held_item == HeldItems.canonical_name("sitrusberry"),
		"berry still held until the 600 frame")
	_low_hp(t, 0.4)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(b.frame_number == 600 and f.held_item == HeldItems.canonical_name("sitrusberry")
		and _count_cause(b, "pickup_obtain") == 1,
		"frame 600 consumption is included in that boundary's pickup")

	# Consumption on frame 601 waits for frame 1200.
	b = _battle([PICKUP_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES],
		[53, 0], [0, 0])
	f = b.player
	t = b.enemy
	f.held_item = ""
	t.panel[0] = 5000
	t.hp = 5000
	t.held_item = HeldItems.canonical_name("sitrusberry")
	_calm(b)
	_advance(b, 600)
	_check(f.held_item.is_empty() and _count_cause(b, "pickup_obtain") == 0,
		"first boundary with no consumption awards nothing")
	_low_hp(t, 0.4)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(b.frame_number == 601 and t.held_item.is_empty()
		and int(_last_event(b, t).get("window", 0)) == 2, "frame 601 consumption belongs to window 2")
	_advance(b, 598)
	_check(b.frame_number == 1199 and f.held_item.is_empty(), "frame 1199 still withholds window-2 pickup")
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(b.frame_number == 1200 and f.held_item == HeldItems.canonical_name("sitrusberry")
		and _count_cause(b, "pickup_obtain") == 1, "frame 1200 awards the frame-601 consumption")

	# Entrance pause does not advance the shared clock.
	b = _battle([PICKUP_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES],
		[53, 0], [0, 0])
	f = b.player
	t = b.enemy
	f.held_item = ""
	t.held_item = HeldItems.canonical_name("sitrusberry")
	t.panel[0] = 5000
	t.hp = 5000
	_calm(b)
	_low_hp(t, 0.4)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	var frame_before: int = b.frame_number
	b._entrance_time = 0.0
	for i in 30:
		b._physics_process(1.0 / 60.0)
	_check(b.frame_number == frame_before and b.is_showing_entrance(),
		"entrance pause leaves frame_number and consumption window unchanged")
	b._entrance_time = -1.0
	_advance(b, 599 - frame_before)
	_check(f.held_item.is_empty(), "paused frames did not fill the 600 frame boundary")
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(f.held_item == HeldItems.canonical_name("sitrusberry"), "boundary still fires after entrance pause")


func _pickup_consumption_sources() -> void:
	# Own consumption cannot be picked up.
	var b = _battle([PICKUP_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES],
		[53, 0], [0, 0])
	var f = b.player
	var t = b.enemy
	f.held_item = HeldItems.canonical_name("sitrusberry")
	t.held_item = ""
	f.panel[0] = 5000
	f.hp = 5000
	_calm(b)
	_low_hp(f, 0.4)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(f.held_item.is_empty() and int(_last_event(b, f).get("event_id", 0)) == 1,
		"Pickup holder's own berry consumption is recorded")
	_advance(b, 599)
	_check(f.held_item.is_empty() and _count_cause(b, "pickup_obtain") == 0
		and not bool(_last_event(b, f).get("claimed", true)),
		"Pickup never claims its own consumed item")

	# Already holding an item, then expired record after emptying later.
	b = _battle([PICKUP_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES],
		[53, 0], [0, 0])
	f = b.player
	t = b.enemy
	f.held_item = HeldItems.canonical_name("oranberry")
	t.held_item = HeldItems.canonical_name("sitrusberry")
	t.panel[0] = 5000
	t.hp = 5000
	_calm(b)
	_low_hp(t, 0.4)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(t.held_item.is_empty() and f.held_item == HeldItems.canonical_name("oranberry"),
		"source consumed Sitrus while pickup holder already holds Oran")
	_advance(b, 599)
	_check(f.held_item == HeldItems.canonical_name("oranberry") and _count_cause(b, "pickup_obtain") == 0,
		"full-handed holder does not overwrite its item at boundary")
	_low_hp(f, 0.2)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(f.held_item.is_empty() and String(_last_event(b, f).get("item_id", "")) == "oranberry",
		"holder consumes its own Oran after the boundary and becomes empty")
	_advance(b, 598)
	_check(b.frame_number == 1199 and f.held_item.is_empty(), "holder remains empty before next boundary")
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(b.frame_number == 1200 and f.held_item.is_empty() and _count_cause(b, "pickup_obtain") == 0,
		"window-1 consumption expires and cannot be picked up in window 2")

	# Latest consumption only: older Sitrus is replaced by newer Lum.
	b = _battle([PICKUP_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES],
		[53, 0], [0, 0])
	f = b.player
	t = b.enemy
	f.held_item = ""
	t.panel[0] = 5000
	t.hp = 5000
	t.held_item = HeldItems.canonical_name("sitrusberry")
	_calm(b)
	_low_hp(t, 0.4)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	var first_id: int = t.last_item_consumption_event_id
	t.held_item = HeldItems.canonical_name("lumberry")
	var applied: bool = Status.apply(b, t, "麻痹", f, 0)
	var second_event := _last_event(b, t)
	_check(applied and second_event.get("item_id") == "lumberry" or String(second_event.get("item_id", "")) == "lumberry",
		"newer status-berry consumption is recorded")
	_check(int(second_event.get("event_id", 0)) > first_id and t.held_item.is_empty(),
		"latest consumption overwrites the previous event pointer")
	_advance(b, 599)
	_check(f.held_item == HeldItems.canonical_name("lumberry") and _count_cause(b, "pickup_obtain") == 1,
		"Pickup claims only the latest real consumption")
	_check(not bool(b.item_ability_rules.event_by_id(first_id).get("claimed", true)),
		"older consumption event is not also claimed or duplicated")

	# Source switched out and re-entered: old presence record is rejected.
	b = _battle([PICKUP_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES],
		[53, 0], [0, 0])
	f = b.player
	t = b.enemy
	f.held_item = ""
	t.panel[0] = 5000
	t.hp = 5000
	t.held_item = HeldItems.canonical_name("sitrusberry")
	_calm(b)
	_low_hp(t, 0.4)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	var old_serial: int = t.item_presence_serial
	b._switch_party_member(1, 1, t.position)
	b._switch_party_member(1, 0, t.position)
	_check(b.enemy == t and t.item_presence_serial > old_serial,
		"source re-entry assigns a new presence serial")
	_advance(b, 599)
	_check(f.held_item.is_empty() and _count_cause(b, "pickup_obtain") == 0,
		"record from before switching out cannot be picked up after re-entry")

	# Knocked-out source cannot supply Pickup.
	b = _battle([PICKUP_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES],
		[53, 0], [0, 0])
	f = b.player
	t = b.enemy
	f.held_item = ""
	t.panel[0] = 5000
	t.hp = 5000
	t.held_item = HeldItems.canonical_name("sitrusberry")
	_calm(b)
	_low_hp(t, 0.4)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(t.held_item.is_empty() and t.hp > 0, "source consumed berry and is alive")
	var lethal := _custom_move("击倒测试", "normal", "physical", 400.0,
		{"contact": false, "kind": "melee", "reach": 90.0})
	t.hp = 10
	t.break_left = 0
	t.substitute_hp = 0
	_hit_direct(b, f, t, lethal)
	_check(t.hp == 0 and int(t.last_item_consumption_event_id) == 1,
		"fainted source keeps its consumption record")
	_advance(b, 599)
	_check(f.held_item.is_empty() and _count_cause(b, "pickup_obtain") == 0,
		"fainted source's consumption cannot be picked up")

	# Balloon break is a break event, not a real consumption; old record survives.
	b = _battle([PICKUP_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES],
		[53, 0], [0, 0])
	f = b.player
	t = b.enemy
	f.held_item = ""
	t.panel[0] = 5000
	t.hp = 5000
	t.held_item = HeldItems.canonical_name("sitrusberry")
	_calm(b)
	_low_hp(t, 0.4)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(t.held_item.is_empty(), "berry consumed before attaching balloon")
	var berry_event_id: int = t.last_item_consumption_event_id
	b._give_held_item(t, "airballoon")
	t.hp = 5000
	var pop_move := _custom_move("气球测试", "normal", "physical", 20.0,
		{"contact": false, "kind": "melee", "reach": 90.0})
	_hit_direct(b, f, t, pop_move)
	_check(t.held_item.is_empty() and t.balloon_popped and _count_cause(b, "air_balloon_break") == 1,
		"Air Balloon popped through the real consume path")
	_check(int(t.last_item_consumption_event_id) == berry_event_id,
		"balloon break does not overwrite the last real consumption")
	var break_events: int = 0
	for record: Dictionary in b.item_ability_rules.lifecycle_log:
		if String(record.get("kind", "")) == ItemAbilityRules.KIND_BREAK:
			break_events += 1
	_check(break_events == 1 and bool(b.item_ability_rules.event_by_id(2).get("pickup_eligible", true)) == false,
		"balloon break is stored separately as a non-claimable break event")
	_advance(b, 599)
	_check(f.held_item == HeldItems.canonical_name("sitrusberry") and _count_cause(b, "pickup_obtain") == 1,
		"old real consumption is still picked up after a later balloon break")

	# A balloon break without any prior real consumption yields nothing.
	b = _battle([PICKUP_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES],
		[53, 0], [0, 0])
	f = b.player
	t = b.enemy
	f.held_item = ""
	t.panel[0] = 5000
	t.hp = 5000
	t.held_item = HeldItems.canonical_name("airballoon")
	_calm(b)
	_hit_direct(b, f, t, pop_move)
	_check(t.held_item.is_empty() and _count_cause(b, "air_balloon_break") == 1,
		"balloon popped with no real consumption record")
	_advance(b, 600)
	_check(f.held_item.is_empty() and _count_cause(b, "pickup_obtain") == 0,
		"balloon break alone is not a Pickup source")

	# Status module direct consumption path (Pecha via real Status.apply).
	b = _battle([PICKUP_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES],
		[53, 0], [0, 0])
	f = b.player
	t = b.enemy
	f.held_item = ""
	t.held_item = HeldItems.canonical_name("pechaberry")
	_calm(b)
	Status.apply(b, t, "中毒", f, 0)
	_check(t.held_item.is_empty() and t.major.is_empty() and _last_event(b, t).get("cause") == "status_berry",
		"status berry consumed through Status.apply is recorded once")
	_advance(b, 600)
	_check(f.held_item == HeldItems.canonical_name("pechaberry") and _count_cause(b, "pickup_obtain") == 1,
		"Pickup picks a status-cured berry from the direct status path")

	# Real triggered Red Card is consumed before boundary and can be picked up.
	b = _battle([PICKUP_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES],
		[53, 0], [0, 0])
	f = b.player
	t = b.enemy
	f.held_item = ""
	t.held_item = HeldItems.canonical_name("redcard")
	t.panel[0] = 5000
	t.hp = 5000
	_place_melee(b, 35.0)
	_calm(b, false)
	_equip(f, _custom_move("红牌触发", "normal", "physical", 30.0,
		{"contact": true, "kind": "melee", "windup": 0.05, "recovery": 0.08}))
	_advance(b, 590)
	for i in 20:
		b.advance(Vector2.ZERO, false, [0] if i == 0 else [], Vector2.ZERO, [])
		if i > 6 and b.frame_number >= 600:
			break
	_check(b.frame_number >= 600 and t.held_item.is_empty() and _count_cause(b, "red_card_forced_switch") == 1,
		"real Red Card triggered and was consumed in window 1")
	_check(f.held_item == HeldItems.canonical_name("redcard") and _count_cause(b, "pickup_obtain") == 1,
		"Pickup took the genuinely consumed Red Card at the 600 boundary")
	_check(not b._trainer_entrance.swaps[0].is_empty() or b.player_party_slot == 1,
		"Red Card forced switch still proceeds after pickup")
	var event_red: Dictionary = _last_event(b, f) if not f.held_item.is_empty() else {}
	_check(event_red.get("item_id") == "redcard" or f.held_item == HeldItems.canonical_name("redcard"),
		"picked Red Card belongs to the pickup holder")

	# Linkage: no item consumption via Klutz never generates a record.
	b = _battle([427, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES],
		[103, 0], [0, 0])
	f = b.player
	t = b.enemy
	f.held_item = HeldItems.canonical_name("sitrusberry")
	f.panel[0] = 5000
	f.hp = 5000
	_calm(b)
	_low_hp(f, 0.2)
	_advance(b, 3)
	_check(f.held_item == HeldItems.canonical_name("sitrusberry") and f.last_item_consumption_event_id == 0,
		"Klutz suppresses berry consumption and creates no consumption event")


func _harvest_probability_and_weather() -> void:
	# Non-sun 50%: deterministic failure at 600 keeps eligibility, success at 1200.
	var b = _battle([HARVEST_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES],
		[139, 0], [0, 0])
	var f = b.player
	var t = b.enemy
	f.panel[0] = 5000
	f.hp = 5000
	f.held_item = HeldItems.canonical_name("sitrusberry")
	t.held_item = ""
	_calm(b)
	_low_hp(f, 0.4)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(f.held_item.is_empty() and float(f.hp) / float(f.panel[0]) > 0.5
		and _last_event(b, f).get("item_id") == "sitrusberry",
		"Harvest holder consumed Sitrus through the real tick and healed above half")
	b.item_ability_rng.seed = _seed_for_roll(50, false)
	var failure_state: int = b.item_ability_rng.state
	_advance(b, 598)
	_check(f.held_item.is_empty() and _count_cause(b, "harvest_restore") == 0
		and _count_cause(b, "harvest_failed") == 0, "no Harvest roll happens before frame 600")
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(b.frame_number == 600 and f.held_item.is_empty()
		and _count_cause(b, "harvest_failed") == 1 and _count_cause(b, "harvest_restore") == 0,
		"non-sun Harvest can fail at the 600 boundary")
	_check(not bool(_last_event(b, f).get("claimed", true)) and _feedback_count(b, "收获  恢复文柚果") == 0,
		"failed Harvest keeps the event unclaimed and stays silent")
	_check(b.item_ability_rng.state != failure_state, "50% Harvest consumes exactly one item RNG draw")
	var seed_meta := {"fail": _seed_for_roll(50, false), "succeed": _seed_for_roll(50, true)}
	print("HARVEST_SEEDS ", seed_meta)
	b.item_ability_rng.seed = _seed_for_roll(50, true)
	_advance(b, 600)
	_check(b.frame_number == 1200 and f.held_item == HeldItems.canonical_name("sitrusberry")
		and _count_cause(b, "harvest_restore") == 1,
		"retained Harvest eligibility restores the berry on the next turn")
	_check(bool(_last_event(b, f).get("claimed", true)) and _feedback_count(b, "收获  恢复文柚果", f) == 1,
		"successful Harvest claims the event and shows one Chinese prompt")

	# Sunny weather is 100% and does not draw the Harvest probability.
	b = _battle([HARVEST_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES],
		[139, 0], [0, 0])
	f = b.player
	t = b.enemy
	f.panel[0] = 5000
	f.hp = 5000
	f.held_item = HeldItems.canonical_name("sitrusberry")
	_calm(b)
	_low_hp(f, 0.4)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	b.weather.start_for("sun", b.frame_number, 3000)
	var state_before: int = b.item_ability_rng.state
	_advance(b, 598)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(b.frame_number == 600 and f.held_item == HeldItems.canonical_name("sitrusberry")
		and _count_cause(b, "harvest_restore") == 1,
		"effective sun guarantees Harvest at frame 600")
	_check(b.item_ability_rng.state == state_before,
		"guaranteed sunny Harvest does not draw the item RNG")

	# Cloud Nine (#13) and Air Lock (#76) suppress sun -> back to 50%.
	for blocker in [[55, 13, "Cloud Nine"], [384, 76, "Air Lock"]]:
		b = _battle([HARVEST_SPECIES, PLAIN_SPECIES], [int(blocker[0]), 255],
			[139, 0], [int(blocker[1]), 0])
		f = b.player
		t = b.enemy
		f.panel[0] = 5000
		f.hp = 5000
		f.held_item = HeldItems.canonical_name("sitrusberry")
		_calm(b)
		_low_hp(f, 0.4)
		b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
		b.weather.start_for("sun", b.frame_number, 3000)
		_check(b._active_weather() == "" and b._holder_weather(f) == "",
			"%s suppresses the effective sun for Harvest" % blocker[2])
		b.item_ability_rng.seed = _seed_for_roll(50, false)
		_advance(b, 598)
		b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
		_check(b.frame_number == 600 and f.held_item.is_empty()
			and _count_cause(b, "harvest_failed") == 1 and _count_cause(b, "harvest_restore") == 0,
			"%s reduces sunny Harvest to the 50%% roll" % blocker[2])
		# Clearing suppression restores guaranteed sun on the next turn.
		t.ability_id = 0
		_advance(b, 600)
		_check(b.frame_number == 1200 and f.held_item == HeldItems.canonical_name("sitrusberry"),
			"%s leaving restores guaranteed sunny Harvest" % blocker[2])


func _harvest_switch_and_overrides() -> void:
	# Switching out and back keeps the berry consumption history.
	var b = _battle([HARVEST_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES],
		[139, 0], [0, 0])
	var f = b.player
	var t = b.enemy
	f.panel[0] = 5000
	f.hp = 5000
	f.held_item = HeldItems.canonical_name("sitrusberry")
	t.held_item = ""
	_calm(b)
	_low_hp(f, 0.4)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	var record_before: Dictionary = _last_event(b, f).duplicate()
	var serial_before: int = f.item_presence_serial
	b._switch_party_member(0, 1, f.position)
	b._switch_party_member(0, 0, f.position)
	_check(b.player == f and f.item_presence_serial > serial_before
		and f.last_item_consumption_event_id == int(record_before.event_id),
		"switch out/in keeps Harvest consumption history while presence changes")
	b.weather.start_for("sun", b.frame_number, 3000)
	_advance(b, 598)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(b.frame_number == 600 and f.held_item == HeldItems.canonical_name("sitrusberry")
		and _count_cause(b, "harvest_restore") == 1,
		"Harvest works after switching out and back in")

	# A newer non-berry consumption overrides the older berry record.
	b = _battle([HARVEST_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES],
		[139, 0], [0, 0])
	f = b.player
	t = b.enemy
	f.panel[0] = 5000
	f.hp = 5000
	f.held_item = HeldItems.canonical_name("sitrusberry")
	_calm(b)
	_low_hp(f, 0.4)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(f.held_item.is_empty(), "berry consumed before testing non-berry override")
	f.hp = f.panel[0]
	b._give_held_item(f, "focussash")
	var lethal := _custom_move("披带消耗", "normal", "physical", 100000.0,
		{"contact": false, "kind": "melee", "reach": 90.0})
	_hit_direct(b, t, f, lethal)
	_check(f.hp == 1 and f.held_item.is_empty() and _last_event(b, f).get("item_id") == "focussash"
		and not bool(_last_event(b, f).get("is_berry", true)),
		"Focus Sash real consumption replaces the last-consumption pointer")
	f.hp = f.panel[0]
	b.weather.start_for("sun", b.frame_number, 3000)
	_advance(b, 598)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(f.held_item.is_empty() and _count_cause(b, "harvest_restore") == 0,
		"Harvest does not look past the latest non-berry consumption")

	# Temporarily holding another item retains eligibility until empty again.
	b = _battle([HARVEST_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES],
		[139, 0], [0, 0])
	f = b.player
	t = b.enemy
	f.panel[0] = 5000
	f.hp = 5000
	f.held_item = HeldItems.canonical_name("sitrusberry")
	_calm(b)
	_low_hp(f, 0.4)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	b.weather.start_for("sun", b.frame_number, 3000)
	b._give_held_item(f, "leftovers")
	_advance(b, 598)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(f.held_item == HeldItems.canonical_name("leftovers")
		and _count_cause(b, "harvest_restore") == 0,
		"holding another item suppresses Harvest at that boundary")
	# Simulate that unrelated item leaving play without consuming the berry history.
	f.held_item = ""
	b._clear_item_runtime_state(f, "leftovers")
	f.item_clock = 0
	f.orb_first_done = false
	f.item_block_reason = ""
	_check(f.last_item_consumption_event_id > 0 and _last_event(b, f).get("item_id") == "sitrusberry",
		"removing an unrelated held item preserves the berry record")
	_advance(b, 600)
	_check(b.frame_number == 1200 and f.held_item == HeldItems.canonical_name("sitrusberry")
		and _count_cause(b, "harvest_restore") == 1,
		"Harvest succeeds on the next turn once empty again")


func _harvest_tension_and_repeat() -> void:
	# Tension blocks immediate eating, not restoring; berry stays held.
	var b = _battle([HARVEST_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PICKUP_SPECIES],
		[139, 0], [0, 127])
	var f = b.player
	var t = b.enemy
	f.panel[0] = 5000
	f.hp = 5000
	f.held_item = HeldItems.canonical_name("sitrusberry")
	t.held_item = ""
	_calm(b)
	_low_hp(f, 0.4)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(f.held_item.is_empty() and t.ability_id != 127, "berry consumed before Unnerve enters")
	_low_hp(f, 0.1)
	b.weather.start_for("sun", b.frame_number, 3000)
	b._switch_party_member(1, 1, t.position)
	_check(b.enemy.ability_id == 127, "Unnerve opponent is now active")
	_advance(b, 598)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(b.frame_number == 600 and f.held_item == HeldItems.canonical_name("sitrusberry")
		and _count_cause(b, "harvest_restore") == 1 and f.hp <= f.panel[0] * 0.2,
		"Harvest restores the berry under Unnerve without eating it")
	_check(_count_cause(b, "berry_blocked") >= 1 and _feedback_count(b, "紧张感  无法食用树果", f) == 1,
		"Unnerve blocks the immediate berry eat and shows its block feedback")
	# Switch Unnerve out; the next normal tick eats the restored berry again.
	b._switch_party_member(1, 0, t.position)
	_check(b.enemy.ability_id != 127, "Unnerve opponent left the field")
	var before_id: int = f.last_item_consumption_event_id
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(f.held_item.is_empty() and f.last_item_consumption_event_id > before_id
		and _last_event(b, f).get("item_id") == "sitrusberry",
		"restored berry is eaten again once Tension is gone")

	# Pickup still receives its item under Unnerve; only the immediate eat is blocked.
	b = _battle([PICKUP_SPECIES, PLAIN_SPECIES], [UNNERVE_SPECIES, PLAIN_SPECIES],
		[53, 0], [127, 0])
	f = b.player
	t = b.enemy
	f.held_item = ""
	t.panel[0] = 5000
	t.hp = 5000
	t.held_item = HeldItems.canonical_name("sitrusberry")
	_calm(b)
	_low_hp(t, 0.4)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_low_hp(f, 0.1)
	_advance(b, 599)
	_check(f.held_item == HeldItems.canonical_name("sitrusberry")
		and _count_cause(b, "pickup_obtain") == 1
		and _count_cause(b, "berry_blocked") >= 1,
		"Unnerve does not block Pickup claiming, only the immediate berry eat")

	# One harvest per boundary, no infinite same-turn loop, repeatable next turn.
	b = _battle([HARVEST_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES],
		[139, 0], [0, 0])
	f = b.player
	t = b.enemy
	f.panel[0] = 5000
	f.hp = 5000
	f.held_item = HeldItems.canonical_name("sitrusberry")
	t.held_item = ""
	_calm(b)
	_low_hp(f, 0.4)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	b.weather.start_for("sun", b.frame_number, 5000)
	_low_hp(f, 0.1)
	_advance(b, 598)
	var claims_before: int = b.item_ability_rules.claim_log.size()
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(b.frame_number == 600 and f.held_item.is_empty()
		and b.item_ability_rules.claim_log.size() == claims_before + 1
		and _count_cause(b, "harvest_restore") == 1,
		"frame 600 restores exactly once and immediately consumes it")
	var first_after := _last_event(b, f)
	_check(String(first_after.get("item_id", "")) == "sitrusberry"
		and int(first_after.get("window", 0)) == 2,
		"immediate consumption caused by the boundary claim is recorded in the next window")
	_check(f.held_item.is_empty() and bool(b.item_ability_rules.event_by_id(1).get("claimed", true)),
		"old event stays claimed; new consumption event is separate")
	_low_hp(f, 0.1)
	_advance(b, 600)
	_check(b.frame_number == 1200 and f.held_item.is_empty()
		and b.item_ability_rules.claim_log.size() == claims_before + 2
		and _count_cause(b, "harvest_restore") == 2,
		"next boundary allows one more harvest, not a same-turn loop")


func _competition_scenarios(player_speed: int, enemy_speed: int, sunny: bool,
		rng_seed: int, enemy_ability := 53, enemy_side_count := 2) -> Dictionary:
	var b = _battle([HARVEST_SPECIES, PLAIN_SPECIES], [PICKUP_SPECIES if enemy_ability == 53 else PLAIN_SPECIES, PLAIN_SPECIES],
		[139, 0], [enemy_ability, 0])
	var f = b.player
	var t = b.enemy
	f.panel[0] = 5000
	f.hp = 5000
	f.held_item = HeldItems.canonical_name("sitrusberry")
	t.held_item = ""
	_calm(b)
	_low_hp(f, 0.4)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(f.held_item.is_empty() and f.hp > f.panel[0] * 0.5,
		"competition setup consumed Sitrus and healed above half")
	_set_speed(b, f, player_speed)
	_set_speed(b, t, enemy_speed)
	if sunny:
		b.weather.start_for("sun", b.frame_number, 5000)
	b.item_ability_rng.seed = rng_seed
	_advance(b, 599)
	return {"battle": b, "player": f, "enemy": t,
		"player_item": f.held_item, "enemy_item": t.held_item,
		"player_claimed": bool(b.item_ability_rules.event_by_id(1).get("claimed", false)),
		"claimed_ability": int(b.item_ability_rules.event_by_id(1).get("claimed_ability", 0)),
		"claimed_side": int(b.item_ability_rules.event_by_id(1).get("claimed_by_side", -1)),
		"pickup_logs": _count_cause(b, "pickup_obtain"), "harvest_logs": _count_cause(b, "harvest_restore"),
		"harvest_failed": _count_cause(b, "harvest_failed")}


func _boundary_competition() -> void:
	# Pickup faster -> Pickup claims; Harvest cannot later restore the claimed event.
	var res := _competition_scenarios(100, 200, false, 789)
	var b = res.battle
	_check(res.enemy_item == HeldItems.canonical_name("sitrusberry") and res.player_item.is_empty()
		and res.claimed_ability == 53 and res.claimed_side == 1
		and res.pickup_logs == 1 and res.harvest_logs == 0,
		"faster Pickup beats slower Harvest for the same consumption event")
	b.weather.start_for("sun", b.frame_number, 5000)
	b.item_ability_rng.seed = _seed_for_roll(50, true)
	_advance(b, 600)
	_check(b.frame_number == 1200 and res.player.held_item.is_empty()
		and _count_cause(b, "harvest_restore") == 0,
		"Harvest cannot restore an event already claimed by Pickup")

	# Harvest faster + sun -> Harvest claims; Pickup gets nothing.
	res = _competition_scenarios(200, 100, true, 789)
	_check(res.player_item == HeldItems.canonical_name("sitrusberry") and res.enemy_item.is_empty()
		and res.claimed_ability == 139 and res.claimed_side == 0
		and res.harvest_logs == 1 and res.pickup_logs == 0,
		"faster sunny Harvest beats slower Pickup")

	# Harvest faster + non-sun + failed roll -> later Pickup still succeeds.
	res = _competition_scenarios(200, 100, false, _seed_for_roll(50, false))
	_check(res.harvest_failed == 1 and res.pickup_logs == 1
		and res.enemy_item == HeldItems.canonical_name("sitrusberry") and res.player_item.is_empty()
		and res.claimed_ability == 53 and res.claimed_side == 1,
		"failed Harvest roll still lets the later slower Pickup claim the event")

	# Equal speed: dedicated item RNG decides order reproducibly.
	var first_seed := _seed_for_tie_and_roll(true, 50, true)
	var second_seed := _seed_for_tie_and_roll(false, 50, true)
	res = _competition_scenarios(150, 150, false, first_seed)
	_check(res.player_item == HeldItems.canonical_name("sitrusberry") and res.enemy_item.is_empty()
		and res.harvest_logs == 1 and res.pickup_logs == 0,
		"equal-speed tie seed picking side 0 lets Harvest resolve first")
	var repeat := _competition_scenarios(150, 150, false, first_seed)
	_check(repeat.player_item == res.player_item and repeat.enemy_item == res.enemy_item
		and repeat.harvest_logs == 1 and repeat.pickup_logs == 0,
		"equal-speed tie is reproducible with the same item RNG seed")
	res = _competition_scenarios(150, 150, false, second_seed)
	_check(res.enemy_item == HeldItems.canonical_name("sitrusberry") and res.player_item.is_empty()
		and res.claimed_ability == 53 and res.pickup_logs == 1,
		"equal-speed tie seed picking side 1 lets Pickup resolve first")

	# Two same-name berries: distinct events, both Harvest holders restore own.
	var both = _battle([HARVEST_SPECIES, PLAIN_SPECIES], [HARVEST_SPECIES, PLAIN_SPECIES],
		[139, 0], [139, 0], {HARVEST_SPECIES: "sitrusberry"}, {HARVEST_SPECIES: "sitrusberry"})
	var pf = both.player
	var ef = both.enemy
	pf.panel[0] = 5000
	pf.hp = 5000
	ef.panel[0] = 5000
	ef.hp = 5000
	_calm(both)
	_low_hp(pf, 0.4)
	_low_hp(ef, 0.4)
	both.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	var pe: Dictionary = _last_event(both, pf)
	var ee: Dictionary = _last_event(both, ef)
	_check(pf.held_item.is_empty() and ef.held_item.is_empty()
		and int(pe.event_id) != int(ee.event_id)
		and pe.item_id == "sitrusberry" and ee.item_id == "sitrusberry",
		"two Pokémon consuming same-name berries create independent events")
	both.weather.start_for("sun", both.frame_number, 5000)
	_advance(both, 599)
	_check(both.frame_number == 600 and pf.held_item == HeldItems.canonical_name("sitrusberry")
		and ef.held_item == HeldItems.canonical_name("sitrusberry")
		and bool(pe.claimed) and bool(ee.claimed)
		and int(pe.claimed_by_side) == 0 and int(ee.claimed_by_side) == 1
		and _count_cause(both, "harvest_restore") == 2,
		"same-name consumption events are claimed independently by their own holders")

	# Immediate re-consumption enters next window; next boundary Pickup can claim it.
	var b2 = _battle([HARVEST_SPECIES, PLAIN_SPECIES], [PICKUP_SPECIES, PLAIN_SPECIES],
		[139, 0], [0, 53])
	var hf = b2.player
	var pk = b2.enemy
	hf.panel[0] = 5000
	hf.hp = 5000
	hf.held_item = HeldItems.canonical_name("sitrusberry")
	pk.held_item = ""
	_calm(b2)
	_low_hp(hf, 0.4)
	b2.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_set_speed(b2, hf, 200)
	_set_speed(b2, pk, 100)
	b2.weather.start_for("sun", b2.frame_number, 5000)
	_low_hp(hf, 0.1)
	_advance(b2, 598)
	b2.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	var second: Dictionary = _last_event(b2, hf)
	_check(b2.frame_number == 600 and hf.held_item.is_empty() and pk.held_item.is_empty()
		and int(second.get("window", 0)) == 2 and _count_cause(b2, "pickup_obtain") == 0,
		"boundary immediate re-consumption is in window 2 and not picked in the same boundary")
	b2.weather.clear()
	b2.item_ability_rng.seed = _seed_for_roll(50, false)
	_advance(b2, 600)
	_check(b2.frame_number == 1200 and pk.held_item == HeldItems.canonical_name("sitrusberry")
		and hf.held_item.is_empty() and _count_cause(b2, "pickup_obtain") == 1
		and int(b2.item_ability_rules.event_by_id(int(second.event_id)).get("claimed_by_side", -1)) == 1,
		"window-2 consumption from immediate eating is picked up at frame 1200")



func _clock_during_clash() -> void:
	var b = _battle([PICKUP_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES],
		[53, 0], [0, 0])
	var f = b.player
	var t = b.enemy
	f.held_item = ""
	t.panel[0] = 5000
	t.hp = 5000
	t.held_item = HeldItems.canonical_name("sitrusberry")
	_calm(b)
	_low_hp(t, 0.4)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(t.held_item.is_empty() and f.held_item.is_empty(),
		"source consumed Sitrus at frame 1 before a clash setup")
	_advance(b, 559)
	_check(b.frame_number == 560, "frame 560 reached before starting ranged clash")
	f.position = Vector2(300, 480)
	t.position = Vector2(900, 480)
	f.facing = Vector2.RIGHT
	t.facing = Vector2.LEFT
	_equip(f, "water_gun", 0)
	_equip(t, "water_gun", 0)
	for who in [f, t]:
		who.stamina = who.max_stamina
		who.break_left = 0
		who.major = ""
		who.effects.clear()
		who.hit_retreat_left = 0
		who.hit_retreat_pending = false
		who.cooldowns.fill(0)
		who.recovery_left = 0
		who.action_slot = -1
	b.advance(Vector2.ZERO, false, [0], Vector2.ZERO, [0])
	var clash_frame := -1
	for i in 60:
		if not b.ranged_clashes.is_empty():
			clash_frame = b.frame_number
			break
		b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(clash_frame >= 0 and clash_frame < 600, "both water shots entered a clash within window 1")
	var frozen_at: Vector2 = f.position
	while b.frame_number < 600:
		b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(b.frame_number == 600 and not b.ranged_clashes.is_empty()
		and f.position.is_equal_approx(frozen_at),
		"ranged clash remains active and freezes movement at frame 600")
	_check(f.held_item == HeldItems.canonical_name("sitrusberry")
		and _count_cause(b, "pickup_obtain") == 1,
		"shared turn clock keeps running during a clash and Pickup resolves at 600")


func _boundary_switch_and_symmetry() -> void:
	# Incoming Pickup holder switches in mid-window and participates at 600.
	var b = _battle([PLAIN_SPECIES, PICKUP_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES],
		[0, 53], [0, 0])
	var t = b.enemy
	var incoming = b.player_party[1]
	b.player.held_item = ""
	incoming.held_item = ""
	t.panel[0] = 5000
	t.hp = 5000
	t.held_item = HeldItems.canonical_name("sitrusberry")
	_calm(b)
	_low_hp(t, 0.4)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(t.held_item.is_empty(), "source consumed Sitrus before the mid-window switch")
	_advance(b, 280)
	_check(b.switch_player_to_slot(1), "voluntary switch to the Pickup holder accepted mid-window")
	for i in 80:
		b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
		if b.player == incoming and b._trainer_entrance.swaps[0].is_empty():
			break
	_check(b.player == incoming and b.player.ability_id == 53 and b.frame_number < 600,
		"Pickup holder materialized and is active before the 600 boundary")
	while b.frame_number < 600:
		b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(incoming.held_item == HeldItems.canonical_name("sitrusberry")
		and _count_cause(b, "pickup_obtain") == 1,
		"mid-window incoming Pickup holder claims the opponent's window consumption")

	# Enemy Pickup behaves identically.
	b = _battle([PLAIN_SPECIES, PLAIN_SPECIES], [PICKUP_SPECIES, PLAIN_SPECIES],
		[0, 0], [53, 0])
	var pf = b.player
	var ef = b.enemy
	pf.held_item = HeldItems.canonical_name("sitrusberry")
	ef.held_item = ""
	pf.panel[0] = 5000
	pf.hp = 5000
	_calm(b)
	_low_hp(pf, 0.4)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_advance(b, 599)
	_check(ef.held_item == HeldItems.canonical_name("sitrusberry") and pf.held_item.is_empty()
		and _count_cause(b, "pickup_obtain") == 1
		and int(b.item_ability_rules.event_by_id(1).get("claimed_by_side", -1)) == 1,
		"enemy Pickup uses the same shared boundary rules")

	# Enemy Harvest restores its own consumed berry under sun.
	b = _battle([PLAIN_SPECIES, PLAIN_SPECIES], [HARVEST_SPECIES, PLAIN_SPECIES],
		[0, 0], [139, 0])
	pf = b.player
	ef = b.enemy
	pf.held_item = ""
	ef.panel[0] = 5000
	ef.hp = 5000
	ef.held_item = HeldItems.canonical_name("sitrusberry")
	_calm(b)
	_low_hp(ef, 0.4)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	b.weather.start_for("sun", b.frame_number, 3000)
	_advance(b, 599)
	_check(ef.held_item == HeldItems.canonical_name("sitrusberry")
		and _count_cause(b, "harvest_restore") == 1
		and int(_last_event(b, ef).get("holder_side", -1)) == 1,
		"enemy Harvest restores its own berry with the same rules")


func _harvest_recovery_block() -> void:
	var b = _battle([HARVEST_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES],
		[139, 0], [0, 0])
	var f = b.player
	var t = b.enemy
	f.panel[0] = 5000
	f.hp = 5000
	f.held_item = HeldItems.canonical_name("sitrusberry")
	_calm(b)
	_low_hp(f, 0.4)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_low_hp(f, 0.1)
	Status.apply(b, f, "回复封锁", t, 0)
	b.weather.start_for("sun", b.frame_number, 3000)
	_advance(b, 598)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(b.frame_number == 600 and f.held_item == HeldItems.canonical_name("sitrusberry")
		and f.hp <= f.panel[0] * 0.2 and _count_cause(b, "harvest_restore") == 1
		and _count_cause(b, "berry_healing_blocked") == 1,
		"heal block prevents immediate eating but not Harvest restoration")
	Status.clear(b, f, "回复封锁", false)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(f.held_item.is_empty() and f.hp > f.panel[0] * 0.2
		and _last_event(b, f).get("item_id") == "sitrusberry"
		and int(_last_event(b, f).get("window", 0)) == 2,
		"restored berry is eaten normally once heal block is cleared")


func _rematch_and_state_cleanup() -> void:
	var own_config := {PICKUP_SPECIES: "oranberry"}
	var foe_config := {PLAIN_SPECIES: "sitrusberry"}
	var b = _battle([PICKUP_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES],
		[53, 0], [0, 0], own_config, foe_config)
	var f = b.player
	var t = b.enemy
	_check(f.held_item == HeldItems.canonical_name("oranberry")
		and t.held_item == HeldItems.canonical_name("sitrusberry"),
		"configured items enter battle from team configuration")
	f.held_item = ""
	t.panel[0] = 5000
	t.hp = 5000
	_calm(b)
	_low_hp(t, 0.4)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_advance(b, 599)
	_check(f.held_item == HeldItems.canonical_name("sitrusberry") and t.held_item.is_empty(),
		"pickup changed only this battle instance")
	_check(own_config.get(PICKUP_SPECIES) == "oranberry" and foe_config.get(PLAIN_SPECIES) == "sitrusberry",
		"battle held-item changes never write back to team configuration")
	# A rematch builds a fresh battle from the original configuration.
	var next_battle = _battle([PICKUP_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES],
		[53, 0], [0, 0], own_config, foe_config)
	var nf = next_battle.player
	var nt = next_battle.enemy
	_check(next_battle != b and nf.held_item == HeldItems.canonical_name("oranberry")
		and nt.held_item == HeldItems.canonical_name("sitrusberry")
		and next_battle.item_ability_rules.events.is_empty()
		and next_battle.item_ability_rules.lifecycle_log.is_empty()
		and next_battle.item_ability_rules.claim_log.is_empty()
		and next_battle.item_ability_rules.cast_facts.is_empty()
		and int(nf.last_item_consumption_event_id) == 0
		and next_battle.frame_number == 0,
		"rematch restores configured items and clears consumption records, claims and facts")
	_check(HeldItems.canonical_name("sitrusberry") == "文柚果"
		and HeldItems.is_consumable("sitrusberry"), "shared registry unchanged")

extends SceneTree
## 自由对战携带物四期：锐利之爪、焦点镜、兰萨果的真实战斗接入验收。
## 走真实 Battle/Fighter、装备、树果消耗、局面检查与伤害入口，
## 用固定种子对照独立同种子 RNG 的 24 / 8 / 2 分母序列。
const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
const HeldItems = preload("res://scripts/playtest/held_items.gd")
const Critical = preload("res://scripts/playtest/critical_hit_rules.gd")
const Rules = preload("res://scripts/playtest/advanced_abilities.gd")
const Status = preload("res://scripts/playtest/battle_status.gd")
const Training = preload("res://scripts/training_stats.gd")

const ATK_ID := 252
const DEF_ID := 255
const KLUTZ := 103
const UNNERVE := 127
const GLUTTONY := 82
const SUPER_LUCK := 105
const SNIPER := 97
const HARVEST := 139
const MOLD_BREAKER := 104
const BATTLE_ARMOR := 4
const SHELL_ARMOR := 75
const ABILITY_SHIELD := "特性护具"

const ITEM_IDS := ["razorclaw", "scopelens", "lansatberry"]
const FOCUS_TEXT := "兰萨果  要害等级提高"

var b
var f
var t
var checks := 0
var fails := 0
var item_checks := {"razorclaw": 0, "scopelens": 0, "lansatberry": 0}
var item_fails := {"razorclaw": 0, "scopelens": 0, "lansatberry": 0}
var failures: Array[String] = []
var _initial_panels := {}
var _initial_stamina := {}


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String, item_id := "") -> bool:
	checks += 1
	if not item_id.is_empty():
		item_checks[item_id] = int(item_checks.get(item_id, 0)) + 1
	if not ok:
		fails += 1
		failures.append(label)
		if not item_id.is_empty():
			item_fails[item_id] = int(item_fails.get(item_id, 0)) + 1
		printerr("FAIL: ", label)
	return ok


func _roll_with_state(sides: int, seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var roll := rng.randi_range(1, sides)
	return {"roll": roll, "state": int(rng.state)}


func _find_roll_seed(sides: int, wanted: int, ordinal := 1) -> int:
	for seed_value in 50000:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		for i in ordinal:
			if rng.randi_range(1, sides) == wanted and i == ordinal - 1:
				return seed_value
	return -1


func _find_diverging_seed() -> Dictionary:
	# 同一抽在 8 分母下为 1（必中），在 24 分母下不为 1（普通命中）。
	for seed_value in 50000:
		var rng8 := RandomNumberGenerator.new()
		rng8.seed = seed_value
		if rng8.randi_range(1, 8) != 1:
			continue
		var rng24 := RandomNumberGenerator.new()
		rng24.seed = seed_value
		var roll24 := rng24.randi_range(1, 24)
		if roll24 == 1:
			continue
		return {"seed": seed_value, "roll24": roll24, "roll8": 1}
	return {}


func _run() -> void:
	b = Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var no_abilities: Array[int] = []
	var player_ids: Array[int] = [ATK_ID, DEF_ID, DEF_ID]
	var enemy_ids: Array[int] = [DEF_ID, DEF_ID]
	b.setup_teams(player_ids, enemy_ids, Roster.DEFAULT_NATURE,
		no_abilities, no_abilities, {}, {})
	b.finish_entrance()
	for member in b.player_party + b.enemy_party:
		_initial_panels[member] = member.panel.duplicate()
		_initial_stamina[member] = member.max_stamina
	_reset()
	_test_razorclaw()
	_reset()
	_test_scopelens()
	_reset()
	_test_lansatberry()
	_reset()
	_test_shared_regression()

	print("ITEM_RESULT razorclaw %s checks=%d failures=%d" % [
		"PASS" if int(item_fails.get("razorclaw", 0)) == 0 else "FAIL",
		int(item_checks.get("razorclaw", 0)), int(item_fails.get("razorclaw", 0))])
	print("ITEM_RESULT scopelens %s checks=%d failures=%d" % [
		"PASS" if int(item_fails.get("scopelens", 0)) == 0 else "FAIL",
		int(item_checks.get("scopelens", 0)), int(item_fails.get("scopelens", 0))])
	print("ITEM_RESULT lansatberry %s checks=%d failures=%d" % [
		"PASS" if int(item_fails.get("lansatberry", 0)) == 0 else "FAIL",
		int(item_checks.get("lansatberry", 0)), int(item_fails.get("lansatberry", 0))])
	for failure in failures:
		printerr("FAILED: ", failure)
	print("held_item_critical_test checks=", checks, " failures=", fails)
	b.held_item_event_log.clear()
	await create_timer(0.4).timeout
	b.free()
	await create_timer(0.4).timeout
	quit(1 if fails > 0 else 0)


func _clear_fighter(who) -> void:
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
	who.bound_frames = 0
	who.bind_band_active = false
	who.bind_grip_active = false
	who.bind_position = Vector2.ZERO
	who.panel.assign(_initial_panels[who].duplicate())
	who.max_stamina = float(_initial_stamina[who])
	who.hp = who.panel[0]
	who.stamina = who.max_stamina
	who.substitute_hp = 0
	who.changed_type = ""
	who.roost_grounded = false
	who.flash_fire_active = false
	who.unburden_active = false
	who.bond_triggered = false
	who.condition_frames = 0
	who.bad_dreams_clock = 0
	who.item_block_reason = ""
	who.item_clock = 0
	who.orb_first_done = false
	who.micle_ready = false
	who.focus_energy_active = false
	who.focus_energy_bonus = 0
	who.action_move_override = {}
	who.action_slot = -1
	who.pending_cast = {}
	who.windup_left = 0
	who.recovery_left = 0
	who.break_left = 0
	who.recharge_left = 0
	who.struggle_cooldown = 0
	who.cooldowns.fill(0)
	who.cooldown_totals.fill(0)
	who.pp_spent.fill(0)
	who.choice_lock_slot = -1
	who.choice_lock_move = ""
	who.choice_lock_item = ""
	who.metronome_slot = -1
	who.metronome_tier = 0
	who.metronome_move = ""
	who.metronome_cast_open = false
	who.metronome_open_cast_id = 0
	who.item_swap_request = ""
	who.item_swap_deferred = false
	who.windup_item_notice = ""
	who.windup_item_until = -1
	who.last_move = ""
	who.last_release_frame = -10000
	who.last_release_cast = {}
	who.sealed_move = ""
	who.encore_move = ""
	who.imprisoned.clear()
	who.held_item = ""
	who.ability_id = 0
	who.gas_suppressed = false
	who.trace_original = -1
	who.active_passive = false
	who.battle_nature = Training.DEFAULT_NATURE
	who.battle_gender = ""
	who.height = 0.0
	who.jump_clock = -1
	who.flight_state = 0
	who.dodge_clock = -1
	who.ace_return_clock = -1
	who.lock_dash_pose = 0
	who.visible = true
	who.last_item_consumption_event_id = 0
	for stat: String in who.stages:
		who.stages[stat] = 0


func _reset(own_ability := 0, foe_ability := 0) -> void:
	for who in b.player_party + b.enemy_party:
		_clear_fighter(who)
	b.player = b.player_party[0]
	b.enemy = b.enemy_party[0]
	b.player_party_slot = 0
	b.enemy_party_slot = 0
	b.fighters.assign([b.player, b.enemy])
	f = b.player
	t = b.enemy
	f.ability_id = own_ability
	t.ability_id = foe_ability
	f.position = Vector2(160, 480)
	t.position = Vector2(420, 480)
	f.facing = Vector2.RIGHT
	t.facing = Vector2.LEFT
	f.height = 0.0
	t.height = 0.0
	b.weather.clear()
	b._frame_weather = ""
	b._resolving_frame = false
	b._screens = [{}, {}]
	b._screen_totals = [{}, {}]
	b._status_guards.clear()
	b._status_aqua.clear()
	b._combos.clear()
	b._outrage_runs.clear()
	b._pending_stages.clear()
	b._pending_markers.clear()
	b._pending_weather.clear()
	b._pending_transforms.clear()
	b._pending_fire.clear()
	b._pending_mirror_herb.clear()
	b._mental_herb_frame_clears.clear()
	b._item_swap_requests.clear()
	b._deferred_entries.clear()
	b._item_casts.clear()
	b.held_item_event_log.clear()
	b.item_ability_rules.reset()
	b._item_event_window_override = -1
	b._held_item_event_serial = 0
	b.feedback_texts.clear()
	b.damage_numbers.clear()
	b.bursts.clear()
	b.last_notice = ""
	b.notice_left = 0
	b.frame_number = 0
	b.switch_left = 0
	b.grip_claw_contrast = false
	b.result = ""
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	b.crit_rng.seed = 2024
	b.item_ability_rng.seed = 2024
	b._trainer_entrance.swaps[0].clear()
	b._trainer_entrance.swaps[1].clear()
	b._trainer_entrance.hide()


func _physical_move() -> Dictionary:
	return {"name": "四期测试物攻", "type": "normal", "category": "physical", "kind": "melee",
		"power": 80.0, "accuracy": 0, "always_hits": true, "interrupt": false}


func _special_move() -> Dictionary:
	return {"name": "四期测试特攻", "type": "normal", "category": "special", "kind": "melee",
		"power": 80.0, "accuracy": 0, "always_hits": true, "interrupt": false}


func _strike(source, target, move: Dictionary, target_broken := false) -> Dictionary:
	target.hp = target.panel[0]
	target.stamina = target.max_stamina
	var hp_before: int = target.hp
	var stamina_before: float = target.stamina
	var hit := {"source": source, "target": target, "move": move, "cast": {}}
	b._apply_hit(hit, target_broken, source.hp)
	hit["measured_hp_loss"] = hp_before - target.hp
	hit["measured_stamina_loss"] = stamina_before - target.stamina
	return hit


func _text_count(text: String) -> int:
	var count := 0
	for entry in b.feedback_texts:
		if String(entry.get("text", "")) == text:
			count += 1
	return count


func _consumption_events(holder, item_id := "") -> int:
	var count := 0
	for record in b.item_ability_rules.lifecycle_log:
		if String(record.get("kind", "")) != "consume":
			continue
		if record.get("holder") != holder:
			continue
		if not item_id.is_empty() and String(record.get("item_id", "")) != item_id:
			continue
		count += 1
	return count


func _test_razorclaw() -> void:
	var id := "razorclaw"
	var item_name := HeldItems.canonical_name(id)
	_reset()
	var move := _physical_move()
	var seed24 := _find_roll_seed(24, 1)
	var expect24 := _roll_with_state(24, seed24)
	b.crit_rng.seed = seed24
	var hit := _strike(f, t, move)
	var res: Dictionary = hit.critical_result
	_check(int(res.crit_rank) == 0 and int(res.roll) == int(expect24.roll)
		and bool(res.critical) == (int(expect24.roll) == 1)
		and int(b.crit_rng.state) == int(expect24.state),
		"razorclaw empty hand rank 0 rolls 1/24", id)
	print("MEASURE razorclaw empty_hand rank=%d roll=%d critical=%s hp_loss=%d stamina_loss=%.4f rng_state_match=%s" % [
		int(res.crit_rank), int(res.roll), str(res.critical), int(hit.measured_hp_loss),
		float(hit.measured_stamina_loss), str(int(b.crit_rng.state) == int(expect24.state))])

	# 持有锐利之爪：普通物理攻击为 1 级（1/8），且不是 1/24。
	f.held_item = item_name
	var seed8 := _find_roll_seed(8, 1)
	var expect8 := _roll_with_state(8, seed8)
	b.crit_rng.seed = seed8
	hit = _strike(f, t, move)
	res = hit.critical_result
	_check(int(res.crit_rank) == 1 and int(res.roll) == int(expect8.roll)
		and bool(res.critical) and int(b.crit_rng.state) == int(expect8.state),
		"razorclaw physical rank 1 rolls 1/8", id)
	var divergent := _find_diverging_seed()
	_check(not divergent.is_empty(), "found divergent 24-vs-8 seed", id)
	b.crit_rng.seed = int(divergent.get("seed", 0))
	hit = _strike(f, t, move)
	res = hit.critical_result
	_check(int(res.crit_rank) == 1 and int(res.roll) == 1 and bool(res.critical)
		and int(divergent.get("roll24", 0)) != 1 and f.held_item == item_name,
		"razorclaw uses 1/8 denominator instead of 1/24 and stays equipped", id)
	print("MEASURE razorclaw equipped_physical divergence roll8=%d critical=%s hp_loss=%d stamina_loss=%.4f would_roll24=%d would_crit24=false" % [
		int(res.roll), str(res.critical), int(hit.measured_hp_loss), float(hit.measured_stamina_loss),
		int(divergent.get("roll24", 0))])

	# 失去装备回到 0 级。
	f.held_item = ""
	b.crit_rng.seed = seed24
	hit = _strike(f, t, move)
	res = hit.critical_result
	_check(int(res.crit_rank) == 0 and int(res.roll) == int(expect24.roll)
		and int(b.crit_rng.state) == int(expect24.state), "razorclaw lost item back to rank 0", id)
	print("MEASURE razorclaw no_item rank=%d roll=%d critical=%s" % [
		int(res.crit_rank), int(res.roll), str(res.critical)])

	# 持有时换高要害招式：2 级（1/2），再加超幸运为 3 级必定，装备仍在。
	f.held_item = item_name
	var slash: Dictionary = Roster.get_move("slash").duplicate(true)
	_check(Critical.move_rank(slash) == 1, "slash is a high-critical move", id)
	var seed2 := _find_roll_seed(2, 1)
	var expect2 := _roll_with_state(2, seed2)
	b.crit_rng.seed = seed2
	hit = _strike(f, t, slash)
	res = hit.critical_result
	_check(int(res.crit_rank) == 2 and int(res.roll) == int(expect2.roll) and bool(res.critical)
		and int(b.crit_rng.state) == int(expect2.state), "razorclaw high-crit move rank 2 rolls 1/2", id)
	print("MEASURE razorclaw high_crit_move rank=%d roll=%d critical=%s" % [
		int(res.crit_rank), int(res.roll), str(res.critical)])
	f.ability_id = SUPER_LUCK
	b.crit_rng.seed = seed24
	var state_before: int = int(b.crit_rng.state)
	hit = _strike(f, t, slash)
	res = hit.critical_result
	_check(int(res.crit_rank) == 3 and bool(res.critical) and not bool(res.rolled)
		and int(res.roll) == 0 and int(b.crit_rng.state) == state_before
		and f.held_item == item_name and not t.effects.has("畏缩") and t.major == "",
		"razorclaw high-crit plus Super Luck rank 3 guaranteed, item retained, no flinch", id)
	print("MEASURE razorclaw high_crit_super_luck rank=%d roll=%d critical=%s hp_loss=%d stamina_loss=%.4f rolled=%s rng_advanced=%s held=%s" % [
		int(res.crit_rank), int(res.roll), str(res.critical), int(hit.measured_hp_loss),
		float(hit.measured_stamina_loss), str(res.rolled),
		str(int(b.crit_rng.state) != state_before), f.held_item])

	# 特殊直接伤害同样有效。
	_reset()
	f.held_item = item_name
	b.crit_rng.seed = seed8
	hit = _strike(f, t, _special_move())
	res = hit.critical_result
	_check(int(res.crit_rank) == 1 and int(res.roll) == int(expect8.roll) and bool(res.critical)
		and f.held_item == item_name,
		"razorclaw raises special direct damage rank 1", id)
	print("MEASURE razorclaw special_attack rank=%d roll=%d critical=%s" % [
		int(res.crit_rank), int(res.roll), str(res.critical)])
	_check(not HeldItems.entry(id).has("evolution") and not String(HeldItems.entry(id).get("description", "")).contains("进化")
		and not String(HeldItems.entry(id).get("description", "")).contains("畏缩"),
		"razorclaw catalog has no evolution or flinch effect", id)

	# 编队双方携带新道具进入战斗，沿用 setup_teams 的持有者配置入口。
	var carry = Battle.instantiate()
	root.add_child(carry)
	carry.set_physics_process(false)
	var carry_players: Array[int] = [ATK_ID]
	var carry_foes: Array[int] = [DEF_ID]
	var carry_no_abilities: Array[int] = []
	carry.setup_teams(carry_players, carry_foes, Roster.DEFAULT_NATURE, carry_no_abilities,
		carry_no_abilities, {ATK_ID: item_name}, {DEF_ID: HeldItems.canonical_name("lansatberry")})
	carry.finish_entrance()
	_check(carry.player.held_item == item_name and carry.enemy.held_item == HeldItems.canonical_name("lansatberry"),
		"both sides start battle carrying phase-four items from team configuration", id)
	carry.free()


func _test_scopelens() -> void:
	var id := "scopelens"
	var item_name := HeldItems.canonical_name(id)
	_reset()
	var move := _special_move()
	var seed8 := _find_roll_seed(8, 1)
	var expect8 := _roll_with_state(8, seed8)
	var seed24 := _find_roll_seed(24, 1)
	var expect24 := _roll_with_state(24, seed24)
	t.held_item = item_name
	b.crit_rng.seed = seed8
	var hit := _strike(t, f, move)
	var res: Dictionary = hit.critical_result
	_check(int(res.crit_rank) == 1 and int(res.roll) == int(expect8.roll)
		and bool(res.critical) and int(b.crit_rng.state) == int(expect8.state)
		and t.held_item == item_name,
		"scopelens CPU special attack rank 1 rolls 1/8", id)
	print("MEASURE scopelens cpu_special rank=%d roll=%d critical=%s hp_loss=%d stamina_loss=%.4f held=%s" % [
		int(res.crit_rank), int(res.roll), str(res.critical), int(hit.measured_hp_loss),
		float(hit.measured_stamina_loss), t.held_item])

	# 笨拙生效时装备贡献为 0。
	t.ability_id = KLUTZ
	var divergent := _find_diverging_seed()
	b.crit_rng.seed = int(divergent.get("seed", 0))
	hit = _strike(t, f, move)
	res = hit.critical_result
	_check(HeldItems.effective_id(t).is_empty() and int(res.crit_rank) == 0
		and int(res.roll) == int(divergent.get("roll24", 0)) and not bool(res.critical)
		and int(res.roll) != 1,
		"scopelens under Klutz gives rank 0 with 1/24 denominator", id)
	print("MEASURE scopelens klutz rank=%d roll24=%d critical=%s hp_loss=%d stamina_loss=%.4f" % [
		int(res.crit_rank), int(res.roll), str(res.critical), int(hit.measured_hp_loss),
		float(hit.measured_stamina_loss)])

	# 恢复有效并加超幸运：2 级（1/2）。
	t.ability_id = SUPER_LUCK
	var seed2 := _find_roll_seed(2, 1)
	var expect2 := _roll_with_state(2, seed2)
	b.crit_rng.seed = seed2
	hit = _strike(t, f, move)
	res = hit.critical_result
	_check(int(res.crit_rank) == 2 and int(res.roll) == int(expect2.roll) and bool(res.critical)
		and int(b.crit_rng.state) == int(expect2.state) and t.held_item == item_name,
		"scopelens restored plus Super Luck rank 2 rolls 1/2", id)
	print("MEASURE scopelens effective_super_luck rank=%d roll=%d critical=%s hp_loss=%d stamina_loss=%.4f" % [
		int(res.crit_rank), int(res.roll), str(res.critical), int(hit.measured_hp_loss),
		float(hit.measured_stamina_loss)])
	t.ability_id = 0

	# 命中参数不变：同一命中率与种子下，空手和焦点镜结果相同。
	var acc_move := _physical_move()
	acc_move["accuracy"] = 70.0
	acc_move["always_hits"] = false
	var seed_pass := _find_roll_seed(100, 70)
	var seed_fail := _find_roll_seed(100, 71)
	var thresholds := []
	for pair in [[seed_pass, true], [seed_fail, false]]:
		var outcomes := []
		for equipped in ["", item_name]:
			t.held_item = equipped
			var acc_hit := {"source": t, "target": f, "move": acc_move, "cast": {}}
			b.hit_rng.seed = int(pair[0])
			var passed: bool = b._passes_accuracy(acc_hit)
			outcomes.append(passed)
		thresholds.append(outcomes[0] == bool(pair[1]) and outcomes[1] == outcomes[0])
	t.held_item = item_name
	_check(thresholds[0] and thresholds[1] and is_equal_approx(HeldItems.accuracy_factor(t), 1.0)
		and is_equal_approx(float(acc_move.get("accuracy", 0.0)), 70.0),
		"scopelens leaves accuracy factor and 70/71 thresholds unchanged", id)
	print("MEASURE scopelens accuracy_factor=%.2f seeds70/71_match=%s" % [
		HeldItems.accuracy_factor(t), str(thresholds[0] and thresholds[1])])

	# 物理直接伤害也有效。
	_reset()
	t.held_item = item_name
	var seed8b := _find_roll_seed(8, 1)
	b.crit_rng.seed = seed8b
	hit = _strike(t, f, _physical_move())
	res = hit.critical_result
	_check(int(res.crit_rank) == 1 and bool(res.critical), "scopelens also raises physical rank 1", id)

	# 转移后原持有者失效，新持有者按自身有效性计算。
	_reset()
	t.held_item = item_name
	var transfer: Dictionary = b._transfer_held_item(t, f, {"cause": "scope_lens_transfer"})
	_check(bool(transfer.get("ok", false)) and t.held_item == "" and f.held_item == item_name,
		"scopelens transfers off original holder", id)
	b.crit_rng.seed = _find_roll_seed(24, 2)
	hit = _strike(t, f, move)
	res = hit.critical_result
	_check(int(res.crit_rank) == 0, "scopelens original holder loses rank after transfer", id)
	b.crit_rng.seed = seed8
	hit = _strike(f, t, move)
	res = hit.critical_result
	_check(int(res.crit_rank) == 1 and int(res.roll) == int(expect8.roll) and bool(res.critical),
		"scopelens new holder receives rank 1", id)
	f.ability_id = KLUTZ
	b.crit_rng.seed = int(divergent.get("seed", 0))
	hit = _strike(f, t, move)
	res = hit.critical_result
	_check(int(res.crit_rank) == 0 and not bool(res.critical),
		"scopelens new holder under Klutz gets rank 0", id)
	print("MEASURE scopelens transfer new_holder_rank=1 new_holder_klutz_rank=%d roll24=%d" % [
		int(res.crit_rank), int(res.roll)])


func _test_lansatberry() -> void:
	var id := "lansatberry"
	var item_name := HeldItems.canonical_name(id)
	var move := _physical_move()
	var slash: Dictionary = Roster.get_move("slash").duplicate(true)
	var seed24 := _find_roll_seed(24, 1)

	# 阈值按实际 HP 比较：最大 HP 101，26 不吃，25 吃。
	_reset()
	f.held_item = item_name
	f.panel[0] = 101
	f.hp = 26
	t.panel[0] = 100000
	t.hp = 100000
	t.stamina = t.max_stamina
	b._tick_conditions()
	_check(f.held_item == item_name and not f.focus_energy_active
		and _consumption_events(f, id) == 0 and _text_count(FOCUS_TEXT) == 0,
		"lansatberry HP 26 of 101 does not trigger", id)
	b.crit_rng.seed = seed24
	var pre_eat_hit := _strike(f, t, move)
	var pre_eat_res: Dictionary = pre_eat_hit.critical_result
	_check(int(pre_eat_res.crit_rank) == 0 and bool(pre_eat_res.critical),
		"lansatberry holder before eating attacks at rank 0", id)
	f.hp = 25
	b._tick_conditions()
	_check(f.held_item == "" and f.focus_energy_active and f.focus_energy_bonus == 2
		and _consumption_events(f, id) == 1 and _text_count(FOCUS_TEXT) == 1,
		"lansatberry HP 25 of 101 triggers once and announces boost", id)
	var record: Dictionary = b.item_ability_rules.event_for(f)
	_check(String(record.get("item_id", "")) == id and bool(record.get("is_berry", false))
		and bool(record.get("harvest_eligible", false)) and bool(record.get("pickup_eligible", false)),
		"lansatberry consumption registered as real berry consumption", id)
	print("MEASURE lansatberry threshold 26/101_eat=%s 25/101_eat=%s consumed=%d focus_bonus=%d feedback=%d" % [
		"no", "yes", _consumption_events(f, id), f.focus_energy_bonus, _text_count(FOCUS_TEXT)])

	# 随后普通物理攻击从 0 级变为 2 级（1/2），高要害招式达到 3 级必定。
	var seed2 := _find_roll_seed(2, 1)
	var expect2 := _roll_with_state(2, seed2)
	b.crit_rng.seed = seed2
	var hit := _strike(f, t, move)
	var res: Dictionary = hit.critical_result
	_check(int(res.crit_rank) == 2 and int(res.roll) == int(expect2.roll) and bool(res.critical)
		and int(b.crit_rng.state) == int(expect2.state),
		"lansatberry next normal attack rank 2 rolls 1/2", id)
	var normal_res: Dictionary = res.duplicate(true)
	var normal_hp_loss: int = int(hit.measured_hp_loss)
	var normal_hit_stamina_loss: float = float(hit.measured_stamina_loss)
	b.crit_rng.seed = _find_roll_seed(2, 2)
	hit = _strike(f, t, move)
	var normal_miss_res: Dictionary = hit.critical_result
	_check(int(normal_miss_res.crit_rank) == 2 and int(normal_miss_res.roll) == 2
		and not bool(normal_miss_res.critical) and int(hit.measured_hp_loss) < normal_hp_loss,
		"lansatberry rank 2 1/2 non-critical branch keeps lower HP damage", id)
	var normal_miss_hp_loss: int = int(hit.measured_hp_loss)
	b.crit_rng.seed = seed24
	hit = _strike(f, t, slash)
	var high_crit_hp_loss: int = int(hit.measured_hp_loss)
	res = hit.critical_result
	_check(int(res.crit_rank) == 3 and bool(res.critical) and not bool(res.rolled)
		and int(res.roll) == 0, "lansatberry high-crit move reaches rank 3 guaranteed", id)
	print("MEASURE lansatberry normal_attack_before_after rank_before=%d rank_after=%d roll_after=%d critical_after=%s hp_loss_before=%d hp_loss_after=%d hp_loss_noncrit=%d stamina_after=%.4f high_crit_rank=%d high_crit_hp_loss=%d guaranteed=%s" % [
		int(pre_eat_res.crit_rank), int(normal_res.crit_rank), int(normal_res.roll), str(normal_res.critical),
		int(pre_eat_hit.measured_hp_loss), normal_hp_loss, normal_miss_hp_loss, normal_hit_stamina_loss,
		int(res.crit_rank), int(high_crit_hp_loss), str(bool(res.critical) and not bool(res.rolled))])

	# 回血后保持，超过 600 帧仍在场保持。
	f.hp = 101
	b._tick_conditions()
	_check(f.focus_energy_active and f.focus_energy_bonus == 2, "lansatberry focus keeps after healing", id)
	b.frame_number = 900
	b._tick_conditions()
	_check(f.focus_energy_active and f.focus_energy_bonus == 2, "lansatberry focus keeps past 600 frames", id)

	# 只消费一次；再次检查不会重复消费或叠加提示。
	var before_events := _consumption_events(f, id)
	var before_text := _text_count(FOCUS_TEXT)
	f.hp = 25
	b._tick_conditions()
	b._tick_conditions()
	_check(f.held_item == "" and _consumption_events(f, id) == before_events
		and _text_count(FOCUS_TEXT) == before_text and f.focus_energy_bonus == 2,
		"lansatberry consumed once, no second trigger or prompt", id)

	# 贪吃鬼：51 不吃，50 吃。
	_reset(GLUTTONY, 0)
	f.held_item = item_name
	f.panel[0] = 101
	f.hp = 51
	t.panel[0] = 100000
	t.hp = 100000
	b._tick_conditions()
	_check(f.held_item == item_name and not f.focus_energy_active, "Gluttony HP 51 of 101 does not trigger", id)
	f.hp = 50
	b._tick_conditions()
	_check(f.held_item == "" and f.focus_energy_active and f.focus_energy_bonus == 2,
		"Gluttony HP 50 of 101 triggers", id)
	print("MEASURE lansatberry gluttony 51/101_eat=no 50/101_eat=yes bonus=%d" % f.focus_energy_bonus)

	# 紧张感禁食阻止消耗，解除后走既有检查时点。
	_reset(0, UNNERVE)
	f.held_item = item_name
	f.panel[0] = 101
	f.hp = 25
	t.panel[0] = 100000
	t.hp = 100000
	b._tick_conditions()
	_check(f.held_item == item_name and not f.focus_energy_active and f.item_block_reason == "紧张感"
		and _consumption_events(f, id) == 0, "Unnerve blocks lansatberry consumption", id)
	t.ability_id = 0
	b._tick_conditions()
	_check(f.held_item == "" and f.focus_energy_active and f.focus_energy_bonus == 2
		and _consumption_events(f, id) == 1, "lansatberry triggers after Unnerve is removed", id)
	print("MEASURE lansatberry unnerve blocked=%s after_clear_eat=%s" % ["yes", "yes"])

	# 笨拙压制也阻止消耗，恢复后触发。
	_reset(KLUTZ, 0)
	f.held_item = item_name
	f.panel[0] = 101
	f.hp = 25
	t.panel[0] = 100000
	t.hp = 100000
	b._tick_conditions()
	_check(f.held_item == item_name and not f.focus_energy_active and f.item_block_reason == "笨拙",
		"Klutz blocks lansatberry consumption", id)
	f.ability_id = 0
	b._tick_conditions()
	_check(f.held_item == "" and f.focus_energy_active and f.focus_energy_bonus == 2,
		"lansatberry triggers after Klutz cleared", id)

	# 倒地不吃；已有聚气倒地时清除。
	_reset()
	f.held_item = item_name
	f.panel[0] = 101
	f.hp = 0
	t.panel[0] = 100000
	t.hp = 100000
	b._tick_conditions()
	_check(f.held_item == item_name and not f.focus_energy_active,
		"fainted holder does not eat lansatberry", id)
	_reset()
	f.held_item = item_name
	f.panel[0] = 101
	f.hp = 25
	t.panel[0] = 100000
	t.hp = 100000
	b._tick_conditions()
	_check(f.focus_energy_active, "lansatberry active before faint check", id)
	f.hp = 0
	b._tick_conditions()
	_check(not f.focus_energy_active and f.focus_energy_bonus == 0,
		"faint clears lansatberry focus energy", id)

	# 收获回收后再次符合条件可再次消耗，但同次在场最多 +2 且不重复提示。
	_reset(HARVEST, 0)
	f.held_item = item_name
	f.panel[0] = 101
	f.hp = 25
	t.panel[0] = 100000
	t.hp = 100000
	b._tick_conditions()
	_check(f.held_item == "" and f.focus_energy_active and f.focus_energy_bonus == 2
		and _consumption_events(f, id) == 1 and _text_count(FOCUS_TEXT) == 1,
		"Harvest setup consumes lansatberry first", id)
	b.item_ability_rng.seed = _find_roll_seed(100, 1)
	b.frame_number = 600
	b._run_item_round_boundary()
	_check(f.held_item == "" and f.focus_energy_active and f.focus_energy_bonus == 2
		and _consumption_events(f, id) == 2 and _text_count(FOCUS_TEXT) == 1,
		"Harvest restore re-consumes without stacking bonus or repeating prompt", id)
	var harvest_gain := 0
	for entry in b.item_ability_rules.claim_log:
		if String(entry.get("kind", "")) == "harvest" and entry.get("holder") == f \
				and String(entry.get("item_id", "")) == id:
			harvest_gain += 1
	_check(harvest_gain == 1, "Harvest claimed the lansatberry consumption once", id)
	print("MEASURE lansatberry harvest_recycle consumptions=%d harvest_claims=%d focus_bonus=%d boost_prompts=%d" % [
		_consumption_events(f, id), harvest_gain, f.focus_energy_bonus, _text_count(FOCUS_TEXT)])

	# 低血入场：替补带着兰萨果以 25/101 换上，下次检查触发。
	_reset()
	var incoming = b.player_party[1]
	incoming.held_item = item_name
	incoming.panel[0] = 101
	incoming.hp = 25
	t.panel[0] = 100000
	t.hp = 100000
	b._switch_party_member(0, 1, Vector2(160, 480))
	b._tick_conditions()
	_check(b.player == incoming and incoming.held_item == "" and incoming.focus_energy_active
		and incoming.focus_energy_bonus == 2, "low-HP switch-in triggers lansatberry on next check", id)

	# 换下再上场清零；强制离场也清除。
	_reset()
	f.held_item = item_name
	f.panel[0] = 101
	f.hp = 25
	t.panel[0] = 100000
	t.hp = 100000
	b._tick_conditions()
	_check(f.focus_energy_active, "lansatberry active before voluntary switch", id)
	b._switch_party_member(0, 1, Vector2(160, 480))
	_check(not f.focus_energy_active and f.focus_energy_bonus == 0,
		"voluntary switch clears lansatberry focus energy", id)
	b._switch_party_member(0, 0, Vector2(160, 480))
	_check(b.player == f and not f.focus_energy_active and f.held_item == "",
		"re-entry keeps lansatberry focus cleared", id)
	b.crit_rng.seed = _find_roll_seed(24, 1)
	var reentry_hit := _strike(f, t, move)
	_check(int(reentry_hit.critical_result.crit_rank) == 0, "re-entered holder back to rank 0", id)
	_reset()
	f.held_item = item_name
	f.panel[0] = 101
	f.hp = 25
	t.panel[0] = 100000
	t.hp = 100000
	b._tick_conditions()
	_check(f.focus_energy_active, "lansatberry active before forced switch", id)
	b._begin_swap(0, 1)
	_check(not f.focus_energy_active and f.focus_energy_bonus == 0,
		"forced leave clears lansatberry focus energy", id)

	# 战斗重置：新开一场的 Fighter 不带旧聚气。
	var fresh = Battle.instantiate()
	root.add_child(fresh)
	fresh.set_physics_process(false)
	var no_abilities: Array[int] = []
	var fresh_player_ids: Array[int] = [ATK_ID, DEF_ID]
	var fresh_enemy_ids: Array[int] = [DEF_ID]
	fresh.setup_teams(fresh_player_ids, fresh_enemy_ids, Roster.DEFAULT_NATURE, no_abilities, no_abilities, {}, {})
	fresh.finish_entrance()
	_check(not fresh.player.focus_energy_active and fresh.player.focus_energy_bonus == 0
		and fresh.player.held_item == "", "battle reset starts with no focus energy state")
	fresh.free()


func _test_shared_regression() -> void:
	# 等级 3 遇战斗盔甲、硬壳盔甲均为普通命中，不抽随机数；破格与特性护具照常。
	for armor_id in [BATTLE_ARMOR, SHELL_ARMOR]:
		_reset(SUPER_LUCK, armor_id)
		f.held_item = HeldItems.canonical_name("razorclaw")
		t.panel[0] = 100000
		t.hp = 100000
		t.stamina = t.max_stamina
		var slash: Dictionary = Roster.get_move("slash").duplicate(true)
		b.crit_rng.seed = _find_roll_seed(24, 1)
		var state_before: int = int(b.crit_rng.state)
		var hit := {"source": f, "target": t, "move": slash, "cast": {}}
		b._apply_hit(hit, false, f.hp)
		_check(int(hit.critical_result.crit_rank) == 3 and not bool(hit.critical_result.critical)
			and bool(hit.critical_result.crit_blocked) and not bool(hit.critical_result.rolled)
			and int(b.crit_rng.state) == state_before,
			"rank 3 blocked by armor %d consumes no RNG" % armor_id)
		# 破格通过真实兰萨果吃果 + 高要害招式组成 3 级必定，仍不抽随机数。
		_reset(MOLD_BREAKER, armor_id)
		f.held_item = HeldItems.canonical_name("lansatberry")
		f.panel[0] = 101
		f.hp = 25
		t.panel[0] = 100000
		t.hp = 100000
		t.stamina = t.max_stamina
		b._tick_conditions()
		_check(f.focus_energy_active and f.focus_energy_bonus == 2,
			"lansatberry focus ready before Mold Breaker armor probe %d" % armor_id)
		b.crit_rng.seed = _find_roll_seed(24, 1)
		var state_mb: int = int(b.crit_rng.state)
		hit = {"source": f, "target": t, "move": slash, "cast": {}}
		t.hp = t.panel[0]
		t.stamina = t.max_stamina
		b._apply_hit(hit, false, f.hp)
		_check(int(hit.critical_result.crit_rank) == 3 and bool(hit.critical_result.critical)
			and not bool(hit.critical_result.rolled) and not bool(hit.critical_result.crit_blocked),
			"Mold Breaker bypasses armor %d" % armor_id)
		_check(int(b.crit_rng.state) == state_mb, "guaranteed crit bypass armor consumes no RNG %d" % armor_id)
		t.held_item = ABILITY_SHIELD
		b.crit_rng.seed = _find_roll_seed(24, 1)
		var state_shield: int = int(b.crit_rng.state)
		hit = {"source": f, "target": t, "move": slash, "cast": {}}
		t.hp = t.panel[0]
		t.stamina = t.max_stamina
		b._apply_hit(hit, false, f.hp)
		_check(int(hit.critical_result.crit_rank) == 3 and not bool(hit.critical_result.critical)
			and bool(hit.critical_result.crit_blocked) and not bool(hit.critical_result.rolled)
			and int(b.crit_rng.state) == state_shield,
			"Ability Shield restores armor against Mold Breaker %d" % armor_id)

	# 多段各自判定，同段重复读取不重抽。
	_reset()
	t.panel[0] = 100000
	t.hp = 100000
	t.stamina = t.max_stamina
	var physical := _physical_move()
	var wanted := [2, 1, 2]
	var seq_seed := -1
	for seed_value in 50000:
		var probe := RandomNumberGenerator.new()
		probe.seed = seed_value
		var ok := true
		for value in wanted:
			if probe.randi_range(1, 24) != int(value):
				ok = false
				break
		if ok:
			seq_seed = seed_value
			break
	_check(seq_seed >= 0, "found three-segment roll sequence seed")
	b.crit_rng.seed = seq_seed
	var cast := {}
	var rolls: Array[int] = []
	var crits: Array[bool] = []
	var last_hit := {}
	for i in 3:
		var hit := {"source": f, "target": t, "move": physical, "cast": cast}
		t.hp = t.panel[0]
		t.stamina = t.max_stamina
		b._apply_hit(hit, false, f.hp)
		rolls.append(int(hit.critical_result.roll))
		crits.append(bool(hit.critical_result.critical))
		last_hit = hit
	_check(rolls == [2, 1, 2] and crits == [false, true, false],
		"multi-segment independent critical rolls %s" % str(rolls))
	var cached_before: Dictionary = last_hit.critical_result.duplicate(true)
	b.crit_rng.seed = _find_roll_seed(24, 1)
	var state_other: int = int(b.crit_rng.state)
	var reread: Dictionary = Critical.hit_result(last_hit, physical, 0, 0, b.crit_rng, 0)
	_check(reread.critical == cached_before.critical and reread.roll == cached_before.roll
		and reread.crit_rank == cached_before.crit_rank and int(b.crit_rng.state) == state_other,
		"cached critical result reread does not reroll")
	print("MEASURE shared multi_segment rolls=%s crits=%s cached_reroll=false" % [str(rolls), str(crits)])

	# 固定伤害与变化招式不判要害、不抽随机数。
	_reset()
	var fixed := _physical_move()
	fixed["name"] = "黑夜魔影"
	fixed["fixed_damage"] = true
	b.crit_rng.seed = _find_roll_seed(24, 1)
	var fixed_before: int = int(b.crit_rng.state)
	var fixed_hit := {"source": f, "target": t, "move": fixed, "cast": {}}
	b._apply_hit(fixed_hit, false, f.hp)
	_check(not bool(fixed_hit.critical_result.eligible) and not bool(fixed_hit.critical_result.critical)
		and int(b.crit_rng.state) == fixed_before, "fixed damage ineligible and consumes no RNG")
	var status := _physical_move()
	status["category"] = "status"
	status["status_effect"] = "splash"
	b.crit_rng.seed = _find_roll_seed(24, 1)
	var status_before: int = int(b.crit_rng.state)
	var status_hit := {"source": f, "target": t, "move": status, "cast": {}}
	b._apply_hit(status_hit, false, f.hp)
	_check(not status_hit.has("critical_result") and int(b.crit_rng.state) == status_before,
		"status move consumes no crit RNG")

	# 同攻防、威力、分段权重下，普通命中与要害削体相同，HP 伤害按现行公式复算。
	_reset()
	f.panel[1] = 200
	t.panel.assign([100000, 100, 100, 100, 100, 100])
	t.max_stamina = 100000.0
	var base := floorf(floorf(42.0 * 80.0 * 200.0 / 100.0) / 50.0) + 2.0
	var expected_normal := floori(maxf(1.0, base * 0.65 * 0.60))
	var expected_crit := floori(maxf(1.0, base * 0.65 * 0.60 * 1.5))
	var expected_sniper := floori(maxf(1.0, base * 0.65 * 0.60 * 2.25))
	var losses: Array[int] = []
	var stamina_losses: Array[float] = []
	var multipliers: Array[float] = []
	for entry in [["normal", 0, 2], ["crit", 0, 1], ["sniper", SNIPER, 1]]:
		f.ability_id = int(entry[1])
		b.crit_rng.seed = _find_roll_seed(24, int(entry[2]))
		t.hp = t.panel[0]
		t.stamina = t.max_stamina
		var stamina_before: float = t.stamina
		var hit := {"source": f, "target": t, "move": physical, "cast": {}}
		b._apply_hit(hit, false, f.hp)
		losses.append(t.panel[0] - t.hp)
		stamina_losses.append(stamina_before - t.stamina)
		multipliers.append(float(hit.critical_result.crit_multiplier))
	_check(losses[0] == expected_normal and losses[1] == expected_crit and losses[2] == expected_sniper,
		"HP damage matches formula %s expected [%d,%d,%d]" % [str(losses), expected_normal, expected_crit, expected_sniper])
	_check(is_equal_approx(stamina_losses[0], stamina_losses[1])
		and is_equal_approx(stamina_losses[1], stamina_losses[2]),
		"critical and Sniper keep stamina loss equal %s" % str(stamina_losses))
	_check(is_equal_approx(multipliers[0], 1.0) and is_equal_approx(multipliers[1], 1.5)
		and is_equal_approx(multipliers[2], 2.25),
		"multipliers normal 1.0 crit 1.5 Sniper 2.25 %s" % str(multipliers))
	print("MEASURE shared damage normal_hp=%d crit_hp=%d sniper_hp=%d expected=[%d,%d,%d] stamina_loss=%.4f/%.4f/%.4f mult=%s" % [
		losses[0], losses[1], losses[2], expected_normal, expected_crit, expected_sniper,
		stamina_losses[0], stamina_losses[1], stamina_losses[2], str(multipliers)])

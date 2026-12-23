extends SceneTree
## 自由对战携带物三期测试夹具：真实 Battle/Fighter 入口 + 统一逐件矩阵汇报。

const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
const HeldItems = preload("res://scripts/playtest/held_items.gd")
const HeldItemRules = preload("res://scripts/playtest/held_item_rules.gd")
const Status = preload("res://scripts/playtest/battle_status.gd")
const Training = preload("res://scripts/training_stats.gd")

const ATK_ID := 252
const DEF_ID := 255
const KLUTZ := 103
const UNNERVE := 127
const GLUTTONY := 82
const MAGIC_GUARD := 98
const IRON_FIST := 89

var b
var f
var t
var rematch_b
var checks := 0
var fails := 0
var failures: Array[String] = []
var visited := {}
var checks_by_item := {}
var failures_by_item := {}


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		fails += 1
		failures.append(label)
		printerr("FAIL: ", label)
	return ok


func _item_check(id: String, ok: bool, label: String) -> bool:
	checks_by_item[id] = int(checks_by_item.get(id, 0)) + 1
	if not ok:
		failures_by_item[id] = int(failures_by_item.get(id, 0)) + 1
		printerr("[%s] %s" % [id, label])
	else:
		print("ITEM_CHECK %s PASS %s" % [id, label])
	return _check(ok, "[%s] %s" % [id, label])


func _run() -> void:
	b = Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var player_ids: Array[int] = [ATK_ID, DEF_ID, DEF_ID]
	var enemy_ids: Array[int] = [DEF_ID, DEF_ID]
	var no_abilities: Array[int] = []
	b.setup_teams(player_ids, enemy_ids, Roster.DEFAULT_NATURE, no_abilities, no_abilities, {}, {})
	b.finish_entrance()
	f = b.player
	t = b.enemy
	_reset()
	run_batch()
	_report()
	b.held_item_event_log.clear()
	# advance() 可在同一渲染帧内触发大量声音。让音频线程先接收播放再释放场景。
	await create_timer(0.5).timeout
	b.free()
	await create_timer(0.5).timeout
	if not failures.is_empty():
		push_error("%s held item failures: %d" % [_batch_title(), failures.size()])
	quit(0 if failures.is_empty() else 1)


func run_batch() -> void:
	pass


func _batch_title() -> String:
	return "phase3"


func batch_ids() -> Array:
	return []


func _report() -> void:
	var ids := batch_ids()
	print("\n%s 实战矩阵：%d/%d ID 已执行，checks=%d fails=%d" % [_batch_title(), visited.size(), ids.size(), checks, fails])
	for id: String in ids:
		print("ITEM_RESULT %s %s checks=%d failures=%d" % [id,
			"PASS" if int(failures_by_item.get(id, 0)) == 0 else "FAIL",
			int(checks_by_item.get(id, 0)), int(failures_by_item.get(id, 0))])
	if not failures.is_empty():
		print("失败项：")
		for failure: String in failures:
			print("  - ", failure)


func _set_species(fighter, species_id: int, type_override := "") -> void:
	var species: Dictionary = Roster.get_species(species_id).duplicate(true)
	if not type_override.is_empty():
		species.types = [type_override]
	fighter.species = species
	fighter.changed_type = ""
	fighter.moves.clear()
	for move: Dictionary in Roster.loadout(species):
		fighter.moves.append(move)
	fighter.hp = fighter.panel[0]
	fighter.stamina = fighter.max_stamina
	fighter.reset_pp()
	b._base_speeds[fighter] = Training.calculate(species.get("base_stats", []), Roster.PLAYTEST_LEVEL,
		[31, 31, 31, 31, 31, 31], [0, 0, 0, 0, 0, 0], Training.DEFAULT_NATURE)[5]


func _set_species_id_with_types(fighter, species_id: int, types: Array) -> void:
	_set_species(fighter, species_id)
	fighter.species.types = types.duplicate()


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
	for stat: String in who.stages:
		who.stages[stat] = 0


func _reset(own_ability := 0, foe_ability := 0) -> void:
	for who in [b.player_party[0], b.player_party[1], b.player_party[2], b.enemy_party[0], b.enemy_party[1]]:
		_clear_fighter(who)
	_set_species(b.player_party[0], ATK_ID)
	_set_species(b.player_party[1], DEF_ID)
	_set_species(b.player_party[2], DEF_ID)
	_set_species(b.enemy_party[0], DEF_ID)
	_set_species(b.enemy_party[1], DEF_ID)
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
	b.held_item_event_log.clear()
	b._held_item_event_serial = 0
	b.feedback_texts.clear()
	b.damage_numbers.clear()
	b.bursts.clear()
	b.last_notice = ""
	b.notice_left = 0
	b.frame_number = 0
	b.switch_left = 0
	b.grip_claw_contrast = false
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	b._trainer_entrance.swaps[0].clear()
	b._trainer_entrance.swaps[1].clear()
	b._trainer_entrance.hide()
	b._base_speeds[f] = Training.calculate(f.species.get("base_stats", []), Roster.PLAYTEST_LEVEL,
		[31, 31, 31, 31, 31, 31], [0, 0, 0, 0, 0, 0], Training.DEFAULT_NATURE)[5]
	b._base_speeds[t] = Training.calculate(t.species.get("base_stats", []), Roster.PLAYTEST_LEVEL,
		[31, 31, 31, 31, 31, 31], [0, 0, 0, 0, 0, 0], Training.DEFAULT_NATURE)[5]
	b._update_effective_speed(f)
	b._update_effective_speed(t)


func _move(element: String, kind := "physical", power := 80.0, extra := {}) -> Dictionary:
	var move := {"name": "三期结算测试", "type": element, "category": kind, "kind": "melee",
		"power": power, "accuracy": 0, "always_hits": true, "interrupt": false}
	move.merge(extra, true)
	return move


func _hit(source, target, move: Dictionary) -> Dictionary:
	var hp_before: int = target.hp
	var hit := {"source": source, "target": target, "move": move, "cast": {}, "critical_result": _no_crit()}
	b._apply_hit(hit, false, source.hp)
	hit["hp_loss"] = hp_before - target.hp
	return hit


func _hit_with_cast(source, target, move: Dictionary, cast: Dictionary,
		intermediate := false) -> Dictionary:
	var hp_before: int = target.hp
	var hit := {"source": source, "target": target, "move": move, "cast": cast,
		"intermediate": intermediate, "critical_result": _no_crit()}
	b._apply_hit(hit, false, source.hp)
	hit["hp_loss"] = hp_before - target.hp
	return hit


func _effectiveness(element: String, defender) -> float:
	var multiplier := 1.0
	for target_type: String in defender.battle_types:
		multiplier *= float(b.TYPES[element][1].get(target_type, 1.0))
	return multiplier


func _calm_enemy() -> void:
	t.cooldowns.fill(99999)
	t.stamina = 0.0
	for slot in range(t.pp_left.size()):
		t.pp_left[slot] = 0


func _equip(fighter, move_key: String, slot := 0) -> Dictionary:
	var move: Dictionary = Roster.get_move(move_key).duplicate(true)
	fighter.moves[slot] = move
	if slot < fighter.pp_left.size():
		fighter.pp_max[slot] = int(move.get("pp", 5))
		fighter.pp_left[slot] = int(move.get("pp", 5))
		fighter.pp_spent[slot] = 0
	return move


func _custom_equip(fighter, move: Dictionary, slot := 0) -> Dictionary:
	var copy := move.duplicate(true)
	if not copy.has("pp"):
		copy["pp"] = 20
	if not copy.has("stamina"):
		copy["stamina"] = 0.0
	if not copy.has("windup"):
		copy["windup"] = 0.1
	if not copy.has("recovery"):
		copy["recovery"] = 0.1
	fighter.moves[slot] = copy
	if slot < fighter.pp_left.size():
		fighter.pp_max[slot] = int(copy.get("pp", 20))
		fighter.pp_left[slot] = int(copy.get("pp", 20))
		fighter.pp_spent[slot] = 0
	return copy


func _drive_cast(slot: int, frames := 180, enemy_slots_pressed := false, enemy_slot := 0) -> Dictionary:
	_calm_enemy()
	b.switch_left = 0
	var pp_before: int = f.pp_left[slot] if slot < f.pp_left.size() else 0
	var released := false
	var locked_when_pressed := ""
	var started_frame := -1
	for i in frames:
		var press: Array = [slot] if i == 3 else []
		var enemy_press: Array = [enemy_slot] if enemy_slots_pressed and i == 3 else []
		b.advance(Vector2.ZERO, false, press, Vector2.ZERO, enemy_press)
		if started_frame < 0 and f.action_slot >= 0:
			started_frame = i
		if not released and f.released_slot == slot and f.action_slot < 0:
			released = true
		if released and f.action_slot < 0 and f.recovery_left == 0 and f.cooldowns[slot] > 0:
			break
		if released and i > started_frame + 90:
			break
	return {"released": released, "started_frame": started_frame, "pp_before": pp_before,
		"pp_after": f.pp_left[slot], "locked_move": String(f.choice_lock_move),
		"locked_slot": int(f.choice_lock_slot), "cooldown": int(f.cooldowns[slot]),
		"cooldown_total": int(f.cooldown_totals[slot]), "metronome_tier": int(f.metronome_tier)}


func _seed_for_accuracy_roll(wanted: int) -> int:
	var probe := RandomNumberGenerator.new()
	for seed_value in range(1, 20000):
		probe.seed = seed_value
		if probe.randi_range(1, 100) == wanted:
			return seed_value
	return -1


func _seed_for_chance(success: bool, chance_percent: int) -> int:
	var probe := RandomNumberGenerator.new()
	for seed_value in range(1, 20000):
		probe.seed = seed_value
		if (probe.randi_range(1, 100) <= chance_percent) == success:
			return seed_value
	return -1


func _seed_for_float_roll(success: bool, chance: float) -> int:
	var probe := RandomNumberGenerator.new()
	for seed_value in range(1, 20000):
		probe.seed = seed_value
		if (probe.randf() < chance) == success:
			return seed_value
	return -1


func _lifecycle_probe(id: String, info: Dictionary) -> void:
	var category := String(info.get("category", ""))
	var consumable := bool(info.get("consumable", false))
	# 笨拙压制：有效道具为空（所有读取统一走 effective_id / effect / params）。
	_reset(KLUTZ)
	f.held_item = id
	_item_check(id, HeldItems.effective_id(f).is_empty() and HeldItems.effect(f) == "" and not HeldItems.effective_info(f).has("id"),
		"Klutz suppresses the item for every item rule read")
	# 换下再上场：非消耗保留；已消耗保持为空；临时状态清空。
	_reset()
	f.held_item = id
	f.choice_lock_slot = 0
	f.choice_lock_move = "测试锁招"
	f.choice_lock_item = id
	f.metronome_tier = 3
	f.metronome_move = "测试"
	f.metronome_cast_open = true
	f.micle_ready = true
	f.item_clock = 250
	f.orb_first_done = true
	f.bind_band_active = true
	f.bind_grip_active = true
	f.bound_frames = 600
	if consumable:
		var first: Dictionary = b._consume_held_item(f, String(info.effect))
		var repeated: Dictionary = b._consume_held_item(f, String(info.effect))
		_item_check(id, first.get("id") == id and repeated.is_empty() and f.held_item == "",
			"same-frame repeated consumption commits once")
	b._switch_party_member(0, 1, Vector2(160, 480))
	b._switch_party_member(0, 0, Vector2(160, 480))
	var expected := "" if consumable else id
	_item_check(id, f.held_item == expected and f.choice_lock_move == "" and f.metronome_tier == 0
		and not f.metronome_cast_open and not f.micle_ready and f.item_clock == 250
		and f.orb_first_done and not f.bind_band_active and not f.bind_grip_active and f.bound_frames == 0,
		"switch out/in clears temporary item state and keeps %s item (held=%s lock='%s' tier=%d open=%s micle=%s clock=%d orb=%s band=%s grip=%s bound=%d)" % [
			"consumed empty" if consumable else "held", f.held_item, f.choice_lock_move, f.metronome_tier,
			str(f.metronome_cast_open), str(f.micle_ready), f.item_clock, str(f.orb_first_done),
			str(f.bind_band_active), str(f.bind_grip_active), f.bound_frames])
	# 重赛：新编队恢复配置并清空临时状态。
	var nb = Battle.instantiate()
	root.add_child(nb)
	nb.set_physics_process(false)
	var rm_players: Array[int] = [ATK_ID]
	var rm_enemies: Array[int] = [DEF_ID]
	var rm_abilities: Array[int] = []
	nb.setup_teams(rm_players, rm_enemies, Training.DEFAULT_NATURE, rm_abilities, rm_abilities, {ATK_ID: id}, {})
	nb.finish_entrance()
	var nf = nb.player
	var restored_name := HeldItems.canonical_name(id)
	_item_check(id, nf.held_item == restored_name and nf.choice_lock_move == "" and nf.metronome_tier == 0
		and not nf.metronome_cast_open and not nf.micle_ready and nf.item_clock == 0
		and not nf.orb_first_done and nf.item_swap_request == "" and not nf.item_swap_deferred
		and nf.windup_item_notice == "" and not nf.unburden_active and nf.bound_frames == 0,
		"rematch restores configured item and clears temporary state")
	nb.free()
	if category == "berry":
		# 紧张感只拦树果。
		_reset(0, UNNERVE)
		f.held_item = id
		var blocked_reason: String = HeldItems.effective_id(f)
		_item_check(id, not blocked_reason.is_empty() and b._held_item_block_reason(f) == "紧张感",
			"opposing Unnerve marks the berry blocked")
	else:
		_reset(0, UNNERVE)
		f.held_item = id
		_item_check(id, b._held_item_block_reason(f) == "",
			"Unnerve does not block a non-berry item")


func _no_crit() -> Dictionary:
	return {"eligible": true, "critical": false, "crit_rank": 0, "crit_multiplier": 1.0,
		"crit_blocked": false, "rolled": false, "roll": 0}

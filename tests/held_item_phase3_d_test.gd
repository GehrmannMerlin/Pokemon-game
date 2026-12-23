extends "res://tests/held_item_phase3_base.gd"
## 批次 D（10）：换人与束缚 6（红牌、逃脱按键、避难背包、美丽空壳、紧绑束带、紧缠钩爪）、
## 离地与免疫 3（气球、黑色铁球、标靶）、万能伞 1。

const FighterClass = preload("res://scenes/playtest/fighter.gd")

const IDS := [
	"redcard", "ejectbutton", "ejectpack", "shedshell", "bindingband", "gripclaw",
	"airballoon", "ironball", "ringtarget", "utilityumbrella",
]
const STEP := 1.0 / 60.0
const FLYING_SPECIES := 276
const GHOST := "ghost"
const POISON := "poison"


func _batch_title() -> String:
	return "三期批次D"


func batch_ids() -> Array:
	return IDS


func run_batch() -> void:
	for id: String in IDS:
		visited[id] = true
		var info := HeldItems.entry(id)
		_item_check(id, not info.is_empty() and String(info.get("id", "")) == id, "registered in HeldItems catalog")
		if info.is_empty():
			continue
		match id:
			"redcard": test_redcard()
			"ejectbutton": test_ejectbutton()
			"ejectpack": test_ejectpack()
			"shedshell": test_shedshell()
			"bindingband": test_bindingband()
			"gripclaw": test_gripclaw()
			"airballoon": test_airballoon()
			"ironball": test_ironball()
			"ringtarget": test_ringtarget()
			"utilityumbrella": test_utilityumbrella()
		_lifecycle_probe(id, info)


# ── 测试夹具辅助 ─────────────────────────────────────

func _test_move(move_name: String, element := "normal", category := "physical", power := 80.0, extra := {}) -> Dictionary:
	var move := {
		"name": move_name, "type": element, "category": category,
		"kind": "status" if category == "status" else "melee",
		"power": power, "accuracy": 0, "always_hits": true,
		"windup": 0.1, "recovery": 0.1, "stamina": 0.0, "pp": 20, "reach": 60.0,
	}
	move.merge(extra, true)
	return move


func _contact_move(element := "normal", power := 80.0, extra := {}) -> Dictionary:
	var move := _test_move("三期接触", element, "physical", power, extra)
	move["contact"] = true
	return move


func _place_melee() -> void:
	for who in [f, t]:
		who.hit_retreat_pending = false
		who.hit_retreat_left = 0
		who.hit_pose_clock = -1
		who.hit_pose_hold_frames = 2
		who.hit_flash = 0
		who.incoming_hit_direction = Vector2.ZERO
		who.hit_retreat_direction = Vector2.ZERO
		who.dodge_clock = -1
		who.ace_return_clock = -1
		who.height = 0.0
		who.jump_clock = -1
		who.flight_state = FighterClass.FlightState.GROUNDED
	f.position = Vector2(385, 480)
	t.position = Vector2(420, 480)
	f.facing = Vector2.RIGHT
	t.facing = Vector2.LEFT
	b._update_effective_speed(f)
	b._update_effective_speed(t)


func _force_speed(who, value: int) -> void:
	b._base_speeds[who] = value
	who.stages.speed = 0
	b._update_effective_speed(who)


func _count_cause(events: Array, cause: String) -> int:
	var count := 0
	for event: Dictionary in events:
		if String(event.get("cause", "")) == cause:
			count += 1
	return count


func _clear_action() -> void:
	if f.action_slot >= 0:
		b._cancel(f)
	f.cooldowns.fill(0)
	f.cooldown_totals.fill(0)
	f.struggle_cooldown = 0
	f.recovery_left = 0
	f.action_move_override = {}
	f.released_slot = -1
	f.attack_flash = 0
	f.pending_cast = {}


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


func _equip(fighter, move_key: String, slot := 0) -> Dictionary:
	var move: Dictionary = Roster.get_move(move_key).duplicate(true)
	fighter.moves[slot] = move
	if slot < fighter.pp_left.size():
		fighter.pp_max[slot] = int(move.get("pp", 5))
		fighter.pp_left[slot] = int(move.get("pp", 5))
		fighter.pp_spent[slot] = 0
	return move


func _swing(slot: int, max_frames := 150) -> Dictionary:
	_calm_enemy()
	b.switch_left = 0
	f.released_slot = -1
	f.attack_flash = 0
	f.recovery_left = 0
	var started_frame := -1
	var released_frame := -1
	var cast_snapshot := {}
	var pp_before := int(f.pp_left[slot])
	var hp_before := int(t.hp)
	var log_before: int = b.held_item_event_log.size()
	for i in max_frames:
		var press: Array = [slot] if i == 0 else []
		b.advance(Vector2.ZERO, false, press, Vector2.ZERO, [])
		if f.action_slot == slot and started_frame < 0:
			started_frame = b.frame_number
		if released_frame < 0 and f.released_slot == slot and f.action_slot < 0:
			released_frame = b.frame_number
			if f.last_release_cast is Dictionary:
				cast_snapshot = f.last_release_cast.duplicate()
		if released_frame >= 0 and f.action_slot < 0 and f.recovery_left == 0:
			break
	return {
		"started_frame": started_frame, "released_frame": released_frame,
		"released": released_frame >= 0, "cast": cast_snapshot,
		"pp_before": pp_before, "pp_after": int(f.pp_left[slot]),
		"damage": hp_before - int(t.hp), "cooldown": int(f.cooldowns[slot]),
		"events": b.held_item_event_log.slice(log_before),
	}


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


func _weather_start(kind: String) -> void:
	b.weather.clear()
	b.weather.start_for(kind, b.frame_number, 3000)


func _advance_frames(count: int) -> void:
	for i in count:
		b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])


func _finish_party_swap(team: int, expected_slot: int, expected_player, max_frames := 90) -> Dictionary:
	var frames := 0
	var switched_at := -1
	for i in max_frames:
		b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
		frames += 1
		if switched_at < 0 and team == 0 and int(b.player_party_slot) == expected_slot and b.player == expected_player:
			switched_at = frames
		if switched_at >= 0 and b._trainer_entrance.swaps[team].is_empty():
			break
	return {"frames": frames, "switched_at": switched_at,
		"slot": int(b.player_party_slot) if team == 0 else -1,
		"active": b.player if team == 0 else null,
		"swap_empty": b._trainer_entrance.swaps[team].is_empty()}


# ── 24 红牌 ──────────────────────────────────────────

func test_redcard() -> void:
	var id := "redcard"
	var move := _contact_move("normal", 80.0)
	_reset()
	t.held_item = id
	t.panel[0] = 5000
	t.hp = 5000
	_hit_with_cast(f, t, move, {})
	_item_check(id, String(t.held_item) == id and b._item_swap_requests.size() == 1,
		"a direct hit queues Red Card without consuming it immediately")
	b.condition_rng.seed = 1234
	b._resolve_item_swaps()
	var pick_one := int(b._trainer_entrance.swaps[0].get("slot", -1))
	var logs_one := _count_cause(b.held_item_event_log, "red_card_forced_switch")
	_item_check(id, pick_one in [1, 2] and String(t.held_item) == "" and b.switch_left == 180 and logs_one == 1,
		"Red Card is consumed and forces the attacker to a random living bench slot (slot=%d held=%s cd=%d logs=%d)" % [
			pick_one, String(t.held_item), int(b.switch_left), logs_one])
	_calm_enemy()
	var landed := _finish_party_swap(0, pick_one, b.player_party[pick_one], 90)
	_item_check(id, int(landed.get("switched_at", -1)) > 0 and b.player == b.player_party[pick_one]
		and int(b.player_party_slot) == pick_one,
		"the forced switch animation completes on the picked slot (slot=%d)" % int(b.player_party_slot))

	# 固定种子复现同一随机选择
	_reset()
	t.held_item = id
	t.panel[0] = 5000
	t.hp = 5000
	_hit_with_cast(f, t, move, {})
	b.condition_rng.seed = 1234
	b._resolve_item_swaps()
	var pick_two := int(b._trainer_entrance.swaps[0].get("slot", -1))
	_item_check(id, pick_one == pick_two and pick_two in [1, 2],
		"fixed seed reproduces the same random bench pick (%d == %d)" % [pick_one, pick_two])

	# 无合法后备不消耗
	_reset()
	t.held_item = id
	t.panel[0] = 5000
	t.hp = 5000
	b.player_party[1].hp = 0
	b.player_party[2].hp = 0
	_hit_with_cast(f, t, move, {})
	_calm_enemy()
	b._resolve_item_swaps()
	_item_check(id, String(t.held_item) == id and b._trainer_entrance.swaps[0].is_empty()
		and int(b.player_party_slot) == 0 and _count_cause(b.held_item_event_log, "red_card_forced_switch") == 0,
		"no living bench member leaves Red Card unconsumed")

	# 扎根不触发
	_reset()
	t.held_item = id
	t.panel[0] = 5000
	t.hp = 5000
	f.effects["扎根"] = 600
	_hit_with_cast(f, t, move, {})
	b._resolve_item_swaps()
	_item_check(id, String(t.held_item) == id and b._trainer_entrance.swaps[0].is_empty()
		and _count_cause(b.held_item_event_log, "red_card_forced_switch") == 0,
		"an attacker with roots is not forced out and Red Card is kept")

	# 吸盘特性不触发
	_reset()
	f.ability_id = 21
	t.held_item = id
	t.panel[0] = 5000
	t.hp = 5000
	_hit_with_cast(f, t, move, {})
	b._resolve_item_swaps()
	_item_check(id, String(t.held_item) == id and b._trainer_entrance.swaps[0].is_empty()
		and _count_cause(b.held_item_event_log, "red_card_forced_switch") == 0,
		"Suction Cups blocks the forced switch and keeps Red Card")

	# 持有者倒下不触发
	_reset()
	t.held_item = id
	t.panel[0] = 500
	t.hp = 10
	var lethal := _contact_move("normal", 300.0)
	_hit_with_cast(f, t, lethal, {})
	b._resolve_item_swaps()
	_item_check(id, int(t.hp) == 0 and String(t.held_item) == id and b._trainer_entrance.swaps[0].is_empty()
		and _count_cause(b.held_item_event_log, "red_card_forced_switch") == 0,
		"a knocked-out Red Card holder does not force a switch or consume the item")


# ── 25 逃脱按键 ──────────────────────────────────────

func test_ejectbutton() -> void:
	var id := "ejectbutton"
	var move := _contact_move("normal", 45.0)
	# 多段结算期间延后，整招结束后按顺序跳过倒下槽循环取下一名
	_reset()
	f.held_item = id
	b.player_party[1].hp = 0
	f.panel[0] = 3000
	f.hp = 3000
	var cast := {}
	b._combos[t] = {"cast": cast}
	_hit_with_cast(t, f, move, cast)
	_item_check(id, String(f.held_item) == id and b._item_swap_requests.size() == 1,
		"Eject Button queues on direct damage without leaving the field mid-cast")
	b._resolve_item_swaps()
	_item_check(id, String(f.held_item) == id and int(b.player_party_slot) == 0
		and b._trainer_entrance.swaps[0].is_empty() and b._item_swap_requests.size() == 1,
		"the switch waits while the multi-hit cast is still resolving")
	b._combos.erase(t)
	_hit_with_cast(t, f, move, cast)
	_item_check(id, b._item_swap_requests.size() == 1,
		"later segments of the same cast do not queue a second request")
	b._resolve_item_swaps()
	var picked := int(b._trainer_entrance.swaps[0].get("slot", -1))
	_item_check(id, String(f.held_item) == "" and picked == 2 and b.switch_left == 180
		and _count_cause(b.held_item_event_log, "eject_button_switch") == 1,
		"after the cast ends Eject Button is consumed and picks the next living slot, skipping the fainted one (slot=%d cd=%d)" % [
			picked, int(b.switch_left)])
	_calm_enemy()
	var first_ready := -1
	var switched := -1
	for i in range(1, 240):
		b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
		if switched < 0 and b.player == b.player_party[2]:
			switched = i
		if first_ready < 0 and b.can_switch_party():
			first_ready = i
			break
	_item_check(id, switched > 0 and first_ready == 180,
		"after the automatic switch, voluntary switching waits at least 180 frames (switched=%d ready=%d)" % [
			switched, first_ready])

	# 从槽 2 循环回到槽 0（槽 1 已倒下）
	_reset()
	b.player_party[1].hp = 0
	_reset_active_party_slot_for_test(2, id)
	var active_before = b.player
	_hit_with_cast(t, active_before, move, {})
	b._resolve_item_swaps()
	var wrapped := int(b._trainer_entrance.swaps[0].get("slot", -2))
	_item_check(id, wrapped == 0 and String(active_before.held_item) == "",
		"cyclic search wraps from the last slot back to slot 0 and skips fainted slots (slot=%d)" % wrapped)

	# 破防 / 强制休息期间不消耗
	for field: String in ["break_left", "recharge_left"]:
		_reset()
		f.held_item = id
		f.panel[0] = 3000
		f.hp = 3000
		f.set(field, 30)
		_hit_with_cast(t, f, move, {})
		_calm_enemy()
		b._resolve_item_swaps()
		_item_check(id, String(f.held_item) == id and b._trainer_entrance.swaps[0].is_empty()
			and b._item_swap_requests.is_empty(),
			"%s prevents the Eject Button switch and keeps the item" % field)

	# 持有者倒下不触发
	_reset()
	f.held_item = id
	f.panel[0] = 300
	f.hp = 10
	var lethal := _contact_move("normal", 300.0)
	_hit_with_cast(t, f, lethal, {})
	b._resolve_item_swaps()
	_item_check(id, int(f.hp) == 0 and String(f.held_item) == id and b._trainer_entrance.swaps[0].is_empty(),
		"a knocked-out Eject Button holder does not switch or consume it")


func _reset_active_party_slot_for_test(slot: int, item_id: String) -> void:
	# 直接安排当前上场槽位，用于验证循环取后备。
	var target = b.player_party[slot]
	b.player = target
	b.player_party_slot = slot
	b.fighters[0] = target
	f = target
	b._update_effective_speed(f)
	f.held_item = item_id
	f.position = Vector2(385, 480)
	f.facing = Vector2.RIGHT


# ── 26 避难背包 ──────────────────────────────────────

func test_ejectpack() -> void:
	var id := "ejectpack"
	# 近身战自降双防，一批变化只换一次
	_reset()
	f.held_item = id
	b._apply_attack_stage_changes(f, {"defense": -1, "special_defense": -1}, false, f.ability_id, f, "close_combat")
	_item_check(id, int(f.stages.defense) == -1 and int(f.stages.special_defense) == -1
		and b._item_swap_requests.size() == 1,
		"a self stat drop batch queues Eject Pack exactly once (requests=%d)" % b._item_swap_requests.size())
	b._resolve_item_swaps()
	_item_check(id, String(f.held_item) == "" and int(b._trainer_entrance.swaps[0].get("slot", -1)) == 1
		and b.switch_left == 180 and _count_cause(b.held_item_event_log, "eject_pack_switch") == 1,
		"Eject Pack consumes and schedules the next living member once (slot=%d cd=%d)" % [
			int(b._trainer_entrance.swaps[0].get("slot", -1)), int(b.switch_left)])
	_calm_enemy()
	var landed := _finish_party_swap(0, 1, b.player_party[1], 90)
	_item_check(id, int(landed.get("switched_at", -1)) > 0 and b.player == b.player_party[1],
		"the Eject Pack switch animation completes on slot 1")

	# 被拦下的下降（恒净之躯）不触发
	_reset()
	f.held_item = id
	f.ability_id = 29
	b._apply_attack_stage_changes(f, {"defense": -1}, true, 29, t, "move_target")
	_item_check(id, int(f.stages.defense) == 0 and String(f.held_item) == id
		and b._item_swap_requests.is_empty() and b._trainer_entrance.swaps[0].is_empty(),
		"a stat drop blocked by Clear Body leaves Eject Pack unconsumed")

	# 已到下限不触发
	_reset()
	f.held_item = id
	f.stages.defense = -6
	f.stages.special_defense = -6
	b._apply_attack_stage_changes(f, {"defense": -1, "special_defense": -1}, false, f.ability_id, f, "close_combat")
	_item_check(id, String(f.held_item) == id and b._item_swap_requests.is_empty()
		and int(f.stages.defense) == -6 and int(f.stages.special_defense) == -6,
		"stat drops at the -6 floor do not trigger Eject Pack")

	# 仅清零（黑雾式重置）不触发
	_reset()
	f.held_item = id
	f.stages.attack = 2
	f.stages.defense = 2
	b._apply_attack_stage_changes(f, {"attack": -2, "defense": -2}, false, f.ability_id, f, "reset")
	_item_check(id, int(f.stages.attack) == 0 and int(f.stages.defense) == 0
		and String(f.held_item) == id and b._item_swap_requests.is_empty()
		and b._trainer_entrance.swaps[0].is_empty(),
		"a zeroing reset is not treated as a negative drop and keeps Eject Pack")

	# 入场威吓：只换一次，新入场成员不会在同一交换链被反复换下
	_reset()
	f.held_item = id
	b.player_party[1].held_item = HeldItems.canonical_name(id)
	f.panel[0] = 3000
	f.hp = 3000
	t.ability_id = 22
	b._on_ability_entry(t, f)
	b._apply_frame_effects()
	_item_check(id, int(f.stages.attack) == -1 and b._item_swap_requests.size() == 1,
		"entry Intimidate triggers one Eject Pack request on the holder")
	b._resolve_item_swaps()
	_calm_enemy()
	_advance_frames(120)
	var switches := _count_cause(b.held_item_event_log, "eject_pack_switch")
	_item_check(id, switches == 1 and int(b.player_party_slot) == 1 and b.player == b.player_party[1]
		and b._item_swap_requests.is_empty() and String(b.player.held_item) == HeldItems.canonical_name(id),
		"entry Intimidate produces a single switch with no chained loop (switches=%d slot=%d same=%s requests=%d held=%s)" % [
			switches, int(b.player_party_slot), str(b.player == b.player_party[1]),
			b._item_swap_requests.size(), String(b.player.held_item)])


# ── 27 美丽空壳 ──────────────────────────────────────

func test_shedshell() -> void:
	var id := "shedshell"
	# 束缚下可主动换人，原减速与周期伤害仍生效
	_reset()
	b.condition_rng.seed = 2024
	Status.apply(b, f, "束缚", t)
	_item_check(id, f.effects.has("束缚") and not b.can_switch_party(),
		"a bound holder cannot switch without Shed Shell")
	f.held_item = id
	_item_check(id, b.can_switch_party() and int(f.bind_slow) == 180 and f.effects.has("束缚"),
		"Shed Shell allows switching out of binding while the 3-second slow stays active")
	# 移动速度仍受 30% 减速：分别用同一位置测无束缚与束缚位移
	_reset()
	_place_melee()
	_calm_enemy()
	f.held_item = id
	var p_free: Vector2 = f.position
	b._move_fighter(f, Vector2.RIGHT, t.position, false)
	var free_dx: float = f.position.x - p_free.x
	_reset()
	_place_melee()
	_calm_enemy()
	f.held_item = id
	b.condition_rng.seed = 2024
	Status.apply(b, f, "束缚", t)
	var p_bound: Vector2 = f.position
	b._move_fighter(f, Vector2.RIGHT, t.position, false)
	var bound_dx: float = f.position.x - p_bound.x
	_item_check(id, free_dx > 0.0 and absf(bound_dx - free_dx * 0.7) < 0.02 and bound_dx < free_dx * 0.75,
		"binding's 30%% movement slow still applies with Shed Shell (%.3f vs %.3f)" % [bound_dx, free_dx * 0.7])
	# 周期扣血
	_reset()
	f.held_item = id
	f.panel[0] = 600
	f.hp = 600
	b.condition_rng.seed = 2024
	Status.apply(b, f, "束缚", t)
	for i in 600:
		Status.tick(b, f, t)
	_item_check(id, int(f.hp) == 525 and f.effects.has("束缚"),
		"binding damage still ticks with Shed Shell held (hp=%d)" % int(f.hp))
	# 主动换人实际执行
	_reset()
	f.held_item = id
	b.switch_left = 0
	f.panel[0] = 2000
	f.hp = 2000
	b.condition_rng.seed = 2024
	Status.apply(b, f, "束缚", t)
	var switched: bool = bool(b.switch_player_to_slot(1))
	_item_check(id, switched and int(b._trainer_entrance.swaps[0].get("slot", -1)) == 1,
		"Shed Shell performs the voluntary switch while bound")
	# 黑色目光下可换
	_reset()
	f.held_item = ""
	f.effects["黑色目光"] = 600
	var locked_without: bool = not b.can_switch_party()
	f.held_item = id
	_item_check(id, locked_without and b.can_switch_party(),
		"Shed Shell also bypasses Mean Look trapping")
	# 换人冷却、破防、强制休息仍阻止
	_reset()
	f.held_item = id
	f.effects["束缚"] = 600
	b.switch_left = 10
	var blocked_by_cd: bool = not b.can_switch_party()
	b.switch_left = 0
	f.break_left = 30
	var blocked_by_break: bool = not b.can_switch_party()
	f.break_left = 0
	f.recharge_left = 30
	var blocked_by_recharge: bool = not b.can_switch_party()
	_item_check(id, blocked_by_cd and blocked_by_break and blocked_by_recharge,
		"Shed Shell does not bypass switch cooldown, break or recharge lock (cd=%s break=%s recharge=%s)" % [
			str(blocked_by_cd), str(blocked_by_break), str(blocked_by_recharge)])


# ── 28 紧绑束带 ──────────────────────────────────────

func test_bindingband() -> void:
	var id := "bindingband"
	# 持续时长与减速不变
	_reset()
	b.condition_rng.seed = 4242
	Status.apply(b, t, "束缚", f)
	var base_duration := int(t.effects.get("束缚", -1))
	var base_slow := int(t.bind_slow)
	var base_band := bool(t.bind_band_active)
	_reset()
	f.held_item = id
	b.condition_rng.seed = 4242
	Status.apply(b, t, "束缚", f)
	var band_duration := int(t.effects.get("束缚", -1))
	_item_check(id, base_duration > 0 and base_duration == band_duration and int(t.bind_slow) == base_slow
		and not base_band and bool(t.bind_band_active) and int(t.bind_slow) == 180,
		"Binding Band keeps the random bind duration and 3-second slow (duration=%d/%d slow=%d)" % [
			base_duration, band_duration, int(t.bind_slow)])
	# 每 10 秒 1/6，对照 1/8
	t.panel[0] = 600
	t.hp = 600
	for i in 600:
		Status.tick(b, t, f)
	var band_hp := int(t.hp)
	for i in 600:
		Status.tick(b, t, f)
	var band_second_hp := int(t.hp)
	_reset()
	b.condition_rng.seed = 4242
	Status.apply(b, t, "束缚", f)
	t.panel[0] = 600
	t.hp = 600
	for i in 600:
		Status.tick(b, t, f)
	var plain_hp := int(t.hp)
	_item_check(id, band_hp == 500 and plain_hp == 525,
		"periodic bind damage is 600/6=100 with Binding Band versus 600/8=75 (band=%d plain=%d)" % [
			band_hp, plain_hp])
	_item_check(id, band_second_hp == 400,
		"the second 10-second bind tick repeats 1/6 damage with Binding Band (hp=%d)" % band_second_hp)


# ── 29 紧缠钩爪 ──────────────────────────────────────

func test_gripclaw() -> void:
	var id := "gripclaw"
	var default_trace := _gripclaw_trace(false)
	var contrast_trace := _gripclaw_trace(true)
	print("GRIPCLAW_CONTRAST default duration=%d first_switch_frame=%d bind_end_frame=%d total_damage=%d slow_frames=%d ticks=%d hp_after=%d" % [
		int(default_trace.duration), int(default_trace.first_switch_frame), int(default_trace.bind_end_frame),
		int(default_trace.total_damage), int(default_trace.slow_frames), int(default_trace.ticks), int(default_trace.hp_after)])
	print("GRIPCLAW_CONTRAST contrast duration=%d first_switch_frame=%d bind_end_frame=%d total_damage=%d slow_frames=%d ticks=%d hp_after=%d" % [
		int(contrast_trace.duration), int(contrast_trace.first_switch_frame), int(contrast_trace.bind_end_frame),
		int(contrast_trace.total_damage), int(contrast_trace.slow_frames), int(contrast_trace.ticks), int(contrast_trace.hp_after)])
	for mark in [3000, 3001, 4199, 4200]:
		print("GRIPCLAW_FRAME ", mark, " default=", default_trace.marks[mark], " contrast=", contrast_trace.marks[mark])
	var default_marks: Dictionary = default_trace.marks
	var contrast_marks: Dictionary = contrast_trace.marks
	_item_check(id, int(default_trace.duration) == 4200 and int(contrast_trace.duration) == 4200,
		"Grip Claw deals damage over 4200 frames in both modes (%d/%d)" % [
			int(default_trace.duration), int(contrast_trace.duration)])
	_item_check(id, bool(default_marks[3000].bound) and int(default_marks[3000].dots) == 5
		and int(default_marks[3000].hp) == 300
		and bool(default_marks[3001].bound) and int(default_marks[3001].dots) == 5
		and bool(default_marks[4199].bound) and int(default_marks[4199].dots) == 6
		and not bool(default_marks[4200].bound) and int(default_marks[4200].dots) == 7
		and int(default_marks[4200].hp) == 100,
		"default binding tick count at 3000/3001/4199/4200 is 5/5/6/7 with the seventh tick on the expiry frame")
	for step in [3000, 3001, 4199, 4200]:
		_item_check(id, contrast_marks[step].bound == default_marks[step].bound
			and contrast_marks[step].hp == default_marks[step].hp
			and contrast_marks[step].dots == default_marks[step].dots
			and contrast_marks[step].can_switch and default_marks[step].can_switch == (step == 4200),
			"frame %d: identical damage, independent switching permission" % step)
	_item_check(id, int(default_trace.slow_frames) == 180 and int(contrast_trace.slow_frames) == 180
		and int(default_marks[181].slow) == 0 and int(contrast_marks[181].slow) == 0,
		"binding slow lasts exactly 180 frames (3 seconds) in both configurations (%d/%d)" % [
			int(default_trace.slow_frames), int(contrast_trace.slow_frames)])
	_item_check(id, int(default_trace.first_switch_frame) == 4200 and int(default_trace.bind_end_frame) == 4200
		and int(contrast_trace.first_switch_frame) == 3000 and int(contrast_trace.bind_end_frame) == 4200
		and int(default_trace.total_damage) == 700 and int(contrast_trace.total_damage) == 700
		and bool(default_trace.switch_ok) and bool(contrast_trace.switch_ok),
		"first voluntary switch frame 4200 default / 3000 contrast with total damage 700/700")


func _gripclaw_trace(contrast: bool) -> Dictionary:
	# 固定同一阵容与无输入轨迹；只切换测试参数控制禁换时间。
	_reset()
	t.held_item = "gripclaw"
	b.grip_claw_contrast = contrast
	b.condition_rng.seed = 2024
	f.panel[0] = 800
	f.hp = 800
	Status.apply(b, f, "束缚", t)
	var duration := int(f.effects.get("束缚", -1))
	var dots := 0
	var last_hp := int(f.hp)
	var slow_frames := 0
	var first_switch := -1
	var bind_end := -1
	var marks := {}
	for step in range(1, 4201):
		b.frame_number += 1
		if int(f.bind_slow) > 0:
			slow_frames += 1
		Status.tick(b, f, t)
		if int(f.hp) < last_hp:
			dots += 1
			last_hp = int(f.hp)
		if step in [180, 181, 3000, 3001, 4199, 4200]:
			marks[step] = {"bound": f.effects.has("束缚"), "dots": dots, "hp": int(f.hp),
				"slow": int(f.bind_slow), "can_switch": b.can_switch_party()}
		if bind_end < 0 and not f.effects.has("束缚"):
			bind_end = step
		if first_switch < 0 and b.can_switch_party():
			first_switch = step
	var hp_after := int(f.hp)
	var switch_ok := bool(b.switch_player_to_slot(1)) if b.can_switch_party() else false
	return {"duration": duration, "first_switch_frame": first_switch, "bind_end_frame": bind_end,
		"total_damage": 800 - hp_after, "slow_frames": slow_frames, "ticks": dots,
		"hp_after": hp_after, "marks": marks, "switch_ok": switch_ok}


# ── 30 气球 ──────────────────────────────────────────

func test_airballoon() -> void:
	var id := "airballoon"
	var ground_move := _test_move("地震", "ground", "physical", 80.0)
	var normal_move := _test_move("撞击", "normal", "physical", 60.0)
	# 悬浮免疫地面属性且不破裂
	_reset()
	t.held_item = id
	t.panel[0] = 4000
	t.hp = 4000
	var immune_hit := _hit(f, t, ground_move)
	_item_check(id, int(immune_hit.hp_loss) == 0 and String(t.held_item) == id
		and _count_cause(b.held_item_event_log, "air_balloon_immune") == 1
		and not t.grounded(),
		"Air Balloon grants ground immunity without popping and makes the holder float")
	# 直接伤害本体破裂，下一段读破裂状态
	_reset()
	t.held_item = id
	t.panel[0] = 4000
	t.hp = 4000
	var cast := {}
	var first := _hit_with_cast(f, t, normal_move, cast)
	var second := _hit_with_cast(f, t, ground_move, cast)
	_item_check(id, int(first.hp_loss) > 0 and String(t.held_item) == ""
		and _count_cause(b.held_item_event_log, "air_balloon_break") == 1
		and int(second.hp_loss) > 0 and t.grounded(),
		"direct damage pops the balloon and the next segment of the same cast can hit with Ground (first=%d second=%d)" % [
			int(first.hp_loss), int(second.hp_loss)])
	# 直接打替身也能破；下一段地面攻击穿过替身不再免疫
	_reset()
	t.held_item = id
	t.panel[0] = 4000
	t.hp = 4000
	t.substitute_hp = 800
	var sub_cast := {}
	var sub_hit := _hit_with_cast(f, t, normal_move, sub_cast)
	_item_check(id, int(sub_hit.hp_loss) == 0 and int(t.substitute_hp) < 800 and String(t.held_item) == ""
		and _count_cause(b.held_item_event_log, "air_balloon_break") == 1,
		"direct damage to the substitute pops the Air Balloon")
	var sub_ground := _hit_with_cast(f, t, ground_move, sub_cast)
	_item_check(id, int(sub_ground.hp_loss) == 0 and int(t.substitute_hp) < 800,
		"after the balloon pops the same cast's Ground hit reaches the substitute")
	# 天气伤害不破裂
	_reset()
	t.held_item = id
	t.ability_id = 0
	t.panel[0] = 800
	t.hp = 800
	b._apply_weather_pulse("sand")
	_item_check(id, int(t.hp) < 800 and String(t.held_item) == id,
		"weather chip damage does not pop the Air Balloon (hp=%d)" % int(t.hp))
	# Shift 闪避不破裂
	_reset()
	t.held_item = id
	t.panel[0] = 4000
	t.hp = 4000
	var ranged := _test_move("真空弹", "normal", "special", 60.0, {"kind": "projectile"})
	var dodged: bool = bool(b._apply_hit({"source": f, "target": t, "move": ranged, "cast": {}, "critical_result": _no_crit()},
		false, int(f.hp), true))
	_item_check(id, not dodged and int(t.hp) == 4000 and String(t.held_item) == id,
		"a Shift dodge neither damages the holder nor pops the Air Balloon")
	# 破裂后按实际高度判定
	_reset()
	t.held_item = id
	t.panel[0] = 4000
	t.hp = 4000
	_hit_with_cast(f, t, normal_move, {})
	t.height = 24.0
	_item_check(id, String(t.held_item) == "" and not t.grounded(),
		"after popping, groundedness follows the holder's real height")


# ── 31 黑色铁球 ──────────────────────────────────────

func test_ironball() -> void:
	var id := "ironball"
	# 速度 300 -> 150，不改写速度阶级
	_reset()
	_force_speed(f, 300)
	var base_speed := int(f.panel[5])
	f.held_item = id
	b._update_effective_speed(f)
	_item_check(id, base_speed == 300 and int(f.panel[5]) == 150 and int(f.stages.speed) == 0
		and int(b._base_speeds[f]) == 300 and is_equal_approx(HeldItems.speed_multiplier(f), 0.5),
		"speed 300 -> 150 through the shared multiplier without writing a -2 stage (%d, stage=%d)" % [
			int(f.panel[5]), int(f.stages.speed)])
	# 可飞行种族持有铁球不能起飞，只能短跳
	_reset()
	_set_species(f, FLYING_SPECIES)
	_place_melee()
	f.held_item = ""
	f.start_height_action(b.frame_number)
	var normal_fly: bool = f.flight_state == FighterClass.FlightState.FLYING
	_reset()
	_set_species(f, FLYING_SPECIES)
	_place_melee()
	f.held_item = id
	f.height = 0.0
	f.jump_clock = -1
	f.flight_state = FighterClass.FlightState.GROUNDED
	f.stamina = f.max_stamina
	f.start_height_action(b.frame_number)
	var jump_started: bool = f.jump_clock >= 0 and f.flight_state == FighterClass.FlightState.GROUNDED
	var peak := 0.0
	var stayed_grounded := true
	for i in 45:
		f.update_height(b.frame_number + i + 1)
		peak = maxf(peak, float(f.height))
		if f.flight_state == FighterClass.FlightState.FLYING:
			stayed_grounded = false
	_item_check(id, normal_fly and jump_started and peak > 0.0 and stayed_grounded
		and f.flight_state == FighterClass.FlightState.GROUNDED and is_zero_approx(f.height),
		"a can_fly species cannot stay aloft with Iron Ball but keeps a short jump (peak=%.1f grounded=%s)" % [
			peak, str(stayed_grounded)])
	# 短跳后仍可用 Shift 闪避（保留地面机动）
	_reset()
	_set_species(f, FLYING_SPECIES)
	_place_melee()
	f.held_item = id
	f.stamina = f.max_stamina
	var stamina_before := float(f.stamina)
	b._take_input(f, t, Vector2.ZERO, false, [], true, false)
	_item_check(id, int(f.dodge_clock) == 0 and float(f.stamina) < stamina_before,
		"Shift dodge is still usable while holding Iron Ball (dodge=%d)" % int(f.dodge_clock))
	# 正常下降流程：飞行途中获得铁球按正常下降落地，之后不可再次持续飞行
	_reset()
	_set_species(f, FLYING_SPECIES)
	_place_melee()
	f.held_item = ""
	f.stamina = f.max_stamina
	f.start_height_action(b.frame_number)
	var flying_before: bool = f.flight_state == FighterClass.FlightState.FLYING
	var descent_start := int(b.frame_number)
	b._give_held_item(f, id)
	var descending: bool = f.flight_state == FighterClass.FlightState.DESCENDING
	var landed := false
	for i in range(1, 80):
		f.update_height(descent_start + i)
		if f.flight_state == FighterClass.FlightState.GROUNDED:
			landed = true
			break
	var reflight := false
	if landed:
		f.jump_clock = -1
		f.stamina = f.max_stamina
		f.start_height_action(descent_start + 80)
		reflight = f.flight_state == FighterClass.FlightState.FLYING
	_item_check(id, flying_before and descending and landed and not reflight and is_zero_approx(f.height),
		"gaining Iron Ball mid-flight uses the normal descent and prevents further sustained flight")
	# 地面属性克制按强制落地处理：飞行属性不再免疫地震
	_reset()
	_set_species(t, FLYING_SPECIES)
	t.panel[0] = 4000
	t.hp = 4000
	var ground_move := _test_move("地震", "ground", "physical", 80.0)
	var immune_hit := _hit(f, t, ground_move)
	t.held_item = id
	t.hp = 4000
	var grounded_hit := _hit(f, t, ground_move)
	_item_check(id, int(immune_hit.hp_loss) == 0 and int(grounded_hit.hp_loss) > 0 and t.grounded(),
		"forced grounding removes the Flying-type Ground immunity (0 -> %d)" % int(grounded_hit.hp_loss))


# ── 32 标靶 ──────────────────────────────────────────

func test_ringtarget() -> void:
	var id := "ringtarget"
	var normal_move := _test_move("撞击", "normal", "physical", 80.0)
	var psychic_move := _test_move("精神强念", "psychic", "special", 80.0)
	_reset()
	_set_species_id_with_types(t, DEF_ID, [GHOST, POISON])
	t.panel[0] = 6000
	t.hp = 6000
	var ghost_immune := _hit(f, t, normal_move)
	t.held_item = id
	t.hp = 6000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var ghost_hit := _hit(f, t, normal_move)
	_item_check(id, int(ghost_immune.hp_loss) == 0 and int(ghost_hit.hp_loss) > 0,
		"Ring Target removes the Ghost-type Normal immunity (0 -> %d)" % int(ghost_hit.hp_loss))
	# 副属性倍率保留：精神 vs 幽灵/毒仍为 2 倍，装不装标靶数值一致
	_reset()
	_set_species_id_with_types(t, DEF_ID, [GHOST, POISON])
	t.panel[0] = 6000
	t.hp = 6000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var psychic_base := _hit(f, t, psychic_move)
	t.held_item = id
	t.hp = 6000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var psychic_item := _hit(f, t, psychic_move)
	_item_check(id, int(psychic_base.hp_loss) > 0 and int(psychic_item.hp_loss) == int(psychic_base.hp_loss),
		"secondary type multiplier is preserved (Psychic vs Ghost/Poison %d == %d)" % [
			int(psychic_base.hp_loss), int(psychic_item.hp_loss)])
	# 飘浮特性不被标靶跨过
	_reset()
	_set_species_id_with_types(t, DEF_ID, [GHOST, POISON])
	t.panel[0] = 4000
	t.hp = 4000
	t.ability_id = 26
	t.held_item = id
	var ground_move := _test_move("大地之力", "ground", "special", 80.0)
	var levitate_hit := _hit(f, t, ground_move)
	_item_check(id, int(levitate_hit.hp_loss) == 0 and int(t.hp) == 4000,
		"Levitate still blocks Ground moves even with Ring Target")
	# 蓄水/储电特性不被跨过，改用电气引擎/避雷针? 使用 Volt Absorb 10
	_reset()
	_set_species_id_with_types(t, DEF_ID, ["ground"])
	t.panel[0] = 800
	t.hp = 100
	t.ability_id = 10
	t.held_item = id
	var thunder_shock := _test_move("十万伏特", "electric", "special", 80.0)
	var absorb_before := int(t.hp)
	_hit(f, t, thunder_shock)
	_item_check(id, int(t.hp) == absorb_before + 200,
		"Volt Absorb still negates the Electric hit and heals even though Ring Target removed the Ground-type immunity (hp=%d)" % int(t.hp))
	# 实际高度/跳跃：地面波打不中正在跳跃的目标，即便持有标靶
	_reset()
	_set_species_id_with_types(t, DEF_ID, ["normal"])
	t.panel[0] = 5000
	t.hp = 5000
	t.held_item = id
	_place_melee()
	var wave := _test_move("三期地面波", "ground", "special", 80.0, {
		"kind": "ground", "arena_wide": true, "reach": 400.0, "windup": 0.1, "recovery": 0.1,
	})
	_custom_equip(f, wave, 0)
	_place_melee()
	t.jump_clock = 12
	t.height = 20.0
	t.flight_state = FighterClass.FlightState.GROUNDED
	var air_swing := _swing(0, 90)
	var air_height_during: float = float(t.height)
	_clear_action()
	_reset()
	_set_species_id_with_types(t, DEF_ID, ["normal"])
	t.panel[0] = 5000
	t.hp = 5000
	t.held_item = id
	_custom_equip(f, wave, 0)
	_place_melee()
	var standing_swing := _swing(0, 90)
	_clear_action()
	_item_check(id, int(air_swing.damage) == 0 and int(standing_swing.damage) > 0,
		"Ring Target does not let an area Ground move hit a jumping target, but hits when standing (air=%d ground=%d)" % [
			int(air_swing.damage), int(standing_swing.damage)])
	# Shift 闪避不因标靶失效
	_reset()
	_set_species_id_with_types(t, DEF_ID, [GHOST, POISON])
	t.panel[0] = 4000
	t.hp = 4000
	t.held_item = id
	var ranged := _test_move("真空弹", "normal", "special", 60.0, {"kind": "projectile"})
	var dodged: bool = bool(b._apply_hit({"source": f, "target": t, "move": ranged, "cast": {}, "critical_result": _no_crit()},
		false, int(f.hp), true))
	_item_check(id, not dodged and int(t.hp) == 4000,
		"a Shift dodge still evades the hit even with Ring Target")
	# 替身仍吸收伤害
	_reset()
	_set_species_id_with_types(t, DEF_ID, [GHOST, POISON])
	t.panel[0] = 4000
	t.hp = 4000
	t.held_item = id
	t.substitute_hp = 500
	var sub_hit := _hit_with_cast(f, t, normal_move, {})
	_item_check(id, int(sub_hit.hp_loss) == 0 and int(t.substitute_hp) < 500 and int(t.hp) == 4000,
		"Substitute still takes the hit instead of the holder even when Ring Target allows the type")


# ── 37 万能伞 ────────────────────────────────────────

func test_utilityumbrella() -> void:
	var id := "utilityumbrella"
	# 晴雨双向水火伤害：仅防守者持伞取消晴雨伤害修正
	for kind: String in ["sun", "rain"]:
		for element: String in ["fire", "water"]:
			var move := _test_move("三期天气伤害", element, "special", 80.0)
			_reset()
			_weather_start(kind)
			t.panel[0] = 6000
			t.hp = 6000
			b.hit_rng.seed = 2024
			b.condition_rng.seed = 2024
			var baseline := int(_hit(f, t, move).hp_loss)
			_reset()
			_weather_start(kind)
			f.held_item = id
			t.panel[0] = 6000
			t.hp = 6000
			b.hit_rng.seed = 2024
			b.condition_rng.seed = 2024
			var attacker_umbrella := int(_hit(f, t, move).hp_loss)
			_reset()
			_weather_start(kind)
			t.held_item = id
			t.panel[0] = 6000
			t.hp = 6000
			b.hit_rng.seed = 2024
			b.condition_rng.seed = 2024
			var defender_umbrella := int(_hit(f, t, move).hp_loss)
			var boosted: bool = (kind == "sun" and element == "fire") or (kind == "rain" and element == "water")
			var ok: bool = (attacker_umbrella == baseline) and (
				(boosted and baseline > defender_umbrella) or (not boosted and baseline < defender_umbrella))
			_item_check(id, ok and String(b._active_weather()) == kind,
				"%s %s: only the defender's umbrella neutralizes the weather modifier while field weather stays %s (base=%d atk=%d def=%d)" % [
					kind, element, kind, baseline, attacker_umbrella, defender_umbrella])
	# 检验双方持伞对命中率的不同影响。晴天 50、常态 70、雨天必中。
	for move_name: String in ["打雷", "暴风"]:
		var acc_move := {"name": move_name, "type": "electric" if move_name == "打雷" else "flying",
			"category": "special", "power": 110, "accuracy": 70}
		for kind in ["sun", "rain"]:
			for holder in ["none", "source", "target"]:
				_reset()
				_weather_start(kind)
				if holder == "source": f.held_item = id
				if holder == "target": t.held_item = id
				var roll := 60 if kind == "sun" else 80
				b.hit_rng.seed = _seed_for_accuracy_roll(roll)
				var hit := bool(b._passes_accuracy({"source": f, "target": t, "move": acc_move, "cast": {}}))
				var expected: bool = (kind == "sun") if holder == "target" else (kind == "rain")
				_item_check(id, hit == expected, "%s %s holder=%s roll=%d hit=%s" % [move_name, kind, holder, roll, str(hit)])
	for holder in [false, true]:
		_reset(102)
		_weather_start("sun")
		if holder: f.held_item = id
		_item_check(id, Status.apply(b,f,"麻痹",t) == holder, "Leaf Guard in sun holder=%s" % holder)
		_reset()
		_weather_start("sun")
		if holder: f.held_item = id
		_item_check(id, Status.apply(b,f,"冰冻",t) == holder, "sun freeze check holder=%s" % holder)
	# 日光招式：晴天仍需储能（不跳过前摇），雨天不被减半
	_reset()
	_weather_start("sun")
	_equip(f, "solar_beam", 0)
	_place_melee()
	_calm_enemy()
	b.switch_left = 0
	b.advance(Vector2.ZERO, false, [0], Vector2.ZERO, [])
	var sun_no_umbrella_phase := String(f.pending_cast.get("solar_phase", ""))
	var sun_no_umbrella_windup := int(f.windup_left)
	_clear_action()
	_reset()
	_weather_start("sun")
	f.held_item = id
	_equip(f, "solar_beam", 0)
	_place_melee()
	_calm_enemy()
	b.switch_left = 0
	b.advance(Vector2.ZERO, false, [0], Vector2.ZERO, [])
	var sun_umbrella_phase := String(f.pending_cast.get("solar_phase", ""))
	var sun_umbrella_windup := int(f.windup_left)
	_clear_action()
	_item_check(id, sun_no_umbrella_phase == "fire" and sun_umbrella_phase == "charge"
		and sun_umbrella_windup > sun_no_umbrella_windup,
		"umbrella holder still charges Solar Beam in sun (%s %d frames vs %s %d frames)" % [
			sun_umbrella_phase, sun_umbrella_windup, sun_no_umbrella_phase, sun_no_umbrella_windup])
	var solar_move: Dictionary = Roster.get_move("solar_beam").duplicate(true)
	_reset()
	_weather_start("rain")
	t.panel[0] = 6000
	t.hp = 6000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var rain_solar := int(_hit(f, t, solar_move).hp_loss)
	_reset()
	_weather_start("rain")
	f.held_item = id
	t.panel[0] = 6000
	t.hp = 6000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var umbrella_rain_solar := int(_hit(f, t, solar_move).hp_loss)
	_item_check(id, rain_solar > 0 and umbrella_rain_solar > rain_solar,
		"umbrella holder's Solar Beam is not halved in rain (%d -> %d)" % [rain_solar, umbrella_rain_solar])
	# 天气回复与特性：干燥皮肤晴天扣血/雨天回复、雨盘、湿润之躯
	_reset(87)
	_weather_start("sun")
	f.panel[0] = 800
	f.hp = 800
	b._weather_abilities("sun")
	var dry_sun_loss := 800 - int(f.hp)
	_reset(87)
	_weather_start("sun")
	f.held_item = id
	f.panel[0] = 800
	f.hp = 800
	b._weather_abilities("sun")
	_item_check(id, dry_sun_loss == 100 and int(f.hp) == 800,
		"Dry Skin sun chip is prevented by Utility Umbrella (%d -> 0)" % dry_sun_loss)
	_reset(44)
	_weather_start("rain")
	f.panel[0] = 800
	f.hp = 400
	b._weather_abilities("rain")
	var dish_heal := int(f.hp) - 400
	_reset(44)
	_weather_start("rain")
	f.held_item = id
	f.panel[0] = 800
	f.hp = 400
	b._weather_abilities("rain")
	_item_check(id, dish_heal == 50 and int(f.hp) == 400,
		"Rain Dish rain healing is prevented by Utility Umbrella (%d -> 0)" % dish_heal)
	_reset(87)
	_weather_start("rain")
	f.panel[0] = 800
	f.hp = 400
	b._weather_abilities("rain")
	var dry_rain_heal := int(f.hp) - 400
	_reset(87)
	_weather_start("rain")
	f.held_item = id
	f.panel[0] = 800
	f.hp = 400
	b._weather_abilities("rain")
	_item_check(id, dry_rain_heal == 100 and int(f.hp) == 400,
		"Dry Skin rain healing is prevented by Utility Umbrella (%d -> 0)" % dry_rain_heal)
	_reset(93)
	_weather_start("rain")
	f.major = "灼伤"
	b._weather_abilities("rain")
	var hydration_cleared: bool = String(f.major).is_empty()
	_reset(93)
	_weather_start("rain")
	f.held_item = id
	f.major = "灼伤"
	b._weather_abilities("rain")
	_item_check(id, hydration_cleared and String(f.major) == "灼伤",
		"Hydration cures status in rain without umbrella but not for an umbrella holder")
	# 太阳之力：晴天特攻提升与扣血被伞挡下
	_reset(94)
	_weather_start("sun")
	f.panel[0] = 800
	f.hp = 800
	t.panel[0] = 6000
	t.hp = 6000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var solar_power_sun := int(_hit(f, t, _test_move("三期特攻", "normal", "special", 80.0)).hp_loss)
	_reset(94)
	_weather_start("sun")
	f.held_item = id
	t.panel[0] = 6000
	t.hp = 6000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var solar_power_umbrella := int(_hit(f, t, _test_move("三期特攻", "normal", "special", 80.0)).hp_loss)
	_item_check(id, solar_power_sun > solar_power_umbrella and solar_power_umbrella > 0,
		"Solar Power sun attack boost is ignored for an umbrella holder (%d vs %d)" % [
			solar_power_sun, solar_power_umbrella])
	_reset(94)
	f.panel[0] = 800
	f.hp = 800
	b.weather.clear()
	b.weather.start_for("sun", b.frame_number, 601)
	_calm_enemy()
	_advance_frames(1)
	var solar_power_loss := 800 - int(f.hp)
	_reset(94)
	f.held_item = id
	f.panel[0] = 800
	f.hp = 800
	b.weather.clear()
	b.weather.start_for("sun", b.frame_number, 601)
	_calm_enemy()
	_advance_frames(1)
	_item_check(id, solar_power_loss == 100 and int(f.hp) == 800,
		"Solar Power sun HP loss is prevented by Utility Umbrella (%d -> 0)" % solar_power_loss)
	# 速度特性：叶绿素被挡，非持有者维持；拨沙/拨雪照常
	_reset(34)
	_force_speed(f, 100)
	_weather_start("sun")
	b._update_effective_speed(f)
	var chloro_plain := int(f.panel[5])
	_reset(34)
	_force_speed(f, 100)
	_weather_start("sun")
	f.held_item = id
	b._update_effective_speed(f)
	_item_check(id, chloro_plain == 200 and int(f.panel[5]) == 100,
		"Chlorophyll speed doubling in sun is ignored by Utility Umbrella (%d -> %d)" % [
			chloro_plain, int(f.panel[5])])
	_reset(33, 33)
	_force_speed(f, 100)
	_force_speed(t, 100)
	_weather_start("rain")
	f.held_item = id
	b._update_effective_speed(f)
	b._update_effective_speed(t)
	_item_check(id, int(f.panel[5]) == 100 and int(t.panel[5]) == 200,
		"umbrella holder with Swift Swim stays at 100 while a non-holder on the same field still doubles to 200")
	_reset(202)
	_force_speed(f, 100)
	_weather_start("snow")
	f.held_item = id
	b._update_effective_speed(f)
	_item_check(id, int(f.panel[5]) == 200 and String(b._active_weather()) == "snow",
		"Slush Rush in snow is unaffected by Utility Umbrella (%d)" % int(f.panel[5]))
	_reset(146)
	_force_speed(f, 100)
	_weather_start("sand")
	f.held_item = id
	b._update_effective_speed(f)
	_item_check(id, int(f.panel[5]) == 200 and String(b._active_weather()) == "sand",
		"Sand Rush in sand is unaffected by Utility Umbrella (%d)" % int(f.panel[5]))
	_reset()
	_weather_start("sand")
	f.held_item = id
	f.panel[0] = 800
	f.hp = 800
	b._apply_weather_pulse("sand")
	_item_check(id, int(f.hp) == 750 and String(f.held_item) == id,
		"sandstorm chip still applies to an umbrella holder (%d -> %d)" % [800, int(f.hp)])

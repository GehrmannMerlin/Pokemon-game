extends "res://tests/held_item_phase3_base.gd"
## 批次 C（11）：讲究 3、突击背心、节拍器、心灵香草、强力香草、先制之爪、后攻之尾、对焦镜、释陀果。

const IDS := [
	"choiceband", "choicescarf", "choicespecs", "assaultvest", "metronome",
	"mentalherb", "powerherb", "quickclaw", "laggingtail", "zoomlens", "custapberry",
]
const STEP := 1.0 / 60.0


func _batch_title() -> String:
	return "三期批次C"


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
			"choiceband":
				test_choice_damage(id, "attack", true)
				test_choice_lock(id)
				test_choice_wait(id)
			"choicescarf":
				test_choicescarf(id)
				test_choice_lock(id)
				test_choice_wait(id)
			"choicespecs":
				test_choice_damage(id, "special_attack", false)
				test_choice_lock(id)
				test_choice_wait(id)
			"assaultvest":
				test_assaultvest(id)
			"metronome":
				test_metronome(id)
			"mentalherb":
				test_mentalherb(id)
			"powerherb":
				test_powerherb(id)
			"quickclaw":
				test_quickclaw(id)
			"laggingtail":
				test_laggingtail(id)
			"zoomlens":
				test_zoomlens(id)
			"custapberry":
				test_custapberry(id)
		_lifecycle_probe(id, info)


func _test_move(move_name: String, element := "normal", category := "physical", power := 80.0, extra := {}) -> Dictionary:
	var move := {
		"name": move_name, "type": element, "category": category,
		"kind": "status" if category == "status" else "melee",
		"power": power, "accuracy": 0, "always_hits": true,
		"windup": 0.1, "recovery": 0.1, "stamina": 0.0, "pp": 20, "reach": 60.0,
	}
	move.merge(extra, true)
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
		"cooldown_total": int(f.cooldown_totals[slot]),
		"events": b.held_item_event_log.slice(log_before),
	}


func _start_windup_probe(slot := 0) -> Dictionary:
	_calm_enemy()
	b.switch_left = 0
	f.released_slot = -1
	f.attack_flash = 0
	f.recovery_left = 0
	b.advance(Vector2.ZERO, false, [slot], Vector2.ZERO, [])
	var out := {
		"started": bool(f.action_slot == slot) or bool(f.released_slot == slot),
		"windup": int(f.windup_left), "total": int(f.windup_timer.total),
		"mode": String(f.windup_timer.windup_mode), "notice": String(f.windup_item_notice),
		"until": int(f.windup_item_until), "held": String(f.held_item),
		"pending": f.pending_cast.duplicate(), "released": bool(f.released_slot == slot),
	}
	_clear_action()
	return out


func test_choice_damage(id: String, stat: String, boosted_physical: bool) -> void:
	var physical_move := _test_move("三期物攻", "normal", "physical", 80.0)
	var special_move := _test_move("三期特攻", "normal", "special", 80.0)
	_reset()
	t.panel[0] = 6000
	t.hp = 6000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var base_phys: int = int(_hit(f, t, physical_move)["hp_loss"])
	_reset()
	t.panel[0] = 6000
	t.hp = 6000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var base_spec: int = int(_hit(f, t, special_move)["hp_loss"])
	_reset()
	f.held_item = id
	t.panel[0] = 6000
	t.hp = 6000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var item_phys: int = int(_hit(f, t, physical_move)["hp_loss"])
	_reset()
	f.held_item = id
	t.panel[0] = 6000
	t.hp = 6000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var item_spec: int = int(_hit(f, t, special_move)["hp_loss"])
	var other_stat := "special_attack" if stat == "attack" else "attack"
	var mult_ok: bool = is_equal_approx(b._held_stat_multiplier(f, stat), 1.5) \
		and is_equal_approx(b._held_stat_multiplier(f, other_stat), 1.0)
	if boosted_physical:
		_item_check(id, item_phys > base_phys and item_spec == base_spec and mult_ok,
			"physical damage x1.5 (%d -> %d), special unchanged (%d == %d), stat multipliers only attack" % [
				base_phys, item_phys, base_spec, item_spec])
	else:
		_item_check(id, item_spec > base_spec and item_phys == base_phys and mult_ok,
			"special damage x1.5 (%d -> %d), physical unchanged (%d == %d), stat multipliers only special_attack" % [
				base_spec, item_spec, base_phys, item_phys])


func test_choicescarf(id: String) -> void:
	# 速度 100 -> 150，移速、前摇、冷却随之变化
	_reset()
	_force_speed(f, 100)
	var base_speed: int = int(f.panel[5])
	var base_move_speed := float(f.move_speed)
	var base_windup_move := _test_move("三期速度测试", "normal", "physical", 80.0, {"windup": 0.4, "reach": 80.0})
	_custom_equip(f, base_windup_move, 0)
	_place_melee()
	var base_probe := _start_windup_probe(0)
	f.held_item = id
	b._update_effective_speed(f)
	_custom_equip(f, base_windup_move, 0)
	_place_melee()
	var scarf_speed: int = int(f.panel[5])
	var scarf_move_speed := float(f.move_speed)
	var scarf_probe := _start_windup_probe(0)
	_item_check(id, base_speed == 100 and scarf_speed == 150
		and is_equal_approx(base_move_speed, 144.0)
		and is_equal_approx(scarf_move_speed, 144.0 * pow(1.5, 0.30)),
		"effective speed 100 -> 150 (%d -> %d), move speed %.2f -> %.2f" % [
			base_speed, scarf_speed, base_move_speed, scarf_move_speed])
	_item_check(id, int(base_probe.total) == 24 and int(scarf_probe.total) == 23,
		"0.4s windup shortens 24 -> 23 frames with the higher speed (%d -> %d)" % [
			int(base_probe.total), int(scarf_probe.total)])
	# 冷却 420 -> 396 帧
	var cd_move := _test_move("三期冷却测试", "normal", "physical", 80.0, {"windup": 0.1, "reach": 80.0})
	_reset()
	_force_speed(f, 100)
	_custom_equip(f, cd_move, 0)
	_place_melee()
	t.panel[0] = 5000
	t.hp = 5000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var base_cast := _swing(0, 60)
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	b._update_effective_speed(f)
	_custom_equip(f, cd_move, 0)
	_place_melee()
	t.panel[0] = 5000
	t.hp = 5000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var scarf_cast := _swing(0, 60)
	var expected_base := int(ceil(7.0 / STEP - 1e-9))
	var expected_scarf := int(ceil(7.0 / STEP * pow(1.5, -0.15) - 1e-9))
	_item_check(id, bool(base_cast.released) and bool(scarf_cast.released)
		and int(base_cast.cooldown_total) == expected_base
		and int(scarf_cast.cooldown_total) == expected_scarf
		and expected_scarf < expected_base,
		"cooldown total %d -> %d frames (expected %d -> %d)" % [
			int(base_cast.cooldown_total), int(scarf_cast.cooldown_total), expected_base, expected_scarf])
	# 麻痹后再解除，冷却进度保持
	var cd_before := int(f.cooldowns[0])
	Status.apply(b, f, "麻痹", t, 0, false)
	var cd_para := int(f.cooldowns[0])
	Status.clear(b, f, "麻痹", false)
	var cd_after := int(f.cooldowns[0])
	_item_check(id, cd_before > 0 and cd_para > cd_before and absi(cd_after - cd_before) <= 2,
		"paralysis slows and lengthens the cooldown, curing restores progress (%d -> %d -> %d)" % [
			cd_before, cd_para, cd_after])


func test_choice_lock(id: String) -> void:
	var lock_move := _test_move("三期讲究招", "normal", "physical", 80.0, {"windup": 0.4, "reach": 80.0})
	var backup_move := _test_move("三期备用招", "normal", "physical", 60.0, {"windup": 0.1, "reach": 80.0})
	# 打断不锁
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	_custom_equip(f, lock_move, 0)
	_place_melee()
	_calm_enemy()
	b.switch_left = 0
	b.advance(Vector2.ZERO, false, [0], Vector2.ZERO, [])
	var started: bool = f.action_slot == 0
	b._cancel(f)
	_clear_action()
	_item_check(id, started and String(f.choice_lock_move) == "" and int(f.choice_lock_slot) == -1,
		"interrupting the windup does not lock a move")
	# 正常释放后锁招
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	_custom_equip(f, lock_move, 0)
	_custom_equip(f, backup_move, 1)
	_place_melee()
	t.panel[0] = 5000
	t.hp = 5000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var held_before := String(f.held_item)
	var res := _swing(0, 60)
	_item_check(id, bool(res.released) and String(f.choice_lock_move) == "三期讲究招"
		and int(f.choice_lock_slot) == 0 and String(f.choice_lock_item) == id and String(f.held_item) == held_before,
		"release locks the first move and records the item")
	# 其他槽不可起手、锁招 PP 不白扣
	var backup_pp := int(f.pp_left[1])
	var locked_pp := int(f.pp_left[0])
	for i in 4:
		b.advance(Vector2.ZERO, false, [1] if i == 0 else [], Vector2.ZERO, [])
	var other_blocked: bool = f.action_slot < 0 and int(f.pp_left[1]) == backup_pp
	for i in 4:
		b.advance(Vector2.ZERO, false, [0] if i == 0 else [], Vector2.ZERO, [])
	var cooldown_blocked: bool = f.action_slot < 0 and int(f.pp_left[0]) == locked_pp and String(f.last_move) == "三期讲究招"
	_item_check(id, other_blocked and cooldown_blocked,
		"other slots are blocked and the cooling locked slot does not fall back to Struggle (other=%s cd=%s)" % [
			str(other_blocked), str(cooldown_blocked)])
	# 挥空也锁招并扣 PP
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	var shaky := _test_move("三期挥空招", "normal", "physical", 60.0, {"windup": 0.1, "reach": 80.0, "accuracy": 50.0})
	shaky.erase("always_hits")
	_custom_equip(f, shaky, 0)
	_place_melee()
	t.panel[0] = 5000
	t.hp = 5000
	b.hit_rng.seed = _seed_for_accuracy_roll(100)
	b.condition_rng.seed = 2024
	var miss_cast := _swing(0, 40)
	_item_check(id, bool(miss_cast.released) and int(miss_cast.damage) == 0
		and int(miss_cast.pp_after) == int(miss_cast.pp_before) - 1
		and String(f.choice_lock_move) == "三期挥空招" and int(f.choice_lock_slot) == 0,
		"a missed move still pays PP and locks (damage=%d pp=%d->%d lock=%s slot=%d)" % [
			int(miss_cast.damage), int(miss_cast.pp_before), int(miss_cast.pp_after),
			String(f.choice_lock_move), int(f.choice_lock_slot)])
	# 锁招槽 PP 归零：挣扎可用、last_move 为挣扎、原锁保持
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	_custom_equip(f, lock_move, 0)
	_custom_equip(f, backup_move, 1)
	_place_melee()
	t.panel[0] = 5000
	t.hp = 5000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	_swing(0, 60)
	f.pp_left[0] = 0
	_clear_action()
	_place_melee()
	var backup_pp2 := int(f.pp_left[1])
	var struggle_res := _swing(0, 60)
	_item_check(id, bool(struggle_res.released) and String(f.last_move) == "挣扎"
		and String(f.choice_lock_move) == "三期讲究招" and String(f.held_item) == id
		and int(f.pp_left[1]) == backup_pp2,
		"an empty locked slot uses Struggle, sets last_move=挣扎 and keeps the lock (last=%s lock=%s)" % [
			String(f.last_move), String(f.choice_lock_move)])
	# 换下清锁、保留冷却
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	_custom_equip(f, lock_move, 0)
	_place_melee()
	t.panel[0] = 5000
	t.hp = 5000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	_swing(0, 60)
	var cd := int(f.cooldowns[0])
	f.position = Vector2(370, 480)
	t.position = Vector2(420, 480)
	b._switch_party_member(0, 1, Vector2(370, 480))
	b._switch_party_member(0, 0, Vector2(370, 480))
	_item_check(id, String(f.held_item) == id and String(f.choice_lock_move) == ""
		and int(f.choice_lock_slot) == -1 and int(f.cooldowns[0]) == cd and cd > 0,
		"switching out clears the lock and keeps the slot cooldown (item=%s lock='%s' slot=%d cd=%d/%d)" % [
			String(f.held_item), String(f.choice_lock_move), int(f.choice_lock_slot), int(f.cooldowns[0]), cd])


func test_assaultvest(id: String) -> void:
	var physical_move := _test_move("三期物攻", "normal", "physical", 80.0)
	var special_move := _test_move("三期特攻", "normal", "special", 80.0)
	# 特防 ×1.5，物防不变
	_reset()
	t.panel[0] = 6000
	t.hp = 6000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var base_phys: int = int(_hit(f, t, physical_move)["hp_loss"])
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var base_spec: int = int(_hit(f, t, special_move)["hp_loss"])
	_reset()
	t.held_item = id
	t.panel[0] = 6000
	t.hp = 6000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var vest_phys: int = int(_hit(f, t, physical_move)["hp_loss"])
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var vest_spec: int = int(_hit(f, t, special_move)["hp_loss"])
	_item_check(id, vest_phys == base_phys and vest_spec < base_spec
		and is_equal_approx(b._held_stat_multiplier(t, "special_defense"), 1.5)
		and is_equal_approx(b._held_stat_multiplier(t, "defense"), 1.0),
		"special defense x1.5 lowers special damage (%d -> %d), physical unchanged (%d == %d)" % [
			base_spec, vest_spec, base_phys, vest_phys])
	# 变化技不能起手（真实输入）
	_reset()
	t.held_item = id
	_custom_equip(t, _test_move("三期变化", "normal", "status", 0.0), 0)
	_custom_equip(t, _test_move("三期伤害", "normal", "special", 50.0), 1)
	_place_melee()
	var status_pp := int(t.pp_left[0])
	var t_last_before := String(t.last_move)
	for i in 8:
		b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [0] if i == 0 else [])
	var status_blocked: bool = t.action_slot < 0 and int(t.pp_left[0]) == status_pp and String(t.last_move) == t_last_before
	var dmg_pp := int(t.pp_left[1])
	var dmg_started := false
	for i in 20:
		b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [1] if i == 0 else [])
		if t.action_slot == 1 or String(t.last_move) == "三期伤害":
			dmg_started = true
		if int(t.pp_left[1]) < dmg_pp:
			break
	_item_check(id, status_blocked and dmg_started and int(t.pp_left[1]) == dmg_pp - 1,
		"status moves cannot be selected while damaging moves still start (blocked=%s started=%s pp=%d->%d)" % [
			str(status_blocked), str(dmg_started), dmg_pp, int(t.pp_left[1])])
	# 全部配招为变化技：挣扎
	_reset()
	t.held_item = id
	_custom_equip(t, _test_move("三期变化甲", "normal", "status", 0.0), 0)
	_custom_equip(t, _test_move("三期变化乙", "normal", "status", 0.0), 1)
	_custom_equip(t, _test_move("三期变化丙", "normal", "status", 0.0), 2)
	_custom_equip(t, _test_move("三期变化丁", "normal", "status", 0.0), 3)
	_place_melee()
	t.panel[0] = 5000
	t.hp = 5000
	var needs_struggle: bool = b._needs_struggle_for(t)
	var struggle_started := false
	var struggle_released := false
	for i in 40:
		b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [0] if i == 0 else [])
		if t.action_slot == 0:
			struggle_started = true
		if t.released_slot == 0 and t.action_slot < 0:
			struggle_released = true
		if struggle_released and t.recovery_left == 0:
			break
	_item_check(id, needs_struggle and struggle_started and struggle_released and String(t.last_move) == "挣扎",
		"all-status loadout opens Struggle (needs=%s started=%s released=%s last=%s)" % [
			str(needs_struggle), str(struggle_started), str(struggle_released), String(t.last_move)])
	# AI 不选变化技，全变化时选挣扎
	_reset()
	t.held_item = id
	_custom_equip(t, _test_move("三期变化甲", "normal", "status", 0.0, {"self_stages": {"attack": 2}}), 0)
	_custom_equip(t, _test_move("三期物攻", "normal", "physical", 60.0), 1)
	_custom_equip(t, _test_move("三期变化乙", "normal", "status", 0.0, {"self_stages": {"defense": 2}}), 2)
	_custom_equip(t, _test_move("三期特攻", "normal", "special", 60.0), 3)
	_place_melee()
	t.stamina = t.max_stamina
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var ai_ok := true
	var seen_attack := 0
	for seed_value in range(1, 25):
		b.hit_rng.seed = seed_value
		b.condition_rng.seed = seed_value
		var slot: int = int(b._computer_attack_slot(40.0, Vector2(40.0, 0.0)))
		if slot == 0 or slot == 2:
			ai_ok = false
		elif slot == 1 or slot == 3:
			seen_attack += 1
	_item_check(id, ai_ok and seen_attack == 24 and not b._slot_item_usable(t, 0) and not b._slot_item_usable(t, 2),
		"AI never picks status slots while wearing Assault Vest and uses damaging slots instead (attack=%d/24)" % seen_attack)
	_reset()
	t.held_item = id
	_custom_equip(t, _test_move("三期变化甲", "normal", "status", 0.0, {"self_stages": {"attack": 2}}), 0)
	_custom_equip(t, _test_move("三期变化乙", "normal", "status", 0.0, {"self_stages": {"defense": 2}}), 1)
	_custom_equip(t, _test_move("三期变化丙", "normal", "status", 0.0, {"self_stages": {"special_attack": 2}}), 2)
	_custom_equip(t, _test_move("三期变化丁", "normal", "status", 0.0, {"self_stages": {"special_defense": 2}}), 3)
	_place_melee()
	t.stamina = t.max_stamina
	var ai_struggle := true
	var seen := 0
	for i in 12:
		b.hit_rng.seed = i + 1
		b.condition_rng.seed = i + 1
		var slot: int = int(b._computer_attack_slot(40.0, Vector2(40.0, 0.0)))
		if slot != 0:
			ai_struggle = false
		else:
			seen += 1
	_item_check(id, ai_struggle and seen == 12 and b._needs_struggle_for(t),
		"AI uses Struggle (slot 0) when every move is status (seen=%d)" % seen)


func test_metronome(id: String) -> void:
	var combo_move := _test_move("三期节拍招", "normal", "physical", 120.0, {"windup": 0.1, "reach": 80.0})
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	_custom_equip(f, combo_move, 0)
	_place_melee()
	t.panel[0] = 20000
	t.hp = 20000
	b.condition_rng.seed = 2024
	var damages: Array[int] = []
	var cast_tiers: Array[int] = []
	var cast_mults: Array[float] = []
	var tiers_after: Array[int] = []
	for i in 7:
		f.cooldowns[0] = 0
		f.cooldown_totals[0] = 0
		_place_melee()
		b.hit_rng.seed = 2024
		var res := _swing(0, 80)
		damages.append(int(res.damage))
		cast_tiers.append(int(res.cast.get("metronome_tier", -1)))
		cast_mults.append(float(res.cast.get("metronome_multiplier", -1.0)))
		tiers_after.append(int(f.metronome_tier))
	var expected_tiers: Array[int] = [0, 1, 2, 3, 4, 5, 5]
	var expected_mults: Array[float] = [1.0, 1.2, 1.4, 1.6, 1.8, 2.0, 2.0]
	var expected_after: Array[int] = [1, 2, 3, 4, 5, 5, 5]
	var tiers_ok := cast_tiers == expected_tiers and tiers_after == expected_after
	var mults_ok := true
	for i in cast_mults.size():
		if not is_equal_approx(cast_mults[i], expected_mults[i]):
			mults_ok = false
	var dmg_ascending := true
	for i in range(1, 6):
		if damages[i] <= damages[i - 1]:
			dmg_ascending = false
	if damages[6] != damages[5]:
		dmg_ascending = false
	_item_check(id, tiers_ok and mults_ok and dmg_ascending and String(f.held_item) == id,
		"seven consecutive casts: tiers %s mults %s damages %s" % [str(cast_tiers), str(cast_mults), str(damages)])
	# 换招重置
	_custom_equip(f, _test_move("三期换招", "normal", "physical", 120.0, {"windup": 0.1, "reach": 80.0}), 1)
	_place_melee()
	f.cooldowns.fill(0)
	f.cooldown_totals.fill(0)
	var switched := _swing(1, 80)
	_item_check(id, int(switched.cast.get("metronome_tier", -1)) == 0
		and is_equal_approx(float(switched.cast.get("metronome_multiplier", -1.0)), 1.0)
		and String(f.metronome_move) == "三期换招",
		"switching to another move resets the chain to x1.0 (tier=%s)" % str(switched.cast.get("metronome_tier", -1)))
	# 移动与等待不断连
	_place_melee()
	f.cooldowns.fill(0)
	f.cooldown_totals.fill(0)
	var second := _swing(1, 80)
	for i in 10:
		b.advance(Vector2(1.0, 0.0), false, [], Vector2.ZERO, [])
	for i in 6:
		b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_place_melee()
	f.cooldowns.fill(0)
	f.cooldown_totals.fill(0)
	var third := _swing(1, 80)
	_item_check(id, int(second.cast.get("metronome_tier", -1)) == 1
		and int(third.cast.get("metronome_tier", -1)) == 2
		and int(third.damage) > int(second.damage),
		"moving and waiting preserve the chain (tiers %s -> %s, damage %d -> %d)" % [
			str(second.cast.get("metronome_tier", -1)), str(third.cast.get("metronome_tier", -1)),
			int(second.damage), int(third.damage)])
	# 失手断连
	f.moves[1]["accuracy"] = 50.0
	f.moves[1].erase("always_hits")
	_place_melee()
	f.cooldowns.fill(0)
	f.cooldown_totals.fill(0)
	b.hit_rng.seed = _seed_for_accuracy_roll(100)
	b.condition_rng.seed = 2024
	var missed := _swing(1, 60)
	var after_miss_tier: int = int(f.metronome_tier)
	var after_miss_open: bool = bool(f.metronome_cast_open)
	f.moves[1]["accuracy"] = 0
	f.moves[1]["always_hits"] = true
	_place_melee()
	f.cooldowns.fill(0)
	f.cooldown_totals.fill(0)
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var recovered := _swing(1, 80)
	_item_check(id, bool(missed.released) and int(missed.damage) == 0 and after_miss_tier == 0
		and not after_miss_open and int(recovered.cast.get("metronome_tier", -1)) == 0
		and is_equal_approx(float(recovered.cast.get("metronome_multiplier", -1.0)), 1.0),
		"a missed cast breaks the chain (tier=%d open=%s next=%s)" % [
			after_miss_tier, str(after_miss_open), str(recovered.cast.get("metronome_tier", -1))])
	# 连发只升一档且本次倍率按起手档位
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	_custom_equip(f, _test_move("三期连发", "normal", "physical", 40.0,
		{"windup": 0.4, "reach": 80.0, "contact_hits": 5}), 0)
	_place_melee()
	t.panel[0] = 5000
	t.hp = 5000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var multi := _swing(0, 200)
	_item_check(id, bool(multi.released) and int(multi.damage) > 0 and int(f.metronome_tier) == 1
		and int(multi.cast.get("metronome_tier", -1)) == 0
		and is_equal_approx(float(multi.cast.get("metronome_multiplier", -1.0)), 1.0),
		"a five-hit cast only advances one tier and keeps its starting multiplier (tier=%d dmg=%d)" % [
			int(f.metronome_tier), int(multi.damage)])
	# 未结算的上一发不预支奖励
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	var probe_move := _test_move("三期直接检查", "normal", "physical", 80.0)
	f.metronome_slot = 0
	f.metronome_move = "三期直接检查"
	f.metronome_tier = 3
	f.metronome_cast_open = true
	f.metronome_open_cast_id = 999
	var direct_cast := {"held_item_cast_id": 5}
	b._metronome_begin(f, probe_move, 0, direct_cast)
	_item_check(id, int(direct_cast.get("metronome_tier", -1)) == 0
		and is_equal_approx(float(direct_cast.get("metronome_multiplier", -1.0)), 1.0),
		"an unresolved previous cast cannot prepay the next multiplier (tier=%s)" % str(direct_cast.get("metronome_tier", -1)))
	# 换人重置
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	_custom_equip(f, _test_move("三期换人招", "normal", "physical", 80.0, {"windup": 0.1, "reach": 80.0}), 0)
	_place_melee()
	t.panel[0] = 5000
	t.hp = 5000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	_swing(0, 80)
	var tier_before: int = int(f.metronome_tier)
	f.position = Vector2(370, 480)
	t.position = Vector2(420, 480)
	b._switch_party_member(0, 1, Vector2(370, 480))
	b._switch_party_member(0, 0, Vector2(370, 480))
	_item_check(id, tier_before == 1 and int(f.metronome_tier) == 0
		and not f.metronome_cast_open and String(f.metronome_move) == "" and int(f.metronome_slot) == -1
		and String(f.held_item) == id,
		"switching out resets the metronome chain and keeps the item")


func test_mentalherb(id: String) -> void:
	var keys := ["着迷", "挑衅", "再来一次", "无理取闹", "定身法", "回复封锁"]
	for key: String in keys:
		_reset()
		f.held_item = id
		f.battle_gender = "male"
		t.battle_gender = "female"
		f.last_move = "撞击"
		var applied: bool = Status.apply(b, f, key, t, 0, false, "撞击" if key == "定身法" else "")
		var any_left := false
		for mental_key in keys:
			if f.effects.has(mental_key):
				any_left = true
		var cures: Array = b.held_item_event_log.filter(func(e: Dictionary) -> bool: return String(e.get("cause", "")) == "mental_herb_cure")
		var cured_match: bool = false
		var cured_list: Array = []
		if not cures.is_empty():
			var raw: Variant = cures.back().get("cured_statuses", [])
			if raw is Array:
				cured_list = raw
				cured_match = key in cured_list
		_item_check(id, applied and not any_left and String(f.held_item) == "" and cured_match,
			"%s is cured after consumption (effects_left=%s cured=%s held='%s')" % [
				key, str(any_left), str(cured_list), String(f.held_item)])
	# 一次清除多项已有约束
	_reset()
	f.held_item = id
	f.effects["着迷"] = 300
	f.effects["挑衅"] = 300
	f.effects["再来一次"] = 300
	f.effects["无理取闹"] = 300
	f.effects["定身法"] = 300
	Status.apply(b, f, "回复封锁", t, 0, false)
	var leftovers := 0
	for mental_key in keys:
		if f.effects.has(mental_key):
			leftovers += 1
	var batch_cures: Array = b.held_item_event_log.filter(func(e: Dictionary) -> bool: return String(e.get("cause", "")) == "mental_herb_cure")
	var batch_list: Array = []
	if not batch_cures.is_empty():
		var raw_batch: Variant = batch_cures.back().get("cured_statuses", [])
		if raw_batch is Array:
			batch_list = raw_batch
	_item_check(id, leftovers == 0 and String(f.held_item) == "" and batch_list.size() == 6,
		"one trigger clears all six pre-existing conditions (cured=%s)" % str(batch_list))
	# 同帧复合：挑衅后回复封锁由帧末 flush 清掉
	_reset()
	f.held_item = id
	b._pending_markers.append({"fighter": f, "source": t, "marker": "挑衅",
		"move": {"name": "三期挑衅", "type": "dark", "category": "status"}, "cast_id": 1, "hit_id": 1})
	b._pending_markers.append({"fighter": f, "source": t, "marker": "回复封锁",
		"move": {"name": "三期回复封锁", "type": "psychic", "category": "status"}, "cast_id": 1, "hit_id": 2})
	b._apply_frame_effects()
	_item_check(id, not f.effects.has("挑衅") and not f.effects.has("回复封锁")
		and String(f.held_item) == "" and b._mental_herb_frame_clears.is_empty(),
		"same-frame Taunt + Heal Block leaves neither effect (taunt=%s block=%s)" % [
			str(f.effects.has("挑衅")), str(f.effects.has("回复封锁"))])
	# 混乱 / 畏缩不消耗
	_reset()
	f.held_item = id
	Status.apply(b, f, "混乱", t, 0, false)
	var confused_kept: bool = String(f.held_item) == id and f.effects.has("混乱")
	Status.clear(b, f, "混乱", false)
	Status.apply(b, f, "畏缩", t, 0, false)
	_item_check(id, confused_kept and f.effects.has("畏缩") and String(f.held_item) == id,
		"confusion and flinch do not consume the herb (confused=%s flinched=%s)" % [
			str(confused_kept), str(f.effects.has("畏缩"))])


func test_powerherb(id: String) -> void:
	# 日光束无晴：跳过储能，仍付 PP / 体力 / 冷却
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	var solar := _equip(f, "solar_beam", 0)
	_place_melee()
	t.panel[0] = 5000
	t.hp = 5000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var stamina_before: float = f.stamina
	var solar_res := _swing(0, 80)
	var skip_count := _count_cause(solar_res.events, "power_herb_skip")
	_item_check(id, bool(solar_res.released) and String(f.held_item) == ""
		and int(solar_res.pp_after) == int(solar_res.pp_before) - 1
		and solar_res.pp_after == 9
		and int(solar_res.cooldown_total) > 0
		and stamina_before - f.stamina >= float(solar.get("stamina", 0.0)) - 0.001
		and skip_count == 1 and not f.solar_charge.active()
		and int(solar_res.started_frame) >= 0 and int(solar_res.released_frame) - int(solar_res.started_frame) <= 18,
		"Power Herb skips Solar Beam charge, pays PP/stamina/cooldown, logs once (pp=%d->%d cd=%d frames=%d logs=%d)" % [
			int(solar_res.pp_before), int(solar_res.pp_after), int(solar_res.cooldown_total),
			int(solar_res.released_frame) - int(solar_res.started_frame), skip_count])
	# 释放后弹道命中
	for i in 80:
		b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
		if int(t.hp) < 5000:
			break
	_item_check(id, int(t.hp) < 5000, "the skipped Solar Beam still fires and damages the target (hp=%d)" % int(t.hp))
	# 晴天：不消耗、不记录
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	b.weather.start_for("sun", b.frame_number, 3000)
	_equip(f, "solar_beam", 0)
	_place_melee()
	t.panel[0] = 5000
	t.hp = 5000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var sun_res := _swing(0, 80)
	var sun_skip := _count_cause(sun_res.events, "power_herb_skip")
	_item_check(id, bool(sun_res.released) and String(f.held_item) == id and sun_skip == 0
		and int(sun_res.pp_after) == int(sun_res.pp_before) - 1
		and not f.solar_charge.active(),
		"in sunlight Solar Beam fires without consuming Power Herb (held=%s logs=%d)" % [
			String(f.held_item), sun_skip])
	# 无香草对照：无晴需储能
	_reset()
	_force_speed(f, 100)
	_equip(f, "solar_beam", 0)
	_place_melee()
	t.panel[0] = 5000
	t.hp = 5000
	var pp_start := int(f.pp_left[0])
	_calm_enemy()
	b.switch_left = 0
	for i in 60:
		b.advance(Vector2.ZERO, false, [0] if i == 0 else [], Vector2.ZERO, [])
	var stored: bool = f.solar_charge.active() and int(f.solar_charge.slot) == 0
	_item_check(id, stored and int(f.action_slot) == -1 and int(f.pp_left[0]) == pp_start and int(t.hp) == 5000,
		"control without Power Herb stores the charge without paying PP (stored=%s pp=%d)" % [str(stored), int(f.pp_left[0])])
	# 神鸟猛击：跳过蓄力并消耗
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	_equip(f, "sky_attack", 0)
	_place_melee()
	t.panel[0] = 5000
	t.hp = 5000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var sky_res := _swing(0, 240)
	var sky_skip := _count_cause(sky_res.events, "power_herb_skip")
	_item_check(id, bool(sky_res.released) and String(f.held_item) == "" and int(f.sky_slot) == -1
		and int(sky_res.damage) > 0 and sky_skip == 1,
		"Sky Attack skips its charge with Power Herb and lands (dmg=%d sky_slot=%d logs=%d)" % [
			int(sky_res.damage), int(f.sky_slot), sky_skip])
	# 无香草对照：神鸟猛击进入蓄力存储
	_reset()
	_force_speed(f, 100)
	_equip(f, "sky_attack", 0)
	_place_melee()
	t.panel[0] = 5000
	t.hp = 5000
	_calm_enemy()
	b.switch_left = 0
	for i in 40:
		b.advance(Vector2.ZERO, false, [0] if i == 0 else [], Vector2.ZERO, [])
	_item_check(id, int(f.sky_slot) == 0 and int(t.hp) == 5000,
		"control without Power Herb stores Sky Attack in the sky slot (sky_slot=%d)" % int(f.sky_slot))
	# 潜灵奇袭：跳过潜影、直接攻击、不赠送隐身
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	_equip(f, "phantom_force", 0)
	_place_melee()
	t.panel[0] = 5000
	t.hp = 5000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var phantom_res := _swing(0, 240)
	var phantom_skip := _count_cause(phantom_res.events, "power_herb_skip")
	_item_check(id, bool(phantom_res.released) and String(f.held_item) == ""
		and not f.phantom_hidden and int(f.phantom_slot) == -1
		and int(phantom_res.damage) > 0 and phantom_skip == 1,
		"Phantom Force skips hiding with Power Herb and strikes (dmg=%d hidden=%s slot=%d logs=%d)" % [
			int(phantom_res.damage), str(f.phantom_hidden), int(f.phantom_slot), phantom_skip])
	# 无香草对照：潜灵奇袭先潜影
	_reset()
	_force_speed(f, 100)
	_equip(f, "phantom_force", 0)
	_place_melee()
	t.panel[0] = 5000
	t.hp = 5000
	_calm_enemy()
	b.switch_left = 0
	for i in 30:
		b.advance(Vector2.ZERO, false, [0] if i == 0 else [], Vector2.ZERO, [])
	_item_check(id, f.phantom_hidden and int(f.phantom_slot) == 0 and int(t.hp) == 5000,
		"control without Power Herb first hides in phantom (hidden=%s slot=%d)" % [
			str(f.phantom_hidden), int(f.phantom_slot)])
	# 起手后取消不返还
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	_equip(f, "solar_beam", 0)
	_place_melee()
	_calm_enemy()
	b.switch_left = 0
	b.advance(Vector2.ZERO, false, [0], Vector2.ZERO, [])
	var consumed_on_start: bool = String(f.held_item) == ""
	var start_logs := _count_cause(b.held_item_event_log, "power_herb_skip")
	_clear_action()
	_item_check(id, consumed_on_start and start_logs == 1 and String(f.held_item) == "",
		"cancelling after the start does not refund Power Herb")
	# 普通长前摇 / 真气拳 / 破坏光线：不触发
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	_custom_equip(f, _test_move("三期长蓄", "normal", "physical", 80.0, {"windup": 0.5, "reach": 80.0}), 0)
	_place_melee()
	var long_probe := _start_windup_probe(0)
	var long_triggers := _count_cause(b.held_item_event_log, "power_herb_skip")
	_item_check(id, int(long_probe.total) == 30 and String(f.held_item) == id and long_triggers == 0,
		"an ordinary long windup is not skipped by Power Herb (total=%d held=%s)" % [
			int(long_probe.total), String(f.held_item)])
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	_equip(f, "focus_punch", 0)
	_place_melee()
	var focus_probe := _start_windup_probe(0)
	var focus_triggers := _count_cause(b.held_item_event_log, "power_herb_skip")
	_item_check(id, int(focus_probe.total) >= 36 and bool(focus_probe.pending.get("seven_focus", false))
		and String(f.held_item) == id and focus_triggers == 0,
		"Focus Punch keeps its charge and does not consume Power Herb (total=%d)" % int(focus_probe.total))
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	_equip(f, "hyper_beam", 0)
	_place_melee()
	var hyper_probe := _start_windup_probe(0)
	var hyper_triggers := _count_cause(b.held_item_event_log, "power_herb_skip")
	_item_check(id, int(hyper_probe.total) == 15 and String(f.held_item) == id and hyper_triggers == 0,
		"Hyper Beam is not skipped and keeps Power Herb (total=%d held=%s)" % [
			int(hyper_probe.total), String(f.held_item)])
	# 本地无日光刃配招。用独立的物理近战夹具验证 669，避免误测日光束 76。
	for mode in ["herb", "sun", "control"]:
		_reset()
		_force_speed(f, 100)
		_place_melee()
		f.solar_charge.clear()
		f.held_item = "" if mode == "control" else id
		if mode == "sun":
			b.weather.start_for("sun", b.frame_number, 3000)
		_custom_equip(f, _test_move("日光刃", "grass", "physical", 125.0, {
			"official_move_id": 669, "pp": 10, "windup": 0.18, "charge_windup": 0.5,
			"stamina": 12.0, "contact": true, "accuracy": 100, "always_hits": false}))
		var blade := _swing(0, 60)
		var skips := _count_cause(blade.events, "power_herb_skip")
		if mode == "control":
			_item_check(id, f.solar_charge.active() and blade.pp_after == 10 and blade.damage == 0,
				"Solar Blade 669 stores without herb or sun")
			for i in int(f.cooldowns[0]):
				b.advance(Vector2.ZERO, false, [])
			blade = _swing(0, 60)
		_item_check(id, blade.released and blade.damage > 0 and blade.pp_after == 9
			and blade.cooldown_total > 0 and not f.solar_charge.active()
			and skips == (1 if mode == "herb" else 0) and f.held_item == (id if mode == "sun" else ""),
			"Solar Blade 669 %s damage=%d PP=%d CD=%d skip=%d" % [
				mode, blade.damage, blade.pp_after, blade.cooldown_total, skips])


func test_quickclaw(id: String) -> void:
	var move40 := _test_move("三期重劈", "normal", "physical", 80.0, {"windup": 0.4, "reach": 80.0})
	# 成功分支：24 -> 16 帧，提示与日志
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	_custom_equip(f, move40, 0)
	_place_melee()
	var trigger_seed := _seed_for_float_roll(true, 0.2)
	b.hit_rng.seed = trigger_seed
	var probe := _start_windup_probe(0)
	var triggers := _count_cause(b.held_item_event_log, "quick_claw_trigger")
	_item_check(id, bool(probe.started) and int(probe.windup) == 16 and int(probe.total) == 16
		and String(probe.mode) == "quick_claw" and String(probe.notice) == "先制之爪"
		and int(probe.until) == b.frame_number + 48 and String(probe.held) == id and triggers == 1,
		"20%% trigger shortens 24 -> 16 frames, sets notice and logs once (total=%d notice='%s' logs=%d)" % [
			int(probe.total), String(probe.notice), triggers])
	# 失败分支
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	_custom_equip(f, move40, 0)
	_place_melee()
	b.hit_rng.seed = _seed_for_float_roll(false, 0.2)
	var fail_probe := _start_windup_probe(0)
	var fail_triggers := _count_cause(b.held_item_event_log, "quick_claw_trigger")
	_item_check(id, bool(fail_probe.started) and int(fail_probe.total) == 24
		and String(fail_probe.mode) == "" and String(fail_probe.notice) == "" and fail_triggers == 0,
		"a failed roll leaves the 24-frame windup untouched (total=%d logs=%d)" % [
			int(fail_probe.total), fail_triggers])
	# 60 帧前摇：60 - 12 = 48
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	_custom_equip(f, _test_move("三期长劈", "normal", "physical", 80.0, {"windup": 1.0, "reach": 80.0}), 0)
	_place_melee()
	b.hit_rng.seed = _seed_for_float_roll(true, 0.2)
	var long_probe := _start_windup_probe(0)
	_item_check(id, int(long_probe.total) == 48 and String(long_probe.mode) == "quick_claw",
		"60-frame windup is capped at -12 frames (total=%d)" % int(long_probe.total))
	# 中途变速：剩余帧不增、模式与提示保持、不重掷
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	_custom_equip(f, move40, 0)
	_place_melee()
	b.hit_rng.seed = trigger_seed
	_calm_enemy()
	b.switch_left = 0
	b.advance(Vector2.ZERO, false, [0], Vector2.ZERO, [])
	var before_speed_left := int(f.windup_left)
	for i in 4:
		b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	var after_tick_left := int(f.windup_left)
	f.stages.speed = 2
	b._update_effective_speed(f)
	var after_speed_left := int(f.windup_left)
	var retriggered := _count_cause(b.held_item_event_log, "quick_claw_trigger")
	_item_check(id, before_speed_left == 16 and after_tick_left == 12 and after_speed_left <= after_tick_left
		and after_speed_left > 0 and String(f.windup_timer.windup_mode) == "quick_claw"
		and String(f.windup_item_notice) == "先制之爪" and retriggered == 1,
		"a mid-windup speed change retimes with the same cap and never grows (16 -> %d -> %d, logs=%d)" % [
			after_tick_left, after_speed_left, retriggered])
	_clear_action()
	# 零前摇与锁定冲刺不掷骰
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	var zero_move := _test_move("三期零前摇", "normal", "physical", 80.0, {"windup": 0.0, "reach": 80.0})
	var locked_move := _test_move("三期锁定冲", "normal", "physical", 80.0, {"windup": 0.4, "reach": 80.0, "locked_dash": true})
	var direct_seed := _seed_for_float_roll(true, 0.2)
	b.hit_rng.seed = direct_seed
	var probe_rng := RandomNumberGenerator.new()
	probe_rng.seed = direct_seed
	var expected_draw := probe_rng.randf()
	var zero_frames: int = int(b._begin_windup_timing(f, 0.0, 0, zero_move, "", false, false))
	var locked_frames: int = int(b._begin_windup_timing(f, 0.4, 0, locked_move, "", false, false))
	var rng_after: float = b.hit_rng.randf()
	_item_check(id, zero_frames == 0 and locked_frames == 24
		and String(f.windup_timer.windup_mode) == "" and String(f.windup_item_notice) == ""
		and _count_cause(b.held_item_event_log, "quick_claw_trigger") == 0
		and is_equal_approx(rng_after, expected_draw),
		"zero windup and locked dashes neither trigger nor consume a roll (0->%d, locked->%d)" % [
			zero_frames, locked_frames])
	# 连发只掷一次、只提示一次
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	_custom_equip(f, _test_move("三期连抓", "normal", "physical", 30.0,
		{"windup": 0.4, "reach": 80.0, "contact_hits": 5}), 0)
	_place_melee()
	t.panel[0] = 5000
	t.hp = 5000
	b.hit_rng.seed = trigger_seed
	b.condition_rng.seed = 2024
	var combo := _swing(0, 200)
	_item_check(id, bool(combo.released) and _count_cause(combo.events, "quick_claw_trigger") == 1
		and int(combo.damage) > 0,
		"a multi-hit cast rolls Quick Claw once (logs=%d dmg=%d)" % [
			_count_cause(combo.events, "quick_claw_trigger"), int(combo.damage)])


func test_laggingtail(id: String) -> void:
	var move40 := _test_move("三期重劈", "normal", "physical", 80.0, {"windup": 0.4, "reach": 80.0})
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	_custom_equip(f, move40, 0)
	_place_melee()
	var probe := _start_windup_probe(0)
	_item_check(id, bool(probe.started) and int(probe.total) == 30 and String(probe.mode) == "lagging"
		and String(probe.held) == id and String(probe.notice) == ""
		and int(f.panel[5]) == 100,
		"0.4s windup grows 24 -> 30 frames and speed stays 100 (total=%d speed=%d)" % [
			int(probe.total), int(f.panel[5])])
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	_custom_equip(f, _test_move("三期长劈", "normal", "physical", 80.0, {"windup": 1.0, "reach": 80.0}), 0)
	_place_melee()
	var long_probe := _start_windup_probe(0)
	_item_check(id, int(long_probe.total) == 72 and String(long_probe.mode) == "lagging",
		"60-frame windup is capped at +12 frames (total=%d)" % int(long_probe.total))
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	var zero_move := _test_move("三期零前摇", "normal", "physical", 80.0, {"windup": 0.0, "reach": 80.0})
	var locked_move := _test_move("三期锁定冲", "normal", "physical", 80.0, {"windup": 0.4, "reach": 80.0, "locked_dash": true})
	var zero_frames: int = int(b._begin_windup_timing(f, 0.0, 0, zero_move, "", false, false))
	var locked_frames: int = int(b._begin_windup_timing(f, 0.4, 0, locked_move, "", false, false))
	_item_check(id, zero_frames == 0 and locked_frames == 24 and String(f.windup_timer.windup_mode) == "",
		"zero windup (%d) and locked dashes (%d) are not extended" % [zero_frames, locked_frames])


func _accuracy_move(accuracy := 70.0) -> Dictionary:
	var move := _test_move("三期命中测试", "normal", "physical", 70.0)
	move["accuracy"] = accuracy
	move.erase("always_hits")
	return move


func _accuracy_probe(move: Dictionary, gap: int, roll: int, cast := {}) -> Dictionary:
	b.frame_number = 1000
	t.last_release_frame = b.frame_number - gap if gap >= 0 else -10000
	b.hit_rng.seed = _seed_for_accuracy_roll(roll)
	var hit := {"source": f, "target": t, "move": move, "cast": cast}
	var passed: bool = bool(b._passes_accuracy(hit))
	hit["passed"] = passed
	return hit


func test_zoomlens(id: String) -> void:
	var aim := _accuracy_move(70.0)
	_reset()
	f.held_item = id
	var hit0 := _accuracy_probe(aim, 0, 75)
	var hit1 := _accuracy_probe(aim, 1, 75)
	var hit120 := _accuracy_probe(aim, 120, 75)
	var hit121 := _accuracy_probe(aim, 121, 75)
	_item_check(id, not bool(hit0.passed) and bool(hit1.passed) and bool(hit120.passed) and not bool(hit121.passed),
		"timing window: gap 0 miss, 1 hit, 120 hit, 121 miss (70%% vs 84%%)")
	_item_check(id, bool(hit1.get("zoom_lens_bonus", false)) and bool(hit120.get("zoom_lens_bonus", false))
		and not bool(hit0.get("zoom_lens_bonus", false)) and not bool(hit121.get("zoom_lens_bonus", false))
		and _count_cause(b.held_item_event_log, "zoom_lens_bonus") == 2,
		"the multiplier is applied and logged only inside the 120-frame window")
	# 闪避阶级仍先生效：70% -> 52.5%（无加成）/ 63%（有加成）
	_reset()
	f.held_item = id
	t.stages.evasion = 1
	var evade_plain := _accuracy_probe(aim, 0, 60)
	var evade_zoom := _accuracy_probe(aim, 1, 60)
	t.stages.evasion = 0
	_item_check(id, not bool(evade_plain.passed) and bool(evade_zoom.passed),
		"evasion still applies before Zoom Lens (plain=%s zoom=%s)" % [
			str(evade_plain.passed), str(evade_zoom.passed)])
	# 必中招式不受影响且不记录加成
	_reset()
	f.held_item = id
	var sure := _test_move("三期必中", "normal", "physical", 70.0)
	var sure_hit := _accuracy_probe(sure, 1, 100)
	_item_check(id, bool(sure_hit.passed) and not bool(sure_hit.get("zoom_lens_bonus", false))
		and _count_cause(b.held_item_event_log, "zoom_lens_bonus") == 0,
		"always-hit moves bypass the check without logging Zoom Lens")
	# 释放快照：慢弹飞行中目标再次释放不改变锁定
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	var slow: Dictionary = Roster.get_move("thunder_shock").duplicate(true)
	slow["accuracy"] = 70.0
	slow["speed"] = 90.0
	_custom_equip(f, slow, 0)
	_place_melee()
	t.panel[0] = 5000
	t.hp = 5000
	b.frame_number = 1000
	t.last_release_frame = b.frame_number - 15
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var slow_res := _swing(0, 60)
	var snap_ok: bool = bool(slow_res.cast.get("zoom_lens_checked", false)) \
		and bool(slow_res.cast.get("zoom_lens_bonus", false))
	t.last_release_frame = b.frame_number
	var impact_seed := _seed_for_accuracy_roll(75)
	var damaged := false
	for i in 260:
		if not b.projectiles.is_empty():
			var proj: Dictionary = b.projectiles[0]
			var target_obj: Variant = proj.get("target")
			var proj_pos: Variant = proj.get("position")
			if target_obj != null and proj_pos is Vector2:
				var dist: float = Vector2(proj_pos).distance_to((target_obj as Node2D).position)
				if dist <= float(proj.get("speed", 90.0)) * STEP * 3.0:
					b.hit_rng.seed = impact_seed
		b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
		if int(t.hp) < 5000:
			damaged = true
			break
	_item_check(id, bool(slow_res.released) and snap_ok and damaged,
		"release locks the bonus; a later target release during flight cannot remove it (bonus=%s damaged=%s)" % [
			str(slow_res.cast.get("zoom_lens_bonus", false)), str(damaged)])
	# 对照：释放时不在窗口内，飞行中目标释放也不能获得加成
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	_custom_equip(f, slow, 0)
	_place_melee()
	t.panel[0] = 5000
	t.hp = 5000
	b.frame_number = 1000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var control_res := _swing(0, 60)
	var control_checked: bool = bool(control_res.cast.get("zoom_lens_checked", false))
	var control_bonus: bool = bool(control_res.cast.get("zoom_lens_bonus", false))
	t.last_release_frame = b.frame_number
	var control_damaged := false
	for i in 260:
		if not b.projectiles.is_empty():
			var cproj: Dictionary = b.projectiles[0]
			var ctarget: Variant = cproj.get("target")
			var cpos: Variant = cproj.get("position")
			if ctarget != null and cpos is Vector2:
				var cdist: float = Vector2(cpos).distance_to((ctarget as Node2D).position)
				if cdist <= float(cproj.get("speed", 90.0)) * STEP * 3.0:
					b.hit_rng.seed = impact_seed
		b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
		if int(t.hp) < 5000:
			control_damaged = true
			break
	var misses := _count_cause(b.held_item_event_log, "accuracy_roll_failed")
	_item_check(id, bool(control_res.released) and control_checked and not control_bonus
		and not control_damaged and misses >= 1,
		"control: a release outside the window stays unboosted during flight (bonus=%s damaged=%s misses=%d)" % [
			str(control_bonus), str(control_damaged), misses])


func test_custapberry(id: String) -> void:
	var move40 := _test_move("三期重劈", "normal", "physical", 80.0, {"windup": 0.4, "reach": 80.0})
	# 26% 不触发
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	_custom_equip(f, move40, 0)
	_place_melee()
	f.panel[0] = 400
	f.hp = 101
	var over := _start_windup_probe(0)
	_item_check(id, int(over.total) == 24 and String(over.held) == id and String(over.notice) == ""
		and _count_cause(b.held_item_event_log, "custap_berry_trigger") == 0,
		"101/400 HP does not trigger Custap (total=%d held=%s)" % [
			int(over.total), String(over.held)])
	# 25% 触发：24 -> 12 帧
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	_custom_equip(f, move40, 0)
	_place_melee()
	f.panel[0] = 400
	f.hp = 100
	var at_quarter := _start_windup_probe(0)
	var quarter_logs := _count_cause(b.held_item_event_log, "custap_berry_trigger")
	_item_check(id, int(at_quarter.total) == 12 and String(at_quarter.held) == ""
		and String(at_quarter.notice) == "释陀果" and String(at_quarter.mode) == "custap"
		and int(at_quarter.until) == b.frame_number + 48 and quarter_logs == 1,
		"100/400 HP consumes the berry and halves 24 -> 12 frames (total=%d logs=%d)" % [
			int(at_quarter.total), quarter_logs])
	# 60 帧：60 - 18 = 42
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	_custom_equip(f, _test_move("三期长劈", "normal", "physical", 80.0, {"windup": 1.0, "reach": 80.0}), 0)
	_place_melee()
	f.panel[0] = 400
	f.hp = 90
	var long_probe := _start_windup_probe(0)
	_item_check(id, int(long_probe.total) == 42 and String(long_probe.mode) == "custap",
		"60-frame windup is capped at -18 frames (total=%d)" % int(long_probe.total))
	# 贪吃鬼：1/2 触发
	_reset(GLUTTONY)
	_force_speed(f, 100)
	f.held_item = id
	_custom_equip(f, move40, 0)
	_place_melee()
	f.panel[0] = 400
	f.hp = 201
	var glut_over := _start_windup_probe(0)
	_reset(GLUTTONY)
	_force_speed(f, 100)
	f.held_item = id
	_custom_equip(f, move40, 0)
	_place_melee()
	f.panel[0] = 400
	f.hp = 200
	var glut_at := _start_windup_probe(0)
	_item_check(id, int(glut_over.total) == 24 and String(glut_over.held) == id
		and int(glut_at.total) == 12 and String(glut_at.held) == "",
		"Gluttony moves the threshold to 50%% (201->%d held, 200->%d)" % [
			int(glut_over.total), int(glut_at.total)])
	# 满血不消耗
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	_custom_equip(f, move40, 0)
	_place_melee()
	f.panel[0] = 400
	f.hp = 400
	var full_probe := _start_windup_probe(0)
	_item_check(id, int(full_probe.total) == 24 and String(full_probe.held) == id,
		"full HP does not consume the berry (total=%d held=%s)" % [
			int(full_probe.total), String(full_probe.held)])
	# 无收益不消耗：5% 前摇（3 帧）与零前摇
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	_custom_equip(f, _test_move("三期短招", "normal", "physical", 80.0, {"windup": 0.05, "reach": 80.0}), 0)
	_place_melee()
	f.panel[0] = 400
	f.hp = 50
	var short_probe := _start_windup_probe(0)
	var short_zero_frames: int = int(b._begin_windup_timing(f, 0.0, 0, move40, "", false, false))
	_item_check(id, int(short_probe.total) == 3 and String(short_probe.held) == id
		and String(short_probe.notice) == "" and short_zero_frames == 0 and String(f.held_item) == id
		and _count_cause(b.held_item_event_log, "custap_berry_trigger") == 0,
		"a windup with no frame gain does not consume Custap (total=%d held=%s)" % [
			int(short_probe.total), String(f.held_item)])
	# 锁定冲刺无收益
	_reset()
	_force_speed(f, 100)
	f.held_item = id
	f.panel[0] = 400
	f.hp = 50
	var locked_move := _test_move("三期锁定冲", "normal", "physical", 80.0, {"windup": 0.4, "reach": 80.0, "locked_dash": true})
	var locked_frames: int = int(b._begin_windup_timing(f, 0.4, 0, locked_move, "", false, false))
	_item_check(id, locked_frames == 24 and String(f.held_item) == id
		and _count_cause(b.held_item_event_log, "custap_berry_trigger") == 0,
		"locked dashes gain nothing from Custap (frames=%d held=%s)" % [locked_frames, String(f.held_item)])
	# 紧张感阻止树果消耗
	_reset(0, UNNERVE)
	_force_speed(f, 100)
	f.held_item = id
	_custom_equip(f, move40, 0)
	_place_melee()
	f.panel[0] = 400
	f.hp = 50
	var unnerved := _start_windup_probe(0)
	_item_check(id, int(unnerved.total) == 24 and String(unnerved.held) == id
		and _count_cause(b.held_item_event_log, "custap_berry_trigger") == 0,
		"Unnerve blocks the berry and leaves the windup unchanged (total=%d held=%s)" % [
			int(unnerved.total), String(unnerved.held)])


func test_choice_wait(id: String) -> void:
	# 固定基础速度 100，围巾的有效速度 150，其他两件仍为 100。
	var expected := [226, 396, 565] if id == "choicescarf" else [240, 420, 600]
	for index in 3:
		_reset()
		f.held_item = id
		_force_speed(f, 100)
		_place_melee()
		var power := (index + 1) * 40
		_custom_equip(f, _test_move("三期讲究招", "normal", "physical", power), 0)
		t.panel[0] = 6000
		t.hp = 6000
		var cast := _swing(0)
		var start: Vector2 = f.position
		var start_cd := int(f.cooldowns[0])
		var wait := 0
		var legal := true
		while f.cooldowns[0] > 0 and wait < 620:
			if b._needs_struggle_for(f) or not b.can_switch_party() or f.choice_lock_move != "三期讲究招":
				legal = false
			b.advance(Vector2.LEFT if wait < 5 else Vector2.ZERO, false, [], Vector2.ZERO, [])
			wait += 1
		var elapsed := int(b.frame_number) - int(cast.released_frame)
		var dx: float = start.x - f.position.x
		_item_check(id, cast.released and legal and dx > 0 and cast.cooldown_total == expected[index]
			and elapsed == expected[index] and start_cd == wait,
			"CHOICE_WAIT base=%ds expected=%d elapsed=%d move_px=%.2f switch_available_and_no_struggle=%s" % [
				4 + index * 3, expected[index], elapsed, dx, str(legal)])

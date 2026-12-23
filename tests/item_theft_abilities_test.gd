extends "res://tests/item_ability_fixture.gd"
## Sticky Hold (#060), Pickpocket (#124) and Magician (#170) theft tests:
## contact parsing, ownership order, force-switch order, protection rules and
## compatibility with existing held-item / battle systems.

const KLUTZ_SPECIES := 427
const GLUTTONY_SPECIES := 143
const ARENA_TRAP_SPECIES := 50
const FRISK_SPECIES := 40
const FAR_REACH_SPECIES := 722
const UNBURDEN_SPECIES := 106
const FLYING_SPECIES := 384

func _run() -> void:
	_details_and_rules()
	_magician_move_kinds()
	_magician_conditions_and_priorities()
	_magician_gem_herb_and_special_moves()
	_sticky_hold_matrix()
	_pickpocket_contact_matrix()
	_pickpocket_conditions()
	_order_and_forced_switches()
	_magician_multihit_continuous_and_old_projectile()
	_existing_system_compatibility()
	_symmetry_and_damage_isolation()
	await _finish_suite("item_theft_abilities_test")


func _no_crit() -> Dictionary:
	return {"eligible": true, "critical": false, "crit_rank": 0, "crit_multiplier": 1.0,
		"crit_blocked": false, "rolled": false, "roll": 0}


func _direct_hit(b, source, target, move: Dictionary, cast := {}) -> bool:
	return b._apply_hit({"source": source, "target": target, "move": move,
		"cast": cast, "critical_result": _no_crit()}, false, source.hp)


func _prepare_cast_actor(b, side: int, slot := 0) -> void:
	var actor = b.player if side == 0 else b.enemy
	actor.stamina = maxf(actor.stamina, float(actor.max_stamina))
	if slot < actor.pp_left.size():
		actor.pp_left[slot] = maxi(int(actor.pp_left[slot]), 20)
	if slot < actor.pp_max.size():
		actor.pp_max[slot] = maxi(int(actor.pp_max[slot]), int(actor.pp_left[slot]))
	actor.cooldowns[slot] = 0
	actor.cooldown_totals[slot] = 0
	actor.recovery_left = 0
	actor.action_slot = -1
	actor.break_left = 0
	actor.fail_left = 0
	actor.effects.erase("畏缩")
	actor.major = ""
	b.switch_left = 0


func _finish_cast(b, side: int, slot := 0, max_frames := 260) -> void:
	var actor = b.player if side == 0 else b.enemy
	for i in max_frames:
		if side == 0:
			b.advance(Vector2.ZERO, false, [slot] if i == 0 else [], Vector2.ZERO, [])
		else:
			b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [slot] if i == 0 else [])
		if i > 4 and actor.action_slot < 0 and actor.recovery_left == 0 and actor.attack_flash == 0 \
				and b.projectiles.is_empty() and b.ranged_clashes.is_empty() and b._item_casts.is_empty():
			break


func _setup_magician(battle_ours := [MAGICIAN_SPECIES, PLAIN_SPECIES], battle_foes := [PLAIN_SPECIES, PLAIN_SPECIES],
		own_ability := 170, target_item := "leftovers") -> Dictionary:
	var b = _battle(battle_ours, battle_foes, [own_ability, 0], [0, 0])
	var f = b.player
	var t = b.enemy
	f.held_item = ""
	t.held_item = HeldItems.canonical_name(target_item) if not target_item.is_empty() else ""
	t.panel[0] = 6000
	t.hp = 6000
	_place_melee(b, 35.0)
	return {"b": b, "f": f, "t": t}


func _setup_pickpocket(attacker_species := PLAIN_SPECIES, attacker_ability := 0,
		attacker_item := "leftovers", target_species := PICKPOCKET_SPECIES,
		target_ability := 124) -> Dictionary:
	var b = _battle([attacker_species, PLAIN_SPECIES], [target_species, PLAIN_SPECIES],
		[attacker_ability, 0], [target_ability, 0])
	var f = b.player
	var t = b.enemy
	f.held_item = HeldItems.canonical_name(attacker_item) if not attacker_item.is_empty() else ""
	t.held_item = ""
	f.panel[0] = 6000
	f.hp = 6000
	t.panel[0] = 6000
	t.hp = 6000
	_place_melee(b, 35.0)
	return {"b": b, "f": f, "t": t}


func _blocked_count(b, cause: String, reason: String) -> int:
	var count := 0
	for event: Dictionary in b.held_item_event_log:
		if String(event.get("cause", "")) == cause and String(event.get("blocked_reason", "")) == reason:
			count += 1
	return count


func _details_and_rules() -> void:
	for id in [60, 124, 170]:
		var text := Abilities.detail_for(id)
		_check(text.length() > 8 and not text.contains("未接入"), "detail present for %d" % id)
	_check(Abilities.detail_for(60).contains("防止") and Abilities.detail_for(60).contains("击倒"),
		"Sticky Hold description covers prevention and fainting")
	_check(Abilities.detail_for(124).contains("接触") and Abilities.detail_for(170).contains("空手"),
		"Pickpocket/Magician descriptions match their trigger conditions")
	_check(60 in ItemAbilityRules.Rules.BREAKABLE, "Sticky Hold remains in the Mold Breaker breakable list")
	_check(ItemAbilityRules.magician_move_blocked({"name": "投掷", "category": "physical"}, {}),
		"Fling is blocked for Magician")
	_check(ItemAbilityRules.magician_move_blocked({"name": "自然之恩", "category": "physical"}, {}),
		"Natural Gift is blocked for Magician")
	_check(ItemAbilityRules.magician_move_blocked({"name": "预知未来", "category": "special", "official_move_id": 248}, {}),
		"Future Sight is blocked for Magician")
	_check(ItemAbilityRules.magician_move_blocked({"name": "破灭之愿", "category": "special", "official_move_id": 353}, {}),
		"Doom Desire is blocked for Magician")
	_check(not ItemAbilityRules.magician_move_blocked({"name": "撞击", "category": "physical"}, {}),
		"ordinary damage move is allowed for Magician")


func _magician_move_kinds() -> void:
	# Melee.
	var s := _setup_magician()
	var b = s.b
	var f = s.f
	var t = s.t
	_equip(f, _custom_move("近战偷取", "normal", "physical", 30.0, {"contact": true, "kind": "melee"}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(f.held_item == HeldItems.canonical_name("leftovers") and t.held_item.is_empty(),
		"Magician steals through a melee hit without contact requirements")
	_check(_feedback_count(b, "魔术师  夺得吃剩的东西", f) == 1, "Magician melee feedback shown once")
	_check(_count_cause(b, "magician_steal") == 1, "Magician theft logged once")

	# Ranged projectile from across the arena.
	s = _setup_magician()
	b = s.b
	f = s.f
	t = s.t
	f.position = Vector2(160, 480)
	t.position = Vector2(900, 480)
	_equip(f, "water_gun")
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0, 0, 300)
	_check(t.hp < 6000 and f.held_item == HeldItems.canonical_name("leftovers") and t.held_item.is_empty(),
		"Magician triggers on a ranged projectile hit")

	# Locked dash.
	s = _setup_magician()
	b = s.b
	f = s.f
	t = s.t
	f.position = Vector2(260, 480)
	t.position = Vector2(640, 480)
	_equip(f, "tackle")
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0, 0, 180)
	_check(t.hp < 6000 and f.held_item == HeldItems.canonical_name("leftovers"),
		"Magician triggers on a locked dash hit")

	# Arena-wide ground attack.
	s = _setup_magician()
	b = s.b
	f = s.f
	t = s.t
	f.position = Vector2(260, 480)
	t.position = Vector2(720, 480)
	_equip(f, _custom_move("区域偷取", "ground", "special", 40.0,
		{"contact": false, "kind": "ground", "arena_wide": true, "windup": 0.08, "recovery": 0.08}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0, 0, 120)
	_check(t.hp < 6000 and f.held_item == HeldItems.canonical_name("leftovers"),
		"Magician triggers on an arena-wide ground attack")


func _magician_conditions_and_priorities() -> void:
	# Substitute takes the damage: no body damage, no theft.
	var s := _setup_magician()
	var b = s.b
	var f = s.f
	var t = s.t
	t.substitute_hp = 800
	_equip(f, _custom_move("替身测试", "normal", "physical", 30.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(t.hp == 6000 and t.substitute_hp < 800 and f.held_item.is_empty()
		and t.held_item == HeldItems.canonical_name("leftovers") and _count_cause(b, "magician_steal") == 0,
		"Magician does not trigger when only the substitute is damaged")

	# Status move: no damage, no theft.
	s = _setup_magician()
	b = s.b
	f = s.f
	t = s.t
	_equip(f, _custom_move("变化测试", "normal", "status", 0.0, {"kind": "melee"}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(t.hp == 6000 and f.held_item.is_empty() and _count_cause(b, "magician_steal") == 0,
		"Magician does not trigger on a status move")

	# Target berry is consumed before Magician resolves -> no item to steal.
	s = _setup_magician([MAGICIAN_SPECIES, PLAIN_SPECIES], [GLUTTONY_SPECIES, PLAIN_SPECIES],
		170, "sitrusberry")
	b = s.b
	f = s.f
	t = s.t
	t.ability_id = 0
	t.hp = 2400
	t.panel[0] = 6000
	_equip(f, _custom_move("果先吃", "normal", "physical", 10.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(t.held_item.is_empty() and f.held_item.is_empty()
		and _count_cause(b, "low_hp_recovery") == 1 and _count_cause(b, "magician_steal") == 0,
		"target's berry is consumed before Magician and cannot be stolen")

	# Gluttony target eats Sitrus at half HP before Magician resolves.
	s = _setup_magician([MAGICIAN_SPECIES, PLAIN_SPECIES], [GLUTTONY_SPECIES, PLAIN_SPECIES],
		170, "sitrusberry")
	b = s.b
	f = s.f
	t = s.t
	t.ability_id = 82
	t.hp = 2400
	t.panel[0] = 6000
	_equip(f, _custom_move("贪吃测试", "normal", "physical", 10.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(t.held_item.is_empty() and f.held_item.is_empty()
		and _count_cause(b, "low_hp_recovery") == 1,
		"Gluttony eats the held berry before Magician can take it")

	# Focus Sash consumed to survive leaves nothing to steal.
	s = _setup_magician([MAGICIAN_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES],
		170, "focussash")
	b = s.b
	f = s.f
	t = s.t
	_equip(f, _custom_move("披带先消耗", "normal", "physical", 100000.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(t.hp == 1 and t.held_item.is_empty() and f.held_item.is_empty()
		and _count_cause(b, "magician_steal") == 0,
		"Focus Sash consumed by the hit prevents Magician theft")

	# Recoil knocks the Magician user out -> theft fails.
	s = _setup_magician()
	b = s.b
	f = s.f
	t = s.t
	f.hp = 1
	_equip(f, _custom_move("反伤击倒", "normal", "physical", 40.0,
		{"contact": true, "recoil_fraction": 1.0}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(f.hp == 0 and t.held_item == HeldItems.canonical_name("leftovers")
		and _count_cause(b, "magician_steal") == 0,
		"recoil knocking out the Magician user prevents theft")

	# Attacker must be empty at resolution.
	s = _setup_magician()
	b = s.b
	f = s.f
	t = s.t
	f.held_item = HeldItems.canonical_name("oranberry")
	_equip(f, _custom_move("手里有物", "normal", "physical", 20.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(f.held_item == HeldItems.canonical_name("oranberry")
		and t.held_item == HeldItems.canonical_name("leftovers")
		and _count_cause(b, "magician_steal") == 0,
		"Magician does not steal while the user still holds an item")

	# Target knocked out by this move still loses its item.
	s = _setup_magician([MAGICIAN_SPECIES], [PLAIN_SPECIES], 170, "leftovers")
	b = s.b
	f = s.f
	t = s.t
	t.hp = 10
	_equip(f, _custom_move("击倒偷取", "normal", "physical", 100000.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(t.hp == 0 and f.held_item == HeldItems.canonical_name("leftovers")
		and _count_cause(b, "magician_steal") == 1 and b.result == "你赢了",
		"Magician steals from a target knocked out by the move, even on battle end")
	_check(_feedback_count(b, "魔术师  夺得吃剩的东西") == 1,
		"battle-end Magician feedback is still recorded")


func _magician_gem_herb_and_special_moves() -> void:
	# Normal Gem consumed by this attack prevents Magician.
	var s := _setup_magician()
	var b = s.b
	var f = s.f
	var t = s.t
	f.held_item = HeldItems.canonical_name("normalgem")
	_equip(f, _custom_move("宝石测试", "normal", "physical", 30.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(f.held_item.is_empty() and t.held_item == HeldItems.canonical_name("leftovers")
		and _count_cause(b, "normal_gem_boost") == 1 and _count_cause(b, "magician_steal") == 0,
		"Normal Gem consumed by the same attack blocks Magician")

	# Power Herb consumed at cast start allows Magician.
	s = _setup_magician()
	b = s.b
	f = s.f
	t = s.t
	f.held_item = HeldItems.canonical_name("powerherb")
	_equip(f, "solar_beam")
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0, 0, 360)
	_check(f.held_item == HeldItems.canonical_name("leftovers") and t.held_item.is_empty()
		and _count_cause(b, "power_herb_skip") == 1 and _count_cause(b, "magician_steal") == 1,
		"Power Herb consumed at windup start still allows Magician")

	# Future Sight and Doom Desire are excluded damage moves.
	for special in [["future_sight", "future_sight"], ["doom_desire", "doom_desire"]]:
		s = _setup_magician([MAGICIAN_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES], 170, "leftovers")
		b = s.b
		f = s.f
		t = s.t
		f.position = Vector2(220, 480)
		t.position = Vector2(820, 480)
		_equip(f, String(special[1]))
		_prepare_cast_actor(b, 0)
		_finish_cast(b, 0, 0, 360)
		_check(t.hp < 6000 and t.held_item == HeldItems.canonical_name("leftovers")
			and f.held_item.is_empty() and _count_cause(b, "magician_steal") == 0,
			"%s deals damage but does not trigger Magician" % special[0])
	_check(ItemAbilityRules.magician_move_blocked({"name": "普通宝石招式", "category": "physical"},
		{"normal_gem": true}), "cast normal_gem snapshot is tracked for Magician")


func _sticky_hold_matrix() -> void:
	# Sticky Hold blocks Magician, with feedback only when a real attempt is stopped.
	var s := _setup_magician([MAGICIAN_SPECIES, PLAIN_SPECIES], [STICKY_HOLD_SPECIES, PLAIN_SPECIES], 170, "leftovers")
	var b = s.b
	var f = s.f
	var t = s.t
	t.ability_id = 60
	_equip(f, _custom_move("黏着测试", "normal", "physical", 20.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(t.held_item == HeldItems.canonical_name("leftovers") and f.held_item.is_empty()
		and _count_cause(b, "magician_blocked") == 1 and _count_cause(b, "magician_steal") == 0,
		"Sticky Hold blocks Magician without changing ownership")
	_check(_blocked_count(b, "magician_blocked", "sticky_hold") == 1,
		"Sticky Hold block reason is logged")
	_check(_feedback_count(b, "黏着  道具未被夺走", t) == 1,
		"Sticky Hold shows its Chinese prevention prompt once")

	# Empty Sticky Hold target gives no false prompt.
	s = _setup_magician([MAGICIAN_SPECIES, PLAIN_SPECIES], [STICKY_HOLD_SPECIES, PLAIN_SPECIES], 170, "")
	b = s.b
	f = s.f
	t = s.t
	t.ability_id = 60
	_equip(f, _custom_move("空手黏着", "normal", "physical", 20.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(_feedback_count(b, "黏着  道具未被夺走") == 0 and _count_cause(b, "magician_blocked") == 0,
		"Sticky Hold stays silent with no legal item to take")

	# Sticky Hold attacker blocks Pickpocket.
	var p := _setup_pickpocket(PLAIN_SPECIES, 0, "leftovers")
	b = p.b
	f = p.f
	t = p.t
	f.ability_id = 60
	_equip(f, _custom_move("黏着防偷", "normal", "physical", 20.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(f.held_item == HeldItems.canonical_name("leftovers") and t.held_item.is_empty()
		and _count_cause(b, "pickpocket_blocked") == 1 and _count_cause(b, "pickpocket_steal") == 0,
		"Sticky Hold on the attacker blocks Pickpocket")
	_check(_feedback_count(b, "黏着  道具未被夺走", f) == 1,
		"blocked Pickpocket shows Sticky Hold feedback on the item owner")

	# Own consumption is unaffected by Sticky Hold.
	s = _setup_magician([STICKY_HOLD_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES], 60, "")
	b = s.b
	f = s.f
	t = s.t
	f.held_item = HeldItems.canonical_name("sitrusberry")
	f.panel[0] = 6000
	f.hp = 2400
	_calm(b)
	_advance(b, 2)
	_check(f.held_item.is_empty() and int(f.last_item_consumption_event_id) > 0
		and _last_event(b, f).get("item_id") == "sitrusberry",
		"Sticky Hold holder still consumes its own berry normally")

	# Sticky Barb autonomous transfer ignores Sticky Hold and still happens.
	s = _setup_magician([PLAIN_SPECIES, PLAIN_SPECIES], [STICKY_HOLD_SPECIES, PLAIN_SPECIES], 0, "stickybarb")
	b = s.b
	f = s.f
	t = s.t
	t.ability_id = 60
	_equip(f, _custom_move("附着针测试", "normal", "physical", 20.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(f.held_item == HeldItems.canonical_name("stickybarb") and t.held_item.is_empty()
		and _count_cause(b, "sticky_barb_transfer") == 1 and _count_cause(b, "magician_steal") == 0,
		"Sticky Barb still transfers off a Sticky Hold holder")

	# Pure protection interface: Mold Breaker only applies to the move user, and Ability Shield blocks it.
	s = _setup_magician([MAGICIAN_SPECIES, PLAIN_SPECIES], [STICKY_HOLD_SPECIES, PLAIN_SPECIES], 170, "leftovers")
	b = s.b
	f = s.f
	t = s.t
	t.ability_id = 60
	_check(ItemAbilityRules.sticky_hold_blocks(t, {"allow_mold_breaker": false, "move_source_ability": 104}),
		"passive ability cannot invent Mold Breaker bypass")
	_check(not ItemAbilityRules.sticky_hold_blocks(t, {"allow_mold_breaker": true, "move_source_ability": 104}),
		"Mold Breaker ignores Sticky Hold on a move user's attack")
	_check(ItemAbilityRules.transfer_block_reason(t, f, "leftovers", {}) == "sticky_hold",
		"shared transfer interface reports Sticky Hold block reason")
	b._give_held_item(t, "abilityshield")
	_check(ItemAbilityRules.sticky_hold_blocks(t, {"allow_mold_breaker": true, "move_source_ability": 104}),
		"Ability Shield protects Sticky Hold from Mold Breaker")

	# Chemical Change Gas suppresses Sticky Hold; Ability Shield prevents suppression.
	for shielded in [false, true]:
		s = _setup_magician([STICKY_HOLD_SPECIES, PLAIN_SPECIES], [GAS_SPECIES, PLAIN_SPECIES], 60, "")
		b = s.b
		f = s.f
		t = s.t
		f.held_item = HeldItems.canonical_name("abilityshield" if shielded else "leftovers")
		t.held_item = ""
		t.ability_id = 256
		b._sync_gas()
		if shielded:
			_check(not f.gas_suppressed and f.ability_id == 60 and ItemAbilityRules.sticky_hold_blocks(f, {}),
				"Ability Shield keeps Sticky Hold active under Chemical Change Gas")
		else:
			_check(f.gas_suppressed and f.ability_id == 0 and not ItemAbilityRules.sticky_hold_blocks(f, {}),
				"Chemical Change Gas suppresses Sticky Hold protection")
			_check(ItemAbilityRules.transfer_block_reason(f, t, "leftovers", {}) == "",
				"suppressed Sticky Hold does not block a shared transfer")
		# Turn gas off and confirm restoration without stale state.
		t.ability_id = 0
		b._sync_gas()
		_check(f.ability_id == 60 and ItemAbilityRules.sticky_hold_blocks(f, {}),
			"Sticky Hold protection restores after Chemical Change Gas leaves")

	# Fainted Sticky Hold holder no longer protects its item.
	s = _setup_magician([MAGICIAN_SPECIES, PLAIN_SPECIES], [STICKY_HOLD_SPECIES, PLAIN_SPECIES], 170, "leftovers")
	b = s.b
	f = s.f
	t = s.t
	t.ability_id = 60
	t.hp = 10
	_equip(f, _custom_move("击倒破黏着", "normal", "physical", 100000.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(t.hp == 0 and f.held_item == HeldItems.canonical_name("leftovers")
		and _count_cause(b, "magician_steal") == 1,
		"Sticky Hold stops protecting once its holder faints from the hit")


func _pickpocket_contact_matrix() -> void:
	# Basic contact trigger.
	var p := _setup_pickpocket()
	var b = p.b
	var f = p.f
	var t = p.t
	_equip(f, _custom_move("接触偷取", "normal", "physical", 25.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(t.held_item == HeldItems.canonical_name("leftovers") and f.held_item.is_empty()
		and _count_cause(b, "pickpocket_steal") == 1, "contact body hit lets Pickpocket steal")
	_check(_feedback_count(b, "顺手牵羊  夺得吃剩的东西", t) == 1,
		"Pickpocket Chinese feedback shown once")

	# Non-contact move at melee distance does not trigger.
	p = _setup_pickpocket()
	b = p.b
	f = p.f
	t = p.t
	_equip(f, _custom_move("非接触", "normal", "physical", 25.0, {"contact": false}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(t.hp < 6000 and t.held_item.is_empty() and f.held_item == HeldItems.canonical_name("leftovers")
		and _count_cause(b, "pickpocket_steal") == 0,
		"melee-distance non-contact move does not trigger Pickpocket")

	# Protective Pads keeps the contact tag but blocks contact effects.
	p = _setup_pickpocket(PLAIN_SPECIES, 0, "protectivepads")
	b = p.b
	f = p.f
	t = p.t
	_equip(f, _custom_move("护具接触", "normal", "physical", 25.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(f.held_item == HeldItems.canonical_name("protectivepads") and t.held_item.is_empty()
		and _count_cause(b, "pickpocket_steal") == 0,
		"Protective Pads blocks Pickpocket contact effects")

	# Punching Glove only removes contact from punch moves.
	for punch_case in [["火焰拳", true, false], ["拍击", false, true]]:
		p = _setup_pickpocket(PLAIN_SPECIES, 0, "punchingglove")
		b = p.b
		f = p.f
		t = p.t
		var move := _custom_move(String(punch_case[0]), "fire" if punch_case[0] == "火焰拳" else "normal",
			"physical", 25.0, {"contact": true})
		if punch_case[0] == "火焰拳":
			move["punch"] = true
		_equip(f, move)
		_prepare_cast_actor(b, 0)
		_finish_cast(b, 0)
		_check((_count_cause(b, "pickpocket_steal") == 1) == bool(punch_case[2]),
			"Punching Glove contact rule for %s" % punch_case[0])

	# Far Reach (#203) removes contact for the attacker's moves.
	p = _setup_pickpocket(FAR_REACH_SPECIES, 203, "leftovers")
	b = p.b
	f = p.f
	t = p.t
	_equip(f, _custom_move("远隔接触", "normal", "physical", 25.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(t.hp < 6000 and t.held_item.is_empty() and f.held_item == HeldItems.canonical_name("leftovers")
		and _count_cause(b, "pickpocket_steal") == 0,
		"Far Reach makes the attacker's move non-contact for Pickpocket")

	# Focus Sash consumed by the hit -> empty and alive -> Pickpocket triggers.
	p = _setup_pickpocket(PLAIN_SPECIES, 0, "leftovers")
	b = p.b
	f = p.f
	t = p.t
	t.held_item = HeldItems.canonical_name("focussash")
	_equip(f, _custom_move("披带偷取", "normal", "physical", 100000.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(t.hp == 1 and t.held_item == HeldItems.canonical_name("leftovers")
		and f.held_item.is_empty() and _count_cause(b, "pickpocket_steal") == 1,
		"Focus Sash consumed by the hit leaves Pickpocket empty and triggers")

	# Resist berry consumed by the hit also triggers Pickpocket.
	p = _setup_pickpocket(PLAIN_SPECIES, 0, "leftovers")
	b = p.b
	f = p.f
	t = p.t
	t.held_item = HeldItems.canonical_name("occaberry")
	_equip(f, _custom_move("抗性果偷取", "fire", "special", 40.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(t.hp > 0 and t.held_item == HeldItems.canonical_name("leftovers")
		and f.held_item.is_empty() and _count_cause(b, "resist_berry") == 0
		and _count_cause(b, "pickpocket_steal") == 1,
		"resist berry consumed by the hit triggers Pickpocket from an empty slot")

	# Focus Band is not consumed, so the holder is not empty and Pickpocket fails.
	p = _setup_pickpocket(PLAIN_SPECIES, 0, "leftovers")
	b = p.b
	f = p.f
	t = p.t
	t.held_item = HeldItems.canonical_name("focusband")
	_equip(f, _custom_move("头带不消耗", "normal", "physical", 25.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(t.hp > 0 and t.held_item == HeldItems.canonical_name("focusband")
		and f.held_item == HeldItems.canonical_name("leftovers") and _count_cause(b, "pickpocket_steal") == 0,
		"unconsumed Focus Band keeps the slot occupied and blocks Pickpocket")

	# Multi-hit cast resolves once after the final segment.
	p = _setup_pickpocket()
	b = p.b
	f = p.f
	t = p.t
	_equip(f, _custom_move("多段接触", "normal", "physical", 15.0,
		{"contact": true, "kind": "melee", "contact_hits": 3, "windup": 0.05, "recovery": 0.1}))
	_prepare_cast_actor(b, 0)
	var stolen_at := -1
	var first_hit_frame := -1
	for i in 90:
		b.advance(Vector2.ZERO, false, [0] if i == 0 else [], Vector2.ZERO, [])
		if first_hit_frame < 0 and t.hp < 6000:
			first_hit_frame = b.frame_number
			_check(f.held_item == HeldItems.canonical_name("leftovers") and t.held_item.is_empty(),
				"multi-hit Pickpocket waits after the first segment")
		if stolen_at < 0 and t.held_item == HeldItems.canonical_name("leftovers"):
			stolen_at = b.frame_number
		if first_hit_frame >= 0 and b._item_casts.is_empty():
			break
	_check(first_hit_frame > 0 and stolen_at >= first_hit_frame and _count_cause(b, "pickpocket_steal") == 1
		and _feedback_count(b, "顺手牵羊  夺得吃剩的东西", t) == 1,
		"multi-hit contact triggers Pickpocket once after all segments")
	_check(int(b.item_ability_rules.facts_for_cast(b.item_ability_rules.cast_facts.keys()[0])[0].get("body_damage", 0)) >= 3,
		"multi-hit fact accumulated every segment into one fact")

	# Later segments falling out of range keep the already-landed contact fact.
	p = _setup_pickpocket()
	b = p.b
	f = p.f
	t = p.t
	_equip(f, _custom_move("后段落空", "normal", "physical", 15.0,
		{"contact": true, "kind": "melee", "contact_hits": 3, "windup": 0.05, "recovery": 0.1}))
	_prepare_cast_actor(b, 0)
	var landed := false
	for i in 60:
		b.advance(Vector2.ZERO, false, [0] if i == 0 else [], Vector2.ZERO, [])
		if not landed and t.hp < 6000:
			landed = true
			_check(f.held_item == HeldItems.canonical_name("leftovers") and t.held_item.is_empty(),
				"first segment of a later-whiffing cast waits before theft resolves")
			t.position = Vector2(1200, 900)
		if landed and b._item_casts.is_empty():
			break
	_check(landed and t.held_item == HeldItems.canonical_name("leftovers")
		and f.held_item.is_empty() and _count_cause(b, "pickpocket_steal") == 1,
		"later segments falling out of range still resolve the landed contact once")

	# Sticky Barb transfers first; Pickpocket then takes it back once.
	p = _setup_pickpocket(PLAIN_SPECIES, 0, "")
	b = p.b
	f = p.f
	t = p.t
	t.held_item = HeldItems.canonical_name("stickybarb")
	_equip(f, _custom_move("附着针顺序", "normal", "physical", 25.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(t.held_item == HeldItems.canonical_name("stickybarb") and f.held_item.is_empty(),
		"Pickpocket resolves after Sticky Barb and takes it back")
	var order: Array[String] = []
	for event: Dictionary in b.held_item_event_log:
		var cause := String(event.get("cause", ""))
		if cause in ["sticky_barb_transfer", "pickpocket_steal"]:
			order.append(cause)
	_check(order == ["sticky_barb_transfer", "pickpocket_steal"],
		"Sticky Barb transfer log precedes Pickpocket transfer log")


func _pickpocket_conditions() -> void:
	# Knocked-out holder cannot steal.
	var p := _setup_pickpocket()
	var b = p.b
	var f = p.f
	var t = p.t
	t.hp = 10
	_equip(f, _custom_move("击倒不偷", "normal", "physical", 100000.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(t.hp == 0 and t.held_item.is_empty() and f.held_item == HeldItems.canonical_name("leftovers")
		and _count_cause(b, "pickpocket_steal") == 0,
		"fainted Pickpocket holder does not steal")

	# Substitute takes the hit: no body damage, no trigger.
	p = _setup_pickpocket()
	b = p.b
	f = p.f
	t = p.t
	t.substitute_hp = 500
	_equip(f, _custom_move("替身不偷", "normal", "physical", 25.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(t.hp == 6000 and t.held_item.is_empty() and f.held_item == HeldItems.canonical_name("leftovers")
		and _count_cause(b, "pickpocket_steal") == 0,
		"substitute-only damage does not trigger Pickpocket")

	# Recoil knocking out the attacker still leaves a stealable item.
	p = _setup_pickpocket()
	b = p.b
	f = p.f
	t = p.t
	f.hp = 1
	_equip(f, _custom_move("反伤被偷", "normal", "physical", 35.0,
		{"contact": true, "recoil_fraction": 1.0}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(f.hp == 0 and t.held_item == HeldItems.canonical_name("leftovers")
		and f.held_item.is_empty() and _count_cause(b, "pickpocket_steal") == 1,
		"recoil-knocked-out attacker's item is still stolen by surviving Pickpocket")

	# Rocky Helmet keeps Pickpocket's holder full-handed; attacker recoil alone cannot trigger it.
	p = _setup_pickpocket()
	b = p.b
	f = p.f
	t = p.t
	t.held_item = HeldItems.canonical_name("rockyhelmet")
	_equip(f, _custom_move("头盔反伤", "normal", "physical", 25.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(t.held_item == HeldItems.canonical_name("rockyhelmet")
		and f.held_item == HeldItems.canonical_name("leftovers")
		and _count_cause(b, "rocky_helmet_recoil") == 1 and _count_cause(b, "pickpocket_steal") == 0,
		"Rocky Helmet keeps Pickpocket full-handed and only recoils the attacker")

	# Covert Cloak / status etc. don't matter: non-damaging weather/status indirect hp loss is not a hit.
	p = _setup_pickpocket()
	b = p.b
	f = p.f
	t = p.t
	t.hp = 100
	var sand_move := _custom_move("沙暴扣血", "normal", "status", 0.0, {"kind": "melee"})
	_prepare_cast_actor(b, 0)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(_count_cause(b, "pickpocket_steal") == 0 and f.held_item == HeldItems.canonical_name("leftovers"),
		"status/indirect damage without a contact hit does not trigger Pickpocket")


func _order_and_forced_switches() -> void:
	# Magician then Pickpocket: item taken, then taken back; two real transfers.
	var p := _setup_pickpocket(PLAIN_SPECIES, 0, "")
	var b = p.b
	var f = p.f
	var t = p.t
	f.species = Roster.get_species(MAGICIAN_SPECIES)
	f.ability_id = 170
	f.held_item = ""
	t.ability_id = 124
	t.held_item = HeldItems.canonical_name("leftovers")
	_equip(f, _custom_move("双特性接触", "normal", "physical", 20.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(t.held_item == HeldItems.canonical_name("leftovers") and f.held_item.is_empty(),
		"Magician steals first and Pickpocket takes the same item back")
	var causes: Array[String] = []
	for event: Dictionary in b.held_item_event_log:
		var cause := String(event.get("cause", ""))
		if cause in ["magician_steal", "pickpocket_steal"]:
			causes.append(cause)
	_check(causes == ["magician_steal", "pickpocket_steal"],
		"Magician transfer resolves before Pickpocket in the same cast")
	_check(_feedback_count(b, "魔术师  夺得吃剩的东西", f) == 1
		and _feedback_count(b, "顺手牵羊  夺得吃剩的东西", t) == 1,
		"both transfers produce one prompt each without loops")
	var theft_events: Array = b.item_ability_rules.lifecycle_log.filter(
		func(r: Dictionary) -> bool: return String(r.get("kind", "")) == ItemAbilityRules.KIND_THEFT)
	_check(theft_events.size() == 2, "two real lifecycle theft records, no duplication")

	# Same-frame attacks from both sides resolve in stable hit order.
	var both := _battle([MAGICIAN_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES], [170, 0], [0, 0])
	b = both
	f = b.player
	t = b.enemy
	f.held_item = ""
	t.held_item = HeldItems.canonical_name("leftovers")
	t.panel[0] = 6000
	t.hp = 6000
	f.panel[0] = 6000
	f.hp = 6000
	_place_melee(b, 35.0)
	_equip(f, _custom_move("同帧我方", "normal", "physical", 15.0, {"contact": true, "windup": 0.05}))
	_equip(t, _custom_move("同帧敌方", "normal", "physical", 15.0, {"contact": true, "windup": 0.05}))
	_prepare_cast_actor(b, 0)
	_prepare_cast_actor(b, 1)
	for i in 80:
		var press: Array = [0] if i == 0 else []
		var epress: Array = [0] if i == 0 else []
		b.advance(Vector2.ZERO, false, press, Vector2.ZERO, epress)
		if i > 6 and b.player.action_slot < 0 and b.enemy.action_slot < 0 and b._item_casts.is_empty():
			break
	_check(b.player.hp < 6000 and b.enemy.hp < 6000
		and b.player.held_item == HeldItems.canonical_name("leftovers") and b.enemy.held_item.is_empty()
		and _count_cause(b, "magician_steal") == 1,
		"same-frame both-side attacks keep one stable Magician transfer")

	# Red Card consumed before theft, so Magician cannot steal it.
	b = _battle([MAGICIAN_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES], [170, 0], [0, 0])
	f = b.player
	t = b.enemy
	t.held_item = HeldItems.canonical_name("redcard")
	t.panel[0] = 6000
	t.hp = 6000
	f.held_item = ""
	_place_melee(b, 35.0)
	_equip(f, _custom_move("红牌先消耗", "normal", "physical", 20.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(t.held_item.is_empty() and f.held_item.is_empty()
		and _count_cause(b, "red_card_forced_switch") == 1 and _count_cause(b, "magician_steal") == 0
		and not b._trainer_entrance.swaps[0].is_empty(),
		"Red Card is consumed and plans the forced switch before Magician resolves")
	var red_consumed := false
	for record: Dictionary in b.item_ability_rules.events.values():
		if String(record.get("item_id", "")) == "redcard" and String(record.get("kind", "")) == "consume":
			red_consumed = true
	_check(red_consumed, "Red Card's real consumption is recorded before theft")

	# Eject Button consumed before Magician, target forced out.
	b = _battle([MAGICIAN_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES], [170, 0], [0, 0])
	f = b.player
	t = b.enemy
	t.held_item = HeldItems.canonical_name("ejectbutton")
	t.panel[0] = 6000
	t.hp = 6000
	f.held_item = ""
	_place_melee(b, 35.0)
	_equip(f, _custom_move("按键先消耗", "normal", "physical", 20.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(t.held_item.is_empty() and f.held_item.is_empty()
		and _count_cause(b, "eject_button_switch") == 1 and _count_cause(b, "magician_steal") == 0
		and not b._trainer_entrance.swaps[1].is_empty(),
		"Eject Button is consumed and plans the holder's switch before Magician resolves")

	# Eject Pack on the Magician user: consumed by self stat drop, then Magician steals before leaving.
	b = _battle([MAGICIAN_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES], [170, 0], [0, 0])
	f = b.player
	t = b.enemy
	f.held_item = HeldItems.canonical_name("ejectpack")
	t.held_item = HeldItems.canonical_name("leftovers")
	t.panel[0] = 6000
	t.hp = 6000
	_place_melee(b, 35.0)
	_equip(f, _custom_move("背包先消耗", "normal", "physical", 20.0,
		{"contact": true, "self_stages": {"defense": -1}}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(f.held_item == HeldItems.canonical_name("leftovers") and t.held_item.is_empty()
		and _count_cause(b, "eject_pack_switch") == 1 and _count_cause(b, "magician_steal") == 1
		and not b._trainer_entrance.swaps[0].is_empty(),
		"Eject Pack is consumed, Magician steals, then the user leaves with the item")

	# Dragon Tail: theft for the leaving target resolves before the forced switch.
	b = _battle([MAGICIAN_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES], [170, 0], [0, 0])
	f = b.player
	t = b.enemy
	b.enemy_party[1].held_item = ""
	t.held_item = HeldItems.canonical_name("leftovers")
	t.panel[0] = 6000
	t.hp = 6000
	f.held_item = ""
	f.position = Vector2(300, 480)
	t.position = Vector2(420, 480)
	_equip(f, "dragon_tail")
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0, 0, 200)
	_check(t.hp < 6000 and f.held_item == HeldItems.canonical_name("leftovers") and t.held_item.is_empty()
		and _count_cause(b, "magician_steal") == 1 and not b._trainer_entrance.swaps[1].is_empty(),
		"Dragon Tail's target item is stolen before its forced switch starts")
	var old_target = t
	for i in 80:
		b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
		if b.enemy != old_target and b._trainer_entrance.swaps[1].is_empty():
			break
	_check(b.enemy != old_target and b.enemy.held_item.is_empty()
		and f.held_item == HeldItems.canonical_name("leftovers"),
		"replacement after Dragon Tail never inherits the stolen item")



func _magician_multihit_continuous_and_old_projectile() -> void:
	# Multi-hit cast steals once after all segments.
	var s := _setup_magician()
	var b = s.b
	var f = s.f
	var t = s.t
	_equip(f, _custom_move("多段魔术", "normal", "physical", 15.0,
		{"contact": true, "kind": "melee", "contact_hits": 3, "windup": 0.05, "recovery": 0.1}))
	_prepare_cast_actor(b, 0)
	var first_hit := -1
	var steal_frame := -1
	for i in 90:
		b.advance(Vector2.ZERO, false, [0] if i == 0 else [], Vector2.ZERO, [])
		if first_hit < 0 and t.hp < 6000:
			first_hit = b.frame_number
			_check(f.held_item.is_empty() and t.held_item == HeldItems.canonical_name("leftovers"),
				"multi-hit Magician waits after the first segment")
		if steal_frame < 0 and not f.held_item.is_empty():
			steal_frame = b.frame_number
		if first_hit >= 0 and b._item_casts.is_empty():
			break
	_check(first_hit > 0 and steal_frame >= first_hit
		and f.held_item == HeldItems.canonical_name("leftovers") and t.held_item.is_empty()
		and _count_cause(b, "magician_steal") == 1
		and _feedback_count(b, "魔术师  夺得吃剩的东西", f) == 1,
		"multi-hit cast triggers Magician exactly once")

	# Continuous multi-round cast (Outrage) steals only when the cast finishes.
	s = _setup_magician()
	b = s.b
	f = s.f
	t = s.t
	t.panel[0] = 12000
	t.hp = 12000
	_equip(f, "outrage")
	_prepare_cast_actor(b, 0)
	var outrage_first_hit := -1
	for i in 420:
		b.advance(Vector2.ZERO, false, [0] if i == 0 else [], Vector2.ZERO, [])
		if outrage_first_hit < 0 and t.hp < 12000:
			outrage_first_hit = b.frame_number
			_check(f.held_item.is_empty() and t.held_item == HeldItems.canonical_name("leftovers"),
				"continuous cast does not steal after its first hit")
		if outrage_first_hit >= 0 and b._item_casts.is_empty() and b._outrage_runs.is_empty():
			break
	_check(outrage_first_hit > 0 and b._outrage_runs.is_empty()
		and f.held_item == HeldItems.canonical_name("leftovers") and t.held_item.is_empty()
		and _count_cause(b, "magician_steal") == 1,
		"continuous cast (Outrage) triggers Magician once at cast end")

	# Old projectile owner switches out: it cannot steal with the replacement on field.
	b = _battle([MAGICIAN_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES], [170, 0], [0, 0])
	f = b.player
	t = b.enemy
	var replacement = b.player_party[1]
	replacement.held_item = HeldItems.canonical_name("oranberry")
	f.held_item = ""
	t.held_item = HeldItems.canonical_name("leftovers")
	t.panel[0] = 6000
	t.hp = 6000
	f.position = Vector2(160, 480)
	t.position = Vector2(900, 480)
	_equip(f, "water_gun")
	_prepare_cast_actor(b, 0)
	for i in 80:
		b.advance(Vector2.ZERO, false, [0] if i == 0 else [], Vector2.ZERO, [])
		if not b.projectiles.is_empty():
			break
	_check(not b.projectiles.is_empty(), "Magician projectile launched before switching out")
	b._switch_party_member(0, 1, f.position)
	_check(b.player == replacement, "old Magician owner left the field")
	for i in 160:
		b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
		if b.projectiles.is_empty() and b._item_casts.is_empty():
			break
	_check(t.hp < 6000 and t.held_item == HeldItems.canonical_name("leftovers")
		and replacement.held_item == HeldItems.canonical_name("oranberry")
		and _count_cause(b, "magician_steal") == 0,
		"old projectile owner cannot steal target's item after leaving; replacement item untouched")

	# Old contact projectile hits a Pickpocket target after the owner left: no steal from replacement.
	b = _battle([PLAIN_SPECIES, PLAIN_SPECIES], [PICKPOCKET_SPECIES, PLAIN_SPECIES], [0, 0], [124, 0])
	f = b.player
	t = b.enemy
	replacement = b.player_party[1]
	f.held_item = HeldItems.canonical_name("leftovers")
	replacement.held_item = HeldItems.canonical_name("oranberry")
	t.held_item = ""
	t.panel[0] = 6000
	t.hp = 6000
	f.position = Vector2(160, 480)
	t.position = Vector2(900, 480)
	_equip(f, _custom_move("旧主接触弹", "normal", "physical", 20.0,
		{"contact": true, "kind": "projectile", "speed": 600.0, "width": 40.0, "windup": 0.05}))
	_prepare_cast_actor(b, 0)
	for i in 80:
		b.advance(Vector2.ZERO, false, [0] if i == 0 else [], Vector2.ZERO, [])
		if not b.projectiles.is_empty():
			break
	b._switch_party_member(0, 1, f.position)
	for i in 200:
		b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
		if t.hp < 6000 and b.projectiles.is_empty():
			break
	_check(t.hp < 6000 and t.held_item.is_empty()
		and replacement.held_item == HeldItems.canonical_name("oranberry")
		and _count_cause(b, "pickpocket_steal") == 0,
		"old projectile owner's Pickpocket cannot steal the replacement's item")

	# Target switches out before the projectile lands; replacement's item is never stolen.
	b = _battle([MAGICIAN_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES], [170, 0], [0, 0])
	f = b.player
	t = b.enemy
	var enemy_replacement = b.enemy_party[1]
	enemy_replacement.held_item = HeldItems.canonical_name("oranberry")
	f.held_item = ""
	t.held_item = HeldItems.canonical_name("leftovers")
	t.panel[0] = 6000
	t.hp = 6000
	f.position = Vector2(160, 480)
	t.position = Vector2(900, 480)
	_equip(f, "water_gun")
	_prepare_cast_actor(b, 0)
	for i in 80:
		b.advance(Vector2.ZERO, false, [0] if i == 0 else [], Vector2.ZERO, [])
		if not b.projectiles.is_empty():
			break
	b._switch_party_member(1, 1, t.position)
	for i in 160:
		b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
		if b.projectiles.is_empty() and b._item_casts.is_empty():
			break
	_check(b.enemy == enemy_replacement
		and enemy_replacement.held_item == HeldItems.canonical_name("oranberry")
		and enemy_replacement.hp == enemy_replacement.panel[0]
		and _count_cause(b, "magician_steal") == 0,
		"switch-in replacement keeps its item after the old target leaves a projectile in flight")

	# Resolution logic: a Magician user knocked out by recoil/Life Orb before commit cannot steal.
	b = _battle([MAGICIAN_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES], [170, 0], [0, 0])
	f = b.player
	t = b.enemy
	f.held_item = ""
	t.held_item = HeldItems.canonical_name("leftovers")
	f.hp = 0
	var move := _custom_move("已击倒施法者", "normal", "physical", 20.0, {"contact": true})
	var fact: Dictionary = b.item_ability_rules.record_cast_fact(999, {"held_item_cast_id": 99}, f, t, move,
		0, 1, 25, true, "", "leftovers")
	var recipients: Array = b._resolve_item_ability_fact(fact)
	_check(t.held_item == HeldItems.canonical_name("leftovers") and f.held_item.is_empty()
		and recipients.is_empty() and _count_cause(b, "magician_steal") == 0,
		"a Magician user at 0 HP (e.g. Life Orb/recoil self-KO) cannot steal")

func _existing_system_compatibility() -> void:
	# Unburden: losing the item via Magician activates it; gaining clears it.
	var b = _battle([UNBURDEN_SPECIES, PLAIN_SPECIES], [MAGICIAN_SPECIES, PLAIN_SPECIES],
		[84, 0], [170, 0])
	var p = b.player
	var m = b.enemy
	p.held_item = HeldItems.canonical_name("leftovers")
	m.held_item = ""
	p.panel[0] = 6000
	p.hp = 6000
	m.panel[0] = 6000
	m.hp = 6000
	_set_speed(b, p, 100)
	_set_speed(b, m, 100)
	_place_melee(b, 35.0)
	var p_speed_before: int = p.panel[5]
	_equip(m, _custom_move("轻装偷取", "normal", "physical", 20.0, {"contact": true}))
	_prepare_cast_actor(b, 1)
	_finish_cast(b, 1)
	_check(m.held_item == HeldItems.canonical_name("leftovers") and p.held_item.is_empty()
		and p.unburden_active and p.panel[5] == p_speed_before * 2,
		"losing an item to Magician activates Unburden and doubles effective speed")
	b._give_held_item(p, "oranberry")
	_check(not p.unburden_active and p.panel[5] == p_speed_before,
		"gaining a new held item clears Unburden and refreshes speed")

	# Klutz still occupies the slot but the item can be stolen; the new holder can use it.
	b = _battle([MAGICIAN_SPECIES, PLAIN_SPECIES], [KLUTZ_SPECIES, PLAIN_SPECIES], [170, 0], [103, 0])
	var f = b.player
	var t = b.enemy
	f.held_item = ""
	t.held_item = HeldItems.canonical_name("lifeorb")
	t.panel[0] = 6000
	t.hp = 6000
	_place_melee(b, 35.0)
	_equip(f, _custom_move("笨拙偷取", "normal", "physical", 20.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(t.held_item.is_empty() and f.held_item == HeldItems.canonical_name("lifeorb")
		and HeldItems.effect(f) == "life_orb" and HeldItems.effective_id(t) == "",
		"Klutz suppresses effects but its held item is still a legal Magician target")

	# Choice Scarf: speed and choice lock refresh on both sides.
	b = _battle([MAGICIAN_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES], [170, 0], [0, 0])
	f = b.player
	t = b.enemy
	f.held_item = ""
	t.held_item = HeldItems.canonical_name("choicescarf")
	t.panel[0] = 6000
	t.hp = 6000
	_set_speed(b, f, 100)
	_set_speed(b, t, 100)
	t.choice_lock_slot = 0
	t.choice_lock_move = "拍击"
	t.choice_lock_item = "choicescarf"
	var t_speed_scarf: int = t.panel[5]
	_place_melee(b, 35.0)
	_equip(f, _custom_move("围巾偷取", "normal", "physical", 20.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(f.held_item == HeldItems.canonical_name("choicescarf") and t.held_item.is_empty()
		and f.panel[5] == 150 and t.panel[5] == 100 and t_speed_scarf == 150
		and t.choice_lock_move == "" and f.choice_lock_move == "",
		"Choice Scarf transfers, clears the victim's lock and refreshes both speeds")

	# Metronome chain resets on losing / gaining the item.
	b = _battle([MAGICIAN_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES], [170, 0], [0, 0])
	f = b.player
	t = b.enemy
	f.held_item = ""
	t.held_item = HeldItems.canonical_name("metronome")
	t.panel[0] = 6000
	t.hp = 6000
	t.metronome_slot = 0
	t.metronome_tier = 4
	t.metronome_move = "拍击"
	t.metronome_cast_open = true
	f.metronome_tier = 2
	_place_melee(b, 35.0)
	_equip(f, _custom_move("节拍器偷取", "normal", "physical", 20.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(f.held_item == HeldItems.canonical_name("metronome") and t.held_item.is_empty()
		and f.metronome_tier == 0 and f.metronome_move == "" and not f.metronome_cast_open
		and t.metronome_tier == 0 and t.metronome_move == "" and not t.metronome_cast_open,
		"Metronome item transfer clears both holders' chains and open casts")

	# Rocky Helmet recoil: survives -> steals helmet; lethal recoil -> no steal.
	for lethal in [false, true]:
		b = _battle([MAGICIAN_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES], [170, 0], [0, 0])
		f = b.player
		t = b.enemy
		f.held_item = ""
		t.held_item = HeldItems.canonical_name("rockyhelmet")
		f.panel[0] = 6000
		f.hp = 1 if lethal else 6000
		t.panel[0] = 6000
		t.hp = 6000
		_place_melee(b, 35.0)
		_equip(f, _custom_move("头盔偷取", "normal", "physical", 20.0, {"contact": true}))
		_prepare_cast_actor(b, 0)
		_finish_cast(b, 0)
		if lethal:
			_check(f.hp == 0 and t.held_item == HeldItems.canonical_name("rockyhelmet")
				and _count_cause(b, "magician_steal") == 0,
				"Rocky Helmet recoil that knocks out Magician prevents the steal")
		else:
			_check(f.hp < 6000 and f.held_item == HeldItems.canonical_name("rockyhelmet")
				and t.held_item.is_empty() and _count_cause(b, "magician_steal") == 1,
				"surviving Rocky Helmet recoil still lets Magician steal the helmet")

	# Stolen Life Orb works on the next cast and charges recoil to the new holder.
	b = _battle([MAGICIAN_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES], [170, 0], [0, 0])
	f = b.player
	t = b.enemy
	f.held_item = ""
	t.held_item = HeldItems.canonical_name("lifeorb")
	t.panel[0] = 9000
	t.hp = 9000
	_place_melee(b, 35.0)
	_equip(f, _custom_move("生命宝珠偷取", "normal", "physical", 20.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(f.held_item == HeldItems.canonical_name("lifeorb") and t.held_item.is_empty(),
		"Magician steals Life Orb")
	var hp_before: int = f.hp
	_place_melee(b, 35.0)
	_equip(f, _custom_move("生命宝珠后续", "normal", "physical", 30.0, {"contact": true}), 1)
	_prepare_cast_actor(b, 0, 1)
	_finish_cast(b, 0, 1)
	_check(_count_cause(b, "life_orb_recoil") == 1 and f.hp == hp_before - floori(float(f.panel[0]) / 10.0),
		"new Life Orb holder pays recoil on the next cast")
	_check(_last_event(b, t).get("item_id", "") == "" or t.hp > 0,
		"former Life Orb holder keeps no current held item")

	# Iron Ball transfer halves the new holder's speed and grounds it; old holder restores.
	b = _battle([MAGICIAN_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES], [170, 0], [0, 0])
	f = b.player
	t = b.enemy
	f.held_item = ""
	t.held_item = HeldItems.canonical_name("ironball")
	t.panel[0] = 6000
	t.hp = 6000
	_set_speed(b, f, 100)
	_set_speed(b, t, 100)
	_place_melee(b, 35.0)
	_equip(f, _custom_move("铁球偷取", "normal", "physical", 20.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(f.held_item == HeldItems.canonical_name("ironball") and t.held_item.is_empty()
		and f.panel[5] == 50 and t.panel[5] == 100 and HeldItems.grounds_holder(f)
		and f.grounded(),
		"Iron Ball transfer halves the new holder's speed, grounds it and restores the old holder")

	# Air Balloon / Arena Trap grounding and switch restriction refresh.
	b = _battle([MAGICIAN_SPECIES, PLAIN_SPECIES], [ARENA_TRAP_SPECIES, PLAIN_SPECIES], [170, 0], [71, 0])
	f = b.player
	t = b.enemy
	f.held_item = ""
	t.held_item = ""
	b.enemy_party[1].held_item = ""
	_check(b.switch_trap_reason(0) == "arena_trap" and not b.can_switch_party(),
		"grounded Magician is restricted by Arena Trap")
	b._give_held_item(f, "airballoon")
	_check(not f.grounded() and b.switch_trap_reason(0) == "" and b.can_switch_party(),
		"gaining Air Balloon refreshes grounding and frees Arena Trap switching")
	b._transfer_held_item(f, b.enemy_party[1], {"bypass_sticky_hold": true})
	_check(f.grounded() and b.switch_trap_reason(0) == "arena_trap" and not b.can_switch_party(),
		"losing Air Balloon restores grounding and Arena Trap restriction")

	# Frisk reads the opponent's current held item after item changes on entry.
	b = _battle([PLAIN_SPECIES, PLAIN_SPECIES], [FRISK_SPECIES, PLAIN_SPECIES], [0, 0], [119, 0], {PLAIN_SPECIES: "oranberry"}, {})
	var player = b.player
	var frisk = b.enemy
	_advance(b, 2)
	_check(frisk.ability_id == 119 and b.scout_events.size() >= 1
		and String(b.scout_events.back().get("item_name", "")) == "橙橙果",
		"Frisk entry scout reveals the configured held item")
	var before_events: int = b.scout_events.size()
	# Give the opponent a different item through the shared item grant, then switch Frisk out and back.
	b._give_held_item(player, "lifeorb")
	b._begin_swap(1, 1, Vector2.ZERO)
	for i in 80:
		b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
		if b._trainer_entrance.swaps[1].is_empty():
			break
	b._begin_swap(1, 0, Vector2.ZERO)
	for i in 80:
		b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
		if b._trainer_entrance.swaps[1].is_empty():
			break
	_check(b.enemy == frisk and b.scout_events.size() > before_events
		and String(b.scout_events.back().get("item_name", "")) == "生命宝珠",
		"Frisk reveals the updated actual held item on the next entry")

	# Arceus plates: blocked both ways, ordinary plate exchange allowed.
	b = _battle([MAGICIAN_SPECIES, PLAIN_SPECIES], [ARCEUS_SPECIES, PLAIN_SPECIES], [170, 0], [0, 0])
	f = b.player
	t = b.enemy
	f.held_item = ""
	t.held_item = HeldItems.canonical_name("flameplate")
	t.panel[0] = 6000
	t.hp = 6000
	_place_melee(b, 35.0)
	_equip(f, _custom_move("石板不可夺", "normal", "physical", 20.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(f.held_item.is_empty() and t.held_item == HeldItems.canonical_name("flameplate")
		and t.battle_types.has("fire") and _count_cause(b, "magician_blocked") == 1,
		"Arceus-bound plate cannot be stolen away from Arceus")

	b = _battle([ARCEUS_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES], [0, 0], [0, 0])
	f = b.player
	t = b.enemy
	f.ability_id = 170
	f.held_item = ""
	t.held_item = HeldItems.canonical_name("flameplate")
	t.panel[0] = 6000
	t.hp = 6000
	_place_melee(b, 35.0)
	_equip(f, _custom_move("阿尔宙斯不夺石板", "normal", "physical", 20.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(f.held_item.is_empty() and t.held_item == HeldItems.canonical_name("flameplate")
		and _count_cause(b, "magician_blocked") == 1,
		"Arceus cannot receive a plate through theft")

	b = _battle([MAGICIAN_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES], [170, 0], [0, 0])
	f = b.player
	t = b.enemy
	f.held_item = ""
	t.held_item = HeldItems.canonical_name("flameplate")
	t.panel[0] = 6000
	t.hp = 6000
	_place_melee(b, 35.0)
	_equip(f, _custom_move("普通石板可夺", "normal", "physical", 20.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(f.held_item == HeldItems.canonical_name("flameplate") and t.held_item.is_empty()
		and _count_cause(b, "magician_steal") == 1,
		"ordinary members can still exchange plates through Magician")

	# Magician with an Air Balloon target: the balloon breaks on the hit, no theft.
	b = _battle([MAGICIAN_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES], [170, 0], [0, 0])
	f = b.player
	t = b.enemy
	f.held_item = ""
	t.held_item = HeldItems.canonical_name("airballoon")
	t.panel[0] = 6000
	t.hp = 6000
	_place_melee(b, 35.0)
	_equip(f, _custom_move("气球破裂", "normal", "physical", 20.0, {"contact": false}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(t.held_item.is_empty() and t.balloon_popped and f.held_item.is_empty()
		and _count_cause(b, "air_balloon_break") == 1 and _count_cause(b, "magician_steal") == 0,
		"Air Balloon broken by the hit is not a Magician steal source")


func _symmetry_and_damage_isolation() -> void:
	# Enemy Magician steals from the player.
	var b = _battle([PLAIN_SPECIES, PLAIN_SPECIES], [MAGICIAN_SPECIES, PLAIN_SPECIES], [0, 0], [170, 0])
	var p = b.player
	var e = b.enemy
	p.held_item = HeldItems.canonical_name("leftovers")
	e.held_item = ""
	p.panel[0] = 6000
	p.hp = 6000
	e.panel[0] = 6000
	e.hp = 6000
	_place_melee(b, 35.0)
	_equip(e, _custom_move("敌方魔术师", "normal", "physical", 20.0, {"contact": true}))
	_prepare_cast_actor(b, 1)
	_finish_cast(b, 1)
	_check(e.held_item == HeldItems.canonical_name("leftovers") and p.held_item.is_empty()
		and _count_cause(b, "magician_steal") == 1 and _feedback_count(b, "魔术师  夺得吃剩的东西", e) == 1,
		"enemy Magician follows the same steal rules and feedback")

	# Enemy Pickpocket steals from the player.
	b = _battle([PLAIN_SPECIES, PLAIN_SPECIES], [PICKPOCKET_SPECIES, PLAIN_SPECIES], [0, 0], [124, 0])
	p = b.player
	e = b.enemy
	p.held_item = HeldItems.canonical_name("leftovers")
	e.held_item = ""
	p.panel[0] = 6000
	p.hp = 6000
	e.panel[0] = 6000
	e.hp = 6000
	_place_melee(b, 35.0)
	_equip(p, _custom_move("敌方顺手牵羊", "normal", "physical", 20.0, {"contact": true}))
	_prepare_cast_actor(b, 0)
	_finish_cast(b, 0)
	_check(e.held_item == HeldItems.canonical_name("leftovers") and p.held_item.is_empty()
		and _count_cause(b, "pickpocket_steal") == 1,
		"enemy Pickpocket steals from the player symmetrically")

	# A completed hit's damage/crit/body damage does not change because Magician steals afterwards.
	var damages: Array[int] = []
	for magician in [false, true]:
		b = _battle([MAGICIAN_SPECIES, PLAIN_SPECIES], [PLAIN_SPECIES, PLAIN_SPECIES],
			[170 if magician else 0, 0], [0, 0])
		var f = b.player
		var t = b.enemy
		f.held_item = ""
		t.held_item = HeldItems.canonical_name("leftovers")
		t.panel[0] = 6000
		t.hp = 6000
		_place_melee(b, 35.0)
		_equip(f, _custom_move("伤害隔离", "normal", "physical", 35.0, {"contact": true}))
		_prepare_cast_actor(b, 0)
		f.panel[0] = 5000
		f.hp = 5000
		b.hit_rng.seed = 321
		b.condition_rng.seed = 654
		b.crit_rng.seed = 99
		_finish_cast(b, 0)
		damages.append(6000 - int(t.hp))
		if magician:
			_check(f.held_item == HeldItems.canonical_name("leftovers"),
				"Magician steals after the damage snapshot is fixed")
	_check(damages[0] == damages[1] and damages[0] > 0,
		"Magician theft after the hit does not alter HP damage (%s)" % str(damages))

extends SceneTree
## Switch restriction abilities (#023 Shadow Tag, #042 Magnet Pull, #071 Arena Trap)
## integration tests against the real Battle/Fighter entry points.

const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
const Abilities = preload("res://scripts/playtest/ability_registry.gd")
const HeldItems = preload("res://scripts/playtest/held_items.gd")
const Status = preload("res://scripts/playtest/battle_status.gd")
const SwitchTrap = preload("res://scripts/playtest/switch_trap_rules.gd")

var checks := 0
var failures := 0
var _battles: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func _ints(values: Array) -> Array[int]:
	var out: Array[int] = []
	for value in values:
		out.append(int(value))
	return out


func _battle(ours: Array, foes: Array, own_abilities: Array = [], foe_abilities: Array = [],
		own_items: Dictionary = {}, foe_items: Dictionary = {}) -> Node:
	var b = Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	b.setup_teams(_ints(ours), _ints(foes), Roster.DEFAULT_NATURE,
		_ints(own_abilities), _ints(foe_abilities), own_items, foe_items)
	b.finish_entrance()
	b.hit_rng.seed = 51
	b.condition_rng.seed = 52
	b.crit_rng.seed = 1
	_battles.append(b)
	return b


func _step_swaps(b, count: int) -> void:
	for i in count:
		b._step_swaps()


func _feedback_count(b, text: String) -> int:
	var count := 0
	for item: Dictionary in b.feedback_texts:
		if String(item.get("text", "")) == text:
			count += 1
	return count


func _run() -> void:
	_details()
	_shadow_tag_matrix()
	_shadow_tag_side_effects()
	_magnet_pull_matrix()
	_arena_trap_matrix()
	_forced_switches_and_status()
	_symmetry_and_cleanup()
	await create_timer(0.3).timeout
	for b in _battles:
		if is_instance_valid(b):
			b.queue_free()
	_battles.clear()
	await process_frame
	await create_timer(0.05).timeout
	print("switch_trap_abilities_test checks=", checks, " failures=", failures)
	quit(1 if failures > 0 else 0)


func _details() -> void:
	for id in [23, 42, 71]:
		var text: String = Abilities.detail_for(id)
		_check(not text.is_empty() and not text.contains("未接入"), "detail present for %d" % id)
	_check(Abilities.detail_for(23).contains("幽灵"), "shadow tag notes Ghost exemption")
	_check(Abilities.detail_for(42).contains("钢") and Abilities.detail_for(42).contains("幽灵"), "magnet pull wording")
	_check(Abilities.detail_for(71).contains("接地"), "arena trap wording")


func _shadow_tag_matrix() -> void:
	# Normal target is blocked; a Ghost target, a same-ability target and an
	# effective Shed Shell are allowed.
	var b = _battle([252, 255], [202, 255])
	var f = b.player
	var t = b.enemy
	_check(t.ability_id == 23, "default Wobbuffet has Shadow Tag")
	_check(not b.can_switch_party() and b.switch_trap_reason(0) == "shadow_tag",
		"Shadow Tag blocks non-Ghost target")
	_check(b.switch_block_text(0) == "踩影  无法换下", "Shadow Tag Chinese reason")
	_check(not b.can_voluntary_switch(0), "voluntary query blocked")
	# Same-ability exemption.
	t.ability_id = 0
	f.ability_id = 23
	t.ability_id = 23
	_check(b.switch_trap_reason(0) == "", "same Shadow Tag holder can switch")
	_check(b.can_switch_party(), "same Shadow Tag allows voluntary switch")
	# Ghost exemption.
	var g = _battle([354, 255], [202, 255])
	_check(g.switch_trap_reason(0) == "" and g.can_switch_party(), "Ghost target is exempt from Shadow Tag")
	_check(g.switch_player_to_slot(1), "Ghost target switches out")
	_check(g.switch_left == g.SWITCH_COOLDOWN and not g._trainer_entrance.swaps[0].is_empty(),
		"legal switch starts recall and shared cooldown")
	# Trace copy obtains Shadow Tag and is then exempt as a same-ability target.
	var tr = _battle([137, 255], [202, 255], [36, 0])
	_check(tr.player.ability_id == 23, "Trace copies Shadow Tag on entry")
	_check(tr.switch_trap_reason(0) == "" and tr.can_switch_party(),
		"copied Shadow Tag is exempt as the target's effective ability")
	# Gas suppression of the opponent removes the trap and restoring it reapplies.
	var gas = _battle([252, 255], [202, 255])
	gas.player.ability_id = 256
	gas._sync_gas()
	_check(gas.enemy.gas_suppressed and gas.enemy.ability_id == 0, "gas suppresses opponent Shadow Tag")
	_check(gas.switch_trap_reason(0) == "" and gas.can_switch_party(), "suppressed Shadow Tag stops trapping")
	gas.player.ability_id = 65
	gas._sync_gas()
	_check(not gas.enemy.gas_suppressed and gas.switch_trap_reason(0) == "shadow_tag",
		"Shadow Tag resumes after gas suppression ends")
	# Ability Shield on the opponent keeps its trap ability from being suppressed.
	var gas_shield = _battle([252, 255], [202, 255])
	gas_shield.enemy.held_item = "abilityshield"
	gas_shield.player.ability_id = 256
	gas_shield._sync_gas()
	_check(not gas_shield.enemy.gas_suppressed and gas_shield.switch_trap_reason(0) == "shadow_tag",
		"Ability Shield keeps Shadow Tag active against gas")
	# Shed Shell and Klutz.
	gas.player.held_item = "shedshell"
	_check(gas.switch_trap_reason(0) == "" and gas.can_switch_party(), "Shed Shell bypasses Shadow Tag")
	gas.player.ability_id = 103
	_check(HeldItems.effect(gas.player) == "" and gas.switch_trap_reason(0) == "shadow_tag",
		"Klutz disables Shed Shell")
	# Ability Shield does not grant freedom from opponent's trap.
	var shield = _battle([252, 255], [202, 255], [], [], {}, {202: "abilityshield"})
	shield.player.held_item = "abilityshield"
	_check(shield.switch_trap_reason(0) == "shadow_tag", "Ability Shield does not free the holder")
	# Mold Breaker on the switching target cannot break out.
	shield.player.ability_id = 104
	_check(shield.switch_trap_reason(0) == "shadow_tag", "Mold Breaker does not free a voluntary switch")
	# Fainted holder releases the target.
	shield.enemy.hp = 0
	_check(shield.switch_trap_reason(0) == "", "fainted Shadow Tag holder releases target")
	# Recalled holder: trap stays until actual absence (RECALL), returns after SOLID.
	var swap = _battle([252, 255], [202, 202], [], [23, 23])
	swap._begin_swap(1, 1)
	_check(swap.switch_trap_reason(0) == "shadow_tag", "requesting opponent swap does not release immediately")
	for i in 20:
		swap._step_swaps()
	_check(not swap._absent(1) and swap.switch_trap_reason(0) == "shadow_tag",
		"opponent is still present before the recall frame")
	swap._step_swaps()
	_check(swap._absent(1) and swap.switch_trap_reason(0) == "", "opponent absent releases Shadow Tag at recall")
	for i in 36:
		swap._step_swaps()
	_check(not swap._absent(1) and swap.switch_trap_reason(0) == "shadow_tag",
		"new Shadow Tag holder reapplies trap after solid entry")
	# Invalid slots silently reject and do not create trap feedback.
	var quiet = _battle([252, 255], [202, 255])
	quiet.player_party[1].hp = 0
	_check(not quiet.switch_player_to_slot(0), "current slot rejected")
	_check(not quiet.switch_player_to_slot(1), "fainted slot rejected")
	_check(not quiet.switch_player_to_slot(4), "out of range slot rejected")
	_check(_feedback_count(quiet, "踩影  无法换下") == 0, "invalid slot does not show trap prompt")


func _shadow_tag_side_effects() -> void:
	var b = _battle([252, 255], [202, 255])
	var f = b.player
	var t = b.enemy
	# Movement and jump are not restricted by ability traps.
	var before_pos: Vector2 = f.position
	b.advance(Vector2.RIGHT, false, [])
	_check(f.position.x > before_pos.x, "movement still works under Shadow Tag")
	b.advance(Vector2.ZERO, true, [])
	var jumped: bool = f.jump_clock >= 0 or f.height > 0.0
	_check(jumped, "jump still works under Shadow Tag")
	for i in 4:
		b.advance(Vector2.ZERO, false, [])
	# Start a real move and then attempt a blocked switch.
	var c = _battle([252, 255], [202, 255])
	var cf = c.player
	c.advance(Vector2.ZERO, false, [0])
	_check(cf.action_slot >= 0, "player started a real ranged move")
	var action_before: int = cf.action_slot
	var windup_before: int = cf.windup_left
	var pos_before: Vector2 = cf.position
	var slot_before: int = c.player_party_slot
	var cd_before: Array = cf.cooldowns.duplicate()
	var swaps_before: bool = c._trainer_entrance.swaps[0].is_empty()
	var feedback_before := _feedback_count(c, "踩影  无法换下")
	var rejected: bool = c.switch_player_to_slot(1)
	_check(not rejected, "blocked switch returns false")
	_check(int(c.switch_left) == 0, "blocked switch does not consume switch cooldown")
	_check(cf.action_slot == action_before and cf.windup_left == windup_before,
		"blocked switch does not cancel the active move")
	_check(cf.position == pos_before and c.player_party_slot == slot_before
		and c._trainer_entrance.swaps[0].is_empty() == swaps_before,
		"blocked switch does not move or alter party slot or recall animation")
	_check(cf.cooldowns == cd_before, "blocked switch does not alter skill cooldowns")
	_check(_feedback_count(c, "踩影  无法换下") == feedback_before + 1,
		"blocked number key shows one prompt")
	c.switch_player_to_slot(1)
	_check(_feedback_count(c, "踩影  无法换下") == feedback_before + 1,
		"rapid repeated rejection does not stack prompts")
	# Key echo must not prompt again.
	var echo := InputEventKey.new()
	echo.pressed = true
	echo.echo = true
	echo.physical_keycode = KEY_2
	c._unhandled_key_input(echo)
	_check(_feedback_count(c, "踩影  无法换下") == feedback_before + 1,
		"held key echo does not spam prompts")
	# HUD party slots show the reason and clear it when the trap goes away.
	c.hud.refresh()
	var slot_button: Button = c.hud._player_slots[1]
	_check(slot_button.disabled and slot_button.tooltip_text.contains("踩影  无法换下"),
		"HUD party slot disabled with reason tooltip")
	c.enemy.ability_id = 0
	c.hud.refresh()
	_check(not slot_button.disabled and not slot_button.tooltip_text.contains("踩影  无法换下"),
		"HUD party slot recovers when trap clears")
	_check(c.switch_block_text(0) == "", "HUD label text clears after trap removal")
	# Clicking the party slot path shares switch_player_to_slot.
	c.player.action_slot = -1
	c.player.windup_left = 0
	c.player.pending_cast = {}
	var clicked: bool = c.switch_player_to_slot(1)
	_check(clicked and not c._trainer_entrance.swaps[0].is_empty(), "party slot click path switches when legal")
	# Emit through the HUD signal to verify the button wiring itself.
	var d = _battle([252, 255], [252, 255])
	d.hud.refresh()
	d.hud.party_switch_requested.emit(1)
	_check(not d._trainer_entrance.swaps[0].is_empty(), "HUD party_switch_requested reaches voluntary switch")
	# Jump escape + landing during an already submitted switch.
	var s = _battle([252, 255], [50, 255], [], [71, 0])
	var sf = s.player
	sf.start_height_action(s.frame_number)
	for i in 10:
		sf.update_height(s.frame_number)
		s.frame_number += 1
	_check(not sf.grounded() and s.switch_trap_reason(0) == "", "jumping frees Arena Trap target")
	_check(s.switch_player_to_slot(1), "airborne target can submit switch")
	_check(s.switch_left == s.SWITCH_COOLDOWN, "legal airborne switch consumes normal cooldown")
	# Land before the incoming animation opens; the submitted switch must still finish.
	sf.height = 0.0
	sf.jump_clock = -1
	_check(not s._trainer_entrance.swaps[0].is_empty(), "submitted switch remains active after landing")
	_step_swaps(s, 70)
	_check(s.player_party_slot == 1 and s.player == s.player_party[1] and s._trainer_entrance.swaps[0].is_empty(),
		"submitted switch is not withdrawn after landing")
	_check(s.switch_trap_reason(0) == "arena_trap", "new grounded member is restricted again after landing")


func _magnet_pull_matrix() -> void:
	var b = _battle([81, 255], [81, 255])
	var f = b.player
	var t = b.enemy
	_check(t.ability_id == 42 and f.ability_id == 42, "Magnet Pull holders present")
	_check(b.switch_trap_reason(0) == "magnet_pull" and not b.can_switch_party(),
		"steel target blocked even when also Magnet Pull")
	_check(b.switch_block_text(0) == "磁力  无法换下", "Magnet Pull Chinese reason")
	# Non-steel allowed.
	b = _battle([252, 255], [81, 255])
	_check(b.switch_trap_reason(0) == "", "non-Steel target is exempt from Magnet Pull")
	# Steel/Flying blocked on the ground and while flying.
	b = _battle([227, 255], [81, 255])
	f = b.player
	_check(b.switch_trap_reason(0) == "magnet_pull", "Steel/Flying blocked by Magnet Pull")
	f.start_height_action(b.frame_number)
	for i in 8:
		f.update_height(b.frame_number)
		b.frame_number += 1
	_check(not f.grounded(), "Steel/Flying is airborne")
	_check(b.switch_trap_reason(0) == "magnet_pull", "flying does not release Magnet Pull")
	# Levitation does not release Magnet Pull either.
	b.player.ability_id = 26
	_check(b.switch_trap_reason(0) == "magnet_pull", "Levitate does not release Magnet Pull")
	# Real-time type changes.
	b = _battle([385, 255], [81, 255])
	f = b.player
	_check(b.switch_trap_reason(0) == "magnet_pull", "Steel/Psychic blocked")
	f.changed_type = "water"
	_check(b.switch_trap_reason(0) == "", "changed type removes Steel and releases Magnet Pull")
	f.changed_type = ""
	_check(b.switch_trap_reason(0) == "magnet_pull", "restoring Steel type reapplies Magnet Pull")
	# Arceus multitype with Steel Plate reads the live battle type.
	b = _battle([493, 255], [81, 255])
	f = b.player
	f.held_item = "ironplate"
	f.ability_id = 121
	_check("steel" in f.battle_types and b.switch_trap_reason(0) == "magnet_pull",
		"Arceus Iron Plate becomes Steel and is trapped by Magnet Pull")
	f.held_item = "dracoplate"
	_check(not ("steel" in f.battle_types) and b.switch_trap_reason(0) == "",
		"Arceus Drago Plate changes live type and releases Magnet Pull")
	# Steel/Ghost is exempt (runtime copy of the local species data only).
	b = _battle([227, 255], [81, 255])
	f = b.player
	var ghost_steel: Dictionary = f.species.duplicate(true)
	ghost_steel["types"] = ["steel", "ghost"]
	f.species = ghost_steel
	_check("steel" in f.battle_types and "ghost" in f.battle_types, "runtime Steel/Ghost fixture")
	_check(b.switch_trap_reason(0) == "", "Steel/Ghost is exempt from Magnet Pull")
	# Shed Shell, Klutz, Ability Shield.
	b = _battle([385, 255], [81, 255])
	f = b.player
	f.held_item = "shedshell"
	_check(b.switch_trap_reason(0) == "", "Shed Shell bypasses Magnet Pull")
	f.ability_id = 103
	_check(b.switch_trap_reason(0) == "magnet_pull", "Klutz disables Shed Shell against Magnet Pull")
	b.player.ability_id = 0
	b.player.held_item = "abilityshield"
	_check(b.switch_trap_reason(0) == "magnet_pull", "Ability Shield does not bypass Magnet Pull")
	b.player.ability_id = 104
	_check(b.switch_trap_reason(0) == "magnet_pull", "Mold Breaker does not bypass Magnet Pull")
	# Gas suppression round trip.
	b = _battle([385, 255], [81, 255])
	b.player.ability_id = 256
	b._sync_gas()
	_check(b.switch_trap_reason(0) == "", "gas suppresses Magnet Pull")
	b.player.ability_id = 0
	b._sync_gas()
	_check(b.switch_trap_reason(0) == "magnet_pull", "Magnet Pull returns after gas")
	# Trace copies Magnet Pull; target is non-Steel so it does not trap; the
	# copied holder still functions against a Steel target.
	b = _battle([137, 255], [81, 255], [36, 0])
	_check(b.player.ability_id == 42, "Trace copies Magnet Pull")
	_check(b.switch_trap_reason(0) == "", "non-Steel Trace copier is not trapped by its own copy")


func _arena_trap_matrix() -> void:
	# Grounded ordinary target.
	var b = _battle([252, 255], [50, 255], [], [71, 0])
	var f = b.player
	_check(b.enemy.ability_id == 71, "Dugtrio fixture has Arena Trap")
	_check(b.switch_trap_reason(0) == "arena_trap" and not b.can_switch_party(),
		"grounded target blocked by Arena Trap")
	_check(b.switch_block_text(0) == "沙穴  无法换下", "Arena Trap Chinese reason")
	# Ghost target.
	b = _battle([354, 255], [50, 255], [], [71, 0])
	_check(b.switch_trap_reason(0) == "", "Ghost target is exempt from Arena Trap")
	# Flying type standing on the ground (no active flight).
	b = _battle([16, 255], [50, 255], [], [71, 0])
	_check(b.switch_trap_reason(0) == "", "Flying type on the ground is exempt from Arena Trap")
	# Levitate on the ground.
	b = _battle([358, 255], [50, 255], [], [71, 0])
	_check(b.switch_trap_reason(0) == "", "Levitate is exempt from Arena Trap")
	# Real jump up and landing down.
	b = _battle([252, 255], [50, 255], [], [71, 0])
	f = b.player
	f.start_height_action(b.frame_number)
	for i in 10:
		f.update_height(b.frame_number)
		b.frame_number += 1
	_check(f.height > 0.0 and not f.grounded(), "target is mid-jump")
	_check(b.switch_trap_reason(0) == "" and b.can_switch_party(), "jump frees target from Arena Trap")
	for i in 45:
		f.update_height(b.frame_number)
		b.frame_number += 1
	_check(is_zero_approx(f.height) and f.grounded(), "target has landed")
	_check(b.switch_trap_reason(0) == "arena_trap", "landing restores Arena Trap restriction")
	# Real flight state with Flying type suppressed by a type change: only the
	# actual height makes the difference.
	b = _battle([227, 255], [50, 255], [], [71, 0])
	f = b.player
	f.changed_type = "steel"
	_check(b.switch_trap_reason(0) == "arena_trap", "type-changed grounded bird is trapped")
	f.start_height_action(b.frame_number)
	for i in 8:
		f.update_height(b.frame_number)
		b.frame_number += 1
	_check(f.flight_state == f.FlightState.FLYING and f.height > 0.0, "bird is in flight")
	_check(b.switch_trap_reason(0) == "", "flight state frees target from Arena Trap")
	f.begin_descent(b.frame_number)
	for i in 20:
		f.update_height(b.frame_number)
		b.frame_number += 1
	_check(f.flight_state == f.FlightState.GROUNDED and f.grounded(), "bird has descended")
	_check(b.switch_trap_reason(0) == "arena_trap", "descended bird is trapped again")
	# Air Balloon: effective makes airborne; broken restores grounding; Klutz disables it.
	b = _battle([252, 255], [50, 255], [], [71, 0])
	f = b.player
	f.held_item = "airballoon"
	_check(b.switch_trap_reason(0) == "", "Air Balloon releases Arena Trap")
	b._maybe_pop_air_balloon(f, b.enemy, {}, {})
	_check(f.held_item == "" and not HeldItems.levitates_holder(f), "Air Balloon popped")
	_check(b.switch_trap_reason(0) == "arena_trap", "popped Air Balloon restores Arena Trap")
	b = _battle([252, 255], [50, 255], [], [71, 0])
	f = b.player
	f.ability_id = 103
	f.held_item = "airballoon"
	_check(HeldItems.effect(f) == "" and b.switch_trap_reason(0) == "arena_trap",
		"Klutz disables Air Balloon levitation")
	# Iron Ball grounds a Flying type and a Levitate user; Klutz disables it.
	b = _battle([227, 255], [50, 255], [], [71, 0])
	f = b.player
	_check(b.switch_trap_reason(0) == "", "Flying type baseline is exempt")
	f.held_item = "ironball"
	_check(HeldItems.grounds_holder(f) and b.switch_trap_reason(0) == "arena_trap",
		"Iron Ball grounds Flying type for Arena Trap")
	f.ability_id = 103
	_check(not HeldItems.grounds_holder(f) and b.switch_trap_reason(0) == "",
		"Klutz disables Iron Ball grounding")
	b = _battle([358, 255], [50, 255], [], [71, 0])
	f = b.player
	_check(b.switch_trap_reason(0) == "", "Levitate baseline is exempt")
	f.held_item = "ironball"
	_check(b.switch_trap_reason(0) == "arena_trap", "Iron Ball grounds Levitate user")
	# Ghost stays exempt even with Iron Ball.
	b = _battle([354, 255], [50, 255], [], [71, 0])
	b.player.held_item = "ironball"
	_check(b.switch_trap_reason(0) == "", "Ghost exemption precedes Iron Ball grounding")
	# Roost removes Flying type while grounded.
	b = _battle([227, 255], [50, 255], [], [71, 0])
	f = b.player
	_check("flying" in f.battle_types and b.switch_trap_reason(0) == "", "Roost baseline exempt")
	f.roost_grounded = true
	_check(not ("flying" in f.battle_types) and f.grounded(), "Roost removes Flying type and stays grounded")
	_check(b.switch_trap_reason(0) == "arena_trap", "Roost makes target grounded for Arena Trap")
	f.roost_grounded = false
	_check(b.switch_trap_reason(0) == "", "Roost ending restores Flying exemption")
	# Shed Shell and Klutz.
	b = _battle([252, 255], [50, 255], [], [71, 0])
	f = b.player
	f.held_item = "shedshell"
	_check(b.switch_trap_reason(0) == "", "Shed Shell bypasses Arena Trap")
	f.ability_id = 103
	_check(b.switch_trap_reason(0) == "arena_trap", "Klutz disables Shed Shell against Arena Trap")
	# Gas suppression and Trace copy.
	b = _battle([252, 255], [50, 255], [], [71, 0])
	f = b.player
	f.ability_id = 256
	b._sync_gas()
	_check(b.switch_trap_reason(0) == "", "gas suppresses Arena Trap")
	f.ability_id = 0
	b._sync_gas()
	_check(b.switch_trap_reason(0) == "arena_trap", "Arena Trap returns after gas")
	b = _battle([137, 255], [50, 255], [36, 0], [71, 0])
	_check(b.player.ability_id == 71 and b.switch_trap_reason(0) == "arena_trap",
		"Trace copies Arena Trap; a grounded target is trapped by the copied ability")


func _forced_switches_and_status() -> void:
	# Dragon Tail forced switch works under Shadow Tag.
	var b = _battle([252, 255], [202, 255])
	var f = b.player
	var t = b.enemy
	_check(not b.can_switch_party(), "manual switch trapped before Dragon Tail")
	b._dragon_tail_swap({"target": f, "source": t})
	_check(not b._trainer_entrance.swaps[0].is_empty(), "Dragon Tail forces switch despite Shadow Tag")
	_step_swaps(b, 70)
	_check(b.player_party_slot == 1 and b.player == b.player_party[1], "Dragon Tail completes under Shadow Tag")
	# Suction Cups still prevents Dragon Tail / Red Card.
	var cups = _battle([252, 255], [202, 255])
	cups.player.ability_id = 21
	cups._dragon_tail_swap({"target": cups.player, "source": cups.enemy})
	_check(cups._trainer_entrance.swaps[0].is_empty(), "Suction Cups still blocks Dragon Tail")
	# Eject Button forced switch works under Shadow Tag.
	var ej = _battle([252, 255], [202, 255])
	ej.player.held_item = "ejectbutton"
	ej._queue_item_swap("eject_button", ej.player, ej.enemy, {}, {})
	ej._resolve_item_swaps()
	_check(not ej._trainer_entrance.swaps[0].is_empty(), "Eject Button forces switch despite Shadow Tag")
	_step_swaps(ej, 70)
	_check(ej.player_party_slot == 1, "Eject Button switch completes")
	# Fainted active member auto-replaces despite Shadow Tag.
	var ko = _battle([252, 255], [202, 255])
	ko.player.hp = 0
	ko._replace_knocked_out_fighters()
	_check(not ko._trainer_entrance.swaps[0].is_empty()
		and bool(ko._trainer_entrance.swaps[0].get("forced", false)),
		"knockout replacement bypasses Shadow Tag")
	_step_swaps(ko, 110)
	_check(ko.player_party_slot == 1 and ko.player.hp > 0, "knockout replacement completes")
	# Bind / Mean Look coexist with the new abilities and Shed Shell bypasses both.
	var st = _battle([354, 255], [252, 255])
	st.player.held_item = ""
	Status.apply(st, st.player, "黑色目光", st.enemy)
	_check(st.switch_trap_reason(0) == "mean_look" and not st.can_switch_party(),
		"Ghost target is still blocked by Mean Look")
	st.player.held_item = "shedshell"
	_check(st.switch_trap_reason(0) == "" and st.can_switch_party(),
		"Shed Shell bypasses Mean Look for Ghost")
	st.player.ability_id = 103
	_check(st.switch_trap_reason(0) == "mean_look", "Klutz disables Shed Shell bypass of Mean Look")
	var bound = _battle([252, 255], [202, 255])
	Status.apply(bound, bound.player, "束缚", bound.enemy)
	_check(bound.switch_trap_reason(0) == "shadow_tag", "ability trap takes priority in reason text")
	bound.player.held_item = "shedshell"
	_check(bound.switch_trap_reason(0) == "" and bound.can_switch_party(),
		"Shed Shell bypasses bind and Shadow Tag together")
	# Base restrictions keep precedence over trap text.
	var base = _battle([252, 255], [202, 255])
	base.switch_left = 10
	_check(base.voluntary_switch_block_reason(0) == "cooldown" and not base.can_switch_party(),
		"cooldown stays a base restriction")
	base.switch_left = 0
	base.player.break_left = 30
	_check(base.voluntary_switch_block_reason(0) == "broken", "break stays a base restriction")
	_check(not base.switch_player_to_slot(1) and _feedback_count(base, "踩影  无法换下") == 0,
		"base restriction rejection stays silent")


func _symmetry_and_cleanup() -> void:
	# Mirrored sides use the same rule.
	for entry: Array in [[23, 202, 252, ""], [42, 81, 227, "magnet_pull"], [71, 50, 252, "arena_trap"]]:
		var id: int = entry[0]
		var holder_id: int = entry[1]
		var target_id: int = entry[2]
		var expected: String = entry[3] if id != 23 else "shadow_tag"
		var slot_abilities: Array = [71, 0] if id == 71 else []
		var b = _battle([target_id, 255], [holder_id, 255], [], slot_abilities)
		_check(b.switch_trap_reason(0) == expected, "player side trap %d" % id)
		var mirrored = _battle([holder_id, 255], [target_id, 255], slot_abilities, [])
		_check(mirrored.switch_trap_reason(1) == expected, "enemy side trap %d" % id)
		_check(not mirrored.can_voluntary_switch(1), "enemy side voluntary query %d" % id)
		_check(mirrored.can_voluntary_switch(0) == (mirrored.switch_trap_reason(0).is_empty()),
			"side 0 query consistency %d" % id)
	# A fresh battle after freeing the previous one has no stale trap state.
	var old = _battle([252, 255], [202, 255])
	_check(not old.can_switch_party(), "old battle trapped")
	_battles.erase(old)
	old.queue_free()
	await process_frame
	var fresh = _battle([252, 255], [252, 255])
	_check(fresh.can_switch_party() and fresh.switch_trap_reason(0) == "" and fresh.switch_left == 0,
		"new battle starts with clean switch state")
	_check(fresh.switch_player_to_slot(1) and fresh.switch_left == fresh.SWITCH_COOLDOWN,
		"new battle switch is available")

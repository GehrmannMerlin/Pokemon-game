extends SceneTree
## Shared fixture for item recovery / theft ability tests. Every scenario uses
## the real Battle/Fighter scene, setup_teams and advance() entry points.

const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
const HeldItems = preload("res://scripts/playtest/held_items.gd")
const Abilities = preload("res://scripts/playtest/ability_registry.gd")
const ItemAbilityRules = preload("res://scripts/playtest/item_ability_rules.gd")
const Status = preload("res://scripts/playtest/battle_status.gd")
const Training = preload("res://scripts/training_stats.gd")

const PICKUP_SPECIES := 52      # Meowth: Pickup (#053) in slot 1
const HARVEST_SPECIES := 357    # Tropius: Harvest (#139) in hidden slot
const MAGICIAN_SPECIES := 653   # Fennekin: Magician (#170) in hidden slot
const PICKPOCKET_SPECIES := 273 # Seedot: Pickpocket (#124) in hidden slot
const STICKY_HOLD_SPECIES := 422 # Shellos: Sticky Hold (#060) in slot 1
const PLAIN_SPECIES := 255      # Torchic: Blaze default
const ARCEUS_SPECIES := 493
const CHLOROPHYLL_SPECIES := 357
const UNNERVE_SPECIES := 52
const GAS_SPECIES := 110        # Weezing: Chemical Change Gas (#256) in slot 2

var checks := 0
var fails := 0
var failures: Array[String] = []
var _battles: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	pass


func _check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		fails += 1
		failures.append(label)
		printerr("FAIL: ", label)
	return ok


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
	b.hit_rng.seed = 123
	b.condition_rng.seed = 456
	b.crit_rng.seed = 1
	b.item_ability_rng.seed = 789
	_battles.append(b)
	return b


func _calm(b, both := true) -> void:
	var targets: Array = []
	if both:
		targets.append_array(b.player_party)
		targets.append_array(b.enemy_party)
	else:
		targets.append_array(b.enemy_party)
	for fighter in targets:
		fighter.stamina = 0.0
		fighter.cooldowns.fill(99999)
		for slot in range(fighter.pp_left.size()):
			fighter.pp_left[slot] = 0


func _advance(b, count: int, directions: Array = []) -> void:
	for i in count:
		b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])


func _advance_press(b, slot: int, frames := 120, enemy_slot := -1) -> void:
	for i in frames:
		var slots: Array = [slot] if i == 0 else []
		var enemy_slots: Array = [enemy_slot] if enemy_slot >= 0 and i == 0 else []
		b.advance(Vector2.ZERO, false, slots, Vector2.ZERO, enemy_slots)


func _custom_move(name: String, element: String, category: String, power: float,
		extra: Dictionary = {}) -> Dictionary:
	var move := {
		"name": name, "type": element, "category": category, "power": power,
		"accuracy": 0, "always_hits": true, "pp": 20, "kind": "melee",
		"windup": 0.05, "recovery": 0.08, "stamina": 0.0, "reach": 70.0, "width": 80.0,
		"contact": true,
	}
	move.merge(extra, true)
	return move


func _equip(fighter, move_or_key: Variant, slot := 0) -> Dictionary:
	var move: Dictionary
	if move_or_key is Dictionary:
		move = (move_or_key as Dictionary).duplicate(true)
	else:
		move = Roster.get_move(String(move_or_key)).duplicate(true)
	if not move.has("pp"):
		move["pp"] = 20
	fighter.moves[slot] = move
	if slot >= fighter.pp_left.size():
		fighter.pp_left.resize(slot + 1)
		fighter.pp_max.resize(slot + 1)
		fighter.pp_spent.resize(slot + 1)
	fighter.pp_max[slot] = int(move.get("pp", 20))
	fighter.pp_left[slot] = int(move.get("pp", 20))
	fighter.pp_spent[slot] = 0
	fighter.cooldowns[slot] = 0
	fighter.cooldown_totals[slot] = 0
	return move


func _place_melee(b, distance := 35.0) -> void:
	var f = b.player
	var t = b.enemy
	for who in [f, t]:
		who.hit_retreat_pending = false
		who.hit_retreat_left = 0
		who.hit_pose_clock = -1
		who.dodge_clock = -1
		who.ace_return_clock = -1
		who.height = 0.0
		who.facing = Vector2.RIGHT if who == f else Vector2.LEFT
	f.position = Vector2(400, 480)
	t.position = Vector2(400 + distance, 480)
	f.facing = Vector2.RIGHT
	t.facing = Vector2.LEFT
	b._update_effective_speed(f)
	b._update_effective_speed(t)


func _drive_attack(b, slot := 0, frames := 120, enemy_slot := -1) -> void:
	for i in frames:
		var slots: Array = [slot] if i == 0 else []
		var enemy_slots: Array = [enemy_slot] if enemy_slot >= 0 and i == 0 else []
		b.advance(Vector2.ZERO, false, slots, Vector2.ZERO, enemy_slots)
		var caster = b.player
		if i > 4 and caster.action_slot < 0 and caster.recovery_left == 0 and caster.attack_flash == 0:
			break


func _set_species_with_types(fighter, species_id: int, types: Array) -> void:
	var species: Dictionary = Roster.get_species(species_id).duplicate(true)
	species["types"] = types.duplicate()
	fighter.species = species
	fighter.changed_type = ""
	fighter.refresh_speed()


func _set_speed(b, fighter, value: int) -> void:
	b._base_speeds[fighter] = value
	fighter.stages["speed"] = 0
	b._update_effective_speed(fighter)
	fighter.refresh_speed()


func _count_cause(b, cause: String) -> int:
	var count := 0
	for event: Dictionary in b.held_item_event_log:
		if String(event.get("cause", "")) == cause:
			count += 1
	return count


func _feedback_count(b, text: String, fighter = null) -> int:
	var count := 0
	for item: Dictionary in b.feedback_texts:
		if String(item.get("text", "")) != text:
			continue
		if fighter != null and item.get("fighter") != fighter:
			continue
		count += 1
	return count


func _last_event(b, fighter) -> Dictionary:
	return b.item_ability_rules.event_for(fighter)


func _seed_for_roll(chance: int, success: bool) -> int:
	var probe := RandomNumberGenerator.new()
	for seed_value in range(1, 50000):
		probe.seed = seed_value
		if (probe.randi_range(1, 100) <= chance) == success:
			return seed_value
	return -1


func _seed_for_tie_and_roll(tie_wants_first_side: bool, chance: int, success: bool) -> int:
	var probe := RandomNumberGenerator.new()
	for seed_value in range(1, 120000):
		probe.seed = seed_value
		var tie := probe.randi_range(0, 1)
		if (tie == 0) != tie_wants_first_side:
			continue
		if (probe.randi_range(1, 100) <= chance) == success:
			return seed_value
	return -1


func _finish_suite(title: String, extra: Dictionary = {}) -> void:
	print(title, " checks=", checks, " failures=", fails)
	if not extra.is_empty():
		print(title, " extra=", extra)
	for failure: String in failures:
		print("  - ", failure)
	await create_timer(0.3).timeout
	for b in _battles:
		if is_instance_valid(b):
			if b.has_method("set_physics_process"):
				b.set_physics_process(false)
			b.queue_free()
	_battles.clear()
	await process_frame
	await create_timer(0.1).timeout
	quit(1 if fails > 0 else 0)

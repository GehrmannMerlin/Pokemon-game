extends SceneTree
## Unified critical-hit system: rule boundaries, damage/stamina separation,
## armor/bypass, barriers, Anger Point migration and RNG isolation.
const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
const Critical = preload("res://scripts/playtest/critical_hit_rules.gd")
const Rules = preload("res://scripts/playtest/advanced_abilities.gd")
const HeldItems = preload("res://scripts/playtest/held_items.gd")
const Conditions = preload("res://scripts/playtest/conditional_abilities.gd")
const Status = preload("res://scripts/playtest/battle_status.gd")

var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func _to_int_array(values: Array) -> Array[int]:
	var result: Array[int] = []
	for value in values:
		result.append(int(value))
	return result


func _battle(ours: Array, foes: Array, own_abilities: Array = [], foe_abilities: Array = [],
		own_items: Dictionary = {}, foe_items: Dictionary = {}) -> Node:
	var b = Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	b.setup_teams(_to_int_array(ours), _to_int_array(foes), Roster.DEFAULT_NATURE,
		_to_int_array(own_abilities), _to_int_array(foe_abilities), own_items, foe_items)
	b.finish_entrance()
	b.hit_rng.seed = 51
	b.condition_rng.seed = 52
	return b


func _result(critical: bool, multiplier: float, source_ability := 0, blocked := false) -> Dictionary:
	return {"eligible": true, "critical": critical, "crit_rank": 0,
		"crit_multiplier": multiplier, "crit_blocked": blocked, "rolled": false, "roll": 0,
		"source_ability": source_ability, "defense_id": 0}


func _raw_fixture(own_ability := 0, foe_ability := 0) -> Dictionary:
	var b = _battle([252], [252])
	b.player.ability_id = own_ability
	b.enemy.ability_id = foe_ability
	b.player.panel[0] = 100000
	b.player.hp = 100000
	b.player.stamina = 100000.0
	b.player.max_stamina = 100000.0
	b.player.panel[1] = 99
	b.player.panel[3] = 99
	b.enemy.panel[0] = 100000
	b.enemy.panel[2] = 42
	b.enemy.panel[4] = 42
	b.enemy.hp = 100000
	b.enemy.stamina = 100000.0
	b.enemy.max_stamina = 100000.0
	b.player.stages.accuracy = 0
	b.enemy.stages.evasion = 0
	return {"b": b, "f": b.player, "t": b.enemy}


func _physical_move() -> Dictionary:
	return {"name": "测试重击", "type": "normal", "category": "physical", "kind": "melee",
		"power": 80.0, "accuracy": 0, "always_hits": true, "interrupt": false}


func _special_move() -> Dictionary:
	return {"name": "测试波动", "type": "normal", "category": "special", "kind": "projectile",
		"power": 80.0, "accuracy": 0, "always_hits": true, "interrupt": false}


func _hit_damage(b, source, target, move: Dictionary, crit_result: Dictionary,
		target_broken := true) -> Dictionary:
	target.hp = target.panel[0]
	target.stamina = target.max_stamina
	var hit := {"source": source, "target": target, "move": move, "cast": {},
		"critical_result": crit_result}
	b._apply_hit(hit, target_broken, source.hp)
	return hit


func _find_roll_seed(sides: int, wanted: int, ordinal := 1) -> int:
	for seed_value in 20000:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		for i in ordinal:
			if rng.randi_range(1, sides) == wanted and i == ordinal - 1:
				return seed_value
	return -1


func _find_sequence_seed(sides: int, wanted: Array) -> int:
	for seed_value in 50000:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var ok := true
		for value in wanted:
			if rng.randi_range(1, sides) != int(value):
				ok = false
				break
		if ok:
			return seed_value
	return -1


func _run() -> void:
	_probability_and_ranks()
	_armor_and_bypass()
	_multipliers_and_stages()
	_stamina_consistency()
	_barriers_survival_and_items()
	_exclusions_and_anger_point()
	_multi_segment_and_rng()
	_real_multihit_critical()
	_presentation_paths()
	await create_timer(0.3).timeout
	for b in _battles:
		if is_instance_valid(b):
			b.queue_free()
	_battles.clear()
	print("critical_hit_test checks=", checks, " failures=", failures)
	quit(1 if failures > 0 else 0)


var _battles: Array = []


func _probability_and_ranks() -> void:
	var rank0 := {"official_move_id": 0}
	var rank1 := {"official_move_id": 0, "official_secondary": {"crit_rate": 1}}
	var rank2 := {"official_move_id": 0, "official_secondary": {"crit_rate": 2}}
	var rank3 := {"official_move_id": 0, "official_secondary": {"crit_rate": 3}}
	_check(Critical.move_rank(rank0) == 0 and Critical.move_rank(rank1) == 1, "explicit/missing rank")
	_check(Critical.move_rank(rank2) == 2 and Critical.move_rank(rank3) == 3, "higher explicit ranks")
	# Explicit 0 must beat the official_move_id fallback (High Crit ids remain 1 only when absent).
	var explicit_zero := {"official_move_id": 400, "official_secondary": {"crit_rate": 0}}
	var fallback_high := {"official_move_id": 400}
	_check(Critical.move_rank(explicit_zero) == 0, "explicit crit_rate 0 wins")
	_check(Critical.move_rank(fallback_high) == 1, "missing field falls back once")
	_check(Critical.total_rank(rank1, 105) == 2 and Critical.total_rank(rank3, 105) == 3, "Super Luck +1 capped")
	_check(Critical.total_rank(rank0, 105) == 1, "Super Luck rank 0 -> 1")

	var rng := RandomNumberGenerator.new()
	# 0 rank: 1/24 boundary (1 hits, 2 misses), no random on rank 3 or armor.
	var hit_seed := _find_roll_seed(24, 1)
	var miss_seed := _find_roll_seed(24, 2)
	rng.seed = hit_seed
	var res := Critical.resolve(rank0, 0, 0, rng)
	_check(res.critical and res.crit_rank == 0 and is_equal_approx(res.crit_multiplier, 1.5) and res.rolled, "rank0 roll 1/24 crit")
	rng.seed = miss_seed
	res = Critical.resolve(rank0, 0, 0, rng)
	_check(not res.critical and is_equal_approx(res.crit_multiplier, 1.0), "rank0 roll 2/24 normal")
	# Rank 1: 1/8; rank 2: 1/2.
	rng.seed = _find_roll_seed(8, 1)
	res = Critical.resolve(rank1, 0, 0, rng)
	_check(res.critical and res.crit_rank == 1, "rank1 1/8 crit")
	rng.seed = _find_roll_seed(8, 2)
	res = Critical.resolve(rank1, 0, 0, rng)
	_check(not res.critical, "rank1 2/8 normal")
	rng.seed = _find_roll_seed(2, 1)
	res = Critical.resolve(rank2, 0, 0, rng)
	_check(res.critical, "rank2 1/2 crit")
	rng.seed = _find_roll_seed(2, 2)
	res = Critical.resolve(rank2, 0, 0, rng)
	_check(not res.critical, "rank2 2/2 normal")
	# Sniper multiplier and rank3 guarantee do not consume random.
	rng.seed = _find_roll_seed(24, 1)
	var before := rng.state
	res = Critical.resolve(rank3, 97, 0, rng)
	_check(res.critical and is_equal_approx(res.crit_multiplier, 2.25) and not res.rolled, "rank3 Sniper 2.25")
	_check(rng.state == before, "rank3 consumes no RNG")
	_check(Critical.total_rank(rank3, 97) == 3, "Sniper does not change rank")
	check_armor_rule(rank3, 4)


func check_armor_rule(move: Dictionary, armor_id: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 999
	var before := rng.state
	var res := Critical.resolve(move, 0, armor_id, rng)
	_check(not res.critical and res.crit_blocked and not res.rolled and rng.state == before,
		"armor blocks without RNG %d" % armor_id)
	res = Critical.resolve(move, 0, Rules.defender(104, armor_id, false), rng)
	_check(res.critical and not res.crit_blocked and not res.rolled, "Mold Breaker bypasses armor %d" % armor_id)
	res = Critical.resolve(move, 0, Rules.defender(104, armor_id, true), rng)
	_check(not res.critical and res.crit_blocked, "Ability Shield protects armor %d" % armor_id)


func _armor_and_bypass() -> void:
	for armor_id in [4, 75]:
		var fixture := _raw_fixture(0, armor_id)
		var b = fixture.b
		_battles.append(b)
		var f = fixture.f
		var t = fixture.t
		var move := _physical_move()
		move["official_secondary"] = {"crit_rate": 3}
		# Real path with rank 3 and armor: normal damage, no block by RNG.
		var hit := {"source": f, "target": t, "move": move, "cast": {}}
		var rng_before: int = int(b.crit_rng.state)
		b._apply_hit(hit, true, f.hp)
		_check(not hit.get("critical", true) and hit.get("crit_blocked", true), "armor blocks guaranteed crit %d" % armor_id)
		_check(b.crit_rng.state == rng_before, "armor roll consumes no RNG %d" % armor_id)
		_check(t.panel[0] - t.hp == 104, "armor keeps ordinary damage %d" % armor_id)
		# Mold Breaker attacker ignores armor, but Ability Shield protects it.
		f.ability_id = 104
		hit = {"source": f, "target": t, "move": move, "cast": {}}
		t.hp = t.panel[0]
		b._apply_hit(hit, true, f.hp)
		_check(hit.get("critical", false) and t.panel[0] - t.hp == 156, "Mold Breaker critical %d" % armor_id)
		t.held_item = HeldItems.canonical_name("abilityshield")
		f.ability_id = 104
		t.hp = t.panel[0]
		hit = {"source": f, "target": t, "move": move, "cast": {}}
		b._apply_hit(hit, true, f.hp)
		_check(not hit.get("critical", true) and t.panel[0] - t.hp == 104, "Ability Shield blocks Mold Breaker %d" % armor_id)
		# Neutralizing Gas suppresses armor unless Ability Shield protects the holder.
		f.ability_id = 256
		t.ability_id = armor_id
		t.held_item = ""
		b._sync_gas()
		_check(t.ability_id == 0, "gas suppresses armor %d" % armor_id)
		hit = {"source": f, "target": t, "move": move, "cast": {}}
		t.hp = t.panel[0]
		b._apply_hit(hit, true, f.hp)
		_check(hit.get("critical", false), "gas allows critical %d" % armor_id)
		t.held_item = HeldItems.canonical_name("abilityshield")
		b._sync_gas()
		_check(t.ability_id == armor_id, "shield keeps armor under gas %d" % armor_id)
		hit = {"source": f, "target": t, "move": move, "cast": {}}
		t.hp = t.panel[0]
		b._apply_hit(hit, true, f.hp)
		_check(not hit.get("critical", true), "shield armor blocks under gas %d" % armor_id)
		b.queue_free()


func _multipliers_and_stages() -> void:
	var fixture := _raw_fixture(0, 0)
	var b = fixture.b
	_battles.append(b)
	var f = fixture.f
	var t = fixture.t
	var move := _physical_move()
	_check(_damage_of(b, f, t, move, _result(false, 1.0)) == 104, "ordinary raw 104")
	_check(_damage_of(b, f, t, move, _result(true, 1.5)) == 156, "ordinary crit 156")
	f.ability_id = 97
	_check(_damage_of(b, f, t, move, _result(true, 2.25, 97)) == 234, "Sniper crit 234")
	f.ability_id = 0
	# Negative attack and positive defense stages are ignored by crit HP calculation.
	f.stages.attack = -2
	t.stages.defense = 2
	var normal_neg := _damage_of(b, f, t, move, _result(false, 1.0))
	var crit_neg := _damage_of(b, f, t, move, _result(true, 1.5))
	_check(normal_neg < 104, "negative stages lower ordinary hit")
	_check(crit_neg == 156, "critical ignores attacker -2 and defender +2")
	# Positive attack / negative defense stages are retained for crit.
	f.stages.attack = 2
	t.stages.defense = -2
	var crit_pos := _damage_of(b, f, t, move, _result(true, 1.5))
	_check(crit_pos > 156, "critical keeps positive attack and negative defense")
	# Unaware ignores stages on both paths.
	f.stages.attack = 4
	t.stages.defense = 0
	t.ability_id = 109
	_check(_damage_of(b, f, t, move, _result(false, 1.0)) == 104, "Unaware normal ignores attacker boost")
	_check(_damage_of(b, f, t, move, _result(true, 1.5)) == 156, "Unaware critical ignores attacker boost")
	t.ability_id = 0
	f.stages.attack = 0
	# Burn is retained.
	f.major = "灼伤"
	_check(_damage_of(b, f, t, move, _result(false, 1.0)) == 52, "burn retains on normal")
	_check(_damage_of(b, f, t, move, _result(true, 1.5)) == 78, "burn retains on critical")
	f.major = ""
	# Slow Start is retained and never ignored by critical hits.
	f.ability_id = 112
	f.slow_start_applied = true
	_check(f.effective_attack("attack", false, true) == f.effective_attack("attack")
		and f.effective_attack("attack") == 49, "Slow Start applies to critical attack")
	_check(_damage_of(b, f, t, move, _result(true, 1.5)) == 78, "Slow Start critical damage")
	f.slow_start_applied = false
	f.ability_id = 0
	# Filter mitigation is retained while barriers are tested separately.
	t.ability_id = 111
	var fire := _physical_move()
	fire["type"] = "fire"
	_check(_damage_of(b, f, t, fire, _result(true, 1.5)) == 234, "Filter retains on super-effective critical")
	t.ability_id = 0
	# Foul Play reads the target's Slow Start-halved Attack.
	t.panel[1] = 99
	t.slow_start_applied = true
	var foul := _physical_move()
	foul["uses_target_attack"] = true
	var slowed_foul := _damage_of(b, f, t, foul, _result(false, 1.0))
	t.slow_start_applied = false
	var normal_foul := _damage_of(b, f, t, foul, _result(false, 1.0))
	_check(slowed_foul < normal_foul, "Foul Play reads target Slow Start Attack")


func _damage_of(b, source, target, move: Dictionary, crit_result: Dictionary,
		target_broken := true) -> int:
	target.hp = target.panel[0]
	target.stamina = target.max_stamina
	var hit := {"source": source, "target": target, "move": move, "cast": {},
		"critical_result": crit_result}
	b._apply_hit(hit, target_broken, source.hp)
	return target.panel[0] - target.hp


func _stamina_consistency() -> void:
	var fixture := _raw_fixture(0, 0)
	var b = fixture.b
	_battles.append(b)
	var f = fixture.f
	var t = fixture.t
	f.panel[1] = 200
	t.panel[2] = 100
	t.max_stamina = 100000.0
	var move := _physical_move()
	var scenarios := [
		["normal", _result(false, 1.0), 0],
		["crit", _result(true, 1.5), 0],
		["sniper", _result(true, 2.25, 97), 97],
	]
	var stamina_losses: Array[float] = []
	var hp_losses: Array[int] = []
	for entry in scenarios:
		f.ability_id = int(entry[2])
		b._screens = [{}, {}]
		b._screens[1]["反射壁"] = 600
		t.hp = t.panel[0]
		t.stamina = t.max_stamina
		var hit := {"source": f, "target": t, "move": move, "cast": {},
			"critical_result": entry[1]}
		var stamina_before: float = t.stamina
		b._apply_hit(hit, false, f.hp)
		stamina_losses.append(stamina_before - t.stamina)
		hp_losses.append(t.panel[0] - t.hp)
		_check(b._screens[1].has("反射壁"), "wall remains after %s" % entry[0])
		_check(hit.get("light_screen_mitigated", false) == false, "no screen feedback on %s" % entry[0])
	_check(is_equal_approx(stamina_losses[0], stamina_losses[1]) and is_equal_approx(stamina_losses[1], stamina_losses[2]),
		"critical does not alter stamina damage %s" % str(stamina_losses))
	_check(hp_losses[1] > hp_losses[0] and hp_losses[2] > hp_losses[1],
		"critical/sniper only raise HP damage %s" % str(hp_losses))
	# Against -2 attack / +2 defense and reflect, stamina still matches normal output.
	f.stages.attack = -2
	t.stages.defense = 2
	var staged_losses: Array[float] = []
	var staged_hp: Array[int] = []
	for entry in scenarios:
		f.ability_id = int(entry[2])
		b._screens = [{}, {}]
		b._screens[1]["反射壁"] = 600
		t.hp = t.panel[0]
		t.stamina = t.max_stamina
		var hit := {"source": f, "target": t, "move": move, "cast": {},
			"critical_result": entry[1]}
		var stamina_before: float = t.stamina
		b._apply_hit(hit, false, f.hp)
		staged_losses.append(stamina_before - t.stamina)
		staged_hp.append(t.panel[0] - t.hp)
	_check(is_equal_approx(staged_losses[0], staged_losses[1])
		and is_equal_approx(staged_losses[1], staged_losses[2]),
		"staged critical keeps stamina identical %s" % str(staged_losses))
	_check(staged_hp[1] > staged_hp[0] and staged_hp[2] > staged_hp[1],
		"staged crit HP uses ignored stages and skipped wall")
	# Frame-initial broken state skips stamina for all three and uses protection 1.0.
	f.stages.attack = 0
	t.stages.defense = 0
	var broken_hp: Array[int] = []
	for entry in scenarios:
		f.ability_id = int(entry[2])
		b._screens = [{}, {}]
		t.hp = t.panel[0]
		t.stamina = t.max_stamina
		var before: float = t.stamina
		var hit := {"source": f, "target": t, "move": move, "cast": {},
			"critical_result": entry[1]}
		b._apply_hit(hit, true, f.hp)
		_check(is_equal_approx(t.stamina, before), "broken frame stamina unchanged %s" % entry[0])
		broken_hp.append(t.panel[0] - t.hp)
	_check(broken_hp[1] > broken_hp[0] and broken_hp[2] > broken_hp[1], "broken frame crit still scales HP")


func _barriers_survival_and_items() -> void:
	# Special Light Screen and Aurora Veil are both skipped by crit without consuming the wall.
	for wall in ["光墙", "极光幕"]:
		var fixture := _raw_fixture(0, 0)
		var b = fixture.b
		_battles.append(b)
		var f = fixture.f
		var t = fixture.t
		var move := _special_move()
		b._screens[1][wall] = 600
		var normal := _damage_of(b, f, t, move, _result(false, 1.0), false)
		b._screens[1][wall] = 600
		var crit := _damage_of(b, f, t, move, _result(true, 1.5), false)
		_check(normal == 31 and crit == 93, "special wall crit bypass %s" % wall)
		_check(b._screens[1].has(wall), "special wall retained %s" % wall)
		b.queue_free()
	# Brick Break still clears barriers when the hit is critical.
	var b2fix := _raw_fixture(0, 0)
	var b2 = b2fix.b
	_battles.append(b2)
	var f2 = b2fix.f
	var t2 = b2fix.t
	var brick := _physical_move()
	brick["martial_fx"] = "brick_break"
	b2._screens[1]["反射壁"] = 600
	b2._screens[1]["光墙"] = 600
	var brick_hit := {"source": f2, "target": t2, "move": brick, "cast": {},
		"critical_result": _result(true, 1.5)}
	b2._apply_hit(brick_hit, true, f2.hp)
	_check(not b2._screens[1].has("反射壁") and not b2._screens[1].has("光墙")
		and brick_hit.get("shattered", false), "Brick Break clears walls on critical")
	b2.queue_free()
	# Substitute receives crit damage without hurting body or triggering Anger Point.
	var b3fix := _raw_fixture(0, 83)
	var b3 = b3fix.b
	_battles.append(b3)
	var f3 = b3fix.f
	var t3 = b3fix.t
	t3.substitute_hp = 500
	var sub_hit := {"source": f3, "target": t3, "move": _physical_move(), "cast": {},
		"critical_result": _result(true, 1.5)}
	b3._apply_hit(sub_hit, true, f3.hp)
	_check(t3.hp == t3.panel[0] and t3.substitute_hp == 500 - 156, "substitute takes critical damage")
	b3._apply_frame_effects()
	_check(t3.stages.attack == 0, "substitute critical does not trigger Anger Point")
	b3.queue_free()
	# Sturdy, Focus Sash and drain keep their original order with critical damage.
	var b4fix := _raw_fixture(0, 5)
	var b4 = b4fix.b
	_battles.append(b4)
	var f4 = b4fix.f
	var t4 = b4fix.t
	t4.panel[0] = 100
	t4.hp = 100
	var lethal := {"source": f4, "target": t4, "move": _physical_move(), "cast": {},
		"critical_result": _result(true, 1.5)}
	b4._apply_hit(lethal, true, f4.hp)
	_check(t4.hp == 1, "Sturdy keeps 1 HP against critical")
	t4.ability_id = 0
	t4.hp = 100
	t4.held_item = HeldItems.canonical_name("focussash")
	lethal = {"source": f4, "target": t4, "move": _physical_move(), "cast": {},
		"critical_result": _result(true, 1.5)}
	b4._apply_hit(lethal, true, f4.hp)
	_check(t4.hp == 1 and t4.held_item == "", "Focus Sash keeps 1 HP and consumes")
	t4.held_item = ""
	t4.panel[0] = 100000
	t4.hp = t4.panel[0]
	f4.hp = 100
	var drain := _physical_move()
	drain["drain_fraction"] = 0.5
	var drain_hit := {"source": f4, "target": t4, "move": drain, "cast": {},
		"critical_result": _result(true, 1.5)}
	b4._apply_hit(drain_hit, true, f4.hp)
	_check(int(drain_hit.get("drained_hp", 0)) == 78, "critical self-heal uses actual HP loss")
	b4.queue_free()
	# Resistance berry applies after critical damage.
	var b5fix := _raw_fixture(0, 0)
	var b5 = b5fix.b
	_battles.append(b5)
	var f5 = b5fix.f
	var t5 = b5fix.t
	t5.held_item = HeldItems.canonical_name("chilanberry")
	var berry_hit := {"source": f5, "target": t5, "move": _physical_move(), "cast": {},
		"critical_result": _result(true, 1.5)}
	b5._apply_hit(berry_hit, true, f5.hp)
	_check(t5.panel[0] - t5.hp == 78 and t5.held_item == "", "resistance berry halves critical damage")
	b5.queue_free()


func _exclusions_and_anger_point() -> void:
	var fixture := _raw_fixture(0, 0)
	var b = fixture.b
	_battles.append(b)
	var f = fixture.f
	var t = fixture.t
	# Fixed damage and status moves never roll critical hits.
	var fixed := _physical_move()
	fixed["name"] = "黑夜魔影"
	fixed["fixed_damage"] = true
	b.crit_rng.seed = _find_roll_seed(24, 1)
	var before: int = int(b.crit_rng.state)
	var hit := {"source": f, "target": t, "move": fixed, "cast": {}}
	b._apply_hit(hit, true, f.hp)
	_check(not hit.get("critical", true) and not hit.get("critical_eligible", true), "fixed damage cannot crit")
	_check(b.crit_rng.state == before, "fixed damage consumes no crit RNG")
	var status := _physical_move()
	status["category"] = "status"
	status["status_effect"] = "splash"
	hit = {"source": f, "target": t, "move": status, "cast": {}}
	b.crit_rng.seed = _find_roll_seed(24, 1)
	before = b.crit_rng.state
	b._apply_hit(hit, true, f.hp)
	_check(not hit.has("critical_result") and b.crit_rng.state == before, "status move cannot crit")
	# Immune, protected/dodge and accuracy miss paths consume no crit RNG.
	var electric := _physical_move()
	electric["type"] = "electric"
	t.changed_type = "ground"
	hit = {"source": f, "target": t, "move": electric, "cast": {}}
	b.crit_rng.seed = _find_roll_seed(24, 1)
	before = b.crit_rng.state
	_check(not b._apply_hit(hit, true, f.hp) and b.crit_rng.state == before, "immune hit cannot crit")
	t.changed_type = ""
	var ranged := _projectile_move()
	hit = {"source": f, "target": t, "move": ranged, "cast": {}}
	b.crit_rng.seed = _find_roll_seed(24, 1)
	before = int(b.crit_rng.state)
	_check(not b._apply_hit(hit, true, f.hp, true) and b.crit_rng.state == before, "dodged hit cannot crit")
	# Weather/status damage paths never show critical feedback.
	b.feedback_texts.clear()
	b._apply_weather_pulse("sand")
	Status.pulse(b, t, t, "灼伤")
	_check(not b.feedback_texts.any(func(item: Dictionary) -> bool: return item.text == "击中要害"),
		"weather/status damage has no critical feedback")
	# Real hit -> critical feedback and frame-end Anger Point set to +6, once.
	b.enemy.ability_id = 83
	b.enemy.hp = b.enemy.panel[0]
	b.enemy.stages.attack = 1
	b.feedback_texts.clear()
	b.damage_numbers.clear()
	b._pending_stages.clear()
	var move := _physical_move()
	b.crit_rng.seed = _find_roll_seed(24, 1)
	var real_hit := {"source": f, "target": t, "move": move, "cast": {}}
	b._apply_hit(real_hit, true, f.hp)
	_check(real_hit.get("critical", false) and not real_hit.get("cast", {}).has("critical"),
		"real hit owns critical result without cast mutation")
	_check(b.feedback_texts.any(func(item: Dictionary) -> bool: return item.text == "击中要害"),
		"critical feedback shown")
	_check(not b.damage_numbers.is_empty() and bool(b.damage_numbers.back().get("critical", false)),
		"critical damage number marked")
	_check(t.stages.attack == 1, "Anger Point waits for frame end")
	b._apply_frame_effects()
	_check(t.stages.attack == 6, "Anger Point sets +6")
	# A normal (non-critical) hit leaves Anger Point unset.
	t.stages.attack = 0
	b._pending_stages.clear()
	b.feedback_texts.clear()
	b.crit_rng.seed = _find_roll_seed(24, 2)
	var plain_hit := {"source": f, "target": t, "move": move, "cast": {}}
	b._apply_hit(plain_hit, true, f.hp)
	_check(not plain_hit.get("critical", true), "non-critical hit result")
	b._apply_frame_effects()
	_check(t.stages.attack == 0 and not b.feedback_texts.any(func(item: Dictionary) -> bool: return item.text == "击中要害"),
		"non-critical hit leaves Anger Point unset")
	# Real hit with Battle Armor does not show critical feedback nor trigger Anger Point.
	t.ability_id = 4
	t.stages.attack = 0
	b.crit_rng.seed = _find_roll_seed(24, 1)
	b.feedback_texts.clear()
	var blocked_hit := {"source": f, "target": t, "move": move, "cast": {},
		"official_secondary": {"crit_rate": 3}}
	b._apply_hit(blocked_hit, true, f.hp)
	_check(not blocked_hit.get("critical", true) and blocked_hit.get("crit_blocked", false), "armor real hit blocked")
	_check(not b.feedback_texts.any(func(item: Dictionary) -> bool: return item.text == "击中要害"),
		"armor blocked hit has no critical feedback")
	b.queue_free()


func _projectile_move() -> Dictionary:
	return {"name": "测试弹", "type": "normal", "category": "physical", "kind": "projectile",
		"power": 80.0, "accuracy": 0, "always_hits": true, "speed": 2500.0, "width": 25.0,
		"aerial": true, "interrupt": false}


func _multi_segment_and_rng() -> void:
	var fixture := _raw_fixture(0, 83)
	var b = fixture.b
	_battles.append(b)
	var f = fixture.f
	var t = fixture.t
	var move := _physical_move()
	# Sequence normal, critical, normal on three independent segments sharing one cast.
	var wanted := [2, 1, 2]
	var seq_seed := _find_sequence_seed(24, wanted)
	_check(seq_seed >= 0, "found three-segment seed")
	b.crit_rng.seed = seq_seed
	var cast := {}
	var results: Array[bool] = []
	var damages: Array[int] = []
	b._pending_stages.clear()
	for i in 3:
		t.hp = t.panel[0]
		var hit := {"source": f, "target": t, "move": move, "cast": cast}
		b._apply_hit(hit, true, f.hp)
		results.append(bool(hit.get("critical", false)))
		damages.append(t.panel[0] - t.hp)
	_check(results == [false, true, false], "per-segment critical results %s" % str(results))
	_check(damages[1] == 156 and damages[0] == 104 and damages[2] == 104,
		"same-frame segments keep independent damage %s" % str(damages))
	var anger_events: Array = b._pending_stages.filter(func(e: Dictionary) -> bool: return e.get("cause", "") == "anger_point")
	_check(anger_events.size() == 1, "Anger Point deduplicated in frame queue")
	_check(t.stages.attack == 0, "same-frame other hits read frame-initial stages")
	b._apply_frame_effects()
	_check(t.stages.attack == 6, "Anger Point applies set-to-+6 at frame end")
	# Same hit re-entry reads cached critical result and does not reroll.
	t.ability_id = 0
	t.hp = t.panel[0]
	var cached := {"source": f, "target": t, "move": move, "cast": {}}
	b.crit_rng.seed = _find_roll_seed(24, 1)
	b._apply_hit(cached, true, f.hp)
	b.crit_rng.seed = _find_roll_seed(24, 2)
	var state_before: int = int(b.crit_rng.state)
	var cached_again := Critical.hit_result(cached, move, f.ability_id, 0, b.crit_rng)
	_check(cached_again.critical and b.crit_rng.state == state_before, "re-entry reads cached result")
	# Crit RNG is isolated from accuracy and condition random streams.
	var b2fix := _raw_fixture(0, 0)
	var b2 = b2fix.b
	_battles.append(b2)
	var f2 = b2fix.f
	var t2 = b2fix.t
	b2.hit_rng.seed = 777
	b2.condition_rng.seed = 888
	b2.crit_rng.seed = _find_roll_seed(24, 1)
	var hit_state: int = int(b2.hit_rng.state)
	var cond_state: int = int(b2.condition_rng.state)
	var crit_state: int = int(b2.crit_rng.state)
	var isolated_hit := {"source": f2, "target": t2, "move": _physical_move(), "cast": {}}
	b2._apply_hit(isolated_hit, true, f2.hp)
	_check(b2.hit_rng.state == hit_state and b2.condition_rng.state == cond_state,
		"crit roll leaves hit/condition RNG untouched")
	_check(b2.crit_rng.state != crit_state, "crit roll advances crit RNG once")
	b2.queue_free()


func _real_multihit_critical() -> void:
	var b = _battle([252], [252])
	_battles.append(b)
	var f = b.player
	var t = b.enemy
	f.ability_id = 0
	t.ability_id = 83
	t.panel[0] = 50000
	t.hp = 50000
	t.max_stamina = 50000.0
	t.stamina = 50000.0
	var moves: Array[Dictionary] = [Roster.get_move("double_kick").duplicate(true)]
	f.moves = moves
	f.reset_pp()
	f.position = Vector2(600, 550)
	t.position = Vector2(700, 550)
	b.hit_rng.seed = 0
	var seed_value := _find_sequence_seed(24, [2, 1])
	_check(seed_value >= 0, "real multi-hit critical sequence seed")
	b.crit_rng.seed = seed_value
	var hp_before: int = t.hp
	var last_hp: int = t.hp
	var damages: Array[int] = []
	b.advance(Vector2.ZERO, false, [0])
	for i in 160:
		b.advance(Vector2.ZERO, false, [])
		if t.hp < last_hp:
			damages.append(last_hp - t.hp)
			last_hp = t.hp
		if damages.size() >= 2:
			break
	_check(damages.size() == 2, "real double-kick lands two segments")
	_check(damages.size() == 2 and damages[1] > damages[0],
		"real multi-hit rolls critical independently per segment %s" % str(damages))
	_check(t.hp < hp_before and t.stages.attack == 6 and hp_before - t.hp == damages[0] + damages[1] if damages.size() == 2 else false,
		"real multi-hit critical triggers one Anger Point")


func _presentation_paths() -> void:
	# Accuracy miss leaves no critical and no crit roll; a real projectile critical marks its event.
	var fixture := _raw_fixture(0, 0)
	var b = fixture.b
	_battles.append(b)
	var f = fixture.f
	var t = fixture.t
	var miss_move := _physical_move()
	miss_move["accuracy"] = 1.0
	miss_move["always_hits"] = false
	f.stages.accuracy = 0
	t.stages.evasion = 0
	b.hit_rng.seed = 0
	# Find a hit_rng seed that fails a 1% roll.
	for seed_value in 100:
		b.hit_rng.seed = seed_value
		var probe := RandomNumberGenerator.new()
		probe.seed = seed_value
		if probe.randi_range(1, 100) > 1:
			break
	b.crit_rng.seed = _find_roll_seed(24, 1)
	var before: int = int(b.crit_rng.state)
	var hit := {"source": f, "target": t, "move": miss_move, "cast": {}}
	_check(not b._apply_hit(hit, true, f.hp), "accuracy miss consumes contact")
	_check(b.crit_rng.state == before and not hit.has("critical_result"), "accuracy miss leaves crit untouched")
	b.queue_free()

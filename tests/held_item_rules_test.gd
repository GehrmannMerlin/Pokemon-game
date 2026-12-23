extends SceneTree
## Isolated fixtures for held-item rule outcomes. Expected values below follow
## docs/自由对战携带物二期实施任务书.md, not the implementation under test.

const HeldItems = preload("res://scripts/playtest/held_items.gd")
const Rules = preload("res://scripts/playtest/held_item_rules.gd")
const Status = preload("res://scripts/playtest/battle_status.gd")
const Roster = preload("res://scripts/playtest/roster.gd")

var errors: Array[String] = []


class FixtureFighter extends RefCounted:
	var held_item := ""
	var ability_id := 0
	var hp := 100
	var panel: Array[int] = [100, 50, 50, 50, 50, 50]
	var major := ""
	var effects: Dictionary = {}
	var pulses: Dictionary = {}
	var stages: Dictionary = {
		"attack": 0, "defense": 0, "special_attack": 0, "special_defense": 0,
		"speed": 0, "accuracy": 0, "evasion": 0,
	}
	var toxic := 1
	var major_age := 0
	var control_guard := 0
	var flinch_guard := 0
	var bind_slow := 0
	var species: Dictionary = {"id": 1, "name": "妙蛙种子", "form": 0}
	var battle_types: Array[String] = []


class FixtureBattle extends RefCounted:
	var fighters: Array = []
	var status_lines: Array = [[], []]
	var frame_number := 0
	var speed_updates := 0
	var condition_rng := RandomNumberGenerator.new()
	var held_item_event_log: Array[Dictionary] = []
	var consumed_items: Array[String] = []
	var feedback: Array[String] = []
	var damage_feedback: Array[String] = []

	func _update_effective_speed(_fighter) -> void:
		speed_updates += 1

	func _show_feedback(_fighter, message: String, _color: Color) -> void:
		feedback.append(message)

	func _after_held_item_consumed(_fighter, item: Dictionary) -> void:
		consumed_items.append(String(item.get("id", "")))

	func _show_damage(_fighter, message: String, _color: Color) -> void:
		damage_feedback.append(message)

	func _absent(_side: int) -> bool:
		return false


func _initialize() -> void:
	_run.call_deferred()


func _check(value: bool, label: String) -> void:
	if not value:
		errors.append(label)
		printerr("FAIL: ", label)


func _run() -> void:
	_check_status_cures()
	_check_resist_berries()
	_check_stage_events()
	_check_stage_batches()
	_check_event_items()
	_check_powder_and_species()
	_check_status_berry_integration()
	_check_seed_drain_item()
	_check_status_reset_api()
	if errors.is_empty():
		print("Held item rules tests passed.")
	else:
		printerr("Held item rules tests: %d failures" % errors.size())
	quit(0 if errors.is_empty() else 1)


func _check_status_cures() -> void:
	var f := FixtureFighter.new()
	f.held_item = "cheriberry"
	_check(Rules.status_cures(f, "麻痹") == ["麻痹"], "Cheri Berry cures paralysis")
	_check(Rules.status_cures(f, "睡眠").is_empty(), "Cheri Berry leaves sleep")
	f.held_item = "pechaberry"
	_check(Rules.status_cures(f, "剧毒") == ["剧毒"], "Pecha Berry cures toxic poison")
	_check(Rules.status_cures(f, "中毒") == ["中毒"], "Pecha Berry cures poison")
	_check(Rules.status_cures(f, "麻痹").is_empty(), "Pecha Berry leaves paralysis")
	f.held_item = "lumberry"
	_check(Rules.status_cures(f, "剧毒", true) == ["剧毒", "混乱"], "Lum Berry clears major status and confusion together")
	f.held_item = "rawstberry"
	_check(Rules.status_cures(f, "灼伤") == ["灼伤"], "Rawst Berry cures burn")


func _check_resist_berries() -> void:
	var f := FixtureFighter.new()
	f.held_item = "occaberry"
	var hit := _hit_event(f, "fire", "special", 2.0)
	var result := Rules.resistance_result(hit)
	_check(bool(result.eligible) and is_equal_approx(float(result.multiplier), 0.5), "Occa Berry halves super-effective Fire damage")
	hit["type"] = "ice"
	_check(not bool(Rules.resistance_result(hit).eligible), "Occa Berry does not match Ice")
	hit = _hit_event(f, "fire", "special", 4.0)
	hit["substitute_hit"] = true
	_check(not bool(Rules.resistance_result(hit).eligible), "substitute damage does not consume resistance berry")
	hit = _hit_event(f, "fire", "special", 4.0)
	hit["is_real_hit"] = false
	_check(not bool(Rules.resistance_result(hit).eligible), "miss does not consume resistance berry")
	hit = _hit_event(f, "fire", "special", 4.0)
	hit["cause"] = "reflection"
	_check(not bool(Rules.resistance_result(hit).eligible), "reflected damage does not consume resistance berry")
	f.held_item = "chilanberry"
	var neutral_normal := _hit_event(f, "normal", "physical", 1.0)
	var lamp := Rules.resistance_result(neutral_normal)
	_check(bool(lamp.eligible) and is_equal_approx(float(lamp.multiplier), 0.5), "Chilan Berry halves Normal damage without a weakness")
	neutral_normal["type"] = "water"
	_check(not bool(Rules.resistance_result(neutral_normal).eligible), "Chilan Berry only matches Normal")


func _check_stage_events() -> void:
	var f := FixtureFighter.new()
	f.held_item = "keeberry"
	var hit := _hit_event(f, "normal", "physical", 1.0)
	var result := Rules.hit_stage_result(hit)
	_check(bool(result.eligible) and result.changes == [{"stat": "defense", "amount": 1}], "Kee Berry raises Defense after physical damage")
	hit["category"] = "special"
	_check(not bool(Rules.hit_stage_result(hit).eligible), "Kee Berry does not trigger on special damage")
	f.held_item = "marangaberry"
	hit = _hit_event(f, "normal", "special", 1.0)
	result = Rules.hit_stage_result(hit)
	_check(bool(result.consume) and result.changes == [{"stat": "special_defense", "amount": 1}], "Maranga Berry raises Special Defense after special damage")
	f.held_item = "absorbbulb"
	hit = _hit_event(f, "water", "special", 1.0)
	result = Rules.hit_stage_result(hit)
	_check(bool(result.consume) and result.changes == [{"stat": "special_attack", "amount": 1}], "Absorb Bulb matches Water damage")
	hit["type"] = "fire"
	_check(not bool(Rules.hit_stage_result(hit).eligible), "Absorb Bulb ignores non-Water damage")
	f.held_item = "liechiberry"
	result = Rules.low_hp_stage_result(f, 25, 100)
	_check(bool(result.consume) and result.changes == [{"stat": "attack", "amount": 1}], "Liechi Berry activates at one-quarter HP")
	_check(not bool(Rules.low_hp_stage_result(f, 26, 100).eligible), "Liechi Berry waits above one-quarter HP")
	f.held_item = "weaknesspolicy"
	hit = _hit_event(f, "ground", "physical", 4.0)
	hit["stages"] = {"attack": 6, "special_attack": 5}
	result = Rules.hit_stage_result(hit)
	_check(bool(result.consume) and result.changes == [{"stat": "special_attack", "amount": 1}], "Weakness Policy only consumes when a stat can rise")
	hit["substitute_hit"] = true
	_check(not bool(Rules.hit_stage_result(hit).eligible), "Weakness Policy ignores substitute damage")
	hit["substitute_hit"] = false
	hit["hp_after"] = 0
	_check(not bool(Rules.hit_stage_result(hit).eligible), "fainting hit does not trigger hit-stage item")


func _check_stage_batches() -> void:
	var holder := FixtureFighter.new()
	var source := FixtureFighter.new()
	holder.held_item = "clearamulet"
	var changes: Array[Dictionary] = [
		{"stat": "attack", "amount": -1},
		{"stat": "defense", "amount": 1},
	]
	var amulet := Rules.stage_batch_result({"holder": holder, "source": source, "cause": "opponent_move", "changes": changes})
	_check(amulet.changes == [{"stat": "defense", "amount": 1}] and amulet.blocked_changes == [{"stat": "attack", "amount": -1}], "Clear Amulet blocks opponent drops and preserves positive changes")
	var own := Rules.stage_batch_result({"holder": holder, "source": holder, "cause": "own_move_cost", "changes": [{"stat": "attack", "amount": -1}]})
	_check(own.changes.size() == 1, "Clear Amulet preserves self-caused drops")
	holder.held_item = "whiteherb"
	var herb := Rules.stage_batch_result({
		"holder": holder,
		"source": source,
		"changes": changes,
		"stages_before": {"attack": 0, "defense": 0, "accuracy": -1},
		"stages_after": {"attack": -1, "defense": 1, "accuracy": -2},
	})
	_check(bool(herb.consume) and herb.restore == {"attack": 1, "accuracy": 2}, "White Herb resets every negative stage after the batch")
	var no_herb := Rules.stage_batch_result({"holder": holder, "stages_after": {"attack": 2, "defense": 0}})
	_check(not bool(no_herb.consume) and no_herb.restore.is_empty(), "White Herb preserves positive and neutral stages")


func _check_event_items() -> void:
	var f := FixtureFighter.new()
	f.held_item = "adrenalineorb"
	var orb := Rules.intimidate_result(f, {"intimidate_triggered": true, "intimidate_blocked": false, "speed_stage": 0})
	_check(bool(orb.consume) and orb.changes == [{"stat": "speed", "amount": 1}], "Adrenaline Orb raises Speed after an unblocked Intimidate event")
	_check(not bool(Rules.intimidate_result(f, {"intimidate_triggered": false, "speed_stage": 0}).eligible), "generic Attack drop is not Intimidate")
	_check(not bool(Rules.intimidate_result(f, {"intimidate_triggered": true, "intimidate_blocked": true, "speed_stage": 0}).eligible), "blocked Intimidate does not trigger Adrenaline Orb")
	_check(not bool(Rules.intimidate_result(f, {"intimidate_triggered": true, "speed_stage": 6}).consume), "max Speed does not consume Adrenaline Orb")
	f.ability_id = 155
	var rattled := Rules.intimidate_result(f, {"intimidate_triggered": true, "intimidate_blocked": false, "attack_stage": -6, "speed_stage": 0})
	_check(bool(rattled.consume), "Adrenaline Orb remains eligible with Rattled and Attack at its lower limit")
	f.ability_id = 0
	f.held_item = "throatspray"
	var sound := Rules.sound_move_result({"holder": f, "move": {"name": "巨声", "sound": true}, "success": true, "stages": {"special_attack": 0}})
	_check(bool(sound.consume) and sound.changes == [{"stat": "special_attack", "amount": 1}], "Throat Spray triggers after a successful sound move")
	_check(not bool(Rules.sound_move_result({"holder": f, "move": {"name": "巨声", "sound": true}, "success": false}).eligible), "interrupted sound move does not trigger Throat Spray")
	_check(bool(Rules.sound_move_result({"holder": f, "move": {"name": "高音"}, "success": true}).eligible), "sound move registry supports legacy move labels")
	_check(not bool(Rules.sound_move_result({"holder": f, "move": {"name": "毒针"}, "success": true}).eligible), "ordinary move without a sound tag does not trigger Throat Spray")
	f.held_item = "blunderpolicy"
	_check(bool(Rules.blunder_result({"holder": f, "accuracy_roll_failed": true}).consume), "Blunder Policy triggers on probability accuracy roll failure")
	_check(not bool(Rules.blunder_result({"holder": f, "accuracy_roll_failed": false, "cause": "dodge"}).eligible), "dodge is not probability accuracy failure")
	_check(not bool(Rules.blunder_result({"holder": f, "accuracy_roll_failed": true, "stages": {"speed": 6}}).consume), "Blunder Policy does not consume at maximum Speed")


func _check_powder_and_species() -> void:
	var f := FixtureFighter.new()
	f.held_item = "safetygoggles"
	_check(Rules.powder_blocked(f, {"name": "睡眠粉"}), "Safety Goggles block a powder move")
	_check(Rules.powder_blocked(f, {"name": "招式数据粉末技", "powder": true}), "Safety Goggles honor powder data tag")
	_check(not Rules.powder_blocked(f, {"name": "毒针", "type": "poison"}), "Safety Goggles do not block ordinary Poison moves")
	_check(Rules.powder_protected(f), "Safety Goggles expose weather and spore protection")
	f.ability_id = 103
	_check(not Rules.powder_protected(f), "Klutz disables Safety Goggles")
	f.ability_id = 0
	var eviolite := HeldItems.entry("eviolite")
	f.species = Roster.get_species(252)
	_check(bool(Rules.species_eligible(f, eviolite).eligible), "Eviolite applies to an evolvable roster species")
	f.species = Roster.get_species(254)
	_check(not bool(Rules.species_eligible(f, eviolite).eligible), "Eviolite does not apply to a fully evolved roster species")
	var pika := HeldItems.entry("lightball")
	f.species = Roster.get_species(25)
	_check(bool(Rules.species_eligible(f, pika).eligible), "Light Ball applies to its listed species")
	f.species = Roster.get_species(26)
	_check(not bool(Rules.species_eligible(f, pika).eligible), "Light Ball rejects an unlisted species")
	f.species = {"id": 487, "name": "骑拉帝纳", "form": 1, "form_name": "origin"}
	var form_limited := {"params": {"forms": [1]}}
	_check(bool(Rules.species_eligible(f, form_limited).eligible), "form-only restriction matches the current form")
	form_limited.params.forms = [0]
	_check(not bool(Rules.species_eligible(f, form_limited).eligible), "form-only restriction rejects a different form")


func _check_status_reset_api() -> void:
	var f := FixtureFighter.new()
	f.species = {"id": 1, "name": "妙蛙种子", "form": 0}
	f.major = "剧毒"
	f.major_age = 360
	f.effects = {"剧毒": 240, "混乱": 180}
	f.pulses = {"剧毒": 600}
	f.toxic = 7
	var b := FixtureBattle.new()
	b.fighters = [f]
	var cleared := Status.clear_many(b, f, ["剧毒", "混乱", "剧毒"])
	_check(cleared == ["剧毒", "混乱"], "clear_many is idempotent for duplicate condition keys")
	_check(f.major.is_empty() and f.major_age == 0 and f.toxic == 1 and f.effects.is_empty() and f.pulses.is_empty(), "cure clears condition timer, toxic count, and stored status")
	_check(b.speed_updates > 0, "cure refreshes derived speed")
	Status.clear_many(b, f, ["剧毒", "混乱"])
	_check(f.toxic == 1, "clearing an already absent condition is safe")


func _check_status_berry_integration() -> void:
	var holder := FixtureFighter.new()
	holder.held_item = "rawstberry"
	var source := FixtureFighter.new()
	var b := FixtureBattle.new()
	b.fighters = [holder, source]
	_check(Status.apply(b, holder, "灼伤", source), "successful burn application reaches the status berry path")
	_check(holder.major.is_empty() and not holder.effects.has("灼伤"), "Rawst Berry clears the newly applied burn")
	_check(holder.held_item.is_empty() and b.consumed_items == ["rawstberry"], "status cure consumes through the battle callback")
	_check(b.held_item_event_log.size() == 1 and b.held_item_event_log[0].cause == "status_applied", "status berry consumption records the originating event")


func _check_seed_drain_item() -> void:
	var target := FixtureFighter.new()
	var source := FixtureFighter.new()
	source.held_item = "bigroot"
	source.hp = 30
	var b := FixtureBattle.new()
	b.fighters = [target, source]
	Status.pulse(b, target, source, "寄生种子")
	_check(target.hp == 88 and source.hp == 45, "Big Root boosts actual Leech Seed recovery by 30 percent")
	_check(b.feedback.has("寄生种子 +15"), "Leech Seed reports capped actual Big Root recovery")
	target.ability_id = 64
	target.hp = 100
	source.hp = 30
	Status.pulse(b, target, source, "寄生种子")
	_check(source.hp == 18, "Liquid Ooze damage is not increased as recovery")
	target.ability_id = 0
	target.hp = 100
	source.hp = 30
	source.effects["回复封锁"] = 100
	Status.pulse(b, target, source, "寄生种子")
	_check(source.hp == 30, "Heal Block prevents Leech Seed recovery")


func _hit_event(holder: FixtureFighter, move_type: String, category: String, effectiveness: float) -> Dictionary:
	return {
		"holder": holder,
		"source": FixtureFighter.new(),
		"cast_id": 11,
		"hit_id": 3,
		"move": {"name": "规则测试招式", "type": move_type, "category": category},
		"type": move_type,
		"category": category,
		"effectiveness": effectiveness,
		"substitute_hit": false,
		"hp_before": 100,
		"hp_loss": 10,
		"hp_after": 90,
		"direct": true,
		"cause": "move_damage",
		"is_real_hit": true,
		"stages": {"attack": 0, "defense": 0, "special_attack": 0, "special_defense": 0, "speed": 0},
	}

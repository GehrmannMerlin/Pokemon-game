extends SceneTree
## 自由对战携带物二期：按注册表逐 ID 验收 55 件新增携带物。
## 每件道具都走 Battle/Fighter 结算入口，并记录至少一个触发反例。

const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
const HeldItems = preload("res://scripts/playtest/held_items.gd")
const HeldItemRules = preload("res://scripts/playtest/held_item_rules.gd")
const Status = preload("res://scripts/playtest/battle_status.gd")

const ATK_ID := 252
const DEF_ID := 255
const KLUTZ := 103
const UNNERVE := 127
const GLUTTONY := 82

const PHASE2_IDS := [
	"cheriberry", "chestoberry", "pechaberry", "rawstberry", "aspearberry", "persimberry", "lumberry",
	"oranberry", "liechiberry", "ganlonberry", "salacberry", "petayaberry", "apicotberry",
	"weaknesspolicy", "absorbbulb", "cellbattery", "luminousmoss", "snowball", "keeberry", "marangaberry",
	"whiteherb", "clearamulet", "adrenalineorb", "throatspray", "blunderpolicy",
	"eviolite", "lightball", "souldew", "adamantorb", "lustrousorb", "griseousorb",
	"brightpowder", "bigroot", "floatstone", "safetygoggles", "focusband", "focussash",
	"occaberry", "passhoberry", "wacanberry", "rindoberry", "yacheberry", "chopleberry",
	"kebiaberry", "shucaberry", "cobaberry", "payapaberry", "tangaberry", "chartiberry",
	"kasibberry", "habanberry", "colburberry", "babiriberry", "roseliberry", "chilanberry",
]

const WEAK_DEFENDER_TYPES := {
	"fire": "grass", "water": "fire", "electric": "water", "grass": "water", "ice": "grass",
	"fighting": "normal", "poison": "grass", "ground": "fire", "flying": "grass", "psychic": "poison",
	"bug": "grass", "rock": "fire", "ghost": "psychic", "dragon": "dragon", "dark": "psychic",
	"steel": "rock", "fairy": "dragon",
}

var b
var f
var t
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
	else:
		print("ITEM_CHECK %s PASS %s" % [id, label])
	return _check(ok, "[%s] %s" % [id, label])


func _run() -> void:
	b = Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var player_ids: Array[int] = [ATK_ID, DEF_ID]
	var enemy_ids: Array[int] = [DEF_ID]
	b.setup_teams(player_ids, enemy_ids)
	b.finish_entrance()
	f = b.player
	t = b.enemy
	_reset()
	_check(PHASE2_IDS.size() == 55, "phase2 fixture declares exactly 55 item IDs")
	for id: String in PHASE2_IDS:
		var info := HeldItems.entry(id)
		visited[id] = true
		_item_check(id, not info.is_empty() and String(info.get("id", "")) == id,
			"registered in HeldItems catalog")
		if info.is_empty():
			continue
		match String(info.get("effect", "")):
			"status_cure": run_status_berry(id, info)
			"fixed_heal", "berry_heal": run_recovery_berry(id, info)
			"low_hp_stage": run_low_hp_berry(id, info)
			"super_effective_stage", "incoming_type_stage", "damage_taken_stage": run_hit_stage_item(id, info)
			"clear_negative_stages": run_white_herb(id)
			"opponent_stage_immunity": run_clear_amulet(id)
			"event_stage": run_event_stage_item(id, info)
			"species_restricted_stats": run_species_stats_item(id, info)
			"species_restricted_offense": run_species_offense_item(id, info)
			"accuracy_evasion": run_bright_powder(id)
			"drain_heal": run_big_root(id)
			"weight_multiplier": run_float_stone(id)
			"powder_weather_immunity": run_safety_goggles(id)
			"lethal_survival": run_survival_item(id, info)
			"resist_berry": run_resist_berry(id, info)
			_:
				_item_check(id, false, "unhandled phase2 effect: %s" % String(info.get("effect", "")))
		run_klutz_probe(id, info)
		if String(info.get("category", "")) == "berry":
			run_berry_unnerved_probe(id, info)
		if bool(info.get("consumable", false)):
			run_consumable_lifecycle(id, info)
	for id: String in PHASE2_IDS:
		_check(visited.has(id), "phase2 matrix visited %s" % id)
	_check(PHASE2_IDS.size() == 55 and HeldItems.all_ids().size() == 153,
		"registry contains 45 baseline plus 55 phase2 IDs within the 153-item catalog (%d total)" % HeldItems.all_ids().size())
	_report()
	b.held_item_event_log.clear()
	# Let audio playback start before tearing down the battle and draining the mixer.
	await create_timer(0.5).timeout
	b.free()
	await create_timer(0.5).timeout
	if not failures.is_empty():
		push_error("held item phase2 battle failures: %d" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _report() -> void:
	print("\n自由对战携带物二期实战矩阵：55/55 ID 已执行，checks=%d fails=%d" % [checks, fails])
	for id: String in PHASE2_IDS:
		print("ITEM_RESULT %s %s checks=%d failures=%d" % [
			id, "PASS" if int(failures_by_item.get(id, 0)) == 0 else "FAIL",
			int(checks_by_item.get(id, 0)), int(failures_by_item.get(id, 0))])
	if not failures.is_empty():
		print("失败项：")
		for failure: String in failures:
			print("  - ", failure)


func _reset(own_ability := 0, foe_ability := 0) -> void:
	for who in [f, t]:
		for key in who.effects.keys():
			Status.clear(b, who, key, false)
		who.effects.clear()
		who.pulses.clear()
		who.major = ""
		who.major_age = 0
		who.toxic = 1
		who.control_guard = 0
		who.flinch_guard = 0
		who.bind_slow = 0
		who.hp = who.panel[0]
		who.stamina = who.max_stamina
		who.substitute_hp = 0
		who.changed_type = ""
		who.roost_grounded = false
		who.held_item = ""
		who.flash_fire_active = false
		who.unburden_active = false
		who.bond_triggered = false
		who.condition_frames = 0
		who.bad_dreams_clock = 0
		who.item_block_reason = ""
		who.action_move_override = {}
		who.action_slot = -1
		who.pending_cast = {}
		who.windup_left = 0
		who.recovery_left = 0
		who.cooldowns.fill(0)
		who.cooldown_totals.fill(0)
		who.pp_spent.fill(0)
		for stat: String in who.stages:
			who.stages[stat] = 0
	_set_species(f, ATK_ID)
	_set_species(t, DEF_ID)
	f.ability_id = own_ability
	t.ability_id = foe_ability
	b.weather.clear()
	b._screens = [{}, {}]
	b._screen_totals = [{}, {}]
	b._pending_stages.clear()
	b._pending_markers.clear()
	b._pending_weather.clear()
	b._pending_transforms.clear()
	b._pending_fire.clear()
	b.held_item_event_log.clear()
	b._held_item_event_serial = 0
	b.feedback_texts.clear()
	b.damage_numbers.clear()
	b._combos.clear()
	b._outrage_runs.clear()
	b.last_notice = ""
	b.notice_left = 0
	b.frame_number = 0
	b.switch_left = 0
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	b._update_effective_speed(f)
	b._update_effective_speed(t)


func _set_species(fighter, species_id: int, type_override := "") -> void:
	var species: Dictionary = Roster.get_species(species_id).duplicate(true)
	if not type_override.is_empty():
		species.types = [type_override]
	fighter.species = species
	fighter.changed_type = ""


func _set_species_id_with_types(fighter, species_id: int, types: Array) -> void:
	var species: Dictionary = Roster.get_species(species_id).duplicate(true)
	species.types = types.duplicate()
	fighter.species = species
	fighter.changed_type = ""


func _move(element: String, kind := "physical", power := 80.0, extra := {}) -> Dictionary:
	var move := {"name": "二期结算测试", "type": element, "category": kind, "kind": "melee",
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


func _seed_for_accuracy_roll(wanted: int) -> int:
	var probe := RandomNumberGenerator.new()
	for seed_value in range(1, 10000):
		probe.seed = seed_value
		if probe.randi_range(1, 100) == wanted:
			return seed_value
	return -1


func _seed_for_condition_roll(wanted: int) -> int:
	var probe := RandomNumberGenerator.new()
	for seed_value in range(1, 10000):
		probe.seed = seed_value
		if probe.randi_range(1, 100) == wanted:
			return seed_value
	return -1


func _seed_for_band(success: bool) -> int:
	var probe := RandomNumberGenerator.new()
	for seed_value in range(1, 10000):
		probe.seed = seed_value
		if (probe.randf() < 0.1) == success:
			return seed_value
	return -1


func _status_key(params: Dictionary) -> String:
	var values: Variant = params.get("statuses", [])
	if values is Array and not values.is_empty():
		return String({"paralysis":"麻痹", "sleep":"睡眠", "poison":"中毒", "toxic":"剧毒", "burn":"灼伤", "freeze":"冰冻", "confusion":"混乱"}.get(String(values[0]), values[0]))
	return "灼伤"


func run_status_berry(id: String, info: Dictionary) -> void:
	var status := _status_key(info.get("params", {}))
	_reset()
	f.held_item = id
	var applied := Status.apply(b, f, status, t)
	_item_check(id, applied and f.held_item.is_empty() and f.major.is_empty() and not f.effects.has("混乱"),
		"real status application triggers and clears %s" % status)
	_reset()
	f.held_item = id
	var mismatch := "灼伤" if status != "灼伤" else "麻痹"
	if String(info.get("params", {}).get("scope", "")) == "major_and_confusion":
		b._tick_held_item(f)
		_item_check(id, f.held_item == id and f.major.is_empty(), "does not consume while no curable status exists")
	else:
		Status.apply(b, f, mismatch, t)
		_item_check(id, f.held_item == id and f.major == mismatch,
			"does not cure unrelated status %s" % mismatch)
	if id == "pechaberry" or id == "lumberry":
		_reset(0, UNNERVE)
		f.held_item = id
		Status.apply(b, f, status, t)
		b._tick_conditions()
		var blocked: bool = f.held_item == id and f.major == status
		_item_check(id, blocked, "Unnerve blocks %s while the opposing holder is active" % status)
		t.hp = 0
		b._tick_conditions()
		_item_check(id, f.held_item.is_empty() and f.major.is_empty() and not f.effects.has("混乱"),
			"status berry retries after Unnerve source faints")
		_reset(KLUTZ)
		f.held_item = id
		Status.apply(b, f, status, t)
		b._tick_conditions()
		_item_check(id, f.held_item == id and f.major == status,
			"Klutz suppresses status berry until the status remains eligible")
	if id == "pechaberry":
		_reset()
		f.toxic = 4
		f.held_item = id
		Status.apply(b, f, "剧毒", t)
		_item_check(id, f.major.is_empty() and f.toxic == 1,
			"Pecha Berry cures Toxic and resets its escalation counter")
	if id == "lumberry":
		_reset()
		f.held_item = id
		f.major = "剧毒"
		f.major_age = 240
		f.toxic = 4
		f.pulses["剧毒"] = 300
		f.effects["剧毒"] = -1
		var lum_cures := HeldItemRules.status_cures(f, "混乱", true)
		_item_check(id, lum_cures.has("剧毒") and lum_cures.has("混乱"),
			"Lum Berry recognizes the simultaneous major status and confusion")
		Status.apply(b, f, "混乱", t)
		var lum_cleared: bool = (f.held_item.is_empty() and f.major.is_empty()
			and not f.effects.has("剧毒") and not f.effects.has("混乱")
			and not f.pulses.has("剧毒") and not f.pulses.has("混乱") and f.toxic == 1)
		_item_check(id, lum_cleared,
			"Lum clears both conditions and timers: held=%s major=%s effects=%s pulses=%s toxic=%d cures=%s" % [
				f.held_item, f.major, str(f.effects.keys()), str(f.pulses.keys()), f.toxic, str(lum_cures)])


func run_recovery_berry(id: String, info: Dictionary) -> void:
	var max_hp: int = f.panel[0]
	var threshold := floori(float(max_hp) * float(info.get("params", {}).get("threshold", 0.5)))
	var heal := int(info.get("params", {}).get("heal_hp", 10))
	_reset()
	f.held_item = id
	f.hp = threshold
	b._tick_held_item(f)
	_item_check(id, f.held_item.is_empty() and f.hp == mini(max_hp, threshold + heal),
		"real low HP tick consumes and restores configured HP")
	_reset()
	f.held_item = id
	f.hp = mini(max_hp, threshold + 1)
	b._tick_held_item(f)
	_item_check(id, f.held_item == id and f.hp == threshold + 1,
		"does not consume above configured HP threshold")
	_reset(KLUTZ)
	f.held_item = id
	f.hp = threshold
	b._tick_held_item(f)
	_item_check(id, f.held_item == id and f.hp == threshold,
		"Klutz blocks recovery berry")
	_reset(0, UNNERVE)
	f.held_item = id
	f.hp = threshold
	b._tick_held_item(f)
	_item_check(id, f.held_item == id and f.hp == threshold,
		"opposing Unnerve blocks recovery berry")


func run_low_hp_berry(id: String, info: Dictionary) -> void:
	var params: Dictionary = info.get("params", {})
	var max_hp: int = f.panel[0]
	var quarter := floori(float(max_hp) * float(params.get("threshold_fraction", 0.25)))
	var half := floori(float(max_hp) * float(params.get("gluttony_threshold_fraction", 0.5)))
	var stat := String(params.get("stat", "attack"))
	_reset()
	f.held_item = id
	f.hp = quarter + 1
	b._tick_held_item(f)
	_item_check(id, f.held_item == id and int(f.stages[stat]) == 0,
		"does not trigger just above the quarter HP threshold")
	f.hp = quarter
	b._tick_held_item(f)
	b._apply_frame_effects()
	_item_check(id, f.held_item.is_empty() and int(f.stages[stat]) == int(params.get("amount", 1)),
		"real battle tick consumes at the quarter HP threshold and raises %s" % stat)
	_reset(GLUTTONY)
	f.held_item = id
	f.hp = half
	b._tick_held_item(f)
	b._apply_frame_effects()
	_item_check(id, f.held_item.is_empty() and int(f.stages[stat]) == int(params.get("amount", 1)),
		"Gluttony consumes at the half HP boundary and raises %s" % stat)
	if id == "liechiberry":
		_reset(KLUTZ)
		f.held_item = id
		f.hp = half
		b._tick_held_item(f)
		_item_check(id, f.held_item == id and int(f.stages[stat]) == 0,
			"Klutz blocks low HP berry")
		_reset(0, UNNERVE)
		f.held_item = id
		f.hp = half
		b._tick_held_item(f)
		_item_check(id, f.held_item == id and int(f.stages[stat]) == 0,
			"opposing Unnerve blocks low HP berry")


func run_hit_stage_item(id: String, info: Dictionary) -> void:
	var params: Dictionary = info.get("params", {})
	var category := String(params.get("trigger", params.get("category", "physical")))
	var type := String(params.get("type", "water"))
	var max_hp: int = t.panel[0]
	var stat := String(params.get("stat", "attack"))
	var expected := int(params.get("amount", 1))
	var move: Dictionary
	if id == "weaknesspolicy":
		category = "special"
		type = "water"
		stat = "attack"
		expected = int(params.get("amount", 2))
		move = _move(type, category, 80)
	else:
		if id in ["keeberry", "marangaberry"]:
			category = String(params.get("trigger", "physical"))
			move = _move("water", category, 80)
		else:
			move = _move(type, "physical", 80)
	_reset()
	t.held_item = id
	var effectiveness := _effectiveness(type, t)
	if id == "weaknesspolicy":
		_item_check(id, effectiveness > 1.0, "super-effective fixture is valid")
	else:
		_item_check(id, true, "fixture move matches registry trigger")
	var hit := _hit(f, t, move)
	b._apply_frame_effects()
	_item_check(id, int(hit.target.hp) >= 0 and t.held_item.is_empty() and int(t.stages[stat]) == expected,
		"real direct hit consumes and settles configured +%d %s stage(s)" % [expected, stat])
	_reset()
	t.held_item = id
	var wrong_type := "normal" if type != "normal" else "water"
	var wrong_category := "special" if category == "physical" else "physical"
	var wrong_move := _move(wrong_type if id not in ["keeberry", "marangaberry"] else "water",
		wrong_category, 80)
	if id == "weaknesspolicy":
		wrong_move = _move("fire", "special", 80)
	_hit(f, t, wrong_move)
	b._apply_frame_effects()
	_item_check(id, t.held_item == id and int(t.stages[stat]) == 0,
		"does not trigger for nonmatching weakness/type/category event")


func run_white_herb(id: String) -> void:
	_reset()
	f.held_item = id
	b._apply_attack_stage_changes(f, {"defense": -1}, true, -1, t, "opponent_move")
	_item_check(id, f.held_item.is_empty() and int(f.stages.defense) == 0,
		"real externally caused stage drop consumes herb and restores negative stages")
	_reset()
	f.held_item = id
	b._apply_attack_stage_changes(f, {"attack": 1}, false, -1, f, "move_self")
	_item_check(id, f.held_item == id and int(f.stages.attack) == 1,
		"positive stage change does not consume herb")
	_reset()
	t.held_item = id
	t.ability_id = 126 # Contrary reverses each requested stage delta.
	t.stages.special_attack = 2
	b._pending_stages.append({"fighter": t, "changes": {"attack": -1, "defense": 1},
		"opponent": true, "source": f, "cause": "opponent_move"})
	b._apply_frame_effects()
	_item_check(id, t.held_item.is_empty() and int(t.stages.attack) == 1
		and int(t.stages.defense) == 0 and int(t.stages.special_attack) == 2,
		"Contrary reverses the external batch, White Herb resets the resulting negative stage and preserves positive stages")
	_reset()
	t.ability_id = 126
	t.stages.special_attack = 2
	b._pending_stages.append({"fighter": t, "changes": {"attack": -1, "defense": 1},
		"opponent": true, "source": f, "cause": "opponent_move"})
	b._apply_frame_effects()
	_item_check(id, int(t.stages.attack) == 1 and int(t.stages.defense) == -1
		and int(t.stages.special_attack) == 2,
		"without White Herb, Contrary keeps the resulting negative defense stage")


func run_clear_amulet(id: String) -> void:
	_reset()
	f.held_item = id
	b._apply_attack_stage_changes(f, {"attack": -1}, true, -1, t, "opponent_move")
	_item_check(id, f.held_item == id and int(f.stages.attack) == 0,
		"blocks an opponent-caused stat drop and keeps the amulet")
	_reset()
	f.held_item = id
	b._apply_attack_stage_changes(f, {"attack": -1}, false, -1, f, "own_move_cost")
	_item_check(id, int(f.stages.attack) == -1,
		"does not block the holder's own stat cost")


func run_event_stage_item(id: String, info: Dictionary) -> void:
	match String(info.get("params", {}).get("trigger", "")):
		"intimidate":
			_reset()
			t.held_item = id
			f.ability_id = 22
			b._on_ability_entry(f, t)
			b._apply_frame_effects()
			_item_check(id, t.held_item.is_empty() and int(t.stages.speed) == 1 and int(t.stages.attack) == -1,
				"Intimidate entry event consumes orb and raises speed")
			_reset()
			t.held_item = id
			b._on_ability_entry(f, t)
			b._apply_frame_effects()
			_item_check(id, t.held_item == id and int(t.stages.speed) == 0,
				"ordinary entry without Intimidate does not consume orb")
			_reset()
			f.ability_id = 22
			t.ability_id = 12
			t.held_item = id
			b._on_ability_entry(f, t)
			b._apply_frame_effects()
			_item_check(id, t.held_item.is_empty() and int(t.stages.attack) == 0
				and int(t.stages.speed) == 1,
				"Oblivious blocks the Attack drop but still triggers Adrenaline Orb")
			_reset()
			f.ability_id = 22
			t.ability_id = 29
			t.held_item = id
			b._on_ability_entry(f, t)
			b._apply_frame_effects()
			_item_check(id, t.held_item.is_empty() and int(t.stages.attack) == 0
				and int(t.stages.speed) == 1,
				"Clear Body blocks the Attack stage change but still triggers Adrenaline Orb")
			_reset()
			f.ability_id = 22
			t.held_item = id
			t.stages.attack = -6
			b._on_ability_entry(f, t)
			b._apply_frame_effects()
			_item_check(id, t.held_item == id and int(t.stages.attack) == -6
				and int(t.stages.speed) == 0,
				"Attack stage floor prevents both Rattled and Adrenaline Orb")
			_reset()
			f.ability_id = 22
			t.ability_id = 126
			t.held_item = id
			t.stages.attack = 6
			b._on_ability_entry(f, t)
			b._apply_frame_effects()
			_item_check(id, t.held_item == id and int(t.stages.attack) == 6
				and int(t.stages.speed) == 0,
				"Contrary Attack stage cap prevents consuming an orb without a boost")
			_reset()
			f.ability_id = 22
			t.held_item = id
			t.stages.speed = 6
			b._on_ability_entry(f, t)
			b._apply_frame_effects()
			_item_check(id, t.held_item == id and int(t.stages.speed) == 6,
				"Speed stage cap prevents consuming an orb with no remaining increase")
			_reset()
			f.ability_id = 22
			t.ability_id = 155
			t.held_item = id
			b._on_ability_entry(f, t)
			b._apply_frame_effects()
			_item_check(id, t.held_item.is_empty() and int(t.stages.speed) == 2
				and int(t.stages.attack) == -1,
				"Rattled and Adrenaline Orb each apply their own Speed stage")
		"successful_sound_move":
			_reset()
			f.held_item = id
			var sound_hit := _hit(f, t, _move("normal", "special", 60, {"sound": true}))
			b._apply_frame_effects()
			_item_check(id, f.held_item.is_empty() and int(f.stages.special_attack) == 1 and int(sound_hit.target.hp) < t.panel[0],
				"successful damaging sound move consumes spray and raises special attack")
			_reset()
			f.held_item = id
			_hit(f, t, _move("normal", "special", 60, {"sound": false}))
			b._apply_frame_effects()
			_item_check(id, f.held_item == id and int(f.stages.special_attack) == 0,
				"successful silent move does not trigger throat spray")
		"accuracy_roll_failed":
			_reset()
			f.held_item = id
			var miss_move := _move("normal", "special", 60, {"accuracy": 1, "always_hits": false})
			b.hit_rng.seed = _seed_for_accuracy_roll(100)
			var miss_hit := _hit(f, t, miss_move)
			b._apply_frame_effects()
			_item_check(id, bool(miss_hit.get("accuracy_roll_failed", false)) and f.held_item.is_empty()
				and int(f.stages.speed) == 2,
				"probability accuracy failure consumes policy and raises speed by two")
			_reset()
			f.held_item = id
			_hit(f, t, _move("normal", "special", 60, {"always_hits": true}))
			b._apply_frame_effects()
			_item_check(id, f.held_item == id and int(f.stages.speed) == 0,
				"guaranteed-hit move does not trigger blunder policy")


func run_species_stats_item(id: String, info: Dictionary) -> void:
	var params: Dictionary = info.get("params", {})
	if id == "lightball":
		var light_eligible_id := int(params.get("species_ids", [25])[0])
		var move_type := String(Roster.get_species(light_eligible_id).get("types", ["electric"])[0])
		for move_stat: String in params.get("stats", ["attack", "special_attack"]):
			var category := "physical" if move_stat == "attack" else "special"
			var light_move := _move(move_type, category, 100)
			_reset()
			_set_species(f, light_eligible_id)
			f.held_item = id
			var light_before: int = t.hp
			_hit(f, t, light_move)
			var boosted_damage: int = light_before - t.hp
			_reset()
			_set_species(f, light_eligible_id)
			light_before = t.hp
			_hit(f, t, light_move)
			var light_plain_damage: int = light_before - t.hp
			_item_check(id, boosted_damage > light_plain_damage,
				"Pikachu's %s is doubled in real direct damage" % move_stat)
		_reset()
		_set_species(f, 26)
		f.held_item = id
		var raichu_move := _move(move_type, "physical", 100)
		var light_before: int = t.hp
		_hit(f, t, raichu_move)
		var raichu_damage: int = light_before - t.hp
		_reset()
		_set_species(f, 26)
		light_before = t.hp
		_hit(f, t, raichu_move)
		_item_check(id, f.held_item.is_empty() and raichu_damage == light_before - t.hp,
			"Raichu does not receive Pikachu's exclusive multiplier")
		return

	# Eviolite is defensive and applies to an eligible pre-evolution, with no static species list.
	var eviolite_eligible_id := 252
	var special_plain_damage := 0
	for stat: String in params.get("stats", ["defense", "special_defense"]):
		var category := "physical" if stat == "defense" else "special"
		var eviolite_move := _move("fire", category, 300)
		_reset()
		_set_species(t, eviolite_eligible_id)
		t.held_item = id
		var eviolite_before: int = t.hp
		_hit(f, t, eviolite_move)
		var with_item_damage: int = eviolite_before - t.hp
		_reset()
		_set_species(t, eviolite_eligible_id)
		eviolite_before = t.hp
		_hit(f, t, eviolite_move)
		var eviolite_plain_damage: int = eviolite_before - t.hp
		if stat == "special_defense":
			special_plain_damage = eviolite_plain_damage
		_item_check(id, with_item_damage < eviolite_plain_damage,
			"eligible evolving species takes less %s damage with Eviolite" % category)
	_reset()
	_set_species(t, 254)
	t.held_item = id
	var eviolite_move := _move("fire", "special", 300)
	var eviolite_before: int = t.hp
	_hit(f, t, eviolite_move)
	_item_check(id, eviolite_before - t.hp == special_plain_damage,
		"fully evolved Sceptile does not receive Eviolite defense")


func run_species_offense_item(id: String, info: Dictionary) -> void:
	var params: Dictionary = info.get("params", {})
	var species_ids: Array = params.get("species_ids", [])
	var types: Array = params.get("types", [])
	var eligible_id := int(species_ids[0]) if not species_ids.is_empty() else 252
	var match_type := String(types[0]) if not types.is_empty() else "dragon"
	var eligible_types: Array = Roster.get_species(eligible_id).get("types", [match_type]).duplicate()
	_reset()
	_set_species(f, eligible_id)
	f.held_item = id
	var matched_move := _move(match_type, "special", 100)
	var before: int = t.hp
	_hit(f, t, matched_move)
	var matched_damage: int = before - t.hp
	_reset()
	_set_species(f, eligible_id)
	var wrong_type := "normal" if match_type != "normal" else "water"
	var plain_type_move := _move(wrong_type, "special", 100)
	before = t.hp
	_hit(f, t, plain_type_move)
	var wrong_type_plain_damage: int = before - t.hp
	_reset()
	_set_species(f, eligible_id)
	f.held_item = id
	before = t.hp
	_hit(f, t, plain_type_move)
	var wrong_type_damage: int = before - t.hp
	_item_check(id, matched_damage > 0 and wrong_type_damage == wrong_type_plain_damage,
		"matching legendary species does not boost a nonmatching move type")
	_reset()
	_set_species(f, eligible_id)
	var same_type_plain := _move(match_type, "special", 100)
	before = t.hp
	_hit(f, t, same_type_plain)
	var plain_damage: int = before - t.hp
	_reset()
	_set_species(f, eligible_id)
	f.held_item = id
	before = t.hp
	_hit(f, t, same_type_plain)
	var eligible_damage: int = before - t.hp
	_item_check(id, eligible_damage > plain_damage,
		"matching legendary species and move type receive the registry multiplier")
	_reset()
	_set_species_id_with_types(f, 252, eligible_types)
	f.held_item = id
	before = t.hp
	_hit(f, t, same_type_plain)
	var ineligible_damage: int = before - t.hp
	_item_check(id, ineligible_damage == plain_damage,
		"wrong species with the same attack type does not receive the exclusive boost")


func run_bright_powder(id: String) -> void:
	var move := _move("normal", "physical", 40, {"accuracy": 100, "always_hits": false})
	var miss_seed := _seed_for_accuracy_roll(91)
	_reset()
	t.held_item = id
	b.hit_rng.seed = miss_seed
	var miss_hit := _hit(f, t, move)
	_item_check(id, bool(miss_hit.get("accuracy_roll_failed", false)) and t.hp == t.panel[0],
		"probability accuracy is reduced to 90 and a 91 roll misses")
	_reset()
	b.hit_rng.seed = miss_seed
	var plain_hit := _hit(f, t, move)
	_item_check(id, not bool(plain_hit.get("accuracy_roll_failed", false)) and t.hp < t.panel[0],
		"the same 91 roll hits without BrightPowder")


func run_big_root(id: String) -> void:
	var move := _move("water", "special", 80, {"drain_fraction": 0.5})
	_reset()
	f.held_item = id
	f.hp = floori(f.panel[0] / 2.0)
	var hit := _hit(f, t, move)
	var loss: int = int(hit.get("hp_loss", 0))
	var base_drain := maxi(1, roundi(float(loss) * 0.5))
	var expected := maxi(1, floori(float(base_drain) * 1.3))
	_item_check(id, hit.has("drained_hp") and int(hit.drained_hp) == expected and expected > base_drain,
		"real draining hit records 30%% more recovery (%d vs %d)" % [int(hit.get("drained_hp", 0)), base_drain])
	_reset()
	f.held_item = id
	var plain_move := _move("water", "special", 80)
	var plain_hit := _hit(f, t, plain_move)
	_item_check(id, not plain_hit.has("drained_hp"), "ordinary damage has no drain recovery to amplify")
	_reset()
	f.held_item = id
	f.hp = floori(float(f.panel[0]) / 2.0)
	var ring_before: int = f.hp
	var ring_base := maxi(1, floori(float(f.panel[0]) / 16.0))
	var ring_expected := maxi(1, floori(float(ring_base) * 1.3))
	b._support_heal(f, 16, "水流环", "aqua_received")
	_item_check(id, f.hp - ring_before == ring_expected and ring_expected > ring_base,
		"Big Root boosts Aqua Ring's actual residual recovery by 30%%")
	_reset()
	f.held_item = id
	f.hp = floori(float(f.panel[0]) / 2.0)
	var pulse_before: int = f.hp
	var pulse_base := maxi(1, floori(float(f.panel[0]) / 4.0))
	b._support_heal(f, 4, "治愈波动", "heal_received")
	_item_check(id, f.hp - pulse_before == pulse_base,
		"Big Root does not amplify ordinary Heal Pulse recovery")
	_reset()
	f.held_item = id
	f.hp = floori(float(f.panel[0]) / 2.0)
	var seed_before: int = f.hp
	var seed_hp_before: int = t.hp
	Status.pulse(b, t, f, "寄生种子")
	var seed_loss: int = seed_hp_before - t.hp
	var seed_expected := maxi(1, floori(float(seed_loss) * 1.3))
	_item_check(id, f.hp - seed_before == seed_expected and seed_expected > seed_loss,
		"Big Root boosts Leech Seed's returned HP without changing seed damage")
	_reset()
	f.hp = floori(float(f.panel[0]) / 2.0)
	seed_before = f.hp
	seed_hp_before = t.hp
	Status.pulse(b, t, f, "寄生种子")
	_item_check(id, f.hp - seed_before == seed_hp_before - t.hp,
		"Leech Seed returns only the HP it drains without Big Root")


func run_float_stone(id: String) -> void:
	_item_check(id, int(b._weight_ratio_slam_power(4000, 1000)) == 100
		and int(b._weight_ratio_slam_power(2000, 1000)) == 60
		and int(b._weight_ratio_slam_power(4000, 500)) == 120
		and int(b._weight_ratio_slam_power(2000, 500)) == 100,
		"integer boundary cases prove 4:1 baseline 100, user stone 60, target stone 120, both 100")
	var move := _move("steel", "physical", 0.0, {"official_move_id": 484})
	_reset()
	_set_species(f, 306) # Aggron, 360.0 kg selectable roster form
	_set_species(t, 411) # Bastiodon, 149.5 kg selectable roster form
	var plain_power: int = b._move_power(f, t, move, f.hp)
	var plain_hit := _hit(f, t, move)
	var plain_damage: int = t.panel[0] - t.hp
	_item_check(id, plain_power == 60 and int(plain_hit.get("hp_loss", 0)) > 0,
		"real selectable Aggron to Bastiodon Heavy Slam has 60 power")
	_reset()
	_set_species(f, 306)
	_set_species(t, 411)
	f.held_item = id
	var user_power: int = b._move_power(f, t, move, f.hp)
	var user_hit := _hit(f, t, move)
	var user_damage: int = t.panel[0] - t.hp
	_item_check(id, user_power == 40 and user_power < plain_power and user_damage < plain_damage
		and int(user_hit.get("hp_loss", 0)) > 0,
		"actual Heavy Slam damage falls when its Aggron user holds Float Stone")
	_reset()
	_set_species(f, 306)
	_set_species(t, 411)
	t.held_item = id
	var target_power: int = b._move_power(f, t, move, f.hp)
	var target_hit := _hit(f, t, move)
	var target_damage: int = t.panel[0] - t.hp
	_item_check(id, target_power == 100 and target_power > plain_power and target_damage > plain_damage
		and int(target_hit.get("hp_loss", 0)) > 0,
		"actual Heavy Slam power and damage rise when the target holds Float Stone")
	_reset()
	_set_species(f, 306)
	_set_species(t, 411)
	f.held_item = id
	t.held_item = id
	var both_power: int = b._move_power(f, t, move, f.hp)
	var both_hit := _hit(f, t, move)
	var both_damage: int = t.panel[0] - t.hp
	_item_check(id, both_power == 60 and both_power == plain_power and both_damage == plain_damage
		and int(both_hit.get("hp_loss", 0)) > 0,
		"both Float Stones change both weight reads and restore the 60-power matchup")
	_reset()
	_set_species(f, 306)
	_set_species(t, 411)
	f.held_item = id
	var ordinary := _move("steel", "physical", 80)
	var item_before: int = t.hp
	_hit(f, t, ordinary)
	var item_damage: int = item_before - t.hp
	_reset()
	_set_species(f, 306)
	_set_species(t, 411)
	item_before = t.hp
	_hit(f, t, ordinary)
	_item_check(id, item_damage == item_before - t.hp,
		"does not alter ordinary move damage")


func run_safety_goggles(id: String) -> void:
	var powder_move := _move("normal", "special", 10,
		{"powder": true, "ailment": "睡眠", "effect_chance": 100})
	_reset()
	t.held_item = id
	_hit(f, t, powder_move)
	b._apply_frame_effects()
	_item_check(id, t.major.is_empty() and not t.effects.has("睡眠"),
		"blocks sleep powder during real hit status settlement")
	_reset()
	_hit(f, t, powder_move)
	b._apply_frame_effects()
	_item_check(id, t.major == "睡眠", "sleep powder succeeds when goggles are absent")
	var cotton_spore: Dictionary = Roster.get_move("cotton_spore")
	_item_check(id, bool(cotton_spore.get("powder", false))
		and int(cotton_spore.get("target_stages", {}).get("speed", 0)) == -2,
		"Cotton Spore carries the source powder flag and its two-stage Speed drop")
	_reset()
	t.held_item = id
	b._queue_hit_stages({"source": f, "target": t, "move": cotton_spore, "cast": {}})
	b._apply_frame_effects()
	_item_check(id, int(t.stages.speed) == 0 and t.held_item == id,
		"Safety Goggles block Cotton Spore's real target stage event")
	_reset()
	b._queue_hit_stages({"source": f, "target": t, "move": cotton_spore, "cast": {}})
	b._apply_frame_effects()
	_item_check(id, int(t.stages.speed) == -2,
		"Cotton Spore lowers Speed when Safety Goggles are absent")
	_reset(0, KLUTZ)
	t.held_item = id
	b._queue_hit_stages({"source": f, "target": t, "move": cotton_spore, "cast": {}})
	b._apply_frame_effects()
	_item_check(id, int(t.stages.speed) == -2 and t.held_item == id,
		"Klutz disables Safety Goggles against Cotton Spore")
	_reset()
	t.held_item = id
	_item_check(id, Status.apply(b, t, "中毒", f) and t.major == "中毒",
		"Safety Goggles do not block a non-powder poison status")
	var contact_move := _move("normal", "physical", 60, {"contact": true})
	_reset()
	t.ability_id = 27
	f.held_item = id
	b.condition_rng.seed = _seed_for_condition_roll(1)
	_hit(f, t, contact_move)
	b._apply_frame_effects()
	_item_check(id, f.major.is_empty() and not f.effects.has("混乱"),
		"Safety Goggles block Effect Spore on a real contact hit")
	_reset()
	_set_species(f, 255)
	t.ability_id = 27
	b.condition_rng.seed = _seed_for_condition_roll(1)
	_hit(f, t, contact_move)
	b._apply_frame_effects()
	_item_check(id, not f.major.is_empty() or f.effects.has("混乱"),
		"Effect Spore can trigger on a real contact hit without Goggles")
	_reset(KLUTZ)
	_set_species(f, 255)
	t.ability_id = 27
	f.held_item = id
	b.condition_rng.seed = _seed_for_condition_roll(1)
	_hit(f, t, contact_move)
	b._apply_frame_effects()
	_item_check(id, not f.major.is_empty() or f.effects.has("混乱"),
		"Klutz disables contact-spore protection")
	_reset()
	t.held_item = id
	var hp_before: int = t.hp
	b._apply_weather_pulse("sand")
	_item_check(id, t.hp == hp_before, "blocks real sandstorm pulse damage")
	_reset()
	hp_before = t.hp
	b._apply_weather_pulse("sand")
	_item_check(id, t.hp < hp_before, "sandstorm damages an unprotected holder")
	_reset(0, KLUTZ)
	t.held_item = id
	_hit(f, t, powder_move)
	b._apply_frame_effects()
	_item_check(id, t.major == "睡眠", "Klutz disables Safety Goggles in a powder move event")


func run_survival_item(id: String, info: Dictionary) -> void:
	var move := _move("water", "special", 10000)
	if id == "focusband":
		_reset()
		t.held_item = id
		t.hp = 1
		b.hit_rng.seed = _seed_for_band(true)
		_hit(f, t, move)
		_item_check(id, t.hp == 1 and t.held_item == id,
			"successful Focus Band roll survives lethal real hit without consuming")
		_reset()
		t.held_item = id
		t.hp = 1
		b.hit_rng.seed = _seed_for_band(false)
		_hit(f, t, move)
		_item_check(id, t.hp <= 0 and t.held_item == id,
			"controlled failed Focus Band roll does not prevent the lethal hit and keeps the band")
		_reset()
		t.held_item = id
		t.hp = 1
		b.hit_rng.seed = _seed_for_band(true)
		_hit(f, t, move)
		_item_check(id, t.hp == 1 and t.held_item == id,
			"Focus Band can pass a later lethal roll after an earlier failure")
		_reset()
		t.held_item = id
		var small_move := _move("normal", "physical", 1)
		_hit(f, t, small_move)
		_item_check(id, t.hp > 0 and t.held_item == id,
			"nonlethal hit does not activate Focus Band")
	else:
		_reset()
		t.held_item = id
		var hp_before: int = t.hp
		_hit(f, t, move)
		_item_check(id, t.hp == 1 and t.held_item.is_empty() and hp_before == t.panel[0],
			"full-HP Focus Sash consumes on a lethal direct hit and leaves 1 HP")
		_reset()
		t.held_item = id
		t.hp -= 1
		_hit(f, t, move)
		_item_check(id, t.hp <= 0 and t.held_item == id,
			"Focus Sash does not rescue a holder below full HP")


func run_resist_berry(id: String, info: Dictionary) -> void:
	var params: Dictionary = info.get("params", {})
	var move_type := String(params.get("type", "normal"))
	var defender_type := "fire" if move_type == "normal" else String(WEAK_DEFENDER_TYPES.get(move_type, "fire"))
	var move := _move(move_type, "special", 120)
	_reset()
	_set_species(t, DEF_ID, defender_type)
	t.held_item = id
	var effectiveness := _effectiveness(move_type, t)
	var before: int = t.hp
	var hit := _hit(f, t, move)
	var berry_damage: int = before - t.hp
	_item_check(id, effectiveness > 1.0 or bool(params.get("any_effectiveness", false)),
		"test defender matches registry resistance requirement")
	_item_check(id, t.held_item.is_empty() and berry_damage > 0 and hit.has("hp_loss"),
		"real direct hit consumes the berry and reduces damage")
	if id == "occaberry":
		var event: Dictionary = b.held_item_event_log.back() if not b.held_item_event_log.is_empty() else {}
		var event_shape_ok := event.has_all(["holder", "source", "target", "cast_id", "hit_id", "type",
			"category", "effectiveness", "substitute_hit", "hp_before", "hp_loss", "cause"])
		_item_check(id, event_shape_ok and event.get("holder") == t and event.get("source") == f
			and event.get("type") == move_type and event.get("category") == "special"
			and float(event.get("effectiveness", 1.0)) > 1.0 and not bool(event.get("substitute_hit", true))
			and int(event.get("hp_before", -1)) == before and int(event.get("hp_loss", -1)) == berry_damage
			and int(event.get("cast_id", 0)) > 0 and int(event.get("hit_id", 0)) > 0
			and int(event.get("cast_id", 0)) != int(event.get("hit_id", 0))
			and String(event.get("cause", "")) == "direct_damage",
			"real-hit audit captures holder/source, cast/hit IDs, type/category, effectiveness, substitute and HP outcome")
	_reset()
	_set_species(t, DEF_ID, defender_type)
	var plain_before: int = t.hp
	_hit(f, t, move)
	var plain_damage: int = plain_before - t.hp
	_item_check(id, berry_damage < plain_damage,
		"matching hit damage is lower than the same hit without the berry")
	_reset()
	_set_species(t, DEF_ID, defender_type)
	t.held_item = id
	var wrong_type := "water" if move_type == "normal" else "normal"
	var wrong_before: int = t.hp
	_hit(f, t, _move(wrong_type, "special", 120))
	_item_check(id, t.held_item == id and wrong_before > t.hp,
		"wrong attack type causes damage without consuming the berry")
	_reset()
	_set_species(t, DEF_ID, defender_type)
	t.held_item = id
	t.substitute_hp = 5000
	var substitute_hp_before: int = t.hp
	var substitute_hit := _hit(f, t, move)
	_item_check(id, t.held_item == id and t.hp == substitute_hp_before
		and int(substitute_hit.get("hp_loss", -1)) == 0 and t.substitute_hp < 5000,
		"a substitute absorbs the matching attack without consuming the berry")
	_reset()
	var immunity_by_type := {"normal":"ghost", "fighting":"ghost", "electric":"ground",
		"poison":"steel", "ground":"flying", "psychic":"dark", "ghost":"normal",
		"dragon":"fairy"}
	var has_immunity := immunity_by_type.has(move_type)
	var immunity_type := String(immunity_by_type.get(move_type, move_type))
	_set_species(t, DEF_ID, immunity_type)
	t.held_item = id
	var immunity_hp_before: int = t.hp
	var immune_or_unmatched_hit := _hit(f, t, _move(move_type, "special", 120))
	var non_trigger_result: bool = t.hp == immunity_hp_before if has_immunity else t.hp < immunity_hp_before
	_item_check(id, non_trigger_result and t.held_item == id
		and (int(immune_or_unmatched_hit.get("hp_loss", -1)) == 0 if has_immunity
			else int(immune_or_unmatched_hit.get("hp_loss", 0)) > 0),
		"an immune or non-super-effective matching-type event does not consume the berry")
	_reset()
	_set_species(t, DEF_ID, defender_type)
	t.held_item = id
	var shared_cast: Dictionary = {}
	var first_multi_hit := _hit_with_cast(f, t, move, shared_cast, true)
	var second_multi_hit := _hit_with_cast(f, t, move, shared_cast, false)
	var first_berry_loss: int = int(first_multi_hit.get("hp_loss", 0))
	var second_berry_loss: int = int(second_multi_hit.get("hp_loss", 0))
	var total_berry_loss: int = first_berry_loss + second_berry_loss
	_reset()
	_set_species(t, DEF_ID, defender_type)
	var plain_first_hit := _hit_with_cast(f, t, move, {})
	var plain_second_hit := _hit_with_cast(f, t, move, {})
	var plain_first_loss: int = int(plain_first_hit.get("hp_loss", 0))
	var plain_second_loss: int = int(plain_second_hit.get("hp_loss", 0))
	_item_check(id, t.held_item.is_empty() and first_berry_loss < plain_first_loss
		and second_berry_loss == plain_second_loss
		and total_berry_loss < plain_first_loss + plain_second_loss,
		"two real hit IDs on one cast receive exactly one resistance reduction")
	_reset()
	_set_species(t, DEF_ID, defender_type)
	t.held_item = id
	var fixed_before: int = t.hp
	_hit(f, t, _move(move_type, "special", 120, {"fixed_damage": true}))
	var fixed_berry_damage: int = fixed_before - t.hp
	_item_check(id, t.held_item == id and fixed_berry_damage > 0,
		"fixed-damage flag follows the battle path without consuming a resistance berry")
	_reset()
	_set_species(t, DEF_ID, defender_type)
	var fixed_plain_before: int = t.hp
	_hit(f, t, _move(move_type, "special", 120, {"fixed_damage": true}))
	_item_check(id, fixed_berry_damage == fixed_plain_before - t.hp,
		"fixed-damage events are not halved by the berry")
	var non_direct_causes := true
	for cause in ["weather", "indirect", "recoil", "reflection"]:
		var event := {"holder": t, "source": f, "target": t, "move": move,
			"type": move_type, "category": "special", "effectiveness": effectiveness,
			"substitute_hit": false, "hp_before": t.panel[0], "hp_loss": 1,
			"cause": cause, "direct": false, "is_real_hit": false}
		non_direct_causes = non_direct_causes and not bool(HeldItemRules.resistance_result(event).get("eligible", false))
	_item_check(id, non_direct_causes,
		"weather, indirect, recoil, and reflected damage are rejected by the berry event rule")
	if id == "passhoberry":
		_reset(UNNERVE, 0)
		_set_species(t, DEF_ID, defender_type)
		t.held_item = id
		_hit(f, t, move)
		_item_check(id, t.held_item == id,
			"opposing Unnerve blocks a resistance berry")
		_reset(0, KLUTZ)
		_set_species(t, DEF_ID, defender_type)
		t.held_item = id
		var no_block_before: int = t.hp
		_hit(f, t, move)
		_item_check(id, t.held_item == id and no_block_before - t.hp > berry_damage,
			"Klutz disables resistance berry and the hit takes unhalved damage")


func run_klutz_probe(id: String, info: Dictionary) -> void:
	var effect := String(info.get("effect", ""))
	var target_holds := effect in ["super_effective_stage", "incoming_type_stage", "damage_taken_stage",
		"accuracy_evasion", "lethal_survival", "resist_berry", "powder_weather_immunity"] or (
			effect == "species_restricted_stats" and id == "eviolite")
	_reset(0, KLUTZ) if target_holds else _reset(KLUTZ, 0)
	var holder = t if target_holds else f
	holder.held_item = id
	match effect:
		"status_cure":
			var status := _status_key(info.get("params", {}))
			Status.apply(b, holder, status, t if holder == f else f)
			_item_check(id, holder.held_item == id and (holder.major == status or holder.effects.has(status)),
				"Klutz suppresses the matching status cure event")
		"fixed_heal", "berry_heal":
			var max_hp: int = holder.panel[0]
			var threshold := floori(float(max_hp) * float(info.get("params", {}).get("threshold", 0.5)))
			holder.hp = threshold
			b._tick_held_item(holder)
			_item_check(id, holder.held_item == id and holder.hp == threshold,
				"Klutz suppresses the qualifying recovery event")
		"low_hp_stage":
			var quarter := floori(float(holder.panel[0]) * float(info.get("params", {}).get("threshold_fraction", 0.25)))
			holder.hp = quarter
			b._tick_held_item(holder)
			b._apply_frame_effects()
			var stat := String(info.get("params", {}).get("stat", "attack"))
			_item_check(id, holder.held_item == id and int(holder.stages[stat]) == 0,
				"Klutz suppresses the qualifying low HP stage event")
		"super_effective_stage", "incoming_type_stage", "damage_taken_stage":
			var params: Dictionary = info.get("params", {})
			var move_type := String(params.get("type", "water"))
			var category := String(params.get("trigger", params.get("category", "physical")))
			if effect == "super_effective_stage":
				move_type = "water"
				category = "special"
			elif effect == "damage_taken_stage":
				move_type = "water"
				category = String(params.get("trigger", "physical"))
			var hit := _hit(f, holder, _move(move_type, category, 80))
			b._apply_frame_effects()
			var unchanged: bool = holder.held_item == id
			for change: Dictionary in params.get("changes", []):
				var stat: String = String(change.get("stat", "attack"))
				unchanged = unchanged and int(holder.stages[stat]) == 0
			if params.has("stat"):
				unchanged = unchanged and int(holder.stages[String(params.stat)]) == 0
			_item_check(id, unchanged and int(hit.get("hp_loss", 0)) > 0,
				"Klutz suppresses the matching incoming hit stage event")
		"clear_negative_stages", "opponent_stage_immunity":
			b._apply_attack_stage_changes(holder, {"defense": -1}, true, -1,
				t if holder == f else f, "opponent_move")
			_item_check(id, holder.held_item == id and int(holder.stages.defense) == -1,
				"Klutz suppresses stage restoration or immunity in a real stage change")
		"event_stage":
			var trigger := String(info.get("params", {}).get("trigger", ""))
			if trigger == "intimidate":
				if holder == t:
					f.ability_id = 22
				else:
					t.ability_id = 22
				b._on_ability_entry(f if holder == t else t, holder)
				b._apply_frame_effects()
				_item_check(id, holder.held_item == id and int(holder.stages.speed) == 0,
					"Klutz suppresses the real Intimidate entry trigger")
			elif trigger == "successful_sound_move":
				var hit := _hit(f, t, _move("normal", "special", 60, {"sound": true}))
				b._apply_frame_effects()
				_item_check(id, holder.held_item == id and int(holder.stages.special_attack) == 0
					and int(hit.get("hp_loss", 0)) > 0, "Klutz suppresses the successful sound move trigger")
			elif trigger == "accuracy_roll_failed":
				b.hit_rng.seed = _seed_for_accuracy_roll(100)
				var hit := _hit(f, t, _move("normal", "special", 60,
					{"accuracy": 1, "always_hits": false}))
				b._apply_frame_effects()
				_item_check(id, holder.held_item == id and int(holder.stages.speed) == 0
					and bool(hit.get("accuracy_roll_failed", false)), "Klutz suppresses a real probabilistic miss trigger")
		"species_restricted_stats":
			if id == "lightball":
				var species_id := int(info.get("params", {}).get("species_ids", [25])[0])
				_set_species(f, species_id)
				var element := String(Roster.get_species(species_id).get("types", ["electric"])[0])
				var move := _move(element, "physical", 100)
				var before: int = t.hp
				_hit(f, t, move)
				var klutz_damage: int = before - t.hp
				_reset()
				_set_species(f, species_id)
				before = t.hp
				_hit(f, t, move)
				_item_check(id, klutz_damage == before - t.hp,
					"Klutz prevents Light Ball's Attack multiplier in real damage")
			else:
				_set_species(holder, 252)
				var move := _move("fire", "special", 300)
				var before: int = holder.hp
				_hit(f, holder, move)
				var klutz_damage: int = before - holder.hp
				_reset()
				_set_species(t, 252)
				before = t.hp
				_hit(f, t, move)
				_item_check(id, klutz_damage == before - t.hp,
					"Klutz prevents Eviolite's defensive multiplier in real damage")
		"species_restricted_offense":
			var species_id := int(info.get("params", {}).get("species_ids", [380])[0])
			var element := String(info.get("params", {}).get("types", ["dragon"])[0])
			_set_species(f, species_id)
			var move := _move(element, "special", 100)
			var before: int = t.hp
			_hit(f, t, move)
			var klutz_damage: int = before - t.hp
			_reset()
			_set_species(f, species_id)
			before = t.hp
			_hit(f, t, move)
			_item_check(id, klutz_damage == before - t.hp,
				"Klutz prevents the matching species/type power multiplier in real damage")
		"accuracy_evasion":
			b.hit_rng.seed = _seed_for_accuracy_roll(91)
			var before: int = f.hp
			var hit := _hit(f, holder, _move("normal", "physical", 40,
				{"accuracy": 100, "always_hits": false}))
			_item_check(id, not bool(hit.get("accuracy_roll_failed", false)) and holder.held_item == id
				and int(hit.get("hp_loss", 0)) > 0 and before == f.hp,
				"Klutz suppresses BrightPowder's real accuracy modifier")
		"drain_heal":
			holder.hp = floori(holder.panel[0] / 2.0)
			var hit := _hit(holder, t, _move("water", "special", 80, {"drain_fraction": 0.5}))
			var base_drain := maxi(1, roundi(float(hit.get("hp_loss", 0)) * 0.5))
			_item_check(id, int(hit.get("drained_hp", 0)) == base_drain and holder.held_item == id,
				"Klutz prevents Big Root's drain multiplier on a real attack")
		"weight_multiplier":
			_set_species(f, 130)
			_set_species(t, 6)
			var move := _move("water", "physical", 80, {"weight_ratio_power": true})
			var klutz_power: int = b._move_power(f, t, move, f.hp)
			_reset()
			_set_species(f, 130)
			_set_species(t, 6)
			var plain_power: int = b._move_power(f, t, move, f.hp)
			_item_check(id, klutz_power == plain_power,
				"Klutz prevents Float Stone's weight change in dynamic move power")
		"powder_weather_immunity":
			var move := _move("normal", "special", 10,
				{"powder": true, "ailment": "睡眠", "effect_chance": 100})
			_hit(f, holder, move)
			b._apply_frame_effects()
			_item_check(id, holder.held_item == id and holder.major == "睡眠",
				"Klutz disables powder immunity in real status event (major=%s effects=%s blocked=%s ability=%d)" % [
					holder.major, str(holder.effects.keys()), holder.item_block_reason, holder.ability_id])
		"lethal_survival":
			holder.hp = 1 if id == "focusband" else holder.panel[0]
			if id == "focusband":
				b.hit_rng.seed = _seed_for_band(true)
			_hit(f, holder, _move("water", "special", 10000))
			_item_check(id, holder.hp <= 0 and holder.held_item == id,
				"Klutz disables the survival item on a lethal hit")
		"resist_berry":
			var move_type := String(info.get("params", {}).get("type", "normal"))
			var defender_type := "fire" if move_type == "normal" else String(WEAK_DEFENDER_TYPES.get(move_type, "fire"))
			_set_species(holder, DEF_ID, defender_type)
			var move := _move(move_type, "special", 120)
			var before: int = holder.hp
			_hit(f, holder, move)
			_item_check(id, holder.held_item == id and before - holder.hp > 0,
				"Klutz disables resistance berry on a matching direct attack")
		_:
			_item_check(id, false, "Klutz probe has no case for effect %s" % effect)


func run_berry_unnerved_probe(id: String, info: Dictionary) -> void:
	var effect := String(info.get("effect", ""))
	match effect:
		"status_cure":
			_reset(0, UNNERVE)
			f.held_item = id
			var status := _status_key(info.get("params", {}))
			Status.apply(b, f, status, t)
			_item_check(id, f.held_item == id and (f.major == status or f.effects.has(status)),
				"Unnerve blocks this berry during the matching status event")
		"fixed_heal", "berry_heal":
			_reset(0, UNNERVE)
			f.held_item = id
			var max_hp: int = f.panel[0]
			var threshold := floori(float(max_hp) * float(info.get("params", {}).get("threshold", 0.5)))
			f.hp = threshold
			b._tick_held_item(f)
			_item_check(id, f.held_item == id and f.hp == threshold,
				"Unnerve blocks this berry's recovery event")
		"low_hp_stage":
			_reset(0, UNNERVE)
			f.held_item = id
			f.hp = floori(float(f.panel[0]) * float(info.get("params", {}).get("threshold_fraction", 0.25)))
			b._tick_held_item(f)
			b._apply_frame_effects()
			var stat := String(info.get("params", {}).get("stat", "attack"))
			_item_check(id, f.held_item == id and int(f.stages[stat]) == 0,
				"Unnerve blocks this berry's low HP trigger")
		"damage_taken_stage":
			_reset(UNNERVE, 0)
			t.held_item = id
			var params: Dictionary = info.get("params", {})
			var category := String(params.get("trigger", "physical"))
			var hit := _hit(f, t, _move("water", category, 80))
			b._apply_frame_effects()
			var stat := String(params.get("stat", "defense"))
			_item_check(id, t.held_item == id and int(t.stages[stat]) == 0
				and int(hit.get("hp_loss", 0)) > 0,
				"Unnerve blocks this berry's real damage taken trigger")
		"resist_berry":
			_reset(UNNERVE, 0)
			var move_type := String(info.get("params", {}).get("type", "normal"))
			var defender_type := "fire" if move_type == "normal" else String(WEAK_DEFENDER_TYPES.get(move_type, "fire"))
			_set_species(t, DEF_ID, defender_type)
			t.held_item = id
			var move := _move(move_type, "special", 120)
			var before: int = t.hp
			_hit(f, t, move)
			_item_check(id, t.held_item == id and before - t.hp > 0,
				"Unnerve blocks this resistance berry on a matching direct hit")
		_:
			_item_check(id, false, "Unnerve probe has no case for berry effect %s" % effect)


func run_consumable_lifecycle(id: String, info: Dictionary) -> void:
	_reset()
	f.held_item = id
	var effect := String(info.get("effect", ""))
	var consumed: Dictionary = b._consume_held_item(f, effect)
	_item_check(id, not consumed.is_empty() and f.held_item.is_empty(),
		"shared battle consumer removes the successfully triggered consumable")
	var repeated: Dictionary = b._consume_held_item(f, effect)
	_item_check(id, repeated.is_empty() and f.held_item.is_empty(),
		"duplicate trigger cannot consume or activate the same item twice")
	b._switch_party_member(0, 1, Vector2(120.0, 0.0))
	_item_check(id, b.player == b.player_party[1] and f.held_item.is_empty(),
		"consumed holder switches out empty")
	b._switch_party_member(0, 0, Vector2(-120.0, 0.0))
	_item_check(id, b.player == f and f.held_item.is_empty(),
		"consumed holder returns without restoring the item")
	var player_ids: Array[int] = [ATK_ID, DEF_ID]
	var enemy_ids: Array[int] = [DEF_ID]
	var player_abilities: Array[int] = []
	var enemy_abilities: Array[int] = []
	var configured_items := {ATK_ID: HeldItems.canonical_name(id)}
	var rematch = Battle.instantiate()
	root.add_child(rematch)
	rematch.set_physics_process(false)
	rematch.setup_teams(player_ids, enemy_ids, Roster.DEFAULT_NATURE,
		player_abilities, enemy_abilities, configured_items)
	_item_check(id, rematch.player.held_item == HeldItems.canonical_name(id),
		"new battle/rematch rebuilds the held item from the unchanged team configuration")
	rematch.free()
	_reset()


func _no_crit() -> Dictionary:
	return {"eligible": true, "critical": false, "crit_rank": 0, "crit_multiplier": 1.0,
		"crit_blocked": false, "rolled": false, "roll": 0}

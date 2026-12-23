extends SceneTree
## 性别体系：全种族比例、持久化与旧档补全、界面字段、迷人/迷人之躯/斗争心/迟钝/红线/心灵香草的联动。

const Gender = preload("res://scripts/pokemon_gender.gd")
const Roster = preload("res://scripts/playtest/roster.gd")
const Catalog = preload("res://scripts/save/initial_catalog.gd")
const Conditions = preload("res://scripts/playtest/conditional_abilities.gd")
const Status = preload("res://scripts/playtest/battle_status.gd")
const HeldItems = preload("res://scripts/playtest/held_items.gd")
const MemberAssets = preload("res://scripts/lobby/member_assets.gd")
const Service = preload("res://scripts/save/player_save_service.gd")
const Battle = preload("res://scenes/playtest/battle.tscn")

const ROOT_DIR := "user://test_runs/gender_system/"
var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> bool:
	if not ok:
		failures.append(label)
	return ok


func _run() -> void:
	_check_data()
	_check_distribution()
	_check_roles()
	_check_save_service()
	await _check_battle()
	_remove_tree(ProjectSettings.globalize_path(ROOT_DIR))
	if failures.is_empty():
		print("Gender system test passed: species table, persistence/migration, UI fields and battle links.")
	else:
		for failure in failures:
			push_error(failure)
	quit(0 if failures.is_empty() else 1)


func _check_data() -> void:
	_check(Gender.data_revision() == "pokeapi-csv-cache-2026-12-14", "gender data revision")
	_check(String(Gender.source_info().get("dataset", "")) == "PokeAPI pokemon_species.csv",
		"gender source dataset")
	_check(Gender.rate_for(1) == 1 and Gender.rate_for(29) == 8 and Gender.rate_for(32) == 0
		and Gender.rate_for(132) == -1, "representative gender rates")
	_check(Gender.rate_for(281) == 4 and Gender.rate_for(475) == 0 and Gender.rate_for(478) == 8,
		"gender-gated evolution branch rates")
	_check(Gender.rate_for(380) == 8 and Gender.rate_for(381) == 0 and Gender.rate_for(488) == 8,
		"fixed-gender Legendary species")
	_check(Gender.rate_for(1025) != Gender.UNKNOWN_RATE and Gender.rate_for(1026) == Gender.UNKNOWN_RATE,
		"full PokeAPI species range and unknown sentinel")
	var missing := 0
	var seen := {}
	for species in Roster.all():
		var runtime := Roster.playtest_id(species)
		seen[runtime] = true
		var entry := Gender.profile(runtime)
		if not bool(entry.get("known", false)):
			missing += 1
		var rate := int(entry.get("rate", -9))
		if rate < -1 or rate > 8:
			missing += 1
	_check(seen.size() == 534 and missing == 0, "every visible species has a complete gender profile")
	_check(String(Gender.profile(132).get("fixed", "x")).is_empty()
		and bool(Gender.profile(132).get("genderless", false)), "Ditto is genderless")
	_check(String(Gender.profile(29).get("fixed", "")) == Gender.FEMALE
		and String(Gender.profile(32).get("fixed", "")) == Gender.MALE, "Nidoran fixed genders")
	_check(String(Gender.profile(1).get("fixed", "x")).is_empty()
		and not bool(Gender.profile(1).get("genderless", true)), "ratio species is not fixed")
	_check(Gender.summary_for(1) == "♂ 87.5%  ♀ 12.5%", "starter ratio text")
	_check(Gender.summary_for(29) == "仅雌性" and Gender.summary_for(32) == "仅雄性"
		and Gender.summary_for(132) == "无性别", "fixed and genderless text")
	_check(Gender.canonical("male") == Gender.MALE and Gender.canonical("F") == Gender.FEMALE
		and Gender.canonical("genderless") == Gender.GENDERLESS and Gender.canonical("") == Gender.GENDERLESS
		and Gender.canonical("bogus") == Gender.UNKNOWN, "canonical aliases")
	_check(Gender.is_valid_for(1, Gender.MALE) and Gender.is_valid_for(1, Gender.FEMALE)
		and not Gender.is_valid_for(1, Gender.GENDERLESS), "ratio accepts both binary genders")
	_check(Gender.is_valid_for(29, Gender.FEMALE) and not Gender.is_valid_for(29, Gender.MALE),
		"Nidoran-f rejects male")
	_check(Gender.is_valid_for(32, Gender.MALE) and not Gender.is_valid_for(32, Gender.FEMALE),
		"Nidoran-m rejects female")
	_check(Gender.is_valid_for(132, Gender.GENDERLESS) and not Gender.is_valid_for(132, Gender.MALE)
		and not Gender.is_valid_for(132, Gender.FEMALE), "genderless rejects binary gender")
	_check(Gender.is_valid_for(475, Gender.MALE) and not Gender.is_valid_for(475, Gender.FEMALE)
		and Gender.is_valid_for(478, Gender.FEMALE) and not Gender.is_valid_for(478, Gender.MALE),
		"gender-locked evolutions reject impossible source gender")
	_check(Catalog.gender_profile(1).get("known", false) and int(Catalog.gender_profile(1).get("rate", -1)) == 1,
		"Catalog delegates to the single gender table")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var state_before: int = rng.state
	var genderless_roll := Gender.roll(132, rng)
	_check(String(genderless_roll.get("gender", "x")) == Gender.GENDERLESS
		and String(genderless_roll.get("status", "")) == Gender.STATUS_CONFIRMED
		and rng.state == state_before, "fixed genderless roll does not consume RNG")
	var female_roll := Gender.roll(29, rng)
	_check(String(female_roll.get("gender", "")) == Gender.FEMALE and rng.state == state_before,
		"fixed female roll does not consume RNG")
	_check(Conditions.power(79, "", "", "female", "male", false) == 0.75,
		"Conditions delegates Rivalry with legacy gender aliases")
	_check(Conditions.roll_gender(1, rng) in [Gender.MALE, Gender.FEMALE],
		"Conditions delegates gender rolling")
	_check(Gender.opposites(Gender.MALE, Gender.FEMALE) and not Gender.opposites(Gender.MALE, Gender.MALE)
		and not Gender.opposites(Gender.MALE, Gender.GENDERLESS)
		and not Gender.opposites(Gender.GENDERLESS, Gender.FEMALE), "opposite-gender predicate")
	_check(is_equal_approx(Gender.rivalry_multiplier(Gender.MALE, Gender.MALE), 1.25)
		and is_equal_approx(Gender.rivalry_multiplier(Gender.MALE, Gender.FEMALE), 0.75)
		and is_equal_approx(Gender.rivalry_multiplier(Gender.MALE, Gender.GENDERLESS), 1.0)
		and is_equal_approx(Gender.rivalry_multiplier(Gender.GENDERLESS, Gender.MALE), 1.0),
		"Rivalry multiplier matrix")
	_check(Gender.evolution_condition_gender("升级时等级达到 20且雌性") == Gender.FEMALE
		and Gender.evolution_condition_gender("雄性宝可梦使用觉醒之石") == Gender.MALE
		and Gender.evolution_condition_gender("升级时等级达到 30").is_empty(), "evolution gender parser")
	_check(Gender.satisfies_evolution_condition("升级时等级达到 20且雌性", Gender.FEMALE)
		and not Gender.satisfies_evolution_condition("升级时等级达到 20且雌性", Gender.MALE)
		and Gender.satisfies_evolution_condition("升级时等级达到 30", Gender.GENDERLESS),
		"evolution gender requirement matches")


func _check_distribution() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99123
	var males := 0
	var females := 0
	var invalid := 0
	for i in 512:
		var result := Gender.roll(1, rng)
		var value := String(result.get("gender", ""))
		if String(result.get("status", "")) != Gender.STATUS_CONFIRMED:
			invalid += 1
		if value == Gender.MALE:
			males += 1
		elif value == Gender.FEMALE:
			females += 1
		else:
			invalid += 1
	_check(males > 0 and females > 0 and invalid == 0, "ratio rolling yields both binary genders")
	_check(males + females == 512 and males > females, "starter 7:1 ratio direction")


func _check_roles() -> void:
	var holders := {"迷人之躯": 0, "斗争心": 0, "迟钝": 0}
	for entry in Roster.all():
		for key in ["ability", "alternate_ability", "secondary_ability", "hidden_ability"]:
			var label := String(entry.get(key, ""))
			if holders.has(label):
				holders[label] = int(holders[label]) + 1
	_check(int(holders["迷人之躯"]) == 11 and int(holders["斗争心"]) == 10 and int(holders["迟钝"]) == 20,
		"gender-linked ability holders are present for Cute Charm, Rivalry and Oblivious")
	# Current moves with a direct gender gate: Attract, and the absent Captivate.
	_check(Roster.get_move("attract").get("name", "") == "迷人"
		and bool(Roster.get_move("attract").get("bypass_substitute", false)),
		"Attract data carries its Substitute bypass flag")
	_check(Roster.get_move("captivate").is_empty(), "Captivate is not part of the current move catalog")
	_check(Roster.get_move("misty_terrain").get("name", "") == "薄雾场地",
		"Misty Terrain is loaded without a gender gate")


func _request(ids: Array) -> Dictionary:
	var members: Array = []
	for value: Variant in ids:
		var runtime := int(value)
		var options := Catalog.ability_options(Catalog.species_for(runtime))
		var chosen: Dictionary = options[0]
		members.append({"species_id": runtime, "form_key": "0",
			"ability_id": int(chosen.id), "ability_slot": String(chosen.slot)})
	return {"character_id": "brendan", "outfit_id": "emerald", "nickname": "性别测试", "members": members}


func _check_save_service() -> void:
	_remove_tree(ProjectSettings.globalize_path(ROOT_DIR))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT_DIR))
	var service = Service.new(ROOT_DIR)
	var created: Dictionary = service.confirm_claim(_request([29, 32, 132, 282, 257, 1]), [0])
	if not _check(bool(created.get("ok", false)), "claim with gender-valid species succeeds"):
		return
	var save: Dictionary = created.save
	var trainer_id := String(save.trainer.id)
	var by_species := {}
	var uid_by_species := {}
	for uid: String in save.party.order:
		var ind: Dictionary = save.collection[uid]
		var runtime := int(ind.species_id)
		by_species[runtime] = ind
		uid_by_species[runtime] = uid
		_check(String(ind.get("gender_status", "")) == Gender.STATUS_CONFIRMED,
			"new individual is gender-confirmed: %d" % runtime)
		_check(Gender.is_valid_for(runtime, ind.get("gender", "")),
			"new individual gender matches species: %d" % runtime)
	_check(String(by_species[29].get("gender", "")) == Gender.FEMALE, "Nidoran-f generated female")
	_check(String(by_species[32].get("gender", "")) == Gender.MALE, "Nidoran-m generated male")
	_check(String(by_species[132].get("gender", "x")) == Gender.GENDERLESS, "Ditto generated genderless")
	_check(String(by_species[1].get("gender", "")) in [Gender.MALE, Gender.FEMALE],
		"ratio species generated binary")
	# Migrate a legacy pending ratio record deterministically.
	var uid := String(uid_by_species[282])
	var legacy: Dictionary = by_species[282].duplicate(true)
	legacy["gender"] = ""
	legacy["gender_status"] = "pending_review"
	var first := Service._validate_individual(uid, legacy, trainer_id)
	var second := Service._validate_individual(uid, legacy, trainer_id)
	_check(bool(first.get("ok", false)), "legacy pending ratio record validates after repair")
	if bool(first.get("ok", false)):
		var first_ind: Dictionary = first.individual
		var second_ind: Dictionary = second.get("individual", {})
		_check(String(first_ind.get("gender_status", "")) == Gender.STATUS_CONFIRMED
			and Gender.is_valid_for(282, first_ind.get("gender", "")), "legacy ratio record repaired and confirmed")
		_check(String(first_ind.get("gender", "")) == String(second_ind.get("gender", "")),
			"legacy repair is deterministic for the same UID")
		var view := MemberAssets.member_view(uid, first_ind)
		_check(view.has("gender") and String(view.get("gender", "")) == String(first_ind.get("gender", "")),
			"team view carries the repaired gender")
	# Legacy fixed and genderless records are repaired to their only valid values.
	var fixed_legacy: Dictionary = by_species[29].duplicate(true)
	fixed_legacy["gender"] = ""
	fixed_legacy["gender_status"] = "pending_review"
	var fixed_check := Service._validate_individual(String(uid_by_species[29]), fixed_legacy, trainer_id)
	_check(bool(fixed_check.get("ok", false))
		and String(fixed_check.get("individual", {}).get("gender", "")) == Gender.FEMALE,
		"legacy fixed-female record repaired")
	var no_gender_legacy: Dictionary = by_species[132].duplicate(true)
	no_gender_legacy.erase("gender")
	no_gender_legacy.erase("gender_status")
	var no_gender_check := Service._validate_individual(String(uid_by_species[132]), no_gender_legacy, trainer_id)
	_check(bool(no_gender_check.get("ok", false))
		and String(no_gender_check.get("individual", {}).get("gender", "x")) == Gender.GENDERLESS
		and String(no_gender_check.get("individual", {}).get("gender_status", "")) == Gender.STATUS_CONFIRMED,
		"older record without gender fields repaired to genderless")
	# A confirmed but impossible gender is corruption, not a silently repaired value.
	var impossible: Dictionary = by_species[29].duplicate(true)
	impossible["gender"] = Gender.MALE
	impossible["gender_status"] = Gender.STATUS_CONFIRMED
	_check(not bool(Service._validate_individual(String(uid_by_species[29]), impossible, trainer_id).get("ok", true)),
		"confirmed impossible gender is rejected")
	var bad_value: Dictionary = by_species[1].duplicate(true)
	bad_value["gender"] = "x"
	bad_value["gender_status"] = Gender.STATUS_CONFIRMED
	_check(not bool(Service._validate_individual(String(uid_by_species[1]), bad_value, trainer_id).get("ok", true)),
		"confirmed unknown gender value is rejected")
	var bad_status: Dictionary = by_species[1].duplicate(true)
	bad_status["gender_status"] = "maybe"
	_check(not bool(Service._validate_individual(String(uid_by_species[1]), bad_status, trainer_id).get("ok", true)),
		"unknown gender status is rejected")


func _reset_pair(b, s, t) -> void:
	for fighter in [s, t]:
		for key in fighter.effects.keys():
			Status.clear(b, fighter, key, false)
		fighter.major = ""
		fighter.pulses.clear()
		for stat in fighter.stages:
			fighter.stages[stat] = 0
		fighter.hp = fighter.panel[0]
		fighter.stamina = fighter.max_stamina
		fighter.substitute_hp = 0
		fighter.fail_left = 0
		fighter.control_guard = 0
		fighter.flinch_guard = 0
		fighter.last_move = ""
		fighter.ability_id = 0
		fighter.held_item = ""
	s.battle_gender = Gender.MALE
	t.battle_gender = Gender.FEMALE
	b._pending_markers.clear()
	b._pending_stages.clear()
	b._pending_fire.clear()
	b._pending_mirror_herb.clear()
	b._mental_herb_frame_clears.clear()


func _no_crit() -> Dictionary:
	return {"eligible": true, "critical": false, "crit_rank": 0, "crit_multiplier": 1.0,
		"crit_blocked": false, "rolled": false, "roll": 0}


func _hit_damage(b, s, t, move: Dictionary) -> int:
	var before: int = t.hp
	var hit := {"source": s, "target": t, "move": move, "cast": {}, "critical_result": _no_crit()}
	b._apply_hit(hit, false, s.hp)
	return before - t.hp


func _check_battle() -> void:
	var b = Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var ours: Array[int] = [252, 179, 180]
	var foes: Array[int] = [255, 258]
	b.setup_teams(ours, foes)
	b.finish_entrance()
	var s = b.player
	var t = b.enemy

	# Attract: opposite gender applies, same gender and genderless fail.
	_reset_pair(b, s, t)
	_check(Status.apply(b, t, "着迷", s), "Attract applies to the opposite gender")
	_check(t.effects.has("着迷"), "infatuation marker is present")
	Status.withdraw(b, s, t)
	_check(not t.effects.has("着迷"), "Attract ends when the infatuating side leaves")
	_reset_pair(b, s, t)
	t.battle_gender = Gender.MALE
	_check(not Status.apply(b, t, "着迷", s), "Attract fails on the same gender")
	_reset_pair(b, s, t)
	t.battle_gender = Gender.GENDERLESS
	_check(not Status.apply(b, t, "着迷", s), "Attract fails on a genderless target")
	_reset_pair(b, s, t)
	s.battle_gender = Gender.GENDERLESS
	_check(not Status.apply(b, t, "着迷", s), "Attract fails from a genderless user")
	# Oblivious blocks infatuation.
	_reset_pair(b, s, t)
	t.ability_id = 12
	_check(not Status.apply(b, t, "着迷", s), "Oblivious blocks infatuation")
	_reset_pair(b, s, t)
	# Mental Herb consumes only after infatuation actually applies and clears it.
	t.held_item = "心灵香草"
	_check(Status.apply(b, t, "着迷", s), "Mental Herb holder can first become infatuated")
	_check(not t.effects.has("着迷") and String(t.held_item).is_empty(),
		"Mental Herb clears Attract and is consumed")
	_reset_pair(b, s, t)
	t.battle_gender = Gender.MALE
	t.held_item = "心灵香草"
	_check(not Status.apply(b, t, "着迷", s) and String(t.held_item) == "心灵香草",
		"same-gender failure does not consume Mental Herb")
	# Destiny Knot reflects only valid opposite-gender infatuation.
	_reset_pair(b, s, t)
	t.held_item = "红线"
	_check(Status.apply(b, t, "着迷", s) and t.effects.has("着迷") and s.effects.has("着迷"),
		"Destiny Knot reflects infatuation to the opposite-gender source")
	_reset_pair(b, s, t)
	t.battle_gender = Gender.MALE
	t.held_item = "红线"
	_check(not Status.apply(b, t, "着迷", s) and not t.effects.has("着迷") and not s.effects.has("着迷"),
		"Destiny Knot does not reflect same-gender infatuation")
	# Attract bypasses Substitute while still respecting its gender gate.
	_reset_pair(b, s, t)
	t.substitute_hp = 50
	var attract: Dictionary = Roster.get_move("attract")
	var hits: Array[Dictionary] = []
	b.condition_rng.seed = 99
	b._release_status(s, t, attract, hits)
	_check(not hits.is_empty(), "Attract produces a status hit")
	if not hits.is_empty():
		b._apply_hit(hits.front(), false, s.hp)
	b._apply_frame_effects()
	_check(t.effects.has("着迷") and t.substitute_hp == 50,
		"Attract bypasses Substitute without damaging it")
	_reset_pair(b, s, t)
	t.substitute_hp = 50
	s.battle_gender = Gender.FEMALE
	t.battle_gender = Gender.FEMALE
	hits.clear()
	b._release_status(s, t, attract, hits)
	if not hits.is_empty():
		b._apply_hit(hits.front(), false, s.hp)
	b._apply_frame_effects()
	_check(not t.effects.has("着迷") and t.substitute_hp == 50,
		"same-gender Attract still fails behind Substitute")

	# Cute Charm: contact + opposite gender + 30% roll; same gender must not roll or queue.
	_reset_pair(b, s, t)
	t.ability_id = 56
	var contact := {"name": "拍击", "category": "physical", "type": "normal", "kind": "melee",
		"power": 40, "contact": true, "accuracy": 100}
	var queued := false
	for seed_value in range(1, 120):
		_reset_pair(b, s, t)
		t.ability_id = 56
		b.condition_rng.seed = seed_value
		Status.queue_hit(b, s, t, contact, {})
		if not b._pending_markers.is_empty():
			queued = true
			b._apply_frame_effects()
			_check(s.effects.has("着迷"), "Cute Charm infatuates an opposite-gender contact attacker")
			break
	_check(queued, "Cute Charm's 30% roll can trigger for an opposite-gender contact hit")
	_reset_pair(b, s, t)
	t.ability_id = 56
	t.battle_gender = Gender.MALE
	b.condition_rng.seed = 7
	var rng_state: int = b.condition_rng.state
	Status.queue_hit(b, s, t, contact, {})
	_check(b._pending_markers.is_empty() and b.condition_rng.state == rng_state,
		"Cute Charm ignores same-gender attackers without consuming RNG")
	_reset_pair(b, s, t)
	t.ability_id = 56
	t.battle_gender = Gender.GENDERLESS
	b.condition_rng.seed = 7
	rng_state = b.condition_rng.state
	Status.queue_hit(b, s, t, contact, {})
	_check(b._pending_markers.is_empty() and b.condition_rng.state == rng_state,
		"Cute Charm ignores a genderless holder without consuming RNG")

	# Rivalry: same ×1.25, opposite ×0.75, either genderless ×1.0.
	var strike := {"name": "测试撞击", "type": "normal", "category": "physical", "kind": "melee",
		"power": 60, "accuracy": 100, "always_hits": true}
	_reset_pair(b, s, t)
	var normal := _hit_damage(b, s, t, strike)
	_reset_pair(b, s, t)
	s.ability_id = 79
	t.battle_gender = Gender.MALE
	var same := _hit_damage(b, s, t, strike)
	_reset_pair(b, s, t)
	s.ability_id = 79
	t.battle_gender = Gender.FEMALE
	var opposite := _hit_damage(b, s, t, strike)
	_reset_pair(b, s, t)
	s.ability_id = 79
	t.battle_gender = Gender.GENDERLESS
	var neutral := _hit_damage(b, s, t, strike)
	_reset_pair(b, s, t)
	t.battle_gender = Gender.MALE
	s.ability_id = 79
	var same_flipped := _hit_damage(b, s, t, strike)
	_check(normal > 0 and same > normal and opposite < normal and neutral == normal,
		"Rivalry changes damage by gender, neutral against genderless")
	_check(same == same_flipped, "Rivalry is symmetric in gender direction")

	# Transform copies the target's battle gender and restores the user's own gender on leaving.
	_reset_pair(b, s, t)
	b._copy_form(s, t)
	_check(s.battle_gender == Gender.FEMALE, "Transform copies the target gender")
	_check(not Status.apply(b, t, "着迷", s), "copied gender is used for infatuation")
	b._restore_form(s)
	_check(s.battle_gender == Gender.MALE, "Transform restore returns the original gender")
	_check(Status.apply(b, t, "着迷", s), "restored gender is used for infatuation")
	_reset_pair(b, s, t)
	_check(Status.apply(b, s, "着迷", t), "setup infatuation before Oblivious Transform")
	t.ability_id = 12
	t.native_ability = 12
	b._copy_form(s, t)
	_check(not s.effects.has("着迷"), "gaining Oblivious through Transform clears existing infatuation")
	b._restore_form(s)
	t.native_ability = 0

	# Misty Terrain has no Attract immunity in the main series; keep that negative case explicit.
	_reset_pair(b, s, t)
	b.terrain.kind = "fairy"
	_check(Status.apply(b, t, "着迷", s), "Misty Terrain does not block infatuation")
	b.terrain.kind = ""
	b.queue_free()
	await process_frame


func _remove_tree(full_path: String) -> void:
	if not DirAccess.dir_exists_absolute(full_path):
		return
	var dir := DirAccess.open(full_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while not entry.is_empty():
		if entry != "." and entry != "..":
			var child := full_path.path_join(entry)
			if dir.current_is_dir():
				_remove_tree(child)
			else:
				DirAccess.remove_absolute(child)
		entry = dir.get_next()
	dir.list_dir_end()
	DirAccess.remove_absolute(full_path)

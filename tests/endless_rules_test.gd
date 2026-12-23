extends SceneTree
## 无尽挑战规则：全图鉴候选、去传说／幻之、整条进化链互斥、随机队伍与 NPC 立绘目录。

const Rules = preload("res://scripts/playtest/endless_rules.gd")
const Trainers = preload("res://scripts/playtest/endless_trainer_catalog.gd")
const Catalog = preload("res://scripts/save/initial_catalog.gd")
const Roster = preload("res://scripts/playtest/roster.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var eligible := Rules.eligible_ids()
	_check(eligible.size() == 499, "All 499 non-legendary/mythical visible species are eligible (%d)" % eligible.size())
	var only_two_exclusions := true
	for runtime in eligible:
		var species := Roster.get_species(runtime)
		var dex := int(species.get("id", runtime))
		if int(species.get("form", 0)) != 0 or not bool(species.get("catalog_visible", true)) \
				or Catalog.LEGENDARY.has(dex) or Catalog.MYTHICAL.has(dex):
			only_two_exclusions = false
	_check(only_two_exclusions, "Eligible pool contains no legendaries, mythicals or internal forms.")
	_check(not eligible.has(150) and not eligible.has(151) and not eligible.has(384) and not eligible.has(493),
		"Representative legendary and mythical species are excluded.")
	_check(Rules.family_count() > 100, "The pool covers many independent evolutionary families.")
	# 直线进化链与分支进化链都按同一个完整家族键处理。
	for line in [[4, 5, 6], [133, 134, 135, 136, 196, 197, 470, 471, 700],
			[280, 281, 282, 475]]:
		for index in range(1, line.size()):
			_check(Rules.family_key(int(line[0])) == Rules.family_key(int(line[index])),
				"%d shares the complete evolution family with %d" % [int(line[index]), int(line[0])])
	_check(Rules.family_key(4) != Rules.family_key(7), "Charmander and Squirtle are in different families.")
	# 非最终形态也是合法候选；“其他限制”不应混入。
	_check(Rules.validate_team([10, 13, 16, 19, 21, 23]),
		"Six distinct early-stage families form a valid team (no final-form-only restriction).")
	_check(not Rules.validate_team([4, 5, 7, 10, 13, 16]),
		"An ancestor and its evolution in one team are rejected.")
	_check(not Rules.validate_team([133, 134, 7, 10, 13, 16]),
		"Two branching evolutions of one family are rejected together.")
	_check(not Rules.validate_team([150, 7, 10, 13, 16, 19]), "A legendary is rejected by the team guard.")
	_check(not Rules.validate_team([151, 7, 10, 13, 16, 19]), "A mythical is rejected by the team guard.")
	_check(not Rules.validate_team([4, 7, 10, 13, 16]), "A five-member team is rejected.")

	var rng := RandomNumberGenerator.new()
	rng.seed = 2401
	var seen := {}
	var seen_early := false
	var all_valid := true
	for sample in 300:
		var team := Rules.draw_team(rng, Rules.TEAM_SIZE)
		if not Rules.validate_team(team, Rules.TEAM_SIZE):
			all_valid = false
		for runtime in team:
			seen[runtime] = true
			if int(Roster.get_species(runtime).get("stage", 3)) < 3:
				seen_early = true
	_check(all_valid, "300 seeded draws always produce six valid, family-distinct species.")
	_check(seen.size() > 120 and seen_early, "Draws cover a broad pool and include non-final stages.")
	_check(Rules.average_member_level({"members": [{"level": 50}, {"level": 50}, {"level": 50}]}) == 50,
		"Evenly levelled formal teams yield an Lv.50 NPC opponent.")

	var entries := Trainers.all()
	_check(entries.size() == 182 and Trainers.person_count() == 179,
		"Endless catalog merges 86 animated opponents with 96 archived NPC portraits.")
	var all_portraits_valid := true
	var names := {}
	for entry: Dictionary in entries:
		if not Trainers.is_valid(entry) or String(entry.get("name", "")).is_empty():
			all_portraits_valid = false
		names[String(entry.get("name", ""))] = true
	_check(all_portraits_valid and names.size() == 179, "Every endless NPC portrait loads and exposes a Chinese name.")
	_check(not Trainers.by_id("CHAMPION_Steven").is_empty() and String(Trainers.by_id("CHAMPION_Steven").name) == "大吾",
		"Existing animated opponents remain available.")
	var archived := Trainers.by_id("endless_iono")
	_check(not archived.is_empty() and String(archived.name) == "奇树"
		and String(archived.file).ends_with("/assets/trainers/endless/portraits/iono.png"),
		"Newly archived NPC portraits are in the runtime endless catalog.")
	var first := Trainers.draw(rng)
	var second := Trainers.draw(rng, String(first.get("person_key", "")))
	_check(not first.is_empty() and not second.is_empty()
		and String(first.person_key) != String(second.person_key),
		"Consecutive NPC draws avoid the same person.")
	var new_hits := 0
	for sample in 300:
		var picked := Trainers.draw(rng)
		if String(picked.get("id", "")).begins_with("endless_"):
			new_hits += 1
	_check(new_hits > 40, "Random NPC draws use both old and newly archived portraits (%d new)." % new_hits)

	if failures == 0:
		print("Endless rules passed: 499 eligible species, complete-family exclusion, seeded teams and 179 NPC identities.")
	quit(0 if failures == 0 else 1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

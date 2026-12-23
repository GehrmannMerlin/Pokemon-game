extends SceneTree
## 初始伙伴资格目录：可选清单、排除原因、分支分配、合法特性与截至 50 级起始招式。

const Catalog = preload("res://scripts/save/initial_catalog.gd")
const Roster = preload("res://scripts/playtest/roster.gd")
const Abilities = preload("res://scripts/playtest/ability_registry.gd")

var failures := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var ids := Catalog.runtime_ids()
	_check(ids.size() == 534, "Catalog enumerates all visible battle forms.")
	var report := Catalog.gap_report()
	_check(int(report.total) == ids.size(), "Gap report covers the entire visible catalog.")
	var categorized := int(report.counts.get("eligible", 0))
	for key: String in report.counts:
		if key != "eligible":
			categorized += int(report.counts[key])
	_check(categorized == ids.size(), "Every visible entry is either eligible or excluded with a reason.")
	_check(int(report.counts.get("eligible", 0)) == 499, "499 entries have complete legal initial data.")
	_check(int(report.counts.get("legendary", 0)) == 26, "26 legendary entries are excluded.")
	_check(int(report.counts.get("mythical", 0)) == 9, "9 mythical entries are excluded.")
	_check(int(report.counts.get("pending_moves", 0)) == 0, "No visible entry is locked for missing starting moves.")
	# 最终形态与准神可选；传说、幻之、内部形态与缺资料项不可选。
	for allowed in [257, 254, 282, 376, 445, 149, 6, 724, 658]:
		_check(Catalog.is_eligible(allowed), "Final/pseudo-legendary entry %d is selectable." % allowed)
	for denied in [150, 151, 249, 251, 384, 386, 483, 493]:
		var reason := Catalog.exclusion_reason(denied)
		_check(not Catalog.is_eligible(denied) and reason.contains("神兽试炼"), "Box legendary/mythical %d is blocked with trial reason." % denied)
	_check(Catalog.eligibility(49701).code == "internal_or_missing" and not Catalog.is_eligible(49701),
		"Internal form is blocked.")
	_check(Catalog.species_for(49701).is_empty(), "Internal forms are not exposed in the selectable directory.")
	_check(Catalog.eligibility(497).code == "legendary" or Catalog.is_eligible(497), "Serperior is handled by the shared directory rules.")
	_check(not Catalog.is_eligible(99999), "Unknown runtime IDs are rejected.")
	# 特性：普通与隐藏并列，排除空槽与重复；羁绊变身不是初始免费选项。
	var gardevoir := Catalog.species_for(282)
	var options := Catalog.ability_options(gardevoir)
	var labels := options.map(func(o): return "%s:%s:%s" % [o.label, o.slot, str(o.hidden)])
	_check(options.size() == 3 and labels[0] == "同步:default:false" and labels[1] == "复制:secondary:false"
		and labels[2] == "心灵感应:hidden:true", "Gardevoir lists both normal slots and hidden as single choices.")
	for option: Dictionary in options:
		_check(String(option.detail) != "", "Each ability choice carries a detail description.")
		_check(int(option.id) > 0, "Ability choices never include zero IDs.")
	var greninja := Catalog.ability_options(Catalog.species_for(658))
	var greninja_labels := greninja.map(func(o): return o.label)
	_check(greninja_labels == ["激流", "变幻自如"], "Greninja excludes bond ability from free initial choices.")
	_check(not greninja_labels.has("牵绊变身"), "Bond ability is never granted as normal or hidden.")
	var options_without_zero := true
	for runtime in ids:
		for option: Dictionary in Catalog.ability_options(Catalog.species_for(runtime)):
			if int(option.id) <= 0 or not (String(option.slot) in ["default", "secondary", "hidden"]):
				options_without_zero = false
	_check(options_without_zero, "All listed ability options are non-zero and use default/secondary/hidden slots only.")
	# 自由配招：完整免费池判断资格与可选招式；旧预设仅提供默认顺序建议。
	for former_pending in [5, 9, 36, 45, 63, 65, 68, 94, 160, 235, 503, 812]:
		_check(Catalog.is_eligible(former_pending),
			"Former pending_moves entry %d is now selectable." % former_pending)
	var charmeleon_moves := Catalog.starting_moves(Catalog.species_for(5))
	_check(charmeleon_moves.has("flare_blitz") and charmeleon_moves.size() <= 4,
		"Charmeleon default recommendation includes its Lv.54 move.")
	_check(Catalog.validate_loadout(5, charmeleon_moves).ok, "Charmeleon default loadout is valid.")
	var blastoise_free := Catalog.free_moves(9)
	_check(blastoise_free.has("water_pulse") and not blastoise_free.has("surf"),
		"Blastoise free pool includes freely learned moves and excludes TM-only surf.")
	_check(not Catalog.validate_loadout(9, ["surf"]).ok, "TM-only move cannot be injected into loadout.")
	_check(Catalog.eligibility(9).eligible, "Blastoise is selectable despite its TM-only preset.")
	_check(Catalog.starting_moves(Catalog.species_for(9)).all(
		func(m): return blastoise_free.has(String(m))), "Blastoise default loadout only uses free moves.")
	_check(Catalog.starting_moves(Catalog.species_for(257)) == ["brave_bird", "double_kick", "scratch", "quick_attack"],
		"Blaziken keeps configured preset order now including its formerly Lv.63 move.")
	_check(Catalog.starting_moves(Catalog.species_for(282)).slice(0, 2) == ["moonblast", "dazzling_gleam"],
		"Gardevoir keeps legal preset order before filling remaining slots.")
	_check(Catalog.starting_moves(Catalog.species_for(282)).size() == 4, "Gardevoir default fills up to four free moves.")
	var short_runtime := 0
	var one_move_ok := false
	for runtime in ids:
		if not Catalog.is_eligible(runtime):
			continue
		var free := Catalog.free_moves(runtime)
		var start_moves := Catalog.starting_moves(Catalog.species_for(runtime))
		_check(start_moves.size() >= 1 and start_moves.size() <= 4 and start_moves.size() <= free.size(),
			"Default recommendation on %d stays within 1-4 and the free pool." % runtime)
		_check(Catalog.validate_loadout(runtime, start_moves).ok,
			"Default recommendation on %d passes loadout validation." % runtime)
		var unique := {}
		for move_id: String in start_moves:
			unique[move_id] = true
			var move: Dictionary = Roster.get_move(move_id)
			_check(not move.is_empty() and String(move.get("name", "")) != "",
				"Move %s on %d has a runtime definition." % [move_id, runtime])
		_check(unique.size() == start_moves.size(), "Default recommendation on %d has no duplicates." % runtime)
		if free.size() == 1:
			short_runtime = runtime
			one_move_ok = Catalog.is_eligible(runtime) and start_moves.size() == 1 \
				and Catalog.validate_loadout(runtime, start_moves).ok
	_check(short_runtime > 0 and one_move_ok, "A one-move pool yields a valid one-move loadout.")
	_check(not Catalog.validate_loadout(9, []).ok, "Zero-move loadout is rejected.")
	_check(not Catalog.validate_loadout(9, ["water_pulse", "water_pulse"]).ok, "Duplicate moves are rejected.")
	_check(not Catalog.validate_loadout(9, ["water_pulse", "wave_crash", "tackle", "bite", "protect"]).ok,
		"More than four moves are rejected.")
	_check(not Catalog.validate_loadout(9, ["not_a_move"]).ok, "Unknown move id is rejected.")
	_check(not Catalog.validate_loadout(999999, ["tackle"]).ok, "Invalid runtime id is rejected.")
	var reordered := ["tackle", "water_pulse"]
	var reorder_check := Catalog.validate_loadout(9, reordered)
	_check(reorder_check.ok and reorder_check.equipped == ["tackle", "water_pulse"],
		"Player-selected order is preserved by loadout validation.")
	# 分支组合。
	_check(Catalog.ownership_error([4, 6]).contains("同一进化链"), "Charmander + Charizard rejected.")
	_check(Catalog.ownership_error([134, 135]) == "", "Vaporeon + Jolteon allowed.")
	_check(Catalog.ownership_error([133, 134]) == "", "Eevee + Vaporeon allowed while other branches remain.")
	_check(Catalog.ownership_error([133, 133]).contains("同一种"), "Eevee + Eevee rejected.")
	_check(Catalog.ownership_error([282, 475]) == "", "Gardevoir + Gallade allowed.")
	_check(Catalog.ownership_error([133, 134, 135, 136, 196, 197, 470, 471, 700]).contains("名额不足")
		or Catalog.ownership_error([133, 134, 135, 136, 196, 197, 470, 471, 700]).contains("同一进化链"),
		"All Eevee branches filled rejects common prerequisite.")
	_check(Catalog.terminal_branches(133).size() == 8 and Catalog.terminal_branches(281).has(475)
		and Catalog.terminal_branches(281).has(282), "Branch endpoints use complete evolution data, including alternate evolutions.")
	_check(Catalog.terminal_branches(265).has(267) and Catalog.terminal_branches(265).has(269),
		"Wurmple endpoint branches split into both final forms.")
	_check(Catalog.terminal_branches(361).has(478) and Catalog.terminal_branches(44).has(182),
		"Intermediate missing branches are not lost.")
	# can_add 与 validate_roster 使用同一判定。
	var roster: Array = []
	for runtime in [257, 254, 282, 376, 724, 6]:
		var opt := Catalog.ability_options(Catalog.species_for(runtime))[0]
		roster.append({"species_id": runtime, "form_key": "0", "ability_id": int(opt.id), "ability_slot": String(opt.slot)})
	_check(bool(Catalog.validate_roster(roster).ok), "Six legal members validate.")
	var illegal := roster.duplicate(true)
	illegal[5] = {"species_id": 150, "form_key": "0", "ability_id": 1, "ability_slot": "default"}
	var invalid := Catalog.validate_roster(illegal)
	_check(not bool(invalid.ok) and int(invalid.errors[0].slot) == 5, "Illegal slot is located for UI repair.")
	var duplicate := roster.duplicate(true)
	duplicate[1] = duplicate[0].duplicate(true)
	_check(not bool(Catalog.validate_roster(duplicate).ok), "Duplicate members fail roster validation.")
	var seven := roster.duplicate(true)
	seven.append(roster[0].duplicate(true))
	_check(not bool(Catalog.validate_roster(seven).ok), "Seven members fail roster validation.")
	var equipped_roster := roster.duplicate(true)
	equipped_roster[5]["equipped"] = ["surf"]
	_check(not bool(Catalog.validate_roster(equipped_roster).ok), "Roster validation rejects TM-only equipped moves.")
	equipped_roster = roster.duplicate(true)
	equipped_roster[5]["equipped"] = ["flare_blitz"]
	_check(bool(Catalog.validate_roster(equipped_roster).ok), "Roster validation accepts legal equipped moves.")
	_check(not bool(Catalog.can_add([4], 6).ok), "can_add blocks same linear chain.")
	_check(bool(Catalog.can_add([134, 135, 282, 475, 257, 254], 133).ok), "Eevee can join when another final branch remains.")
	_check(not bool(Catalog.can_add([134, 135, 136, 196, 197, 470, 471, 700], 133).ok),
		"Common prerequisite cannot take multiple slots through duplicates.")
	# 性别与资料缺口。
	_check(Catalog.gender_profile(282).known and Catalog.gender_profile(132).known
		and String(Catalog.gender_profile(132).fixed) == "", "Genderless and ratio species have explicit handling.")
	_check(not Catalog.gender_profile(1).known or int(Catalog.gender_profile(1).rate) == 1,
		"Missing gender data is not silently assumed to be 1:1.")
	if failures == 0:
		print("Initial catalog test passed: 534 entries, %d eligible, exclusion reasons, branch matching, abilities, moves." % int(report.counts.get("eligible", 0)))
	quit(0 if failures == 0 else 1)


func _check(condition: bool, message: String) -> bool:
	if not condition:
		failures += 1
		push_error(message)
	return condition

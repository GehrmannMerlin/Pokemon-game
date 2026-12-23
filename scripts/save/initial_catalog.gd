extends RefCounted
## 初始伙伴资格目录与规则：可选清单、排除原因、进化分支分配、合法特性与起始招式。
## 网格、加入、草稿恢复和最终提交共用同一套函数。

const Roster = preload("res://scripts/playtest/roster.gd")
const Abilities = preload("res://scripts/playtest/ability_registry.gd")
const Training = preload("res://scripts/training_stats.gd")
const Conditions = preload("res://scripts/playtest/conditional_abilities.gd")
const Learnsets = preload("res://scripts/save/battle_learnsets.gd")

const INITIAL_LEVEL := 50

const LEGENDARY := [
	144, 145, 146, 150,
	243, 244, 245, 249, 250,
	377, 378, 379, 380, 381, 382, 383, 384,
	480, 481, 482, 483, 484, 485, 486, 487, 488,
]
const MYTHICAL := [151, 251, 385, 386, 489, 490, 491, 492, 493]

const REGION_RANGES := [
	["关都", 1, 151], ["城都", 152, 251], ["丰缘", 252, 386], ["神奥", 387, 493],
	["合众", 494, 649], ["卡洛斯", 650, 721], ["阿罗拉", 722, 809],
	["伽勒尔", 810, 905], ["帕底亚", 906, 1025],
]

const STAGE_LABELS := {1: "一阶", 2: "二阶", 3: "最终"}
const STAT_NAMES := ["HP", "物攻", "物防", "特攻", "特防", "速度"]

# 现有战斗资料只在部分分支标记了性别条件。此处仅补充分支进化所需种族的可靠比例，
# 其余未收录种族在个体中标记待核，不默认 1∶1。
const BRANCH_GENDER_RATES := {
	280: 4, 281: 4, 282: 3, 475: 0,
	361: 4, 362: 4, 478: 8,
	412: 4, 413: 8, 414: 0,
	415: 1, 416: 8,
	236: 0,
}

static var _built := false
static var _by_runtime: Dictionary = {}
static var _sorted: Array[Dictionary] = []
static var _children: Dictionary = {}
static var _terminal_cache: Dictionary = {}
static var _eligibility_cache: Dictionary = {}
static var _gender_rates: Dictionary = {}
static var _gender_fixed: Dictionary = {}


static func _ensure_built() -> void:
	if _built:
		return
	_built = true
	for source: Dictionary in Roster.all():
		var runtime := Roster.playtest_id(source)
		if _by_runtime.has(runtime):
			continue
		_by_runtime[runtime] = source
	for runtime: int in _by_runtime:
		_sorted.append(_by_runtime[runtime])
	_sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ia := Roster.playtest_id(a)
		var ib := Roster.playtest_id(b)
		return ia < ib)
	_build_evolution_edges()
	_build_gender_table()


static func _build_evolution_edges() -> void:
	for runtime: int in _by_runtime:
		var species: Dictionary = _by_runtime[runtime]
		var targets: Array[int] = []
		if species.has("evolutions") and species.evolutions is Array:
			for evo: Variant in species.evolutions:
				if evo is Dictionary and evo.has("id"):
					var child := int(evo.id)
					if not targets.has(child):
						targets.append(child)
		elif species.has("evolves_to"):
			var raw: Variant = species.evolves_to
			if raw is Array:
				for item: Variant in raw:
					if not targets.has(int(item)):
						targets.append(int(item))
			elif int(raw) > 0 and not targets.has(int(raw)):
				targets.append(int(raw))
		if species.has("alternate_evolution") and species.alternate_evolution is Dictionary:
			var alt := int(species.alternate_evolution.get("id", 0))
			if alt > 0 and not targets.has(alt):
				targets.append(alt)
		_children[runtime] = targets


static func _build_gender_table() -> void:
	for key: int in Conditions.GENDER_GROUPS:
		for dex: int in Conditions.GENDER_GROUPS[key]:
			_gender_rates[dex] = key
	for dex: int in BRANCH_GENDER_RATES:
		_gender_rates[dex] = BRANCH_GENDER_RATES[dex]
	for dex: int in _gender_rates:
		var rate: int = _gender_rates[dex]
		if rate < 0:
			_gender_fixed[dex] = ""
		elif rate == 0:
			_gender_fixed[dex] = "♂"
		elif rate >= 8:
			_gender_fixed[dex] = "♀"


static func runtime_ids() -> Array[int]:
	_ensure_built()
	var ids: Array[int] = []
	for species in _sorted:
		ids.append(Roster.playtest_id(species))
	return ids


static func species_for(runtime_id: int) -> Dictionary:
	_ensure_built()
	return _by_runtime.get(runtime_id, {})


static func region_of(runtime_id: int) -> String:
	for row: Array in REGION_RANGES:
		if runtime_id >= int(row[1]) and runtime_id <= int(row[2]):
			return String(row[0])
	return "其他"


static func all_regions() -> Array[String]:
	var result: Array[String] = []
	for row: Array in REGION_RANGES:
		result.append(String(row[0]))
	return result


static func type_label(type_id: String) -> String:
	return String(Roster.TYPE_NAMES.get(type_id, type_id))


static func ability_options(species: Dictionary) -> Array[Dictionary]:
	var raw: Dictionary = Abilities.slots_for(species)
	var result: Array[Dictionary] = []
	var index_by_id := {}
	for slot in ["default", "secondary", "hidden"]:
		var ability_id := int(raw.get(slot, 0))
		if ability_id <= 0:
			continue
		if index_by_id.has(ability_id):
			if slot == "hidden":
				var existing: Dictionary = result[int(index_by_id[ability_id])]
				existing["hidden"] = true
				existing["slot"] = "hidden"
			continue
		index_by_id[ability_id] = result.size()
		result.append({
			"id": ability_id, "slot": slot,
			"label": Abilities.label_for(ability_id),
			"detail": Abilities.detail_for(ability_id),
			"hidden": slot == "hidden",
		})
	# 隐藏项排在普通项之后，便于并列单选。
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.hidden) < int(b.hidden))
	return result


static func default_ability(species: Dictionary) -> Dictionary:
	var options := ability_options(species)
	return options[0] if not options.is_empty() else {}


static func free_moves(runtime_id: int) -> Array[String]:
	return Learnsets.free_moves(runtime_id)


## 默认推荐 1–4 招：先保留旧预设中合法的招式顺序，再按已验证升级等级降序、
## 同级稳定 ID、其余免费来源稳定 ID 补齐。用户手选结果不经过此函数覆盖。
static func starting_moves(species: Dictionary) -> Array[String]:
	var runtime := Roster.playtest_id(species)
	var pool := Learnsets.pool_for(runtime)
	var free: Array = pool.get("free", [])
	var free_set := {}
	for move_id: Variant in free:
		free_set[String(move_id)] = true
	var result: Array[String] = []
	var seen := {}
	var add_move := func(move_id: String) -> void:
		if result.size() >= 4 or seen.has(move_id) or not free_set.has(move_id):
			return
		var move: Dictionary = Roster.get_move(move_id)
		if move.is_empty() or String(move.get("name", "")).is_empty():
			return
		seen[move_id] = true
		result.append(move_id)
	var configured: Array = species.get("moves", [])
	for index in configured.size():
		if result.size() >= 4:
			break
		var move_id := String(configured[index])
		if move_id.is_empty():
			continue
		add_move.call(move_id)
	if result.size() < 4:
		for move_id: Variant in pool.get("ordered_free", []):
			if result.size() >= 4:
				break
			add_move.call(String(move_id))
	return result


## 校验玩家手选或读档的已装备招式：必须属于当前形态免费池，1–4 招且不重复。
static func validate_loadout(runtime_id: int, equipped: Variant) -> Dictionary:
	if not (equipped is Array):
		return {"ok": false, "code": "invalid_moves", "message": "配招格式无效"}
	var species := species_for(runtime_id)
	if species.is_empty():
		return {"ok": false, "code": "invalid_species", "message": "该形态不存在或未开放"}
	if not bool(eligibility(runtime_id).get("eligible", false)):
		return {"ok": false, "code": "invalid_species", "message": "该形态不可作为初始伙伴"}
	var pool := Learnsets.pool_for(runtime_id)
	var free_set := {}
	for move_id: Variant in pool.get("free", []):
		free_set[String(move_id)] = true
	if free_set.is_empty():
		return {"ok": false, "code": "empty_pool", "message": "该形态暂无已核实的免费招式"}
	var raw_array: Array = equipped
	if raw_array.size() < 1 or raw_array.size() > 4:
		return {"ok": false, "code": "invalid_count", "message": "已装备招式必须为 1–4 招"}
	var checked: Array[String] = []
	var seen := {}
	for raw: Variant in raw_array:
		if not (raw is String) and typeof(raw) != TYPE_STRING_NAME:
			return {"ok": false, "code": "invalid_move", "message": "招式 ID 格式无效"}
		var move_id := String(raw)
		if move_id.is_empty():
			return {"ok": false, "code": "invalid_move", "message": "招式 ID 不能为空"}
		if seen.has(move_id):
			return {"ok": false, "code": "duplicate", "message": "不能重复装备同一招式  %s" % move_id}
		if not free_set.has(move_id):
			return {"ok": false, "code": "not_free",
				"message": "该招式不属于本形态免费习得范围（招式机或未核实）  %s" % move_id}
		var move: Dictionary = Roster.get_move(move_id)
		if move.is_empty() or String(move.get("name", "")).is_empty():
			return {"ok": false, "code": "missing_runtime",
				"message": "招式缺少运行时定义  %s" % move_id}
		seen[move_id] = true
		checked.append(move_id)
	return {"ok": true, "code": "ok", "message": "", "equipped": checked,
		"learned": Learnsets.free_moves(runtime_id)}


static func eligibility(runtime_id: int) -> Dictionary:
	_ensure_built()
	if _eligibility_cache.has(runtime_id):
		return _eligibility_cache[runtime_id]
	var result := _compute_eligibility(runtime_id)
	_eligibility_cache[runtime_id] = result
	return result


static func _fail(code: String, reason: String, extra: Dictionary = {}) -> Dictionary:
	var out := {"eligible": false, "code": code, "reason": reason, "runtime_id": 0}
	out.merge(extra, true)
	return out


static func _compute_eligibility(runtime_id: int) -> Dictionary:
	var species: Dictionary = _by_runtime.get(runtime_id, {})
	if species.is_empty():
		return _fail("internal_or_missing", "该形态不开放为初始伙伴", {"runtime_id": runtime_id})
	if not bool(species.get("catalog_visible", true)) or int(species.get("form", 0)) != 0:
		return _fail("internal_form", "内部战斗形态不开放为初始伙伴", {"runtime_id": runtime_id})
	var dex := int(species.get("id", runtime_id))
	if LEGENDARY.has(dex):
		return _fail("legendary", "传说宝可梦需通过神兽试炼获得", {"runtime_id": runtime_id})
	if MYTHICAL.has(dex):
		return _fail("mythical", "幻之宝可梦需通过神兽试炼获得", {"runtime_id": runtime_id})
	for field in ["base_stats", "types", "growth_group", "ability"]:
		if not species.has(field) or (species[field] is Array and (species[field] as Array).is_empty()):
			return _fail("pending_data", "资料待核  缺少%s" % field, {"runtime_id": runtime_id})
	if (species.base_stats as Array).size() != 6 or (species.types as Array).is_empty() \
			or String(species.growth_group).is_empty():
		return _fail("pending_data", "资料待核  种族、属性或成长组不完整", {"runtime_id": runtime_id})
	var options := ability_options(species)
	if options.is_empty():
		return _fail("pending_ability", "资料待核  缺少合法特性", {"runtime_id": runtime_id})
	var free := free_moves(runtime_id)
	if free.is_empty():
		var pool_reason := String(Learnsets.pool_for(runtime_id).get("reason", "本形态没有可核实的免费招式"))
		return _fail("pending_moves", "资料待核  完整习得表没有免费招式  %s" % pool_reason,
			{"runtime_id": runtime_id})
	var moves := starting_moves(species)
	if moves.is_empty():
		return _fail("pending_moves", "资料待核  免费招式均缺少运行时定义", {"runtime_id": runtime_id})
	return {"eligible": true, "code": "ok", "reason": "", "runtime_id": runtime_id,
		"moves": moves, "free_moves": free, "ability_options": options}


static func exclusion_reason(runtime_id: int) -> String:
	var e := eligibility(runtime_id)
	return "" if bool(e.get("eligible", false)) else String(e.get("reason", ""))


static func is_eligible(runtime_id: int) -> bool:
	return bool(eligibility(runtime_id).get("eligible", false))


static func terminal_branches(runtime_id: int) -> Array[int]:
	_ensure_built()
	if _terminal_cache.has(runtime_id):
		return (_terminal_cache[runtime_id] as Array[int]).duplicate()
	var seen := {}
	var endpoints: Array[int] = []
	_collect_terminal(runtime_id, seen, endpoints)
	endpoints.sort()
	_terminal_cache[runtime_id] = endpoints
	return endpoints.duplicate()


static func _collect_terminal(node: int, seen: Dictionary, out: Array[int]) -> void:
	if seen.has(node):
		return
	seen[node] = true
	var children: Array = _children.get(node, [])
	if children.is_empty():
		if not out.has(node):
			out.append(node)
		return
	for child: Variant in children:
		_collect_terminal(int(child), seen, out)


static func ownership_error(selected_ids: Array) -> String:
	if selected_ids.is_empty():
		return ""
	var ids: Array[int] = []
	var seen := {}
	for value: Variant in selected_ids:
		var id := int(value)
		if seen.has(id):
			var repeated := species_for(id)
			return "同一种宝可梦只能选择一只  %s" % String(repeated.get("name", str(id)))
		seen[id] = true
		ids.append(id)
	if _can_assign_distinct(ids):
		return ""
	# 找出最直接的冲突成员用于提示。
	var newest := ids[ids.size() - 1]
	for i in range(ids.size() - 1):
		var other := ids[i]
		if _branches_overlap_only(ids, i):
			return "同一进化链已选择%s" % String(species_for(other).get("name", str(other)))
	return "可到达的进化分支名额不足  %s" % String(species_for(newest).get("name", str(newest)))


static func _branches_overlap_only(ids: Array[int], other_index: int) -> bool:
	# 若把 other 与最后一个成员替换成仅一个终点仍能匹配其余成员，则二者共享单一分支。
	var a := ids[other_index]
	var b := ids[ids.size() - 1]
	var a_terms := terminal_branches(a)
	var b_terms := terminal_branches(b)
	var shared := false
	for endpoint in a_terms:
		if b_terms.has(endpoint):
			shared = true
			break
	if not shared:
		return false
	var others: Array[int] = []
	for i in range(ids.size() - 1):
		if i != other_index:
			others.append(ids[i])
	# 将两者视作同一占用，检查其余成员是否仍能分开；不能则说明冲突落在它们之间。
	var reduced: Array[int] = others.duplicate()
	reduced.append(b)
	return _can_assign_distinct(reduced)


static func can_add(existing_ids: Array, runtime_id: int) -> Dictionary:
	var err := ownership_error(existing_ids + [runtime_id])
	if not err.is_empty():
		return {"ok": false, "reason": err}
	var elig := eligibility(runtime_id)
	if not bool(elig.get("eligible", false)):
		return {"ok": false, "reason": String(elig.get("reason", "不可选择"))}
	return {"ok": true, "reason": ""}


static func _can_assign_distinct(ids: Array[int]) -> bool:
	var match_to_member := {}
	for member_index in ids.size():
		var seen := {}
		if not _augment(member_index, ids, seen, match_to_member):
			return false
	return true


static func _augment(member_index: int, ids: Array[int], seen: Dictionary, match_to_member: Dictionary) -> bool:
	for endpoint: int in terminal_branches(ids[member_index]):
		if seen.has(endpoint):
			continue
		seen[endpoint] = true
		if not match_to_member.has(endpoint) \
				or _augment(int(match_to_member[endpoint]), ids, seen, match_to_member):
			match_to_member[endpoint] = member_index
			return true
	return false


static func validate_roster(members: Array) -> Dictionary:
	var errors: Array[Dictionary] = []
	if members.size() != 6:
		errors.append({"slot": -1, "field": "team", "message": "必须选择恰好六只初始伙伴"})
	var ids: Array[int] = []
	var seen_uid_species := {}
	for index in members.size():
		var member: Dictionary = members[index] if members[index] is Dictionary else {}
		var runtime_id := int(member.get("species_id", member.get("runtime_id", 0)))
		var elig := eligibility(runtime_id)
		if not bool(elig.get("eligible", false)):
			errors.append({"slot": index, "field": "species", "message": String(elig.get("reason", "不可选择"))})
			continue
		ids.append(runtime_id)
		if seen_uid_species.has(runtime_id) and not errors.any(func(e: Dictionary) -> bool: return int(e.slot) == index):
			errors.append({"slot": index, "field": "species", "message": "同一种宝可梦只能选择一只"})
		seen_uid_species[runtime_id] = true
		var species := species_for(runtime_id)
		var options := ability_options(species)
		var chosen_id := int(member.get("ability_id", 0))
		var chosen_slot := String(member.get("ability_slot", ""))
		var matched := false
		for option: Dictionary in options:
			if int(option.id) == chosen_id and String(option.slot) == chosen_slot:
				matched = true
				break
		if not matched:
			errors.append({"slot": index, "field": "ability",
				"message": "所选特性不适用于该形态或来源槽位"})
		var form_key := String(member.get("form_key", "0"))
		if form_key != "0":
			errors.append({"slot": index, "field": "form", "message": "该形态不开放为初始伙伴"})
		if member.has("equipped"):
			var loadout := validate_loadout(runtime_id, member.equipped)
			if not bool(loadout.get("ok", false)):
				errors.append({"slot": index, "field": "moves",
					"message": String(loadout.get("message", "配招无效"))})
	if errors.is_empty():
		var ownership := ownership_error(ids)
		if not ownership.is_empty():
			errors.append({"slot": -1, "field": "ownership", "message": ownership})
	return {"ok": errors.is_empty(), "errors": errors}


static func move_names(moves: Array) -> Array[String]:
	var names: Array[String] = []
	for move_id: Variant in moves:
		var move: Dictionary = Roster.get_move(String(move_id))
		names.append(String(move.get("name", move_id)))
	return names


static func base_stat_total(species: Dictionary) -> int:
	var total := 0
	for value: Variant in species.get("base_stats", []):
		total += int(value)
	return total


static func gender_profile(runtime_id: int) -> Dictionary:
	_ensure_built()
	if _gender_fixed.has(runtime_id):
		return {"known": true, "fixed": _gender_fixed[runtime_id], "rate": int(_gender_rates.get(runtime_id, -1))}
	if _gender_rates.has(runtime_id):
		return {"known": true, "fixed": "", "rate": int(_gender_rates[runtime_id])}
	return {"known": false, "fixed": "", "rate": -1}


static func roll_gender(runtime_id: int, rng: RandomNumberGenerator) -> Dictionary:
	var profile := gender_profile(runtime_id)
	if not bool(profile.known):
		return {"gender": "", "status": "pending_review"}
	if not String(profile.fixed).is_empty():
		return {"gender": String(profile.fixed), "status": "confirmed"}
	var rate := int(profile.rate)
	var female := rng.randi_range(1, 8) <= rate
	return {"gender": "♀" if female else "♂", "status": "confirmed"}


## 缺资料报告：统计总数、可选数与各类排除原因，并输出逐条清单。
static func gap_report() -> Dictionary:
	_ensure_built()
	var counts := {}
	var rows: Array[Dictionary] = []
	for species in _sorted:
		var runtime := Roster.playtest_id(species)
		var e := eligibility(runtime)
		if bool(e.eligible):
			counts["eligible"] = int(counts.get("eligible", 0)) + 1
		else:
			var code := String(e.code)
			counts[code] = int(counts.get(code, 0)) + 1
			rows.append({"runtime_id": runtime, "name": String(species.get("name", "")),
				"code": code, "reason": String(e.reason)})
	return {"total": _sorted.size(), "counts": counts, "excluded": rows}


static func report_markdown() -> String:
	var report := gap_report()
	var lines: Array[String] = []
	lines.append("# 初始伙伴资格与资料缺口")
	lines.append("")
	lines.append("目录总数  %d  可选  %d" % [int(report.total), int(report.counts.get("eligible", 0))])
	lines.append("")
	for code: String in report.counts:
		if code != "eligible":
			lines.append("- %s  %d" % [code, int(report.counts[code])])
	lines.append("")
	for row: Dictionary in report.excluded:
		lines.append("- #%d %s  %s  %s" % [int(row.runtime_id), String(row.name), String(row.code), String(row.reason)])
	return "\n".join(lines) + "\n"

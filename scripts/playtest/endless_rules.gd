extends RefCounted
## 无尽挑战的随机队伍规则：只排除传说／幻之宝可梦与同进化链重复成员。
## 随机源由调用方传入；辅助表一次构建，不写入正式档。

const Roster = preload("res://scripts/playtest/roster.gd")
const Catalog = preload("res://scripts/save/initial_catalog.gd")

const TEAM_SIZE := 6

static var _built := false
static var _eligible: Array[int] = []
static var _family_by_runtime: Dictionary = {}
static var _members_by_family: Dictionary = {}


static func _ensure_built() -> void:
	if _built:
		return
	_built = true
	var by_runtime: Dictionary = {}
	var by_dex: Dictionary = {}
	for species: Dictionary in Roster.all():
		var runtime := Roster.playtest_id(species)
		if by_runtime.has(runtime):
			continue
		by_runtime[runtime] = species
		if int(species.get("form", 0)) == 0:
			var dex := int(species.get("id", runtime))
			if not by_dex.has(dex):
				by_dex[dex] = runtime
	var parent: Dictionary = {}
	for runtime: int in by_runtime:
		parent[runtime] = runtime
	for runtime: int in by_runtime:
		var species: Dictionary = by_runtime[runtime]
		var linked: Array[int] = []
		var source_raw: Variant = species.get("evolves_from", null)
		if source_raw is int or source_raw is float:
			linked.append(int(source_raw))
		elif source_raw is Dictionary:
			linked.append(int((source_raw as Dictionary).get("id", 0)))
		for field: String in ["evolutions", "evolves_to"]:
			var raw: Variant = species.get(field, null)
			if raw is Array:
				for item: Variant in raw:
					if item is Dictionary:
						linked.append(int((item as Dictionary).get("id", 0)))
					elif item is int or item is float:
						linked.append(int(item))
			elif raw is Dictionary:
				linked.append(int((raw as Dictionary).get("id", 0)))
			elif raw is int or raw is float:
				linked.append(int(raw))
		var alternate: Variant = species.get("alternate_evolution", null)
		if alternate is Dictionary:
			linked.append(int((alternate as Dictionary).get("id", 0)))
		elif alternate is int or alternate is float:
			linked.append(int(alternate))
		for dex_value: int in linked:
			if dex_value <= 0 or not by_dex.has(dex_value):
				continue
			var other: int = int(by_dex[dex_value])
			if other == runtime or not by_runtime.has(other):
				continue
			_union(parent, runtime, other)
	for runtime: int in by_runtime:
		var species: Dictionary = by_runtime[runtime]
		if not bool(species.get("catalog_visible", true)) or int(species.get("form", 0)) != 0:
			continue
		var dex := int(species.get("id", runtime))
		if Catalog.LEGENDARY.has(dex) or Catalog.MYTHICAL.has(dex):
			continue
		var family := _find(parent, runtime)
		_family_by_runtime[runtime] = family
		_eligible.append(runtime)
		if not _members_by_family.has(family):
			_members_by_family[family] = []
		(_members_by_family[family] as Array).append(runtime)
	_eligible.sort()
	for family: Variant in _members_by_family:
		var members: Array = _members_by_family[family]
		members.sort()


static func _find(parent: Dictionary, value: int) -> int:
	var root := value
	while int(parent[root]) != root:
		root = int(parent[root])
	var cursor := value
	while int(parent[cursor]) != cursor:
		var next := int(parent[cursor])
		parent[cursor] = root
		cursor = next
	return root


static func _union(parent: Dictionary, a: int, b: int) -> void:
	var root_a := _find(parent, a)
	var root_b := _find(parent, b)
	if root_a == root_b:
		return
	if root_a < root_b:
		parent[root_b] = root_a
	else:
		parent[root_a] = root_b


static func eligible_ids() -> Array[int]:
	_ensure_built()
	return _eligible.duplicate()


static func family_count() -> int:
	_ensure_built()
	return _members_by_family.size()


## 返回同一条完整进化链（含共同祖先与各分支）共用的家族键；不可用条目返回 -1。
static func family_key(runtime_id: int) -> int:
	_ensure_built()
	return int(_family_by_runtime.get(runtime_id, -1))


static func family_members(runtime_id: int) -> Array[int]:
	_ensure_built()
	var result: Array[int] = []
	var family := family_key(runtime_id)
	if family >= 0:
		for value: Variant in _members_by_family.get(family, []):
			result.append(int(value))
	return result


static func validate_team(ids: Array, size: int = TEAM_SIZE) -> bool:
	_ensure_built()
	if ids.size() != size:
		return false
	var seen_ids := {}
	var seen_families := {}
	for value: Variant in ids:
		var runtime := int(value)
		if seen_ids.has(runtime):
			return false
		var family := family_key(runtime)
		if family < 0 or seen_families.has(family):
			return false
		seen_ids[runtime] = true
		seen_families[family] = true
	return true


## 从全部合格形态中无放回抽样；先打乱全池，再跳过已占用家族，直到取满六只。
## 没有玩家队伍排除、最终形态限制或其他额外条件。
static func draw_team(rng: RandomNumberGenerator, size: int = TEAM_SIZE) -> Array[int]:
	_ensure_built()
	var pool := _eligible.duplicate()
	for index in range(pool.size() - 1, 0, -1):
		var swap_index := rng.randi_range(0, index)
		var swap_value: int = pool[index]
		pool[index] = pool[swap_index]
		pool[swap_index] = swap_value
	var used_families := {}
	var team: Array[int] = []
	for runtime: int in pool:
		var family := int(_family_by_runtime[runtime])
		if used_families.has(family):
			continue
		used_families[family] = true
		team.append(runtime)
		if team.size() >= size:
			break
	if team.size() < size:
		push_error("无尽挑战合格进化链不足 %d 条" % size)
	return team


## 电脑队伍等级取玩家正式队伍的平均等级；初始六只 Lv.50 时即为 Lv.50。
static func average_member_level(snapshot: Dictionary) -> int:
	var members: Array = snapshot.get("members", [])
	if members.is_empty():
		return 50
	var total := 0
	for raw: Variant in members:
		if raw is Dictionary:
			total += clampi(int((raw as Dictionary).get("level", 50)), 1, 100)
	return clampi(roundi(float(total) / float(members.size())), 1, 100)

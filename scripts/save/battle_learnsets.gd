extends RefCounted
## 对战模式完整习得表：按形态与适用版本合并全部习得途径并判定免费资格。
## 权威数据来自 assets/pokemon/data/battle_learnsets.json，由离线 PokeAPI CSV 生成。

const DATA_PATH := "res://assets/pokemon/data/battle_learnsets.json"
const FREE_METHODS := ["evolution", "reminder", "egg", "tutor"]
const METHOD_LABELS := {
	"level": "升级", "evolution": "进化", "reminder": "回忆",
	"egg": "遗传", "tutor": "教学", "tm": "招式机",
	"unverified_form_change": "待核形态变化", "unverified": "待核途径",
}

static var _loaded := false
static var _document: Dictionary = {}
static var _species: Dictionary = {}
static var _pool_cache: Dictionary = {}


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_document = {}
	_species = {}
	if not FileAccess.file_exists(DATA_PATH):
		return
	var file := FileAccess.open(DATA_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		_document = parsed
		var raw_species: Variant = _document.get("species", {})
		if raw_species is Dictionary:
			_species = raw_species


static func data_revision() -> String:
	_ensure_loaded()
	return String(_document.get("data_revision", ""))


static func source_info() -> Dictionary:
	_ensure_loaded()
	var raw: Variant = _document.get("sources", {})
	return raw.duplicate(true) if raw is Dictionary else {}


static func method_label(method: String) -> String:
	return String(METHOD_LABELS.get(method, method))


static func has_species(runtime_id: int) -> bool:
	_ensure_loaded()
	return _species.has(str(runtime_id))


## 将同一招式的全部途径判定为 free / tm_locked / unverified。顺序无关，重复记录会被忽略。
static func classify(routes: Array) -> String:
	var any_verified_free := false
	var any_unverified := false
	var any_tm := false
	for raw: Variant in routes:
		if not (raw is Dictionary):
			any_unverified = true
			continue
		var route: Dictionary = raw
		if route.has("verified") and not bool(route.verified):
			any_unverified = true
			continue
		var method := String(route.get("method", ""))
		if method == "tm":
			any_tm = true
			continue
		if method == "level":
			if route.has("invalid_level") or not route.has("level"):
				any_unverified = true
				continue
			var level_value: Variant = route.level
			var level := 0
			if typeof(level_value) == TYPE_INT:
				level = int(level_value)
			elif typeof(level_value) == TYPE_FLOAT and is_finite(float(level_value)) \
					and float(level_value) == floor(float(level_value)):
				level = int(level_value)
			else:
				any_unverified = true
				continue
			if level < 1 or level > 100:
				any_unverified = true
				continue
			any_verified_free = true
			continue
		if FREE_METHODS.has(method):
			any_verified_free = true
			continue
		any_unverified = true
	if any_verified_free:
		return "free"
	if any_unverified:
		return "unverified"
	if any_tm:
		return "tm_locked"
	return "unverified"


static func _normalize_records(raw_records: Variant) -> Array[Dictionary]:
	var records: Array[Dictionary] = []
	if not (raw_records is Array):
		return records
	for raw: Variant in raw_records:
		if not (raw is Dictionary):
			continue
		var record: Dictionary = raw.duplicate(true)
		if not record.has("source"):
			record["source"] = "pokeapi_pokemon_moves_csv"
		for key in ["move", "method"]:
			if record.has(key):
				record[key] = String(record[key])
		if record.has("version"):
			record["version"] = String(record.version)
		if record.has("level"):
			record["level"] = int(record.level)
		records.append(record)
	return records


## 返回指定形态的免费、招式机锁定与待核招式池，以及每个招式的全部途径和出处。
static func pool_for(runtime_id: int) -> Dictionary:
	_ensure_loaded()
	if _pool_cache.has(runtime_id):
		var cached: Dictionary = _pool_cache[runtime_id]
		return cached.duplicate(true)
	var empty_result := {
		"runtime_id": runtime_id, "free": [], "ordered_free": [], "tm_locked": [],
		"unverified": [], "routes": {}, "entries": [], "version": "", "version_group_id": 0,
		"species_name": "", "reason": "缺少该形态的完整习得资料",
	}
	var raw_species: Variant = _species.get(str(runtime_id), {})
	if not (raw_species is Dictionary) or (raw_species as Dictionary).is_empty():
		_pool_cache[runtime_id] = empty_result
		return empty_result.duplicate(true)
	var species: Dictionary = raw_species
	var by_move: Dictionary = {}
	for record: Dictionary in _normalize_records(species.get("records", [])):
		var move_id := String(record.get("move", ""))
		if move_id.is_empty():
			continue
		if not by_move.has(move_id):
			by_move[move_id] = []
		var signature := "%s|%s|%s|%s" % [
			String(record.get("method", "")), str(record.get("level", "")),
			String(record.get("version", "")), str(record.get("invalid_level", "")),
		]
		var duplicate := false
		for existing: Dictionary in by_move[move_id]:
			var existing_signature := "%s|%s|%s|%s" % [
				String(existing.get("method", "")), str(existing.get("level", "")),
				String(existing.get("version", "")), str(existing.get("invalid_level", "")),
			]
			if existing_signature == signature:
				duplicate = true
				break
		if not duplicate:
			by_move[move_id].append(record)
	var free_moves: Array[String] = []
	var ordered_free: Array[String] = []
	var tm_locked: Array[String] = []
	var unverified: Array[String] = []
	var routes_out: Dictionary = {}
	var entries: Array[Dictionary] = []
	var level_candidates: Array[Dictionary] = []
	var other_free: Array[String] = []
	for move_id: String in by_move:
		var routes: Array = by_move[move_id]
		var classification := classify(routes)
		routes_out[move_id] = routes
		var max_level := 0
		var methods: Array[String] = []
		for route: Dictionary in routes:
			var method := String(route.get("method", ""))
			if not methods.has(method):
				methods.append(method)
			if method == "level" and classification == "free":
				max_level = maxi(max_level, int(route.get("level", 0)))
		var entry := {
			"id": move_id, "classification": classification,
			"methods": methods, "max_level": max_level, "routes": routes,
		}
		entries.append(entry)
		match classification:
			"free":
				free_moves.append(move_id)
				if max_level > 0:
					level_candidates.append({"id": move_id, "level": max_level})
				else:
					other_free.append(move_id)
			"tm_locked":
				tm_locked.append(move_id)
			_:
				unverified.append(move_id)
	free_moves.sort()
	tm_locked.sort()
	unverified.sort()
	other_free.sort()
	level_candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.level) != int(b.level):
			return int(a.level) > int(b.level)
		return String(a.id) < String(b.id))
	for item: Dictionary in level_candidates:
		ordered_free.append(String(item.id))
	for move_id: String in other_free:
		ordered_free.append(move_id)
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return String(a.id) < String(b.id))
	var result := {
		"runtime_id": runtime_id,
		"free": free_moves,
		"ordered_free": ordered_free,
		"tm_locked": tm_locked,
		"unverified": unverified,
		"routes": routes_out,
		"entries": entries,
		"version": String(species.get("version", "")),
		"version_group_id": int(species.get("version_group_id", 0)),
		"species_name": String(species.get("name", "")),
		"reason": "" if not free_moves.is_empty() else "本形态没有可核实的免费招式",
	}
	_pool_cache[runtime_id] = result
	return result.duplicate(true)


static func free_moves(runtime_id: int) -> Array[String]:
	var result: Array[String] = []
	for move_id: Variant in pool_for(runtime_id).get("free", []):
		result.append(String(move_id))
	return result


static func ordered_free(runtime_id: int) -> Array[String]:
	var result: Array[String] = []
	for move_id: Variant in pool_for(runtime_id).get("ordered_free", []):
		result.append(String(move_id))
	return result


static func routes_for(runtime_id: int, move_id: String) -> Array:
	var pool := pool_for(runtime_id)
	var routes: Variant = (pool.get("routes", {}) as Dictionary).get(move_id, [])
	return (routes as Array).duplicate(true) if routes is Array else []


static func classification_for(runtime_id: int, move_id: String) -> String:
	var pool := pool_for(runtime_id)
	if (pool.get("free", []) as Array).has(move_id):
		return "free"
	if (pool.get("tm_locked", []) as Array).has(move_id):
		return "tm_locked"
	if (pool.get("unverified", []) as Array).has(move_id):
		return "unverified"
	return "missing"


static func clear_cache() -> void:
	_pool_cache.clear()

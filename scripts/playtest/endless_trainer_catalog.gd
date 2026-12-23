extends RefCounted
## 无尽挑战 NPC 目录：合并既有登场动画对手与「历代训练家」静态立绘。
## 每局只由无尽挑战的独立 RNG 抽签，不触碰战斗、AI、队伍或正式档随机源。

const TrainerCatalog = preload("res://scripts/playtest/trainer_catalog.gd")

const CONFIG_PATH := "res://assets/trainers/endless/npcs.json"

static var _loaded := false
static var _entries: Array[Dictionary] = []
static var _by_id: Dictionary = {}
static var _by_person: Dictionary = {}
static var _person_order: Array[String] = []


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(CONFIG_PATH):
		push_error("无尽挑战训练家配置缺失：%s" % CONFIG_PATH)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CONFIG_PATH))
	if not parsed is Dictionary:
		push_error("无尽挑战训练家配置无法解析：%s" % CONFIG_PATH)
		return
	for raw: Variant in (parsed as Dictionary).get("assets", []):
		if not raw is Dictionary:
			continue
		var entry := TrainerCatalog._normalize(raw as Dictionary)
		if entry.is_empty():
			continue
		_entries.append(entry)
		var id := String(entry.id)
		_by_id[id] = entry
		var person_key := String(entry.person_key)
		if not _by_person.has(person_key):
			_by_person[person_key] = []
			_person_order.append(person_key)
		(_by_person[person_key] as Array).append(entry)


static func all() -> Array[Dictionary]:
	_ensure_loaded()
	return _entries.duplicate()


static func person_count() -> int:
	_ensure_loaded()
	return _person_order.size()


static func by_id(id: String) -> Dictionary:
	_ensure_loaded()
	return _by_id.get(id, {})


static func is_valid(entry: Dictionary) -> bool:
	_ensure_loaded()
	return TrainerCatalog.is_valid(entry)


## 等概率抽取一套可用 NPC 素材；previous_person_key 仅用于避免连续遇到同一人。
static func draw(rng: RandomNumberGenerator, previous_person_key := "", forced_id := "") -> Dictionary:
	_ensure_loaded()
	if not forced_id.is_empty():
		var forced: Dictionary = _by_id.get(forced_id, {})
		if is_valid(forced):
			return forced
		push_warning("指定的无尽挑战 NPC 素材无法加载：%s" % forced_id)
	var pool: Array[Dictionary] = []
	for entry: Dictionary in _entries:
		if String(entry.person_key) == previous_person_key and _person_order.size() > 1:
			continue
		if is_valid(entry):
			pool.append(entry)
	if pool.is_empty():
		for entry: Dictionary in _entries:
			if is_valid(entry):
				pool.append(entry)
	if pool.is_empty():
		return {}
	return pool[rng.randi_range(0, pool.size() - 1)]

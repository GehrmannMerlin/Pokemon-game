extends RefCounted
## 自由对战训练家登场素材目录与独立抽签源。
## 资料由 scripts/tools/build_trainer_entrance_assets.py 从候选表与归档 PNG 生成。
## 抽签只使用外部传入的 RandomNumberGenerator，不触碰全局 RNG、战斗 RNG 或队伍 RNG。

const CONFIG_PATH := "res://assets/trainers/entrance/trainers.json"
const PLAYER_ID := "Brendan"
const FALLBACK_ID := "CHAMPION_Steven"

static var _data: Dictionary = {}
static var _by_id: Dictionary = {}
static var _by_person: Dictionary = {}
static var _person_order: Array[String] = []
static var _player: Dictionary = {}
static var _textures: Dictionary = {}
static var _valid_cache: Dictionary = {}
static var _loaded := false


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(CONFIG_PATH):
		push_error("训练家登场配置缺失：%s" % CONFIG_PATH)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CONFIG_PATH))
	if not parsed is Dictionary:
		push_error("训练家登场配置无法解析：%s" % CONFIG_PATH)
		return
	_data = parsed as Dictionary
	_player = _normalize(_data.get("player", {}) as Dictionary)
	for raw: Variant in _data.get("assets", []):
		var entry := _normalize(raw as Dictionary)
		if entry.is_empty():
			continue
		_by_id[String(entry.id)] = entry
		var key := String(entry.person_key)
		if not _by_person.has(key):
			_by_person[key] = []
			_person_order.append(key)
		_by_person[key].append(entry)


static func _normalize(raw: Dictionary) -> Dictionary:
	if raw.is_empty():
		return {}
	var entry := raw.duplicate(true)
	entry["frame_size"] = Vector2i(int(raw.frame_size[0]), int(raw.frame_size[1]))
	entry["frame_count"] = int(raw.frame_count)
	entry["distinct_frames"] = int(raw.get("distinct_frames", raw.get("frame_count", 0)))
	entry["frame_bboxes"] = []
	for b: Variant in raw.get("frame_bboxes", []):
		entry.frame_bboxes.append(Rect2i(int(b[0]), int(b[1]), int(b[2]) - int(b[0]), int(b[3]) - int(b[1])))
	var bbox: Array = raw.bbox
	entry["bbox"] = Rect2i(int(bbox[0]), int(bbox[1]), int(bbox[2]) - int(bbox[0]), int(bbox[3]) - int(bbox[1]))
	var anchor: Array = raw.get("anchor_in_bbox", [0.0, 0.0])
	entry["anchor_in_bbox"] = Vector2(float(anchor[0]), float(anchor[1]))
	var foot: Array = raw.get("foot_anchor", [0.0, 0.0])
	entry["foot_anchor"] = Vector2(float(foot[0]), float(foot[1]))
	var throw_offset: Array = raw.get("throw_offset", [0.0, 0.0])
	entry["throw_offset"] = Vector2(float(throw_offset[0]), float(throw_offset[1]))
	entry["order"] = int(raw.get("order", 0))
	entry["action_duration"] = float(raw.get("action_duration", 1.1))
	entry["action_frame_count"] = int(raw.get("action_frame_count", int(raw.get("frame_count", 1))))
	entry["manual_override"] = String(raw.get("manual_override", ""))
	entry["banner_frame"] = int(raw.get("banner_frame", 0))
	entry["edge_frame"] = int(raw.get("edge_frame", 0))
	entry["action_start"] = int(raw.get("action_start", 0))
	entry["action_end"] = int(raw.get("action_end", int(raw.get("frame_count", 1)) - 1))
	entry["hold_frame"] = int(raw.get("hold_frame", int(raw.get("frame_count", 1)) - 1))
	entry["flip_h"] = bool(raw.get("flip_h", false))
	entry["world_scale"] = float(raw.get("world_scale", 1.0))
	entry["hold_seconds"] = float(raw.get("hold_seconds", 0.20))
	for key in ["id", "person_key", "name", "archive_name", "version", "source_path", "file"]:
		entry[key] = String(raw.get(key, ""))
	return entry


static func player() -> Dictionary:
	_ensure_loaded()
	return _player


static func all() -> Array[Dictionary]:
	_ensure_loaded()
	var result: Array[Dictionary] = []
	for key in _person_order:
		for entry: Dictionary in _by_person[key]:
			result.append(entry)
	return result


static func all_ids() -> Array[String]:
	_ensure_loaded()
	var result: Array[String] = []
	for key in _person_order:
		for entry: Dictionary in _by_person[key]:
			result.append(String(entry.id))
	return result


static func person_count() -> int:
	_ensure_loaded()
	return _person_order.size()


static func by_id(id: String) -> Dictionary:
	_ensure_loaded()
	if by_id_raw(id).is_empty():
		return {}
	return _by_id.get(id, {})


static func by_id_raw(id: String) -> Dictionary:
	return _by_id.get(id, {})


static func make_rng(seed_value: int = -1) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	return rng


static func texture_for(entry: Dictionary) -> Texture2D:
	if entry.is_empty():
		return null
	var path := String(entry.get("file", ""))
	if _textures.has(path):
		return _textures[path]
	var texture: Texture2D = null
	if ResourceLoader.exists(path, "Texture2D"):
		texture = load(path) as Texture2D
	_textures[path] = texture
	return texture


static func is_valid(entry: Dictionary) -> bool:
	if entry.is_empty():
		return false
	var id := String(entry.get("id", ""))
	if _valid_cache.has(id):
		return bool(_valid_cache[id])
	var texture := texture_for(entry)
	var fs: Vector2i = entry.get("frame_size", Vector2i.ZERO)
	var count := int(entry.get("frame_count", 0))
	var ok := texture != null and count > 0 and fs.x > 0 and fs.y > 0 \
		and texture.get_width() == fs.x * count and texture.get_height() == fs.y
	_valid_cache[id] = ok
	return ok


static func atlas_for_frame(entry: Dictionary, frame_index: int, cropped := true) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = texture_for(entry)
	var fs: Vector2i = entry.get("frame_size", Vector2i.ZERO)
	var count := int(entry.get("frame_count", 1))
	var index := clampi(frame_index, 0, count - 1)
	if cropped:
		var bbox: Rect2i = entry.get("bbox", Rect2i(0, 0, fs.x, fs.y))
		atlas.region = Rect2(index * fs.x + bbox.position.x, bbox.position.y, bbox.size.x, bbox.size.y)
	else:
		atlas.region = Rect2(index * fs.x, 0, fs.x, fs.y)
	return atlas


static func banner_texture(entry: Dictionary) -> AtlasTexture:
	return atlas_for_frame(entry, int(entry.get("banner_frame", 0)), true)


static func edge_texture(entry: Dictionary) -> AtlasTexture:
	return atlas_for_frame(entry, int(entry.get("edge_frame", 0)), true)


static func animation_frame(entry: Dictionary, elapsed: float, duration: float) -> int:
	var start := int(entry.get("action_start", 0))
	var end := int(entry.get("action_end", start))
	var count := end - start + 1
	if count <= 1 or elapsed <= 0.0 or duration <= 0.0:
		return start
	if elapsed >= duration:
		return end
	var offset := clampi(int(floor(elapsed / duration * count + 0.000001)), 0, count - 1)
	return start + offset


## 等概率抽取人物，再等概率抽取该人物的造型；同一人物不同造型共享人物权重。
## previous_person_key 用于再战避开上一人物。forced_id 用于固定素材验收。
static func draw(rng: RandomNumberGenerator, previous_person_key := "", forced_id := "") -> Dictionary:
	_ensure_loaded()
	if not forced_id.is_empty():
		var forced: Dictionary = _by_id.get(forced_id, {})
		if is_valid(forced):
			return forced
		push_warning("指定的训练家素材无法加载，改从有效池抽取：%s" % forced_id)

	var people: Array[String] = []
	for key in _person_order:
		if key == previous_person_key and _person_order.size() > 1:
			continue
		for entry: Dictionary in _by_person[key]:
			if is_valid(entry):
				people.append(key)
				break
	if people.is_empty():
		# Previous exclusion is a preference, never a dead end.
		for key in _person_order:
			for entry: Dictionary in _by_person[key]:
				if is_valid(entry):
					people.append(key)
					break
	if people.is_empty():
		var fallback: Dictionary = _by_id.get(FALLBACK_ID, {})
		if not fallback.is_empty():
			return fallback
		return _player

	var guard := 0
	while guard < people.size() * 2:
		guard += 1
		var key: String = people[rng.randi_range(0, people.size() - 1)]
		var styles: Array = []
		for entry: Dictionary in _by_person[key]:
			if is_valid(entry):
				styles.append(entry)
		if styles.is_empty():
			people.erase(key)
			if people.is_empty():
				break
			continue
		# 造型抽取失败时剔除该造型并在同一人物内重抽。
		while not styles.is_empty():
			var picked: Dictionary = styles[rng.randi_range(0, styles.size() - 1)]
			if is_valid(picked):
				return picked
			styles.erase(picked)
		people.erase(key)
	var fallback: Dictionary = _by_id.get(FALLBACK_ID, {})
	if is_valid(fallback):
		return fallback
	for entry: Dictionary in all():
		if is_valid(entry):
			return entry
	return _player

extends RefCounted
## 场边训练家侧身行走图目录。仅从运行时副本加载，供 Battle 在非登场／非换人时显示。

const CONFIG_PATH := "res://assets/trainers/battle_field/map_sprites.json"

static var _loaded := false
static var _by_name: Dictionary = {}
static var _textures: Dictionary = {}


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(CONFIG_PATH):
		push_error("场边训练家行走图配置缺失：%s" % CONFIG_PATH)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CONFIG_PATH))
	if not parsed is Dictionary:
		push_error("场边训练家行走图配置无法解析：%s" % CONFIG_PATH)
		return
	var data: Dictionary = parsed as Dictionary
	var world_height := float(data.get("world_height", 170.0))
	for raw: Variant in data.get("entries", []):
		if not raw is Dictionary:
			continue
		var item: Dictionary = raw as Dictionary
		var frame: Array = item.get("frame_size", [])
		var bbox: Array = item.get("bbox", [])
		var foot: Array = item.get("foot_anchor", [])
		if frame.size() != 2 or bbox.size() != 4 or foot.size() != 2:
			continue
		var entry := item.duplicate(true)
		entry["frame_size"] = Vector2(float(frame[0]), float(frame[1]))
		entry["bbox"] = Rect2i(int(bbox[0]), int(bbox[1]), int(bbox[2]) - int(bbox[0]), int(bbox[3]) - int(bbox[1]))
		entry["foot_anchor"] = Vector2(float(foot[0]), float(foot[1]))
		entry["world_height"] = world_height
		entry["pixel_size"] = world_height / maxf(1.0, float(frame[1]))
		_by_name[String(entry.get("name", ""))] = entry


static func _texture_for(entry: Dictionary) -> Texture2D:
	var name_key := String(entry.get("name", ""))
	if _textures.has(name_key):
		return _textures[name_key] as Texture2D
	var path := String(entry.get("file", ""))
	var texture: Texture2D = null
	if ResourceLoader.exists(path, "Texture2D"):
		texture = load(path) as Texture2D
	_textures[name_key] = texture
	return texture


static func count() -> int:
	_ensure_loaded()
	return _by_name.size()


## 按训练家档案的中文显示名匹配；缺失时返回空字典，战斗保留原立绘回退。
static func for_profile(profile: Dictionary) -> Dictionary:
	_ensure_loaded()
	var entry: Dictionary = _by_name.get(String(profile.get("name", "")), {})
	if entry.is_empty():
		return {}
	var texture := _texture_for(entry)
	if texture == null:
		return {}
	var result := entry.duplicate()
	result["texture"] = texture
	return result


static func names() -> Array[String]:
	_ensure_loaded()
	var result: Array[String] = []
	for key: String in _by_name:
		result.append(key)
	return result

extends RefCounted
## 精灵头像与战斗立绘路径解析。供初始选择、伙伴报告与大厅共用。

const Catalog = preload("res://scripts/save/initial_catalog.gd")

const SPRITE_ROOTS := ["hoenn", "starters", "kanto", "johto", "sinnoh", "evolutions"]
static var _cache := {}


static func _stem_for(species: Dictionary, runtime_id: int) -> String:
	var stem := String(species.get("asset_stem", ""))
	if not stem.is_empty():
		return stem
	return "%04d" % int(species.get("id", runtime_id))


static func portrait_path(runtime_id: int) -> String:
	var species := Catalog.species_for(runtime_id)
	if species.is_empty():
		return ""
	var stem := _stem_for(species, runtime_id)
	var path := "res://assets/pokemon/portraits/%s.png" % stem
	if ResourceLoader.exists(path):
		return path
	path = "res://assets/pokemon/portraits/%04d.png" % int(species.get("id", runtime_id))
	return path if ResourceLoader.exists(path) else ""


static func sprite_path(runtime_id: int) -> String:
	if _cache.has(runtime_id):
		return String(_cache[runtime_id])
	var species := Catalog.species_for(runtime_id)
	var found := ""
	if not species.is_empty():
		var stem := _stem_for(species, runtime_id)
		var candidates: Array[String] = []
		if stem.contains("-shiny"):
			candidates.append("res://assets/pokemon/sprites/0497-pmd/shiny/idle.png")
		var id_text := "%04d" % int(species.get("id", runtime_id))
		for root: String in SPRITE_ROOTS:
			candidates.append("res://assets/pokemon/sprites/%s/%s/combat-idle.png" % [root, id_text])
		for path: String in candidates:
			if ResourceLoader.exists(path):
				found = path
				break
	_cache[runtime_id] = found
	return found


static func portrait_texture(runtime_id: int) -> Texture2D:
	var path := portrait_path(runtime_id)
	return load(path) as Texture2D if not path.is_empty() and ResourceLoader.exists(path) else null


static func sprite_texture(runtime_id: int) -> Texture2D:
	var path := sprite_path(runtime_id)
	return load(path) as Texture2D if not path.is_empty() and ResourceLoader.exists(path) else null


static func member_view(uid: String, individual: Dictionary) -> Dictionary:
	var runtime := int(individual.get("species_id", 0))
	var species := Catalog.species_for(runtime)
	return {
		"uid": uid, "id": uid, "dex": "%04d" % int(species.get("id", runtime)),
		"runtime_id": runtime, "name": String(species.get("name", "未知")),
		"level": int(individual.get("level", Catalog.INITIAL_LEVEL)),
		"portrait": portrait_path(runtime), "sprite": sprite_path(runtime),
		"ability_id": int(individual.get("ability_id", 0)),
		"ability_label": String(individual.get("ability_label", "")),
		"ability_slot": String(individual.get("ability_slot", "")),
		"gender": String(individual.get("gender", "")),
		"gender_status": String(individual.get("gender_status", "")),
		"nature": String(individual.get("nature", "hardy")),
	}

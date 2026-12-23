extends RefCounted
## 正式存档服务：对战唯一档、创建草稿、领取事务、三个剧情槽与共享设置。
## 所有写入走临时档校验、备份轮换与回读；UI 只能通过本服务读写。

signal saved(scope: String)

const Store = preload("res://scripts/save/save_store.gd")
const Catalog = preload("res://scripts/save/initial_catalog.gd")
const Profiles = preload("res://scripts/save/trainer_profiles.gd")
const Roster = preload("res://scripts/playtest/roster.gd")
const Training = preload("res://scripts/training_stats.gd")
const Gender = preload("res://scripts/pokemon_gender.gd")

const SCHEMA_VERSION := 1
const GENERATION_VERSION := 1
const BATTLE_PATH := "battle/player_save.json"
const DRAFT_PATH := "battle/creation_draft.json"
const CLAIM_PATH := "battle/initial_claim.json"
const STORY_PATHS := {
	"slot_01": "story/slot_01.json",
	"slot_02": "story/slot_02.json",
	"slot_03": "story/slot_03.json",
}
const STORY_SLOTS := ["slot_01", "slot_02", "slot_03"]
const SETTINGS_PATH := "settings/settings.cfg"
const LEGACY_CHECKPOINT := "town_position.cfg"
const DEFAULTS := {
	"trainer_level": 1,
	"trainer_experience": 0,
	"coins": 0,
	"tickets": 0,
	"initial_member_count": 6,
	"initial_level": 50,
	"nickname_min": 1,
	"nickname_max": 10,
}

var store: Store
var _claim_in_progress := false


func _init(root_dir: String = "user://") -> void:
	store = Store.new(root_dir)


func set_root(root_dir: String) -> void:
	store.set_root(root_dir)


func root_dir() -> String:
	return store.root_dir


# ── 会话锁 ───────────────────────────────────────────────
func acquire_session_lock() -> bool:
	return store.acquire_lock("battle")


func release_session_lock() -> void:
	store.release_lock()


func is_lock_held() -> bool:
	return store.is_lock_held()


func is_locked_by_other() -> bool:
	if is_lock_held():
		return false
	var lock_dir := store.lock_path("battle")
	if not DirAccess.dir_exists_absolute(lock_dir):
		return false
	return not store._lock_is_stale(lock_dir)


# ── 启动检查 ─────────────────────────────────────────────
func _inspect_battle() -> Dictionary:
	return store.inspect_artifact(BATTLE_PATH, Callable(self, "validate_battle"), "battle_player", "")


func _inspect_claim() -> Dictionary:
	return store.inspect_artifact(CLAIM_PATH, Callable(self, "validate_claim"), "initial_claim", "")


func _inspect_draft() -> Dictionary:
	return store.inspect_artifact(DRAFT_PATH, Callable(self, "validate_draft"), "creation_draft", "")


func _has_battle_trace() -> bool:
	for suffix in ["", Store.TMP_SUFFIX, Store.BAK_SUFFIX, Store.PREV_SUFFIX, ".corrupt"]:
		if FileAccess.file_exists(store.path_of(BATTLE_PATH + suffix)):
			return true
	return false


func _has_claim_trace() -> bool:
	for suffix in ["", Store.TMP_SUFFIX, Store.BAK_SUFFIX, Store.PREV_SUFFIX, ".corrupt"]:
		if FileAccess.file_exists(store.path_of(CLAIM_PATH + suffix)):
			return true
	return false


func inspect_startup() -> Dictionary:
	var result := {"state": "onboarding", "message": "", "backup_time": 0, "paths": {
		"battle": store.path_of(BATTLE_PATH), "draft": store.path_of(DRAFT_PATH),
		"claim": store.path_of(CLAIM_PATH)}}
	var battle := _inspect_battle()
	result["battle_state"] = int(battle.get("state", Store.State.EMPTY))
	result["battle_inspect"] = battle
	match int(battle.get("state", Store.State.EMPTY)):
		Store.State.IO_ERROR:
			result.state = "io_error"
			result.message = "存档读写失败，请检查权限或磁盘空间"
			return result
		Store.State.VERSION_TOO_HIGH:
			result.state = "version_too_high"
			result.message = "存档版本高于当前游戏支持的版本"
			return result
		Store.State.RECOVERABLE:
			result.state = "recoverable"
			result.source = String(battle.get("source", "backup"))
			result.backup_time = int(battle.get("backup_time", 0))
			result.message = "正式档损坏，可使用已验证的备份恢复"
			result.backup_data = battle.get("data", {})
			return result
		Store.State.CORRUPTED:
			result.state = "corrupted"
			result.message = String(battle.get("message", "正式档损坏且没有可用备份"))
			return result
		Store.State.VALID:
			result.state = "ready"
			result.save = battle.get("data", {})
			result.backup_time = store.modified_time(BATTLE_PATH + Store.BAK_SUFFIX)
			return result
	# 没有有效主档。
	var claim := _inspect_claim()
	result["claim_state"] = int(claim.get("state", Store.State.EMPTY))
	match int(claim.get("state", Store.State.EMPTY)):
		Store.State.IO_ERROR:
			result.state = "io_error"
			result.message = "领取记录读写失败，请稍后重试"
			return result
		Store.State.VALID, Store.State.RECOVERABLE:
			result.state = "resume_claim"
			result.message = "检测到已确认但尚未完成的领取"
			return result
		Store.State.VERSION_TOO_HIGH:
			result.state = "version_too_high"
			result.message = "领取记录版本高于当前游戏支持的版本"
			return result
		Store.State.CORRUPTED:
			result.state = "corrupted"
			result.message = "领取记录损坏，无法确认领取状态"
			return result
	# 已有主档/备份/临时档痕迹但无法验证：禁止落入新建。
	if _has_battle_trace():
		result.state = "corrupted"
		result.message = "存在无法验证的正式档文件，已停止新建流程"
		return result
	var draft := _inspect_draft()
	result["draft_state"] = int(draft.get("state", Store.State.EMPTY))
	match int(draft.get("state", Store.State.EMPTY)):
		Store.State.VALID, Store.State.RECOVERABLE:
			result.state = "draft_only"
			result.draft = draft.get("data", {})
			result.message = "发现未完成的创建草稿"
		Store.State.IO_ERROR:
			result.state = "io_error"
			result.message = "创建草稿读写失败，请稍后重试"
	return result


# ── 校验 ────────────────────────────────────────────────
static func _is_int(value: Variant) -> bool:
	if typeof(value) == TYPE_INT:
		return true
	if typeof(value) == TYPE_FLOAT:
		return is_finite(value) and value == floor(value)
	return false


static func _is_str(value: Variant) -> bool:
	return typeof(value) == TYPE_STRING


static func _validate_nickname(raw: String) -> Dictionary:
	var value := raw.strip_edges()
	if value.is_empty():
		return {"ok": false, "message": "昵称不能为空"}
	if value.length() < int(DEFAULTS.nickname_min) or value.length() > int(DEFAULTS.nickname_max):
		return {"ok": false, "message": "昵称长度需为 1–10 个字符  （当前 %d）" % value.length()}
	for index in value.length():
		var code := value.unicode_at(index)
		if code < 32 or code == 127:
			return {"ok": false, "message": "昵称不能包含换行或控制字符"}
	return {"ok": true, "value": value, "message": ""}


static func _valid_iso(value: Variant) -> bool:
	return _is_str(value) and not String(value).is_empty()


static func _check_header(data: Dictionary, kind: String, expected_kind: String,
		expected_slot: String, slot_required: bool) -> Dictionary:
	if not data.has("schema_version") or not _is_int(data.schema_version):
		return {"ok": false, "code": "corrupted", "message": "缺少存档版本"}
	var version := int(data.schema_version)
	if version > SCHEMA_VERSION:
		return {"ok": false, "code": "version_too_high", "message": "存档版本过高  %d" % version}
	if version < 1:
		return {"ok": false, "code": "corrupted", "message": "存档版本无效"}
	if String(data.get("kind", "")) != kind:
		return {"ok": false, "code": "corrupted", "message": "存档类型不匹配"}
	if not expected_kind.is_empty() and kind != expected_kind:
		return {"ok": false, "code": "corrupted", "message": "存档类型不匹配"}
	if not _is_str(data.get("save_id", null)) or String(data.get("save_id", "")).is_empty():
		return {"ok": false, "code": "corrupted", "message": "缺少存档 ID"}
	if not _is_int(data.get("revision", null)) or int(data.get("revision", 0)) < 1:
		return {"ok": false, "code": "corrupted", "message": "存档修订号无效"}
	if not _valid_iso(data.get("created_at", null)) or not _valid_iso(data.get("updated_at", null)):
		return {"ok": false, "code": "corrupted", "message": "存档时间无效"}
	if slot_required:
		var slot := String(data.get("slot_id", ""))
		if not STORY_PATHS.has(slot):
			return {"ok": false, "code": "corrupted", "message": "剧情档位无效"}
		if not expected_slot.is_empty() and slot != expected_slot:
			return {"ok": false, "code": "corrupted", "message": "剧情档位与文件不匹配"}
	return {"ok": true}


static func _validate_trainer(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {"ok": false, "message": "缺少训练家资料"}
	var trainer: Dictionary = raw
	if not _is_str(trainer.get("id", null)) or String(trainer.get("id", "")).is_empty():
		return {"ok": false, "message": "缺少训练家 ID"}
	if not _is_str(trainer.get("nickname", null)):
		return {"ok": false, "message": "缺少训练家昵称"}
	var nick := _validate_nickname(String(trainer.nickname))
	if not bool(nick.ok):
		return {"ok": false, "message": String(nick.message)}
	var char_id := String(trainer.get("character_id", ""))
	var outfit_id := String(trainer.get("outfit_id", ""))
	if not Profiles.has_character(char_id) or not Profiles.has_outfit(char_id, outfit_id):
		return {"ok": false, "message": "训练家形象无效"}
	if not _is_int(trainer.get("level", null)) or int(trainer.level) < 1 or int(trainer.level) > 100:
		return {"ok": false, "message": "训练家等级无效"}
	if not _is_int(trainer.get("experience", null)) or int(trainer.experience) < 0:
		return {"ok": false, "message": "训练家经验无效"}
	var out := trainer.duplicate(true)
	out["id"] = String(trainer.id)
	out["nickname"] = String(nick.value)
	out["character_id"] = char_id
	out["outfit_id"] = outfit_id
	out["level"] = int(trainer.level)
	out["experience"] = int(trainer.experience)
	return {"ok": true, "trainer": out}


static func _validate_iv_array(raw: Variant, max_value: int) -> bool:
	if not (raw is Array) or (raw as Array).size() != 6:
		return false
	for value: Variant in raw:
		if not _is_int(value) or int(value) < 0 or int(value) > max_value:
			return false
	return true


## 权威配招校验：已装备必须是当前形态免费池的有序子集，且 1–4 招不重复。
static func validate_loadout(runtime_id: int, equipped: Variant) -> Dictionary:
	return Catalog.validate_loadout(runtime_id, equipped)


static func _validate_individual(key: String, raw: Variant, trainer_id: String) -> Dictionary:
	if not (raw is Dictionary):
		return {"ok": false, "message": "精灵记录格式错误"}
	var ind: Dictionary = raw.duplicate(true)
	if String(ind.get("uid", "")) != key or key.is_empty():
		return {"ok": false, "message": "精灵 UID 与持有关系不匹配"}
	if not _is_int(ind.get("species_id", null)):
		return {"ok": false, "message": "缺少精灵种类"}
	var runtime := int(ind.species_id)
	var species := Catalog.species_for(runtime)
	if species.is_empty():
		return {"ok": false, "code": "mapping_incompatible", "message": "精灵目录映射已变化，无法验证 UID %s" % key}
	var form_raw: Variant = ind.get("form_key", "0")
	var form_key := str(form_raw)
	if form_key == "0.0":
		form_key = "0"
	if form_key != "0" or int(species.get("form", 0)) != 0:
		return {"ok": false, "message": "精灵形态键无效"}
	ind["form_key"] = form_key
	ind["dex_id"] = int(species.get("id", runtime))
	if not _is_str(ind.get("owner_trainer_id", null)) or String(ind.owner_trainer_id) != trainer_id:
		return {"ok": false, "message": "精灵所属训练家不匹配"}
	if not (ind.get("first_encounter", null) is Dictionary):
		return {"ok": false, "message": "缺少初遇记录"}
	var encounter: Dictionary = ind.first_encounter
	if not _is_str(encounter.get("source", null)) or not _is_int(encounter.get("level", null)) \
			or int(encounter.level) < 1 or int(encounter.level) > 100 \
			or not _is_str(encounter.get("map_id", null)) or not _is_str(encounter.get("place", null)):
		return {"ok": false, "message": "初遇记录无效"}
	var growth := String(species.get("growth_group", ""))
	if not _is_int(ind.get("experience", null)) or int(ind.experience) < 0:
		return {"ok": false, "message": "精灵经验无效"}
	var expected_level := level_for_experience(int(ind.experience), growth)
	if not _is_int(ind.get("level", null)) or int(ind.level) != expected_level:
		return {"ok": false, "message": "精灵等级与累计经验不一致"}
	ind["level"] = expected_level
	ind["experience"] = int(ind.experience)
	ind["growth_group"] = growth
	var ability_id := int(ind.get("ability_id", 0)) if _is_int(ind.get("ability_id", null)) else 0
	var ability_slot := String(ind.get("ability_slot", ""))
	var ability_ok := false
	for option: Dictionary in Catalog.ability_options(species):
		if int(option.id) == ability_id and String(option.slot) == ability_slot:
			ability_ok = true
			ind["ability_label"] = String(option.label)
			break
	if not ability_ok:
		return {"ok": false, "message": "精灵特性不适用于该形态"}
	ind["ability_id"] = ability_id
	ind["ability_slot"] = ability_slot
	var nature := String(ind.get("nature", ""))
	if not Training.NATURES.has(StringName(nature)):
		return {"ok": false, "message": "精灵性格无效"}
	ind["nature"] = nature
	var mint := String(ind.get("mint_nature", ""))
	if not mint.is_empty() and not Training.NATURES.has(StringName(mint)):
		return {"ok": false, "message": "薄荷性格无效"}
	ind["mint_nature"] = mint
	if not _validate_iv_array(ind.get("ivs", null), 31):
		return {"ok": false, "message": "个体值无效"}
	var crown_raw: Variant = ind.get("iv_crowns", [0, 0, 0, 0, 0, 0])
	if not _validate_iv_array(crown_raw, 31):
		return {"ok": false, "message": "王冠修正无效"}
	ind["iv_crowns"] = crown_raw.duplicate()
	var evs_raw: Variant = ind.get("evs", null)
	if not _validate_iv_array(evs_raw, 252):
		return {"ok": false, "message": "努力值无效"}
	var ev_total := 0
	for value: Variant in evs_raw:
		ev_total += int(value)
	if ev_total > 510:
		return {"ok": false, "message": "努力值总和超过上限"}
	ind["ivs"] = ind.ivs.duplicate()
	ind["evs"] = evs_raw.duplicate()
	var gender := Gender.canonical(ind.get("gender", null))
	var gender_status := String(ind.get("gender_status", ""))
	if gender_status == Gender.STATUS_CONFIRMED:
		if not Gender.is_valid_for(runtime, gender):
			return {"ok": false, "message": "精灵性别与种族资料不符"}
	elif gender_status.is_empty() or gender_status == Gender.STATUS_PENDING \
			or not ind.has("gender") or not ind.has("gender_status"):
		# 旧档的未收录种族或更早版本记录：按 UID 的稳定摘要补齐，随后转成已确认。
		gender = Gender.repair_legacy(runtime, key, gender)
		if not Gender.is_valid_for(runtime, gender):
			return {"ok": false, "message": "该种族的性别资料无法补全"}
		gender_status = Gender.STATUS_CONFIRMED
	else:
		return {"ok": false, "message": "性别核对状态无效"}
	ind["gender"] = gender
	ind["gender_status"] = gender_status
	var moves_raw: Variant = ind.get("moves", null)
	if not (moves_raw is Dictionary):
		return {"ok": false, "message": "缺少招式记录"}
	var equipped_raw: Variant = moves_raw.get("equipped", null)
	if not (equipped_raw is Array):
		return {"ok": false, "message": "招式记录格式错误"}
	var loadout := validate_loadout(runtime, equipped_raw)
	if not bool(loadout.get("ok", false)):
		return {"ok": false, "message": String(loadout.get("message", "已装备招式无效"))}
	ind["moves"] = {
		"learned": (loadout.learned as Array).duplicate(),
		"equipped": (loadout.equipped as Array).duplicate(),
	}
	ind["held_item"] = String(ind.get("held_item", ""))
	ind["created_at"] = String(ind.get("created_at", ""))
	return {"ok": true, "individual": ind}


static func level_for_experience(experience: int, growth_group: String) -> int:
	var level := 1
	for candidate in range(2, 101):
		if experience >= Roster.experience_at(candidate, growth_group):
			level = candidate
		else:
			break
	return level


func validate_battle(data: Dictionary, expected_kind: String = "", expected_slot: String = "") -> Dictionary:
	var header := _check_header(data, "battle_player", expected_kind, expected_slot, false)
	if not bool(header.ok):
		return header
	var out := data.duplicate(true)
	out["save_id"] = String(data.save_id)
	out["revision"] = int(data.revision)
	out["schema_version"] = int(data.schema_version)
	if not (data.get("trainer", null) is Dictionary):
		return {"ok": false, "code": "corrupted", "message": "缺少训练家资料"}
	var trainer_check := _validate_trainer(data.trainer)
	if not bool(trainer_check.ok):
		return {"ok": false, "code": "corrupted", "message": String(trainer_check.message)}
	out["trainer"] = trainer_check.trainer
	var trainer_id := String(out.trainer.id)
	var claim_raw: Variant = data.get("initial_claim", null)
	if not (claim_raw is Dictionary):
		return {"ok": false, "code": "corrupted", "message": "缺少领取凭据"}
	var claim: Dictionary = (claim_raw as Dictionary).duplicate(true)
	if claim.get("claimed", null) != true:
		return {"ok": false, "code": "corrupted", "message": "领取凭据无效"}
	for field in ["transaction_id", "claimed_at"]:
		if not _is_str(claim.get(field, null)) or String(claim.get(field, "")).is_empty():
			return {"ok": false, "code": "corrupted", "message": "领取凭据缺少 %s" % field}
	var uid_raw: Variant = claim.get("uid_list", null)
	if not (uid_raw is Array) or (uid_raw as Array).size() != int(DEFAULTS.initial_member_count):
		return {"ok": false, "code": "corrupted", "message": "领取凭据的成员数量无效"}
	var uid_list: Array[String] = []
	for uid: Variant in uid_raw:
		if not _is_str(uid) or String(uid).is_empty() or uid_list.has(String(uid)):
			return {"ok": false, "code": "corrupted", "message": "领取凭据 UID 重复或无效"}
		uid_list.append(String(uid))
	claim["uid_list"] = uid_list
	claim["claimed"] = true
	if claim.has("seed"):
		claim["seed"] = str(claim.seed)
	claim["generation_version"] = int(claim.get("generation_version", 1))
	claim["random_source"] = String(claim.get("random_source", "standard"))
	out["initial_claim"] = claim
	var collection_raw: Variant = data.get("collection", null)
	if not (collection_raw is Dictionary):
		return {"ok": false, "code": "corrupted", "message": "缺少精灵持有记录"}
	var collection := {}
	for uid: String in uid_list:
		if not collection_raw.has(uid):
			return {"ok": false, "code": "corrupted", "message": "领取成员不在持有记录中  %s" % uid}
		var checked := _validate_individual(uid, collection_raw[uid], trainer_id)
		if not bool(checked.ok):
			return {"ok": false, "code": String(checked.get("code", "corrupted")),
				"message": String(checked.get("message", "精灵记录无效"))}
		collection[uid] = checked.individual
	for key: Variant in collection_raw:
		if not uid_list.has(String(key)):
			return {"ok": false, "code": "corrupted", "message": "存在凭据之外的精灵记录"}
	out["collection"] = collection
	var party_raw: Variant = data.get("party", null)
	if not (party_raw is Dictionary):
		return {"ok": false, "code": "corrupted", "message": "缺少编队记录"}
	var order_raw: Variant = party_raw.get("order", null)
	if not (order_raw is Array) or (order_raw as Array).size() < 1 or (order_raw as Array).size() > 6:
		return {"ok": false, "code": "corrupted", "message": "编队成员数量无效"}
	var order: Array[String] = []
	for uid: Variant in order_raw:
		if not _is_str(uid) or not collection.has(String(uid)) or order.has(String(uid)):
			return {"ok": false, "code": "corrupted", "message": "编队成员重复或未持有"}
		order.append(String(uid))
	var lead_uid := String(party_raw.get("lead_uid", ""))
	if not order.has(lead_uid):
		return {"ok": false, "code": "corrupted", "message": "首发不在当前编队"}
	out["party"] = {"order": order, "lead_uid": lead_uid}
	var dex_raw: Variant = data.get("pokedex_obtained", [])
	if not (dex_raw is Array):
		return {"ok": false, "code": "corrupted", "message": "图鉴记录无效"}
	out["pokedex_obtained"] = dex_raw.duplicate()
	var wallet_raw: Variant = data.get("wallet", null)
	if not (wallet_raw is Dictionary) or not _is_int(wallet_raw.get("coins", null)) \
			or not _is_int(wallet_raw.get("tickets", null)) \
			or int(wallet_raw.coins) < 0 or int(wallet_raw.tickets) < 0:
		return {"ok": false, "code": "corrupted", "message": "资产记录无效"}
	out["wallet"] = {"coins": int(wallet_raw.coins), "tickets": int(wallet_raw.tickets)}
	var bag_raw: Variant = data.get("bag", null)
	if not (bag_raw is Dictionary):
		return {"ok": false, "code": "corrupted", "message": "背包记录无效"}
	out["bag"] = bag_raw.duplicate(true)
	var record_raw: Variant = data.get("record", null)
	if not (record_raw is Dictionary):
		return {"ok": false, "code": "corrupted", "message": "战绩记录无效"}
	for key in ["battles", "wins", "losses"]:
		if not _is_int(record_raw.get(key, 0)) or int(record_raw.get(key, 0)) < 0:
			return {"ok": false, "code": "corrupted", "message": "战绩字段无效"}
	out["record"] = {"battles": int(record_raw.get("battles", 0)),
		"wins": int(record_raw.get("wins", 0)), "losses": int(record_raw.get("losses", 0))}
	out["progress"] = (data.get("progress", {}) as Dictionary).duplicate(true) if data.get("progress", {}) is Dictionary else {}
	return {"ok": true, "data": out}


static func _validate_story_progress(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {"ok": false, "message": "缺少剧情进度"}
	var progress: Dictionary = raw
	if not _is_str(progress.get("map_id", null)) or String(progress.map_id).is_empty():
		return {"ok": false, "message": "剧情地图 ID 无效"}
	var cell := _validate_pair(progress.get("cell", null))
	var facing := _validate_pair(progress.get("facing", null))
	if cell.is_empty() or facing.is_empty():
		return {"ok": false, "message": "剧情坐标或朝向无效"}
	var returns: Array = []
	var returns_raw: Variant = progress.get("return_stack", [])
	if not (returns_raw is Array) or (returns_raw as Array).size() > 32:
		return {"ok": false, "message": "返回栈无效"}
	for raw_item: Variant in returns_raw:
		if not (raw_item is Dictionary):
			return {"ok": false, "message": "返回栈条目无效"}
		var item_cell := _validate_pair(raw_item.get("cell", null))
		var item_facing := _validate_pair(raw_item.get("facing", null))
		if not _is_str(raw_item.get("map_id", null)) or item_cell.is_empty() or item_facing.is_empty():
			return {"ok": false, "message": "返回栈条目无效"}
		returns.append({"map_id": String(raw_item.map_id), "cell": item_cell, "facing": item_facing})
	var flags: Dictionary = progress.get("flags", {}) if progress.get("flags", {}) is Dictionary else {}
	var game_time := float(progress.get("game_time", 0.0))
	if not is_finite(game_time) or game_time < 0.0:
		return {"ok": false, "message": "游玩时间无效"}
	var out := progress.duplicate(true)
	out["map_id"] = String(progress.map_id)
	out["cell"] = cell
	out["facing"] = facing
	out["return_stack"] = returns
	out["flags"] = flags.duplicate(true)
	out["game_time"] = game_time
	if progress.has("imported_from"):
		out["imported_from"] = String(progress.imported_from)
	return {"ok": true, "progress": out}


static func _validate_pair(raw: Variant) -> Array[int]:
	if not (raw is Array) or (raw as Array).size() != 2:
		return []
	var result: Array[int] = []
	for value: Variant in raw:
		if not _is_int(value):
			return []
		result.append(int(value))
	return result


func validate_story(data: Dictionary, expected_kind: String = "", expected_slot: String = "") -> Dictionary:
	var header := _check_header(data, "story_slot", expected_kind, expected_slot, true)
	if not bool(header.ok):
		return header
	var out := data.duplicate(true)
	out["slot_id"] = String(data.slot_id)
	out["revision"] = int(data.revision)
	out["schema_version"] = int(data.schema_version)
	if not (data.get("trainer", null) is Dictionary):
		return {"ok": false, "code": "corrupted", "message": "缺少剧情训练家资料"}
	var trainer_check := _validate_trainer(data.trainer)
	if not bool(trainer_check.ok):
		return {"ok": false, "code": "corrupted", "message": String(trainer_check.message)}
	out["trainer"] = trainer_check.trainer
	var progress_check := _validate_story_progress(data.get("progress", null))
	if not bool(progress_check.ok):
		return {"ok": false, "code": "corrupted", "message": String(progress_check.message)}
	out["progress"] = progress_check.progress
	if not (data.get("collection", {}) is Dictionary):
		return {"ok": false, "code": "corrupted", "message": "剧情精灵记录无效"}
	out["collection"] = (data.get("collection", {}) as Dictionary).duplicate(true)
	var party_raw: Variant = data.get("party", {"order": [], "lead_uid": ""})
	if not (party_raw is Dictionary) or not (party_raw.get("order", []) is Array):
		return {"ok": false, "code": "corrupted", "message": "剧情编队记录无效"}
	var order: Array[String] = []
	for uid: Variant in party_raw.get("order", []):
		if not _is_str(uid):
			return {"ok": false, "code": "corrupted", "message": "剧情编队成员无效"}
		order.append(String(uid))
	var lead := String(party_raw.get("lead_uid", ""))
	if not lead.is_empty() and not order.has(lead):
		return {"ok": false, "code": "corrupted", "message": "剧情首发不在编队"}
	out["party"] = {"order": order, "lead_uid": lead}
	var wallet_raw: Variant = data.get("wallet", {"coins": 0, "tickets": 0})
	if not (wallet_raw is Dictionary) or not _is_int(wallet_raw.get("coins", null)) \
			or not _is_int(wallet_raw.get("tickets", null)) \
			or int(wallet_raw.coins) < 0 or int(wallet_raw.tickets) < 0:
		return {"ok": false, "code": "corrupted", "message": "剧情资产记录无效"}
	out["wallet"] = {"coins": int(wallet_raw.coins), "tickets": int(wallet_raw.tickets)}
	if not (data.get("bag", {}) is Dictionary):
		return {"ok": false, "code": "corrupted", "message": "剧情背包记录无效"}
	out["bag"] = (data.get("bag", {}) as Dictionary).duplicate(true)
	if not (data.get("pokedex_obtained", []) is Array):
		return {"ok": false, "code": "corrupted", "message": "剧情图鉴记录无效"}
	out["pokedex_obtained"] = (data.get("pokedex_obtained", []) as Array).duplicate()
	if not (data.get("record", {}) is Dictionary):
		return {"ok": false, "code": "corrupted", "message": "剧情战绩记录无效"}
	out["record"] = (data.get("record", {}) as Dictionary).duplicate(true)
	return {"ok": true, "data": out}


func validate_claim(data: Dictionary, expected_kind: String = "", _expected_slot: String = "") -> Dictionary:
	if not data.has("schema_version") or not _is_int(data.schema_version):
		return {"ok": false, "code": "corrupted", "message": "领取事务缺少版本"}
	if int(data.schema_version) > SCHEMA_VERSION:
		return {"ok": false, "code": "version_too_high", "message": "领取事务版本过高"}
	if String(data.get("kind", "")) != "initial_claim":
		return {"ok": false, "code": "corrupted", "message": "领取事务类型错误"}
	if not expected_kind.is_empty() and expected_kind != "initial_claim":
		return {"ok": false, "code": "corrupted", "message": "领取事务类型错误"}
	var tx := String(data.get("transaction_id", ""))
	if tx.is_empty() or not _is_str(data.get("created_at", null)):
		return {"ok": false, "code": "corrupted", "message": "领取事务缺少编号或时间"}
	var seed_text := str(data.get("seed", ""))
	if not seed_text.is_valid_int() and String(data.get("random_source", "standard")) == "standard":
		return {"ok": false, "code": "corrupted", "message": "领取事务随机种子无效"}
	if not (data.get("trainer", null) is Dictionary):
		return {"ok": false, "code": "corrupted", "message": "领取事务缺少训练家"}
	var trainer_check := _validate_trainer(data.trainer)
	if not bool(trainer_check.ok):
		return {"ok": false, "code": "corrupted", "message": String(trainer_check.message)}
	var members_raw: Variant = data.get("members", null)
	if not (members_raw is Array) or (members_raw as Array).size() != 6:
		return {"ok": false, "code": "corrupted", "message": "领取事务成员数量无效"}
	var out := data.duplicate(true)
	out["trainer"] = trainer_check.trainer
	out["schema_version"] = int(data.schema_version)
	out["generation_version"] = int(data.get("generation_version", GENERATION_VERSION))
	out["seed"] = seed_text
	out["random_source"] = String(data.get("random_source", "standard"))
	var members: Array = []
	var uids := {}
	for index in 6:
		var raw_member: Variant = members_raw[index]
		if not (raw_member is Dictionary):
			return {"ok": false, "code": "corrupted", "message": "领取事务成员格式错误"}
		var member: Dictionary = raw_member.duplicate(true)
		var uid := String(member.get("uid", ""))
		if uid.is_empty() or uids.has(uid):
			return {"ok": false, "code": "corrupted", "message": "领取事务 UID 无效"}
		uids[uid] = true
		var runtime := int(member.get("species_id", 0))
		var species := Catalog.species_for(runtime)
		if species.is_empty() or not Catalog.is_eligible(runtime):
			return {"ok": false, "code": "corrupted", "message": "领取事务包含不可选种类"}
		member["species_id"] = runtime
		member["form_key"] = str(member.get("form_key", "0"))
		member["ability_id"] = int(member.get("ability_id", 0))
		member["ability_slot"] = String(member.get("ability_slot", ""))
		var equipped_raw: Variant = member.get("equipped", null)
		if equipped_raw == null:
			equipped_raw = Catalog.starting_moves(species)
		var member_loadout := validate_loadout(runtime, equipped_raw)
		if not bool(member_loadout.get("ok", false)):
			return {"ok": false, "code": "corrupted",
				"message": "领取事务配招无效  %s" % String(member_loadout.get("message", ""))}
		member["equipped"] = (member_loadout.equipped as Array).duplicate()
		members.append(member)
	out["members"] = members
	if data.has("individuals"):
		var inds_raw: Variant = data.individuals
		if not (inds_raw is Array) or (inds_raw as Array).size() != 6:
			return {"ok": false, "code": "corrupted", "message": "领取事务个体记录无效"}
		var inds: Array = []
		for index in 6:
			var checked := _validate_individual(String(members[index].uid), inds_raw[index], String(out.trainer.id))
			if not bool(checked.ok):
				return {"ok": false, "code": "corrupted", "message": String(checked.message)}
			if int(checked.individual.species_id) != int(members[index].species_id):
				return {"ok": false, "code": "corrupted", "message": "领取事务个体与已确认名单不一致"}
			inds.append(checked.individual)
		out["individuals"] = inds
	if data.has("sequence") and data.sequence is Array:
		var seq: Array = []
		for value: Variant in data.sequence:
			if not _is_int(value):
				return {"ok": false, "code": "corrupted", "message": "注入随机序列无效"}
			seq.append(int(value))
		out["sequence"] = seq
	return {"ok": true, "data": out}


func validate_draft(data: Dictionary, expected_kind: String = "", _expected_slot: String = "") -> Dictionary:
	if not data.has("schema_version") or not _is_int(data.schema_version):
		return {"ok": false, "code": "corrupted", "message": "草稿缺少版本"}
	if int(data.schema_version) > SCHEMA_VERSION:
		return {"ok": false, "code": "version_too_high", "message": "草稿版本过高"}
	if String(data.get("kind", "")) != "creation_draft":
		return {"ok": false, "code": "corrupted", "message": "草稿类型错误"}
	if not expected_kind.is_empty() and expected_kind != "creation_draft":
		return {"ok": false, "code": "corrupted", "message": "草稿类型错误"}
	for forbidden in ["individuals", "natures", "ivs", "claimed", "initial_claim", "wallet", "bag"]:
		if data.has(forbidden):
			return {"ok": false, "code": "corrupted", "message": "草稿包含禁止的已领取或随机字段"}
	if not _is_int(data.get("step", null)) or int(data.step) < 0 or int(data.step) > 2:
		return {"ok": false, "code": "corrupted", "message": "草稿步骤无效"}
	var char_id := String(data.get("character_id", ""))
	if not Profiles.has_character(char_id):
		return {"ok": false, "code": "corrupted", "message": "草稿角色无效"}
	var outfit_id := String(data.get("outfit_id", ""))
	if not Profiles.has_outfit(char_id, outfit_id):
		return {"ok": false, "code": "corrupted", "message": "草稿造型无效"}
	var nickname := String(data.get("nickname", ""))
	if nickname.length() > 10:
		return {"ok": false, "code": "corrupted", "message": "草稿昵称过长"}
	var members_raw: Variant = data.get("members", [])
	if not (members_raw is Array) or (members_raw as Array).size() > 6:
		return {"ok": false, "code": "corrupted", "message": "草稿队伍数量无效"}
	var members: Array = []
	var ids: Array[int] = []
	for raw_member: Variant in members_raw:
		if not (raw_member is Dictionary):
			return {"ok": false, "code": "corrupted", "message": "草稿成员格式错误"}
		var runtime := int(raw_member.get("species_id", 0))
		var species := Catalog.species_for(runtime)
		if species.is_empty() or not Catalog.is_eligible(runtime):
			return {"ok": false, "code": "corrupted", "message": "草稿包含不可选种类"}
		var ability_id := int(raw_member.get("ability_id", 0))
		var ability_slot := String(raw_member.get("ability_slot", ""))
		var matched := false
		for option: Dictionary in Catalog.ability_options(species):
			if int(option.id) == ability_id and String(option.slot) == ability_slot:
				matched = true
				break
		if not matched:
			return {"ok": false, "code": "corrupted", "message": "草稿特性无效"}
		if str(raw_member.get("form_key", "0")) != "0":
			return {"ok": false, "code": "corrupted", "message": "草稿形态无效"}
		var draft_equipped: Variant = raw_member.get("equipped", null)
		if draft_equipped == null:
			draft_equipped = Catalog.starting_moves(species)
		var draft_loadout := validate_loadout(runtime, draft_equipped)
		if not bool(draft_loadout.get("ok", false)):
			return {"ok": false, "code": "corrupted",
				"message": "草稿配招无效  %s" % String(draft_loadout.get("message", ""))}
		members.append({"species_id": runtime, "form_key": "0", "ability_id": ability_id,
			"ability_slot": ability_slot, "equipped": (draft_loadout.equipped as Array).duplicate()})
		ids.append(runtime)
	if Catalog.ownership_error(ids) != "":
		return {"ok": false, "code": "corrupted", "message": "草稿队伍违反分支持有规则"}
	var out := data.duplicate(true)
	out["schema_version"] = int(data.schema_version)
	out["step"] = int(data.step)
	out["character_id"] = char_id
	out["outfit_id"] = outfit_id
	out["nickname"] = nickname
	out["nickname_touched"] = bool(data.get("nickname_touched", not nickname.is_empty()))
	out["members"] = members
	out["updated_at"] = String(data.get("updated_at", ""))
	return {"ok": true, "data": out}


# ── 草稿 ────────────────────────────────────────────────
func save_draft(draft: Dictionary) -> Dictionary:
	var checked := validate_draft(draft)
	if not bool(checked.ok):
		return {"ok": false, "code": String(checked.get("code", "invalid_draft")),
			"message": String(checked.get("message", "草稿无效"))}
	var data: Dictionary = checked.data
	data["updated_at"] = _now()
	var written := store.write_json_atomic(DRAFT_PATH, data, Callable(self, "validate_draft"),
		"creation_draft", "")
	if not bool(written.get("ok", false)):
		return {"ok": false, "code": String(written.get("code", "io_error")),
			"message": "草稿保存失败，请重试"}
	saved.emit("draft")
	return {"ok": true, "draft": data}


func load_draft() -> Dictionary:
	var inspected := _inspect_draft()
	if int(inspected.get("state", Store.State.EMPTY)) in [Store.State.VALID, Store.State.RECOVERABLE]:
		return {"ok": true, "draft": inspected.get("data", {})}
	return {"ok": false, "code": String(inspected.get("code", "empty"))}


func discard_draft() -> void:
	for suffix in ["", Store.TMP_SUFFIX, Store.BAK_SUFFIX, Store.PREV_SUFFIX, ".corrupt"]:
		store.remove(DRAFT_PATH + suffix)


# ── 个体工厂与领取 ────────────────────────────────────────
func _make_uid(prefix: String, transaction_id: String, index: int) -> String:
	return "%s_%s_%d" % [prefix, transaction_id, index]


func _make_token(rng: RandomNumberGenerator) -> String:
	return "%08x%08x" % [rng.randi(), rng.randi()]


func _generate_individuals(claim: Dictionary, sequence: Array = []) -> Array[Dictionary]:
	var sorted_natures: Array[String] = []
	for nature: StringName in Training.NATURES:
		sorted_natures.append(String(nature))
	sorted_natures.sort()
	var rng := RandomNumberGenerator.new()
	var seed_text := str(claim.get("seed", "1"))
	var seed_value := int(seed_text) if seed_text.is_valid_int() else 1
	rng.seed = seed_value
	var gender_rng := RandomNumberGenerator.new()
	gender_rng.seed = (seed_value * 6364136223846793005 + 1442695040888963407) & 0x7fffffffffffffff
	var use_sequence := not sequence.is_empty()
	var seq_state := {"index": 0}
	var next_value := func(low: int, high: int) -> int:
		if use_sequence:
			var cursor := int(seq_state.index)
			var raw := int(sequence[cursor % sequence.size()])
			seq_state.index = cursor + 1
			return clampi(raw, low, high)
		return rng.randi_range(low, high)
	var created_at := String(claim.get("created_at", _now()))
	var trainer_id := String(claim.trainer.id)
	var individuals: Array[Dictionary] = []
	var members: Array = claim.members
	for index in members.size():
		var member: Dictionary = members[index]
		var runtime := int(member.species_id)
		var species := Catalog.species_for(runtime)
		var nature := sorted_natures[next_value.call(0, sorted_natures.size() - 1)]
		var ivs: Array[int] = []
		for stat_index in 6:
			ivs.append(next_value.call(0, 31))
		var gender := Gender.roll(runtime, gender_rng)
		var uid := String(member.uid)
		var requested_equipped: Variant = member.get("equipped", null)
		if requested_equipped == null:
			requested_equipped = Catalog.starting_moves(species)
		var loadout := validate_loadout(runtime, requested_equipped)
		if not bool(loadout.get("ok", false)):
			return []
		var moves: Array = (loadout.equipped as Array).duplicate()
		var learned_moves: Array = (loadout.learned as Array).duplicate()
		var growth := String(species.growth_group)
		var option_label := ""
		for option: Dictionary in Catalog.ability_options(species):
			if int(option.id) == int(member.ability_id) and String(option.slot) == String(member.ability_slot):
				option_label = String(option.label)
				break
		var individual := {
			"uid": uid, "species_id": runtime, "dex_id": int(species.get("id", runtime)),
			"form_key": "0", "owner_trainer_id": trainer_id,
			"first_encounter": {"source": "initial_pick", "level": Catalog.INITIAL_LEVEL,
				"map_id": "initial_pick", "place": "初始伙伴", "at": created_at},
			"experience": Roster.experience_at(Catalog.INITIAL_LEVEL, growth),
			"level": Catalog.INITIAL_LEVEL, "growth_group": growth,
			"ability_id": int(member.ability_id), "ability_slot": String(member.ability_slot),
			"ability_label": option_label, "nature": nature, "mint_nature": "",
			"ivs": ivs, "evs": [0, 0, 0, 0, 0, 0], "iv_crowns": [0, 0, 0, 0, 0, 0],
			"gender": String(gender.gender), "gender_status": String(gender.status),
			"moves": {"learned": learned_moves, "equipped": moves},
			"held_item": "", "created_at": created_at,
		}
		individuals.append(individual)
	return individuals


func _build_claim(request: Dictionary, token_rng: RandomNumberGenerator, injected: Array) -> Dictionary:
	var identity := Profiles.normalize_identity(String(request.get("character_id", "")),
		String(request.get("outfit_id", "")))
	var tx := "claim_%s_%s" % [str(int(Time.get_unix_time_from_system() * 1000.0)), _make_token(token_rng)]
	var trainer := {
		"id": "trainer_%s" % _make_token(token_rng),
		"nickname": String(request.get("nickname", "")).strip_edges(),
		"character_id": identity.character_id, "outfit_id": identity.outfit_id,
		"level": int(DEFAULTS.trainer_level), "experience": int(DEFAULTS.trainer_experience),
	}
	var members: Array = []
	var raw_members: Array = request.get("members", [])
	for index in raw_members.size():
		var raw: Dictionary = raw_members[index]
		var member_equipped: Variant = raw.get("equipped", null)
		if member_equipped == null:
			member_equipped = Catalog.starting_moves(Catalog.species_for(int(raw.get("species_id", raw.get("runtime_id", 0)))))
		members.append({
			"uid": _make_uid("ind", tx, index),
			"species_id": int(raw.get("species_id", raw.get("runtime_id", 0))),
			"form_key": "0",
			"ability_id": int(raw.get("ability_id", 0)),
			"ability_slot": String(raw.get("ability_slot", "")),
			"equipped": (member_equipped as Array).duplicate() if member_equipped is Array else member_equipped,
		})
	var seed_text := str(token_rng.randi())
	if not injected.is_empty():
		seed_text = "0"
	var claim := {
		"schema_version": SCHEMA_VERSION, "kind": "initial_claim",
		"transaction_id": tx, "created_at": _now(), "seed": seed_text,
		"generation_version": GENERATION_VERSION,
		"random_source": "injected" if not injected.is_empty() else "standard",
		"trainer": trainer, "members": members,
	}
	if not injected.is_empty():
		claim["sequence"] = injected.duplicate()
	return claim


func _build_save_from_claim(claim: Dictionary, individuals: Array) -> Dictionary:
	var now := _now()
	var trainer: Dictionary = (claim.trainer as Dictionary).duplicate(true)
	var uid_list: Array[String] = []
	var collection := {}
	var dex: Array = []
	for index in individuals.size():
		var individual: Dictionary = (individuals[index] as Dictionary).duplicate(true)
		var uid := String(individual.uid)
		uid_list.append(uid)
		collection[uid] = individual
		var dex_id := int(individual.get("dex_id", 0))
		if not dex.has(dex_id):
			dex.append(dex_id)
	return {
		"schema_version": SCHEMA_VERSION, "kind": "battle_player",
		"save_id": "save_%s" % String(claim.transaction_id),
		"revision": 1, "created_at": String(claim.created_at), "updated_at": now,
		"trainer": trainer,
		"initial_claim": {
			"claimed": true, "transaction_id": String(claim.transaction_id),
			"uid_list": uid_list, "claimed_at": String(claim.created_at),
			"generation_version": int(claim.get("generation_version", GENERATION_VERSION)),
			"seed": str(claim.get("seed", "")),
			"random_source": String(claim.get("random_source", "standard")),
		},
		"collection": collection,
		"party": {"order": uid_list.duplicate(), "lead_uid": uid_list[0]},
		"pokedex_obtained": dex,
		"wallet": {"coins": int(DEFAULTS.coins), "tickets": int(DEFAULTS.tickets)},
		"bag": {}, "record": {"battles": 0, "wins": 0, "losses": 0}, "progress": {},
	}


func _finish_claim_cleanup() -> bool:
	var backup_ok := store.exists(BATTLE_PATH + Store.BAK_SUFFIX) or store.ensure_backup(BATTLE_PATH)
	if not backup_ok:
		return false
	# 正式档有效后才清理草稿与待提交记录。
	store.remove(CLAIM_PATH)
	store.remove(CLAIM_PATH + Store.TMP_SUFFIX)
	store.remove(CLAIM_PATH + Store.BAK_SUFFIX)
	store.remove(CLAIM_PATH + Store.PREV_SUFFIX)
	discard_draft()
	return true


func confirm_claim(request: Dictionary, injected_sequence: Array = []) -> Dictionary:
	if _claim_in_progress:
		return {"ok": false, "code": "busy", "message": "正在处理领取，请稍候"}
	_claim_in_progress = true
	var result := _confirm_claim_inner(request, injected_sequence)
	_claim_in_progress = false
	return result


func _confirm_claim_inner(request: Dictionary, injected_sequence: Array) -> Dictionary:
	var existing := _inspect_battle()
	var existing_state := int(existing.get("state", Store.State.EMPTY))
	if existing_state == Store.State.VALID:
		return {"ok": false, "code": "already_claimed", "message": "初始伙伴只能领取一次",
			"save": existing.data}
	if existing_state != Store.State.EMPTY:
		return {"ok": false, "code": "recover_required", "message": "正式档存在异常，不能重新领取"}
	var existing_claim := _inspect_claim()
	if int(existing_claim.get("state", Store.State.EMPTY)) in [Store.State.VALID, Store.State.RECOVERABLE]:
		# 同一笔已确认领取只能恢复，不能按新请求重抽。
		return resume_claim()
	if _has_battle_trace() or _has_claim_trace():
		return {"ok": false, "code": "recover_required", "message": "存在未完成的领取或正式档痕迹，请先恢复"}
	var nick := _validate_nickname(String(request.get("nickname", "")))
	if not bool(nick.ok):
		return {"ok": false, "code": "validation_failed", "message": String(nick.message),
			"errors": [{"slot": -1, "field": "nickname", "message": String(nick.message)}]}
	var char_id := String(request.get("character_id", ""))
	var outfit_id := String(request.get("outfit_id", ""))
	if not Profiles.has_character(char_id) or not Profiles.has_outfit(char_id, outfit_id):
		return {"ok": false, "code": "validation_failed", "message": "训练家形象无效",
			"errors": [{"slot": -1, "field": "identity", "message": "训练家形象无效"}]}
	var members: Array = request.get("members", [])
	var roster_check := Catalog.validate_roster(members)
	if not bool(roster_check.ok):
		var first: Dictionary = roster_check.errors[0]
		return {"ok": false, "code": "validation_failed",
			"message": String(first.get("message", "队伍校验失败")),
			"errors": roster_check.errors}
	var clean_request := {
		"character_id": char_id, "outfit_id": outfit_id, "nickname": String(nick.value),
		"members": (members as Array).duplicate(true),
	}
	var token_rng := RandomNumberGenerator.new()
	token_rng.randomize()
	var injected: Array = []
	for value: Variant in injected_sequence:
		injected.append(int(value))
	var claim := _build_claim(clean_request, token_rng, injected)
	var claim_check := validate_claim(claim)
	if not bool(claim_check.ok):
		return {"ok": false, "code": "validation_failed", "message": "领取请求无法生成事务"}
	claim = claim_check.data
	# 1. 先持久化身份、预分配 UID、名单、特性与种子。
	var written_claim := store.write_json_atomic(CLAIM_PATH, claim, Callable(self, "validate_claim"),
		"initial_claim", "")
	if not bool(written_claim.get("ok", false)):
		return _write_failure(written_claim, "领取记录保存失败，请重试")
	# 2. 只有已落盘的确认记录才能进入个体生成。
	var stored_claim_check := validate_claim(claim)
	if not bool(stored_claim_check.ok):
		return {"ok": false, "code": "save_failed", "message": "领取记录校验失败，请重试"}
	var generated := _generate_individuals(stored_claim_check.data, injected)
	if generated.size() != 6:
		return {"ok": false, "code": "validation_failed", "message": "配招校验失败，请返回调整"}
	claim["individuals"] = generated
	var claim_with_individuals := validate_claim(claim)
	if not bool(claim_with_individuals.ok):
		return {"ok": false, "code": "save_failed", "message": "个体生成结果无效"}
	# 保存已生成结果，便于使用注入序列的测试恢复；失败仍保留种子事务。
	var persisted := store.write_json_atomic(CLAIM_PATH, claim_with_individuals.data, Callable(self, "validate_claim"),
		"initial_claim", "")
	if not bool(persisted.get("ok", false)):
		return _write_failure(persisted, "领取记录保存失败，请重试")
	var save := _build_save_from_claim(claim_with_individuals.data, generated)
	var committed := _commit_battle(save)
	if not bool(committed.get("ok", false)):
		return committed
	var final_save: Dictionary = committed.save
	_finish_claim_cleanup()
	return {"ok": true, "save": final_save, "already_completed": false}


func _write_failure(written: Dictionary, fallback: String) -> Dictionary:
	var code := String(written.get("code", "io_error"))
	if code == "interrupted":
		return {"ok": false, "code": "save_failed", "message": "保存失败，请重试", "stage": String(written.get("stage", ""))}
	return {"ok": false, "code": code, "message": fallback}


func _commit_battle(save: Dictionary) -> Dictionary:
	var written := store.write_json_atomic(BATTLE_PATH, save, Callable(self, "validate_battle"),
		"battle_player", "")
	if not bool(written.get("ok", false)):
		return _write_failure(written, "保存失败，请重试")
	var checked := validate_battle(save)
	if not bool(checked.get("ok", false)):
		return {"ok": false, "code": "save_failed", "message": "保存失败，请重试"}
	saved.emit("battle")
	return {"ok": true, "save": checked.data}


func resume_claim() -> Dictionary:
	var claim_inspect := _inspect_claim()
	var claim_state := int(claim_inspect.get("state", Store.State.EMPTY))
	if claim_state == Store.State.EMPTY:
		return {"ok": false, "code": "no_claim", "message": "没有待恢复的领取"}
	if claim_state == Store.State.VERSION_TOO_HIGH:
		return {"ok": false, "code": "version_too_high", "message": "领取记录版本过高"}
	if claim_state not in [Store.State.VALID, Store.State.RECOVERABLE]:
		return {"ok": false, "code": "recover_required", "message": "领取记录损坏，无法恢复"}
	var claim: Dictionary = (claim_inspect.data as Dictionary).duplicate(true)
	if claim_state == Store.State.RECOVERABLE:
		# 将校验通过的领取快照恢复为主记录。
		var restored := store.write_json_atomic(CLAIM_PATH, claim, Callable(self, "validate_claim"),
			"initial_claim", "")
		if not bool(restored.get("ok", false)):
			return _write_failure(restored, "领取记录恢复失败，请重试")
	# 如果主档已在替换后中断但已经有效，则补齐首备份并清理事务。
	var battle := _inspect_battle()
	if int(battle.get("state", Store.State.EMPTY)) == Store.State.VALID:
		_finish_claim_cleanup()
		saved.emit("battle")
		return {"ok": true, "save": battle.data, "already_completed": true}
	# 中断可能留下本次写入的 .tmp/.prev；只有主档文件已存在且无法验证时才禁止重放。
	if FileAccess.file_exists(store.path_of(BATTLE_PATH)):
		return {"ok": false, "code": "recover_required", "message": "正式档主档已存在但无法验证，禁止重放领取"}
	var individuals: Array = []
	if claim.has("individuals") and claim.individuals is Array and (claim.individuals as Array).size() == 6:
		individuals = claim.individuals
	else:
		var sequence: Array = claim.get("sequence", []) if claim.get("sequence", []) is Array else []
		individuals = _generate_individuals(claim, sequence)
		claim["individuals"] = individuals
		var with_individuals := validate_claim(claim)
		if not bool(with_individuals.ok):
			return {"ok": false, "code": "save_failed", "message": "保存失败，请重试"}
		claim = with_individuals.data
		var persist := store.write_json_atomic(CLAIM_PATH, claim, Callable(self, "validate_claim"),
			"initial_claim", "")
		if not bool(persist.get("ok", false)):
			return _write_failure(persist, "领取记录保存失败，请重试")
	var save := _build_save_from_claim(claim, individuals)
	var committed := _commit_battle(save)
	if not bool(committed.get("ok", false)):
		return committed
	_finish_claim_cleanup()
	return {"ok": true, "save": committed.save, "already_completed": false}


# ── 正式对战档读取与修改 ──────────────────────────────────
func load_battle() -> Dictionary:
	var inspected := _inspect_battle()
	if int(inspected.get("state", Store.State.EMPTY)) != Store.State.VALID:
		return {"ok": false, "code": String(inspected.get("code", "invalid")),
			"message": String(inspected.get("message", "正式档不可用"))}
	return {"ok": true, "save": inspected.data}


func _update_battle(mutator: Callable, scope: String) -> Dictionary:
	var loaded := load_battle()
	if not bool(loaded.ok):
		return {"ok": false, "code": String(loaded.code), "message": String(loaded.message)}
	var save: Dictionary = (loaded.save as Dictionary).duplicate(true)
	var mutation: Variant = mutator.call(save)
	if mutation is Dictionary and not bool(mutation.get("ok", true)):
		return mutation
	var check := validate_battle(save)
	if not bool(check.ok):
		return {"ok": false, "code": "validation_failed", "message": String(check.get("message", "存档校验失败"))}
	var updated: Dictionary = check.data
	updated["revision"] = int(save.revision) + 1
	updated["updated_at"] = _now()
	var written := store.write_json_atomic(BATTLE_PATH, updated, Callable(self, "validate_battle"),
		"battle_player", "")
	if not bool(written.get("ok", false)):
		return _write_failure(written, "保存失败，请重试")
	var reread := load_battle()
	if not bool(reread.ok):
		return {"ok": false, "code": "save_failed", "message": "保存失败，请重试"}
	saved.emit(scope)
	return {"ok": true, "save": reread.save}


func update_battle_profile(nickname: String, character_id: String, outfit_id: String) -> Dictionary:
	var nick := _validate_nickname(nickname)
	if not bool(nick.ok):
		return {"ok": false, "code": "validation_failed", "message": String(nick.message)}
	if not Profiles.has_character(character_id) or not Profiles.has_outfit(character_id, outfit_id):
		return {"ok": false, "code": "validation_failed", "message": "训练家形象无效"}
	return _update_battle(func(save: Dictionary) -> Dictionary:
		save.trainer["nickname"] = String(nick.value)
		save.trainer["character_id"] = character_id
		save.trainer["outfit_id"] = outfit_id
		return {"ok": true}, "profile")


func update_party(order_uids: Array, lead_uid: String) -> Dictionary:
	var order: Array[String] = []
	if order_uids.size() < 1 or order_uids.size() > 6:
		return {"ok": false, "code": "validation_failed", "message": "编队成员数量无效"}
	for value: Variant in order_uids:
		order.append(String(value))
	if not order.has(lead_uid):
		return {"ok": false, "code": "validation_failed", "message": "首发必须在编队中"}
	return _update_battle(func(save: Dictionary) -> Dictionary:
		var collection: Dictionary = save.collection
		var seen := {}
		for uid: String in order:
			if seen.has(uid) or not collection.has(uid):
				return {"ok": false, "code": "validation_failed", "message": "编队包含重复或未持有成员"}
			seen[uid] = true
		save.party = {"order": order.duplicate(), "lead_uid": lead_uid}
		return {"ok": true}, "party")


func set_party_lead(lead_uid: String) -> Dictionary:
	var loaded := load_battle()
	if not bool(loaded.ok):
		return loaded
	var order: Array = (loaded.save.party.order as Array).duplicate()
	return update_party(order, lead_uid)


func update_member_moves(uid: String, equipped: Array) -> Dictionary:
	var loaded := load_battle()
	if not bool(loaded.ok):
		return {"ok": false, "code": String(loaded.get("code", "invalid")),
			"message": String(loaded.get("message", "正式档不可用"))}
	var save: Dictionary = loaded.save
	if not (save.collection as Dictionary).has(uid):
		return {"ok": false, "code": "invalid_uid", "message": "未找到该成员"}
	var runtime := int((save.collection[uid] as Dictionary).get("species_id", 0))
	var loadout := validate_loadout(runtime, equipped)
	if not bool(loadout.get("ok", false)):
		return {"ok": false, "code": "validation_failed",
			"message": String(loadout.get("message", "配招无效"))}
	return _update_battle(func(target: Dictionary) -> Dictionary:
		if not (target.collection as Dictionary).has(uid):
			return {"ok": false, "code": "invalid_uid", "message": "未找到该成员"}
		var individual: Dictionary = target.collection[uid]
		var check := validate_loadout(int(individual.species_id), equipped)
		if not bool(check.get("ok", false)):
			return {"ok": false, "code": "validation_failed",
				"message": String(check.get("message", "配招无效"))}
		individual["moves"] = {
			"learned": (check.learned as Array).duplicate(),
			"equipped": (check.equipped as Array).duplicate(),
		}
		return {"ok": true}, "moves")


func restore_battle_backup() -> Dictionary:
	var inspected := _inspect_battle()
	var state := int(inspected.get("state", Store.State.EMPTY))
	if state != Store.State.RECOVERABLE:
		return {"ok": false, "code": "no_backup", "message": "没有可用的正式档备份"}
	store.preserve_corrupt(BATTLE_PATH)
	var data: Dictionary = (inspected.data as Dictionary).duplicate(true)
	data["revision"] = int(data.revision) + 1
	data["updated_at"] = _now()
	var written := store.write_json_atomic(BATTLE_PATH, data, Callable(self, "validate_battle"),
		"battle_player", "")
	if not bool(written.get("ok", false)):
		return _write_failure(written, "恢复备份失败，请重试")
	var reread := load_battle()
	if not bool(reread.ok):
		return {"ok": false, "code": "save_failed", "message": "恢复备份失败，请重试"}
	saved.emit("recovery")
	return {"ok": true, "save": reread.save}


# ── 对战快照 ─────────────────────────────────────────────
func build_battle_snapshot(save: Dictionary) -> Dictionary:
	var party: Dictionary = save.party
	var order: Array = party.order
	var lead := String(party.lead_uid)
	var ordered: Array[String] = [lead]
	for value: Variant in order:
		var uid := String(value)
		if uid != lead:
			ordered.append(uid)
	var members: Array[Dictionary] = []
	for uid: String in ordered:
		var individual: Dictionary = (save.collection[uid] as Dictionary).duplicate(true)
		var runtime := int(individual.species_id)
		var species := Catalog.species_for(runtime)
		members.append({
			"uid": uid, "species_id": runtime, "dex_id": int(species.get("id", runtime)),
			"form_key": String(individual.get("form_key", "0")),
			"name": String(species.get("name", "")),
			"level": int(individual.level), "experience": int(individual.experience),
			"growth_group": String(individual.growth_group),
			"ability_id": int(individual.ability_id), "ability_slot": String(individual.ability_slot),
			"ability_label": String(individual.ability_label), "nature": String(individual.nature),
			"ivs": (individual.ivs as Array).duplicate(), "evs": (individual.evs as Array).duplicate(),
			"moves": (individual.moves as Dictionary).duplicate(true),
			"held_item": "", "first_encounter": (individual.first_encounter as Dictionary).duplicate(true),
			"gender": String(individual.get("gender", "")),
		})
	return {"save_id": String(save.save_id), "lead_uid": lead, "party_order": order.duplicate(),
		"members": members}


func get_battle_snapshot() -> Dictionary:
	var loaded := load_battle()
	if not bool(loaded.ok):
		return {"ok": false, "code": String(loaded.code), "message": String(loaded.message)}
	return {"ok": true, "snapshot": build_battle_snapshot(loaded.save)}


# ── 剧情槽 ───────────────────────────────────────────────
func story_path(slot_id: String) -> String:
	return String(STORY_PATHS.get(slot_id, ""))


func _inspect_story(slot_id: String) -> Dictionary:
	var path := story_path(slot_id)
	if path.is_empty():
		return {"state": Store.State.CORRUPTED, "code": "invalid_slot", "message": "剧情档位无效"}
	return store.inspect_artifact(path, Callable(self, "validate_story"), "story_slot", slot_id)


func inspect_story_slot(slot_id: String) -> Dictionary:
	var result := _inspect_story(slot_id)
	var state := int(result.get("state", Store.State.EMPTY))
	var out := {"slot_id": slot_id, "path": store.path_of(story_path(slot_id)),
		"backup_time": int(result.get("backup_time", 0))}
	match state:
		Store.State.VALID:
			out["state"] = "valid"
			out["save"] = result.data
		Store.State.RECOVERABLE:
			out["state"] = "recoverable"
			out["source"] = String(result.get("source", "backup"))
			out["backup_data"] = result.data
		Store.State.EMPTY:
			out["state"] = "empty"
		Store.State.VERSION_TOO_HIGH:
			out["state"] = "version_too_high"
			out["message"] = "存档版本高于当前游戏支持的版本"
		Store.State.IO_ERROR:
			out["state"] = "io_error"
			out["message"] = "存档读写失败"
		_:
			out["state"] = "corrupted"
			out["message"] = String(result.get("message", "存档损坏"))
	return out


func list_story_slots() -> Array[Dictionary]:
	var slots: Array[Dictionary] = []
	for slot_id: String in STORY_SLOTS:
		slots.append(inspect_story_slot(slot_id))
	return slots


static func encode_progress(map_id: String, cell: Vector2i, facing: Vector2i,
		return_stack: Array = [], game_time: float = 0.0, flags: Dictionary = {}) -> Dictionary:
	var returns: Array = []
	for item: Variant in return_stack:
		if not (item is Dictionary):
			continue
		var c: Vector2i = item.get("cell", Vector2i.ZERO)
		var f: Vector2i = item.get("facing", Vector2i.DOWN)
		returns.append({"map_id": String(item.get("map_id", "")), "cell": [c.x, c.y], "facing": [f.x, f.y]})
	return {"map_id": map_id, "cell": [cell.x, cell.y], "facing": [facing.x, facing.y],
		"return_stack": returns, "flags": flags.duplicate(true), "game_time": game_time}


static func decode_pair(raw: Variant, fallback: Vector2i) -> Vector2i:
	if raw is Array and (raw as Array).size() == 2:
		return Vector2i(int(raw[0]), int(raw[1]))
	return fallback


static func decode_return_stack(progress: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item: Variant in progress.get("return_stack", []):
		if item is Dictionary:
			result.append({
				"map_id": StringName(String(item.get("map_id", ""))),
				"cell": decode_pair(item.get("cell", []), Vector2i.ZERO),
				"facing": decode_pair(item.get("facing", []), Vector2i.DOWN),
			})
	return result


func _has_story_trace(slot_id: String) -> bool:
	var path := story_path(slot_id)
	if path.is_empty():
		return false
	for suffix in ["", Store.TMP_SUFFIX, Store.BAK_SUFFIX, Store.PREV_SUFFIX, ".corrupt"]:
		if FileAccess.file_exists(store.path_of(path + suffix)):
			return true
	return false


func create_story_slot(slot_id: String, trainer: Dictionary, progress: Dictionary,
		imported_from: String = "") -> Dictionary:
	var path := story_path(slot_id)
	if path.is_empty():
		return {"ok": false, "code": "invalid_slot", "message": "剧情档位无效"}
	if _has_story_trace(slot_id):
		return {"ok": false, "code": "slot_occupied", "message": "该剧情槽已有存档"}
	var trainer_check := _validate_trainer(trainer)
	if not bool(trainer_check.ok):
		return {"ok": false, "code": "validation_failed", "message": String(trainer_check.message)}
	var progress_check := _validate_story_progress(progress)
	if not bool(progress_check.ok):
		return {"ok": false, "code": "validation_failed", "message": String(progress_check.message)}
	var now := _now()
	var clean_trainer: Dictionary = trainer_check.trainer
	clean_trainer["id"] = "story_%s_%s" % [slot_id, _make_token(_temp_rng())]
	clean_trainer["level"] = 1
	clean_trainer["experience"] = 0
	var clean_progress: Dictionary = progress_check.progress
	if not imported_from.is_empty():
		clean_progress["imported_from"] = imported_from
	elif clean_progress.has("imported_from"):
		clean_progress.erase("imported_from")
	var save := {
		"schema_version": SCHEMA_VERSION, "kind": "story_slot", "slot_id": slot_id,
		"save_id": "story_%s_%s" % [slot_id, _make_token(_temp_rng())],
		"revision": 1, "created_at": now, "updated_at": now,
		"trainer": clean_trainer, "progress": clean_progress,
		"collection": {}, "party": {"order": [], "lead_uid": ""},
		"pokedex_obtained": [], "wallet": {"coins": 0, "tickets": 0},
		"bag": {}, "record": {"battles": 0, "wins": 0, "losses": 0},
	}
	var checked := validate_story(save)
	if not bool(checked.ok):
		return {"ok": false, "code": "validation_failed", "message": String(checked.get("message", "剧情档无效"))}
	var written := store.write_json_atomic(path, checked.data, Callable(self, "validate_story"),
		"story_slot", slot_id)
	if not bool(written.get("ok", false)):
		return _write_failure(written, "剧情档保存失败，请重试")
	var reread := inspect_story_slot(slot_id)
	if String(reread.get("state", "")) != "valid":
		return {"ok": false, "code": "save_failed", "message": "剧情档保存失败，请重试"}
	saved.emit("story:" + slot_id)
	return {"ok": true, "save": reread.save}


func load_story_slot(slot_id: String) -> Dictionary:
	var info := inspect_story_slot(slot_id)
	if String(info.get("state", "")) != "valid":
		return {"ok": false, "code": String(info.get("state", "invalid")),
			"message": String(info.get("message", "剧情档不可用"))}
	return {"ok": true, "save": info.save}


func save_story_progress(slot_id: String, progress: Dictionary) -> Dictionary:
	var path := story_path(slot_id)
	if path.is_empty():
		return {"ok": false, "code": "invalid_slot", "message": "剧情档位无效"}
	var loaded := load_story_slot(slot_id)
	if not bool(loaded.ok):
		return loaded
	var progress_check := _validate_story_progress(progress)
	if not bool(progress_check.ok):
		return {"ok": false, "code": "validation_failed", "message": String(progress_check.message)}
	var save: Dictionary = (loaded.save as Dictionary).duplicate(true)
	save["progress"] = progress_check.progress
	save["revision"] = int(save.revision) + 1
	save["updated_at"] = _now()
	var written := store.write_json_atomic(path, save, Callable(self, "validate_story"), "story_slot", slot_id)
	if not bool(written.get("ok", false)):
		return _write_failure(written, "保存失败，请重试")
	var reread := load_story_slot(slot_id)
	if not bool(reread.ok):
		return {"ok": false, "code": "save_failed", "message": "保存失败，请重试"}
	saved.emit("story:" + slot_id)
	return {"ok": true, "save": reread.save}


func restore_story_backup(slot_id: String) -> Dictionary:
	var path := story_path(slot_id)
	if path.is_empty():
		return {"ok": false, "code": "invalid_slot", "message": "剧情档位无效"}
	var inspected := _inspect_story(slot_id)
	if int(inspected.get("state", Store.State.EMPTY)) != Store.State.RECOVERABLE:
		return {"ok": false, "code": "no_backup", "message": "该槽没有可恢复的备份"}
	store.preserve_corrupt(path)
	var data: Dictionary = (inspected.data as Dictionary).duplicate(true)
	data["revision"] = int(data.revision) + 1
	data["updated_at"] = _now()
	var written := store.write_json_atomic(path, data, Callable(self, "validate_story"), "story_slot", slot_id)
	if not bool(written.get("ok", false)):
		return _write_failure(written, "恢复备份失败，请重试")
	var reread := load_story_slot(slot_id)
	if not bool(reread.ok):
		return {"ok": false, "code": "save_failed", "message": "恢复备份失败，请重试"}
	saved.emit("story:" + slot_id)
	return {"ok": true, "save": reread.save}


# ── 旧位置兼容与共享设置 ──────────────────────────────────
func legacy_checkpoint_available() -> bool:
	return FileAccess.file_exists(store.path_of(LEGACY_CHECKPOINT))


func load_legacy_checkpoint() -> Dictionary:
	var full := store.path_of(LEGACY_CHECKPOINT)
	if not FileAccess.file_exists(full):
		return {"ok": false, "message": "没有旧位置文件"}
	var config := ConfigFile.new()
	if config.load(full) != OK:
		return {"ok": false, "message": "旧位置文件无法读取"}
	var map_id := StringName(String(config.get_value("map", "id", "")))
	var cell: Vector2i = config.get_value("map", "cell", Vector2i(-1, -1))
	var facing: Vector2i = config.get_value("map", "facing", Vector2i.DOWN)
	var raw_returns: Variant = config.get_value("map", "returns", [])
	var returns: Array = raw_returns if raw_returns is Array else []
	return {"ok": not map_id.is_empty(), "map_id": map_id, "cell": cell, "facing": facing,
		"returns": returns, "path": full, "message": "" if not map_id.is_empty() else "旧位置缺少地图"}


func settings_read(section: String, key: String, default_value: Variant = null) -> Variant:
	var config := ConfigFile.new()
	var full := store.path_of(SETTINGS_PATH)
	if FileAccess.file_exists(full) and config.load(full) == OK:
		return config.get_value(section, key, default_value)
	return default_value


func settings_write(section: String, key: String, value: Variant) -> bool:
	var config := ConfigFile.new()
	var full := store.path_of(SETTINGS_PATH)
	var parent := full.get_base_dir()
	DirAccess.make_dir_recursive_absolute(parent)
	if FileAccess.file_exists(full):
		config.load(full)
	config.set_value(section, key, value)
	var tmp_full := full + ".tmp"
	var err := config.save(tmp_full)
	if err != OK:
		return false
	if FileAccess.file_exists(full):
		DirAccess.remove_absolute(full)
	return DirAccess.rename_absolute(tmp_full, full) == OK


func _now() -> String:
	return Time.get_datetime_string_from_system(true) + "Z"


func _temp_rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return rng

extends RefCounted
## 宝可梦性别体系的唯一规则入口：种族比例、个体性别、异性判定、斗争心倍率与旧档补全。
## 种族数据来自 assets/pokemon/data/species_gender.json；战斗与养成只调用本模块。
## 规范值：MALE 为雄性，FEMALE 为雌性，GENDERLESS 为空串。旧接口的 male/female 等别名会在边界归一化。

const DATA_PATH := "res://assets/pokemon/data/species_gender.json"
const MALE := "♂"
const FEMALE := "♀"
const GENDERLESS := ""
const UNKNOWN := "?"
const UNKNOWN_RATE := -2
const FEMALE_EIGHTHS := 8
const STATUS_CONFIRMED := "confirmed"
const STATUS_PENDING := "pending_review"

static var _loaded := false
static var _rates: Dictionary = {}
static var _document: Dictionary = {}


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_rates.clear()
	_document.clear()
	if not FileAccess.file_exists(DATA_PATH):
		push_error("Missing species gender data: %s" % DATA_PATH)
		return
	var file := FileAccess.open(DATA_PATH, FileAccess.READ)
	if file == null:
		push_error("Cannot open species gender data: %s" % DATA_PATH)
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not (parsed is Dictionary):
		push_error("Invalid species gender data: %s" % DATA_PATH)
		return
	_document = parsed
	var raw: Variant = _document.get("gender_rate_by_species", {})
	if raw is Dictionary:
		for key: Variant in raw:
			_rates[int(key)] = int(raw[key])


static func data_revision() -> String:
	_ensure_loaded()
	return String(_document.get("data_revision", ""))


static func source_info() -> Dictionary:
	_ensure_loaded()
	var raw: Variant = _document.get("source", {})
	return raw.duplicate(true) if raw is Dictionary else {}


static func rate_for(species_id: int) -> int:
	_ensure_loaded()
	if not _rates.has(species_id):
		return UNKNOWN_RATE
	return int(_rates[species_id])


## known=false 只用于尚未收录的外部形态；当前图鉴 534 条必须全部 known。
## rate 是雌性八分比；fixed 在性别固定或无性别时有确定值，比例为 1–7 时为空串。
static func profile(species_id: int) -> Dictionary:
	var rate := rate_for(species_id)
	if rate == UNKNOWN_RATE:
		return {"known": false, "rate": UNKNOWN_RATE, "fixed": GENDERLESS,
			"genderless": false, "summary": "待核"}
	var fixed := GENDERLESS
	var summary := ""
	var genderless := false
	if rate < 0:
		genderless = true
		summary = "无性别"
	elif rate == 0:
		fixed = MALE
		summary = "仅雄性"
	elif rate >= FEMALE_EIGHTHS:
		fixed = FEMALE
		summary = "仅雌性"
	else:
		summary = "♂ %s%%  ♀ %s%%" % [_percent(FEMALE_EIGHTHS - rate), _percent(rate)]
	return {"known": true, "rate": rate, "fixed": fixed, "genderless": genderless, "summary": summary}


static func _percent(eighths: int) -> String:
	var value := float(eighths) * 12.5
	if is_equal_approx(value, roundf(value)):
		return str(int(roundf(value)))
	return "%.1f" % value


static func summary_for(species_id: int) -> String:
	return String(profile(species_id).get("summary", "待核"))


## 接受规范符号、旧英文别名和中文标签，返回规范值；无法识别时返回 UNKNOWN。
static func canonical(value: Variant) -> String:
	if value == null:
		return UNKNOWN
	var key := str(value).strip_edges().to_lower()
	match key:
		"♂", "male", "m", "雄性":
			return MALE
		"♀", "female", "f", "雌性":
			return FEMALE
		"", "genderless", "none", "无性别", "无":
			return GENDERLESS
	return UNKNOWN


static func label(value: Variant) -> String:
	match canonical(value):
		MALE:
			return "雄性"
		FEMALE:
			return "雌性"
		GENDERLESS:
			return "无性别"
	return "待核"


## 用于紧凑卡片：雄雌只显示符号，无性别显示短标签，避免只留空白。
static func short_label(value: Variant) -> String:
	match canonical(value):
		MALE, FEMALE:
			return canonical(value)
		GENDERLESS:
			return "无性别"
	return "待核"


static func glyph(value: Variant) -> String:
	var normalized := canonical(value)
	return normalized if normalized in [MALE, FEMALE] else ""


static func is_valid_for(species_id: int, value: Variant) -> bool:
	var normalized := canonical(value)
	if normalized == UNKNOWN:
		return false
	var entry := profile(species_id)
	if not bool(entry.get("known", false)):
		return false
	if bool(entry.get("genderless", false)):
		return normalized == GENDERLESS
	var fixed := String(entry.get("fixed", ""))
	if not fixed.is_empty():
		return normalized == fixed
	return normalized in [MALE, FEMALE]


## 按种族资料掷出个体性别。固定性别和无性别不消耗随机数；未知种族保留待核标记。
static func roll(species_id: int, rng: RandomNumberGenerator) -> Dictionary:
	var entry := profile(species_id)
	if not bool(entry.get("known", false)):
		return {"gender": GENDERLESS, "status": STATUS_PENDING}
	if bool(entry.get("genderless", false)):
		return {"gender": GENDERLESS, "status": STATUS_CONFIRMED}
	var fixed := String(entry.get("fixed", ""))
	if not fixed.is_empty():
		return {"gender": fixed, "status": STATUS_CONFIRMED}
	var female := rng.randi_range(1, FEMALE_EIGHTHS) <= int(entry.get("rate", 4))
	return {"gender": FEMALE if female else MALE, "status": STATUS_CONFIRMED}


static func opposites(left: Variant, right: Variant) -> bool:
	var a := canonical(left)
	var b := canonical(right)
	return a in [MALE, FEMALE] and b in [MALE, FEMALE] and a != b


## 斗争心：双方都有性别时同性 ×1.25、异性 ×0.75；任一方无性别（或未知）不变。
static func rivalry_multiplier(attacker: Variant, defender: Variant) -> float:
	var a := canonical(attacker)
	var b := canonical(defender)
	if a in [MALE, FEMALE] and b in [MALE, FEMALE]:
		return 1.25 if a == b else 0.75
	return 1.0


## 进化条件文字中的性别要求；用于现有数据里的雌雄分支核对与后续进化执行器。
static func evolution_condition_gender(condition: String) -> String:
	if condition.contains("雌性"):
		return FEMALE
	if condition.contains("雄性"):
		return MALE
	return ""


static func satisfies_evolution_condition(condition: String, value: Variant) -> bool:
	var required := evolution_condition_gender(condition)
	if required.is_empty():
		return true
	return canonical(value) == required


## 旧档迁移：只有原先待核或缺字段的记录才调用。已有且合法保留；否则固定种族用固定值，
## 比例种族以 UID 和种族 ID 的稳定摘要重掷，保证同一旧 UID 每次恢复得到同一种结果。
static func repair_legacy(species_id: int, uid: String, current: Variant) -> String:
	var normalized := canonical(current)
	if is_valid_for(species_id, normalized):
		return normalized
	var entry := profile(species_id)
	if not bool(entry.get("known", false)) or bool(entry.get("genderless", false)):
		return GENDERLESS
	var fixed := String(entry.get("fixed", ""))
	if not fixed.is_empty():
		return fixed
	var rng := RandomNumberGenerator.new()
	var digest := ("legacy_gender:%d:%s" % [species_id, uid]).sha256_text()
	rng.seed = digest.substr(0, 12).hex_to_int()
	return String(roll(species_id, rng).get("gender", GENDERLESS))

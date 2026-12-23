extends SceneTree
## 携带物注册表与素材契约：
## 159 个唯一稳定 ID（一期45 + 二期55 + 三期50 + 四期3 + 场地6）、分类计数、图标可加载且与归档原图逐字节一致、
## ID/中文/英文往返、空值与非法值安全、规则查询中性回退。
const Held = preload("res://scripts/playtest/held_items.gd")
const Roster = preload("res://scripts/playtest/roster.gd")
const Weather = preload("res://scenes/playtest/battle_weather.gd")
const CSV_PATH := "res://docs/reference/pokemonshowdown_items/清单/道具资源清单.csv"
const REFERENCE_ROOT := "res://docs/reference/pokemonshowdown_items/"
const PHASE1_IDS := [
	"silkscarf", "charcoal", "mysticwater", "magnet", "miracleseed", "nevermeltice", "blackbelt", "poisonbarb",
	"softsand", "sharpbeak", "twistedspoon", "silverpowder", "hardstone", "spelltag", "dragonfang", "blackglasses",
	"metalcoat", "fairyfeather", "flameplate", "splashplate", "zapplate", "meadowplate", "icicleplate", "fistplate",
	"toxicplate", "earthplate", "skyplate", "mindplate", "insectplate", "stoneplate", "spookyplate", "dracoplate",
	"dreadplate", "ironplate", "pixieplate", "heatrock", "damprock", "smoothrock", "icyrock", "muscleband",
	"wiseglasses", "expertbelt", "widelens", "lightclay", "sitrusberry",
]
const PHASE3_IDS := [
	"choiceband", "choicescarf", "choicespecs", "leftovers", "blacksludge", "flameorb", "toxicorb",
	"stickybarb", "lifeorb", "shellbell", "rockyhelmet", "protectivepads", "punchingglove", "assaultvest",
	"metronome", "mentalherb", "powerherb", "quickclaw", "laggingtail", "zoomlens", "custapberry",
	"kingsrock", "razorfang", "redcard", "ejectbutton", "ejectpack", "shedshell", "bindingband",
	"gripclaw", "airballoon", "ironball", "ringtarget", "mirrorherb", "covertcloak", "abilityshield",
	"loadeddice", "utilityumbrella", "leppaberry", "normalgem", "micleberry", "figyberry", "wikiberry",
	"magoberry", "aguavberry", "iapapaberry", "starfberry", "enigmaberry", "jabocaberry", "rowapberry",
	"destinyknot",
]
const PHASE4_IDS := [
	"razorclaw", "scopelens", "lansatberry",
]
const PHASE2_IDS := [
	"cheriberry", "chestoberry", "pechaberry", "rawstberry", "aspearberry", "persimberry", "lumberry", "oranberry",
	"liechiberry", "ganlonberry", "salacberry", "petayaberry", "apicotberry", "weaknesspolicy", "absorbbulb",
	"cellbattery", "luminousmoss", "snowball", "keeberry", "marangaberry", "whiteherb", "clearamulet",
	"adrenalineorb", "throatspray", "blunderpolicy", "eviolite", "lightball", "souldew", "adamantorb",
	"lustrousorb", "griseousorb", "brightpowder", "bigroot", "floatstone", "safetygoggles", "focusband",
	"focussash", "occaberry", "passhoberry", "wacanberry", "rindoberry", "yacheberry", "chopleberry",
	"kebiaberry", "shucaberry", "cobaberry", "payapaberry", "tangaberry", "chartiberry", "kasibberry",
	"habanberry", "colburberry", "babiriberry", "roseliberry", "chilanberry",
]

var checks := 0
var fails := 0

class FakeFighter extends RefCounted:
	var held_item := ""
	var ability_id := 0
	var species: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		fails += 1
		printerr("FAIL: ", label)


func _run() -> void:
	var ids := Held.all_ids()
	_check(ids.size() == 159, "159 unique item ids")
	var seen := {}
	for id in ids:
		_check(not seen.has(id) and not id.is_empty(), "unique id " + id)
		seen[id] = true
		_check(id == id.to_lower() and id.is_valid_ascii_identifier(), "ascii id " + id)
	var expected_ids := {}
	for id in PHASE1_IDS + PHASE2_IDS + PHASE3_IDS + PHASE4_IDS + ["electricseed", "grassyseed", "mistyseed", "psychicseed", "terrainextender","boosterenergy"]:
		_check(not expected_ids.has(id), "expected id listed once " + id)
		expected_ids[id] = true
		_check(seen.has(id), "expected phase item " + id)
	for id in seen:
		_check(expected_ids.has(id), "no unlisted catalog id " + id)

	var counts := {}
	var phase2_consumable_count := 0
	var phase2_persistent_count := 0
	var phase3_consumable_count := 0
	var phase3_persistent_count := 0
	var phase4_consumable_count := 0
	var phase4_persistent_count := 0
	for id in ids:
		var info := Held.entry(id)
		_check(not info.is_empty(), "entry " + id)
		for field: String in ["id", "name", "english", "category", "effect", "params", "description", "icon", "consumable", "category_label", "lifecycle"]:
			_check(info.has(field), "%s has %s" % [id, field])
		var category: String = info.category
		counts[category] = int(counts.get(category, 0)) + 1
		if category == "berry":
			_check(info.has("subcategory") and String(info.subcategory) in ["status", "recovery", "boost", "reduction", "retaliation"], "berry subcategory " + id)
		_check(not String(info.description).is_empty(), "description " + id)
		_check(String(info.icon) == "res://assets/ui/showdown/items/%s.png" % id, "icon path " + id)
		_check(Held.CATEGORY_LABELS.has(category), "category label " + category)
		# ID / 中文名 / 英文名往返（忽略大小写与首尾空格）
		_check(Held.normalize_id(id) == id, "id roundtrip " + id)
		_check(Held.normalize_id(info.name) == id, "chinese roundtrip " + id)
		_check(Held.normalize_id(String(info.english).to_upper()) == id, "english uppercase roundtrip " + id)
		_check(Held.normalize_id("  %s  " % info.name) == id, "trimmed chinese roundtrip " + id)
		_check(Held.canonical_name(id) == info.name, "canonical name " + id)
		_check(Held.is_consumable(id) == bool(info.consumable), "consumable flag " + id)
		if id in PHASE2_IDS:
			if bool(info.consumable):
				phase2_consumable_count += 1
			else:
				phase2_persistent_count += 1
		if id in PHASE3_IDS:
			if bool(info.consumable):
				phase3_consumable_count += 1
			else:
				phase3_persistent_count += 1
		if id in PHASE4_IDS:
			if bool(info.consumable):
				phase4_consumable_count += 1
			else:
				phase4_persistent_count += 1
	_check(counts == {"type": 18, "plate": 17, "damage": 10, "utility": 56, "weather": 5, "berry": 47, "exclusive": 6}, "category counts " + str(counts))
	_check(phase2_consumable_count == 43 and phase2_persistent_count == 12,
		"phase two consumption split is 43 consumable / 12 persistent")
	_check(phase3_consumable_count == 20 and phase3_persistent_count == 30,
		"phase three consumption split is 20 consumable / 30 persistent (actual %d/%d)" % [
			phase3_consumable_count, phase3_persistent_count])
	_check(phase4_consumable_count == 1 and phase4_persistent_count == 2,
		"phase four consumption split is 1 consumable / 2 persistent (actual %d/%d)" % [
			phase4_consumable_count, phase4_persistent_count])
	_check(Held.CATEGORY_ORDER == ["all", "type", "plate", "damage", "utility", "weather", "berry", "exclusive"], "category order")
	_check(Held.CATEGORY_LABELS.get("exclusive", "") == "专属", "exclusive category label")
	var berry_subcategories := {"status": 0, "recovery": 0, "boost": 0, "reduction": 0}
	for id in ids:
		var berry_info := Held.entry(id)
		if String(berry_info.category) == "berry":
			var subcategory := String(berry_info.subcategory)
			berry_subcategories[subcategory] = int(berry_subcategories.get(subcategory, 0)) + 1
	_check(berry_subcategories == {"status": 7, "recovery": 9, "boost": 11, "reduction": 18, "retaliation": 2}, "berry subcategory counts " + str(berry_subcategories))

	for id in ["figyberry", "wikiberry", "magoberry", "aguavberry", "iapapaberry"]:
		_check(floori(855.0 * float(Held.entry(id).params.heal_fraction)) == 285, "exact one third " + id)
	_check(Held.entry("stickybarb").lifecycle == "transfer" and Held.entry("airballoon").lifecycle == "break"
		and Held.entry("micleberry").lifecycle == "pending", "special item lifecycles")
	# 石板映射复用现有属性表；天气岩石映射复用现有天气表
	for plate: String in Held.Plates.TYPES:
		_check(Held.normalize_id(plate) != "", "plate registered " + plate)
	for kind: String in Weather.ROCKS:
		var rock: String = Weather.ROCKS[kind]
		var rock_id := Held.normalize_id(rock)
		_check(rock_id != "" and String(Held.entry(rock_id).params.weather) == kind, "rock mapping " + kind)

	# 空值与非法值
	_check(Held.normalize_id("") == "", "empty string")
	_check(Held.normalize_id("   ") == "", "blank string")
	_check(Held.normalize_id(null) == "", "null")
	_check(Held.normalize_id("not_a_real_item") == "", "unknown safe fallback")
	_check(Held.entry("not_a_real_item").is_empty(), "unknown entry empty")
	_check(Held.entry(null).is_empty(), "null entry empty")
	_check(Held.icon("not_a_real_item") == null, "unknown icon null")
	_check(not Held.is_consumable("not_a_real_item"), "unknown not consumable")

	# 159 张图标与归档原图逐字节一致，且尺寸 24×24
	var archive := _archive_paths()
	_check(archive.size() >= ids.size(), "archive csv rows")
	for id in ids:
		var path := String(Held.entry(id).icon)
		_check(ResourceLoader.exists(path), "resource exists " + id)
		_check(FileAccess.file_exists(path + ".import"), "import metadata exists " + id)
		var tex := Held.icon(id)
		_check(tex != null and tex.get_size() == Vector2(24, 24), "24x24 icon " + id)
		var source_path: String = REFERENCE_ROOT + String(archive.get(id, ""))
		_check(FileAccess.file_exists(source_path), "archive file " + id)
		if FileAccess.file_exists(source_path):
			var source_bytes := FileAccess.get_file_as_bytes(source_path)
			var local_bytes := FileAccess.get_file_as_bytes(path)
			_check(not source_bytes.is_empty() and source_bytes == local_bytes, "byte-identical icon " + id)
			var image := Image.new()
			_check(image.load_png_from_buffer(local_bytes) == OK and image.get_size() == Vector2i(24, 24)
				and image.get_format() == Image.FORMAT_RGBA8, "24x24 RGBA pixels " + id)

	# 规则查询中性回退
	var fighter := FakeFighter.new()
	_check(Held.effective_id(fighter) == "", "neutral empty item")
	var slash := Roster.get_move("slash").duplicate()
	_check(Held.power_factor(fighter, slash) == 1.0, "neutral power factor")
	_check(Held.damage_factor(fighter, 4.0) == 1.0, "neutral damage factor")
	_check(Held.accuracy_factor(fighter) == 1.0, "neutral accuracy factor")
	_check(Held.screen_frames(fighter) == 3000, "neutral screen frames")
	_check(Held.weather_frames(fighter, "sun") == 3000, "neutral weather frames")
	fighter.held_item = "火球石板"
	_check(Held.effective_id(fighter) == "flameplate", "named item resolves to stable id")
	fighter.held_item = "flameplate"
	_check(Held.effective_id(fighter) == "flameplate", "stable id resolves")
	fighter.ability_id = 103
	_check(Held.effective_id(fighter) == "", "Clumsy suppresses item")
	_check(Held.power_factor(fighter, slash) == 1.0 and Held.damage_factor(fighter, 4.0) == 1.0
		and Held.accuracy_factor(fighter) == 1.0 and Held.screen_frames(fighter) == 3000
		and Held.weather_frames(fighter, "sun") == 3000, "Clumsy neutral rules")
	fighter.ability_id = 127
	fighter.held_item = "sitrusberry"
	_check(Held.effective_id(fighter) == "sitrusberry", "Truant does not suppress held item")
	var rejected_consumption := Held.consume(fighter, "type_power")
	_check(rejected_consumption.is_empty() and fighter.held_item == "sitrusberry",
		"nonmatching expected effect does not consume the holder item")
	var consumed := Held.consume(fighter, "berry_heal")
	_check(consumed.get("id", "") == "sitrusberry" and fighter.held_item == "",
		"active consumable returns its entry and clears only holder state")
	_check(Held.consume(fighter, "berry_heal").is_empty(), "consumed item cannot trigger twice")
	fighter.held_item = "charcoal"
	var nonconsumable := Held.consume(fighter)
	_check(nonconsumable.is_empty() and fighter.held_item == "charcoal",
		"nonconsumable item is never consumed")
	fighter.species = {"id": 380, "form": 0, "name": "拉帝亚斯"}
	fighter.held_item = "souldew"
	var dragon_move := {"type": "dragon", "category": "special", "power": 90}
	_check(is_equal_approx(Held.power_factor(fighter, dragon_move), 1.2), "Soul Dew restricted type power")
	fighter.species = {"id": 382, "form": 0, "name": "盖欧卡"}
	_check(Held.power_factor(fighter, dragon_move) == 1.0, "Soul Dew species restriction")
	fighter.species = {"id": 380, "form": 0, "name": "拉帝亚斯"}
	var normal_move := {"type": "normal", "category": "physical", "power": 100}
	_check(Held.power_factor(fighter, normal_move) == 1.0, "Soul Dew type restriction")

	# 三期规则查询：中性回退与具体条目读取，查询不得消耗物品或改变持有状态。
	var third := FakeFighter.new()
	_check(Held.speed_multiplier(third) == 1.0 and not Held.grounds_holder(third)
		and not Held.levitates_holder(third) and not Held.blocks_utility_weather(third, "sun")
		and not Held.ability_protected(third) and not Held.contact_effects_blocked(third),
		"neutral phase-three rule queries")
	third.held_item = "choicescarf"
	_check(is_equal_approx(Held.speed_multiplier(third), 1.5) and third.held_item == "choicescarf",
		"Choice Scarf speed multiplier query is read-only")
	third.held_item = "ironball"
	_check(is_equal_approx(Held.speed_multiplier(third), 0.5) and Held.grounds_holder(third)
		and not Held.levitates_holder(third), "Iron Ball speed/grounding queries")
	third.held_item = "airballoon"
	_check(Held.levitates_holder(third) and not Held.grounds_holder(third), "Air Balloon levitation query")
	third.held_item = "utilityumbrella"
	_check(Held.blocks_utility_weather(third, "sun") and Held.blocks_utility_weather(third, "rain")
		and not Held.blocks_utility_weather(third, "sand") and not Held.blocks_utility_weather(third, "snow"),
		"Utility Umbrella blocks only sun and rain for its holder")
	third.held_item = "abilityshield"
	_check(Held.ability_protected(third), "Ability Shield protects the holder ability")
	third.held_item = "protectivepads"
	_check(Held.contact_effects_blocked(third) and Held.attack_is_contact(third, {"name": "雷电拳", "contact": true, "punch": true}),
		"Protective Pads keeps contact for accuracy but blocks contact effects")
	for name in ["乱抓", "击掌奇袭", "急速折返", "逆鳞", "臂锤", "暗影拳"]:
		_check(Held.attack_is_contact(third, {"name": name}), "contact fallback " + name)
	third.held_item = "punchingglove"
	for name in ["臂锤", "暗影拳", "百万吨重拳", "突飞猛扑"]:
		var punch := {"name": name, "category": "physical"}
		_check(not Held.attack_is_contact(third, punch) and Held.power_factor(third, punch) == 1.1
			and Held.Traits.power(89, punch, 90) == 1.2, "shared Iron Fist + glove tag " + name)
	_check(not Held.attack_is_contact(third, {"name": "雷电拳", "contact": true, "punch": true})
		and Held.attack_is_contact(third, {"name": "撞击", "contact": true}),
		"Punching Glove removes contact only from punch moves")
	third.held_item = "chargescarf"
	third.held_item = "choicescarf"
	var before_query := String(third.held_item)
	Held.effective_info(third)
	_check(String(third.held_item) == before_query, "rule queries do not mutate held item")

	print("HELD ITEM CATALOG: ", checks, " checks, failures=", fails)
	quit(int(fails > 0))


func _archive_paths() -> Dictionary:
	var result := {}
	var text := FileAccess.get_file_as_string(CSV_PATH)
	if text.is_empty():
		return result
	var lines := text.replace("\r", "").split("\n")
	for line in lines:
		var cols := line.split(",")
		if cols.size() < 11 or cols[0] == "序号" or cols[1] == "道具ID":
			continue
		result[cols[1]] = cols[10]
	return result

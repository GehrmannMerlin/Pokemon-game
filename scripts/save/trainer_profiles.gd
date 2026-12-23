extends RefCounted
## 历代可玩主角形象目录。稳定角色 ID、造型 ID、中文名、英文背景名、地区与头像/立绘。
## 头像和全身立绘使用同一张 80 × 80 透明画布运行时副本，保证两处一致。

const DEFAULT_CHARACTER := "brendan"
const DEFAULT_OUTFIT := "emerald"
const TRAINER_DIR := "res://assets/ui/lobby/trainers/"
const FALLBACK_OUTFIT := "res://assets/trainers/entrance/brendan.png"

const CHARACTER_ORDER: Array[String] = [
	"red", "leaf", "ethan", "kris", "lyra", "brendan", "may", "dawn", "lucas",
	"hilbert", "hilda", "nate", "rosa", "calem", "serena", "elio", "selene",
	"victor", "gloria", "rei", "akari", "florian", "juliana",
]
const CHARACTERS := {
	"red": {"name": "赤红", "english": "RED", "region": "关都", "map_hero": "male", "file": "red.png"},
	"leaf": {"name": "叶子", "english": "LEAF", "region": "关都", "map_hero": "female", "file": "leaf.png"},
	"ethan": {"name": "阿金", "english": "ETHAN", "region": "城都", "map_hero": "male", "file": "ethan.png"},
	"kris": {"name": "克丽丝", "english": "KRIS", "region": "城都", "map_hero": "female", "file": "kris.png"},
	"lyra": {"name": "琴音", "english": "LYRA", "region": "城都", "map_hero": "female", "file": "lyra.png"},
	"brendan": {"name": "佑树", "english": "BRENDAN", "region": "丰缘", "map_hero": "male", "file": "brendan-e.png"},
	"may": {"name": "小遥", "english": "MAY", "region": "丰缘", "map_hero": "female", "file": "may.png"},
	"dawn": {"name": "小光", "english": "DAWN", "region": "神奥", "map_hero": "female", "file": "dawn.png"},
	"lucas": {"name": "明辉", "english": "LUCAS", "region": "神奥", "map_hero": "male", "file": "lucas.png"},
	"hilbert": {"name": "斗也", "english": "HILBERT", "region": "合众", "map_hero": "male", "file": "hilbert.png"},
	"hilda": {"name": "斗子", "english": "HILDA", "region": "合众", "map_hero": "female", "file": "hilda.png"},
	"nate": {"name": "共平", "english": "NATE", "region": "合众", "map_hero": "male", "file": "nate.png"},
	"rosa": {"name": "鸣依", "english": "ROSA", "region": "合众", "map_hero": "female", "file": "rosa.png"},
	"calem": {"name": "卡鲁穆", "english": "CALEM", "region": "卡洛斯", "map_hero": "male", "file": "calem.png"},
	"serena": {"name": "莎莉娜", "english": "SERENA", "region": "卡洛斯", "map_hero": "female", "file": "serena.png"},
	"elio": {"name": "朗日", "english": "ELIO", "region": "阿罗拉", "map_hero": "male", "file": "elio.png"},
	"selene": {"name": "美月", "english": "SELENE", "region": "阿罗拉", "map_hero": "female", "file": "selene.png"},
	"victor": {"name": "小胜", "english": "VICTOR", "region": "伽勒尔", "map_hero": "male", "file": "victor.png"},
	"gloria": {"name": "小优", "english": "GLORIA", "region": "伽勒尔", "map_hero": "female", "file": "gloria.png"},
	"rei": {"name": "明耀", "english": "REI", "region": "洗翠", "map_hero": "male", "file": "rei.png"},
	"akari": {"name": "小照", "english": "AKARI", "region": "洗翠", "map_hero": "female", "file": "akari.png"},
	"florian": {"name": "弗洛里安", "english": "FLORIAN", "region": "帕底亚", "map_hero": "male", "file": "florian-s.png"},
	"juliana": {"name": "朱莉安娜", "english": "JULIANA", "region": "帕底亚", "map_hero": "female", "file": "juliana-s.png"},
}
const BRENDAN_OUTFITS := [
	{"id": "classic", "label": "经典", "file": "brendan.png",
		"region": Rect2(20, 5, 42, 42), "foot": Vector2(44.5, 77.0),
		"blurb": "红白帽衫  丰缘旅行最初的造型"},
	{"id": "emerald", "label": "绿宝石", "file": "brendan-e.png",
		"region": Rect2(24, 7, 40, 40), "foot": Vector2(44.5, 79.0),
		"blurb": "白色头发与绿色头带  当前默认造型"},
	{"id": "rs", "label": "红蓝宝石", "file": "brendan-rs.png",
		"region": Rect2(14, 7, 42, 42), "foot": Vector2(42.5, 79.0),
		"blurb": "红黑衣装与金色饰边  丰缘双版本造型"},
]


static func character_ids() -> Array[String]:
	return CHARACTER_ORDER.duplicate()


static func has_character(character_id: String) -> bool:
	return CHARACTERS.has(character_id)


static func character(character_id: String) -> Dictionary:
	var meta: Dictionary = CHARACTERS.get(character_id, CHARACTERS[DEFAULT_CHARACTER])
	var result := meta.duplicate()
	result["id"] = character_id if CHARACTERS.has(character_id) else DEFAULT_CHARACTER
	return result


static func display_name(character_id: String) -> String:
	return String(character(character_id).get("name", "佑树"))


static func region(character_id: String) -> String:
	return String(character(character_id).get("region", "丰缘"))


static func english_name(character_id: String) -> String:
	return String(character(character_id).get("english", "BRENDAN"))


static func map_hero(character_id: String) -> StringName:
	var hero := String(character(character_id).get("map_hero", "male"))
	return StringName(hero)


static func outfit_order(character_id: String) -> Array[String]:
	if character_id == "brendan":
		return ["classic", "emerald", "rs"]
	return ["default"]


static func default_outfit(character_id: String) -> String:
	if character_id == "brendan":
		return DEFAULT_OUTFIT
	return "default"


static func has_outfit(character_id: String, outfit_id: String) -> bool:
	return outfit_order(character_id).has(outfit_id)


static func outfit(character_id: String, outfit_id: String = "") -> Dictionary:
	var safe_char := character_id if CHARACTERS.has(character_id) else DEFAULT_CHARACTER
	if not has_outfit(safe_char, outfit_id):
		outfit_id = default_outfit(safe_char)
	if safe_char == "brendan":
		for row: Dictionary in BRENDAN_OUTFITS:
			if String(row.id) == outfit_id:
				var result := row.duplicate()
				result["character_id"] = safe_char
				result["texture"] = TRAINER_DIR + String(row.file)
				result["fallback"] = FALLBACK_OUTFIT
				result["avatar_region"] = row.region
				result["foot_anchor"] = row.foot
				return result
	var meta := character(safe_char)
	var texture_path := TRAINER_DIR + String(meta.get("file", "brendan-e.png"))
	return {
		"id": outfit_id, "character_id": safe_char, "label": "默认造型",
		"texture": texture_path, "fallback": FALLBACK_OUTFIT,
		"avatar_region": Rect2(8, 4, 64, 64), "foot_anchor": Vector2(40.0, 79.0),
		"blurb": String(meta.region) + "旅行造型",
	}


static func normalize_identity(character_id: String, outfit_id: String) -> Dictionary:
	var safe_char := character_id if CHARACTERS.has(character_id) else DEFAULT_CHARACTER
	var safe_outfit := outfit_id if has_outfit(safe_char, outfit_id) else default_outfit(safe_char)
	return {"character_id": safe_char, "outfit_id": safe_outfit}


## 素材缺失清单；返回空数组表示当前目录资源齐全。
static func missing_assets() -> Array[String]:
	var missing: Array[String] = []
	for character_id in CHARACTER_ORDER:
		for outfit_id in outfit_order(character_id):
			var info := outfit(character_id, outfit_id)
			if not ResourceLoader.exists(String(info.texture)):
				missing.append(String(info.texture))
	return missing

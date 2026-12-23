extends RefCounted
## 自由对战携带物注册表（153 件）。
## 唯一数据源：稳定 ASCII ID、中文名、英文名、分类、说明、效果与参数。
## 规则查询都从有效持有物读取；空值、未知值、笨拙失效返回中性效果。
## 资料口径与逐件来源见 docs/自由对战携带物接入建议.md、
## docs/自由对战携带物三期实施任务书.md、docs/自由对战携带物四期实施任务书.md
## 与 docs/自由对战携带物三期验收/资源与界面.md。

const Plates = preload("res://scripts/playtest/arceus_plates.gd")
const Weather = preload("res://scenes/playtest/battle_weather.gd")
const Traits = preload("res://scripts/playtest/advanced_abilities.gd")
const Abilities = preload("res://scripts/playtest/ability_registry.gd")
const Roster = preload("res://scripts/playtest/roster.gd")

const ICON_DIR := "res://assets/ui/showdown/items/"
const SCREEN_FRAMES := 3000
const SCREEN_EXTENDED_FRAMES := 4800
const WEATHER_FRAMES := 3000
const WEATHER_EXTENDED_FRAMES := 4800
const TYPE_POWER_MULTIPLIER := 1.2
const CATEGORY_POWER_MULTIPLIER := 1.1
const EXPERT_BELT_MULTIPLIER := 1.2
const WIDE_LENS_MULTIPLIER := 1.1

const CATEGORY_ORDER: Array[String] = ["all", "type", "plate", "damage", "utility", "weather", "berry", "exclusive"]
const CATEGORY_LABELS := {
	"all": "全部", "type": "属性", "plate": "石板", "damage": "增伤",
	"utility": "辅助", "weather": "天气", "berry": "树果", "exclusive": "专属",
}

const TYPE_BOOSTERS := [
	["silkscarf", "丝绸围巾", "Silk Scarf", "normal"],
	["charcoal", "木炭", "Charcoal", "fire"],
	["mysticwater", "神秘水滴", "Mystic Water", "water"],
	["magnet", "磁铁", "Magnet", "electric"],
	["miracleseed", "奇迹种子", "Miracle Seed", "grass"],
	["nevermeltice", "不融冰", "Never-Melt Ice", "ice"],
	["blackbelt", "黑带", "Black Belt", "fighting"],
	["poisonbarb", "毒针", "Poison Barb", "poison"],
	["softsand", "柔软沙子", "Soft Sand", "ground"],
	["sharpbeak", "锐利鸟嘴", "Sharp Beak", "flying"],
	["twistedspoon", "弯曲的汤匙", "Twisted Spoon", "psychic"],
	["silverpowder", "银粉", "Silver Powder", "bug"],
	["hardstone", "硬石头", "Hard Stone", "rock"],
	["spelltag", "咒术之符", "Spell Tag", "ghost"],
	["dragonfang", "龙之牙", "Dragon Fang", "dragon"],
	["blackglasses", "黑色眼镜", "Black Glasses", "dark"],
	["metalcoat", "金属膜", "Metal Coat", "steel"],
	["fairyfeather", "妖精之羽", "Fairy Feather", "fairy"],
]

const PLATE_ROWS := [
	["flameplate", "火球石板", "Flame Plate"],
	["splashplate", "水滴石板", "Splash Plate"],
	["zapplate", "雷电石板", "Zap Plate"],
	["meadowplate", "碧绿石板", "Meadow Plate"],
	["icicleplate", "冰柱石板", "Icicle Plate"],
	["fistplate", "拳头石板", "Fist Plate"],
	["toxicplate", "剧毒石板", "Toxic Plate"],
	["earthplate", "大地石板", "Earth Plate"],
	["skyplate", "蓝天石板", "Sky Plate"],
	["mindplate", "神奇石板", "Mind Plate"],
	["insectplate", "玉虫石板", "Insect Plate"],
	["stoneplate", "岩石石板", "Stone Plate"],
	["spookyplate", "妖怪石板", "Spooky Plate"],
	["dracoplate", "龙之石板", "Draco Plate"],
	["dreadplate", "恶颜石板", "Dread Plate"],
	["ironplate", "钢铁石板", "Iron Plate"],
	["pixieplate", "妖精石板", "Pixie Plate"],
]

const ROCK_IDS := {"sun": "heatrock", "rain": "damprock", "sand": "smoothrock", "snow": "icyrock"}
const ROCK_ENGLISH := {
	"heatrock": "Heat Rock", "damprock": "Damp Rock",
	"smoothrock": "Smooth Rock", "icyrock": "Icy Rock",
}

const EXTRA_ROWS := [
	{"id":"boosterenergy","name":"驱劲能量","english":"Booster Energy","category":"utility","effect":"booster_energy","params":{},"consumable":true,"description":"没有电气场地时消耗，激活夸克充能，换下后结束。"},
	{"id": "electricseed", "name": "电气种子", "english": "Electric Seed", "category": "utility", "effect": "terrain_seed", "params": {"terrain": "electric", "stat": "defense"}, "consumable": true, "description": "电气场地中消耗，防御提高1级，无需接地。"},
	{"id": "grassyseed", "name": "青草种子", "english": "Grassy Seed", "category": "utility", "effect": "terrain_seed", "params": {"terrain": "grass", "stat": "defense"}, "consumable": true, "description": "青草场地中消耗，防御提高1级，无需接地。"},
	{"id": "mistyseed", "name": "薄雾种子", "english": "Misty Seed", "category": "utility", "effect": "terrain_seed", "params": {"terrain": "fairy", "stat": "special_defense"}, "consumable": true, "description": "薄雾场地中消耗，特防提高1级，无需接地。"},
	{"id": "psychicseed", "name": "精神种子", "english": "Psychic Seed", "category": "utility", "effect": "terrain_seed", "params": {"terrain": "psychic", "stat": "special_defense"}, "consumable": true, "description": "精神场地中消耗，特防提高1级，无需接地。"},
	{"id": "terrainextender", "name": "大地膜", "english": "Terrain Extender", "category": "utility", "effect": "terrain_extender", "params": {}, "consumable": false, "description": "自己展开的场地由50秒延长至80秒。"},
	{
		"id": "muscleband", "name": "力量头带", "english": "Muscle Band", "category": "damage",
		"effect": "category_power", "params": {"category": "physical", "multiplier": CATEGORY_POWER_MULTIPLIER},
		"consumable": false, "description": "携带者使出的物理招式威力提高 10%。",
	},
	{
		"id": "wiseglasses", "name": "博识眼镜", "english": "Wise Glasses", "category": "damage",
		"effect": "category_power", "params": {"category": "special", "multiplier": CATEGORY_POWER_MULTIPLIER},
		"consumable": false, "description": "携带者使出的特殊招式威力提高 10%。",
	},
	{
		"id": "expertbelt", "name": "达人带", "english": "Expert Belt", "category": "damage",
		"effect": "expert_belt", "params": {"multiplier": EXPERT_BELT_MULTIPLIER, "threshold": 1.0},
		"consumable": false, "description": "效果绝佳的攻击伤害提高 20%；四倍弱点也只提高一次。",
	},
	{
		"id": "widelens", "name": "广角镜", "english": "Wide Lens", "category": "utility",
		"effect": "accuracy", "params": {"multiplier": WIDE_LENS_MULTIPLIER},
		"consumable": false, "description": "招式的命中率乘以 1.1；必中、接触与闪避规则不变。",
	},
	{
		"id": "lightclay", "name": "光之黏土", "english": "Light Clay", "category": "utility",
		"effect": "screen_duration", "params": {"frames": SCREEN_EXTENDED_FRAMES},
		"consumable": false, "description": "反射壁、光墙与极光幕的持续时间由 50 秒延长至 80 秒。",
	},
	{
		"id": "sitrusberry", "name": "文柚果", "english": "Sitrus Berry", "category": "berry",
		"subcategory": "recovery",
		"effect": "berry_heal", "params": {"threshold": 0.5, "heal_fraction": 0.25},
		"consumable": true, "description": "HP 不高于一半时消耗，回复最大 HP 的 1/4。",
	},
]

const PHASE2_ROWS := [
	{
		"id": "cheriberry", "name": "樱子果", "english": "Cheri Berry", "category": "berry", "subcategory": "status",
		"effect": "status_cure", "params": {"statuses": ["paralysis"]}, "consumable": true,
		"description": "陷入麻痹时消耗，解除麻痹。",
	},
	{
		"id": "chestoberry", "name": "零余果", "english": "Chesto Berry", "category": "berry", "subcategory": "status",
		"effect": "status_cure", "params": {"statuses": ["sleep"]}, "consumable": true,
		"description": "陷入睡眠时消耗，解除睡眠。",
	},
	{
		"id": "pechaberry", "name": "桃桃果", "english": "Pecha Berry", "category": "berry", "subcategory": "status",
		"effect": "status_cure", "params": {"statuses": ["poison", "toxic"]}, "consumable": true,
		"description": "陷入中毒或剧毒时消耗，解除中毒并清除剧毒计数。",
	},
	{
		"id": "rawstberry", "name": "莓莓果", "english": "Rawst Berry", "category": "berry", "subcategory": "status",
		"effect": "status_cure", "params": {"statuses": ["burn"]}, "consumable": true,
		"description": "陷入灼伤时消耗，解除灼伤。",
	},
	{
		"id": "aspearberry", "name": "利木果", "english": "Aspear Berry", "category": "berry", "subcategory": "status",
		"effect": "status_cure", "params": {"statuses": ["freeze"]}, "consumable": true,
		"description": "陷入冰冻时消耗，解除冰冻。",
	},
	{
		"id": "persimberry", "name": "柿仔果", "english": "Persim Berry", "category": "berry", "subcategory": "status",
		"effect": "status_cure", "params": {"statuses": ["confusion"]}, "consumable": true,
		"description": "陷入混乱时消耗，解除混乱。",
	},
	{
		"id": "lumberry", "name": "木子果", "english": "Lum Berry", "category": "berry", "subcategory": "status",
		"effect": "status_cure", "params": {"scope": "major_and_confusion"}, "consumable": true,
		"description": "陷入主要异常或混乱时消耗，解除当前所有主要异常和混乱。",
	},
	{
		"id": "oranberry", "name": "橙橙果", "english": "Oran Berry", "category": "berry", "subcategory": "recovery",
		"effect": "fixed_heal", "params": {"trigger": "hp_at_or_below_fraction", "threshold": 0.5, "heal_hp": 10}, "consumable": true,
		"description": "存活且 HP 不高于一半时消耗，回复 10 HP。",
	},
	{
		"id": "liechiberry", "name": "枝荔果", "english": "Liechi Berry", "category": "berry", "subcategory": "boost",
		"effect": "low_hp_stage", "params": {"threshold_fraction": 0.25, "gluttony_threshold_fraction": 0.5, "stat": "attack", "amount": 1}, "consumable": true,
		"description": "存活且 HP 不高于四分之一时消耗，物攻提高 1 阶；贪吃鬼适用时阈值为二分之一。",
	},
	{
		"id": "ganlonberry", "name": "龙睛果", "english": "Ganlon Berry", "category": "berry", "subcategory": "boost",
		"effect": "low_hp_stage", "params": {"threshold_fraction": 0.25, "gluttony_threshold_fraction": 0.5, "stat": "defense", "amount": 1}, "consumable": true,
		"description": "存活且 HP 不高于四分之一时消耗，物防提高 1 阶；贪吃鬼适用时阈值为二分之一。",
	},
	{
		"id": "salacberry", "name": "沙鳞果", "english": "Salac Berry", "category": "berry", "subcategory": "boost",
		"effect": "low_hp_stage", "params": {"threshold_fraction": 0.25, "gluttony_threshold_fraction": 0.5, "stat": "speed", "amount": 1}, "consumable": true,
		"description": "存活且 HP 不高于四分之一时消耗，速度提高 1 阶；贪吃鬼适用时阈值为二分之一。",
	},
	{
		"id": "petayaberry", "name": "龙火果", "english": "Petaya Berry", "category": "berry", "subcategory": "boost",
		"effect": "low_hp_stage", "params": {"threshold_fraction": 0.25, "gluttony_threshold_fraction": 0.5, "stat": "special_attack", "amount": 1}, "consumable": true,
		"description": "存活且 HP 不高于四分之一时消耗，特攻提高 1 阶；贪吃鬼适用时阈值为二分之一。",
	},
	{
		"id": "apicotberry", "name": "杏仔果", "english": "Apicot Berry", "category": "berry", "subcategory": "boost",
		"effect": "low_hp_stage", "params": {"threshold_fraction": 0.25, "gluttony_threshold_fraction": 0.5, "stat": "special_defense", "amount": 1}, "consumable": true,
		"description": "存活且 HP 不高于四分之一时消耗，特防提高 1 阶；贪吃鬼适用时阈值为二分之一。",
	},
	{
		"id": "weaknesspolicy", "name": "弱点保险", "english": "Weakness Policy", "category": "utility",
		"effect": "super_effective_stage", "params": {"trigger": "super_effective", "threshold": 1.0, "amount": 2, "changes": [{"stat": "attack", "amount": 2}, {"stat": "special_attack", "amount": 2}]}, "consumable": true,
		"description": "受到效果绝佳的直接攻击伤害后消耗，物攻和特攻各提高 2 阶。",
	},
	{
		"id": "absorbbulb", "name": "球根", "english": "Absorb Bulb", "category": "utility",
		"effect": "incoming_type_stage", "params": {"trigger": "type", "type": "water", "stat": "special_attack", "amount": 1}, "consumable": true,
		"description": "受到水属性直接攻击伤害后消耗，特攻提高 1 阶。",
	},
	{
		"id": "cellbattery", "name": "充电电池", "english": "Cell Battery", "category": "utility",
		"effect": "incoming_type_stage", "params": {"trigger": "type", "type": "electric", "stat": "attack", "amount": 1}, "consumable": true,
		"description": "受到电属性直接攻击伤害后消耗，物攻提高 1 阶。",
	},
	{
		"id": "luminousmoss", "name": "光苔", "english": "Luminous Moss", "category": "utility",
		"effect": "incoming_type_stage", "params": {"trigger": "type", "type": "water", "stat": "special_defense", "amount": 1}, "consumable": true,
		"description": "受到水属性直接攻击伤害后消耗，特防提高 1 阶。",
	},
	{
		"id": "snowball", "name": "雪球", "english": "Snowball", "category": "utility",
		"effect": "incoming_type_stage", "params": {"trigger": "type", "type": "ice", "stat": "attack", "amount": 1}, "consumable": true,
		"description": "受到冰属性直接攻击伤害后消耗，物攻提高 1 阶。",
	},
	{
		"id": "keeberry", "name": "亚开果", "english": "Kee Berry", "category": "berry", "subcategory": "boost",
		"effect": "damage_taken_stage", "params": {"trigger": "physical", "stat": "defense", "amount": 1}, "consumable": true,
		"description": "受到物理招式的直接伤害且存活时消耗，物防提高 1 阶。",
	},
	{
		"id": "marangaberry", "name": "香罗果", "english": "Maranga Berry", "category": "berry", "subcategory": "boost",
		"effect": "damage_taken_stage", "params": {"trigger": "special", "stat": "special_defense", "amount": 1}, "consumable": true,
		"description": "受到特殊招式的直接伤害且存活时消耗，特防提高 1 阶。",
	},
	{
		"id": "whiteherb", "name": "白色香草", "english": "White Herb", "category": "utility",
		"effect": "clear_negative_stages", "params": {"trigger": "after_stage_batch", "scope": "all_negative"}, "consumable": true,
		"description": "任一能力阶级降到负值时消耗，将所有负阶级恢复至 0；正阶级不变。",
	},
	{
		"id": "clearamulet", "name": "清净坠饰", "english": "Clear Amulet", "category": "utility",
		"effect": "opponent_stage_immunity", "params": {"source": "opponent", "stages": "negative", "preserve_self_cost": true}, "consumable": false,
		"description": "阻止对手造成的能力阶级下降；自身招式代价仍生效。",
	},
	{
		"id": "adrenalineorb", "name": "胆怯球", "english": "Adrenaline Orb", "category": "utility",
		"effect": "event_stage", "params": {"trigger": "intimidate", "stat": "speed", "amount": 1}, "consumable": true,
		"description": "受到威吓能力影响后消耗，速度提高 1 阶。",
	},
	{
		"id": "throatspray", "name": "爽喉喷雾", "english": "Throat Spray", "category": "utility",
		"effect": "event_stage", "params": {"trigger": "successful_sound_move", "stat": "special_attack", "amount": 1}, "consumable": true,
		"description": "成功使用带有声音标签的招式后消耗，特攻提高 1 阶。",
	},
	{
		"id": "blunderpolicy", "name": "打空保险", "english": "Blunder Policy", "category": "utility",
		"effect": "event_stage", "params": {"trigger": "accuracy_roll_failed", "stat": "speed", "amount": 2}, "consumable": true,
		"description": "因概率命中判定失败时消耗，速度提高 2 阶；走位、闪避、距离或免疫不触发。",
	},
	{
		"id": "eviolite", "name": "进化奇石", "english": "Eviolite", "category": "exclusive",
		"effect": "species_restricted_stats", "params": {"requires_evolution": true, "stats": ["defense", "special_defense"], "multiplier": 1.5, "scope": "direct_damage"}, "consumable": false,
		"description": "可继续进化的当前形态在直接伤害计算中物防和特防提高 50%。",
	},
	{
		"id": "lightball", "name": "电气球", "english": "Light Ball", "category": "exclusive",
		"effect": "species_restricted_stats", "params": {"species_ids": [25], "stats": ["attack", "special_attack"], "multiplier": 2.0, "scope": "direct_damage"}, "consumable": false,
		"description": "皮卡丘的物攻和特攻在直接伤害计算中加倍；雷丘不适用。",
	},
	{
		"id": "souldew", "name": "心之水滴", "english": "Soul Dew", "category": "exclusive",
		"effect": "species_restricted_offense", "params": {"species_ids": [380, 381], "types": ["dragon", "psychic"], "multiplier": 1.2}, "consumable": false,
		"description": "拉帝亚斯或拉帝欧斯使出的龙、超能力属性攻击招式威力提高 20%。",
	},
	{
		"id": "adamantorb", "name": "金刚宝珠", "english": "Adamant Orb", "category": "exclusive",
		"effect": "species_restricted_offense", "params": {"species_ids": [483], "types": ["steel", "dragon"], "multiplier": 1.2}, "consumable": false,
		"description": "帝牙卢卡使出的钢、龙属性攻击招式威力提高 20%。",
	},
	{
		"id": "lustrousorb", "name": "白玉宝珠", "english": "Lustrous Orb", "category": "exclusive",
		"effect": "species_restricted_offense", "params": {"species_ids": [484], "types": ["water", "dragon"], "multiplier": 1.2}, "consumable": false,
		"description": "帕路奇亚使出的水、龙属性攻击招式威力提高 20%。",
	},
	{
		"id": "griseousorb", "name": "白金宝珠", "english": "Griseous Orb", "category": "exclusive",
		"effect": "species_restricted_offense", "params": {"species_ids": [487], "types": ["ghost", "dragon"], "multiplier": 1.2}, "consumable": false,
		"description": "骑拉帝纳使出的幽灵、龙属性攻击招式威力提高 20%；不改变形态。",
	},
	{
		"id": "brightpowder", "name": "光粉", "english": "BrightPowder", "category": "utility",
		"effect": "accuracy_evasion", "params": {"target": "attacker", "multiplier": 0.9, "scope": "probability_accuracy_only"}, "consumable": false,
		"description": "攻击持有者的招式概率命中修正乘以 0.9；不影响必中招式或几何闪避。",
	},
	{
		"id": "bigroot", "name": "大根茎", "english": "Big Root", "category": "utility",
		"effect": "drain_heal", "params": {"multiplier": 1.3, "scope": "drain_recovery_only"}, "consumable": false,
		"description": "吸取招式等适用效果的回复量提高 30%；不提高伤害、普通回复或回体。",
	},
	{
		"id": "floatstone", "name": "轻石", "english": "Float Stone", "category": "utility",
		"effect": "weight_multiplier", "params": {"multiplier": 0.5, "round": "floor", "minimum_units": 1, "unit_kg": 0.1}, "consumable": false,
		"description": "持有者有效体重减半，向下取整且最低为 0.1 kg；不改变移动速度、高度或碰撞体。",
	},
	{
		"id": "safetygoggles", "name": "防尘护目镜", "english": "Safety Goggles", "category": "utility",
		"effect": "powder_weather_immunity", "params": {"powder": true, "contact_spore": true, "sandstorm": true, "weather": true}, "consumable": false,
		"description": "免疫粉末招式、孢子特性与沙暴伤害；其他天气效果仍生效。",
	},
	{
		"id": "focusband", "name": "气势头带", "english": "Focus Band", "category": "utility",
		"effect": "lethal_survival", "params": {"trigger": "lethal_direct_damage", "chance": 0.1, "survive_hp": 1, "consume": false}, "consumable": false,
		"description": "受到会导致倒下的直接攻击时有 10% 概率保留 1 HP，不消耗。",
	},
	{
		"id": "focussash", "name": "气势披带", "english": "Focus Sash", "category": "utility",
		"effect": "lethal_survival", "params": {"trigger": "lethal_direct_damage", "require_full_hp": true, "survive_hp": 1, "consume": true}, "consumable": true,
		"description": "满 HP 时受到会导致倒下的直接攻击后消耗，保留 1 HP。",
	},
	{
		"id": "occaberry", "name": "巧可果", "english": "Occa Berry", "category": "berry", "subcategory": "reduction",
		"effect": "resist_berry", "params": {"trigger": "direct_hit_damage", "type": "fire", "super_effective": true, "multiplier": 0.5}, "consumable": true,
		"description": "受到效果绝佳的火属性直接攻击伤害时消耗，伤害减半。",
	},
	{
		"id": "passhoberry", "name": "千香果", "english": "Passho Berry", "category": "berry", "subcategory": "reduction",
		"effect": "resist_berry", "params": {"trigger": "direct_hit_damage", "type": "water", "super_effective": true, "multiplier": 0.5}, "consumable": true,
		"description": "受到效果绝佳的水属性直接攻击伤害时消耗，伤害减半。",
	},
	{
		"id": "wacanberry", "name": "烛木果", "english": "Wacan Berry", "category": "berry", "subcategory": "reduction",
		"effect": "resist_berry", "params": {"trigger": "direct_hit_damage", "type": "electric", "super_effective": true, "multiplier": 0.5}, "consumable": true,
		"description": "受到效果绝佳的电属性直接攻击伤害时消耗，伤害减半。",
	},
	{
		"id": "rindoberry", "name": "罗子果", "english": "Rindo Berry", "category": "berry", "subcategory": "reduction",
		"effect": "resist_berry", "params": {"trigger": "direct_hit_damage", "type": "grass", "super_effective": true, "multiplier": 0.5}, "consumable": true,
		"description": "受到效果绝佳的草属性直接攻击伤害时消耗，伤害减半。",
	},
	{
		"id": "yacheberry", "name": "番荔果", "english": "Yache Berry", "category": "berry", "subcategory": "reduction",
		"effect": "resist_berry", "params": {"trigger": "direct_hit_damage", "type": "ice", "super_effective": true, "multiplier": 0.5}, "consumable": true,
		"description": "受到效果绝佳的冰属性直接攻击伤害时消耗，伤害减半。",
	},
	{
		"id": "chopleberry", "name": "莲蒲果", "english": "Chople Berry", "category": "berry", "subcategory": "reduction",
		"effect": "resist_berry", "params": {"trigger": "direct_hit_damage", "type": "fighting", "super_effective": true, "multiplier": 0.5}, "consumable": true,
		"description": "受到效果绝佳的格斗属性直接攻击伤害时消耗，伤害减半。",
	},
	{
		"id": "kebiaberry", "name": "通通果", "english": "Kebia Berry", "category": "berry", "subcategory": "reduction",
		"effect": "resist_berry", "params": {"trigger": "direct_hit_damage", "type": "poison", "super_effective": true, "multiplier": 0.5}, "consumable": true,
		"description": "受到效果绝佳的毒属性直接攻击伤害时消耗，伤害减半。",
	},
	{
		"id": "shucaberry", "name": "腰木果", "english": "Shuca Berry", "category": "berry", "subcategory": "reduction",
		"effect": "resist_berry", "params": {"trigger": "direct_hit_damage", "type": "ground", "super_effective": true, "multiplier": 0.5}, "consumable": true,
		"description": "受到效果绝佳的地面属性直接攻击伤害时消耗，伤害减半。",
	},
	{
		"id": "cobaberry", "name": "棱瓜果", "english": "Coba Berry", "category": "berry", "subcategory": "reduction",
		"effect": "resist_berry", "params": {"trigger": "direct_hit_damage", "type": "flying", "super_effective": true, "multiplier": 0.5}, "consumable": true,
		"description": "受到效果绝佳的飞行属性直接攻击伤害时消耗，伤害减半。",
	},
	{
		"id": "payapaberry", "name": "福禄果", "english": "Payapa Berry", "category": "berry", "subcategory": "reduction",
		"effect": "resist_berry", "params": {"trigger": "direct_hit_damage", "type": "psychic", "super_effective": true, "multiplier": 0.5}, "consumable": true,
		"description": "受到效果绝佳的超能力属性直接攻击伤害时消耗，伤害减半。",
	},
	{
		"id": "tangaberry", "name": "扁樱果", "english": "Tanga Berry", "category": "berry", "subcategory": "reduction",
		"effect": "resist_berry", "params": {"trigger": "direct_hit_damage", "type": "bug", "super_effective": true, "multiplier": 0.5}, "consumable": true,
		"description": "受到效果绝佳的虫属性直接攻击伤害时消耗，伤害减半。",
	},
	{
		"id": "chartiberry", "name": "草蚕果", "english": "Charti Berry", "category": "berry", "subcategory": "reduction",
		"effect": "resist_berry", "params": {"trigger": "direct_hit_damage", "type": "rock", "super_effective": true, "multiplier": 0.5}, "consumable": true,
		"description": "受到效果绝佳的岩石属性直接攻击伤害时消耗，伤害减半。",
	},
	{
		"id": "kasibberry", "name": "佛柑果", "english": "Kasib Berry", "category": "berry", "subcategory": "reduction",
		"effect": "resist_berry", "params": {"trigger": "direct_hit_damage", "type": "ghost", "super_effective": true, "multiplier": 0.5}, "consumable": true,
		"description": "受到效果绝佳的幽灵属性直接攻击伤害时消耗，伤害减半。",
	},
	{
		"id": "habanberry", "name": "莓榴果", "english": "Haban Berry", "category": "berry", "subcategory": "reduction",
		"effect": "resist_berry", "params": {"trigger": "direct_hit_damage", "type": "dragon", "super_effective": true, "multiplier": 0.5}, "consumable": true,
		"description": "受到效果绝佳的龙属性直接攻击伤害时消耗，伤害减半。",
	},
	{
		"id": "colburberry", "name": "刺耳果", "english": "Colbur Berry", "category": "berry", "subcategory": "reduction",
		"effect": "resist_berry", "params": {"trigger": "direct_hit_damage", "type": "dark", "super_effective": true, "multiplier": 0.5}, "consumable": true,
		"description": "受到效果绝佳的恶属性直接攻击伤害时消耗，伤害减半。",
	},
	{
		"id": "babiriberry", "name": "霹霹果", "english": "Babiri Berry", "category": "berry", "subcategory": "reduction",
		"effect": "resist_berry", "params": {"trigger": "direct_hit_damage", "type": "steel", "super_effective": true, "multiplier": 0.5}, "consumable": true,
		"description": "受到效果绝佳的钢属性直接攻击伤害时消耗，伤害减半。",
	},
	{
		"id": "roseliberry", "name": "洛玫果", "english": "Roseli Berry", "category": "berry", "subcategory": "reduction",
		"effect": "resist_berry", "params": {"trigger": "direct_hit_damage", "type": "fairy", "super_effective": true, "multiplier": 0.5}, "consumable": true,
		"description": "受到效果绝佳的妖精属性直接攻击伤害时消耗，伤害减半。",
	},
	{
		"id": "chilanberry", "name": "灯浆果", "english": "Chilan Berry", "category": "berry", "subcategory": "reduction",
		"effect": "resist_berry", "params": {"trigger": "direct_hit_damage", "type": "normal", "super_effective": false, "any_effectiveness": true, "multiplier": 0.5}, "consumable": true,
		"description": "受到一般属性直接攻击伤害时消耗，伤害减半；不要求效果绝佳。",
	},
]

const SITRUS := {"threshold": 0.5, "heal_fraction": 0.25}
const PHASE3_INTERVAL := 600
const PHASE3_ORB_FIRST := 180

const PHASE3_ROWS := [
	{
		"id": "choiceband", "name": "讲究头带", "english": "Choice Band", "category": "damage",
		"effect": "choice_band", "params": {"stat": "attack", "multiplier": 1.5, "locks_move": true}, "consumable": false,
		"description": "物攻在伤害计算中 ×1.5；首次实际释放并扣 PP 后锁招，换下清除锁定，不减免冷却。",
	},
	{
		"id": "choicescarf", "name": "讲究围巾", "english": "Choice Scarf", "category": "utility",
		"effect": "choice_scarf", "params": {"stat": "speed", "multiplier": 1.5, "locks_move": true}, "consumable": false,
		"description": "有效速度 ×1.5（100→150）；首次实际释放并扣 PP 后锁招，冷却、移速与前后摇随速度动态更新。",
	},
	{
		"id": "choicespecs", "name": "讲究眼镜", "english": "Choice Specs", "category": "damage",
		"effect": "choice_specs", "params": {"stat": "special_attack", "multiplier": 1.5, "locks_move": true}, "consumable": false,
		"description": "特攻在伤害计算中 ×1.5；首次实际释放并扣 PP 后锁招，换下清除锁定，不减免冷却。",
	},
	{
		"id": "leftovers", "name": "吃剩的东西", "english": "Leftovers", "category": "utility",
		"effect": "leftovers", "params": {"fraction": 0.0625, "interval": PHASE3_INTERVAL}, "consumable": false,
		"description": "每有效在场 600 帧（10 秒）回复最大 HP 的 1/16；满血不积攒次数，回复封锁时无法回复。",
	},
	{
		"id": "blacksludge", "name": "黑色污泥", "english": "Black Sludge", "category": "utility",
		"effect": "blacksludge", "params": {"heal_fraction": 0.0625, "damage_fraction": 0.125, "interval": PHASE3_INTERVAL}, "consumable": false,
		"description": "每有效在场 10 秒，毒属性回复最大 HP 的 1/16，其他属性损失 1/8；按当时实际属性结算。",
	},
	{
		"id": "flameorb", "name": "火焰宝珠", "english": "Flame Orb", "category": "utility",
		"effect": "flame_orb", "params": {"status": "灼伤", "first": PHASE3_ORB_FIRST, "interval": PHASE3_INTERVAL}, "consumable": false,
		"description": "首次在场 180 帧（3 秒）尝试令自身灼伤，失败后每 600 帧（10 秒）重试；不消耗，不覆盖已有主要异常。",
	},
	{
		"id": "toxicorb", "name": "剧毒宝珠", "english": "Toxic Orb", "category": "utility",
		"effect": "toxic_orb", "params": {"status": "剧毒", "first": PHASE3_ORB_FIRST, "interval": PHASE3_INTERVAL}, "consumable": false,
		"description": "首次在场 180 帧（3 秒）尝试令自身剧毒，失败后每 600 帧（10 秒）重试；不重置已有剧毒层数。",
	},
	{
		"id": "stickybarb", "name": "附着针", "english": "Sticky Barb", "category": "utility",
		"effect": "sticky_barb", "params": {"fraction": 0.125, "interval": PHASE3_INTERVAL}, "consumable": false,
		"description": "每有效在场 10 秒损失最大 HP 的 1/8；空手攻击者实际接触时可转出（每次施放最多一次），无效道具仍占位。",
	},
	{
		"id": "lifeorb", "name": "生命宝珠", "english": "Life Orb", "category": "damage",
		"effect": "life_orb", "params": {"multiplier": 1.3, "recoil_fraction": 0.1}, "consumable": false,
		"description": "攻击招式伤害 ×1.3；整次施放首次实际打掉本体或替身 HP 时损失最大 HP 的 1/10（含多段仅一次），魔法防守可免代价。",
	},
	{
		"id": "shellbell", "name": "贝壳之铃", "english": "Shell Bell", "category": "utility",
		"effect": "shell_bell", "params": {"heal_divisor": 8}, "consumable": false,
		"description": "整次施放累计对本体造成的实际伤害，每累计 8 点回复 1 HP（最低 1）；按新增差额支付，满血与回复封锁不追补。",
	},
	{
		"id": "rockyhelmet", "name": "凸凸头盔", "english": "Rocky Helmet", "category": "utility",
		"effect": "rocky_helmet", "params": {"fraction": 1.0 / 6.0}, "consumable": false,
		"description": "每次实际接触命中本体，攻击者损失最大 HP 的 1/6；多段可多次触发，魔法防守可免，部位护具免反伤，拳击手套仅令拳类不接触。",
	},
	{
		"id": "protectivepads", "name": "部位护具", "english": "Protective Pads", "category": "utility",
		"effect": "protective_pads", "params": {"blocks_contact_effects": true}, "consumable": false,
		"description": "保留接触标签但免疫凸凸头盔、粗糙皮肤、静电/孢子等接触追加效果与附着针转移；不拦自身招式反伤。",
	},
	{
		"id": "punchingglove", "name": "拳击手套", "english": "Punching Glove", "category": "damage",
		"effect": "punching_glove", "params": {"multiplier": 1.1, "punch_only": true, "contactless": true}, "consumable": false,
		"description": "拳类招式威力 ×1.1，且该次攻击不再视为接触（不触发头盔、接触异常与附着针）；其他招式不变。",
	},
	{
		"id": "assaultvest", "name": "突击背心", "english": "Assault Vest", "category": "utility",
		"effect": "assault_vest", "params": {"stat": "special_defense", "multiplier": 1.5, "blocks_category": "status"}, "consumable": false,
		"description": "特防在伤害计算中 ×1.5；不能选择变化招式，全部配招为变化技时可挣扎。不限制道具、特性、移动与闪避。",
	},
	{
		"id": "metronome", "name": "节拍器", "english": "Metronome", "category": "damage",
		"effect": "metronome_item", "params": {"tiers": [1.0, 1.2, 1.4, 1.6, 1.8, 2.0]}, "consumable": false,
		"description": "连续成功使用同一招式时伤害依次 ×1.0、1.2、1.4、1.6、1.8、2.0 封顶；换招、失手或换下断连，移动与等待不断连。",
	},
	{
		"id": "mentalherb", "name": "心灵香草", "english": "Mental Herb", "category": "utility",
		"effect": "mental_herb", "params": {"statuses": ["着迷", "挑衅", "再来一次", "无理取闹", "定身法", "回复封锁"]}, "consumable": true,
		"description": "实际获得着迷、挑衅、再来一次、无理取闹、定身法或回复封锁时消耗，一次清除这六类限制；不解除混乱、畏缩、锁招与冷却。",
	},
	{
		"id": "powerherb", "name": "强力香草", "english": "Power Herb", "category": "utility",
		"effect": "power_herb", "params": {"moves": ["日光束", "日光刃", "神鸟猛击", "潜灵奇袭"]}, "consumable": true,
		"description": "日光束/日光刃无晴时跳过储能（晴天不消耗）、神鸟猛击跳过蓄力、潜灵奇袭跳过潜影（保留攻击、不赠送隐身）；跳过时消耗，仍付一次 PP、体力与冷却。",
	},
	{
		"id": "quickclaw", "name": "先制之爪", "english": "Quick Claw", "category": "utility",
		"effect": "quick_claw", "params": {"chance": 0.2, "reduction": 0.35, "max_frames": 12}, "consumable": false,
		"description": "每次合法普通前摇有 20% 概率缩短前摇 35%（最多 12 帧，至少保留 6 帧）；连发不重掷，触发时有短暂提示。",
	},
	{
		"id": "laggingtail", "name": "后攻之尾", "english": "Lagging Tail", "category": "utility",
		"effect": "lagging_tail", "params": {"increase": 0.25, "max_frames": 12}, "consumable": false,
		"description": "普通非零前摇延长 25%（最多 12 帧）；零前摇与固定动作不变。负面效果，当前无法交换道具。",
	},
	{
		"id": "zoomlens", "name": "对焦镜", "english": "Zoom Lens", "category": "utility",
		"effect": "zoom_lens", "params": {"window": 120, "multiplier": 1.2}, "consumable": false,
		"description": "目标在此前 120 帧（2 秒）内已实际释放招式时，本次释放锁定该目标的命中检定 ×1.2（70%→84%）；同帧不算，必中与闪避不变。",
	},
	{
		"id": "custapberry", "name": "释陀果", "english": "Custap Berry", "category": "berry", "subcategory": "boost",
		"effect": "custap_berry", "params": {"threshold": 0.25, "gluttony_threshold": 0.5, "reduction": 0.5, "max_frames": 18}, "consumable": true,
		"description": "HP ≤1/4（贪吃鬼为 ≤1/2）时消耗，使下一次合法普通前摇缩短 50%（最多 18 帧，至少保留 6 帧）；无收益不消耗。",
	},
	{
		"id": "kingsrock", "name": "王者之证", "english": "King's Rock", "category": "utility",
		"effect": "flinch_chance", "params": {"chance": 0.1, "once_per_target": true}, "consumable": false,
		"description": "伤害招式每次施放对同一目标有 10% 概率使目标畏缩 0.5 秒（保护期 1.5 秒）；已有畏缩或恶臭不叠加。",
	},
	{
		"id": "razorfang", "name": "锐利之牙", "english": "Razor Fang", "category": "utility",
		"effect": "flinch_chance", "params": {"chance": 0.1, "once_per_target": true}, "consumable": false,
		"description": "伤害招式每次施放对同一目标有 10% 概率使目标畏缩 0.5 秒（保护期 1.5 秒）；与王者之证共用判定，不另叠骰。",
	},
	{
		"id": "redcard", "name": "红牌", "english": "Red Card", "category": "utility",
		"effect": "red_card", "params": {"consume": true}, "consumable": true,
		"description": "受到直接伤害且持有者存活时，整招结束消耗并令攻击者随机换上存活后备（沿用龙尾条件）；无合法后备、扎根、吸盘或已倒下不消耗。",
	},
	{
		"id": "ejectbutton", "name": "逃脱按键", "english": "Eject Button", "category": "utility",
		"effect": "eject_button", "params": {"consume": true}, "consumable": true,
		"description": "受到直接伤害且存活时，整招结束消耗并按队伍顺序自动换上下一名存活后备；不打断多段，不能跳过破防与强制休息。",
	},
	{
		"id": "ejectpack", "name": "避难背包", "english": "Eject Pack", "category": "utility",
		"effect": "eject_pack", "params": {"consume": true}, "consumable": true,
		"description": "一批能力变化中有负向实际下降（含自身代价）时，帧末消耗并按顺序自动换人；已到下限、被阻止或仅清零不触发。",
	},
	{
		"id": "shedshell", "name": "美丽空壳", "english": "Shed Shell", "category": "utility",
		"effect": "shed_shell", "params": {"escape": ["束缚", "黑色目光", "困敌特性"]}, "consumable": false,
		"description": "可脱离束缚、黑色目光与适用困敌特性；不解除周期伤害、前 3 秒减速、破防、强制休息或 180 帧主动换人冷却。",
	},
	{
		"id": "bindingband", "name": "紧绑束带", "english": "Binding Band", "category": "damage",
		"effect": "binding_band", "params": {"fraction": 1.0 / 6.0}, "consumable": false,
		"description": "束缚成功时记录，使束缚每 10 秒造成的伤害由最大 HP 的 1/8 提高至 1/6；持续时长与减速不变。",
	},
	{
		"id": "gripclaw", "name": "紧缠钩爪", "english": "Grip Claw", "category": "utility",
		"effect": "grip_claw", "params": {"duration": 4200, "damage_fraction": 0.125, "slow_frames": 180, "contrast_duration": 3000}, "consumable": false,
		"description": "束缚持续时间固定为 70 秒（4200 帧，含第 70 秒先结算），前 3 秒仍减速 30%，每 10 秒损失最大 HP 的 1/8，期间禁止主动换人。",
	},
	{
		"id": "airballoon", "name": "气球", "english": "Air Balloon", "category": "utility",
		"effect": "air_balloon", "params": {"breaks_on_direct_hit": true}, "consumable": true,
		"description": "悬浮免疫地面属性攻击；被直接伤害命中本体或替身时破裂，天气、闪避与免疫不破。",
	},
	{
		"id": "ironball", "name": "黑色铁球", "english": "Iron Ball", "category": "utility",
		"effect": "iron_ball", "params": {"speed_multiplier": 0.5, "grounds": true, "blocks_flight": true}, "consumable": false,
		"description": "有效速度减半并强制落地，禁止持续飞行；保留地面短跳与 Shift，地面属性克制按接地结算。",
	},
	{
		"id": "ringtarget", "name": "标靶", "english": "Ring Target", "category": "utility",
		"effect": "ring_target", "params": {"neutralize_zero": true}, "consumable": false,
		"description": "取消持有者因属性表产生的免疫（免疫项按 1 倍计算，保留另一属性倍率）；不跨过特性、实际高度、Shift 或状态免疫。",
	},
	{
		"id": "mirrorherb", "name": "模仿香草", "english": "Mirror Herb", "category": "utility",
		"effect": "mirror_herb", "params": {"copy_positive": true}, "consumable": true,
		"description": "对手一批能力变化实际增长时消耗，帧末复制其实际增长量（不复制负项与总阶级）；至少一项可升，无递归复制。",
	},
	{
		"id": "covertcloak", "name": "密探斗篷", "english": "Covert Cloak", "category": "utility",
		"effect": "covert_cloak", "params": {"blocks_secondary": true}, "consumable": false,
		"description": "阻挡对手伤害招式的追加效果（降速、麻痹、畏缩等），但保留伤害、削体、破防、受击打断与自身代价；不挡纯变化招式。",
	},
	{
		"id": "abilityshield", "name": "特性护具", "english": "Ability Shield", "category": "utility",
		"effect": "ability_shield", "params": {"protects_ability": true}, "consumable": false,
		"description": "保护持有者特性免受改变、压制与破格无视；不保护能力阶级。",
	},
	{
		"id": "loadeddice", "name": "机变骰子", "english": "Loaded Dice", "category": "utility",
		"effect": "loaded_dice", "params": {"allowed": [4, 5]}, "consumable": false,
		"description": "普通 2～5 段连续招式改为 4 或 5 段等概率，起手后只抽一次；固定三发与逐击命中不变，不保证命中。",
	},
	{
		"id": "utilityumbrella", "name": "万能伞", "english": "Utility Umbrella", "category": "weather",
		"effect": "utility_umbrella", "params": {"blocks_weather": ["sun", "rain"]}, "consumable": false,
		"description": "持伞者受击时忽略晴雨对水火伤害及打雷、暴风命中的影响。自身天气回复、日光招式及相关特性也忽略晴雨。沙暴与雪照常。",
	},
	{
		"id": "leppaberry", "name": "苹野果", "english": "Leppa Berry", "category": "berry", "subcategory": "recovery",
		"effect": "leppa_berry", "params": {"restore": 10, "threshold": 0.0}, "consumable": true,
		"description": "实际释放扣完 PP 后有招式归零时消耗，按槽序优先本次归零槽恢复 10 PP（不超过上限），不刷新冷却；先补再判挣扎。",
	},
	{
		"id": "normalgem", "name": "一般宝石", "english": "Normal Gem", "category": "damage",
		"effect": "normal_gem", "params": {"type": "normal", "multiplier": 1.3}, "consumable": true,
		"description": "一般属性攻击招式首次实际命中时消耗，整次施放威力 ×1.3（多段全部享受）；挥空、闪避、免疫或对波消散不消耗。",
	},
	{
		"id": "micleberry", "name": "奇秘果", "english": "Micle Berry", "category": "berry", "subcategory": "boost",
		"effect": "micle_berry", "params": {"threshold": 0.25, "gluttony_threshold": 0.5, "multiplier": 1.2}, "consumable": true,
		"description": "HP ≤1/4（贪吃鬼 ≤1/2）时消耗并获得一次待用效果；下一次需要概率命中检定的招式整次命中率 ×1.2，失败也用掉，必中或未接触保留，换下清除。",
	},
	{
		"id": "figyberry", "name": "勿花果", "english": "Figy Berry", "category": "berry", "subcategory": "recovery",
		"effect": "flavor_berry", "params": {"threshold": 0.25, "gluttony_threshold": 0.5, "heal_fraction": 1.0 / 3.0, "flavor": "spicy", "lowered_stat": "attack"}, "consumable": true,
		"description": "HP ≤1/4（贪吃鬼 ≤1/2）时消耗回复最大 HP 的 1/3；降低物攻的性格（厌辣）会陷入混乱，先回复再判定混乱免疫。",
	},
	{
		"id": "wikiberry", "name": "异奇果", "english": "Wiki Berry", "category": "berry", "subcategory": "recovery",
		"effect": "flavor_berry", "params": {"threshold": 0.25, "gluttony_threshold": 0.5, "heal_fraction": 1.0 / 3.0, "flavor": "dry", "lowered_stat": "special_attack"}, "consumable": true,
		"description": "HP ≤1/4（贪吃鬼 ≤1/2）时消耗回复最大 HP 的 1/3；降低特攻的性格（厌涩）会陷入混乱，先回复再判定混乱免疫。",
	},
	{
		"id": "magoberry", "name": "芒芒果", "english": "Mago Berry", "category": "berry", "subcategory": "recovery",
		"effect": "flavor_berry", "params": {"threshold": 0.25, "gluttony_threshold": 0.5, "heal_fraction": 1.0 / 3.0, "flavor": "sweet", "lowered_stat": "speed"}, "consumable": true,
		"description": "HP ≤1/4（贪吃鬼 ≤1/2）时消耗回复最大 HP 的 1/3；降低速度的性格（厌甜）会陷入混乱，先回复再判定混乱免疫。",
	},
	{
		"id": "aguavberry", "name": "乐芭果", "english": "Aguav Berry", "category": "berry", "subcategory": "recovery",
		"effect": "flavor_berry", "params": {"threshold": 0.25, "gluttony_threshold": 0.5, "heal_fraction": 1.0 / 3.0, "flavor": "bitter", "lowered_stat": "special_defense"}, "consumable": true,
		"description": "HP ≤1/4（贪吃鬼 ≤1/2）时消耗回复最大 HP 的 1/3；降低特防的性格（厌苦）会陷入混乱，先回复再判定混乱免疫。",
	},
	{
		"id": "iapapaberry", "name": "芭亚果", "english": "Iapapa Berry", "category": "berry", "subcategory": "recovery",
		"effect": "flavor_berry", "params": {"threshold": 0.25, "gluttony_threshold": 0.5, "heal_fraction": 1.0 / 3.0, "flavor": "sour", "lowered_stat": "defense"}, "consumable": true,
		"description": "HP ≤1/4（贪吃鬼 ≤1/2）时消耗回复最大 HP 的 1/3；降低物防的性格（厌酸）会陷入混乱，先回复再判定混乱免疫。",
	},
	{
		"id": "starfberry", "name": "星桃果", "english": "Starf Berry", "category": "berry", "subcategory": "boost",
		"effect": "starf_berry", "params": {"threshold": 0.25, "gluttony_threshold": 0.5, "amount": 2}, "consumable": true,
		"description": "HP ≤1/4（贪吃鬼 ≤1/2）时消耗，从尚未满阶的物攻、物防、特攻、特防、速度中等概率选一项提高 2 阶；五项全满不消耗。",
	},
	{
		"id": "enigmaberry", "name": "谜芝果", "english": "Enigma Berry", "category": "berry", "subcategory": "recovery",
		"effect": "enigma_berry", "params": {"heal_fraction": 0.25, "requires_super_effective": true}, "consumable": true,
		"description": "受到效果绝佳的招式实际伤害且存活后消耗，回复最大 HP 的 1/4；替身承受、被击倒或非效果绝佳不触发。",
	},
	{
		"id": "jabocaberry", "name": "嘉珍果", "english": "Jaboca Berry", "category": "berry", "subcategory": "retaliation",
		"effect": "retaliate_berry", "params": {"category": "physical", "fraction": 0.125}, "consumable": true,
		"description": "首次受到物理招式的本体实际伤害后消耗，令攻击者损失最大 HP 的 1/8（不要求接触，多段仅一次，反伤不递归）。",
	},
	{
		"id": "rowapberry", "name": "雾莲果", "english": "Rowap Berry", "category": "berry", "subcategory": "retaliation",
		"effect": "retaliate_berry", "params": {"category": "special", "fraction": 0.125}, "consumable": true,
		"description": "首次受到特殊招式的本体实际伤害后消耗，令攻击者损失最大 HP 的 1/8（借用物防仍算特殊，多段仅一次，反伤不递归）。",
	},
	{
		"id": "destinyknot", "name": "红线", "english": "Destiny Knot", "category": "utility",
		"effect": "destiny_knot", "params": {"reflect_infatuation": true}, "consumable": false,
		"description": "持有者实际陷入着迷时，将着迷反射给来源一次（原着迷保留）；同性、无性别、特性免疫与任一方离场不生效，双方携带最多反射一次。",
	},
]

const PHASE4_ROWS := [
	{
		"id": "razorclaw", "name": "锐利之爪", "english": "Razor Claw", "category": "utility",
		"effect": "critical_rank", "params": {"rank": 1}, "consumable": false,
		"description": "携带时，击中要害等级提高 1 级；物理与特殊直接伤害均有效，不消耗。",
	},
	{
		"id": "scopelens", "name": "焦点镜", "english": "Scope Lens", "category": "utility",
		"effect": "critical_rank", "params": {"rank": 1}, "consumable": false,
		"description": "携带时，击中要害等级提高 1 级；物理与特殊直接伤害均有效，不改变命中率。",
	},
	{
		"id": "lansatberry", "name": "兰萨果", "english": "Lansat Berry", "category": "berry", "subcategory": "boost",
		"effect": "focus_energy_berry", "params": {"threshold": 0.25, "gluttony_threshold": 0.5, "amount": 2}, "consumable": true,
		"description": "HP ≤1/4（贪吃鬼 ≤1/2）时消耗；本次在场期间击中要害等级提高 2 级，换下清除。",
	},
]

const FIXED_DAMAGE_NAMES := [
	"黑夜魔影", "地球上投", "龙之怒", "愤怒门牙", "蛮干", "搏命", "双倍奉还", "镜面反射",
]

static var _entries: Dictionary = {}
static var _by_alias: Dictionary = {}
static var _warned: Dictionary = {}
static var _loaded := false


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	for row: Array in TYPE_BOOSTERS:
		var id: String = row[0]
		var element: String = row[3]
		var type_name: String = str(Roster.TYPE_NAMES.get(element, element))
		_register({
			"id": id, "name": row[1], "english": row[2], "category": "type",
			"effect": "type_power",
			"params": {"type": element, "multiplier": TYPE_POWER_MULTIPLIER},
			"consumable": false,
			"description": "携带者使出的%s属性招式威力提高 20%%。" % type_name,
		})
	for row: Array in PLATE_ROWS:
		var id: String = row[0]
		var plate_name: String = row[1]
		var element: String = str(Plates.TYPES[plate_name])
		var type_name: String = str(Roster.TYPE_NAMES.get(element, element))
		_register({
			"id": id, "name": plate_name, "english": row[2], "category": "plate",
			"effect": "type_power",
			"params": {"type": element, "multiplier": TYPE_POWER_MULTIPLIER},
			"consumable": false,
			"description": "携带者的%s属性招式威力提高 20%%；阿尔宙斯携带时变为%s属性，制裁光砾也变为该属性。" % [type_name, type_name],
			"type": element,
		})
	for kind: String in Weather.ROCKS:
		var id: String = ROCK_IDS[kind]
		var rock_name: String = Weather.ROCKS[kind]
		var weather_name: String = Weather.LABELS[kind]
		_register({
			"id": id, "name": rock_name, "english": ROCK_ENGLISH[id], "category": "weather",
			"effect": "weather_duration",
			"params": {"weather": kind, "frames": WEATHER_EXTENDED_FRAMES},
			"consumable": false,
			"description": "携带者使用%s招式或入场特性时，天气持续 8 回合（80 秒）。" % weather_name,
		})
	for row: Dictionary in EXTRA_ROWS:
		_register(row)
	for row: Dictionary in PHASE2_ROWS:
		_register(row)
	for row: Dictionary in PHASE3_ROWS:
		_register(row)
	for row: Dictionary in PHASE4_ROWS:
		_register(row)


static func _register(row: Dictionary) -> void:
	var id: String = row.id
	var copy := row.duplicate(true)
	copy["category_label"] = CATEGORY_LABELS[copy.category]
	copy["icon"] = ICON_DIR + id + ".png"
	copy["lifecycle"] = "consumable" if copy.consumable else "persistent"
	match id:
		"stickybarb": copy["lifecycle"] = "transfer"
		"airballoon": copy["lifecycle"] = "break"
		"micleberry": copy["lifecycle"] = "pending"
	_entries[id] = copy
	_by_alias[id] = id
	_by_alias[String(copy.name).to_lower()] = id
	_by_alias[id.to_lower()] = id
	_by_alias[String(copy.english).to_lower()] = id


static func all_ids() -> Array[String]:
	_ensure_loaded()
	var ids: Array[String] = []
	for id: String in _entries:
		ids.append(id)
	return ids


static func normalize_id(id_or_name: Variant) -> String:
	_ensure_loaded()
	if id_or_name == null:
		return ""
	var raw := str(id_or_name).strip_edges()
	if raw.is_empty():
		return ""
	if _entries.has(raw):
		return raw
	var key := raw.to_lower()
	if _by_alias.has(key):
		return _by_alias[key]
	if _by_alias.has(raw):
		return _by_alias[raw]
	if not _warned.has(raw):
		_warned[raw] = true
		push_warning("HeldItems: unknown held item '%s'; using no item." % raw)
	return ""


static func entry(id_or_name: Variant) -> Dictionary:
	var id := normalize_id(id_or_name)
	return _entries[id] if _entries.has(id) else {}


static func canonical_name(id_or_name: Variant) -> String:
	var info := entry(id_or_name)
	return String(info.get("name", ""))


static func icon(id_or_name: Variant) -> Texture2D:
	var info := entry(id_or_name)
	var path: String = String(info.get("icon", ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


static func effective_id(fighter: Variant) -> String:
	if fighter == null or not is_instance_valid(fighter):
		return ""
	var raw: Variant = fighter.get("held_item")
	var id := normalize_id(raw)
	if id.is_empty():
		return ""
	var ability_id := int(fighter.get("ability_id"))
	if not Abilities.item_effects_enabled(ability_id):
		return ""
	return id


static func effective_name(fighter: Variant) -> String:
	return String(entry(effective_id(fighter)).get("name", ""))


static func is_fixed_damage(move: Dictionary) -> bool:
	if move.is_empty():
		return false
	if move.get("fixed_damage", false) or move.get("fixed_power", false) or move.get("set_damage", false):
		return true
	return String(move.get("name", "")) in FIXED_DAMAGE_NAMES


## 在普通基础伤害公式前应用：同属性 / 物理 / 特殊增威。变化、挣扎、固定伤害为中性。
static func power_factor(fighter: Variant, resolved_move: Dictionary) -> float:
	var id := effective_id(fighter)
	if id.is_empty() or resolved_move.is_empty():
		return 1.0
	if String(resolved_move.get("category", "")) == "status":
		return 1.0
	if resolved_move.get("struggle", false) or is_fixed_damage(resolved_move):
		return 1.0
	var info: Dictionary = _entries[id]
	var effect: String = String(info.get("effect", ""))
	var params: Dictionary = info.get("params", {})
	if effect == "type_power":
		if String(resolved_move.get("type", "")) == String(params.get("type", "")):
			return float(params.get("multiplier", 1.0))
	elif effect == "category_power":
		if String(resolved_move.get("category", "")) == String(params.get("category", "")):
			return float(params.get("multiplier", 1.0))
	elif effect == "species_restricted_offense":
		var species_value: Variant = fighter.get("species")
		if not species_value is Dictionary:
			return 1.0
		var species_id := int(species_value.get("id", 0))
		var eligible_ids: Variant = params.get("species_ids", [])
		var allowed_types: Variant = params.get("types", [])
		if eligible_ids is Array and allowed_types is Array \
				and species_id in eligible_ids and String(resolved_move.get("type", "")) in allowed_types:
			return float(params.get("multiplier", 1.0))
	elif effect == "life_orb":
		return float(params.get("multiplier", 1.3))
	elif effect == "punching_glove":
		if is_punch(resolved_move):
			return float(params.get("multiplier", 1.1))
	return 1.0


## 在常规减伤之后、最终取整与致死保护之前应用。仅最终克制倍率 > 1 时生效。
static func damage_factor(fighter: Variant, effectiveness: float) -> float:
	var id := effective_id(fighter)
	if id.is_empty() or effectiveness <= 1.0:
		return 1.0
	var info: Dictionary = _entries[id]
	if String(info.get("effect", "")) != "expert_belt":
		return 1.0
	return float(info.get("params", {}).get("multiplier", 1.0))


## 在原有命中阶级、天气与特性修正之后乘入，再由调用方统一封顶与取整。
static func accuracy_factor(fighter: Variant) -> float:
	var id := effective_id(fighter)
	if id.is_empty():
		return 1.0
	var info: Dictionary = _entries[id]
	if String(info.get("effect", "")) != "accuracy":
		return 1.0
	return float(info.get("params", {}).get("multiplier", 1.0))


## 成功设置反射壁 / 光墙 / 极光幕时记录的总帧数。
static func screen_frames(fighter: Variant) -> int:
	var id := effective_id(fighter)
	if id.is_empty():
		return SCREEN_FRAMES
	var info: Dictionary = _entries[id]
	if String(info.get("effect", "")) == "screen_duration":
		return int(info.get("params", {}).get("frames", SCREEN_EXTENDED_FRAMES))
	return SCREEN_FRAMES


static func weather_frames(fighter: Variant, kind: String) -> int:
	var id := effective_id(fighter)
	if id.is_empty():
		return WEATHER_FRAMES
	var info: Dictionary = _entries[id]
	if String(info.get("effect", "")) == "weather_duration" and String(info.get("params", {}).get("weather", "")) == kind:
		return int(info.get("params", {}).get("frames", WEATHER_EXTENDED_FRAMES))
	return WEATHER_FRAMES


static func effective_info(fighter: Variant) -> Dictionary:
	var id := effective_id(fighter)
	return _entries.get(id, {}) if not id.is_empty() else {}


static func effect(fighter: Variant) -> String:
	return String(effective_info(fighter).get("effect", ""))


static func params(fighter: Variant) -> Dictionary:
	return effective_info(fighter).get("params", {})


static func has_effect(fighter: Variant, wanted: String) -> bool:
	return effect(fighter) == wanted


static func is_punch(move: Dictionary) -> bool:
	return bool(move.get("punch", String(move.get("name", "")) in Traits.PUNCH))


static func attack_is_contact(source: Variant, move: Dictionary) -> bool:
	if source != null and effect(source) == "punching_glove" and is_punch(move):
		return false
	return Traits.contact(int(source.get("ability_id")) if source != null else 0, move)


static func contact_effects_blocked(source: Variant) -> bool:
	return source != null and effect(source) == "protective_pads"


static func ability_protected(fighter: Variant) -> bool:
	return effect(fighter) == "ability_shield"


static func speed_multiplier(fighter: Variant) -> float:
	if fighter == null:
		return 1.0
	var info := effective_info(fighter)
	var current := String(info.get("effect", ""))
	var values: Dictionary = info.get("params", {})
	if current == "choice_scarf":
		return float(values.get("multiplier", 1.5))
	if current == "iron_ball":
		return float(values.get("speed_multiplier", 0.5))
	return 1.0


static func grounds_holder(fighter: Variant) -> bool:
	if fighter == null:
		return false
	return effect(fighter) == "iron_ball"


static func levitates_holder(fighter: Variant) -> bool:
	return effect(fighter) == "air_balloon"


static func blocks_utility_weather(fighter: Variant, kind: String) -> bool:
	if effect(fighter) != "utility_umbrella":
		return false
	var blocked: Variant = params(fighter).get("blocks_weather", ["sun", "rain"])
	return kind in blocked


static func is_consumable(id_or_name: Variant) -> bool:
	return bool(entry(id_or_name).get("consumable", false))


## 常驻装备提供的额外要害等级；笨拙、空手或无效道具返回 0。
static func critical_rank_bonus(fighter: Variant) -> int:
	if fighter == null:
		return 0
	var info := effective_info(fighter)
	if String(info.get("effect", "")) != "critical_rank":
		return 0
	return maxi(0, int(info.get("params", {}).get("rank", 0)))


## Consumes the current holder's one-shot item, if it is active and matches the
## optional effect key. Returns a copy of the consumed entry; never mutates the
## shared registry. This deliberately avoids a Fighter preload/circular import.
static func consume(fighter: Variant, expected_effect: String = "") -> Dictionary:
	var id := effective_id(fighter)
	if id.is_empty():
		return {}
	var info: Dictionary = _entries[id]
	if not bool(info.get("consumable", false)):
		return {}
	if not expected_effect.is_empty() and String(info.get("effect", "")) != expected_effect:
		return {}
	fighter.set("held_item", "")
	return info.duplicate(true)

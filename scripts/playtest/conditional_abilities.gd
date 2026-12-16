extends RefCounted
## Conditional passives. The battle owns event ordering and each fighter owns its timers.
const PERIOD := 600
const ANALYTIC_WINDOW := 120
const BAD_DREAMS_PERIOD := 120
const BAD_DREAMS_FRACTION := 0.05
const STATS := ["attack", "defense", "special_attack", "special_defense", "speed"]
const BERRY := "文柚果"
const DETAILS := {
	3: "每连续在场 10 秒，速度提高 1 级。",
	57: "队内另有存活的正电或负电队友时，特攻 ×1.5。",
	62: "带有主要异常标记时，物攻 ×1.5。",
	63: "带有主要异常标记时，物防 ×1.5。",
	77: "带有混乱标记时，对手常规命中率 ×0.5。",
	79: "同性目标威力 ×1.25，异性 ×0.75。任一方无性别则不变。",
	80: "受到攻击并触发畏缩判定时，速度提高 1 级。",
	83: "受到攻击并触发要害判定时，物攻升至 +6。",
	84: "在场期间失去携带物，速度翻倍，换下后解除。",
	88: "出场时对方物防低于特防则物攻 +1，否则特攻 +1。",
	94: "晴天特攻 ×1.5，每个晴天结算点损失最大 HP 的 1/8。",
	95: "带有主要异常标记时，速度 ×1.5。",
	128: "对手实际降低自身能力时，物攻提高 2 级。",
	133: "受到物理攻击伤害时，物防降低 1 级、速度提高 2 级。",
	141: "每连续在场 10 秒，五维中随机一项 +2，另一项 −1。",
	148: "对手先出招后 2 秒内首次出招，威力 ×1.3。同帧不触发。",
	153: "以招式直接击倒对手时，物攻提高 1 级。",
	154: "受到恶属性攻击伤害时，物攻提高 1 级。",
	155: "受到虫、幽灵、恶属性攻击伤害或威吓时，速度提高 1 级。",
	159: "沙暴中岩石、地面、钢属性招式威力 ×1.3，并免沙暴伤害。",
	172: "对手实际降低自身能力时，特攻提高 2 级。",
	210: "以招式击倒对手后，物攻、特攻、速度各 +1，每场一次。保留原有形态流程。",
}

# PokeAPI pokemon_species.gender_rate, in eighths. Unlisted species use 4/8.
const GENDER_GROUPS := {
	-1: [81, 82, 100, 101, 120, 121, 132, 137, 144, 145, 146, 150, 151, 201, 233, 243, 244, 245, 249, 250, 251, 462, 474],
	0: [32, 33, 34, 106, 107, 128, 236, 237],
	1: [1, 2, 3, 4, 5, 6, 7, 8, 9, 133, 134, 135, 136, 138, 139, 140, 141, 142, 143, 152, 153, 154, 155, 156, 157, 158, 159, 160, 175, 176, 196, 197, 252, 253, 254, 255, 256, 257, 258, 259, 260, 387, 388, 389, 390, 391, 392, 393, 394, 395, 447, 448, 470, 471, 495, 496, 497, 498, 499, 500, 501, 502, 503, 650, 651, 652, 653, 654, 655, 656, 657, 658, 700, 722, 723, 724, 725, 726, 727, 728, 729, 730, 810, 811, 812, 813, 814, 815, 816, 817, 818],
	2: [58, 59, 63, 64, 65, 66, 67, 68, 125, 126, 239, 240, 466, 467],
	6: [35, 36, 37, 38, 39, 40, 173, 174, 209, 210, 222],
	8: [29, 30, 31, 113, 115, 124, 238, 241, 242],
}

# PokeAPI move_meta subset for equipped moves. Values are percentages.
const STATUS_NAMES := {1: "麻痹", 2: "睡眠", 3: "冰冻", 4: "灼伤", 5: "中毒", 6: "混乱"}
const STATUS := {
	7: [4, 10], # 火焰拳
	8: [3, 10], # 冰冻拳
	9: [1, 10], # 雷电拳
	34: [1, 30], # 泰山压顶
	40: [5, 30], # 毒针
	52: [4, 10], # 火花
	53: [4, 10], # 喷射火焰
	58: [3, 10], # 冰冻光束
	59: [3, 10], # 暴风雪
	60: [6, 10], # 幻象光线
	84: [1, 10], # 电击
	85: [1, 10], # 十万伏特
	87: [1, 30], # 打雷
	93: [6, 10], # 念力
	122: [1, 30], # 舌舔
	124: [5, 30], # 污泥攻击
	126: [4, 10], # 大字爆炎
	172: [4, 10], # 火焰轮
	188: [5, 30], # 污泥炸弹
	209: [1, 30], # 电光
	257: [4, 10], # 热风
	299: [4, 10], # 火焰踢
	342: [5, 10], # 毒尾
	352: [6, 20], # 水之波动
	394: [4, 10], # 闪焰冲锋
	395: [1, 30], # 发劲
	398: [5, 30], # 毒击
	422: [1, 10], # 雷电牙
	424: [4, 10], # 火焰牙
	440: [5, 10], # 十字毒刃
	482: [5, 10], # 污泥波
	542: [6, 30], # 暴风
}
const FLINCH := {23: 30, 29: 30, 44: 30, 127: 20, 157: 30, 239: 20, 399: 20, 403: 30, 407: 20, 422: 10, 424: 10, 442: 30}
const HIGH_CRIT := [75, 163, 238, 299, 314, 342, 348, 400, 421, 427, 440, 529]


static func roll_gender(dex: int, rng: RandomNumberGenerator) -> String:
	var rate := 4
	for key: int in GENDER_GROUPS:
		if dex in GENDER_GROUPS[key]:
			rate = key
			break
	if rate < 0:
		return ""
	return "♀" if rng.randi_range(1, 8) <= rate else "♂"


static func power(id: int, move_type: String, weather: String, gender: String, other: String, late: bool) -> float:
	if id == 159 and weather == "sand" and move_type in ["ground", "rock", "steel"]:
		return 1.3
	if id == 79 and gender != "" and other != "":
		return 1.25 if gender == other else 0.75
	if id == 148 and late:
		return 1.3
	return 1.0


static func moody(stages: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var up: Array = STATS.filter(func(stat): return stages[stat] < 6)
	var down: Array = STATS.filter(func(stat): return stages[stat] > -6)
	var result := {}
	if not up.is_empty():
		var stat: String = up[rng.randi_range(0, up.size() - 1)]
		result[stat] = 2
		down.erase(stat)
	if not down.is_empty():
		result[down[rng.randi_range(0, down.size() - 1)]] = -1
	return result


static func reactive_stages(id: int, move: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var number := int(move.get("official_move_id", 0))
	match id:
		133:
			if move.category == "physical":
				return {"defense": -1, "speed": 2}
		154:
			if move.type == "dark":
				return {"attack": 1}
		155:
			if move.type in ["dark", "bug", "ghost"]:
				return {"speed": 1}
		83:
			var rank := int(move.get("official_secondary", {}).get("crit_rate", 1 if number in HIGH_CRIT else 0))
			if rng.randi_range(1, [24, 8, 2, 1][clampi(rank, 0, 3)]) == 1:
				return {"attack": 12}
	return {}

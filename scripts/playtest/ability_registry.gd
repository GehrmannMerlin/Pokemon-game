extends RefCounted

const AbilityIds = preload("res://assets/pokemon/data/ability_ids.gd")
const AbilityTexts = preload("res://assets/pokemon/data/ability_texts.gd")
const Conditions = preload("res://scripts/playtest/conditional_abilities.gd")
const Rules = preload("res://scripts/playtest/advanced_abilities.gd")
const NO_ABILITY := 0
const LOW_HP_DIVISOR := 3
const LOW_HP_ATTACK_MULTIPLIER := 1.5
const ENTRY_WEATHER := {2: "rain", 45: "sand", 70: "sun", 117: "snow"}
const WEATHER_SPEED := {33: "rain", 34: "sun", 146: "sand", 202: "snow"}
# Data rows share a trigger and modifier, and specify only the matching move type.
const LOW_HP_BOOSTS := {
	65: {"type": "grass", "label": "草"},
	66: {"type": "fire", "label": "火"},
	67: {"type": "water", "label": "水"},
	68: {"type": "bug", "label": "虫"},
}
const DETAIL_OVERRIDES := {
	179:"青草场地下防御提高50%。",
	207:"电气场地下速度翻倍。",
	226:"出场时展开电气场地。",
	227:"出场时展开精神场地。",
	228:"出场时展开薄雾场地。",
	229:"出场时展开青草场地。",
	250:"自身属性随当前场地变化，场地结束后恢复。",
	269:"受到攻击伤害时展开青草场地。",
	282:"电气场地或驱劲能量强化最高能力。速度提高50%，其他能力提高30%。",
	289:"出场时展开电气场地，电气场地中特攻提高约三分之一。",
	306:"进入星晶形态时清除天气与场地。",
	1: "原本没有畏缩效果的伤害招式有 10% 概率造成畏缩，每次施法判定一次。",
	4: "受到招式攻击时，不会被击中要害。",
	54: "主动招式实际释放后，10 秒（1 回合）内无法再发起新招式；移动、跳跃、飞行、闪避和换人仍然可用。",
	75: "受到招式攻击时，不会被击中要害。",
	97: "击中要害时伤害总倍率为 2.25 倍。",
	105: "自身的招式击中要害等级提高 1 级。",
	112: "每次登场后的前 50 秒（5 回合）物攻和速度减半，特攻不受影响。",
	5: "满 HP 受到致命招式伤害时保留 1 HP。",
	7: "免疫麻痹状态。",
	9: "受到接触招式命中时，有 30% 概率使对手麻痹。",
	10: "免疫电属性招式，回复最大 HP 的 1/4。",
	11: "免疫水属性招式，回复最大 HP 的 1/4。",
	15: "免疫睡眠状态。",
	16: "受到伤害招式命中后，属性变为该招式的单一属性；同一轮多段攻击全部结算后只触发一次。",
	17: "免疫中毒和剧毒状态。",
	18: "免疫火属性招式，吸收后自身火属性招式威力 ×1.5，换下解除。",
	24: "受到接触招式命中时，攻击者损失最大 HP 的 1/8；魔法防守可以免疫。",
	25: "只有效果绝佳的伤害招式才能造成伤害；变化招式、间接伤害和挣扎不受此限制。",
	26: "免疫普通地面属性攻击，能击中飘浮目标的特殊招式除外。",
	27: "受到接触招式命中时，有 30% 概率使对手陷入睡眠、麻痹或中毒。",
	28: "将对手施加的灼伤、麻痹、中毒或剧毒同步给对手，不重复反弹。",
	30: "换下时解除主要异常状态。",
	31: "免疫电属性招式，特攻提高 1 级。",
	32: "伤害招式的附加异常、畏缩和能力变化概率翻倍，最高 100%。",
	38: "受到接触招式命中时，有 30% 概率使对手中毒。",
	40: "免疫冰冻状态。",
	41: "免疫灼伤状态。",
	44: "雨天每 10 秒回复最大 HP 的 1/16。",
	47: "受到火、冰属性攻击时，对方本次有效进攻值减半。",
	48: "睡眠持续时间减半。",
	49: "受到接触招式命中时，有 30% 概率使对手灼伤。",
	56: "受到异性对手的接触招式命中时，有 30% 概率使其着迷。",
	61: "每连续在场 10 秒，有 1/3 概率解除主要异常状态。",
	72: "免疫睡眠状态。",
	73: "不会受到对手造成的能力阶级下降。",
	74: "有效物攻 ×2。",
	76: "在场时抑制天气效果，天气计时继续。",
	85: "火属性招式的有效进攻值减半；灼伤每跳伤害减半。",
	86: "能力阶级变化量 ×2，最高仍为 ±6。",
	90: "中毒或剧毒时不再扣血，改为每 10 秒回复最大 HP 的 1/8；剧毒计数仍增长。",
	96: "除挣扎外所有招式变为一般属性，伤害招式威力 ×1.2。",
	103: "自身携带物效果失效：文柚果不触发，天气岩石不延长天气。",
	123: "睡眠中的对手每 2 秒损失最大 HP 的 5%（试调）；魔法防守可以免疫。",
	127: "对手在场时不能食用树果。",
	137: "中毒或剧毒时，有效物攻 ×1.5。",
	138: "灼伤时，有效特攻 ×1.5。",
	69: "免疫招式反作用伤害，挣扎除外。",
	93: "雨天每 10 秒解除主要异常状态。",
	98: "免疫天气、异常等间接伤害和普通反伤，仍承受挣扎反伤、混乱自伤和主动 HP 代价。",
	111: "受到效果拔群的攻击时，伤害 ×0.75。",
	114: "免疫水属性招式，特攻提高 1 级。",
	115: "免疫雪天扣血，雪天每 10 秒回复最大 HP 的 1/16。",
	116: "受到效果拔群的攻击时，伤害 ×0.75。",
	130: "受到伤害招式命中时有 30% 概率封锁该招式 15 秒。",
	136: "满 HP 时受到的招式伤害减半。",
	143: "接触招式命中时，有 30% 概率使对方中毒。",
	144: "换下场时回复最大 HP 的 1/3。",
	157: "免疫草属性招式，物攻提高 1 级。",
	58: "队内另有存活的正电或负电同伴时，特攻 ×1.5。",
	23: "在场期间阻止对手主动换人；幽灵属性和同样拥有踩影的对手可以正常换下。",
	42: "在场期间阻止含有钢属性的对手主动换人；钢／幽灵属性对手不受影响，飞行、跳跃和飘浮不能解除。",
	71: "在场期间阻止接地的对手主动换人；幽灵属性、飞行属性、有效飘浮、实际离地（跳跃或飞行）、气球及羽栖按实时状态判定。",
	107: "入场时若对手带有克制自己的伤害招式或一击必杀招式，提示危险；不揭示具体招式名称。",
	108: "入场时揭示对手评价威力最高的一招；同威力随机选择，变化招式按 1 威力评价。",
	119: "入场时揭示对手当前实际携带的道具名称；已消耗或未携带时不触发。",
	53: "每个回合结束（10 秒）时若自身空手，取得对手本回合最近一次真实消耗的携带物；来源已离场、倒下或已被领取时不能捡拾。",
	60: "持有者存活且特性有效时，防止自己的携带物被对手夺取；自身正常消耗与附着针自主转移不受影响，被本次招式击倒或特性被压制时不再保护。",
	124: "受到实际接触的伤害招式命中后，若自身存活且空手，夺取攻击方的合法携带物；继承接触与部位护具规则，每次施法只结算一次。",
	139: "每个回合结束（10 秒）时若自身空手，有 50% 概率恢复自己最近消耗的树果；有效晴天时必定恢复，失败保留资格到下一回合。",
	170: "使用伤害招式对目标本体造成实际伤害后，若自身存活且空手，夺取目标合法携带物；无需接触，每次施法对同一目标只结算一次。",
}

static var _ids_by_label := _index_labels()


static func _index_labels() -> Dictionary:
	var ids := {}
	for id: int in AbilityIds.NAMES:
		ids[AbilityIds.NAMES[id]] = id
	return ids


static func id_from_label(label: String) -> int:
	return _ids_by_label.get(label, NO_ABILITY)


static func label_for(id: int) -> String:
	return AbilityIds.NAMES.get(id, "")


static func slots_for(species: Dictionary) -> Dictionary:
	var slots := {
		"default": id_from_label(species.get("ability", "")),
		"secondary": id_from_label(species.get("secondary_ability", species.get("alternate_ability", ""))),
		"hidden": id_from_label(species.get("hidden_ability", "")),
	}
	if species.has("bond_ability"):
		slots["bond"] = id_from_label(species.bond_ability)
	return slots


static func modify_attack(id: int, move_type: String, attack: float, hp: int, max_hp: int) -> float:
	var effect: Dictionary = LOW_HP_BOOSTS.get(id, {})
	if effect.get("type", "") == move_type and hp * LOW_HP_DIVISOR <= max_hp:
		return floorf(attack * LOW_HP_ATTACK_MULTIPLIER)
	return attack


static func modify_speed(id: int, speed: int, weather: String) -> int:
	return speed * 2 if not weather.is_empty() and WEATHER_SPEED.get(id) == weather else speed


static func accuracy_multiplier(source: int, target: int, weather: String) -> float:
	var multiplier := 1.3 if source == 14 else 1.0
	if (target == 8 and weather == "sand") or (target == 81 and weather == "snow"):
		multiplier *= 0.8
	return multiplier


static func pp_cost(target: int, targets_foe: bool) -> int:
	return 2 if targets_foe and target == 46 else 1


static func suppresses_weather(id: int) -> bool:
	return id in [13, 76]


static func ignores_sand_damage(id: int) -> bool:
	return id in [8, 98, 142, 146, 159]


static func ignores_snow_damage(id: int) -> bool:
	# Snow Cloak, Magic Guard, Ice Body, Overcoat.
	return id in [81, 98, 115, 142]


static func detail_for(id: int) -> String:
	if Rules.DETAILS.has(id): return Rules.DETAILS[id]
	if Conditions.DETAILS.has(id):
		return Conditions.DETAILS[id]
	if LOW_HP_BOOSTS.has(id):
		return "HP 不高于上限的 1/%d 时触发。\n%s属性招式按 %.1f 倍有效进攻值结算。" % [
			LOW_HP_DIVISOR, LOW_HP_BOOSTS[id].label, LOW_HP_ATTACK_MULTIPLIER]
	if ENTRY_WEATHER.has(id):
		return "入场时设置对应天气。天气持续时间遵循战斗框架。"
	if WEATHER_SPEED.has(id):
		return "处于对应天气时，有效速度翻倍。"
	match id:
		13:
			return "在场时抑制天气效果，天气计时继续。"
		14:
			return "需要掷命中的招式，命中率乘 1.3。"
		46:
			return "对手释放针对自己的招式时，多消耗 1 PP。"
		8:
			return "沙暴时，对手掷命中的招式命中率乘 0.8，且自身免受沙暴扣血。"
		81:
			return "下雪时，对手掷命中的招式命中率乘 0.8，且自身免受雪天扣血。"
		142:
			return "免疫沙暴、雪天扣血及粉末类异常和孢子特性。"
	var label := label_for(id)
	return DETAIL_OVERRIDES.get(id, AbilityTexts.TEXTS.get(label, "试玩暂未接入该特性。" if not label.is_empty() else ""))

const IMMUNE_TYPES := {10:"electric",11:"water",18:"fire",26:"ground",31:"electric",114:"water",157:"grass"}


static func immune_to(id: int, move: Dictionary) -> bool:
	if id == 43 and Rules.sound(move): return true
	if id == 171 and move.get("bullet",move.get("name","") in Rules.BULLET): return true
	if id in [87,78] and move.type == ("water" if id == 87 else "electric"): return true
	if not IMMUNE_TYPES.has(id) or move.type != IMMUNE_TYPES[id] or move.get("struggle",false):
		return false
	if id == 26:
		return move.category != "status" and not move.get("bypasses_levitate",false) and move.name != "千箭齐发"
	return true


static func secondary_chance(id: int, move: Dictionary, chance: int) -> int:
	return mini(100,chance * 2) if id == 32 and move.category != "status" else chance


static func damage_factor(id: int, full: bool, effectiveness: float) -> float:
	if id == 136 and full: return 0.5
	if id in [111,116] and effectiveness > 1.0: return 0.75
	return 1.0


static func item_effects_enabled(id: int) -> bool:
	return id != 103

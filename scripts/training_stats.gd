extends RefCounted

enum Stat { HP, ATTACK, DEFENSE, SPECIAL_ATTACK, SPECIAL_DEFENSE, SPEED }

const STAT_NAMES := ["HP", "物攻", "物防", "特攻", "特防", "速度"]
const DEFAULT_NATURE := &"hardy"
const NATURE_BOOST := 110
const NATURE_PENALTY := 90
const NEUTRAL := 100

# Main-series order. Each entry lists the name, the raised stat and the lowered stat.
const NATURES := {
	&"hardy": ["勤奋", Stat.ATTACK, Stat.ATTACK],
	&"lonely": ["怕寂寞", Stat.ATTACK, Stat.DEFENSE],
	&"brave": ["勇敢", Stat.ATTACK, Stat.SPEED],
	&"adamant": ["固执", Stat.ATTACK, Stat.SPECIAL_ATTACK],
	&"naughty": ["顽皮", Stat.ATTACK, Stat.SPECIAL_DEFENSE],
	&"bold": ["大胆", Stat.DEFENSE, Stat.ATTACK],
	&"docile": ["坦率", Stat.DEFENSE, Stat.DEFENSE],
	&"relaxed": ["悠闲", Stat.DEFENSE, Stat.SPEED],
	&"impish": ["淘气", Stat.DEFENSE, Stat.SPECIAL_ATTACK],
	&"lax": ["乐天", Stat.DEFENSE, Stat.SPECIAL_DEFENSE],
	&"timid": ["胆小", Stat.SPEED, Stat.ATTACK],
	&"hasty": ["急躁", Stat.SPEED, Stat.DEFENSE],
	&"serious": ["认真", Stat.SPEED, Stat.SPEED],
	&"jolly": ["爽朗", Stat.SPEED, Stat.SPECIAL_ATTACK],
	&"naive": ["天真", Stat.SPEED, Stat.SPECIAL_DEFENSE],
	&"modest": ["内敛", Stat.SPECIAL_ATTACK, Stat.ATTACK],
	&"mild": ["慢吞吞", Stat.SPECIAL_ATTACK, Stat.DEFENSE],
	&"quiet": ["冷静", Stat.SPECIAL_ATTACK, Stat.SPEED],
	&"bashful": ["害羞", Stat.SPECIAL_ATTACK, Stat.SPECIAL_ATTACK],
	&"rash": ["马虎", Stat.SPECIAL_ATTACK, Stat.SPECIAL_DEFENSE],
	&"calm": ["温和", Stat.SPECIAL_DEFENSE, Stat.ATTACK],
	&"gentle": ["温顺", Stat.SPECIAL_DEFENSE, Stat.DEFENSE],
	&"sassy": ["自大", Stat.SPECIAL_DEFENSE, Stat.SPEED],
	&"careful": ["慎重", Stat.SPECIAL_DEFENSE, Stat.SPECIAL_ATTACK],
	&"quirky": ["浮躁", Stat.SPECIAL_DEFENSE, Stat.SPECIAL_DEFENSE],
}


static func nature_name(id: StringName) -> String:
	return NATURES.get(id, NATURES[DEFAULT_NATURE])[0]


static func nature_summary(id: StringName) -> String:
	var nature: Array = NATURES.get(id, NATURES[DEFAULT_NATURE])
	if nature[1] == nature[2]:
		return "无变化"
	return "%s +%d%%   %s −%d%%" % [
		STAT_NAMES[nature[1]], NATURE_BOOST - NEUTRAL,
		STAT_NAMES[nature[2]], NEUTRAL - NATURE_PENALTY,
	]


static func nature_percent(id: StringName, stat: int) -> int:
	var nature: Array = NATURES.get(id, NATURES[DEFAULT_NATURE])
	if nature[1] == nature[2]:
		return NEUTRAL
	if stat == nature[1]:
		return NATURE_BOOST
	if stat == nature[2]:
		return NATURE_PENALTY
	return NEUTRAL


# The caller supplies validated IVs and EVs, in the same order as the base stats.
static func calculate(base_stats: Array, level: int, ivs: Array, evs: Array,
		nature: StringName = DEFAULT_NATURE) -> Array[int]:
	var panel: Array[int] = []
	var battle_level := clampi(level, 1, 100)
	for index in base_stats.size():
		var effort := floori(int(evs[index]) / 4.0)
		var value := floori((2 * int(base_stats[index]) + int(ivs[index]) + effort) * battle_level / 100.0)
		if index == Stat.HP:
			panel.append(1 if base_stats[index] == 1 else value + battle_level + 10)
		else:
			panel.append(floori((value + 5) * nature_percent(nature, index) / 100.0))
	return panel

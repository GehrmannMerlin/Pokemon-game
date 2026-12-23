extends RefCounted

const FRAMES_PER_SECOND := 60
const PULSE_INTERVAL := 10 * FRAMES_PER_SECOND
const DURATION := 5 * PULSE_INTERVAL
const EXTENDED_DURATION := 8 * PULSE_INTERVAL
const ROCKS := {"sun": "炽热岩石", "rain": "潮湿岩石", "sand": "沙沙岩石", "snow": "冰冷岩石"}
const Abilities = preload("res://scripts/playtest/ability_registry.gd")
const LABELS := {"sun": "晴天", "rain": "雨天", "sand": "沙暴", "snow": "下雪"}
const RAIN_BYPASS := ["打雷", "暴风", "枯叶风暴", "鸣雷风暴", "热沙风暴"]
const SUN_REDUCED_ACCURACY := ["打雷", "暴风"]

var kind := ""
var start_frame := 0
var expires := -1
var next_pulse := -1


func active(frame: int) -> bool:
	return not kind.is_empty() and frame < expires


func start(weather: String, frame: int, held_item: String = "") -> bool:
	if not LABELS.has(weather):
		return false
	var duration := EXTENDED_DURATION if ROCKS[weather] == held_item else DURATION
	return start_for(weather, frame, duration)


## Starts weather with an explicit frame duration derived by the caller (held item rules).
func start_for(weather: String, frame: int, duration: int) -> bool:
	if not LABELS.has(weather) or (active(frame) and kind == weather):
		return false
	kind = weather
	start_frame = frame
	expires = frame + maxi(1, duration)
	next_pulse = frame + PULSE_INTERVAL if kind in ["sand", "snow"] else -1
	return true


## Return the outgoing weather for the final tick even when expiry clears kind.
func step(frame: int) -> String:
	var pulse := ""
	if next_pulse >= 0 and frame >= next_pulse and frame <= expires:
		pulse = kind
		next_pulse += PULSE_INTERVAL
	if not active(frame):
		clear()
	return pulse


static func pulse_damage(weather: String, types: Array, ability_id: int, max_hp: int) -> int:
	if weather == "sand":
		if "rock" in types or "ground" in types or "steel" in types or Abilities.ignores_sand_damage(ability_id):
			return 0
	elif weather == "snow":
		if "ice" in types or Abilities.ignores_snow_damage(ability_id):
			return 0
	else:
		return 0
	return maxi(1, floori(max_hp / 16.0))


func clear() -> void:
	kind = ""
	expires = -1
	next_pulse = -1


func damage_multiplier(move_type: String) -> float:
	if kind == "sun":
		if move_type == "fire":
			return 1.5
		if move_type == "water":
			return 0.5
	elif kind == "rain":
		if move_type == "water":
			return 1.5
		if move_type == "fire":
			return 0.5
	return 1.0


func defense_multiplier(types: Array, physical_defense: bool) -> float:
	var icy_defense := kind == "snow" and physical_defense and "ice" in types
	var rocky_defense := kind == "sand" and not physical_defense and "rock" in types
	return 1.5 if icy_defense or rocky_defense else 1.0


func accuracy(base: float, move_name: String) -> float:
	if (kind == "rain" and move_name in RAIN_BYPASS) or (kind == "snow" and move_name == "暴风雪"):
		return -1.0
	if kind == "sun" and move_name in SUN_REDUCED_ACCURACY:
		return 50.0
	return base

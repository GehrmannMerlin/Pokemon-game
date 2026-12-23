extends RefCounted
## Shared rules for entry scouting: Anticipation (#107), Forewarn (#108) and
## Frisk (#119). Pure scoring / detection helpers; the battle owns event queues
## and presentation. The type chart is supplied by the caller so the project's
## single battle TYPES table stays the only source of matchups.

const HeldItems = preload("res://scripts/playtest/held_items.gd")

const ANTICIPATION := 107
const FOREWARN := 108
const FRISK := 119
const ABILITY_IDS := [ANTICIPATION, FOREWARN, FRISK]
const NOTICE_FRAMES := 120

const KIND_ANTICIPATION := "anticipation"
const KIND_FOREWARN := "forewarn"
const KIND_FRISK := "frisk"

const LABELS := {
	ANTICIPATION: "危险预知",
	FOREWARN: "预知梦",
	FRISK: "察觉",
}

const OHKO_IDS := [12, 32, 58, 90]
const OHKO_NAMES := ["断头钳", "角钻", "绝对零度", "地裂"]
const OHKO_SCORE := 150
const SPECIAL_SCORE := 120
const SPECIAL_SCORE_IDS := {68: 120, 243: 120, 368: 120}
const SPECIAL_SCORE_NAMES := ["双倍奉还", "镜面反射", "金属爆炸"]
const NO_POWER_DAMAGE_SCORE := 80
const STATUS_SCORE := 1
const STRUGGLE_NAMES := ["挣扎"]


static func is_scout_ability(id: int) -> bool:
	return id in ABILITY_IDS


static func label_for(id: int) -> String:
	return String(LABELS.get(id, ""))


static func is_ohko(move: Dictionary) -> bool:
	if move.is_empty():
		return false
	if bool(move.get("one_hit_ko", false)) or bool(move.get("ohko", false)) \
			or bool(move.get("one_hit_ko_move", false)):
		return true
	if int(move.get("official_move_id", -1)) in OHKO_IDS:
		return true
	return String(move.get("name", "")) in OHKO_NAMES


static func is_struggle(move: Dictionary) -> bool:
	if move.is_empty():
		return false
	return bool(move.get("struggle", false)) or String(move.get("name", "")) in STRUGGLE_NAMES


## All learned, configured slots: zero PP, sealed, cooling or otherwise
## temporarily unavailable moves remain visible. Empty slots and temporary
## Struggle are excluded.
static func valid_moves(moves: Array) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for value in moves:
		if not (value is Dictionary):
			continue
		var move: Dictionary = value
		if move.is_empty() or is_struggle(move):
			continue
		result.append(move)
	return result


static func type_multiplier(move_type: String, defender_types: Array, chart: Dictionary) -> float:
	var row: Variant = chart.get(move_type, chart.get("normal", null))
	if not (row is Array) or row.size() < 2 or not (row[1] is Dictionary):
		return 1.0
	var factors: Dictionary = row[1]
	var multiplier := 1.0
	for element in defender_types:
		multiplier *= float(factors.get(String(element), 1.0))
	return multiplier


## One-hit KO moves always count as a threat. Other damaging moves threaten
## only when the product of both defender types is above 1.0.
static func move_threatens(move: Dictionary, defender_types: Array, chart: Dictionary) -> bool:
	if move.is_empty() or is_struggle(move):
		return false
	if is_ohko(move):
		return true
	if String(move.get("category", "")) == "status":
		return false
	var move_type := String(move.get("type", "normal"))
	return type_multiplier(move_type, defender_types, chart) > 1.0


static func anticipates(moves: Array, defender_types: Array, chart: Dictionary) -> bool:
	for move in valid_moves(moves):
		if move_threatens(move, defender_types, chart):
			return true
	return false


## Forewarn evaluation power. Only the original displayed power / category is
## used; live dynamic power, multipliers, hit counts, HP and stages are ignored.
static func score_move(move: Dictionary) -> int:
	if move.is_empty():
		return 0
	if is_ohko(move):
		return OHKO_SCORE
	var number := int(move.get("official_move_id", 0))
	if SPECIAL_SCORE_IDS.has(number) or String(move.get("name", "")) in SPECIAL_SCORE_NAMES:
		return SPECIAL_SCORE
	if String(move.get("category", "")) == "status":
		return STATUS_SCORE
	var raw: Variant = move.get("power", 0)
	var power := 0.0
	if raw is int or raw is float:
		power = float(raw)
	elif raw is String and String(raw).strip_edges().is_valid_float():
		power = float(String(raw))
	if power <= 0.0:
		return NO_POWER_DAMAGE_SCORE
	return roundi(power)


## Picks the highest-scoring valid move. Ties draw uniformly from the tied
## slots using the injected scout RNG; a unique maximum draws nothing.
static func forewarn_choice(moves: Array, rng: RandomNumberGenerator) -> Dictionary:
	var best: Array[Dictionary] = []
	var best_score := -1
	for move in valid_moves(moves):
		var value := score_move(move)
		if value > best_score:
			best_score = value
			best = [move]
		elif value == best_score:
			best.append(move)
	if best.is_empty():
		return {}
	if best.size() == 1 or rng == null:
		return best[0]
	return best[rng.randi_range(0, best.size() - 1)]


static func resolve(ability_id: int, defender_types: Array, moves: Array,
		held_item: Variant, chart: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var result := {"ability_id": ability_id, "kind": "", "revealed": false}
	match ability_id:
		ANTICIPATION:
			result["kind"] = KIND_ANTICIPATION
			if anticipates(moves, defender_types, chart):
				result["revealed"] = true
				result["danger"] = true
		FOREWARN:
			result["kind"] = KIND_FOREWARN
			var choice := forewarn_choice(moves, rng)
			if not choice.is_empty():
				result["revealed"] = true
				result["move"] = choice
				result["move_name"] = String(choice.get("name", ""))
				result["score"] = score_move(choice)
		FRISK:
			result["kind"] = KIND_FRISK
			var item_name := HeldItems.canonical_name(held_item)
			if not item_name.is_empty():
				result["revealed"] = true
				result["item_name"] = item_name
				result["item_id"] = HeldItems.normalize_id(held_item)
	return result


static func reveal_text(info: Dictionary) -> String:
	if not bool(info.get("revealed", false)):
		return ""
	match String(info.get("kind", "")):
		KIND_ANTICIPATION:
			return "危险预知  感受到了危险！"
		KIND_FOREWARN:
			return "预知梦  对方掌握了%s" % String(info.get("move_name", ""))
		KIND_FRISK:
			return "察觉  对方携带%s" % String(info.get("item_name", ""))
	return ""


static func public_text(ability_id: int) -> String:
	var label := label_for(ability_id)
	return "对方发动了%s" % label if not label.is_empty() else ""

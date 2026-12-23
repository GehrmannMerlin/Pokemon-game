extends RefCounted
## Unified Gen IX critical-hit rules shared by player, CPU and tests.
## The defender's affirmative Battle Armor / Shell Armor checks already include
## Mold Breaker, Neutralizing Gas suppression and Ability Shield protection.
const Conditions = preload("res://scripts/playtest/conditional_abilities.gd")
const HeldItems = preload("res://scripts/playtest/held_items.gd")

const MAX_RANK := 3
const ARMOR_ABILITIES := [4, 75]
const SUPER_LUCK := 105
const SNIPER := 97
const BASE_NORMAL_MULTIPLIER := 1.5
const SNIPER_MULTIPLIER := 2.25
# 0 -> 1/24, 1 -> 1/8, 2 -> 1/2, 3+ -> guaranteed (no roll consumed).
const RANK_SIDES := [24, 8, 2]


static func move_rank(move: Dictionary) -> int:
	var meta: Variant = move.get("official_secondary", {})
	if meta is Dictionary and meta.has("crit_rate"):
		return maxi(0, int(meta.get("crit_rate", 0)))
	var number := int(move.get("official_move_id", 0))
	return 1 if number in Conditions.HIGH_CRIT else 0


static func total_rank(move: Dictionary, source_ability: int, extra_rank: int = 0) -> int:
	var rank := move_rank(move)
	if source_ability == SUPER_LUCK:
		rank += 1
	rank += extra_rank
	return clampi(rank, 0, MAX_RANK)


static func is_eligible(move: Dictionary) -> bool:
	if String(move.get("category", "")) == "status":
		return false
	if move.get("struggle", false):
		return true
	return not HeldItems.is_fixed_damage(move)


static func ineligible_result(move: Dictionary, source_ability: int, defense_id: int,
		extra_rank: int = 0) -> Dictionary:
	return {
		"eligible": false,
		"critical": false,
		"crit_rank": total_rank(move, source_ability, extra_rank),
		"crit_multiplier": 1.0,
		"crit_blocked": defense_id in ARMOR_ABILITIES,
		"rolled": false,
		"roll": 0,
		"source_ability": source_ability,
		"defense_id": defense_id,
	}


static func resolve(move: Dictionary, source_ability: int, defense_id: int,
		rng: RandomNumberGenerator, extra_rank: int = 0) -> Dictionary:
	if not is_eligible(move):
		return ineligible_result(move, source_ability, defense_id, extra_rank)
	var rank := total_rank(move, source_ability, extra_rank)
	var blocked := defense_id in ARMOR_ABILITIES
	var critical := false
	var rolled := false
	var roll := 0
	if not blocked:
		if move.get("always_crit", false):
			critical = true
		elif rank >= MAX_RANK:
			critical = true
		else:
			var sides: int = RANK_SIDES[rank]
			roll = rng.randi_range(1, sides)
			rolled = true
			critical = roll == 1
	var multiplier := 1.0
	if critical:
		multiplier = SNIPER_MULTIPLIER if source_ability == SNIPER else BASE_NORMAL_MULTIPLIER
	return {
		"eligible": true,
		"critical": critical,
		"crit_rank": rank,
		"crit_multiplier": multiplier,
		"crit_blocked": blocked,
		"rolled": rolled,
		"roll": roll,
		"source_ability": source_ability,
		"defense_id": defense_id,
	}


static func hit_result(hit: Dictionary, move: Dictionary, source_ability: int, defense_id: int,
		rng: RandomNumberGenerator, extra_rank: int = 0) -> Dictionary:
	var result: Dictionary
	if hit.has("critical_result"):
		result = hit.critical_result
	elif hit.has("critical"):
		# Callers may inject a resolved outcome on the hit (tests / deterministic tools).
		var injected_critical := bool(hit.get("critical", false))
		var default_multiplier := 1.0
		if injected_critical:
			default_multiplier = SNIPER_MULTIPLIER if source_ability == SNIPER else BASE_NORMAL_MULTIPLIER
		result = {
			"eligible": true,
			"critical": injected_critical,
			"crit_rank": int(hit.get("crit_rank", total_rank(move, source_ability, extra_rank))),
			"crit_multiplier": float(hit.get("crit_multiplier", default_multiplier)),
			"crit_blocked": bool(hit.get("crit_blocked", false)),
			"rolled": false, "roll": 0,
			"source_ability": source_ability, "defense_id": defense_id,
		}
		hit["critical_result"] = result
	else:
		result = resolve(move, source_ability, defense_id, rng, extra_rank)
		hit["critical_result"] = result
	hit["critical"] = bool(result.get("critical", false))
	hit["crit_rank"] = int(result.get("crit_rank", 0))
	hit["crit_multiplier"] = float(result.get("crit_multiplier", 1.0 if not bool(result.get("critical", false)) else (SNIPER_MULTIPLIER if int(result.get("source_ability", source_ability)) == SNIPER else BASE_NORMAL_MULTIPLIER)))
	hit["crit_blocked"] = bool(result.get("crit_blocked", false))
	hit["critical_eligible"] = bool(result.get("eligible", true))
	return result

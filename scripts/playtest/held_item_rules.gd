extends RefCounted
## Pure held-item event rules. These helpers inspect the holder's effective
## registry entry and return proposed outcomes; battle.gd owns consumption,
## Fighter mutation, feedback, and event ordering.

const HeldItems = preload("res://scripts/playtest/held_items.gd")
const Roster = preload("res://scripts/playtest/roster.gd")
const PokemonWeights = preload("res://scripts/playtest/pokemon_weights.gd")
const MoveRules = preload("res://scripts/playtest/advanced_abilities.gd")

const STAGE_LIMIT := 6
const MAJOR_STATUSES := ["灼伤", "中毒", "剧毒", "麻痹", "睡眠", "冰冻"]
const POWDER_MOVE_NAMES := ["睡眠粉", "毒粉", "麻痹粉", "蘑菇孢子"]
const STATUS_ALIASES := {
	"burn": "灼伤", "poison": "中毒", "badly_poisoned": "剧毒", "toxic": "剧毒",
	"paralysis": "麻痹", "paralyzed": "麻痹", "sleep": "睡眠", "freeze": "冰冻",
	"confusion": "混乱", "confused": "混乱", "all": "all", "major": "major",
}


static func status_cures(holder: Variant, status_key: String, confused := false) -> Array[String]:
	## Returns the active status keys a matching status berry can clear. It does
	## not clear them or consume the berry; callers should consume first, then
	## pass the result to BattleStatus.clear_many().
	var info := _effective_entry(holder)
	if info.is_empty() or String(info.get("effect", "")) != "status_cure":
		return []
	var params: Dictionary = info.get("params", {})
	var wanted := _normalize_status(status_key)
	var active: Array[String] = []
	if wanted in MAJOR_STATUSES:
		active.append(wanted)
	if confused and (wanted != "混乱" or not active.has("混乱")):
		active.append("混乱")
	var configured := _configured_statuses(params)
	var mode := String(params.get("mode", params.get("scope", ""))).to_lower()
	var cures_all := mode in ["all", "major_and_confusion", "all_statuses"] or configured.has("all")
	var cures_major := mode == "major" or configured.has("major")
	if cures_all or cures_major:
		var current_major := String(holder.get("major"))
		if current_major in MAJOR_STATUSES and not active.has(current_major):
			active.append(current_major)
	if active.is_empty():
		return []
	var result: Array[String] = []
	for status in active:
		if cures_all or (cures_major and status in MAJOR_STATUSES) or configured.has(status):
			result.append(status)
	return result


static func resistance_result(event: Dictionary) -> Dictionary:
	## Call once for a real hit before final damage rounding. hp_loss is the
	## candidate direct damage before this held-item multiplier is applied.
	var holder: Variant = event.get("holder", null)
	var info := _effective_entry(holder)
	var params: Dictionary = info.get("params", {})
	var effect := String(info.get("effect", ""))
	var result := {"eligible": false, "multiplier": 1.0, "effect": effect, "item": info}
	if effect not in ["resist_berry", "damage_resist", "type_resist"]:
		return result
	if _berry_blocked(event, holder, info):
		return result
	if not _is_real_direct_damage(event):
		return result
	var move: Dictionary = event.get("move", {})
	var incoming_type := String(event.get("type", move.get("type", "")))
	var required_type := String(params.get("type", ""))
	if required_type.is_empty() or incoming_type != required_type:
		return result
	var effectiveness := float(event.get("effectiveness", 1.0))
	var normal_exception := bool(params.get("any_effectiveness", false)) or bool(params.get("neutral_ok", false))
	var requires_super_effective := bool(params.get("require_super_effective", params.get("super_effective", not normal_exception)))
	if effectiveness <= 1.0 and requires_super_effective:
		return result
	result["eligible"] = true
	result["multiplier"] = float(params.get("multiplier", params.get("damage_multiplier", 0.5)))
	return result


static func hit_stage_result(event: Dictionary) -> Dictionary:
	## Evaluates on-hit stage items after a real, damaging hit. The caller still
	## verifies that the target survived and consumes the returned effect once.
	var holder: Variant = event.get("holder", null)
	var info := _effective_entry(holder)
	var effect := String(info.get("effect", ""))
	var params: Dictionary = info.get("params", {})
	var result := {"eligible": false, "consume": false, "changes": [], "effect": effect, "item": info}
	if effect not in ["low_hp_stage", "damage_taken_stage", "super_effective_stage", "incoming_type_stage", "hit_stage", "stage_on_hit", "weakness_policy", "stage_trigger"]:
		return result
	if _berry_blocked(event, holder, info):
		return result
	if effect == "low_hp_stage":
		if not _low_hp_trigger_matches(params, event):
			return result
	else:
		if not _is_real_direct_damage(event) or int(event.get("hp_loss", 0)) <= 0:
			return result
		var hp_after := int(event.get("hp_after", int(event.get("hp_before", 0)) - int(event.get("hp_loss", 0))))
		if hp_after <= 0:
			return result
	if not _hit_stage_trigger_matches(effect, params, event):
		return result
	var changes := _stage_changes_for_effect(effect, params)
	var stages: Dictionary = event.get("stages", {})
	var usable: Array[Dictionary] = []
	for change: Dictionary in changes:
		var stat := String(change.get("stat", ""))
		var amount := int(change.get("amount", 0))
		if stat.is_empty() or amount <= 0:
			continue
		var before := int(stages.get(stat, 0))
		var after := clampi(before + amount, -STAGE_LIMIT, STAGE_LIMIT)
		var actual := after - before
		if actual > 0:
			usable.append({"stat": stat, "amount": actual})
	if usable.is_empty():
		return result
	result["eligible"] = true
	result["consume"] = true
	result["changes"] = usable
	return result


static func low_hp_stage_result(holder: Variant, hp: int, max_hp: int, stages: Dictionary = {}, context: Dictionary = {}) -> Dictionary:
	## Convenience entry point for the recurring low-HP berry check. HP is the
	## current battle HP; the task's default threshold is one quarter.
	var event := context.duplicate(true)
	event.merge({"holder": holder, "hp_after": hp, "max_hp": max_hp, "stages": stages}, true)
	return hit_stage_result(event)


static func stage_batch_result(event: Dictionary) -> Dictionary:
	## Filters externally-sourced negative changes through Clear Amulet and
	## computes White Herb's post-batch restoration. `stages_after` may be passed
	## by the caller; otherwise the result is derived from stages_before+changes.
	var holder: Variant = event.get("holder", null)
	var info := _effective_entry(holder)
	var effect := String(info.get("effect", ""))
	var params: Dictionary = info.get("params", {})
	var source: Variant = event.get("source", null)
	var cause := String(event.get("cause", ""))
	var changes_in: Array = event.get("changes", [])
	var changes: Array[Dictionary] = []
	var blocked: Array[Dictionary] = []
	var blocks_external_drop := effect in ["opponent_stage_immunity", "clear_amulet", "stage_drop_protection"]
	for raw_change: Variant in changes_in:
		if not raw_change is Dictionary:
			continue
		var change: Dictionary = raw_change.duplicate(true)
		var change_source: Variant = change.get("source", source)
		var amount := int(change.get("amount", 0))
		var external := _is_external_source(holder, change_source, event)
		var self_reset := cause in ["reset", "stat_reset", "own_move_cost", "self_cost"] or bool(change.get("reset", false))
		if blocks_external_drop and external and amount < 0 and not self_reset:
			blocked.append(change)
		else:
			changes.append(change)
	var result := {
		"changes": changes,
		"blocked_changes": blocked,
		"consume": false,
		"restore": {},
		"effect": effect,
		"item": info,
	}
	if effect not in ["clear_negative_stages", "white_herb", "stage_restore"]:
		return result
	var after: Dictionary = event.get("stages_after", {})
	if after.is_empty():
		after = _apply_stage_batch(event.get("stages_before", {}), changes)
	var restore: Dictionary = {}
	for stat: Variant in after.keys():
		var value := int(after[stat])
		if value < 0:
			restore[String(stat)] = -value
	if not restore.is_empty():
		result["consume"] = true
		result["restore"] = restore
	return result


static func intimidate_result(holder: Variant, event: Dictionary) -> Dictionary:
	## Only the explicit entry ability event can activate Adrenaline Orb.
	## Intimidate blocked by an ability still activates it; a capped Attack drop
	## does not. Rattled is handled independently by the caller.
	var info := _effective_entry(holder)
	var effect := String(info.get("effect", ""))
	var params: Dictionary = info.get("params", {})
	var result := {"eligible": false, "consume": false, "changes": [], "effect": effect, "item": info}
	if effect not in ["event_stage", "intimidate_speed", "intimidate_stage"]:
		return result
	if effect == "event_stage" and String(info.get("params", {}).get("trigger", "")) != "intimidate":
		return result
	if not bool(event.get("intimidate_triggered", false)):
		return result
	var blocked_by_ability := bool(event.get("intimidate_blocked_by_ability", false))
	if bool(event.get("intimidate_blocked", event.get("blocked", false))) and not blocked_by_ability:
		return result
	if not blocked_by_ability and int(event.get("attack_stage_change", 1)) == 0:
		return result
	var current := int(event.get("speed_stage", event.get("stages", {}).get("speed", 0)))
	var amount := int(params.get("amount", 1))
	var after := clampi(current + amount, -STAGE_LIMIT, STAGE_LIMIT)
	if after <= current:
		return result
	result["eligible"] = true
	result["consume"] = true
	result["changes"] = [{"stat": String(params.get("stat", "speed")), "amount": after - current}]
	return result


static func sound_move_result(event: Dictionary) -> Dictionary:
	## Trigger on successful use, not on playback or projectile contact. Move data
	## must carry its sound tag; an interrupted/invalid use is unsuccessful.
	var holder: Variant = event.get("holder", null)
	var info := _effective_entry(holder)
	var effect := String(info.get("effect", ""))
	var params: Dictionary = info.get("params", {})
	var result := {"eligible": false, "consume": false, "changes": [], "effect": effect, "item": info}
	if effect not in ["event_stage", "sound_stage", "throat_spray"]:
		return result
	if effect == "event_stage" and String(info.get("params", {}).get("trigger", "")) != "successful_sound_move":
		return result
	var move: Dictionary = event.get("move", {})
	if not bool(event.get("success", false)) or bool(event.get("blocked", false)) or bool(event.get("immune", false)):
		return result
	if not bool(move.get("sound", String(move.get("name", "")) in MoveRules.SOUND)):
		return result
	var stat := String(params.get("stat", "special_attack"))
	var amount := int(params.get("amount", 1))
	var stages: Dictionary = event.get("stages", {})
	var before := int(stages.get(stat, 0))
	var actual := clampi(before + amount, -STAGE_LIMIT, STAGE_LIMIT) - before
	if actual <= 0:
		return result
	result["eligible"] = true
	result["consume"] = true
	result["changes"] = [{"stat": stat, "amount": actual}]
	return result


static func blunder_result(event: Dictionary) -> Dictionary:
	## The caller marks only the probability-accuracy RNG failure. Collision,
	## dodge, range, height, immunity, and projectile clash are not this event.
	var holder: Variant = event.get("holder", null)
	var info := _effective_entry(holder)
	var effect := String(info.get("effect", ""))
	var params: Dictionary = info.get("params", {})
	var result := {"eligible": false, "consume": false, "changes": [], "effect": effect, "item": info}
	if effect not in ["event_stage", "blunder_stage", "accuracy_failure_stage"]:
		return result
	if effect == "event_stage" and String(info.get("params", {}).get("trigger", "")) != "accuracy_roll_failed":
		return result
	if not bool(event.get("accuracy_roll_failed", false)):
		return result
	var stat := String(params.get("stat", "speed"))
	var amount := int(params.get("amount", 2))
	var stages: Dictionary = event.get("stages", {})
	var before := int(stages.get(stat, 0))
	var actual := clampi(before + amount, -STAGE_LIMIT, STAGE_LIMIT) - before
	if actual <= 0:
		return result
	result["eligible"] = true
	result["consume"] = true
	result["changes"] = [{"stat": stat, "amount": actual}]
	return result


static func powder_blocked(holder: Variant, move: Dictionary) -> bool:
	## The battle owns effect immunity; this helper only identifies tagged powder
	## moves against a currently effective powder-protection entry.
	var info := _effective_entry(holder)
	var effect := String(info.get("effect", ""))
	if effect not in ["powder_weather_immunity", "powder_protection", "powder_immunity"]:
		return false
	var params: Dictionary = info.get("params", {})
	if not bool(params.get("powder", true)):
		return false
	return bool(move.get("powder", false)) or String(move.get("name", "")) in POWDER_MOVE_NAMES


static func powder_protected(holder: Variant) -> bool:
	## Covers the passive protection flag used for both powder and weather checks.
	var info := _effective_entry(holder)
	if String(info.get("effect", "")) != "powder_weather_immunity":
		return false
	var params: Dictionary = info.get("params", {})
	return bool(params.get("weather", true)) or bool(params.get("contact_spore", true))


static func species_eligible(holder: Variant, item_info: Dictionary) -> Dictionary:
	## Evaluates item restrictions from registry params and roster evolution data.
	## Artwork availability is deliberately irrelevant to qualification.
	var params: Dictionary = item_info.get("params", {})
	var species: Dictionary = _species_for(holder)
	if species.is_empty():
		return {"eligible": false, "reason": "无法读取持有者形态"}
	if bool(params.get("requires_evolution", false)):
		var qualification: Dictionary = PokemonWeights.evolution_qualification(species)
		var qualification_status := String(qualification.get("status", "unknown"))
		if qualification_status == "unknown":
			return {"eligible": false, "status": "unknown", "reason": "进化资格待核"}
		if qualification_status == "no" or not PokemonWeights.can_evolve(species):
			return {"eligible": false, "status": "no", "reason": "该形态没有可继续进化的后续形态"}
	var id_values: Variant = params.get("species_ids", params.get("species_id", []))
	if id_values is int:
		id_values = [id_values]
	if id_values is String:
		id_values = [id_values]
	var name_values: Variant = params.get("species_names", params.get("species_name", []))
	if name_values is String:
		name_values = [name_values]
	var form_values: Variant = params.get("forms", params.get("form_ids", params.get("form_names", params.get("form", []))))
	if form_values is int or form_values is String:
		form_values = [form_values]
	var has_species_restriction: bool = (id_values is Array and not id_values.is_empty()) or (name_values is Array and not name_values.is_empty())
	var has_form_restriction: bool = (form_values is Array and not form_values.is_empty()) or form_values is Dictionary
	var has_restriction: bool = has_species_restriction or has_form_restriction
	if not has_restriction:
		return {"eligible": true, "reason": ""}
	var dex_id := int(species.get("id", 0))
	var playtest_id := Roster.playtest_id(species)
	var name := String(species.get("name", ""))
	var matched: bool = not has_species_restriction
	if id_values is Array:
		for raw_id: Variant in id_values:
			if raw_id is Dictionary:
				var expected_id := int(raw_id.get("id", raw_id.get("species_id", -1)))
				var expected_form := int(raw_id.get("form", species.get("form", 0)))
				if (expected_id == dex_id or expected_id == playtest_id) and expected_form == int(species.get("form", 0)):
					matched = true
			elif int(raw_id) == dex_id or int(raw_id) == playtest_id:
				matched = true
	if name_values is Array:
		for raw_name: Variant in name_values:
			if String(raw_name).strip_edges().to_lower() == name.to_lower():
				matched = true
	if form_values is Dictionary:
		var current_form_keys := [str(dex_id), str(playtest_id), name, name.to_lower()]
		var matched_species_form := false
		for form_key: String in current_form_keys:
			if form_values.has(form_key):
				var allowed_forms: Variant = form_values[form_key]
				if allowed_forms is int or allowed_forms is String:
					allowed_forms = [allowed_forms]
				form_values = allowed_forms
				matched_species_form = true
				break
		if not matched_species_form:
			matched = false
	if form_values is Array and not form_values.is_empty():
		var form_name := String(species.get("form_name", species.get("forme", ""))).to_lower()
		var form_matched := false
		for raw_form: Variant in form_values:
			if raw_form is Dictionary:
				var expected_id := int(raw_form.get("species_id", raw_form.get("id", dex_id)))
				var expected_form := int(raw_form.get("form", -999))
				if (expected_id == dex_id or expected_id == playtest_id) and expected_form == int(species.get("form", 0)):
					form_matched = true
			else:
				var raw_form_text := str(raw_form).to_lower()
				if (raw_form is int and int(raw_form) == int(species.get("form", 0))) or (
						raw_form_text.is_valid_int() and int(raw_form_text) == int(species.get("form", 0))) or raw_form_text == form_name:
					form_matched = true
		if not form_matched:
			matched = false
	if matched:
		return {"eligible": true, "status": "yes", "reason": ""}
	return {"eligible": false, "status": "no", "reason": "该道具不适用于%s%s" % [name, _form_suffix(species)]}


static func _effective_entry(holder: Variant) -> Dictionary:
	if holder == null:
		return {}
	var id := HeldItems.effective_id(holder)
	if id.is_empty():
		return {}
	return HeldItems.entry(id)


static func _is_real_direct_damage(event: Dictionary) -> bool:
	var cause := String(event.get("cause", "")).to_lower()
	if cause in ["indirect", "weather", "condition", "recoil", "reflection", "reflect", "counter", "self_damage", "self_cost", "替身", "反伤", "天气", "异常"]:
		return false
	return bool(event.get("is_real_hit", false)) and bool(event.get("direct", false)) and not bool(event.get("substitute_hit", false)) and int(event.get("hp_before", 0)) > 0 and int(event.get("hp_loss", 0)) > 0


static func _berry_blocked(event: Dictionary, holder: Variant, info: Dictionary) -> bool:
	if String(info.get("category", "")) != "berry":
		return false
	if bool(event.get("berry_blocked", event.get("unnerve_blocked", false))):
		return true
	var source: Variant = event.get("source", null)
	if source == null or source == holder:
		return false
	var source_ability := int(event.get("opponent_ability_id", _member(source, "ability_id", -1)))
	var source_hp := int(event.get("opponent_hp", _member(source, "hp", 1)))
	return source_ability == 127 and source_hp > 0 and bool(event.get("opponent_active", true))


static func _member(value: Variant, key: String, fallback: Variant = null) -> Variant:
	if value is Dictionary:
		return value.get(key, fallback)
	if value is Object:
		return value.get(key)
	return fallback


static func _normalize_status(value: String) -> String:
	var status := value.strip_edges()
	return String(STATUS_ALIASES.get(status.to_lower(), status))


static func _configured_statuses(params: Dictionary) -> Dictionary:
	var values: Variant = params.get("statuses", params.get("status", params.get("cures", [])))
	var result := {}
	if values is String:
		values = [values]
	if values is Array:
		for raw: Variant in values:
			var normalized := _normalize_status(String(raw))
			if not normalized.is_empty():
				result[normalized] = true
	return result


static func _hit_stage_trigger_matches(effect: String, params: Dictionary, event: Dictionary) -> bool:
	var trigger := String(params.get("trigger", "damage"))
	var move: Dictionary = event.get("move", {})
	var category := String(event.get("category", move.get("category", "")))
	var move_type := String(event.get("type", move.get("type", "")))
	var effectiveness := float(event.get("effectiveness", 1.0))
	if effect == "super_effective_stage" or effect == "weakness_policy" or trigger in ["super_effective", "weakness", "weakness_policy"]:
		return effectiveness > float(params.get("effectiveness_threshold", params.get("threshold", 1.0)))
	if effect == "incoming_type_stage" and trigger in ["", "incoming_type"]:
		trigger = "type"
	if effect == "damage_taken_stage" and trigger in ["", "damage"]:
		trigger = String(params.get("category", "damage"))
	if trigger in ["physical", "special"] and category != trigger:
		return false
	if trigger in ["physical_damage", "special_damage"] and category != trigger.trim_suffix("_damage"):
		return false
	var required_type := String(params.get("type", ""))
	if not required_type.is_empty() and move_type != required_type:
		return false
	var required_category := String(params.get("category", ""))
	if not required_category.is_empty() and category != required_category:
		return false
	return true


static func _stage_changes_for_effect(effect: String, params: Dictionary) -> Array[Dictionary]:
	var raw_changes: Variant = params.get("changes", [])
	if raw_changes is Array:
		var result: Array[Dictionary] = []
		for raw: Variant in raw_changes:
			if raw is Dictionary:
				result.append(raw.duplicate(true))
		if not result.is_empty():
			return result
	if effect in ["weakness_policy", "super_effective_stage"]:
		var amount := int(params.get("amount", 2))
		var weak_changes: Array[Dictionary] = [{"stat": "attack", "amount": amount}, {"stat": "special_attack", "amount": amount}]
		return weak_changes
	var stat := String(params.get("stat", ""))
	var amount := int(params.get("amount", 1))
	var single_change: Array[Dictionary] = []
	if not stat.is_empty():
		single_change.append({"stat": stat, "amount": amount})
	return single_change


static func _is_external_source(holder: Variant, source: Variant, event: Dictionary) -> bool:
	if bool(event.get("self_inflicted", false)):
		return false
	if event.get("source_side", null) != null and event.get("holder_side", null) != null:
		return int(event.get("source_side", -1)) != int(event.get("holder_side", -1))
	return source != null and source != holder


static func _apply_stage_batch(before: Dictionary, changes: Array[Dictionary]) -> Dictionary:
	var after: Dictionary = before.duplicate(true)
	for change: Dictionary in changes:
		var stat := String(change.get("stat", ""))
		if stat.is_empty():
			continue
		var value := int(after.get(stat, 0)) + int(change.get("amount", 0))
		after[stat] = clampi(value, -STAGE_LIMIT, STAGE_LIMIT)
	return after


static func _low_hp_trigger_matches(params: Dictionary, event: Dictionary) -> bool:
	var hp := int(event.get("hp_after", event.get("hp", 0)))
	var max_hp := int(event.get("max_hp", event.get("hp_max", 0)))
	if hp <= 0 or max_hp <= 0:
		return false
	var threshold := float(params.get("threshold", params.get("threshold_fraction", 0.25)))
	var numerator := int(params.get("numerator", 1))
	var denominator := int(params.get("denominator", 4))
	var holder: Variant = event.get("holder", null)
	if int(_member(holder, "ability_id", -1)) == 82:
		threshold = float(params.get("gluttony_threshold_fraction", 0.5))
		numerator = 0
		denominator = 0
	if params.has("numerator") or params.has("denominator"):
		if denominator > 0:
			return hp * denominator <= max_hp * numerator
	return float(hp) / float(max_hp) <= threshold


static func _species_for(holder: Variant) -> Dictionary:
	if holder == null:
		return {}
	var raw: Variant = {}
	if holder is Dictionary:
		raw = holder.get("species", {})
	elif holder is Object:
		raw = holder.get("species")
	return raw if raw is Dictionary else {}


static func _form_suffix(species: Dictionary) -> String:
	var form := int(species.get("form", 0))
	if form == 0:
		return ""
	return "（形态 %d）" % form

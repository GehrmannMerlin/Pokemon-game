extends RefCounted
## Shared held-item lifecycle and five item-related abilities:
## #053 Pickup, #060 Sticky Hold, #124 Pickpocket, #139 Harvest, #170 Magician.
##
## One instance lives on each Battle. It owns the per-battle consumption and
## lifecycle records, cast-hit facts used to resolve theft once per cast, and
## pure eligibility / protection queries. Battle.gd commits every held_item
## mutation, panel refresh, feedback and held_item_event_log entry; the query
## helpers here never consume items, write panels or draw random numbers.
## There is intentionally no cross-battle static cache.

const HeldItems = preload("res://scripts/playtest/held_items.gd")
const Plates = preload("res://scripts/playtest/arceus_plates.gd")
const Rules = preload("res://scripts/playtest/advanced_abilities.gd")

const PICKUP := 53
const STICKY_HOLD := 60
const PICKPOCKET := 124
const HARVEST := 139
const MAGICIAN := 170

const ROUND_FRAMES := 600
const HARVEST_SUNNY_PERCENT := 100
const HARVEST_BASE_PERCENT := 50
const MAGICIAN_BLOCKED_MOVE_NAMES := ["投掷", "自然之恩", "预知未来", "破灭之愿"]
const MAGICIAN_BLOCKED_MOVE_IDS := [374, 363, 248, 353]
const ITEM_ABILITY_IDS := [PICKUP, STICKY_HOLD, PICKPOCKET, HARVEST, MAGICIAN]

const KIND_CONSUME := "consume"
const KIND_BREAK := "break"
const KIND_TRANSFER := "transfer"
const KIND_THEFT := "theft"
const KIND_PICKUP := "pickup"
const KIND_HARVEST := "harvest"

var next_event_id := 1
## event_id -> lifecycle record. Only records with kind == "consume" are real
## consumptions and may be claimed by Pickup or Harvest.
var events: Dictionary = {}
var lifecycle_log: Array[Dictionary] = []
var claim_log: Array[Dictionary] = []
## cast_id -> Array of per-target fact dictionaries, in hit order.
var cast_facts: Dictionary = {}
var _fact_serial := 0


func reset() -> void:
	next_event_id = 1
	events.clear()
	lifecycle_log.clear()
	claim_log.clear()
	cast_facts.clear()
	_fact_serial = 0


func _append_event(record: Dictionary) -> Dictionary:
	events[int(record.event_id)] = record
	lifecycle_log.append(record)
	if lifecycle_log.size() > 1024:
		lifecycle_log.pop_front()
	return record


## Registers one real item consumption or one non-claimable break event.
## Real consumptions atomically advance the holder's latest-consumption pointer;
## breaks (Air Balloon) are recorded for audit only and never overwrite it.
func register_consumption(holder, side: int, slot: int, item_id: String, frame: int,
		window: int, cause: String, kind := KIND_CONSUME) -> Dictionary:
	var normalized := HeldItems.normalize_id(item_id)
	var info := HeldItems.entry(normalized)
	var is_berry := String(info.get("category", "")) == "berry"
	var real := kind == KIND_CONSUME
	var event_id := next_event_id
	next_event_id += 1
	var record := {
		"event_id": event_id, "kind": kind, "holder": holder,
		"holder_side": side, "holder_slot": slot,
		"presence_serial": int(holder.get("item_presence_serial")) if holder != null else 0,
		"item_id": normalized, "item_name": String(info.get("name", "")),
		"frame": frame, "window": window, "cause": cause, "is_berry": is_berry,
		"pickup_eligible": real, "harvest_eligible": real and is_berry,
		"overwrites_last": real,
		"claimed": false, "claimed_by": null, "claimed_by_side": -1,
		"claimed_ability": 0, "claimed_frame": -1, "claimed_window": -1,
	}
	_append_event(record)
	if real and holder != null and is_instance_valid(holder):
		holder.set("last_item_consumption_event_id", event_id)
	return record


func record_transfer(kind: String, from, to, item_id: String, frame: int, window: int,
		cause: String, ability_id := 0, extra: Dictionary = {}) -> Dictionary:
	var normalized := HeldItems.normalize_id(item_id)
	var info := HeldItems.entry(normalized)
	var event_id := next_event_id
	next_event_id += 1
	var record := {
		"event_id": event_id, "kind": kind, "holder": to, "from": from, "to": to,
		"source_presence_serial": int(from.get("item_presence_serial")) if from != null else 0,
		"target_presence_serial": int(to.get("item_presence_serial")) if to != null else 0,
		"item_id": normalized, "item_name": String(info.get("name", "")),
		"frame": frame, "window": window, "cause": cause, "ability_id": ability_id,
		"is_berry": String(info.get("category", "")) == "berry",
		"pickup_eligible": false, "harvest_eligible": false, "overwrites_last": false,
		"claimed": false, "claimed_by": null, "claimed_by_side": -1,
		"claimed_ability": 0, "claimed_frame": -1, "claimed_window": -1,
	}
	record.merge(extra, true)
	_append_event(record)
	return record


func event_for(holder) -> Dictionary:
	if holder == null or not is_instance_valid(holder):
		return {}
	var event_id := int(holder.get("last_item_consumption_event_id"))
	if event_id <= 0 or not events.has(event_id):
		return {}
	var record: Dictionary = events[event_id]
	if record.get("holder") != holder or not bool(record.get("overwrites_last", false)):
		return {}
	return record


func event_by_id(event_id: int) -> Dictionary:
	return events.get(event_id, {})


static func has_ability(fighter, ability_id: int) -> bool:
	return fighter != null and is_instance_valid(fighter) and int(fighter.get("ability_id")) == ability_id


static func is_empty_handed(fighter) -> bool:
	if fighter == null or not is_instance_valid(fighter):
		return false
	return HeldItems.normalize_id(fighter.get("held_item")).is_empty()


static func harvest_chance_percent(effective_weather: String) -> int:
	return HARVEST_SUNNY_PERCENT if effective_weather == "sun" else HARVEST_BASE_PERCENT


## Query only: returns the latest unclaimed berry consumption for Harvest.
func harvest_candidate(holder) -> Dictionary:
	if holder == null or not is_instance_valid(holder):
		return {}
	if int(holder.get("hp")) <= 0 or not has_ability(holder, HARVEST):
		return {}
	if not is_empty_handed(holder):
		return {}
	var record := event_for(holder)
	if record.is_empty():
		return {}
	if String(record.get("kind", "")) != KIND_CONSUME:
		return {}
	if not bool(record.get("is_berry", false)) or not bool(record.get("harvest_eligible", false)):
		return {}
	if bool(record.get("claimed", false)):
		return {}
	return record


## Query only: returns the opponent's latest real consumption from the current
## shared round window when it can still be picked up. The caller supplies the
## source fighter's current on-field/alive state (presence serial checked here).
func pickup_candidate(claimer, source, window: int, source_active: bool) -> Dictionary:
	if claimer == null or not is_instance_valid(claimer) or source == null or not is_instance_valid(source):
		return {}
	if claimer == source or int(claimer.get("hp")) <= 0 or not has_ability(claimer, PICKUP):
		return {}
	if not is_empty_handed(claimer):
		return {}
	if not source_active or int(source.get("hp")) <= 0:
		return {}
	var record := event_for(source)
	if record.is_empty() or bool(record.get("claimed", false)):
		return {}
	if String(record.get("kind", "")) != KIND_CONSUME or not bool(record.get("pickup_eligible", false)):
		return {}
	if int(record.get("window", -1)) != window:
		return {}
	if int(record.get("presence_serial", -1)) != int(source.get("item_presence_serial")):
		return {}
	return record


## Atomically marks a consumption record claimed by Pickup or Harvest and
## records the resulting "active gain" lifecycle event. The caller must still
## verify the recipient's slot is empty and then commit the held_item gift.
func claim_consumption(event_id: int, claimer, claimer_side: int, ability_id: int,
		frame: int, window: int) -> Dictionary:
	var record: Dictionary = events.get(event_id, {})
	if record.is_empty() or bool(record.get("claimed", false)):
		return {}
	if String(record.get("kind", "")) != KIND_CONSUME:
		return {}
	if not bool(record.get("pickup_eligible", false)):
		return {}
	if ability_id == HARVEST:
		if not bool(record.get("harvest_eligible", false)):
			return {}
	elif ability_id == PICKUP:
		if int(record.get("window", -1)) != window:
			return {}
	else:
		return {}
	record["claimed"] = true
	record["claimed_by"] = claimer
	record["claimed_by_side"] = claimer_side
	record["claimed_ability"] = ability_id
	record["claimed_frame"] = frame
	record["claimed_window"] = window
	var claim_event_id := next_event_id
	next_event_id += 1
	var gain := {
		"event_id": claim_event_id,
		"kind": KIND_HARVEST if ability_id == HARVEST else KIND_PICKUP,
		"holder": claimer, "from": record.get("holder"), "to": claimer,
		"holder_side": claimer_side, "source_side": int(record.get("holder_side", -1)),
		"item_id": String(record.get("item_id", "")),
		"item_name": String(record.get("item_name", "")),
		"frame": frame, "window": window,
		"cause": "harvest_restore" if ability_id == HARVEST else "pickup_obtain",
		"ability_id": ability_id, "consumption_event_id": event_id,
		"is_berry": bool(record.get("is_berry", false)),
		"pickup_eligible": false, "harvest_eligible": false, "overwrites_last": false,
		"claimed": false, "claimed_by": null, "claimed_by_side": -1,
		"claimed_ability": 0, "claimed_frame": -1, "claimed_window": -1,
	}
	_append_event(gain)
	claim_log.append(gain)
	if claim_log.size() > 512:
		claim_log.pop_front()
	return record


## Sticky Hold protection shared by Pickpocket, Magician and future removal
## moves. Only the owner's living, effective Sticky Hold protects; Mold Breaker
## applies only when the caller marks this as an opponent's move and the owner
## is not protected by Ability Shield. A fainted holder no longer protects.
static func sticky_hold_blocks(owner, context: Dictionary = {}) -> bool:
	if owner == null or not is_instance_valid(owner):
		return false
	if int(owner.get("hp")) <= 0:
		return false
	if int(owner.get("ability_id")) != STICKY_HOLD:
		return false
	if HeldItems.ability_protected(owner):
		return true
	if not bool(context.get("allow_mold_breaker", false)):
		return true
	var source_ability := int(context.get("move_source_ability", 0))
	var source = context.get("move_source", null)
	if not context.has("move_source_ability") and source != null and is_instance_valid(source):
		source_ability = int(source.get("ability_id"))
	if source_ability == 104 and Rules.defender(104, STICKY_HOLD, false) == 0:
		return false
	return true


static func _is_arceus(fighter) -> bool:
	if fighter == null or not is_instance_valid(fighter):
		return false
	var species: Variant = fighter.get("species")
	if not species is Dictionary:
		return false
	return int(species.get("id", 0)) == Plates.ARCEUS


## Existing form-bound item check. Plates are bound to Arceus in both transfer
## directions; ordinary holders may exchange plates. Exclusive species boosts
## (Light Ball, orbs, Eviolite...) are not removal locks by themselves.
static func item_binding_blocks(item_id: String, from, to) -> bool:
	var info := HeldItems.entry(item_id)
	if info.is_empty():
		return true
	if bool(info.get("untakeable", false)):
		return true
	if String(info.get("category", "")) == "plate":
		if _is_arceus(from) or _is_arceus(to):
			return true
	return false


## Returns "" when the transfer is allowed, otherwise a stable reason code.
static func transfer_block_reason(from, to, item_id: String, context: Dictionary = {}) -> String:
	if from == null or to == null or not is_instance_valid(from) or not is_instance_valid(to):
		return "invalid_holder"
	if from == to:
		return "same_holder"
	var actual := HeldItems.normalize_id(from.get("held_item"))
	if actual.is_empty():
		return "no_item"
	if not item_id.is_empty() and actual != HeldItems.normalize_id(item_id):
		return "item_changed"
	if not is_empty_handed(to):
		return "occupied"
	if HeldItems.entry(actual).is_empty():
		return "unknown_item"
	if item_binding_blocks(actual, from, to):
		return "untakeable"
	if not bool(context.get("bypass_sticky_hold", false)) and sticky_hold_blocks(from, context):
		return "sticky_hold"
	return ""


static func magician_move_blocked(move: Dictionary, cast: Dictionary = {}) -> bool:
	if String(move.get("category", "")) == "status":
		return true
	var name := String(move.get("name", ""))
	var official_id := int(move.get("official_move_id", 0))
	if name in MAGICIAN_BLOCKED_MOVE_NAMES or official_id in MAGICIAN_BLOCKED_MOVE_IDS:
		return true
	if bool(cast.get("normal_gem", false)):
		return true
	return false


## Records one qualifying body-damage hit for a cast. Multiple hits/segments of
## the same cast against the same target presence share one fact, so Magician
## and Pickpocket can each resolve at most once when the cast is finished.
func record_cast_fact(cast_id: int, cast: Dictionary, source, target, move: Dictionary,
		source_side: int, target_side: int, body_damage: int, contact: bool,
		source_item_after: String, target_item_after: String) -> Dictionary:
	if cast_id <= 0 or source == null or target == null:
		return {}
	var target_key := "%d:%d" % [target.get_instance_id(), int(target.get("item_presence_serial"))]
	var list: Array = cast_facts.get(cast_id, [])
	var fact: Dictionary = {}
	for existing: Dictionary in list:
		if String(existing.get("target_key", "")) == target_key:
			fact = existing
			break
	if fact.is_empty():
		_fact_serial += 1
		fact = {
			"fact_id": _fact_serial, "order": _fact_serial, "cast_id": cast_id,
			"cast": cast, "source": source, "target": target,
			"source_side": source_side, "target_side": target_side,
			"source_presence": int(source.get("item_presence_serial")),
			"target_presence": int(target.get("item_presence_serial")),
			"target_key": target_key, "move": move, "move_name": String(move.get("name", "")),
			"body_damage": 0, "contact": false,
			"magician_done": false, "pickpocket_done": false, "resolved": false,
			"magician_stolen_item_id": "", "resolved_frame": -1,
		}
		list.append(fact)
		cast_facts[cast_id] = list
	fact["body_damage"] = int(fact.get("body_damage", 0)) + maxi(0, body_damage)
	fact["contact"] = bool(fact.get("contact", false)) or contact
	fact["move"] = move
	fact["source_item_after"] = HeldItems.normalize_id(source_item_after)
	fact["target_item_after"] = HeldItems.normalize_id(target_item_after)
	return fact


func unresolved_facts() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cast_id: int in cast_facts:
		for fact: Dictionary in cast_facts[cast_id]:
			if not bool(fact.get("resolved", false)):
				out.append(fact)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.get("order", 0)) != int(b.get("order", 0)):
			return int(a.get("order", 0)) < int(b.get("order", 0))
		return int(a.get("cast_id", 0)) < int(b.get("cast_id", 0)))
	return out


func facts_for_cast(cast_id: int) -> Array:
	return cast_facts.get(cast_id, [])

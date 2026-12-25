extends RefCounted
## Shared rules for voluntary switch restrictions: Shadow Tag (#023),
## Magnet Pull (#042), Arena Trap (#071) and existing bind / Mean Look traps.
## All functions are pure and read-only: the battle decides whether both
## fighters are actually present on the field before calling them.

const HeldItems = preload("res://scripts/playtest/held_items.gd")
const Status = preload("res://scripts/playtest/battle_status.gd")

const SHADOW_TAG := 23
const MAGNET_PULL := 42
const ARENA_TRAP := 71
const LEVITATE := 26

const REASON_SHADOW_TAG := "shadow_tag"
const REASON_MAGNET_PULL := "magnet_pull"
const REASON_ARENA_TRAP := "arena_trap"
const REASON_BIND := "bind"
const REASON_MEAN_LOOK := "mean_look"

const REASON_LABELS := {
	REASON_SHADOW_TAG: "踩影  无法换下",
	REASON_MAGNET_PULL: "磁力  无法换下",
	REASON_ARENA_TRAP: "沙穴  无法换下",
	REASON_BIND: "束缚  无法换下",
	"spirit_shackle": "缝影  无法换下",
	"frenzy_enclosure":"疯狂植物  无法换下",
	REASON_MEAN_LOOK: "黑色目光  无法换下",
	"ingrain": "扎根  无法换下",
}

const REASON_ABILITY_IDS := {
	REASON_SHADOW_TAG: SHADOW_TAG,
	REASON_MAGNET_PULL: MAGNET_PULL,
	REASON_ARENA_TRAP: ARENA_TRAP,
}


static func label_for_reason(reason: String) -> String:
	return String(REASON_LABELS.get(reason, ""))


static func ability_id_for_reason(reason: String) -> int:
	return int(REASON_ABILITY_IDS.get(reason, 0))


## Effective Shed Shell bypasses the bind, Mean Look and the three entry trap
## abilities, but never bypasses base switch restrictions such as cooldown.
static func shed_shell_active(fighter) -> bool:
	return fighter != null and HeldItems.effect(fighter) == "shed_shell"


static func is_ghost(fighter) -> bool:
	return fighter != null and fighter.battle_types.has("ghost")


## Shadow Tag: blocks non-Ghost targets unless the target itself has an
## effective Shadow Tag (copied or natural).
static func shadow_tag_traps(holder, target) -> bool:
	if holder == null or target == null or int(holder.ability_id) != SHADOW_TAG:
		return false
	if shed_shell_active(target) or is_ghost(target):
		return false
	return int(target.ability_id) != SHADOW_TAG


## Magnet Pull: reads the target's current battle types. Flying, levitation,
## jumping and Air Balloon do not release the target; Ghost types are exempt.
static func magnet_pull_traps(holder, target) -> bool:
	if holder == null or target == null or int(holder.ability_id) != MAGNET_PULL:
		return false
	if shed_shell_active(target):
		return false
	var types: Array = target.battle_types
	return types.has("steel") and not types.has("ghost")


## Arena Trap grounding order:
## 1. an effective grounding item (Iron Ball) forces grounded;
## 2. otherwise Fighter.grounded() false means airborne (jump, flight, descent, Air Balloon);
## 3. otherwise a still-present Flying type or effective Levitate keeps the target airborne.
## Roost has already altered battle_types, so it is evaluated from the remaining types.
static func arena_trap_grounded(target) -> bool:
	if target == null:
		return false
	if target.effects.has("扎根") or HeldItems.grounds_holder(target):
		return true
	if not target.grounded():
		return false
	if target.battle_types.has("flying"):
		return false
	if int(target.ability_id) == LEVITATE:
		return false
	return true


## Arena Trap: Ghost types and effective Shed Shell are exempt before grounding.
static func arena_trap_traps(holder, target) -> bool:
	if holder == null or target == null or int(holder.ability_id) != ARENA_TRAP:
		return false
	if shed_shell_active(target) or is_ghost(target):
		return false
	return arena_trap_grounded(target)


## Existing bind / Mean Look restrictions. Shed Shell bypasses these, while
## Ghost typing does not (the Ghost exemption only applies to new abilities).
static func status_trap_reason(target) -> String:
	if target == null or shed_shell_active(target):
		return ""
	if Status.bind_blocks_switch(null, target):
		return REASON_BIND
	if target.effects.has("黑色目光"):
		return REASON_MEAN_LOOK
	if target.effects.has("扎根"):
		return "ingrain"
	return ""


## Result of the opponent's effective ability only. Gas suppression, Trace,
## fainting and absence are already reflected by the caller's live state.
static func ability_trap_reason(holder, target) -> String:
	if holder == null or target == null:
		return ""
	if shadow_tag_traps(holder, target):
		return REASON_SHADOW_TAG
	if magnet_pull_traps(holder, target):
		return REASON_MAGNET_PULL
	if arena_trap_traps(holder, target):
		return REASON_ARENA_TRAP
	return ""


## Combined ability + status restriction reason, with abilities reported first.
static func trap_reason(holder, target) -> String:
	var ability_reason := ability_trap_reason(holder, target)
	if not ability_reason.is_empty():
		return ability_reason
	return status_trap_reason(target)

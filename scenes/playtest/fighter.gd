extends Node2D

enum LockDashPose { NONE, WINDUP, DASH, CLOSE, STRIKE }
enum FlightState { GROUNDED, FLYING, DESCENDING }

const RoughSlam = preload("res://scenes/playtest/rough_slam_art.gd")
const BodyScale = preload("res://scripts/playtest/battle_body_scale.gd")
const StarterArt = preload("res://scenes/playtest/starter_art.gd")
const ArenaArt = preload("res://scenes/playtest/arena_art.gd")
const AMBUSH_SHADER = preload("res://assets/pokemon/vfx/night-slash-shadow.gdshader")
const GoldenShurikenPose = preload("res://scenes/playtest/golden_shuriken_pose.gd")
const Abilities = preload("res://scripts/playtest/ability_registry.gd")
const Plates = preload("res://scripts/playtest/arceus_plates.gd")
const HeldItems = preload("res://scripts/playtest/held_items.gd")
const Tempo = preload("res://scripts/playtest/tempo_abilities.gd")
const SolarCharge = preload("res://scripts/playtest/solar_charge.gd")
const ASH_ATTACK_POSES = preload("res://assets/pokemon/sprites/0658-ash-attack-poses.png")
const ASH_CASTING_POSES = preload("res://assets/pokemon/sprites/0658-ash-casting-poses.png")
const ASH_MELEE_ATLAS = preload("res://assets/pokemon/sprites/0658-ash-melee-8dir.png")
const ASH_RANGED_ATLAS = preload("res://assets/pokemon/sprites/0658-ash-ranged-8dir.png")
const CELL := 128
const ANCHOR := Vector2(64, 83)
const ARENA_SPRITE_SCALE := 1.35
const JUMP_FRAMES := 40
const JUMP_TAKEOFF_FRAMES := 8
const JUMP_PEAK_HEIGHT := 38.0
const DRAGON_RUSH_PEAK := 132.0
const HEIGHT_ACTION_STAMINA := 12.0
const FLIGHT_TAKEOFF_FRAMES := 8
const FLIGHT_HEIGHT := 38.0
const FLIGHT_DESCENT_FRAMES := 15
const FLIGHT_FRAME_END_TICKS := [6, 10, 14, 17, 23, 29, 36, 42]
const BATTLE_HP_MULTIPLIER := 3.0
const BATTLE_ATTACK_MULTIPLIER := 2.0
const BATTLE_DEFENSE_MULTIPLIER := 2.0
const BATTLE_STAMINA_MULTIPLIER := 2.0
const ATTACK_STAGE_LIMIT := 6
const STAT_PANEL_INDEX := {"attack": 1, "defense": 2, "special_attack": 3, "special_defense": 4}
const AIR_CUTTER_FLAP_TICKS := 10
const HIT_RAISE_END := 4
const HIT_BRACE_END := 10
const HIT_POSE_END := 18
const REFERENCE_SPEED := 100.0
const DODGE_INVULNERABLE_START := 2
const DODGE_MOVE_FRAMES := 8
const DODGE_TOTAL_FRAMES := 14
const ACE_RETURN_DELAY := 8
const ACE_RETURN_TRAVEL := 23
const ACE_RETURN_LANDING := 5
const IDLE_FRAME_END_TICKS := [9, 18, 27, 38, 47, 56, 67, 78]
const IDLE_ATLASES := {
	"0001": preload("res://assets/pokemon/sprites/0001-idle-8dir.png"),
	"0002": preload("res://assets/pokemon/sprites/0002-idle-8dir.png"),
	"0003": preload("res://assets/pokemon/sprites/0003-idle-8dir.png"),
	"0280": preload("res://assets/pokemon/sprites/0280-idle-8dir.png"),
	"0281": preload("res://assets/pokemon/sprites/0281-idle-8dir.png"),
	"0282": preload("res://assets/pokemon/sprites/0282-idle-8dir.png"),
	"0004": preload("res://assets/pokemon/sprites/0004-idle-8dir.png"),
	"0005": preload("res://assets/pokemon/sprites/0005-idle-8dir.png"),
	"0006": preload("res://assets/pokemon/sprites/0006-idle-8dir.png"),
	"0007": preload("res://assets/pokemon/sprites/0007-idle-8dir.png"),
	"0008": preload("res://assets/pokemon/sprites/0008-idle-8dir.png"),
	"0009": preload("res://assets/pokemon/sprites/0009-idle-8dir.png"),
	"0252": preload("res://assets/pokemon/sprites/0252-idle-8dir.png"),
	"0253": preload("res://assets/pokemon/sprites/0253-idle-8dir.png"),
	"0254": preload("res://assets/pokemon/sprites/0254-idle-8dir.png"),
	"0255": preload("res://assets/pokemon/sprites/0255-idle-8dir.png"),
	"0256": preload("res://assets/pokemon/sprites/0256-idle-8dir.png"),
	"0257": preload("res://assets/pokemon/sprites/0257-idle-8dir.png"),
	"0258": preload("res://assets/pokemon/sprites/0258-idle-8dir.png"),
	"0259": preload("res://assets/pokemon/sprites/0259-idle-8dir.png"),
	"0260": preload("res://assets/pokemon/sprites/0260-idle-8dir.png"),
	"0447": preload("res://assets/pokemon/sprites/0447-idle-8dir.png"),
	"0448": preload("res://assets/pokemon/sprites/0448-idle-8dir.png"),
	"0656": preload("res://assets/pokemon/sprites/0656-idle-8dir.png"),
	"0657": preload("res://assets/pokemon/sprites/0657-idle-8dir.png"),
	"0658": preload("res://assets/pokemon/sprites/0658-idle-8dir.png"),
	"0658-ash": preload("res://assets/pokemon/sprites/0658-ash-idle-8dir.png"),
}
const WALK_SUFFIX := {
	254: "-v2", 255: "-v2", 259: "-v2",
}
const ACTION_SUFFIX := {
	255: "-v2", 259: "-v2",
}

var species: Dictionary
var moves: Array[Dictionary] = []
var panel: Array[int] = []
var stages := {"attack": 0, "defense": 0, "special_attack": 0, "special_defense": 0,
	"speed": 0, "accuracy": 0, "evasion": 0}
var hp := 0
var max_stamina := 100.0
var stamina := 100.0
# Record elapsed ticks at speed changes, keeping the unrounded fraction between
# snapshots. Existing pause, interrupt and airborne gates still own the ticks.
class SpeedTimer:
	var base := 0.0
	var total := 0
	var snapshot := 0
	var remaining := 1.0
	var minimum := 0
	var fixed_prefix := 0
	# Optional flat wind-up modifier for Quick Claw / Custap Berry / Lagging Tail.
	# It is fixed when the cast starts and retimed with the same caps on speed changes.
	var windup_mode := ""
	var windup_amount := 0.0
	var windup_cap := 0

	func start(frames: float, multiplier: float, floor_frames := 0, prefix := 0) -> int:
		base = frames
		minimum = floor_frames
		fixed_prefix = prefix
		windup_mode = ""
		windup_amount = 0.0
		windup_cap = 0
		remaining = 1.0
		total = maxi(minimum, ceili(base * multiplier - 1e-9))
		snapshot = total + prefix
		return snapshot

	func start_timed(frames: float, multiplier: float, floor_frames: int, mode: String, amount: float, cap: int) -> int:
		base = frames
		minimum = floor_frames
		fixed_prefix = 0
		windup_mode = mode
		windup_amount = amount
		windup_cap = cap
		remaining = 1.0
		total = timed_total(multiplier)
		snapshot = total
		return snapshot

	func timed_total(multiplier: float) -> int:
		var original := maxf(0.0, base * multiplier)
		var adjusted := original
		if windup_mode == "quick_claw" or windup_mode == "custap":
			adjusted = original - minf(original * windup_amount, float(windup_cap))
			adjusted = maxf(adjusted, minf(original, 6.0))
		elif windup_mode == "lagging":
			adjusted = original + minf(original * windup_amount, float(windup_cap))
		return maxi(minimum, ceili(adjusted - 1e-9))

	func retime(left: int, multiplier: float) -> int:
		if left <= 0 or total == 0 or left > snapshot:
			return left
		var elapsed := snapshot - left
		var fixed := mini(fixed_prefix, elapsed)
		fixed_prefix -= fixed
		remaining -= float(elapsed - fixed) / total
		total = timed_total(multiplier) if not windup_mode.is_empty() else maxi(minimum, ceili(base * multiplier - 1e-9))
		snapshot = fixed_prefix + maxi(1, ceili(remaining * total - 1e-9))
		return snapshot

var windup_multiplier := 1.0
var endlag_multiplier := 1.0
var cooldown_multiplier := 1.0
var break_multiplier := 1.0
var windup_timer := SpeedTimer.new()
var endlag_timer := SpeedTimer.new()
var break_timer := SpeedTimer.new()
var struggle_timer := SpeedTimer.new()
var cooldown_timers: Array[SpeedTimer] = [SpeedTimer.new(), SpeedTimer.new(), SpeedTimer.new(), SpeedTimer.new()]
var move_speed := 144.0
var recovery_multiplier := 1.0
var height := 0.0
var jump_clock := -1
var flight_state := FlightState.GROUNDED
var flight_started := -1
var descent_started := -1
var descent_height := 0.0
var break_left := 0
var break_pose_start := 0
var break_total := 1
var recovery_delay := 0
var facing := Vector2.RIGHT
var cooldowns: Array[int] = [0, 0, 0, 0]
var cooldown_totals: Array[int] = [0, 0, 0, 0]
var pp_left: Array[int] = []
var pp_max: Array[int] = []
var pp_spent: Array[int] = []
var struggle_cooldown := 0
var action_move_override: Dictionary = {}
var action_slot := -1
var action_started := -1
var shuriken_uses := 0
var gold_release_clock := 0
var gold_front_pose := false
var action_cooldown_seconds := 0.0
var action_power_multiplier := 1.0
var earthquake_pose_left := 0
var hydro_recoil_left := 0
var air_cutter_flap_left := 0
var flare_blitz_recoil_left := 0
var windup_left := 0
var recovery_left := 0
# Separate from speed-scaled recovery and move cooldown. Only active battle ticks count.
var recharge_left := 0
var solar_charge := SolarCharge.new()
const SKY_CHARGE_FRAMES := 22
const SKY_READY_FRAMES := 78
const SKY_PEAK := 275.0
var sky_slot := -1
var sky_announced := false
const PHANTOM_ENTER := 18
const PHANTOM_EXIT := 12
var phantom_slot := -1
var phantom_hidden := false
var phantom_phase: StringName = &""
var phantom_anim_start := -1
var phantom_target: Node2D
var phantom_visual_lift := 0.0
var dash_left := 0.0
var lock_dash_pose := LockDashPose.NONE
var lock_dash_style := ""
var lock_dash_started := -1
var lock_dash_strike_frame := -1
var last_move_direction := Vector2.ZERO
var dodge_clock := -1
var ace_return_clock := -1
var ace_return_start := Vector2.ZERO
var ace_return_control := Vector2.ZERO
var ace_return_end := Vector2.ZERO
var attack_direction := Vector2.RIGHT
var hit_flash := 0
var hit_pose_clock := -1
var hit_pose_hold_frames := 2
var break_impact_direction := Vector2.ZERO
var hit_pose_direction := Vector2.ZERO
var hit_pose_mirror := false
var hit_retreat_pending := false
var incoming_hit_direction := Vector2.ZERO
var hit_retreat_direction := Vector2.ZERO
var hit_retreat_left := 0
var hit_retreat_distance := 0.0
var attack_flash := 0
var rock_slide_pose_left := 0
var ko_clock := 0
var walked := 0.0
var moving := false
var idle_tick := 0
var idle: Texture2D
var walk: Texture2D
var jump: Texture2D
var flight: Texture2D
var serperior_art: Dictionary
var starter_art: StarterArt
var released_slot := -1
var ranged_pose_cast: Dictionary = {}
var hit_break_atlas: Texture2D
var rear_jump: Texture2D
var accent: Color
## Native texel vs generic reference-body VFX scales; neither is a hitbox.
var atlas_pixel_scale := ARENA_SPRITE_SCALE
var sprite_scale := ARENA_SPRITE_SCALE
var casts_shadow := true
var native_ability := Abilities.NO_ABILITY
var gas_suppressed := false
var ability_id: int:
	get: return 0 if gas_suppressed else native_ability
	set(value): native_ability = value
var trace_original := -1
var changed_type := ""
var substitute_hp := 0
var roost_grounded := false
var mimic_type := ""
var quark_stat := ""
var booster_active := false
var terrain_speed := 1.0
var battle_types: Array:
	get:
		var types: Array = species.types
		if mimic_type != "" and ability_id == 250:
			types = [mimic_type]
		elif changed_type != "":
			types = [changed_type]
		elif ability_id == Plates.MULTITYPE and species.get("id") == Plates.ARCEUS:
			types = [judgment_type()]
		if not roost_grounded or not types.has("flying"):
			return types
		var grounded_types := types.filter(func(element: String) -> bool: return element != "flying")
		return ["normal"] if grounded_types.is_empty() else grounded_types
var held_item := ""
## Per-battle item history: this presence serial changes on every entry, while
## the latest real consumption event survives switching (Harvest) and lets
## Pickup reject records from a previous stint. Never copied by transform/trace.
var item_presence_serial := 0
var last_item_consumption_event_id := 0
var battle_nature: StringName = &"hardy"
var item_clock := 0
var choice_lock_slot := -1
var choice_lock_move := ""
var choice_lock_item := ""
var metronome_slot := -1
var metronome_tier := 0
var metronome_move := ""
var micle_ready := false
## In-stint Focus Energy from Lansat Berry (independent of item slot/stat stages).
var focus_energy_active := false
var focus_energy_bonus := 0
var balloon_popped := false
var item_swap_request := ""
var item_swap_source = null
var item_swap_deferred := false
var bind_band_active := false
var bind_grip_active := false
var bound_frames := 0
var orb_first_done := false
var metronome_cast_open := false
var metronome_open_cast_id := 0
var windup_item_notice := ""
var windup_item_until := -1
var battle_gender := ""
var battle_level := 100
var condition_frames := 0
var bad_dreams_clock := 0
var item_block_reason := ""
var major := ""
var major_age := 0
var effects := {}
var pulses := {}
var toxic := 1
var control_guard := 0
var flinch_guard := 0
var fail_left := 0
var bind_slow := 0
var bind_position := Vector2.ZERO
var last_move := ""
var sealed_move := ""
var encore_move := ""
var imprisoned: Array[String] = []
var flash_fire_active := false
var unburden_active := false
var bond_triggered := false
var last_release_frame := -10000
var pending_cast: Dictionary = {}
# Tempo ability state. Slow Start counts simulation frames while the holder is
# an active field participant; Truant's rest is an absolute simulated deadline.
var slow_start_epoch := -1
var slow_start_applied := false
var slow_start_started_notice := false
var slow_start_end_notified := false
var truant_until := -1
# Presentation altitude belongs to the cast. Release/cancel clears it without touching jump,
# flight, groundedness, stamina, or the height used by hit detection.
const BRAVE_BIRD_PEAK := 208.0
var sky_lift: float:
	get: return float(pending_cast.get("sky_lift", 0.0))
var sky_morph: float:
	get: return float(pending_cast.get("sky_morph", 0.0))
var sky_dive: float:
	get: return float(pending_cast.get("sky_dive", 0.0))
var brave_bird_lift: float:
	get: return float(pending_cast.get("brave_lift", 0.0))
var brave_bird_morph: float:
	get: return float(pending_cast.get("brave_morph", 0.0))
var brave_bird_dive: float:
	get: return float(pending_cast.get("brave_dive", 0.0))
var dragon_rush_lift: float:
	get: return float(pending_cast.get("dragon_lift", 0.0))
var dragon_rush_dive: float:
	get: return float(pending_cast.get("dragon_dive", 0.0))
var dragon_rush_morph: float:
	get:
		if not pending_cast.has("dragon_lift"):
			return 0.0
		if lock_dash_pose == LockDashPose.WINDUP:
			return smoothstep(0.42, 0.80, dragon_rush_lift / DRAGON_RUSH_PEAK)
		return 1.0 - smoothstep(0.75, 1.0, dragon_rush_dive)
var last_release_cast: Dictionary = {}
var active_passive := false
var visual := Sprite2D.new()
var frame := AtlasTexture.new()
var ambush_shadow := ShaderMaterial.new()


func configure(entry: Dictionary, stats: Array[int], loadout: Array[Dictionary], team: Color) -> void:
	accent = team
	_set_form(entry, stats, loadout)
	reset_pp()
	hp = panel[0]
	stamina = max_stamina
	frame.filter_clip = true
	visual.texture = frame
	visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visual.centered = false
	ambush_shadow.shader = AMBUSH_SHADER
	add_child(visual)
	refresh_pose()


func change_form(entry: Dictionary, stats: Array[int], loadout: Array[Dictionary]) -> void:
	var previous_moves := moves
	var previous_pp := pp_left.duplicate()
	_set_form(entry, stats, loadout)
	pp_left.resize(moves.size())
	pp_max.resize(moves.size())
	pp_spent.resize(moves.size())
	for slot in range(moves.size()):
		pp_max[slot] = int(moves[slot].get("pp", 0))
		if slot < previous_moves.size() and previous_moves[slot].name == moves[slot].name:
			pp_left[slot] = mini(pp_max[slot], previous_pp[slot])
		else:
			pp_left[slot] = maxi(0, pp_max[slot] - int(pp_spent[slot]))
	hp = mini(hp, panel[0])
	stamina = minf(stamina, max_stamina)
	idle_tick = 0


func _set_form(entry: Dictionary, stats: Array[int], loadout: Array[Dictionary]) -> void:
	species = entry
	changed_type = ""
	ability_id = Abilities.slots_for(entry).default
	panel = [
		roundi(stats[0] * BATTLE_HP_MULTIPLIER),
		roundi(stats[1] * BATTLE_ATTACK_MULTIPLIER),
		roundi(stats[2] * BATTLE_DEFENSE_MULTIPLIER),
		roundi(stats[3] * BATTLE_ATTACK_MULTIPLIER),
		roundi(stats[4] * BATTLE_DEFENSE_MULTIPLIER),
		stats[5],
	]
	moves = loadout
	action_move_override = {}
	refresh_speed()
	max_stamina = BATTLE_STAMINA_MULTIPLIER * roundf(100.0 + 30.0 * bias(stats[0], 160)
		+ 20.0 * bias(stats[2], 100) + 20.0 * bias(stats[4], 100))
	var id: int = species.id
	var stem: String = entry.get("asset_stem", "%04d" % id)
	starter_art = null
	serperior_art.clear()
	released_slot = -1
	ranged_pose_cast = {}
	var calibrated := BodyScale.resolve(entry, ARENA_SPRITE_SCALE)
	atlas_pixel_scale = calibrated.x
	sprite_scale = calibrated.y
	if id == 497:
		var palette := "shiny" if stem == "0497-shiny" else "normal"
		for clip: String in ["idle", "walk", "hop", "hurt", "sleep", "charge", "rotate",
				"attack", "swing", "double", "shoot", "strike"]:
			serperior_art[clip] = load("res://assets/pokemon/sprites/0497-pmd/%s/%s.png" % [palette, clip])
		idle = serperior_art.idle
		walk = serperior_art.walk
		jump = serperior_art.hop
		hit_break_atlas = serperior_art.hurt
		rear_jump = null
		flight = null
		return
	starter_art = StarterArt.from_stem(stem) as StarterArt
	if starter_art != null:
		idle = starter_art.clips.idle.texture
		walk = starter_art.clips.walk.texture
		jump = starter_art.clips.hop.texture
		hit_break_atlas = starter_art.clips.hurt.texture
		rear_jump = null
		var flight_clip: StarterArt.Clip = starter_art.clips.get("flight")
		flight = flight_clip.texture if flight_clip != null else null
		return
	var path := "res://assets/pokemon/sprites/" + stem
	idle = IDLE_ATLASES.get(stem)
	walk = load(path + "-walk-8dir" + WALK_SUFFIX.get(id, "") + ".png")
	var action_suffix: String = ACTION_SUFFIX.get(id, "")
	var can_fly: bool = species.get("can_fly", false)
	jump = null if can_fly else load(path + "-jump-se" + action_suffix + ".png")
	rear_jump = load(path + "-jump-back.png") if entry.get("rear_jump", false) else null
	flight = load(path + "-fly-4dir.png") if can_fly else null
	hit_break_atlas = load(path + "-guard-break-sw" + action_suffix + ".png")


## Explicit mouth sockets are pixel coordinates in species art; fallback sockets follow body height.
func visual_socket(key: String, fallback: Vector2) -> Vector2:
	return Vector2(species[key]) * atlas_pixel_scale if species.has(key) else fallback * sprite_scale


func _facing_row() -> int:
	return posmod(roundi(facing.angle() / (PI / 4.0)) - 2, 8)


func _flight_row() -> int:
	if absf(facing.x) > absf(facing.y):
		return 3 if facing.x > 0.0 else 2
	return 1 if facing.y > 0.0 else 0


func _air_cutter_flap_cel() -> int:
	return 2 + floori(float(AIR_CUTTER_FLAP_TICKS - air_cutter_flap_left) / 2.0)


func _charging_air_cutter() -> bool:
	return action_slot >= 0 and (move_at(action_slot).has("air_cutter_frames") or move_at(action_slot).get("volley_fx") in ["gust","air_slash"])


func effective_attack(stat: String, ignore_stages := false, crit := false) -> int:
	var value := staged_stat(stat,ignore_stages,false,crit)
	if stat == "attack":
		if ability_id in [37,74]: value = value * 2
		elif ability_id == 55: value = floori(value * 1.5)
		if slow_start_applied:
			value = Tempo.half_stat(value)
	return value


func staged_stat(stat: String, ignore_stages := false, bypass_passive := false, crit := false) -> int:
	var base := float(panel[STAT_PANEL_INDEX[stat]])
	var stage: int = 0 if ignore_stages else stages[stat]
	if crit and not ignore_stages:
		# Critical hits ignore only the attacker's negative offensive stages and
		# the defender's positive defensive stages; positive offense / negative
		# defense remain. Unaware-style ignores stay ignored.
		if stat in ["attack", "special_attack"]:
			stage = maxi(0, stage)
		elif stat in ["defense", "special_defense"]:
			stage = mini(0, stage)
	var adjusted := base * (2 + stage) / 2.0 if stage >= 0 else base * 2.0 / (2 - stage)
	var value := maxi(1, floori(adjusted))
	if not bypass_passive and major != "":
		var multiplier := 1.0
		if ability_id == 62 and stat == "attack":
			multiplier = 1.5
		elif ability_id == 63 and stat == "defense":
			multiplier = 1.5
		elif ability_id == 137 and stat == "attack" and major in ["中毒","剧毒"]:
			multiplier = 1.5
		elif ability_id == 138 and stat == "special_attack" and major == "灼伤":
			multiplier = 1.5
		if multiplier != 1.0:
			return floori(value * multiplier)
	return value


func change_attack_stage(stat: String, amount: int) -> int:
	if not stages.has(stat):
		return 0
	var before: int = stages[stat]
	var after := clampi(before + amount, -ATTACK_STAGE_LIMIT, ATTACK_STAGE_LIMIT)
	stages[stat] = after
	return after - before


func clear_phantom() -> void:
	phantom_slot = -1
	phantom_hidden = false
	phantom_phase = &""
	phantom_target = null


func clear_sky_attack() -> void:
	sky_slot = -1
	sky_announced = false


func reset_pp(copied := false) -> void:
	solar_charge.clear()
	clear_sky_attack()
	clear_phantom()
	pp_left.clear()
	pp_max.clear()
	pp_spent.clear()
	struggle_cooldown = 0
	for move in moves:
		var maximum := int(move.get("pp", 0))
		if copied:
			maximum = mini(5, maximum)
		pp_max.append(maximum)
		pp_left.append(maximum)
		pp_spent.append(0)


func has_pp(slot: int) -> bool:
	return slot >= 0 and slot < pp_left.size() and pp_left[slot] > 0


func needs_struggle() -> bool:
	return not pp_left.is_empty() and not pp_left.any(func(points: int) -> bool: return points > 0)


func spend_pp(slot: int, amount := 1) -> void:
	var spent := mini(pp_left[slot], amount)
	pp_left[slot] -= spent
	pp_spent[slot] += spent
	# Spite can consume the last PP while the player waits for a second press.
	if solar_charge.slot == slot and not has_pp(slot):
		solar_charge.clear()
	if sky_slot == slot and not has_pp(slot):
		clear_sky_attack()


func judgment_type() -> String:
	if not Abilities.item_effects_enabled(ability_id):
		return "normal"
	return Plates.element(HeldItems.canonical_name(held_item))


func equipped_move(slot: int) -> Dictionary:
	var move := moves[slot]
	# Roster.loadout shares move dictionaries between fighters. A cast must
	# keep its own typing even when the caster transforms or leaves the arena.
	if move.get("official_move_id") == Plates.JUDGMENT:
		var element := judgment_type()
		if element != move.type:
			move = move.duplicate()
			move.type = element
	return move


func move_at(slot: int) -> Dictionary:
	return equipped_move(slot) if action_move_override.is_empty() else action_move_override


func refresh_speed() -> void:
	var ratio := maxf(1.0, panel[5]) / REFERENCE_SPEED
	move_speed = clampf(144.0 * pow(ratio, 0.30), 72.0, 324.0)
	windup_multiplier = clampf(pow(ratio, -0.12), 0.70, 1.40)
	endlag_multiplier = clampf(pow(ratio, -0.18), 0.60, 1.50)
	cooldown_multiplier = clampf(pow(ratio, -0.15), 0.65, 1.50)
	recovery_multiplier = clampf(pow(ratio, 0.18), 0.60, 1.60)
	break_multiplier = clampf(pow(ratio, -0.18), 0.60, 1.60)
	if action_slot >= 0:
		windup_left = windup_timer.retime(windup_left, windup_multiplier)
		for key in ["sky_windup", "brave_windup", "dragon_windup"]:
			if pending_cast.has(key):
				pending_cast[key] = windup_timer.total
	recovery_left = endlag_timer.retime(recovery_left, endlag_multiplier)
	struggle_cooldown = struggle_timer.retime(struggle_cooldown, cooldown_multiplier)
	for slot in range(cooldowns.size()):
		var timer := cooldown_timers[slot]
		if cooldowns[slot] > 0 and timer.total > 0:
			cooldowns[slot] = timer.retime(cooldowns[slot], cooldown_multiplier)
			cooldown_totals[slot] = timer.total
	if break_left > 0 and break_timer.total > 0:
		break_left = break_timer.retime(break_left, break_multiplier)
		if break_pose_start > 0:
			break_pose_start = roundi(float(break_pose_start) * break_timer.total / break_total)
		break_total = break_timer.total


static func bias(value: float, reference: float) -> float:
	return (value - reference) / (value + reference)


func charging_gold() -> bool:
	return action_slot >= 0 and move_at(action_slot).get("gold_shuriken", false)


func grounded() -> bool:
	if effects.has("扎根"):
		return true
	if HeldItems.grounds_holder(self):
		return true
	if HeldItems.levitates_holder(self):
		return false
	return not flight_active() and is_zero_approx(height)


func flight_active() -> bool:
	return flight_state != FlightState.GROUNDED


func height_action_active() -> bool:
	return jump_clock >= 0 or flight_active()


const GROUNDED_ONLY_STATUS := ["splash", "ingrain"]

func can_start_move_at_height(move: Dictionary) -> bool:
	if not height_action_active():
		return true
	if move.get("aerial", false):
		return true
	if not flight_active():
		return false
	if move.get("flight_dash", false):
		return true
	# 可飞行形态在飞行状态中可使用不依赖地面的招式；跳跃中的非飞行形态
	# 仍只允许 aerial，依赖地面的招式继续按原限制拦截。
	return species.get("can_fly", false) and is_flight_compatible(move)


func is_flight_compatible(move: Dictionary) -> bool:
	if move.get("flight_incompatible", false) or move.get("grounded_only", false):
		return false
	if move.get("aerial", false) or move.get("flight_dash", false):
		return true
	if move.has("slam_leap") or String(move.get("kind", "")) == "ground":
		return false
	if String(move.get("type", "")) == "ground":
		return false
	if String(move.get("status_effect", "")) in GROUNDED_ONLY_STATUS:
		return false
	return true


func is_flight_dashing() -> bool:
	return flight_active() and lock_dash_pose == LockDashPose.DASH and action_slot >= 0 and (
		move_at(action_slot).get("flight_dash", false))


func can_start_height_action() -> bool:
	return not effects.has("扎根") and not height_action_active() and stamina > (0.0 if species.get("can_fly", false) else HEIGHT_ACTION_STAMINA)


func start_height_action(frame_number: int) -> void:
	if species.get("can_fly", false) and not HeldItems.grounds_holder(self):
		flight_state = FlightState.FLYING
		flight_started = frame_number
	else:
		spend(HEIGHT_ACTION_STAMINA)
		jump_clock = 0


func begin_descent(frame_number: int) -> void:
	flight_state = FlightState.DESCENDING
	descent_started = frame_number
	descent_height = height


func can_act() -> bool:
	return (hp > 0 and break_left == 0 and action_slot < 0 and recovery_left == 0 and recharge_left == 0
		and dodge_clock < 0 and ace_return_clock < 0)


func has_locked_dash_armor() -> bool:
	return phantom_phase == &"" and pending_cast.get("sky_phase") != &"charge" and action_slot >= 0 and (
		not move_at(action_slot).get("no_dash_armor", false) and
		lock_dash_pose in [LockDashPose.WINDUP, LockDashPose.DASH, LockDashPose.CLOSE])


func has_boundary_dash() -> bool:
	return action_slot >= 0 and move_at(action_slot).get("dash_to_boundary", false)


func dodge_invulnerable() -> bool:
	return dodge_clock >= DODGE_INVULNERABLE_START and dodge_clock < DODGE_MOVE_FRAMES


func ace_return_flying() -> bool:
	return ace_return_clock >= ACE_RETURN_DELAY and ace_return_clock < ACE_RETURN_DELAY + ACE_RETURN_TRAVEL


func spend(amount: float) -> void:
	stamina = maxf(0.0, stamina - amount)
	recovery_delay = 36


func react_to_hit(toward_impact: Vector2) -> void:
	hit_flash = 11
	incoming_hit_direction = toward_impact.normalized()
	hit_retreat_pending = true
	if hit_retreat_left == 0 and break_left == 0:
		_face_hit(incoming_hit_direction)


func begin_hit_retreat() -> void:
	hit_retreat_pending = false
	if hp > 0 and break_left == 0:
		_face_hit(incoming_hit_direction)


func _face_hit(direction: Vector2) -> void:
	hit_pose_direction = direction
	var horizontal := hit_pose_direction.x
	hit_pose_mirror = (facing.x if absf(horizontal) < 0.01 else horizontal) > 0.0


func tick_status(movement_locked := false) -> void:
	struggle_cooldown = maxi(0, struggle_cooldown - 1)
	hit_flash = maxi(0, hit_flash - 1)
	attack_flash = maxi(0, attack_flash - 1)
	rock_slide_pose_left = maxi(0, rock_slide_pose_left - 1)
	earthquake_pose_left = maxi(0, earthquake_pose_left - 1)
	hydro_recoil_left = maxi(0, hydro_recoil_left - 1)
	air_cutter_flap_left = maxi(0, air_cutter_flap_left - 1)
	flare_blitz_recoil_left = maxi(0, flare_blitz_recoil_left - 1)
	gold_release_clock = maxi(0, gold_release_clock - 1)
	if lock_dash_pose == LockDashPose.STRIKE and attack_flash == 0:
		lock_dash_pose = LockDashPose.NONE
	if dodge_clock >= 0:
		dodge_clock += 1
		if dodge_clock >= DODGE_TOTAL_FRAMES:
			dodge_clock = -1
	if ace_return_clock >= 0 and not movement_locked:
		ace_return_clock += 1
		if ace_return_clock >= ACE_RETURN_DELAY + ACE_RETURN_TRAVEL + ACE_RETURN_LANDING:
			ace_return_clock = -1
	if hit_pose_clock >= 0:
		hit_pose_clock += 1
		if hit_pose_clock >= HIT_POSE_END:
			hit_pose_clock = -1
	for slot in range(cooldowns.size()):
		cooldowns[slot] = maxi(0, cooldowns[slot] - 1)
	recovery_left = maxi(0, recovery_left - 1)
	recharge_left = maxi(0, recharge_left - 1) if hp > 0 else 0
	recovery_delay = maxi(0, recovery_delay - 1)


func update_sky_attack_flight(frame_number: int, remaining: float, close_frames: int) -> void:
	if pending_cast.get("sky_phase") != &"dive":
		return
	match lock_dash_pose:
		LockDashPose.WINDUP:
			var u := 1.0 - clampf(float(windup_left) / maxi(1, int(pending_cast.get("sky_windup",1))),0.0,1.0)
			pending_cast["sky_lift"] = SKY_PEAK * smoothstep(0.05,0.72,u)
			pending_cast["sky_morph"] = smoothstep(0.25,0.87,u)
		LockDashPose.DASH:
			var slide := lerpf(127.0, SKY_PEAK, smoothstep(12.0,420.0,remaining))
			pending_cast["sky_lift"] = move_toward(sky_lift,slide,13.0)
			pending_cast["sky_morph"] = 1.0
			pending_cast["sky_dive"] = lerpf(0.21,0.75,1.0-smoothstep(0.0,480.0,remaining))
		LockDashPose.CLOSE:
			if not pending_cast.has("sky_origin"):
				pending_cast["sky_origin"] = sky_lift
			var dive := 1.0 - clampf(float(lock_dash_strike_frame - frame_number) / maxi(1, close_frames), 0.0,1.0)
			pending_cast["sky_dive"] = lerpf(0.70,1.0,dive)
			pending_cast["sky_lift"] = float(pending_cast.sky_origin) * (1.0 - pow(dive,1.55))
			pending_cast["sky_morph"] = 1.0 - smoothstep(0.80,1.0,dive)


func update_brave_bird_flight(frame_number: int, remaining: float, close_frames: int) -> void:
	# The actual locked dash still owns motion and height tests. These three fields live
	# on this cast only, so a whiff, switch, interruption or KO clears the morph.
	match lock_dash_pose:
		LockDashPose.WINDUP:
			var u := 1.0 - clampf(float(windup_left) / maxi(1, int(pending_cast.get("brave_windup", 1))), 0.0, 1.0)
			pending_cast["brave_lift"] = BRAVE_BIRD_PEAK * smoothstep(0.07, 0.73, u)
			pending_cast["brave_morph"] = smoothstep(0.42, 0.90, u)
		LockDashPose.DASH:
			var glide := lerpf(89.0, BRAVE_BIRD_PEAK, smoothstep(0.0, 310.0, remaining))
			pending_cast["brave_lift"] = move_toward(brave_bird_lift, glide, 9.0)
			pending_cast["brave_morph"] = 1.0
			pending_cast["brave_dive"] = (1.0 - smoothstep(0.0, 230.0, remaining)) * 0.56
		LockDashPose.CLOSE:
			if not pending_cast.has("brave_dive_origin"):
				pending_cast["brave_dive_origin"] = brave_bird_lift
			var left := float(lock_dash_strike_frame - frame_number) / maxi(1, close_frames)
			var dive := 1.0 - clampf(left, 0.0, 1.0)
			pending_cast["brave_lift"] = float(pending_cast.brave_dive_origin) * (1.0 - pow(dive, 1.9))
			pending_cast["brave_dive"] = lerpf(0.56, 1.0, dive)
			# Wait until touchdown to reveal the body, then blend in the existing strike pose.
			pending_cast["brave_morph"] = 1.0 - smoothstep(0.76, 1.0, dive)


func update_dragon_rush_lift(frame_number: int, remaining: float, close_frames: int) -> void:
	match lock_dash_pose:
		LockDashPose.WINDUP:
			var progress := 1.0 - float(windup_left) / maxi(1, int(pending_cast.dragon_windup))
			pending_cast["dragon_lift"] = DRAGON_RUSH_PEAK * smoothstep(0.07, 0.85, progress)
		LockDashPose.DASH:
			# Cap descent speed so an adjacent target still gets a full-height plunge.
			var glide := lerpf(92.0, DRAGON_RUSH_PEAK, smoothstep(0.0, 300.0, remaining))
			pending_cast["dragon_lift"] = move_toward(dragon_rush_lift, glide, 6.0)
		LockDashPose.CLOSE:
			if not pending_cast.has("dive_start"):
				pending_cast["dive_start"] = dragon_rush_lift
			var left := float(lock_dash_strike_frame - frame_number) / maxi(1, close_frames)
			var dive := 1.0 - clampf(left, 0.0, 1.0)
			pending_cast["dragon_dive"] = dive
			pending_cast["dragon_lift"] = float(pending_cast.dive_start) * (1.0 - dive * dive)


func update_height(frame_number: int) -> void:
	if flight_state == FlightState.FLYING and HeldItems.grounds_holder(self):
		begin_descent(frame_number)
	if flight_state == FlightState.FLYING:
		if not is_flight_dashing():
			height = move_toward(height, FLIGHT_HEIGHT, FLIGHT_HEIGHT / FLIGHT_TAKEOFF_FRAMES)
		return
	if flight_state == FlightState.DESCENDING:
		var elapsed := frame_number - descent_started
		height = descent_height * (1.0 - minf(1.0, float(elapsed) / FLIGHT_DESCENT_FRAMES))
		if elapsed >= FLIGHT_DESCENT_FRAMES:
			flight_state = FlightState.GROUNDED
			# Touchdown also advances the ongoing break timer.
			break_pose_start = maxi(0, break_left - 1)
		return
	if jump_clock == -1:
		return
	jump_clock += 1
	if jump_clock >= JUMP_FRAMES:
		jump_clock = -1
		height = 0.0
		return
	var airborne := clampf((jump_clock - JUMP_TAKEOFF_FRAMES) / 27.0, 0.0, 1.0)
	height = 4.0 * JUMP_PEAK_HEIGHT * airborne * (1.0 - airborne)


func finish_frame(was_broken: bool, took_hit: bool, frame_number := -1, holding_clash := false,
		cast_direction := Vector2.ZERO) -> void:
	if hp <= 0:
		dodge_clock = -1
		ace_return_clock = -1
		hit_pose_clock = -1
		if not flight_active():
			ko_clock += 1
	elif was_broken:
		if break_left > 1 or grounded():
			break_left -= 1
		stamina = max_stamina * (1.0 - float(break_left) / break_total)
	elif is_zero_approx(stamina):
		# A locked dash resolves before a stamina break can stop movement.
		if not has_locked_dash_armor():
			break_total = break_timer.start(87.0, break_multiplier)
			break_left = break_total
			break_pose_start = 0
			dodge_clock = -1
			ace_return_clock = -1
			hit_pose_clock = -1
	elif grounded() and recovery_delay == 0 and not took_hit:
		stamina = minf(max_stamina, stamina + 20.0 * recovery_multiplier / 60.0)
	if flight_state == FlightState.FLYING and (hp <= 0 or is_zero_approx(stamina)):
		begin_descent(frame_number)
	refresh_pose(frame_number, holding_clash, cast_direction)
	if idle != null:
		idle_tick = (idle_tick + 1) % int(IDLE_FRAME_END_TICKS.back()) if frame.atlas == idle else 0


func _serperior_pose(frame_number: int, holding_clash: bool) -> Dictionary:
	var clip := "idle"
	var progress := 0.0
	var row := _facing_row()
	if hp <= 0 or major == "睡眠":
		clip = "sleep"
		row = 0
		progress = fmod(float(ko_clock if hp <= 0 else frame_number), 65.0) / 65.0
	elif break_left > 0 or hit_pose_clock >= 0:
		clip = "hurt"
		if not hit_pose_direction.is_zero_approx():
			row = posmod(roundi(hit_pose_direction.angle() / (PI / 4.0)) - 2, 8)
		var fallen := break_left > 0 and break_total - break_left >= HIT_RAISE_END
		progress = 0.75 if fallen or hit_pose_clock >= HIT_RAISE_END else 0.0
	elif dodge_clock >= 0:
		# Twirl is an alias of Rotate in SpriteCollab's manifest.
		clip = "charge" if dodge_clock < DODGE_MOVE_FRAMES else "rotate"
		progress = float(dodge_clock) / DODGE_MOVE_FRAMES if clip == "charge" else (
			float(dodge_clock - DODGE_MOVE_FRAMES) / (DODGE_TOTAL_FRAMES - DODGE_MOVE_FRAMES))
	elif holding_clash:
		clip = "double"
		progress = float(posmod(frame_number, 36)) / 36.0
	elif action_slot >= 0 or (attack_flash > 0 and released_slot >= 0):
		var slot := action_slot if action_slot >= 0 else released_slot
		var move_id: String = species.moves[slot]
		clip = {"tackle": "attack", "vine_whip": "swing",
			"seed_bomb": "shoot", "leaf_storm": "strike"}[move_id]
		var impact: int = {"attack": 3, "swing": 5, "shoot": 2, "strike": 1}[clip]
		var count: int = serperior_art[clip].get_width() / CELL
		var age := maxi(0, frame_number - action_started)
		if action_slot >= 0:
			progress = float(impact) * age / maxf(1.0, age + windup_left) / count
		else:
			progress = (float(impact) + (count - impact) * (9.0 - attack_flash) / 9.0) / count
	elif jump_clock >= 0:
		clip = "hop"
		progress = float(jump_clock) / JUMP_FRAMES
	elif moving:
		clip = "walk"
		progress = fmod(walked, 64.0) / 64.0
	else:
		progress = float(IDLE_FRAME_END_TICKS.bsearch(idle_tick, false)) / 8.0
	var atlas: Texture2D = serperior_art[clip]
	var columns := atlas.get_width() / CELL
	return {"atlas": atlas, "columns": columns,
		"index": row * columns + clampi(floori(progress * columns + 0.0001), 0, columns - 1)}


func _starter_action_role(slot: int) -> String:
	var move := moves[slot]
	if move.kind == "ground":
		return "ground"
	if move.category == "status":
		return "special"
	if move.kind in ["projectile", "homing"] or move.has("wave_speed"):
		return "special" if move.category == "special" else "ranged"
	var move_id: String = species.moves[slot]
	if move_id in ["low_sweep", "blaze_kick", "double_kick"]:
		return "kick"
	if move_id in ["vine_whip", "power_whip", "leaf_blade", "night_slash", "x_scissor", "metal_claw", "aerial_ace", "aqua_tail", "cross_poison", "flail"]:
		return "swing"
	return "melee"


func _starter_pose(frame_number: int, holding_clash: bool) -> Dictionary:
	var role := "idle"
	var fraction := 0.0
	var row := _facing_row()
	var attacking := false
	if hp <= 0:
		role = "down"
		fraction = minf(1.0, float(ko_clock) / 24.0)
	elif major == "睡眠":
		var down := starter_art.clips["down"]
		if down.texture.resource_path.ends_with("/combat-sleep.png"):
			role = "down"
			fraction = fposmod(float(frame_number),down.end_ticks[-1]) / down.end_ticks[-1]
		else:
			role = "hurt"
			fraction = 0.75
	elif break_left > 0 or hit_pose_clock >= 0:
		role = "hurt"
		if not hit_pose_direction.is_zero_approx():
			row = posmod(roundi(hit_pose_direction.angle() / (PI / 4.0)) - 2, 8)
		var elapsed := break_total - break_left if break_left > 0 else hit_pose_clock
		fraction = minf(1.0, float(elapsed) / HIT_POSE_END)
	elif dodge_clock >= 0:
		role = "dash" if dodge_clock < DODGE_MOVE_FRAMES else "dodge"
		fraction = (float(dodge_clock) / DODGE_MOVE_FRAMES if role == "dash" else
			float(dodge_clock - DODGE_MOVE_FRAMES) / (DODGE_TOTAL_FRAMES - DODGE_MOVE_FRAMES))
	elif holding_clash:
		role = "clash"
		fraction = float(posmod(frame_number, 36)) / 36.0
	elif action_slot >= 0 or (attack_flash > 0 and released_slot >= 0):
		if action_slot >= 0 and lock_dash_pose == LockDashPose.DASH:
			role = "dash"
			fraction = fposmod(walked, 64.0) / 64.0
		else:
			role = _starter_action_role(action_slot if action_slot >= 0 else released_slot)
			attacking = true
			var age := maxi(0, frame_number - action_started)
			fraction = (float(age) / maxf(1.0, age + windup_left) if action_slot >= 0 else
				(9.0 - attack_flash) / 9.0)
	elif flight_active() and starter_art.clips.has("flight"):
		role = "flight"
		var flight_clip: StarterArt.Clip = starter_art.clips["flight"]
		var flight_period := flight_clip.end_ticks[-1]
		var flight_tick := posmod(frame_number - flight_started, flight_period)
		fraction = float(flight_tick) / float(flight_period)
	elif jump_clock >= 0:
		role = "hop"
		fraction = float(jump_clock) / JUMP_FRAMES
	elif moving:
		role = "walk"
		fraction = fposmod(walked, 64.0) / 64.0
	else:
		fraction = float(IDLE_FRAME_END_TICKS.bsearch(idle_tick, false)) / 8.0
	var clip: StarterArt.Clip = starter_art.clips[role]
	var columns := clip.end_ticks.size()
	var column := clip.frame_at(fraction)
	if attacking:
		column = clip.windup_at(fraction) if action_slot >= 0 else clip.release_at(fraction)
	return {"atlas": clip.texture, "columns": columns, "index": row * columns + column}


func refresh_pose(frame_number := -1, holding_clash := false, cast_direction := Vector2.ZERO) -> void:
	casts_shadow = true
	var index := 0
	var columns := 4
	var art := walk
	var mirror := false
	var pose_offset := Vector2.ZERO
	var pose_squash := 1.0
	var shadow := false
	var ash_move := {}
	if species.get("asset_stem") == "0658-ash":
		if action_slot >= 0:
			ash_move = move_at(action_slot)
		elif attack_flash > 0 and released_slot >= 0:
			ash_move = move_at(released_slot)
	var ash_kind: String = ash_move.get("kind", "")
	var ash_ranged := ash_kind in ["projectile", "homing"] or ash_move.has("wave_speed")
	if starter_art != null:
		var pose := _starter_pose(frame_number, holding_clash)
		art = pose.atlas
		columns = pose.columns
		index = pose.index
		shadow = lock_dash_style == "ambush" and lock_dash_pose == LockDashPose.DASH
	elif not serperior_art.is_empty():
		var pose := _serperior_pose(frame_number, holding_clash)
		art = pose.atlas
		columns = pose.columns
		index = pose.index
	elif major == "睡眠" and hp > 0:
		art = hit_break_atlas
		index = 6
		mirror = facing.x > 0.0
	elif flight_active() and hit_pose_clock < 0:
		art = flight
		columns = FLIGHT_FRAME_END_TICKS.size()
		var tick := maxi(0, frame_number - flight_started) % int(FLIGHT_FRAME_END_TICKS.back())
		var column := FLIGHT_FRAME_END_TICKS.bsearch(tick, false)
		if _charging_air_cutter() and windup_left <= 6:
			column = 0 if windup_left > 3 else 1
		elif air_cutter_flap_left > 0:
			column = _air_cutter_flap_cel()
		index = _flight_row() * columns + column
	elif hp <= 0 or break_left > 0:
		art = hit_break_atlas
		mirror = facing.x > 0.0 if hit_pose_direction.is_zero_approx() else hit_pose_mirror
		if hp <= 0:
			index = mini(6, 3 + floori(ko_clock / 5.0))
		else:
			var pose_duration := break_pose_start if break_pose_start > 0 else break_total
			index = mini(11, 3 + floori(9.0 * (1.0 - float(break_left) / pose_duration)))
	elif dodge_clock >= 0:
		var row := _facing_row()
		index = row * columns
		if dodge_clock < DODGE_MOVE_FRAMES:
			index += 1 if dodge_clock < 4 else 3
			pose_squash = 0.79
		else:
			pose_squash = lerpf(0.82, 1.0, float(dodge_clock - DODGE_MOVE_FRAMES + 1) /
				(DODGE_TOTAL_FRAMES - DODGE_MOVE_FRAMES))
	elif hit_pose_clock >= 0:
		art = hit_break_atlas
		mirror = hit_pose_mirror
		if hit_pose_clock >= HIT_BRACE_END:
			index = 2
		elif hit_pose_clock >= HIT_RAISE_END:
			index = 1

	elif charging_gold() or gold_release_clock > 0:
		if gold_front_pose:
			art = GoldenShurikenPose.FRAMES
			columns = GoldenShurikenPose.COLUMNS
			var age := maxi(0, frame_number - action_started)
			var progress := float(age) / maxf(1.0, age + windup_left)
			index = GoldenShurikenPose.frame_index(progress, gold_release_clock if not charging_gold() else 0)
		else:
			index = _facing_row() * columns
			pose_squash = 0.87 if charging_gold() else 0.94
	elif (ash_ranged and action_slot >= 0) or (action_slot < 0 and not cast_direction.is_zero_approx()
			and (ash_ranged or ash_move.is_empty())):
		art = ASH_CASTING_POSES
		columns = 1
		var direction := facing if action_slot >= 0 else cast_direction
		if absf(direction.x) > absf(direction.y):
			mirror = direction.x > 0.0
		elif direction.y < 0.0:
			index = 1
	elif not ash_move.is_empty() and not ash_ranged:
		if ash_kind == "dash" and not holding_clash:
			art = ASH_ATTACK_POSES
			columns = 1
			if absf(facing.x) > absf(facing.y):
				index = 1
				mirror = facing.x > 0.0
			elif facing.y < 0.0:
				index = 2
			shadow = action_slot >= 0 and lock_dash_style == "ambush" and lock_dash_pose == LockDashPose.DASH
		else:
			art = ASH_MELEE_ATLAS if ash_kind in ["dash", "melee"] else ASH_RANGED_ATLAS
			columns = 6
			var column := mini(5, 3 + (9 - attack_flash) / 3)
			if action_slot >= 0:
				var age := maxi(0, frame_number - action_started)
				var progress := float(age) / maxf(1.0, age + windup_left)
				column = mini(2, floori(progress * 3.0))
			index = _facing_row() * columns + column
	elif _charging_air_cutter():
		var age := maxf(0.0, float(frame_number - action_started))
		var progress := age / maxf(1.0, age + windup_left)
		index = _facing_row() * columns + 1
		pose_squash = lerpf(1.0, 0.85, progress)
	elif air_cutter_flap_left > 0 and flight != null:
		art = flight
		columns = FLIGHT_FRAME_END_TICKS.size()
		index = _flight_row() * columns + _air_cutter_flap_cel()
		pose_squash = 0.96
	elif hydro_recoil_left > 0 or (action_slot >= 0 and move_at(action_slot).get("hydro_pump", false)):
		index = _facing_row() * columns + (3 if hydro_recoil_left > 0 else 1)
		if hydro_recoil_left > 0:
			var kick := float(hydro_recoil_left) / 10.0
			pose_offset = -attack_direction * 18.0 * kick - ArenaArt.visual_lift(6.0 * kick)
			pose_squash = 1.0 + kick * 0.09
		else:
			var age := maxf(0.0, float(frame_number - action_started))
			var pressure := age / maxf(1.0, age + windup_left)
			pose_squash = lerpf(0.97, 0.78, pressure)
	elif pending_cast.has("slam") and jump != null:
		# Use the current species' own jump cels, without arming a normal jump or jump-strike bonus.
		var row := _facing_row()
		art = rear_jump if rear_jump != null and row >= 3 and row <= 5 else jump
		columns = 3
		mirror = facing.x < 0.0
		index = mini(8, floori(9.0 * pending_cast.slam.elapsed / pending_cast.slam.landing))
	elif jump_clock >= 0 and (action_power_multiplier <= 1.0 or lock_dash_pose == LockDashPose.NONE):
		var row := _facing_row()
		art = rear_jump if rear_jump != null and row >= 3 and row <= 5 else jump
		columns = 3
		mirror = facing.x < 0.0
		index = mini(8, floori(9.0 * jump_clock / JUMP_FRAMES))
	elif rock_slide_pose_left > 0 or (action_slot >= 0 and move_at(action_slot).get("rock_slide_effect", false)):
		index = _facing_row() * columns
		if rock_slide_pose_left > 0:
			var fling := float(rock_slide_pose_left) / 8.0
			index += 3 if fling > 0.42 else 0
			pose_squash = 1.0 + fling * 0.13
			pose_offset = attack_direction * fling * 13.0
		else:
			var age := maxf(0.0, float(frame_number - action_started))
			var progress := age / maxf(1.0, age + windup_left)
			var crouch := smoothstep(0.07, 0.43, progress) * (1.0 - smoothstep(0.49, 0.96, progress))
			index += 1 if progress < 0.43 else 2
			pose_squash = lerpf(1.0, 0.70, crouch)
			pose_offset = facing * lerpf(-5.0, 8.0, progress) * crouch
	elif earthquake_pose_left > 0 or (action_slot >= 0 and (
			move_at(action_slot).get("arena_wide", false) or move_at(action_slot).has("wave_speed"))):
		index = _facing_row() * columns + (2 if earthquake_pose_left > 0 else 1)
		var age := maxf(0.0, float(frame_number - action_started))
		var progress := age / maxf(1.0, age + windup_left)
		pose_squash = lerpf(0.74, 1.0, 1.0 - float(earthquake_pose_left) / 9.0) if earthquake_pose_left > 0 else (
			lerpf(1.0, 0.79, progress))
	elif has_boundary_dash() and moving:
		index = _facing_row() * columns + 1
		pose_squash = 0.80
		pose_offset = -ArenaArt.visual_lift(14.0)
	elif lock_dash_style == "metal_claw" and lock_dash_pose != LockDashPose.NONE:
		index = _facing_row() * columns
		match lock_dash_pose:
			LockDashPose.WINDUP:
				index += 1
				var age := maxf(0.0, float(frame_number - action_started))
				var load := age / maxf(1.0, age + windup_left)
				pose_squash = lerpf(0.98, 0.76, load)
				pose_offset = -facing * (8.0 * load)
			LockDashPose.DASH:
				index += 1
			LockDashPose.CLOSE:
				var left := float(lock_dash_strike_frame - frame_number)
				var ready := 1.0 - smoothstep(0.0, 12.0, left)
				index += 2 if left > 4.0 else 1
				pose_squash = lerpf(0.81, 0.91, ready)
				pose_offset = facing * lerpf(4.0, -6.0, ready)
			LockDashPose.STRIKE:
				index += 3 if attack_flash > 4 else 0
				var follow_through := clampf(float(attack_flash) / 9.0, 0.0, 1.0)
				pose_squash = lerpf(1.0, 0.85, follow_through)
				pose_offset = attack_direction * 23.0 * follow_through
	elif lock_dash_style == "high_horsepower" and lock_dash_pose != LockDashPose.NONE:
		var heading := roundi(facing.angle() / (PI / 4.0))
		index = posmod(heading - 2, 8) * columns
		match lock_dash_pose:
			LockDashPose.WINDUP:
				index += 1
				var age := maxf(0.0, float(frame_number - action_started))
				var loading := age / maxf(1.0, age + windup_left)
				pose_squash = lerpf(0.97, 0.76, loading)
				pose_offset = -facing * (9.0 * loading)
			LockDashPose.DASH:
				index += 1 if walked < 32.0 else 3
				pose_squash = 0.81
				pose_offset = facing * 8.0
			LockDashPose.CLOSE:
				index += 2
				var step := 1.0 - smoothstep(1.0, 7.0, float(lock_dash_strike_frame - frame_number))
				pose_squash = lerpf(0.86, 0.72, step)
				pose_offset = facing * lerpf(-8.0, 11.0, step)
			LockDashPose.STRIKE:
				index += 3
				var force := clampf(float(attack_flash) / 9.0, 0.0, 1.0)
				pose_squash = lerpf(0.99, 0.74, force)
				pose_offset = attack_direction * (26.0 * force)
	elif lock_dash_style == "flare_blitz" and lock_dash_pose != LockDashPose.NONE:
		index = _facing_row() * columns
		match lock_dash_pose:
			LockDashPose.WINDUP:
				index += 1
				var age := maxf(0.0, float(frame_number - action_started))
				var load := age / maxf(1.0, age + windup_left)
				pose_squash = lerpf(1.0, 0.78, load)
				pose_offset = -facing * (8.0 * load)
			LockDashPose.DASH:
				index += 1 if walked < 32.0 else 3
				pose_squash = 0.79
				pose_offset = facing * 7.0
			LockDashPose.CLOSE:
				index += 2
				var press := clampf(1.0 - float(lock_dash_strike_frame - frame_number) / 8.0, 0.0, 1.0)
				pose_squash = lerpf(0.82, 0.73, press)
				pose_offset = facing * (5.0 + 5.0 * press)
			LockDashPose.STRIKE:
				index += 3
				var kick := float(flare_blitz_recoil_left) / 8.0
				pose_squash = 1.0 - kick * 0.13
				pose_offset = -facing * (10.0 * kick)
	elif lock_dash_style == "blaze_kick" and lock_dash_pose != LockDashPose.NONE:
		if lock_dash_pose == LockDashPose.DASH:
			var heading := roundi(facing.angle() / (PI / 4.0))
			index = posmod(heading - 2, 8) * columns + (1 if walked < 32.0 else 3)
			pose_squash = 0.83
			pose_offset = facing * 8.0
		else:
			art = jump
			columns = 3
			mirror = facing.x < 0.0
			match lock_dash_pose:
				LockDashPose.WINDUP:
					index = 2
					pose_squash = 0.85
				LockDashPose.CLOSE:
					var left := lock_dash_strike_frame - frame_number
					index = 2 if left >= 9 else (4 if left >= 4 else 5)
					pose_squash = 0.90
				LockDashPose.STRIKE:
					index = 4 if attack_flash > 3 else 7
					pose_offset = attack_direction * (18.0 * float(attack_flash) / 9.0)
	elif lock_dash_pose != LockDashPose.NONE and jump == null:
		index = _facing_row() * columns + (floori(walked / 16.0) % 4 if lock_dash_pose == LockDashPose.DASH else 1)
		pose_squash = 0.88
	elif lock_dash_pose != LockDashPose.NONE:
		art = jump
		columns = 3
		mirror = facing.x < 0.0
		match lock_dash_pose:
			LockDashPose.WINDUP:
				index = 2
				pose_squash = 0.88
			LockDashPose.DASH:
				index = 5
				shadow = lock_dash_style == "ambush"
				pose_squash = 0.76 if shadow else 0.87
				if lock_dash_style in ["leaf_blade", "x_scissor", "liquidation", "slash", "cut", "dragon_claw",
						"shadow_claw", "poison_jab", "aqua_tail", "sucker_punch", "cross_poison",
						"waterfall", "headbutt", "flail", "play_rough"]:
					art = walk
					columns = 4
					mirror = false
					var heading := roundi(facing.angle() / (PI / 4.0))
					index = posmod(heading - 2, 8) * columns + (1 if walked < 32.0 else 3)
				elif lock_dash_style == "close_combat":
					index = 2
					pose_squash = 0.84
				elif lock_dash_style == "aerial_ace":
					pose_squash = 0.81
			LockDashPose.CLOSE:
				index = 2
				pose_squash = 0.88
				if lock_dash_style == "close_combat":
					var left := lock_dash_strike_frame - frame_number
					if left >= 3 and left <= 5:
						index = 7
					else:
						art = hit_break_atlas
						columns = 4
						mirror = facing.x > 0.0
						index = 3 if left >= 7 and left <= 9 else 0
			LockDashPose.STRIKE:
				index = 6 if attack_flash > 4 else 0
				if lock_dash_style == "close_combat" and attack_flash <= 4:
					art = hit_break_atlas
					columns = 4
					mirror = facing.x > 0.0
					index = 1
	else:
		var row := _facing_row()
		index = row * columns
		if holding_clash:
			index += 1
			pose_squash = 0.94 + 0.025 * sin(float(frame_number) * 0.35)
		elif moving:
			index += floori(walked / 16.0) % 4
		elif idle != null and grounded() and action_slot < 0 and recovery_left == 0 and attack_flash == 0:
			art = idle
			columns = IDLE_FRAME_END_TICKS.size()
			index = row * columns + IDLE_FRAME_END_TICKS.bsearch(idle_tick, false)
	frame.atlas = art
	frame.region = Rect2(Vector2(index % columns, floori(float(index) / columns)) * CELL, Vector2(CELL, CELL))
	if (art == walk and attack_flash > 0 and lock_dash_style not in ["high_horsepower", "flare_blitz", "metal_claw"]
			and hydro_recoil_left == 0 and rock_slide_pose_left == 0):
		pose_offset = attack_direction * minf(attack_flash, 10 - attack_flash) * 1.3
	# Pose-only anticipation and follow-through. No fighting position or height changes.
	if hp > 0 and hit_pose_clock < 0 and break_left == 0 and dodge_clock < 0 and not holding_clash:
		var pose_slot := action_slot if action_slot >= 0 else (released_slot if attack_flash > 0 else -1)
		if pose_slot >= 0:
			var technique: String = move_at(pose_slot).get("close_vfx", "")
			var age := maxf(0.0, float(frame_number - action_started))
			var prepare := age / maxf(1.0, age + windup_left)
			var strike := float(attack_flash) / 9.0
			match technique:
				"play_rough":
					if lock_dash_pose == LockDashPose.CLOSE:
						var close := 1.0 - float(lock_dash_strike_frame - frame_number) / 12.0
						pose_offset += facing.orthogonal() * RoughSlam.feint(close)
					elif lock_dash_pose == LockDashPose.STRIKE:
						pose_squash *= 1.0 - strike * .08
						pose_offset += attack_direction * 7.0 * strike
				"body_slam":
					if pending_cast.has("slam"):
						var slam: Dictionary = pending_cast.slam
						var t := float(slam.elapsed)
						pose_squash *= 1.0 - .20 * smoothstep(0, slam.takeoff, t) * (1.0 - smoothstep(slam.takeoff, slam.takeoff + 4, t))
					elif action_slot < 0:
						pose_offset = Vector2.ZERO
						pose_squash *= 1.0 - strike * .25
				"sucker_punch":
					shadow = lock_dash_pose == LockDashPose.DASH
					pose_squash *= 1.0 - .12 * prepare if action_slot >= 0 else 1.0
					if action_slot < 0: pose_offset += attack_direction * 7.0 * strike
				"cross_poison":
					var bank := 1.0 if action_slot >= 0 else -cos(PI * (1.0 - strike)) * strike
					pose_offset += facing.orthogonal() * 5.0 * bank
				"waterfall":
					# Ride up the crest; never raise fighter.height or change grounded/air contact.
					var crest := strike
					if lock_dash_pose == LockDashPose.DASH: crest = .42
					elif lock_dash_pose == LockDashPose.CLOSE:
						crest = lerpf(.42, 1.0, smoothstep(12.0, 0.0, float(lock_dash_strike_frame-frame_number)))
					pose_offset -= ArenaArt.visual_lift(crest * 15.0)
					pose_squash *= 1.0 + crest * .11
				"headbutt":
					pose_squash *= 1.0 - .13 * prepare if action_slot >= 0 else 1.0
					var lean := -5.0 * prepare if action_slot >= 0 else 11.0 * strike
					pose_offset += facing * (6.0 if lock_dash_pose == LockDashPose.DASH else lean)
				"flail":
					var intensity := float(pending_cast.get("power", last_release_cast.get("power", 20.0))) / 200.0
					var wobble := sin(age * (.65 + .5 * intensity)) * (1.0 if action_slot >= 0 else strike)
					pose_offset += facing.orthogonal() * wobble * (4.0 + 5.0 * intensity)
					pose_squash *= 1.0 + .13 * wobble
				"poison_jab":
					if lock_dash_pose == LockDashPose.DASH:
						pose_offset += facing * 4.0
					else:
						pose_offset += facing * (-5.0 * prepare if action_slot >= 0 else 9.0 * strike)
				"aqua_tail":
					pose_squash *= 1.0 - strike * 0.10
					pose_offset += attack_direction.orthogonal() * (strike * 6.0)
				"bulldoze":
					if action_slot >= 0:
						var rising := sin(prepare * PI)
						pose_offset -= ArenaArt.visual_lift(rising * 7.0)
						pose_squash *= 1.0 + rising * 0.09
					else:
						pose_squash *= 1.0 - strike * 0.24
	if roost_grounded and hit_pose_clock < 0 and break_left == 0:
		# Lower the real idle pose immediately on touchdown; keep the feet anchored.
		pose_squash *= lerpf(1.0, 0.86, clampf(float(45 - windup_left) / 7.0, 0.0, 1.0))
		pose_offset += ArenaArt.visual_lift(3.0)
	phantom_visual_lift = 0.0
	if phantom_phase == &"enter":
		var descend := smoothstep(0.0, 1.0, clampf(float(frame_number - phantom_anim_start) / PHANTOM_ENTER, 0.0, 1.0))
		pose_squash *= maxf(0.03, 1.0 - descend)
		pose_offset += ArenaArt.visual_lift(5.0 * descend)
		casts_shadow = descend < 0.55
	elif phantom_phase == &"exit":
		var emerge := smoothstep(0.0, 1.0, clampf(float(frame_number - phantom_anim_start) / PHANTOM_EXIT, 0.0, 1.0))
		pose_squash *= lerpf(0.04, 1.0, emerge)
		pose_offset += facing * lerpf(-17.0, 0.0, emerge)
		phantom_visual_lift = sin(emerge * PI) * 14.0
		pose_offset -= ArenaArt.visual_lift(phantom_visual_lift)
		casts_shadow = emerge > 0.45
	elif lock_dash_style == "sky_attack" and action_slot >= 0:
		if pending_cast.get("sky_phase") == &"charge":
			pose_squash *= 0.83 + 0.09 * (1.0 - float(windup_left) / SKY_CHARGE_FRAMES)
			pose_offset += attack_direction * -5.0
		else:
			pose_squash *= lerpf(1.02, 0.87, sky_morph)
	elif lock_dash_style == "brave_bird" and action_slot >= 0:
		var elapsed := float(frame_number - action_started)
		var tuck := sin(clampf(elapsed / 16.0, 0.0, 1.0) * PI) if lock_dash_pose == LockDashPose.WINDUP else (1.0 - brave_bird_morph) * 0.55
		pose_squash *= lerpf(1.0, 0.80, tuck)
	elif lock_dash_style == "focus_punch" and action_slot >= 0:
		var loading := lock_dash_pose == LockDashPose.WINDUP
		pose_squash *= 0.83 if loading else 0.95
		pose_offset += attack_direction * (-5.0 if loading else 7.0)
	elif lock_dash_style == "meteor_mash" and action_slot >= 0:
		pose_offset += attack_direction * (10.0 if lock_dash_pose == LockDashPose.CLOSE else -4.0)
		pose_squash *= 0.94
	elif lock_dash_style == "dragon_tail" and action_slot >= 0:
		if lock_dash_pose == LockDashPose.CLOSE:
			var turning := smoothstep(12.0, 0.0, float(lock_dash_strike_frame - frame_number))
			pose_offset += attack_direction.orthogonal() * (4.0 + 10.0 * turning)
			pose_squash *= 1.0 - 0.09 * turning
	elif lock_dash_style == "dynamic_punch" and action_slot >= 0:
		var plant := lock_dash_pose == LockDashPose.CLOSE
		pose_offset += attack_direction * (9.0 if plant else -4.0)
		pose_squash *= 0.88 if plant else 0.95
	var pose_scale := atlas_pixel_scale
	if art == hit_break_atlas:
		pose_scale *= float(species.get("hit_break_visual_scale", 1.0))
	elif art == jump or (rear_jump != null and art == rear_jump):
		pose_scale *= float(species.get("jump_visual_scale", 1.0))
	_position_visual(pose_scale, pose_squash, pose_offset)
	visual.flip_h = mirror
	# A blink is a visual disappearance only. Do not set phantom_hidden: the
	# authoritative fighter remains targetable and can be hit/interrupted.
	var speed_hidden: bool = pending_cast.get("vvs_hidden",false) and hp>0
	if speed_hidden: casts_shadow = false
	visual.visible = not speed_hidden and not phantom_hidden and not ace_return_flying() and not metal_claw_dashing()
	visual.material = ambush_shadow if shadow else null
	visual.modulate = Color(1.50, 1.35, 1.25) if hit_flash > 0 and hit_flash % 4 > 1 else Color.WHITE


func _position_visual(pose_scale: float, pose_squash := 1.0, pose_offset := Vector2.ZERO) -> void:
	visual.scale = Vector2.ONE * pose_scale / ArenaArt.GROUND_PROJECTION
	visual.scale.y *= pose_squash
	var unscaled_position := (-ANCHOR - ArenaArt.visual_lift(height) + pose_offset).round()
	visual.position = unscaled_position + ANCHOR * (Vector2.ONE - visual.scale)


func metal_claw_dashing() -> bool:
	return hp > 0 and action_slot >= 0 and lock_dash_style == "metal_claw" and lock_dash_pose == LockDashPose.DASH


func draw_ground_shadow(canvas: CanvasItem, opacity := 1.0) -> void:
	if metal_claw_dashing():
		return
	var spread := 1.0 - minf((height + dragon_rush_lift) / 90.0, 0.28)
	spread *= lerpf(1.0, 0.59, brave_bird_lift / BRAVE_BIRD_PEAK)
	spread *= lerpf(1.0, 0.53, sky_lift / SKY_PEAK)
	opacity *= lerpf(1.0, 0.65, brave_bird_lift / BRAVE_BIRD_PEAK)
	canvas.draw_set_transform(position + Vector2(0, 2), 0.0, Vector2(spread, spread * 0.38))
	canvas.draw_circle(Vector2.ZERO, 25.0, Color(0.027, 0.08, 0.08, 0.56 * opacity))
	canvas.draw_arc(Vector2.ZERO, 29.0, 0.0, TAU, 24, Color(accent, 0.82 * opacity), 2.5)
	canvas.draw_set_transform(Vector2.ZERO)

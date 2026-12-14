extends SceneTree

const Battle = preload("res://scenes/playtest/battle.tscn")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const Rush = preload("res://scenes/playtest/directional_rush_art.gd")
const Roster = preload("res://scripts/playtest/roster.gd")
const IDs := {"aqua_jet":86,"drill_run":28,"flame_wheel":58,"dragon_rush":147}
const NAMES := {"aqua_jet":"水流喷射","drill_run":"直冲钻","flame_wheel":"火焰轮","dragon_rush":"龙之俯冲"}
const CAST := 3

var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for key: String in IDs:
		for mode: String in ["hit", "diagonal", "chase", "near", "dodge", "early", "miss", "cancel", "swap", "cpu"]:
			await _case(key, mode)
	await create_timer(0.2, true, false, true).timeout
	quit(int(failed))


func _case(key: String, mode: String) -> void:
	# Successive tests reuse the same stream. Respect MoveSfx's retrigger guard.
	OS.delay_msec(MoveSfx.RETRIGGER_MS + 10)
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var cpu := mode == "cpu"
	if mode == "swap":
		var allies: Array[int] = [int(IDs[key])]
		var foes: Array[int] = [252, 258]
		b.setup_teams(allies, foes)
	elif cpu:
		b.setup(252, IDs[key])
	else:
		b.setup(IDs[key], 252)
	b.finish_entrance()
	var f: Fighter = b.enemy if cpu else b.player
	var e: Fighter = b.player if cpu else b.enemy
	f.ability_id = 0
	e.ability_id = 0
	var slot := -1
	for i in f.moves.size():
		if f.move_at(i).name == NAMES[key]: slot = i
	assert(slot >= 0, "native move not found")
	var move := f.move_at(slot)
	var sound := MoveSfx.stream_for(move)
	assert(sound and sound.resource_path.ends_with("/move_gen7/"+key+".wav"), "wrong sound")
	b.hit_rng.seed = 42
	b.condition_rng.seed = 42
	if mode == "miss":
		# Exercise the ordinary accuracy check, not a new guaranteed-hit path.
		f.stages.accuracy = -6
		var r := RandomNumberGenerator.new()
		for s in 100:
			r.seed = s
			if r.randi_range(1, 100) > 50:
				b.hit_rng.seed = s
				break
	var origin := Vector2(225, 370)
	var aim := Vector2(1500, 370)
	if mode in ["diagonal", "cpu", "swap"]:
		origin = b.FLOOR.position
		aim = b.FLOOR.end
	elif mode == "near":
		aim = origin + Vector2.RIGHT * (float(move.reach) - 1.0)
	elif mode == "hit":
		aim = origin + Vector2.RIGHT * 95.0
	f.position = origin
	f.facing = Vector2.LEFT
	e.position = aim
	var initial_pp: int = f.pp_left[slot]
	var initial_hp: int = e.hp
	var ok: bool = move.get("locked_dash", false) and not move.get("dash_tracking", false)
	var leaf := Roster.get_move("leaf_blade")
	ok = ok and move.get("dash_speed") == leaf.dash_speed
	# A knocked-out opponent cannot be selected, and the refused input costs nothing.
	var stamina := f.stamina
	e.hp = 0
	var rejected: bool = not b._start_move(f, e, Vector2.LEFT, slot)
	e.hp = initial_hp
	if not rejected:
		b._cancel(f)
		f.stamina = stamina
		f.cooldowns[slot] = 0
	ok = ok and rejected and f.stamina == stamina and f.cooldowns[slot] == 0
	if cpu:
		for i in f.moves.size():
			if i != slot: f.cooldowns[i] = 999
		ok = ok and b._computer_attack_slot(origin.distance_to(aim), aim - origin) == slot
	var first_move := -1
	var first_sound := -1
	var sound_voice: AudioStreamPlayer
	var events: Dictionary = {}
	var impact_tick := -1
	var launch_tick := -1
	var damage_tick := -1
	var close := -1
	var strike := -1
	var distinct_voice := 0
	var traveled := 0.0
	var corrected := false
	var first_leg := origin.direction_to(aim)
	var checked_straight := false
	for tick in 130:
		var prev_hp: int = e.hp
		var before: Vector2 = f.position
		var dodge := (mode == "dodge" and close >= 0 and tick == close + 8) or (
			mode == "early" and launch_tick >= 0 and tick == launch_tick + 2)
		if mode == "cancel" and tick == CAST + 3:
			b._cancel(f)
		if mode == "swap" and launch_tick >= 0 and tick == launch_tick + 2:
			b._begin_swap(1, 1)
		var sideways := (mode == "chase" and launch_tick >= 0) or dodge
		var cast := [slot] if tick == CAST else []
		var heading := Vector2.LEFT if tick == CAST else Vector2.ZERO
		if cpu:
			b.advance(Vector2.ZERO, false, [], heading, cast)
		else:
			b.advance(heading, false, cast, Vector2.DOWN if sideways else Vector2.ZERO, [], false, false, dodge)
		if tick == CAST:
			ok = ok and f.lock_dash_pose == Fighter.LockDashPose.WINDUP and f.facing.dot(first_leg) > 0.999
			if mode in ["diagonal", "cpu"]:
				var cue := Rush.pose_geometry(b.world_view, f, b.frame_number)
				var center: Vector2 = b.world_view.screen_point(e.position)
				var radius: float = 80.0 * b.world_view.screen_scale(e.position)
				ok = ok and cue.any(func(op: Dictionary) -> bool:
					return op.kind == "line" and center.distance_to(op.a) < radius)
		if f.lock_dash_pose == Fighter.LockDashPose.CLOSE and close < 0: close = tick
		if f.lock_dash_pose == Fighter.LockDashPose.STRIKE and strike < 0: strike = tick
		var v: AudioStreamPlayer = b._move_audio._voice
		if is_instance_valid(v) and v.stream == sound and v != sound_voice:
			sound_voice = v
			distinct_voice += 1
			first_sound = tick
		var delta := f.position - before
		if delta.length() > 0.1 and first_move < 0 and f.action_slot == slot:
			first_move = tick
		for z in b.bursts:
			if z.left != z.max or not (String(z.kind).begins_with("directional_rush_") or z.kind == "slash"):
				continue
			events[z.kind] = int(events.get(z.kind, 0)) + 1
			ok = ok and z.get("style") == key
			if z.kind == "directional_rush_hit": impact_tick = tick
			if z.kind == "directional_rush_launch": launch_tick = tick
			if z.kind == "directional_rush_wake":
				ok = ok and absf(float(z.phase) - traveled) < 0.05
				ok = ok and before.is_equal_approx(z.position) and delta.distance_to(z.direction * z.span) < 0.05
				if mode == "chase":
					if traveled < 700.0:
						checked_straight = true
						ok = ok and delta.normalized().dot(first_leg) > 0.999
					if close < 0 and absf(delta.normalized().cross(first_leg)) > 0.3: corrected = true
				traveled += delta.length()
		if e.hp < prev_hp: damage_tick = tick
		while b.impact_beat.step(): pass
	var hit := mode in ["hit", "diagonal", "chase", "near", "early", "cpu"]
	var cancel := mode == "cancel"
	ok = ok and (e.hp < initial_hp) == hit and (impact_tick >= 0) == hit and damage_tick == impact_tick
	ok = ok and events.get("directional_rush_hit", 0) == int(hit) and not events.has("slash")
	ok = ok and f.action_slot == -1 and f.lock_dash_pose == Fighter.LockDashPose.NONE
	ok = ok and Rush.pose_geometry(b.world_view, f, b.frame_number).is_empty()
	ok = ok and f.pp_left[slot] == initial_pp - int(not cancel)
	if cancel:
		ok = ok and first_sound < 0 and not events.has("directional_rush_wake") and launch_tick < 0
	else:
		ok = ok and events.get("directional_rush_launch", 0) == 1 and first_sound == launch_tick and distinct_voice == 1
		if mode != "swap":
			ok = ok and close >= 0 and strike == close + 12 and (not hit or impact_tick == strike)
			if mode == "near":
				ok = ok and launch_tick == close and traveled < 0.1
			else:
				ok = ok and first_move == launch_tick and traveled > 0.1
		else:
			ok = ok and b.enemy != e and b.enemy.hp == b.enemy.panel[0] and launch_tick < strike and close == -1
		if mode == "chase":
			ok = ok and checked_straight and corrected and traveled > origin.distance_to(aim)
		if mode == "miss": ok = ok and f.last_release_cast.get("accuracy_passed") == false
	print(key," ",mode," ok=",ok," hp=",initial_hp-e.hp," launch=",launch_tick," sound=",first_sound,
		" close=",close," strike=",strike," correction=",corrected," travel=",roundi(traveled)," ",events)
	failed = failed or not ok
	b.queue_free()
	await process_frame

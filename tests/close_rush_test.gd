extends SceneTree
## Exercise the two hybrid skills through live fixed-step combat, including their
## launch cue, the actual swept path and the separate close-technique finish.
const Battle = preload("res://scenes/playtest/battle.tscn")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const Rush = preload("res://scenes/playtest/directional_rush_art.gd")
const Roster = preload("res://scripts/playtest/roster.gd")
const IDS := {"poison_jab":15, "aqua_tail":160}
const CAST := 3
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for id: String in IDS:
		for mode: String in ["diagonal", "chase", "cross", "near", "dodge", "early", "jump", "miss", "swap", "cpu"]:
			await _case(id, mode)
	# Aqua Tail is instant; Poison Jab can also be interrupted before launch.
	await _case("poison_jab", "cancel")
	await create_timer(0.2, true, false, true).timeout
	quit(int(failures > 0))


func _case(id: String, mode: String) -> void:
	OS.delay_msec(MoveSfx.RETRIGGER_MS + 10)
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var cpu := mode == "cpu"
	if mode == "swap":
		var team: Array[int] = [IDS[id]]
		var rivals: Array[int] = [252, 258]
		b.setup_teams(team, rivals)
	elif cpu:
		b.setup(252, IDS[id])
	else:
		b.setup(IDS[id], 252)
	b.finish_entrance()
	var f: Fighter = b.enemy if cpu else b.player
	var e: Fighter = b.player if cpu else b.enemy
	f.ability_id = 0
	e.ability_id = 0
	var slot: int = f.species.moves.find(id)
	var move := f.move_at(slot)
	var sound := MoveSfx.stream_for(move)
	var ok: bool = sound != null and sound.resource_path.ends_with("/move_gen7/" + id + ".wav")
	ok = ok and move.get("locked_dash", false) and not move.get("dash_tracking", false)
	ok = ok and move.get("dash_speed") == Roster.get_move("leaf_blade").dash_speed
	b.hit_rng.seed = 0
	b.condition_rng.seed = 0
	if mode == "miss":
		f.moves[slot] = move.duplicate()
		f.moves[slot].accuracy = 0.001
	f.position = Vector2(225, 370)
	e.position = Vector2(1500, 370)
	if mode in ["diagonal", "cpu"]:
		f.position = b.FLOOR.position
		e.position = b.FLOOR.end
	elif mode == "near":
		e.position = f.position + Vector2.RIGHT * (float(move.reach) - 1.0)
	elif mode == "cross":
		# On the second launch tick Quick Attack closes 105 units opposite
		# our 34.17. Without swept contact both endpoints miss (71 and 68).
		e.position = f.position + Vector2.RIGHT * (2050.0 / 60.0 + 71.0)
	var first_leg := f.position.direction_to(e.position)
	var direct := f.position.distance_to(e.position)
	var pp: int = f.pp_left[slot]
	var hp := e.hp
	if cpu:
		for i in f.moves.size():
			if i != slot: f.cooldowns[i] = 999
		ok = ok and b._computer_attack_slot(direct, e.position - f.position) == slot
	var launch := -1
	var close := -1
	var strike := -1
	var sound_tick := -1
	var voice: AudioStreamPlayer
	var traveled := 0.0
	var corrected := false
	var counts := {"launch":0, "cast":0, "hit":0, "damage":0, "sound":0}
	for tick in 132:
		var before := f.position
		var old_hp := e.hp
		if mode == "cancel" and tick == CAST + 3: b._cancel(f)
		if mode == "swap" and launch >= 0 and tick == launch + 2: b._begin_swap(1, 1)
		var dodge := (mode == "dodge" and close >= 0 and tick == close + 8) or (
			mode == "early" and launch >= 0 and tick == launch + 2)
		var crossing := mode == "cross" and launch >= 0 and tick == launch + 1
		var sideways := (mode == "chase" and launch >= 0) or dodge
		var cast := [slot] if tick == CAST else []
		var heading := Vector2.LEFT if tick == CAST else Vector2.ZERO
		if cpu:
			b.advance(Vector2.ZERO, false, [], heading, cast)
		else:
			var counter := [e.species.moves.find("quick_attack")] if crossing else []
			var axis := Vector2.LEFT if crossing else (Vector2.DOWN if sideways else Vector2.ZERO)
			var jump := mode == "jump" and launch >= 0 and close < 0 and e.jump_clock < 0 and (
				f.position.distance_to(e.position) < 420.0)
			b.advance(heading, false, cast, axis, counter, jump, false, dodge)
		if tick == CAST:
			ok = ok and f.pending_cast.get("rush_target") == e and f.facing.dot(first_leg) > .999
			var ops := Rush.pose_geometry(b.world_view, f, b.frame_number)
			var center: Vector2 = b.world_view.screen_point(e.position)
			var radius: float = 80.0 * b.world_view.screen_scale(e.position)
			ok = ok and ops.any(func(op: Dictionary) -> bool:
				return op.kind == "line" and center.distance_to(op.a) < radius)
		if f.action_slot == slot: ok = ok and f.has_locked_dash_armor()
		if f.lock_dash_pose == Fighter.LockDashPose.CLOSE and close < 0: close = tick
		if f.lock_dash_pose == Fighter.LockDashPose.STRIKE and strike < 0:
			strike = tick
			if mode == "jump": ok = ok and absf(f.height - e.height) >= 24.0
		var v: AudioStreamPlayer = b._move_audio._voice
		if is_instance_valid(v) and v.stream == sound and v != voice:
			voice = v
			sound_tick = tick
			counts.sound += 1
		for z in b.bursts:
			if z.left != z.max: continue
			if z.kind == "close_technique" and z.style == id:
				ok = ok and z.phase in ["cast", "hit"] and tick == strike
				if counts.has(z.phase): counts[z.phase] += 1
			elif z.kind == "directional_rush_launch":
				counts.launch += 1
				launch = tick
				ok = ok and z.style == id and z.position.is_equal_approx(before)
			elif z.kind == "directional_rush_wake":
				var delta := f.position - before
				ok = ok and z.style == id and absf(float(z.phase) - traveled) < .05
				ok = ok and before.is_equal_approx(z.position) and delta.distance_to(z.direction * z.span) < .05
				ok = ok and not Rush.event_geometry(b.world_view, z).is_empty()
				if mode == "chase" and traveled < 700.0:
					ok = ok and delta.normalized().dot(first_leg) > .999
				if absf(delta.normalized().cross(first_leg)) > .3: corrected = true
				traveled += delta.length()
			elif z.kind in ["directional_rush_hit", "slash"]: ok = false
		if e.hp < old_hp:
			counts.damage += 1
			ok = ok and tick == strike
		while b.impact_beat.step(): pass
	var hit := mode not in ["miss", "dodge", "jump", "cancel", "swap"]
	var spent := int(mode != "cancel")
	ok = ok and counts.launch == spent and counts.cast == spent and counts.sound == spent and sound_tick == launch
	ok = ok and counts.hit == int(hit) and counts.damage == int(hit) and (e.hp < hp) == hit
	ok = ok and int(f.pp_left[slot]) == pp - spent and f.lock_dash_pose == Fighter.LockDashPose.NONE
	ok = ok and f.action_slot < 0 and Rush.pose_geometry(b.world_view, f, b.frame_number).is_empty()
	if mode == "cancel":
		ok = ok and launch < 0 and traveled == 0.0
	elif mode == "swap":
		ok = ok and b.enemy != e and b.enemy.hp == b.enemy.panel[0] and close < 0
	else:
		ok = ok and close >= 0 and strike == close + 12 and (traveled < .1) == (mode == "near")
		if mode == "cross": ok = ok and close == launch + 1
		if mode == "chase": ok = ok and corrected and traveled > direct
		if mode == "miss": ok = ok and f.last_release_cast.get("accuracy_passed") == false
	print(id, "/", mode, " ok=", ok, " launch=", launch, " close=", close, " strike=", strike,
		" travel=", roundi(traveled), " sound=", sound_tick, " ", counts)
	if not ok: failures += 1
	b.queue_free()
	await process_frame

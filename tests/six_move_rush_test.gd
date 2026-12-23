extends SceneTree
## The five contact moves in this batch share Leaf Blade's lock. Psycho Cut stays ranged.
const Battle = preload("res://scenes/playtest/battle.tscn")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const Roster = preload("res://scripts/playtest/roster.gd")
const Rush = preload("res://scenes/playtest/directional_rush_art.gd")
const Close = preload("res://scenes/playtest/close_technique_effect.gd")
const IDS := {"sucker_punch": 93, "waterfall": 130, "cross_poison": 169, "flail": 129, "headbutt": 104}
const CAST := 3
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for id: String in IDS:
		var move := Roster.get_move(id)
		if (move.kind != "dash" or not move.get("locked_dash", false) or move.get("dash_tracking", false)
				or move.get("dash_speed") != Roster.get_move("leaf_blade").dash_speed
				or move.get("directional_rush_fx") != id or move.get("close_vfx") != id
				or not move.get("requires_height_contact", false)):
			printerr(id, " missing locked contact configuration")
			failures += 1
			continue
		for mode: String in ["diagonal", "chase", "near", "dodge", "jump", "swap", "cancel", "cpu"]:
			await _case(id, mode)
		if id == "sucker_punch":
			for mode in ["idle", "status_move", "stopped"]:
				await _case(id, mode)
		if id in ["waterfall", "headbutt", "cross_poison"]:
			await _case(id, "status")
			await _case(id, "immune")
		if id == "cross_poison":
			await _case(id, "crit")
			await _case(id, "no_crit")
		if id == "flail":
			for band in [[1.0,20], [.56,40], [.30,80], [.16,100], [.07,150], [.01,200]]:
				await _case(id, "power", band[0], band[1])
			await _case(id, "simultaneous", .30, 80)
	print("SIX MOVE RUSH failures=", failures)
	await create_timer(.2, true, false, true).timeout
	quit(int(failures > 0))


func _crit_seed(rank: int, proc: bool) -> int:
	if rank >= 3:
		return 0
	var sides: int = [24, 8, 2][clampi(rank, 0, 2)]
	for trial in 500:
		var rng := RandomNumberGenerator.new()
		rng.seed = trial
		if (rng.randi_range(1, sides) == 1) == proc:
			return trial
	return 0


func _case(id: String, mode: String, health := 1.0, expected_power := 20) -> void:
	OS.delay_msec(maxi(MoveSfx.RETRIGGER_MS, Sfx.BATTLE_RETRIGGER_MS) + 10)
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var cpu := mode in ["cpu", "simultaneous"]
	if mode == "swap":
		var team: Array[int] = [IDS[id]]
		var rivals: Array[int] = [252, 258]
		b.setup_teams(team, rivals)
	elif cpu: b.setup(252, IDS[id])
	else: b.setup(IDS[id], 252)
	b.finish_entrance()
	var f: Fighter = b.enemy if cpu else b.player
	var e: Fighter = b.player if cpu else b.enemy
	f.ability_id = 0
	e.ability_id = 0
	if mode == "immune": e.ability_id = 17 if id == "cross_poison" else 39
	if mode in ["crit", "no_crit"]: e.ability_id = 83
	b.hit_rng.seed = 0
	b.condition_rng.seed = 6 if mode in ["status", "immune"] else 0
	var slot: int = f.species.moves.find(id)
	var move := f.move_at(slot)
	var crit_rank := int(move.get("official_secondary", {}).get("crit_rate", 0))
	b.crit_rng.seed = _crit_seed(crit_rank, mode == "crit")
	var sound := MoveSfx.stream_for(move)
	var ok := sound != null and sound.resource_path.ends_with("/move_gen7/" + id + ".wav")
	f.position = Vector2(225, 370)
	e.position = Vector2(1500, 370)
	if mode in ["diagonal", "cpu"]:
		f.position = b.FLOOR.position
		e.position = b.FLOOR.end
	elif mode == "near":
		e.position = f.position + Vector2.RIGHT * (float(move.reach) - 1.0)
	if id == "sucker_punch":
		e.moves[0] = Roster.get_move("splash" if mode == "status_move" else "shadow_ball").duplicate()
		# CPU selection reads intent at start; hold this spell through the contact tick.
		if cpu: e.moves[0].windup = 3.0
	if mode == "simultaneous":
		# Player is processed first: a same-frame hit must not change the Flail damage or VFX band.
		e.moves[0] = Roster.get_move("peck").duplicate()
		e.moves[0].windup = 0.0
		e.moves[0].reach = 90.0
		e.moves[0].power = 25
	var first_leg := f.position.direction_to(e.position)
	var pp := int(f.pp_left[slot])
	var launch := -1
	var close := -1
	var strike := -1
	var traveled := 0.0
	var corrected := false
	var draws := [0]
	b.orb_effects.draw.connect(func(): draws[0] += 1)
	var counts := {"launch":0, "cast":0, "fail":0, "hit":0, "status":0, "damage":0}
	for tick in 125:
		var before := f.position
		var old_hp := e.hp
		if mode == "cancel" and tick == CAST + 1: b._cancel(f)
		if mode == "swap" and launch >= 0 and tick == launch + 2: b._begin_swap(1, 1)
		if close >= 0 and tick == close + 9:
			f.hp = maxi(1, roundi(f.panel[0] * health))
			if mode == "stopped": b._cancel(e)
		var dodge := mode == "dodge" and close >= 0 and tick == close + 8
		var jump := mode == "jump" and launch >= 0 and close < 0 and e.jump_clock < 0 and (
			f.position.distance_to(e.position) < 420.0)
		var sideways := (mode == "chase" and launch >= 0) or dodge
		var attack := id == "sucker_punch" and mode not in ["idle", "dodge", "jump"] and (
			tick == 1 if cpu else close >= 0 and tick == close + 6)
		if mode == "simultaneous": attack = close >= 0 and tick == close + 12
		var response := [0] if attack else []
		var cast := [slot] if tick == CAST else []
		if cpu:
			if tick == CAST and mode == "cpu":
				for i in f.moves.size():
					if i != slot: f.cooldowns[i] = 999
				ok = ok and b._computer_attack_slot(f.position.distance_to(e.position), e.position - f.position) == slot
			b.advance(Vector2.LEFT if attack else Vector2.ZERO, false, response, Vector2.ZERO, cast)
		else:
			b.advance(Vector2.LEFT if tick == CAST else Vector2.ZERO, false, cast,
				Vector2.DOWN if sideways else Vector2.ZERO, response, jump, false, dodge)
		if tick == CAST:
			ok = ok and f.pending_cast.get("rush_target") == e and f.facing.dot(first_leg) > .999
			var cue := Close.windup(f, move, b.frame_number)
			ok = ok and not cue.is_empty() and not Rush.pose_geometry(b.world_view,f,b.frame_number).is_empty()
		if f.action_slot == slot: ok = ok and f.has_locked_dash_armor() and is_zero_approx(f.height)
		if f.lock_dash_pose == Fighter.LockDashPose.CLOSE and close < 0: close = tick
		if f.lock_dash_pose == Fighter.LockDashPose.STRIKE and strike < 0:
			strike = tick
			if mode == "jump": ok = ok and e.height >= 24.0
			if mode == "status_move": ok = ok and e.action_slot == 0
			if mode == "simultaneous": ok = ok and f.hp < roundi(f.panel[0] * health)
		for z in b.bursts:
			if z.left != z.max or z.get("style") != id: continue
			if z.kind == Close.KIND:
				counts[z.phase] += 1
				ok = ok and tick == strike
				# The poison streaks fade in just after contact, not on the first impact cel.
				var sample: Dictionary = z.duplicate()
				if z.phase == "status": sample.left -= 4
				var fx := Close.project(b.world_view,sample)
				ok = ok and not fx.is_empty() and not Close.artist(id).geometry(fx).is_empty()
				if z.phase == "hit":
					ok = ok and fx.get("critical", false) == (mode == "crit")
				if id == "flail": ok = ok and fx.get("power") == expected_power
				if z.phase == "status":
					ok = ok and e.effects.has("中毒" if id == "cross_poison" else "畏缩")
			elif z.kind == "directional_rush_launch":
				counts.launch += 1
				launch = tick
				ok = ok and z.position.is_equal_approx(before) and b._move_audio._voice.stream == sound
			elif z.kind == "directional_rush_wake":
				var delta := f.position - before
				ok = ok and absf(float(z.phase) - traveled) < .05 and before.is_equal_approx(z.position)
				ok = ok and delta.distance_to(z.direction * z.span) < .05 and not Rush.event_geometry(b.world_view,z).is_empty()
				if mode == "chase" and traveled < 700.0: ok = ok and delta.normalized().dot(first_leg) > .999
				if absf(delta.normalized().cross(first_leg)) > .3: corrected = true
				traveled += delta.length()
			elif z.kind == "directional_rush_hit": ok = false
		if e.hp < old_hp:
			counts.damage += 1
			ok = ok and tick == strike
		if mode in ["diagonal","status","idle","power"] and (
				tick == CAST+1 or (launch >= 0 and tick == launch+2) or (strike >= 0 and tick in [strike, strike+5])):
			b.orb_effects.queue_redraw()
			await process_frame
			RenderingServer.force_draw()
		while b.impact_beat.step(): pass
	var spent := int(mode != "cancel")
	var hit := mode not in ["swap","dodge","jump","cancel","idle","status_move","stopped"]
	ok = ok and counts.launch == spent and counts.cast + counts.fail == spent and counts.status == int(mode == "status")
	ok = ok and counts.hit == int(hit) and counts.damage == int(hit) and int(f.pp_left[slot]) == pp - spent
	ok = ok and f.action_slot < 0 and f.lock_dash_pose == Fighter.LockDashPose.NONE
	if mode == "cancel": ok = ok and launch < 0 and traveled == 0.0
	elif mode == "swap": ok = ok and b.enemy != e and b.enemy.hp == b.enemy.panel[0] and close < 0
	else: ok = ok and close >= 0 and strike == close + 12 and (traveled < .1) == (mode == "near")
	if mode == "chase": ok = ok and corrected
	if mode in ["idle","status_move","stopped"]: ok = ok and counts.fail == 1
	if mode in ["diagonal","status","idle","power"]: ok = ok and draws[0] >= 4
	if mode in ["crit","no_crit"]: ok = ok and (e.stages.attack == 6) == (mode == "crit")
	print(id,"/",mode," ok=",ok," launch=",launch," close=",close," strike=",strike," ",counts," power=",expected_power)
	if not ok: failures += 1
	b.free()
	await process_frame

extends SceneTree
## Real slots and 60 Hz inputs. Never fabricate impact/status events for these assertions.
const Battle = preload("res://scenes/playtest/battle.tscn")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const Roster = preload("res://scripts/playtest/roster.gd")
const Status = preload("res://scripts/playtest/battle_status.gd")
const IDS := {"play_rough":184, "body_slam":143, "confusion":64, "hyper_beam":384}
const MELEE := ["play_rough"]
const IMMUNITY := {"play_rough":29, "body_slam":7, "confusion":20}
const CAST := 3
var failures := 0
var cases := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var configured := true
	for id: String in IDS:
		var m := Roster.get_move(id)
		var ready: bool = m.kind == "projectile" and m.get("lens_beam_fx") == id
		if id in MELEE:
			ready = (m.kind == "dash" and m.get("dash_style") == id and m.get("locked_dash", false)
				and not m.get("dash_tracking", false) and m.get("requires_height_contact", false)
				and m.get("dash_speed") == Roster.get_move("leaf_blade").dash_speed
				and m.get("close_vfx") == id and m.get("directional_rush_fx") == id
				and not m.get("aerial", false) and not m.get("jump_strike", false))
		if id == "body_slam":
			ready = m.kind == "ground" and m.get("close_vfx") == id and m.has("slam_leap") and not m.has("locked_dash")
		if id == "hyper_beam":
			ready = ready and m.recovery == .75 and m.pp == 5 and m.power == 150
		if not ready:
			printerr("Missing four-move live configuration: ", id)
			failures += 1
			configured = false
			continue
		for scenario in ["diagonal", "near", "chase", "dodge", "cancel", "swap", "substitute", "jump", "cpu", "interrupt"]:
			await _play(id, scenario)
		if id in IMMUNITY:
			await _play(id, "status")
			await _play(id, "immune")
			await _play(id, "already_applied")
		if m.accuracy < 100: await _play(id, "accuracy")
	if configured:
		await _clash(64)
		await _clash(384)
	print("FOUR MOVE RUNTIME cases=", cases, " failures=", failures)
	quit(int(failures > 0))


func _play(id: String, mode: String) -> void:
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var team: Array[int] = [IDS[id]]
	var rivals: Array[int] = [254 if mode == "interrupt" else 252, 258]
	var cpu := mode == "cpu"
	if cpu: b.setup_teams(rivals, team)
	else: b.setup_teams(team, rivals)
	b.finish_entrance()
	var f: Fighter = b.enemy if cpu else b.player
	var e: Fighter = b.player if cpu else b.enemy
	var slot: int = f.species.moves.find(id)
	var move := f.move_at(slot)
	var melee := id in MELEE
	var slam := id == "body_slam"
	var boosted := mode in ["status", "immune", "substitute", "already_applied"]
	# Seed 14: 62 (accuracy), 5 (stat secondary); seed 6: 7 (ailment).
	b.hit_rng.seed = 1 if mode == "accuracy" else (14 if boosted else 0)
	b.condition_rng.seed = 6 if boosted else 0
	f.ability_id = 0
	e.ability_id = IMMUNITY[id] if mode == "immune" else 0
	if mode == "substitute": e.substitute_hp = 990
	if mode == "already_applied":
		if id == "play_rough": e.stages.attack = -6
		else: Status.apply(b, e, "麻痹" if id == "body_slam" else "混乱", f)
	var initial_attack := int(e.stages.attack)
	var initial_status := e.effects.size()
	f.position = Vector2(225, 370)
	e.position = Vector2(1500, 370)
	if mode in ["diagonal", "cpu"]:
		f.position = b.FLOOR.position
		e.position = b.FLOOR.end
	elif mode == "interrupt":
		e.position = f.position + Vector2.RIGHT * 42.0
	elif mode == "near":
		e.position = f.position + Vector2.RIGHT * (float(move.get("reach",55.0)) - 1.0)
	var heading := f.position.direction_to(e.position)
	var pp := int(f.pp_left[slot])
	var recovery := ceili(float(move.recovery) * (1.0 - .35 * f.speed_bias) * 60.0)
	var cooldown := ceili((1.0 + .075 * float(move.power)) *
		(1.0 - .35 * Fighter.bias(f.panel[5], Fighter.REFERENCE_SPEED)) / b.STEP)
	var launch := -1
	var close := -1
	var strike := -1
	var traveled := 0.0
	var turned := false
	var origin := Vector2.ZERO
	var counts := {"launch":0, "cast":0, "hit":0, "status":0, "damage":0, "end":0, "miss":0}
	var ok := true
	var max_visual_rise := 0.0
	var side_min := 0.0
	var side_max := 0.0
	var draws := [0]
	b.orb_effects.draw.connect(func(): draws[0] += 1)
	for tick in 135:
		var before := f.position
		var hp := e.hp
		if mode == "cancel" and tick == CAST + 1: b._cancel(f)
		if mode == "swap" and launch >= 0 and tick == launch + 2: b._begin_swap(1, 1)
		var dodge := mode == "dodge" and (
			(close >= 0 and tick == close + 8) if melee else (launch >= 0 and tick == launch + 26))
		var jump := mode == "jump" and launch >= 0 and e.jump_clock < 0 and (
			(f.position.distance_to(e.position) < 420.0 and close < 0) if melee else tick == launch + 11)
		if slam:
			dodge = mode == "dodge" and close >= 0 and tick == close + 15
			jump = mode == "jump" and close >= 0 and tick == close + 1
		var sideways := (mode == "chase" and launch >= 0) or dodge
		var moving := id == "hyper_beam" and mode == "chase" and launch >= 0
		var command := [slot] if tick == CAST else ([1] if moving and tick == launch + 2 else [])
		var punch := mode == "interrupt" and tick == CAST + 2
		if cpu:
			if tick == CAST:
				for i in f.moves.size():
					if i != slot: f.cooldowns[i] = 999
				ok = ok and b._computer_attack_slot(f.position.distance_to(e.position), e.position - f.position) == slot
			b.advance(Vector2.ZERO, false, [], Vector2.ZERO, command)
		else:
			b.advance(Vector2.DOWN if moving else Vector2.ZERO, false, command,
				Vector2.LEFT if punch else (Vector2.DOWN if sideways else Vector2.ZERO), [0] if punch else [], jump, false, dodge)
		if punch:
			# Pound interrupts real ranged windup, not a locked actor's armor.
			ok = ok and f.hp < f.panel[0] and (f.action_slot == slot) == melee and f.recovery_left == 0
		if tick == CAST:
			ok = ok and f.action_slot == slot
			if melee: ok = ok and f.pending_cast.get("rush_target") == e and f.facing.dot(heading) > .999
		if slam and f.action_slot == slot:
			var state: Dictionary = f.pending_cast.slam
			if tick == CAST: ok = ok and state.target == e and f.facing.dot(heading) > .999
			if f.height > 0 and launch < 0:
				launch = tick
				counts.launch += 1
			if state.committed and close < 0:
				close = tick
				turned = absf(f.facing.cross(heading)) > .01
			max_visual_rise = maxf(max_visual_rise, f.height)
			ok = ok and not f.has_locked_dash_armor() and f.action_power_multiplier == 1.0
		if melee and f.action_slot == slot:
			ok = ok and f.has_locked_dash_armor() and is_zero_approx(f.height) and f.action_power_multiplier == 1.0
			if f.lock_dash_pose == Fighter.LockDashPose.CLOSE:
				if close < 0: close = tick
				var offset := f.visual.position + Fighter.ANCHOR * f.visual.scale
				side_min = minf(side_min, offset.dot(f.facing.orthogonal()))
				side_max = maxf(side_max, offset.dot(f.facing.orthogonal()))
		if f.lock_dash_pose == Fighter.LockDashPose.STRIKE and strike < 0:
			strike = tick
			if mode == "jump": ok = ok and e.height >= 24.0
			ok = ok and f.recovery_left == recovery and f.cooldown_totals[slot] == cooldown
		for shot in b.projectiles:
			ok = ok and not melee and shot.target == e and shot.segments == 1
			if int(shot.frame) == b.frame_number:
				launch = tick
				counts.launch += 1
				origin = shot.position
				ok = ok and f.recovery_left == recovery and f.cooldown_totals[slot] == cooldown
			if id == "hyper_beam":
				ok = ok and shot.path.points[0] == origin and shot.path.points[-1] == shot.position
				if moving and tick >= launch + 10: ok = ok and f.position.distance_to(origin) < 15.0
			if absf(Vector2(shot.direction).cross(heading)) > .05: turned = true
		if id == "hyper_beam" and launch >= 0 and mode != "swap":
			ok = ok and not f.can_act() and f.action_slot == -1
			if moving and tick > launch:
				ok = ok and before.is_equal_approx(f.position)
		for fx in b.bursts:
			if fx.left != fx.max or fx.get("style") != id: continue
			match fx.kind:
				"directional_rush_launch":
					counts.launch += 1
					launch = tick
				"directional_rush_wake":
					var delta := f.position - before
					ok = ok and before.is_equal_approx(fx.position) and delta.distance_to(fx.direction * fx.span) < .05
					if mode == "chase" and traveled < 700.0: ok = ok and delta.normalized().dot(heading) > .999
					if absf(delta.normalized().cross(heading)) > .3: turned = true
					traveled += delta.length()
				"body_slam_landing":
					strike = tick
					counts.cast += 1
					counts.hit += int(fx.hit)
					ok = ok and f.recovery_left == recovery and f.cooldown_totals[slot] == cooldown
					if mode == "jump": ok = ok and e.height > 0.0
				"close_technique":
					counts[fx.phase] += 1
					ok = ok and tick == strike
				"lb_hit": counts.hit += 1
				"lb_confused": counts.status += 1
				"lb_miss": counts.miss += 1
				"lb_end":
					counts.end += 1
					ok = ok and fx.shot.path.points[0] == origin and fx.position == fx.shot.path.points[-1]
		if e.hp < hp:
			counts.damage += 1
			if melee or slam: ok = ok and tick == strike
			if mode == "jump": ok = ok and e.height >= 24.0
		if mode in ["diagonal","status"] and (tick == CAST + 2 or (launch >= 0 and tick == launch + 5) or e.hp < hp):
			b.orb_effects.queue_redraw()
			await process_frame
			RenderingServer.force_draw()
		while b.impact_beat.step(): pass
	var canceled := mode == "cancel" or (mode == "interrupt" and not melee)
	var spent := int(not canceled and not (slam and mode == "swap"))
	var hit := not canceled and mode not in ["swap","dodge","substitute","accuracy"] and not (mode == "jump" and (melee or slam))
	var applied: bool = (e.stages.attack == initial_attack - 1 if id == "play_rough" else (
		e.effects.size() > initial_status and (e.major == "麻痹" if id == "body_slam" else e.effects.has("混乱"))))
	ok = ok and counts.launch == int(not canceled) and counts.cast == spent * int(melee or slam) and counts.damage == int(hit)
	ok = ok and counts.hit == int(hit) and counts.status == int(mode == "status") and applied == (mode == "status")
	ok = ok and counts.end == int(id == "hyper_beam") * spent and int(f.pp_left[slot]) == pp - spent
	ok = ok and f.action_slot < 0 and f.lock_dash_pose == Fighter.LockDashPose.NONE and b.projectiles.is_empty()
	if canceled: ok = ok and launch < 0 and traveled == 0.0 and f.cooldown_totals[slot] < cooldown
	elif mode == "swap": ok = ok and b.enemy != e and b.enemy.hp == b.enemy.panel[0] and close < 0
	elif melee:
		ok = ok and close >= 0 and strike == close + 12 and (traveled < .1) == (mode in ["near", "interrupt"])
		ok = ok and side_min < -6 and side_max > 6
	elif slam:
		ok = ok and close == CAST + 24 and strike == close + 18 and max_visual_rise >= 150 and f.grounded()
	elif not hit:
		ok = ok and counts.miss == 1
	if mode == "chase": ok = ok and turned
	if mode in ["diagonal","status"]: ok = ok and draws[0] >= 3
	cases += 1
	print(id, "/", mode, " ok=", ok, " L/C/S=", [launch,close,strike], " ", counts)
	if not ok: failures += 1
	b.free()
	await process_frame


func _clash(rival: int) -> void:
	var battle := Battle.instantiate()
	root.add_child(battle)
	battle.set_physics_process(false)
	battle.setup(384, rival)
	battle.finish_entrance()
	battle.hit_rng.seed = 0
	battle.player.ability_id = 0
	battle.enemy.ability_id = 0
	battle.player.position = Vector2(225, 370)
	battle.enemy.position = Vector2(1500, 370)
	var opponent_move := "confusion" if rival == 64 else "hyper_beam"
	var slot: int = battle.enemy.species.moves.find(opponent_move)
	var held := 0
	var hits := 0
	var ends := 0
	var ok := true
	for tick in 240:
		battle.advance(Vector2.ZERO, false, [0] if tick == CAST else [], Vector2.ZERO, [slot] if tick == CAST else [])
		if not battle.ranged_clashes.is_empty():
			held += 1
			ok = ok and battle.projectiles.is_empty() and battle.ranged_clashes.size() == 1
			if held == 3:
				battle.ranged_clash_effects.queue_redraw()
				await process_frame
				RenderingServer.force_draw()
		for fx in battle.bursts:
			if fx.left != fx.max: continue
			if fx.kind == "lb_hit": hits += 1
			if fx.kind == "lb_end": ends += 1
		while battle.impact_beat.step(): pass
	ok = ok and held == battle.RANGED_CLASH_FRAMES and hits == int(rival == 64) and ends == (1 if rival == 64 else 2)
	ok = ok and battle.ranged_clashes.is_empty() and battle.projectiles.is_empty()
	ok = ok and battle.player.hp == battle.player.panel[0] and (battle.enemy.hp < battle.enemy.panel[0]) == (rival == 64)
	cases += 1
	print("hyper_beam vs ", opponent_move, " ok=", ok, " held=", held, " hit=", hits, " end=", ends)
	if not ok: failures += 1
	battle.free()
	await process_frame

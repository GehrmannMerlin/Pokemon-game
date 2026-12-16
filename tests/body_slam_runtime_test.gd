extends SceneTree
## Exercise the live 60 Hz scheduler; no hand-made hit events.
const Scene := preload("res://scenes/playtest/battle.tscn")
const Area := preload("res://scenes/playtest/bulldoze_area.gd")
const Fighter := preload("res://scenes/playtest/fighter.gd")
const Roster := preload("res://scripts/playtest/roster.gd")
const Status := preload("res://scripts/playtest/battle_status.gd")
const FLOOR := Area.FLOOR
const CENTER := FLOOR.position + FLOOR.size * 0.5
const CAST := 3
const APEX := 24
const LAND := 42
var failures := 0
var cases := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var m := Roster.get_move("body_slam")
	check(m.kind == "ground" and m.get("close_vfx") == "body_slam" and not m.has("locked_dash")
		and not m.has("directional_rush_fx") and not m.get("aerial", false)
		and not m.get("jump_strike", false) and m.power == 85 and m.pp == 15
		and m.accuracy == 100 and m.stamina == 17 and m.recovery == .26
		and m.official_secondary.ailment_chance == 30, "real #34 must be a grounded launch, not a locked dash")
	if not m.has("slam_leap"):
		printerr("Body Slam is missing the dedicated leap configuration")
		quit(1)
		return
	for ix in 27:
		for iy in 17:
			var p := FLOOR.position + FLOOR.size * Vector2(ix / 26.0, iy / 16.0)
			var r := Area.reach(m, p)
			var fraction := Area.covered_area(p, r) / FLOOR.get_area()
			check(absf(fraction - .25) < .00001, "clipped footprint differs from one quarter at %s" % p)
			if p in [CENTER, FLOOR.position, Vector2(CENTER.x, FLOOR.position.y)]:
				print("arena ", p, " radius=", r, " coverage=", fraction * 100, "%")
	for mode: String in ["diagonal", "near", "chase", "dodge", "late_shift", "early_shift",
			"cancel", "air_cancel", "interrupt", "swap", "post_swap", "incoming_inside",
			"incoming_outside", "substitute", "jump", "late_jump", "cpu", "status", "immune",
			"already_applied", "exit", "reenter", "rim", "outside", "fly", "ko", "caster_swap",
			"edge_rim", "edge_outside", "corner_rim", "corner_outside", "no_post_hit",
			"blocked_at_height", "no_target", "wave_interrupt", "dash_out", "pressure"]:
		await _play(mode)
	for species in Roster.all():
		if "body_slam" in species.moves:
			await _play("loadout", Roster.playtest_id(species))
	await _clash_guard()
	# Let the dummy audio mixer release the last clash stream before SceneTree quits.
	await create_timer(.25).timeout
	print("BODY SLAM RUNTIME cases=", cases, " failures=", failures)
	quit(int(failures > 0))


func _play(mode: String, id := 143) -> void:
	var initial_failures := failures
	var b := Scene.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var team: Array[int] = [id, 258]
	var rival := 254 if mode == "interrupt" else (384 if mode == "fly" else 252)
	if mode == "wave_interrupt": rival = 64
	if mode == "dash_out": rival = 19
	var rivals: Array[int] = [rival, 255]
	var cpu := mode == "cpu"
	if cpu: b.setup_teams(rivals, team)
	else: b.setup_teams(team, rivals)
	b.finish_entrance()
	var f: Fighter = b.enemy if cpu else b.player
	var e: Fighter = b.player if cpu else b.enemy
	var slot: int = f.species.moves.find("body_slam")
	var move := f.move_at(slot)
	var boosted := mode in ["status", "immune", "substitute", "already_applied"]
	b.hit_rng.seed = 14 if boosted else 0
	b.condition_rng.seed = 6 if boosted else 0
	f.ability_id = 0
	e.ability_id = 7 if mode == "immune" else (46 if mode == "pressure" else 0)
	if mode == "substitute": e.substitute_hp = 990
	if mode == "already_applied": Status.apply(b, e, "麻痹", f)
	f.position = Vector2(220, 400)
	e.position = CENTER
	if mode in ["diagonal", "cpu"]:
		f.position = FLOOR.position
		e.position = FLOOR.end
	elif mode in ["near", "interrupt"]:
		e.position = f.position + Vector2.RIGHT * 42.0
	elif mode.begins_with("edge_"):
		e.position = Vector2(CENTER.x, FLOOR.position.y)
	elif mode.begins_with("corner_"):
		e.position = FLOOR.position
	var origin := f.position
	var initial_target := e.position
	var pp := int(f.pp_left[slot])
	var recovery := ceili(float(move.recovery) * (1.0 - .35 * f.speed_bias) * 60.0)
	var cooldown := ceili((1.0 + .075 * float(move.power)) *
		(1.0 - .35 * Fighter.bias(f.panel[5], Fighter.REFERENCE_SPEED)) / b.STEP)
	var commit := Vector2.ZERO
	var radius := 0.0
	var landings := 0
	var damage := 0
	var status := 0
	var hit_marks := 0
	var canceled := mode in ["cancel", "air_cancel", "interrupt", "swap", "ko", "caster_swap", "wave_interrupt"]
	var denied := mode in ["blocked_at_height", "no_target"]
	var hit := not (denied or canceled or mode in ["dodge", "dash_out", "substitute", "jump", "fly",
		"exit", "outside", "edge_outside", "corner_outside", "no_post_hit", "incoming_outside"])
	var draw_count := [0]
	b.orb_effects.draw.connect(func(): draw_count[0] += 1)
	for tick in 104:
		var n := tick - CAST
		var old_height := f.height
		if mode == "cancel" and n == 1 or mode == "air_cancel" and n == 32: b._cancel(f)
		if mode == "swap" and n == 11: b._begin_swap(1, 1)
		if mode == "caster_swap" and n == 16: b._begin_swap(0, 1)
		if mode == "no_target" and n == -2: b._begin_swap(1, 1)
		if mode == "ko" and n == 18: e.hp = 0
		if mode == "post_swap" and n == APEX + 1: b._begin_swap(1, 1)
		if mode in ["incoming_inside", "incoming_outside"] and n == APEX + 3:
			b._switch_party_member(1, 1, commit + Vector2.RIGHT * (100 if mode == "incoming_inside" else 620))
			e = b.enemy
			e.ability_id = 0
		if mode in ["exit", "no_post_hit", "reenter"] and n == APEX + 2: e.position = commit + Vector2.RIGHT * 580.0
		if mode == "reenter" and n == LAND: e.position = commit + Vector2.RIGHT * 230.0
		if mode == "no_post_hit" and n == LAND + 1: e.position = commit
		if (mode.ends_with("rim") or mode in ["outside", "edge_outside", "corner_outside"]) and n == LAND:
			e.position = commit + Vector2.RIGHT * (radius + (1.0 if mode.ends_with("outside") else 0.0))
		var hp := e.hp
		var dodge := (mode == "dodge" and n == LAND - 3 or mode == "late_shift" and n == LAND - 1
			or mode == "early_shift" and n == LAND - 12)
		var jumping := mode in ["jump", "fly"] and n == APEX + 1 or mode == "late_jump" and n == LAND - 4
		var punch := mode == "interrupt" and n == 2
		var dash := mode == "dash_out" and n == APEX + 1
		var command := [slot] if n == 0 else []
		var direction := Vector2.DOWN if mode == "chase" and n >= 8 and n <= LAND else Vector2.ZERO
		if dash: direction = Vector2.RIGHT
		if cpu:
			if n == 0:
				for i in f.moves.size():
					if i != slot: f.cooldowns[i] = 999
				check(b._computer_attack_slot(f.position.distance_to(e.position), e.position - f.position) == slot, "CPU full-court")
			b.advance(Vector2.ZERO, false, [], Vector2.ZERO, command)
		else:
			b.advance(Vector2.ZERO, mode == "blocked_at_height" and n == -1, command,
				Vector2.LEFT if punch else direction, [0] if punch or dash else (
					[1] if mode == "wave_interrupt" and n == 0 else []), jumping, false, dodge)
		if n == 0 and not denied:
			check(f.action_slot == slot and f.pending_cast.has("slam"), "%s start" % mode)
			check(f.facing.dot(origin.direction_to(initial_target)) > .999, "%s initial lock" % mode)
		if punch: check(f.hp < f.panel[0] and f.action_slot < 0, "interrupt is real")
		if mode == "wave_interrupt" and old_height > 0 and f.action_slot < 0:
			check(f.hp < f.panel[0] and f.height == 0, "real wave can hit a leaping caster")
		if f.action_slot == slot and f.pending_cast.has("slam"):
			var s: Dictionary = f.pending_cast.slam
			check(not f.has_locked_dash_armor() and f.jump_clock < 0 and f.action_power_multiplier == 1.0,
				"%s no dash armor/extra jump" % mode)
			check(s.elapsed == n and s.committed == (n >= APEX), "%s telegraph timing" % mode)
			if n <= 6: check(f.position == origin and f.grounded(), "startup crouch")
			elif n <= APEX: check(f.height > old_height and f.position != origin, "ascent")
			else: check(f.height < old_height and f.height > 0, "descent")
			if n == APEX:
				commit = s.center
				radius = s.radius
				check(f.height >= 150 and commit == e.position and radius == Area.reach(move, commit), "%s apex snapshot" % mode)
				if mode == "chase": check(commit != initial_target, "tracked a moving foe up to apex")
			if n > APEX: check(s.center == commit and s.radius == radius, "%s drifted after apex" % mode)
			if n in [8, APEX, LAND - 3] and mode == "diagonal":
				await process_frame
				RenderingServer.force_draw()
		for fx in b.bursts:
			if fx.left != fx.max or fx.get("style") != "body_slam": continue
			if fx.kind == "body_slam_landing":
				landings += 1
				hit_marks += int(fx.hit)
				check(n == LAND and f.grounded() and f.position == commit and commit == fx.center and radius == fx.radius,
					"%s frame and footprint" % mode)
				check(f.recovery_left == recovery and f.cooldown_totals[slot] == cooldown, "%s recovery" % mode)
				if mode == "chase": check(commit != e.position, "no late correction")
				if mode == "dash_out": check(commit.distance_to(e.position) > radius, "quick attack escapes")
				if mode == "diagonal":
					await process_frame
					RenderingServer.force_draw()
			elif fx.kind == "close_technique" and fx.phase == "status":
				status += 1
			else: check(false, "old rush / impact event %s" % fx.kind)
		if e.hp < hp and e.hp >= 0:
			damage += 1
			check(n == LAND, "%s no pre-contact or afterglow hits" % mode)
		while b.impact_beat.step(): pass
	var spent := int(not canceled and not denied)
	check(int(f.pp_left[slot]) == pp - spent * (2 if mode == "pressure" else 1) and landings == spent, "%s PP and landing count" % mode)
	check(damage == int(hit) and hit_marks == int(hit), "%s damage=%d hit events=%d" % [mode,damage,hit_marks])
	check(status == int(mode == "status"), "%s actual new paralysis only" % mode)
	if mode == "status": check(e.major == "麻痹", "paralysis")
	if mode == "immune": check(e.major != "麻痹", "immune")
	if mode == "substitute": check(e.substitute_hp < 990, "real substitute intercept")
	if mode == "wave_interrupt": check(f.hp < f.panel[0], "aerial caster is targetable")
	if mode == "diagonal": check(draw_count[0] >= 4, "redraw during leap, descent and touchdown")
	if canceled: check(f.cooldown_totals[slot] < cooldown, "%s partial cooldown" % mode)
	check(f.grounded() and f.action_slot == -1 and f.pending_cast.is_empty() and b.projectiles.is_empty(),
		"%s no residual cast/height after landing, cancel or denial" % mode)
	cases += 1
	print("slam/", mode, " #", id, " ok=", initial_failures == failures, " hits=", damage)
	b.free()
	await process_frame


func _clash_guard() -> void:
	var b := Scene.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	b.setup(36, 36)
	b.finish_entrance()
	b.player.ability_id = 0
	b.enemy.ability_id = 0
	b.player.position = FLOOR.position
	b.enemy.position = FLOOR.end
	var held := 0
	var ready := 0
	for tick in 250:
		var clash: bool = not b.ranged_clashes.is_empty()
		var beams := [2] if tick == CAST else []
		if clash:
			held += 1
			if b.player.can_act(): ready += 1
		b.advance(Vector2.ZERO, false, [0] if clash else beams, Vector2.ZERO, beams)
		check(not b.player.pending_cast.has("slam") and b.player.grounded(), "clash prevents launching")
		while b.impact_beat.step(): pass
	print("clash held=", held, " ready=", ready)
	check(held == b.RANGED_CLASH_FRAMES and ready > 0, "real psyshock clash and available action")
	cases += 1
	b.free()
	await process_frame


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", label)

extends SceneTree
## Drive live actions at 60 Hz and inspect the same projectile / UI state as the battle.
const Battle = preload("res://scenes/playtest/battle.tscn")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const Roster = preload("res://scripts/playtest/roster.gd")
const FRAMES := 600
const AT := 3
var fails := 0
var cases := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var move := Roster.get_move("hyper_beam")
	check(move.get("recharge_frames", 0) == FRAMES, "move data must specify 600 ticks unchanged by speed")
	var menu := preload("res://scenes/playtest/main.gd").new()
	check("10 秒" in menu._describe_move(move), "move description shows the recharge cost")
	menu.free()
	for scenario: String in ["hit", "accuracy", "dodge", "immune", "clash", "interrupted",
			"flight", "forced_swap", "enemy", "fast", "knockback"]:
		await _play(scenario)
	await create_timer(.25).timeout
	print("HYPER BEAM RECHARGE cases=", cases, " failures=", fails)
	quit(int(fails > 0))


func _play(scenario: String) -> void:
	var initial_fails := fails
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var cpu := scenario == "enemy"
	var caster: Array[int] = [386 if scenario == "fast" else 384, 258]
	var rival_id := 384 if scenario == "clash" else (92 if scenario in ["immune", "knockback"] else 252)
	if scenario == "interrupted": rival_id = 254
	var rival: Array[int] = [rival_id, 255]
	if cpu: b.setup_teams(rival, caster)
	else: b.setup_teams(caster, rival)
	b.finish_entrance()
	var f: Fighter = b.enemy if cpu else b.player
	var e: Fighter = b.player if cpu else b.enemy
	f.ability_id = 0
	e.ability_id = 0
	f.position = Vector2(225, 370)
	e.position = Vector2(1500, 370)
	if scenario == "interrupted" or scenario == "knockback":
		e.position = f.position + Vector2.RIGHT * (42.0 if scenario == "interrupted" else 92.0)
	b.hit_rng.seed = 1 if scenario == "accuracy" else 0
	var slot: int = f.species.moves.find("hyper_beam")
	var m := f.move_at(slot)
	var pp := int(f.pp_left[slot])
	var hp := e.hp
	var cast_at := 2 + AT if scenario == "flight" else AT
	var released := -1
	var ended := -1
	var holding := 0
	var f_x := 0.0
	var f_hp := f.hp
	var took_hit := false
	var limit := 660 if scenario in ["hit", "fast"] else (220 if scenario == "clash" else 130)
	for tick in limit:
		if scenario == "forced_swap" and released >= 0 and tick == released + 12: f.hp = 0
		if scenario == "hit" and released >= 0 and tick == released + 10:
			b._cancel(f)
			check(f.get("recharge_left") == FRAMES - 9, "cancel cannot skip post-fire recharge")
		var dodge := scenario == "dodge" and released >= 0 and tick == released + 27
		var punch := scenario == "interrupted" and tick == AT + 2
		if scenario == "knockback" and released >= 0 and tick == released + 11:
			e.position = f.position + Vector2.RIGHT * 42.0
			punch = true
		var relative := tick - released
		var attack: Array = [slot] if tick == cast_at else []
		var jump := scenario == "flight" and tick == 0
		var step := Vector2.ZERO
		var shift := false
		# Exercise each action independently while still locked, especially after the short base recovery.
		if released >= 0 and relative in range(70, FRAMES + 1):
			step = Vector2.DOWN
			jump = relative % 4 == 0 and relative != FRAMES
			shift = relative % 4 == 1
			if relative % 4 == 2: attack = [(slot + 1) % f.moves.size()]
		if scenario == "flight" and released >= 0 and relative == 7: jump = true
		var against: Array = [0] if punch or (scenario == "clash" and tick == cast_at) else []
		if cpu: b.advance(Vector2.ZERO, false, [], step, attack, jump, false, shift)
		else: b.advance(step, jump, attack, Vector2.LEFT if punch else (Vector2.DOWN if dodge else Vector2.ZERO),
			against, false, shift, dodge)
		if not b.ranged_clashes.is_empty(): holding += 1
		var recharge := int(f.get("recharge_left") if f.get("recharge_left") != null else 0)
		if released < 0:
			var launched: bool = b.projectiles.any(func(s): return s.source == f and s.move.official_move_id == 63)
			if launched:
				released = tick
				f_x = f.position.y
				check(recharge == FRAMES, "%s releases into full lock, before impact" % scenario)
				check(f.recovery_left == ceili(float(m.recovery) * (1.0 - .35 * f.speed_bias) * 60.0),
					"short animation recovery unchanged")
				var cd := ceili((1.0 + .075 * m.power) * (1.0 - .35 * Fighter.bias(f.panel[5], Fighter.REFERENCE_SPEED)) / b.STEP)
				check(f.cooldowns[slot] == cd, "shared power/Speed-based cooldown unchanged")
				if scenario == "hit":
					check(recharge > 0 and b.hud.skill_buttons[0].disabled and b.hud._badge_text(f, "回气") == "回气 10秒",
						"live HUD disables buttons and shows 10 seconds")
			else:
				check(recharge == 0, "%s no lock during charge" % scenario)
		elif f.hp > 0:
			check(recharge == maxi(0, FRAMES - relative), "%s frame %d locked=%d" % [scenario, relative, recharge])
			if relative < FRAMES:
				check(not f.can_act() and f.action_slot == -1 and f.dodge_clock == -1,
					"%s no player/CPU move or dodge" % scenario)
				if not cpu and relative % 45 == 0:
					check(not b.switch_player_to_slot(1), "manual switch cannot skip recharge")
				if scenario != "knockback": check(is_equal_approx(f.position.y, f_x), "locomotion kept frozen")
				if scenario == "flight" and relative == 7:
					check(f.flight_state == Fighter.FlightState.FLYING and f.height > 0, "existing flight held; jump cannot dive")
				if scenario in ["hit", "fast"]: check(f.grounded(), "jump input cannot lift from ground")
				if scenario == "hit" and relative == 599 and recharge > 0:
					check(b.hud._badge_text(f, "回气") == "回气 1秒", "final tick shown, not rounded down")
			elif relative == FRAMES:
				ended = tick
				check(f.can_act() and b.can_switch_party() and f.position.y > f_x and not b.hud.skill_buttons[0].disabled,
					"motion, skills and swap return on exact 600th tick")
				break
		elif scenario == "forced_swap":
			check(recharge == 0, "faint clears the outgoing fighter lock")
		if f.hp < f_hp and f.hp > 0: took_hit = true
		if scenario == "hit" and b.impact_beat._stop_left > 0:
			var hit_stop_frame: int = b.frame_number
			b._physics_process(b.STEP)
			check(b.frame_number == hit_stop_frame and int(f.get("recharge_left")) == recharge,
				"real hit-stop does not advance the recharge counter")
		while b.impact_beat.step(): pass
	if scenario == "interrupted":
		check(released < 0 and f.action_slot < 0 and int(f.pp_left[slot]) == pp and took_hit,
			"genuine wound before firing imposes no lock or PP consumption")
	else:
		check(released >= 0 and int(f.pp_left[slot]) == pp - 1, "one real release")
	if scenario in ["hit", "fast"]: check(ended - released == FRAMES and e.hp < hp, "actual successful hit and fixed 10 seconds")
	if scenario in ["accuracy", "dodge", "immune", "clash"]: check(e.hp == hp, "authentic miss, dodge, immunity, or tie")
	if scenario == "clash": check(holding == b.RANGED_CLASH_FRAMES, "real full clash")
	if scenario == "enemy": check(f == b.enemy and b._computer_input() == {"direction":Vector2.ZERO,"slot":-1,"jump":false},
		"AI waits, same rule")
	if scenario == "knockback": check(took_hit and f.position.x < 225.0, "hit can move locked caster")
	if scenario == "forced_swap": check(b.player != f and b.player.hp > 0 and b.player.get("recharge_left") == 0,
		"automatic KO replacement remains playable")
	cases += 1
	print("hyper recharge/", scenario, " ok=", fails == initial_fails)
	b.free()
	await process_frame


func check(ok: bool, label: String) -> void:
	if not ok:
		fails += 1
		if fails <= 20:
			printerr("FAIL: ", label)

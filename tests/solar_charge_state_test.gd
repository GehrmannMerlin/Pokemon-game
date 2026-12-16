extends SceneTree
## Real Solar Beam input, cast, PP, cooldown, HUD, AI and exit paths.
const Battle = preload("res://scenes/playtest/battle.tscn")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const SolarCharge = preload("res://scripts/playtest/solar_charge.gd")
const Roster = preload("res://scripts/playtest/roster.gd")
const Status = preload("res://scripts/playtest/battle_status.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", reason)


func _run() -> void:
	_state()
	_check(await _two_presses(), "complete player scenario")
	_check(_cpu(), "complete AI scenario")
	for mode: String in ["abort", "retry", "switch", "ko", "win", "end_early", "spite", "last_pp", "suppressed", "jump", "pressure"]:
		_check(_transition(mode), "complete " + mode)
	var neutral := _damage("")
	_check(neutral > 0, "neutral shot hit")
	for kind: String in ["rain", "sand", "snow", "sun"]:
		var damage := _damage(kind)
		_check(damage > 0 and (damage == neutral if kind == "sun" else absi(neutral - 2 * damage) <= 2), "power in " + kind)
	print("SOLAR CHARGE ", checks, " checks, failures=", failures)
	await create_timer(.35, true, false, true).timeout
	quit(int(failures > 0))


func _state() -> void:
	var state := SolarCharge.new()
	var move := Roster.get_move("solar_beam")
	for weather: String in ["", "rain", "sand", "snow", "sun"]:
		_check(state.needs_charge(move, weather) == (weather != "sun"), "weather gate " + weather)
		_check(not state.needs_charge(Roster.get_move("leaf_blade"), weather), "unrelated move")
	state.store(1)
	_check(state.allows(1) and not state.allows(0), "stored slot is exclusive")
	_check(not state.needs_charge(move, ""), "stored shot does not charge again")
	state.clear()
	_check(not state.active() and state.allows(0), "clear releases all slots")


func _battle(id: int, cpu := false):
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	if cpu:
		b.setup(252, id)
	else:
		var team: Array[int] = [id, 258]
		var foe: Array[int] = [252]
		b.setup_teams(team, foe)
	b.finish_entrance()
	b.player.ability_id = 0
	b.enemy.ability_id = 0
	b.player.position = Vector2(280, 450)
	b.enemy.position = Vector2(1250, 450)
	b.hit_rng.seed = 0
	b.condition_rng.seed = 0
	return b


func _wait(b, ticks: int) -> void:
	for i in ticks:
		b.advance(Vector2.ZERO, false, [])
		while b.impact_beat.step(): pass


func _windup(b, f: Fighter) -> void:
	for i in 90:
		if f.action_slot < 0: return
		_wait(b, 1)
	_check(false, "windup did not finish")


func _click(button: Button) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = button.get_global_transform_with_canvas() * (button.size * .5)
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)


func _two_presses() -> bool:
	var b = _battle(357)
	var f: Fighter = b.player
	var slot: int = f.species.moves.find("solar_beam")
	var pp := f.pp_left.duplicate()
	var hp := int(b.enemy.hp)
	var energy := f.stamina
	var key := "battle_skill_%d" % (slot + 1)
	var full_cd := ceili((1.0 + .075 * f.moves[slot].power) * (1.0 - .35 * Fighter.bias(
		f.panel[5], Fighter.REFERENCE_SPEED)) / b.STEP)
	b.ai_attack_pause = 9999
	Input.action_press(key)
	if not Input.is_action_just_pressed(key): await process_frame
	b._physics_process(b.STEP)
	_check(f.pending_cast.get("solar_phase") == "charge" and f.windup_left > 0, "first press charges")
	_check(f.stamina == energy - f.moves[slot].stamina, "pay once on first press")
	_check(f.cooldowns[slot] == 0 and not f.solar_charge.active(), "windup is not a stored shot")
	await process_frame
	await process_frame
	b.weather.start("sun", b.frame_number)
	_windup(b, f)
	_check(f.solar_charge.slot == slot and b.projectiles.is_empty(), "sun during windup does not auto-fire")
	_check(f.cooldowns[slot] == full_cd and f.cooldown_totals[slot] == full_cd, "normal slot cooldown")
	_check(f.pp_left == pp and b.enemy.hp == hp and f.last_move == "", "no charge hit, PP or last release")
	if not f.solar_charge.active():
		Input.action_release(key)
		b.free()
		return false
	_check(b.hud.skill_buttons.all(func(btn): return btn.disabled), "cooling shot and other buttons disabled")
	_check(b.hud._badge_text(f, "聚能").contains("冷却"), "HUD countdown")
	_wait(b, f.recovery_left)
	_check(not b._start_move(f, b.enemy, Vector2.ZERO, 0), "cannot bypass lock via direct skill start")
	var origin := f.position
	b.advance(Vector2.DOWN, false, [0, slot, 2, 3])
	_check(f.action_slot == -1 and f.position.y > origin.y, "other slots and premature second press blocked; movement free")
	b.advance(Vector2.UP, false, [], Vector2.ZERO, [], false, true)
	_check(f.dodge_clock >= 0, "Shift still works")
	_wait(b, Fighter.DODGE_TOTAL_FRAMES)
	b.advance(Vector2.ZERO, true, [])
	_check(f.height_action_active(), "flight still works")
	b.advance(Vector2.ZERO, true, [])
	_wait(b, f.cooldowns[slot] - 2)
	b.advance(Vector2.ZERO, false, [slot])
	_check(f.action_slot < 0 and f.cooldowns[slot] == 1 and b.hud._badge_text(f, "聚能").contains("1秒"),
		"last cooling tick rejects early input")
	_wait(b, 1)
	b._physics_process(b.STEP)
	Input.action_release(key)
	_wait(b, 60)
	b.advance(Vector2.ZERO, false, [0, 2, 3])
	_check(f.action_slot < 0 and f.solar_charge.active() and f.pp_left == pp and b.enemy.hp == hp,
		"holding the first key never fires; other moves stay locked past cooldown")
	f.stamina = 1.0
	f.recovery_delay = 60
	b.hud.refresh()
	_check(b.hud.skill_buttons[0].disabled and not b.hud.skill_buttons[slot].disabled, "only stored shot clickable")
	_check(b.hud._badge_text(f, "聚能").contains("再按 I"), "ready indicator uses actual key")
	_click(b.hud.skill_buttons[0])
	_check(b._clicked_skill_slots == 0, "locked mouse input never queues")
	_click(b.hud.skill_buttons[slot])
	_check(b._clicked_skill_slots == (1 << slot), "ready button queues only Solar Beam")
	b._physics_process(b.STEP)
	_check(f.pending_cast.get("solar_phase") == "fire" and f.stamina == 1.0, "second press fires without paying twice")
	_check(f.solar_charge.active() and f.pp_left == pp and b.hud.skill_buttons[0].disabled, "lock retained until emission")
	_windup(b, f)
	_check(not f.solar_charge.active() and not b.hud.skill_buttons[0].disabled, "other slots unlock on emission")
	_check(f.cooldowns[slot] == full_cd and f.pp_left[slot] == pp[slot] - 1, "one PP and ordinary post-shot cooldown")
	_check(b.projectiles.size() == 1 and f.last_move == "日光束", "one actual beam")
	_wait(b, 75)
	_check(b.enemy.hp < hp and f.pp_left[slot] == pp[slot] - 1, "beam reaches target")
	f.stamina = f.max_stamina
	b.advance(Vector2.ZERO, false, [0])
	_check(f.action_slot == 0, "unlocked skill actually starts")
	b.free()
	return true


func _cpu() -> bool:
	var b = _battle(357, true)
	var f: Fighter = b.enemy
	var slot: int = f.species.moves.find("solar_beam")
	var offset: Vector2 = b.player.position - f.position
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [slot])
	_windup(b, f)
	_check(f.solar_charge.slot == slot and not b.player.solar_charge.active(), "charge belongs only to CPU")
	_check(b._computer_attack_slot(offset.length(), offset) == -1, "AI does not request locked moves")
	# AI pauses count down inside _computer_input(), not inside advance().
	var premature := false
	for tick in f.cooldowns[slot]:
		var request: Dictionary = b._computer_input()
		premature = premature or request.slot >= 0
		b.advance(Vector2.ZERO, false, [], request.direction, [], request.jump)
	var request: Dictionary = b._computer_input()
	_check(not premature and request.slot == slot, "AI requests a second press only when ready")
	b.advance(Vector2.ZERO, false, [], request.direction, [request.slot], request.jump)
	_windup(b, f)
	_check(not f.solar_charge.active() and f.pp_spent[slot] == 1 and b.projectiles.size() == 1, "AI fires")
	b.free()
	return true


func _transition(mode: String) -> bool:
	var b = _battle(338)
	var f: Fighter = b.player
	var slot: int = f.species.moves.find("solar_beam")
	if mode == "suppressed":
		b.weather.start("sun", b.frame_number)
		b.enemy.ability_id = 13
	if mode == "last_pp": f.pp_left[slot] = 1
	if mode == "pressure": b.enemy.ability_id = 46
	b.advance(Vector2.ZERO, false, [slot])
	if mode == "abort":
		b._cancel(f)
		_check(not f.solar_charge.active() and f.pp_spent[slot] == 0 and f.pending_cast.is_empty(), "interrupted charge")
	elif mode == "end_early":
		b.enemy.hp = 0
		_wait(b, 1)
		_check(not f.solar_charge.active() and f.action_slot < 0 and f.pending_cast.is_empty(), "battle ends during charge")
	else:
		_windup(b, f)
		_check(f.solar_charge.slot == slot and f.pp_spent[slot] == 0, mode + " stores third slot")
		match mode:
			"switch":
				_check(not b.switch_player_to_slot(0) and f.solar_charge.active(), "failed switch keeps charge")
				_check(b.switch_player_to_slot(1), "charge permits party switch")
				_wait(b, 100)
				_check(f != b.player and not f.solar_charge.active() and not b.player.solar_charge.active(), "switch clears lock")
			"ko", "win":
				if mode == "ko": f.hp = 0
				else: b.enemy.hp = 0
				_wait(b, 1)
				_check(not f.solar_charge.active(), mode + " clears lock")
			"spite":
				f.last_move = "日光束"
				f.pp_left[slot] = 4
				Status.apply(b, f, "怨恨", b.enemy)
				_check(not f.has_pp(slot) and not f.solar_charge.active(), "last PP drained cannot trap user")
			"jump":
				b.advance(Vector2.ZERO, true, [])
				_check(f.jump_clock >= 0 and f.solar_charge.active(), "grounded user can jump with charge")
			"retry", "last_pp", "pressure":
				_wait(b, f.cooldowns[slot])
				b.advance(Vector2.ZERO, false, [slot])
				if mode == "retry":
					b._cancel(f)
					_check(f.solar_charge.active() and f.pp_spent[slot] == 0, "interrupted release preserves charge")
					_wait(b, f.cooldowns[slot])
					b.advance(Vector2.ZERO, false, [slot])
				_windup(b, f)
				var spent := 2 if mode == "pressure" else 1
				_check(not f.solar_charge.active() and f.pp_spent[slot] == spent and b.projectiles.size() == 1, mode + " fires")
	b.free()
	return true


func _damage(weather: String) -> int:
	var b = _battle(420)
	var f: Fighter = b.player
	var slot: int = f.species.moves.find("solar_beam")
	if weather != "": b.weather.start(weather, b.frame_number)
	b.advance(Vector2.ZERO, false, [slot])
	if weather == "sun":
		_check(f.windup_left == ceili(.18 * (1.0 - .25 * f.speed_bias) * 60.0), "sunny single short cast")
	else:
		_windup(b, f)
		_check(f.solar_charge.slot == slot and f.pp_spent[slot] == 0, weather + " stores first slot")
		b.weather.next_pulse = -1 # Isolate move damage from sand/snow residuals.
		_wait(b, f.cooldowns[slot])
		b.advance(Vector2.ZERO, false, [slot])
	var hp := int(b.enemy.hp)
	_wait(b, 110)
	var damage := hp - int(b.enemy.hp)
	_check(damage > 0 and not f.solar_charge.active() and f.pp_spent[slot] == 1, weather + " single release")
	b.free()
	return damage

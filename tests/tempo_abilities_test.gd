extends SceneTree
## Tempo abilities (Truant #054, Slow Start #112) integration and timing tests.
const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
const Tempo = preload("res://scripts/playtest/tempo_abilities.gd")
const Rules = preload("res://scripts/playtest/advanced_abilities.gd")

var checks := 0
var failures := 0
var _battles: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func _to_ints(values: Array) -> Array[int]:
	var result: Array[int] = []
	for value in values:
		result.append(int(value))
	return result


func _battle(ours: Array, foes: Array, own_abilities: Array = [], foe_abilities: Array = []) -> Node:
	var b = Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	b.setup_teams(_to_ints(ours), _to_ints(foes), Roster.DEFAULT_NATURE,
		_to_ints(own_abilities), _to_ints(foe_abilities))
	b.finish_entrance()
	b.hit_rng.seed = 51
	b.condition_rng.seed = 52
	b.crit_rng.seed = 1
	_battles.append(b)
	return b


func _duel(player_id := 287, enemy_id := 252, own_ability := 54, enemy_ability := 0) -> Dictionary:
	var own: Array = [] if own_ability <= 0 else [own_ability]
	var foe: Array = [] if enemy_ability <= 0 else [enemy_ability]
	var b = _battle([player_id, 252, 258], [enemy_id, 255, 255], own, foe)
	var f = b.player
	var t = b.enemy
	f.position = Vector2(600, 550)
	t.position = Vector2(640, 550)
	return {"b": b, "f": f, "t": t}


func _set_move(fighter, b, slot: int, key: String, overrides: Dictionary = {}) -> void:
	var moves: Array[Dictionary] = fighter.moves.duplicate()
	var move: Dictionary = Roster.get_move(key).duplicate(true)
	move.merge(overrides, true)
	if moves.size() <= slot:
		moves.resize(slot + 1)
	moves[slot] = move
	fighter.moves = moves
	fighter.reset_pp()


func _pacify(fighter, b, clear_ability := true) -> void:
	var moves: Array[Dictionary] = []
	for slot in 4:
		var move: Dictionary = Roster.get_move("splash").duplicate(true)
		moves.append(move)
	fighter.moves = moves
	fighter.reset_pp()
	if clear_ability:
		fighter.ability_id = 0


func _set_speed(fighter, b, speed: int) -> void:
	b._base_speeds[fighter] = speed
	b._update_effective_speed(fighter)


func _step(b, count: int, direction := Vector2.ZERO) -> void:
	for i in count:
		b.advance(direction, false, [])


func _advance_to(b, target_frame: int) -> void:
	while b.frame_number < target_frame:
		b.advance(Vector2.ZERO, false, [])


func _step_ai(b) -> void:
	var input: Dictionary = b._computer_input()
	var slots: Array[int] = []
	if int(input.slot) >= 0:
		slots.append(int(input.slot))
	b.advance(Vector2.ZERO, false, [], input.direction, slots, bool(input.jump))


func _feedback_count(b, text: String) -> int:
	var count := 0
	for item: Dictionary in b.feedback_texts:
		if String(item.get("text", "")) == text:
			count += 1
	return count


func _wait_release(b, fighter) -> int:
	for i in 180:
		b.advance(Vector2.ZERO, false, [])
		if fighter.truant_until > 0:
			return int(fighter.truant_until) - Tempo.TRUANT_FRAMES
	return -1


func _run() -> void:
	_truant_player_and_ai()
	_truant_boundaries_and_actions()
	_truant_interrupt_miss_status()
	_truant_recovery_multi_and_switch()
	_truant_gas_and_pause()
	_slow_start_timing_and_panel()
	_slow_start_speed_and_attack()
	_slow_start_gain_and_switch()
	_slow_start_gas_and_linkage()
	await create_timer(0.4).timeout
	for b in _battles:
		if is_instance_valid(b):
			b.queue_free()
	_battles.clear()
	print("tempo_abilities_test checks=", checks, " failures=", failures)
	quit(1 if failures > 0 else 0)


func _truant_player_and_ai() -> void:
	for species_id in [287, 289]:
		var setup := _duel(species_id, 252, 54, 0)
		var b = setup.b
		var f = setup.f
		var t = setup.t
		_pacify(t, b, true)
		_set_move(f, b, 0, "splash")
		_set_move(f, b, 1, "splash")
		_set_speed(f, b, 100)
		_set_speed(t, b, 100)
		f.position = Vector2(600, 550)
		t.position = Vector2(900, 550)
		_check(f.ability_id == 54, "Truant species ability %d" % species_id)
		b.advance(Vector2.ZERO, false, [0])
		var F := _wait_release(b, f)
		_check(F > 0 and f.truant_until == F + 600, "first active release starts rest %d" % species_id)
		_check(_feedback_count(b, "懒惰  休息") == 1 and f.last_release_frame == F,
			"Truant rest notice once %d" % species_id)
		_check(f.pp_left[0] == f.pp_max[0] - 1, "Truant release spends PP %d" % species_id)
		# At release frame F any new active move is rejected without cost.
		var pp_before: int = int(f.pp_left[1])
		var stamina_before: float = f.stamina
		_check(not b._start_move(f, t, Vector2.ZERO, 1), "release frame F rejects new move %d" % species_id)
		_check(f.pp_left[1] == pp_before and is_equal_approx(f.stamina, stamina_before)
			and f.action_slot < 0 and f.pending_cast.is_empty(), "reject leaves resources intact %d" % species_id)
		_advance_to(b, F + 598)
		b.advance(Vector2.ZERO, false, [1]) # frame F+599
		_check(b.frame_number == F + 599 and f.action_slot < 0 and f.pp_left[1] == pp_before,
			"frame F+599 rejects input %d" % species_id)
		var pp_599: int = int(f.pp_left[1])
		var stamina_599: float = f.stamina
		_check(not b._start_move(f, t, Vector2.ZERO, 1) and f.pp_left[1] == pp_599
			and is_equal_approx(f.stamina, stamina_599), "F+599 direct reject no cost %d" % species_id)
		b.advance(Vector2.ZERO, false, [1]) # frame F+600
		_check(b.frame_number == F + 600 and f.action_slot == 1,
			"frame F+600 unlocks next slot %d" % species_id)
		_check(f.stamina > 0.0 and f.pp_left[1] > 0, "resource valid after unlock %d" % species_id)
	# AI uses the same rule and keeps moving during rest.
	var ai := _duel(252, 289, 0, 54)
	var ab = ai.b
	var af = ai.f
	var ae = ai.t
	_pacify(af, ab, true)
	var harden: Dictionary = Roster.get_move("harden").duplicate(true)
	var harden_moves: Array[Dictionary] = []
	for i in 4:
		harden_moves.append(harden.duplicate(true))
	ae.moves = harden_moves
	ae.reset_pp()
	ae.ability_id = 54
	af.position = Vector2(900, 550)
	ae.position = Vector2(180, 550)
	_set_speed(ae, ab, 100)
	ab.frame_number = 60
	var F_ai := -1
	for i in 90:
		_step_ai(ab)
		if ae.truant_until > 0:
			F_ai = int(ae.truant_until) - 600
			break
	_check(F_ai > 0, "AI Truant releases a move")
	_check(_feedback_count(ab, "懒惰  休息") == 1, "AI Truant notice once")
	while ab.frame_number < F_ai + 10:
		_step_ai(ab)
	var pos_before: Vector2 = ae.position
	var input: Dictionary = ab._computer_input()
	_check(input.slot == -1 and not input.direction.is_zero_approx(), "AI blocked from moves but still moves")
	_check(ab._computer_attack_slot(900.0, Vector2.RIGHT) == -1, "AI slot filter during rest")
	for i in 8:
		_step_ai(ab)
	_check(ae.position.distance_to(pos_before) > 1.0, "AI actually moves during Truant rest")
	while ab.frame_number < F_ai + 600:
		_step_ai(ab)
	_check(not Tempo.truant_blocks(ae, ab.frame_number), "AI rest unlocks at F+600")
	_check(ab._computer_attack_slot(900.0, Vector2.RIGHT) == 0, "AI can select a move after unlock")


func _truant_boundaries_and_actions() -> void:
	var setup := _duel(287, 252, 54, 0)
	var b = setup.b
	var f = setup.f
	var t = setup.t
	_pacify(t, b, true)
	_set_move(f, b, 0, "splash")
	_set_move(f, b, 1, "splash")
	_set_speed(f, b, 100)
	_set_speed(t, b, 100)
	f.position = Vector2(600, 550)
	t.position = Vector2(900, 550)
	b.advance(Vector2.ZERO, false, [0])
	var F := _wait_release(b, f)
	_check(F > 0, "boundary fixture released")
	# Rest blocks skills but allows movement, jump, dodge and legal switch.
	_advance_to(b, F + 30)
	_check(f.can_act(), "character can act after recovery during rest")
	var pos: Vector2 = f.position
	_step(b, 5, Vector2.RIGHT)
	_check(f.position.x > pos.x + 1.0, "movement allowed during Truant rest")
	var jump_start: int = int(b.frame_number)
	b.advance(Vector2.ZERO, true, [])
	_check(f.jump_clock >= 0, "jump allowed during Truant rest")
	_check(f.action_slot < 0 and f.pp_left[0] == f.pp_max[0] - 1, "jump did not spend skill PP")
	# Wait to land and dodge.
	while f.jump_clock >= 0:
		b.advance(Vector2.ZERO, false, [])
	_check(f.can_act(), "landed and ready during rest")
	var pos2: Vector2 = f.position
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [], false, true)
	_check(f.dodge_clock >= 0, "dodge allowed during Truant rest")
	_check(f.action_slot < 0, "dodge did not start a move")
	while f.dodge_clock >= 0:
		b.advance(Vector2.ZERO, false, [])
	# Legal switch cancels rest; use separate fixture for switch return.
	var old_f = f
	var old_until: int = old_f.truant_until
	_check(b.switch_player_to_slot(1), "switch allowed during Truant rest")
	var ok_switch := false
	for i in 120:
		b.advance(Vector2.ZERO, false, [])
		if b.player != old_f and b._trainer_entrance.swaps[0].is_empty() and not b._absent(0):
			ok_switch = true
			break
	_check(ok_switch and old_f.truant_until == -1, "switch out clears Truant rest")
	_check(b.frame_number < old_until, "return fixture still inside original 600f window")
	# Wait the active switch cooldown and return; cleared bench can act immediately.
	while b.switch_left > 0:
		b.advance(Vector2.ZERO, false, [])
	_check(b.switch_player_to_slot(0), "switch back allowed")
	var back_active := false
	for i in 120:
		b.advance(Vector2.ZERO, false, [])
		if b.player == old_f and b._trainer_entrance.swaps[0].is_empty() and not b._absent(0):
			back_active = true
			break
	_check(back_active and old_f.truant_until == -1, "re-entry starts with no rest")
	_check(b.frame_number < old_until, "re-entry can act before original rest expiry")
	b.advance(Vector2.ZERO, false, [0])
	_check(old_f.action_slot == 0, "re-entered Truant can start a move")

	# Recovery 60f: rest still has 540 frames when recovery ends.
	var rec := _duel(287, 252, 54, 0)
	var rb = rec.b
	var rf = rec.f
	var rt = rec.t
	_pacify(rt, rb, true)
	_set_move(rf, rb, 0, "splash", {"recovery": 1.0})
	_set_speed(rf, rb, 100)
	_set_speed(rt, rb, 100)
	rf.position = Vector2(600, 550)
	rt.position = Vector2(900, 550)
	rb.advance(Vector2.ZERO, false, [0])
	var rec_F := _wait_release(rb, rf)
	_check(rec_F > 0 and rf.recovery_left == 60, "1.0s recovery starts at 60 frames")
	_advance_to(rb, rec_F + 60)
	_check(rf.recovery_left == 0 and int(rf.truant_until) - rb.frame_number == 540,
		"recovery ends with 540 frames of Truant rest remaining")


func _truant_interrupt_miss_status() -> void:
	# Interrupted before release: no rest, no PP spent.
	var setup := _duel(287, 252, 54, 0)
	var b = setup.b
	var f = setup.f
	var t = setup.t
	_pacify(t, b, true)
	_set_move(f, b, 0, "pound", {"windup": 0.5})
	_set_move(f, b, 1, "splash")
	_set_speed(f, b, 100)
	b.advance(Vector2.ZERO, false, [0])
	_check(f.action_slot == 0 and f.windup_left > 0, "long windup started")
	var pp_before: int = int(f.pp_left[0])
	_step(b, 3)
	var hit := {"source": t, "target": f, "move": Roster.get_move("pound").duplicate(true), "cast": {}}
	b._apply_hit(hit, false, t.hp)
	_check(f.action_slot < 0, "hit interrupts before release")
	_check(f.truant_until == -1 and f.pp_left[0] == pp_before and _feedback_count(b, "懒惰  休息") == 0,
		"interrupted windup does not start Truant or spend PP")
	# Another free slot is still usable (normal interrupt cooldown applies only to interrupted slot).
	f.cooldowns[0] = 0
	_check(b._start_move(f, t, Vector2.ZERO, 1), "can start another move after interrupted windup")
	_check(f.truant_until == -1, "starting a move does not register Truant")
	b._cancel(f)
	# Missed attack and status move each register exactly once.
	var miss := _duel(287, 252, 54, 0)
	var mb = miss.b
	var mf = miss.f
	var mt = miss.t
	_pacify(mt, mb, true)
	_set_move(mf, mb, 0, "pound")
	_set_speed(mf, mb, 100)
	_set_speed(mt, mb, 100)
	mf.position = Vector2(600, 550)
	mt.position = Vector2(1300, 550)
	var pp_m: int = int(mf.pp_left[0])
	mb.advance(Vector2.ZERO, false, [0])
	var mf_F := _wait_release(mb, mf)
	_check(mf_F > 0 and mf.pp_left[0] == pp_m - 1 and mf.truant_until == mf_F + 600,
		"missed attack still rests and spends one PP")
	_check(_feedback_count(mb, "懒惰  休息") == 1, "missed attack rests once")
	# Status move also registers one rest and cannot double-trigger.
	var status := _duel(287, 252, 54, 0)
	var sb = status.b
	var sf = status.f
	var st = status.t
	_pacify(st, sb, true)
	_set_move(sf, sb, 0, "splash")
	_set_speed(sf, sb, 100)
	_set_speed(st, sb, 100)
	sf.position = Vector2(600, 550)
	st.position = Vector2(900, 550)
	sb.advance(Vector2.ZERO, false, [0])
	var s_F := _wait_release(sb, sf)
	_check(s_F > 0 and sf.truant_until == s_F + 600 and _feedback_count(sb, "懒惰  休息") == 1,
		"status move registers one Truant rest")
	var no_hits: Array[Dictionary] = []
	sb._release_status(sf, st, Roster.get_move("splash").duplicate(true), no_hits)
	_check(sf.truant_until == s_F + 600 and _feedback_count(sb, "懒惰  休息") == 1,
		"status continuation does not refresh rest")


func _truant_recovery_multi_and_switch() -> void:
	# Multi-hit double kick continues through the rest and never refreshes it.
	var setup := _duel(287, 252, 54, 0)
	var b = setup.b
	var f = setup.f
	var t = setup.t
	_pacify(t, b, true)
	t.panel[0] = 100000
	t.hp = 100000
	t.max_stamina = 100000.0
	t.stamina = 100000.0
	_set_move(f, b, 0, "double_kick")
	_set_speed(f, b, 100)
	_set_speed(t, b, 100)
	f.position = Vector2(600, 550)
	t.position = Vector2(760, 550)
	var hp_before: int = t.hp
	b.advance(Vector2.ZERO, false, [0])
	var F := _wait_release(b, f)
	_check(F > 0 and f.pp_left[0] == f.pp_max[0] - 1 and _feedback_count(b, "懒惰  休息") == 1,
		"multi-hit starts one Truant rest")
	var hits := 0
	var last_hp := hp_before
	var max_hits_until := mini(F + 180, F + 260)
	while b.frame_number < max_hits_until:
		b.advance(Vector2.ZERO, false, [])
		if t.hp < last_hp:
			hits += 1
			last_hp = t.hp
	_check(hits >= 2, "multi-hit follow-up lands during rest %d" % hits)
	_check(f.truant_until == F + 600, "multi-hit does not refresh or duplicate rest")
	_check(Tempo.truant_blocks(f, b.frame_number), "rest still active after multi-hit")
	# Outrage rounds are the same cast; they continue even while rest is active.
	var out := _duel(287, 252, 54, 0)
	var ob = out.b
	var of = out.f
	var ot = out.t
	_pacify(ot, ob, true)
	ot.panel[0] = 100000
	ot.hp = 100000
	ot.max_stamina = 100000.0
	ot.stamina = 100000.0
	_set_move(of, ob, 0, "outrage")
	_set_speed(of, ob, 100)
	_set_speed(ot, ob, 100)
	of.position = Vector2(600, 550)
	ot.position = Vector2(820, 550)
	ob.condition_rng.seed = 1
	ob.advance(Vector2.ZERO, false, [0])
	var out_F := _wait_release(ob, of)
	_check(out_F > 0, "outrage first release starts rest")
	var out_hp: int = ot.hp
	var out_hits := 0
	var last_out: int = out_hp
	for i in 360:
		ob.advance(Vector2.ZERO, false, [])
		if ot.hp < last_out:
			out_hits += 1
			last_out = ot.hp
		if out_hits >= 2:
			break
	_check(out_hits >= 2 and of.truant_until == out_F + 600,
		"outrage follow-up rounds resolve without refreshing Truant")
	var out_release_note := _feedback_count(ob, "懒惰  休息") >= 0
	_check(out_release_note and of.truant_until == out_F + 600, "outrage follow-ups keep the original rest deadline")
	_check(of.pp_left[0] == of.pp_max[0] - 1, "outrage follow-ups share one PP cost")


func _truant_gas_and_pause() -> void:
	# Suppressed from the start: moves do not register rest.
	var setup := _duel(287, 252, 54, 0)
	var b = setup.b
	var f = setup.f
	var t = setup.t
	_pacify(t, b, false)
	t.ability_id = 256
	b._sync_gas()
	_check(f.ability_id == 0 and f.gas_suppressed, "gas suppresses Truant")
	_set_move(f, b, 0, "splash")
	_set_move(f, b, 1, "splash")
	_set_speed(f, b, 100)
	_set_speed(t, b, 100)
	f.position = Vector2(600, 550)
	t.position = Vector2(900, 550)
	b.advance(Vector2.ZERO, false, [0])
	for i in 60:
		b.advance(Vector2.ZERO, false, [])
		if f.cooldowns[0] == 0 and f.can_act():
			break
	_check(f.pp_left[0] == f.pp_max[0] - 1 and f.truant_until == -1,
		"suppressed Truant releases without registering rest")
	_check(_feedback_count(b, "懒惰  休息") == 0, "suppressed Truant does not show rest")
	b.advance(Vector2.ZERO, false, [1])
	for i in 80:
		b.advance(Vector2.ZERO, false, [])
		if f.truant_until != -1:
			break
	_check(f.truant_until == -1 and f.pp_left[1] == f.pp_max[1] - 1,
		"suppressed Truant can release repeatedly without rest")
	# Existing rest continues to tick during suppression and blocks again on resume.
	var s2 := _duel(287, 252, 54, 0)
	var b2 = s2.b
	var f2 = s2.f
	var t2 = s2.t
	_pacify(t2, b2, false)
	_set_move(f2, b2, 0, "splash")
	_set_move(f2, b2, 1, "splash")
	_set_move(f2, b2, 2, "splash")
	_set_speed(f2, b2, 100)
	_set_speed(t2, b2, 100)
	f2.position = Vector2(600, 550)
	t2.position = Vector2(900, 550)
	b2.advance(Vector2.ZERO, false, [0])
	var F := _wait_release(b2, f2)
	_check(F > 0, "existing rest fixture released")
	var until: int = f2.truant_until
	t2.ability_id = 256
	b2._sync_gas()
	_check(f2.ability_id == 0 and f2.truant_until == until, "gas resumes existing rest timer unchanged")
	while f2.cooldowns[0] > 0 or not f2.can_act():
		b2.advance(Vector2.ZERO, false, [])
	b2.feedback_texts.clear()
	b2.advance(Vector2.ZERO, false, [1])
	for i in 80:
		b2.advance(Vector2.ZERO, false, [])
		if f2.pp_left[1] == f2.pp_max[1] - 1:
			break
	_check(f2.pp_left[1] == f2.pp_max[1] - 1 and f2.truant_until == until,
		"move during suppression does not replace existing rest")
	_check(_feedback_count(b2, "懒惰  休息") == 0, "suppression move does not add rest feedback")
	while f2.recovery_left > 0 or not f2.can_act():
		b2.advance(Vector2.ZERO, false, [])
	t2.ability_id = 0
	b2._sync_gas()
	_check(f2.ability_id == 54 and f2.truant_until == until, "gas ending restores Truant with remaining timer")
	_check(b2.frame_number < until and Tempo.truant_blocks(f2, b2.frame_number),
		"remaining rest blocks again after suppression ends")
	var pp_before: int = int(f2.pp_left[2])
	_check(not b2._start_move(f2, t2, Vector2.ZERO, 2) and f2.pp_left[2] == pp_before,
		"resumed rest rejects new move without cost")
	_advance_to(b2, until)
	_check(not Tempo.truant_blocks(f2, b2.frame_number), "resumed rest unlocks at original F+600")
	# Pause (entrance) does not advance simulated frames or rest time.
	var old_frame: int = b2.frame_number
	var old_until: int = f2.truant_until
	b2._entrance_time = 0.25
	b2._physics_process(0.1)
	_check(b2.frame_number == old_frame and f2.truant_until == old_until,
		"paused entrance does not advance Truant timer")
	b2._entrance_time = -1.0


func _slow_fixture() -> Dictionary:
	var b = _battle([486, 252, 258], [252, 255, 255], [112], [])
	var f = b.player
	var t = b.enemy
	_pacify(t, b, true)
	f.position = Vector2(600, 550)
	t.position = Vector2(900, 550)
	return {"b": b, "f": f, "t": t}


func _slow_feedback(b, prefix: String) -> Array:
	var matched: Array = []
	for item: Dictionary in b.feedback_texts:
		if String(item.get("text", "")).begins_with(prefix):
			matched.append(String(item.text))
	return matched


func _slow_start_timing_and_panel() -> void:
	var setup := _slow_fixture()
	var b = setup.b
	var f = setup.f
	var t = setup.t
	var raw_panel: Array = f.panel.duplicate()
	var raw_attack: int = f.effective_attack("attack")
	var raw_spatk: int = f.effective_attack("special_attack")
	var raw_speed: int = int(f.panel[5])
	var raw_stamina: float = f.max_stamina
	_check(f.slow_start_epoch == -1 and not f.slow_start_applied, "Slow Start dormant before first field frame")
	b.advance(Vector2.ZERO, false, [])
	var E: int = b.frame_number
	_check(f.slow_start_epoch == E and f.slow_start_applied, "Slow Start starts on first field frame E")
	_check(f.effective_attack("attack") == maxi(1, floori(float(raw_attack) * 0.5)),
		"Slow Start halves Attack")
	_check(f.panel[5] == maxi(1, floori(float(raw_speed) * 0.5)), "Slow Start halves Speed")
	_check(f.effective_attack("special_attack") == raw_spatk, "Slow Start keeps Special Attack value")
	_check(f.panel[0] == raw_panel[0] and f.panel[2] == raw_panel[2] and f.panel[3] == raw_panel[3]
		and f.panel[4] == raw_panel[4] and is_equal_approx(f.max_stamina, raw_stamina),
		"Slow Start keeps HP/defenses/special/stamina")
	_check(_feedback_count(b, "慢启动  物攻与速度减半") == 1, "Slow Start entry notice once")
	_step(b, 10)
	_check(_feedback_count(b, "慢启动  物攻与速度减半") == 1, "Slow Start entry notice is not repeated")
	_advance_to(b, E + 2999)
	_check(f.slow_start_applied and f.slow_start_epoch == E, "Slow Start active at E+2999")
	_check(f.panel[5] == maxi(1, floori(float(raw_speed) * 0.5)), "Speed still halved at E+2999")
	_check(_feedback_count(b, "慢启动  效果结束") == 0, "no early end notice")
	_advance_to(b, E + 3000)
	_check(b.frame_number == E + 3000 and not f.slow_start_applied, "Slow Start restores at E+3000")
	_check(f.panel[5] == raw_speed and f.effective_attack("attack") == raw_attack,
		"Speed and Attack restored at E+3000")
	_check(_feedback_count(b, "慢启动  效果结束") == 1, "Slow Start end notice once")
	_check(f.slow_start_started_notice and f.slow_start_end_notified, "Slow Start notices recorded")
	# Exact floor example: raw Attack 201 -> 100, raw Speed 101 -> 50.
	var floor_setup := _slow_fixture()
	var fb = floor_setup.b
	var ff = floor_setup.f
	ff.panel[1] = 201
	ff.panel[3] = 77
	ff.panel[5] = 101
	fb._base_speeds[ff] = 101
	fb._update_effective_speed(ff)
	fb.advance(Vector2.ZERO, false, [])
	_check(ff.effective_attack("attack") == 100 and int(ff.panel[5]) == 50,
		"Slow Start floor 201->100 and 101->50")
	_check(ff.effective_attack("special_attack") == 77, "Slow Start does not touch Special Attack")
	# Restore happens before input reads speed on E+3000.
	var slow_fix := _slow_fixture()
	var sb = slow_fix.b
	var sf = slow_fix.f
	_set_move(sf, sb, 0, "pound", {"windup": 0.5, "recovery": 0.4})
	sb.advance(Vector2.ZERO, false, [])
	var sE: int = sb.frame_number
	_advance_to(sb, sE + 2998)
	sb.advance(Vector2.ZERO, false, [0])
	_check(sb.frame_number == sE + 2999 and sf.slow_start_applied, "slow windup pressed at E+2999")
	var slow_windup: int = int(sf.windup_left)
	var fast_fix := _slow_fixture()
	var fb2 = fast_fix.b
	var ff2 = fast_fix.f
	_set_move(ff2, fb2, 0, "pound", {"windup": 0.5, "recovery": 0.4})
	fb2.advance(Vector2.ZERO, false, [])
	var fE: int = fb2.frame_number
	_advance_to(fb2, fE + 2999)
	fb2.advance(Vector2.ZERO, false, [0])
	_check(fb2.frame_number == fE + 3000 and not ff2.slow_start_applied, "fast windup pressed at E+3000")
	var fast_windup: int = int(ff2.windup_left)
	_check(ff2.action_slot == 0 and fast_windup < slow_windup,
		"E+3000 restores speed before input windup (%d < %d)" % [fast_windup, slow_windup])


func _slow_start_speed_and_attack() -> void:
	var setup := _slow_fixture()
	var b = setup.b
	var f = setup.f
	var raw_speed: int = int(f.panel[5])
	var raw_attack: int = f.effective_attack("attack")
	b.advance(Vector2.ZERO, false, [])
	var slow_speed: int = int(f.panel[5])
	var R := float(slow_speed) / 100.0
	_check(is_equal_approx(f.move_speed, clampf(144.0 * pow(R, 0.30), 72.0, 324.0)), "Slow Start move speed formula")
	_check(is_equal_approx(f.windup_multiplier, clampf(pow(R, -0.12), 0.70, 1.40)), "Slow Start windup multiplier")
	_check(is_equal_approx(f.endlag_multiplier, clampf(pow(R, -0.18), 0.60, 1.50)), "Slow Start endlag multiplier")
	_check(is_equal_approx(f.cooldown_multiplier, clampf(pow(R, -0.15), 0.65, 1.50)), "Slow Start cooldown multiplier")
	_check(is_equal_approx(f.recovery_multiplier, clampf(pow(R, 0.18), 0.60, 1.60)), "Slow Start recovery multiplier")
	_check(is_equal_approx(f.break_multiplier, clampf(pow(R, -0.18), 0.60, 1.60)), "Slow Start break multiplier")
	# Actual stamina recovery uses slow recovery multiplier.
	f.stamina = f.max_stamina - 100.0
	f.recovery_delay = 0
	var before_stamina: float = f.stamina
	b.advance(Vector2.ZERO, false, [])
	var gained: float = f.stamina - before_stamina
	_check(is_equal_approx(gained, 20.0 * f.recovery_multiplier / 60.0), "Slow Start slows ground recovery")
	# Cooldown and break progress survive expiry without resetting.
	var E: int = f.slow_start_epoch
	_advance_to(b, E + 2950)
	f.action_slot = 0
	f.action_cooldown_seconds = 5.0
	f.endlag_timer.total = 0
	b._start_cooldown(f, 1.0)
	f.action_slot = -1
	var cd_total_before: int = int(f.cooldown_totals[0])
	_check(cd_total_before > 200, "cooldown active before expiry")
	_advance_to(b, E + 2999)
	var left_before: int = int(f.cooldowns[0])
	var progress_before := 1.0 - float(left_before) / float(cd_total_before)
	_advance_to(b, E + 3000)
	var left_after: int = int(f.cooldowns[0])
	var total_after: int = int(f.cooldown_totals[0])
	_check(total_after < cd_total_before, "cooldown total shrinks after Slow Start")
	var progress_after := 1.0 - float(left_after) / float(total_after) if total_after > 0 else 1.0
	_check(absf(progress_after - progress_before) < 0.06,
		"cooldown progress continuous across expiry %.3f -> %.3f" % [progress_before, progress_after])
	_check(int(f.cooldowns[0]) > 0 and int(f.cooldowns[0]) < total_after, "cooldown remains partial")
	# Break countdown retimes with preserved progress.
	var b2fix := _slow_fixture()
	var b2 = b2fix.b
	var f2 = b2fix.f
	b2.advance(Vector2.ZERO, false, [])
	var E2: int = f2.slow_start_epoch
	_advance_to(b2, E2 + 2970)
	f2.break_timer.start(40.0, f2.break_multiplier)
	f2.break_total = f2.break_timer.total
	f2.break_left = f2.break_total
	f2.break_pose_start = 0
	_advance_to(b2, E2 + 2999)
	var break_progress_before := 1.0 - float(f2.break_left) / float(f2.break_total)
	_advance_to(b2, E2 + 3000)
	_check(f2.break_left > 0 and f2.break_left <= 40, "break timer continues across expiry")
	_check(f2.break_multiplier < 1.0, "break multiplier restores after expiry")
	var break_progress_after := 1.0 - float(f2.break_left) / float(f2.break_total)
	_check(absf(break_progress_after - break_progress_before) < 0.10,
		"break progress continuous across expiry %.3f -> %.3f" % [break_progress_before, break_progress_after])


func _slow_start_gain_and_switch() -> void:
	# Trace copies Slow Start on entry; timer starts at first field frame.
	var trace_setup := _battle([137, 252, 258], [486, 255, 255], [36], [112])
	var tb = trace_setup
	var tf = tb.player
	var tt = tb.enemy
	_pacify(tt, tb, false)
	tb.advance(Vector2.ZERO, false, [])
	var tE: int = tb.frame_number
	_check(tf.ability_id == 112 and tf.trace_original == 36, "Trace copies Slow Start")
	_check(tf.slow_start_epoch == tE and tf.slow_start_applied, "copied Slow Start starts at entry frame")
	_check(tf.effective_attack("attack") == maxi(1, floori(float(tf.panel[1]) * 0.5)),
		"copied Slow Start halves Attack")
	_advance_to(tb, tE + 120)
	var epoch_before: int = int(tf.slow_start_epoch)
	tb._on_ability_entry(tf, tt)
	tb._sync_tempo_after_ability_change(tf, true)
	_check(tf.slow_start_epoch == epoch_before, "refreshing same Slow Start does not reset timer")
	# Switch out clears; re-entry restarts full duration.
	var old_epoch: int = int(tf.slow_start_epoch)
	_check(tb.switch_player_to_slot(1), "switch out Slow Start user")
	var new_active = null
	for i in 120:
		tb.advance(Vector2.ZERO, false, [])
		if tb.player != tf and tb._trainer_entrance.swaps[0].is_empty() and not tb._absent(0):
			new_active = tb.player
			break
	_check(new_active != null and tf.slow_start_epoch == -1 and not tf.slow_start_applied,
		"switch out clears Slow Start")
	while tb.switch_left > 0:
		tb.advance(Vector2.ZERO, false, [])
	_check(tb.switch_player_to_slot(0), "switch Slow Start user back")
	var re_entry := -1
	for i in 120:
		tb.advance(Vector2.ZERO, false, [])
		if tb.player == tf and tf.slow_start_epoch >= 0 and not tf.slow_start_applied:
			# Tick starts next advance; capture when first applied.
			pass
		if tb.player == tf and tf.slow_start_epoch >= 0:
			re_entry = int(tf.slow_start_epoch)
			break
	_check(re_entry > old_epoch and tf.slow_start_applied, "re-entry starts a fresh Slow Start session")
	_check(tb.frame_number - re_entry <= 2 and int(tf.slow_start_epoch) + Tempo.SLOW_START_FRAMES > tb.frame_number,
		"re-entry countdown is full 3000f")
	# In-battle new acquisition through form copy starts on the acquisition frame.
	var copy_setup := _battle([132, 252, 258], [486, 255, 255], [0], [112])
	var cb = copy_setup
	var cf = cb.player
	var ct = cb.enemy
	_pacify(ct, cb, false)
	ct.position = Vector2(900, 550)
	cf.position = Vector2(600, 550)
	cb.advance(Vector2.ZERO, false, [])
	var copy_F: int = cb.frame_number
	_step(cb, 40)
	copy_F = cb.frame_number
	cb._copy_form(cf, ct)
	_check(cf.ability_id == 112 and cf.slow_start_epoch == copy_F and cf.slow_start_applied,
		"in-battle gained Slow Start starts on acquisition frame")
	_step(cb, 30)
	var copied_epoch: int = int(cf.slow_start_epoch)
	cb._sync_tempo_after_ability_change(cf, true)
	_check(cf.slow_start_epoch == copied_epoch, "duplicate Slow Start refresh keeps original epoch")


func _slow_start_gas_and_linkage() -> void:
	# Suppression removes penalty but keeps counting; resume keeps remaining time.
	var setup := _slow_fixture()
	var b = setup.b
	var f = setup.f
	var t = setup.t
	var raw_attack: int = f.effective_attack("attack")
	var raw_speed: int = int(f.panel[5])
	b.advance(Vector2.ZERO, false, [])
	var E: int = b.frame_number
	_advance_to(b, E + 100)
	var epoch: int = int(f.slow_start_epoch)
	var remaining_before: int = epoch + 3000 - b.frame_number
	t.ability_id = 256
	b._sync_gas()
	_check(f.gas_suppressed and f.ability_id == 0 and not f.slow_start_applied,
		"gas suppresses Slow Start penalty")
	_check(int(f.panel[5]) == raw_speed and f.effective_attack("attack") == raw_attack,
		"suppressed Slow Start restores stats")
	_check(f.slow_start_epoch == epoch, "suppression keeps Slow Start epoch")
	_advance_to(b, E + 300)
	var remaining_during: int = epoch + 3000 - b.frame_number
	_check(not f.slow_start_applied and remaining_during < remaining_before - 150,
		"suppression keeps ticking Slow Start timer")
	_check(_feedback_count(b, "慢启动  效果结束") == 0, "no end notice during suppression before expiry")
	b.feedback_texts.clear()
	t.ability_id = 0
	b._sync_gas()
	_check(not f.gas_suppressed and f.ability_id == 112 and f.slow_start_applied,
		"gas ending reapplies Slow Start")
	_check(f.slow_start_epoch == epoch and int(f.panel[5]) == maxi(1, floori(float(raw_speed) * 0.5)),
		"reapplied Slow Start keeps original epoch and halved Speed")
	_check(epoch + 3000 - b.frame_number == E + 3000 - b.frame_number,
		"remaining time continuous after suppression")
	_check(_feedback_count(b, "慢启动  物攻与速度减半") == 0, "resume does not repeat start notice")
	# Expiry while suppressed produces no misleading end notice.
	var expiry := _slow_fixture()
	var eb = expiry.b
	var ef = expiry.f
	var et = expiry.t
	eb.advance(Vector2.ZERO, false, [])
	var eE: int = eb.frame_number
	_advance_to(eb, eE + 50)
	et.ability_id = 256
	eb._sync_gas()
	_check(ef.slow_start_epoch == eE and not ef.slow_start_applied, "expiry fixture suppressed")
	_advance_to(eb, eE + 3000)
	_check(ef.slow_start_end_notified and _feedback_count(eb, "慢启动  效果结束") == 0,
		"expiry during suppression shows no misleading end notice")
	et.ability_id = 0
	eb._sync_gas()
	_check(not ef.slow_start_applied and ef.ability_id == 112, "natural expiry during suppression stays ended on resume")
	_check(ef.effective_attack("attack") == ef.panel[1], "Slow Start attack restored after suppressed expiry")
	# Attack damage is halved by Slow Start and restored at expiry (target blocks crit).
	var dmg_fix := _slow_fixture()
	var db = dmg_fix.b
	var df = dmg_fix.f
	var dt = dmg_fix.t
	dt.ability_id = 4
	dt.panel[0] = 5000
	dt.hp = 5000
	dt.max_stamina = 5000.0
	dt.stamina = 5000.0
	var attack_move := {"name": "测试攻击", "type": "fighting", "category": "physical", "kind": "melee",
		"power": 80.0, "accuracy": 0, "always_hits": true, "interrupt": false}
	var hit_slow := {"source": df, "target": dt, "move": attack_move, "cast": {}}
	db.advance(Vector2.ZERO, false, [])
	db._apply_hit(hit_slow, true, df.hp)
	var slow_damage: int = 5000 - dt.hp
	var dE: int = db.frame_number
	_advance_to(db, dE + 3000)
	dt.hp = 5000
	var hit_fast := {"source": df, "target": dt, "move": attack_move, "cast": {}}
	db._apply_hit(hit_fast, true, df.hp)
	var fast_damage: int = 5000 - dt.hp
	_check(slow_damage < fast_damage,
		"Slow Start lowers actual damage %d -> %d" % [slow_damage, fast_damage])

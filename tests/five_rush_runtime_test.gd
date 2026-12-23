extends SceneTree

const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
var failures := 0
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func _expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", message)

func _fixture(move_id: String):
	var b = Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var ours: Array[int] = [334, 252]
	var theirs: Array[int] = [143, 255]
	b.setup_teams(ours, theirs)
	b.finish_entrance()
	b.player.position = Vector2(375, 560)
	b.enemy.position = Vector2(1000, 560)
	b.player.moves = b.player.moves.duplicate()
	b.player.moves[0] = Roster.get_move(move_id)
	b.player.reset_pp(true)
	b.player.ability_id = 0
	b.enemy.ability_id = 0
	for trial in 100:
		b.hit_rng.seed = trial
		if b.hit_rng.randi_range(1, 100) <= 80:
			b.hit_rng.seed = trial
			break
	return b

func _press(b) -> void:
	b.advance(Vector2.ZERO, false, [0])

func _step(b, ticks: int, d := Vector2.ZERO, enemy_d := Vector2.ZERO) -> void:
	for n in ticks:
		b.advance(d, false, [], enemy_d)

func _seed_for(rng: RandomNumberGenerator, lo: int, hi: int, want: int) -> void:
	for trial in 200:
		rng.seed = trial
		if rng.randi_range(lo, hi) == want:
			rng.seed = trial
			return
	assert(false, "could not choose deterministic seed")

func _events(b, key: String, phase: String) -> Array:
	var matching: Array = []
	for e in b._five_events:
		if e.key == key and e.phase == phase:
			matching.append(e)
	return matching

func _test_outrage_retreat(total: int) -> void:
	var b = _fixture("outrage")
	_seed_for(b.condition_rng, 2, 3, total)
	var initial: Vector2 = b.enemy.position
	var first_hits_stationary := true
	var has_real_hurt_pose := false
	var first_hits := 0
	var final_axis := Vector2.ZERO
	var final_impact_tick := -1
	var old_hp: int = b.enemy.hp
	var old_stamina: float = b.enemy.stamina
	var native_timer := -1
	_press(b)
	for tick in 240:
		var defender_before: Vector2 = b.enemy.position
		var attacker_before: Vector2 = b.player.position
		_step(b, 1)
		if b.enemy.hp < old_hp:
			first_hits += 1
			if first_hits < total:
				has_real_hurt_pose = has_real_hurt_pose or (b.enemy.hit_flash > 0 and b.enemy.stamina < old_stamina)
			else:
				final_axis = attacker_before.direction_to(defender_before)
				final_impact_tick = b.frame_number
				native_timer = b.enemy.hit_retreat_left
		if first_hits < total:
			first_hits_stationary = first_hits_stationary and b.enemy.position.is_equal_approx(initial)
			first_hits_stationary = first_hits_stationary and not b.enemy.hit_retreat_pending and b.enemy.hit_retreat_left == 0
		if final_impact_tick >= 0 and b.frame_number == final_impact_tick + 23:
			_expect(b.enemy.hit_retreat_left == 0 and b.enemy.position.distance_to(initial) > 150.0
				and initial.direction_to(b.enemy.position).dot(final_axis) > 0.93,
				"the last landed round moves the target along the impact vector for the native 24-step retreat")
		old_hp = b.enemy.hp
		old_stamina = b.enemy.stamina
	_expect(first_hits == total and first_hits_stationary and has_real_hurt_pose,
		"prefinal rounds damage HP and stamina and show hurt without any forced movement")
	_expect(native_timer == 23, "only the real final hit starts and immediately steps the native retreat timer")
	b.free()

func _test_outrage_blocked_finisher() -> void:
	var b = _fixture("outrage")
	_seed_for(b.condition_rng, 2, 3, 2)
	var initial: Vector2 = b.enemy.position
	var initial_hp: int = b.enemy.hp
	var guarded := false
	var first_hp := -1
	_press(b)
	for tick in 190:
		if first_hp < 0 and b.enemy.hp < initial_hp:
			first_hp = b.enemy.hp
		if (not guarded and b.player.pending_cast.get("outrage_round") == 2
				and b.player.lock_dash_strike_frame - b.frame_number == 8):
			b.enemy.moves[0] = Roster.get_move("protect")
			b.enemy.reset_pp(true)
			b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [0])
			guarded = true
		else:
			_step(b, 1)
	_expect(guarded and first_hp > 0 and b.enemy.hp == first_hp and b.enemy.position.is_equal_approx(initial)
		and b.enemy.hit_retreat_left == 0 and not b.enemy.hit_retreat_pending,
		"Protect on the final round prevents displacement rather than promoting an earlier hit")
	b.free()

func _test_outrage_early_ko() -> void:
	var b = _fixture("outrage")
	_seed_for(b.condition_rng, 2, 3, 3)
	var foe = b.enemy
	foe.hp = 1
	var initial: Vector2 = foe.position
	_press(b)
	for tick in 85:
		if foe.hp <= 0:
			break
		_step(b, 1)
	_expect(foe.hp == 0 and foe.position.is_equal_approx(initial) and not foe.hit_retreat_pending
		and foe.hit_retreat_left == 0, "a prefinal KO never gets promoted into a knock-away")
	b.free()

func _run() -> void:
	_test_outrage_retreat(2)
	_test_outrage_retreat(3)
	_test_outrage_blocked_finisher()
	_test_outrage_early_ko()
	var b = _fixture("stone_edge")
	var begin: Vector2 = b.player.position
	var target_hp: int = b.enemy.hp
	var pp: int = b.player.pp_left[0]
	_press(b)
	_step(b, 6, Vector2.UP)
	_expect(b.enemy.hp == target_hp and b.player.position == begin,
		"Stone Edge telegraph does not deal early damage or walk/dash the caster")
	var events := 0
	for frame in 65:
		var previous: int = b.enemy.hp
		_step(b, 1)
		events += int(b.enemy.hp < previous)
	_expect(events == 1 and b.player.pp_left[0] == pp - 1,
		"Stone Edge at battle-field distance makes one actual hit and spends one PP")
	b.free()

	b = _fixture("stone_edge")
	target_hp = b.enemy.hp
	_press(b)
	_step(b, 55, Vector2.ZERO, Vector2.DOWN)
	_expect(b.enemy.hp == target_hp, "Stone Edge misses target moving outside fixed telegraph")
	b.free()

	b = _fixture("stone_edge")
	target_hp = b.enemy.hp
	_press(b)
	for frame in 60:
		var dodge: bool = not b._stone_spines.is_empty() and int(b._stone_spines[0].arrives) - b.frame_number == 4
		b.advance(Vector2.ZERO, false, [], Vector2.RIGHT, [], false, false, dodge)
	_expect(b.enemy.hp == target_hp, "Stone Edge respects target Shift")
	b.free()

	b = _fixture("stone_edge")
	target_hp = b.enemy.hp
	_seed_for(b.hit_rng, 1, 100, 100)
	_press(b)
	_step(b, 46)
	_expect(b.enemy.hp == target_hp and _events(b, "stone_edge", "miss").size() == 1
		and _events(b, "stone_edge", "impact").is_empty(),
		"official accuracy miss shows one real terrain eruption without contact embellishment")
	b.free()

	b = _fixture("stone_edge")
	b.enemy.ability_id = 83
	_seed_for(b.crit_rng, 1, 8, 1)
	_press(b)
	_step(b, 46)
	var environment_impact := _events(b, "stone_edge", "impact")
	_expect(environment_impact.size() == 1 and environment_impact[0].params.critical
		and b.enemy.stages.attack == 6, "white accent is set by real Anger Point critical receipt")
	b.free()

	b = _fixture("stone_edge")
	target_hp = b.enemy.hp
	b.enemy.moves[0] = Roster.get_move("protect")
	b.enemy.reset_pp(true)
	_press(b)
	_step(b, 15)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [0])
	_step(b, 33)
	_expect(b.enemy.hp == target_hp and _events(b, "stone_edge", "impact").is_empty(),
		"Stone Edge respects Protect, no false successful-hit effect")
	b.free()

	b = _fixture("stone_edge")
	target_hp = b.enemy.hp
	_press(b)
	_step(b, 19)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [], true)
	_step(b, 23)
	_expect(b.enemy.hp == target_hp and _events(b, "stone_edge", "impact").is_empty(),
		"Stone Edge does not hit a target above the ground")
	b.free()

	b = _fixture("stone_edge")
	b.player.moves[0] = Roster.get_move("stone_edge")
	_press(b)
	_expect(_events(b, "stone_edge", "cast").size() == 1, "Stone Edge exposes one telegraph")
	b._cancel(b.player)
	_expect(_events(b, "stone_edge", "cast").is_empty(), "canceling Stone Edge clears its telegraph")
	b.free()

	b = _fixture("outrage")
	_seed_for(b.condition_rng, 2, 3, 3)
	target_hp = b.enemy.hp
	pp = b.player.pp_left[0]
	var frames: Array[int] = []
	_press(b)
	_expect(not b.player.has_locked_dash_armor(), "Outrage has no protection from caster interruption")
	var previous: int = target_hp
	for frame in 220:
		_step(b, 1)
		if b.enemy.hp < previous:
			frames.append(b.frame_number)
		previous = b.enemy.hp
	_expect(frames.size() == 3 and b.player.pp_left[0] == pp - 1,
		"Outrage naturally rolls three actual hits from one PP")
	print("Outrage impact frames: ", frames)
	var rhythm := frames.size() >= 2
	for index in range(1, frames.size()):
		rhythm = rhythm and frames[index] - frames[index-1] in range(45, 66)
	_expect(rhythm, "Outrage impacts are distinct auto-rush rounds in ~0.8–1 seconds")
	_expect(b.player.effects.has("混乱"), "natural completion invokes real confusion")
	b.free()

	b = _fixture("outrage")
	b.enemy.position = b.player.position + Vector2(53,0)
	b.enemy.moves[0] = Roster.get_move("tackle")
	b.enemy.reset_pp(true)
	var caster_hp: int = b.player.hp
	target_hp = b.enemy.hp
	pp = b.player.pp_left[0]
	b.advance(Vector2.ZERO, false, [0], Vector2.ZERO, [0])
	_step(b, 90)
	_expect(b.player.hp < caster_hp and b.enemy.hp == target_hp and b.player.pp_left[0] == pp
		and not b.player.effects.has("混乱"), "actual incoming Tackle interrupts Outrage startup rather than armoring through")
	b.free()

	b = _fixture("outrage")
	b.player.ability_id = 20
	_seed_for(b.condition_rng, 2, 3, 2)
	_press(b)
	var count := 0
	for frame in 230:
		var old_hp: int = b.enemy.hp
		_step(b, 1)
		count += int(b.enemy.hp < old_hp)
	_expect(count == 2 and not b.player.effects.has("混乱"),
		"two-round natural finish, Own Tempo prevents post-Outrage confusion")
	b.free()

	b = _fixture("outrage")
	_seed_for(b.condition_rng, 2, 3, 2)
	target_hp = b.enemy.hp
	_press(b)
	var avoided := false
	for frame in 145:
		var dodge: bool = not avoided and b.player.lock_dash_strike_frame - b.frame_number == 5
		avoided = avoided or dodge
		b.advance(Vector2.ZERO, false, [], Vector2.RIGHT if dodge else Vector2.ZERO, [], false, false, dodge)
		if not b._outrage_runs.is_empty() and b.player.action_slot < 0:
			_expect(avoided and b.enemy.hp == target_hp, "Shift avoids the first real Outrage round")
			break
	_step(b, 95)
	_expect(avoided and b.enemy.hp < target_hp, "one avoided stroke does not grant accuracy or erase later rounds")
	b.free()

	b = _fixture("outrage")
	target_hp = b.enemy.hp
	_press(b)
	for frame in 80:
		if b.enemy.hp < target_hp:
			break
		_step(b, 1)
	b._begin_swap(1, 1)
	var other_hp: int = b.enemy_party[1].hp
	_step(b, 200)
	_expect(b.enemy_party_slot == 1 and b.enemy.hp == other_hp and not b.player.effects.has("混乱"),
		"withdrawal stops Outrage without striking replacement or faking completion")
	b.free()
	await create_timer(.65).timeout
	print("Five rush runtime: ", checks, " checks; ", failures, " failures")
	quit(int(failures > 0))

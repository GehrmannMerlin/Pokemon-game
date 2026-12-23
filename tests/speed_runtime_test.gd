extends SceneTree

const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func run() -> void:
	var b = Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var allies: Array[int] = [25]
	var foes: Array[int] = [10]
	b.setup_teams(allies, foes)
	b.hit_rng.seed = 42
	var f = b.player
	var e = b.enemy
	b._base_speeds[f] = 100
	b._update_effective_speed(f)
	f.position = Vector2(350, 250)
	e.position = Vector2(520, 250)
	check(f.moves[1].name == "高速移动" and e.moves[1].name == "吐丝", "fixture moves")
	b.advance(Vector2.ZERO, false, [1])
	for i in range(20):
		if f.action_slot < 0: break
		b.advance(Vector2.ZERO, false, [])
	check(f.stages.speed == 2 and f.panel[5] == 200, "Agility +2")
	check(f.recovery_left == 8 and f.cooldowns[1] == ceili(f.action_cooldown_seconds * 60 * pow(2.0, -0.15)), "Agility retimes own recovery and CD")
	for i in range(10): b.advance(Vector2.ZERO, false, [])
	var x: float = f.position.x
	b.advance(Vector2.RIGHT, false, [])
	check(absf(f.position.x - x - 144 * pow(2.0, 0.30) / 60) < 0.001, "actual movement")
	f.recovery_delay = 0
	f.stamina = 50
	b.advance(Vector2.ZERO, false, [])
	check(is_equal_approx(f.stamina, 50 + 20 * pow(2.0, 0.18) / 60), "regeneration")
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [1])
	for i in range(100):
		if f.stages.speed == 0: break
		b.advance(Vector2.ZERO, false, [])
	check(f.stages.speed == 0 and f.panel[5] == 100 and f.move_speed == 144, "String Shot reverses Agility")
	# Long phases isolate elapsed fractions from quantization at 60 Hz.
	f.moves[0] = Roster.get_move("pound").duplicate()
	f.moves[0].windup = 1.0
	f.moves[0].recovery = 1.0
	f.moves[0].cooldown_power = 120
	b.advance(Vector2.ZERO, false, [0])
	for i in range(30): b.advance(Vector2.ZERO, false, [])
	check(f.windup_left == 30, "half windup")
	b._apply_attack_stage_changes(f, {"speed": 2})
	check(f.windup_left == 28, "accelerated windup")
	for i in range(28): b.advance(Vector2.ZERO, false, [])
	check(f.cooldowns[0] == 541 and f.recovery_left == 53, "release at current speed")
	for i in range(20): b.advance(Vector2.ZERO, false, [])
	b._apply_attack_stage_changes(f, {"speed": -4})
	check(f.recovery_left == ceili(33.0 / 53 * 68) and f.cooldowns[0] == ceili(521.0 / 541 * 666), "slow active recovery and cooldown")
	for i in range(100):
		b._apply_attack_stage_changes(f, {"speed": 4})
		b._apply_attack_stage_changes(f, {"speed": -4})
	check(f.cooldowns[0] == ceili(521.0 / 541 * 666), "no cumulative rounding")
	f.stamina = 0
	b.advance(Vector2.ZERO, false, [])
	check(f.break_total == 99, "slow break")
	for i in range(33): b.advance(Vector2.ZERO, false, [])
	var before: float = f.stamina
	b._apply_attack_stage_changes(f, {"speed": 4})
	check(f.break_total == 77 and f.break_left == 52 and f.stamina == before, "break preserves progress")
	for i in range(52): b.advance(Vector2.ZERO, false, [])
	check(f.break_left == 0 and f.stamina == f.max_stamina, "full recovery")
	# Start four independent cooldowns, then change speed together at half time.
	b._apply_attack_stage_changes(f, {"speed": -2})
	for slot in range(4):
		f.action_slot = slot
		f.action_cooldown_seconds = 10.0 + slot
		b._start_cooldown(f)
	f.action_slot = -1
	for tick in range(300): f.tick_status()
	b._apply_attack_stage_changes(f, {"speed": 2})
	for slot in range(4):
		var base := 600 + 60 * slot
		var total := ceili(base * pow(2.0, -0.15))
		check(f.cooldown_totals[slot] == total and f.cooldowns[slot] == ceili((base - 300.0) / base * total), "slot %d" % slot)
	check(f.cooldowns[0] == 271, "half of 541 ticks rounds up")
	for tick in range(271): f.tick_status()
	check(f.cooldowns[0] == 0 and f.cooldowns[1] > 0, "independent expiry")
	for stage in range(-6, 7):
		b._apply_attack_stage_changes(f, {"speed": stage - int(f.stages.speed)})
		var speed := floori(100 * (2.0 + stage) / 2.0 if stage >= 0 else 200.0 / (2 - stage))
		check(f.panel[5] == speed and is_equal_approx(f.move_speed, 144 * pow(speed / 100.0, 0.30)), "stage %d" % stage)
	for speed in [1, 100000]:
		f.panel[5] = speed
		f.refresh_speed()
		check(f.move_speed == (72 if speed == 1 else 324), "movement limits")
	b.queue_free()
	await process_frame
	print("Speed runtime failures: ", failures)
	quit(int(failures > 0))

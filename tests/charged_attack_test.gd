extends SceneTree

const Battle = preload("res://scenes/playtest/battle.tscn")
const CASES := ["thunder_punch", "thunder_fang", "charge_beam", "boost", "fire", "bolt"]
var failed := false
var out := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out = args[0]
		root.size = Vector2i(896, 640)
	_run.call_deferred()


func _run() -> void:
	for key in CASES:
		await _case(key, "show")
		if key in ["thunder_punch", "thunder_fang"]:
			await _case(key, "evade")
			await _case(key, "diagonal")
		if key == "boost":
			await _case(key, "max")
			await _case(key, "diagonal")
	# Let the audio mixer retire playback handles after scene teardown.
	await create_timer(0.2, true, false, true).timeout
	quit(1 if failed else 0)


func _case(key: String, mode: String) -> void:
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var melee := key in ["thunder_punch","thunder_fang"]
	var clash := key in ["fire","bolt"]
	b.setup(135 if key == "thunder_fang" else 26, 25 if key == "bolt" else 255)
	b.finish_entrance()
	var f = b.player
	var e = b.enemy
	var slot := 0 if melee else 1
	f.position = Vector2(338, 640)
	e.position = Vector2(1440, 555)
	if mode == "diagonal":
		f.position = b.FLOOR.position + Vector2(24, 24)
		e.position = b.FLOOR.end - Vector2(24, 24)
	if mode == "max":
		f.stages.special_attack = 6
	# Choose reproducible natural rolls without changing any move data.
	for trial in range(1, 100):
		b.hit_rng.seed = trial
		var accuracy: int = b.hit_rng.randi_range(1, 100)
		var stage: int = b.hit_rng.randi_range(1, 100)
		if accuracy <= 90 and (stage <= 70) == (key != "charge_beam"):
			b.hit_rng.seed = trial
			break
	b.condition_rng.seed = 35
	var record := mode == "show" and not out.is_empty()
	var path := out.path_join(key)
	if record:
		DirAccess.make_dir_recursive_absolute(path)
	var hp: int = e.hp
	var hit := false
	var boost := false
	var held := false
	var dash := false
	var close := -1
	var strike := -1
	var contacts := 0
	for tick in (270 if clash else 124):
		var fire := tick == 12
		var dodge := mode == "evade" and close >= 0 and tick == close + 8
		var move := Vector2.DOWN if (mode == "diagonal" and melee and tick >= 25 and tick < 45) else Vector2.ZERO
		if mode == "diagonal":
			move = -move
		b.advance(Vector2.ZERO, false, [slot] if fire else [], move, [0 if key == "bolt" else 2] if fire and clash else [], false, false, dodge)
		if f.lock_dash_pose == f.LockDashPose.CLOSE and close < 0:
			close = tick
		if f.lock_dash_pose == f.LockDashPose.STRIKE and strike < 0:
			strike = tick
		held = held or not b.ranged_clashes.is_empty()
		for burst in b.bursts:
			if burst.kind == "charged_hit":
				if burst.left == burst.max:
					contacts += 1
				hit = true
			dash = dash or burst.kind == "charged_wake"
			boost = boost or burst.kind == "charge_boost"
		if record and tick % 2 == 0:
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(path.path_join("%03d.png" % (tick >> 1)))
	var ok: bool = hit and e.hp < hp and contacts == 1
	if clash:
		ok = held and b.ranged_clashes.is_empty() and not boost and not hit
	elif melee:
		if mode == "evade":
			ok = not hit and e.hp == hp
		ok = ok and dash and close >= 0 and strike - close == 12
	else:
		var expected := key == "boost" and mode != "max"
		ok = ok and boost == expected and f.stages.special_attack == (6 if mode == "max" else int(expected))
	print(key, " ", mode, " ok=", ok, " hit=",hit," count=",contacts, " boost=",boost, " dash=",dash, " close=",close, " strike=",strike," held=",held)
	failed = failed or not ok
	b.free()
	await process_frame


extends SceneTree

const Battle = preload("res://scenes/playtest/battle.tscn")
const USERS := {"fire_punch":[126,0], "ice_punch":[124,0], "fire_fang":[58,2], "bite":[52,3], "crunch":[24,2]}
var failed := false
var out := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out = args[0]
		root.size = Vector2i(896, 640)
	_run.call_deferred()


func _run() -> void:
	for key in USERS:
		await _case(key, "show", key)
		if out.is_empty():
			await _case(key, "diagonal")
			await _case(key, "dodge")
	await _case("crunch", "drop", "crunch_drop")
	await _case("ice_punch", "freeze", "ice_freeze")
	await _case("fire_fang", "dodge", "shift")
	if out.is_empty():
		await _case("crunch", "floor")
		await _case("fire_punch", "burn")
		await _case("bite", "flinch")
	# Let the audio mixer retire playback handles after scene teardown.
	await create_timer(0.2, true, false, true).timeout
	quit(1 if failed else 0)


func _case(key: String, mode: String, label := "") -> void:
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	b.setup(USERS[key][0], 133)
	b.finish_entrance()
	var f = b.player
	var e = b.enemy
	var slot: int = USERS[key][1]
	f.position = Vector2(220, 640)
	e.position = Vector2(1170, 555)
	if mode == "diagonal":
		f.position = b.FLOOR.position + Vector2(25,25)
		e.position = b.FLOOR.end - Vector2(25,25)
	if mode == "floor":
		e.stages.defense = -6
	# Reproducible RNG rolls. Leave the battle's real move chances untouched.
	for seed_value in range(1,500):
		b.hit_rng.seed = seed_value
		var roll: int = b.hit_rng.randi_range(1,100)
		if (roll <= 20) == (mode in ["drop","floor"]) and roll <= 95:
			b.hit_rng.seed = seed_value
			break
	for seed_value in range(1,500):
		b.condition_rng.seed = seed_value
		var roll: int = b.condition_rng.randi_range(1,100)
		if (roll <= 10 if mode in ["freeze","burn","flinch"] else roll > 35):
			b.condition_rng.seed = seed_value
			break
	var capture := not out.is_empty()
	var path := out.path_join(label)
	if capture:
		DirAccess.make_dir_recursive_absolute(path)
	var hp: int = e.hp
	var close := -1
	var strike := -1
	var hits := 0
	var trail := false
	var drop := false
	var frozen := false
	var burn := false
	var flinch := false
	for tick in 136:
		var dodge := mode == "dodge" and close >= 0 and tick == close + 8
		var heading := Vector2.UP if mode == "diagonal" and tick >= 21 and tick < 48 else Vector2.ZERO
		b.advance(Vector2.ZERO,false,[slot] if tick == 12 else [],heading,[],false,false,dodge)
		if f.lock_dash_pose == f.LockDashPose.CLOSE and close < 0:
			close = tick
		if f.lock_dash_pose == f.LockDashPose.STRIKE and strike < 0:
			strike = tick
		frozen = frozen or e.major == "冰冻"
		for fx in b.bursts:
			if fx.kind == "charged_hit" and fx.left == fx.max and fx.style == key:
				hits += 1
			trail = trail or fx.kind == "charged_wake"
			drop = drop or fx.kind == "armor_drop"
			burn = burn or fx.kind == "burn_flare"
			flinch = flinch or fx.kind == "fang_flinch"
		if capture and tick % 2 == 0:
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(path.path_join("%03d.png" % (tick >> 1)))
	var ok: bool = trail and close >= 0 and strike - close == 12
	ok = ok and ((e.hp == hp and hits == 0) if mode == "dodge" else (hits == 1 and e.hp < hp))
	ok = ok and drop == (mode == "drop") and frozen == (mode == "freeze")
	if mode == "drop": ok = ok and e.stages.defense == -1
	if mode == "floor": ok = ok and e.stages.defense == -6
	if mode == "burn": ok = ok and burn
	if mode == "flinch": ok = ok and flinch
	print(key, " ",mode," ok=",ok," hits=",hits," close=",close," strike=",strike," frozen=",frozen," drop=",drop," burn=",burn," flinch=",flinch)
	failed = failed or not ok
	b.free()
	await process_frame

extends SceneTree

const Battle = preload("res://scenes/playtest/battle.tscn")
const USERS := {"dragon_claw":[149,2], "shadow_claw":[94,0], "scratch":[255,0], "slash":[52,2], "cut":[83,0]}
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
		await _case(key,"show",key)
		if out.is_empty():
			await _case(key,"diagonal")
			await _case(key,"evade")
	await _case("dragon_claw","chase","chase")
	await _case("shadow_claw","air","air")
	await _case("cut","evade","shift")
	# Let the audio mixer retire playback handles after scene teardown.
	await create_timer(0.2, true, false, true).timeout
	quit(1 if failed else 0)


func _case(key: String, mode: String, label := "") -> void:
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	b.setup(USERS[key][0],252)
	b.finish_entrance()
	var f = b.player
	var e = b.enemy
	var slot: int = USERS[key][1]
	f.position = Vector2(246,630)
	e.position = Vector2(1170,560)
	if mode == "diagonal":
		f.position = b.FLOOR.position + Vector2(22,22)
		e.position = b.FLOOR.end - Vector2(22,22)
	elif mode == "air":
		f.position = Vector2(759,620)
		e.position = Vector2(866,615)
	elif mode == "chase":
		e.position = Vector2(1470,420)
	var original: Vector2 = e.position
	b.hit_rng.seed = 21
	b.condition_rng.seed = 42
	var hp: int = e.hp
	var path := out.path_join(label)
	if not out.is_empty():
		DirAccess.make_dir_recursive_absolute(path)
	var close := -1
	var strike := -1
	var impacts := 0
	var hp_events := 0
	var launch_height := 0.0
	var side_ok := true
	var travel := 0.0
	for tick in 144:
		var dodge := mode == "evade" and close >= 0 and tick == close+8
		var heading := Vector2.DOWN if (mode=="chase" and tick>=22 and tick<66) or dodge else Vector2.ZERO
		var before: int = e.hp
		var air := mode=="air"
		b.advance(Vector2.ZERO,air and tick==5,[slot] if tick==(14 if air else 12) else [],heading,[],false,false,dodge)
		if before > e.hp:
			hp_events += 1
		if f.lock_dash_pose == f.LockDashPose.CLOSE and close < 0:
			close = tick
			travel = original.distance_to(e.position)
		if f.lock_dash_pose == f.LockDashPose.STRIKE and strike < 0:
			strike = tick
			launch_height = f.height
		for fx in b.bursts:
			if fx.kind == "blade_swing" and fx.style == key:
				if fx.left == fx.max and fx.hit:
					impacts += 1
				if key == "cut" and mode == "show":
					side_ok = side_ok and f.position.x < e.position.x and fx.texture != null
		if not out.is_empty() and tick % 2 == 0:
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(path.path_join("%03d.png" % (tick >> 1)))
	var ok: bool = close >= 0 and strike-close == 12 and side_ok
	ok = ok and (impacts==0 and hp==e.hp if mode=="evade" else impacts==1 and hp_events==1)
	if mode=="air": ok = ok and launch_height>0
	if mode=="chase": ok = ok and travel>90
	print(key," ",mode," ok=",ok," close=",close," strike=",strike," hits=",impacts," lift=",launch_height," travel=",travel)
	failed = failed or not ok
	b.free()
	await process_frame


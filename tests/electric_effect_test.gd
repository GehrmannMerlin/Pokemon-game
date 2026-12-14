extends SceneTree

const Battle = preload("res://scenes/playtest/battle.tscn")
const CASES := [["thunder_shock",135,2], ["shock_wave",63,3], ["spark",100,0],
	["thunderbolt",25,0], ["thunder",25,3], ["clash",25,0]]
var failed := false
var out := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out = args[0]
		root.size = Vector2i(896, 640)
	_run.call_deferred()


func _run() -> void:
	for item in CASES:
		await _case(item, false)
		if item[0] not in ["spark", "clash"]:
			await _case(item, true)
	# Let the audio mixer retire playback handles after scene teardown.
	await create_timer(0.2, true, false, true).timeout
	quit(1 if failed else 0)


func _case(item: Array, diagonal: bool) -> void:
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var key: String = item[0]
	var clash := key == "clash"
	b.setup(item[1], 255)
	b.finish_entrance()
	var f = b.player
	var e = b.enemy
	var slot: int = item[2]
	f.position = Vector2(338, 640)
	e.position = Vector2(1440, 555)
	if diagonal:
		f.position = b.FLOOR.position + Vector2(24, 24)
		e.position = b.FLOOR.end - Vector2(24, 24)
	elif key == "spark":
		f.position = Vector2(836, 610)
		e.position = Vector2(966, 610)
	# 隔离容错测试中的随机命中率，不改变正式数据。
	if key == "thunder":
		f.moves[slot] = f.moves[slot].duplicate()
		f.moves[slot].accuracy = 100
	var record := not diagonal and not out.is_empty()
	var hp: int = e.hp
	var seen := false
	var flight := false
	var dash := false
	var held := false
	var path := out.path_join(key)
	if record:
		DirAccess.make_dir_recursive_absolute(path)
	var end := 268 if clash else 110
	for tick in end:
		var fire := tick == 12
		b.advance(Vector2.RIGHT if fire and key == "spark" else Vector2.ZERO, false, [slot] if fire else [], Vector2.ZERO, [2] if fire and clash else [])
		flight = flight or not b.projectiles.is_empty()
		held = held or not b.ranged_clashes.is_empty()
		for burst in b.bursts:
			if burst.kind == "electric_hit" and burst.electric_fx == key:
				seen = true
			if burst.kind == "spark_wake":
				dash = true
		if record and tick % 2 == 0:
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(path.path_join("%03d.png" % (tick >> 1)))
	var ok: bool = (held and b.ranged_clashes.is_empty()) if clash else (seen and e.hp < hp and (dash if key == "spark" else flight))
	print(key, " diagonal=", diagonal, " ok=", ok, " hp=", e.hp, " flight=",flight, " dash=",dash, " held=",held)
	failed = failed or not ok
	b.free()
	await process_frame


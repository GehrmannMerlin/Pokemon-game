extends SceneTree
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var out := "res://docs/自由对战登场验收/最终/窗口验证"
	DirAccess.make_dir_recursive_absolute(out)
	var game = load("res://scenes/playtest/main.tscn").instantiate()
	root.add_child(game)
	game.forced_opponent_trainer_id = "CHAMPION_Cynthia"
	game.player_id = 252
	game.opponent_id = 257
	await process_frame
	game._show_battle()
	await process_frame
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	for pair in [Vector2i(896, 640), Vector2i(1120, 800), Vector2i(1280, 720), Vector2i(1440, 900)]:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		root.size = pair
		for step in 3:
			await process_frame
		# 由窗口尺寸变化驱动真实 _fit_arena_camera；再定位到动作定格。
		battle._fit_arena_camera()
		battle._entrance_time = 4.40
		battle._update_entrance_view()
		for step in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var path := out.path_join("window_%dx%d_actual_%dx%d.png" % [pair.x, pair.y, image.get_width(), image.get_height()])
		image.save_png(path)
		print("window=", pair, " viewport=", root.get_visible_rect().size, " texture=", image.get_size(), " screen=", DisplayServer.screen_get_size())
	# 全屏（使用显示器当前分辨率）；只记录根视口实际捕获。
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	for step in 8:
		await process_frame
	battle._fit_arena_camera()
	battle._entrance_time = 4.40
	battle._update_entrance_view()
	for step in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var full := root.get_texture().get_image()
	full.save_png(out.path_join("fullscreen_%dx%d.png" % [full.get_width(), full.get_height()]))
	print("fullscreen viewport=", root.get_visible_rect().size, " texture=", full.get_size(), " screen=", DisplayServer.screen_get_size(), " window=", DisplayServer.window_get_size())
	quit(0)

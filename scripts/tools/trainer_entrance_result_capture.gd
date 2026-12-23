extends SceneTree
## 实机截取：单打正式战斗结束结果面板，以及点击“再战”后的新开场身份。
## godot --path . --script res://scripts/tools/trainer_entrance_result_capture.gd -- <输出目录>

var _out := "res://docs/自由对战登场验收/最终/结果与再战"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: _out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(896, 640)
	var game = load("res://scenes/playtest/main.tscn").instantiate()
	root.add_child(game)
	game.forced_opponent_trainer_id = "CHAMPION_Steven"
	game.player_id = 252
	game.opponent_id = 257
	await process_frame
	game._show_battle()
	await process_frame
	game.forced_opponent_trainer_id = ""
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	battle.finish_entrance()
	battle.hud.refresh()
	for step in 6:
		battle._physics_process(1.0 / 60.0)
	battle.enemy.hp = 0
	battle.advance(Vector2.ZERO, false, [])
	for step in 70:
		if battle.hud.rematch_button.visible:
			break
		battle._physics_process(1.0 / 60.0)
	await _settle()
	await _save("19-战斗结束与再战入口.png")
	var first_id: String = String(battle._opponent_trainer_profile.person_key)
	battle.hud.rematch_button.pressed.emit()
	for step in 3:
		await process_frame
	var rematch = game.get_node("Battle")
	rematch.set_physics_process(false)
	var second_profile: Dictionary = rematch._opponent_trainer_profile
	rematch._entrance_time = 0.95
	rematch._update_entrance_view()
	await _settle()
	await _save("20-点击再战后的新横幅.png")
	print("result capture: previous=", first_id, " rematch=", second_profile.id, " ", second_profile.name,
		" different_person=", String(second_profile.person_key) != first_id)
	quit(0)


func _settle() -> void:
	for step in 4:
		await process_frame
	await RenderingServer.frame_post_draw


func _save(file_name: String) -> void:
	root.get_texture().get_image().save_png(_out.path_join(file_name))

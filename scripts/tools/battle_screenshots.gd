extends SceneTree
## 渲染战斗内 HUD 的真实画面，用于人工核对。运行：
## godot --path . --script scripts/tools/battle_screenshots.gd -- <输出目录>

var _out := "user://ui-shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(896, 640)
	var game: Node = load("res://scenes/playtest/main.tscn").instantiate()
	root.add_child(game)
	game.allow_launcher_return = true
	game.player_id = 252
	game.opponent_id = 258
	await process_frame
	game._show_battle()
	await process_frame
	print("battle ready")
	var battle: Node = game.get_node("Battle")
	battle.set_physics_process(false)
	await _settle()
	await _save("20-battle-entrance.png")
	print("entrance saved")
	battle.finish_entrance()
	battle.hud.refresh()
	await _settle()
	await _save("21-battle-hud.png")
	battle.player.cooldowns[1] = 45
	battle.player.stamina = battle.player.max_stamina * 0.4
	battle.player.hp = int(battle.player.panel[0] * 0.35)
	battle.enemy.hp = int(battle.enemy.panel[0] * 0.18)
	battle.hud.refresh()
	await _settle()
	await _save("22-battle-low-hp.png")
	battle.result = "胜利"
	battle.hud.refresh()
	await _settle()
	await _save("23-battle-result.png")
	print("Battle screenshots written to ", ProjectSettings.globalize_path(_out))
	quit(0)


func _settle() -> void:
	for step in 4:
		await process_frame
	await RenderingServer.frame_post_draw


func _save(file_name: String) -> void:
	root.get_texture().get_image().save_png(_out.path_join(file_name))

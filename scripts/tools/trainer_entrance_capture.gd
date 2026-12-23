extends SceneTree
## 实机截取训练家登场关键分镜（非无头，使用真实 Godot 渲染）。
## godot --path . --script res://scripts/tools/trainer_entrance_capture.gd -- <素材ID> <输出目录> [宽x高] [team]

var _out := "res://docs/自由对战登场验收"
var _trainer := "CHAMPION_Steven"
var _size := Vector2i(896, 640)
var _team_mode := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: _trainer = args[0]
	if args.size() > 1: _out = args[1]
	if args.size() > 2:
		var pair := args[2].split("x")
		if pair.size() == 2: _size = Vector2i(int(pair[0]), int(pair[1]))
	if args.size() > 3 and args[3] == "team": _team_mode = true
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	root.size = _size
	var game: Node = load("res://scenes/playtest/main.tscn").instantiate()
	root.add_child(game)
	game.forced_opponent_trainer_id = _trainer
	game.player_id = 252
	game.opponent_id = 257
	if _team_mode:
		var team: Array[int] = [252, 6, 9, 3, 65802, 1]
		game.player_team_ids = team
	await process_frame
	game._show_battle()
	await process_frame
	await process_frame
	var battle: Node = game.get_node("Battle")
	battle.set_physics_process(false)
	var entrance: Node = battle._trainer_entrance
	var duration: float = entrance.total_duration
	var profile: Dictionary = battle._opponent_trainer_profile
	var bounds: Dictionary = entrance.phase_bounds(entrance.action_duration)
	var action: Array = bounds.action
	var hold: Array = bounds.enemy_hold
	var player_shot: Array = bounds.player_closeup
	var pullback: Array = bounds.pull_back
	var prethrow: Array = bounds.arena_hold
	var throw0: Array = bounds.throw_player
	var burst0: Array = bounds.player_burst
	var throw1: Array = bounds.throw_enemy
	var burst1: Array = bounds.enemy_burst
	print("capture ", _trainer, " ", profile.get("name"), " frames=", profile.get("frame_count"),
		" played=", profile.get("action_frame_count"), " A=", entrance.action_duration, " total=", duration)
	var shots: Array = [
		["01-横幅停留", 1.08],
		["02-镜头推向敌方", (float(bounds.push_in[0]) + float(bounds.push_in[1])) * 0.5],
		["03-敌方动作前半", float(action[0]) + entrance.action_duration * 0.28],
		["04-敌方动作峰值", float(action[0]) + entrance.action_duration * 0.82],
		["05-敌方姿势定格", float(hold[0]) + 0.10],
		["06-佑树持球特写", float(player_shot[0]) + 0.48],
		["07-镜头拉回中途", float(pullback[0]) + 0.19],
		["08-回到全景未投球", float(prethrow[0]) + 0.05],
		["09-我方投球飞行", float(throw0[0]) + 0.52],
		["10-我方精灵释放", float(burst0[0]) + 0.06],
		["11-敌方投球飞行", float(throw1[0]) + 0.52],
		["12-敌方精灵释放", float(burst1[0]) + 0.06],
		["13-双方精灵落地", duration - 0.06],
	]
	for shot: Array in shots:
		battle._entrance_time = float(shot[1])
		battle._update_entrance_view()
		await _settle()
		await _save("%s-%s.png" % [_trainer, shot[0]])
	await _capture_live_battle(battle, game)
	print("saved to ", ProjectSettings.globalize_path(_out))
	quit(0)


func _capture_live_battle(battle: Node, game: Node) -> void:
	battle.finish_entrance()
	battle.hud.refresh()
	for step in 8:
		battle._physics_process(1.0 / 60.0)
	await _settle()
	await _save("%s-14-正式战斗HUD.png" % _trainer)
	if battle.player_party.size() < 2:
		return
	battle.switch_player_to_slot(1)
	for step in 38:
		battle._physics_process(1.0 / 60.0)
	await _settle()
	await _save("%s-15-换人抛出" % _trainer + ".png")
	for step in 15:
		battle._physics_process(1.0 / 60.0)
	await _settle()
	await _save("%s-16-换人入场" % _trainer + ".png")
	for step in 35:
		battle._physics_process(1.0 / 60.0)
	await _settle()
	await _save("%s-17-换人完成" % _trainer + ".png")
	# 战斗结束面板与再战入口。
	battle.enemy.hp = 0
	battle.advance(Vector2.ZERO, false, [])
	for step in 80:
		if battle.hud.rematch_button.visible:
			break
		battle._physics_process(1.0 / 60.0)
	await _settle()
	await _save("%s-18-战斗结束.png" % _trainer)


func _settle() -> void:
	for step in 4:
		await process_frame
	await RenderingServer.frame_post_draw


func _save(file_name: String) -> void:
	var image := root.get_texture().get_image()
	image.save_png(_out.path_join(file_name))

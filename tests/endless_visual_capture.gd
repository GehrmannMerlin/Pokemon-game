extends SceneTree
## 无尽挑战窗口验收与截图：四模式大厅 -> NPC 横幅/特写 -> 首战 -> 胜利结算 -> 下一场。
## 运行：godot --path . --resolution 896x640 --script res://tests/endless_visual_capture.gd -- <输出目录>

const Service = preload("res://scripts/save/player_save_service.gd")
const Catalog = preload("res://scripts/save/initial_catalog.gd")
const Session = preload("res://scripts/lobby/lobby_session.gd")
const LobbyScene = preload("res://scenes/lobby/player_lobby.tscn")
const MainScene = preload("res://scenes/playtest/main.tscn")
const Rules = preload("res://scripts/playtest/endless_rules.gd")
const EndlessTrainers = preload("res://scripts/playtest/endless_trainer_catalog.gd")

var out_dir := "res://previews/endless_qa"
var failures := 0
var root_dir := "user://test_runs/visual_endless/"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("Endless visual capture requires a display window.")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if not arg.begins_with("--"):
			out_dir = arg
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	_remove_tree(ProjectSettings.globalize_path(root_dir))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(root_dir))
	var service := Service.new(root_dir)
	var claimed: Dictionary = service.confirm_claim(_request([257, 254, 282, 376, 724, 6]), [])
	_check(bool(claimed.ok), "Isolated formal save fixture created.")
	if not bool(claimed.ok):
		quit(1)
		return
	var save: Dictionary = claimed.save
	var snapshot: Dictionary = service.get_battle_snapshot().snapshot
	var session := Session.new()
	session.apply_save(save)
	session.select_mode("endless")
	var lobby: Control = LobbyScene.instantiate()
	lobby.setup(session, service)
	root.add_child(lobby)
	await process_frame
	await process_frame
	lobby.call("_open_mode_menu")
	await _shot("01_lobby_endless_menu")
	lobby.queue_free()
	await process_frame
	await create_timer(0.12).timeout

	var playtest := MainScene.instantiate()
	playtest.allow_launcher_return = true
	playtest.formal_snapshot = snapshot
	playtest.endless_mode = true
	playtest.endless_seed = _seed_for_new_portrait("endless_iono")
	root.add_child(playtest)
	await process_frame
	await process_frame
	var first: Node = playtest.current_view
	first.set_physics_process(false)
	_check(String(first.endless_trainer_name) == "奇树", "Seeded capture uses a newly archived NPC portrait (%s)." % first.endless_trainer_name)
	_check(EndlessTrainers.is_valid(first._opponent_trainer_profile), "New archive portrait is valid for battle entrance.")
	# 横幅：两位训练家在同一帧亮相。
	first._entrance_time = 0.95
	first._update_entrance_view()
	first._update_entrance_trainers(first._trainer_entrance.phase())
	await _shot("02_npc_entrance_banner")
	# 对手动作特写：使用 64×64 静态立绘，在同样的登场机位中显示。
	first._entrance_time = 2.55
	first._update_entrance_view()
	first._update_entrance_trainers(first._trainer_entrance.phase())
	await _shot("03_npc_closeup")
	# 我方正面特写同样使用更近看台的窄视场；此时仍展示原立绘。
	first._entrance_time = float(first._trainer_entrance.phase_bounds()["player_closeup"][0]) + 0.36
	first._update_entrance_view()
	first._update_entrance_trainers(first._trainer_entrance.phase())
	_check(first._trainer_sprites[0].visible and not first._field_trainers[0].visible,
		"The player's close-up still shows the portrait sprite.")
	await _shot("03a_player_closeup")
	# 我方正面特写拉回全局后，尚未开始抛球时场边就应为侧身游戏小人。
	var bounds: Dictionary = first._trainer_entrance.phase_bounds()
	first._entrance_time = float(bounds["pull_back"][1]) + 0.02
	first._update_entrance_view()
	first._update_entrance_trainers(first._trainer_entrance.phase())
	_check(first._field_trainers[0].visible and first._field_trainers[1].visible
		and not first._trainer_sprites[0].visible and not first._trainer_sprites[1].visible,
		"Overview return swaps to side-view map sprites before the throw.")
	await _shot("03b_overview_field_small_people")
	first.finish_entrance()
	await process_frame
	await process_frame
	_check(first.enemy_party.size() == 6 and Rules.validate_team(first.enemy_party.map(
		func(fighter: Variant) -> int: return int(fighter.species.id)), 6),
		"First opponent has a valid six-member random team.")
	await _shot("04_endless_battle")
	first.weather.start("rain", first.frame_number, "")
	first.terrain.queue(first.player, "electric")
	first.terrain.resolve(first)
	first.hud.queue_redraw()
	await _shot("05b_weather_terrain_timers")
	first.weather.clear()
	first.terrain.clear()
	first.result = "你赢了"
	first.hud.refresh()
	await _shot("05_endless_win_result")
	var first_person := String(first._opponent_trainer_profile.person_key)
	first.rematch_requested.emit()
	await process_frame
	await process_frame
	var second: Node = playtest.current_view
	second.set_physics_process(false)
	_check(second != first and int(playtest.endless_streak) == 1, "Next opponent follows a win.")
	_check(String(second._opponent_trainer_profile.person_key) != first_person,
		"Second opponent identity differs from the first.")
	second._entrance_time = 0.95
	second._update_entrance_view()
	second._update_entrance_trainers(second._trainer_entrance.phase())
	await _shot("06_next_npc_banner")
	playtest.queue_free()
	await process_frame
	await create_timer(0.12).timeout
	_remove_tree(ProjectSettings.globalize_path(root_dir))
	print("Endless visual capture finished: %d failures" % failures)
	quit(0 if failures == 0 else 1)


func _seed_for_new_portrait(wanted_id: String) -> int:
	for seed_value in range(1, 2000):
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var picked := EndlessTrainers.draw(rng)
		if String(picked.get("id", "")) == wanted_id:
			return seed_value
	return 0


func _shot(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := ProjectSettings.globalize_path(out_dir.path_join(file_name + ".png"))
	if image.save_png(path) != OK:
		failures += 1
		push_error("Could not save screenshot %s" % path)
	else:
		print("saved ", path)


func _request(ids: Array) -> Dictionary:
	var members: Array = []
	for value: Variant in ids:
		var runtime := int(value)
		var options := Catalog.ability_options(Catalog.species_for(runtime))
		var chosen: Dictionary = options[0]
		members.append({"species_id": runtime, "form_key": "0", "ability_id": int(chosen.id),
			"ability_slot": String(chosen.slot)})
	return {"character_id": "may", "outfit_id": "default", "nickname": "小遥", "members": members}


func _remove_tree(full_path: String) -> void:
	if not DirAccess.dir_exists_absolute(full_path):
		return
	var dir := DirAccess.open(full_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while not entry.is_empty():
		if entry != "." and entry != "..":
			var child := full_path.path_join(entry)
			if dir.current_is_dir():
				_remove_tree(child)
			else:
				DirAccess.remove_absolute(child)
		entry = dir.get_next()
	dir.list_dir_end()
	DirAccess.remove_absolute(full_path)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

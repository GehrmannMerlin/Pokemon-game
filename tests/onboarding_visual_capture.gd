extends SceneTree
## 有渲染窗口的实机截图：创建三步、确认弹窗、伙伴报告、读档大厅、资料编辑、剧情选槽与异常恢复。
## 运行：godot --path . --resolution 896x640 --script res://tests/onboarding_visual_capture.gd -- <输出目录>

const StartupScript = preload("res://scenes/story/startup.gd")
const Service = preload("res://scripts/save/player_save_service.gd")
const InitialCatalog = preload("res://scripts/save/initial_catalog.gd")

var out_dir := "res://docs/正式存档验收/screenshots"
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("Onboarding visual capture requires a display window.")
		quit()
		return
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if not arg.begins_with("--"):
			out_dir = arg
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var root_main := "user://test_runs/visual_main/"
	var root_bad := "user://test_runs/visual_bad/"
	for root_path in [root_main, root_bad]:
		_remove_tree(ProjectSettings.globalize_path(root_path))
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(root_path))
	# ── 首次建档全流程 ──
	var game: Node = StartupScript.new()
	game.set_save_root(root_main)
	root.add_child(game)
	if game.has_node("EmeraldIntro"):
		game.get_node("EmeraldIntro").finished.emit()
	await create_timer(0.2).timeout
	_click(Vector2(760, 500))
	await process_frame
	await create_timer(0.25).timeout
	var wizard: Node = game.get("_view")
	_check(wizard != null and wizard.name == "CreationWizard", "Cover click opens creation wizard for an empty save.")
	if wizard == null:
		_finish(game)
		return
	await _shot("01_identity")
	wizard._on_next_pressed()
	await process_frame
	wizard._nick_edit.text = "小遥"
	wizard._on_nick_changed("小遥")
	wizard._nick_edit.caret_column = wizard._nick_edit.text.length()
	await _shot("02_nickname")
	wizard._on_next_pressed()
	await process_frame
	for runtime in [257, 254, 282, 376]:
		wizard._select_preview_runtime(runtime, false)
		for option: Dictionary in InitialCatalog.ability_options(InitialCatalog.species_for(runtime)):
			if bool(option.hidden):
				wizard._on_ability_pressed(int(option.id), String(option.slot))
				break
		wizard._do_add_selected()
		await process_frame
	wizard._select_preview_runtime(282, false)
	await _shot("03_team_select")
	# 预览隐藏特性并应用更新
	for option: Dictionary in InitialCatalog.ability_options(InitialCatalog.species_for(282)):
		if not bool(option.hidden):
			wizard._on_ability_pressed(int(option.id), String(option.slot))
			break
	wizard._on_right_action()
	await process_frame
	for runtime in [724, 6]:
		wizard._select_preview_runtime(runtime, false)
		wizard._do_add_selected()
		await process_frame
	wizard._open_confirm_modal()
	await process_frame
	await _shot("04_confirm")
	wizard._submit_claim()
	await process_frame
	await create_timer(0.15).timeout
	await _shot("05_report")
	wizard._report_enter.pressed.emit()
	await process_frame
	await process_frame
	await create_timer(0.25).timeout
	var lobby: Node = game.get("_view")
	_check(lobby != null and lobby.name == "PlayerLobby", "Partner report enters lobby.")
	await _shot("06_lobby")
	if lobby != null:
		# 资料编辑：两页截图。
		lobby.call("_on_profile_pressed")
		await process_frame
		await create_timer(0.2).timeout
		var profile: Node = game.get("_view")
		_profile_edit_shot_character(profile)
		await _shot("07_profile_identity")
		profile._preview_character("may")
		await process_frame
		profile._on_next_pressed()
		await process_frame
		await _shot("08_profile_nickname")
		profile._on_back_pressed()
		await process_frame
		profile._on_back_pressed()
		await process_frame
		await process_frame
		await create_timer(0.2).timeout
		lobby = game.get("_view")
		# 剧情选槽。
		lobby.find_child("Lobby_story", true, false).pressed.emit()
		await process_frame
		await create_timer(0.2).timeout
		await _shot("09_story_slots")
	game.queue_free()
	await process_frame
	# ── 异常恢复页：主档损坏，备份可用 ──
	var bad_service := Service.new(root_bad)
	var request := {"character_id": "brendan", "outfit_id": "emerald", "nickname": "恢复测试", "members": []}
	for runtime in [257, 254, 282, 376, 724, 6]:
		var options := InitialCatalog.ability_options(InitialCatalog.species_for(runtime))
		request.members.append({"species_id": runtime, "form_key": "0", "ability_id": int(options[0].id),
			"ability_slot": String(options[0].slot)})
	bad_service.confirm_claim(request, [0])
	bad_service.update_battle_profile("恢复测试改", "ethan", "default")
	bad_service.store.write_text(Service.BATTLE_PATH, "{corrupted")
	var bad_game: Node = StartupScript.new()
	bad_game.set_save_root(root_bad)
	root.add_child(bad_game)
	if bad_game.has_node("EmeraldIntro"):
		bad_game.get_node("EmeraldIntro").finished.emit()
	await create_timer(0.2).timeout
	_click(Vector2(760, 500))
	await process_frame
	await create_timer(0.25).timeout
	await _shot("10_recovery_backup")
	_check(bad_game.get("_view") != null and bad_game.get("_view").name == "EntryChoice"
		and String(bad_game.get("_view")._title).contains("备份"), "Corrupted primary with backup opens recovery page.")
	_finish(bad_game)


func _profile_edit_shot_character(profile: Node) -> void:
	if profile == null:
		return


func _shot(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := ProjectSettings.globalize_path(out_dir.path_join(file_name + ".png"))
	var err := image.save_png(path)
	if err != OK:
		failures += 1
		push_error("Could not save screenshot %s" % path)
	else:
		print("saved ", path)


func _finish(game: Node) -> void:
	game.queue_free()
	await process_frame
	await create_timer(0.2).timeout
	for root_path in ["user://test_runs/visual_main/", "user://test_runs/visual_bad/"]:
		_remove_tree(ProjectSettings.globalize_path(root_path))
	print("Onboarding visual capture finished: %d failures" % failures)
	quit(0 if failures == 0 else 1)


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


func _click(pos: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = pos
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

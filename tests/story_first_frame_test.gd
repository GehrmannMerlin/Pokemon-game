extends SceneTree
## 有渲染窗口时的首帧验收：封面点击只进大厅；剧情需选槽与身份向导；地图构建期间保留旧画面遮罩。
## 运行：godot --path . --script res://tests/story_first_frame_test.gd [-- <截图目录>]

const StartupScript = preload("res://scenes/story/startup.gd")
const Service = preload("res://scripts/save/player_save_service.gd")
const InitialCatalog = preload("res://scripts/save/initial_catalog.gd")
var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("Story first frame: requires a display; use story_opening_smoke.gd for logic.")
		quit()
		return
	var root_dir := "user://test_runs/story_first_frame/"
	_remove_tree(ProjectSettings.globalize_path(root_dir))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(root_dir))
	var service := Service.new(root_dir)
	var request := {"character_id": "brendan", "outfit_id": "emerald", "nickname": "首帧测试", "members": []}
	for runtime in [257, 254, 282, 376, 724, 6]:
		var options := InitialCatalog.ability_options(InitialCatalog.species_for(runtime))
		request.members.append({"species_id": runtime, "form_key": "0", "ability_id": int(options[0].id),
			"ability_slot": String(options[0].slot)})
	service.confirm_claim(request, [0])
	var capture := ""
	for arg in OS.get_cmdline_user_args():
		if not arg.begins_with("--"):
			capture = arg
	var game: Node = StartupScript.new()
	game.set_save_root(root_dir)
	root.add_child(game)
	if game.has_node("EmeraldIntro"):
		game.get_node("EmeraldIntro").finished.emit()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	await create_timer(0.2).timeout
	# 封面点击：预建档玩家进入大厅，不穿透到主操作。
	_click(Vector2(720, 490))
	await process_frame
	var lobby := game.get_node_or_null("PlayerLobby")
	_check(lobby != null and not game.has_node("TitleScreen") and not game.has_node("EmeraldWorld"),
		"A cover click opens the lobby for a returning player without starting other flows.")
	if lobby == null:
		_finish(game, root_dir)
		return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	await create_timer(0.2).timeout
	var story_button := lobby.find_child("Lobby_story", true, false) as Button
	_check(story_button != null, "Lobby exposes its story entry.")
	if story_button == null:
		_finish(game, root_dir)
		return
	_click(story_button.get_global_rect().get_center())
	await process_frame
	await create_timer(0.2).timeout
	var slots_view: Node = game.get("_view")
	_check(slots_view != null and slots_view.name == "StorySlots" and not game.has_node("EmeraldWorld"),
		"Real click on 剧情模式 opens three-slot selection instead of jumping into a map.")
	if capture != "":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(capture.path_join("story_slots.png"))
	var start_button := slots_view.find_child("StorySlot_0_Start", true, false) as Button
	_check(start_button != null, "Empty slot exposes start button.")
	if start_button == null:
		_finish(game, root_dir)
		return
	_click(start_button.get_global_rect().get_center())
	await process_frame
	await create_timer(0.2).timeout
	var wizard: Node = game.get("_view")
	_check(wizard != null and wizard.name == "CreationWizard" and wizard.mode == "story",
		"Starting a story slot opens story identity wizard.")
	if wizard == null:
		_finish(game, root_dir)
		return
	if capture != "":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(capture.path_join("story_identity.png"))
	wizard._on_next_pressed()
	wizard._on_next_pressed()
	# 调用后 _open_story_world 已把旧视图放入 StoryLoading 遮罩并禁用世界。
	var manager: Node = game.get_node_or_null("EmeraldWorld")
	_check(manager != null and manager.player == null, "Opening story returns before constructing the map.")
	_check(game.has_node("StoryLoading") and manager != null and not manager.can_process(),
		"Old view stays visible under StoryLoading while the map is prepared and world input is locked.")
	var loading_frames := 0
	var revealed := false
	for i in 240:
		await RenderingServer.frame_post_draw
		if game.has_node("StoryLoading"):
			loading_frames += 1
			if loading_frames == 1 and capture != "":
				root.get_texture().get_image().save_png(capture.path_join("story_loading.png"))
			continue
		if manager != null and manager.get("_town_scene") != null and manager.get("current_map_id") == &"starter_town":
			revealed = true
			break
	_check(loading_frames > 0, "Loading cover is shown before the map is revealed.")
	_check(revealed and manager != null and manager.can_process(), "Authored starter town is revealed after loading.")
	if manager != null and manager.get("_town_scene") != null:
		_check(not manager.is_transitioning() and manager.get_current_cell() == Vector2i(10, 16),
			"Story starts at town_arrival with input enabled.")
		if capture != "":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(capture.path_join("story_world.png"))
		_key(KEY_ESCAPE)
		for _i in 120:
			await process_frame
			if game.get_node_or_null("PlayerLobby") != null:
				break
		lobby = game.get_node_or_null("PlayerLobby")
		_check(lobby != null and not game.has_node("EmeraldWorld") and not game.has_node("StoryLoading"),
			"Escape from the story map saves and returns to a usable lobby.")
		if lobby != null:
			var session = game.get("_session")
			_check(String(session.mode_id) == "gym" and String(session.trainer_name) == "首帧测试"
				and session.team_ids.size() == 6, "Lobby session survives the story round trip.")
			_check(not lobby.is_loading() and not lobby.find_child("Lobby_story", true, false).disabled,
				"Lobby controls are re-enabled after the map round trip.")
	_finish(game, root_dir)


func _finish(game: Node, root_dir: String) -> void:
	game.queue_free()
	await process_frame
	_remove_tree(ProjectSettings.globalize_path(root_dir))
	for error in failures:
		push_error(error)
	print("Story first frame: %d failures" % failures.size())
	quit(0 if failures.is_empty() else 1)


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


func _key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		root.push_input(event)


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)

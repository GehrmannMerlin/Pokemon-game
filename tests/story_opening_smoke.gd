extends SceneTree
## 正常启动全链路：封面 -> 首次建档 -> 大厅 -> 无尽挑战首战 -> 剧情新档 -> 返回大厅 -> 封面再进入。

const STARTUP_PATH := "res://scenes/story/startup.tscn"
const StartupScript = preload("res://scenes/story/startup.gd")
const Service = preload("res://scripts/save/player_save_service.gd")
const InitialCatalog = preload("res://scripts/save/initial_catalog.gd")
const Catalog = preload("res://scripts/lobby/lobby_catalog.gd")

var failures := 0
var root_dir := "user://test_runs/story_opening/"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_remove_tree(ProjectSettings.globalize_path(root_dir))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(root_dir))
	_check(ResourceLoader.exists(STARTUP_PATH), "The story launch scene exists.")
	_check(ProjectSettings.get_setting("application/run/main_scene") == STARTUP_PATH, "The normal launch uses the story entry.")
	var game: Node = StartupScript.new()
	game.set_save_root(root_dir)
	root.add_child(game)
	await process_frame
	if game.has_node("EmeraldIntro"):
		game.get_node("EmeraldIntro").finished.emit()
	if not _check_title_screen(game):
		game.free()
		quit(1)
		return
	await process_frame
	# 封面只接受首次非重复输入。
	_send_motion(Vector2(120, 120))
	_send_wheel(MOUSE_BUTTON_WHEEL_DOWN)
	_send_key(KEY_ENTER, false, false)
	_send_key(KEY_ENTER, true, true)
	await process_frame
	_check(game.has_node("TitleScreen") and not game.has_node("CreationWizard") and not game.has_node("PlayerLobby"),
		"Motion, wheel, release and key echo do not leave the cover.")
	_send_action(KEY_ENTER)
	await process_frame
	# 空目录首次进入必须走创建向导，不能直接进入大厅。
	_check(game.has_node("CreationWizard") and not game.has_node("PlayerLobby"),
		"A fresh save directory enters the creation wizard instead of the lobby.")
	var wizard: Node = game.get_node("CreationWizard")
	wizard._on_next_pressed()
	await process_frame
	wizard._on_nick_changed("开场测试")
	wizard._on_next_pressed()
	await process_frame
	for runtime in [257, 254, 282, 376, 724, 6]:
		wizard._select_preview_runtime(runtime, false)
		wizard._do_add_selected()
		await process_frame
	wizard._open_confirm_modal()
	await process_frame
	_check(_focus_name() == "ModalBack", "Final confirmation defaults focus to return/adjust.")
	wizard._submit_claim()
	await process_frame
	_check(not wizard._report_save.is_empty() and _focus_name() == "report_0", "Claim reaches partner report after writing formal save.")
	# 报告页唯一主操作进入大厅。
	wizard._report_enter.pressed.emit()
	await process_frame
	await process_frame
	var lobby: Node = game.get_node_or_null("PlayerLobby")
	if not _check(lobby != null, "Partner report enters the player lobby."):
		game.free()
		quit(1)
		return
	_check_lobby_defaults(game, lobby)
	var session = game.get("_session")
	# 大厅「图鉴」进入现有完整图鉴页；可看详情，Esc 回大厅并恢复焦点。
	var dex_button: Button = lobby.find_child("Lobby_func_dex", true, false)
	_check(dex_button != null and lobby.has_signal("dex_requested"), "Lobby exposes the dex page-switch entry.")
	dex_button.pressed.emit()
	await process_frame
	await process_frame
	var dex_launcher: Node = game.get_node_or_null("HoennPlaytest")
	var dex_view: Node = game.get_node_or_null("HoennPlaytest/FighterSelection")
	_check(dex_launcher != null and not game.has_node("PlayerLobby") and bool(dex_launcher.get("dex_only"))
		and dex_view != null and bool(dex_view.get("dex_only")) and bool(dex_view.get("show_launcher_return")),
		"Lobby dex opens the existing full read-only dex page.")
	if dex_view == null:
		game.free()
		quit(1)
		return
	dex_view.call("_submit")
	await process_frame
	var details: Node = dex_launcher.get("current_view")
	_check(details != null and details.name == "CreatureDetails" and not details.get("_profile").is_empty(),
		"Dex page opens its existing creature details.")
	_send_action(KEY_ESCAPE)
	await process_frame
	dex_view = dex_launcher.get("current_view")
	_check(dex_view != null and dex_view.name == "FighterSelection" and bool(dex_view.get("dex_only")),
		"Escape from dex details returns to the dex list.")
	_send_action(KEY_ESCAPE)
	await process_frame
	await process_frame
	lobby = game.get_node_or_null("PlayerLobby")
	_check(lobby != null and not game.has_node("HoennPlaytest") and _focus_name() == "Lobby_func_dex",
		"Escape from the dex page returns to lobby with dex focus restored.")
	if lobby == null:
		game.free()
		quit(1)
		return
	session = game.get("_session")
	# 长按回声不能穿透到预览或战斗。
	var before_mode: String = String(session.mode_id)
	_send_key(KEY_ENTER, true, true)
	await process_frame
	_check(lobby.get("_modal_layer") == null and String(session.mode_id) == before_mode and not game.has_node("HoennPlaytest"),
		"Key echo cannot launch a mode or open a preview.")
	# 预览不启动玩法。
	_press_mode(lobby, "league")
	var main: Button = lobby.find_child("Lobby_main_action", true, false)
	main.pressed.emit()
	_check(lobby.get("_modal_layer") != null and not game.has_node("HoennPlaytest") and not game.has_node("EmeraldWorld"),
		"League preview opens without launching battle or story.")
	_send_action(KEY_ESCAPE)
	await process_frame
	_check(lobby.get("_modal_layer") == null and _focus_name() == "Lobby_main_action",
		"Escape closes modal and restores focus.")
	# 无尽挑战：正式入口直接从正式档快照开第一场，双击只生成一个实例。
	_press_mode(lobby, "endless")
	main = lobby.find_child("Lobby_main_action", true, false)
	_check(String(main.payload.get("text", "")) == Catalog.mode("endless").action, "Endless mode main action is 开始挑战.")
	lobby.call("_on_main_action")
	lobby.call("_on_main_action")
	await process_frame
	await process_frame
	var playtest: Node = game.get_node_or_null("HoennPlaytest")
	var battle: Node = playtest.get("current_view") if playtest != null else null
	_check(playtest != null and battle != null and battle.scene_file_path.ends_with("battle.tscn")
		and bool(playtest.get("endless_mode")), "Endless opens a battle directly from the owned formal roster.")
	if battle == null:
		game.free()
		quit(1)
		return
	_check(game.find_children("HoennPlaytest", "", true, false).size() == 1, "Rapid double activation creates one launcher.")
	_check(battle.player_party.size() == 6 and battle.enemy_party.size() == 6
		and bool(battle.endless_mode), "Endless first battle uses six owned members and a random six-member NPC team.")
	battle.exit_requested.emit()
	await process_frame
	await process_frame
	lobby = game.get_node_or_null("PlayerLobby")
	_check(lobby != null and not game.has_node("HoennPlaytest"), "Leaving an endless battle returns to lobby.")
	if lobby == null:
		game.free()
		quit(1)
		return
	session = game.get("_session")
	_check(String(session.mode_id) == "endless" and _focus_name() == "Lobby_main_action",
		"Endless mode state and return focus survive the round trip.")
	_check(session.trainer_name == "开场测试" and session.team_ids.size() == 6, "Lobby session survives endless battle round trip.")
	# 剧情模式：先显示三个槽，Esc 返回大厅；从空槽新建进入真实地图。
	var story_button: Button = lobby.find_child("Lobby_story", true, false)
	story_button.pressed.emit()
	await process_frame
	var slots_view = game._view
	_check(slots_view != null and slots_view.name == "StorySlots" and slots_view._slots.size() == 3,
		"Story entry opens three-slot selection rather than jumping into the map.")
	await create_timer(0.25).timeout
	_send_action(KEY_ESCAPE)
	await process_frame
	_check(game._view != null and game._view.name == "PlayerLobby", "Escape from story slots returns to lobby.")
	lobby = game._view
	lobby.find_child("Lobby_story", true, false).pressed.emit()
	await process_frame
	await create_timer(0.25).timeout
	slots_view = game._view
	var start_button: Button = slots_view.find_child("StorySlot_0_Start", true, false)
	_check(start_button != null, "Empty slot offers 开始冒险.")
	start_button.pressed.emit()
	await process_frame
	var story_wizard = game._view
	_check(story_wizard != null and story_wizard.mode == "story", "Starting an empty slot opens story identity wizard.")
	story_wizard._on_next_pressed()
	await process_frame
	story_wizard._on_next_pressed()
	await _wait_world(game, &"starter_town")
	var world = game._view
	_check(world != null and world.name == "EmeraldWorld" and world.has_story_slot(),
		"Story identity confirmation opens the real map with slot context.")
	if world == null or world.name != "EmeraldWorld":
		game.free()
		quit(1)
		return
	world.set_physics_process(false)
	world.player.set_physics_process(false)
	_check(world.player.cell == Vector2i(10, 16) and world.player.hero_id == &"male",
		"New story starts at town_arrival with the protagonist map actor.")
	_check(String(world.trainer_name) == "佑树", "Story identity defaults to the chosen protagonist name.")
	_send_action(KEY_ESCAPE)
	for _i in 60:
		await process_frame
		if game._view != null and game._view.name == "PlayerLobby":
			break
	lobby = game._view
	_check(lobby != null and lobby.name == "PlayerLobby", "Escape from story map saves safely and returns to lobby.")
	if lobby == null or lobby.name != "PlayerLobby":
		game.free()
		quit(1)
		return
	session = game.get("_session")
	_check(String(session.mode_id) == "endless" and session.trainer_name == "开场测试" and session.team_ids.size() == 6,
		"Story round trip keeps battle trainer, mode and team.")
	var slot1: Dictionary = game._service.inspect_story_slot("slot_01")
	_check(String(slot1.state) == "valid" and String(slot1.save.trainer.nickname) == "佑树"
		and (slot1.save.party.order as Array).is_empty(), "Story slot is independent and has no battle partners copied.")
	# 大厅 Esc -> 封面；再次进入直接回到大厅（不再建档）。
	_send_action(KEY_ESCAPE)
	await process_frame
	_check(game.has_node("TitleScreen") and not game.has_node("PlayerLobby"), "Escape from lobby returns to cover.")
	_send_action(KEY_SPACE)
	await process_frame
	_check(game.has_node("PlayerLobby") and not game.has_node("CreationWizard"), "Returning player skips onboarding on next continue.")
	session = game.get("_session")
	_check(String(session.mode_id) == "endless" and session.trainer_name == "开场测试", "In-memory session survives return to cover.")
	game.free()
	await process_frame
	_remove_tree(ProjectSettings.globalize_path(root_dir))
	if failures == 0:
		print("Story opening smoke passed: cover, onboarding gate, lobby, endless battle, story slots and round trips.")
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


func _check_title_screen(game: Node) -> bool:
	var title := game.get_node_or_null("TitleScreen")
	_check(title != null, "The story launch opens its cover screen.")
	if title == null:
		return false
	var music := title.get_node_or_null("TitleMusic") as AudioStreamPlayer
	_check(music != null, "The cover owns a background music player.")
	if music == null:
		return false
	var track := music.stream as AudioStreamMP3
	_check(track != null and track.loop and track.get_length() > 0.0 and music.playing, "Cover music starts and loops.")
	_check(title.find_children("*", "Button", true, false).is_empty(), "The cover exposes no old menu buttons.")
	_check(title.has_signal("continue_requested"), "The cover only forwards a continue request.")
	return true


func _check_lobby_defaults(game: Node, lobby: Node) -> void:
	var session = game.get("_session")
	_check(session != null, "The launcher owns a lobby session.")
	if session == null:
		return
	_check(String(session.mode_id) == "gym" and String(session.outfit_id) == "emerald",
		"Lobby defaults to gym challenge and the emerald outfit.")
	for node_name in ["Lobby_profile", "Lobby_story", "Lobby_gear", "Lobby_main_action", "Lobby_adjust",
			"Lobby_mode_toggle", "Lobby_mode_gym", "Lobby_mode_league",
			"Lobby_mode_training", "Lobby_mode_endless"]:
		_check(lobby.find_child(node_name, true, false) != null, "%s exists." % node_name)
	_check(lobby.find_child("Lobby_mode_free", true, false) == null, "Lobby no longer exposes free battle.")
	for i in 6:
		_check(lobby.find_child("Lobby_slot_%d" % i, true, false) != null, "Lobby slot %d exists." % i)
	_check(String(lobby.find_child("Lobby_profile", true, false).payload.get("name", "")) == "开场测试",
		"Lobby shows the just-created trainer.")
	_check(_focus_name() == "Lobby_main_action", "Default focus starts on the compact start action.")


func _wait_world(game: Node, map_id: StringName) -> void:
	for _i in 360:
		await process_frame
		var view: Node = game._view
		if view != null and view.name == "EmeraldWorld" and view.get("current_map_id") == map_id \
				and not view.call("is_transitioning"):
			await process_frame
			return


func _press_mode(lobby: Node, mode_id: String) -> void:
	if not bool(lobby.get("_mode_menu_open")):
		var toggle: Button = lobby.find_child("Lobby_mode_toggle", true, false)
		if toggle != null:
			toggle.pressed.emit()
	var row: Button = lobby.find_child("Lobby_mode_%s" % mode_id, true, false)
	if row != null:
		row.grab_focus()
		row.pressed.emit()


func _focus_name() -> String:
	var owner := root.gui_get_focus_owner()
	return String(owner.name) if owner != null else ""


func _send_key(code: Key, pressed: bool, echo: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	event.echo = echo
	root.push_input(event)


func _send_action(code: Key) -> void:
	_send_key(code, true, false)
	_send_key(code, false, false)


func _send_motion(pos: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = pos
	root.push_input(event)


func _send_wheel(button: MouseButton) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	event.position = Vector2(200, 200)
	root.push_input(event)


func _check(condition: bool, message: String) -> bool:
	if not condition:
		failures += 1
		push_error(message)
	return condition

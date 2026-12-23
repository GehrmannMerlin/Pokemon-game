extends SceneTree
## 玩家大厅回归：正式档投影、四种玩法（含无尽挑战直达）、焦点、弹层、资料入口、首发与编队保存、加载态。

const LOBBY_SCENE = preload("res://scenes/lobby/player_lobby.tscn")
const Session = preload("res://scripts/lobby/lobby_session.gd")
const Catalog = preload("res://scripts/lobby/lobby_catalog.gd")
const Look = preload("res://scripts/lobby/lobby_skin.gd")
const Service = preload("res://scripts/save/player_save_service.gd")
const InitialCatalog = preload("res://scripts/save/initial_catalog.gd")

var failures := 0
var root_dir := "user://test_runs/player_lobby/"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_remove_tree(ProjectSettings.globalize_path(root_dir))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(root_dir))
	var service := Service.new(root_dir)
	var request := {"character_id": "ethan", "outfit_id": "default", "nickname": "阿金", "members": []}
	for runtime in [257, 254, 282, 376, 724, 6]:
		var options := InitialCatalog.ability_options(InitialCatalog.species_for(runtime))
		request.members.append({"species_id": runtime, "form_key": "0", "ability_id": int(options[0].id),
			"ability_slot": String(options[0].slot)})
	var claimed: Dictionary = service.confirm_claim(request, [2])
	_check(bool(claimed.ok), "Seeded formal save for lobby test.")
	if not bool(claimed.ok):
		quit(1)
		return
	var save: Dictionary = claimed.save
	var order: Array = save.party.order
	var session := Session.new()
	session.apply_save(save)
	Look.clear_texture_cache()
	var lobby: Control = LOBBY_SCENE.instantiate()
	lobby.setup(session, service)
	lobby.name = "TestLobby"
	root.add_child(lobby)
	await process_frame
	await process_frame
	await _check_defaults(session, lobby, save)
	await _check_lead_animation(session, lobby, order)
	await _check_modes_and_focus(session, lobby)
	await _check_functions_and_profile(lobby)
	await _check_lead_and_team(session, lobby, service, order)
	await _check_move_editor(session, lobby, service)
	await _check_loading(lobby)
	lobby.queue_free()
	await create_timer(0.6).timeout
	_remove_tree(ProjectSettings.globalize_path(root_dir))
	if failures == 0:
		print("Player lobby smoke passed: formal save projection, four modes, endless launch, focus, modals, profile entry, lead/party persistence, loading.")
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


func _check_defaults(session: Session, lobby: Control, save: Dictionary) -> void:
	_check(lobby.get("_controls").size() == 23 and lobby.get("_focusable_base").size() == 21,
		"Lobby builds four modes and every other interactive control, excluding the two asset chips from focus.")
	var main: Button = lobby.find_child("Lobby_main_action", true, false)
	_check(main != null and String(main.payload.get("text", "")) == "挑战道馆", "Default main action reads 挑战道馆.")
	for mode_id in Catalog.MODE_ORDER:
		var row: Button = lobby.find_child("Lobby_mode_%s" % mode_id, true, false)
		_check(row != null and row.selected == (mode_id == "gym") and not row.visible,
			"Only gym mode starts selected; the mode picker starts folded.")
	var toggle: Button = lobby.find_child("Lobby_mode_toggle", true, false)
	_check(toggle != null and toggle.visible and not bool(toggle.payload.get("expanded", true)),
		"The compact battle card exposes a folded 切换模式 control.")
	_check(_focus_name() == "Lobby_main_action", "Default keyboard focus starts on the compact start action.")
	var profile: Button = lobby.find_child("Lobby_profile", true, false)
	_check(profile != null and profile.payload.get("outfit_texture") != null, "Profile shows the trainer avatar texture.")
	_check(String(profile.payload.get("name", "")) == "阿金" and String(profile.payload.get("level", "")) == "Lv.1",
		"Profile shows saved nickname and trainer level, not demo Lv.18.")
	_check(String(lobby.find_child("Lobby_coin", true, false).payload.get("text", "")) == "0"
		and String(lobby.find_child("Lobby_ticket", true, false).payload.get("text", "")) == "0",
		"Coins and tickets project from the save (zero), not demo 12,860 / 12.")
	_check(Catalog.mode("gym").summary == "未开始" and Catalog.mode("league").summary == "未开始"
		and Catalog.mode("endless").summary == "车轮战" and Catalog.mode("training").summary == "自由练习",
		"Only unfinished modes show 未开始; endless labels its wheel-battle rules.")
	_check(not Catalog.MODES.has("free") and lobby.find_child("Lobby_mode_free", true, false) == null,
		"Free battle is removed from the lobby mode list.")
	var trainer: ColorRect = lobby.find_child("TrainerSticker", true, false)
	var lead_sticker: ColorRect = lobby.find_child("LeadSticker", true, false)
	_check(trainer.visible and lead_sticker.visible and lead_sticker.material != null,
		"Trainer and lead render on the league path.")
	_check(String(lobby.get("_lead_fallback_mode")) == "", "Saved lead sprite loads without fallback.")
	_check(String(lobby.get("_lead_member_id")) == String(save.party.lead_uid), "Lead sticker follows saved lead UID.")
	var slot0: Button = lobby.find_child("Lobby_slot_0", true, false)
	_check(slot0.selected and slot0.payload.get("portrait") != null, "Slot 0 shows the selected lead portrait.")
	_check(session.team_ids == save.party.order and session.lead_id == save.party.lead_uid and session.trainer_name == "阿金"
		and session.character_id == "ethan" and session.coins == 0 and session.tickets == 0,
		"Session is projected from the formal save rather than demo data.")
	var missing: Dictionary = lobby.call("_lead_frame_data", {"id": "missing", "sprite": "res://missing/lobby_sprite.png"})
	_check(missing.get("texture") == null, "Missing sprite reports null frame and outputs the missing path.")


func _check_lead_animation(session: Session, lobby: Control, order: Array) -> void:
	var sticker: ColorRect = lobby.find_child("LeadSticker", true, false)
	var material := sticker.material as ShaderMaterial
	var original := session.lead_id
	session.lead_id = order[5]
	lobby.call("_apply_lead_visual")
	var atlas := material.get_shader_parameter("tex") as Texture2D
	_check(sticker.visible and atlas != null and atlas.resource_path.ends_with("/ani/6.png"),
		"Charizard uses the Showdown animation atlas, not a portrait.")
	var bounds := sticker.get_rect()
	var trainer: ColorRect = lobby.find_child("TrainerSticker", true, false)
	var trainer_visible: Rect2 = lobby.get("_trainer_bounds")
	var trainer_height := trainer_visible.size.y * trainer.size.y / 80.0
	var pose_height: float = lobby.get("_pose_heights")[atlas.resource_path]
	var cell_size: Vector2 = material.get_shader_parameter("tex_size")
	_check(absf(pose_height * bounds.size.y / cell_size.y / trainer_height - 1.7 / 1.6) < 0.02,
		"Charizard's resting pose follows the 1.7 m to 1.6 m height ratio.")
	var start: Vector2 = material.get_shader_parameter("cell_origin")
	lobby.call("_process", 0.11)
	_check(material.get_shader_parameter("cell_origin") != start and sticker.get_rect() == bounds,
		"Animation advances inside a fixed sticker rectangle.")
	var capture := "--capture-lobby-lead" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	if capture:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://test_runs/lead_preview.png")
	var saved_member: Dictionary = session.members[order[5]]
	for id in [25, 130, 321]:
		session.members[order[5]] = Session.MemberAssets.member_view(order[5], {"species_id": id})
		lobby.call("_apply_lead_visual")
		atlas = material.get_shader_parameter("tex") as Texture2D
		pose_height = lobby.get("_pose_heights")[atlas.resource_path]
		cell_size = material.get_shader_parameter("tex_size")
		trainer_height = trainer_visible.size.y * trainer.size.y / 80.0
		var expected := 0.31 if id == 25 else 1.7 / 1.6
		_check(absf(pose_height * sticker.size.y / cell_size.y / trainer_height - expected) < 0.02,
			"Lead %d respects the lobby size limits." % id)
		if capture:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://test_runs/lead_%d.png" % id)
	if "--all-lobby-leads" in OS.get_cmdline_user_args():
		var checked := 0
		for id in InitialCatalog.runtime_ids():
			session.members[order[5]] = Session.MemberAssets.member_view(order[5], {"species_id": id})
			lobby.call("_apply_lead_visual")
			var anim: Dictionary = lobby.get("_lead_anim")
			_check(not anim.is_empty() and anim.unique > 1, "Idle atlas for %d" % id)
			if anim.is_empty():
				continue
			var first: Vector2 = material.get_shader_parameter("cell_origin")
			var fixed_rect := sticker.get_rect()
			var changed := false
			for step in 100:
				lobby.call("_process", 0.05)
				if first != material.get_shader_parameter("cell_origin"):
					changed = true
					break
			_check(changed and fixed_rect == sticker.get_rect(), "Stable animated lead %d" % id)
			checked += 1
		print("Animated lobby leads checked: ", checked)
	session.members[order[5]] = saved_member
	session.lead_id = original
	lobby.call("_apply_lead_visual")
	_check(lobby.get("_lead_index") == 0 and lobby.get("_lead_elapsed_ms") == 0.0,
		"Switching leads resets the animation clock.")


func _check_modes_and_focus(session: Session, lobby: Control) -> void:
	var main: Button = lobby.find_child("Lobby_main_action", true, false)
	var toggle: Button = lobby.find_child("Lobby_mode_toggle", true, false)
	_check(not bool(lobby.get("_mode_menu_open")) and lobby.get("_modal_layer") == null,
		"Mode picker starts collapsed.")
	toggle.pressed.emit()
	await process_frame
	_check(bool(lobby.get("_mode_menu_open")) and _focus_name() == "Lobby_mode_gym",
		"切换模式 expands the picker and focuses the current mode.")
	for mode_id in Catalog.MODE_ORDER:
		_check(bool(lobby.find_child("Lobby_mode_%s" % mode_id, true, false).visible),
			"Expanded picker reveals %s." % mode_id)
	_send_action(KEY_DOWN)
	await process_frame
	_check(_focus_name() == "Lobby_mode_league" and String(session.mode_id) == "gym",
		"Down moves through the expanded picker without committing a mode.")
	var league_row: Button = lobby.find_child("Lobby_mode_league", true, false)
	league_row.pressed.emit()
	await process_frame
	_check(String(session.mode_id) == "league" and String(main.payload.get("text", "")) == Catalog.mode("league").action,
		"Choosing a mode updates the compact action without launching.")
	_check(not bool(lobby.get("_mode_menu_open")) and _focus_name() == "Lobby_main_action",
		"Choosing a mode folds the picker and returns focus to the start action.")
	main.pressed.emit()
	_check(lobby.get("_modal_layer") != null, "League preview opens a modal.")
	_send_escape()
	await process_frame
	_check(lobby.get("_modal_layer") == null and _focus_name() == "Lobby_main_action",
		"Escape closes the preview and restores the compact start action.")
	_press_mode(lobby, "endless")
	_check(String(session.mode_id) == "endless" and String(main.payload.get("text", "")) == Catalog.mode("endless").action,
		"Switch mode expands and commits the current mode without launching.")
	toggle.pressed.emit()
	await process_frame
	_check(bool(lobby.get("_mode_menu_open")) and _focus_name() == "Lobby_mode_endless",
		"Toggle reopens the picker on the current mode.")
	_send_escape()
	await process_frame
	_check(not bool(lobby.get("_mode_menu_open")) and String(session.mode_id) == "endless"
		and _focus_name() == "Lobby_mode_toggle",
		"Escape folds the picker without changing the selected mode.")
	toggle.pressed.emit()
	await process_frame
	var story_button: Button = lobby.find_child("Lobby_story", true, false)
	_send_click(story_button.get_global_rect().get_center())
	await process_frame
	_check(not bool(lobby.get("_mode_menu_open")) and lobby.get("_modal_layer") == null
		and not bool(lobby.get("_launching")) and String(session.mode_id) == "endless"
		and _focus_name() == "Lobby_mode_toggle",
		"Clicking outside folds the picker without activating controls behind it.")
	toggle.pressed.emit()
	await process_frame
	main.grab_focus()
	await process_frame
	_check(not bool(lobby.get("_mode_menu_open")) and _focus_name() == "Lobby_main_action"
		and String(session.mode_id) == "endless",
		"Moving focus out of the picker folds it without changing the mode.")
	toggle.pressed.emit()
	await process_frame
	_check(_focus_name() == "Lobby_mode_endless", "Reopened picker focuses the current mode.")
	_send_action(KEY_UP)
	await process_frame
	_send_action(KEY_UP)
	await process_frame
	_check(_focus_name() == "Lobby_mode_gym" and String(session.mode_id) == "endless",
		"Up moves through the expanded picker without committing a mode.")
	_send_action(KEY_UP)
	await process_frame
	_check(_focus_name() == "Lobby_mode_training", "Up wraps from the first mode row to the last.")
	_send_escape()
	await process_frame
	_check(not bool(lobby.get("_mode_menu_open")) and String(session.mode_id) == "endless",
		"Folded picker keeps the previous mode after browsing.")
	for preview_id in ["gym", "league", "training"]:
		_press_mode(lobby, preview_id)
		main.pressed.emit()
		_check(lobby.get("_modal_layer") != null, "%s preview opens." % preview_id)
		_send_escape()
		await process_frame
		_check(lobby.get("_modal_layer") == null, "%s preview closes." % preview_id)
		_check(_focus_name() == "Lobby_main_action", "Closing %s preview restores the start action." % preview_id)
	_press_mode(lobby, "endless")
	_check(String(session.mode_id) == "endless" and _focus_name() == "Lobby_main_action",
		"Endless remains selectable after previewing the unfinished modes.")
	var mode_requests: Array[String] = []
	lobby.mode_requested.connect(func(mode_id: String) -> void: mode_requests.append(mode_id))
	main.pressed.emit()
	_check(mode_requests == ["endless"] and lobby.get("_modal_layer") == null,
		"Endless 开始挑战 launches its mode intent directly instead of opening a preview.")
	lobby.set("_launching", false)


func _check_functions_and_profile(lobby: Control) -> void:
	var dex_hits := [0]
	lobby.dex_requested.connect(func(): dex_hits[0] += 1)
	for func_id in Catalog.FUNCTION_ORDER:
		var button: Button = lobby.find_child("Lobby_func_%s" % func_id, true, false)
		_check(button != null, "Function entry %s exists." % func_id)
		button.pressed.emit()
		if func_id == "dex":
			_check(dex_hits[0] == 1 and lobby.get("_modal_layer") == null,
				"Dex submits a page-switch intent instead of opening the old placeholder.")
			button.pressed.emit()
			_check(dex_hits[0] == 1, "Repeated dex activation emits only one page-switch intent.")
			_check(String(lobby.get("_session").return_focus) == "func_dex" and bool(lobby.get("_launching")),
				"Dex records its return focus and locks further lobby launches.")
			lobby.set("_launching", false)
			lobby.get("_session").return_focus = "mode_" + String(lobby.get("_session").mode_id)
			continue
		_check(lobby.get("_modal_layer") != null, "Function %s opens an info panel." % func_id)
		_send_escape()
		await process_frame
		_check(lobby.get("_modal_layer") == null, "Function %s modal closes." % func_id)
	var gear: Button = lobby.find_child("Lobby_gear", true, false)
	gear.pressed.emit()
	_check(lobby.get("_modal_layer") != null, "Settings opens info panel.")
	_send_escape()
	await process_frame
	var profile_hits := [0]
	lobby.profile_edit_requested.connect(func(): profile_hits[0] += 1)
	var profile: Button = lobby.find_child("Lobby_profile", true, false)
	profile.pressed.emit()
	_check(profile_hits[0] == 1 and String(lobby.get("_session").return_focus) == "profile",
		"Avatar submits a profile-edit intent and records return focus.")


func _check_lead_and_team(session: Session, lobby: Control, service: Service, order: Array) -> void:
	var slot_3: Button = lobby.find_child("Lobby_slot_3", true, false)
	slot_3.pressed.emit()
	await process_frame
	var loaded: Dictionary = service.load_battle()
	_check(bool(loaded.ok) and loaded.save.party.lead_uid == String(order[3])
		and loaded.save.party.order == order and int(loaded.save.revision) == 2,
		"Clicking a slot persists lead change immediately without changing six-member order.")
	_check(session.lead_id == String(order[3]) and bool(lobby.find_child("Lobby_slot_3", true, false).selected)
		and not bool(lobby.find_child("Lobby_slot_0", true, false).selected),
		"Lead frame and session follow saved lead UID.")
	lobby.find_child("Lobby_adjust", true, false).pressed.emit()
	var page = lobby.get("_party_page")
	_check(page != null and lobby.get("_modal_layer") == null, "Party opens a dedicated page.")
	_check(page.rows.size() == 6, "Six party capsules.")
	page.rows[1].pressed.emit()
	_check(page.selected == 1 and page.order == order and page.members[1].max_hp > 0,
		"Selection previews a member without mutating the order.")
	var current = session.save_data.collection[order[1]]
	var base = InitialCatalog.species_for(current.species_id).base_stats
	var max_hp := InitialCatalog.Training.calculate(base, current.level, current.ivs, current.evs, StringName(current.nature))[0]
	_check(page.members[1].max_hp == max_hp and page.members[1].hp == max_hp, "Saved individual determines HP.")
	var first_region: Rect2 = page.atlas.region
	for step in 100:
		page._process(0.05)
		if page.atlas.region != first_region:
			break
	_check(page.atlas.region != first_region, "Selected party member animates.")
	page.actions[1].pressed.emit()
	lobby.call("_handle_cancel")
	_check(page.swap_from == -1, "Cancel an exchange before leaving.")
	lobby.call("_handle_cancel")
	await process_frame
	_check(session.lead_id == String(order[3]) and int(service.load_battle().save.revision) == 2,
		"Browsing does not write to the save.")
	lobby.call("_open_party_page")
	page = lobby.get("_party_page")
	page.rows[1].pressed.emit()
	page.actions[2].pressed.emit()
	await process_frame
	var saved: Dictionary = service.load_battle().save
	var expected := [String(order[1]), String(order[0]), String(order[2]), String(order[3]), String(order[4]), String(order[5])]
	_check(saved.party.order == expected and saved.party.lead_uid == String(order[1]),
		"Confirming adjust persists new order and lead in formal save.")
	_check(session.team_ids == expected and session.lead_id == String(order[1]), "Lobby refreshes from saved party after adjust.")
	service.store.simulate_io_error = true
	lobby.find_child("Lobby_slot_5", true, false).pressed.emit()
	await process_frame
	service.store.simulate_io_error = false
	_check(session.lead_id == String(order[1]) and String(lobby.get("_notice")).contains("保存失败"),
		"Failed lead save keeps old display and reports retryable failure.")


	lobby.call("_open_party_page")
	page = lobby.get("_party_page")
	page.rows[2].pressed.emit()
	page.actions[1].pressed.emit()
	service.store.simulate_io_error = true
	page.rows[4].pressed.emit()
	service.store.simulate_io_error = false
	_check(lobby.get("_party_page") == page and session.team_ids == expected, "Failed swap keeps the party page open.")
	page.rows[4].pressed.emit()
	await process_frame
	var after_swap: Dictionary = service.load_battle().save.party
	_check(after_swap.order[2] == expected[4] and after_swap.order[4] == expected[2]
		and after_swap.lead_uid == expected[0], "Swapping two slots preserves the active lead.")


func _check_move_editor(session: Session, lobby: Control, service: Service) -> void:
	# 大厅“调整编队”选中成员后，通过同名入口调整招式并立即持久化。
	var uid := String(session.lead_id)
	var runtime := int(session.member(uid).runtime_id)
	var free: Array = InitialCatalog.free_moves(runtime)
	_check(free.size() >= 5, "Lobby lead has more than four free moves for editing.")
	lobby._open_party_page()
	await process_frame
	var adjust_button: Button = lobby.find_child("AdjustMoves", true, false)
	_check(adjust_button != null, "Party page exposes the 调整招式 entry.")
	if adjust_button == null:
		lobby.call("_close_party_page", true)
		return
	adjust_button.pressed.emit()
	await process_frame
	var editor: Control = lobby.get("_move_editor")
	_check(editor != null, "Party page opens the shared move editor for the selected member.")
	if editor == null:
		lobby.call("_close_party_page", true)
		return
	var original: Array = service.load_battle().save.collection[uid].moves.equipped.duplicate()
	# 选出未装备的免费招式；满四招时先选目标槽再替换。
	var pick := ""
	for move_id: String in free:
		if not original.has(move_id):
			pick = move_id
			break
	_check(not pick.is_empty(), "Found an unequipped free move.")
	var expected: Array = original.duplicate()
	if expected.size() >= 4:
		editor.call("_on_slot_pressed", 3)
		expected[3] = pick
	else:
		expected.append(pick)
	editor.call("_on_move_pressed", pick)
	editor.call("_load_selected")
	editor.call("_save")
	await process_frame
	_check(lobby.get("_move_editor") == null, "Saving closes lobby move editor.")
	var saved: Dictionary = service.load_battle().save
	_check(saved.collection[uid].moves.equipped == expected
		and session.save_data.collection[uid].moves.equipped == expected,
		"Lobby move edit persists and refreshes the session projection.")
	var pick2 := ""
	for move_id: String in free:
		if not expected.has(move_id):
			pick2 = move_id
			break
	_check(not pick2.is_empty(), "Found another unequipped free move for cancel and failure checks.")
	# 取消不改变存档。
	adjust_button = lobby.find_child("AdjustMoves", true, false)
	adjust_button.pressed.emit()
	await process_frame
	editor = lobby.get("_move_editor")
	var before_cancel: Array = service.load_battle().save.collection[uid].moves.equipped.duplicate()
	editor.call("_on_slot_pressed", 0)
	editor.call("_on_move_pressed", pick2)
	editor.call("_load_selected")
	editor.call("_attempt_close")
	editor.call("_confirm_discard")
	await process_frame
	_check(lobby.get("_move_editor") == null and service.load_battle().save.collection[uid].moves.equipped == before_cancel,
		"Cancelling lobby move editor leaves the save unchanged.")
	# 写入失败保留弹层与原配招。
	adjust_button = lobby.find_child("AdjustMoves", true, false)
	adjust_button.pressed.emit()
	await process_frame
	editor = lobby.get("_move_editor")
	editor.call("_on_slot_pressed", 0)
	editor.call("_on_move_pressed", pick2)
	editor.call("_load_selected")
	service.store.simulate_io_error = true
	editor.call("_save")
	await process_frame
	service.store.simulate_io_error = false
	_check(lobby.get("_move_editor") == editor and service.load_battle().save.collection[uid].moves.equipped == before_cancel,
		"Failed lobby move save keeps editor open and keeps previous loadout.")
	editor.call("_finish", false)
	await process_frame
	lobby.call("_close_party_page", true)
	await process_frame


func _check_loading(lobby: Control) -> void:
	lobby.show_loading()
	_check(lobby.is_loading() and lobby.get("_loading_overlay") != null, "Loading state blocks input and shows overlay.")
	var main: Button = lobby.find_child("Lobby_main_action", true, false)
	_check(main.disabled and String(main.payload.get("text", "")).contains("正在加载"), "Loading disables launch and updates label.")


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


func _send_click(position: Vector2) -> void:
	for pressed in [true, false]:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.position = position
		mouse.global_position = position
		mouse.pressed = pressed
		root.push_input(mouse)


func _send_escape() -> void:
	_send_key(KEY_ESCAPE, true, false)
	_send_key(KEY_ESCAPE, false, false)


func _check(condition: bool, message: String) -> bool:
	if not condition:
		failures += 1
		push_error(message)
	return condition

extends SceneTree
## 有渲染窗口的自由配招实机验收：白底蓝金编辑页、TM 锁定查看、第四槽替换、
## 领取后大厅按 UID 编辑、正式对战 U/I/O/P 名称与 PP 扣减。
## 运行：godot --path . --resolution 896x640 --script res://tests/move_editor_visual_capture.gd -- <输出目录>

const StartupScript = preload("res://scenes/story/startup.gd")
const Service = preload("res://scripts/save/player_save_service.gd")
const Catalog = preload("res://scripts/save/initial_catalog.gd")
const Learnsets = preload("res://scripts/save/battle_learnsets.gd")
const Roster = preload("res://scripts/playtest/roster.gd")
const MainScene = preload("res://scenes/playtest/main.tscn")

var out_dir := "res://docs/正式存档验收/screenshots_moves"
var failures := 0
var root_main := "user://test_runs/visual_moves/"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("Move editor visual capture requires a display window.")
		quit()
		return
	for arg in OS.get_cmdline_user_args():
		if not arg.begins_with("--"):
			out_dir = arg
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	_remove_tree(ProjectSettings.globalize_path(root_main))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(root_main))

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
	_check(wizard != null and wizard.name == "CreationWizard", "Cover opens creation wizard.")
	if wizard == null:
		_finish(game)
		return
	wizard._on_next_pressed()
	await process_frame
	wizard._nick_edit.text = "小遥"
	wizard._on_nick_changed("小遥")
	wizard._on_next_pressed()
	await process_frame
	# 水箭龟（常用最终形态）、火恐龙（Lv.54 回归）、沙奈朵（分支形态）、巨金怪、狙射树枭、蜥蜴王。
	for runtime in [9, 5, 282, 376, 724, 254]:
		wizard._select_preview_runtime(runtime, false)
		var options := Catalog.ability_options(Catalog.species_for(runtime))
		if not options.is_empty():
			wizard._on_ability_pressed(int(options[0].id), String(options[0].slot))
		wizard._do_add_selected()
		await process_frame
	_check(wizard._members.size() == 6, "Six members including water turtle, charmeleon and gardevoir added.")
	_check(Catalog.is_eligible(282) and Catalog.terminal_branches(282).size() >= 1,
		"Branch-form gardevoir is selectable.")
	wizard._select_preview_runtime(9, false)
	await process_frame
	await _shot("01_wizard_team")
	# 水箭龟：免费池、精简筛选与替换流程。
	wizard._on_moves_edit_pressed()
	await process_frame
	var editor: Node = wizard._move_editor
	_check(editor != null, "Wizard 调整招式 opens shared editor for water turtle.")
	if editor == null:
		_finish(game)
		return
	var free9: Array = Catalog.free_moves(9)
	_check(editor._move_buttons.size() == free9.size() and free9.size() == 15,
		"Editor defaults to the complete 15-move free pool for water turtle.")
	await _shot("02_editor_free_pool")
	var tm9: Array = Learnsets.pool_for(9).tm_locked
	_check(not tm9.is_empty() and not editor._move_buttons.has(String(tm9[0]))
		and editor.find_child("ToggleTM", true, false) == null,
		"TM-only moves and the removed TM filter stay out of the editor.")
	await _shot("03_editor_free_only")
	# 简洁配招页：点选第 4 槽后直接装入未装备免费招式完成替换。
	editor._on_slot_pressed(3)
	editor._on_move_pressed("water_pulse")
	editor._load_selected()
	_check(editor._equipped.size() == 4 and editor._equipped[3] == "water_pulse",
		"Free move replaces the selected fourth slot.")
	var custom9: Array = editor._equipped.duplicate()
	await _shot("04_editor_replaced")
	editor._save()
	await process_frame
	_check(wizard._move_editor == null and wizard._members[0].equipped == custom9,
		"Saving updates the wizard member loadout.")
	_check(Service.new(root_main).load_draft().draft.members[0].equipped == custom9,
		"Draft persists ordered equipped moves immediately.")
	# 火恐龙：查看 Lv.54 招式详情，并把第四槽替换为喷射火焰。
	wizard._select_preview_runtime(5, false)
	await process_frame
	wizard._on_moves_edit_pressed()
	await process_frame
	editor = wizard._move_editor
	_check(editor != null, "Charmeleon opens move editor.")
	if editor == null:
		_finish(game)
		return
	var routes54: Array = Learnsets.routes_for(5, "flare_blitz")
	var has54 := false
	for route: Dictionary in routes54:
		if String(route.method) == "level" and int(route.level) == 54:
			has54 = true
	_check(has54 and Catalog.free_moves(5).has("flare_blitz"), "Charmeleon keeps its verified Lv.54 flare_blitz.")
	editor._on_move_pressed("flare_blitz")
	await process_frame
	await _shot("05_editor_charmeleon_flare_blitz")
	editor._on_slot_pressed(3)
	editor._on_move_pressed("flamethrower")
	editor._load_selected()
	var custom5: Array = editor._equipped.duplicate()
	_check(custom5.size() == 4 and custom5[3] == "flamethrower",
		"Charmeleon fourth slot is replaced with flamethrower.")
	editor._save()
	await process_frame
	_check(wizard._members[1].equipped == custom5, "Charmeleon saved its replaced loadout.")
	# 最终确认弹窗展示每只配招顺序与数量。
	wizard._select_preview_runtime(9, false)
	wizard._open_confirm_modal()
	await process_frame
	await _shot("06_confirm_cards")
	wizard._submit_claim()
	await process_frame
	await create_timer(0.15).timeout
	_check(not wizard._report_save.is_empty(), "Claim reaches partner report.")
	await _shot("07_report")
	var save: Dictionary = wizard._report_save
	var lead_uid := String(save.party.order[0])
	_check(save.collection[lead_uid].moves.equipped == custom9
		and save.collection[lead_uid].moves.learned == Catalog.free_moves(9),
		"Formal save stores player order and full learned free pool.")
	_check(save.collection[String(save.party.order[1])].moves.equipped == custom5,
		"Formal save stores charmeleon's replaced loadout.")
	wizard._report_enter.pressed.emit()
	await process_frame
	await process_frame
	await create_timer(0.25).timeout
	var lobby: Node = game.get("_view")
	_check(lobby != null and lobby.name == "PlayerLobby", "Report enters lobby.")
	if lobby != null:
		# 大厅调整编队：选中水箭龟后进入共享配招弹层，确认读回正式档顺序。
		lobby.call("_open_party_page")
		await process_frame
		var adjust_button: Button = lobby.find_child("AdjustMoves", true, false)
		_check(adjust_button != null, "Lobby adjust modal exposes 调整招式.")
		await _shot("08_lobby_adjust")
		if adjust_button != null:
			adjust_button.pressed.emit()
			await process_frame
			await process_frame
			var lobby_editor: Node = lobby.get("_move_editor")
			_check(lobby_editor != null and lobby_editor._equipped == custom9,
				"Lobby editor restores the saved ordered loadout by UID.")
			await _shot("09_lobby_move_editor")
			if lobby_editor != null:
				lobby_editor._finish(false)
				await process_frame
		lobby.call("_close_party_page", true)
		await process_frame
	game.queue_free()
	await process_frame
	await create_timer(0.2).timeout

	# 正式战斗窗口：U/I/O/P 名称来自正式档顺序，按 U 后 PP 实际扣减。
	var service := Service.new(root_main)
	var snapshot: Dictionary = service.get_battle_snapshot().snapshot
	var playtest: Node = MainScene.instantiate()
	playtest.allow_launcher_return = true
	playtest.formal_snapshot = snapshot
	root.add_child(playtest)
	await process_frame
	await process_frame
	var selection: Node = playtest.current_view
	_check(selection != null and bool(selection.formal_mode), "Formal snapshot opens owned roster confirmation.")
	if selection == null:
		_finish(playtest)
		return
	selection._confirm_team()
	await process_frame
	await process_frame
	var battle: Node = playtest.current_view
	_check(battle != null and battle.scene_file_path.ends_with("battle.tscn"), "Formal battle instantiates.")
	if battle == null:
		_finish(playtest)
		return
	battle.set_physics_process(false)
	battle.finish_entrance()
	await process_frame
	var player = battle.player
	_check(player.moves.size() == 4 and player.equipped_move(0).name == String(Roster.get_move(custom9[0]).name)
		and player.equipped_move(3).name == String(Roster.get_move("water_pulse").name),
		"Battle lead exposes saved U/I/O/P order.")
	await _shot("10_battle_water_turtle")
	var pp_before := int(player.pp_left[3])
	var enemy_hp_before: int = battle.enemy.hp
	battle.advance(Vector2.ZERO, false, [3], Vector2.ZERO, [], false, false)
	for frame in 40:
		battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [], false, false)
		if int(player.pp_left[3]) < pp_before:
			break
	var pp_after := int(player.pp_left[3])
	_check(pp_after == pp_before - 1,
		"Pressing P consumes exactly 1 PP of water_pulse (before=%d after=%d)." % [pp_before, pp_after])
	await _shot("11_battle_water_pulse_cast")
	for frame in 50:
		battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [], false, false)
	_check(battle.enemy.hp < enemy_hp_before, "Water pulse damages the opponent in real battle.")
	await _shot("12_battle_after_hit")
	# 切换到第二只火恐龙：第四槽为替换后的喷射火焰。
	var switched: bool = battle.switch_player_to_slot(1)
	_check(switched, "Voluntary switch to second member is accepted.")
	for frame in 180:
		battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [], false, false)
		if battle.player != player:
			break
	_check(battle.player != player and battle.player.moves.size() == 4
		and battle.player.equipped_move(0).name == "闪焰冲锋",
		"Switching brings in charmeleon with its replaced loadout.")
	_check(battle.player.equipped_move(3).name == String(Roster.get_move("flamethrower").name),
		"Charmeleon keeps flamethrower in the replaced fourth slot.")
	battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [], false, false)
	await process_frame
	await _shot("13_battle_charmeleon_four_slots")
	_finish(playtest)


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


func _finish(node: Node) -> void:
	if node != null and is_instance_valid(node):
		node.queue_free()
	await process_frame
	await create_timer(0.15).timeout
	_remove_tree(ProjectSettings.globalize_path(root_main))
	print("Move editor visual capture finished: %d failures" % failures)
	quit(0 if failures == 0 else 1)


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

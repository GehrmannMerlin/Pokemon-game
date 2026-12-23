extends SceneTree
## 剧情模式三槽集成回归：建档、独立身份、旧位置导入、存读、异常备份、安全出生点与大厅隔离。

const Startup = preload("res://scenes/story/startup.gd")
const Service = preload("res://scripts/save/player_save_service.gd")
const InitialCatalog = preload("res://scripts/save/initial_catalog.gd")
const MapCatalog = preload("res://scripts/maps/map_catalog.gd")

var failures := 0
var root_dir := "user://test_runs/story_slots/"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_remove_tree(ProjectSettings.globalize_path(root_dir))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(root_dir))
	var service := Service.new(root_dir)
	var request := {"character_id": "brendan", "outfit_id": "emerald", "nickname": "对战名", "members": []}
	for runtime in [257, 254, 282, 376, 724, 6]:
		var options := InitialCatalog.ability_options(InitialCatalog.species_for(runtime))
		request.members.append({"species_id": runtime, "form_key": "0", "ability_id": int(options[0].id),
			"ability_slot": String(options[0].slot)})
	var seeded: Dictionary = service.confirm_claim(request, [0])
	_check(bool(seeded.ok), "Battle save seeded before entering story.")
	var battle_revision := int(seeded.save.revision)
	# 旧位置文件：不删除、不修改。
	var legacy_abs := ProjectSettings.globalize_path(root_dir + "town_position.cfg")
	var legacy_cfg := ConfigFile.new()
	legacy_cfg.set_value("map", "id", &"starter_town")
	legacy_cfg.set_value("map", "cell", Vector2i(10, 15))
	legacy_cfg.set_value("map", "facing", Vector2i.LEFT)
	legacy_cfg.set_value("map", "returns", [{"map_id": &"route_01", "cell": Vector2i(2, 3), "facing": Vector2i.DOWN}])
	legacy_cfg.save(legacy_abs)
	var legacy_text_before := FileAccess.get_file_as_string(legacy_abs)

	var game := Startup.new()
	game.set_save_root(root_dir)
	root.add_child(game)
	await process_frame
	if game.has_node("EmeraldIntro"):
		game.get_node("EmeraldIntro").finished.emit()
	await process_frame
	game.get_node("TitleScreen").continue_requested.emit()
	await process_frame
	await process_frame
	_check(game._view != null and game._view.name == "PlayerLobby", "Seeded save skips onboarding and opens lobby.")
	var lobby = game._view
	lobby.story_requested.emit()
	await process_frame
	var slots_view = game._view
	_check(slots_view.name == "StorySlots" and slots_view._slots.size() == 3, "Story entry opens three-slot view.")
	_check(slots_view._slots.all(func(s): return s.state == "empty"), "All three story slots start empty.")
	_check(slots_view.find_child("StorySlot_0_Start", true, false) != null
		and slots_view.find_child("StorySlot_0_Import", true, false) != null,
		"Empty slots offer start and legacy import when town_position.cfg exists.")
	# 槽 1：新剧情，沿用地道身份向导但只走两步，不弹出对战自选。
	game._on_story_new_requested("slot_01")
	await process_frame
	var wizard = game._view
	_check(wizard.name == "CreationWizard" and wizard.mode == "story" and wizard._step == 0,
		"New story reuses identity controls in story mode.")
	wizard._preview_character("may")
	await process_frame
	wizard._on_next_pressed()
	await process_frame
	_check(wizard._step == 1, "Story identity has only character and nickname steps.")
	wizard._on_nick_changed("小遥剧情")
	wizard._on_next_pressed()
	await _wait_world(game, &"starter_town")
	var world = game._view
	_check(world != null and world.name == "EmeraldWorld" and world.has_story_slot(), "New story opens world with active slot context.")
	_check(String(world.trainer_name) == "小遥剧情" and world.player != null and world.player.cell == Vector2i(10, 16),
		"New story starts at starter_town / town_arrival with its own identity.")
	var slot1: Dictionary = service.load_story_slot("slot_01")
	_check(bool(slot1.ok) and String(slot1.save.trainer.nickname) == "小遥剧情"
		and String(slot1.save.trainer.character_id) == "may" and (slot1.save.party.order as Array).is_empty()
		and (slot1.save.collection as Dictionary).is_empty(),
		"Initial story save is written only after map load and does not copy battle partners.")
	_check(int(service.load_battle().save.revision) == battle_revision, "Creating story slot does not touch battle save.")
	# 槽内手动保存与位置移动。
	world.player.set_physics_process(false)
	world.player.snap_to_cell(Vector2i(10, 15), Vector2i.UP)
	world._save_position()
	await process_frame
	var saved1: Dictionary = service.load_story_slot("slot_01")
	_check(int(saved1.save.revision) == 2 and saved1.save.progress.cell == [10, 15]
		and saved1.save.progress.facing == [0, -1], "Story menu save writes slot position and facing.")
	# 返回大厅自动保存并保留会话。
	world._on_home_requested()
	await process_frame
	_check(game._view.name == "PlayerLobby", "Story safe return goes back to lobby.")
	_check(int(service.load_battle().save.revision) == battle_revision and game._session.trainer_name == "对战名",
		"Story round trip leaves battle trainer and save untouched.")
	# 槽 2：导入旧位置。
	game._on_story_import_requested("slot_02")
	await process_frame
	var wiz2 = game._view
	_check(wiz2.name == "CreationWizard" and wiz2.mode == "story", "Import asks for story identity first.")
	wiz2._preview_character("ethan")
	await process_frame
	wiz2._on_next_pressed()
	await process_frame
	wiz2._on_nick_changed("阿金剧情")
	wiz2._on_next_pressed()
	await _wait_world(game, &"starter_town")
	var world2 = game._view
	_check(world2 != null and world2.name == "EmeraldWorld", "Imported legacy position opens the map.")
	_check(world2.player.cell == Vector2i(10, 15) and world2.player.facing == Vector2i.LEFT,
		"Imported legacy cell and facing are restored.")
	_check((world2._return_stack as Array).size() == 1, "Legacy return stack is restored.")
	var slot2: Dictionary = service.load_story_slot("slot_02")
	_check(bool(slot2.ok) and String(slot2.save.trainer.nickname) == "阿金剧情"
		and String(slot2.save.progress.imported_from) == "legacy_town_position"
		and slot2.save.progress.cell == [10, 15], "Import records source and position in the chosen empty slot.")
	_check(FileAccess.get_file_as_string(legacy_abs) == legacy_text_before, "Legacy town_position.cfg is not modified or deleted.")
	_check(String(service.load_story_slot("slot_01").save.trainer.nickname) == "小遥剧情", "Importing slot 2 does not alter slot 1.")
	world2._on_home_requested()
	await process_frame
	# 槽 3：再建一档，身份独立。
	game._on_story_new_requested("slot_03")
	await process_frame
	var wiz3 = game._view
	wiz3._preview_character("red")
	await process_frame
	wiz3._on_next_pressed()
	await process_frame
	wiz3._on_nick_changed("赤红剧情")
	wiz3._on_next_pressed()
	await _wait_world(game, &"starter_town")
	_check(String(service.load_story_slot("slot_03").save.trainer.nickname) == "赤红剧情", "Third story slot saves independently.")
	game._view._on_home_requested()
	await process_frame
	# 继续槽 1：恢复到保存的格子与朝向。
	game._on_story_continue_requested("slot_01")
	await _wait_world(game, &"starter_town")
	var cont = game._view
	_check(cont != null and cont.current_map_id == &"starter_town" and cont.player.cell == Vector2i(10, 15)
		and cont.player.facing == Vector2i.UP and String(cont.trainer_name) == "小遥剧情",
		"Continue restores slot identity, map, cell and facing.")
	cont.player.set_physics_process(false)
	cont._on_home_requested()
	await process_frame
	# 损坏槽 1：有备份可恢复，且不影响槽 2/3。
	service.store.write_text(Service.STORY_PATHS["slot_01"], "{broken")
	game._show_story_slots()
	await process_frame
	var slots_after = game._view
	var states: Array = slots_after._slots.map(func(s): return s.state)
	_check(states == ["recoverable", "valid", "valid"], "Damaged slot reports recoverable while others stay valid.")
	var restore_button: Button = slots_after.find_child("StorySlot_0_Restore", true, false)
	_check(restore_button != null, "Damaged slot exposes restore-backup action.")
	restore_button.pressed.emit()
	await process_frame
	_check(game._view == slots_after and String(service.inspect_story_slot("slot_01").state) == "valid"
		and String(service.load_story_slot("slot_02").save.trainer.nickname) == "阿金剧情",
		"Restoring slot 1 backup does not affect other story slots.")
	# 非法坐标：不静默覆盖，先提示可回安全出生点。
	service.save_story_progress("slot_01", Service.encode_progress("starter_town", Vector2i(999, 999), Vector2i.DOWN, [], 5.0, {}))
	game._on_story_continue_requested("slot_01")
	await process_frame
	_check(game._view == slots_after and slots_after._modal != null, "Invalid saved coordinates show safe-spawn prompt instead of loading.")
	_check(service.load_story_slot("slot_01").save.progress.cell == [999, 999], "Invalid coordinates are not silently overwritten.")
	game._on_story_continue_safe("slot_01", "starter_town", "town_arrival")
	await _wait_world(game, &"starter_town")
	var safe_world = game._view
	_check(safe_world != null and safe_world.name == "EmeraldWorld" and safe_world.player.cell == Vector2i(10, 16),
		"Safe spawn opens verified starter town spawn.")
	_check(service.load_story_slot("slot_01").save.progress.cell == [999, 999], "Safe spawn does not rewrite history before saving.")
	safe_world.player.set_physics_process(false)
	safe_world._on_home_requested()
	await process_frame
	_check(service.load_story_slot("slot_01").save.progress.cell == [10, 16], "Saving from safe spawn commits the verified cell.")
	_check(int(service.load_battle().save.revision) == battle_revision, "All story operations leave battle save untouched.")
	# 地图失效：继续槽 3 时只报错，不进入或改写。
	service.save_story_progress("slot_03", Service.encode_progress("missing_map_xyz", Vector2i(1, 1), Vector2i.DOWN, [], 1.0, {}))
	game._show_story_slots()
	await process_frame
	game._on_story_continue_requested("slot_03")
	await process_frame
	_check(game._view.name == "StorySlots" and String(game._view._notice).contains("地图"), "Missing map reports error and keeps the save untouched.")
	_check(String(service.load_story_slot("slot_03").save.progress.map_id) == "missing_map_xyz", "Invalid map is not silently rewritten.")
	game.queue_free()
	await process_frame
	_remove_tree(ProjectSettings.globalize_path(root_dir))
	if failures == 0:
		print("Story slots integration test passed: three slots, identities, legacy import, save/load, backup restore, safe spawn, battle isolation.")
	quit(0 if failures == 0 else 1)


func _wait_world(game: Node, map_id: StringName) -> void:
	for _i in 360:
		await process_frame
		var view: Node = game._view
		if view != null and view.name == "EmeraldWorld" and view.get("current_map_id") == map_id \
				and not view.call("is_transitioning"):
			await process_frame
			return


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


func _check(condition: bool, message: String) -> bool:
	if not condition:
		failures += 1
		push_error(message)
	return condition

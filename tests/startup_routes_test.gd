extends SceneTree
## 封面后分流页回归：草稿继续/重填、领取恢复、备份恢复、主备损坏、高版本、I/O 失败与跨进程锁提示。

const StartupScript = preload("res://scenes/story/startup.gd")
const Service = preload("res://scripts/save/player_save_service.gd")
const InitialCatalog = preload("res://scripts/save/initial_catalog.gd")
const StoryTestLauncher = preload("res://tests/story_test_launcher.gd")

var failures := 0
var base := "user://test_runs/startup_routes/"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _check_draft_routes()
	await _check_claim_resume_route()
	await _check_backup_recovery_route()
	await _check_corrupt_no_backup_route()
	await _check_version_too_high_route()
	await _check_io_error_route()
	await _check_lock_route()
	await _check_free_battle_auto_isolation()
	_remove_tree(ProjectSettings.globalize_path(base))
	if failures == 0:
		print("Startup routes test passed: draft continue/reset, claim resume, backup recovery, corrupt/version/io recovery pages, lock and isolated auto battle.")
	quit(0 if failures == 0 else 1)


func _fresh_root(name: String) -> String:
	var path: String = base + name + "/"
	_remove_tree(ProjectSettings.globalize_path(path))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	return path


func _boot(save_root: String) -> Node:
	var game: Node = StartupScript.new()
	game.set_save_root(save_root)
	root.add_child(game)
	await process_frame
	if game.has_node("EmeraldIntro"):
		game.get_node("EmeraldIntro").finished.emit()
	await process_frame
	game.get_node("TitleScreen").continue_requested.emit()
	await process_frame
	await process_frame
	return game


func _stop(game: Node) -> void:
	if is_instance_valid(game):
		game.queue_free()
	await process_frame
	await process_frame


func _seed_claim(service: Service, seq: Array = [0]) -> Dictionary:
	var request := {"character_id": "brendan", "outfit_id": "emerald", "nickname": "测试员", "members": []}
	for runtime in [257, 254, 282, 376, 724, 6]:
		var options := InitialCatalog.ability_options(InitialCatalog.species_for(runtime))
		request.members.append({"species_id": runtime, "form_key": "0", "ability_id": int(options[0].id),
			"ability_slot": String(options[0].slot)})
	return service.confirm_claim(request, seq)


func _check_draft_routes() -> void:
	var root := _fresh_root("draft/")
	var service := Service.new(root)
	var draft := {"schema_version": 1, "kind": "creation_draft", "step": 1,
		"character_id": "lyra", "outfit_id": "default", "nickname": "琴音草稿", "nickname_touched": true,
		"members": [
			{"species_id": 257, "form_key": "0", "ability_id": int(InitialCatalog.ability_options(InitialCatalog.species_for(257))[1].id), "ability_slot": "hidden"},
			{"species_id": 282, "form_key": "0", "ability_id": int(InitialCatalog.default_ability(InitialCatalog.species_for(282)).id), "ability_slot": "default"},
		]}
	_check(bool(service.save_draft(draft).ok), "Draft fixture saved.")
	var game := await _boot(root)
	_check(game._view.name == "EntryChoice" and (String(game._view._title).contains("草稿") or String(game._view._subtitle).contains("草稿")),
		"Draft-only startup opens the choice page rather than a fresh wizard.")
	game._on_entry_action("continue", "draft")
	await process_frame
	var wizard: Node = game._view
	_check(wizard.name == "CreationWizard" and wizard._step == 1 and wizard._char_id == "lyra"
		and wizard._nickname == "琴音草稿" and wizard._members.size() == 2,
		"Continue restores draft step, identity, nickname and members.")
	await _stop(game)
	# 重新填写必须二次确认；取消不清空，确认只清草稿。
	game = await _boot(root)
	game._on_entry_action("restart", "draft")
	await process_frame
	var dialog: Node = game._entry_view.get_node_or_null("DiscardDraftConfirm")
	_check(dialog != null, "Reset asks for a second confirmation.")
	if dialog != null:
		dialog.cancelled.emit()
		await process_frame
		_check(game._view.name == "EntryChoice" and service.load_draft().ok, "Cancelling reset keeps the draft.")
		game._on_entry_action("restart", "draft")
		await process_frame
		game._entry_view.get_node("DiscardDraftConfirm").confirmed.emit()
		await process_frame
		var fresh: Node = game._view
		_check(fresh.name == "CreationWizard" and fresh._step == 0 and fresh._members.is_empty()
			and fresh._nickname == "佑树", "Confirmed reset starts a fresh wizard.")
		_check(not service.load_draft().ok and not service.store.exists(Service.BATTLE_PATH),
			"Reset clears only the unsubmitted draft and creates no formal save.")
	await _stop(game)


func _check_claim_resume_route() -> void:
	var root := _fresh_root("claim/")
	var service := Service.new(root)
	service.store.fail_at = "after_replace"
	var request := {"character_id": "red", "outfit_id": "default", "nickname": "赤红", "members": []}
	for runtime in [257, 254, 282, 376, 724, 6]:
		var options := InitialCatalog.ability_options(InitialCatalog.species_for(runtime))
		request.members.append({"species_id": runtime, "form_key": "0", "ability_id": int(options[0].id),
			"ability_slot": String(options[0].slot)})
	var interrupted: Dictionary = service.confirm_claim(request, [0])
	_check(not bool(interrupted.ok) and service.store.exists(Service.CLAIM_PATH) and not service.store.exists(Service.BATTLE_PATH + ".bak"),
		"Interrupted claim leaves a pending claim without formal save or backup.")
	var game := await _boot(root)
	await process_frame
	var wizard: Node = game._view
	_check(wizard != null and wizard.name == "CreationWizard" and wizard._step == 3 and not wizard._report_save.is_empty(),
		"Pending claim resumes into the partner report instead of onboarding or lobby.")
	if wizard != null and not wizard._report_save.is_empty():
		_check(String(wizard._report_save.trainer.nickname) == "赤红"
			and wizard._report_save.initial_claim.uid_list.size() == 6, "Resumed report carries the same claim result.")
		_check(String(service.inspect_startup().state) == "ready" and service.store.exists(Service.BATTLE_PATH + ".bak")
			and not service.store.exists(Service.CLAIM_PATH), "Successful resume completes formal save, first backup and cleanup.")
		wizard._report_enter.pressed.emit()
		await process_frame
		await process_frame
		_check(game._view != null and game._view.name == "PlayerLobby", "Report main action enters lobby after recovery.")
	await _stop(game)


func _check_backup_recovery_route() -> void:
	var root := _fresh_root("backup/")
	var service := Service.new(root)
	_seed_claim(service)
	service.update_battle_profile("较新版本", "ethan", "default")
	service.store.write_text(Service.BATTLE_PATH, "{broken")
	var game := await _boot(root)
	var view: Node = game._view
	_check(view.name == "EntryChoice" and view._title == "从备份恢复正式档" and view._actions.size() == 2,
		"Corrupted primary with backup shows recovery page with restore/title choices.")
	_check(String(view._message).contains("备份时间"), "Recovery page shows backup time.")
	game._on_entry_action("restore", "recovery")
	await process_frame
	await process_frame
	_check(game._view != null and game._view.name == "PlayerLobby", "Restoring backup from recovery page opens lobby.")
	_check(game._session.trainer_name == "测试员" and String(service.inspect_startup().state) == "ready",
		"Restored lobby uses the last verified backup contents.")
	await _stop(game)


func _check_corrupt_no_backup_route() -> void:
	var root := _fresh_root("corrupt/")
	var service := Service.new(root)
	_seed_claim(service)
	service.store.write_text(Service.BATTLE_PATH, "{broken")
	service.store.write_text(Service.BATTLE_PATH + ".bak", "broken backup")
	# 清掉可能存在的 .prev，确保没有可用候选。
	service.store.remove(Service.BATTLE_PATH + ".prev")
	service.store.remove(Service.BATTLE_PATH + ".tmp")
	var game := await _boot(root)
	var view: Node = game._view
	_check(view.name == "EntryChoice" and view._title == "正式档损坏", "Both primary and backup corrupt shows corrupted page.")
	_check(view._actions.size() == 3 and String(view._actions[0].id) == "retry", "Corrupt page offers retry, path and title only.")
	game._on_entry_action("paths", "recovery")
	await process_frame
	_check(String(view._notice).contains("复制"), "View path copies recovery paths to clipboard.")
	game._on_entry_action("retry", "recovery")
	await process_frame
	_check(game._view.name == "EntryChoice" and game._view._title == "正式档损坏" and not game.has_node("CreationWizard")
		and not game.has_node("PlayerLobby"), "Retry on unrecoverable files never falls into onboarding or lobby.")
	_check(not service.store.exists(Service.BATTLE_PATH + ".bak") or FileAccess.get_file_as_string(ProjectSettings.globalize_path(root + Service.BATTLE_PATH + ".bak")) == "broken backup",
		"Recovery never silently replaces corrupt files.")
	await _stop(game)


func _check_version_too_high_route() -> void:
	var root := _fresh_root("version/")
	var service := Service.new(root)
	_seed_claim(service)
	# 主档高版本，备份仍为旧版可用；绝不能用旧备份降级。
	service.store.write_text(Service.BATTLE_PATH, "{\"schema_version\":999,\"kind\":\"battle_player\",\"save_id\":\"x\"}")
	var game := await _boot(root)
	var view: Node = game._view
	_check(view.name == "EntryChoice" and view._title == "存档版本过高", "Higher schema version opens version-too-high page, even with old backup available.")
	_check(view._actions.size() == 3 and String(view._actions[0].id) == "retry", "Version-too-high page offers retry/path/title, no downgrade or restore.")
	game._on_entry_action("retry", "recovery")
	await process_frame
	_check(game._view.name == "EntryChoice" and game._view._title == "存档版本过高", "Retry keeps refusing downgrade.")
	await _stop(game)


func _check_io_error_route() -> void:
	var save_root := _fresh_root("io/")
	var service := Service.new(save_root)
	_seed_claim(service)
	var game: Node = StartupScript.new()
	game.set_save_root(save_root)
	root.add_child(game)
	await process_frame
	if game.has_node("EmeraldIntro"):
		game.get_node("EmeraldIntro").finished.emit()
	await process_frame
	game._service.store.simulate_io_error = true
	game.get_node("TitleScreen").continue_requested.emit()
	await process_frame
	var view: Node = game._view
	_check(view.name == "EntryChoice" and view._title == "存档读写失败", "I/O failure during save check shows retryable error page.")
	game._service.store.simulate_io_error = false
	game._on_entry_action("retry", "recovery")
	await process_frame
	await process_frame
	_check(game._view != null and game._view.name == "PlayerLobby", "Retry after I/O recovery opens lobby.")
	await _stop(game)
	if game != null and is_instance_valid(game):
		game._service.store.simulate_io_error = false


func _check_lock_route() -> void:
	var save_root := _fresh_root("lock/")
	var first := Service.new(save_root)
	_check(first.acquire_session_lock(), "First instance holds lock for lock-route test.")
	var game := await _boot(save_root)
	var view: Node = game._view
	_check(view.name == "EntryChoice" and view._title == "存档正在其他窗口使用", "Second instance shows lock page.")
	_check(view._actions.size() == 2 and String(view._actions[0].id) == "retry" and String(view._actions[1].id) == "exit",
		"Lock page only offers retry or exit.")
	_check(not game._service.is_lock_held(), "Second instance never claims the held lock.")
	first.release_session_lock()
	game._on_entry_action("retry", "lock")
	await process_frame
	await process_frame
	_check(game._view != null and game._view.name == "CreationWizard", "Retry after lock release enters the normal route.")
	await _stop(game)


func _check_free_battle_auto_isolation() -> void:
	# 直接调用隔离试玩入口：不读取、创建或覆盖正式档，也不申请正式档锁。
	var save_root := _fresh_root("auto/")
	var service := Service.new(save_root)
	var game: Node = StartupScript.new()
	game.set_save_root(save_root)
	root.add_child(game)
	await process_frame
	if game.has_node("EmeraldIntro"):
		game.get_node("EmeraldIntro").finished.emit()
	game._show_battle_playtest()
	await process_frame
	await process_frame
	_check(game.has_node("HoennPlaytest") and game.has_node("HoennPlaytest/FighterSelection"), "Isolated playtest route opens existing selection directly.")
	_check(not game._service.is_lock_held(), "Isolated auto battle does not acquire formal save lock.")
	_check(service.inspect_startup().state == "onboarding" and not service.store.exists(Service.BATTLE_PATH)
		and not service.store.exists(Service.DRAFT_PATH) and not service.store.exists(Service.CLAIM_PATH),
		"Isolated auto battle does not read or write formal player data.")
	await _stop(game)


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

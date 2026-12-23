extends Node
## 启动器：持有正式存档服务、跨视图会话与剧情槽上下文；所有页面只提交意图。

const TitleScreen = preload("res://scenes/story/title_screen.gd")
const EmeraldIntro = preload("res://scenes/story/emerald_intro.gd")
const MapManager = preload("res://scripts/maps/map_manager.gd")
const MapCatalog = preload("res://scripts/maps/map_catalog.gd")
const BattlePlaytest = preload("res://scenes/playtest/main.tscn")
const PlayerLobbyScene = preload("res://scenes/lobby/player_lobby.tscn")
const LobbySession = preload("res://scripts/lobby/lobby_session.gd")
const CreationWizard = preload("res://scenes/onboarding/creation_wizard.gd")
const EntryChoice = preload("res://scenes/onboarding/entry_choice.gd")
const ConfirmDialog = preload("res://scenes/onboarding/confirm_dialog.gd")
const StorySlots = preload("res://scenes/story/story_slots.gd")
const Service = preload("res://scripts/save/player_save_service.gd")
const Profiles = preload("res://scripts/save/trainer_profiles.gd")
const Look = preload("res://scripts/lobby/lobby_skin.gd")

var _view: Node
var _session: LobbySession
var _service: Service
var _save_root_override := ""
var _entry_view: Node
var _story_view: Node
var _recovery_state: Dictionary = {}
var _pending_slot_id := ""
var _pending_story_mode := "new"
var _pending_story_identity: Dictionary = {}
var _battle_snapshot: Dictionary = {}


func set_save_root(root: String) -> void:
	_save_root_override = root


func _ready() -> void:
	_session = LobbySession.new()
	_service = Service.new(_resolve_save_root())
	if "--free-battle-auto" in OS.get_cmdline_user_args():
		# 隔离试玩验收路径：不读取、不创建、不覆盖正式玩家数据，也不取得正式档锁。
		_show_battle_playtest()
		return
	if not EmeraldIntro.has_video():
		_show_title_screen()
		return
	var intro := EmeraldIntro.new()
	intro.name = "EmeraldIntro"
	intro.finished.connect(_show_title_screen)
	_change_view(intro)


func _exit_tree() -> void:
	if _service != null:
		_service.release_session_lock()


func _resolve_save_root() -> String:
	if not _save_root_override.is_empty():
		return _save_root_override
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--save-root="):
			return arg.trim_prefix("--save-root=")
	return "user://"


func _show_title_screen() -> void:
	var title := TitleScreen.new()
	title.name = "TitleScreen"
	title.continue_requested.connect(_on_title_continue)
	_change_view(title)


# ── 封面后检查正式档 ─────────────────────────────────────
func _on_title_continue() -> void:
	if not _service.is_lock_held():
		if not _service.acquire_session_lock():
			_show_lock_view()
			return
	_route_after_check()


func _route_after_check() -> void:
	var state := _service.inspect_startup()
	match String(state.state):
		"ready":
			if _service._has_claim_trace():
				_service._finish_claim_cleanup()
				var refreshed := _service.inspect_startup()
				if String(refreshed.state) == "ready":
					state = refreshed
				else:
					_show_recovery(refreshed)
					return
			_session.apply_save(state.save)
			_show_lobby()
		"onboarding":
			_show_wizard("battle", {"fresh": true})
		"draft_only":
			_show_draft_choice(state)
		"resume_claim":
			_resume_claim()
		_:
			_show_recovery(state)


func _show_lock_view() -> void:
	_show_choice("存档正在其他窗口使用",
		"同一存档目录只允许一个正式游戏实例持有写权限",
		"请先关闭另一个游戏窗口，再选择重试。\n本窗口不会进入创建、覆盖或读取存档流程。",
		[{"id": "retry", "label": "重试", "variant": "primary"},
			{"id": "exit", "label": "退出", "variant": "secondary"}], "retry", "lock")


func _show_choice(title: String, subtitle: String, message: String, actions: Array,
		anchor: String, kind: String) -> void:
	var view := EntryChoice.new()
	view.name = "EntryChoice"
	view.setup(title, subtitle, message, actions, anchor)
	_entry_view = view
	view.action_selected.connect(_on_entry_action.bind(kind))
	view.cancelled.connect(_on_entry_cancelled.bind(kind))
	_change_view(view)


func _on_entry_action(action_id: String, kind: String) -> void:
	match kind:
		"lock":
			if action_id == "retry":
				_on_title_continue()
			elif action_id == "exit":
				get_tree().quit()
		"draft":
			if action_id == "continue":
				_show_wizard("battle")
			elif action_id == "restart":
				_show_discard_draft_confirm()
			elif action_id == "title":
				_show_title_screen()
		"recovery":
			if action_id == "restore":
				var restored: Dictionary = _service.restore_battle_backup()
				if bool(restored.get("ok", false)):
					_session.apply_save(restored.save)
					_show_lobby("已从备份恢复正式档")
				else:
					var view := _entry_view as EntryChoice
					if view != null:
						view.show_notice(String(restored.get("message", "恢复备份失败，请重试")))
			elif action_id == "retry":
				_route_after_check()
			elif action_id == "paths":
				var paths := "正式档  %s\n草稿  %s\n领取事务  %s" % [
					_service.store.path_of(Service.BATTLE_PATH),
					_service.store.path_of(Service.DRAFT_PATH),
					_service.store.path_of(Service.CLAIM_PATH)]
				DisplayServer.clipboard_set(paths)
				var view := _entry_view as EntryChoice
				if view != null:
					view.show_notice("存档路径已复制到剪贴板")
			elif action_id == "title":
				_show_title_screen()
		"claim":
			if action_id == "retry":
				_resume_claim()
			elif action_id == "title":
				_show_title_screen()


func _on_entry_cancelled(kind: String) -> void:
	if kind == "draft" and _entry_view != null and _entry_view.get_parent() == _view:
		_show_title_screen()
	elif kind == "lock":
		pass
	else:
		_show_title_screen()


func _show_draft_choice(state: Dictionary) -> void:
	var draft: Dictionary = state.get("draft", {})
	var who := Profiles.display_name(String(draft.get("character_id", "brendan")))
	var chosen := (draft.get("members", []) as Array).size()
	_show_choice("继续创建训练家档案",
		"发现尚未领取的创建草稿",
		"上次停在  %s\n已选初始伙伴  %d / 6\n草稿只保存步骤、身份、候选种类、特性与顺序，不包含随机个体或领取标记。" % [
			who, chosen],
		[{"id": "continue", "label": "继续创建", "variant": "primary"},
			{"id": "restart", "label": "重新填写", "variant": "secondary"},
			{"id": "title", "label": "返回标题", "variant": "secondary"}], "continue", "draft")


func _show_discard_draft_confirm() -> void:
	var dialog := ConfirmDialog.new()
	dialog.name = "DiscardDraftConfirm"
	dialog.setup("重新填写", "将清空尚未提交的创建草稿。\n已领取的正式档不会受到影响；草稿内未提交的形象、昵称、伙伴与特性将被丢弃。", "清空并重新填写", "返回")
	_entry_view.add_child(dialog)
	_entry_view.set_process_input(false)
	dialog.cancelled.connect(func():
		_entry_view.set_process_input(true)
		dialog.queue_free())
	dialog.confirmed.connect(func():
		dialog.queue_free()
		_service.discard_draft()
		_show_wizard("battle", {"fresh": true}))


func _show_recovery(state: Dictionary) -> void:
	_recovery_state = state
	var status := String(state.get("state", "corrupted"))
	var actions: Array = []
	var title := "存档需要恢复"
	var subtitle := "正式档检查未通过  已停止创建与读取流程"
	var message := String(state.get("message", ""))
	match status:
		"recoverable":
			title = "从备份恢复正式档"
			subtitle = "主档损坏  备份可用"
			message = "检测到正式档主文件损坏，但存在通过校验的备份。\n备份时间  %s\n恢复前会保留异常原件，不会重新领取或重建个体。" % _format_backup_time(int(state.get("backup_time", 0)))
			actions = [{"id": "restore", "label": "恢复备份", "variant": "primary"},
				{"id": "title", "label": "返回标题", "variant": "secondary"}]
		"version_too_high":
			title = "存档版本过高"
			subtitle = "当前游戏不支持更新版本写入的存档"
			message = "该正式档由更高版本创建，已停止读取与覆盖。\n请更新游戏，或保留文件并返回标题；不会自动降级、清空或改用旧备份。"
			actions = [{"id": "retry", "label": "重试", "variant": "primary"},
				{"id": "paths", "label": "查看路径", "variant": "secondary"},
				{"id": "title", "label": "返回标题", "variant": "secondary"}]
		"io_error":
			title = "存档读写失败"
			subtitle = "无法访问存档目录"
			message = "请检查磁盘空间、文件占用与目录权限后重试。\n当前不会创建新档，也不会覆盖已有文件。"
			actions = [{"id": "retry", "label": "重试", "variant": "primary"},
				{"id": "paths", "label": "查看路径", "variant": "secondary"},
				{"id": "title", "label": "返回标题", "variant": "secondary"}]
		_:
			title = "正式档损坏"
			subtitle = "没有可验证的备份  已停止新建流程"
			var detail := String(state.get("message", ""))
			if detail.is_empty() or detail == "存档损坏或无法校验":
				detail = "主档与备份均无法通过校验，或在正式档之外存在无法验证的文件痕迹。"
			message = detail + "\n系统不会假定尚未领取，也不会自动创建新档，更不会重建个体。\n可重试检查，或复制路径后手动备份异常文件。"
			actions = [{"id": "retry", "label": "重试", "variant": "primary"},
				{"id": "paths", "label": "查看路径", "variant": "secondary"},
				{"id": "title", "label": "返回标题", "variant": "secondary"}]
	_show_choice(title, subtitle, message, actions, "title", "recovery")


func _format_backup_time(unix_time: int) -> String:
	if unix_time <= 0:
		return "未知"
	var bias: int = int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var d := Time.get_datetime_dict_from_unix_time(unix_time + bias)
	return "%04d-%02d-%02d %02d:%02d" % [int(d.year), int(d.month), int(d.day), int(d.hour), int(d.minute)]


func _resume_claim() -> void:
	var result: Dictionary = _service.resume_claim()
	if bool(result.get("ok", false)):
		_session.apply_save(result.save)
		# 恢复同一笔领取后进入伙伴报告，由唯一主操作进入大厅。
		_show_wizard("battle", {"report_save": result.save})
		return
	if String(result.get("code", "")) in ["recover_required", "version_too_high"]:
		_show_recovery(_service.inspect_startup())
		return
	_show_choice("领取尚未完成",
		"已确认的领取事务仍在等待写入",
		String(result.get("message", "保存失败，请重试")) + "\n重试会恢复同一笔领取与同一批个体，不会重新随机。",
		[{"id": "retry", "label": "重试恢复", "variant": "primary"},
			{"id": "title", "label": "返回标题", "variant": "secondary"}], "retry", "claim")


# ── 创建向导与个人资料 ────────────────────────────────────
func _show_wizard(wizard_mode: String, options: Dictionary = {}) -> void:
	var wizard := CreationWizard.new()
	wizard.name = "CreationWizard"
	wizard.setup(_service, wizard_mode, options)
	wizard.cancelled.connect(_on_wizard_cancelled.bind(wizard_mode))
	match wizard_mode:
		"profile":
			wizard.profile_updated.connect(_on_profile_updated)
		"story":
			wizard.story_identity_confirmed.connect(_on_story_identity_confirmed)
		_:
			wizard.battle_ready.connect(_on_battle_ready)
	_change_view(wizard)


func _on_wizard_cancelled(wizard_mode: String) -> void:
	match wizard_mode:
		"profile":
			_show_lobby()
		"story":
			_show_story_slots()
		_:
			_show_title_screen()


func _on_battle_ready(save: Dictionary) -> void:
	_session.apply_save(save)
	_show_lobby()


func _on_profile_updated(save: Dictionary) -> void:
	_session.return_focus = "profile"
	_session.apply_save(save)
	_show_lobby("个人资料已保存")


func _on_lobby_profile_edit_requested() -> void:
	_show_wizard("profile", {
		"nickname": _session.trainer_name,
		"character_id": _session.character_id,
		"outfit_id": _session.outfit_id,
	})


# ── 大厅与无尽挑战 ────────────────────────────────────────
func _show_lobby(notice: String = "") -> void:
	if _session.save_data.is_empty():
		if _service != null:
			var state := _service.inspect_startup()
			if String(state.get("state", "")) == "ready":
				_session.apply_save(state.save)
	if _session.return_focus.is_empty() and not _session.mode_id.is_empty():
		_session.return_focus = "mode_" + _session.mode_id
	if not _session.team_ids.has(_session.lead_id) and not _session.team_ids.is_empty():
		_session.lead_id = _session.team_ids[0]
	var lobby := PlayerLobbyScene.instantiate()
	lobby.name = "PlayerLobby"
	lobby.setup(_session, _service)
	lobby.mode_requested.connect(_on_lobby_mode_requested)
	lobby.story_requested.connect(_on_lobby_story_requested)
	lobby.dex_requested.connect(_on_lobby_dex_requested)
	lobby.profile_edit_requested.connect(_on_lobby_profile_edit_requested)
	lobby.back_requested.connect(_show_title_screen)
	_change_view(lobby)
	if not notice.is_empty() and lobby.has_method("show_notice"):
		lobby.show_notice(notice)


func _on_lobby_mode_requested(mode_id: String) -> void:
	if mode_id == "endless":
		var result: Dictionary = _service.get_battle_snapshot()
		if not bool(result.get("ok", false)):
			var lobby := _view as Control
			if lobby != null and lobby.has_method("show_notice"):
				lobby.show_notice("正式档不可用，无法进入无尽挑战")
				lobby.set("_launching", false)
			return
		_session.return_focus = "mode_endless"
		_show_endless_run(result.snapshot)
		return
	push_warning("Unknown lobby mode request: %s" % mode_id)


func _show_endless_run(formal_snapshot: Dictionary) -> void:
	var playtest := BattlePlaytest.instantiate()
	playtest.allow_launcher_return = true
	playtest.formal_snapshot = formal_snapshot
	playtest.endless_mode = true
	playtest.launcher_requested.connect(func():
		_session.return_focus = "mode_endless"
		_show_lobby())
	_change_view(playtest)


func _on_lobby_dex_requested() -> void:
	var dex := BattlePlaytest.instantiate()
	dex.dex_only = true
	dex.launcher_requested.connect(func():
		_session.return_focus = "func_dex"
		_show_lobby())
	_change_view(dex)


func _show_battle_playtest(formal_snapshot: Dictionary = {}) -> void:
	var playtest := BattlePlaytest.instantiate()
	playtest.allow_launcher_return = true
	if not formal_snapshot.is_empty():
		playtest.formal_snapshot = formal_snapshot
		playtest.launcher_requested.connect(func():
			_session.return_focus = "main_action"
			_show_lobby())
	else:
		playtest.launcher_requested.connect(func():
			_session.return_focus = "main_action"
			_show_lobby())
	_change_view(playtest)


# ── 剧情模式 ─────────────────────────────────────────────
func _on_lobby_story_requested() -> void:
	_show_story_slots()


func _show_story_slots(notice: String = "") -> void:
	var view := StorySlots.new()
	view.name = "StorySlots"
	view.setup(_service)
	_story_view = view
	view.back_requested.connect(_on_story_slots_back)
	view.new_story_requested.connect(_on_story_new_requested)
	view.continue_story_requested.connect(_on_story_continue_requested)
	view.import_story_requested.connect(_on_story_import_requested)
	view.continue_safe_requested.connect(_on_story_continue_safe)
	_change_view(view)
	if not notice.is_empty():
		view.call_deferred("show_error", notice)


func _on_story_slots_back() -> void:
	_show_lobby()


func _on_story_new_requested(slot_id: String) -> void:
	_pending_slot_id = slot_id
	_pending_story_mode = "new"
	_show_wizard("story")


func _on_story_import_requested(slot_id: String) -> void:
	_pending_slot_id = slot_id
	_pending_story_mode = "import"
	_show_wizard("story")


func _on_story_continue_requested(slot_id: String) -> void:
	var loaded: Dictionary = _service.load_story_slot(slot_id)
	if not bool(loaded.get("ok", false)):
		if _story_view != null and _story_view.get_parent() == _view:
			_story_view.show_error(String(loaded.get("message", "该剧情档暂不可用")))
		return
	var save: Dictionary = loaded.save
	var progress: Dictionary = save.progress
	var map_id := String(progress.get("map_id", ""))
	var map_data := MapCatalog.load_map(StringName(map_id))
	if map_data.is_empty():
		_story_view.show_error("地图资料失效  该剧情档无法继续，原存档未被修改")
		return
	var cell: Vector2i = Service.decode_pair(progress.get("cell", []), Vector2i(-1, -1))
	if not MapManager.is_legal_spawn(map_data, cell):
		_story_view.show_safe_prompt(slot_id, "starter_town", "town_arrival",
			"保存的位置坐标无效：目标地图无法验证该坐标。请先回到已验证的安全出生点「未白镇」。原存档会保留到下次保存。")
		return
	_open_story_world(StringName(map_id), "", cell, Service.decode_pair(progress.get("facing", []), Vector2i.DOWN),
		save, slot_id, progress, false, "")


func _on_story_continue_safe(slot_id: String, map_id: String, spawn_id: String) -> void:
	var loaded: Dictionary = _service.load_story_slot(slot_id)
	if not bool(loaded.get("ok", false)):
		_show_story_slots("剧情档暂不可用，未修改存档")
		return
	var save: Dictionary = loaded.save
	var progress: Dictionary = (save.progress as Dictionary).duplicate(true)
	# 安全出生点：保留身份、游玩时间与长期标记，清空无效坐标与返回栈，不立即覆盖历史档。
	progress["map_id"] = map_id
	progress["return_stack"] = []
	var trainer := Profiles.normalize_identity(String(save.trainer.character_id), String(save.trainer.outfit_id))
	save["trainer"]["character_id"] = trainer.character_id
	_open_story_world(StringName(map_id), spawn_id, null, Vector2i.DOWN, save, slot_id, progress, false, "", true)


func _on_story_identity_confirmed(identity: Dictionary) -> void:
	_pending_story_identity = identity
	var trainer_id := "story_pending"
	var trainer := {
		"id": trainer_id, "nickname": String(identity.nickname),
		"character_id": String(identity.character_id), "outfit_id": String(identity.outfit_id),
		"level": 1, "experience": 0,
	}
	var save_for_identity := {"trainer": trainer}
	if _pending_story_mode == "import":
		var legacy: Dictionary = _service.load_legacy_checkpoint()
		if not bool(legacy.get("ok", false)):
			_show_story_slots("旧位置文件无法读取，未创建剧情档")
			return
		var legacy_map := StringName(String(legacy.map_id))
		var legacy_data := MapCatalog.load_map(legacy_map)
		if legacy_data.is_empty() or not MapManager.is_legal_spawn(legacy_data, legacy.cell):
			_show_story_slots("旧位置无法校验  未创建剧情档，旧文件保持不变")
			return
		var progress := Service.encode_progress(String(legacy_map), legacy.cell, legacy.facing, legacy.returns, 0.0, {})
		_open_story_world(legacy_map, "", legacy.cell, legacy.facing, save_for_identity,
			_pending_slot_id, progress, true, "legacy_town_position")
	else:
		var progress := Service.encode_progress("starter_town", Vector2i(-1, -1), Vector2i.DOWN, [], 0.0, {})
		_open_story_world(&"starter_town", &"town_arrival", null, Vector2i.DOWN, save_for_identity,
			_pending_slot_id, progress, true, "")


func _open_story_world(map_id: StringName, spawn_id: String, cell: Variant, facing: Vector2i,
		save_for_identity: Dictionary, slot_id: String, progress: Dictionary, create_new: bool,
		imported_from: String, from_safe_spawn: bool = false) -> void:
	var trainer: Dictionary = save_for_identity.trainer
	var hero_id := Profiles.map_hero(String(trainer.character_id))
	var trainer_name := String(trainer.nickname)
	var world := MapManager.new()
	world.name = "EmeraldWorld"
	world.configure_player(hero_id, trainer_name)
	world.home_requested.connect(_show_lobby)
	var cover: CanvasLayer = null
	if _view != null and DisplayServer.get_name() != "headless":
		cover = CanvasLayer.new()
		cover.name = "StoryLoading"
		cover.layer = 20
		add_child(cover)
		_view.reparent(cover, false)
		if _view.has_method("show_loading"):
			_view.show_loading()
		else:
			_add_story_loading_banner(cover)
		_view = null
		world.process_mode = Node.PROCESS_MODE_DISABLED
	_change_view(world)
	if cover != null:
		await RenderingServer.frame_post_draw
		await get_tree().process_frame
	var opened := false
	if cell is Vector2i:
		opened = await world.open_map_at_cell(map_id, cell, facing)
	else:
		opened = await world.open_map(map_id, StringName(spawn_id), facing, cover != null)
	if not opened:
		if cover != null:
			remove_child(cover)
			cover.queue_free()
		remove_child(world)
		world.queue_free()
		_view = null
		push_error("Could not open authored story map %s" % map_id)
		if create_new:
			_show_story_slots("地图加载失败  剧情档未写入")
		else:
			_show_story_slots("地图加载失败  原剧情档未被修改")
		return
	# 新档或导入：地图已加载成功后才正式写入槽位。
	var actual_progress: Dictionary = progress
	if create_new:
		if from_safe_spawn or not progress.has("cell") or Service.decode_pair(progress.get("cell", []), Vector2i(-1, -1)).x < 0:
			var current_cell: Vector2i = world.get_current_cell()
			actual_progress = Service.encode_progress(String(map_id), current_cell, facing,
				progress.get("return_stack", []), float(progress.get("game_time", 0.0)),
				progress.get("flags", {}) if progress.get("flags", {}) is Dictionary else {})
		var created: Dictionary = _service.create_story_slot(slot_id, trainer, actual_progress, imported_from)
		if not bool(created.get("ok", false)):
			if cover != null:
				remove_child(cover)
				cover.queue_free()
			remove_child(world)
			world.queue_free()
			_view = null
			_show_story_slots(String(created.get("message", "剧情档写入失败，请重试")))
			return
		save_for_identity = created.save
		actual_progress = created.save.progress
	world.configure_story(slot_id, _service, actual_progress)
	# 若从安全出生点进入，原子进度里的 return_stack 已清空；游玩时间以原档为基线。
	if from_safe_spawn:
		var current_cell2: Vector2i = world.get_current_cell()
		var safe_progress := Service.encode_progress(String(map_id), current_cell2, Vector2i.DOWN, [],
			float(actual_progress.get("game_time", 0.0)),
			actual_progress.get("flags", {}) if actual_progress.get("flags", {}) is Dictionary else {})
		world.configure_story(slot_id, _service, safe_progress)
	if cover != null:
		world.process_mode = Node.PROCESS_MODE_INHERIT
		remove_child(cover)
		cover.queue_free()
	_view = world


func _add_story_loading_banner(cover: CanvasLayer) -> void:
	var overlay := Control.new()
	overlay.name = "StoryLoadingBanner"
	overlay.position = Vector2.ZERO
	overlay.size = Vector2(896, 640)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.draw.connect(func() -> void:
		overlay.draw_rect(Rect2(0, 0, 896, 640), Color(0.055, 0.055, 0.05, 0.38))
		var rect := Rect2(896.0 * 0.5 - 124.0, 92.0, 248.0, 44.0)
		Look.surface(overlay, rect, Look.PANEL, Look.LINE, 8)
		Look.draw_text_centered(overlay, rect, "正在加载地图…", 16, Look.GOLD_SOFT, 2))
	cover.add_child(overlay)


func _change_view(view: Node) -> void:
	if is_instance_valid(_view):
		remove_child(_view)
		_view.queue_free()
	_view = view
	if view != null:
		add_child(view)

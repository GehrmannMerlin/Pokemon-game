extends SceneTree
## 创建向导、确认领取、保存失败重试、伙伴报告与资料编辑交互回归。

const Service = preload("res://scripts/save/player_save_service.gd")
const Catalog = preload("res://scripts/save/initial_catalog.gd")
const Wizard = preload("res://scenes/onboarding/creation_wizard.gd")
const Profiles = preload("res://scripts/save/trainer_profiles.gd")
const Training = preload("res://scripts/training_stats.gd")
const Roster = preload("res://scripts/playtest/roster.gd")
const MoveEditor = preload("res://scenes/lobby/move_editor.gd")
const LearnsetsProbe = preload("res://scripts/save/battle_learnsets.gd")
const MoveCategoryArt = preload("res://scripts/playtest/move_category_art.gd")
const TypeArtProbe = preload("res://scripts/playtest/type_art.gd")

var failures := 0
var root_dir := "user://test_runs/onboarding/"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_remove_tree(ProjectSettings.globalize_path(root_dir))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(root_dir))
	await _check_identity_and_nickname()
	await _check_team_interactions()
	await _check_move_editor_flow()
	await _check_save_failure_and_report()
	await _check_story_and_profile_modes()
	_remove_tree(ProjectSettings.globalize_path(root_dir))
	if failures == 0:
		print("Onboarding flow test passed: steps, nickname, team interactions, pending ability, confirm, failure retry, report, profile edit.")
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


func _fresh_service() -> Service:
	_remove_tree(ProjectSettings.globalize_path(root_dir))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(root_dir))
	return Service.new(root_dir)


func _add_wizard(service: Service, mode: String = "battle", options: Dictionary = {}) -> Control:
	var wizard := Wizard.new()
	wizard.setup(service, mode, options)
	root.add_child(wizard)
	await process_frame
	await process_frame
	return wizard


func _choose_ability(wizard: Control, wanted_hidden: bool) -> void:
	var species := Catalog.species_for(wizard._selected_runtime)
	var options := Catalog.ability_options(species)
	for option: Dictionary in options:
		if bool(option.hidden) == wanted_hidden:
			wizard._on_ability_pressed(int(option.id), String(option.slot))
			return
	if not options.is_empty():
		wizard._on_ability_pressed(int(options[0].id), String(options[0].slot))


func _check_identity_and_nickname() -> void:
	var service := _fresh_service()
	var wizard := await _add_wizard(service)
	_check(wizard._step == 0 and wizard._char_id == "brendan" and wizard._outfit_id == "emerald",
		"Wizard starts at step 1 with emerald Brendan.")
	_check(_focus_name() == "char_brendan", "Default focus is the emerald Brendan center card.")
	_check(Profiles.outfit_order("brendan") == ["classic", "emerald", "rs"], "Brendan keeps all three outfits.")
	_check(Profiles.character_ids().size() >= 20, "Multiple generations of protagonists are available.")
	# 三卡轮播：当前与左右相邻三张；旧头像网格、步骤条和多余按钮不再创建。
	_check(wizard._visible_chars == ["lyra", "brendan", "may"],
		"Identity page shows the previous, center and next protagonists.")
	_check(wizard._controls.has("char_brendan") and not wizard._controls.has("char_lyra")
		and not wizard._controls.has("char_may"), "Only the center card owns a focusable character button.")
	var left_card: Button = wizard._controls["neighbor_prev"]
	var right_card: Button = wizard._controls["neighbor_next"]
	_check(left_card.focus_mode == Control.FOCUS_NONE and right_card.focus_mode == Control.FOCUS_NONE
		and String(left_card.payload.label) == "琴音" and String(right_card.payload.label) == "小遥",
		"Neighbor cards are click-only and labelled by their protagonist.")
	_check(not wizard._controls.has("step_0") and not wizard._controls.has("bottom_cancel"),
		"Identity page drops the dark step strip and extra action buttons.")
	_check(wizard._outfit_buttons.size() == 3 and wizard._focusable.size() == 6,
		"Brendan shows three outfit pills plus the center card, Back and Next only.")
	var backdrop := wizard.get_node_or_null("RoseBackdrop") as ColorRect
	_check(backdrop != null and backdrop.show_behind_parent and backdrop.material is ShaderMaterial
		and String((backdrop.material as ShaderMaterial).shader.resource_path)
			== "res://scenes/onboarding/identity_background.gdshader",
		"Identity page draws the animated crimson/poké-ball shader behind its cards and title.")
	_check(wizard._controls["char_brendan"].variant == "rose_hero"
		and wizard._controls["neighbor_prev"].variant == "rose_side",
		"Carousel cards use the crimson-theme hero and side variants.")
	# 左右方向键切换并循环，焦点跟随新的当前卡。
	wizard._input_guard_until = 0
	_send_key(KEY_TAB)
	await process_frame
	_check(_focus_name() == "outfit_classic", "Tab reaches the outfit pills after the center card.")
	for expected_focus in ["outfit_emerald", "outfit_rs", "step_back", "bottom_next", "char_brendan"]:
		_send_key(KEY_TAB)
		await process_frame
		_check(_focus_name() == expected_focus, "Tab order continues to %s." % expected_focus)
	_send_key(KEY_RIGHT)
	await process_frame
	_check(wizard._char_id == "may" and _focus_name() == "char_may"
		and wizard._visible_chars == ["brendan", "may", "dawn"],
		"Right arrow moves to the next protagonist and keeps focus on the center card.")
	_check(wizard._outfit_buttons.is_empty() and wizard._focusable.size() == 3,
		"Single-outfit protagonists show no outfit pills; only the carousel, Back and Next remain.")
	_send_key(KEY_LEFT)
	await process_frame
	_check(wizard._char_id == "brendan" and _focus_name() == "char_brendan",
		"Left arrow returns to the previous protagonist.")
	# 点相邻卡、滚轮也能切换，焦点跟随新的当前卡。
	var right_point: Vector2 = (wizard._controls["neighbor_next"] as Control).get_global_rect().get_center()
	await _click_at(right_point)
	_check(wizard._char_id == "may" and _focus_name() == "char_may",
		"Clicking the right neighbor card selects it and centers it.")
	await _wheel_at(right_point, MOUSE_BUTTON_WHEEL_UP)
	_check(wizard._char_id == "brendan", "Mouse wheel up returns to the previous protagonist.")
	var left_point: Vector2 = (wizard._controls["neighbor_prev"] as Control).get_global_rect().get_center()
	await _click_at(left_point)
	_check(wizard._char_id == "lyra" and _focus_name() == "char_lyra",
		"Clicking the left neighbor card selects the previous protagonist.")
	await _wheel_at(left_point, MOUSE_BUTTON_WHEEL_DOWN)
	_check(wizard._char_id == "brendan", "Mouse wheel down moves to the next protagonist.")
	wizard._preview_character("red")
	await process_frame
	_check(wizard._visible_chars == ["juliana", "red", "leaf"],
		"Carousel neighbors wrap from the first protagonist to the last.")
	wizard._step_character(-1)
	await process_frame
	_check(wizard._char_id == "juliana" and wizard._visible_chars == ["florian", "juliana", "red"],
		"Stepping left from the first protagonist wraps to the last.")
	wizard._preview_character("brendan")
	await process_frame
	# 造型胶囊只属于多套造型的角色，切换角色时记住上次造型。
	wizard._on_outfit_pressed("rs")
	await process_frame
	_check(wizard._outfit_id == "rs", "Outfit switch previews selected costume.")
	wizard._step_character(1)
	wizard._step_character(-1)
	await process_frame
	_check(wizard._char_id == "brendan" and wizard._outfit_id == "rs",
		"Carousel remembers Brendan's chosen outfit.")
	# 第一步只提交草稿，不写正式档。
	wizard._on_next_pressed()
	await process_frame
	_check(wizard._step == 1 and wizard._nickname == "佑树", "Step 2 prefills the character name for a fresh nickname.")
	_check(_focus_name() == "NicknameInput" and wizard._nick_edit.placeholder_text == "输入昵称",
		"Nickname step focuses the input and uses a short placeholder.")
	_check(wizard._controls["bottom_next"].variant == "rose_primary"
		and wizard._controls["bottom_back"].variant == "rose_secondary"
		and not wizard._controls.has("step_0") and not wizard._controls.has("step_back")
		and not wizard._controls.has("bottom_cancel"),
		"Nickname step shares the crimson theme and drops the step strip and extra buttons.")
	_check(wizard.get_node_or_null("RoseBackdrop") != null,
		"Nickname step keeps the same animated crimson backdrop.")
	_check(wizard._focusable.size() == 3, "Nickname step keeps only the input, Back and Next as focusables.")
	_send_key(KEY_TAB)
	await process_frame
	_check(_focus_name() == "bottom_back", "Nickname tab order starts with Back.")
	_send_key(KEY_TAB)
	await process_frame
	_check(_focus_name() == "bottom_next", "Nickname tab order continues to Next.")
	_send_key(KEY_TAB)
	await process_frame
	_check(_focus_name() == "NicknameInput", "Nickname tab order loops back to the input.")
	_check(String(service.inspect_startup().state) == "draft_only", "Advancing step saves only a draft, never a formal save.")
	var draft: Dictionary = service.load_draft().draft
	_check(int(draft.step) == 1 and String(draft.character_id) == "brendan" and String(draft.outfit_id) == "rs",
		"Draft stores current step, character and outfit.")
	# 昵称校验。
	for raw in ["", "   ", "一二三四五六七八九十一", "换\n行"]:
		var check: Dictionary = wizard._validate_nickname(raw)
		_check(not bool(check.ok), "Invalid nickname is rejected: %s" % raw.c_escape())
	wizard._nick_edit.text = "一二三四五六七八九十一"
	wizard._on_nick_changed(wizard._nick_edit.text)
	_check(wizard._nick_error == "昵称最多 10 个字符" and wizard._controls["bottom_next"].disabled,
		"Overlong nickname shows a concise error and disables Next.")
	wizard._nick_edit.text = "  小遥  "
	wizard._on_nick_changed(wizard._nick_edit.text)
	_check(wizard._nick_error.is_empty() and not wizard._controls["bottom_next"].disabled,
		"Trimmed valid nickname clears inline error.")
	# 手动改名后返回换角色，不覆盖昵称。
	wizard._on_back_pressed()
	await process_frame
	_check(wizard._step == 0, "Completed step 1 can return to step 1.")
	wizard._preview_character("may")
	await process_frame
	_check(wizard._char_id == "may" and wizard._nickname == "  小遥  ", "Manual nickname survives character change.")
	wizard._on_next_pressed()
	await process_frame
	_check(wizard._step == 1 and wizard._nick_edit.text == "  小遥  ", "Returning to nickname restores manual input.")
	wizard._on_nick_changed("小遥")
	wizard._on_next_pressed()
	await process_frame
	_check(wizard._step == 2 and String(service.load_draft().draft.nickname) == "小遥", "Nickname and step 3 persist in draft.")
	_check(_focus_name() != "", "Step 3 has a visible focus owner.")
	wizard.queue_free()
	await process_frame
	# 中途退出重启：恢复最近一次成功草稿。
	var restarted := await _add_wizard(_fresh_service_keep(service))
	_check(restarted._step == 2 and restarted._char_id == "may" and restarted._nickname == "小遥",
		"Restart restores the last successful draft step, identity and nickname.")
	restarted.queue_free()
	await process_frame
	# 第一步返回封面：保留未领取草稿中的形象，不改写正式档。
	var first_step_service := _fresh_service()
	var back_test := await _add_wizard(first_step_service)
	var back_hits := [0]
	back_test.cancelled.connect(func(): back_hits[0] += 1)
	back_test._preview_character("red")
	await process_frame
	back_test._on_back_pressed()
	await process_frame
	var kept: Dictionary = first_step_service.load_draft()
	_check(back_hits[0] == 1 and bool(kept.ok) and int(kept.draft.step) == 0
		and String(kept.draft.character_id) == "red", "Returning to cover from step 1 keeps an unclaimed identity draft.")
	_check(String(first_step_service.inspect_startup().state) == "draft_only", "Step-1 cover return creates no formal save.")
	back_test.queue_free()
	await process_frame


func _fresh_service_keep(previous: Service) -> Service:
	# 同一隔离目录，仅重建服务对象，模拟进程重启。
	return Service.new(root_dir)


func _check_team_interactions() -> void:
	var service := _fresh_service()
	var wizard := await _add_wizard(service)
	wizard._on_next_pressed()
	await process_frame
	wizard._on_nick_changed("小遥")
	wizard._on_next_pressed()
	await process_frame
	_check(wizard._step == 2, "Enter step 3 for team selection.")
	_check(wizard._filtered.size() == 534 and wizard._grid_buttons.size() == 534, "Initial grid lists all visible entries, including blocked ones.")
	# 搜索与筛选不清空已选；不可选条目仍可查看原因且不能加入。
	wizard._select_preview_runtime(257, false)
	_choose_ability(wizard, true)
	wizard._do_add_selected()
	await process_frame
	_check(wizard._members.size() == 1 and String(wizard._members[0].ability_slot) == "hidden",
		"Hidden ability can be chosen freely and added with the member.")
	wizard._on_search_changed("喷火龙")
	await process_frame
	_check(wizard._filtered.size() >= 1 and wizard._members.size() == 1, "Search filters the grid without clearing selected members.")
	wizard._select_preview_runtime(150, false)
	wizard._do_add_selected()
	_check(wizard._members.size() == 1 and wizard._notice.contains("神兽试炼"), "Ineligible mythical/legendary cannot be added and explains why.")
	wizard._reset_filters()
	await process_frame
	# 线性进化链互斥。
	wizard._select_preview_runtime(4, false)
	wizard._do_add_selected()
	wizard._select_preview_runtime(6, false)
	wizard._do_add_selected()
	_check(wizard._members.size() == 2 and int(wizard._members[1].species_id) == 4 and wizard._notice.contains("同一进化链"),
		"Same linear evolution chain is blocked while browsing.")
	wizard._on_slot_clicked(1)
	await process_frame
	wizard._do_remove_active()
	await process_frame
	_check(wizard._members.size() == 1, "Removing active member removes selection.")
	# 加入另外五只，选中特性后加入。
	for runtime in [254, 282, 376, 724, 6]:
		wizard._select_preview_runtime(runtime, false)
		_choose_ability(wizard, true)
		wizard._do_add_selected()
		await process_frame
	_check(wizard._members.size() == 6, "Team can reach exactly six members.")
	var six_ids: Array = wizard._member_ids()
	_check(six_ids == [257, 254, 282, 376, 724, 6], "Members keep addition order.")
	# 满六只后禁止新增并提示。
	wizard._select_preview_runtime(135, false)
	wizard._do_add_selected()
	_check(wizard._members.size() == 6 and wizard._notice.contains("已选满六只"), "Seventh member is blocked with explicit message.")
	_check(wizard._controls["right_action"].disabled and not wizard._controls["bottom_confirm"].disabled,
		"Full team disables adding another candidate while keeping complete team confirmation available.")
	# 双击已入队成员定位对应槽位。
	wizard._select_preview_runtime(282, false)
	_check(wizard._active_slot == 2 and String(wizard._controls["right_action"].payload.text) == "已在队伍中",
		"Selecting an owned member locates its slot and does not duplicate it.")
	# 修改特性但未应用：更新按钮出现、确认禁用；切换成员时弹出应用/放弃。
	var original_ability := int(wizard._members[2].ability_id)
	var default_ability := int(Catalog.default_ability(Catalog.species_for(282)).id)
	wizard._on_ability_pressed(default_ability, "default")
	await process_frame
	_check(wizard._pending_slot() == 2 and String(wizard._controls["right_action"].payload.text) == "更新特性",
		"Changing ability marks pending update and exposes update action.")
	_check(wizard._controls["bottom_confirm"].disabled, "Confirm is disabled while an ability change is pending.")
	wizard._on_grid_pressed(257)
	_check(wizard._modal_kind == "pending", "Leaving a pending member opens apply/discard modal.")
	wizard._pending_confirm(false)
	await process_frame
	_check(wizard._pending_slot() < 0 and int(wizard._members[2].ability_id) == original_ability
		and wizard._selected_runtime == 257, "Discarding keeps the old ability and continues navigation.")
	_check(String(service.load_draft().draft.members[2].ability_slot) == "hidden", "Discarded ability is not written to draft.")
	# 再次修改并应用。
	wizard._on_slot_clicked(2)
	await process_frame
	wizard._on_ability_pressed(default_ability, "default")
	await process_frame
	wizard._on_right_action()
	await process_frame
	_check(wizard._pending_slot() < 0 and int(wizard._members[2].ability_id) == default_ability
		and String(wizard._members[2].ability_slot) == "default", "Update ability applies to the selected slot.")
	_check(int(service.load_draft().draft.members[2].ability_id) == default_ability, "Applied ability is saved in draft.")
	# 左移/右移整条记录移动，特性跟随。
	var slot_two_before: Dictionary = wizard._members[2].duplicate(true)
	wizard._active_slot = 2
	wizard._selected_runtime = 282
	wizard._move_active(1)
	await process_frame
	_check(wizard._active_slot == 3 and int(wizard._members[3].species_id) == 282
		and int(wizard._members[3].ability_id) == int(slot_two_before.ability_id)
		and int(wizard._members[2].species_id) == 376, "Move right swaps whole records and abilities with neighbour.")
	wizard._move_active(-1)
	wizard._move_active(-1)
	await process_frame
	_check(wizard._active_slot == 1 and int(wizard._members[1].species_id) == 282
		and int(wizard._members[2].species_id) == 254, "Move left keeps whole record together.")
	wizard._move_active(1)
	await process_frame
	_check(wizard._member_ids() == six_ids, "Moved member returns to original order.")
	# 拖动换位：跨越槽位释放时交换整条记录，特性随成员移动；再拖回。
	var center_a: Vector2 = wizard._slot_buttons[1].get_global_rect().get_center()
	var center_b: Vector2 = wizard._slot_buttons[3].get_global_rect().get_center()
	var ability_a: int = int(wizard._members[1].ability_id)
	var ability_b: int = int(wizard._members[3].ability_id)
	for pair in [[center_a, center_b], [center_b, center_a]]:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = true
		press.position = pair[0]
		wizard._input(press)
		var release := InputEventMouseButton.new()
		release.button_index = MOUSE_BUTTON_LEFT
		release.pressed = false
		release.position = pair[1]
		wizard._input(release)
		await process_frame
		if pair == [center_a, center_b]:
			_check(wizard._member_ids() == [257, 376, 282, 254, 724, 6]
				and int(wizard._members[1].ability_id) == ability_b and int(wizard._members[3].ability_id) == ability_a,
				"Dragging slot 2 onto slot 4 swaps the whole records and their abilities.")
	_check(wizard._member_ids() == six_ids and int(wizard._members[1].ability_id) == ability_a
		and int(wizard._members[3].ability_id) == ability_b, "Dragging back restores order and abilities.")
	# 移除后余下左移。
	wizard._on_slot_clicked(3)
	wizard._do_remove_active()
	await process_frame
	_check(wizard._members.size() == 5 and int(wizard._members[3].species_id) == 724
		and wizard._controls["bottom_confirm"].disabled, "Removing a member shifts the rest left and blocks confirmation until refilled.")
	# 取消最终确认：不生成个体、不写正式档。
	wizard._select_preview_runtime(376, false)
	wizard._do_add_selected()
	await process_frame
	_check(wizard._members.size() == 6 and not wizard._controls["bottom_confirm"].disabled, "Refilled team re-enables confirm.")
	wizard._open_confirm_modal()
	await process_frame
	_check(wizard._modal_kind == "confirm" and _focus_name() == "ModalBack", "Final confirmation defaults focus to return/adjust.")
	wizard._close_modal(true)
	await process_frame
	_check(wizard._report_save.is_empty() and String(service.inspect_startup().state) == "draft_only"
		and not service.store.exists(Service.CLAIM_PATH),
		"Cancelling final confirmation generates no individuals and no claim transaction.")
	wizard.queue_free()
	await process_frame


func _check_move_editor_flow() -> void:
	var service := _fresh_service()
	var wizard := await _add_wizard(service)
	wizard._on_next_pressed()
	await process_frame
	wizard._on_nick_changed("配招测试")
	wizard._on_next_pressed()
	await process_frame
	# 水箭龟有超过四招免费招式，先加入其余五只。
	for runtime in [9, 257, 254, 282, 376, 724]:
		wizard._select_preview_runtime(runtime, false)
		_choose_ability(wizard, runtime == 9)
		wizard._do_add_selected()
		await process_frame
	_check(wizard._members.size() == 6, "Move editor fixture has six members.")
	wizard._select_preview_runtime(9, false)
	wizard._on_slot_clicked(0)
	await process_frame
	wizard._on_moves_edit_pressed()
	await process_frame
	var editor: Control = wizard._move_editor
	_check(editor != null, "Moves edit button opens shared MoveEditor.")
	if editor == null:
		return
	var free := Catalog.free_moves(9)
	_check(free.size() >= 5, "Blastoise has more than four free moves to exercise replacement.")
	_check(editor._move_buttons.size() == free.size(), "Editor defaults to showing the complete free pool.")
	var original: Array = editor._equipped.duplicate()
	_check(original.size() == 4 and original == wizard._members[0].equipped, "Editor starts from the saved draft loadout.")
	var tm_pool: Array = LearnsetsProbe.pool_for(9).get("tm_locked", [])
	var tm_id := String(tm_pool[0]) if not tm_pool.is_empty() else ""
	_check(not tm_id.is_empty() and not editor._move_buttons.has(tm_id)
		and editor.find_child("ToggleTM", true, false) == null,
		"TM-only moves and the removed TM filter stay out of the move editor.")
	# 简洁配招页只保留选择、装入、保存与取消；不再提供左移、右移和移除。
	_check(editor.find_child("MoveLeft", true, false) == null
		and editor.find_child("MoveRight", true, false) == null
		and editor.find_child("MoveRemove", true, false) == null,
		"Move editor exposes no left, right or remove controls.")
	_check(not editor.has_method("_move_selected_slot") and not editor.has_method("_remove_selected_slot")
		and not editor.has_method("_source_lines"),
		"Move editor drops redundant reorder, remove and learn-source helpers.")
	_check(editor.find_child("TypeFilter", true, false) != null
		and editor.find_child("ToggleTM", true, false) == null
		and editor.find_child("CategoryFilter", true, false) == null
		and editor.find_child("MethodFilter", true, false) == null,
		"Move editor filters only by elemental type.")
	_check(MoveCategoryArt.ICONS.size() == 3
		and MoveCategoryArt.ICON_SIZE == TypeArtProbe.BADGE_SIZE,
		"Move editor maps all Showdown categories to the attribute badge size.")
	var physical_badge: Image = MoveCategoryArt.icon("physical").get_image()
	var fire_badge: Image = TypeArtProbe.badge("fire").get_image()
	var same_rounded_corners := true
	for y in 20:
		for x in 77:
			if not is_equal_approx(physical_badge.get_pixel(x, y).a, fire_badge.get_pixel(x, y).a):
				same_rounded_corners = false
	_check(physical_badge.get_size() == Vector2i(77, 20) and same_rounded_corners,
		"Move category badges use the same rounded corner silhouette as attribute badges.")
	var long_effect := "实时效果按现有试玩版的能力阶级效果接入；前后摇按变化招式基线配置。"
	var wrapped_effect: Array = editor._wrap_effect_lines(long_effect, 326.0, 14)
	_check(wrapped_effect.size() >= 2 and "".join(wrapped_effect) == long_effect,
		"Long move effects wrap into readable lines without losing text.")
	var candidates: Array = []
	for move_id: String in free:
		if not original.has(move_id):
			candidates.append(move_id)
	_check(candidates.size() >= 2, "At least two unequipped free moves are available.")
	var pick := String(candidates[0])
	editor._on_slot_pressed(3)
	editor._on_move_pressed(pick)
	editor._load_selected()
	_check(editor._equipped.size() == 4 and editor._equipped[3] == pick,
		"Selecting a slot and loading a free move replaces that slot.")
	# Duplicate cannot be equipped twice.
	var before_dup: Array = editor._equipped.duplicate()
	editor._on_move_pressed(pick)
	editor._load_selected()
	_check(editor._equipped == before_dup and editor._notice.contains("已经装备"),
		"Equipping an already equipped move is rejected.")
	var custom_after: Array = editor._equipped.duplicate()
	editor._save()
	await process_frame
	_check(wizard._move_editor == null and wizard._members[0].equipped == custom_after,
		"Saving closes editor and updates the member loadout.")
	_check(service.load_draft().draft.members[0].equipped == custom_after,
		"Saved loadout order is persisted in the draft.")
	# Esc: exit replacement target first, discard confirmation second.
	wizard._on_moves_edit_pressed()
	await process_frame
	editor = wizard._move_editor
	editor._on_slot_pressed(1)
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	editor._input(esc)
	_check(editor._target_slot == -1 and wizard._move_editor == editor,
		"First Esc exits replacement slot selection without closing.")
	var before_cancel: Array = wizard._members[0].equipped.duplicate()
	editor._on_slot_pressed(1)
	editor._on_move_pressed(String(candidates[1]))
	editor._load_selected()
	_check(editor._equipped != before_cancel, "Replacement marks the editor dirty.")
	editor._input(esc)
	_check(editor._target_slot == -1 and editor._confirm_layer == null and wizard._move_editor == editor,
		"Esc first exits replacement selection before closing.")
	editor._input(esc)
	_check(editor._confirm_layer != null and wizard._move_editor == editor,
		"Dirty editor asks before discarding on close.")
	editor._input(esc)
	_check(editor._confirm_layer == null, "Esc cancels the discard confirmation first.")
	editor._attempt_close()
	editor._confirm_discard()
	await process_frame
	_check(wizard._move_editor == null and wizard._members[0].equipped == before_cancel,
		"Discarding changes leaves the original four moves untouched.")
	# Member reorder and ability switch carry the whole record.
	wizard._select_preview_runtime(9, false)
	wizard._on_slot_clicked(0)
	wizard._move_active(1)
	await process_frame
	_check(wizard._members[1].species_id == 9 and wizard._members[1].equipped == before_cancel,
		"Moving member carries the whole loadout record.")
	_choose_ability(wizard, false)
	await process_frame
	_check(wizard._members[1].equipped == before_cancel, "Ability changes never reset equipped moves.")
	# Restart restores order, ability and ordered loadout.
	wizard.queue_free()
	await process_frame
	var restarted := await _add_wizard(_fresh_service_keep(service))
	var blastoise_member: Dictionary = restarted._members[1]
	_check(int(blastoise_member.species_id) == 9 and blastoise_member.equipped == before_cancel,
		"Restart restores reordered member and its ordered loadout from draft.")
	# Claim keeps loadout and learned free pool; post-claim edit persists.
	var request := {"character_id": restarted._char_id, "outfit_id": restarted._outfit_id,
		"nickname": restarted._nickname, "members": restarted._members.duplicate(true)}
	var claimed: Dictionary = service.confirm_claim(request, [3])
	_check(bool(claimed.ok), "Claim succeeds with custom loadouts.")
	if bool(claimed.ok):
		var save: Dictionary = claimed.save
		var uid := String(save.party.order[1])
		_check(save.collection[uid].moves.equipped == before_cancel
			and save.collection[uid].moves.learned == Catalog.free_moves(9),
			"Claim writes player order and full free learned list.")
		var edited: Array = [before_cancel[1], before_cancel[0], before_cancel[2]]
		var updated: Dictionary = service.update_member_moves(uid, edited)
		_check(bool(updated.ok) and updated.save.collection[uid].moves.equipped == edited,
			"Post-claim move editing persists by individual UID.")
		_check(not bool(service.update_member_moves(uid, [tm_id]).ok)
			and not bool(service.update_member_moves(uid, []).ok)
			and not bool(service.update_member_moves(uid, [before_cancel[0], before_cancel[0]]).ok)
			and not bool(service.update_member_moves(uid, before_cancel + [before_cancel[0]]).ok),
			"Post-claim editor rejects TM injection, zero moves, duplicates and over four.")
	# Zero/over-four/invalid form direct validation rejects.
	_check(not Catalog.validate_loadout(9, []).ok and not Catalog.validate_loadout(9, free.slice(0, 5)).ok,
		"Catalog rejects zero and five-move loadouts.")
	restarted.queue_free()
	await process_frame
	# Standalone editor: a partial loadout appends into the next empty slot; readonly blocks edits.
	var single := MoveEditor.new()
	root.add_child(single)
	await process_frame
	single.open(9, [free[0]], {})
	await process_frame
	single._on_slot_pressed(0)
	single._on_move_pressed(free[1])
	single._load_selected()
	_check(single._equipped == [free[0], free[1]], "A partial loadout appends into the next empty slot.")
	single._finish(false)
	await process_frame
	var locked_editor := MoveEditor.new()
	root.add_child(locked_editor)
	await process_frame
	locked_editor.open(9, [free[0], free[1]], {"readonly": true})
	await process_frame
	var locked_before: Array = locked_editor._equipped.duplicate()
	locked_editor._on_slot_pressed(0)
	locked_editor._on_move_pressed(free[2])
	locked_editor._load_selected()
	_check(locked_editor._equipped == locked_before and locked_editor._save_button.disabled,
		"Readonly editor blocks slot, load and save actions.")
	locked_editor._finish(false)
	await process_frame


func _fill_legal_team(wizard: Control, ids: Array = [257, 254, 282, 376, 724, 6]) -> void:
	for runtime: int in ids:
		wizard._select_preview_runtime(runtime, false)
		_choose_ability(wizard, true)
		wizard._do_add_selected()


func _check_save_failure_and_report() -> void:
	var service := _fresh_service()
	var wizard := await _add_wizard(service)
	wizard._on_next_pressed()
	await process_frame
	# 草稿写入失败：不前进，不谎称已保存，输入保留。
	service.store.simulate_io_error = true
	wizard._on_nick_changed("测试员")
	wizard._on_next_pressed()
	await process_frame
	_check(wizard._step == 1 and wizard._nickname == "测试员" and wizard._notice.contains("草稿保存失败"),
		"Draft failure keeps step and nickname, and does not claim success.")
	service.store.simulate_io_error = false
	wizard._on_next_pressed()
	await process_frame
	_check(wizard._step == 2, "Retry after draft failure advances normally.")
	_fill_legal_team(wizard)
	_check(wizard._members.size() == 6, "Six members ready before confirm.")
	wizard._open_confirm_modal()
	await process_frame
	# 模拟首次领取写入中断，确认失败弹窗并重试恢复同一笔。
	service.store.fail_at = "after_tmp"
	wizard._submit_claim()
	await process_frame
	_check(wizard._modal_kind == "save_failed" and wizard._report_save.is_empty(), "Interrupted claim shows save failed modal and stays on selection.")
	_check(wizard._members.size() == 6 and not service.store.exists(Service.BATTLE_PATH), "Failed claim keeps inputs and writes no formal save.")
	_check(_focus_name() == "ModalRetry", "Save failed modal defaults focus to retry.")
	wizard._retry_save()
	await process_frame
	await process_frame
	_check(not wizard._report_save.is_empty() and wizard._modal_layer == null, "Retry reuses the same claim and reaches partner report.")
	if wizard._report_save.is_empty():
		wizard.queue_free()
		return
	var save: Dictionary = wizard._report_save
	_check(String(save.trainer.nickname) == "测试员" and String(save.trainer.character_id) == "brendan", "Saved trainer identity matches wizard input.")
	_check(String(save.initial_claim.random_source) == "standard" and String(save.initial_claim.seed).is_valid_int(),
		"Production claim uses non-fixed seed stored as decimal string.")
	_check(save.initial_claim.uid_list.size() == 6 and save.collection.size() == 6, "Partner report owns six independent individuals.")
	_check(wizard._step == 3 and wizard._report_buttons.size() == 6 and wizard._report_enter != null,
		"Report shows six partner rows and a single main action.")
	_check(wizard.find_child("NameEdit", true, false) == null and wizard._grid_buttons.is_empty(),
		"Report cannot return to first-claim selection or equipment.")
	# 逐个切换伙伴，六维必须按各自性格、个体值独立计算，不能套用同一性格。
	var natures := {}
	var all_stats_ok := true
	var all_zero_held := true
	for i in 6:
		var uid := String(save.party.order[i])
		var ind: Dictionary = save.collection[uid]
		natures[String(ind.nature)] = true
		var stats: Array[int] = wizard._report_stats(ind)
		var expected := Training.calculate(Catalog.species_for(int(ind.species_id)).base_stats,
			int(ind.level), ind.ivs, ind.evs, StringName(String(ind.nature)))
		if stats != expected:
			all_stats_ok = false
		if String(ind.held_item) != "":
			all_zero_held = false
		wizard._on_report_row(uid, wizard._report_buttons[i])
		_check(wizard._report_uid == uid and wizard._report_buttons[i].selected, "Clicking partner %d selects its detail." % i)
	_check(all_stats_ok, "Every report panel recomputes from that individual's nature, IVs and EVs.")
	_check(natures.size() >= 2, "Six random natures are not forced to one shared nature.")
	_check(all_zero_held, "Initial held items are all empty.")
	_check(String(service.inspect_startup().state) == "ready" and not service.store.exists(Service.CLAIM_PATH)
		and not service.store.exists(Service.DRAFT_PATH), "Formal save valid, claim and draft cleaned.")
	# 关闭重进：直接为 ready，不再回到自选。
	var reloaded := _fresh_service_keep(service)
	_check(String(reloaded.inspect_startup().state) == "ready", "Restart after claim goes straight to lobby.")
	_check(not bool(reloaded.confirm_claim({"nickname": "重复", "character_id": "red", "outfit_id": "default", "members": []}).ok),
		"Restart cannot submit a second claim.")
	wizard.queue_free()
	await process_frame


func _check_story_and_profile_modes() -> void:
	var service := _fresh_service()
	# 剧情向导：只需两步，不弹出对战自选。
	var story := await _add_wizard(service, "story")
	_check(story._step == 0 and story._char_id == "brendan", "Story identity wizard starts at character selection.")
	story._preview_character("may")
	await process_frame
	story._on_next_pressed()
	await process_frame
	_check(story._step == 1 and story._nickname == "小遥", "Story wizard prefill follows selected protagonist.")
	var received: Array = []
	story.story_identity_confirmed.connect(func(identity: Dictionary): received.append(identity))
	story._on_nick_changed("小遥剧情")
	story._on_next_pressed()
	await process_frame
	_check(received.size() == 1 and String(received[0].nickname) == "小遥剧情"
		and String(received[0].character_id) == "may" and String(received[0].hero_id) == "female",
		"Story wizard completes with identity only and never opens battle team selection.")
	_check(not service.store.exists(Service.BATTLE_PATH), "Story identity does not create or touch battle save.")
	story.queue_free()
	await process_frame
	# 资料编辑：取消无副作用，保存同步新形象与昵称。
	var created: Dictionary = service.confirm_claim({"character_id": "brendan", "outfit_id": "emerald", "nickname": "初始名",
		"members": [
			{"species_id": 257, "form_key": "0", "ability_id": int(Catalog.ability_options(Catalog.species_for(257))[0].id), "ability_slot": "default"},
			{"species_id": 254, "form_key": "0", "ability_id": int(Catalog.ability_options(Catalog.species_for(254))[0].id), "ability_slot": "default"},
			{"species_id": 282, "form_key": "0", "ability_id": int(Catalog.ability_options(Catalog.species_for(282))[0].id), "ability_slot": "default"},
			{"species_id": 376, "form_key": "0", "ability_id": int(Catalog.ability_options(Catalog.species_for(376))[0].id), "ability_slot": "default"},
			{"species_id": 724, "form_key": "0", "ability_id": int(Catalog.ability_options(Catalog.species_for(724))[0].id), "ability_slot": "default"},
			{"species_id": 6, "form_key": "0", "ability_id": int(Catalog.ability_options(Catalog.species_for(6))[0].id), "ability_slot": "default"},
		]})
	_check(bool(created.ok), "Profile-edit fixture save created.")
	var profile := await _add_wizard(service, "profile", {"nickname": "初始名", "character_id": "brendan", "outfit_id": "emerald"})
	_check(profile._step == 0 and profile._nickname == "初始名" and profile._nickname_touched, "Profile edit starts from current identity and nickname.")
	var cancelled := [0]
	profile.cancelled.connect(func(): cancelled[0] += 1)
	profile._preview_character("red")
	await process_frame
	profile._on_back_pressed()
	await process_frame
	_check(cancelled[0] == 1, "Cancelling profile edit returns without saving.")
	var before: Dictionary = service.load_battle().save
	_check(String(before.trainer.nickname) == "初始名" and String(before.trainer.character_id) == "brendan", "Cancelled profile edit has no side effect.")
	profile.queue_free()
	await process_frame
	profile = await _add_wizard(service, "profile", {"nickname": "初始名", "character_id": "brendan", "outfit_id": "emerald"})
	var updated: Array = []
	profile.profile_updated.connect(func(save: Dictionary): updated.append(save))
	profile._preview_character("red")
	await process_frame
	profile._on_next_pressed()
	await process_frame
	_check(profile._step == 1 and profile._controls.has("bottom_back") and profile._controls.has("bottom_cancel")
		and String(profile._controls["bottom_next"].payload.text) == "保存"
		and not profile._controls.has("step_1") and not profile._controls.has("step_back"),
		"Profile nickname step uses Cancel, Back and Save without the step strip.")
	profile._nick_edit.text = "赤红之旅"
	profile._on_nick_changed("赤红之旅")
	profile._on_next_pressed()
	await process_frame
	_check(updated.size() == 1 and String(updated[0].trainer.nickname) == "赤红之旅"
		and String(updated[0].trainer.character_id) == "red" and String(updated[0].trainer.outfit_id) == "default",
		"Profile save persists nickname, character and outfit together.")
	var after: Dictionary = service.load_battle().save
	_check(String(after.initial_claim.transaction_id) == String(before.initial_claim.transaction_id)
		and after.collection.keys().size() == 6, "Profile edit never creates a new claim or changes owned individuals.")
	profile.queue_free()
	await process_frame


func _focus_name() -> String:
	var owner := root.gui_get_focus_owner()
	return String(owner.name) if owner != null else ""


func _send_key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		root.push_input(event)


func _click_at(point: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = point
		event.global_position = point
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(event, true)
		await process_frame


func _wheel_at(point: Vector2, button: MouseButton) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = down
		event.factor = 1.0
		event.position = point
		event.global_position = point
		root.push_input(event, true)
		await process_frame


func _check(condition: bool, message: String) -> bool:
	if not condition:
		failures += 1
		push_error(message)
	return condition

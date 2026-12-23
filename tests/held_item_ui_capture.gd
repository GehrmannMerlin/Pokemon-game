extends SceneTree
## 自由对战携带物三期渲染验收截图：组队界面、全量选择面板、三期提示、战斗 HUD
## （锁招、后台计时、气球破裂、突击背心禁选、自动换人预览、红牌随机提示）。
## Run with a rendering display (no --headless):
##   Godot --path . -s tests/held_item_ui_capture.gd
## Outputs PNGs under docs/自由对战携带物三期验收/截图/.

const Main = preload("res://scenes/playtest/main.tscn")
const HeldItems = preload("res://scripts/playtest/held_items.gd")
const HeldItemRules = preload("res://scripts/playtest/held_item_rules.gd")
const Roster = preload("res://scripts/playtest/roster.gd")
const TypeArt = preload("res://scripts/playtest/type_art.gd")

const OUT_DIR := "res://docs/自由对战携带物三期验收/截图"
const BASE_SIZE := Vector2i(896, 640)

var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures.append(label)
		printerr("CAPTURE CHECK FAIL: ", label)
	print("CAPTURE CHECK %s %s" % ["PASS" if ok else "FAIL", label])


func _out_path(file_name: String) -> String:
	return ProjectSettings.globalize_path(OUT_DIR.path_join(file_name))


func _snap(file_name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path := _out_path(file_name)
	var err := image.save_png(path)
	_check(err == OK, "save " + file_name)
	print("SHOT %s %dx%d" % [file_name, image.get_width(), image.get_height()])


func _team_ids() -> Array[int]:
	return [493, 252, 255, 258, 1, 427]


func _team_items() -> Dictionary:
	return {493: "火球石板", 252: "沙沙岩石", 255: "光之黏土", 258: "文柚果", 1: "广角镜", 427: "力量头带"}


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	root.size = BASE_SIZE
	await process_frame
	await process_frame
	print("ORIGINAL WINDOW %s SCREEN %s" % [root.size, DisplayServer.screen_get_size()])
	await _capture_flow("orig")

	var usable := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	var factor := minf(2.0, minf(float(usable.size.x) * 0.92 / 896.0, float(usable.size.y) * 0.92 / 640.0))
	factor = maxf(factor, 1.0)
	var wide := int(floor(896.0 * factor))
	var high := int(round(float(wide) * 640.0 / 896.0))
	root.size = Vector2i(wide, high)
	await process_frame
	await process_frame
	await process_frame
	print("ENLARGED WINDOW %s USABLE %s" % [root.size, usable.size])
	await _capture_flow("large")

	await create_timer(0.2).timeout
	if _failures.is_empty():
		print("HELD ITEM UI CAPTURE: done, failures=0")
	else:
		printerr("HELD ITEM UI CAPTURE: failures=%d %s" % [_failures.size(), str(_failures)])
	quit(0 if _failures.is_empty() else 1)


func _capture_flow(tag: String) -> void:
	await _capture_team_and_picker(tag)
	await _capture_phase3_team_hints(tag)
	await _capture_old_battle(tag)
	await _capture_phase3_battle(tag)


func _capture_team_and_picker(tag: String) -> void:
	var main = Main.instantiate()
	main.allow_launcher_return = true
	root.add_child(main)
	await process_frame
	await process_frame
	var menu = main.current_view
	menu.set_team(_team_ids(), _team_items())
	menu.select_fighter(493)
	await process_frame
	await process_frame
	_check(menu.weather_items.get(493) == "火球石板", "Arceus plate in team")
	_check(menu._types_holder.get_child(0).texture == TypeArt.badge("fire"),
		"Arceus stage fire badge")
	await _snap("%s_01_selection_team_items.png" % tag)

	# 全列表：从阿尔宙斯的石板上移开焦点，回到列表顶部
	menu._open_held_picker(0)
	await process_frame
	await process_frame
	var picker = menu._held_picker
	_check(picker != null and picker.is_active(), "picker opened")
	var all_ids: Array[String] = HeldItems.all_ids()
	picker._select_preview(all_ids[0])
	await process_frame
	picker._scroll.scroll_vertical = 0
	picker._grid_buttons[all_ids[0]].grab_focus()
	await process_frame
	var visible_ids: Array[String] = picker.filtered_ids()
	visible_ids.sort()
	var expected_ids := all_ids.duplicate()
	expected_ids.sort()
	_check(visible_ids == expected_ids, "all list matches %d registered items" % all_ids.size())
	await _snap("%s_02_picker_all.png" % tag)

	picker._scroll.scroll_vertical = 100000
	picker._select_preview(all_ids[all_ids.size() - 1])
	await process_frame
	await process_frame
	_check(picker.preview_id() == "lansatberry", "bottom of the list reaches the last phase-four item")
	await _snap("%s_03_picker_all_bottom.png" % tag)

	# 搜索有结果
	picker._search_edit.text = "讲究"
	picker._search_edit.text_changed.emit("讲究")
	await process_frame
	await process_frame
	var found: Array[String] = picker.filtered_ids()
	_check(found.has("choiceband") and found.has("choicescarf") and found.has("choicespecs"), "choice search results")
	if not found.is_empty():
		picker._select_preview(found[0])
		picker._scroll.scroll_vertical = 0
		picker._grid_buttons[found[0]].grab_focus()
	await process_frame
	await process_frame
	await _snap("%s_04_picker_search.png" % tag)

	# 搜索零结果
	picker._search_edit.text = "没有这种道具zzz"
	picker._search_edit.text_changed.emit("没有这种道具zzz")
	await process_frame
	await process_frame
	_check(picker.filtered_ids().is_empty() and picker._empty_box.visible, "empty search state")
	await _snap("%s_05_picker_search_empty.png" % tag)

	picker._clear_filters()
	picker._select_preview("micleberry")
	await _snap("%s_29_picker_micle.png" % tag)
	# 树果减伤子类、中文属性搜索和专属道具适用范围提示
	picker._clear_filters()
	await process_frame
	picker._tab_buttons["berry"].pressed.emit()
	picker._berry_filter_buttons["reduction"].pressed.emit()
	await process_frame
	await process_frame
	_check(picker.filtered_ids().size() == 18 and picker._berry_subcategory == "reduction", "berry reduction filter has 18 items")
	picker._select_preview(picker.filtered_ids()[0])
	picker._scroll.scroll_vertical = 0
	await process_frame
	await _snap("%s_06_picker_berry_reduction.png" % tag)
	picker._clear_filters()
	await process_frame
	picker._search_edit.text = "水"
	picker._search_edit.text_changed.emit("水")
	await process_frame
	await process_frame
	for water_item: String in ["absorbbulb", "luminousmoss", "passhoberry"]:
		_check(picker.filtered_ids().has(water_item), "water search result " + water_item)
	await _snap("%s_07_picker_water_search.png" % tag)
	picker._clear_filters()
	await process_frame
	picker._tab_buttons["exclusive"].pressed.emit()
	await process_frame
	var restricted_id := _first_incompatible_exclusive(493)
	_check(not restricted_id.is_empty(), "exclusive species restriction available")
	if not restricted_id.is_empty():
		picker._select_preview(restricted_id)
		await process_frame
		_check(picker._ability_hint.text.contains("当前持有者无法获得此加成"), "exclusive mismatch hint visible")
	await _snap("%s_08_picker_exclusive_notice.png" % tag)
	picker._cancel()
	await process_frame
	menu.team_abilities[427] = 103
	menu._refresh_team()
	menu._open_held_picker(5)
	await process_frame
	_check(picker._ability_hint.text.contains("笨拙失效"), "Klutz hint visible")
	await _snap("%s_09_picker_klutz_notice.png" % tag)
	picker._cancel()

	# 阿尔宙斯：石板分类中预览妖精石板，当前仍装备火球石板
	menu._open_held_picker(0)
	await process_frame
	picker._clear_filters()
	await process_frame
	picker._tab_buttons["plate"].pressed.emit()
	await process_frame
	await process_frame
	_check(picker.filtered_ids().size() == _ids_for_category("plate").size(), "plate tab follows registry")
	var pixie: Button = picker._grid_buttons.get("pixieplate")
	_check(pixie != null, "pixie plate cell")
	if pixie != null:
		pixie.grab_focus()
		pixie.pressed.emit()
		await process_frame
		picker._scroll.ensure_control_visible(pixie)
	await process_frame
	await process_frame
	_check(picker.equipped_id() == "flameplate" and picker.preview_id() == "pixieplate",
		"Arceus previews pixie over flame")
	await _snap("%s_10_picker_arceus_plate_preview.png" % tag)
	picker._grid_buttons["flameplate"].pressed.emit()
	await process_frame
	picker._confirm()
	await process_frame
	await process_frame
	_check(menu.weather_items.get(493) == "火球石板", "Arceus keeps flame plate")
	_check(menu._types_holder.get_child(0).texture == TypeArt.badge("fire"),
		"Arceus badge stays fire after picker")
	main.queue_free()
	await process_frame
	await process_frame


func _capture_phase3_team_hints(tag: String) -> void:
	var main = Main.instantiate()
	main.allow_launcher_return = true
	root.add_child(main)
	await process_frame
	await process_frame
	var menu = main.current_view
	var hint_ids: Array[int] = [266, 493, 254, 255, 258, 25]
	menu.set_team(hint_ids, {266: "突击背心", 493: "逃脱按键", 254: "红牌"}, {})
	await process_frame
	menu.select_fighter(266)
	await process_frame
	await process_frame
	_check(menu._team_hint_label.visible and menu._team_hint_label.text.contains("全部配招为变化技")
		and menu._team_hint_label.text.contains("只能挣扎"),
		"selection warns all-status member holding Assault Vest")
	await _snap("%s_17_selection_assault_vest_warning.png" % tag)

	menu._open_held_picker(0)
	await process_frame
	var picker = menu._held_picker
	picker._search_edit.text = "突击背心"
	picker._search_edit.text_changed.emit("突击背心")
	picker._select_preview("assaultvest")
	await process_frame
	await process_frame
	if picker._grid_buttons.has("assaultvest"):
		picker._grid_buttons["assaultvest"].grab_focus()
	await process_frame
	_check(picker._ability_hint.text.contains("全部配招为变化技") and picker._ability_hint.text.contains("只能挣扎"),
		"picker preview warns Assault Vest would leave only Struggle")
	await _snap("%s_18_picker_assault_vest_warning.png" % tag)
	picker._cancel()
	await process_frame

	menu.select_fighter(493)
	await process_frame
	await process_frame
	_check(menu._team_hint_label.visible and menu._team_hint_label.text.contains("自动换人")
		and menu._team_hint_label.text.contains(str(Roster.get_species(254).get("name", ""))),
		"selection previews the next automatic switch member")
	await _snap("%s_19_selection_eject_preview.png" % tag)

	menu._open_held_picker(1)
	await process_frame
	picker = menu._held_picker
	picker._search_edit.text = "逃脱按键"
	picker._search_edit.text_changed.emit("逃脱按键")
	picker._select_preview("ejectbutton")
	await process_frame
	await process_frame
	if picker._grid_buttons.has("ejectbutton"):
		picker._grid_buttons["ejectbutton"].grab_focus()
	await process_frame
	_check(picker._ability_hint.text.contains("自动换人")
		and picker._ability_hint.text.contains(str(Roster.get_species(254).get("name", ""))),
		"picker previews the next automatic switch member")
	await _snap("%s_20_picker_eject_preview.png" % tag)

	picker._clear_filters()
	await process_frame
	picker._select_preview("redcard")
	await process_frame
	await process_frame
	if picker._grid_buttons.has("redcard"):
		picker._grid_buttons["redcard"].grab_focus()
	await process_frame
	_check(picker._ability_hint.text.contains("随机") and not picker._ability_hint.text.contains("下一名"),
		"picker shows Red Card random hint without a fixed target")
	await _snap("%s_21_picker_redcard_hint.png" % tag)
	picker._cancel()
	await process_frame
	main.queue_free()
	await process_frame
	await process_frame


func _capture_old_battle(tag: String) -> void:
	var main = Main.instantiate()
	main.allow_launcher_return = true
	root.add_child(main)
	await process_frame
	await process_frame
	var menu = main.current_view
	menu.set_team(_team_ids(), _team_items())
	await process_frame
	menu._confirm_team()
	await process_frame
	await process_frame
	await process_frame
	var battle = main.current_view
	_check(battle != null and battle.player != null, "battle started")
	battle.set_physics_process(false)
	battle.finish_entrance()
	battle.ai_attack_pause = 999999
	await process_frame
	battle.advance(Vector2.ZERO, false, [])
	await process_frame
	await process_frame
	_check(battle.player.held_item == "火球石板", "battle player carries flame plate")
	await _snap("%s_11_battle_hud.png" % tag)

	# Sitrus Berry changes only the active battle copy
	battle._switch_party_member(0, 3, Vector2(320, 520))
	await process_frame
	var berry_holder = battle.player
	var berry_max_hp: int = berry_holder.panel[0]
	berry_holder.hp = floori(berry_max_hp / 2.0)
	battle.hud.refresh()
	_check(berry_holder.held_item == "文柚果" and berry_holder.hp == floori(berry_max_hp / 2.0),
		"berry holder before trigger")
	await _snap("%s_12_battle_berry_before.png" % tag)
	battle._tick_conditions()
	battle.hud.refresh()
	await process_frame
	await process_frame
	_check(berry_holder.held_item.is_empty(), "berry consumed in battle copy")
	_check(main.player_items.get(258) == "文柚果", "loadout remains configured after berry consumption")
	await _snap("%s_13_battle_berry_after.png" % tag)

	# Light Clay extended screens
	battle._switch_party_member(0, 2, Vector2(320, 520))
	await process_frame
	battle.ai_attack_pause = 999999
	_check(battle.player.held_item == "光之黏土", "Light Clay holder active")
	var walls: Array[Dictionary] = []
	battle._release_status(battle.player, battle.enemy, Roster.get_move("light_screen").duplicate(), walls)
	await process_frame
	_check(int(battle._screens[0].get("光墙", 0)) == 4800, "Light Clay screen is 4800 frames")
	_check(int(battle._screen_totals[0].get("光墙", 0)) == 4800, "Light Clay screen total 4800")
	battle.frame_number = 30
	battle._screens[0]["光墙"] = 4771
	battle.advance(Vector2.ZERO, false, [])
	await process_frame
	await process_frame
	_check(int(battle.support_badges(battle.player).get("光墙", 0)) == 4770, "screen ticking at start")
	await _snap("%s_14_barrier_extended_start.png" % tag)

	battle.feedback_texts.clear()
	battle.frame_number = 3620
	battle._screens[0]["光墙"] = 1201
	battle._screen_totals[0]["光墙"] = 4800
	battle._status_screen_hit[0] = 3614
	battle.advance(Vector2.ZERO, false, [])
	await process_frame
	await process_frame
	_check(int(battle._screens[0]["光墙"]) == 1200, "screen remains after 50s")
	_check(int(battle.support_badges(battle.player).get("光墙", 0)) == 1200, "badge shows remaining 20s")
	await _snap("%s_15_barrier_extended_late.png" % tag)

	battle.rematch_requested.emit()
	await process_frame
	await process_frame
	var rematch = main.current_view
	rematch.set_physics_process(false)
	rematch.finish_entrance()
	rematch.ai_attack_pause = 999999
	await process_frame
	rematch.advance(Vector2.ZERO, false, [])
	await process_frame
	await process_frame
	_check(rematch.player_party[3].held_item == "文柚果", "rematch restores consumed berry")
	_check(rematch.player_party[0].held_item == "火球石板", "rematch keeps other slot item")
	await _snap("%s_16_rematch_items_restored.png" % tag)
	main.queue_free()
	await process_frame
	await process_frame


func _capture_phase3_battle(tag: String) -> void:
	var main = Main.instantiate()
	main.allow_launcher_return = true
	root.add_child(main)
	await process_frame
	await process_frame
	var menu = main.current_view
	var hud_ids: Array[int] = [254, 258, 493, 272, 252, 4]
	var hud_items := {
		254: "讲究围巾", 258: "吃剩的东西", 493: "气球", 272: "突击背心",
		252: "逃脱按键", 4: "红牌",
	}
	menu.set_team(hud_ids, hud_items, {})
	await process_frame
	menu._confirm_team()
	await process_frame
	await process_frame
	await process_frame
	var battle = main.current_view
	_check(battle != null and battle.player != null, "phase-three battle started")
	battle.set_physics_process(false)
	battle.finish_entrance()
	battle.ai_attack_pause = 999999
	await process_frame
	battle.enemy.fail_left = 99999
	battle.enemy.cooldowns.fill(99999)

	# 讲究围巾：真实释放一次近身招式后锁招
	battle.player.position = Vector2(385, 480)
	battle.enemy.position = Vector2(420, 480)
	battle.player.facing = Vector2.RIGHT
	battle.enemy.facing = Vector2.LEFT
	battle._update_effective_speed(battle.player)
	var locked := false
	for i in 90:
		battle.advance(Vector2.ZERO, false, [0] if i == 0 else [], Vector2.ZERO, [])
		if String(battle.player.choice_lock_move) != "" and battle.player.action_slot < 0:
			locked = true
			break
	await process_frame
	battle.hud.refresh()
	await process_frame
	await process_frame
	_check(locked and battle.player.held_item == "讲究围巾"
		and battle.player.choice_lock_slot >= 0,
		"choice scarf lock remains active")
	_check(battle.hud.skill_buttons[1].disabled and not battle.hud.skill_buttons[0].disabled,
		"non-locked skill slots are disabled in rendered HUD state")
	await _snap("%s_22_battle_choice_lock.png" % tag)

	var locked_slot: int = battle.player.choice_lock_slot
	var remaining: int = battle.player.pp_left[locked_slot]
	battle.player.pp_left[locked_slot] = 0
	battle.hud.refresh()
	_check(battle.hud._showing_struggle and not battle.player.needs_struggle(), "item-limited Struggle with other PP left")
	await _snap("%s_28_battle_choice_struggle.png" % tag)
	battle.player.pp_left[locked_slot] = remaining
	# 吃剩的东西：后台计时
	battle._switch_party_member(0, 1, Vector2(320, 520))
	await process_frame
	for i in 150:
		battle.advance(Vector2.ZERO, false, [])
	await process_frame
	battle.hud.refresh()
	await process_frame
	_check(battle.player.held_item == "吃剩的东西" and battle.player.item_clock > 0
		and not battle.hud.has_method("_draw_item_footer"), "leftovers state without item strip")
	await _snap("%s_23_battle_hidden_timer.png" % tag)

	# 气球破裂
	battle._switch_party_member(0, 2, Vector2(320, 520))
	await process_frame
	var balloon_holder = battle.player
	_check(balloon_holder.held_item == "气球", "balloon holder active")
	battle._maybe_pop_air_balloon(balloon_holder, battle.enemy,
		{"name": "撞击", "type": "normal", "category": "physical", "power": 40}, {"cast": {}})
	battle.hud.refresh()
	await process_frame
	_check(balloon_holder.held_item.is_empty() and balloon_holder.balloon_popped
		and not battle.hud.has_method("_draw_item_footer"), "balloon state without item strip")
	await _snap("%s_24_battle_balloon_popped.png" % tag)
	battle.feedback_texts.clear()

	# 突击背心：变化技显示禁选
	battle._switch_party_member(0, 3, Vector2(320, 520))
	await process_frame
	battle.hud.refresh()
	await process_frame
	var vest_holder = battle.player
	_check(vest_holder.held_item == "突击背心" and vest_holder.moves[0].category == "status" and battle.hud.skill_buttons[0].disabled
		and not battle.hud.has_method("_draw_item_footer"), "vest state without item strip")
	await _snap("%s_25_battle_assault_vest_disabled.png" % tag)

	# 逃脱按键：不预告换人
	battle._switch_party_member(0, 4, Vector2(320, 520))
	await process_frame
	battle.hud.refresh()
	await process_frame
	_check(battle.player.held_item == "逃脱按键"
		and not battle.hud.has_method("_draw_item_footer"), "eject state without item strip")
	await _snap("%s_26_battle_eject_button.png" % tag)

	# 红牌：无常驻提示
	battle._switch_party_member(0, 5, Vector2(320, 520))
	await process_frame
	battle.hud.refresh()
	await process_frame
	_check(battle.player.held_item == "红牌"
		and not battle.hud.has_method("_draw_item_footer"), "red state without item strip")
	await _snap("%s_27_battle_red_card.png" % tag)

	main.queue_free()
	await process_frame
	await process_frame


func _first_incompatible_exclusive(holder_id: int) -> String:
	var species := Roster.get_species(holder_id)
	for id in HeldItems.all_ids():
		var info := HeldItems.entry(id)
		if String(info.get("category", "")) != "exclusive":
			continue
		var result: Dictionary = HeldItemRules.species_eligible({"species": species}, info)
		if not bool(result.get("eligible", true)):
			return id
	return ""


func _ids_for_category(category: String) -> Array[String]:
	var ids: Array[String] = []
	for id in HeldItems.all_ids():
		if String(HeldItems.entry(id).get("category", "")) == category:
			ids.append(id)
	return ids

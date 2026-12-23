extends SceneTree
## 携带道具选择面板与组队链路：注册表道具可选、分类/搜索交集、预览与确认分离、
## 取消/Esc/关闭不修改、卸下、阿尔宙斯预览、特性失效提示、键鼠操作、
## 防串位、带入战斗、消耗后编队与重赛恢复。
const Main = preload("res://scenes/playtest/main.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
const HeldItems = preload("res://scripts/playtest/held_items.gd")
const Abilities = preload("res://scripts/playtest/ability_registry.gd")
const HeldItemRules = preload("res://scripts/playtest/held_item_rules.gd")
const TypeArt = preload("res://scripts/playtest/type_art.gd")

var checks := 0
var fails := 0
var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		failures.append(label)
		printerr("FAIL: ", label)


func _run() -> void:
	var main := Main.instantiate()
	main.allow_launcher_return = true
	root.add_child(main)
	await process_frame
	var menu = main.current_view
	var ids: Array[int] = [493, 252, 255, 258, 25, 427]
	menu.set_team(ids)
	var picker = menu._held_picker
	_check(picker != null and not picker.visible, "picker starts hidden")

	# 右键菜单保留特性选项，携带道具合并为一个入口
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	click.position = menu._team_buttons[0].get_global_transform_with_canvas() * (menu._team_buttons[0].size / 2.0)
	root.push_input(click, true)
	await process_frame
	_check(menu._rock_menu.item_count >= 2, "context menu populated")
	var ability_ids: Array[int] = []
	var held_item_entry_id := -1
	for i in menu._rock_menu.item_count:
		var item_id: int = menu._rock_menu.get_item_id(i)
		if menu._rock_menu.get_item_text(i).contains("携带道具"):
			held_item_entry_id = item_id
		if item_id >= menu.ABILITY_OFFSET:
			ability_ids.append(item_id - menu.ABILITY_OFFSET)
	_check(held_item_entry_id >= 0, "held-item entry found by label")
	_check(ability_ids.has(121), "ability choices kept")
	if held_item_entry_id >= 0:
		menu._rock_menu.id_pressed.emit(held_item_entry_id)
		await process_frame
		_check(picker.is_active(), "context menu opens item picker")
		picker._cancel()
	menu._rock_menu.hide()
	click.pressed = false
	root.push_input(click, true)
	await process_frame

	# 非阿尔宙斯成员同样能打开面板
	menu._open_held_picker(4)
	await process_frame
	_check(picker.is_active() and picker.holder_id == 25, "open picker for non-Arceus member")
	_check(picker._species_text.text == Roster.get_species(25).name, "species name shown")
	_check(picker._equipped_label.text.contains("未携带") and picker._preview_label.text.contains("未携带"), "initial equipped/preview empty")

	# 注册表中的每一项都可选且有本地图标
	var all_ids: Array[String] = HeldItems.all_ids()
	var item_count := all_ids.size()
	var unique_ids: Dictionary = {}
	for id in all_ids:
		unique_ids[id] = true
	_check(item_count == 159, "registry has 159 selectable items")
	_check(unique_ids.size() == item_count, "registry item IDs are unique")
	_check(picker.filtered_ids().size() == item_count, "all registry items listed")
	_check(picker._grid_buttons.size() == item_count, "one grid cell per registry item")
	var icon_ok := true
	for id in all_ids:
		var cell = picker._grid_buttons.get(id)
		if cell == null or not cell.visible or HeldItems.icon(id) == null or HeldItems.icon(id).get_size() != Vector2(24, 24):
			icon_ok = false
	_check(icon_ok, "every registered item has a visible cell with 24x24 icon")
	_check(picker._detail_icon.texture == null and picker._detail_name.text == "不携带", "empty preview detail")

	# 分类计数来自注册表；标签和筛选不依赖固定分类数或菜单下标。
	var tab_texts := {}
	for category: String in picker._tab_buttons:
		tab_texts[category] = (picker._tab_buttons[category] as Button).text
	var expected_counts := _category_counts()
	_check(picker._tab_buttons.has("exclusive"), "exclusive category is available")
	_check(picker._tab_buttons.size() == HeldItems.CATEGORY_ORDER.size(), "tabs follow registered categories")
	for category: String in HeldItems.CATEGORY_ORDER:
		_check(tab_texts.has(category) and tab_texts[category] == "%s %d" % [HeldItems.CATEGORY_LABELS[category], expected_counts[category]],
			"category tab count from registry " + category)
		if category == "all":
			continue
		picker._tab_buttons[category].pressed.emit()
		await process_frame
		_check(picker.current_category() == category and _same_ids(picker.filtered_ids(), _ids_for_category(category)),
			"category filter " + category)
		_check(picker._tab_buttons[category].button_pressed and picker._tab_buttons.values().filter(func(btn): return btn.button_pressed).size() == 1, "only active tab marked pressed " + category)
	picker._tab_buttons["all"].pressed.emit()
	await process_frame
	_check(picker.filtered_ids().size() == item_count, "back to all items")

	# 搜索：中文、英文大小写、ID、属性、效果关键词，和分类取交集
	_search(picker, "火")
	_check(picker.filtered_ids().has("charcoal") and picker.filtered_ids().has("flameplate"), "search Chinese fire " + str(picker.filtered_ids()))
	_search(picker, "  CHarCoAl  ")
	_check(_same_ids(picker.filtered_ids(), ["charcoal"]), "search English case/trim")
	_search(picker, "flameplate")
	_check(_same_ids(picker.filtered_ids(), ["flameplate"]), "search by id")
	_search(picker, "物理")
	_check(picker.filtered_ids().has("muscleband"), "search effect keyword physical")
	_search(picker, "命中率")
	_check(picker.filtered_ids().has("widelens"), "search accuracy keyword")
	_search(picker, "讲究")
	for choice_id: String in ["choiceband", "choicescarf", "choicespecs"]:
		_check(picker.filtered_ids().has(choice_id), "search choice keyword includes " + choice_id)
	_search(picker, "气球")
	_check(picker.filtered_ids().has("airballoon"), "search phase-three item by Chinese name")
	_search(picker, "紧缠钩爪")
	_check(_same_ids(picker.filtered_ids(), ["gripclaw"]), "search Grip Claw by name")
	_search(picker, "锐利之爪")
	_check(_same_ids(picker.filtered_ids(), ["razorclaw"]), "search Razor Claw by name")
	_search(picker, "焦点镜")
	_check(_same_ids(picker.filtered_ids(), ["scopelens"]), "search Scope Lens by name")
	_search(picker, "兰萨果")
	_check(_same_ids(picker.filtered_ids(), ["lansatberry"]), "search Lansat Berry by name")
	_search(picker, "")
	_search(picker, "屏障")
	_check(picker.filtered_ids().has("lightclay"), "search screens keyword")
	_search(picker, "沙暴")
	_check(picker.filtered_ids().has("smoothrock"), "search weather keyword")
	_search(picker, "妖精")
	_check(picker.filtered_ids().has("fairyfeather") and picker.filtered_ids().has("pixieplate"), "search fairy type")
	_search(picker, "麻痹")
	_check(picker.filtered_ids().has("cheriberry"), "search status term")
	_search(picker, "paralysis")
	_check(picker.filtered_ids().has("cheriberry"), "search English status term")
	_search(picker, "水")
	for water_item: String in ["absorbbulb", "luminousmoss", "passhoberry"]:
		_check(not HeldItems.entry(water_item).is_empty() and picker.filtered_ids().has(water_item), "water search includes " + water_item)
	_search(picker, "")
	picker._tab_buttons["weather"].pressed.emit()
	await process_frame
	_search(picker, "沙沙岩石")
	_check(_same_ids(picker.filtered_ids(), ["smoothrock"]), "category and search intersection")
	_search(picker, "zzz不存在")
	_check(picker.filtered_ids().is_empty() and picker._empty_box.visible and not picker._scroll.visible, "zero result state")
	_check(picker._empty_label.text.begins_with("没有找到"), "zero result hint")

	# 无结果时的清空筛选
	picker._empty_clear_button.pressed.emit()
	await process_frame
	_check(picker.current_category() == "all" and picker.filtered_ids().size() == item_count and not picker._empty_box.visible and picker._scroll.visible,
		"empty-state clear resets filters")
	_check(picker._search_edit.text == "" and picker._clear_button.disabled, "clear resets search field")
	_search(picker, "磁铁")
	_check(not picker._clear_button.disabled, "clear button enabled with query")
	picker._clear_button.pressed.emit()
	await process_frame
	_check(picker._search_edit.text == "" and picker.filtered_ids().size() == item_count, "clear search button")
	_search(picker, "物理")
	picker._tab_buttons["plate"].pressed.emit()
	await process_frame
	_check(picker.filtered_ids().is_empty(), "type/damage keyword does not leak into plates")
	picker._clear_button.pressed.emit()
	picker._tab_buttons["all"].pressed.emit()
	await process_frame

	# 树果筛选由每条树果注册记录的 subcategory 驱动。
	picker._tab_buttons["berry"].pressed.emit()
	await process_frame
	_check(picker._berry_filter_row.visible, "berry subcategory row is visible")
	var berry_subcategory_counts := _berry_subcategory_counts()
	for subcategory: String in picker.BERRY_SUBCATEGORIES:
		var filter_button: Button = picker._berry_filter_buttons.get(subcategory)
		_check(filter_button != null and filter_button.text == "%s %d" % [picker.BERRY_SUBCATEGORY_LABELS[subcategory], berry_subcategory_counts[subcategory]],
			"berry filter count from registry " + subcategory)
		if filter_button == null:
			continue
		filter_button.pressed.emit()
		await process_frame
		_check(picker.current_category() == "berry" and picker._berry_subcategory == subcategory
			and _same_ids(picker.filtered_ids(), _ids_for_category("berry", subcategory))
			and picker._berry_filter_buttons.values().filter(func(btn): return btn.button_pressed).size() == 1,
			"berry subcategory filter " + subcategory)
	_check(berry_subcategory_counts.get("status", 0) > 0 and berry_subcategory_counts.get("recovery", 0) > 0
		and berry_subcategory_counts.get("boost", 0) > 0 and berry_subcategory_counts.get("reduction", 0) == 18
		and berry_subcategory_counts.get("retaliation", 0) == 2,
		"registry covers all five berry subcategories")
	picker._clear_filters()
	await process_frame

	for item_id in HeldItems.all_ids():
		picker._select_preview(item_id)
		var desc = picker._detail_desc
		_check(desc.get_line_count() <= 4, "description fits above equipment labels " + item_id)
	# 点击只预览，确认才写入；取消不改
	picker._grid_buttons["flameplate"].pressed.emit()
	await process_frame
	_check(picker.preview_id() == "flameplate" and not menu.weather_items.has(25), "click previews only")
	_check(picker._detail_name.text == "火球石板" and picker._detail_meta.text.contains("火")
		and picker._detail_desc.text == HeldItems.entry("flameplate").description, "detail shows name/type/description")
	_check(picker._detail_icon.texture == HeldItems.icon("flameplate"), "detail icon")
	_check(picker._detail_icon.size == Vector2(72, 72), "detail icon 72x72 (3x integer)")
	_check(picker._equipped_label.text.contains("未携带") and picker._preview_label.text.contains("火球石板"), "equipped vs preview states")
	picker._select_preview("sitrusberry")
	_check(picker._ability_hint.visible and picker._ability_hint.text.contains("尚未触发"), "consumable item says not triggered yet")
	var restricted_id := _first_incompatible_exclusive(25)
	_check(not restricted_id.is_empty(), "registry has species-restricted exclusive item")
	if not restricted_id.is_empty():
		picker._select_preview(restricted_id)
		_check(picker.preview_id() == restricted_id, "species-restricted item remains selectable")
		_check(picker._ability_hint.text.contains("当前持有者无法获得此加成"), "species mismatch explains unavailable bonus")
		var restricted_info := HeldItems.entry(restricted_id)
		var species_result: Dictionary = HeldItemRules.species_eligible({"species": Roster.get_species(25)}, restricted_info)
		var restriction_reason := String(species_result.get("reason", ""))
		_check(not restriction_reason.is_empty() and picker._ability_hint.text.contains(restriction_reason),
			"species mismatch includes the rule's specific reason")
	picker._cancel_button.pressed.emit()
	await process_frame
	_check(not picker.is_active() and not picker.visible and not menu.weather_items.has(25), "cancel discards preview")

	# Esc 与关闭不修改
	menu._open_held_picker(4)
	await process_frame
	picker._grid_buttons["magnet"].pressed.emit()
	await process_frame
	_check(picker.preview_id() == "magnet", "second preview")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	root.push_input(esc, true)
	await process_frame
	_check(not picker.is_active() and not menu.weather_items.has(25), "Esc cancels without writing")
	menu._open_held_picker(4)
	await process_frame
	picker._select_preview("magnet")
	picker._close_button.pressed.emit()
	await process_frame
	_check(not picker.is_active() and not menu.weather_items.has(25), "close button cancels without writing")

	# 确认写入并回显队伍槽图标/tooltip
	menu._open_held_picker(4)
	await process_frame
	_check(picker.preview_id() == "", "reopen resets draft to equipped")
	picker._grid_buttons["charcoal"].pressed.emit()
	picker._confirm_button.pressed.emit()
	await process_frame
	_check(not picker.is_active() and menu.weather_items.get(25) == "木炭", "confirm writes canonical name")
	var pikachu_button: Button = menu._team_buttons[4]
	var pikachu_item: Button = menu._item_buttons[4]
	_check(pikachu_item.visible and pikachu_item.icon != null, "party slot shows held item icon")
	_check(pikachu_item.icon.resource_path.ends_with("charcoal.png"), "slot icon points to charcoal")
	_check(pikachu_button.tooltip_text.contains("木炭") and pikachu_button.tooltip_text.contains("威力提高"), "slot tooltip shows item name and description")
	_check(pikachu_item.tooltip_text.contains("木炭") and pikachu_item.tooltip_text.contains("威力提高"), "item icon tooltip")
	_check(not menu._item_buttons[1].visible and menu._item_buttons[1].icon == null, "other members unaffected")

	# 六个队员独立选择
	var plan := {"493": "flameplate", "252": "sitrusberry", "255": "charcoal", "258": "mysticwater", "427": "widelens"}
	for slot in [0, 1, 2, 3, 5]:
		var holder: int = ids[slot]
		menu._open_held_picker(slot)
		await process_frame
		_check(picker.equipped_id() == ("charcoal" if holder == 25 else ""), "holder binding before select %d" % holder)
		var chosen: String = plan.get(str(holder), "")
		picker._grid_buttons[chosen].pressed.emit()
		picker._confirm_button.pressed.emit()
		await process_frame
		_check(menu.weather_items.get(holder) == HeldItems.canonical_name(chosen), "independent item " + chosen)
		_check(menu._item_buttons[slot].visible and menu._item_buttons[slot].icon != null, "slot icon " + chosen)
	_check(menu.weather_items.size() == 6, "six independent items")

	# 阿尔宙斯石板：确认后同步预览属性，卸下还原
	menu.select_fighter(493)
	await process_frame
	_check(menu._types_holder.get_child(0).texture == TypeArt.badge("fire"), "Arceus preview follows confirmed plate")
	menu._open_held_picker(0)
	await process_frame
	_check(picker.equipped_id() == "flameplate" and picker.preview_id() == "flameplate", "Arceus picker shows equipped plate")
	picker._grid_buttons["splashplate"].pressed.emit()
	await process_frame
	_check(menu._types_holder.get_child(0).texture == TypeArt.badge("fire"), "unconfirmed plate does not change stage preview")
	picker._confirm_button.pressed.emit()
	await process_frame
	_check(menu.weather_items.get(493) == "水滴石板" and menu._types_holder.get_child(0).texture == TypeArt.badge("water"), "confirmed water plate updates badge")
	menu._open_held_picker(0)
	await process_frame
	picker._unequip_button.pressed.emit()
	await process_frame
	_check(picker.preview_id() == "" and picker._preview_label.text.contains("未携带") and menu.weather_items.get(493) == "水滴石板", "unequip previews empty first")
	picker._confirm_button.pressed.emit()
	await process_frame
	_check(not menu.weather_items.has(493) and menu._types_holder.get_child(0).texture == TypeArt.badge("normal"), "confirm unequip restores Normal")
	_check(not menu._item_buttons[0].visible, "slot icon hidden after unequip")
	# 还原石板，供后续带入战斗
	menu._open_held_picker(0)
	await process_frame
	picker._grid_buttons["flameplate"].pressed.emit()
	picker._confirm_button.pressed.emit()
	await process_frame
	_check(menu.weather_items.get(493) == "火球石板", "re-equip fire plate")
	_check(menu._types_holder.get_child(0).texture == TypeArt.badge("fire"), "badge fire again")

	# 普通成员携带石板，不影响阿尔宙斯预览
	menu._open_held_picker(2)
	await process_frame
	picker._grid_buttons["splashplate"].pressed.emit()
	picker._confirm_button.pressed.emit()
	await process_frame
	_check(menu.weather_items.get(255) == "水滴石板" and menu.weather_items.get(493) == "火球石板", "non-Arceus can hold plate")
	_check(menu._types_holder.get_child(0).texture == TypeArt.badge("fire"), "Arceus preview untouched")
	# 改回木炭，保留水滴石板给火稚鸡以测试编队
	menu._open_held_picker(2)
	await process_frame
	picker._grid_buttons["charcoal"].pressed.emit()
	picker._confirm_button.pressed.emit()
	await process_frame

	# 特性选择与笨拙提示
	click.pressed = true
	root.push_input(click, true)
	await process_frame
	menu._open_rock_menu(click, 5)
	await process_frame
	menu._rock_menu.id_pressed.emit(menu.ABILITY_OFFSET + 103)
	await process_frame
	_check(menu.team_abilities.get(427) == 103, "ability selection kept in context menu")
	menu._open_held_picker(5)
	await process_frame
	_check(picker._ability_hint.visible and picker._ability_hint.text.contains("笨拙失效"), "Klutz hint in picker")
	picker._select_preview("magnet")
	picker._confirm_button.pressed.emit()
	await process_frame
	_check(menu.weather_items.get(427) == "磁铁", "item can still be equipped while suppressed")
	_check(menu._team_buttons[5].tooltip_text.contains("磁铁（失效）"), "party tooltip marks suppressed item")
	_check(menu._item_buttons[5].visible and menu._item_buttons[5].icon != null, "suppressed item icon still shown")
	menu._open_held_picker(4)
	await process_frame
	_check(not picker._ability_hint.visible, "no Klutz hint for other member")
	picker._cancel()

	# 方向键移动焦点且不穿透底层，Enter 预览，确认按钮 Enter 提交
	menu.select_fighter(493)
	await process_frame
	var before_selected: int = menu.selected_id
	menu._open_held_picker(0)
	await process_frame
	await process_frame
	var start_index: int = picker.filtered_ids().find("flameplate")
	_check(start_index >= 0 and picker._cursor_index == start_index, "cursor starts on equipped item")
	_press_key(KEY_RIGHT)
	await process_frame
	_check(picker._cursor_index == start_index + 1 and menu.selected_id == before_selected, "right arrow moves grid focus only")
	_press_key(KEY_DOWN)
	await process_frame
	_check(picker._cursor_index == start_index + 4 and menu.selected_id == before_selected, "down arrow moves one row")
	_press_key(KEY_ENTER)
	await process_frame
	_check(picker.preview_id() == picker.filtered_ids()[start_index + 4], "Enter previews focused item")
	_check(menu.weather_items.get(493) == "火球石板", "preview via Enter not written")
	picker._confirm_button.grab_focus()
	await process_frame
	_press_key(KEY_ENTER)
	await process_frame
	_check(not picker.is_active() and menu.weather_items.get(493) == HeldItems.canonical_name(picker.filtered_ids()[start_index + 4]),
		"Enter on confirm commits")
	# 恢复火球石板
	menu._open_held_picker(0)
	await process_frame
	picker._grid_buttons["flameplate"].pressed.emit()
	picker._confirm_button.pressed.emit()
	await process_frame

	# 模态期间拦截移除队员/快捷键/滚轮
	menu._open_held_picker(2)
	await process_frame
	var team_size: int = menu._team_ids.size()
	menu._remove_team_slot(2)
	_check(menu._team_ids.size() == team_size, "modal blocks party removal")
	menu._confirm_team()
	await process_frame
	menu._submit()
	_check(menu._team_ids.size() == team_size, "modal blocks add-to-team / start")
	var selected_before: int = menu.selected_id
	menu._move(1)
	_check(menu.selected_id == selected_before, "modal blocks selection hotkeys")
	menu._held_picker._cancel()
	await process_frame

	# 过期持有者信号不得写入
	menu._on_picker_confirmed(999, "磁铁")
	_check(not menu.weather_items.has(999), "unknown holder ignored")
	menu._open_held_picker(2)
	await process_frame
	menu._team_ids.remove_at(2)
	menu.weather_items.erase(255)
	picker._grid_buttons["mysticwater"].pressed.emit()
	picker._confirm_button.pressed.emit()
	await process_frame
	_check(not menu.weather_items.has(255), "stale holder confirmation ignored")
	# 复原队伍
	menu.set_team(ids, {493: "火球石板", 252: "文柚果", 255: "水滴石板", 258: "神秘水滴", 25: "木炭", 427: "磁铁"},
		{427: 103, 252: 84})
	await process_frame

	# 三期提示：突击背心全变化警告、自动换人预览与红牌随机提示
	var hint_ids: Array[int] = [266, 493, 252, 255, 258, 25]
	menu.set_team(hint_ids, {266: "assaultvest", 493: "ejectbutton", 252: "redcard"}, {})
	await process_frame
	menu.select_fighter(266)
	await process_frame
	_check(menu._team_hint_label != null and menu._team_hint_label.visible
		and menu._team_hint_label.text.contains("全部配招为变化技")
		and menu._team_hint_label.text.contains("只能挣扎"),
		"selection team hint warns when Assault Vest meets an all-status moveset: " + (menu._team_hint_label.text if menu._team_hint_label != null else "null"))
	menu._open_held_picker(0)
	await process_frame
	picker._select_preview("assaultvest")
	await process_frame
	_check(picker._ability_hint.text.contains("全部配招为变化技") and picker._ability_hint.text.contains("只能挣扎"),
		"picker preview warns Assault Vest would leave only Struggle: " + picker._ability_hint.text)
	picker._select_preview("ejectbutton")
	await process_frame
	var next_after_266 := str(Roster.get_species(493).get("name", ""))
	_check(picker._ability_hint.text.contains("自动换人") and picker._ability_hint.text.contains(next_after_266),
		"picker previews the next automatic switch target: " + picker._ability_hint.text)
	picker._select_preview("redcard")
	await process_frame
	_check(picker._ability_hint.text.contains("红牌") and picker._ability_hint.text.contains("随机")
		and not picker._ability_hint.text.contains("下一名"), "picker shows Red Card as random without a fixed target: " + picker._ability_hint.text)
	picker._cancel()
	await process_frame
	menu.select_fighter(493)
	await process_frame
	var expected_next := str(Roster.get_species(252).get("name", ""))
	_check(menu._team_hint_label.text.contains("自动换人") and menu._team_hint_label.text.contains(expected_next),
		"selection team hint previews the next automatic switch member: " + menu._team_hint_label.text)
	menu._open_held_picker(1)
	await process_frame
	picker._select_preview("ejectpack")
	await process_frame
	_check(picker._ability_hint.text.contains("自动换人") and picker._ability_hint.text.contains(str(Roster.get_species(252).get("name", ""))),
		"Eject Pack preview names the cyclic replacement: " + picker._ability_hint.text)
	picker._cancel()
	await process_frame
	menu.set_team(ids, {493: "火球石板", 252: "文柚果", 255: "水滴石板", 258: "神秘水滴", 25: "木炭", 427: "磁铁"},
		{427: 103, 252: 84})
	await process_frame
	menu.select_fighter(493)
	await process_frame
	_check(not menu._team_hint_label.visible, "no team item hint for ordinary held items")

	# 带入战斗并按实际持有者结算
	menu._confirm_team()
	await process_frame
	await process_frame
	var battle = main.current_view
	battle.set_physics_process(false)
	_check(battle.player_party.size() == 6, "entered battle with six members")
	var expected_items := ["火球石板", "文柚果", "水滴石板", "神秘水滴", "木炭", "磁铁"]
	for slot in 6:
		_check(battle.player_party[slot].species.id == ids[slot] and battle.player_party[slot].held_item == expected_items[slot],
			"battle holder item " + str(slot))
	_check(battle.player.move_at(1).type == "fire", "Arceus Judgment follows carried plate in battle")
	_check(battle.player_party[4].ability_id == Abilities.slots_for(Roster.get_species(25)).default and battle.player_party[5].ability_id == 103,
		"chosen abilities in battle")
	# 换上文柚果持有者，消耗只清当前持有者，不污染编队与队友
	battle._switch_party_member(0, 1, battle.player.position)
	_check(battle.player.species.id == 252 and battle.player.held_item == "文柚果", "berry holder switched in")
	var berry_fighter = battle.player
	var max_hp: int = berry_fighter.panel[0]
	var speed_before: int = berry_fighter.panel[5]
	berry_fighter.hp = floori(max_hp / 2.0)
	battle._tick_conditions()
	var expected_heal := maxi(1, floori(max_hp * 0.25))
	_check(berry_fighter.held_item == "" and berry_fighter.hp == floori(max_hp / 2.0) + expected_heal, "Sitrus Berry consumed and heals quarter")
	_check(berry_fighter.unburden_active and berry_fighter.panel[5] == speed_before * 2 and berry_fighter.ability_id == 84, "Unburden activates after consumption")
	_check(battle.player_party[2].held_item == "水滴石板", "teammate item untouched")
	_check(main.player_items.get(252) == "文柚果", "team loadout config not mutated")
	battle._tick_conditions()
	_check(berry_fighter.held_item == "" and berry_fighter.hp == floori(max_hp / 2.0) + expected_heal, "consumed berry does not trigger twice")

	# 重赛从编队配置复制
	battle.rematch_requested.emit()
	await process_frame
	await process_frame
	var battle2 = main.current_view
	battle2.set_physics_process(false)
	_check(battle2 != battle and battle2.player_party[1].held_item == "文柚果" and battle2.player_party[0].held_item == "火球石板",
		"rematch restores items from team config")
	_check(battle2.player_party[5].held_item == "磁铁" and battle2.player_party[5].ability_id == 103, "rematch keeps items and abilities")
	# 返回编队保留选择
	battle2.exit_requested.emit()
	await process_frame
	await process_frame
	var menu2 = main.current_view
	_check(menu2 != menu and menu2.weather_items.get(493) == "火球石板" and menu2.weather_items.get(252) == "文柚果",
		"return to team keeps loadout")
	_check(menu2._team_buttons[0].tooltip_text.contains("火球石板"), "returned slot tooltip")
	menu2._remove_team_slot(1)
	_check(not menu2.weather_items.has(252) and not menu2._team_ids.has(252) and not menu2._item_buttons[5].visible,
		"removed member clears held item")

	main.queue_free()
	await process_frame
	for failure in failures:
		printerr("FAILED: ", failure)
	print("HELD ITEM PICKER: ", checks, " checks, failures=", fails)
	await create_timer(0.2).timeout
	quit(int(fails > 0))


func _press_key(keycode: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.pressed = true
	root.push_input(event, true)


func _search(picker, query: String) -> void:
	picker._search_edit.text = query
	picker._search_edit.text_changed.emit(query)


func _category_counts() -> Dictionary:
	var counts: Dictionary = {}
	for category: String in HeldItems.CATEGORY_ORDER:
		counts[category] = 0
	for id in HeldItems.all_ids():
		var category := String(HeldItems.entry(id).get("category", ""))
		counts["all"] = int(counts.get("all", 0)) + 1
		counts[category] = int(counts.get(category, 0)) + 1
	return counts


func _berry_subcategory_counts() -> Dictionary:
	var counts: Dictionary = {"all": 0, "status": 0, "recovery": 0, "boost": 0, "reduction": 0, "retaliation": 0}
	for id in HeldItems.all_ids():
		var info := HeldItems.entry(id)
		if String(info.get("category", "")) != "berry":
			continue
		counts["all"] = int(counts["all"]) + 1
		var subcategory := String(info.get("subcategory", ""))
		if counts.has(subcategory):
			counts[subcategory] = int(counts[subcategory]) + 1
	return counts


func _ids_for_category(category: String, subcategory := "all") -> Array[String]:
	var ids: Array[String] = []
	for id in HeldItems.all_ids():
		var info := HeldItems.entry(id)
		if String(info.get("category", "")) != category:
			continue
		if category == "berry" and subcategory != "all" and String(info.get("subcategory", "")) != subcategory:
			continue
		ids.append(id)
	return ids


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


func _same_ids(actual: Array[String], expected: Array) -> bool:
	if actual.size() != expected.size():
		return false
	for id in expected:
		if not actual.has(id):
			return false
	return true

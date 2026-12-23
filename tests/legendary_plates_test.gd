extends SceneTree
## Test real free-battle loadout, move lookup, defensive and offensive typing.
const Main = preload("res://scenes/playtest/main.tscn")
const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
const Abilities = preload("res://scripts/playtest/ability_registry.gd")
const TypeArt = preload("res://scripts/playtest/type_art.gd")
const HeldItems = preload("res://scripts/playtest/held_items.gd")
var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		fails += 1
		printerr("FAIL: ", label)


func _run() -> void:
	await _picker()
	var damage := {}
	for item: String in ["", "火球石板", "水滴石板"]:
		damage[item] = await _cast(item, 252)
	_check(damage["火球石板"] > damage[""] and damage[""] > damage["水滴石板"] and damage["水滴石板"] > 0,
		"fire > normal > water on the same Grass target")
	var immune: int = await _cast("", 92)
	var applied: int = await _cast("妖怪石板", 92)
	_check(immune == 0 and applied > 0, "Judgment goes through Ghost immunity only with a matching non-Normal type")
	_check(Roster.get_move("judgment").type == "normal", "global move template stays Normal")
	print("JUDGMENT PLATES: ", checks, " checks, failures=", fails, " vs Grass=", damage, " vs Ghost=", [immune,applied])
	await create_timer(0.25).timeout
	quit(int(fails > 0))


func _picker() -> void:
	var main := Main.instantiate()
	main.allow_launcher_return = true
	root.add_child(main)
	await process_frame
	var menu = main.current_view
	var ids: Array[int] = [493,252,255,258,1,4]
	menu.set_team(ids)
	menu.select_fighter(493)
	var picker = menu._held_picker
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	var button: Button = menu._team_buttons[0]
	click.position = button.get_global_transform_with_canvas() * (button.size / 2.0)
	root.push_input(click, true)
	await process_frame
	var popup: PopupMenu = menu._rock_menu
	_check(popup.item_count >= 2 and popup.get_item_text(0).contains("携带道具") and popup.get_item_id(0) == 0,
		"right-click Arceus shows single held-item entry")
	popup.id_pressed.emit(0)
	await process_frame
	_check(picker != null and picker.is_active() and picker.holder_id == 493,
		"held item picker opens for Arceus")
	picker._tab_buttons["plate"].pressed.emit()
	await process_frame
	_check(picker.filtered_ids().size() == 17, "plate category lists 17 Plates")
	var plates: Array[String] = []
	for id in picker.filtered_ids():
		plates.append(id)
	_check(plates.size() == 17, "17 unique plate ids enumerated")
	picker._cancel()
	await process_frame
	_check(not picker.is_active(), "cancel closes picker")

	# 逐块石板：在面板中预览并确认，队伍槽与预览属性同步
	var selected := {}
	for id in plates:
		menu._open_held_picker(0)
		await process_frame
		var cell = picker._grid_buttons.get(id)
		_check(cell != null, "plate cell exists: " + id)
		if cell == null:
			continue
		cell.pressed.emit()
		await process_frame
		var plate_name := HeldItems.canonical_name(id)
		_check(picker.preview_id() == id and picker._detail_name.text == plate_name,
			"preview shows plate " + plate_name)
		_check(HeldItems.icon(id) != null, "plate icon available: " + plate_name)
		picker._confirm()
		await process_frame
		_check(menu.weather_items.get(493) == plate_name and plate_name.ends_with("石板"),
			"picker equips " + plate_name)
		var element := String(HeldItems.entry(id).get("type", ""))
		_check(menu._types_holder.get_child(0).texture == TypeArt.badge(element),
			"preview badge matches " + element + " after " + plate_name)
		selected[plate_name] = id
	_check(selected.size() == 17 and selected.has("火球石板") and selected.has("妖精石板"), "unique plate choices")

	# 重新打开显示已装备；取消不修改
	menu._open_held_picker(0)
	await process_frame
	_check(picker.equipped_id() == "pixieplate" and picker.preview_id() == "pixieplate",
		"reopen shows currently equipped plate")
	picker._cancel()
	await process_frame
	_check(menu.weather_items.get(493) == "妖精石板", "cancel keeps previous plate")

	# 选回火球石板作为进入战斗的最终选择
	menu._open_held_picker(0)
	await process_frame
	picker._grid_buttons["flameplate"].pressed.emit()
	await process_frame
	picker._confirm()
	await process_frame
	_check(menu.weather_items.get(493) == "火球石板", "flame plate equipped")
	_check(button.tooltip_text.contains("火球石板"), "party slot displays selected plate")
	_check(menu._types_holder.get_child(0).texture == TypeArt.badge("fire"), "selected preview shows fire badge")

	# 普通成员也可以携带石板，且不影响阿尔宙斯
	menu._open_held_picker(1)
	await process_frame
	_check(picker.is_active() and picker.holder_id == 252, "ordinary member opens picker")
	picker._grid_buttons["splashplate"].pressed.emit()
	await process_frame
	picker._confirm()
	await process_frame
	_check(menu.weather_items.get(252) == "水滴石板" and menu.weather_items.get(493) == "火球石板",
		"ordinary member can equip a plate without touching Arceus")
	_check(menu._types_holder.get_child(0).texture == TypeArt.badge("fire"),
		"Arceus preview stays fire after other member equips")
	menu._on_picker_confirmed(999, "妖精石板")
	_check(not menu.weather_items.has(999) and menu.weather_items.get(493) == "火球石板",
		"stale holder signal cannot overwrite members")

	menu._confirm_team()
	var b = main.current_view
	b.set_physics_process(false)
	b.finish_entrance()
	var f = b.player
	_check(f.species.id == 493 and f.held_item == "火球石板", "loadout survives scene change")
	_check(f.battle_types == ["fire"] and f.move_at(1).type == "fire" and f.move_at(0).type == "normal", "only Judgment changes move type")
	_check(f.species.types == ["normal"] and f.moves[1].type == "normal", "no template mutation")
	_check("石板" in Abilities.detail_for(121), "Multitype detail")
	var seen := {}
	for plate: String in selected:
		f.held_item = plate
		var element: String = f.move_at(1).type
		_check(element != "normal" and Roster.TYPE_NAMES.has(element) and f.battle_types == [element],
			"battle type and Judgment agree: " + plate)
		seen[element] = true
	_check(seen.size() == 17, "all non-Normal elements represented")
	f.held_item = "火球石板"
	b.enemy.ability_id = 256
	b._sync_gas()
	_check(f.ability_id == 121 and f.battle_types == ["fire"], "Neutralizing Gas does not alter Multitype")
	b.enemy.ability_id = 36
	b._sync_gas(false)
	b._on_ability_entry(b.enemy,f)
	_check(b.enemy.ability_id == 36, "Trace does not copy Multitype")
	f.held_item = "妖精石板"
	var hp: int = f.hp
	var strike := Roster.get_move("dragon_pulse").duplicate()
	strike.always_hits = true
	var hit := {"source":b.enemy, "target":f, "move":strike, "cast":{}}
	b._apply_hit(hit,false,b.enemy.hp)
	_check(f.hp == hp, "fairy Arceus immune to dragon")
	f.held_item = "文柚果"
	b._apply_hit(hit,false,b.enemy.hp)
	_check(f.hp < hp, "normal Arceus receives the same dragon attack")
	_check(f.battle_types == ["normal"] and f.move_at(1).type == "normal", "non-plate falls back to Normal")
	f.held_item = "水滴石板"
	f.action_move_override = Roster.get_move("struggle")
	_check(f.move_at(1).get("struggle",false), "Struggle override unaffected")
	f.action_move_override = {}
	b.exit_requested.emit()
	await process_frame
	menu = main.current_view
	_check(menu.weather_items.get(493) == "火球石板", "return kept original selection, not live item mutations")
	menu.select_fighter(493)
	menu._open_held_picker(0)
	await process_frame
	var p2 = menu._held_picker
	p2._unequip_button.pressed.emit()
	await process_frame
	_check(p2.preview_id() == "" and p2._preview_label.text.contains("未携带"), "unequip previews empty first")
	p2._confirm()
	await process_frame
	_check(not menu.weather_items.has(493) and menu._types_holder.get_child(0).texture == TypeArt.badge("normal"), "clear item and normal badge")
	main.queue_free()
	await process_frame


func _plates(menu: PopupMenu) -> PopupMenu:
	for i in menu.item_count:
		if "石板" in menu.get_item_text(i):
			return menu.get_node_or_null(NodePath(menu.get_item_submenu(i))) as PopupMenu
	return null


func _cast(item: String, enemy: int) -> int:
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var ids: Array[int] = [493]
	var foes: Array[int] = [enemy]
	var no_choice: Array[int] = []
	b.setup_teams(ids,foes,Roster.DEFAULT_NATURE,no_choice,no_choice,{493:item})
	b.finish_entrance()
	b.player.position = Vector2(300,510)
	b.enemy.position = Vector2(1380,510)
	var hp: int = b.enemy.hp
	var pp: int = b.player.pp_left[1]
	var ticks := 0
	var released := false
	var expected: Dictionary = b.player.move_at(1)
	for tick in 110:
		var before: int = b.enemy.hp
		b.advance(Vector2.ZERO,false,[1] if tick == 3 else [],Vector2.ZERO)
		if not released and not b.projectiles.is_empty():
			var shot: Dictionary = b.projectiles[0]
			_check(shot.move.type == expected.type and shot.color == b.type_color(expected.type),
				"VFX launch tint matches active attack type: " + item)
			released = true
		if b.enemy.hp < before:
			ticks += 1
	var damage := hp - int(b.enemy.hp)
	_check(released and b.player.pp_left[1] == pp - 1 and ticks <= 1, "one PP, at most one damage event, item: " + item)
	b.queue_free()
	await process_frame
	return damage

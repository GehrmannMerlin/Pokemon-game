extends SceneTree
## Test real free-battle loadout, move lookup, defensive and offensive typing.
const Main = preload("res://scenes/playtest/main.tscn")
const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
const Abilities = preload("res://scripts/playtest/ability_registry.gd")
const TypeArt = preload("res://scripts/playtest/type_art.gd")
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
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	var button: Button = menu._team_buttons[0]
	click.position = button.get_global_transform_with_canvas() * (button.size / 2.0)
	root.push_input(click, true)
	await process_frame
	var popup: PopupMenu = menu._rock_menu
	var sub := _plates(popup)
	_check(sub != null and sub.item_count == 17, "right-click Arceus shows 17 Plates")
	if sub == null:
		main.queue_free()
		await process_frame
		return
	popup.hide()
	click.pressed = false
	root.push_input(click, true)
	click.pressed = true
	var selected := {}
	for i in sub.item_count:
		var label := sub.get_item_text(i)
		var plate := label.left(4)
		sub.id_pressed.emit(sub.get_item_id(i))
		_check(menu.weather_items.get(493) == plate and plate.ends_with("石板"), "picker equips " + label)
		_check(sub.get_item_icon(i) != null, "plate type icon: " + label)
		selected[plate] = i
	_check(selected.size() == 17 and selected.has("火球石板") and selected.has("妖精石板"), "unique plate choices")
	if not selected.has("火球石板"):
		main.queue_free()
		await process_frame
		return
	var fire: int = selected["火球石板"]
	sub.id_pressed.emit(sub.get_item_id(fire))
	menu._open_rock_menu(click, 0)
	_check(sub.is_item_checked(fire) and not popup.is_item_checked(0), "checked active plate on reopen")
	_check(button.tooltip_text.contains("火球石板"), "party slot displays selected plate")
	_check(menu._types_holder.get_child(0).texture == TypeArt.badge("fire"), "selected preview shows fire badge")
	popup.hide()
	menu._open_rock_menu(click, 1)
	_check(_plates(popup) == null, "no plate submenu for unconnected species")
	popup.hide()
	sub.id_pressed.emit(sub.get_item_id(fire))
	_check(not menu.weather_items.has(252), "stale plate signal cannot affect a different member")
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
	menu = main.current_view
	_check(menu.weather_items.get(493) == "火球石板", "return kept original selection, not live item mutations")
	menu._open_rock_menu(click, 0)
	menu._rock_menu.hide()
	menu._rock_menu.id_pressed.emit(0)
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

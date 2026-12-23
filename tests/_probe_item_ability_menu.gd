extends SceneTree
## Temporary probe: verify right-click ability menu keyboard selection on the real selection scene.
const Main = preload("res://scenes/playtest/main.tscn")


func _initialize() -> void:
	_run.call_deferred()


func _key(code: int) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	root.push_input(ev, true)
	var up := InputEventKey.new()
	up.keycode = code
	up.physical_keycode = code
	up.pressed = false
	root.push_input(up, true)


func _open_slot(menu, slot: int) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	var button: Button = menu._team_buttons[slot]
	click.position = button.get_global_transform_with_canvas() * (button.size / 2.0)
	root.push_input(click, true)


func _run() -> void:
	var main = Main.instantiate()
	main.allow_launcher_return = true
	root.add_child(main)
	await process_frame
	await process_frame
	var menu = main.current_view
	var ids: Array[int] = [102, 653, 273, 422, 255, 52]
	menu.set_team(ids)
	await process_frame
	for slot in [0, 1, 2]:
		_open_slot(menu, slot)
		await process_frame
		var popup: PopupMenu = menu._rock_menu
		print("slot=", slot, " visible=", popup.visible, " items=", popup.item_count,
			" focused=", popup.get_focused_item())
		for i in popup.item_count:
			if popup.is_item_separator(i):
				print("  item ", i, " separator '", popup.get_item_text(i), "'")
			else:
				print("  item ", i, " id=", popup.get_item_id(i), " text=", popup.get_item_text(i),
					" checked=", popup.is_item_checked(i))
		var downs: int = [3, 3, 4][[0, 1, 2].find(slot)]
		for n in downs:
			_key(KEY_DOWN)
			await process_frame
			print("  after down ", n + 1, " focused=", popup.get_focused_item())
		_key(KEY_ENTER)
		await process_frame
		await process_frame
		print("  after enter visible=", popup.visible, " team_abilities=", menu.team_abilities)
		# reopen and inspect checked states
		_open_slot(menu, slot)
		await process_frame
		print("  reopened focused=", popup.get_focused_item())
		for i in popup.item_count:
			if not popup.is_item_separator(i) and popup.get_item_id(i) >= 1000:
				print("    id=", popup.get_item_id(i), " text=", popup.get_item_text(i),
					" checked=", popup.is_item_checked(i))
		popup.hide()
		await process_frame
	quit(0)

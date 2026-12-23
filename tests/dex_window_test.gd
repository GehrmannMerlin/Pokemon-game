extends SceneTree
## The story Pokédex and free battle share the same roster window.
const Hud = preload("res://scenes/story/town_hud.gd")
const Playtest = preload("res://scenes/playtest/main.tscn")
const Selection = preload("res://scenes/playtest/selection.gd")
const Roster = preload("res://scripts/playtest/roster.gd")
var errors: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _expect(ok: bool, message: String) -> void:
	if not ok:
		errors.append(message)


func _check_window(page: Selection) -> void:
	var active := 0
	for index in page._order.size():
		var id: int = page._order[index]
		var row: Button = page._rows[id]
		var y: float = index * (Selection.ROW_HEIGHT + Selection.ROW_GAP) - page._scroll
		var inside: bool = y < Selection.LIST_INNER.size.y and y + Selection.ROW_HEIGHT > 0
		if row.visible:
			active += 1
		if inside:
			var icon := page._portraits.get(id) as Texture2D
			_expect(row.visible and is_equal_approx(row.position.y, y), "Visible row %d at %s" % [id, y])
			var expected: bool = id == page.selected_id
			_expect(row.has_theme_stylebox_override("normal") == expected, "Correct highlight %d" % id)
			_expect(icon != null and icon.resource_path.ends_with("/icon/%d.png" % id), "Correct icon %d" % id)
	_expect(active > 0 and active <= 16, "Only one viewport of rows may be active; got %d" % active)


func _run() -> void:
	var hud := Hud.new()
	root.add_child(hud)
	var started := Time.get_ticks_usec()
	hud.show_dex()
	var dex = hud.get_child(-1)
	var page: Selection = dex.current_view
	print("First HUD Dex: %.2f ms; %d rows, %d icons loaded" % [
		(Time.get_ticks_usec() - started) / 1000.0, page._rows.size(), Selection._icon_cache.size()])
	_expect(page.dex_only and not page.team_mode and page.selected_id == 252, "Story default selection")
	_expect(Selection._icon_cache.size() <= 16, "Cold open must not load the whole icon set")
	_expect(page._rows.size() == Roster.all().size(), "Every original roster entry has a button")
	for id: int in page._order:
		_expect(page._rows[id].name == "Fighter%d" % id and page._rows[id].pressed.has_connections(),
			"Persistent selectable row %d" % id)
	_check_window(page)
	for target: float in [0.0, 34.0, 38.75, 1090.125, page._max_scroll(), 17.625]:
		page._set_scroll(target)
		_check_window(page)
	_expect(page.selected_id == 252, "Scrolling does not change the selected fighter")
	page._set_scroll(0.0)
	await process_frame
	for down in [true, false]:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.position = page._rows[1].get_global_rect().get_center()
		mouse.pressed = down
		root.push_input(mouse, true)
	_expect(page.selected_id == 1, "Mouse selection")
	page._move(-1)
	_expect(page.selected_id == page._order.back(), "Wrap to the last entry")
	_check_window(page)
	page._move(1)
	_expect(page.selected_id == 1, "Wrap to the first entry")
	_check_window(page)
	for index in range(0, page._order.size(), 12):
		page._set_scroll(index * (Selection.ROW_HEIGHT + Selection.ROW_GAP))
		_check_window(page)
	_expect(page._portraits.size() == page._rows.size(), "All entries acquire their own icon when revealed")
	_expect(not page._order.has(65802) and not page._order.has(49701), "No alternate rows in dex")
	_expect(page._order.has(658) and page._order.has(497), "Base forms retained")
	page.select_fighter(658)
	_check_window(page)
	page._submit()
	dex.current_view.back_requested.emit()
	page = dex.current_view
	_expect(page.selected_id == 658, "Details return restores form selection")
	_check_window(page)
	page._request_launcher()
	await process_frame
	_expect(hud._projection.visible, "Dex closes to Story HUD")
	hud.queue_free()
	var game = Playtest.instantiate()
	game.allow_launcher_return = true
	game.player_id = 1
	var chosen: Array[int] = [7, 252, 263, 447, 658, 818]
	game.player_team_ids = chosen.duplicate()
	root.add_child(game)
	page = game.current_view
	_expect(page.team_mode and not page.dex_only and page.selected_id == 1, "Free battle starts at first entry")
	_check_window(page)
	for slot in chosen.size():
		var icon: Texture2D = page._team_buttons[slot].icon
		_expect(icon != null and icon.resource_path.ends_with("/icon/%d.png" % chosen[slot]),
			"Restored team icon %d" % slot)
	page._remove_team_slot(1)
	page._submit()
	_expect(page._team_ids.back() == 1 and not page._start_button.disabled, "Team controls still work")
	game.queue_free()
	await process_frame
	await create_timer(0.4).timeout
	for message in errors:
		push_error(message)
	print("Dex window: %d failures" % errors.size())
	quit(0 if errors.is_empty() else 1)

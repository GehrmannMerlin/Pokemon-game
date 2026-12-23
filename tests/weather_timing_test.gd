extends SceneTree

const Weather = preload("res://scenes/playtest/battle_weather.gd")
const Main = preload("res://scenes/playtest/main.tscn")
var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	if not ok:
		failures.append(reason)


func _run() -> void:
	for kind: String in Weather.LABELS:
		for extended in [false, true]:
			var w := Weather.new()
			var start := 37
			var duration := 4800 if extended else 3000
			var rock: String = Weather.ROCKS[kind] if extended else ""
			_check(w.start(kind, start, rock), "start " + kind)
			_check(not w.start(kind, start + 55, rock), "repeat must not refresh")
			_check(w.expires == start + duration, "incorrect duration " + kind)
			for t in range(1, duration + 2):
				var due := kind in ["snow", "sand"] and t <= duration and t % 600 == 0
				if w.step(start + t) != (kind if due else ""):
					failures.append("pulse mismatch %s at %d" % [kind, t])
					break
			_check(w.kind.is_empty() and w.next_pulse == -1, "expired " + kind)
	var w := Weather.new()
	w.start("sand", 0, "冰冷岩石")
	_check(w.expires == 3000, "mismatched rock")
	w.start("snow", 599)
	_check(w.step(600).is_empty() and w.step(1199) == "snow", "replacement restarts interval")
	for kind in ["sand", "snow"]:
		_check(Weather.pulse_damage(kind, ["normal"], 0, 255) == 15, "round down")
		_check(Weather.pulse_damage(kind, ["normal"], 0, 8) == 1, "minimum one")
		for ability in ([8, 98, 142, 146, 159] if kind == "sand" else [81, 98, 115, 142]):
			_check(Weather.pulse_damage(kind, [], ability, 160) == 0, "ability immunity")
		for type in (["rock", "ground", "steel"] if kind == "sand" else ["ice"]):
			_check(Weather.pulse_damage(kind, ["normal", type], 0, 160) == 0, "type immunity")
	_check(await _test_battle(), "battle scene did not finish")
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("Weather timing, immunities, equipment and battle checks passed.")
	quit(0 if failures.is_empty() else 1)


func _test_battle() -> bool:
	var main := Main.instantiate()
	main.allow_launcher_return = true
	root.add_child(main)
	await process_frame
	var selection = main.current_view
	var ids: Array[int] = [248, 252, 255, 258, 1, 4]
	selection.set_team(ids)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	await process_frame
	var button: Button = selection._team_buttons[0]
	click.position = button.get_global_transform_with_canvas() * (button.size / 2.0)
	root.push_input(click, true)
	await process_frame
	_check(selection._rock_menu.item_count >= 2 and selection._rock_menu.get_item_id(0) == 0
		and selection._rock_menu.get_item_text(0).contains("携带道具"), "single held item context entry")
	selection._rock_menu.hide()
	click.pressed = false
	root.push_input(click, true)
	await process_frame
	# 从右键菜单进入携带物面板选择沙沙岩石
	selection._rock_menu.id_pressed.emit(0)
	await process_frame
	var picker = selection._held_picker
	_check(picker != null and picker.is_active() and picker.holder_id == 248, "held item picker opens from context menu")
	if picker != null:
		picker._grid_buttons["smoothrock"].pressed.emit()
		await process_frame
		picker._confirm()
		await process_frame
	_check(selection.weather_items.get(248) == "沙沙岩石", "picker writes sand rock for lead member")
	# 第二只：保留隐藏特性选择，并从面板选择文柚果
	click.pressed = true
	selection._open_rock_menu(click, 1)
	click.pressed = false
	selection._rock_menu.id_pressed.emit(selection.ABILITY_OFFSET + 84)
	selection._rock_menu.hide()
	selection._open_held_picker(1)
	await process_frame
	_check(picker.is_active() and picker.holder_id == 252, "picker opens for second member")
	picker._grid_buttons["sitrusberry"].pressed.emit()
	await process_frame
	picker._confirm()
	await process_frame
	_check(selection.weather_items.get(252) == "文柚果", "picker writes berry for second member")
	selection._confirm_team()
	var battle = main.current_view
	battle.set_physics_process(false)
	_check(battle.weather.kind.is_empty(), "entry sand waits until send-out")
	battle.finish_entrance()
	_check(battle.player.held_item == "沙沙岩石" and battle.weather.expires == 4800, "entry sand extended")
	_check(battle.player_party[1].ability_id == 84 and battle.player_party[1].held_item == "文柚果", "hidden ability and berry")
	battle.enemy.ability_id = 0
	battle.enemy.species = battle.enemy.species.duplicate(true)
	battle.enemy.species.types = ["normal"]
	var hp := int(battle.enemy.hp)
	var damage := floori(battle.enemy.panel[0] / 16.0)
	battle.frame_number = 599
	battle.advance(Vector2.ZERO, false, [])
	_check(battle.enemy.hp == hp - damage and battle.player.hp == battle.player.panel[0], "first sand tick")
	battle.player.ability_id = 13
	battle.frame_number = 1199
	battle.advance(Vector2.ZERO, false, [])
	_check(battle.enemy.hp == hp - damage and battle.weather.next_pulse == 1800, "suppressed tick")
	battle.player.ability_id = 0
	battle.player.held_item = "冰冷岩石"
	battle._queue_weather(battle.player, "snow")
	battle._apply_frame_effects()
	_check(battle.weather.expires == 6000, "extended snow")
	battle.frame_number = 1799
	battle.advance(Vector2.ZERO, false, [])
	_check(battle.enemy.hp == hp - damage * 2, "first snow tick")
	battle.frame_number = 5999
	battle.weather.next_pulse = 6000
	battle.advance(Vector2.ZERO, false, [])
	_check(battle.enemy.hp == hp - damage * 3 and battle.weather.kind.is_empty(), "last snow tick")
	for fighter in battle.player_party + battle.enemy_party:
		fighter.hp = 0
	battle.player.hp = 1
	battle.enemy.hp = 1
	battle.weather.start("snow", battle.frame_number)
	battle.frame_number = battle.weather.expires - 1
	battle.weather.next_pulse = battle.weather.expires
	battle.advance(Vector2.ZERO, false, [])
	_check(battle.result == "平局", "simultaneous final weather knockout")
	main.queue_free()
	await create_timer(0.5).timeout
	return true

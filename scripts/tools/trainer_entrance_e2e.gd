extends SceneTree
## 真实实时运行：角色选择 → 详情 → 进入自由对战 → 完整开场 → 正式战斗 → 连续 10 次再战。
## godot --path . --script res://scripts/tools/trainer_entrance_e2e.gd

const Catalog = preload("res://scripts/playtest/trainer_catalog.gd")
const MainScene = preload("res://scenes/playtest/main.tscn")

var failures: Array[String] = []
var _names_by_key := {}


func _initialize() -> void:
	for entry: Dictionary in Catalog.all():
		_names_by_key[String(entry.person_key)] = String(entry.name)
	_run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		printerr("FAIL: ", message)


func _wait_open(battle, limit_ms: int) -> bool:
	var start := Time.get_ticks_msec()
	while battle.is_showing_entrance() and Time.get_ticks_msec() - start < limit_ms:
		await process_frame
	return not battle.is_showing_entrance()


func _run() -> void:
	root.size = Vector2i(896, 640)
	var game = MainScene.instantiate()
	root.add_child(game)
	for step in 4:
		await process_frame
	var selection = game.current_view
	check(selection != null and selection.name == "FighterSelection", "entry opens on character selection")
	selection.select_fighter(252)
	await process_frame
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.physical_keycode = KEY_ENTER
	enter.pressed = true
	root.push_input(enter)
	for step in 4:
		await process_frame
	var details = game.current_view
	check(details != null and details.scene_file_path.ends_with("creature_details.tscn"), "Enter opens the fighter details page")
	var footer = details.find_child("FooterAction", true, false) as Button
	check(footer != null, "details page has the start battle action")
	footer.pressed.emit()
	for step in 4:
		await process_frame
	var battle = game.current_view
	check(battle != null and battle.name == "Battle" and battle.is_showing_entrance(),
		"start button enters the free battle opening")
	var previous_person := ""
	var names: Array[String] = []
	var ids: Array[String] = []
	var initial_t0 := Time.get_ticks_msec()
	var first = true
	for round_index in 11:
		if round_index > 0:
			battle.hud.rematch_button.pressed.emit()
			for step in 3:
				await process_frame
			battle = game.current_view
			check(battle != null and battle.name == "Battle" and battle.is_showing_entrance(),
				"round %d rematch button starts a fresh opening" % round_index)
		battle.set_physics_process(false)
		var profile: Dictionary = battle._opponent_trainer_profile
		var entrance = battle._trainer_entrance
		var id := String(profile.id)
		var person := String(profile.person_key)
		check(String(battle.opponent_trainer_id) == id and String(game.opponent_trainer_id) == id,
			"round %d banner and sideline share identity %s" % [round_index, id])
		check(entrance.player_name() == "佑树" and entrance.opponent_name() == String(profile.name),
			"round %d banner names are 佑树 and %s" % [round_index, profile.name])
		check(battle.world_view.get_node("PlayerTrainer").texture.atlas.resource_path.ends_with("/brendan.png")
			and battle.world_view.get_node("OpponentTrainer").texture.atlas.resource_path.ends_with("/opponents/%s.png" % id),
			"round %d runtime textures match the selected trainer" % round_index)
		check(round_index == 0 or person != previous_person,
			"round %d rematch does not repeat the previous person" % round_index)
		check(int(profile.frame_count) >= 3 and float(entrance.total_duration) >= 7.54
			and float(entrance.total_duration) <= 11.54,
			"round %d timeline adapts to %d frames" % [round_index, profile.frame_count])
		battle.set_physics_process(true)
		var opening_start := Time.get_ticks_msec()
		var finished = await _wait_open(battle, 16000)
		var opening_ms := Time.get_ticks_msec() - opening_start
		check(finished, "round %d full opening reaches combat naturally" % round_index)
		check(opening_ms >= int(float(entrance.total_duration) * 900.0),
			"round %d opening really waited %.2fs (observed %d ms)" % [round_index, entrance.total_duration, opening_ms])
		for settle in 3:
			await process_frame
		check(battle.frame_number > 0, "round %d combat simulates after the opening" % round_index)
		names.append(String(profile.name))
		ids.append(id)
		previous_person = person
		print("E2E round %d: %s (%s) frames=%d A=%.2f total=%.2f opening_ms=%d" % [
			round_index + 1, profile.name, id, profile.frame_count, entrance.action_duration, entrance.total_duration, opening_ms])
		if first:
			first = false
			# 真实按键施放第一个技能，确认真实战斗已接收输入。
			var before_frame: int = battle.frame_number
			var before_pp: int = battle.player.pp_left[0]
			var skill := InputEventKey.new()
			skill.keycode = KEY_U
			skill.physical_keycode = KEY_U
			skill.pressed = true
			Input.parse_input_event(skill)
			for press_frame in 4:
				await process_frame
			var release_skill := InputEventKey.new()
			release_skill.keycode = KEY_U
			release_skill.physical_keycode = KEY_U
			release_skill.pressed = false
			Input.parse_input_event(release_skill)
			var wait_until := Time.get_ticks_msec() + 700
			while Time.get_ticks_msec() < wait_until:
				await process_frame
			check(battle.frame_number > before_frame + 20 and battle.player.pp_left[0] < before_pp,
				"real U key input casts the first skill in live combat (frame %d->%d pp %d->%d)" % [
					before_frame, battle.frame_number, before_pp, battle.player.pp_left[0]])
			# 战斗结束与结果面板（真实按钮再战已在下一轮开头验证）。
			battle.enemy.hp = 0
			battle.advance(Vector2.ZERO, false, [])
			var result_wait := Time.get_ticks_msec() + 2500
			while not battle.hud.rematch_button.visible and Time.get_ticks_msec() < result_wait:
				await process_frame
			check(not battle.result.is_empty() and battle.hud.rematch_button.visible,
				"battle result panel appears with its rematch button")
		await create_timer(0.25).timeout
	print("E2E opponents: ", ", ".join(names))
	print("E2E elapsed ms: ", Time.get_ticks_msec() - initial_t0)
	var distinct := {}
	for person in ids:
		distinct[person] = true
	check(distinct.size() >= 7, "11 live rounds rotate through multiple trainers (%d distinct)" % distinct.size())
	game.queue_free()
	await process_frame
	print("E2E failures: ", failures.size())
	quit(0 if failures.is_empty() else 1)

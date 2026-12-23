extends SceneTree
## 无尽挑战车轮战实链：正式快照 -> 随机 NPC/队伍 -> 连胜 -> 下一场 -> 失利重置 -> 返回大厅。

const Service = preload("res://scripts/save/player_save_service.gd")
const Catalog = preload("res://scripts/save/initial_catalog.gd")
const MainScene = preload("res://scenes/playtest/main.tscn")
const Rules = preload("res://scripts/playtest/endless_rules.gd")
const Trainers = preload("res://scripts/playtest/endless_trainer_catalog.gd")

var failures := 0
var root_dir := "user://test_runs/endless_challenge/"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_remove_tree(ProjectSettings.globalize_path(root_dir))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(root_dir))
	var service := Service.new(root_dir)
	var claimed: Dictionary = service.confirm_claim(_request([257, 254, 282, 376, 724, 6]), [])
	_check(bool(claimed.ok), "Created isolated formal save fixture.")
	if not bool(claimed.ok):
		quit(1)
		return
	var snapshot: Dictionary = service.get_battle_snapshot().snapshot
	var playtest := MainScene.instantiate()
	playtest.allow_launcher_return = true
	playtest.formal_snapshot = snapshot
	playtest.endless_mode = true
	playtest.endless_seed = 20261223
	var launcher_hits := [0]
	playtest.launcher_requested.connect(func() -> void: launcher_hits[0] += 1)
	root.add_child(playtest)
	await process_frame
	await process_frame

	var first: Node = playtest.current_view
	_check(first != null and first.scene_file_path.ends_with("battle.tscn"), "Endless starts directly in a battle, not a selection page.")
	if first == null or not first.scene_file_path.ends_with("battle.tscn"):
		await _cleanup(playtest)
		quit(1)
		return
	first.set_physics_process(false)
	_check(bool(first.endless_mode) and playtest.endless_round == 1 and playtest.endless_streak == 0,
		"First opponent is round 1 with a zero-win streak.")
	_check(first.player_party.size() == 6 and first.enemy_party.size() == 6,
		"Both sides field six creatures in every endless battle.")
	var enemy_ids_first: Array = first.enemy_party.map(func(fighter: Variant) -> int: return int(fighter.species.id))
	_check(Rules.validate_team(enemy_ids_first, 6), "First random NPC team satisfies both species constraints.")
	var first_trainer_key := String(first._opponent_trainer_profile.person_key)
	_check(Trainers.person_count() == 179 and Trainers.is_valid(first._opponent_trainer_profile),
		"The current NPC comes from the merged runtime portrait catalog.")
	_check(String(first._opponent_trainer_profile.id) == String(first.opponent_trainer_id),
		"Selected NPC portrait and battle trainer profile are the same identity.")
	var player_field: Sprite3D = first.world_view.get_node_or_null("PlayerFieldTrainer")
	var enemy_field: Sprite3D = first.world_view.get_node_or_null("OpponentFieldTrainer")
	_check(player_field != null and enemy_field != null, "Both side-view field trainer nodes exist.")
	if player_field != null and enemy_field != null:
		_check(not player_field.visible and not enemy_field.visible,
			"Field small-person sprites stay hidden during the entrance banner and close-up.")
	var enemy_levels_ok := true
	for fighter: Variant in first.enemy_party:
		if int(fighter.battle_level) != 50:
			enemy_levels_ok = false
	_check(enemy_levels_ok and int(first.player_party[0].battle_level) == 50,
		"NPC creatures use the player's current average level (Lv.50 fixture).")
	_check(first.hud.launcher_button == null and String(first.hud.select_button.text) == "返回大厅",
		"Endless result actions replace the old free-battle three-button footer.")
	var viewport_size: Vector2 = first.get_viewport_rect().size
	var player_slots: Array = first.hud._player_slots
	var enemy_slots: Array = first.hud._enemy_slots
	_check(player_slots.size() == 6 and enemy_slots.size() == 6,
		"Endless battle keeps both six-member party rows.")
	_check(player_slots[0].position == Vector2(20.0, viewport_size.y - 77.0)
		and absf(player_slots[5].position.x - (20.0 + 5.0 * 45.0)) < 0.01,
		"The player's party row sits at the bottom-left.")
	_check(absf(enemy_slots[5].position.x - (viewport_size.x - 20.0 - 45.0)) < 0.01
		and enemy_slots[0].position.x > player_slots[5].position.x + 42.0,
		"The opponent's party row sits at the bottom-right.")
	var first_skill_left: float = first.hud.skill_buttons[0].position.x
	var last_skill_right: float = first.hud.skill_buttons[3].position.x + 40.0
	_check(player_slots[5].position.x + 42.0 < first_skill_left
		and enemy_slots[0].position.x > last_skill_right,
		"Neither party row overlaps the centered skill buttons.")
	first.finish_entrance()
	_check(player_slots.all(func(button: Variant) -> bool: return bool(button.visible))
		and enemy_slots.all(func(button: Variant) -> bool: return bool(button.visible)),
		"Both party rows become visible once the entrance finishes.")
	if player_field != null and enemy_field != null:
		_check(player_field.visible and enemy_field.visible
			and not first._trainer_sprites[0].visible and not first._trainer_sprites[1].visible,
			"After the entrance, side-view game sprites replace the standing portrait sprites.")
		_check(player_field.flip_h and not enemy_field.flip_h,
			"Player's small person faces right and the opponent's faces left.")
		_check(String(player_field.texture.resource_path).ends_with("/assets/trainers/battle_field/sprites/brendan.png")
			and String(enemy_field.texture.resource_path).contains("/assets/trainers/battle_field/sprites/"),
			"Field nodes use the extracted overworld sprite catalog, not the portrait sheets.")
		_check(player_field.texture.get_size() == Vector2(16, 32) and player_field.offset == Vector2(-7.0, -1.0),
			"The player's 16×32 small person is anchored by its actual foot position.")
	first.weather.start("rain", first.frame_number, "")
	first.terrain.queue(first.player, "electric")
	first.terrain.resolve(first)
	var environment: Array = first.hud._environment_timers()
	_check(environment.size() == 2 and String(environment[0].label) == "雨天"
		and String(environment[1].label) == "电气场地",
		"Weather and terrain both expose HUD timers at the same time.")
	_check(int(environment[0].frames_left) == 3000 and int(environment[1].frames_left) == 3000,
		"The timer boxes keep the full 50-second weather and terrain durations.")
	first.frame_number += 61
	environment = first.hud._environment_timers()
	_check(int(environment[0].frames_left) == 2939 and int(environment[1].frames_left) == 2939,
		"Both HUD timers count down from the battle simulation frame.")
	first.weather.clear()
	first.terrain.clear()
	for fighter: Variant in first.enemy_party:
		fighter.hp = 0
	first.enemy.hp = 0
	first.advance(Vector2.ZERO, false, [], Vector2.ZERO, [], false, false)
	_check(String(first.result) == "你赢了", "The real battle resolver ends the round when the NPC team is defeated.")
	_check(String(first.hud.rematch_button.text) == "下一场", "A win offers the next opponent.")
	_check(first.hud._result_detail_text() == "击败 %s  连胜 1 场" % first.endless_trainer_name,
		"A win reports the defeated NPC and the new streak.")
	first.rematch_requested.emit()
	await process_frame
	await process_frame
	var second: Node = playtest.current_view
	second.set_physics_process(false)
	_check(second != first and bool(second.endless_mode), "Continuing creates the next battle directly.")
	_check(playtest.endless_round == 2 and playtest.endless_streak == 1 and int(second.endless_streak) == 1,
		"Winning carries the streak into the next NPC battle.")
	_check(String(second._opponent_trainer_profile.person_key) != first_trainer_key,
		"The next opponent is not the same NPC consecutively.")
	var enemy_ids_second: Array = second.enemy_party.map(func(fighter: Variant) -> int: return int(fighter.species.id))
	_check(Rules.validate_team(enemy_ids_second, 6), "Second NPC's random team also respects both constraints.")
	second.finish_entrance()
	second.result = "你赢了"
	second.hud.refresh()
	_check(second.hud._result_detail_text() == "击败 %s  连胜 2 场" % second.endless_trainer_name,
		"Second consecutive win reports streak two.")
	second.rematch_requested.emit()
	await process_frame
	await process_frame
	var third: Node = playtest.current_view
	third.set_physics_process(false)
	_check(playtest.endless_round == 3 and playtest.endless_streak == 2,
		"Third opponent starts with a two-win streak.")
	third.finish_entrance()
	third.result = "对手获胜"
	third.hud.refresh()
	_check(String(third.hud.rematch_button.text) == "重新挑战", "A loss offers a fresh challenge.")
	_check(third.hud._result_detail_text() == "止步第 3 位  连胜 2 场",
		"A loss reports where the run ended and the final streak.")
	third.rematch_requested.emit()
	await process_frame
	await process_frame
	var fourth: Node = playtest.current_view
	fourth.set_physics_process(false)
	_check(playtest.endless_round == 1 and playtest.endless_streak == 0 and playtest.endless_best == 2,
		"After a loss the next attempt restarts at opponent 1 with a zero streak while keeping the session best.")
	_check(String(fourth.result) == "" and fourth.player.hp > 0 and fourth.enemy.hp > 0,
		"A fresh challenge starts a clean battle rather than reusing fainted state.")
	fourth.finish_entrance()
	fourth.enemy.ability_id = 0
	var switch_button: Button = fourth.hud._player_slots[1]
	_check(switch_button.visible and not switch_button.disabled and fourth.hud._player_slots[0].disabled,
		"Player party slots are visible and clickable except the active slot.")
	switch_button.pressed.emit()
	_check(int(fourth.switch_left) == 180 and not fourth._trainer_entrance.swaps[0].is_empty()
		and int(fourth._trainer_entrance.swaps[0].get("slot", -1)) == 1,
		"Clicking a player's party slot requests that teammate and starts the switch cooldown.")
	var fourth_field: Sprite3D = fourth._field_trainers[0]
	_check(not fourth_field.visible and fourth._trainer_sprites[0].visible,
		"A voluntary switch temporarily hands the sideline back to the portrait animation.")
	for _frame in 70:
		fourth._step_swaps()
		if fourth._trainer_entrance.swaps[0].is_empty():
			break
	_check(fourth.player_party_slot == 1 and fourth._trainer_entrance.swaps[0].is_empty(),
		"The clicked teammate completes the switch.")
	_check(fourth_field.visible and not fourth._trainer_sprites[0].visible,
		"The side-view player sprite returns after the switch animation finishes.")
	fourth.exit_requested.emit()
	fourth.launcher_requested.emit()
	await process_frame
	_check(launcher_hits[0] == 1, "Leaving the run returns to the lobby once.")
	await _cleanup(playtest)
	_remove_tree(ProjectSettings.globalize_path(root_dir))
	if failures == 0:
		print("Endless challenge flow passed: seeded NPC/team draws, streak 0→1→2, loss reset, lobby return.")
	quit(0 if failures == 0 else 1)


func _cleanup(playtest: Node) -> void:
	playtest.queue_free()
	await process_frame
	await create_timer(0.1).timeout


func _request(ids: Array) -> Dictionary:
	var members: Array = []
	for value: Variant in ids:
		var runtime := int(value)
		var options := Catalog.ability_options(Catalog.species_for(runtime))
		var chosen: Dictionary = options[0]
		members.append({"species_id": runtime, "form_key": "0", "ability_id": int(chosen.id),
			"ability_slot": String(chosen.slot)})
	return {"character_id": "may", "outfit_id": "default", "nickname": "小遥", "members": members}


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


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

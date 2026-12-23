extends SceneTree
## Real playtest main-scene flow check: free-battle team setup -> battle ->
## entry scouting -> switch-in scouting -> rematch -> return-to-menu wiring.

const Main = preload("res://scenes/playtest/main.tscn")
const Selection = preload("res://scenes/playtest/selection.tscn")

var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func _run() -> void:
	var game = Main.instantiate()
	game.allow_launcher_return = true
	var launcher_hits := [0]
	game.launcher_requested.connect(func(): launcher_hits[0] += 1)
	root.add_child(game)
	await process_frame
	await process_frame
	var selection = game.current_view
	_check(selection.team_mode, "free-battle selection uses team mode")
	var team_ids: Array[int] = [96, 97, 92, 93, 133, 202]
	selection.set_team(team_ids, {}, {96: 108, 97: 108, 133: 107})
	await process_frame
	selection._confirm_team()
	await process_frame
	await process_frame
	var battle = game.current_view
	_check(battle != null and battle.is_showing_entrance(), "confirming six members starts battle entrance")
	battle.set_physics_process(false)
	battle.finish_entrance()
	battle.hud.refresh()
	await process_frame
	_check(battle.player.species.id == 96 and battle.player.ability_id == 108,
		"slot 0 Hypno enters with selected Forewarn ability")
	_check(battle.enemy_party.size() == 6 and battle.player_party.size() == 6, "both teams have six members")
	_check(battle.current_scout_notice_text().begins_with("预知梦  对方掌握了"),
		"first-entry Forewarn prompt is queued and visible after entrance")
	var first_events: int = battle.scout_events.size()
	_check(first_events >= 1 and battle.scout_events[0].get("kind") == "forewarn",
		"first-entry Forewarn event logged")
	var first_enemy = battle.enemy
	battle.switch_left = 0
	_check(battle.switch_player_to_slot(1), "voluntary switch to slot 1 accepted")
	for i in 70:
		battle._step_swaps()
	_check(battle.player == battle.player_party[1] and battle.player.species.id == 97
		and battle.player.ability_id == 108, "slot 1 Hypno with Forewarn becomes active")
	_check(battle.scout_events.size() == first_events + 1
		and battle.scout_events.back().get("kind") == "forewarn",
		"switch-in Forewarn scouting triggers again")
	_check(battle.current_scout_notice_text().begins_with("预知梦  对方掌握了"),
		"switch-in prompt is queued after the first notice")
	# Finish battle and use the real HUD rematch button signal path.
	battle.result = "你赢了"
	battle.hud.refresh()
	await process_frame
	_check(battle.hud.rematch_button.visible, "result screen exposes rematch button")
	var team_before: Array = game.player_team_ids.duplicate()
	battle.hud.rematch_button.pressed.emit()
	await process_frame
	await process_frame
	var next_battle = game.current_view
	_check(next_battle != battle and next_battle != null, "rematch creates a fresh battle instance")
	_check(game.player_team_ids == team_before and game.player_team_ids.size() == 6,
		"rematch keeps the configured six-member team")
	await process_frame
	next_battle.set_physics_process(false)
	_check(next_battle.player.species.id == 96 and next_battle.player.ability_id == 108,
		"rematch preserves the selected Forewarn ability")
	_check(next_battle.scout_events.size() >= 1 and next_battle.current_scout_notice_text().begins_with("预知梦"),
		"rematch starts with fresh scouting state and prompt")
	_check(next_battle.enemy != null and next_battle.enemy_party.size() == 6,
		"rematch rerolls six opponents")
	next_battle.result = "你赢了"
	next_battle.hud.refresh()
	await process_frame
	_check(next_battle.hud.launcher_button.visible, "result screen exposes return-to-menu button")
	next_battle.hud.launcher_button.pressed.emit()
	await process_frame
	_check(launcher_hits[0] == 1, "return-to-menu button forwards launcher signal")
	# Selection Escape path also returns to launcher.
	var sel2 = Selection.instantiate()
	sel2.show_launcher_return = true
	sel2.team_mode = true
	root.add_child(sel2)
	await process_frame
	var team_ids2: Array[int] = [96, 97, 92, 93, 133, 202]
	sel2.set_team(team_ids2, {}, {})
	sel2.launcher_requested.connect(func(): launcher_hits[0] += 1)
	sel2._request_launcher()
	await process_frame
	_check(launcher_hits[0] == 2, "selection launcher path returns to main menu")
	sel2.queue_free()
	game.queue_free()
	await create_timer(0.2).timeout
	print("switch_scout_flow_check checks=", checks, " failures=", failures)
	quit(1 if failures > 0 else 0)

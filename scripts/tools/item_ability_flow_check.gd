extends SceneTree
## Real playtest main-scene flow check for the five held-item abilities:
## team selection with abilities/items -> battle -> Pickup boundary ->
## switch preserving item/ability -> rematch restoring configuration ->
## return-to-menu wiring.

const Main = preload("res://scenes/playtest/main.tscn")
const Selection = preload("res://scenes/playtest/selection.tscn")
const HeldItems = preload("res://scripts/playtest/held_items.gd")
const Roster = preload("res://scripts/playtest/roster.gd")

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
	var team_ids: Array[int] = [52, 357, 653, 273, 422, 255]
	var abilities := {52: 53, 357: 139, 653: 170, 273: 124, 422: 60}
	var items := {357: "sitrusberry", 422: "leftovers", 255: "leftovers"}
	selection.set_team(team_ids, items, abilities)
	await process_frame
	_check(selection.weather_items.get(357) == "sitrusberry"
		and selection.weather_items.get(422) == "leftovers"
		and int(selection.team_abilities.get(653, 0)) == 170,
		"selection stores configured held items and abilities")
	selection._confirm_team()
	await process_frame
	await process_frame
	var battle = game.current_view
	_check(battle != null and battle.is_showing_entrance(), "confirming six members starts battle entrance")
	battle.set_physics_process(false)
	battle.finish_entrance()
	battle.hud.refresh()
	await process_frame
	_check(battle.player_party.size() == 6 and battle.enemy_party.size() == 6,
		"both teams have six members")
	_check(battle.player.ability_id == 53 and battle.player.held_item == ""
		and battle.player_party[1].ability_id == 139
		and battle.player_party[1].held_item == HeldItems.canonical_name("sitrusberry")
		and battle.player_party[2].ability_id == 170
		and battle.player_party[3].ability_id == 124
		and battle.player_party[4].ability_id == 60
		and battle.player_party[4].held_item == HeldItems.canonical_name("leftovers")
		and battle.player_party[5].held_item == HeldItems.canonical_name("leftovers"),
		"chosen abilities and held items reach the real battle party")

	# Real shared boundary: frame-600 Pickup from an enemy berry consumption in window 1.
	var enemy = battle.enemy
	var player = battle.player
	enemy.panel[0] = 5000
	enemy.hp = 5000
	enemy.held_item = HeldItems.canonical_name("sitrusberry")
	player.held_item = ""
	for member in battle.player_party + battle.enemy_party:
		member.stamina = 0.0
		member.cooldowns.fill(99999)
		for slot in range(member.pp_left.size()):
			member.pp_left[slot] = 0
	enemy.hp = 2000
	for i in 600:
		battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(battle.frame_number == 600 and player.held_item == HeldItems.canonical_name("sitrusberry")
		and enemy.held_item.is_empty()
		and battle.item_ability_rules.claim_log.size() == 1,
		"Pickup resolves at the shared 600 frame boundary inside the main battle")
	_check(battle.feedback_texts.any(func(x): return String(x.get("text", "")) == "捡拾  获得文柚果"),
		"Pickup Chinese feedback appears in real battle")
	battle.hud.refresh()
	_check(String(battle.hud._player_slots[0].tooltip_text).contains("文柚果"),
		"HUD party tooltip refreshes to the newly obtained item")

	# Active switch to the Harvest holder preserves configured item and ability.
	battle.switch_left = 0
	_check(battle.switch_player_to_slot(1), "voluntary switch to the Harvest holder accepted")
	for i in 90:
		battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
		if battle.player == battle.player_party[1] and battle._trainer_entrance.swaps[0].is_empty():
			break
	_check(battle.player == battle.player_party[1] and battle.player.ability_id == 139
		and battle.player.held_item == HeldItems.canonical_name("sitrusberry"),
		"switch-in keeps Harvest ability and the configured held item")

	# Rematch creates a fresh battle with configuration restored and item history cleared.
	battle.result = "你赢了"
	battle.hud.refresh()
	await process_frame
	_check(battle.hud.rematch_button.visible, "result screen exposes rematch button")
	var team_before: Array = game.player_team_ids.duplicate()
	var items_before: Dictionary = game.player_items.duplicate()
	battle.hud.rematch_button.pressed.emit()
	await process_frame
	await process_frame
	var next_battle = game.current_view
	_check(next_battle != battle and next_battle != null, "rematch creates a fresh battle instance")
	_check(game.player_team_ids == team_before and game.player_items == items_before
		and game.player_items.get(357) == "sitrusberry",
		"rematch keeps configured team, items and abilities")
	await process_frame
	next_battle.set_physics_process(false)
	_check(next_battle.player.ability_id == 53 and next_battle.player.held_item == ""
		and next_battle.player_party[1].held_item == HeldItems.canonical_name("sitrusberry")
		and next_battle.player_party[2].ability_id == 170
		and next_battle.player_party[3].ability_id == 124
		and next_battle.player_party[4].ability_id == 60
		and next_battle.player_party[4].held_item == HeldItems.canonical_name("leftovers"),
		"rematch restores original held items and ability selections from configuration")
	_check(next_battle.item_ability_rules.events.is_empty()
		and next_battle.item_ability_rules.claim_log.is_empty()
		and next_battle.item_ability_rules.cast_facts.is_empty()
		and next_battle.frame_number == 0,
		"rematch clears consumption records, claims and shared clock")
	_check(not items_before.has(52) and items_before.get(422) == "leftovers",
		"battle item changes never write back into the team configuration")

	# Return-to-menu path.
	next_battle.result = "你赢了"
	next_battle.hud.refresh()
	await process_frame
	_check(next_battle.hud.launcher_button.visible, "result screen exposes return-to-menu button")
	next_battle.hud.launcher_button.pressed.emit()
	await process_frame
	_check(launcher_hits[0] == 1, "return-to-menu button forwards launcher signal")

	# Selection Escape also returns to launcher.
	var sel2 = Selection.instantiate()
	sel2.show_launcher_return = true
	sel2.team_mode = true
	root.add_child(sel2)
	await process_frame
	sel2.set_team(team_ids, items, abilities)
	sel2.launcher_requested.connect(func(): launcher_hits[0] += 1)
	sel2._request_launcher()
	await process_frame
	_check(launcher_hits[0] == 2, "selection Escape path returns to main menu")
	sel2.queue_free()
	game.queue_free()
	await create_timer(0.2).timeout
	print("item_ability_flow_check checks=", checks, " failures=", failures)
	quit(1 if failures > 0 else 0)

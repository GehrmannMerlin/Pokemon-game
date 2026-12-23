extends SceneTree

const Roster = preload("res://scripts/playtest/roster.gd")
const FirstEncounter = preload("res://scripts/first_encounter.gd")
const ArenaLayout = preload("res://scenes/playtest/arena_art.gd")
const BattleHud = preload("res://scenes/playtest/battle_hud.gd")
const BondCinematic = preload("res://scenes/playtest/bond_cinematic.gd")
const TrainerCatalog = preload("res://scripts/playtest/trainer_catalog.gd")
const EXPECTED_HIT_RETREAT := ArenaLayout.FLOOR.size.x / 3.0

class CatalogTextureCheck:
	static func frame_region_ok(entry: Dictionary, fs: Vector2i, count: int) -> bool:
		var texture = entry.get("file", "")
		if texture.is_empty() or not ResourceLoader.exists(texture, "Texture2D"):
			return false
		var image: Texture2D = load(texture)
		return image != null and image.get_width() == fs.x * count and image.get_height() == fs.y \
			and int(entry.action_end) >= int(entry.action_start) and int(entry.banner_frame) < count


var errors := 0


func _initialize() -> void:
	call_deferred("_run")


# Legacy action tests use the original Hoenn slot order. Keep the live roster
# untouched for selection, team setup and the all-moves diagonal sweep.
func _fixture_match(game: Node) -> void:
	game._show_battle()
	for fighter in game.get_node("Battle").fighters:
		for row: Dictionary in Roster.DATA.SPECIES:
			if Roster.playtest_id(row) == Roster.playtest_id(fighter.species):
				fighter.moves.assign(Roster.loadout(row))
				fighter.reset_pp()
				break


func _run() -> void:
	var path := "res://scenes/playtest/main.tscn"
	if not ResourceLoader.exists(path):
		_check(false, "The Windows playtest must open at character selection.")
		quit(1)
		return
	var entry: PackedScene = load(path)
	if entry == null:
		quit(1)
		return
	var game := entry.instantiate()
	root.add_child(game)
	# Reproducible hit rolls for contact tests, including low-accuracy attacks.
	seed(42)
	game.child_entered_tree.connect(func(child: Node) -> void:
		if child.get_script() == preload("res://scenes/playtest/battle.gd"):
			child.hit_rng.seed = 42
			# Legacy exact-damage smoke fixtures stay deterministic; dedicated
			# critical-hit tests cover real probability and forced outcomes.
			child.crit_rng.seed = 108018)
	var selection = game.get_node_or_null("FighterSelection")
	_check(selection != null, "The entry scene shows character selection.")
	if selection == null:
		quit(1)
		return
	_check(selection.find_child("DialBall", true, false) != null
		and selection.find_child("ListPanel", true, false) != null
		and selection.find_child("DexSprite", true, false) != null,
		"The selection page shows the rotatable ball, the dex list and the centre sprite.")
	var slot_count := 0
	for species in Roster.all():
		if selection.find_child("Fighter%d" % Roster.playtest_id(species), true, false) != null:
			slot_count += 1
	_check(slot_count == Roster.all().size(), "Every roster entry has its own list row.")
	selection.select_fighter(1)
	var scroll_before: float = selection._scroll
	selection._rotate(-0.6)
	_check(selection._scroll > scroll_before,
		"Turning the ball counter-clockwise scrolls the list down.")
	var scroll_mid: float = selection._scroll
	selection._rotate(0.9)
	_check(selection._scroll < scroll_mid,
		"Turning the ball clockwise scrolls the list up.")
	selection.select_fighter(1)
	for family_id in [1, 2, 3, 7, 8, 9, 280, 281, 282]:
		var family_member := Roster.get_species(family_id)
		var slot := selection.find_child("Fighter%d" % family_id, true, false) as Control
		_check(not family_member.is_empty() and slot != null, "The added roster entries are selectable.")
		if not family_member.is_empty() and slot != null:
			_check(slot.position.x >= 0 and slot.position.x + slot.size.x <= 896,
				"The expanded list rows remain inside the selection canvas.")
			_check(Roster.portrait(family_member) != null and Roster.loadout(family_member).size() == 4,
				"Each family member has a portrait and four moves.")
	await _check_detail_navigation(game)
	selection = game.get_node("FighterSelection")
	for dex in range(1, 152):
		var species := Roster.get_species(dex)
		_check(not species.is_empty() and Roster.portrait(species) != null
			and ResourceLoader.exists("res://assets/audio/cries/%04d.mp3" % dex)
			and species.learn.size() == species.moves.size(),
			"Kanto #%04d has a playable form, portrait, cry and learnset." % dex)
		_check(not game.ability_detail(species.ability).is_empty(),
			"Kanto #%04d has an ability description for its details page." % dex)
	var roster_ids: Array[int] = []
	for first_id in [1, 152, 252, 387, 495, 650, 722, 810]:
		for id in range(first_id, first_id + 9):
			var starter := Roster.get_species(id)
			_check(not starter.is_empty() and starter.get("form", -1) == 0
				and Roster.loadout(starter).size() == 4 and Roster.portrait(starter) != null,
				"Starter #%04d is playable with a complete loadout and portrait." % id)
	_check(Roster.PLAYTEST_LEVEL == 100, "The shared playtest level is 100.")
	for species in Roster.all():
		roster_ids.append(species.get("playtest_id", species.id))
		var raw_panel: Array[int] = Roster.stats(species)
		for index in range(6):
			var offset := 141 if index == 0 else 36
			var expected := 1 if index == 0 and species.id == 292 else 2 * int(species.base_stats[index]) + offset
			_check(raw_panel[index] == expected,
				"Every selectable form uses its level 100 raw stats with 31 IV and zero EVs.")
	for id in roster_ids:
		selection.select_fighter(id)
		selection._submit()
		game.current_view.find_child("FooterAction", true, false).pressed.emit()
		var battle = game.get_node("Battle")
		var player = battle.player
		var enemy = battle.enemy
		_check(player.species.get("playtest_id", player.species.id) == id, "The selected form spawns.")
		var configured := Roster.get_species(id)
		_check(player.moves.size() == configured.moves.size(), "Current loadout size for %d" % id)
		for slot in mini(player.moves.size(), configured.moves.size()):
			_check(player.moves[slot].name == Roster.get_move(configured.moves[slot]).name,
				"Current loadout for %d slot %d" % [id, slot])
		var enemy_id: int = enemy.species.get("playtest_id", enemy.species.id)
		_check(enemy_id in roster_ids and enemy_id != id,
			"The random opponent is a different roster entry.")
		var height_atlas: Texture2D = player.get("flight") if player.species.can_fly else player.jump
		var height_size := Vector2(1024, 512) if player.species.can_fly else Vector2(384, 384)
		var is_serperior: bool = player.species.id == 497
		if is_serperior:
			_check(player.serperior_art.size() == 12 and player.walk.get_size() == Vector2(896, 1024)
				and player.idle.get_size() == Vector2(1024, 1024)
				and player.serperior_art.hop.get_size() == Vector2(1280, 1024),
				"Both Serperior palettes load the complete SpriteCollab set.")
		elif player.starter_art != null:
			_check(player.idle != null and player.idle.get_size() == Vector2(1024, 1024)
				and player.walk != null and player.walk.get_height() == 1024,
				"The starter has eight-directional PMD idle and walk art.")
		else:
			_check(player.walk.get_size() == Vector2(512, 1024)
				and height_atlas != null and height_atlas.get_size() == height_size
				and player.hit_break_atlas.get_size() == Vector2(512, 384), "The species has all three real atlases.")
		battle.set_physics_process(false)
		if is_serperior or id in [1, 2, 3, 7, 8, 9, 280, 281, 282]:
			for row in range(8):
				var direction := Vector2.from_angle(PI / 2.0 + row * PI / 4.0)
				battle.advance(direction, false, [])
				_check(player.frame.atlas == player.walk and player.frame.region.position.y == row * 128,
					"The family walks in the current direction.")
				battle.advance(Vector2.ZERO, false, [])
				_check(player.frame.atlas == player.idle and player.frame.region.position == Vector2(0, row * 128),
					"The family stops in the matching idle direction.")
			if is_serperior or id in [1, 2, 3, 7, 8, 9]:
				battle.advance(Vector2.ZERO, true, [])
				var jump_art: Texture2D = player.serperior_art.hop if is_serperior else player.jump
				_check(player.frame.atlas == jump_art, "The fighter plays its own jump atlas.")
				for tick in range(42):
					battle.advance(Vector2.ZERO, false, [])
				_check(player.frame.atlas == player.idle, "The fighter returns to idle after landing.")
			if is_serperior:
				battle.advance(Vector2.UP, false, [])
				var stamina_before: float = player.stamina
				battle.advance(Vector2.ZERO, true, [])
				_check(player.frame.atlas == player.serperior_art.hop
					and player.frame.region.position.y == 4 * 128
					and player.stamina == stamina_before - 12.0,
					"Serperior uses its rear art and spends normal jump stamina when facing up.")
				for tick in range(42):
					battle.advance(Vector2.ZERO, false, [])
				_check(player.grounded() and player.frame.atlas == player.idle,
					"Serperior lands and resumes directional idle.")
			player.hit_pose_direction = Vector2(-1, 1).normalized()
			player.hit_pose_mirror = false
			player.break_total = 90
			for tick in [89, 55, 15, 1]:
				player.break_left = tick
				player.refresh_pose()
				if is_serperior:
					_check(player.frame.atlas == player.serperior_art.hurt
						and player.frame.region.position.y == 128 and not player.visual.flip_h,
						"Serperior holds the incoming hit direction throughout stamina break.")
				else:
					_check(player.frame.atlas == player.hit_break_atlas and not player.visual.flip_h,
						"The family keeps its guard-break direction through the fall and recovery.")
			player.break_left = 0
			player.refresh_pose()
			_check(player.frame.atlas == player.idle, "The family returns to idle after recovering.")
		selection = null
		battle.exit_requested.emit()
		selection = game.get_node_or_null("FighterSelection")
		_check(selection.selected_id == id, "Returning to selection restores the chosen species.")
		# _change_view uses queue_free. Drain it before constructing another full arena.
		await process_frame

	print("Live roster checked: ", roster_ids.size(), " forms, errors=", errors)
	game.player_id = 252
	game.opponent_id = 255
	game._show_battle()
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	var player = battle.player
	var enemy = battle.enemy
	var start: Vector2 = player.position
	for index in range(15):
		battle.advance(Vector2.RIGHT, false, [])
	_check(player.position.x > start.x + 18.0, "Player movement changes the position.")
	battle.advance(Vector2.ZERO, true, [])
	for index in range(21):
		battle.advance(Vector2.ZERO, false, [])
	_check(player.height > 10.0 and player.stamina < player.max_stamina,
		"Space activates a sprite-backed jump and spends stamina.")
	for index in range(42):
		battle.advance(Vector2.ZERO, false, [])
	_check(is_zero_approx(player.height), "The fighter returns to ground.")
	player.stamina = 0.1
	player.position = Vector2(350, 250)
	enemy.position = Vector2(383, 250)
	enemy.facing = Vector2.LEFT
	enemy.moves[0] = Roster.get_move("pound") # Immediate contact fixture.
	var contact_slot := -1
	for slot in range(enemy.moves.size()):
		if enemy.moves[slot].kind in ["melee", "dash"] and not enemy.moves[slot].get("locked_dash", false):
			contact_slot = slot
			break
	_check(contact_slot >= 0, "The test roster has a contact move.")
	if contact_slot >= 0:
		var hp_before: int = player.hp
		battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [contact_slot])
		_check(player.hp < hp_before and player.break_left > 0, "A direct hit depletes HP and breaks stamina.")
		for index in range(120):
			battle.advance(Vector2.ZERO, false, [])
		_check(player.break_left == 0 and is_equal_approx(player.stamina, player.max_stamina),
			"Break recovery restores stamina and action.")
		for index in range(enemy.cooldowns[contact_slot]):
			battle.advance(Vector2.ZERO, false, [])
		player.position = Vector2(800, 250)
		enemy.position = Vector2(833, 250)
		player.hp = 1
		var knock_out_position: Vector2 = player.position
		battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [contact_slot])
		_check(battle.result == "对手获胜" and player.position.x < knock_out_position.x,
			"Lethal damage settles the result and starts retreat on the contact frame.")
		for tick in range(23):
			battle.advance(Vector2.ZERO, false, [])
		_check(is_equal_approx(player.position.x, knock_out_position.x - EXPECTED_HIT_RETREAT),
			"The fallen fighter finishes the retreat in twenty-four frames.")
		_check(battle.arena.screens[0].get("_species") == player.species
			and battle.arena.screens[1].get("_species") == enemy.species,
			"The wall screens retain each fighter's profile after the match.")
		var opponent: int = enemy.species.get("playtest_id", enemy.species.id)
		battle.rematch_requested.emit()
		battle = game.get_node("Battle")
		_check(battle.enemy.species.get("playtest_id", battle.enemy.species.id) == opponent
			and battle.player.hp > 1 and battle.result.is_empty(),
			"Rematch retains the pairing and resets the fighters.")
	_check_move_resolution(game)
	_check_earthquake_flight(game)
	_check_surf(game)
	_check_surf_clash(game)
	_check_swift_chase(game)
	_check_ranged_shift(game)
	_check_ranged_clash(game)
	_check_ash_ranged_clash_pose(game)
	_check_ash_cast_until_impact(game)
	_check_hydro_pump(game)
	_check_energy_ball(game)
	_check_layered_pulses(game)
	_check_flamethrower(game)
	_check_fire_blast(game)
	_check_water_gun_effect(game)
	_check_squirtle(game)
	_check_wartortle(game)
	_check_blastoise(game)
	_check_seed_bomb_effect(game)
	_check_leaf_storm_and_attack_stages(game)
	_check_power_whip(game)
	_check_psyshock_effect(game)
	_check_magical_leaf_effect(game)
	_check_rock_slide(game)
	_check_air_cutter_effect(game)
	_check_ice_beam_frost(game)
	await _check_full_court_targeting(game)
	_check_computer_pressure(game)
	_check_computer_ground_attack(game)
	_check_computer_whiff_response(game)
	_check_computer_dodged_charge(game)
	_check_night_slash(game)
	_check_leaf_blade_dash(game)
	_check_x_scissor_dash(game)
	_check_liquidation_dash(game)
	_check_high_horsepower(game)
	_check_blaze_kick(game)
	_check_jump_strikes(game)
	_check_skill_controls(game)
	_check_dodge(game)
	_check_locked_dash_hit_resistance(game)
	_check_close_combat(game)
	_check_flame_charge(game)
	_check_flare_blitz(game)
	_check_flying_flame_charge(game)
	_check_aerial_ace_return(game)
	_check_quick_attack_effects(game)
	_check_cooldown_timing(game)
	_check_area_cooldowns(game)
	_check_hit_animation(game)
	_check_arena_space(game)
	_check_arena_entrance(game)
	_check_battle_music(game)
	_check_kalos_line(game)
	_check_charmander(game)
	_check_charmeleon(game)
	_check_charizard(game)
	_check_riolu(game)
	_check_lucario(game)
	_check_metal_claw(game)
	_check_greninja(game)
	_check_greninja_idle(game)
	_check_ash_greninja(game)
	_check_golden_shuriken(game)
	_check_mega_evolution(game)
	_check_fixed_nature(game)
	_check_first_encounter(game)
	game._show_selection()
	await process_frame
	await create_timer(0.8).timeout
	_check(errors == 0, "All playtest checks passed.")
	quit(0 if errors == 0 else 1)


func _check_fixed_nature(game: Node) -> void:
	game._show_details(658)
	game.player_ability_id = 210
	var details = game.current_view
	var memo := details.find_child("TrainerMemo", true, false) as RichTextLabel
	_check(details.find_child("NatureSelect", true, false) == null
		and memo != null and memo.get_parsed_text() == "性格 勤奋（无变化）\n暂无相遇记录",
		"An unrecorded playtest creature has no invented encounter.")
	_check(details.get("_profile").stats == [285, 226, 170, 242, 178, 280],
		"Hardy Greninja's preview uses neutral stats.")
	_check(Roster.stats(Roster.get_species(658), 100, &"timid") == [285, 203, 170, 242, 178, 308],
		"The training formula still applies non-neutral natures.")
	details.find_child("FooterAction", true, false).pressed.emit()
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	_check(battle.player.panel == [855, 260, 340, 278, 356, 280],
		"The player enters battle with the fixed Hardy preset.")
	battle.rematch_requested.emit()
	battle = game.get_node("Battle")
	battle.set_physics_process(false)
	_check(battle.player.panel[5] == 280, "Rematches use the same Hardy preset.")
	battle.finish_entrance()
	battle._begin_mega_evolution()
	_continue_bond_cinematic(battle)
	for tick in range(BondCinematic.WaterColumn.SWITCH_FRAME):
		battle._step_mega_evolution()
	_check(battle.player.panel[1] == 375 and battle.player.panel[5] == 300,
		"Changing form recomputes the new base stats with the Hardy preset.")


func _continue_bond_cinematic(battle: Node) -> void:
	for tick in range(BondCinematic.APPROACH_FRAMES):
		battle._step_mega_evolution()
	var interact := InputEventKey.new()
	interact.physical_keycode = KEY_E
	interact.pressed = true
	battle._unhandled_key_input(interact)
	for tick in range(BondCinematic.SYNC_FRAMES):
		battle._step_mega_evolution()


func _check_first_encounter(game: Node) -> void:
	var individual := {"species_id": 658}
	var other := {"species_id": 658}
	_check(FirstEncounter.record(individual, 7, "route_101", "101 号道路北侧草地", Vector2(8.5, 16.0)),
		"The first map encounter is recorded on the individual.")
	_check(not FirstEncounter.record(individual, 9, "route_102", "102 号道路"),
		"A later encounter never overwrites the first record.")
	_check(FirstEncounter.record(other, 12, "route_103", "103 号道路河岸", Vector3(2.0, 0.0, 7.0)),
		"Another individual of the same species has a separate encounter.")
	var loaded: Dictionary = JSON.parse_string(JSON.stringify(individual))
	var entry := FirstEncounter.get_record(loaded)
	_check(entry.get("map_id") == "route_101" and entry.get("position") == [8.5, 16.0],
		"The individual save preserves the original map ID and coordinates.")
	game._show_details(65802, loaded)
	var memo := game.current_view.find_child("TrainerMemo", true, false) as RichTextLabel
	_check(memo != null and memo.get_parsed_text().ends_with("Lv. 7 在101 号道路北侧草地相遇。"),
		"The profile displays the saved encounter level and place for the same individual in another form.")
	game._show_details(658, other)
	memo = game.current_view.find_child("TrainerMemo", true, false) as RichTextLabel
	_check(memo != null and memo.get_parsed_text().ends_with("Lv. 12 在103 号道路河岸相遇。"),
		"The profile reads the encounter of the individual it was given.")


func _check_detail_navigation(game: Node) -> void:
	var selection = game.get_node("FighterSelection")
	selection.select_fighter(257)
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_ENTER
	root.push_input(key)
	var details := game.get_node_or_null("CreatureDetails")
	_check(details != null and not game.has_node("Battle"), "Enter opens fighter details without starting combat.")
	if details == null:
		game.player_id = 252
		game._show_selection()
		return
	key.keycode = KEY_E
	root.push_input(key)
	_check(details.find_child("PageIndicator2", true, false).button_pressed
		and not details.find_child("PageIndicator1", true, false).button_pressed,
		"Keyboard navigation updates the active details page indicator.")
	root.push_input(key)
	key.keycode = KEY_DOWN
	root.push_input(key)
	_check(details.find_child("Move2", true, false).button_pressed
		and not details.find_child("Move1", true, false).button_pressed,
		"Selecting another move clears the previous row highlight.")
	key.keycode = KEY_ESCAPE
	root.push_input(key)
	selection = game.get_node_or_null("FighterSelection")
	_check(selection != null and selection.selected_id == 257, "Escape restores the selected roster card.")
	if selection == null:
		game._show_selection()
		return
	await process_frame
	var card: Button = selection.find_child("Fighter658", true, false)
	selection.select_fighter(658)
	_check(card != null and card.visible
		and card.position.y >= 0 and card.position.y + card.size.y <= selection.LIST_INNER.size.y,
		"The Greninja row is reachable and revealed inside the list.")
	var click := InputEventMouseButton.new()
	click.position = card.get_global_rect().get_center()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	root.push_input(click, true)
	click.pressed = false
	root.push_input(click, true)
	_check(game.current_view == selection and selection.selected_id == 658,
		"A single click highlights a fighter without opening it.")
	click.pressed = true
	click.double_click = true
	root.push_input(click, true)
	_check(game.has_node("CreatureDetails") and game.player_id == 658,
		"Double-click opens the exact selected form.")
	if game.has_node("CreatureDetails"):
		click.pressed = false
		click.double_click = false
		root.push_input(click, true)
		var play: Button = game.current_view.find_child("FooterAction", true, false)
		click.position = play.get_global_rect().get_center()
		click.pressed = true
		root.push_input(click, true)
		click.pressed = false
		root.push_input(click, true)
		_check(game.has_node("Battle"), "The details footer opens the optional playtest battle.")
	game.player_id = 252
	game._show_selection()


func _check_battle_music(game: Node) -> void:
	game.player_id = 252
	game.opponent_id = 255
	game._show_selection()
	var music := game.get_node_or_null("BattleMusic") as AudioStreamPlayer
	_check(music != null, "The playtest owns one music player across battles.")
	if music == null:
		return
	if music.stream == null:
		music.stream = AudioStreamGenerator.new()
	_check(not music.playing, "Character selection is quiet.")

	game._show_battle()
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	_check(battle.is_showing_entrance() and music.playing, "Battle music starts with the entrance.")
	var playback := music.get_stream_playback()
	battle.finish_entrance()
	_check(music.playing and music.get_stream_playback() == playback, "Returning to the arena preserves the music.")
	battle.enemy.hp = 0
	battle.advance(Vector2.ZERO, false, [])
	_check(not battle.result.is_empty() and music.playing and music.get_stream_playback() == playback,
		"Winning the match preserves the same playback through the result.")

	battle.rematch_requested.emit()
	var rematch = game.get_node("Battle")
	rematch.set_physics_process(false)
	_check(rematch.is_showing_entrance() and music.playing and music.get_stream_playback() == playback,
		"A rematch keeps the same music running through its new entrance.")
	rematch.exit_requested.emit()
	_check(game.has_node("FighterSelection") and not music.playing, "Returning to character selection stops the music.")
	game._show_battle()
	_check(music.playing and music.get_stream_playback() != playback, "A new match from selection starts fresh playback.")


func _check_earthquake_flight(game: Node) -> void:
	for fixture: Array in [[false, -1, true], [true, -1, false], [true, 7, false], [true, 15, true]]:
		var take_off: bool = fixture[0]
		var landing_lead: int = fixture[1]
		var should_hit: bool = fixture[2]
		game.player_id = 254
		game.opponent_id = 6
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		battle.player.position = ArenaLayout.FLOOR.position
		battle.enemy.position = ArenaLayout.FLOOR.end
		var hp: int = battle.enemy.hp
		battle.advance(Vector2.ZERO, false, [3], Vector2.ZERO, [], take_off)
		while battle.player.action_slot == 3:
			var land: bool = landing_lead >= 0 and battle.player.windup_left == landing_lead + 1
			battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [], land)
		_check(battle.enemy.grounded() == should_hit and (battle.enemy.hp < hp) == should_hit,
			"Earthquake hits Charizard standing or touching down, and misses flight and descent.")
		_check(battle.bursts.any(func(burst: Dictionary) -> bool: return burst.kind == "earthquake_impact"),
			"Earthquake's full-court impact plays regardless of the target's height.")
		if should_hit:
			_check(battle.last_notice.contains("效果绝佳"), "Earthquake still uses Charizard's Fire weakness on the ground.")
		else:
			_check(battle.enemy.hit_flash == 0 and not battle.enemy.hit_retreat_pending,
				"Flight avoids Earthquake's hit flash and retreat.")


func _check_move_resolution(game: Node) -> void:
	game.player_id = 254
	game.opponent_id = 255
	_fixture_match(game)
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	var player = battle.player
	var enemy = battle.enemy
	player.position = ArenaLayout.FLOOR.position
	enemy.position = ArenaLayout.FLOOR.end
	var pre_jump_hp: int = enemy.hp
	battle.advance(Vector2.ZERO, false, [3])
	var remaining: int = player.windup_left
	var expected: int = ceili(0.48 * player.windup_multiplier * 60.0)
	_check(remaining == expected, "Windup counts its full frame duration after the initiating frame.")
	for index in range(remaining - 11):
		battle.advance(Vector2.ZERO, false, [])
	battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [], true)
	for index in range(11):
		battle.advance(Vector2.ZERO, false, [])
	_check(enemy.height > 0.0 and enemy.hp == pre_jump_hp
		and battle.bursts.any(func(burst: Dictionary) -> bool: return burst.kind == "earthquake_impact")
		and not battle.bursts.any(func(burst: Dictionary) -> bool: return burst.kind == "ring"),
		"A timely jump avoids a full-court Earthquake, which plays its impact even on a miss without the area ring.")
	for index in range(40):
		battle.advance(Vector2.ZERO, false, [])
	player.cooldowns[3] = 0
	player.stamina = player.max_stamina
	battle.advance(Vector2.ZERO, false, [3])
	for index in range(40):
		battle.advance(Vector2.ZERO, false, [])
	_check(enemy.hp < pre_jump_hp, "Earthquake damages a grounded target at the opposite corner of the arena.")

	game.player_id = 252
	game.opponent_id = 255
	_fixture_match(game)
	battle = game.get_node("Battle")
	battle.set_physics_process(false)
	player = battle.player
	enemy = battle.enemy
	player.position = Vector2(240, 230)
	enemy.position = Vector2(630, 230)
	var pre_projectile_hp: int = enemy.hp
	player.cooldowns[0] = 30
	battle.advance(Vector2.ZERO, false, [0, 2])
	_check(player.action_slot == 2, "Simultaneous inputs skip an unavailable earlier slot.")
	for index in range(player.windup_left):
		battle.advance(Vector2.ZERO, false, [])
	_check(not battle.projectiles.is_empty(), "An in-range soft-lock action fires a projectile.")
	for index in range(42):
		battle.advance(Vector2.ZERO, false, [], Vector2.DOWN)
	_check(enemy.hp < pre_projectile_hp, "A perpendicular sidestep cannot escape a soft-lock projectile.")
	enemy.position = Vector2(630, 230)
	var pre_swift_hp: int = enemy.hp
	battle.advance(Vector2.ZERO, false, [3])
	for index in range(player.windup_left):
		battle.advance(Vector2.ZERO, false, [])
	for index in range(42):
		battle.advance(Vector2.ZERO, false, [], Vector2.DOWN)
	_check(enemy.hp < pre_swift_hp, "The homing action retains a target through its sidestep.")

	_fixture_match(game)
	battle = game.get_node("Battle")
	battle.set_physics_process(false)
	player = battle.player
	enemy = battle.enemy
	player.position = Vector2(300, 240)
	enemy.position = Vector2(348, 240)
	var pre_dash_hp: int = enemy.hp
	battle.advance(Vector2.RIGHT, false, [1], Vector2.DOWN)
	_check(enemy.hp < pre_dash_hp, "A dash connects at the crossed point even when the target moves on.")

	_fixture_match(game)
	battle = game.get_node("Battle")
	battle.set_physics_process(false)
	player = battle.player
	enemy = battle.enemy
	player.position = Vector2(300, 240)
	enemy.position = Vector2(339, 240)
	player.moves[0] = Roster.get_move("pound")
	enemy.moves[0] = Roster.get_move("pound")
	player.hp = 1
	enemy.hp = 1
	battle.advance(Vector2.ZERO, false, [0], Vector2.ZERO, [0])
	_check(battle.result == "平局", "Simultaneous lethal releases both resolve in the same frame.")


func _check_surf(game: Node) -> void:
	game.player_id = 258
	game.opponent_id = 255
	for mode in ["grounded", "edge", "jump", "sidestep"]:
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		battle.player.position = Vector2(280, 600)
		battle.enemy.position = Vector2(ArenaLayout.FLOOR.end.x if mode == "edge" else 1250.0, 600)
		var hp: int = battle.enemy.hp
		var distance: float = battle.player.position.distance_to(battle.enemy.position)
		battle.advance(Vector2.ZERO, false, [3])
		for tick in range(int(battle.player.windup_left)):
			battle.advance(Vector2.ZERO, false, [])
		_check(battle.enemy.hp == hp, "Surf deals no damage on release to a distant target.")
		var move := Roster.get_move("surf")
		var speed := float(move.get("wave_speed", 1600.0))
		var cross_tick := ceili(distance / (speed / 60.0))
		var hit_ticks: Array[int] = []
		for tick in range(1, 105):
			if mode == "sidestep" and tick == 10:
				battle.enemy.position.y += 300.0
			var before: int = battle.enemy.hp
			battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [],
				mode == "jump" and tick == cross_tick - 12)
			if battle.enemy.hp < before:
				hit_ticks.append(tick)
		_check(hit_ticks == ([cross_tick] if mode in ["grounded", "edge"] else []),
			"Surf hits once when the front reaches a grounded target and misses jumps or targets outside its lane.")


func _check_surf_clash(game: Node) -> void:
	game.player_id = 258
	for opponent: int in [6, 252, 258]:
		game.opponent_id = opponent
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		battle.player.position = Vector2(210, 610)
		battle.enemy.position = Vector2(1490, 610)
		var player_hp: int = battle.player.hp
		var enemy_hp: int = battle.enemy.hp
		battle.advance(Vector2.ZERO, false, [3], Vector2.ZERO, [3 if opponent == 258 else 2])
		for tick in range(85):
			if not battle.ranged_clashes.is_empty():
				break
			battle.advance(Vector2.ZERO, false, [])
		_check(battle.ranged_clashes.size() == 1 and battle.projectiles.is_empty(),
			"Surf's actual advancing front intercepts the opposing move.")
		if battle.ranged_clashes.is_empty() or battle.surf_waves.is_empty():
			continue
		var wave = battle.surf_waves[0]
		var clash: Dictionary = battle.ranged_clashes[0]
		var front: float = wave.front_at(battle.frame_number)
		var start_position: Vector2 = battle.player.position
		for tick in range(149):
			battle.advance(Vector2.DOWN, false, [])
		_check(battle.ranged_clashes.size() == 1 and battle.player.position == start_position
			and is_equal_approx(wave.front_at(battle.frame_number), front)
			and battle.enemy.hp == enemy_hp and battle.player.hp == player_hp,
			"Surf and both fighters stay put throughout the shared clash hold.")
		battle.advance(Vector2.ZERO, false, [])
		_check(battle.ranged_clashes.is_empty() and battle.frame_number == int(clash.start) + 150,
			"A Surf clash resolves on the same timer as other ranged clashes.")
		var hit_frames := 0
		for tick in range(90):
			var previous_total: int = battle.player.hp + battle.enemy.hp
			battle.advance(Vector2.ZERO, false, [])
			if battle.player.hp + battle.enemy.hp < previous_total:
				hit_frames += 1
		_check((battle.enemy.hp < enemy_hp) == (opponent == 6)
			and (battle.player.hp < player_hp) == (opponent == 252)
			and hit_frames == (0 if opponent == 258 else 1),
			"The winning wave or projectile resumes and hits once, and tied waves disperse.")

	game.opponent_id = 6
	_fixture_match(game)
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	battle.player.position = Vector2(250, 530)
	battle.enemy.position = Vector2(1400, 530)
	battle.advance(Vector2.ZERO, false, [3])
	for tick in range(battle.player.windup_left):
		battle.advance(Vector2.ZERO, false, [])
	battle.player.position.y = 820.0
	battle.enemy.position.y = 820.0
	var player_hp: int = battle.player.hp
	battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [2])
	var outside_clashes := 0
	for tick in range(75):
		battle.advance(Vector2.ZERO, false, [])
		outside_clashes += battle.ranged_clashes.size()
	_check(outside_clashes == 0 and battle.player.hp < player_hp,
		"A projectile that travels outside Surf's front passes it instead of clashing.")


func _check_ranged_shift(game: Node) -> void:
	game.opponent_id = 258
	for fixture in [[252, 2, "Energy Ball"], [448, 3, "Aura Sphere"]]:
		game.player_id = fixture[0]
		for dodge_tick: int in [4, 9]:
			_fixture_match(game)
			var battle = game.get_node("Battle")
			battle.set_physics_process(false)
			battle.enemy.position = Vector2(ArenaLayout.FLOOR.end.x, 600)
			battle.player.position = battle.enemy.position - Vector2(375, 0)
			var hp: int = battle.enemy.hp
			var dodged := dodge_tick == 4
			battle.advance(Vector2.ZERO, false, [fixture[1]])
			for tick in range(battle.player.windup_left):
				battle.advance(Vector2.ZERO, false, [])
			for tick in range(1, 16):
				battle.advance(Vector2.ZERO, false, [], Vector2.RIGHT, [], false, false, tick == dodge_tick)
			_check(battle.projectiles.is_empty() and (battle.enemy.hp == hp) == dodged,
				"%s is consumed by an active Shift window and hits during Shift startup." % fixture[2])
			if fixture[0] == 448:
				var impact := battle.bursts.any(func(burst: Dictionary) -> bool:
					return burst.kind == "aura_sphere_impact") as bool
				_check(impact == not dodged, "Aura Sphere only shows its shock ring on a successful hit.")


func _check_ash_ranged_clash_pose(game: Node) -> void:
	game.player_id = 65802
	game.opponent_id = 65802
	for fixture: Array in [[Vector2.DOWN, false], [Vector2.LEFT, false], [Vector2.UP, false],
			[Vector2.RIGHT, false], [Vector2.RIGHT, true]]:
		var direction: Vector2 = fixture[0]
		var player_wins: bool = fixture[1]
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		var player = battle.player
		var center := ArenaLayout.FLOOR.get_center()
		player.position = center - direction * 360.0
		battle.enemy.position = center + direction * 360.0
		var attack := Roster.get_move("energy_ball").duplicate()
		attack.windup = 0.0
		attack.always_hits = true
		player.moves[2] = attack
		battle.enemy.moves[2] = attack.duplicate()
		if player_wins:
			battle.enemy.moves[2].power -= 1
		battle.advance(Vector2.ZERO, false, [2], Vector2.ZERO, [2])
		for tick in range(30):
			if not battle.ranged_clashes.is_empty():
				break
			battle.advance(Vector2.ZERO, false, [])
		_check(battle.ranged_clashes.size() == 1, "Ash-Greninja starts the ranged clash.")
		if battle.ranged_clashes.is_empty():
			continue
		var held_cast_pose := true
		for tick in range(150):
			held_cast_pose = held_cast_pose and (
				player.frame.atlas.resource_path.get_file() == "0658-ash-casting-poses.png"
				and battle.enemy.frame.atlas == player.frame.atlas
				and player.frame.region.position.y == (128 if direction == Vector2.UP else 0)
				and battle.enemy.frame.region.position.y == (128 if direction == Vector2.DOWN else 0)
				and player.visual.flip_h == (direction == Vector2.RIGHT)
				and battle.enemy.visual.flip_h == (direction == Vector2.LEFT))
			battle.advance(Vector2.UP, false, [])
		_check(held_cast_pose, "Both Ash-Greninja hold their ranged casting pose for the entire clash.")
		_check(battle.ranged_clashes.is_empty() and battle.enemy.frame.atlas == battle.enemy.idle,
			"The opposing caster returns to idle when the clash ends.")
		if not player_wins:
			_check(player.frame.atlas == player.idle, "The player returns to idle after a clash tie.")
			continue
		var hp_before: int = battle.enemy.hp
		var held_until_damage := true
		for tick in range(40):
			if battle.enemy.hp < hp_before:
				break
			held_until_damage = held_until_damage and player.frame.atlas.resource_path.get_file() == "0658-ash-casting-poses.png"
			battle.advance(Vector2.ZERO, false, [])
		_check(held_until_damage and battle.enemy.hp < hp_before and player.frame.atlas == player.idle,
			"The clash winner holds the casting pose until the surviving shot deals damage.")


func _check_ash_cast_until_impact(game: Node) -> void:
	game.player_id = 65802
	for fixture: Array in [["dark_pulse", false], ["water_shuriken_ash", false], ["dark_pulse", true]]:
		var move_id: String = fixture[0]
		var immune_target: bool = fixture[1]
		game.opponent_id = 92 if immune_target else 255
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		var player = battle.player
		var center := ArenaLayout.FLOOR.get_center()
		player.position = center - Vector2(420, 0)
		battle.enemy.position = center + Vector2(420, 0)
		var attack := Roster.get_move(move_id).duplicate()
		attack.windup = 0.0
		attack.always_hits = true
		if immune_target:
			attack.type = "normal"
		player.moves[2] = attack
		var hp_before: int = battle.enemy.hp
		var held_until_impact := true
		var held_after_flash := false
		var reached_immune_target := false
		battle.advance(Vector2.ZERO, false, [2])
		for tick in range(100):
			reached_immune_target = immune_target and battle.projectiles.any(func(shot: Dictionary) -> bool:
				return shot.has("pulse_stop_distance"))
			if battle.enemy.hp < hp_before or reached_immune_target:
				break
			held_until_impact = held_until_impact and (
				player.frame.atlas.resource_path.get_file() == "0658-ash-casting-poses.png"
				and player.visual.flip_h)
			held_after_flash = held_after_flash or player.attack_flash == 0
			battle.advance(Vector2.ZERO, false, [])
		var resolved: bool = (reached_immune_target and battle.enemy.hp == hp_before) if immune_target else (
			battle.enemy.hp < hp_before)
		_check(resolved and held_until_impact and held_after_flash,
			"Ash-Greninja holds the casting pose until %s resolves." % move_id)
		_check(not battle.projectiles.is_empty()
			and player.frame.atlas.resource_path.get_file() != "0658-ash-casting-poses.png",
			"Ash-Greninja drops the pose after damage or an immune contact even with a remaining shot or trail.")


func _check_ranged_clash(game: Node) -> void:
	game.player_id = 252
	game.opponent_id = 258
	_fixture_match(game)
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	_check(battle.has_method("_clash_winner"), "The battle can compare opposing ranged attacks.")
	if not battle.has_method("_clash_winner"):
		return
	var grass := {"move": {"type": "grass", "power": 40}, "release_frame": 30, "source_speed": 42}
	var water := {"move": {"type": "water", "power": 200}, "release_frame": 20, "source_speed": 200}
	_check(battle._clash_winner(grass, water) == 0, "Super-effectiveness outranks power, release time and speed.")
	var first := {"move": {"type": "normal", "power": 60}, "release_frame": 25, "source_speed": 90}
	var second: Dictionary = first.duplicate(true)
	second.move.power = 70
	second.release_frame = 30
	_check(battle._clash_winner(first, second) == 1, "Without an advantage, power outranks release time.")
	second.move.power = 60
	second.source_speed = 120
	_check(battle._clash_winner(first, second) == 0, "Earlier release outranks speed.")
	second.release_frame = 25
	_check(battle._clash_winner(first, second) == 1, "Simultaneous equal-power shots use the caster's speed.")
	second.source_speed = 90
	_check(battle._clash_winner(first, second) == -1, "Equal attributes, power, release frame and speed are a tie.")

	for outcome in ["hit", "tie", "evade"]:
		var tied: bool = outcome == "tie"
		_fixture_match(game)
		battle = game.get_node("Battle")
		battle.set_physics_process(false)
		battle.player.position = Vector2(300, 560)
		battle.enemy.position = Vector2(ArenaLayout.FLOOR.end.x, 560)
		var player_hp: int = battle.player.hp
		var enemy_hp: int = battle.enemy.hp
		var attack := Roster.get_move("energy_ball").duplicate()
		attack.windup = 0.0
		var reply := attack.duplicate()
		if not tied:
			reply.type = "water"
			reply.power = 100
		battle.player.moves[2] = attack
		battle.enemy.moves[2] = reply
		battle.enemy.panel[5] = battle.player.panel[5]
		battle.advance(Vector2.ZERO, false, [2], Vector2.ZERO, [2] if tied else [])
		if not tied:
			for tick in range(4):
				battle.advance(Vector2.ZERO, false, [])
			battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [2])
		for tick in range(30):
			if not battle.ranged_clashes.is_empty():
				break
			battle.advance(Vector2.ZERO, false, [])
		_check(battle.ranged_clashes.size() == 1 and battle.projectiles.is_empty(),
			"Opposite projectile paths clash even when releases are several frames apart.")
		if battle.ranged_clashes.is_empty():
			continue
		var started: int = battle.frame_number
		var player_start: Vector2 = battle.player.position
		var enemy_start: Vector2 = battle.enemy.position
		for tick in range(149):
			battle.advance(Vector2.DOWN, true, [1], Vector2.UP, [], true, true, true)
		_check(battle.ranged_clashes.size() == 1 and battle.enemy.hp == enemy_hp and battle.player.hp == player_hp,
			"Clashing projectiles deal no damage during the 150-frame hold.")
		_check(battle.player.position == player_start and battle.enemy.position == enemy_start
			and battle.player.height == 0.0 and battle.enemy.height == 0.0 and battle.player.action_slot < 0,
			"Neither fighter can walk, jump, start a dash or Shift during the clash.")
		_check(battle.player.facing.is_equal_approx(player_start.direction_to(enemy_start))
			and battle.enemy.facing.is_equal_approx(enemy_start.direction_to(player_start)),
			"The fighters face each other during a clash despite directional input.")
		battle.advance(Vector2.ZERO, false, [])
		_check(battle.frame_number == started + 150 and battle.ranged_clashes.is_empty(),
			"The clash resolves exactly after two and a half seconds.")
		if tied:
			_check(battle.projectiles.is_empty() and battle.bursts.any(func(burst: Dictionary) -> bool:
				return burst.kind == "ranged_clash_tie"), "A tie bursts in place with no survivor.")
		else:
			_check(battle.projectiles.size() == 1 and battle.projectiles[0].source == battle.player,
				"Only the advantageous projectile resumes flight.")
		var evade_tick := -1
		if outcome == "evade" and not battle.projectiles.is_empty():
			var projectile := battle.projectiles[0] as Dictionary
			var remaining := enemy_start.distance_to(projectile.position) - float(attack.width) * 0.5
			evade_tick = ceili(remaining / (float(projectile.speed) / 60.0)) - 4
		for tick in range(1, 51):
			battle.advance(Vector2.DOWN if tick == 1 else Vector2.ZERO, false, [],
				Vector2.RIGHT, [], false, false, tick == evade_tick)
		_check(battle.player.position.y > player_start.y, "Movement resumes after the clash resolves.")
		_check(battle.player.hp == player_hp and (battle.enemy.hp < enemy_hp) == (outcome == "hit"),
			"Only an unavoided clash winner damages a fighter.")

	_fixture_match(game)
	battle = game.get_node("Battle")
	battle.set_physics_process(false)
	battle.player.position = Vector2(600, 560)
	battle.enemy.position = Vector2(646, 560)
	battle.player.jump_clock = 20
	battle.player.update_height(battle.frame_number)
	var beam := Roster.get_move("ice_beam").duplicate()
	beam.windup = 0.0
	battle.player.moves[2] = beam
	battle.enemy.moves[2] = beam
	var airborne_hp: int = battle.player.hp
	var grounded_hp: int = battle.enemy.hp
	battle.advance(Vector2.ZERO, false, [2], Vector2.ZERO, [2])
	battle.advance(Vector2.ZERO, false, [])
	_check(battle.ranged_clashes.size() == 1 and battle.player.hp == airborne_hp and battle.enemy.hp == grounded_hp,
		"Beam heads clash when their heights enter range during the same tick that their horizontal paths overlap.")
	if battle.ranged_clashes.size() == 1:
		var frost = battle.ranged_clashes[0].first.ice_effect
		for tick in range(120):
			battle.advance(Vector2.ZERO, false, [])
		_check(battle.ice_beams.has(frost) and frost.frost_alpha(0.0, battle.frame_number) == 1.0,
			"Ice Beam's original frost stays visible during the clash.")
		for tick in range(31):
			battle.advance(Vector2.ZERO, false, [])
		_check(frost.stop_frame >= 0, "Ice Beam's original frost begins to thaw when the clash resolves.")


func _check_hydro_pump(game: Node) -> void:
	var move := Roster.get_move("hydro_pump")
	_check(not move.is_empty() and Roster.get_species(658).moves[3] == "hydro_pump"
		and Roster.get_species(65802).moves[3] == "dark_pulse" and not Roster.get_move("dark_pulse").is_empty(),
		"Hydro Pump replaces only normal Greninja's fourth move.")
	if move.is_empty():
		return
	game.player_id = 658
	game.opponent_id = 255
	for mode: String in ["hit", "shift", "clash", "miss"]:
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		battle.player.position = ArenaLayout.FLOOR.position if mode == "hit" else Vector2(260, 620)
		battle.enemy.position = ArenaLayout.FLOOR.end if mode == "hit" else Vector2(1440, 620)
		var hp: int = battle.enemy.hp
		if mode == "miss":
			battle.hit_rng.seed = 1 # First accuracy roll is 98 against Hydro Pump's 80.
		var missed := false
		var evaded := false
		var impact := 0
		var clash_seen := false
		battle.advance(Vector2.ZERO, false, [3])
		_check(battle.player.action_slot == 3 and battle.projectiles.is_empty(),
			"Hydro Pump can start charging before contact, including from opposite corners.")
		for tick in range(238):
			var shoot_fire: bool = mode == "clash" and battle.player.windup_left == 12
			var shift := false
			if mode == "shift" and not battle.projectiles.is_empty():
				var shot: Dictionary = battle.projectiles[0]
				var gap: float = Vector2(shot.position).distance_to(battle.enemy.position)
				shift = gap <= float(move.speed) * 4.0 / 60.0 and gap > float(move.speed) * 3.0 / 60.0
			battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [2] if shoot_fire else [], false, false, shift)
			for notice in battle.feedback_texts:
				missed = missed or notice.text == "未命中"
				evaded = evaded or notice.text == "闪避成功"
			impact += battle.bursts.filter(func(burst: Dictionary) -> bool:
				return burst.kind == "hydro_impact" and burst.left == burst.max).size()
			clash_seen = clash_seen or not battle.ranged_clashes.is_empty()
		_check(missed == (mode == "miss") and evaded == (mode == "shift"),
			"Hydro Pump distinguishes a failed accuracy roll from a successful dodge (%s)." % mode)
		var hit := mode in ["hit", "clash"]
		_check((battle.enemy.hp < hp) == hit and impact == int(hit) and clash_seen == (mode == "clash"),
			"Hydro Pump uses shared contact, Shift and clash rules and plays one impact on a valid hit.")


func _check_swift_chase(game: Node) -> void:
	game.player_id = 252
	game.opponent_id = 258
	_fixture_match(game)
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	battle.player.position = Vector2(360, 330)
	battle.enemy.position = Vector2(1290, 330)
	var before: int = battle.enemy.hp
	battle.advance(Vector2.ZERO, false, [3])
	_check(battle.player.windup_left <= 16, "Swift starts traveling within 16 windup frames for Treecko.")
	for tick in range(battle.player.windup_left):
		battle.advance(Vector2.ZERO, false, [])
	_check(battle.projectiles.size() == 1, "Swift releases one homing star.")
	if battle.projectiles.is_empty():
		return
	var star := battle.projectiles[0] as Dictionary
	var launch_position: Vector2 = star.position
	var away := Vector2(1, 1).normalized()
	battle.advance(Vector2.ZERO, false, [], away)
	var dark_pulse_step := float(Roster.get_move("dark_pulse").speed) / 60.0
	_check(launch_position.distance_to(star.position) + 0.01 >= dark_pulse_step,
		"Swift travels at least as far as Dark Pulse on its first flight frame.")
	for tick in range(11):
		battle.advance(Vector2.ZERO, false, [], away)
	_check(battle.enemy.hp == before and not battle.projectiles.is_empty(),
		"Swift continues tracking a distant moving target during its flight.")
	if not battle.projectiles.is_empty():
		_check(star.direction.y > 0.01 and star.position.y > launch_position.y + 1.0,
			"Swift bends its actual flight path toward its moving target.")
		_check(star.trail.size() <= 4, "The faster star still leaves a short trail.")
	for tick in range(18):
		var previous_hp: int = battle.enemy.hp
		battle.advance(Vector2.ZERO, false, [], away)
		if battle.enemy.hp < previous_hp:
			_check(battle.enemy.hit_flash > 0 and battle.enemy.hit_pose_clock == 0 and battle.bursts.any(func(burst: Dictionary) -> bool:
				return burst.kind == "impact_frames" and burst.left == burst.max),
				"Swift starts the hit pose on the frame that its impact effect appears.")
			break
	_check(battle.enemy.hp < before and battle.projectiles.is_empty(),
		"Swift catches the moving target within thirty flight frames.")


func _check_energy_ball(game: Node) -> void:
	game.player_id = 252
	game.opponent_id = 258
	var swift_speed := float(Roster.get_move("swift").speed)
	for sidestep: bool in [false, true]:
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		battle.player.position = Vector2(320, 610) if sidestep else ArenaLayout.FLOOR.position
		battle.enemy.position = Vector2(1250, 610) if sidestep else ArenaLayout.FLOOR.end
		var hp_before: int = battle.enemy.hp
		battle.advance(Vector2.ZERO, false, [2])
		_check(battle.player.action_slot == 2 and battle.projectiles.is_empty(),
			"Energy Ball can charge from the opposite corner before a projectile exists.")
		for tick in range(battle.player.windup_left):
			battle.advance(Vector2.ZERO, false, [])
		_check(battle.projectiles.size() == 1, "Energy Ball releases one projectile.")
		if battle.projectiles.is_empty():
			continue
		var orb := battle.projectiles[0] as Dictionary
		var heading: Vector2 = orb.direction
		var launch: Vector2 = orb.position
		var movement := Vector2.UP if sidestep else Vector2.ZERO
		battle.advance(Vector2.ZERO, false, [], movement)
		_check(is_equal_approx(launch.distance_to(orb.position), swift_speed / 60.0),
			"Energy Ball travels at Swift's actual flight speed.")
		var impacts := 0
		var edge_fades := 0
		var turned := false
		for tick in range(62):
			battle.advance(Vector2.ZERO, false, [], movement)
			turned = turned or not orb.direction.is_equal_approx(heading)
			for burst in battle.bursts:
				if burst.kind == "energy_ball_impact" and burst.left == burst.max:
					impacts += 1
				elif burst.kind == "energy_ball_fade" and burst.left == burst.max:
					edge_fades += 1
			if battle.projectiles.is_empty():
				break
		_check(battle.projectiles.is_empty() and battle.enemy.hp < hp_before and impacts == 1 and edge_fades == 0,
			"Energy Ball hits across the diagonal or after sidestepping and bursts once.")
		if sidestep:
			_check(turned, "Energy Ball bends toward a sidestepping target.")


func _check_layered_pulses(game: Node) -> void:
	const PULSE_SPEED := 2500.0
	game.opponent_id = 252
	for fixture: Array in [[258, 2], [65802, 3], [254, 2]]:
		game.player_id = fixture[0]
		for dodge: bool in [false, true]:
			_fixture_match(game)
			var battle = game.get_node("Battle")
			battle.set_physics_process(false)
			battle.player.position = Vector2(220, 440)
			battle.enemy.position = Vector2(1250, 440)
			battle.advance(Vector2.ZERO, false, [fixture[1]])
			for tick in range(battle.player.windup_left):
				battle.advance(Vector2.ZERO, false, [])
			_check(battle.projectiles.size() == 1, "A layered pulse uses one projectile for all its rings.")
			if battle.projectiles.is_empty():
				continue
			var pulse: Dictionary = battle.projectiles[0]
			_check(pulse.speed == PULSE_SPEED and pulse.has("pulse_travel"),
				"%s travels at the shared 2500 px/s pulse speed." % pulse.move.name)
			if fixture[0] == 254:
				var dark_pulse := Roster.get_move("dark_pulse")
				_check(pulse.move.get("pulse_frames") == dark_pulse.pulse_frames
					and pulse.move.get("pulse_tint", Color.WHITE) != Color.WHITE,
					"Dragon Pulse uses the Dark Pulse atlas with a color tint.")
			if not pulse.has("pulse_travel"):
				continue
			var hits := 0
			var stops := 0
			var stopped_x := -1.0
			var turned := false
			var hit_budget := ceili(1030.0 / PULSE_SPEED * 60.0)
			var travel_budget := ceili(2420.0 / PULSE_SPEED * 60.0)
			for tick in range(travel_budget):
				var last_hp: int = battle.enemy.hp
				battle.advance(Vector2.ZERO, false, [], Vector2.UP if dodge else Vector2.ZERO)
				turned = turned or not pulse.direction.is_equal_approx(Vector2.RIGHT)
				if battle.enemy.hp < last_hp:
					hits += 1
					stopped_x = pulse.position.x
					_check(tick < hit_budget and stopped_x < battle.enemy.position.x and pulse.pulse_hit,
						"The fast leading ring stops at the opponent's front on the damage frame.")
				for burst: Dictionary in battle.bursts:
					if burst.kind == "pulse_impact" and burst.left == burst.max:
						stops += 1
						_check(burst.texture == pulse.move.pulse_frames and battle.enemy.hp < last_hp
							and burst.color == pulse.move.get("pulse_tint", Color.WHITE),
							"The contact flash uses the matching palette and occurs on the damage frame.")
				if stopped_x >= 0.0:
					_check(is_equal_approx(pulse.position.x, stopped_x),
						"Remaining rings cannot move the wave's contact plane past the target.")
				if battle.projectiles.is_empty():
					break
			_check(hits == 1 and stops == 1 and battle.projectiles.is_empty(),
				"The train hits once before all residual rings fade.")
			if dodge:
				_check(turned, "The pulse rings follow a curved route toward a sidestep.")

	game.player_id = 658
	_fixture_match(game)
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	battle.enemy.hp = 1
	battle.advance(Vector2.ZERO, false, [3])
	for tick in range(70):
		if not battle.result.is_empty():
			break
		battle.advance(Vector2.ZERO, false, [])
	_check(not battle.result.is_empty() and battle.projectiles.size() == 1,
		"A knockout preserves the remaining visible pulse rings.")
	for tick in range(30):
		battle.advance(Vector2.ZERO, false, [])
	_check(battle.projectiles.is_empty(), "The last rings disappear after the knockout.")


func _check_flamethrower(game: Node) -> void:
	game.player_id = 257
	game.opponent_id = 252
	for dodge: bool in [false, true]:
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		battle.player.position = Vector2(220, 650)
		battle.enemy.position = Vector2(1220, 650)
		battle.advance(Vector2.ZERO, false, [2])
		for tick in range(battle.player.windup_left):
			battle.advance(Vector2.ZERO, false, [])
		var hits := 0
		var turned := false
		for tick in range(45):
			var before: int = battle.enemy.hp
			battle.advance(Vector2.ZERO, false, [], Vector2.UP if dodge else Vector2.ZERO)
			if battle.enemy.hp < before:
				hits += 1
				_check(battle.bursts.any(func(burst: Dictionary) -> bool:
					return burst.kind == "impact_frames" and burst.left == burst.max),
					"Flamethrower spawns a fresh spark burst on the damage frame.")
			for effect in battle.projectiles:
				turned = turned or not effect.direction.is_equal_approx(Vector2.RIGHT)
		_check(hits == 1 and battle.projectiles.is_empty(), "Flamethrower's front hits once, then the stream fades.")
		if dodge:
			_check(turned, "The flame front turns toward a moving target.")


func _check_ice_beam_frost(game: Node) -> void:
	game.player_id = 260
	game.opponent_id = 255
	_fixture_match(game)
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	var player = battle.player
	var enemy = battle.enemy
	player.position = ArenaLayout.FLOOR.position
	enemy.position = ArenaLayout.FLOOR.end
	var hp: int = enemy.hp
	battle.advance(Vector2.ZERO, false, [2])
	_check(player.action_slot == 2 and battle.projectiles.is_empty(),
		"Ice Beam begins at the opposite corner and has no flight path during its windup.")
	for tick in range(player.windup_left):
		battle.advance(Vector2.ZERO, false, [])
	var has_frost: bool = battle.projectiles.size() == 1 and battle.projectiles[0].has("ice_effect")
	_check(has_frost, "Ice Beam release creates a visual trail for the live projectile.")
	if not has_frost:
		return
	var ice = battle.projectiles[0].ice_effect
	var expected_step := 24.0
	battle.advance(Vector2.ZERO, false, [])
	_check(is_equal_approx(ice.travel, expected_step) and ice.stop_frame == -1,
		"Ice Beam advances 24 px per frame and the first ice strip covers that distance.")
	var diagonal_budget := ceili(ArenaLayout.FLOOR.size.length() / expected_step)
	for tick in range(diagonal_budget):
		if ice.stop_frame >= 0:
			break
		battle.advance(Vector2.ZERO, false, [])
	var damage: int = hp - enemy.hp
	_check(damage > 0 and ice.impact_frame == ice.stop_frame and ice.travel > 1400.0
		and ice.front.distance_to(enemy.position) <= 11.1 and battle.projectiles.is_empty(),
		"The beam freezes its diagonal route up to the first actual hit and ends collision.")
	for tick in range(25):
		battle.advance(Vector2.ZERO, false, [])
	_check(enemy.hp == hp - damage and ice.frost_alpha(0.0, battle.frame_number)
		> ice.frost_alpha(ice.travel, battle.frame_number),
		"Frost thaws from the impact end and does not apply another hit.")
	for tick in range(60):
		battle.advance(Vector2.ZERO, false, [])
	_check(battle.ice_beams.is_empty(), "The entire completed ice effect is cleared after thawing.")

	_fixture_match(game)
	battle = game.get_node("Battle")
	battle.set_physics_process(false)
	player = battle.player
	enemy = battle.enemy
	player.position = Vector2(400, 505)
	enemy.position = Vector2(1050, 505)
	hp = enemy.hp
	battle.advance(Vector2.ZERO, false, [2])
	for tick in range(player.windup_left):
		battle.advance(Vector2.ZERO, false, [])
	ice = battle.projectiles[0].ice_effect
	var flight_frames := ceili(ArenaLayout.FLOOR.size.x / expected_step) + 1
	var target_before_impact: Vector2 = enemy.position
	for tick in range(flight_frames):
		target_before_impact = enemy.position
		battle.advance(Vector2.ZERO, false, [], Vector2.DOWN if tick < 30 else Vector2.ZERO)
		if ice.stop_frame >= 0:
			break
	_check(enemy.hp < hp and ice.impact_frame == ice.stop_frame and ice.stop_frame >= 0
		and ice.front.y > 540.0 and ice.front.distance_to(target_before_impact) <= 11.0 + enemy.move_speed / 60.0 + 0.1,
		"Ice Beam follows a moving target and stops at contact within the target's final movement step.")
	for tick in range(90):
		battle.advance(Vector2.ZERO, false, [])
	_check(battle.ice_beams.is_empty(), "Missed Ice Beam also finishes thawing.")


func _check_fire_blast(game: Node) -> void:
	var move := Roster.get_move("fire_blast")
	_check(not move.is_empty(), "Fire Blast is registered as a shared move.")
	if move.is_empty():
		return
	_check(move.type == "fire" and move.category == "special" and move.power == 110 and move.accuracy == 85,
		"Fire Blast preserves its Scarlet/Violet move data.")
	var atlas := move.get("fire_blast_frames") as Texture2D
	_check(atlas != null and atlas.get_size() == Vector2(512, 512) and not move.has("impact_frames"),
		"Fire Blast uses its sixteen dedicated atlas cells for all three phases.")
	for fixture: Array in [[4, 18, 515, 255], [5, 22, 502, 255], [6, 29, 488, 255], [6, 19, 488, 6]]:
		var id: int = fixture[0]
		var airborne_target: bool = fixture[3] == 6
		game.player_id = id
		game.opponent_id = fixture[3]
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		var player = battle.player
		var enemy = battle.enemy
		player.position = ArenaLayout.FLOOR.position
		enemy.position = ArenaLayout.FLOOR.end
		if id == 6:
			battle.advance(Vector2.ZERO, true, [], Vector2.ZERO, [], airborne_target)
			for tick in range(8):
				battle.advance(Vector2.ZERO, false, [])
		var before: int = enemy.hp
		# Exercise a Fire Blast set on Charmander independently of its standard Ember set.
		if id == 4:
			player.moves[0] = move
		battle.advance(Vector2.ZERO, false, [0])
		_check(player.action_slot == 0 and player.moves[0] == move and battle.projectiles.is_empty()
			and (id != 6 or player.flight_active()),
			"The U slot casts Fire Blast from the opposite corner, including while Charizard flies.")
		var windup: int = player.windup_left
		for tick in range(windup):
			battle.advance(Vector2.ZERO, false, [])
		_check(battle.projectiles.size() == 1 and battle.projectiles[0].move == move
			and is_equal_approx(battle.projectiles[0].height, player.height),
			"Fire Blast releases one projectile at the caster's current height.")
		var impact_frames := 0
		for tick in range(95):
			battle.advance(Vector2.ZERO, false, [])
			for burst: Dictionary in battle.bursts:
				if burst.kind != "fire_blast_impact":
					continue
				if impact_frames == 0:
					_check(burst.position == enemy.position and is_equal_approx(burst.height, enemy.height)
						and (burst.height > 0.0) == airborne_target and burst.texture == atlas,
						"Fire Blast anchors its dedicated impact at the target on the ground or in the air.")
				impact_frames += 1
		_check(impact_frames == 27, "Fire Blast plays one complete dedicated impact sequence.")
		_check(before - enemy.hp == fixture[1] and player.cooldown_totals[0] == fixture[2]
			and battle.projectiles.is_empty(), "Fire Blast uses the shared special damage and cooldown rules.")


func _check_water_gun_effect(game: Node) -> void:
	var move := Roster.get_move("water_gun")
	var flame_step := float(Roster.get_move("flamethrower").speed) / 60.0
	var atlas := move.get("water_gun_frames") as Texture2D
	_check(move.get("official_move_id", 0) == 55 and atlas != null and atlas.get_size() == Vector2(512, 512),
		"Water Gun uses its dedicated atlas and main-series move index.")
	for fixture: Array in [[258, 1], [656, 2]]:
		game.player_id = fixture[0]
		game.opponent_id = 6
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		var slot: int = fixture[1]
		battle.player.position = Vector2(367, 510)
		battle.enemy.position = Vector2(1240, 510)
		battle.advance(Vector2.ZERO, false, [slot], Vector2.ZERO, [], true)
		_check(battle.player.action_slot == slot and battle.player.moves[slot] == move,
			"Both Water Gun users see the charge on their normal move key.")
		for tick in range(battle.player.windup_left + 8):
			battle.advance(Vector2.ZERO, false, [])
		_check(battle.projectiles.size() == 1 and battle.projectiles[0].path.length > 0.0,
			"Water Gun records its actual curved projectile path for the droplet trail.")
		if battle.projectiles.size() == 1:
			var path = battle.projectiles[0].path
			var travel: float = path.length
			battle.advance(Vector2.ZERO, false, [])
			_check(path.length - travel >= flame_step - 0.01,
				"Water Gun travels at least as far per tick as Flamethrower during flight.")
		var health: int = battle.enemy.hp
		var impact_ticks := 0
		for tick in range(115):
			var target_before_impact: Vector2 = battle.enemy.position
			battle.advance(Vector2.ZERO, false, [], Vector2.UP)
			for burst: Dictionary in battle.bursts:
				if burst.kind != "water_gun_impact":
					continue
				if impact_ticks == 0:
					_check(burst.texture == atlas and burst.height > 0
						and is_equal_approx(burst.height, battle.enemy.height)
						and Vector2(burst.position).distance_to(target_before_impact) < 13.0 + battle.enemy.move_speed / 60.0,
						"Water Gun splashes at the swept contact, using the airborne target's height.")
				impact_ticks += 1
		_check(impact_ticks == 19 and battle.enemy.hp < health and battle.projectiles.is_empty(),
			"Water Gun produces one complete splash from a single projectile hit.")

	game.player_id = 258
	game.opponent_id = 6
	_fixture_match(game)
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	battle.player.position = Vector2(370, 510)
	battle.enemy.position = Vector2(1120, 510)
	battle.advance(Vector2.ZERO, false, [1], Vector2.ZERO, [2])
	for tick in range(100):
		if not battle.ranged_clashes.is_empty():
			break
		battle.advance(Vector2.ZERO, false, [])
	_check(battle.ranged_clashes.size() == 1, "Water Gun can clash with Flamethrower as a single projectile.")
	if not battle.ranged_clashes.is_empty():
		for tick in range(150):
			battle.advance(Vector2.ZERO, false, [])
		_check(battle.projectiles.size() == 1 and battle.projectiles[0].move == move
			and battle.projectiles[0].water_gun_launch_offset == Vector3.ZERO
			and is_zero_approx(battle.projectiles[0].path.length),
			"Winning Water Gun starts its new droplet trail from the clash, not the caster's mouth.")


func _check_squirtle(game: Node) -> void:
	var entry := Roster.get_species(7)
	if entry.is_empty():
		_check(false, "Squirtle is registered in the Scarlet/Violet roster.")
		return
	_check(Roster.stats(entry) == [229, 132, 166, 136, 164, 122]
		and entry.base_exp == 63 and entry.growth_group == "medium_slow"
		and entry.evolves_to == 8 and entry.evolution_level == 16
		and Roster.experience_at(16, entry.growth_group) == 2535
		and Roster.experience_at(17, entry.growth_group) == 3120,
		"Squirtle uses its species data, growth threshold and shared training stats.")
	_check(entry.moves == ["water_gun", "tackle", "aqua_tail", "surf"]
		and entry.learn == ["Lv.3", "Lv.1", "Lv.24", "TM123"],
		"Squirtle's four moves are legal in Scarlet/Violet.")

	game.player_id = 7
	game.opponent_id = 5
	_fixture_match(game)
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	var player = battle.player
	var enemy = battle.enemy
	_check(player.panel == [687, 152, 332, 156, 328, 122] and player.max_stamina == 230
		and is_equal_approx(player.move_speed, 152.851759),
		"Squirtle's battle panel, stamina and movement follow the common formulas.")
	player.position = ArenaLayout.FLOOR.position
	enemy.position = ArenaLayout.FLOOR.end
	var before: int = enemy.hp
	battle.advance(Vector2.ZERO, false, [0], Vector2.ZERO, [])
	_check(player.action_slot == 0 and battle.projectiles.is_empty(),
		"Squirtle can start Water Gun from the opposite corner.")
	for tick in range(75):
		battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(enemy.hp < before and player.cooldown_totals[0] == 233,
		"Squirtle's Water Gun reaches the opposite corner and uses its shared cooldown.")
	player.hit_pose_direction = Vector2(1, 1).normalized()
	player.hit_pose_mirror = true
	player.break_total = 85
	for tick in [84, 55, 15, 1]:
		player.break_left = tick
		player.refresh_pose()
		_check(player.frame.atlas == player.hit_break_atlas and player.visual.flip_h,
			"Squirtle's mirrored break pose keeps the same direction through recovery.")


func _check_wartortle(game: Node) -> void:
	var entry := Roster.get_species(8)
	if entry.is_empty():
		return
	_check(Roster.stats(entry) == [259, 162, 196, 166, 196, 152]
		and entry.base_exp == 142 and entry.growth_group == "medium_slow"
		and entry.evolves_to == 9 and entry.evolution_level == 36,
		"Wartortle uses the Scarlet/Violet species data and shared training stats.")
	game.player_id = 8
	game.opponent_id = 5
	_fixture_match(game)
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	var player = battle.player
	var enemy = battle.enemy
	_check(player.panel == [777, 186, 392, 191, 392, 152] and player.max_stamina == 240
		and is_equal_approx(player.move_speed, 163.27345),
		"Wartortle's effective panel, stamina and movement use the shared formulas.")
	player.position = ArenaLayout.FLOOR.position
	enemy.position = ArenaLayout.FLOOR.end
	var before: int = enemy.hp
	battle.advance(Vector2.ZERO, false, [0])
	_check(player.action_slot == 0 and battle.projectiles.is_empty(),
		"Wartortle winds up Water Pulse against the opposite corner.")
	for tick in range(75):
		battle.advance(Vector2.ZERO, false, [])
	_check(enemy.hp < before and player.cooldown_totals[0] > 0,
		"Wartortle's Water Pulse reaches the opposite corner and starts cooldown.")

	_fixture_match(game)
	battle = game.get_node("Battle")
	battle.set_physics_process(false)
	player = battle.player
	enemy = battle.enemy
	player.position = Vector2(400, 500)
	enemy.position = Vector2(454, 500)
	before = enemy.hp
	battle.advance(Vector2.ZERO, false, [2])
	for tick in range(60):
		if player.action_slot < 0: break
		battle.advance(Vector2.ZERO, false, [])
	_check(enemy.hp < before and player.cooldown_totals[2] == 437,
		"Wartortle resolves Aqua Tail as a front melee hit with shared cooldown.")


func _check_blastoise(game: Node) -> void:
	var entry := Roster.get_species(9)
	_check(not entry.is_empty(), "Blastoise is registered in the Scarlet/Violet roster.")
	if entry.is_empty():
		return
	_check(Roster.stats(entry) == [299, 202, 236, 206, 246, 192]
		and entry.base_exp == 265 and entry.growth_group == "medium_slow"
		and Roster.experience_at(37, entry.growth_group) - Roster.experience_at(36, entry.growth_group) == 3801,
		"Blastoise uses the Scarlet/Violet stats, base experience and level thresholds.")
	_check(entry.moves == ["rock_slide", "liquidation", "aura_sphere", "surf"]
		and entry.learn == ["TM086", "TM110", "TM112", "TM123"],
		"Blastoise uses its updated Scarlet/Violet TM loadout.")

	var expected_cooldowns := [361, 402, 381, 464]
	for slot in range(expected_cooldowns.size()):
		game.player_id = 9
		game.opponent_id = 5
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		var player = battle.player
		var enemy = battle.enemy
		_check(player.panel == [897, 232, 472, 237, 492, 192] and player.max_stamina == 252
			and is_equal_approx(player.move_speed, 175.1269),
			"Blastoise's battle stats follow the shared formulas.")
		player.position = ArenaLayout.FLOOR.position
		enemy.position = ArenaLayout.FLOOR.end
		var before: int = enemy.hp
		battle.advance(Vector2.ZERO, false, [slot])
		_check(player.action_slot == slot and player.windup_left > 0 and enemy.hp == before,
			"Blastoise can start slot %d from the opposite corner." % slot)
		for tick in range(135):
			battle.advance(Vector2.ZERO, false, [])
		_check(enemy.hp < before and player.cooldown_totals[slot] == expected_cooldowns[slot],
			"Blastoise's slot %d hits across the court and uses its shared cooldown." % slot)



func _check_seed_bomb_effect(game: Node) -> void:
	var move := Roster.get_move("seed_bomb")
	var atlas := move.get("seed_bomb_frames") as Texture2D
	_check(atlas != null and atlas.get_size() == Vector2(512, 512),
		"Seed Bomb loads the dedicated four-by-four atlas.")
	for species_id in [1, 3, 497]:
		game.player_id = species_id
		game.opponent_id = 258
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		battle.player.position = ArenaLayout.FLOOR.position + Vector2(30, 30)
		battle.enemy.position = ArenaLayout.FLOOR.end - Vector2(30, 30)
		var slot: int = Roster.get_species(species_id).moves.find("seed_bomb")
		var health: int = battle.enemy.hp
		battle.advance(Vector2.ZERO, false, [slot], Vector2.ZERO, [])
		_check(battle.player.action_slot == slot and battle.player.windup_left > 0,
			"Seed Bomb starts its windup across the full court.")
		var flight_seen := false
		var impact_ticks := 0
		for tick in range(100):
			battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
			for shot: Dictionary in battle.projectiles:
				flight_seen = flight_seen or (shot.move == move and shot.has("seed_bomb_launch_offset"))
			for burst: Dictionary in battle.bursts:
				if burst.kind == "seed_bomb_impact":
					impact_ticks += 1
					_check(burst.texture == atlas, "Seed Bomb plays the dedicated impact atlas.")
		_check(flight_seen and impact_ticks == 16 and battle.enemy.hp < health
			and battle.projectiles.is_empty(),
			"Seed Bomb flies across the diagonal and produces one complete impact on contact.")

	game.player_id = 1
	game.opponent_id = 258
	_fixture_match(game)
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	battle.player.position = Vector2(370, 510)
	battle.enemy.position = Vector2(1120, 510)
	battle.advance(Vector2.ZERO, false, [2], Vector2.ZERO, [1])
	for tick in range(100):
		if not battle.ranged_clashes.is_empty():
			break
		battle.advance(Vector2.ZERO, false, [])
	_check(battle.ranged_clashes.size() == 1, "Seed Bomb still clashes with Water Gun on contact.")
	if not battle.ranged_clashes.is_empty():
		for tick in range(150):
			battle.advance(Vector2.ZERO, false, [])
		_check(battle.projectiles.size() == 1 and battle.projectiles[0].move == move
			and battle.projectiles[0].get("seed_bomb_launch_offset") == Vector3.ZERO,
			"Winning Seed Bomb resumes flight from the clash without replaying its caster offset.")


func _check_leaf_storm_and_attack_stages(game: Node) -> void:
	var move := Roster.get_move("leaf_storm")
	var atlas := move.get("leaf_storm_frames") as Texture2D
	_check(atlas != null and atlas.get_size() == Vector2(512, 512) and not move.has("energy_ball_effect"),
		"Leaf Storm uses its own tornado atlas.")
	var venusaur := Roster.get_species(3)
	_check(venusaur.moves == ["power_whip", "seed_bomb", "leaf_storm", "earthquake"]
		and venusaur.learn[2] == "TM159" and move.get("official_move_id") == 437
		and move.get("category") == "special" and move.get("type") == "grass"
		and move.get("power") == 130 and move.get("accuracy") == 90 and move.get("kind") == "projectile",
		"Venusaur's O slot uses the Scarlet/Violet TM159 Leaf Storm.")
	_check("magical_leaf" in Roster.get_species(1).moves and "sludge_bomb" in Roster.get_species(2).moves,
		"Bulbasaur and Ivysaur use different ranged moves.")
	if move.is_empty():
		return

	game.player_id = 497
	game.opponent_id = 4
	_fixture_match(game)
	var serperior_battle = game.get_node("Battle")
	serperior_battle.set_physics_process(false)
	serperior_battle.player.position = ArenaLayout.FLOOR.position + Vector2(30, 30)
	serperior_battle.enemy.position = ArenaLayout.FLOOR.end - Vector2(30, 30)
	var target_hp: int = serperior_battle.enemy.hp
	serperior_battle.advance(Vector2.ZERO, false, [3], Vector2.ZERO, [])
	_check(serperior_battle.player.action_slot == 3 and serperior_battle.player.windup_left > 0,
		"Serperior starts Leaf Storm from the opposite corner.")
	for tick in range(100):
		serperior_battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	_check(serperior_battle.enemy.hp < target_hp, "Serperior's Leaf Storm hits across the diagonal.")

	game.player_id = 3
	game.opponent_id = 4
	_fixture_match(game)
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	var player = battle.player
	var enemy = battle.enemy
	var special_attack: int = player.panel[3]
	var physical_attack: int = player.panel[1]
	_check(player.effective_attack("special_attack") == special_attack
		and player.effective_attack("attack") == physical_attack, "New battles start both attack stages at zero.")
	for cast in range(4):
		player.position = ArenaLayout.FLOOR.position + Vector2(30, 30)
		enemy.position = ArenaLayout.FLOOR.end - Vector2(30, 30)
		enemy.hp = enemy.panel[0]
		enemy.stamina = enemy.max_stamina
		player.cooldowns[2] = 0
		var before: int = player.effective_attack("special_attack")
		battle.advance(Vector2.ZERO, false, [2], Vector2.ZERO, [])
		_check(player.action_slot == 2, "Leaf Storm starts across the diagonal without a range gate.")
		var flew := false
		for tick in range(100):
			battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
			if not battle.projectiles.is_empty():
				flew = true
				_check(player.effective_attack("special_attack") == before, "Flight does not consume the stage drop.")
				_check(battle.projectiles[0].has("path"),
					"The leaf tornado follows the real projectile path.")
			if enemy.hp < enemy.panel[0]:
				break
		var base := floorf(42.0 * 130.0 * before / float(enemy.panel[4]) / 50.0) + 2.0
		var damage := floori(base * 1.5 * 0.5 * 0.65 * 0.60)
		var stamina_loss := 15.0 * (130.0 / 80.0) * (2.0 * before / (before + float(enemy.panel[4]))) * sqrt(0.5)
		var after := floori(float(special_attack) * 2.0 / float(2 + mini(6, (cast + 1) * 2)))
		var expected_text := "特攻大幅下降" if cast < 3 else "特攻已降至最低"
		_check(flew and enemy.panel[0] - enemy.hp == damage
			and is_equal_approx(enemy.max_stamina - enemy.stamina, stamina_loss)
			and player.effective_attack("special_attack") == after,
			"Leaf Storm uses the current special attack for HP and stamina damage before its capped drop.")
		_check(battle.feedback_texts.any(func(item: Dictionary) -> bool:
			return item.fighter == player and item.text == expected_text),
			"The attack-stage message floats beside the caster.")
		_check(battle.bursts.any(func(burst: Dictionary) -> bool:
			return burst.kind == "leaf_storm_impact" and burst.texture == atlas),
			"A connecting leaf tornado plays the dedicated impact at contact.")
		_check(player.effective_attack("attack") == physical_attack and player.panel[3] == special_attack,
			"The stage drop changes neither physical attack nor the base battle panel.")
		for tick in range(45):
			battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])

	var multipliers := [0.25, 2.0 / 7.0, 1.0 / 3.0, 0.4, 0.5, 2.0 / 3.0, 1.0,
		1.5, 2.0, 2.5, 3.0, 3.5, 4.0]
	player.change_attack_stage("attack", -20)
	for multiplier: float in multipliers:
		_check(player.effective_attack("attack") == floori(physical_attack * multiplier),
			"Each physical attack stage uses the main-series multiplier.")
		player.change_attack_stage("attack", 1)
	_check(player.change_attack_stage("attack", 1) == 0,
		"Physical attack is capped at plus six.")
	enemy.hp = enemy.panel[0]
	var seed := Roster.get_move("seed_bomb")
	var physical_base := floorf(42.0 * float(seed.power) * physical_attack * 4.0 / float(enemy.panel[2]) / 50.0) + 2.0
	battle._apply_hit({"source": player, "target": enemy, "move": seed}, false, player.hp)
	_check(enemy.panel[0] - enemy.hp == floori(physical_base * 1.5 * 0.5 * 0.65 * 0.60),
		"A physical move reads the boosted physical attack while special attack is at minus six.")
	player.change_attack_stage("special_attack", 1)
	battle._apply_attack_stage_changes(player, {"special_attack": -2})
	_check(battle.feedback_texts.back().text == "特攻下降",
		"A nominal two-stage drop shows a one-stage message when capped.")
	battle._apply_attack_stage_changes(enemy, {"attack": 1})
	_check(battle.feedback_texts.back().text == "物攻上升", "One-stage increases use the normal rise message.")
	battle._apply_attack_stage_changes(enemy, {"attack": 2})
	_check(battle.feedback_texts.back().text == "物攻大幅上升", "Two-stage increases use the sharp rise message.")

	_fixture_match(game)
	battle = game.get_node("Battle")
	battle.set_physics_process(false)
	player = battle.player
	enemy = battle.enemy
	player.position = Vector2(370, 510)
	enemy.position = Vector2(1120, 510)
	battle.advance(Vector2.ZERO, false, [2], Vector2.ZERO, [])
	while battle.projectiles.is_empty() and player.windup_left > 0:
		battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	for tick in range(45):
		if battle.projectiles.is_empty():
			break
		var evade: bool = battle.projectiles[0].position.distance_to(enemy.position) < 170.0
		battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [], false, false, evade)
	_check(enemy.hp == enemy.panel[0] and player.effective_attack("special_attack") == special_attack
		and battle.feedback_texts.any(func(item: Dictionary) -> bool: return item.text == "闪避成功"),
		"Rematches reset stages and a dodged Leaf Storm does not lower the caster's special attack.")
	_check(battle.bursts.any(func(burst: Dictionary) -> bool: return burst.kind == "leaf_storm_fade")
		and not battle.bursts.any(func(burst: Dictionary) -> bool: return burst.kind == "leaf_storm_impact"),
		"A dodged tornado only scatters, without its hit flash.")

	game.opponent_id = 258
	_fixture_match(game)
	battle = game.get_node("Battle")
	battle.set_physics_process(false)
	battle.player.position = Vector2(260, 510)
	battle.enemy.position = Vector2(1370, 510)
	battle.advance(Vector2.ZERO, false, [2], Vector2.ZERO, [1])
	for tick in range(100):
		if not battle.ranged_clashes.is_empty():
			break
		battle.advance(Vector2.ZERO, false, [])
	_check(battle.ranged_clashes.size() == 1 and battle.player.effective_attack("special_attack") == special_attack,
		"The leaf tornado can clash across the arena without applying its attack-stage drop.")
	if not battle.ranged_clashes.is_empty():
		var contact: Vector2 = battle.ranged_clashes[0].position
		for tick in range(150):
			battle.advance(Vector2.ZERO, false, [])
		_check(battle.projectiles.size() == 1 and battle.projectiles[0].move == move
			and battle.projectiles[0].has("path") and battle.projectiles[0].path.points[0] == contact,
			"The winning leaf tornado rebuilds its trail from the clash contact.")


func _check_power_whip(game: Node) -> void:
	var move := Roster.get_move("power_whip")
	_check(move.get("kind") == "projectile" and move.get("power_whip_effect", false)
		and move.get("category") == "physical" and move.get("power") == 120,
		"Power Whip is a physical soft-lock ranged attack with its own vine effect.")
	if move.get("kind") != "projectile":
		return
	for species_id in [2, 3]:
		game.player_id = species_id
		game.opponent_id = 252
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		battle.player.position = ArenaLayout.FLOOR.position + Vector2(30, 30)
		battle.enemy.position = ArenaLayout.FLOOR.end - Vector2(30, 30)
		var slot: int = Roster.get_species(species_id).moves.find("power_whip")
		var health: int = battle.enemy.hp
		battle.advance(Vector2.ZERO, false, [slot], Vector2.ZERO, [])
		_check(battle.player.action_slot == slot, "Both Power Whip users can wind up from the opposite corner.")
		var whip_path = null
		for tick in range(105):
			battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
			if not battle.projectiles.is_empty():
				whip_path = battle.projectiles[0].get("path")
			if battle.enemy.hp < health:
				break
		_check(whip_path != null and whip_path.length > 400.0 and battle.enemy.hp < health,
			"Power Whip follows an arena-wide path and deals damage on contact.")
		_check(battle.bursts.any(func(burst: Dictionary) -> bool: return burst.kind == "power_whip_impact")
			and battle.bursts.any(func(burst: Dictionary) -> bool: return burst.kind == "power_whip_retract"),
			"One connecting whip triggers the cross-cut and retracts the same two vines.")
		health = battle.enemy.hp
		for tick in range(24):
			battle.advance(Vector2.ZERO, false, [])
		_check(battle.enemy.hp == health, "The two vines do not each deal damage.")

	game.player_id = 3
	game.opponent_id = 252
	_fixture_match(game)
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	battle.player.position = Vector2(320, 510)
	battle.enemy.position = Vector2(1140, 510)
	battle.advance(Vector2.ZERO, false, [0])
	for tick in range(80):
		var evade: bool = (not battle.projectiles.is_empty()
			and battle.projectiles[0].position.distance_to(battle.enemy.position) < 162.0)
		battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [], false, false, evade)
		if battle.feedback_texts.any(func(item: Dictionary) -> bool: return item.text == "闪避成功"):
			break
	_check(battle.enemy.hp == battle.enemy.panel[0]
		and battle.bursts.any(func(burst: Dictionary) -> bool: return burst.kind == "power_whip_retract")
		and not battle.bursts.any(func(burst: Dictionary) -> bool: return burst.kind == "power_whip_impact"),
		"A dodged whip retracts without a hit flash or damage.")

	for fixture: Array in [[258, 1, true], [6, 2, false]]:
		game.opponent_id = fixture[0]
		_fixture_match(game)
		battle = game.get_node("Battle")
		battle.set_physics_process(false)
		battle.player.position = Vector2(250, 510)
		battle.enemy.position = Vector2(1380, 510)
		battle.advance(Vector2.ZERO, false, [0], Vector2.ZERO, [fixture[1]])
		for tick in range(100):
			if not battle.ranged_clashes.is_empty():
				break
			battle.advance(Vector2.ZERO, false, [])
		_check(battle.ranged_clashes.size() == 1 and battle.projectiles.is_empty(),
			"The extending vine tips enter a real clash with the opposing shot.")
		if battle.ranged_clashes.is_empty():
			continue
		var clash: Dictionary = battle.ranged_clashes[0]
		var shot: Dictionary = clash.first if clash.first.move == move else clash.second
		var path = shot.get("path")
		for tick in range(150):
			battle.advance(Vector2.ZERO, false, [])
		if fixture[2]:
			_check(battle.projectiles.size() == 1 and battle.projectiles[0].move == move
				and battle.projectiles[0].path == path,
				"A winning whip remains connected to its caster and continues from the clash.")
		else:
			_check(battle.projectiles.size() == 1 and battle.projectiles[0].move != move
				and battle.bursts.any(func(burst: Dictionary) -> bool: return burst.kind == "power_whip_retract"),
				"A losing whip recoils while the victor resumes.")


func _check_rock_slide(game: Node) -> void:
	game.player_id = 259
	game.opponent_id = 656
	var aura_step := float(Roster.get_move("aura_sphere").speed) / 60.0
	for mode: String in ["ground", "air", "dodge"]:
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		var player = battle.player
		var enemy = battle.enemy
		enemy.position = Vector2(ArenaLayout.FLOOR.end.x, 610)
		player.position = enemy.position - Vector2(840, 0)
		var health: int = enemy.hp
		battle.advance(Vector2.ZERO, false, [0])
		_check(player.action_slot == 0, "Marshtomp casts Rock Slide from its normal skill slot.")
		var windup: int = player.windup_left
		for tick in range(windup):
			battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [], mode == "air" and tick == windup - 1)
		_check(battle.projectiles.size() == 1 and battle.projectiles[0].get("path") != null,
			"One tracked Rock Slide projectile carries the boulder cluster.")
		var reacted := false
		var contacts := 0
		var hit_frames := 0
		for tick in range(95):
			var gap := INF
			if not battle.projectiles.is_empty():
				gap = Vector2(battle.projectiles[0].position).distance_to(enemy.position)
			var dodge := mode == "dodge" and not reacted and gap <= 205.0
			reacted = reacted or dodge
			var before: int = enemy.hp
			battle.advance(Vector2.ZERO, false, [], Vector2.RIGHT, [], false, false, dodge)
			if tick == 0 and battle.projectiles.size() == 1:
				_check(float(battle.projectiles[0].path.length) >= aura_step - 0.01,
					"Rock Slide travels at least as far per flight tick as Aura Sphere.")
			if enemy.hp < before:
				hit_frames += 1
			for burst: Dictionary in battle.bursts:
				if burst.left != burst.max or burst.kind not in ["rock_slide_impact", "rock_slide_miss"]:
					continue
				contacts += 1
				_check((burst.kind == "rock_slide_miss") == (mode == "dodge"),
					"Rock Slide separates a successful hit from stones that tumble past a dodge.")
				if mode != "dodge":
					_check(burst.get("grounded", false) == (mode == "ground") and (float(burst.height) > 25.0) == (mode == "air"),
						"Rock Slide keeps its impact at the contact height and reserves floor dust for grounded hits.")
		var expected_hits := 0 if mode == "dodge" else 1
		_check(contacts == 1 and hit_frames == expected_hits and (enemy.hp < health) == (expected_hits == 1),
			"Rock Slide resolves the %s scenario with one effect and the correct damage count." % mode)


func _check_air_cutter_effect(game: Node) -> void:
	var move := Roster.get_move("air_cutter")
	var atlas := move.get("air_cutter_frames") as Texture2D
	_check(move.get("official_move_id") == 314 and move.get("power") == 60 and move.get("accuracy") == 95
		and move.get("category") == "special" and atlas != null and atlas.get_size() == Vector2(512, 512),
		"Air Cutter uses its main-series index and dedicated sixteen-cell atlas.")
	for airborne: bool in [false, true]:
		game.player_id = 6
		game.opponent_id = 6 if airborne else 255
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		battle.player.position = ArenaLayout.FLOOR.position
		battle.enemy.position = ArenaLayout.FLOOR.end
		if airborne:
			battle.advance(Vector2.ZERO, true, [], Vector2.ZERO, [], true)
			for tick in range(8):
				battle.advance(Vector2.ZERO, false, [])
		var health: int = battle.enemy.hp
		var origin: Vector2 = battle.player.position
		battle.advance(Vector2.ZERO, false, [1])
		_check(battle.player.action_slot == 1 and battle.player.moves[1] == move
			and battle.player.flight_active() == airborne,
			"Charizard can use I to charge Air Cutter on the ground or in flight across the arena.")
		for tick in range(battle.player.windup_left):
			battle.advance(Vector2.ZERO, false, [])
		_check(battle.projectiles.size() == 1 and battle.projectiles[0].move == move
			and is_equal_approx(battle.projectiles[0].height, battle.player.height)
			and battle.player.frame.atlas == battle.player.flight and battle.player.position == origin,
			"One tracked wind blade starts at Charizard's current height during the wing flap.")
		var impact_ticks := 0
		var hits := 0
		for tick in range(95):
			var before: int = battle.enemy.hp
			battle.advance(Vector2.ZERO, false, [], Vector2.UP)
			hits += int(battle.enemy.hp < before)
			for burst: Dictionary in battle.bursts:
				if burst.kind == "air_cutter_impact":
					if impact_ticks == 0:
						_check(is_equal_approx(burst.height, battle.enemy.height) and burst.texture == atlas,
							"The blade splits at the target's actual height.")
					impact_ticks += 1
		_check(impact_ticks == 17 and hits == 1 and battle.enemy.hp < health
			and battle.player.cooldown_totals[1] == 291 and battle.projectiles.is_empty(),
			"Air Cutter hits once and completes its impact animation and shared cooldown.")

	game.player_id = 6
	game.opponent_id = 258
	_fixture_match(game)
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	battle.player.position = Vector2(350, 500)
	battle.enemy.position = Vector2(1190, 500)
	battle.advance(Vector2.ZERO, false, [1], Vector2.ZERO, [1])
	for tick in range(100):
		if not battle.ranged_clashes.is_empty():
			break
		battle.advance(Vector2.ZERO, false, [])
	_check(battle.ranged_clashes.size() == 1, "Air Cutter clashes as one projectile.")
	if not battle.ranged_clashes.is_empty():
		for tick in range(150):
			battle.advance(Vector2.ZERO, false, [])
		_check(battle.projectiles.size() == 1 and battle.projectiles[0].move == move
			and is_zero_approx(battle.projectiles[0].path.length),
			"Winning Air Cutter leaves the clash as a single wind blade with a fresh wake.")


func _check_psyshock_effect(game: Node) -> void:
	var move := Roster.get_move("psyshock")
	_check(move.get("psyshock_effect", false) and not move.has("pulse_frames")
		and move.get("uses_physical_defense", false), "Psyshock uses its dedicated waves and targets Defense.")
	game.player_id = 280
	game.opponent_id = 258
	_fixture_match(game)
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	battle.player.position = ArenaLayout.FLOOR.position + Vector2(30, 30)
	battle.enemy.position = ArenaLayout.FLOOR.end - Vector2(30, 30)
	var full_hp: int = battle.enemy.hp
	battle.advance(Vector2.ZERO, false, [1])
	var travelled := false
	for tick in range(100):
		battle.advance(Vector2.ZERO, false, [])
		if not battle.projectiles.is_empty():
			var path = battle.projectiles[0].get("path")
			travelled = travelled or (path != null and path.length > 400.0)
		if battle.enemy.hp < full_hp:
			break
	_check(travelled and battle.enemy.hp < full_hp
		and battle.bursts.any(func(burst: Dictionary) -> bool: return burst.kind == "psyshock_impact"),
		"Psyshock follows its path across the diagonals and creates one dedicated impact.")
	_check(battle.projectiles.size() == 1 and battle.projectiles[0].has("psyshock_until"),
		"Psyshock leaves the continuous beam visible briefly after contact.")
	var hit_hp: int = battle.enemy.hp
	for tick in range(25):
		battle.advance(Vector2.ZERO, false, [])
	_check(battle.enemy.hp == hit_hp and battle.projectiles.is_empty(),
		"The three Psyshock waves only damage once and fade out.")

	_fixture_match(game)
	battle = game.get_node("Battle")
	battle.set_physics_process(false)
	battle.player.position = Vector2(280, 510)
	battle.enemy.position = Vector2(1350, 510)
	battle.advance(Vector2.ZERO, false, [1], Vector2.ZERO, [1])
	for tick in range(100):
		if not battle.ranged_clashes.is_empty():
			break
		battle.advance(Vector2.ZERO, false, [])
	_check(battle.ranged_clashes.size() == 1, "Psyshock still participates in ranged clashes.")
	if not battle.ranged_clashes.is_empty():
		var contact: Vector2 = battle.ranged_clashes[0].position
		var clash: Dictionary = battle.ranged_clashes[0]
		var shot: Dictionary = clash.first if clash.first.move == move else clash.second
		var original_path = shot.path
		for tick in range(150):
			battle.advance(Vector2.ZERO, false, [])
		_check(battle.projectiles.size() == 1 and battle.projectiles[0].move == move
			and battle.projectiles[0].path == original_path and original_path.points[-1] == contact,
			"Winning Psyshock extends its continuous waves from the actual clash contact.")


func _check_magical_leaf_effect(game: Node) -> void:
	var move := Roster.get_move("magical_leaf")
	_check(move.get("magical_leaf_effect", false) and move.kind == "homing"
		and move.get("always_hits", false), "Magical Leaf keeps strong lock and uses its own leaf blades.")
	game.player_id = 1
	game.opponent_id = 258
	_fixture_match(game)
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	battle.player.position = ArenaLayout.FLOOR.position + Vector2(30, 30)
	battle.enemy.position = ArenaLayout.FLOOR.end - Vector2(30, 30)
	var health: int = battle.enemy.hp
	battle.advance(Vector2.ZERO, false, [3])
	for tick in range(100):
		battle.advance(Vector2.ZERO, false, [])
		if battle.enemy.hp < health:
			break
	_check(battle.enemy.hp < health and battle.bursts.any(
		func(burst: Dictionary) -> bool: return burst.kind == "magical_leaf_impact"),
		"Magical Leaf can hit across the arena and renders its own burst.")
	health = battle.enemy.hp
	for tick in range(20):
		battle.advance(Vector2.ZERO, false, [])
	_check(battle.enemy.hp == health, "The leaf blades share one damage event.")


func _check_full_court_targeting(game: Node) -> void:
	game.opponent_id = 256
	var tested := {}
	for species in Roster.all():
		for slot in range(species.moves.size()):
			var move_id: String = species.moves[slot]
			var move := Roster.get_move(move_id)
			if move.kind not in ["projectile", "homing"] or tested.has(move_id):
				continue
			tested[move_id] = true
			if move.kind == "homing":
				_check(move.get("always_hits", false), "Only a move with a guaranteed-hit rule can home.")
			game.player_id = species.get("playtest_id", species.id)
			game._show_battle()
			var battle = game.get_node("Battle")
			battle.set_physics_process(false)
			battle.player.position = ArenaLayout.FLOOR.position
			battle.enemy.position = ArenaLayout.FLOOR.end
			var before: int = battle.enemy.hp
			var speed_before: float = battle.enemy.move_speed
			battle.advance(Vector2.ZERO, false, [slot])
			_check(battle.player.action_slot == slot, "%s can target the opposite corner." % move.name)
			var flight_budget := ceili(ArenaLayout.FLOOR.size.length() / float(move.speed) * 60.0)
			for tick in range(flight_budget + battle.player.windup_left + 40):
				battle.advance(Vector2.ZERO, false, [])
			if move_id == "solar_beam":
				_check(battle.player.solar_charge.active() and battle.enemy.hp == before,
					"Solar Beam stores its first cast without dealing damage.")
				for tick in battle.player.cooldowns[slot]:
					battle.advance(Vector2.ZERO, false, [])
				battle.advance(Vector2.ZERO, false, [slot])
				for tick in range(flight_budget + battle.player.windup_left + 40):
					battle.advance(Vector2.ZERO, false, [])
			if move.get("status_effect") == "string_shot":
				_check(battle.enemy.hp == before and battle.enemy.move_speed < speed_before,
					"String Shot slows the target from the opposite corner without HP damage.")
			elif move.get("status_effect") == "stage":
				_check(battle.enemy.hp == before and battle.enemy.stages.accuracy == -1,
					"%s lowers accuracy by one stage across the arena without damage." % move.name)
			else:
				_check(battle.enemy.hp < before, "%s can hit across the entire arena." % move.name)
			await process_frame
	print("Full court ranged sweep: ", tested.size(), " moves, errors=", errors)

	game.player_id = 252
	game.opponent_id = 255
	_fixture_match(game)
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	battle.player.position = ArenaLayout.FLOOR.position
	battle.enemy.position = ArenaLayout.FLOOR.end
	battle.frame_number = 60
	battle.enemy.cooldowns[1] = 600
	battle.enemy.cooldowns[2] = 1
	_check(battle._computer_input().slot == 3, "The AI can choose a strong-lock move from the opposite corner.")
	battle.ai_attack_pause = 0
	battle.enemy.cooldowns[2] = 0
	battle.enemy.cooldowns[3] = 1
	_check(battle._computer_input().slot == 2, "The AI can choose a soft-lock move from the opposite corner.")
	var before: int = battle.enemy.hp
	battle.advance(Vector2.ZERO, false, [2])
	for tick in range(battle.player.windup_left):
		battle.advance(Vector2.ZERO, false, [])
	for tick in range(35):
		battle.advance(Vector2.ZERO, false, [], Vector2.UP)
	for tick in range(280):
		battle.advance(Vector2.ZERO, false, [])
	_check(battle.enemy.hp < before and battle.projectiles.is_empty(),
		"A long-range soft-lock projectile hits despite a sidestep and then expires.")


func _check_computer_pressure(game: Node) -> void:
	game.player_id = 252
	game.opponent_id = 255
	_fixture_match(game)
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	battle.player.position = Vector2(400, 560)
	battle.enemy.position = Vector2(1080, 560)
	battle.frame_number = 60
	battle.enemy.cooldowns[0] = 600 # Scratch is now a full-court dash.
	battle.enemy.cooldowns[1] = 600
	battle.enemy.cooldowns[3] = 600
	battle.enemy.cooldowns[2] = 80
	var input: Dictionary = battle._computer_input()
	_check(input.slot < 0 and input.direction.x < -0.1 and absf(input.direction.y) > 0.1,
		"An opponent with no usable attack closes distance diagonally while its ranged move recharges.")
	var approach: Vector2 = input.direction
	for tick in range(12):
		battle.advance(Vector2.ZERO, false, [], input.direction)
		input = battle._computer_input()
	_check(input.direction.is_equal_approx(approach),
		"The approach commits to one direction for at least a quarter second.")

	battle.enemy.cooldowns[2] = 0
	input = battle._computer_input()
	_check(input.slot == 2, "Ready ranged fire takes priority over a ready full-court charge.")
	var position_before_attack: Vector2 = battle.enemy.position
	battle.advance(Vector2.ZERO, false, [], input.direction, [2])
	battle.enemy.cooldowns[3] = 0
	var free_frames := 0
	var next_slot := -1
	for tick in range(200):
		var free: bool = battle.enemy.can_act()
		input = battle._computer_input()
		if input.slot >= 0:
			next_slot = input.slot
			break
		if free:
			free_frames += 1
		battle.advance(Vector2.ZERO, false, [], input.direction)
	_check(free_frames >= 27 and free_frames <= 45 and next_slot == 3,
		"The opponent resumes pressure after 27–45 free frames when an attack is ready.")
	_check(battle.enemy.position.distance_to(position_before_attack) > 30.0,
		"The opponent changes position between attacks.")

	battle.enemy.stamina = 20.0
	battle.enemy.position = Vector2(700, 560)
	battle.player.position = Vector2(575, 560)
	battle.enemy.cooldowns[3] = 0
	input = battle._computer_input()
	_check(input.slot < 0 and input.direction.x > 0.1,
		"A low-stamina opponent creates space even when it can afford a ready attack.")

	battle.enemy.stamina = 40.0
	battle.enemy.position = Vector2(ArenaLayout.FLOOR.end.x, 560.0)
	battle.player.position = battle.enemy.position + Vector2.LEFT * 50.0
	input = battle._computer_input()
	_check(input.direction.dot(Vector2.LEFT) <= 0.001 and absf(input.direction.y) > 0.25,
		"A ranged opponent backs off along the wall when the player crowds it.")
	battle.player.moves[0] = Roster.get_move("earthquake")
	battle.player.action_slot = 0
	battle.player.windup_left = 3
	battle.player.action_started = battle.frame_number - 12
	battle.ai_attack_pause = 20
	input = battle._computer_input()
	_check(not input.jump and input.slot < 0, "The opponent saves stamina if it is too late to jump over a ground attack.")


func _check_computer_ground_attack(game: Node) -> void:
	game.player_id = 252
	game.opponent_id = 254
	_fixture_match(game)
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	battle.player.position = ArenaLayout.FLOOR.position
	battle.enemy.position = ArenaLayout.FLOOR.end
	battle.frame_number = 80
	for slot in range(3):
		battle.enemy.cooldowns[slot] = 600
	var player_hp: int = battle.player.hp
	var input: Dictionary = battle._computer_input()
	_check(input.slot == 3, "The opponent starts arena-wide Earthquake against a grounded target at the opposite corner.")
	battle.advance(Vector2.ZERO, false, [], input.direction, [3])
	for tick in range(42):
		input = battle._computer_input()
		battle.advance(Vector2.ZERO, false, [], input.direction)
	_check(battle.player.hp < player_hp, "The AI's Earthquake hits the stationary opposite-corner target.")

	game.player_id = 254
	game.opponent_id = 255
	_fixture_match(game)
	battle = game.get_node("Battle")
	battle.set_physics_process(false)
	battle.player.position = ArenaLayout.FLOOR.position
	battle.enemy.position = ArenaLayout.FLOOR.end
	battle.frame_number = 80
	battle.ai_attack_pause = 45
	var enemy_hp: int = battle.enemy.hp
	battle.advance(Vector2.ZERO, false, [3])
	for tick in range(42):
		input = battle._computer_input()
		battle.advance(Vector2.ZERO, false, [], input.direction, [], input.jump)
		if battle.player.action_slot < 0:
			break
	_check(battle.enemy.hp == enemy_hp and battle.enemy.height > 0.0
		and battle.enemy.position.distance_to(battle.player.position) > 1000.0,
		"The opponent can read and jump over Earthquake from across the arena during its attack pause.")


func _check_computer_whiff_response(game: Node) -> void:
	# Fixed-range fixture for AI timing; real Bulldoze is tested separately.
	var short_stomp := Roster.get_move("bulldoze").duplicate()
	short_stomp.erase("close_vfx")
	short_stomp["reach"] = 88.0
	game.player_id = 254
	game.opponent_id = 255
	_fixture_match(game)
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	battle.player.position = Vector2(600, 560)
	battle.enemy.position = Vector2(725, 560)
	battle.frame_number = 100
	battle.player.moves[3] = short_stomp
	battle.enemy.cooldowns[0] = 600 # Scratch is now a full-court dash.
	battle.enemy.cooldowns[3] = 600
	_check(battle._computer_input().slot == 2, "The opponent normally pressures with a ranged move.")
	battle.advance(Vector2.ZERO, false, [3])
	for tick in range(40):
		if battle.player.action_slot < 0:
			break
		battle.advance(Vector2.ZERO, false, [])
	_check(battle._computer_input().slot == 2, "A whiff does not trigger a frame-perfect counter.")
	for tick in range(8):
		battle.advance(Vector2.ZERO, false, [])
	_check(battle._computer_input().slot == 1,
		"After seeing a short ground attack whiff nearby, the opponent prefers the faster Flame Charge.")

	_fixture_match(game)
	battle = game.get_node("Battle")
	battle.set_physics_process(false)
	battle.player.position = Vector2(500, 560)
	battle.enemy.position = Vector2(725, 560)
	battle.frame_number = 100
	battle.player.moves[3] = short_stomp
	battle.enemy.cooldowns[0] = 600 # Scratch is now a full-court dash.
	battle.enemy.cooldowns[3] = 600
	battle.advance(Vector2.ZERO, false, [3])
	for tick in range(40):
		if battle.player.action_slot < 0:
			break
		battle.advance(Vector2.ZERO, false, [])
	for tick in range(8):
		battle.advance(Vector2.RIGHT, false, [])
	_check(battle.enemy.position.distance_to(battle.player.position) < 220.0,
		"The player closes into counter range only after a distant short ground attack whiff.")
	_check(battle._computer_input().slot == 2,
		"A distant whiff does not trigger a punish if the player only approaches afterward.")


func _check_computer_dodged_charge(game: Node) -> void:
	game.player_id = 255
	game.opponent_id = 253
	_fixture_match(game)
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	battle.enemy.position = Vector2(700, 560)
	battle.player.position = Vector2(759, 560)
	battle.frame_number = 100
	battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [0])
	for tick in range(45):
		if battle.enemy.lock_dash_strike_frame > 0:
			break
		battle.advance(Vector2.ZERO, false, [])
	var strike_frame: int = battle.enemy.lock_dash_strike_frame
	_check(strike_frame > battle.frame_number + 4, "The AI Leaf Blade fixture reaches its visible strike cue.")
	var player_hp: int = battle.player.hp
	while battle.frame_number < strike_frame:
		var dodge: bool = battle.frame_number + 1 == strike_frame - 4
		battle.advance(Vector2.DOWN if dodge else Vector2.ZERO, false, [], Vector2.ZERO, [], false, dodge)
	_check(battle.player.hp == player_hp and battle.player.dodge_clock >= 0,
		"The player successfully dodges the AI's committed Leaf Blade.")

	var free_frames := 0
	var next_slot := -1
	for tick in range(140):
		var input: Dictionary = battle._computer_input()
		if input.slot >= 0:
			next_slot = input.slot
			break
		if battle.enemy.can_act():
			free_frames += 1
		battle.advance(Vector2.ZERO, false, [], input.direction)
	_check(free_frames >= 48 and free_frames <= 66 and next_slot >= 0,
		"Dodging a locked charge grants a longer opening than an ordinary attack does.")


func _check_night_slash(game: Node) -> void:
	const Battle = preload("res://scenes/playtest/battle.gd")
	for form: int in [658, 65802]:
		game.player_id = form
		game.opponent_id = 257
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		battle.player.moves[0] = Roster.get_move("night_slash") # Ash form normally has Blizzard here.
		var player = battle.player
		var enemy = battle.enemy
		var origin: Vector2 = Battle.FLOOR.position
		player.position = origin
		enemy.position = Battle.FLOOR.end
		var health: int = enemy.hp
		battle.advance(Vector2.LEFT, false, [0])
		_check(player.action_slot == 0 and player.windup_left > 0 and player.position == origin
			and player.facing.dot(origin.direction_to(enemy.position)) > 0.99,
			"Night Slash locks from the far corner and faces the target despite opposite input.")
		for tick in range(60):
			if player.action_slot < 0:
				break
			var expected_direction: Vector2 = player.position.direction_to(enemy.position)
			battle.advance(Vector2.LEFT, false, [], Vector2.UP)
			_check(player.facing.dot(expected_direction) > 0.995, "Night Slash follows a sidestepping target.")
		_check(enemy.hp < health and player.position.distance_to(enemy.position) <= 56.0
			and player.action_slot < 0 and player.cooldowns[0] > 0,
			"Both Greninja forms close the full diagonal and strike at melee distance.")

	game.player_id = 257
	game.opponent_id = 65802
	_fixture_match(game)
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	battle.enemy.moves[0] = Roster.get_move("night_slash")
	var player = battle.player
	var enemy = battle.enemy
	player.position = Battle.FLOOR.position
	enemy.position = Battle.FLOOR.end
	for slot in range(1, 4):
		enemy.cooldowns[slot] = 600
	battle.frame_number = 60
	var chosen: Dictionary = battle._computer_input()
	_check(chosen.slot == 0, "The computer can select Night Slash from across the court.")
	battle.advance(Vector2.ZERO, false, [], chosen.direction, [0])
	var health: int = player.hp
	for tick in range(60):
		if enemy.action_slot < 0:
			break
		battle.advance(Vector2.ZERO, false, [])
	_check(player.hp < health, "The computer uses the same full-court pursuit and strike.")

	game.player_id = 658
	game.opponent_id = 257
	_fixture_match(game)
	battle = game.get_node("Battle")
	battle.set_physics_process(false)
	player = battle.player
	enemy = battle.enemy
	player.position = Vector2(350, 250)
	enemy.position = Vector2(400, 250)
	health = enemy.hp
	battle.advance(Vector2.ZERO, false, [0])
	for tick in range(10):
		battle.advance(Vector2.ZERO, false, [])
	enemy.jump_clock = 8
	for tick in range(18):
		if player.action_slot < 0:
			break
		battle.advance(Vector2.ZERO, false, [])
	_check(enemy.height >= 24.0 and enemy.hp < health and player.cooldowns[0] > 0 and player.action_slot < 0,
		"An ordinary jump keeps the target eligible for locked Night Slash.")


func _check_x_scissor_dash(game: Node) -> void:
	game.player_id = 253
	game.opponent_id = 258
	var blade_speed := float(Roster.get_move("leaf_blade").dash_speed)
	for dodge: bool in [false, true]:
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		battle.player.position = ArenaLayout.FLOOR.position
		battle.enemy.position = ArenaLayout.FLOOR.end
		var before: int = battle.enemy.hp
		var first_step := 0.0
		var trail_seen := false
		var dodge_started := false
		battle.advance(Vector2.LEFT, false, [3])
		_check(battle.player.action_slot == 3 and battle.player.position == ArenaLayout.FLOOR.position,
			"X-Scissor acquires an opposite-corner lock and winds up in place.")
		for tick in range(90):
			if battle.player.action_slot < 0:
				break
			var start: Vector2 = battle.player.position
			var evade: bool = dodge and battle.frame_number + 1 == battle.player.lock_dash_strike_frame - 4
			dodge_started = dodge_started or evade
			battle.advance(Vector2.ZERO, false, [], Vector2.UP if evade else Vector2.ZERO, [], false, false, evade)
			var step: float = start.distance_to(battle.player.position)
			if first_step == 0.0 and step > 0.0:
				first_step = step
			trail_seen = trail_seen or battle.bursts.any(func(burst: Dictionary) -> bool:
				return burst.kind == "x_scissor_trail" and burst.direction.dot(start.direction_to(battle.player.position)) > 0.98)
		_check(absf(first_step - blade_speed / 60.0) < 0.05 and trail_seen,
			"X-Scissor travels at Leaf Blade's speed and leaves a wake along its actual path.")
		var impacts := 0
		for burst: Dictionary in battle.bursts:
			if burst.kind == "x_scissor_impact":
				impacts += 1
				var toward_target: Vector2 = battle.player.position.direction_to(battle.enemy.position)
				_check(burst.position.is_equal_approx(battle.enemy.position) and burst.direction.dot(toward_target) > 0.99,
					"X-Scissor centers its crossed crescents on the opponent and faces the actual strike direction.")
		if dodge:
			_check(dodge_started and battle.enemy.hp == before and impacts == 0,
				"A timed dodge avoids X-Scissor's damage and on-hit crescents.")
		else:
			_check(battle.enemy.hp < before and impacts == 1,
				"X-Scissor hits across the arena and spawns one crossed-crescent impact.")


func _check_leaf_blade_dash(game: Node) -> void:
	const Battle = preload("res://scenes/playtest/battle.gd")
	game.opponent_id = 258
	for species_id: int in [253, 254]:
		game.player_id = species_id
		for distance: int in [68, 69]:
			_fixture_match(game)
			var battle = game.get_node("Battle")
			battle.set_physics_process(false)
			battle.player.position = Vector2(400, 240)
			var direction := Vector2.RIGHT if species_id == 253 else Vector2.LEFT
			battle.player.facing = direction
			battle.enemy.position = battle.player.position + direction * distance
			var before: int = battle.enemy.hp
			var origin: Vector2 = battle.player.position
			battle.advance(Vector2.ZERO, false, [0])
			for tick in range(30):
				if battle.player.action_slot < 0:
					break
				battle.advance(Vector2.ZERO, false, [])
			_check(battle.enemy.hp < before and absf(battle.player.position.distance_to(origin) - (distance - 68)) < 0.1,
				"Leaf Blade strikes inside 68 px and closes the gap before striking from 69 px.")
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		battle.player.position = Battle.FLOOR.position
		battle.enemy.position = Battle.FLOOR.end
		var before: int = battle.enemy.hp
		battle.advance(Vector2.LEFT, false, [0])
		_check(battle.player.action_slot == 0 and battle.player.position == Battle.FLOOR.position,
			"Leaf Blade accepts a lock from the opposite corner even with backward movement input.")
		for tick in range(75):
			if battle.player.action_slot < 0:
				break
			battle.advance(Vector2.LEFT, false, [])
		_check(battle.enemy.hp < before and battle.player.position.distance_to(battle.enemy.position) <= 68.1,
			"Grovyle and Sceptile land Leaf Blade from opposite corners.")
		var blade_count := 0
		var impact_count := 0
		for burst: Dictionary in battle.bursts:
			blade_count += int(burst.kind == "leaf_blade")
			impact_count += int(burst.kind == "leaf_hit")
		_check(blade_count == 1 and impact_count == 1,
			"One crossed-blade animation and one impact accompany the single hit.")

	game.player_id = 254
	_fixture_match(game)
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	var origin := Vector2(250, 480)
	var aim := Vector2(900, 395)
	battle.player.position = origin
	battle.enemy.position = aim
	var before: int = battle.enemy.hp
	battle.advance(Vector2.ZERO, false, [0])
	for tick in range(16):
		if battle.player.position != origin or battle.player.action_slot < 0:
			break
		battle.advance(Vector2.ZERO, false, [])
	var target_before_impact: Vector2 = battle.enemy.position
	for tick in range(75):
		if battle.player.action_slot < 0:
			break
		target_before_impact = battle.enemy.position
		battle.advance(Vector2.DOWN, false, [], Vector2.UP)
	var travel: Vector2 = battle.player.position - origin
	_check(battle.enemy.hp < before and battle.player.action_slot < 0
		and battle.player.position.distance_to(target_before_impact) <= 68.1
		and absf(travel.cross(origin.direction_to(aim))) > 2.0,
		"Leaf Blade corrects its initial approach to strike the same sidestepping target.")
	_check(battle.bursts.any(func(burst: Dictionary) -> bool: return burst.kind == "leaf_blade")
		and battle.bursts.any(func(burst: Dictionary) -> bool: return burst.kind == "leaf_hit"),
		"Ordinary sidestepping still produces a strike and a single impact.")

	game.player_id = 258
	game.opponent_id = 253
	_fixture_match(game)
	battle = game.get_node("Battle")
	battle.set_physics_process(false)
	battle.player.position = Battle.FLOOR.position
	battle.enemy.position = Battle.FLOOR.end
	for slot in range(1, 4):
		battle.enemy.cooldowns[slot] = 600
	battle.frame_number = 60
	_check(battle._computer_input().slot == 0, "The computer can choose Leaf Blade from the far corner.")


func _check_liquidation_dash(game: Node) -> void:
	game.player_id = 260
	game.opponent_id = 254
	for dodge: bool in [false, true]:
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		var start := ArenaLayout.FLOOR.position
		battle.player.position = start
		battle.enemy.position = ArenaLayout.FLOOR.end
		var hp: int = battle.enemy.hp
		battle.advance(Vector2.LEFT, false, [0])
		_check(battle.player.action_slot == 0 and battle.player.facing.dot(start.direction_to(battle.enemy.position)) > 0.99,
			"Liquidation locks across the court and faces the selected target.")
		var first_step := 0.0
		var reached_target := false
		for tick in range(110):
			if battle.player.action_slot < 0:
				break
			var old_position: Vector2 = battle.player.position
			var strike_frame: int = battle.player.lock_dash_strike_frame
			var evade: bool = dodge and battle.frame_number + 1 == strike_frame - 4
			reached_target = reached_target or strike_frame >= 0
			battle.advance(Vector2.ZERO, false, [], Vector2.UP, [], false, false, evade)
			if first_step == 0.0:
				first_step = old_position.distance_to(battle.player.position)
		_check(reached_target and absf(first_step - float(Roster.get_move("leaf_blade").dash_speed) / 60.0) < 0.05,
			"Liquidation tracks a moving target at Leaf Blade's dash speed.")
		_check((battle.enemy.hp == hp) == dodge and battle.player.cooldowns[0] > 0,
			"Liquidation lands its physical hit or is avoided by a timed Shift.")
		var impact_frame: Variant = battle.liquidations[battle.player].get("_impact_frame")
		_check(impact_frame is int and impact_frame == (-1 if dodge else battle.frame_number),
			"Liquidation starts the impact splash on the damage frame only when the strike hits.")


func _check_high_horsepower(game: Node) -> void:
	game.player_id = 260
	game.opponent_id = 255
	for dodge: bool in [false, true]:
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		var attacker = battle.player
		var target = battle.enemy
		attacker.position = ArenaLayout.FLOOR.position
		target.position = ArenaLayout.FLOOR.end
		var hp: int = target.hp
		battle.advance(Vector2.LEFT, false, [1])
		_check(attacker.action_slot == 1 and attacker.windup_left > 0
			and attacker.facing.dot(attacker.position.direction_to(target.position)) > 0.99,
			"High Horsepower winds up toward the locked target from the opposite corner.")
		var first_step := 0.0
		var top_step := 0.0
		var seen_wake := false
		for tick in range(110):
			if attacker.action_slot < 0:
				break
			var before: Vector2 = attacker.position
			var shift: bool = dodge and battle.frame_number + 1 == attacker.lock_dash_strike_frame - 4
			battle.advance(Vector2.ZERO, false, [], Vector2.UP, [], false, false, shift)
			var distance: float = before.distance_to(attacker.position)
			if first_step == 0.0 and distance > 0.0:
				first_step = distance
			top_step = maxf(top_step, distance)
			seen_wake = seen_wake or battle.bursts.any(func(burst: Dictionary) -> bool:
				return burst.kind == "horsepower_wake")
		_check(seen_wake and first_step > 0.0 and first_step < 7.0 and top_step >= 32.0,
			"High Horsepower visibly accelerates before reaching its full dash speed.")
		var expected := "horsepower_skid" if dodge else "horsepower_impact"
		_check((target.hp == hp) == dodge and battle.bursts.any(func(burst: Dictionary) -> bool:
			return burst.kind == expected and burst.left == burst.max),
			"High Horsepower shows the appropriate impact or skid on the strike frame.")
		_check(not dodge or not battle.bursts.any(func(burst: Dictionary) -> bool:
			return burst.kind == "horsepower_impact"), "Shift prevents the target-centered impact.")


func _check_blaze_kick(game: Node) -> void:
	game.player_id = 257
	game.opponent_id = 254
	for evade: bool in [false, true]:
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		var attacker = battle.player
		var target = battle.enemy
		attacker.position = ArenaLayout.FLOOR.position
		target.position = ArenaLayout.FLOOR.end
		var hp: int = target.hp
		battle.advance(Vector2.LEFT, false, [0])
		_check(attacker.action_slot == 0 and attacker.facing.dot(attacker.position.direction_to(target.position)) > 0.99,
			"Blaze Kick locks on from the opposite corner of the arena.")
		var close_frame := -1
		var wake_seen := false
		for tick in range(100):
			if attacker.action_slot < 0:
				break
			var shift: bool = evade and battle.frame_number + 1 == attacker.lock_dash_strike_frame - 4
			battle.advance(Vector2.ZERO, false, [], Vector2.UP, [], false, false, shift)
			if close_frame < 0 and attacker.lock_dash_strike_frame >= 0:
				close_frame = battle.frame_number
			wake_seen = wake_seen or battle.bursts.any(func(burst: Dictionary) -> bool: return burst.kind == "blaze_kick_wake")
		_check(wake_seen and close_frame >= 0 and battle.frame_number == close_frame + 12,
			"Blaze Kick has a short trail and a twelve-frame close-range cue.")
		_check(battle.bursts.any(func(burst: Dictionary) -> bool:
			return burst.kind == "blaze_kick_sweep" and burst.left == burst.max),
			"The kick sweeps through on the strike frame even if the target evades.")
		var has_impact: bool = battle.bursts.any(func(burst: Dictionary) -> bool:
			return burst.kind == "blaze_kick_impact" and burst.left == burst.max)
		_check((target.hp == hp) == evade and has_impact != evade,
			"Blaze Kick's impact and damage occur together and are skipped on Shift.")


func _check_jump_strikes(game: Node) -> void:
	for config in [[254, 0], [658, 0], [253, 3]]:
		game.player_id = config[0]
		game.opponent_id = 258
		var slot: int = config[1]
		var ground_damage := 0
		var ground_stamina_loss := 0.0
		var ground_cooldown := 0
		var air_damage := 0
		for mode in ["ground", "air", "evaded", "broken"]:
			_fixture_match(game)
			var battle = game.get_node("Battle")
			battle.set_physics_process(false)
			var player = battle.player
			var enemy = battle.enemy
			player.position = Vector2(350, 530)
			enemy.position = Vector2(540, 530)
			var before: int = enemy.hp
			var stamina_before: float = enemy.stamina
			if mode != "ground":
				for tick in range(22):
					battle.advance(Vector2.ZERO, tick == 0, [])
			if mode == "broken":
				enemy.stamina = 0.0
				enemy.break_total = 60
				enemy.break_left = 60
			battle.advance(Vector2.ZERO, false, [slot])
			_check(player.action_slot == slot, "A supported tracking strike can start on the ground or near the jump apex.")
			for tick in range(60):
				if player.action_slot < 0:
					break
				var dodge: bool = mode == "evaded" and battle.frame_number + 1 == player.lock_dash_strike_frame - 4
				battle.advance(Vector2.ZERO, false, [], Vector2.UP if dodge else Vector2.ZERO, [], false, false, dodge)
			var damage: int = before - enemy.hp
			if mode == "ground":
				ground_damage = damage
				ground_stamina_loss = stamina_before - enemy.stamina
				ground_cooldown = player.cooldown_totals[slot]
			elif mode == "air":
				air_damage = damage
				_check(damage > ground_damage and player.height == 0.0,
					"A strike started at the apex keeps its bonus through a later landing.")
				_check(is_equal_approx(stamina_before - enemy.stamina, ground_stamina_loss)
					and player.cooldown_totals[slot] == ground_cooldown,
					"The jump bonus affects HP damage while preserving stamina damage and cooldown.")
			elif mode == "evaded":
				_check(damage == 0 and player.cooldown_totals[slot] == ground_cooldown,
					"Shift can evade a boosted strike at its normal strike frame.")
			else:
				_check(air_damage > 0 and damage > 1.5 * air_damage,
					"A boosted strike deals substantially more damage during a break.")


func _check_skill_controls(game: Node) -> void:
	game.player_id = 252
	game.opponent_id = 258
	var keys := [KEY_U, KEY_I, KEY_O, KEY_P]
	for slot in range(keys.size()):
		var bindings := InputMap.action_get_events("battle_skill_%d" % (slot + 1))
		_check(bindings.size() == 1 and bindings[0].physical_keycode == keys[slot],
			"Each skill slot exposes its new U, I, O or P key.")
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		var player = battle.player
		var initial_stamina: float = player.stamina
		battle.finish_entrance()
		if not "skill_buttons" in battle.hud:
			_check(false, "The battle HUD provides clickable skill buttons.")
			continue
		var card: Button = battle.hud.skill_buttons[slot]
		var point := card.get_global_rect().get_center()
		player.cooldowns[slot] = 30
		_click_at(point, MOUSE_BUTTON_LEFT)
		battle._physics_process(0.0)
		_check(is_equal_approx(player.stamina, initial_stamina) and player.action_slot < 0,
			"A skill click respects cooldown.")
		player.cooldowns[slot] = 0
		battle._physics_process(0.0)
		_click_at(point, MOUSE_BUTTON_RIGHT)
		battle._physics_process(0.0)
		_check(is_equal_approx(player.stamina, initial_stamina) and player.action_slot < 0,
			"Blocked skill clicks expire and right-click does not cast.")
		_click_at(card.get_global_rect().position + Vector2.ONE, MOUSE_BUTTON_LEFT)
		battle._physics_process(0.0)
		_check(is_equal_approx(player.stamina, initial_stamina) and player.action_slot < 0,
			"Clicking outside the visible skill circle does not cast.")
		_click_at(point, MOUSE_BUTTON_LEFT)
		battle._physics_process(0.0)
		_check(is_equal_approx(player.stamina, initial_stamina - float(player.moves[slot].stamina))
			and (player.action_slot == slot or player.cooldowns[slot] > 0),
			"A left click activates exactly the indicated skill slot.")


func _click_at(point: Vector2, button: MouseButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.button_mask = (1 << (button - 1)) if pressed else 0
		event.position = point
		event.global_position = point
		event.pressed = pressed
		root.push_input(event, true)


func _check_dodge(game: Node) -> void:
	var has_dodge := InputMap.has_action("battle_dodge")
	_check(has_dodge, "The normal input map exposes a dodge action.")
	if not has_dodge:
		return
	_check(InputMap.action_get_events("battle_dodge")[0].physical_keycode == KEY_SHIFT,
		"Shift dodges in the playable input map.")
	_check(not InputMap.has_action("battle_guard"), "The playable input map has no manual guard action.")

	game.player_id = 252
	game.opponent_id = 258
	_fixture_match(game)
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	var player = battle.player
	battle.advance(Vector2.UP, false, [])
	player.facing = Vector2.RIGHT
	var origin: Vector2 = player.position
	var stamina: float = player.stamina
	for tick in range(14):
		battle.advance(Vector2.ZERO if tick == 0 else Vector2.RIGHT, false, [],
			Vector2.ZERO, [], false, tick == 0)
		_check(not player.can_act() and player.dodge_invulnerable() == (tick >= 2 and tick <= 7),
			"The eight-frame movement and six-frame recovery have the intended immunity window.")
	_check(player.position.is_equal_approx(origin + Vector2.UP * 82.0)
		and is_equal_approx(player.stamina, stamina - 12.0),
		"Dodge uses the last movement direction for 82 px and charges 12 stamina once.")
	battle.advance(Vector2.ZERO, false, [])
	_check(player.can_act(), "Dodge frees the action slot at D+14.")
	_check(battle.bursts.any(func(burst: Dictionary) -> bool: return burst.kind == "quick_dust")
		and not battle.dash_afterimages.is_empty()
		and not battle.bursts.any(func(burst: Dictionary) -> bool: return burst.kind == "quick_attack_trail"),
		"Shift keeps its dust and afterimages independently of Quick Attack.")

	for attacker: int in [253, 254, 658, 65802]:
		for lead: int in [8, 7, 6, 5, 4, 3, 2, 1, 0, -1]:
			game.player_id = 257
			game.opponent_id = attacker
			_fixture_match(game)
			battle = game.get_node("Battle")
			battle.set_physics_process(false)
			if attacker == 65802:
				battle.enemy.moves[0] = Roster.get_move("night_slash")
			battle.player.position = Vector2(520, 400)
			battle.enemy.position = Vector2(566, 400)
			var hp: int = battle.player.hp
			battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [0])
			for tick in range(24):
				if battle.enemy.lock_dash_strike_frame >= 0:
					break
				battle.advance(Vector2.ZERO, false, [])
			var strike: int = battle.enemy.lock_dash_strike_frame
			_check(strike == battle.frame_number + 12 and battle.player.hp == hp,
				"The contact cue schedules one strike exactly twelve frames later.")
			if strike < 0:
				continue
			while battle.frame_number < strike + 14:
				var next: int = battle.frame_number + 1
				battle.advance(Vector2.UP, false, [], Vector2.ZERO, [], false, next == strike - lead)
				if next < strike:
					_check(battle.player.hp == hp, "The close cue cannot deal damage early.")
				if next == strike:
					var dodged := lead >= 2 and lead <= 7
					_check((battle.player.hp == hp) == dodged and battle.enemy.action_slot < 0
						and battle.enemy.cooldowns[0] > 0 and (battle.last_notice.contains("闪避成功") == dodged),
						"Only D+2 through D+7 avoid the locked strike at H.")
					if dodged:
						_check(battle.player.stamina == battle.player.max_stamina - 12.0
							and battle.player.hit_pose_clock < 0
							and not battle.bursts.any(func(burst: Dictionary) -> bool:
								return burst.kind in ["leaf_hit", "ambush_hit", "ambush_ring"]),
							"A dodge skips damage, stamina removal, hit reaction and impact effects.")
			_check((battle.player.hp == hp) == (lead >= 2 and lead <= 7),
				"The second moon arc and pursuit cannot hit again after the original strike.")

	game.player_id = 252
	game.opponent_id = 255
	_fixture_match(game)
	battle = game.get_node("Battle")
	battle.set_physics_process(false)
	battle.player.position = Vector2(400, 400)
	battle.enemy.position = Vector2(445, 400)
	var hp: int = battle.player.hp
	battle.advance(Vector2.RIGHT, false, [], Vector2.ZERO, [], false, true)
	battle.advance(Vector2.ZERO, false, [])
	battle.enemy.moves[0] = Roster.get_move("pound")
	battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [0])
	_check(battle.player.hp < hp, "Ordinary melee still damages a fighter during the dodge window.")


func _check_locked_dash_hit_resistance(game: Node) -> void:
	for loadout: Array in [[253, 0], [658, 0], [257, 3], [657, 0]]:
		var fighter_id: int = loadout[0]
		var slot: int = loadout[1]
		game.player_id = fighter_id
		game.opponent_id = 252
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		var player = battle.player
		var enemy = battle.enemy
		var move_name: String = player.moves[slot].name
		player.position = Vector2(500, 400)
		enemy.position = Vector2(536, 400)

		var hp_before: int = player.hp
		battle.advance(Vector2.ZERO, false, [slot], Vector2.ZERO, [0])
		_check(player.hp < hp_before and player.action_slot == slot and player.windup_left > 0
			and player.hit_pose_clock == -1 and player.cooldowns[slot] == 0,
			"%s takes Pound damage during windup and keeps preparing the strike." % move_name)

		for frame in range(32):
			if player.lock_dash_strike_frame >= 0:
				break
			battle.advance(Vector2.ZERO, false, [])
		var strike: int = player.lock_dash_strike_frame
		_check(strike > battle.frame_number, "%s reaches its close-in phase after the hit." % move_name)
		if strike > battle.frame_number:
			player.stamina = 0.1
			enemy.cooldowns[0] = 0
			hp_before = player.hp
			var enemy_hp: int = enemy.hp
			battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [0])
			_check(player.hp < hp_before and is_zero_approx(player.stamina) and player.break_left == 0
				and player.lock_dash_strike_frame == strike and player.action_slot == slot,
				"%s keeps its original strike frame after a close hit depletes stamina." % move_name)
			while battle.frame_number < strike:
				battle.advance(Vector2.ZERO, false, [])
			_check(enemy.hp < enemy_hp and player.break_left == player.break_total
				and player.cooldowns[slot] > 0,
				"%s strikes before entering its full break recovery." % move_name)

		game.opponent_id = 258
		_fixture_match(game)
		battle = game.get_node("Battle")
		battle.set_physics_process(false)
		player = battle.player
		enemy = battle.enemy
		# Leave enough flight distance for the dash to start before the water reaches it.
		player.position = Vector2(320, 400)
		enemy.position = Vector2(1420, 400)
		var before_position: Vector2 = player.position
		hp_before = player.hp
		battle.advance(Vector2.ZERO, false, [slot], Vector2.ZERO, [1])
		for frame in range(32):
			if player.hp < hp_before:
				break
			battle.advance(Vector2.ZERO, false, [])
		_check(player.hp < hp_before and player.position.x > before_position.x
			and player.action_slot == slot and player.windup_left == 0
			and player.lock_dash_strike_frame == -1 and player.cooldowns[slot] == 0,
			"%s takes an in-flight Water Gun hit and keeps dashing." % move_name)
		var enemy_hp: int = enemy.hp
		for frame in range(42):
			if player.action_slot == -1:
				break
			battle.advance(Vector2.ZERO, false, [])
		_check(enemy.hp < enemy_hp, "%s reaches its target and strikes after the projectile hit." % move_name)

	game.player_id = 253
	game.opponent_id = 252
	_fixture_match(game)
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	battle.player.position = Vector2(500, 400)
	battle.enemy.position = Vector2(536, 400)
	battle.player.hp = 1
	battle.advance(Vector2.ZERO, false, [0], Vector2.ZERO, [0])
	_check(battle.result == "对手获胜" and battle.player.action_slot == -1
		and battle.enemy.hp == battle.enemy.panel[0], "A lethal hit still ends the battle during a locked dash.")


func _check_flame_charge(game: Node) -> void:
	game.opponent_id = 258
	for id: int in [255, 256]:
		game.player_id = id
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		var player = battle.player
		var enemy = battle.enemy
		var origin := ArenaLayout.FLOOR.position + Vector2(5, 95)
		player.position = origin
		player.facing = Vector2.LEFT
		enemy.position = ArenaLayout.FLOOR.end - Vector2(5, 65)
		var health: int = enemy.hp
		var hits := 0
		var saw_armor := false
		battle.advance(Vector2.LEFT, false, [1])
		for tick in range(70):
			saw_armor = saw_armor or player.has_locked_dash_armor()
			var previous_hp: int = enemy.hp
			battle.advance(Vector2.LEFT, false, [], Vector2.UP)
			if enemy.hp < previous_hp:
				hits += 1
				_check(player.position.distance_to(enemy.position) <= 51.0 and player.cooldowns[1] > 0,
					"Flame Charge strikes as soon as it contacts its tracked target.")
			if player.action_slot < 0:
				break
		_check(hits == 1 and enemy.hp < health and player.position.distance_to(origin) > 1400.0 and saw_armor,
			"Each fire starter's Flame Charge tracks and hits once across the arena while ignoring steering.")

	for dodge: bool in [true, false]:
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		battle.player.position = Vector2(600, 480)
		battle.enemy.position = Vector2(640, 480)
		var hp: int = battle.enemy.hp
		battle.advance(Vector2.ZERO, false, [1])
		var windup: int = battle.player.windup_left
		for tick in range(windup):
			var dodge_now := dodge and tick == windup - 4
			battle.advance(Vector2.ZERO, false, [], Vector2.UP if dodge_now else Vector2.ZERO, [], false, false, dodge_now)
		_check((battle.enemy.hp == hp) == dodge and battle.player.cooldowns[1] > 0,
			"Flame Charge uses the shared dodge window and starts cooldown at contact.")


func _check_flare_blitz(game: Node) -> void:
	var move := Roster.get_move("flare_blitz")
	var atlas := move.get("flare_blitz_frames") as Texture2D
	_check(move.get("official_move_id") == 394 and move.get("power") == 120 and atlas != null
		and atlas.get_size() == Vector2(512, 512), "Flare Blitz uses its official ID and sixteen dedicated effect cells.")
	var blaziken: Dictionary = Roster.DATA.SPECIES.filter(func(entry): return entry.id == 257).front()
	_check(blaziken.moves[1] == "flare_blitz" and blaziken.learn[1] == "Lv.56",
		"Blaziken fixture I slot uses its Scarlet/Violet Lv.56 move.")

	for outcome: String in ["hit", "dodge", "double_ko", "other_species"]:
		game.player_id = 6 if outcome == "other_species" else 257
		game.opponent_id = 258
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		var player = battle.player
		var enemy = battle.enemy
		if outcome == "other_species":
			player.moves[1] = move
		player.position = ArenaLayout.FLOOR.position
		enemy.position = ArenaLayout.FLOOR.end
		if outcome == "double_ko":
			player.hp = 2
			enemy.hp = 8
		var health: int = enemy.hp
		var own_health: int = player.hp
		var own_stamina: float = player.stamina
		battle.advance(Vector2.ZERO, false, [1])
		_check(player.action_slot == 1 and player.moves[1] == move
			and is_equal_approx(own_stamina - player.stamina, 24.0),
			"Flare Blitz selects a distant target and pays its 24 stamina once.")
		for tick in range(100):
			if player.lock_dash_strike_frame >= 0:
				break
			battle.advance(Vector2.ZERO, false, [])
		var strike: int = player.lock_dash_strike_frame
		_check(strike == battle.frame_number + 8 and enemy.hp == health and player.hp == own_health,
			"The white-hot close cue precedes all damage and recoil by eight frames.")
		if strike < battle.frame_number:
			continue
		while battle.frame_number < strike:
			battle.advance(Vector2.ZERO, false, [], Vector2.LEFT, [], false, false,
				outcome == "dodge" and battle.frame_number + 1 == strike - 4)
		var damage: int = health - enemy.hp
		var recoil: int = own_health - player.hp
		var visual = battle.flame_charges[player]
		if outcome == "dodge":
			_check(damage == 0 and recoil == 0 and visual._impact_frame == -1
				and visual._recoil_frame == -1 and visual._strike_frame == strike,
				"A successful Shift produces the skid with neither impact damage nor recoil.")
			for tick in range(12):
				battle.advance(Vector2.ZERO, false, [])
			var dodge_end: Vector2 = enemy.position
			for tick in range(35):
				battle.advance(Vector2.ZERO, false, [])
			_check(enemy.position.is_equal_approx(dodge_end) and enemy.hit_pose_clock < 0,
				"An evaded attack does not schedule a delayed retreat.")
		else:
			_check(damage > 0 and recoil == mini(own_health, maxi(1, roundi(damage / 3.0)))
				and visual._impact_frame == strike and visual._recoil_frame == strike,
				"Flare Blitz recoils on the impact frame using one-third of actual HP lost.")
		if outcome == "double_ko":
			_check(damage == 8 and recoil == 2 and battle.result == "平局",
				"Capped HP loss and lethal recoil settle together before deciding the match.")
		if outcome == "other_species":
			_check(visual._blitz_profile.is_empty() and visual._blitz_frames == atlas,
				"The same Flare Blitz assets work with a species that uses the default body profile.")
		else:
			_check(player.cooldown_totals[1] == 543, "Blaziken's Flare Blitz uses the shared full cooldown.")

func _check_flying_flame_charge(game: Node) -> void:
	for fixture: Array in [[255, false, false], [6, true, false], [255, false, true]]:
		var target_flying: bool = fixture[1]
		var dodge: bool = fixture[2]
		game.player_id = 6
		game.opponent_id = fixture[0]
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		var player = battle.player
		player.moves[1] = Roster.get_move("flame_charge")
		var enemy = battle.enemy
		var origin := Vector2(600, 480) if dodge else ArenaLayout.FLOOR.position
		player.position = origin
		enemy.position = origin + Vector2(40, 0) if dodge else ArenaLayout.FLOOR.end
		battle.advance(Vector2.ZERO, true, [], Vector2.ZERO, [], target_flying)
		for tick in range(8):
			battle.advance(Vector2.ZERO, false, [])
		var cruise_height: float = player.height
		var health: int = enemy.hp
		battle.advance(Vector2.LEFT, false, [1])
		_check(player.action_slot == 1 and player.flight_active() and player.frame.atlas == player.flight,
			"Charizard can start Flame Charge at cruising height with its flight atlas.")
		if player.action_slot != 1:
			continue
		var windup: int = player.windup_left
		var hits := 0
		for tick in range(90):
			var previous_hp: int = enemy.hp
			battle.advance(Vector2.LEFT, false, [], Vector2.UP if not dodge else Vector2.RIGHT,
				[], false, false, dodge and tick == windup - 1)
			if previous_hp > enemy.hp:
				hits += 1
				_check(player.position.distance_to(enemy.position) <= 51.0
					and absf(player.height - enemy.height) <= 12.1 and not player.grounded(),
					"Flying Flame Charge makes contact at the tracked target's horizontal position and height.")
			if player.action_slot < 0:
				break
		_check(hits == int(not dodge) and (enemy.hp == health) == dodge and player.cooldowns[1] > 0,
			"Flying Flame Charge resolves once and respects the shared Shift dodge window.")
		if not dodge:
			_check(player.position.distance_to(origin) > 1400.0,
				"Airborne Flame Charge follows the moving target across the arena despite steering input.")
		if not target_flying:
			_check(player.height > 0.0 and player.height < cruise_height,
				"Charizard visibly dives toward a grounded target and remains airborne on contact.")
		else:
			_check(is_equal_approx(player.height, cruise_height), "Charizard tracks a target flying at its altitude.")
		for tick in range(16):
			battle.advance(Vector2.ZERO, false, [])
		_check(player.flight_active() and is_equal_approx(player.height, cruise_height)
			and player.frame.atlas == player.flight, "Charizard resumes its flight altitude after the strike.")


func _check_close_combat(game: Node) -> void:
	const Battle = preload("res://scenes/playtest/battle.gd")
	game.player_id = 257
	game.opponent_id = 254
	for dodge: bool in [false, true]:
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		var player = battle.player
		var enemy = battle.enemy
		player.position = Battle.FLOOR.position
		enemy.position = Battle.FLOOR.end
		var health: int = enemy.hp
		var stamina: float = player.stamina
		battle.advance(Vector2.LEFT, false, [3])
		_check(player.action_slot == 3 and player.position == Battle.FLOOR.position
			and is_equal_approx(player.stamina, stamina - 20.0),
			"Close Combat locks across the full diagonal and pays its cost once.")
		if player.action_slot < 0:
			continue
		var steps: Array[float] = []
		for tick in range(110):
			if player.lock_dash_strike_frame >= 0 or player.action_slot < 0:
				break
			var from: Vector2 = player.position
			battle.advance(Vector2.LEFT, false, [])
			var distance: float = player.position.distance_to(from)
			if distance > 0.1 and steps.size() < 7:
				steps.append(distance)
		var strike: int = player.lock_dash_strike_frame
		_check(strike == battle.frame_number + 12 and enemy.hp == health,
			"Close Combat schedules a single heavy punch after the shared close cue.")
		_check(steps.size() == 7 and steps[0] < steps[5] and steps[5] < steps[6]
			and absf(steps[6] - 1750.0 / 60.0) < 0.01,
			"Close Combat increases speed over six dash frames, then reaches 1750 px/s.")
		if strike <= battle.frame_number:
			continue
		while battle.frame_number < strike:
			var dodge_now: bool = dodge and battle.frame_number + 1 == strike - 4
			battle.advance(Vector2.ZERO, false, [], Vector2.DOWN if dodge_now else Vector2.ZERO, [], false, false, dodge_now)
			if battle.frame_number < strike:
				_check(enemy.hp == health, "The short jabs never deal damage before the heavy punch.")
		_check((enemy.hp == health) == dodge and player.action_slot == -1 and player.cooldowns[3] > 0,
			"Close Combat uses the shared dodge window and starts its cooldown on the punch frame.")
		var impacts := 0
		var rings := 0
		for burst: Dictionary in battle.bursts:
			impacts += int(burst.kind == "close_combat_impact")
			rings += int(burst.kind == "close_combat_floor")
		_check(impacts == int(not dodge) and rings == int(not dodge),
			"The two shock rings come from one successful hit.")
		var after_hit: int = enemy.hp
		for tick in range(24):
			battle.advance(Vector2.ZERO, false, [])
		_check(enemy.hp == after_hit, "The second ring deals no additional damage.")


func _check_aerial_ace_return(game: Node) -> void:
	const Battle = preload("res://scenes/playtest/battle.gd")
	for fixture: Array in [[657, 0, false, false], [65802, 1, false, true], [65802, 1, true, false]]:
		game.player_id = fixture[0]
		game.opponent_id = 257
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		var player = battle.player
		var enemy = battle.enemy
		var origin: Vector2 = Battle.FLOOR.position
		player.position = origin
		enemy.position = Battle.FLOOR.end
		if fixture[3]:
			battle.advance(Vector2.ZERO, true, [])
			for tick in range(20):
				battle.advance(Vector2.ZERO, false, [])
			_check(player.height > 20.0, "The airborne Aerial Ace fixture starts in a real jump.")
		var hp: int = enemy.hp
		battle.advance(Vector2.LEFT, false, [fixture[1]])
		_check(player.action_slot == fixture[1] and player.position == origin,
			"Aerial Ace locks the opposite corner with either user, even during a jump.")
		if player.action_slot < 0:
			continue
		for tick in range(100):
			if player.lock_dash_strike_frame >= 0 or player.action_slot < 0:
				break
			battle.advance(Vector2.LEFT, false, [])
		var strike: int = player.lock_dash_strike_frame
		_check(strike == battle.frame_number + 12 and enemy.hp == hp,
			"Aerial Ace shares the twelve-frame close strike cue.")
		if strike <= battle.frame_number:
			continue
		while battle.frame_number < strike:
			var dodge_now: bool = fixture[2] and battle.frame_number + 1 == strike - 4
			battle.advance(Vector2.ZERO, false, [], Vector2.UP if dodge_now else Vector2.ZERO,
				[], false, false, dodge_now)
		var hit_position: Vector2 = player.position
		var has_impact: bool = battle.bursts.any(func(burst: Dictionary) -> bool: return burst.kind == "aerial_ace_hit")
		var has_wave: bool = battle.bursts.any(func(burst: Dictionary) -> bool: return burst.kind == "aerial_ace_shock")
		var dodged: bool = fixture[2]
		_check((enemy.hp == hp) == dodged and has_impact != dodged and has_wave != dodged,
			"Only an effective hit produces the star and shock wave.")
		var after_hit: int = enemy.hp
		for tick in range(38):
			battle.advance(Vector2.ZERO, false, [])
			_check(player.position.is_equal_approx(player.position.clamp(Battle.FLOOR.position, Battle.FLOOR.end)),
				"Aerial Ace's return route stays within the playable floor.")
		var moved: float = player.position.distance_to(hit_position)
		_check((moved < 0.1 if dodged else moved > 250.0) and enemy.hp == after_hit and player.visual.visible,
			"A successful Aerial Ace returns to open ground and reveals the fighter without a second hit.")

	game.player_id = 657
	_fixture_match(game)
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	battle.player.position = Battle.FLOOR.position + Vector2.ONE * 8.0
	battle.enemy.position = battle.player.position + Vector2(30, 30)
	battle.enemy.hp = 1
	battle.advance(Vector2.ZERO, false, [0])
	for tick in range(55):
		if not battle.result.is_empty():
			break
		battle.advance(Vector2.ZERO, false, [])
	var finish: Vector2 = battle.player.position
	for tick in range(38):
		battle.advance(Vector2.ZERO, false, [])
	_check(not battle.result.is_empty() and battle.player.position.distance_to(finish) > 60.0
		and battle.player.position.is_equal_approx(battle.player.position.clamp(Battle.FLOOR.position, Battle.FLOOR.end))
		and battle.player.visual.visible,
		"A lethal hit still returns along an open direction at the corner and restores the sprite.")


func _check_quick_attack_effects(game: Node) -> void:
	game.player_id = 252
	game.opponent_id = 258
	var court := ArenaLayout.FLOOR
	for path: Array in [[Vector2(court.position.x, court.get_center().y), Vector2(court.end.x, court.get_center().y)],
			[court.position, court.end], [court.end, court.position]]:
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		var origin: Vector2 = path[0]
		var finish: Vector2 = path[1]
		var heading := origin.direction_to(finish)
		battle.player.position = origin
		battle.player.facing = heading
		battle.enemy.position = Vector2(court.position.x, court.end.y)
		var before: int = battle.enemy.hp
		var previous := origin
		var samples := 0
		var straight := true
		var frames := 0
		for tick in range(26):
			battle.advance(-heading, false, [1] if tick == 0 else [])
			frames += 1
			var current: Vector2 = battle.player.position
			var motion := current - previous
			straight = straight and absf(motion.cross(heading)) < 0.01 and battle.player.facing.is_equal_approx(heading)
			for burst: Dictionary in battle.bursts:
				if burst.left != burst.max:
					continue
				_check(burst.kind == "quick_attack_trail", "Quick Attack uses its own white trail.")
				if burst.kind == "quick_attack_trail":
					samples += 1
					_check(is_equal_approx(burst.span, motion.length()) and burst.direction.is_equal_approx(heading),
						"The trail follows only the path already travelled.")
			previous = current
			if battle.player.action_slot < 0:
				break
		_check(straight, "Quick Attack keeps its original facing through contrary input.")
		_check(previous.distance_to(finish) < 0.01 and frames <= 18 and samples == frames,
			"Quick Attack reaches the opposite boundary in at most 0.30 seconds.")
		_check(battle.enemy.hp == before and battle.player.cooldowns[1] > 0,
			"An opponent off the path takes no damage and a whiff starts cooldown.")

	# The crossing target enters the narrow hit area between the dash's start and end samples.
	for offset: Vector2 in [Vector2(900, 0), Vector2(80, 18.5)]:
		_fixture_match(game)
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		var origin := Vector2(420, 440)
		battle.player.position = origin
		battle.player.facing = Vector2.RIGHT
		battle.enemy.position = origin + offset
		battle.enemy.move_speed = 240.0
		var before: int = battle.enemy.hp
		var impact_count := 0
		for tick in range(20):
			var previous_hp: int = battle.enemy.hp
			battle.advance(Vector2.ZERO, false, [1] if tick == 0 else [],
				Vector2.UP if offset.y > 0.0 and tick == 0 else Vector2.ZERO)
			for burst: Dictionary in battle.bursts:
				if burst.kind == "impact_frames" and burst.left == burst.max:
					impact_count += 1
					_check(battle.enemy.hp < previous_hp, "Quick Attack impact appears on the damage frame.")
		var expected := offset.x - 46.0 if offset.y == 0.0 else 52.5
		_check(battle.enemy.hp < before and impact_count == 1
			and absf(battle.player.position.x - origin.x - expected) < 0.05,
			"Quick Attack hits once and stops at the first valid point of a swept collision.")


func _check_cooldown_timing(game: Node) -> void:
	game.player_id = 258
	game.opponent_id = 257
	game._show_battle()
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	var player = battle.player
	var enemy = battle.enemy
	# Isolate a stationary instant melee whiff. Low Sweep now closes the gap.
	enemy.moves[3] = Roster.get_move("pound").duplicate()
	enemy.moves[3].windup = 0.0
	enemy.moves[3].power = 120
	player.moves[0] = Roster.get_move("quick_attack")
	player.facing = Vector2.LEFT
	player.panel[5] = 60
	enemy.panel[5] = 100
	battle.advance(Vector2.ZERO, false, [0], Vector2.ZERO, [3])
	_check(player.cooldowns[0] == 0 and enemy.cooldowns[3] == 600,
		"A 120-power stop-in-place whiff starts 600 frames at Speed 100 while a dash is still in progress.")
	for index in range(30):
		if player.cooldowns[0] > 0: break
		battle.advance(Vector2.ZERO, false, [])
	_check(player.cooldowns[0] == 260, "A 40-power dash that whiffs starts 260 frames at Speed 60.")
	_check(player.cooldowns[1] == 0, "Other skill slots keep independent timers.")
	for index in range(258):
		battle.advance(Vector2.ZERO, false, [])
	battle.advance(Vector2.ZERO, false, [0])
	_check(player.cooldowns[0] == 1, "A slot remains unavailable with one tick left.")
	player.facing = Vector2.RIGHT
	battle.advance(Vector2.ZERO, false, [0])
	_check(player.cooldowns[0] == 0 and player.action_slot == 0,
		"A slot can be used again when the timer reaches zero.")

	game.player_id = 252
	game.opponent_id = 255
	game._show_battle()
	battle = game.get_node("Battle")
	battle.set_physics_process(false)
	player = battle.player
	enemy = battle.enemy
	player.moves[3] = Roster.get_move("swift")
	var enemy_hp: int = enemy.hp
	enemy.hp = 0
	var stamina_before: float = player.stamina
	_check(not battle._start_move(player, enemy, Vector2.ZERO, 3) and player.action_slot == -1
		and player.cooldowns[3] == 0 and is_equal_approx(player.stamina, stamina_before),
		"A defeated target cannot be locked and does not consume stamina or cooldown.")
	enemy.hp = enemy_hp
	player.position = Vector2(350, 250)
	enemy.position = Vector2(410, 250)
	player.moves[2] = Roster.get_move("energy_ball")
	player.moves[1] = Roster.get_move("quick_attack")
	player.panel[5] = 100
	battle.advance(Vector2.ZERO, false, [2])
	_check(player.action_slot == 2 and player.cooldowns[2] == 0, "Windup precedes the countdown.")
	player.panel[5] = 140
	player.refresh_speed()
	for index in range(player.windup_left):
		battle.advance(Vector2.ZERO, false, [])
	_check(player.cooldowns[2] == 443 and player.recovery_left > 0,
		"Release uses the current Speed and starts cooling during recovery.")
	battle.advance(Vector2.ZERO, false, [])
	_check(player.cooldowns[2] == 442 and player.cooldown_totals[2] == 443,
		"The HUD total stays tied to the actual timer during recovery.")
	for index in range(441):
		battle.advance(Vector2.ZERO, false, [])
	battle.advance(Vector2.ZERO, false, [2])
	for index in range(player.windup_left):
		battle.advance(Vector2.ZERO, false, [])
	_check(player.cooldowns[2] == 443, "The same move cools sooner on its next use at Speed 140.")

	game._show_battle()
	battle = game.get_node("Battle")
	battle.set_physics_process(false)
	player = battle.player
	enemy = battle.enemy
	player.position = Vector2(350, 250)
	enemy.position = Vector2(389, 250)
	player.moves[2] = Roster.get_move("energy_ball")
	player.moves[1] = Roster.get_move("quick_attack")
	player.panel[5] = 100
	battle.enemy.moves[0] = Roster.get_move("pound")
	battle.advance(Vector2.ZERO, false, [2], Vector2.ZERO, [0])
	_check(player.action_slot == -1 and player.cooldowns[2] == 186
		and player.cooldown_totals[2] == 186,
		"A windup interruption starts 40 percent of the computed cooldown.")
	enemy.cooldowns[0] = 0
	enemy.position = player.position + Vector2(36, 0)
	battle.advance(Vector2.LEFT, false, [1], Vector2.ZERO, [0])
	_check(player.action_slot == -1 and player.cooldowns[1] == 240,
		"An interrupted 40-power dash uses its full four-second cooldown at Speed 100.")


func _check_area_cooldowns(game: Node) -> void:
	game.opponent_id = 255
	for fixture in [[254, 587, "earthquake"], [258, 512, "surf"], [259, 330, "bulldoze"]]:
		game.player_id = fixture[0]
		game._show_battle()
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		var player = battle.player
		player.panel[5] = 100
		player.moves[3] = Roster.get_move(fixture[2])
		battle.advance(Vector2.ZERO, false, [3])
		for index in range(player.windup_left):
			battle.advance(Vector2.ZERO, false, [])
		_check(player.cooldowns[3] == fixture[1] and player.cooldown_totals[3] == fixture[1],
			"The area cooldown and HUD use %d ticks for %s at Speed 100." % [fixture[1], player.moves[3].name])

	game.player_id = 254
	game._show_battle()
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	battle.player.moves[3] = Roster.get_move("earthquake")
	battle.player.panel[5] = 100
	battle.player.position = Vector2(350, 250)
	battle.enemy.position = Vector2(389, 250)
	battle.enemy.moves[0] = Roster.get_move("pound")
	battle.advance(Vector2.ZERO, false, [3], Vector2.ZERO, [0])
	_check(battle.player.action_slot == -1 and battle.player.cooldowns[3] == 235,
		"Earthquake windup interruption uses 40 percent of the adjusted duration.")


func _check_hit_animation(game: Node) -> void:
	for fixture: Array in [
		[255, 0, 39.0, false],
		[255, 3, 205.0, false],
		[257, 1, 325.0, false],
		[255, 0, 39.0, true],
	]:
		game.player_id = fixture[0]
		game.opponent_id = 447
		game._show_battle()
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		var player = battle.player
		var enemy = battle.enemy
		player.moves[fixture[1]] = Roster.get_move({0:"pound", 3:"swift", 1:"blaze_kick"}[fixture[1]])
		player.reset_pp()
		var beside_wall: bool = fixture[3]
		var center := ArenaLayout.FLOOR.get_center()
		enemy.position = Vector2(ArenaLayout.FLOOR.end.x - 26.0, center.y) if beside_wall else center
		player.position = enemy.position - Vector2(float(fixture[2]), 0.0)
		var contact: Vector2 = enemy.position
		var before: int = enemy.hp
		battle.advance(Vector2.ZERO, false, [fixture[1]])
		for tick in range(120):
			if enemy.hp < before:
				break
			battle.advance(Vector2.ZERO, false, [])
		_check(enemy.hp < before and enemy.hit_flash > 0 and enemy.hit_pose_clock == 0,
			"Each attack starts the flinch on the damage frame.")
		var first_step: float = enemy.position.x - contact.x
		_check(first_step > 0.0 and enemy.frame.atlas == enemy.hit_break_atlas
			and enemy.frame.region.position == Vector2(0, 256) and not enemy.visual.flip_h,
			"The enemy moves away from impact and shows the first hit pose on contact.")
		for tick in range(15):
			battle.advance(Vector2.ZERO, false, [])
		_check(enemy.frame.atlas == enemy.hit_break_atlas and enemy.frame.region.position == Vector2(768, 256),
			"The flinch progresses through the existing hit reaction frames.")
		for tick in range(7):
			battle.advance(Vector2.ZERO, false, [])
		var before_last: float = enemy.position.x
		battle.advance(Vector2.ZERO, false, [])
		var expected := 26.0 if beside_wall else EXPECTED_HIT_RETREAT
		_check(is_equal_approx(enemy.position.x - contact.x, expected)
			and is_equal_approx(enemy.position.y, contact.y) and enemy.position.x - before_last < first_step,
			"Retreat covers one-third of the arena floor length and stops at the boundary.")
		for tick in range(6):
			battle.advance(Vector2.ZERO, false, [])
		_check(enemy.frame.atlas == enemy.idle, "The target returns to idle after the retreat.")

	game.player_id = 447
	game.opponent_id = 255
	game._show_battle()
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	var player = battle.player
	var enemy = battle.enemy
	player.position = Vector2(800, 250)
	enemy.position = Vector2(839, 250)
	player.stamina = 0.1
	var break_origin: Vector2 = player.position
	battle.enemy.moves[0] = Roster.get_move("pound")
	battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [0])
	_check(player.break_left > 0 and player.frame.atlas == player.hit_break_atlas
		and player.frame.region.position == Vector2(0, 768) and not player.visual.flip_h
		and player.position.x < break_origin.x,
		"A stamina-breaking hit starts the directional fall and retreat together.")
	for tick in range(23):
		battle.advance(Vector2.ZERO, false, [])
	_check(is_equal_approx(player.position.x, break_origin.x - EXPECTED_HIT_RETREAT) and player.break_left > 0,
		"The broken fighter slides after impact while the existing recovery continues.")
	for tick in range(90):
		battle.advance(Vector2.ZERO, false, [])
	_check(player.frame.atlas == player.idle, "Riolu resumes idle after stamina break recovery.")

	game._show_battle()
	battle = game.get_node("Battle")
	battle.set_physics_process(false)
	player = battle.player
	enemy = battle.enemy
	player.position = Vector2(800, 250)
	enemy.position = Vector2(855, 250)
	var air_origin: Vector2 = player.position
	var hp_before: int = player.hp
	battle.advance(Vector2.ZERO, true, [], Vector2.ZERO, [3])
	for tick in range(35):
		battle.advance(Vector2.ZERO, false, [])
		if player.hp < hp_before:
			break
	_check(player.hp < hp_before and player.height > 0.0 and player.hit_flash > 0
		and player.position.x < air_origin.x,
		"An airborne homing hit retreats on contact at the current jump height.")
	for tick in range(10):
		battle.advance(Vector2.ZERO, false, [])
	_check(player.height > 0.0 and player.position.x < air_origin.x and player.frame.atlas == player.hit_break_atlas,
		"An airborne target continues to recoil along its height trajectory.")
	for tick in range(100):
		battle.advance(Vector2.ZERO, false, [])
	_check(player.grounded() and is_equal_approx(player.position.x, air_origin.x - EXPECTED_HIT_RETREAT),
		"An airborne retreat follows the regular descent and reaches its horizontal endpoint.")


func _check_arena_space(game: Node) -> void:
	game.player_id = 252
	game.opponent_id = 255
	game._show_battle()
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	var viewport_size: Vector2 = root.get_visible_rect().size
	_check(viewport_size == Vector2(896, 640), "The arena camera keeps the battle viewport readable.")
	_check(battle.hud.skill_buttons[0].get_global_rect().end.y > 540,
		"The battle controls stay at the bottom of the screen.")
	var player = battle.player
	battle.finish_entrance()
	var world_camera := root.get_camera_3d()
	_check(world_camera != null and world_camera.projection == Camera3D.PROJECTION_PERSPECTIVE,
		"The training arena uses a true perspective camera.")
	_check(world_camera != null and world_camera.rotation_degrees.is_equal_approx(Vector3(-46.0, 0.0, 0.0)),
		"The training camera tilts down by 46 degrees and faces squarely along the court.")
	var structure := battle.get_node_or_null("Arena/Structure") as MeshInstance3D
	var sprite: Sprite3D = battle.world_view.sprite_for(player)
	_check(structure != null and structure.mesh != null and sprite.texture == player.frame,
		"The 3D court and the perspective fighter sprite use their intended meshes and artwork.")
	_check(ArenaLayout.SIZE == Vector2(1800.0, 1200.0), "The arena is larger than the original court.")
	var original_camera := world_camera.transform
	var near_scale: float = battle.world_view.screen_scale(Vector2(900.0, 1040.0))
	var far_scale: float = battle.world_view.screen_scale(Vector2(900.0, 144.0))
	_check(near_scale / far_scale > 1.2, "The perspective makes the near side larger than the far side.")
	var feet := world_camera.unproject_position(sprite.position)
	_check(feet.distance_to(battle.world_view.screen_point(player.position)) < 0.1,
		"The standing sprite anchor lands on the projected floor.")
	var sprite_bottom := sprite.position.y - 45.0 * sprite.basis.y.y
	_check(sprite.offset == Vector2(-64.0, -45.0) and sprite_bottom > 0.95,
		"The full anchored sprite quad clears the court plane without burying the body.")
	var arena_area := BattleHud.arena_view_rect(viewport_size)
	var inside_hud := true
	for x: float in [0.0, ArenaLayout.SIZE.x]:
		for z: float in [0.0, ArenaLayout.SIZE.y]:
			var p: Vector2 = battle.world_view.screen_point(Vector2(x, z))
			inside_hud = inside_hud and arena_area.has_point(p)
	_check(inside_hud, "The complete perspective arena fits between the HUD panels.")
	var control: Control = battle.hud.skill_buttons[0]
	var start_control := control.get_global_transform_with_canvas().origin
	battle.enemy.position = Vector2(789, 348)
	var walk_x := ceili(ArenaLayout.FLOOR.size.x * 60.0 / player.move_speed) + 1
	var walk_y := ceili(ArenaLayout.FLOOR.size.y * 60.0 / player.move_speed) + 1
	for index in range(walk_x):
		battle.advance(Vector2.RIGHT, false, [])
	for index in range(walk_y):
		battle.advance(Vector2.DOWN, false, [])
	_check(player.position.is_equal_approx(ArenaLayout.FLOOR.end),
		"Movement reaches the enlarged right and bottom boundaries.")
	_check(world_camera.transform == original_camera,
		"The full arena stays in frame after crossing the court.")
	_check(world_camera.unproject_position(sprite.position).distance_to(
		battle.world_view.screen_point(player.position)) < 0.1,
		"The sprite stays above the near corner without moving its projected foot position.")
	_check(control.get_global_transform_with_canvas().origin.is_equal_approx(start_control),
		"The battle controls remain in screen space.")
	for index in range(walk_y):
		battle.advance(Vector2.UP, false, [])
	for index in range(walk_x):
		battle.advance(Vector2.LEFT, false, [])
	_check(player.position.is_equal_approx(ArenaLayout.FLOOR.position),
		"Movement stops at the upper and left court boundaries.")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.physical_keycode = KEY_ESCAPE
	escape.pressed = true
	root.push_input(escape)
	_check(root.get_camera_2d() == null and root.get_camera_3d() == null
		and root.get_canvas_transform().is_equal_approx(Transform2D.IDENTITY),
		"Returning to character selection clears the perspective battle camera.")


func _check_arena_entrance(game: Node) -> void:
	game.player_id = 65802
	game.opponent_id = 257
	game.forced_opponent_trainer_id = "CHAMPION_Steven"
	game._show_battle()
	game.forced_opponent_trainer_id = ""
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	var arena := battle.get_node("Arena")
	var left := arena.get_node_or_null("PlayerScreen") as Node3D
	var right := arena.get_node_or_null("OpponentScreen") as Node3D
	var sign := arena.get_node_or_null("GymSign") as Node3D
	_check(left != null and right != null and sign != null,
		"The arena has two world-space fighter screens and a central gym sign.")
	if left == null or right == null or sign == null:
		return
	var camera := root.get_camera_3d()
	var overview := camera.transform
	var overview_offset := Vector2(camera.h_offset, camera.v_offset)
	var area := BattleHud.arena_view_rect(root.get_visible_rect().size)
	_check(left.position.x < sign.position.x and sign.position.x < right.position.x
		and sign.position.y > left.position.y and sign.position.y > right.position.y,
		"The gym sign rises centrally above the two screens.")
	var sign_title := sign.get_node("Title") as Label3D
	_check(sign_title.text == ("暮影古堡殿堂" if arena.dusk else "丰缘训练道馆") and area.has_point(camera.unproject_position(sign_title.global_position)),
		"The current gym title is visible in the battle overview.")
	_check(left.get("_species").name == "小智版甲贺忍蛙" and left.get("_portrait").resource_path.ends_with("/0658-ash.png")
		and right.get("_species").name == "火焰鸡",
		"Each physical screen displays its starting fighter, including the correct form portrait.")
	_check(battle.hud.skill_buttons[0].disabled, "Skill cards are disabled during the opening sequence.")
	var player_trainer := battle.world_view.get_node("PlayerTrainer") as Sprite3D
	var opponent_trainer := battle.world_view.get_node("OpponentTrainer") as Sprite3D
	_check(player_trainer.position.x < ArenaLayout.FLOOR.position.x
		and opponent_trainer.position.x > ArenaLayout.FLOOR.end.x
		and player_trainer.texture.atlas.resource_path.ends_with("/assets/trainers/entrance/brendan.png")
		and opponent_trainer.texture.atlas.resource_path.ends_with("/assets/trainers/entrance/opponents/CHAMPION_Steven.png"),
		"Brendan and the drawn opponent occupy opposite sidelines outside combat.")
	_check(battle._trainer_entrance.player_name() == "佑树" and battle._trainer_entrance.opponent_name() == "大吾"
		and is_equal_approx(battle._trainer_entrance.total_duration, 7.84),
		"The Steven sample names Brendan and 大吾 on a 7.84s timeline.")
	# 全部 86 套素材可加载、名称非空、切片与帧范围有效，中文名不退回英文 ID。
	var catalog_entries := 0
	var catalog_ok := true
	for entry: Dictionary in TrainerCatalog.all():
		catalog_entries += 1
		var valid: bool = TrainerCatalog.is_valid(entry)
		var fs: Vector2i = entry.frame_size
		var count := int(entry.frame_count)
		catalog_ok = catalog_ok and valid and not String(entry.name).is_empty() \
			and String(entry.name) != String(entry.id) and int(entry.action_start) >= 0 \
			and int(entry.action_end) < count and int(entry.hold_frame) < count \
			and CatalogTextureCheck.frame_region_ok(entry, fs, count)
	_check(catalog_entries == 86 and catalog_ok, "All 86 trainer sheets load with valid Chinese names, slices and frame ranges.")
	var player_proxy: Sprite3D = battle.world_view.sprite_for(battle.player)
	var enemy_proxy: Sprite3D = battle.world_view.sprite_for(battle.enemy)
	var cry: AudioStreamPlayer = battle.get_node("EntranceCry")
	var starting_hp: int = battle.player.hp
	var starting_position: Vector2 = battle.player.position
	_check(battle._trainer_entrance.visible and not player_proxy.visible and not enemy_proxy.visible,
		"The name banners precede both send-outs.")
	battle._entrance_time = 0.95
	battle._update_entrance_view()
	_check(battle._trainer_entrance.phase() == "banner_hold"
		and camera.transform.is_equal_approx(overview) and not player_proxy.visible,
		"The banners hold over the exact overview before any action.")
	battle._entrance_time = 2.60
	battle._update_entrance_view()
	_check(battle._trainer_entrance.phase() == "action" and battle._trainer_entrance.enemy_action_frame() == 5
		and not camera.transform.is_equal_approx(overview)
		and opponent_trainer.texture.region.position.x == 5.0 * 76.0 + battle._opponent_trainer_profile.bbox.position.x,
		"The camera focuses the opponent while the real Steven frames play in order.")
	battle._entrance_time = 3.28
	battle._update_entrance_view()
	_check(battle._trainer_entrance.phase() == "enemy_hold" and battle._trainer_entrance.enemy_action_frame() == 10,
		"Steven holds his pointing pose after the action.")
	battle._entrance_time = 3.92
	battle._update_entrance_view()
	_check(battle._trainer_entrance.phase() == "player_closeup" and not player_proxy.visible
		and battle._trainer_entrance.player_name() == "佑树",
		"The camera cuts to Brendan's close-up after the enemy hold.")
	battle._entrance_time = 4.75
	battle._update_entrance_view()
	_check(battle._trainer_entrance.phase() == "arena_hold" and camera.transform.is_equal_approx(overview)
		and Vector2(camera.h_offset, camera.v_offset).is_equal_approx(overview_offset)
		and battle._entrance_camera_active == false
		and battle._trainer_entrance.clock < battle._trainer_entrance.first_throw()
		and not player_proxy.visible and not enemy_proxy.visible,
		"The exact overview is restored before the first throw and no fighter is out yet.")
	battle._physics_process(battle.TrainerEntrance.release_time(0, 1.10) - 4.75 + 0.01)
	_check(player_proxy.visible and not enemy_proxy.visible and cry.stream.resource_path.ends_with("/0658.mp3"),
		"The first ball opens before the opponent appears and plays the player's species cry.")
	battle._physics_process(battle.TrainerEntrance.THROW_GAP)
	_check(enemy_proxy.visible and cry.stream.resource_path.ends_with("/0257.mp3"),
		"The second ball opens and plays the opponent's species cry.")
	battle._physics_process(0.6)
	_check(not battle._trainer_entrance.visible, "The send-out overlay clears before combat.")
	_check(not battle.is_showing_entrance() and battle.frame_number == 0 and battle.player.hp == starting_hp
		and battle.player.position == starting_position and camera.transform.is_equal_approx(overview)
		and Vector2(camera.h_offset, camera.v_offset).is_equal_approx(overview_offset),
		"The entrance holds combat and restores the exact overview before play.")
	_check(opponent_trainer.texture.atlas.resource_path.ends_with("/assets/trainers/entrance/opponents/CHAMPION_Steven.png")
		and player_trainer.texture.atlas.resource_path.ends_with("/assets/trainers/entrance/brendan.png"),
		"Returning to the overview keeps both trainer identities.")
	battle._physics_process(1.0 / 60.0)
	_check(battle.frame_number == 1 and not battle.hud.skill_buttons[0].disabled,
		"Combat and the skill controls resume after the entrance.")
	battle.rematch_requested.emit()
	battle = game.get_node("Battle")
	battle.set_physics_process(false)
	var rematch_profile: Dictionary = battle._opponent_trainer_profile
	_check(battle.is_showing_entrance() and String(rematch_profile.name) != "" 
		and String(rematch_profile.person_key) != "CHAMPION_Steven",
		"A rematch starts a fresh face-off with a newly drawn non-repeating opponent.")
	var fresh_camera := root.get_camera_3d()
	var fresh_overview := fresh_camera.transform
	var space := InputEventKey.new()
	space.physical_keycode = KEY_SPACE
	space.pressed = true
	battle._unhandled_key_input(space)
	battle._physics_process(1.0 / 60.0)
	_check(not battle.is_showing_entrance() and battle.frame_number == 0 and fresh_camera == root.get_camera_3d()
		and root.get_camera_3d().transform.is_equal_approx(fresh_overview)
		and battle.world_view.sprite_for(battle.player).visible and battle.world_view.sprite_for(battle.enemy).visible
		and not battle._trainer_entrance.visible,
		"Skipping the entrance restores the rematch overview without advancing combat.")
	_check(battle.world_view.get_node("OpponentTrainer").texture.atlas.resource_path.ends_with(
		"/assets/trainers/entrance/opponents/%s.png" % String(rematch_profile.id)),
		"The rematch sideline and banner keep the same newly drawn identity after skipping.")
	var rematch_camera := root.get_camera_3d()
	battle.world_view.focus_cast(Vector2(328, 147), Vector2.UP, 1.0)
	_check(not rematch_camera.get_cull_mask_value(ArenaLayout.REAR_ARCHITECTURE_LAYER),
		"The rear grandstand and screens clear the cast camera when viewed from behind.")
	battle.world_view.focus_cast(Vector2(328, 147), Vector2.UP, 0.0)
	_check(rematch_camera.get_cull_mask_value(ArenaLayout.REAR_ARCHITECTURE_LAYER),
		"The whole stadium returns with the combat overview.")


func _check_riolu(game: Node) -> void:
	var species := Roster.get_species(447)
	_check(not species.is_empty(), "Riolu is in the playtest roster.")
	if species.is_empty():
		return
	_check(species.types == ["fighting"] and species.ability == "不屈之心"
		and species.alternate_ability == "精神力" and species.hidden_ability == "恶作剧之心"
		and species.base_exp == 57 and species.growth_group == "medium_slow"
		and species.evolves_to == 448 and species.evolutions[0].id == 448
		and "亲密度达到 160" in species.evolutions[0].condition and "白天" in species.evolutions[0].condition, "Riolu uses Scarlet/Violet species and evolution data.")
	_check(species.moves == ["force_palm", "vacuum_wave", "rock_smash", "metal_claw"]
		and species.learn == ["Lv.36", "Lv.24", "Lv.20", "Lv.8"]
		and Roster.stats(species) == [221, 176, 116, 106, 116, 156]
		and Roster.experience_at(21) == 6458, "Riolu has a legal loadout and the shared training panel.")
	game._show_selection()
	var selection = game.get_node("FighterSelection")
	selection.select_fighter(448)
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_LEFT
	selection._input(key)
	_check(selection.selected_id == 447 and selection._portraits.get(447) is Texture2D,
		"Riolu's player card can be selected by keyboard and has the supplied portrait.")
	selection._submit()
	_check(game.player_id == 447 and game.current_view.get("_profile").stats == Roster.stats(species),
		"Riolu opens the shared detail page with the same stats.")

	game.opponent_id = 252
	game._show_battle()
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	var player = battle.player
	var enemy = battle.enemy
	_check(player.panel == [663, 202, 232, 122, 232, 156] and player.max_stamina == 216.0
		and is_equal_approx(player.move_speed, 164.550752)
		and is_equal_approx(20.0 * player.recovery_multiplier, 20.0 * pow(1.56, 0.18)),
		"Riolu derives its battle panel, stamina and movement from the shared formulas.")
	_check(player.idle != null and player.idle.get_size() == Vector2(1024, 1024),
		"Riolu loads the approved eight-direction idle atlas.")
	for row in range(8):
		battle.advance(Vector2.DOWN.rotated(row * PI / 4.0), false, [])
		_check(player.frame.atlas == player.walk and player.frame.region.position.y == row * 128,
			"Riolu walks in the matching direction row %d." % row)
		battle.advance(Vector2.ZERO, false, [])
		_check(player.frame.atlas == player.idle and player.frame.region.position == Vector2(0, row * 128),
			"Riolu returns to the matching idle row %d." % row)
	battle.advance(Vector2.ONE, true, [])
	for tick in range(18):
		battle.advance(Vector2.ZERO, false, [])
	_check(player.jump != null and player.frame.atlas == player.jump and player.height > 0.0
		and player.jump.resource_path.ends_with("/0447/hop-hop.png"),
		"Riolu uses the approved airborne jump frames.")
	for tick in range(42):
		battle.advance(Vector2.ZERO, false, [])
	battle.advance(Vector2(-1, 1), false, [])
	player.position = Vector2(840, 600)
	enemy.position = player.position + Vector2(-24, 24)
	player.stamina = 0.1
	enemy.moves[0] = Roster.get_move("pound")
	battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [0])
	_check(player.break_total == 81 and player.frame.atlas == player.hit_break_atlas
		and player.hit_break_atlas.resource_path.ends_with("/0447/combat-pain.png")
		and not player.visual.flip_h, "Riolu enters its unmirrored left-down break sequence.")
	for tick in range(24):
		battle.advance(Vector2.RIGHT, false, [])
		_check(player.frame.atlas == player.hit_break_atlas and not player.visual.flip_h,
			"Riolu cannot turn away from the impact during the fall.")
	for tick in range(100):
		battle.advance(Vector2.ZERO, false, [])
	_check(player.break_left == 0 and player.frame.atlas == player.idle
		and player.frame.region.position.y == 128.0,
		"Riolu recovers into the same left-down idle direction.")
	game._show_selection()


func _check_lucario(game: Node) -> void:
	var species := Roster.get_species(448)
	_check(not species.is_empty(), "Lucario is in the playtest roster.")
	if species.is_empty():
		return
	_check(species.types == ["fighting", "steel"] and species.base_stats == [70, 110, 70, 115, 70, 90]
		and species.ability == "不屈之心" and species.alternate_ability == "精神力"
		and species.hidden_ability == "正义之心" and species.base_exp == 184
		and species.growth_group == "medium_slow" and not species.can_fly,
		"Lucario uses the base Scarlet/Violet form and species data.")
	var aura := Roster.get_move("aura_sphere")
	_check(species.moves == ["close_combat", "meteor_mash", "aura_sphere", "dragon_pulse"]
		and species.learn == ["Lv.60", "Lv.48", "进化习得", "Lv.52"]
		and aura.get("power") == 80 and aura.get("category") == "special"
		and aura.get("type") == "fighting" and aura.get("kind") == "homing"
		and aura.get("always_hits", false), "Lucario has four legal moves, including strong-lock Aura Sphere.")

	game._show_selection()
	var selection = game.get_node("FighterSelection")
	selection.select_fighter(447)
	var down := InputEventKey.new()
	down.pressed = true
	down.keycode = KEY_DOWN
	selection._input(down)
	_check(selection.selected_id == 448 and selection._portraits.get(448) is Texture2D,
		"Lucario has a keyboard-selectable card and its own portrait.")
	if selection.selected_id != 448:
		return
	selection._submit()
	_check(game.current_view.get("_profile").stats == [281, 256, 176, 266, 176, 216],
		"Lucario's details show the neutral level 100 training panel.")

	game.opponent_id = 252
	game._show_battle()
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	var player = battle.player
	var enemy = battle.enemy
	_check(player.panel == [843, 294, 352, 306, 352, 216] and player.max_stamina == 238.0
		and is_equal_approx(player.move_speed, 181.425621),
		"Lucario derives its battle stats, stamina and movement from the shared formulas.")
	_check(player.idle != null and player.idle.resource_path.ends_with("/0448/idle-idle.png")
		and player.walk.resource_path.ends_with("/0448/combat-walk.png")
		and player.jump.resource_path.ends_with("/0448/hop-hop.png")
		and player.hit_break_atlas.resource_path.ends_with("/0448/combat-pain.png"),
		"Lucario uses all four approved sprite atlases.")
	for row in range(8):
		battle.advance(Vector2.DOWN.rotated(row * PI / 4.0), false, [])
		_check(player.frame.atlas == player.walk and player.frame.region.position.y == 128.0 * row,
			"Lucario walks in matching row %d." % row)
		battle.advance(Vector2.ZERO, false, [])
		_check(player.frame.atlas == player.idle and player.frame.region.position == Vector2(0, 128 * row),
			"Lucario stops on matching idle row %d." % row)
	battle.advance(Vector2.ONE, true, [])
	for tick in range(18):
		battle.advance(Vector2.ZERO, false, [])
	_check(player.height > 0.0 and player.frame.atlas == player.jump and not player.visual.flip_h,
		"Lucario uses its original southeast jump pose in the air.")
	for tick in range(42):
		battle.advance(Vector2.ZERO, false, [])
	_check(player.grounded() and player.frame.atlas == player.idle,
		"Landing returns Lucario to its idle atlas.")

	player.position = Vector2(840, 600)
	enemy.position = player.position + Vector2(-24, 24)
	enemy.moves[0] = Roster.get_move("pound")
	battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [0])
	var guard_poses := {}
	for tick in range(70):
		if player.frame.atlas == player.hit_break_atlas and player.break_left == 0:
			guard_poses[int(player.frame.region.position.x / 128.0)] = true
		battle.advance(Vector2.ZERO, false, [])
	_check(guard_poses.has(0) and guard_poses.has(1) and guard_poses.has(2),
		"Lucario plays the new guard, brace and retreat frames on a protected hit.")

	game._show_battle()
	battle = game.get_node("Battle")
	battle.set_physics_process(false)
	player = battle.player
	enemy = battle.enemy
	battle.advance(Vector2(-1, 1), false, [])
	player.position = Vector2(840, 600)
	enemy.position = player.position + Vector2(-24, 24)
	player.stamina = 0.1
	enemy.moves[0] = Roster.get_move("pound")
	battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [0])
	_check(player.break_total == 76 and player.frame.atlas == player.hit_break_atlas
		and not player.visual.flip_h, "Lucario enters its unmirrored southwest break sequence.")
	var break_poses := {}
	for tick in range(78):
		if player.frame.atlas == player.hit_break_atlas:
			var region: Vector2 = player.frame.region.position / 128.0
			_check(region.y == 1, "Lucario holds its southwest hurt row.")
			break_poses[int(region.x)] = true
		battle.advance(Vector2.ZERO, false, [])
	for index in range(12):
		_check(break_poses.has(index), "Lucario plays break/recovery frame %d." % (index + 1))
	_check(player.break_left == 0 and player.frame.atlas == player.idle
		and player.frame.region.position.y == 128.0,
		"Lucario rises into the matching southwest idle row.")

	player.position = ArenaLayout.FLOOR.position
	enemy.position = ArenaLayout.FLOOR.end
	var before: int = enemy.hp
	battle.advance(Vector2.ZERO, false, [2])
	_check(player.action_slot == 2 and player.windup_left > 0,
		"Aura Sphere begins casting against the opposite corner target.")
	for tick in range(95):
		battle.advance(Vector2.ZERO, false, [])
		if enemy.hp < before:
			break
	_check(enemy.hp < before and player.cooldown_totals[2] == 375,
		"Aura Sphere hits across the arena and uses the shared power and speed cooldown.")
	_check(battle.projectiles.is_empty(), "The single Aura Sphere leaves flight on contact.")
	var impacts: Array = battle.bursts.filter(func(burst: Dictionary) -> bool:
		return burst.kind == "aura_sphere_impact")
	_check(impacts.size() == 1 and Vector2(impacts[0].position).distance_to(ArenaLayout.FLOOR.end) <= 17.0,
		"Aura Sphere plays one dedicated shock ring at its actual swept contact.")
	game._show_selection()


func _check_metal_claw(game: Node) -> void:
	game.opponent_id = 258
	for fixture: Array in [[448, false], [447, false], [447, true]]:
		game.player_id = fixture[0]
		game._show_battle()
		var battle = game.get_node("Battle")
		battle.set_physics_process(false)
		battle.finish_entrance()
		var player = battle.player
		player.moves[1] = Roster.get_move("metal_claw")
		player.reset_pp()
		var enemy = battle.enemy
		player.position = Vector2(300, 410)
		enemy.position = Vector2(1340, 410)
		var dodge: bool = fixture[1]
		var health: int = enemy.hp
		battle.advance(Vector2.ZERO, false, [1])
		_check(player.action_slot == 1, "Metal Claw acquires its target across the arena.")
		var steps: Array[float] = []
		var sprite = battle.world_view.sprite_for(player)
		var body_visible_during_dash := false
		for tick in range(100):
			if player.lock_dash_strike_frame >= 0 or player.action_slot < 0:
				break
			var previous: Vector2 = player.position
			# Move the target sideways after the opening straight leg is underway.
			battle.advance(Vector2.ZERO, false, [], Vector2.DOWN if tick >= 12 else Vector2.ZERO)
			var distance := previous.distance_to(player.position)
			if player.lock_dash_started >= 0 and player.lock_dash_strike_frame < 0 and player.action_slot == 1:
				body_visible_during_dash = body_visible_during_dash or sprite.visible
			if distance > 0.01 and steps.size() < 6:
				steps.append(distance)
		var strike: int = player.lock_dash_strike_frame
		_check(steps.size() == 6 and steps[0] < steps[3] and steps[3] < steps[5],
			"Metal Claw builds speed over its first five dash frames.")
		_check(strike == battle.frame_number + 12 and player.position.y > 419.0 and enemy.hp == health,
			"Metal Claw corrects toward the moved target and gives the twelve-frame claw cue.")
		_check(not body_visible_during_dash and sprite.visible,
			"Metal Claw replaces the body during the dash and restores it for the claw cue.")
		if strike <= battle.frame_number:
			continue
		var hit_ticks: Array[int] = []
		var fracture_count := 0
		for tick in range(battle.frame_number + 1, strike + 18):
			var previous_hp: int = enemy.hp
			battle.advance(Vector2.ZERO, false, [], Vector2.UP, [], false, false, dodge and tick == strike - 4)
			if enemy.hp < previous_hp:
				hit_ticks.append(tick)
			if tick == strike:
				fracture_count = battle.bursts.filter(func(burst: Dictionary) -> bool:
					return burst.kind == "metal_claw_impact").size()
				_check(battle.bursts.any(func(burst: Dictionary) -> bool:
					return burst.kind == "metal_claw_swing"), "Metal Claw completes the swing on the scheduled frame.")
		_check(hit_ticks == ([] if dodge else [strike]) and fracture_count == (0 if dodge else 1),
			"Metal Claw's three rifts share one hit and do not appear on a successful Shift dodge.")
		_check(player.action_slot < 0 and player.cooldown_totals[1] > 0,
			"Metal Claw recovers and uses the shared cooldown after hitting or missing.")
	game._show_selection()


func _check_charmander(game: Node) -> void:
	var species := Roster.get_species(4)
	_check(not species.is_empty(), "Charmander is in the playtest roster.")
	if species.is_empty():
		return
	_check(species.types == ["fire"] and species.ability == "猛火" and species.hidden_ability == "太阳之力"
		and species.base_exp == 62 and species.growth_group == "medium_slow"
		and species.evolves_to == 5 and species.evolution_level == 16,
		"Charmander has its Scarlet/Violet form, abilities, EXP and evolution data.")
	_check(species.moves == ["ember", "flame_charge", "flamethrower", "metal_claw"]
		and species.learn == ["Lv.4", "TM038", "Lv.24", "TM031"],
		"Charmander has four legal Scarlet/Violet moves.")

	game._show_selection()
	var selection = game.get_node("FighterSelection")
	selection.select_fighter(5)
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_LEFT
	selection._input(key)
	_check(selection.selected_id == 4, "Left from Charmeleon selects Charmander in dex order.")
	key.keycode = KEY_RIGHT
	selection._input(key)
	_check(selection.selected_id == 5, "Right returns to Charmeleon.")
	selection.select_fighter(4)
	selection._submit()
	_check(game.player_id == 4 and game.current_view.find_child("FooterAction", true, false) != null,
		"Charmander can open the detail page from selection.")

	game.opponent_id = 255
	game._show_battle()
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	var player = battle.player
	var enemy = battle.enemy
	_check(Roster.stats(species) == [219, 140, 122, 156, 136, 166]
		and player.panel == [657, 161, 244, 179, 272, 166] and player.max_stamina == 220.0
		and absf(player.move_speed - 167.646665) < 0.001,
		"Charmander's raw stats, battle panel, speed and stamina come from the shared formulas.")
	_check(player.idle != null and player.idle.resource_path.ends_with("/0004-idle-8dir.png")
		and player.idle.get_size() == Vector2(1024, 1024),
		"Charmander loads its eight-way idle atlas.")
	for row in range(8):
		var direction := Vector2.DOWN.rotated(row * PI / 4.0)
		battle.advance(direction, false, [])
		_check(player.frame.atlas == player.walk and player.frame.region.position.y == row * 128,
			"Charmander walks in row %d." % row)
		battle.advance(Vector2.ZERO, false, [])
		_check(player.frame.atlas == player.idle and player.frame.region.position == Vector2(0, row * 128),
			"Charmander stops on the matching idle pose in row %d." % row)
	battle.advance(Vector2.ZERO, true, [])
	for tick in range(20):
		battle.advance(Vector2.ZERO, false, [])
	_check(player.height > 0.0 and player.frame.atlas == player.jump
		and player.jump.resource_path.ends_with("/0004-jump-se.png"),
		"Charmander plays its jump above the arena floor.")
	for tick in range(40):
		battle.advance(Vector2.ZERO, false, [])
	player.position = Vector2(350, 250)
	enemy.position = Vector2(385, 250)
	battle.enemy.moves[0] = Roster.get_move("pound")
	battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [0])
	_check(player.frame.atlas == player.hit_break_atlas
		and player.hit_break_atlas.resource_path.ends_with("/0004-guard-break-sw.png")
		and player.frame.region.position == Vector2.ZERO,
		"Charmander's normal hit uses the first guard pose.")
	for tick in range(24):
		battle.advance(Vector2.ZERO, false, [])
	player.position = Vector2(350, 250)
	enemy.position = Vector2(385, 250)
	enemy.cooldowns[0] = 0
	player.stamina = 0.1
	battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [0])
	_check(player.break_total == 80 and player.frame.atlas == player.hit_break_atlas
		and player.frame.region.position == Vector2(384, 0),
		"Charmander enters the break poses with the speed-derived recovery time.")
	for tick in range(player.break_total - 1):
		battle.advance(Vector2.ZERO, false, [])
	_check(player.frame.atlas == player.hit_break_atlas and player.frame.region.position == Vector2(384, 256),
		"Charmander reaches its stand-up pose before recovery completes.")
	battle.advance(Vector2.ZERO, false, [])
	_check(player.frame.atlas == player.idle and player.can_act()
		and is_equal_approx(player.stamina, player.max_stamina),
		"Charmander resumes the matching idle with restored stamina.")

	for slot in [0, 2]:
		game._show_battle()
		battle = game.get_node("Battle")
		battle.set_physics_process(false)
		player = battle.player
		enemy = battle.enemy
		player.position = ArenaLayout.FLOOR.position
		enemy.position = ArenaLayout.FLOOR.end
		var hp_before: int = enemy.hp
		battle.advance(Vector2.ZERO, false, [slot])
		_check(player.action_slot == slot, "Charmander's ranged skill locks the opposite arena corner.")
		for tick in range(100):
			battle.advance(Vector2.ZERO, false, [])
		_check(enemy.hp < hp_before and player.cooldown_totals[slot] > 0,
			"Charmander's Ember and Flamethrower reach the opposite corner and start cooldown.")
	game._show_selection()


func _check_charizard(game: Node) -> void:
	var species := Roster.get_species(6)
	_check(not species.is_empty(), "Charizard is selectable in the playtest.")
	if species.is_empty():
		return
	_check(species.form == 0 and species.types == ["fire", "flying"] and species.can_fly
		and species.base_exp == 267 and species.growth_group == "medium_slow"
		and Roster.get_species(5).evolves_to == 6 and Roster.get_species(5).evolution_level == 36,
		"Charizard uses its Scarlet/Violet form, flight capability, and evolution.")
	_check(species.moves == ["fire_blast", "air_cutter", "heat_wave", "dragon_pulse"]
		and species.learn == ["TM141", "TM040", "Lv.1", "TM115"],
		"Charizard uses four Scarlet/Violet-legal moves.")

	game._show_selection()
	var selection = game.get_node("FighterSelection")
	selection.select_fighter(5)
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_DOWN
	selection._input(key)
	var card := selection.find_child("Fighter6", true, false) as Button
	var portrait := selection._portraits.get(6) as Texture2D
	_check(selection.selected_id == 6 and card != null
		and card.position.y >= 0 and card.position.y + card.size.y <= selection.LIST_INNER.size.y
		and portrait != null and portrait.resource_path.ends_with("/icon/6.png"),
		"Charizard has a reachable list row with its dex icon inside the list.")

	game.player_id = 6
	game.opponent_id = 255
	game._show_battle()
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	var player = battle.player
	var enemy = battle.enemy
	_check(Roster.stats(species) == [297, 204, 192, 254, 206, 236]
		and player.panel == [891, 235, 384, 292, 412, 236] and player.max_stamina == 244.0,
		"Charizard uses the shared stat and stamina formulas.")
	_check(player.flight != null and player.jump == null
		and player.idle.get_size() == Vector2(1024, 1024), "Charizard loads flight and eight-directional idle art.")
	for row in range(8):
		battle.advance(Vector2.DOWN.rotated(row * PI / 4.0), false, [])
		_check(player.frame.atlas == player.walk and player.frame.region.position.y == row * 128,
			"Charizard walks in row %d." % row)
		var breathing := {}
		for tick in range(78):
			battle.advance(Vector2.ZERO, false, [])
			breathing[player.frame.region.position.x] = true
		_check(breathing.size() == 8 and player.frame.atlas == player.idle and player.frame.region.position.y == row * 128,
			"Charizard breathes in row %d." % row)

	battle.advance(Vector2.UP, true, [])
	_check(player.flight_active() and player.jump_clock < 0 and player.frame.atlas == player.flight
		and not player.grounded() and is_equal_approx(player.stamina, player.max_stamina),
		"Space starts flight with the flight atlas without a stamina cost.")
	for row in range(4):
		var direction: Vector2 = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT][row]
		var wing_frames := {}
		for tick in range(42):
			battle.advance(direction, false, [])
			wing_frames[player.frame.region.position.x] = true
			_check(player.frame.atlas == player.flight and player.frame.region.position.y == row * 128
				and not player.visual.flip_h, "Flight uses the authored atlas row %d." % row)
		_check(wing_frames.size() == 8, "Flight plays all eight wing frames in row %d." % row)
	_check(is_equal_approx(player.stamina, player.max_stamina),
		"Sustained flight preserves stamina.")
	battle.advance(Vector2.ZERO, false, [2])
	_check(player.action_slot == 2 and player.windup_left > 0, "Flamethrower can start while flying.")
	var before_landing: float = player.stamina
	battle.advance(Vector2.ZERO, true, [3])
	_check(player.flight_active() and player.action_slot == 2 and not player.grounded()
		and player.frame.atlas == player.flight and is_equal_approx(player.stamina, before_landing),
		"Space starts descent during windup without upkeep, a second cast, or an interruption.")
	for tick in range(14):
		battle.advance(Vector2.ZERO, false, [])
	_check(not player.grounded() and is_equal_approx(player.stamina, before_landing),
		"All 15 descent frames before touchdown remain airborne and spend no upkeep.")
	battle.advance(Vector2.ZERO, false, [])
	_check(player.grounded() and not player.flight_active() and player.frame.atlas != player.flight,
		"Touchdown ends flight exactly 15 frames after pressing Space.")

	for tick in range(40):
		battle.advance(Vector2.ZERO, false, [])
	battle.advance(Vector2.ZERO, true, [])
	for tick in range(8):
		battle.advance(Vector2.ZERO, false, [])
	player.stamina = 0.0
	battle.advance(Vector2.ZERO, false, [])
	_check(player.break_left == player.break_total and not player.grounded()
		and player.frame.atlas == player.flight, "Exhaustion starts break recovery and forces winged descent.")
	for tick in range(15):
		battle.advance(Vector2.ZERO, false, [])
	_check(player.grounded() and player.break_left == player.break_total - 15
		and player.frame.atlas == player.hit_break_atlas, "Forced descent counts toward recovery and transitions to ground art.")
	for tick in range(player.break_left):
		battle.advance(Vector2.ZERO, false, [])
	_check(player.can_act() and player.frame.atlas == player.idle
		and is_equal_approx(player.stamina, player.max_stamina), "Flight break ends in the idle art with full stamina.")

	player.position = Vector2(350, 250)
	enemy.position = Vector2(385, 250)
	battle.enemy.moves[0] = Roster.get_move("pound")
	battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [0])
	var guard_frames := {}
	for tick in range(24):
		if player.frame.atlas == player.hit_break_atlas:
			guard_frames[player.frame.region.position] = true
		battle.advance(Vector2.ZERO, false, [])
	player.position = Vector2(350, 250)
	enemy.position = Vector2(385, 250)
	_check(guard_frames.size() == 3, "A regular hit uses all three Charizard guard frames.")
	enemy.cooldowns[0] = 0
	player.stamina = 0.1
	battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [0])
	var break_frames := {}
	for tick in range(player.break_total):
		if player.frame.atlas == player.hit_break_atlas:
			break_frames[player.frame.region.position] = true
		battle.advance(Vector2.ZERO, false, [])
	_check(break_frames.size() == 9 and player.frame.atlas == player.idle,
		"A ground stamina break uses all nine Charizard fall and recovery frames.")

	for slot in [1, 2, 3]:
		game._show_battle()
		battle = game.get_node("Battle")
		battle.set_physics_process(false)
		player = battle.player
		enemy = battle.enemy
		player.position = ArenaLayout.FLOOR.position
		enemy.position = ArenaLayout.FLOOR.end
		var hp_before: int = enemy.hp
		battle.advance(Vector2.ZERO, false, [slot])
		_check(player.action_slot == slot and player.frame.atlas != null and enemy.hp == hp_before,
			"Charizard locks on across the arena and uses valid art for slot %d." % slot)
		for tick in range(100):
			battle.advance(Vector2.ZERO, false, [])
		_check(enemy.hp < hp_before, "Charizard hits the stationary opponent in the opposite corner with slot %d." % slot)
	game._show_selection()


func _check_charmeleon(game: Node) -> void:
	var species := Roster.get_species(5)
	_check(not species.is_empty(), "Charmeleon is selectable in the playtest.")
	if species.is_empty():
		return
	_check(species.form == 0 and species.types == ["fire"] and not species.can_fly
		and species.ability == "猛火" and species.hidden_ability == "太阳之力"
		and species.base_exp == 142 and species.growth_group == "medium_slow"
		and species.evolves_to == 6 and species.evolution_level == 36
		and Roster.experience_at(36) == 40007 and Roster.experience_at(100) == 1059860,
		"Charmeleon uses its Scarlet/Violet form, growth group and evolution.")
	_check(species.moves == ["fire_blast", "flare_blitz", "rock_slide", "swift"]
		and species.learn == ["TM141", "Lv.54", "TM086", "TM032"],
		"Charmeleon uses four Scarlet/Violet-legal moves.")

	game._show_selection()
	var selection = game.get_node("FighterSelection")
	selection.select_fighter(4)
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_DOWN
	selection._input(key)
	var card := selection.find_child("Fighter5", true, false) as Button
	_check(selection.selected_id == 5 and card != null and card.position.y + card.size.y < 589,
		"Charmeleon follows Charmander in dex order and its slot fits above the footer.")
	var portrait := selection._portraits.get(5) as Texture2D
	_check(portrait != null and portrait.resource_path.ends_with("/icon/5.png"),
		"Charmeleon uses the supplied portrait on the selection page.")

	game.player_id = 5
	game.opponent_id = 255
	game._show_battle()
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	var player = battle.player
	_check(Roster.stats(species) == [257, 164, 152, 196, 166, 196]
		and player.panel == [771, 189, 304, 225, 332, 196] and player.max_stamina == 232.0
		and absf(player.move_speed - 176.213555) < 0.001,
		"Charmeleon uses the shared battle panel, speed and stamina formulas.")
	_check(player.idle != null and player.idle.resource_path.ends_with("/0005-idle-8dir.png")
		and player.idle.get_size() == Vector2(1024, 1024),
		"Charmeleon loads its own idle atlas.")
	if player.idle == null:
		return
	for row in range(8):
		var direction := Vector2.DOWN.rotated(row * PI / 4.0)
		battle.advance(direction, false, [])
		_check(player.frame.atlas == player.walk and player.frame.region.position.y == row * 128,
			"Charmeleon walks in row %d." % row)
		var columns := {}
		for tick in range(78):
			battle.advance(Vector2.ZERO, false, [])
			columns[player.frame.region.position.x] = true
			_check(player.frame.atlas == player.idle and player.frame.region.position.y == row * 128,
				"Charmeleon preserves facing when idle in row %d." % row)
			if tick == 0:
				_check(player.frame.region.position.x == 0, "Charmeleon starts idle on its base pose.")
		_check(columns.size() == 8, "Charmeleon plays eight breathing frames in row %d." % row)

	var jump_frames := {}
	battle.advance(Vector2.ZERO, true, [])
	for tick in range(40):
		if player.frame.atlas == player.jump:
			jump_frames[player.frame.region.position] = true
		battle.advance(Vector2.ZERO, false, [])
	_check(jump_frames.size() == 9 and player.frame.atlas == player.idle and player.grounded(),
		"Charmeleon plays all nine jump frames and lands in idle.")

	var enemy = battle.enemy
	player.position = Vector2(350, 250)
	enemy.position = Vector2(385, 250)
	battle.enemy.moves[0] = Roster.get_move("pound")
	battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [0])
	var guard_frames := {}
	for tick in range(24):
		if player.frame.atlas == player.hit_break_atlas:
			guard_frames[player.frame.region.position] = true
		battle.advance(Vector2.ZERO, false, [])
	player.position = Vector2(350, 250)
	enemy.position = Vector2(385, 250)
	_check(guard_frames.size() == 3, "A regular hit plays the three Charmeleon guard frames.")
	enemy.cooldowns[0] = 0
	player.stamina = 0.1
	battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [0])
	var break_frames := {}
	for tick in range(79):
		if player.frame.atlas == player.hit_break_atlas:
			break_frames[player.frame.region.position] = true
		battle.advance(Vector2.ZERO, false, [])
	_check(player.break_total == 78 and break_frames.size() == 9 and player.can_act()
		and player.frame.atlas == player.idle and is_equal_approx(player.stamina, player.max_stamina),
		"Charmeleon plays the complete break and recovery, then returns to idle.")

	for slot in [2, 3]:
		game._show_battle()
		battle = game.get_node("Battle")
		battle.set_physics_process(false)
		player = battle.player
		enemy = battle.enemy
		player.position = ArenaLayout.FLOOR.position
		enemy.position = ArenaLayout.FLOOR.end
		var hp_before: int = enemy.hp
		battle.advance(Vector2.ZERO, false, [slot])
		_check(player.action_slot == slot and enemy.hp == hp_before,
			"Charmeleon accepts a ranged cast from the opposite arena corner.")
		for tick in range(100):
			battle.advance(Vector2.ZERO, false, [])
		_check(enemy.hp < hp_before and player.cooldown_totals[slot] > 0,
			"Charmeleon's Rock Slide and Swift reach the opposite corner and start cooldown.")
	game._show_selection()


func _check_kalos_line(game: Node) -> void:
	game._show_selection()
	var selection = game.get_node("FighterSelection")
	selection.select_fighter(448)
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_RIGHT
	for id in range(449, 494) + [495, 496, 497, 49701, 498, 499, 500, 501, 502, 503, 650, 651, 652, 653, 654, 655, 656]:
		selection._input(key)
		_check(selection.selected_id == id, "Unova and Kalos navigation follows dex and form order for %d." % id)
	if selection.selected_id != 656:
		return
	key.keycode = KEY_DOWN
	selection._input(key)
	_check(selection.selected_id == 657, "Down navigates to Frogadier in dex order.")
	selection._input(key)
	_check(selection.selected_id == 658, "Down navigates to Greninja in dex order.")
	for id in [656, 657, 658]:
		var portrait := selection._portraits.get(id) as Texture2D
		_check(portrait != null and portrait.resource_path == "res://assets/ui/showdown/icon/%d.png" % id,
			"The selection panel loads the supplied portrait for #%04d." % id)
	var froakie := Roster.get_species(656)
	var frogadier := Roster.get_species(657)
	_check(froakie.base_exp == 63 and froakie.evolves_to == 657 and froakie.evolution_level == 16,
		"Froakie has its Scarlet/Violet EXP yield and evolution.")
	_check(frogadier.base_exp == 142 and frogadier.evolves_to == 658 and frogadier.evolution_level == 36,
		"Frogadier has its Scarlet/Violet EXP yield and evolution.")

	game.player_id = 656
	game.opponent_id = 255
	game._show_battle()
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	var player = battle.player
	var enemy = battle.enemy
	_check(Roster.stats(player.species) == [223, 148, 116, 160, 124, 178]
		and player.panel == [669, 170, 232, 184, 248, 178] and player.max_stamina == 218.0,
		"Froakie derives its level 100 panel and stamina from the common rules.")
	player.position = Vector2(350, 250)
	enemy.position = Vector2(450, 250)
	battle.advance(Vector2.ZERO, false, [2])
	for tick in range(32):
		battle.advance(Vector2.ZERO, false, [])
	_check(enemy.panel[0] - enemy.hp == 28 and player.cooldown_totals[2] == 221,
		"Froakie's Water Gun uses its special panel, Water STAB and type advantage.")

	game.player_id = 657
	game.opponent_id = 252
	game._show_battle()
	battle = game.get_node("Battle")
	battle.set_physics_process(false)
	player = battle.player
	enemy = battle.enemy
	_check(player.panel == [747, 186, 280, 232, 296, 230] and player.max_stamina == 228.0,
		"Frogadier derives its level 100 panel and stamina from the common rules.")
	player.position = Vector2(350, 250)
	enemy.position = Vector2(393, 250)
	battle.advance(Vector2.ZERO, false, [0])
	for tick in range(55):
		if player.action_slot < 0:
			break
		battle.advance(Vector2.ZERO, false, [])
	_check(enemy.panel[0] - enemy.hp == 35 and player.cooldown_totals[0] == 292,
		"Frogadier's Aerial Ace uses physical damage and Flying type advantage.")
	for tick in range(40):
		if player.can_act():
			break
		battle.advance(Vector2.ZERO, false, [])
	player.position = Vector2(350, 250)
	enemy.position = Vector2(450, 250)
	var before_ice: int = enemy.hp
	battle.advance(Vector2.ZERO, false, [3])
	for tick in range(45):
		battle.advance(Vector2.ZERO, false, [])
	_check(before_ice - enemy.hp == 48 and player.cooldown_totals[3] == 411,
		"Frogadier's Ice Beam uses its special panel and Ice type advantage.")
	battle.exit_requested.emit()


func _check_mega_evolution(game: Node) -> void:
	var enter := InputEventKey.new()
	enter.physical_keycode = KEY_ENTER
	enter.pressed = true
	var bound := InputMap.has_action("battle_mega") and enter.is_action_pressed("battle_mega")
	_check(bound, "Enter is bound to the in-battle mega evolution action.")
	if not bound:
		return

	game.player_id = 658
	game.player_ability_id = 210
	game.opponent_id = 252
	game._show_battle()
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	battle.finish_entrance()
	var player = battle.player
	var enemy = battle.enemy
	var player_position: Vector2 = player.position
	var enemy_position: Vector2 = enemy.position
	player.facing = Vector2.UP
	player.refresh_pose()
	player.hp -= 31
	player.stamina -= 24.5
	player.cooldowns[1] = 47
	player.cooldown_totals[1] = 210
	player.recovery_delay = 16

	player.jump_clock = 5
	battle._unhandled_key_input(enter)
	_check(not battle.is_mega_evolving(), "A jump in progress prevents mega evolution.")
	player.jump_clock = -1
	player.break_left = 8
	battle._unhandled_key_input(enter)
	_check(not battle.is_mega_evolving(), "Stamina break prevents mega evolution.")
	player.break_left = 0
	enter.echo = true
	battle._unhandled_key_input(enter)
	_check(not battle.is_mega_evolving(), "A held Enter cannot trigger mega evolution.")
	enter.echo = false

	battle._unhandled_key_input(enter)
	_check(battle.is_mega_evolving() and player.frame.region.position.y == 512,
		"Enter starts mega evolution using the current facing.")
	if not battle.is_mega_evolving():
		return
	_continue_bond_cinematic(battle)
	for tick in range(1, BondCinematic.WaterColumn.DURATION + BondCinematic.RETURN_FRAMES + 1):
		battle.advance(Vector2.LEFT, true, [0], Vector2.RIGHT, [0], true, true, true)
		if tick == 68:
			_check(Roster.playtest_id(player.species) == 658, "The original form remains until the water covers it.")
		elif tick == 69:
			_check(Roster.playtest_id(player.species) == 65802 and battle.is_mega_evolving(),
				"The same fighter changes to Ash-Greninja on the concealed frame.")
			_check(battle.arena.screens[0].get("_species").name == "小智版甲贺忍蛙" and not battle.is_showing_entrance(),
				"The in-arena screen tracks a form change without restarting the introduction.")
	_check(not battle.is_mega_evolving() and battle.frame_number == 0 and player.position == player_position
		and enemy.position == enemy_position and player.facing == Vector2.UP and player.jump_clock == -1,
		"The cinematic freezes battle simulation and keeps the original facing and position.")
	_check(player.panel == [855, 375, 340, 393, 356, 300] and player.hp == 824
		and is_equal_approx(player.stamina, 213.5) and player.cooldowns[1] == 47
		and player.cooldown_totals[1] == 210 and player.recovery_delay == 16,
		"The new form inherits HP, stamina, recovery delay, and spent slot cooldowns.")
	_check(player.moves[1].name == "燕返" and player.moves[2].power == 20
		and player.frame.atlas == player.idle and player.frame.region.position == Vector2(0, 512),
		"The transformed fighter has the Ash-Greninja moves and returns to the matching idle pose.")
	_check(is_equal_approx(player.visual.scale.x, 1.512),
		"The transformed fighter returns at its existing battle scale.")
	battle._unhandled_key_input(enter)
	_check(not battle.is_mega_evolving(), "The transformed form cannot trigger a second evolution.")
	battle.advance(Vector2.LEFT, false, [])
	_check(battle.frame_number == 1 and player.position.x < player_position.x and player.cooldowns[1] == 46,
		"Movement and cooldowns resume on the next battle frame.")

	game.player_id = 252
	game.opponent_id = 658
	game._show_battle()
	battle = game.get_node("Battle")
	battle.set_physics_process(false)
	battle._unhandled_key_input(enter)
	_check(not battle.is_mega_evolving(), "Enter only transforms the player's ordinary Greninja.")


func _check_golden_shuriken(game: Node) -> void:
	game.player_id = 65802
	game.opponent_id = 258
	game._show_battle()
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	var camera := root.get_camera_3d()
	var overview := camera.transform
	var player = battle.player
	var enemy = battle.enemy
	player.position = Vector2(530, 620)
	enemy.position = Vector2(1300, 460)
	for use in range(5):
		player.cooldowns[2] = 0
		player.recovery_left = 0
		player.stamina = player.max_stamina
		battle.advance(Vector2.ZERO, false, [2])
		for tick in range(player.windup_left):
			battle.advance(Vector2.ZERO, false, [])
		var upcoming: Dictionary = player.moves[2]
		_check(upcoming.get("gold_shuriken", false) == (use == 4),
			"The fifth released volley upgrades slot three for the next cast.")
		_check(battle.projectiles.size() == 3 and battle.projectiles[0].move.power == 20,
			"The fifth cast still releases the original three shuriken.")
		battle.projectiles.clear()
	if not player.moves[2].get("gold_shuriken", false):
		return
	player.cooldowns[2] = 0
	player.recovery_left = 0
	var hp: int = enemy.hp
	var origin: Vector2 = player.position
	battle.advance(Vector2.RIGHT, false, [2])
	var poses := {int(player.frame.region.position.x / 128.0): true}
	for tick in range(20):
		battle.advance(Vector2.RIGHT, false, [])
		poses[int(player.frame.region.position.x / 128.0)] = true
	var camera_front := Vector2(camera.basis.z.x, camera.basis.z.z).normalized()
	var toward: Vector2 = player.position.direction_to(enemy.position)
	_check(player.position == origin and player.frame.atlas != player.walk and player.frame.atlas != player.idle
		and camera_front.dot(toward) > 0.99 and battle.projectiles.is_empty(),
		"Gold charge holds its ground and shows a dedicated frontal pose under the close-up camera.")
	for tick in range(player.windup_left):
		battle.advance(Vector2.ZERO, false, [])
		poses[int(player.frame.region.position.x / 128.0)] = true
	_check(battle.projectiles.size() == 1 and battle.projectiles[0].move.power == 180
		and int(player.frame.region.position.x / 128.0) == 5,
		"The projectile leaves the caster on the sixth pose, at the wrist snap.")
	for tick in range(65):
		battle.advance(Vector2.ZERO, false, [])
		if player.gold_release_clock > 0:
			poses[int(player.frame.region.position.x / 128.0)] = true
		if enemy.hp < hp:
			break
	_check(enemy.hp < hp and battle.bursts.any(func(burst: Dictionary) -> bool: return burst.kind == "gold_water_columns")
		and camera.transform.is_equal_approx(overview),
		"Gold hits once, triggers the surrounding water burst and restores the original camera.")
	_check(poses.keys() == [0, 1, 2, 3, 4, 5, 6, 7],
		"The frontal charge, throw and recovery step through all eight poses in order.")

	game.player_id = 658
	game.player_ability_id = 210
	game._show_battle()
	battle = game.get_node("Battle")
	battle.set_physics_process(false)
	battle.finish_entrance()
	player = battle.player
	battle.advance(Vector2.ZERO, false, [2])
	battle._cancel(player)
	_check(player.shuriken_uses == 0, "Cancelling a Water Shuriken windup does not add a use.")
	for use in range(5):
		player.cooldowns[2] = 0
		player.recovery_left = 0
		player.stamina = player.max_stamina
		battle.advance(Vector2.ZERO, false, [2])
		for tick in range(player.windup_left):
			battle.advance(Vector2.ZERO, false, [])
		battle.projectiles.clear()
	_check(player.shuriken_uses == 5 and not player.moves[2].get("gold_shuriken", false),
		"Ordinary Greninja can build up five uses without receiving the exclusive move.")
	player.recovery_left = 0
	battle._begin_mega_evolution()
	_continue_bond_cinematic(battle)
	for tick in range(BondCinematic.WaterColumn.DURATION + BondCinematic.RETURN_FRAMES):
		battle.advance(Vector2.ZERO, false, [])
	_check(player.shuriken_uses == 5 and player.moves[2].get("gold_shuriken", false),
		"The five recorded uses unlock the move when Greninja changes form.")
	game._show_battle()
	battle = game.get_node("Battle")
	battle.set_physics_process(false)
	_check(battle.player.shuriken_uses == 0 and not battle.player.moves[2].get("gold_shuriken", false),
		"A fresh battle clears the previous upgrade and use counter.")


func _check_ash_greninja(game: Node) -> void:
	var ash := Roster.get_species(65802)
	_check(not ash.is_empty(), "Ash-Greninja has an independent roster key.")
	if ash.is_empty():
		return
	_check(ash.id == 658 and ash.form == 2 and ash.base_exp == 288
		and ash.growth_group == "medium_slow" and ash.ability == "牵绊变身"
		and ash.types == ["water", "dark"] and not ash.can_fly,
		"Ash-Greninja uses the Sun/Moon form record.")
	_check(Roster.get_species(658).form == 0
		and Roster.get_species(658).moves[2] == "water_shuriken",
		"The normal form retains its roster slot and Water Shuriken variant.")
	game._show_selection()
	var selection = game.get_node("FighterSelection")
	_check(not selection._order.has(65802) and not selection._order.has(49701), "Internal forms excluded.")
	game.player_id = 65802
	game.opponent_id = 255
	game._show_battle()
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	var player = battle.player
	var enemy = battle.enemy
	_check(player.panel == [855, 375, 340, 393, 356, 300] and player.max_stamina == 238.0
		and is_equal_approx(player.move_speed, 200.216041),
		"Ash-Greninja uses the shared level, movement and stamina formulas.")
	_check(player.frame.atlas.resource_path.get_file() == "0658-ash-idle-8dir.png",
		"Ash-Greninja starts with its own idle texture.")
	_check(is_equal_approx(player.visual.scale.x, 1.512)
		and (player.visual.transform * Vector2(64, 83)).is_zero_approx() and player.scale == Vector2.ONE,
		"Ash-Greninja is enlarged around the existing feet without scaling the fighter node.")
	battle.advance(Vector2.RIGHT, false, [])
	_check(player.frame.atlas.resource_path.get_file() == "0658-ash-walk-8dir.png",
		"Ash-Greninja walks with its own texture.")
	battle.advance(Vector2.ZERO, true, [])
	_check(player.frame.atlas.resource_path.get_file() == "0658-ash-jump-se.png",
		"Ash-Greninja jumps with its own texture.")
	for tick in range(42):
		battle.advance(Vector2.ZERO, false, [])
	player.stamina = 0.0
	battle.advance(Vector2.ZERO, false, [])
	_check(player.break_total == 72 and player.break_left > 0
		and player.frame.atlas.resource_path.get_file() == "0658-ash-guard-break-sw.png",
		"Ash-Greninja uses shared break recovery with its own texture.")
	for tick in range(83):
		battle.advance(Vector2.ZERO, false, [])
	_check(player.frame.atlas == player.idle and player.stamina == player.max_stamina,
		"Ash-Greninja returns to idle after break recovery.")

	for slot in range(4):
		var dash: bool = player.move_at(slot).kind == "dash"
		var atlas_name := "0658-ash-attack-poses.png" if dash else "0658-ash-casting-poses.png"
		for direction: Array in [[Vector2.DOWN, 0, false], [Vector2.LEFT, 1, false],
				[Vector2.UP, 2, false], [Vector2.RIGHT, 1, true],
				[Vector2(-1, 1), 0, false], [Vector2(1, -1), 2, false]]:
			player.action_slot = slot
			player.action_started = 100
			player.windup_left = 8
			player.facing = direction[0]
			player.refresh_pose(104)
			var attack_region: Rect2 = player.frame.region
			var row: int = direction[1] if dash else int(direction[1] == 2)
			_check(player.frame.atlas.resource_path.get_file() == atlas_name
				and attack_region == Rect2(0, row * 128, 128, 128)
				and player.visual.flip_h == direction[2] and is_equal_approx(player.visual.scale.x, 1.512),
				"Ash-Greninja chooses a directional attack pose at its normal scale.")
			player.released_slot = slot
			player.action_slot = -1
			for remaining in [9, 1]:
				player.attack_flash = remaining
				player.refresh_pose(117 - remaining, false, Vector2.ZERO if dash else direction[0])
				_check(player.frame.atlas.resource_path.get_file() == atlas_name
					and player.frame.region == attack_region and player.visual.flip_h == direction[2],
					"Ash-Greninja holds one directional pose through release.")
	player.attack_flash = 0
	player.windup_left = 0

	var move: Dictionary = player.moves[2]
	_check(move.power == 20 and move.cooldown_power == 60 and move.kind == "projectile",
		"Ash-Greninja's Water Shuriken uses the transformed power and straight flight.")
	player.position = Vector2(250, 250)
	enemy.position = Vector2(460, 250)
	battle.advance(Vector2.ZERO, false, [2])
	for tick in range(7):
		battle.advance(Vector2.ZERO, false, [])
	_check(battle.projectiles.size() == 3 and player.cooldowns[2] == 280,
		"Ash-Greninja launches three Water Shuriken under a single cooldown.")
	_check(battle.projectiles.all(func(shuriken: Dictionary) -> bool: return shuriken.speed == 1500.0),
		"Each Ash-Greninja shuriken uses the improved flight speed.")
	var hit := {"source": player, "target": enemy, "move": move, "segments": 3}
	var hp_before: int = enemy.hp
	battle._apply_hit(hit, false, player.panel[0])
	var damage: int = hp_before - enemy.hp
	enemy.hp = hp_before
	battle._apply_hit(hit, false, 1)
	_check(damage == 28 and hp_before - enemy.hp == damage,
		"Water Shuriken uses the transformed special panel and has no low-HP Torrent boost.")

	game.player_id = 658
	game.opponent_id = 65802
	game._show_battle()
	battle = game.get_node("Battle")
	_check(battle.player.species.form == 0 and battle.enemy.species.form == 2,
		"Both Greninja forms can appear in the same match.")


func _check_greninja(game: Node) -> void:
	var species := Roster.get_species(658)
	_check(not species.is_empty(), "Greninja is in the playable roster.")
	if species.is_empty():
		return
	_check(species.types == ["water", "dark"] and species.base_exp == 265
		and species.growth_group == "medium_slow" and not species.can_fly,
		"The normal Scarlet/Violet form uses its dual types, 265 EXP yield and ground movement.")
	_check(Roster.experience_at(51) - Roster.experience_at(50) == 7766,
		"The medium-slow curve requires 7,766 EXP from level 50 to 51.")
	var selection = game.get_node("FighterSelection")
	selection.select_fighter(657)
	var key := InputEventKey.new()
	key.keycode = KEY_RIGHT
	key.pressed = true
	selection._input(key)
	var portrait := selection._portraits.get(658) as Texture2D
	_check(selection.selected_id == 658 and portrait != null,
		"The Greninja slot is reachable by keyboard and has visible portrait art.")
	selection._submit()
	game.current_view.find_child("FooterAction", true, false).pressed.emit()
	_check(game.get_node("Battle").player.species.id == 658,
		"Submitting the Greninja card starts a match with Greninja.")
	game.opponent_id = 255
	game._show_battle()
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	battle.finish_entrance()
	var player = battle.player
	var enemy = battle.enemy
	_check(player.panel == [855, 260, 340, 278, 356, 280] and player.hp == 855
		and player.max_stamina == 238.0 and absf(player.move_speed - 196.114589) < 0.001,
		"Greninja derives its level 100 panel, stamina and movement from the common rules.")
	battle.advance(Vector2.RIGHT, false, [])
	_check(player.frame.atlas == player.walk and player.frame.region.position.y == 768,
		"Greninja's east-facing movement reads the revised eight-way atlas.")
	var sprite_size: Vector2 = player.visual.scale * ArenaLayout.GROUND_PROJECTION
	_check(sprite_size.is_equal_approx(Vector2(1.89, 1.89)) and player.scale == Vector2.ONE
		and (player.visual.transform * Vector2(64, 83)).is_zero_approx(),
		"Greninja's larger artwork scales around the feet without scaling the fighter node.")
	var walk_pixel_scale: float = player.visual.scale.y
	battle.advance(Vector2.ZERO, true, [])
	for tick in range(20):
		battle.advance(Vector2.ZERO, false, [])
	_check(player.frame.atlas == player.jump and player.height > 0.0,
		"Greninja uses its jump atlas at the shared airborne height.")
	_check(_visible_pose_height(player) > 0.0
		and is_equal_approx(player.visual.scale.y, 0.80 * walk_pixel_scale),
		"Greninja displays a community jump frame at the configured scale.")
	var sprite: Sprite3D = battle.world_view.sprite_for(player)
	var foot := root.get_camera_3d().unproject_position(sprite.position)
	var raised: Vector2 = battle.world_view.screen_point(player.position, player.height)
	_check(foot.distance_to(raised) < 0.6 and raised.y < battle.world_view.screen_point(player.position).y,
		"Greninja's jump adds true height and preserves the projected foot anchor.")
	for tick in range(25):
		battle.advance(Vector2.ZERO, false, [])
	_check(player.frame.atlas.resource_path.get_file() == "0658-idle-8dir.png"
		and (player.visual.transform * Vector2(64, 83)).is_zero_approx(),
		"Greninja returns to its resting stance at the grounded foot anchor.")

	player.position = Vector2(350, 250)
	enemy.position = Vector2(393, 250)
	battle.advance(Vector2.ZERO, false, [0])
	for tick in range(24):
		if player.action_slot < 0:
			break
		battle.advance(Vector2.ZERO, false, [])
	_check(enemy.panel[0] - enemy.hp == 39 and player.cooldowns[0] == 322,
		"Night Slash uses physical Attack, Dark STAB and the 70-power cooldown.")
	for tick in range(player.recovery_left):
		battle.advance(Vector2.ZERO, false, [])
	var start: Vector2 = player.position
	player.facing = Vector2.LEFT
	battle.advance(Vector2.ZERO, false, [1])
	for tick in range(18):
		if player.action_slot < 0:
			break
		battle.advance(Vector2.ZERO, false, [])
	_check(player.position.is_equal_approx(Vector2(ArenaLayout.FLOOR.position.x, start.y))
		and enemy.panel[0] - enemy.hp == 39 and player.cooldowns[1] == 206,
		"Quick Attack can disengage to the court edge along its facing.")

	enemy.hp = enemy.panel[0]
	enemy.stamina = enemy.max_stamina
	enemy.position = player.position + Vector2(100, 0)
	var stamina_before: float = player.stamina
	battle.advance(Vector2.ZERO, false, [2])
	_check(player.windup_left == 7 and is_equal_approx(stamina_before - player.stamina, 12.0),
		"Water Shuriken uses a short windup and spends stamina once per cast.")
	_check(player.frame.atlas == player.walk, "Greninja holds the cast pose through windup.")
	for tick in range(7):
		battle.advance(Vector2.ZERO, false, [])
	_check(player.cooldowns[2] == 225 and player.recovery_left == 10,
		"The Water Shuriken volley starts one shared cooldown and recovery.")
	_check(player.frame.atlas == player.walk, "Greninja holds the cast pose through recovery.")
	var thrown: int = battle.projectiles.size()
	_check(thrown >= 2 and thrown <= 5, "Water Shuriken schedules two to five separate projectiles.")
	for shot in range(1, thrown):
		_check(battle.projectiles[shot].release_frame - battle.projectiles[shot - 1].release_frame == 5,
			"Water Shuriken schedules its projectiles five frames apart.")
	var launch: Vector2 = battle.projectiles[0].position
	var travel_budget := ceili(ArenaLayout.FLOOR.size.length() / float(player.moves[2].speed) * 60.0)
	var hit_ticks: Array[int] = []
	for tick in range(travel_budget + (thrown - 1) * 5 + 3):
		var hp_before: int = enemy.hp
		battle.advance(Vector2.ZERO, false, [])
		if tick == 0:
			_check(is_equal_approx(launch.distance_to(battle.projectiles[0].position), 25.0),
				"Greninja's shuriken travels 25 px per frame after release.")
		if enemy.hp < hp_before:
			hit_ticks.append(tick)
			_check(battle.bursts.any(func(burst: Dictionary) -> bool:
				return burst.kind == "water_splash" and burst.left == burst.max),
				"Each successful shuriken hit starts a fresh splash on its hit frame.")
	_check(hit_ticks.size() == thrown and battle.projectiles.is_empty(),
		"Each shuriken hits once while tracking a target pushed by the previous strikes.")
	_check(hit_ticks.size() >= 2 and hit_ticks.size() <= 5,
		"An uncontrolled target can take two to five individual Water Shuriken hits.")
	if hit_ticks.size() >= 2 and hit_ticks.size() <= 5:
		var expected_damage: int = [30, 45, 60, 75][hit_ticks.size() - 2]
		_check(enemy.panel[0] - enemy.hp == expected_damage,
			"Water Shuriken splits the special damage budget across the hits.")

	enemy.hp = enemy.panel[0]
	enemy.stamina = enemy.max_stamina
	battle.advance(Vector2.ZERO, false, [3])
	for tick in range(65):
		battle.advance(Vector2.ZERO, false, [])
	_check(enemy.panel[0] - enemy.hp == 112 and player.cooldown_totals[3] == 476,
		"Hydro Pump uses Special Attack, Water STAB and the 110-power cooldown.")

	enemy.hp = enemy.panel[0]
	enemy.position = player.position + Vector2(180, 0)
	player.cooldowns[2] = 0
	battle.advance(Vector2.ZERO, false, [2])
	for tick in range(7):
		battle.advance(Vector2.ZERO, false, [])
	enemy.position += Vector2(0, 90)
	for tick in range(5):
		battle.advance(Vector2.DOWN, false, [])
	_check(battle.projectiles.size() >= 2, "The volley keeps the next shuriken scheduled.")
	if battle.projectiles.size() >= 2:
		var second: Dictionary = battle.projectiles[1]
		_check(second.frame == battle.frame_number and second.direction == Vector2.RIGHT
			and second.position.is_equal_approx(player.position + Vector2(14, 0)),
			"Later shuriken follow the moving launch point before homing in flight.")
	var saw_splash := false
	for tick in range(55):
		battle.advance(Vector2.ZERO, false, [])
		saw_splash = saw_splash or battle.bursts.any(func(burst: Dictionary) -> bool: return burst.kind == "water_splash")
	_check(enemy.hp < enemy.panel[0] and saw_splash, "Shuriken track a sidestep and splash at actual contact.")
	game._show_battle()
	battle = game.get_node("Battle")
	battle.set_physics_process(false)
	_check_greninja_hit_size(battle, walk_pixel_scale)


func _check_greninja_hit_size(battle: Node, walk_pixel_scale: float) -> void:
	var player = battle.player
	var enemy = battle.enemy
	player.position = Vector2(350, 250)
	enemy.position = Vector2(389, 250)
	player.facing = Vector2.RIGHT
	player.refresh_pose()
	var normal_height := _visible_pose_height(player)
	battle.enemy.moves[0] = Roster.get_move("pound")
	battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [0])
	_check(player.frame.atlas == player.hit_break_atlas and player.frame.region.position == Vector2.ZERO,
		"Greninja starts at the first cell of its hit atlas.")
	for index in range(6):
		battle.advance(Vector2.ZERO, false, [])
	_check(player.frame.atlas == player.hit_break_atlas and player.frame.region.position == Vector2.ZERO,
		"Greninja holds the first hit cell through the contact emphasis.")
	battle.advance(Vector2.ZERO, false, [])
	_check(player.frame.atlas == player.hit_break_atlas and player.frame.region.position == Vector2(128, 0)
		and is_equal_approx(player.visual.scale.y, 0.75 * walk_pixel_scale),
		"Greninja advances to the brace cell at the configured hit scale.")
	for index in range(8):
		battle.advance(Vector2.ZERO, false, [])
	_check(player.frame.atlas == player.hit_break_atlas and player.frame.region.position == Vector2(256, 0)
		and _visible_pose_height(player) > 0.0,
		"Greninja displays the final hit cell before returning to idle.")
	for index in range(9):
		battle.advance(Vector2.ZERO, false, [])
	_check(player.frame.atlas.resource_path.get_file() == "0658-idle-8dir.png"
		and absf(_visible_pose_height(player) / normal_height - 1.0) < 0.05
		and (player.visual.transform * Vector2(64, 83)).is_zero_approx(),
		"Greninja resumes its idle cycle at the same foot anchor after being hit.")


func _check_greninja_idle(game: Node) -> void:
	game.player_id = 658
	game.opponent_id = 4
	game._show_battle()
	var battle = game.get_node("Battle")
	battle.set_physics_process(false)
	var player = battle.player
	var frame_ticks := [9, 9, 9, 11, 9, 9, 11, 11]
	var grounded_frames := true
	for row in range(8):
		var direction := Vector2.from_angle(PI / 2.0 + row * PI / 4.0)
		battle.advance(direction, false, [])
		var first_walk_column: float = player.frame.region.position.x
		for tick in range(8):
			battle.advance(direction, false, [])
		_check(player.frame.atlas == player.walk and player.frame.region.position.y == row * 128
			and player.frame.region.position.x != first_walk_column,
			"Greninja advances its stride before stopping in direction %d." % row)
		var position_before: Vector2 = player.position
		var ground_line := 0
		var sequence_matches := true
		for column in range(frame_ticks.size()):
			for tick in range(frame_ticks[column]):
				battle.advance(Vector2.ZERO, false, [])
				if tick == 0:
					var atlas_image: Image = player.frame.atlas.get_image()
					var bounds := atlas_image.get_region(Rect2i(player.frame.region)).get_used_rect()
					if column == 0:
						ground_line = bounds.end.y
					grounded_frames = grounded_frames and bounds.has_area() and bounds.end.y == ground_line
				sequence_matches = sequence_matches and (
					player.frame.atlas.resource_path.get_file() == "0658-idle-8dir.png"
					and player.frame.region.position == Vector2(column, row) * 128
					and player.position == position_before
					and (player.visual.transform * Vector2(64, 83)).is_zero_approx()
				)
		battle.advance(Vector2.ZERO, false, [])
		_check(sequence_matches and player.frame.region.position == Vector2(0, row * 128),
			"Greninja plays all eight idle frames, loops and stays anchored in direction %d." % row)
	_check(grounded_frames, "Every Greninja idle frame keeps the same ground line for its direction.")
	battle.enemy.idle = null
	battle.enemy.refresh_pose()
	_check(battle.enemy.frame.atlas == battle.enemy.walk,
		"A species without an idle atlas keeps its existing standing pose.")


func _visible_pose_height(fighter: Node2D) -> float:
	var art: Texture2D = fighter.frame.atlas
	var screen_sprite: Transform2D = fighter.visual.get_global_transform_with_canvas()
	return art.get_image().get_region(Rect2i(fighter.frame.region)).get_used_rect().size.y * screen_sprite.y.length()


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors += 1
		printerr("FAIL: ", message)
	elif message == "All playtest checks passed.":
		print(message)

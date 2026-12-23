extends SceneTree

const Game = preload("res://scenes/playtest/main.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func knockout(b, f) -> void:
	b.enemy.hp = 0
	b._queue_condition_hit(f, b.enemy, Roster.get_move("water_shuriken"))
	b._apply_frame_effects()
	b.enemy.hp = b.enemy.panel[0]
	check(f.stages.attack == 1 and f.stages.special_attack == 1 and f.stages.speed == 1, "Shared KO boost")

func run() -> void:
	var game = Game.instantiate()
	game.allow_launcher_return = true
	var team: Array[int] = [658,497,252,255,258,1]
	game.player_team_ids = team
	root.add_child(game)
	var page = game.current_view
	var mouse := InputEventMouseButton.new()
	mouse.pressed = true
	mouse.button_index = MOUSE_BUTTON_RIGHT
	page._open_rock_menu(mouse, 0)
	check(page._rock_menu.get_item_id(4) == page.ABILITY_OFFSET + 210, "Third ability")
	page._rock_menu.hide()
	page._equip_rock(page.ABILITY_OFFSET + 210)
	check(page.team_abilities.get(658) == 210, "Menu selection")
	for scenario in [[67,false], [168,false], [210,true], [210,false]]:
		var id: int = scenario[0]
		game.team_abilities[658] = id
		game._show_battle()
		var b = game.current_view
		b.set_physics_process(false)
		b.finish_entrance()
		var f = b.player
		check(f.ability_id == id and b.has_mega_evolution() == (id == 210), "Ability gate")
		check(not f.bond_triggered, "New battle resets boost")
		if scenario[1]:
			knockout(b,f)
		var key := InputEventKey.new()
		key.pressed = true
		key.physical_keycode = KEY_ENTER
		b._unhandled_key_input(key)
		if id != 210:
			b._begin_mega_evolution()
			check(not b.is_mega_evolving(), "Forbidden activation")
			continue
		check(b.is_mega_evolving(), "Activation")
		for i in 500:
			if not b.is_mega_evolving():
				break
			key.physical_keycode = KEY_E
			b._unhandled_key_input(key)
			b._step_mega_evolution()
		check(Roster.playtest_id(f.species) == 65802 and f.ability_id == 210 and not b.has_mega_evolution(), "Battle form")
		check(f.bond_triggered == scenario[1], "Transformation preserves KO status")
		knockout(b,f)
		knockout(b,f)
	game.queue_free()
	await process_frame
	print("Bond failures ", failures)
	quit(int(failures > 0))

extends SceneTree
## 六种换人限制 / 入场侦察特性的实机画面采集。
## 运行：godot --path . --script res://scripts/tools/switch_scout_screenshots.gd -- <输出目录>

const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
const Abilities = preload("res://scripts/playtest/ability_registry.gd")
const FirstEncounter = preload("res://scripts/first_encounter.gd")

var _out := "user://switch-scout-shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _ints(values: Array) -> Array[int]:
	var out: Array[int] = []
	for value in values:
		out.append(int(value))
	return out


func _battle(ours: Array, foes: Array, own_abilities: Array = [], foe_abilities: Array = [],
		own_items: Dictionary = {}, foe_items: Dictionary = {}) -> Node:
	var b = Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	b.setup_teams(_ints(ours), _ints(foes), Roster.DEFAULT_NATURE,
		_ints(own_abilities), _ints(foe_abilities), own_items, foe_items)
	await process_frame
	b.finish_entrance()
	b.hud.refresh()
	await _settle()
	return b


func _close(b: Node) -> void:
	b.queue_free()
	await process_frame


func _run() -> void:
	root.size = Vector2i(896, 640)
	await process_frame
	await _shot_details_shadow_tag()
	await _shot_trap("01_shadow_tag_blocked.png", [252, 255, 258, 133, 354, 96],
		[202, 81, 50, 295, 40, 96], [], [], {}, {}, 1)
	await _shot_trap("02_magnet_pull_blocked.png", [227, 255, 258, 133, 354, 96],
		[81, 202, 50, 295, 40, 96], [], [], {}, {}, 1)
	await _shot_arena_trap()
	await _shot_scout("04_scout_anticipation_player.png", [133, 255, 258, 252, 354, 96],
		[202, 81, 50, 295, 40, 96], [107, 0, 0, 0, 0, 0], [], {}, {})
	await _shot_scout("05_scout_forewarn_player.png", [96, 255, 258, 252, 354, 133],
		[295, 81, 50, 202, 40, 96], [108, 0, 0, 0, 0, 0], [], {}, {})
	await _shot_scout("06_scout_frisk_player.png", [354, 255, 258, 252, 133, 96],
		[252, 81, 50, 295, 40, 202], [119, 0, 0, 0, 0, 0], [], {}, {252: "lifeorb"})
	await _shot_scout("07_scout_frisk_enemy_public.png", [252, 255, 258, 133, 354, 96],
		[354, 81, 50, 295, 40, 202], [], [119, 0, 0, 0, 0, 0], {252: "leftovers"}, {})
	print("Switch/scout screenshots written to ", ProjectSettings.globalize_path(_out))
	quit(0)


func _shot_trap(file_name: String, ours: Array, foes: Array, own_abilities: Array,
		foe_abilities: Array, own_items: Dictionary, foe_items: Dictionary,
		blocked_slot: int) -> void:
	var b = await _battle(ours, foes, own_abilities, foe_abilities, own_items, foe_items)
	b.switch_player_to_slot(blocked_slot)
	b.hud.refresh()
	await _settle()
	await _save(file_name)
	await _close(b)


func _shot_arena_trap() -> void:
	var b = await _battle([252, 255, 258, 133, 354, 96],
		[50, 81, 202, 295, 40, 96], [65, 0, 0, 0, 0, 0], [71, 0, 0, 0, 0, 0])
	b.switch_player_to_slot(1)
	b.hud.refresh()
	await _settle()
	await _save("03a_arena_trap_blocked.png")
	await _close(b)
	# Jump out on a fresh board so only the airborne state and cleared label show.
	b = await _battle([252, 255, 258, 133, 354, 96],
		[50, 81, 202, 295, 40, 96], [65, 0, 0, 0, 0, 0], [71, 0, 0, 0, 0, 0])
	b.advance(Vector2.ZERO, true, [])
	for i in 9:
		b.advance(Vector2.ZERO, false, [])
	b.hud.refresh()
	await _settle()
	await _save("03b_arena_trap_jump_escape.png")
	var switched: bool = b.switch_player_to_slot(1)
	print("arena trap jump switch accepted=", switched, " reason=", b.switch_trap_reason(0))
	await _close(b)


func _shot_scout(file_name: String, ours: Array, foes: Array, own_abilities: Array,
		foe_abilities: Array, own_items: Dictionary, foe_items: Dictionary) -> void:
	var b = await _battle(ours, foes, own_abilities, foe_abilities, own_items, foe_items)
	b.hud.refresh()
	await _settle()
	print(file_name, " notice=", b.current_scout_notice_text(), " events=", b.scout_events.size())
	await _save(file_name)
	await _close(b)


func _shot_details_shadow_tag() -> void:
	var Details = load("res://scenes/ui/creature_details.tscn")
	var details: Control = Details.instantiate()
	details.name = "CreatureDetails"
	root.add_child(details)
	await process_frame
	var species := Roster.get_species(202)
	var moves := Roster.loadout(species)
	for index in moves.size():
		var move := moves[index].duplicate()
		move["learn"] = species.learn[index]
		moves[index] = move
	var slots := Abilities.slots_for(species)
	var choices: Array[Dictionary] = []
	for slot: String in ["default", "secondary", "hidden"]:
		var ability_id: int = slots[slot]
		if ability_id == 0:
			continue
		choices.append({"id": ability_id, "name": Abilities.label_for(ability_id),
			"detail": Abilities.detail_for(ability_id), "hidden": slot == "hidden"})
	details.present({
		"species": species,
		"portrait": Roster.portrait(species),
		"level": Roster.PLAYTEST_LEVEL,
		"stats": Roster.stats(species),
		"ability": Abilities.label_for(slots.default),
		"ability_detail": Abilities.detail_for(slots.default),
		"ability_id": slots.default,
		"ability_choices": choices,
		"select_ability": func(_id: int): pass,
		"nature_id": Roster.DEFAULT_NATURE,
		"first_encounter": FirstEncounter.get_record({}),
		"experience": {"total": Roster.experience_at(Roster.PLAYTEST_LEVEL, species.growth_group),
			"remaining": 0, "fraction": 1.0},
		"moves": moves,
		"slot_keys": ["U", "I", "O", "P"],
	}, "进入试玩对战", func(): pass)
	await _settle()
	await _save("00_details_shadow_tag.png")
	root.remove_child(details)
	details.queue_free()
	await process_frame


func _settle() -> void:
	for step in 4:
		await process_frame
	await RenderingServer.frame_post_draw


func _save(file_name: String) -> void:
	root.get_texture().get_image().save_png(_out.path_join(file_name))

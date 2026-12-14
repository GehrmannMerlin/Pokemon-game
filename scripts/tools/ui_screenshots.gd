extends SceneTree
## 逐个界面截图，用于人工核对 UI 视觉。运行：
## godot --path . --script scripts/tools/ui_screenshots.gd -- <输出目录>
## 不带参数时输出到 user://ui-shots。

const Opening = preload("res://scenes/story/opening.gd")
const Selection = preload("res://scenes/playtest/selection.gd")
const Details = preload("res://scenes/ui/creature_details.gd")
const TownHud = preload("res://scenes/story/town_hud.gd")
const Roster = preload("res://scripts/playtest/roster.gd")
const Abilities = preload("res://scripts/playtest/ability_registry.gd")
const FirstEncounter = preload("res://scripts/first_encounter.gd")

var _out := "user://ui-shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(896, 640)
	await process_frame
	await process_frame
	await _shot_title()
	await _shot_opening()
	await _shot_selection()
	await _shot_details()
	await _shot_town_hud()
	print("Screenshots written to ", ProjectSettings.globalize_path(_out))
	quit(0)


func _shot_title() -> void:
	var title: Control = load("res://scenes/story/title_screen.gd").new()
	title.name = "TitleScreen"
	root.add_child(title)
	await _settle()
	await _save("00-title.png")
	root.remove_child(title)
	title.queue_free()
	await process_frame


func _shot_opening() -> void:
	var opening := Opening.new()
	opening.name = "Opening"
	root.add_child(opening)
	await _settle()
	await _save("01-opening-home.png")
	opening._begin_intro()
	await _settle()
	await _save("02-opening-intro.png")
	opening._page = 2
	opening._show(opening.Stage.INTRO)
	await _settle()
	await _save("03-opening-intro-last.png")
	opening._show(opening.Stage.HERO)
	await _settle()
	await _save("04-opening-hero.png")
	opening._show(opening.Stage.NAME)
	await _settle()
	await _save("05-opening-name.png")
	opening._name_field.text = "小森"
	opening._review_name()
	await _settle()
	await _save("06-opening-name-confirmed.png")
	root.remove_child(opening)
	opening.queue_free()
	await process_frame


func _shot_selection() -> void:
	var selection: Control = load("res://scenes/playtest/selection.tscn").instantiate()
	selection.name = "FighterSelection"
	selection.show_launcher_return = true
	root.add_child(selection)
	await _settle()
	await _save("07-selection.png")
	selection.select_fighter(658, 1)
	await _settle()
	await _save("08-selection-greninja.png")
	root.remove_child(selection)
	selection.queue_free()
	await process_frame


func _shot_details() -> void:
	var details: Control = load("res://scenes/ui/creature_details.tscn").instantiate()
	details.name = "CreatureDetails"
	root.add_child(details)
	await process_frame
	var species := Roster.get_species(252)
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
	await _save("09-details-profile.png")
	details._show_page(1)
	await _settle()
	await _save("10-details-stats.png")
	details._show_page(2)
	await _settle()
	await _save("11-details-moves.png")
	root.remove_child(details)
	details.queue_free()
	await process_frame


func _shot_town_hud() -> void:
	var hud := TownHud.new()
	hud.name = "TownHud"
	hud.title = "未白镇"
	hud.trainer_name = "小森"
	root.add_child(hud)
	await _settle()
	await _save("12-town-hud.png")
	root.remove_child(hud)
	hud.queue_free()
	await process_frame


func _settle() -> void:
	for step in 4:
		await process_frame
	await RenderingServer.frame_post_draw


func _save(file_name: String) -> void:
	var image := root.get_texture().get_image()
	image.save_png(_out.path_join(file_name))

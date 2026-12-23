extends RefCounted
## 地图回归测试共用：在隔离目录预建正式档，再走真实封面、大厅、剧情选槽与身份向导进入地图。

const Service = preload("res://scripts/save/player_save_service.gd")
const InitialCatalog = preload("res://scripts/save/initial_catalog.gd")


static func prepare(game: Node, trainer_name: String = "测试训练员") -> void:
	var root := "user://test_runs/story_map_%d/" % Time.get_ticks_usec()
	game.set_save_root(root)
	var service := Service.new(root)
	var request := {"character_id": "brendan", "outfit_id": "emerald", "nickname": trainer_name, "members": []}
	for runtime in [257, 254, 282, 376, 724, 6]:
		var options := InitialCatalog.ability_options(InitialCatalog.species_for(runtime))
		request.members.append({"species_id": runtime, "form_key": "0", "ability_id": int(options[0].id),
			"ability_slot": String(options[0].slot)})
	service.confirm_claim(request, [0])


static func launch_to_story(game: Node, trainer_name: String = "测试训练员", character_id: String = "brendan") -> void:
	if game.has_node("EmeraldIntro"):
		game.get_node("EmeraldIntro").finished.emit()
	game.get_node("TitleScreen").continue_requested.emit()
	var lobby := game.get_node_or_null("PlayerLobby")
	if lobby == null:
		push_error("Story test launcher expected a seeded formal save to open the lobby.")
		return
	lobby.story_requested.emit()
	game._on_story_new_requested("slot_01")
	var wizard: Node = game.get("_view")
	if wizard == null or wizard.name != "CreationWizard":
		push_error("Story test launcher could not open the story identity wizard.")
		return
	if wizard.has_method("_preview_character"):
		wizard._preview_character(character_id)
	wizard._on_next_pressed()
	wizard._on_next_pressed()

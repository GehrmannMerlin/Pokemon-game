extends Node

const TitleScreen = preload("res://scenes/story/title_screen.gd")
const EmeraldIntro = preload("res://scenes/story/emerald_intro.gd")
const MapManager = preload("res://scripts/maps/map_manager.gd")
const BattlePlaytest = preload("res://scenes/playtest/main.tscn")

var _view: Node
var _hero_id: StringName = &"male"
var _trainer_name := ""


func _ready() -> void:
	if not EmeraldIntro.has_video():
		_show_title_screen()
		return
	var intro := EmeraldIntro.new()
	intro.name = "EmeraldIntro"
	intro.finished.connect(_show_title_screen)
	_change_view(intro)


func _show_title_screen() -> void:
	var title := TitleScreen.new()
	title.name = "TitleScreen"
	title.story_requested.connect(func(): _show_town(_hero_id, _trainer_name))
	title.free_battle_requested.connect(_show_battle_playtest)
	_change_view(title)


func _show_town(hero_id: StringName, trainer_name: String) -> void:
	_hero_id = hero_id
	_trainer_name = trainer_name
	_open_world_map(&"starter_town", &"town_arrival")


func _open_world_map(map_id: StringName, spawn_id: StringName) -> void:
	var world := MapManager.new()
	world.name = "EmeraldWorld"
	world.configure_player(_hero_id, _trainer_name)
	world.home_requested.connect(_show_title_screen)
	_change_view(world)
	if not await world.open_map(map_id, spawn_id, Vector2i.DOWN):
		push_error("Could not open authored story map %s" % map_id)
		_show_title_screen()


func _show_battle_playtest() -> void:
	var playtest := BattlePlaytest.instantiate()
	playtest.allow_launcher_return = true
	playtest.launcher_requested.connect(_show_title_screen)
	_change_view(playtest)


func _change_view(view: Node) -> void:
	if is_instance_valid(_view):
		remove_child(_view)
		_view.queue_free()
	_view = view
	add_child(view)

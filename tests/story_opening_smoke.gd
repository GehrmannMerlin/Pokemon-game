extends SceneTree
## Verifies the story menu, both hero sprites, Emerald map entry, and battle return.

const STARTUP_PATH := "res://scenes/story/startup.tscn"
const GridActor := preload("res://scenes/story/grid_actor.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check(ResourceLoader.exists(STARTUP_PATH), "The story launch scene exists.")
	_check(ProjectSettings.get_setting("application/run/main_scene") == STARTUP_PATH,
		"The normal launch uses the story entry.")
	var launch := load(STARTUP_PATH) as PackedScene
	var game := launch.instantiate()
	root.add_child(game)
	if game.has_node("EmeraldIntro"):
		game.get_node("EmeraldIntro").finished.emit()
	if not _check_title_screen(game):
		game.free()
		quit(1)
		return

	_press(game, "FreeBattleButton")
	var selection := game.get_node_or_null("HoennPlaytest/FighterSelection")
	_check(selection != null, "Free battle opens fighter selection.")
	if selection == null:
		quit(1)
		return
	selection.launcher_requested.emit()
	_check(game.has_node("TitleScreen"), "Battle selection returns to the title.")

	for profile in [[&"male", ""], [&"female", "小遥"]]:
		if profile[0] == &"female":
			game.set("_hero_id", profile[0])
			game.set("_trainer_name", profile[1])
		_press(game, "StoryButton")
		var world := game.get_node_or_null("EmeraldWorld")
		_check(world != null, "Start opens the Emerald map manager.")
		if world == null:
			game.free()
			quit(1)
			return
		await _wait_for_world(world, &"starter_town")
		var player := world.get("player") as GridActor
		_check(player != null and world.get("current_map_id") == &"starter_town",
			"The authored starter town loads after the opening.")
		if player == null:
			game.free()
			quit(1)
			return
		world.set_physics_process(false)
		player.set_process(false)
		_check(StringName(player.get("hero_id")) == profile[0] and String(world.get("trainer_name")) == String(profile[1]),
			"The hero and trainer name reach the map manager.")
		_check(player.cell == Vector2i(10, 16), "The map uses its named player spawn cell.")
		_check(player._idle != null and player._idle.get_width() == 1024 and player._idle.get_height() == 512,
			"The player uses the imported directional Emerald sprite sheet.")
		var sprite := player.get_node("ActorSprite") as Sprite2D
		_check(sprite.offset == Vector2(-64, -83), "The map actor keeps the shared GBA foot anchor.")
		_check(world.call("_direction_from_axes", Vector2(1, -1)).length() == 1.0,
			"Simultaneous axes resolve to a cardinal direction.")
		var before := player.position
		_check(player.try_move(Vector2i.UP), "The map actor starts a legal grid step.")
		player.advance(0.04)
		_check(player.position != before and player.cell == Vector2i(10, 16),
			"Walking interpolates before committing the grid cell.")
		player.advance(0.25)
		_check(player.cell == Vector2i(10, 15), "Walking commits exactly one map cell.")
		_check(player.try_move(Vector2i.DOWN, true), "Running starts a legal grid step.")
		player.advance(0.04)
		_check(player.position.distance_to(player.cell_to_world(Vector2i(10, 15))) > 7.0,
			"Running travels farther than walking during the same interval.")
		player.advance(0.25)
		_check(player.cell == Vector2i(10, 16), "Running stops on an exact map cell.")
		_send_key(KEY_ESCAPE, true, false)
		await process_frame
		_send_key(KEY_ESCAPE, false, false)
		_check(game.has_node("TitleScreen"), "Escape returns to the title.")

	game.free()
	await create_timer(0.5).timeout
	if failures == 0:
		print("Story opening smoke passed for both heroes, the Emerald world, and the battle entry.")
	quit(0 if failures == 0 else 1)


func _check_title_screen(game: Node) -> bool:
	var title := game.get_node_or_null("TitleScreen")
	_check(title != null, "The story launch opens its title screen.")
	if title == null:
		return false
	var music := title.get_node_or_null("TitleMusic") as AudioStreamPlayer
	_check(music != null, "The title owns a background music player.")
	if music == null:
		return false
	var track := music.stream as AudioStreamMP3
	_check(track != null and track.loop and track.get_length() > 0.0 and music.playing,
		"Title music starts and loops.")
	return title.find_child("StoryButton", true, false) != null and title.find_child("FreeBattleButton", true, false) != null


func _wait_for_world(world: Node, map_id: StringName) -> void:
	for _frame in 180:
		if world.get("current_map_id") == map_id and not world.call("is_transitioning"):
			await process_frame
			return
		await process_frame


func _send_key(code: Key, pressed: bool, echo: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	event.echo = echo
	root.push_input(event)


func _press(game: Node, screen_name: String) -> void:
	var button := game.find_child(screen_name, true, false) as Button
	_check(button != null and not button.disabled, "%s can be pressed." % screen_name)
	if button != null and not button.disabled:
		button.pressed.emit()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

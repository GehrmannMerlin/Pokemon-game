extends SceneTree
## Rendered integration test. Run without --headless to check the actual
## composed window, not just the order in which CanvasLayers were attached.
const STARTUP := preload("res://scenes/story/startup.tscn")
var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("Story first frame: requires a display; use story_opening_smoke.gd for logic.")
		quit()
		return
	var game := STARTUP.instantiate()
	root.add_child(game)
	if game.has_node("EmeraldIntro"):
		game.get_node("EmeraldIntro").finished.emit()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var title := root.get_texture().get_image()
	var button := game.find_child("StoryButton", true, false) as Button
	var pos := button.get_global_rect().get_center()
	await process_frame
	var started := Time.get_ticks_msec()
	_click(pos)
	var callback_ms := Time.get_ticks_msec() - started
	var manager := game.get_node_or_null("EmeraldWorld")
	if manager == null:
		push_error("A real mouse press should start Story")
		quit(1)
		return
	_check(manager.player == null, "Click returned before constructing the world")
	var loading_frames := 0
	var resize_pending := OS.get_cmdline_user_args().has("--resize")
	var revealed := 0
	var capture := ""
	for arg in OS.get_cmdline_user_args():
		if not arg.begins_with("--"):
			capture = arg
	for i in 90:
		await RenderingServer.frame_post_draw
		var elapsed := Time.get_ticks_msec() - started
		var frame := root.get_texture().get_image()
		if not capture.is_empty():
			frame.save_png(capture.path_join("entry%02d.png" % i))
		if _same_scene(frame, title):
			_check(revealed == 0, "Title came back after the map was visible")
			loading_frames += 1
			if loading_frames == 1:
				_check(game.has_node("StoryLoading/TitleScreen") and button.disabled and not manager.can_process(),
					"Loading feedback blocks input before preparing the map")
				print("Story button: callback %d ms; first loading frame %d ms" % [callback_ms, elapsed])
				# Loading must not expose an interactive map or a second launcher.
				_click(pos)
				_key(KEY_ESCAPE)
				_key(KEY_F3)
				_key(KEY_UP)
				if OS.get_cmdline_user_args().has("--resize"):
					root.size = Vector2i(1120, 800)
			elif resize_pending and manager._town_scene != null:
				resize_pending = false
				root.size = Vector2i(896, 640)
			continue
		var stage: CanvasLayer = manager._town_scene
		if stage == null or stage.world == null:
			_check(false, "Map exposed before the 3D view was mounted")
			continue
		var scene: Image = stage.world.get_texture().get_image()
		_check(_same_scene(frame, scene), "Presented a non-3D frame after the title: %d" % i)
		if revealed == 0:
			print("First non-title frame: %d ms (%d loading frames)" % [elapsed, loading_frames])
		revealed += 1
		if revealed == 3:
			break
	_check(not resize_pending, "A resize during 3D viewport setup was exercised")
	_check(loading_frames > 0, "Show immediate loading feedback before preparing the map")
	_check(revealed == 3, "Rendered the town and dismissed the title")
	_check(game.get_node_or_null("EmeraldWorld") == manager and not game.has_node("TitleScreen"),
		"Duplicate input did not restart the story or return home")
	if manager._town_scene == null:
		push_error("No 3D scene was ever mounted")
		quit(1)
		return
	_check(not manager.is_debug_enabled() and manager.get_current_cell() == Vector2i(10, 16),
		"No movement or debug toggles leaked across loading")
	_check(not game.has_node("StoryLoading") and not manager.is_transitioning()
		and manager.can_process() and manager._town_scene.visible, "Gameplay resumes after reveal")
	_key(KEY_F3)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	_check(manager.is_debug_enabled() and not manager._town_scene.visible
		and not manager.current_map_view.ground.get_used_cells().is_empty(), "F3 still exposes the 2D inspector")
	_key(KEY_F4)
	_check(manager.debug_layer_view() == "Ground", "F4 filters the visible layers")
	_key(KEY_F3)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	_check(not manager.is_debug_enabled() and manager._town_scene.visible
		and manager.debug_layer_view() == "All" and manager.player.is_visible_in_tree(), "F3 returns to 3D")
	_key(KEY_ESCAPE)
	await process_frame
	_check(game.has_node("TitleScreen") and not game.find_child("StoryButton", true, false).disabled,
		"Escape returns to a usable title after loading")
	game.queue_free()
	await process_frame
	for error in failures:
		push_error(error)
	print("Story first frame: %d failures" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _same_scene(a: Image, b: Image) -> bool:
	# Sample the upper scene away from the title buttons and bottom HUD.
	if a == null or b == null or a.is_empty() or b.is_empty():
		return false
	var matches := 0
	var lit := 0
	for y in range(1, 11):
		for x in range(1, 20):
			var ca := a.get_pixel(a.get_width() * x / 20, a.get_height() * y / 16)
			var cb := b.get_pixel(b.get_width() * x / 20, b.get_height() * y / 16)
			if absf(ca.r-cb.r) + absf(ca.g-cb.g) + absf(ca.b-cb.b) < 0.06:
				matches += 1
			if ca.get_luminance() > 0.06:
				lit += 1
	# A scaled render may choose the adjacent pixel on a sharp edge.
	return matches >= (171 if a.get_size() == b.get_size() else 132) and lit > 60


func _click(pos: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = pos
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)


func _key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		root.push_input(event)


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)

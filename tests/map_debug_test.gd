extends SceneTree
## Verifies the developer map inspector and render-layer controls.

const MapCatalog := preload("res://scripts/maps/map_catalog.gd")
const MapManager := preload("res://scripts/maps/map_manager.gd")
const MapDebugOverlay := preload("res://scenes/story/map_debug_overlay.gd")


func _initialize() -> void:
	var failures: Array[String] = []
	await _check_overlay_inspection(failures)
	await _check_manager_controls(failures)
	if failures.is_empty():
		print("Emerald map debug checks passed (hidden default, metatile inspection, layer cycling, quick map switch).")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)


func _check_overlay_inspection(failures: Array[String]) -> void:
	var map_data := MapCatalog.load_map(&"starter_town")
	var overlay := MapDebugOverlay.new()
	root.add_child(overlay)
	await process_frame
	if overlay.visible:
		failures.append("developer map annotations should be hidden by default")
	overlay.configure(map_data, null)
	var road := overlay.inspect_cell(Vector2i(10, 16))
	if int(road.get("metatile_id", -1)) != 1 or String(road.get("behavior_name", "")) != "MB_NORMAL":
		failures.append("cell inspection should report map tile and terrain behavior data")
	if String(road.get("source_tileset", "")) != "gTileset_General" or road.get("tile_entries", []).size() != 8:
		failures.append("metatile inspection should expose source tileset and its eight 8x8 tile entries across both visual planes")
	if not overlay.inspect_cell(Vector2i(-1, 0)).is_empty():
		failures.append("map inspector should reject out-of-bounds cells")
	overlay.set_debug_visible(true)
	if not overlay.visible or not overlay.get_node("MapDebugStatusLayer").visible:
		failures.append("F3 debug state should expose both map annotations and the inspection panel")
	overlay.queue_free()
	await process_frame


func _check_manager_controls(failures: Array[String]) -> void:
	var manager := MapManager.new()
	root.add_child(manager)
	await process_frame
	if not await manager.open_map(&"starter_town", &"town_arrival"):
		failures.append("map debug integration requires the playable starter town")
		manager.queue_free()
		await process_frame
		return
	if manager.is_debug_enabled():
		failures.append("the manager should keep developer mode off during normal play")
	if not manager.toggle_debug_view() or manager.debug_layer_view() != "All":
		failures.append("F3 should enable the inspector while showing every render layer")
	var expected := ["Ground", "GroundDetail", "Props", "Entities", "Foreground", "Animated", "All"]
	for layer_name: String in expected:
		var selected := manager.cycle_debug_layer()
		if selected != layer_name:
			failures.append("F4 should cycle to %s (got %s)" % [layer_name, selected])
	if manager.toggle_debug_view() or manager.is_debug_enabled():
		failures.append("F3 should hide debug helpers again")
	manager.toggle_debug_view()
	var map_ids := MapCatalog.list_map_ids()
	var current_index := map_ids.find(String(manager.current_map_id))
	var expected_next := StringName(map_ids[(current_index + 1) % map_ids.size()])
	manager.call("_cycle_debug_map")
	for _frame in 180:
		if manager.current_map_id == expected_next and not manager.is_transitioning():
			break
		await process_frame
	if manager.current_map_id != expected_next or manager.debug_layer_view() != "All":
		failures.append("F5 should load the next playable map and reset render-layer visibility")
	if manager._debug_overlay == null or not manager._debug_overlay.visible:
		failures.append("debug mode should persist across a quick map switch")
	manager.queue_free()
	await process_frame

extends SceneTree
## Verifies audit output against a generated Emerald source fixture.

const AUDIT_SCRIPT := "res://scripts/tools/audit_pokeemerald_maps.gd"


func _initialize() -> void:
	var failures: Array[String] = []
	var fixture_root := ProjectSettings.globalize_path("user://map-audit-fixture")
	var source_root := fixture_root.path_join("source")
	var output_root := fixture_root.path_join("output")
	var image_path := source_root.path_join("data/tilesets/primary/general/tiles.png")
	var layouts_path := source_root.path_join("data/layouts/layouts.json")
	var map_groups_path := source_root.path_join("data/maps/map_groups.json")
	var null_connections_path := source_root.path_join("data/maps/NullConnections/map.json")
	var project_root := ProjectSettings.globalize_path("res://")
	var audit_path := ProjectSettings.globalize_path(AUDIT_SCRIPT)

	_remove_tree(fixture_root)
	DirAccess.make_dir_recursive_absolute(image_path.get_base_dir())
	DirAccess.make_dir_recursive_absolute(layouts_path.get_base_dir())
	DirAccess.make_dir_recursive_absolute(null_connections_path.get_base_dir())
	DirAccess.make_dir_recursive_absolute(output_root)
	var fixture_image := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	fixture_image.fill(Color(0.25, 0.5, 0.75, 0.5))
	var image_error := fixture_image.save_png(image_path)
	if image_error != OK:
		failures.append("fixture PNG was not created: %s" % error_string(image_error))
	_write_json(layouts_path, {"layouts": [{
		"id": "LAYOUT_NULL_CONNECTIONS",
		"width": 2,
		"height": 2,
		"primary_tileset": "gTileset_General",
		"secondary_tileset": "gTileset_Test",
	}]})
	_write_json(map_groups_path, {
		"group_order": ["gMapGroup_Test"],
		"gMapGroup_Test": ["MAP_NULL_CONNECTIONS"],
	})
	_write_json(null_connections_path, {
		"id": "MAP_NULL_CONNECTIONS",
		"layout": "LAYOUT_NULL_CONNECTIONS",
		"connections": null,
		"object_events": null,
		"warp_events": null,
		"coord_events": null,
		"bg_events": null,
	})

	var child_output: Array[String] = []
	var arguments := PackedStringArray([
		"--headless", "--path", project_root, "--script", audit_path, "--",
		"--source", source_root, "--output", output_root,
	])
	var child_exit := OS.execute(OS.get_executable_path(), arguments, child_output, true)
	if child_exit != 0:
		failures.append("audit CLI should exit 0 for a valid source fixture; got %d: %s" % [
			child_exit, "\n".join(child_output),
		])

	var manifest_path := output_root.path_join("manifest.json")
	if not FileAccess.file_exists(manifest_path):
		failures.append("audit CLI did not write manifest.json")
	else:
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(manifest_path))
		if not (parsed is Dictionary):
			failures.append("manifest.json is not a JSON object")
		else:
			var maps: Array = parsed.get("maps", [])
			if maps.size() != 1:
				failures.append("manifest should contain the fixture map even when connections is null")
			elif maps[0].get("connections", null) != []:
				failures.append("null source connections should normalize to an empty array")
			var matching: Dictionary = {}
			for file_entry: Variant in parsed.get("files", []):
				if file_entry is Dictionary and file_entry.get("path", "") == "data/tilesets/primary/general/tiles.png":
					matching = file_entry
					break
			if matching.is_empty():
				failures.append("manifest omitted the fixture tiles.png source path")
			else:
				var image_info: Dictionary = matching.get("image", {})
				if image_info.get("width", -1) != 8 or image_info.get("height", -1) != 8:
					failures.append("manifest did not record the fixture's 8x8 image dimensions")
				if image_info.get("has_alpha", false) != true:
					failures.append("manifest did not detect the fixture's transparency")
				if matching.get("sha256", "").is_empty():
					failures.append("manifest did not record a source-file SHA-256")

	_remove_tree(fixture_root)
	if failures.is_empty():
		print("Map resource audit checks passed.")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)


func _remove_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	var directory := DirAccess.open(path)
	if directory == null:
		return
	directory.list_dir_begin()
	var child := directory.get_next()
	while not child.is_empty():
		if child != "." and child != "..":
			var child_path := path.path_join(child)
			if directory.current_is_dir():
				_remove_tree(child_path)
			else:
				DirAccess.remove_absolute(child_path)
		child = directory.get_next()
	directory.list_dir_end()
	DirAccess.remove_absolute(path)


func _write_json(path: String, value: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(value, "\t"))
		file.close()

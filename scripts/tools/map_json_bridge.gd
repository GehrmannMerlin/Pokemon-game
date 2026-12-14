extends SceneTree
## Validates normalized Emerald JSON for external editors and imports/exports map files.

const MapCatalog := preload("res://scripts/maps/map_catalog.gd")
const MAP_ROOT := "res://assets/maps/emerald/maps"

var _mode := ""
var _map_id := ""
var _input_path := ""
var _output_path := ""


func _initialize() -> void:
	if not _parse_arguments(OS.get_cmdline_user_args()):
		push_error("Usage: --export <map-id> --output <json-file> OR --import <json-file> --output <maps-directory>")
		quit(2)
		return
	if _mode == "export":
		_export_map()
	else:
		_import_map()


func _parse_arguments(args: PackedStringArray) -> bool:
	var index := 0
	while index < args.size():
		match args[index]:
			"--export":
				if _mode != "":
					return false
				_mode = "export"
				index += 1
				if index >= args.size():
					return false
				_map_id = args[index]
			"--import":
				if _mode != "":
					return false
				_mode = "import"
				index += 1
				if index >= args.size():
					return false
				_input_path = _absolute_path(args[index])
			"--output":
				index += 1
				if index >= args.size():
					return false
				_output_path = _absolute_path(args[index])
			_:
				return false
		index += 1
	return not _mode.is_empty() and not _output_path.is_empty() and (_map_id.is_empty() if _mode == "import" else not _map_id.is_empty()) and (_input_path.is_empty() if _mode == "export" else not _input_path.is_empty())


func _absolute_path(path: String) -> String:
	if path.begins_with("res://") or path.begins_with("user://"):
		return ProjectSettings.globalize_path(path)
	if path.is_absolute_path():
		return path
	return ProjectSettings.globalize_path("res://" + path)


func _export_map() -> void:
	var source_path := MAP_ROOT.path_join(_map_id + ".json")
	if not FileAccess.file_exists(source_path):
		push_error("Map does not exist: %s" % _map_id)
		quit(1)
		return
	var map_data: Variant = JSON.parse_string(FileAccess.get_file_as_string(source_path))
	if not map_data is Dictionary:
		push_error("Map is not a JSON object: %s" % source_path)
		quit(1)
	var validation_error := MapCatalog.validate_map_data(map_data, _map_id)
	if not validation_error.is_empty():
		push_error("Map validation failed: %s" % validation_error)
		quit(1)
	var error := _write_json(_output_path, map_data)
	if error != OK:
		push_error("Could not export map JSON: %s" % error_string(error))
		quit(1)
		return
	print("Exported validated Emerald map %s to %s" % [_map_id, _output_path])
	quit(0)


func _import_map() -> void:
	if not FileAccess.file_exists(_input_path):
		push_error("Input map JSON does not exist: %s" % _input_path)
		quit(1)
		return
	var map_data: Variant = JSON.parse_string(FileAccess.get_file_as_string(_input_path))
	if not map_data is Dictionary:
		push_error("Input map is not a JSON object: %s" % _input_path)
		quit(1)
	_map_id = String(map_data.get("id", ""))
	var validation_error := MapCatalog.validate_map_data(map_data, _map_id)
	if not validation_error.is_empty():
		push_error("Map validation failed: %s" % validation_error)
		quit(1)
	var destination := _output_path.path_join(_map_id + ".json")
	var error := _write_json(destination, map_data)
	if error != OK:
		push_error("Could not import map JSON: %s" % error_string(error))
		quit(1)
		return
	print("Imported validated Emerald map %s from %s" % [_map_id, _input_path])
	quit(0)


func _write_json(path: String, map_data: Dictionary) -> Error:
	var error := DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if error != OK:
		return error
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(map_data, "\t", false, true) + "\n")
	file.close()
	return OK

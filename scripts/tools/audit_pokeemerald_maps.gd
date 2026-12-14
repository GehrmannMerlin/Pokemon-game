extends SceneTree
## Recursively audits the frozen pokeemerald map/art source without changing it.

const SCAN_ROOTS := [
	"data/tilesets",
	"data/layouts",
	"data/maps",
	"graphics/object_events",
	"graphics/pokemon",
	"src/data/tilesets",
	"src/data/object_events",
	"include",
]
const REQUIRED_FILES := [
	"data/layouts/layouts.json",
	"data/maps/map_groups.json",
	"data/maps/LittlerootTown/map.json",
	"data/maps/Route101/map.json",
	"data/maps/OldaleTown/map.json",
	"data/layouts/LittlerootTown/map.bin",
	"data/layouts/LittlerootTown/border.bin",
	"data/tilesets/primary/general/tiles.png",
	"data/tilesets/primary/general/metatiles.bin",
	"data/tilesets/primary/general/metatile_attributes.bin",
	"data/tilesets/primary/general/palettes/00.pal",
	"data/tilesets/secondary/petalburg/tiles.png",
	"data/tilesets/secondary/petalburg/metatiles.bin",
	"data/tilesets/secondary/petalburg/metatile_attributes.bin",
	"src/data/tilesets/graphics.h",
	"src/data/tilesets/headers.h",
	"src/data/object_events/object_event_graphics_info.h",
	"src/data/object_events/object_event_graphics_info_pointers.h",
	"include/tilesets.h",
	"include/constants/event_objects.h",
	"graphics/object_events/pics/people/brendan/walking.png",
	"graphics/object_events/palettes/brendan.pal",
]

var _source := ""
var _output := ""
var _report_path := ""
var _strict := false
var _issues: Array[String] = []
var _files: Array[Dictionary] = []


func _initialize() -> void:
	if not _parse_arguments(OS.get_cmdline_user_args()):
		push_error("Usage: --source <directory> --output <directory> [--strict] [--report <file>]")
		quit(2)
		return

	for relative_root: String in SCAN_ROOTS:
		var full_root := _source.path_join(relative_root)
		if not DirAccess.dir_exists_absolute(full_root):
			if _strict:
				_issues.append("missing source directory: %s" % relative_root)
			continue
		_scan_directory(full_root)

	if _strict:
		for relative_file: String in REQUIRED_FILES:
			if not FileAccess.file_exists(_source.path_join(relative_file)):
				_issues.append("missing required source file: %s" % relative_file)

	_files.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return String(a["path"]) < String(b["path"])
	)
	var report := _build_report()
	if not _write_report(report):
		quit(1)
		return
	if _issues.is_empty():
		print("Audited %d source files into %s" % [_files.size(), _output.path_join("manifest.json")])
		quit(0)
	else:
		for issue: String in _issues:
			push_error(issue)
		push_error("Resource audit found %d issue(s)." % _issues.size())
		quit(1)


func _parse_arguments(args: PackedStringArray) -> bool:
	var index := 0
	while index < args.size():
		match args[index]:
			"--source":
				index += 1
				if index >= args.size():
					return false
				_source = args[index].simplify_path()
			"--output":
				index += 1
				if index >= args.size():
					return false
				_output = args[index].simplify_path()
			"--report":
				index += 1
				if index >= args.size():
					return false
				_report_path = args[index].simplify_path()
			"--strict":
				_strict = true
			_:
				return false
		index += 1
	if _source.is_empty() or _output.is_empty():
		return false
	if not DirAccess.dir_exists_absolute(_source):
		push_error("source directory does not exist: %s" % _source)
		return false
	if _report_path.is_empty():
		_report_path = _output.path_join("audit.md")
	return true


func _scan_directory(directory_path: String) -> void:
	var directory := DirAccess.open(directory_path)
	if directory == null:
		_issues.append("cannot read source directory: %s" % directory_path)
		return
	directory.list_dir_begin()
	var child := directory.get_next()
	while not child.is_empty():
		if child != "." and child != "..":
			var full_path := directory_path.path_join(child)
			if directory.current_is_dir():
				_scan_directory(full_path)
			else:
				_files.append(_describe_file(full_path))
		child = directory.get_next()
	directory.list_dir_end()


func _describe_file(full_path: String) -> Dictionary:
	var relative_path := full_path.substr(_source.length()).trim_prefix("/").trim_prefix("\\")
	relative_path = relative_path.replace("\\", "/")
	var file := FileAccess.open(full_path, FileAccess.READ)
	var byte_length := file.get_length() if file != null else 0
	if file != null:
		file.close()
	var record: Dictionary = {
		"path": relative_path,
		"format": relative_path.get_extension().to_lower(),
		"size_bytes": byte_length,
		"sha256": FileAccess.get_sha256(full_path),
	}
	if relative_path.get_extension().to_lower() == "png":
		record["image"] = _png_metadata(full_path, relative_path)
	if relative_path.get_extension().to_lower() == "pal":
		record["palette"] = _palette_metadata(full_path)
	if relative_path.begins_with("data/tilesets/"):
		record["tileset_root"] = _tileset_root(relative_path)
	if relative_path.contains("/anim/") and relative_path.get_extension().to_lower() == "png":
		record["animation"] = _animation_metadata(relative_path)
	return record


func _png_metadata(path: String, relative_path: String) -> Dictionary:
	var info: Dictionary = {"width": -1, "height": -1, "bit_depth": -1, "color_type": -1,
		"indexed_color": false, "has_alpha": false, "has_transparency": false}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		_issues.append("cannot read PNG: %s" % relative_path)
		return info
	var header := file.get_buffer(26)
	if header.size() < 26 or header[0] != 137 or header[1] != 80 or header[2] != 78 or header[3] != 71:
		file.close()
		_issues.append("invalid PNG header: %s" % relative_path)
		return info
	info["width"] = _u32_be(header, 16)
	info["height"] = _u32_be(header, 20)
	info["bit_depth"] = int(header[24])
	info["color_type"] = int(header[25])
	info["indexed_color"] = int(header[25]) == 3
	var contains_trns := false
	file.seek(8)
	while file.get_position() + 8 <= file.get_length():
		var chunk_length_bytes := file.get_buffer(4)
		if chunk_length_bytes.size() < 4:
			break
		var chunk_length := _u32_be(chunk_length_bytes, 0)
		var chunk_type := file.get_buffer(4).get_string_from_ascii()
		if chunk_type == "tRNS":
			contains_trns = true
		if chunk_type == "IEND":
			break
		var next_position := file.get_position() + chunk_length + 4
		if next_position > file.get_length():
			break
		file.seek(next_position)
	file.close()
	info["has_alpha"] = int(info["color_type"]) == 4 or int(info["color_type"]) == 6 or contains_trns
	var image := Image.new()
	var image_error := image.load(path)
	if image_error != OK:
		_issues.append("Godot cannot decode PNG: %s" % relative_path)
		return info
	var has_transparency := false
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a < 0.999:
				has_transparency = true
				break
		if has_transparency:
			break
	info["has_transparency"] = has_transparency
	info["godot_image_format"] = image.get_format()
	return info


func _palette_metadata(path: String) -> Dictionary:
	var metadata: Dictionary = {"encoding": "unknown", "color_count": 0}
	var lines := FileAccess.get_file_as_string(path).split("\n", false)
	if lines.size() >= 3:
		metadata["encoding"] = lines[0].strip_edges()
		metadata["color_count"] = int(lines[2].strip_edges())
	return metadata


func _tileset_root(relative_path: String) -> String:
	var parts := relative_path.split("/")
	if parts.size() >= 4:
		return "/".join(PackedStringArray(parts.slice(0, 4)))
	return ""


func _animation_metadata(relative_path: String) -> Dictionary:
	var parts := relative_path.split("/")
	var animation_name := ""
	var frame_number := -1
	for index in parts.size() - 1:
		if parts[index] == "anim":
			if index + 1 < parts.size() - 1:
				animation_name = parts[index + 1]
			frame_number = parts[parts.size() - 1].get_basename().to_int()
			break
	return {"name": animation_name, "frame": frame_number}


func _build_report() -> Dictionary:
	var revision: Dictionary = {}
	var revision_path := _source.path_join("source_revision.json")
	if FileAccess.file_exists(revision_path):
		var source_revision: Variant = JSON.parse_string(FileAccess.get_file_as_string(revision_path))
		if source_revision is Dictionary:
			revision = source_revision
	var layouts_data: Dictionary = _read_json("data/layouts/layouts.json")
	var map_groups: Dictionary = _read_json("data/maps/map_groups.json")
	var layouts_by_id: Dictionary = {}
	for layout: Variant in layouts_data.get("layouts", []):
		if layout is Dictionary:
			layouts_by_id[String(layout.get("id", ""))] = layout
	var groups_by_map: Dictionary = {}
	for group_name: Variant in map_groups.get("group_order", []):
		for map_id: Variant in map_groups.get(String(group_name), []):
			groups_by_map[String(map_id)] = String(group_name)
	var map_records: Array[Dictionary] = []
	var tileset_symbols: Dictionary = {}
	for file_record: Dictionary in _files:
		var source_path := String(file_record["path"])
		if not source_path.begins_with("data/maps/") or source_path.get_file() != "map.json":
			continue
		var map_id := source_path.split("/")[2]
		var map_data := _read_json(source_path)
		var layout_id := String(map_data.get("layout", ""))
		var layout: Dictionary = layouts_by_id.get(layout_id, {})
		if layout.is_empty():
			_issues.append("map %s references missing layout %s" % [map_id, layout_id])
		var primary := String(layout.get("primary_tileset", ""))
		var secondary := String(layout.get("secondary_tileset", ""))
		if not primary.is_empty():
			tileset_symbols[primary] = true
		if not secondary.is_empty():
			tileset_symbols[secondary] = true
		var connections: Array = []
		var source_connections: Variant = map_data.get("connections", [])
		if source_connections is Array:
			for connection: Variant in source_connections:
				if connection is Dictionary:
					connections.append({"map": connection.get("map", ""), "direction": connection.get("direction", ""), "offset": connection.get("offset", 0)})
		map_records.append({
			"id": map_id,
			"group": groups_by_map.get(map_id, ""),
			"source_json": source_path,
			"layout_id": layout_id,
			"width": int(layout.get("width", 0)),
			"height": int(layout.get("height", 0)),
			"border_filepath": layout.get("border_filepath", ""),
			"blockdata_filepath": layout.get("blockdata_filepath", ""),
			"primary_tileset": primary,
			"secondary_tileset": secondary,
			"connections": connections,
			"object_event_count": _array_size(map_data.get("object_events", [])),
			"warp_event_count": _array_size(map_data.get("warp_events", [])),
			"coord_event_count": _array_size(map_data.get("coord_events", [])),
			"bg_event_count": _array_size(map_data.get("bg_events", [])),
			"music": map_data.get("music", ""),
			"weather": map_data.get("weather", ""),
		})
	map_records.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return String(a["id"]) < String(b["id"])
	)
	var root_counts: Dictionary = {}
	var extension_counts: Dictionary = {}
	var image_count := 0
	var transparent_count := 0
	var animation_frames: Dictionary = {}
	for file_record: Dictionary in _files:
		var root_name := String(file_record["path"]).split("/")[0]
		root_counts[root_name] = int(root_counts.get(root_name, 0)) + 1
		var extension := String(file_record["format"])
		extension_counts[extension] = int(extension_counts.get(extension, 0)) + 1
		if file_record.has("image"):
			image_count += 1
			if bool(file_record["image"].get("has_transparency", false)):
				transparent_count += 1
		if file_record.has("animation"):
			var animation_key := String(file_record["path"]).get_base_dir().get_base_dir()
			if not animation_frames.has(animation_key):
				animation_frames[animation_key] = []
			animation_frames[animation_key].append(int(file_record["animation"].get("frame", -1)))
	var report := {
		"schema_version": 1,
		"repository": revision,
		"source_root": _source,
		"scanned_roots": SCAN_ROOTS,
		"file_count": _files.size(),
		"image_count": image_count,
		"images_with_transparency": transparent_count,
		"counts_by_root": root_counts,
		"counts_by_extension": extension_counts,
		"tileset_symbols": tileset_symbols.keys(),
		"animation_groups": animation_frames,
		"maps": map_records,
		"files": _files,
		"issues": _issues,
	}
	return report


func _read_json(relative_path: String) -> Dictionary:
	var full_path := _source.path_join(relative_path)
	if not FileAccess.file_exists(full_path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(full_path))
	if parsed is Dictionary:
		return parsed
	_issues.append("invalid JSON source file: %s" % relative_path)
	return {}


func _write_report(report: Dictionary) -> bool:
	var directory_error := DirAccess.make_dir_recursive_absolute(_output)
	if directory_error != OK:
		push_error("cannot create output directory %s: %s" % [_output, error_string(directory_error)])
		return false
	var manifest_path := _output.path_join("manifest.json")
	var manifest_file := FileAccess.open(manifest_path, FileAccess.WRITE)
	if manifest_file == null:
		push_error("cannot write manifest %s" % manifest_path)
		return false
	manifest_file.store_string(JSON.stringify(report, "\t"))
	manifest_file.close()
	var report_file := FileAccess.open(_report_path, FileAccess.WRITE)
	if report_file == null:
		push_error("cannot write audit report %s" % _report_path)
		return false
	report_file.store_string(_markdown_report(report))
	report_file.close()
	return true


func _markdown_report(report: Dictionary) -> String:
	var lines: PackedStringArray = [
		"# Pokémon Emerald 地图与图形资源审计",
		"",
		"- Source: `%s`" % String(report.get("repository", {}).get("repository", "unspecified")),
		"- Commit: `%s`" % String(report.get("repository", {}).get("commit", "not pinned")),
		"- Scanned files: %d; PNG images: %d; images with transparent pixels: %d" % [report.get("file_count", 0), report.get("image_count", 0), report.get("images_with_transparency", 0)],
		"- Full per-file metadata: `manifest.json`",
		"",
		"## Files by source root",
		"",
	]
	var root_counts: Dictionary = report.get("counts_by_root", {})
	for root_name: Variant in root_counts.keys():
		lines.append("- `%s`: %d files" % [String(root_name), int(root_counts[root_name])])
	lines.append_array(["", "## Maps and layout references", "", "| Map | Dimensions | Primary | Secondary | Connections | Events (object/warp/coord/bg) |", "|---|---:|---|---|---|---:|"])
	for map_record: Dictionary in report.get("maps", []):
		var size_text := "%d×%d" % [map_record.get("width", 0), map_record.get("height", 0)]
		var connections: Array = map_record.get("connections", [])
		var connection_text := ", ".join(PackedStringArray())
		var connection_names: PackedStringArray = []
		for connection: Dictionary in connections:
			connection_names.append("%s %s" % [connection.get("direction", ""), connection.get("map", "")])
		connection_text = ", ".join(connection_names)
		lines.append("| `%s` | %s | `%s` | `%s` | %s | %d/%d/%d/%d |" % [
			map_record.get("id", ""), size_text, map_record.get("primary_tileset", ""), map_record.get("secondary_tileset", ""), connection_text,
			map_record.get("object_event_count", 0), map_record.get("warp_event_count", 0), map_record.get("coord_event_count", 0), map_record.get("bg_event_count", 0),
		])
	lines.append_array(["", "## Audit issues", ""])
	var issues: Array = report.get("issues", [])
	if issues.is_empty():
		lines.append("No issues found.")
	else:
		for issue: Variant in issues:
			lines.append("- %s" % String(issue))
	return "\n".join(lines) + "\n"


func _array_size(value: Variant) -> int:
	return value.size() if value is Array else 0


func _u32_be(bytes: PackedByteArray, offset: int) -> int:
	return (int(bytes[offset]) << 24) | (int(bytes[offset + 1]) << 16) | (int(bytes[offset + 2]) << 8) | int(bytes[offset + 3])

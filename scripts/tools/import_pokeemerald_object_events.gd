extends SceneTree
## Resolves selected Emerald overworld object graphics and builds 128px hero atlases.

const HERO_FRAME_SIZE := 128
const HERO_SOURCE_FRAME := Vector2i(16, 32)
const HERO_SHEET_COLUMNS := 8
const HERO_SHEET_ROWS := 4
const HERO_FACING_ORDER := ["south", "west", "north", "east"]

var _source_root := ""
var _output_root := ""
var _requested_objects := PackedStringArray()
var _issues: Array[String] = []


func _initialize() -> void:
	if not _parse_arguments(OS.get_cmdline_user_args()):
		push_error("Usage: --source <directory> --output <directory> [--objects OBJ_EVENT_GFX_...,..]")
		quit(2)
		return
	var graphics_text := _read_text("src/data/object_events/object_event_graphics.h")
	var pointers_text := _read_text("src/data/object_events/object_event_graphics_info_pointers.h")
	var info_text := _read_text("src/data/object_events/object_event_graphics_info.h")
	var tables_text := _read_text("src/data/object_events/object_event_pic_tables.h") + "\n" + _read_text("src/data/object_events/berry_tree_graphics_tables.h")
	var anims_text := _read_text("src/data/object_events/object_event_anims.h")
	var object_assets: Dictionary = {}
	for graphics_id: String in _requested_objects:
		var asset := _import_object_graphics(graphics_id, pointers_text, info_text, tables_text, graphics_text, anims_text)
		if not asset.is_empty():
			object_assets[graphics_id] = asset
	var player_assets := _build_player_assets(graphics_text, anims_text)
	var report := {
		"schema_version": 1,
		"source_revision": _read_json("source_revision.json"),
		"hero_frame_canvas": {"width": HERO_FRAME_SIZE, "height": HERO_FRAME_SIZE},
		"hero_foot_anchor": {"x": 64, "y": 83},
		"facing_order": HERO_FACING_ORDER,
		"players": player_assets,
		"objects": object_assets,
		"issues": _issues,
	}
	_write_json(_output_root.path_join("characters/index.json"), report)
	if _issues.is_empty():
		print("Imported %d Emerald object graphics and %d hero atlas sets into %s" % [object_assets.size(), player_assets.size(), _output_root])
		quit(0)
	else:
		for issue: String in _issues:
			push_error(issue)
		quit(1)


func _parse_arguments(args: PackedStringArray) -> bool:
	var index := 0
	while index < args.size():
		match args[index]:
			"--source":
				index += 1
				if index >= args.size():
					return false
				_source_root = args[index].simplify_path()
			"--output":
				index += 1
				if index >= args.size():
					return false
				_output_root = args[index].simplify_path()
			"--objects":
				index += 1
				if index >= args.size():
					return false
				_requested_objects = PackedStringArray(args[index].split(",", false))
			_:
				return false
		index += 1
	return not _source_root.is_empty() and not _output_root.is_empty() and DirAccess.dir_exists_absolute(_source_root)


func _import_object_graphics(graphics_id: String, pointers_text: String, info_text: String, tables_text: String, graphics_text: String, anims_text: String) -> Dictionary:
	var graphics_info_symbol := _resolve_info_symbol(pointers_text, graphics_id)
	var picture_table_symbol := _resolve_info_picture_table(info_text, graphics_info_symbol)
	var picture_symbol := _resolve_first_picture_symbol(tables_text, picture_table_symbol)
	if graphics_id == "OBJ_EVENT_GFX_BERRY_TREE":
		picture_symbol = "gObjectEventPic_PechaBerryTree"
	var source_path := _resolve_picture_path(graphics_text, picture_symbol)
	if graphics_info_symbol.is_empty() or picture_table_symbol.is_empty() or picture_symbol.is_empty() or source_path.is_empty():
		_issues.append("could not resolve selected object graphic %s through source pointer/info/picture tables" % graphics_id)
		return {}
	var source_absolute := _source_root.path_join(source_path)
	var image := Image.new()
	if image.load(source_absolute) != OK:
		_issues.append("selected object graphic %s has unreadable PNG %s" % [graphics_id, source_path])
		return {}
	var source_prefix := "graphics/object_events/pics/"
	if not source_path.begins_with(source_prefix):
		_issues.append("selected object graphic %s resolves outside the supported object picture tree: %s" % [graphics_id, source_path])
		return {}
	var relative_output := "characters/objects".path_join(source_path.trim_prefix(source_prefix))
	var destination := _output_root.path_join(relative_output)
	DirAccess.make_dir_recursive_absolute(destination.get_base_dir())
	image.convert(Image.FORMAT_RGBA8)
	_apply_transparency_key(image, image.get_pixel(0, 0))
	if image.save_png(destination) != OK:
		_issues.append("could not convert selected object PNG %s" % source_path)
		return {}
	var npc_idle := _npc_animation_atlas(image, anims_text, false)
	var npc_walk := _npc_animation_atlas(image, anims_text, true)
	var actor_base := "characters/actors".path_join(graphics_id.to_lower())
	var idle_output := actor_base + "_idle.png"
	var walk_output := actor_base + "_walk.png"
	DirAccess.make_dir_recursive_absolute(_output_root.path_join(actor_base).get_base_dir())
	if npc_idle.save_png(_output_root.path_join(idle_output)) != OK or npc_walk.save_png(_output_root.path_join(walk_output)) != OK:
		_issues.append("could not write directional actor atlases for %s" % graphics_id)
		return {}
	return {
		"graphics_id": graphics_id,
		"graphics_info_symbol": graphics_info_symbol,
		"picture_table_symbol": picture_table_symbol,
		"picture_symbol": picture_symbol,
		"source": source_path,
		"output": relative_output,
		"width": image.get_width(),
		"height": image.get_height(),
		"has_transparency": _has_transparency(image),
		"sha256": FileAccess.get_sha256(destination),
		"actor_idle": idle_output,
		"actor_walk": walk_output,
		"actor_atlas_sha256": {"idle": FileAccess.get_sha256(_output_root.path_join(idle_output)), "walk": FileAccess.get_sha256(_output_root.path_join(walk_output))},
	}


func _build_player_assets(graphics_text: String, anims_text: String) -> Dictionary:
	var result: Dictionary = {}
	var face_anims := {
		"south": "sAnim_FaceSouth", "north": "sAnim_FaceNorth",
		"west": "sAnim_FaceWest", "east": "sAnim_FaceEast",
	}
	var walk_anims := {
		"south": "sAnim_GoSouth", "north": "sAnim_GoNorth",
		"west": "sAnim_GoWest", "east": "sAnim_GoEast",
	}
	var run_anims := {
		"south": "sAnim_RunSouth", "north": "sAnim_RunNorth",
		"west": "sAnim_RunWest", "east": "sAnim_RunEast",
	}
	for hero_key in ["brendan", "may"]:
		var normal_symbol := "gObjectEventPic_%sNormal" % hero_key.capitalize()
		var running_symbol := "gObjectEventPic_%sRunning" % hero_key.capitalize()
		var normal_path := _resolve_picture_path(graphics_text, normal_symbol)
		var running_path := _resolve_picture_path(graphics_text, running_symbol)
		var normal_image := _load_source_image(normal_path)
		var running_image := _load_source_image(running_path)
		if normal_image == null or running_image == null:
			_issues.append("cannot load Emerald player animation sources for %s" % hero_key)
			continue
		var idle_sequences := _parse_facing_sequences(anims_text, face_anims, 0)
		var walk_sequences := _parse_facing_sequences(anims_text, walk_anims, 0)
		var run_sequences := _parse_facing_sequences(anims_text, run_anims, 9)
		var hero_output: Dictionary = {}
		for animation in ["idle", "walk", "run"]:
			var source_image: Image = running_image if animation == "run" else normal_image
			var sequences: Dictionary = idle_sequences if animation == "idle" else run_sequences if animation == "run" else walk_sequences
			var atlas := _create_hero_atlas(source_image, sequences, animation == "idle", true)
			var relative_output := "characters/player".path_join("%s_%s.png" % [hero_key, animation])
			var destination := _output_root.path_join(relative_output)
			DirAccess.make_dir_recursive_absolute(destination.get_base_dir())
			if atlas.save_png(destination) != OK:
				_issues.append("could not write generated Emerald player atlas %s" % relative_output)
				continue
			hero_output[animation] = {
				"output": relative_output,
				"width": atlas.get_width(),
				"height": atlas.get_height(),
				"frame_size": HERO_FRAME_SIZE,
				"frame_count_per_facing": HERO_SHEET_COLUMNS,
				"source": normal_path if animation != "run" else running_path,
				"animation_source": "src/data/object_events/object_event_anims.h",
				"sha256": FileAccess.get_sha256(destination),
			}
		result[hero_key] = hero_output
	return result


func _parse_facing_sequences(anims_text: String, animation_symbols: Dictionary, run_offset: int) -> Dictionary:
	var result: Dictionary = {}
	for direction: String in animation_symbols:
		var frames := _parse_animation_frames(anims_text, String(animation_symbols[direction]))
		if frames.is_empty():
			_issues.append("missing source animation definition %s" % animation_symbols[direction])
			continue
		for frame: Dictionary in frames:
			frame["index"] = int(frame["index"]) - run_offset
		result[direction] = frames
	return result


func _npc_animation_atlas(source_image: Image, anims_text: String, walking: bool) -> Image:
	var face_anims := {
		"south": "sAnim_FaceSouth", "north": "sAnim_FaceNorth",
		"west": "sAnim_FaceWest", "east": "sAnim_FaceEast",
	}
	var walk_anims := {
		"south": "sAnim_GoSouth", "north": "sAnim_GoNorth",
		"west": "sAnim_GoWest", "east": "sAnim_GoEast",
	}
	var face_sequences := _parse_facing_sequences(anims_text, face_anims, 0)
	var sequences := _parse_facing_sequences(anims_text, walk_anims if walking else face_anims, 0)
	var max_source_frame := int(source_image.get_width() / HERO_SOURCE_FRAME.x)
	for direction: String in sequences:
		var valid := true
		for frame: Dictionary in sequences[direction]:
			if int(frame.get("index", -1)) < 0 or int(frame.get("index", -1)) >= max_source_frame:
				valid = false
				break
		if not valid:
			sequences[direction] = face_sequences.get(direction, [])
	# Small people and objects use 2x2 GBA tiles, not the hero's 2x4.
	# Preserve their real 16px scale and foot anchor by padding above.
	if source_image.get_height() == 16:
		var padded := Image.create(source_image.get_width(), HERO_SOURCE_FRAME.y, false, Image.FORMAT_RGBA8)
		padded.fill(source_image.get_pixel(0, 0))
		padded.blit_rect(source_image, Rect2i(Vector2i.ZERO, source_image.get_size()),
				Vector2i(0, HERO_SOURCE_FRAME.y - source_image.get_height()))
		source_image = padded
	return _create_hero_atlas(source_image, sequences, not walking)


func _parse_animation_frames(source_text: String, symbol: String) -> Array[Dictionary]:
	var start := source_text.find("union AnimCmd " + symbol + "[]")
	if start < 0:
		return []
	var end := source_text.find("};", start)
	if end < 0:
		return []
	var declaration := source_text.substr(start, end - start)
	var regex := RegEx.new()
	regex.compile("ANIMCMD_FRAME\\(\\s*(\\d+)\\s*,\\s*(\\d+)([^)]*)\\)")
	var frames: Array[Dictionary] = []
	for match_result: RegExMatch in regex.search_all(declaration):
		frames.append({
			"index": match_result.get_string(1).to_int(),
			"duration_frames": match_result.get_string(2).to_int(),
			"flip_h": match_result.get_string(3).contains(".hFlip = TRUE"),
		})
	return frames


func _create_hero_atlas(source_image: Image, sequences: Dictionary, repeat_idle: bool, report_missing_frames := false) -> Image:
	var atlas := Image.create(HERO_FRAME_SIZE * HERO_SHEET_COLUMNS, HERO_FRAME_SIZE * HERO_SHEET_ROWS, false, Image.FORMAT_RGBA8)
	var row_by_direction := {"south": 0, "west": 1, "north": 2, "east": 3}
	var source_frame_count := int(source_image.get_width() / HERO_SOURCE_FRAME.x)
	var has_actor_frames := source_frame_count > 0 and source_image.get_height() >= HERO_SOURCE_FRAME.y
	for direction: String in HERO_FACING_ORDER:
		var frames: Array = sequences.get(direction, [])
		if frames.is_empty():
			continue
		for column in HERO_SHEET_COLUMNS:
			var frame: Dictionary = frames[0] if repeat_idle else frames[column % frames.size()]
			var source_index := int(frame.get("index", -1))
			var source_rect := Rect2i(source_index * HERO_SOURCE_FRAME.x, 0, HERO_SOURCE_FRAME.x, HERO_SOURCE_FRAME.y)
			if source_index < 0 or source_rect.end.x > source_image.get_width() or source_rect.end.y > source_image.get_height():
				if report_missing_frames:
					_issues.append("Emerald player animation references missing source frame %d" % source_index)
					continue
				if not has_actor_frames:
					continue
				source_index = clampi(source_index, 0, source_frame_count - 1)
				source_rect.position.x = source_index * HERO_SOURCE_FRAME.x
			var frame_image := source_image.get_region(source_rect)
			frame_image.convert(Image.FORMAT_RGBA8)
			_apply_transparency_key(frame_image, source_image.get_pixel(0, 0))
			if bool(frame.get("flip_h", false)):
				frame_image.flip_x()
			var frame_origin := Vector2i(column * HERO_FRAME_SIZE + 56, int(row_by_direction[direction]) * HERO_FRAME_SIZE + 51)
			atlas.blit_rect(frame_image, Rect2i(Vector2i.ZERO, HERO_SOURCE_FRAME), frame_origin)
	return atlas


func _resolve_info_symbol(pointers_text: String, graphics_id: String) -> String:
	var regex := RegEx.new()
	regex.compile("(?m)\\[\\s*%s\\s*\\]\\s*=\\s*&([A-Za-z_][A-Za-z0-9_]*)" % graphics_id)
	var match_result := regex.search(pointers_text)
	return match_result.get_string(1) if match_result != null else ""


func _resolve_info_picture_table(info_text: String, info_symbol: String) -> String:
	if info_symbol.is_empty():
		return ""
	var start := info_text.find("const struct ObjectEventGraphicsInfo " + info_symbol)
	if start < 0:
		return ""
	var end := info_text.find("};", start)
	if end < 0:
		return ""
	var declaration := info_text.substr(start, end - start)
	var regex := RegEx.new()
	regex.compile("\\.images\\s*=\\s*([A-Za-z_][A-Za-z0-9_]*)")
	var match_result := regex.search(declaration)
	return match_result.get_string(1) if match_result != null else ""


func _resolve_first_picture_symbol(tables_text: String, table_symbol: String) -> String:
	if table_symbol.is_empty():
		return ""
	var start := tables_text.find("SpriteFrameImage " + table_symbol + "[]")
	if start < 0:
		return ""
	var end := tables_text.find("};", start)
	if end < 0:
		return ""
	var declaration := tables_text.substr(start, end - start)
	var regex := RegEx.new()
	regex.compile("(?:overworld_frame|obj_frame_tiles)\\(\\s*(gObjectEventPic_[A-Za-z0-9_]+)")
	var match_result := regex.search(declaration)
	return match_result.get_string(1) if match_result != null else ""


func _resolve_picture_path(graphics_text: String, picture_symbol: String) -> String:
	if picture_symbol.is_empty():
		return ""
	var regex := RegEx.new()
	regex.compile("(?m)%s\\s*\\[\\]\\s*=\\s*INCGFX_U32\\(\\s*\\\"([^\\\"]+\\.png)\\\"" % picture_symbol)
	var match_result := regex.search(graphics_text)
	return match_result.get_string(1) if match_result != null else ""


func _load_source_image(relative_path: String) -> Image:
	if relative_path.is_empty():
		return null
	var image := Image.new()
	return image if image.load(_source_root.path_join(relative_path)) == OK else null


func _has_transparency(image: Image) -> bool:
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a < 0.999:
				return true
	return false


func _apply_transparency_key(image: Image, key: Color) -> void:
	for y in image.get_height():
		for x in image.get_width():
			var pixel := image.get_pixel(x, y)
			if is_equal_approx(pixel.r, key.r) and is_equal_approx(pixel.g, key.g) and is_equal_approx(pixel.b, key.b):
				pixel.a = 0.0
				image.set_pixel(x, y, pixel)


func _read_text(relative_path: String) -> String:
	var path := _source_root.path_join(relative_path)
	if not FileAccess.file_exists(path):
		_issues.append("missing source file: %s" % relative_path)
		return ""
	return FileAccess.get_file_as_string(path)


func _read_json(relative_path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(_read_text(relative_path))
	return parsed if parsed is Dictionary else {}


func _write_json(path: String, value: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_issues.append("could not write character manifest: %s" % path)
		return
	file.store_string(JSON.stringify(value, "\t", false, true) + "\n")
	file.close()

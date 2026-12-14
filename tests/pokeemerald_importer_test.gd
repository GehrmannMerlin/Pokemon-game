extends SceneTree
## Exercises the Emerald GBA graphics importer with a small indexed-PNG source fixture.

const IMPORTER_SCRIPT := "res://scripts/tools/import_pokeemerald_maps.gd"

const PRIMARY_WORDS := [
	0x0001, 0x0401, 0x0801, 0x0C01,
	0x1001, 0x2401, 0x3801, 0x4C01,
]
const SECONDARY_WORDS := [
	0x6201, 0x6601, 0x6A01, 0x6E01,
	0x7201, 0x7601, 0x7A01, 0xEE01,
]


func _initialize() -> void:
	var failures: Array[String] = []
	var fixture_root := ProjectSettings.globalize_path("user://emerald-importer-fixture")
	var source_root := fixture_root.path_join("source")
	var output_root := fixture_root.path_join("output")
	var invalid_tile_output := fixture_root.path_join("invalid-tile-output")
	var invalid_palette_output := fixture_root.path_join("invalid-palette-output")
	var project_root := ProjectSettings.globalize_path("res://")
	var importer_path := ProjectSettings.globalize_path(IMPORTER_SCRIPT)

	_remove_tree(fixture_root)
	_create_fixture(source_root, failures)
	var valid_result := _run_importer(project_root, importer_path, source_root, output_root)
	if int(valid_result["exit_code"]) != 0:
		failures.append("valid indexed GBA fixture should import: %s" % valid_result["output"])
	else:
		_check_valid_output(output_root, failures)

	_write_words(source_root.path_join("data/tilesets/primary/general/metatiles.bin"), [0x03FF, 0x0401, 0x0801, 0x0C01, 0x1001, 0x2401, 0x3801, 0x4C01])
	var invalid_tile_result := _run_importer(project_root, importer_path, source_root, invalid_tile_output)
	if int(invalid_tile_result["exit_code"]) == 0:
		failures.append("out-of-range 8x8 tile index should fail the import")
	else:
		_check_issue(invalid_tile_output, "tile", failures)

	_write_words(source_root.path_join("data/tilesets/primary/general/metatiles.bin"), PRIMARY_WORDS)
	var invalid_palette_words := PRIMARY_WORDS.duplicate()
	invalid_palette_words[0] = 0xF001
	_write_words(source_root.path_join("data/tilesets/primary/general/metatiles.bin"), invalid_palette_words)
	DirAccess.remove_absolute(source_root.path_join("data/tilesets/secondary/fixture/palettes/15.pal"))
	var invalid_palette_result := _run_importer(project_root, importer_path, source_root, invalid_palette_output)
	if int(invalid_palette_result["exit_code"]) == 0:
		failures.append("out-of-range GBA palette index should fail the import")
	else:
		_check_issue(invalid_palette_output, "palette", failures)

	_remove_tree(fixture_root)
	if failures.is_empty():
		print("Pokémon Emerald importer checks passed.")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)


func _create_fixture(source_root: String, failures: Array[String]) -> void:
	var primary_root := source_root.path_join("data/tilesets/primary/general")
	var secondary_root := source_root.path_join("data/tilesets/secondary/fixture")
	var map_root := source_root.path_join("data/maps/FixtureMap")
	var layouts_root := source_root.path_join("data/layouts")
	var graphics_path := source_root.path_join("src/data/tilesets/graphics.h")
	var graphics_c_path := source_root.path_join("src/graphics.c")
	var metatiles_path := source_root.path_join("src/data/tilesets/metatiles.h")
	var headers_path := source_root.path_join("src/data/tilesets/headers.h")
	var fieldmap_path := source_root.path_join("include/fieldmap.h")
	var global_fieldmap_path := source_root.path_join("include/global.fieldmap.h")
	var behavior_header_path := source_root.path_join("include/constants/metatile_behaviors.h")
	var animation_source_path := source_root.path_join("src/tileset_anims.c")
	DirAccess.make_dir_recursive_absolute(primary_root.path_join("palettes"))
	DirAccess.make_dir_recursive_absolute(primary_root.path_join("anim/water"))
	DirAccess.make_dir_recursive_absolute(secondary_root.path_join("palettes"))
	DirAccess.make_dir_recursive_absolute(map_root)
	DirAccess.make_dir_recursive_absolute(layouts_root)
	DirAccess.make_dir_recursive_absolute(layouts_root.path_join("FixtureMap"))
	DirAccess.make_dir_recursive_absolute(graphics_path.get_base_dir())
	DirAccess.make_dir_recursive_absolute(graphics_c_path.get_base_dir())
	DirAccess.make_dir_recursive_absolute(fieldmap_path.get_base_dir())
	DirAccess.make_dir_recursive_absolute(behavior_header_path.get_base_dir())
	DirAccess.make_dir_recursive_absolute(animation_source_path.get_base_dir())
	_write_indexed_png(primary_root.path_join("tiles.png"), _fixture_tile_pixels(), failures)
	_write_indexed_png(secondary_root.path_join("tiles.png"), _fixture_tile_pixels(), failures)
	_write_indexed_png(primary_root.path_join("anim/water/1.png"), _fixture_frame_pixels(2), failures)
	_write_indexed_png(primary_root.path_join("anim/water/0.png"), _fixture_frame_pixels(1), failures)
	_write_json(source_root.path_join("source_revision.json"), {"repository": "fixture", "commit": "fixture-commit"})
	_write_words(primary_root.path_join("metatiles.bin"), PRIMARY_WORDS)
	_write_words(secondary_root.path_join("metatiles.bin"), SECONDARY_WORDS)
	_write_words(primary_root.path_join("metatile_attributes.bin"), [0x2005])
	_write_words(secondary_root.path_join("metatile_attributes.bin"), [0x1002])
	_write_words(source_root.path_join("data/layouts/FixtureMap/map.bin"), [0x3000])
	_write_words(source_root.path_join("data/layouts/FixtureMap/border.bin"), [0, 0, 0, 0])
	_write_palette_files(primary_root.path_join("palettes"), true)
	_write_palette_files(secondary_root.path_join("palettes"), false)
	_write_json(source_root.path_join("data/layouts/layouts.json"), {"layouts": [{
		"id": "LAYOUT_FIXTURE",
		"width": 1,
		"height": 1,
		"primary_tileset": "gTileset_General",
		"secondary_tileset": "gTileset_Fixture",
		"blockdata_filepath": "data/layouts/FixtureMap/map.bin",
		"border_filepath": "data/layouts/FixtureMap/border.bin",
	}]})
	_write_json(map_root.path_join("map.json"), {
		"id": "MAP_FIXTURE",
		"layout": "LAYOUT_FIXTURE",
		"connections": null,
	})
	_write_text(fieldmap_path, """
#define NUM_TILES_IN_PRIMARY 512
#define NUM_TILES_TOTAL 1024
#define NUM_METATILES_IN_PRIMARY 512
#define NUM_METATILES_TOTAL 1024
#define NUM_PALS_IN_PRIMARY 6
#define NUM_PALS_TOTAL 13
#define NUM_TILES_PER_METATILE 8
""")
	_write_text(global_fieldmap_path, """
#define MAPGRID_METATILE_ID_MASK 0x03FF
#define MAPGRID_COLLISION_MASK 0x0C00
#define MAPGRID_ELEVATION_MASK 0xF000
#define MAPGRID_METATILE_ID_SHIFT 0
#define MAPGRID_COLLISION_SHIFT 10
#define MAPGRID_ELEVATION_SHIFT 12
""")
	_write_text(behavior_header_path, """
enum {
    MB_NORMAL = 0,
    MB_UNUSED_01 = 1,
    MB_UNUSED_02 = 2,
    MB_UNUSED_03 = 3,
    MB_UNUSED_04 = 4,
    MB_UNUSED_05 = 5,
    MB_TALL_GRASS = 6,
};
""")
	_write_text(animation_source_path, """
const u16 *const gTilesetAnims_General_Water[] = {
    gTilesetAnims_General_Water_Frame0,
    gTilesetAnims_General_Water_Frame1,
    gTilesetAnims_General_Water_Frame0,
};
static void QueueAnimTiles_General_Water(u16 timer)
{
    AppendTilesetAnimToBuffer(gTilesetAnims_General_Water[i], (u16 *)(BG_VRAM + TILE_OFFSET_4BPP(432)), 2 * TILE_SIZE_4BPP);
}
static void TilesetAnim_General(u16 timer)
{
    if (timer % 16 == 1)
        QueueAnimTiles_General_Water(timer / 16);
}
""")
	_write_text(graphics_path, _graphics_source_text("InsideFixture", "data/tilesets/secondary/fixture", true))
	_write_text(graphics_c_path, _graphics_source_text("General", "data/tilesets/primary/general", false))
	_write_text(metatiles_path, """
const u16 gMetatiles_General[] = INCBIN_U16("data/tilesets/primary/general/metatiles.bin");
const u16 gMetatileAttributes_General[] = INCBIN_U16("data/tilesets/primary/general/metatile_attributes.bin");
const u16 gMetatiles_InsideFixture[] = INCBIN_U16("data/tilesets/secondary/fixture/metatiles.bin");
const u16 gMetatileAttributes_InsideFixture[] = INCBIN_U16("data/tilesets/secondary/fixture/metatile_attributes.bin");
""")
	_write_text(headers_path, """
const struct Tileset gTileset_General =
{
    .isSecondary = FALSE,
};
const struct Tileset gTileset_Fixture =
{
    .isSecondary = TRUE,
    .tiles = gTilesetTiles_InsideFixture,
    .palettes = gTilesetPalettes_InsideFixture,
    .metatiles = gMetatiles_InsideFixture,
    .metatileAttributes = gMetatileAttributes_InsideFixture,
};
""")


func _graphics_source_text(suffix: String, root: String, declare_tile_count: bool) -> String:
	var lines := PackedStringArray()
	var tile_count_args := ', "-num_tiles 2"' if declare_tile_count else ""
	lines.append('const u32 gTilesetTiles_%s[] = INCGFX_U32("%s/tiles.png", ".4bpp.lz"%s);' % [suffix, root, tile_count_args])
	lines.append("const u16 gTilesetPalettes_%s[][16] = {" % suffix)
	for palette_index in 16:
		lines.append('    INCGFX_U16("%s/palettes/%02d.pal", ".gbapal"),' % [root, palette_index])
	lines.append("};")
	return "\n".join(lines)


func _fixture_tile_pixels() -> PackedByteArray:
	var pixels := PackedByteArray()
	for y in 8:
		for x in 16:
			if x < 8:
				pixels.append(0)
			else:
				var local_x := x - 8
				pixels.append(2 if local_x == 7 else 0 if local_x == 6 and y == 7 else 1)
	return pixels


func _fixture_frame_pixels(index: int) -> PackedByteArray:
	var pixels := PackedByteArray()
	for _i in 64:
		pixels.append(index)
	return pixels


func _write_indexed_png(path: String, pixels: PackedByteArray, failures: Array[String]) -> void:
	var image_width := 16 if pixels.size() == 128 else 8
	var image_height := pixels.size() / image_width
	var scanlines := PackedByteArray()
	for y in image_height:
		scanlines.append(0)
		for x in range(0, image_width, 2):
			var first_index := int(pixels[y * image_width + x])
			var second_index := int(pixels[y * image_width + x + 1])
			scanlines.append((first_index << 4) | second_index)
	var palette := PackedByteArray()
	for color_index in 16:
		var shade := 255 - color_index * 17
		palette.append_array(PackedByteArray([shade, shade, shade]))
	var header := PackedByteArray()
	header.append_array(_u32_be(image_width))
	header.append_array(_u32_be(image_height))
	header.append_array(PackedByteArray([4, 3, 0, 0, 0]))
	var png := PackedByteArray([137, 80, 78, 71, 13, 10, 26, 10])
	_append_png_chunk(png, "IHDR", header)
	_append_png_chunk(png, "PLTE", palette)
	_append_png_chunk(png, "IDAT", scanlines.compress(FileAccess.COMPRESSION_DEFLATE))
	_append_png_chunk(png, "IEND", PackedByteArray())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		failures.append("could not write indexed PNG fixture at %s" % path)
		return
	file.store_buffer(png)
	file.close()
	var decoded := Image.new()
	if decoded.load_png_from_buffer(png) != OK or decoded.get_width() != image_width or decoded.get_height() != image_height:
		failures.append("generated indexed PNG fixture is invalid: %s" % path)


func _append_png_chunk(png: PackedByteArray, chunk_name: String, chunk_data: PackedByteArray) -> void:
	var chunk_type := chunk_name.to_ascii_buffer()
	var crc_source := chunk_type.duplicate()
	crc_source.append_array(chunk_data)
	png.append_array(_u32_be(chunk_data.size()))
	png.append_array(chunk_type)
	png.append_array(chunk_data)
	png.append_array(_u32_be(_crc32(crc_source)))


func _crc32(data: PackedByteArray) -> int:
	var crc := 0xFFFFFFFF
	for byte_value in data:
		crc ^= int(byte_value)
		for _bit in 8:
			crc = (crc >> 1) ^ (0xEDB88320 if (crc & 1) != 0 else 0)
	return crc ^ 0xFFFFFFFF


func _u32_be(value: int) -> PackedByteArray:
	return PackedByteArray([(value >> 24) & 0xFF, (value >> 16) & 0xFF, (value >> 8) & 0xFF, value & 0xFF])


func _write_words(path: String, words: Array) -> void:
	var bytes := PackedByteArray()
	for value: Variant in words:
		var word := int(value)
		bytes.append(word & 0xFF)
		bytes.append((word >> 8) & 0xFF)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_buffer(bytes)
		file.close()


func _write_palette_files(directory_path: String, primary: bool) -> void:
	for palette_index in 16:
		var rows := PackedStringArray(["JASC-PAL", "0100", "16"])
		for color_index in 16:
			var channel := 0 if color_index == 0 else palette_index * 8 + color_index
			if primary and palette_index == 0:
				channel = color_index
			rows.append("%d %d %d" % [channel, channel, channel])
		_write_text(directory_path.path_join("%02d.pal" % palette_index), "\n".join(rows) + "\n")


func _write_json(path: String, value: Dictionary) -> void:
	_write_text(path, JSON.stringify(value, "\t"))


func _write_text(path: String, content: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(content)
		file.close()


func _run_importer(project_root: String, importer_path: String, source_root: String, output_root: String) -> Dictionary:
	var child_output: Array[String] = []
	var arguments := PackedStringArray([
		"--headless", "--path", project_root, "--script", importer_path, "--",
		"--source", source_root, "--output", output_root, "--maps", "FixtureMap",
	])
	var exit_code := OS.execute(OS.get_executable_path(), arguments, child_output, true)
	return {"exit_code": exit_code, "output": "\n".join(child_output)}


func _check_valid_output(output_root: String, failures: Array[String]) -> void:
	var report_path := output_root.path_join("import_report.json")
	if not FileAccess.file_exists(report_path):
		failures.append("importer did not write import_report.json")
		return
	var report: Variant = JSON.parse_string(FileAccess.get_file_as_string(report_path))
	if not (report is Dictionary):
		failures.append("import_report.json is not an object")
		return
	if report.get("issues", []).size() != 0:
		failures.append("valid fixture produced importer issues: %s" % JSON.stringify(report.get("issues", [])))
	var bundles: Array = report.get("tilesets", [])
	if bundles.size() != 1:
		failures.append("expected one resolved primary/secondary tileset bundle")
		return
	var bundle: Dictionary = bundles[0]
	if bundle.get("tile_size", 0) != 8 or bundle.get("metatile_size", 0) != 16:
		failures.append("report does not preserve the 8px/16px GBA tile sizes")
	if bundle.get("primary_tile_count", 0) != 2 or bundle.get("secondary_tile_count", 0) != 2:
		failures.append("report did not resolve the declared 8x8 tile counts")
	var metatiles: Array = bundle.get("metatiles", [])
	if metatiles.size() != 2:
		failures.append("expected one primary and one secondary metatile record")
	else:
		var primary_meta: Dictionary = metatiles[0]
		if primary_meta.get("id", -1) != 0 or primary_meta.get("behavior", -1) != 5 or primary_meta.get("layer_type", -1) != 2:
			failures.append("primary metatile attributes were decoded incorrectly")
		if primary_meta.get("behavior_name", "") != "MB_UNUSED_05":
			failures.append("metatile behavior enum should resolve from its real source constant header")
		var entries: Array = primary_meta.get("tile_entries", [])
		if entries.size() != 8:
			failures.append("metatile should retain its eight 8x8 sub-tile entries")
		else:
			if entries[1].get("flip_h", false) != true or entries[1].get("flip_v", false) != false:
				failures.append("horizontal flip bit was not preserved")
			if entries[2].get("flip_v", false) != true:
				failures.append("vertical flip bit was not preserved")
			if entries[4].get("palette", -1) != 1:
				failures.append("palette ID was not preserved from the upper nibble")
			var secondary_meta: Dictionary = metatiles[1]
			var secondary_entries: Array = secondary_meta.get("tile_entries", [])
			if secondary_meta.get("id", -1) != 512 or secondary_entries.is_empty() or secondary_entries[0].get("tile_id", -1) != 513 or secondary_entries[0].get("palette", -1) != 6:
				failures.append("secondary tile and global palette offsets were not preserved")
			elif secondary_entries[7].get("palette", -1) != 14 or secondary_entries[7].get("palette_in_static_engine_range", true):
				failures.append("source-defined palette 14 should be preserved and marked outside the 13 static slots")
	var atlas_files: Dictionary = bundle.get("atlas_files", {})
	for layer_name in ["ground", "behind_entities", "foreground"]:
		var atlas_path := output_root.path_join(String(atlas_files.get(layer_name, "")))
		if not FileAccess.file_exists(atlas_path):
			failures.append("missing %s atlas PNG" % layer_name)
		else:
			var atlas_image := Image.new()
			if atlas_image.load(atlas_path) != OK or atlas_image.get_width() != 256 or atlas_image.get_height() != 1024:
				failures.append("%s atlas did not preserve the 1024 GBA metatile ID grid" % layer_name)
			elif layer_name == "ground":
				var palette_zero_color := atlas_image.get_pixel(0, 0)
				var flipped_color := atlas_image.get_pixel(8, 0)
				if not is_equal_approx(palette_zero_color.r, 1.0 / 255.0) or not is_equal_approx(flipped_color.r, 2.0 / 255.0):
					failures.append("ground atlas did not decode palette pixels and horizontal flip bits")
			elif layer_name == "foreground":
				var upper_palette_color := atlas_image.get_pixel(0, 0)
				var transparent_pixel := atlas_image.get_pixel(6, 7)
				if not is_equal_approx(upper_palette_color.r, 9.0 / 255.0) or transparent_pixel.a > 0.01:
					failures.append("foreground atlas did not use the selected palette or index-0 transparency")
	var tile_set_path := output_root.path_join(String(bundle.get("tile_set", "")))
	if not FileAccess.file_exists(tile_set_path):
		failures.append("importer did not write a reusable Godot TileSet resource")
	else:
		var resource_path := ProjectSettings.localize_path(tile_set_path)
		var loaded_resource := ResourceLoader.load(resource_path)
		if not loaded_resource is TileSet:
			failures.append("exported TileSet resource could not be loaded by Godot")
		elif loaded_resource.tile_size != Vector2i(16, 16) or loaded_resource.get_source_count() != 3:
			failures.append("exported TileSet did not preserve its 16px atlas and three logical sources")
	var animations: Array = bundle.get("animations", [])
	var water_animation: Dictionary = {}
	for animation: Variant in animations:
		if animation is Dictionary and animation.get("name", "") == "water":
			water_animation = animation
			break
	if water_animation.is_empty():
		failures.append("importer omitted the source water animation group")
	else:
		var frames: Array = water_animation.get("frames", [])
		if frames.size() != 2 or frames[0].get("index", -1) != 0 or frames[1].get("index", -1) != 1:
			failures.append("animation frames were not sorted by numeric frame index")
		elif not FileAccess.file_exists(output_root.path_join(String(frames[0].get("output", "")))) or not FileAccess.file_exists(output_root.path_join(String(frames[1].get("output", "")))):
			failures.append("ordered animation frame files were not exported")
		var sequence: Array = water_animation.get("frame_sequence", [])
		var expected_sequence := sequence.size() == 3 and int(sequence[0]) == 0 and int(sequence[1]) == 1 and int(sequence[2]) == 0
		if not expected_sequence or int(water_animation.get("frame_duration_frames", 0)) != 16 or int(water_animation.get("phase_offset_frames", -1)) != 1:
			failures.append("animation playback sequence and frame timing should be parsed from tileset_anims.c")
		if water_animation.get("tile_start", -1) != 432 or water_animation.get("tile_count", -1) != 2:
			failures.append("animation frame tile range should match the source VRAM upload function")


func _check_issue(output_root: String, required_fragment: String, failures: Array[String]) -> void:
	var report_path := output_root.path_join("import_report.json")
	if not FileAccess.file_exists(report_path):
		failures.append("failed import did not write its diagnostic report")
		return
	var report: Variant = JSON.parse_string(FileAccess.get_file_as_string(report_path))
	if not (report is Dictionary) or report.get("issues", []).is_empty():
		failures.append("failed import report has no issue records")
		return
	var found := false
	for issue: Variant in report.get("issues", []):
		if String(issue).to_lower().contains(required_fragment):
			found = true
			break
	if not found:
		failures.append("failed import report did not identify the %s problem" % required_fragment)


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

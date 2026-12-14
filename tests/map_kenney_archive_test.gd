extends SceneTree
## Confirms old Kenney map assets remain archived and outside the runtime resource tree.

const ARCHIVE_ROOT := "res://美术资源归档/旧Kenney地图资源"
const ARCHIVED_FILES := [
	"assets/maps/tilesets/town_16.tres",
	"assets/maps/tilesets/来源.md",
	"assets/maps/tilesets/kenney-tiny-town/License.txt",
	"assets/maps/tilesets/kenney-tiny-farm/License.txt",
	"assets/maps/littleroot-preview.png",
	"previews/tileset-preview.png",
	"scenes/story/littleroot.gd",
	"scripts/tools/build_town_tileset.gd",
	"tests/town_tiles_smoke.gd",
]
const ABSENT_RUNTIME_FILES := [
	"res://assets/maps/tilesets/town_16.tres",
	"res://assets/maps/littleroot-preview.png",
	"res://scenes/story/littleroot.gd",
	"res://scenes/story/route101.gd",
	"res://scripts/tools/build_town_tileset.gd",
]


func _initialize() -> void:
	var failures: Array[String] = []
	if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(ARCHIVE_ROOT)):
		failures.append("Kenney archive directory is missing")
	if not FileAccess.file_exists(ARCHIVE_ROOT.path_join(".gdignore")):
		failures.append("Godot should ignore the historical archive during resource import")
	for relative_path: String in ARCHIVED_FILES:
		if not FileAccess.file_exists(ARCHIVE_ROOT.path_join(relative_path)):
			failures.append("archived Kenney file is missing: %s" % relative_path)
	for runtime_path: String in ABSENT_RUNTIME_FILES:
		if FileAccess.file_exists(runtime_path):
			failures.append("legacy Kenney runtime path still exists: %s" % runtime_path)
	if failures.is_empty():
		print("Kenney archive checks passed (licenses retained, runtime paths removed).")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)

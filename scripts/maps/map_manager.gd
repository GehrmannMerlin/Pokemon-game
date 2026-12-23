class_name MapManager
extends Node2D
## Owns map loading, seamless edge links, warp history, player placement and camera tracking.

signal map_changed(map_id: StringName, map_data: Dictionary)
signal transition_started(from_map: StringName, to_map: StringName)
signal transition_finished(map_id: StringName)
signal home_requested
signal item_acquired(item_id: StringName, item_data: Dictionary)
signal encounter_zone_entered(map_id: StringName, zone_id: StringName, encounter_data: Dictionary)
signal story_triggered(map_id: StringName, trigger_id: StringName, payload: Dictionary)

const MapCatalog := preload("res://scripts/maps/map_catalog.gd")
const PlayerSaveService = preload("res://scripts/save/player_save_service.gd")
const DataMap := preload("res://scenes/story/data_map.gd")
const GridActor := preload("res://scenes/story/grid_actor.gd")
const TownView := preload("res://scenes/story/sunlit_town.gd")
const RouteView := preload("res://scenes/story/route_01.gd")
const OldaleView := preload("res://scenes/story/oldale_town.gd")
const OldaleInterior := preload("res://scenes/story/oldale_interior.gd")
const EARLY_ROUTE_VIEW := "res://scenes/story/early_route.gd"
const PETALBURG_VIEW := "res://scenes/story/petalburg_city.gd"
const PETALBURG_INTERIOR := "res://scenes/story/petalburg_interior.gd"
const ROUTE_104_VIEW := "res://scenes/story/route_104_view.gd"
const ROUTE_104_INTERIOR := "res://scenes/story/route_104_interior.gd"
const WOODS_VIEW := "res://scenes/story/woods_3d_view.gd"
const RUSTBORO_VIEW := "res://scenes/story/rustboro_city.gd"
const RUSTBORO_ROOMS := "res://scenes/story/rustboro_rooms.gd"
const RUSTBORO_INSTITUTIONS := "res://scenes/story/rustboro_institutions.gd"
const RUSTURF_VIEW := "res://scenes/story/rusturf_view.gd"
const ROUTE_116_INTERIOR := "res://scenes/story/route_116_interior.gd"
const DAYCARE_INTERIOR := "res://scenes/story/daycare_interior.gd"
const VERDANTURF_ROOMS := "res://scenes/story/verdanturf_rooms.gd"
const TENT_ROOM_PREVIEWS := [&"verdanturf_battle_tent_corridor", &"verdanturf_battle_tent_room"]
const TENT_PREVIEW_VIEW := "res://scenes/story/verdanturf_tent_rooms.gd"
const ROUTE_109_INTERIOR := "res://scenes/story/route_109_interior.gd"
const ROUTE_111_INTERIOR := "res://scenes/story/route_111_interior.gd"
const SLATEPORT_ROOMS := "res://scenes/story/slateport_interior.gd"
const MAUVILLE_ROOMS := "res://scenes/story/mauville_interior.gd"
# map ID -> renderer and link slot on the one continuous overworld stage
const EASTERN_OUTDOORS := {
	&"route_115": ["res://scenes/story/route_115_view.gd", &"linked_route_115"],
	&"route_116": ["res://scenes/story/route_116_view.gd", &"linked_route_116"],
	&"verdanturf_town": ["res://scenes/story/verdanturf_town.gd", &"linked_verdanturf"],
	&"route_117": ["res://scenes/story/route_117.gd", &"linked_route_117"],
	&"mauville_city": ["res://scenes/story/mauville_city.gd", &"linked_mauville"],
	&"route_118": ["res://scenes/story/route_118_view.gd", &"linked_route_118"],
	&"route_109_beach": ["res://scenes/story/route_109_view.gd", &"linked_route_109"],
	&"route_110": ["res://scenes/story/route_110_view.gd", &"linked_route_110"],
	&"route_111_south": ["res://scenes/story/route_111_view.gd", &"linked_route_111"],
	&"slateport_city": ["res://scenes/story/slateport_city.gd", &"linked_slateport"],
}
const VERDANTURF_INTERIORS := [&"verdanturf_battle_tent_lobby", &"verdanturf_center", &"verdanturf_center_2f",
	&"verdanturf_wanda_house", &"verdanturf_friendship_house", &"verdanturf_house", &"verdanturf_mart"]
const MAUVILLE_INTERIORS := [&"mauville_center", &"mauville_center_2f", &"mauville_house_1", &"mauville_house_2",
	&"mauville_mart", &"mauville_bike_shop", &"mauville_game_corner", &"mauville_gym"]
const SLATEPORT_INTERIORS := [&"slateport_center", &"slateport_center_2f", &"slateport_mart",
	&"slateport_house", &"slateport_name_rater", &"slateport_fan_club", &"slateport_battle_tent_lobby",
	&"slateport_museum_1f", &"slateport_museum_2f", &"slateport_shipyard_1f", &"slateport_shipyard_2f",
	&"slateport_harbor", &"route_110_cycling_north", &"route_110_cycling_south"]
const STORY_OUTDOORS := [&"starter_town", &"route_01", &"market_town", &"route_102", &"route_103", &"petalburg_city",
	&"route_104", &"rustboro_city"]
const RUSTBORO_PUBLIC := [&"rustboro_school", &"rustboro_gym", &"rustboro_devon_1f", &"rustboro_devon_2f", &"rustboro_devon_3f"]
const RUSTBORO_PRIVATE := [&"rustboro_house_1", &"rustboro_house_2", &"rustboro_house_3", &"rustboro_cutters_house",
	&"rustboro_flat_1_1f", &"rustboro_flat_1_2f", &"rustboro_flat_2_1f", &"rustboro_flat_2_2f", &"rustboro_flat_2_3f",
	&"rustboro_mart", &"rustboro_center", &"rustboro_center_2f"]
const PETALBURG_INTERIORS := [&"petalburg_house_1", &"petalburg_house_2", &"petalburg_wally_house",
	&"petalburg_center", &"petalburg_center_2f", &"petalburg_mart", &"petalburg_gym"]
const OLDALE_INTERIORS := [&"oldale_house_1", &"oldale_house_2", &"center", &"oldale_center_2f", &"mart"]
const TownHud := preload("res://scenes/story/town_hud.gd")
const MapEvents := preload("res://scripts/maps/map_events.gd")
const MapDebugOverlay := preload("res://scenes/story/map_debug_overlay.gd")
const DIRECTIONS := {
	Vector2i.UP: "up",
	Vector2i.DOWN: "down",
	Vector2i.LEFT: "left",
	Vector2i.RIGHT: "right",
}

const CAMERA_ZOOM := 3.0
const HOENN_REGION_TOWNS := [
	{"name": "秋叶镇", "region_cell": Vector2(3, 0), "map_id": &"", "spawn_id": &""},
	{"name": "茵郁市", "region_cell": Vector2(12, 0), "map_id": &"", "spawn_id": &""},
	{"name": "釜炎镇", "region_cell": Vector2(5, 3), "map_id": &"", "spawn_id": &""},
	{"name": "水静市", "region_cell": Vector2(18.5, 3), "map_id": &"", "spawn_id": &""},
	{"name": "卡那兹市", "region_cell": Vector2(0, 5.5), "map_id": &"rustboro_city", "spawn_id": &"validation_spawn"},
	{"name": "绿岭市", "region_cell": Vector2(24.5, 5), "map_id": &"", "spawn_id": &""},
	{"name": "哈吉镇", "region_cell": Vector2(4, 6), "map_id": &"verdanturf_town", "spawn_id": &"validation_spawn"},
	{"name": "紫堇市", "region_cell": Vector2(8.5, 6), "map_id": &"mauville_city", "spawn_id": &"validation_spawn"},
	{"name": "琉璃市", "region_cell": Vector2(21, 7), "map_id": &"", "spawn_id": &""},
	{"name": "彩幽市", "region_cell": Vector2(27, 8.5), "map_id": &"", "spawn_id": &""},
	{"name": "橙华市", "region_cell": Vector2(1, 9), "map_id": &"petalburg_city", "spawn_id": &"from_route"},
	{"name": "古玫镇", "region_cell": Vector2(4, 9), "map_id": &"market_town", "spawn_id": &"from_route"},
	{"name": "暮水镇", "region_cell": Vector2(17, 10), "map_id": &"", "spawn_id": &""},
	{"name": "凯那市", "region_cell": Vector2(8, 10.5), "map_id": &"slateport_city", "spawn_id": &"from_route_110"},
	{"name": "未白镇", "region_cell": Vector2(4, 11), "map_id": &"starter_town", "spawn_id": &"town_arrival"},
	{"name": "武斗镇", "region_cell": Vector2(2, 14), "map_id": &"", "spawn_id": &""},
]
var _views: Dictionary[StringName, DataMap] = {}
var hero_id: StringName = &"male"
var trainer_name := ""
var current_map_id: StringName = &""
var current_map_data: Dictionary = {}
var current_map_view: Node2D
var player: GridActor
var _hud_layer: CanvasLayer
var _hud: TownHud
var _items: Array[String] = []
const CHECKPOINT := "user://town_position.cfg"
var _map_backdrop_layer: CanvasLayer
const MapDialogue = preload("res://scenes/story/map_dialogue.gd")
var _dialogue_layer: MapDialogue
var _event_runtime: MapEvents
var _debug_overlay: Node2D
var _character_index: Dictionary = {}
var _return_stack: Array[Dictionary] = []
var _transitioning := false
var _story_slot_id := ""
var _story_service: RefCounted
var _story_time_base := 0.0
var _story_clock_ms := 0
var _story_flags: Dictionary = {}
var _debug_enabled := false
var _debug_layer_index := -1


var _town_scene: CanvasLayer
var _parked_outdoors: TownView
var _view_hold_layer: CanvasLayer
var _view_hold_rect: TextureRect
var _view_hold_generation := 0
var _frame_rendered := false

func _sync_town(id: StringName, _data: Dictionary) -> void:
	var old_view := _town_scene
	if DisplayServer.get_name() == "headless":
		if is_instance_valid(old_view):
			remove_child(old_view)
			old_view.queue_free()
		_town_scene = null
		_sync_tile_presentation()
		return
	var new_view: CanvasLayer
	if id == &"lab":
		new_view = preload("res://scenes/story/lab_interior.gd").new()
	elif id in [&"player_home", &"may_house", &"player_home_2f", &"may_house_2f"]:
		new_view = preload("res://scenes/story/home_interior.gd").new()
	elif id in OLDALE_INTERIORS:
		new_view = OldaleInterior.new()
	elif id in PETALBURG_INTERIORS:
		new_view = _new_visual_view(PETALBURG_INTERIOR)
	elif id in RUSTBORO_PUBLIC:
		new_view = _new_visual_view(RUSTBORO_INSTITUTIONS)
	elif id in RUSTBORO_PRIVATE:
		new_view = _new_visual_view(RUSTBORO_ROOMS)
	elif id in [&"route_104_briney_house", &"route_104_flower_shop"]:
		new_view = _new_visual_view(ROUTE_104_INTERIOR)
	elif id == &"forest_or_cave":
		new_view = _new_visual_view(WOODS_VIEW)
	elif id == &"rusturf_tunnel":
		new_view = _optional_visual_view(RUSTURF_VIEW)
	elif id == &"route_116_rest_house":
		new_view = _optional_visual_view(ROUTE_116_INTERIOR)
	elif id == &"route_117_daycare":
		new_view = _optional_visual_view(DAYCARE_INTERIOR)
	elif id in VERDANTURF_INTERIORS:
		new_view = _optional_visual_view(VERDANTURF_ROOMS)
	elif id in TENT_ROOM_PREVIEWS:
		new_view = _optional_visual_view(TENT_PREVIEW_VIEW)
	elif id in MAUVILLE_INTERIORS:
		new_view = _optional_visual_view(MAUVILLE_ROOMS)
	elif id == &"route_109_seashore_house":
		new_view = _optional_visual_view(ROUTE_109_INTERIOR)
	elif String(id).begins_with("trainer_hill_"):
		new_view = _optional_visual_view("res://scenes/story/trainer_hill_interior.gd")
	elif id == &"route_111_winstrate_house":
		new_view = _optional_visual_view(ROUTE_111_INTERIOR)
	elif id in SLATEPORT_INTERIORS:
		new_view = _optional_visual_view(SLATEPORT_ROOMS)
	elif old_view is TownView and old_view.linked_route != null and old_view.presents_map(id):
		# A live edge step retains the viewport, camera and actor proxy.
		# A direct teleport (F5) only replaces the player, not the scenery.
		if not old_view.actors.has(player):
			old_view.park_outdoors()
			old_view.resume_outdoors()
			_sync_tile_presentation()
		return
	elif is_instance_valid(_parked_outdoors) and _parked_outdoors.presents_map(id):
		new_view = _parked_outdoors
		_parked_outdoors = null
	elif id in STORY_OUTDOORS or (EASTERN_OUTDOORS.has(id) and ResourceLoader.exists(EASTERN_OUTDOORS[id][0])):
		# A door warp deliberately gets a separate indoor camera/rig.
		# If optional art isn't installed, keep the DataMap fallback.
		if _views.has(&"starter_town") and _views.has(&"route_01"):
			new_view = TownView.new()
			new_view.town = _views[&"starter_town"]
			new_view.linked_route = RouteView.new()
			new_view.linked_route.town = _views[&"route_01"]
			if _views.has(&"market_town"):
				new_view.linked_oldale = OldaleView.new()
				new_view.linked_oldale.town = _views[&"market_town"]
				new_view.linked_route.clip_north = true
				new_view.linked_oldale.clip_north = _views.has(&"route_103")
				new_view.linked_oldale.clip_west = _views.has(&"route_102")
			if _views.has(&"route_102"):
				new_view.linked_route_102 = _new_visual_view(EARLY_ROUTE_VIEW)
				new_view.linked_route_102.town = _views[&"route_102"]
			if _views.has(&"route_103"):
				new_view.linked_route_103 = _new_visual_view(EARLY_ROUTE_VIEW)
				new_view.linked_route_103.town = _views[&"route_103"]
			if _views.has(&"petalburg_city"):
				new_view.linked_petalburg = _new_visual_view(PETALBURG_VIEW)
				new_view.linked_petalburg.town = _views[&"petalburg_city"]
				new_view.linked_petalburg.clip_west = _views.has(&"route_104")
			if _views.has(&"route_104"):
				new_view.linked_route_104 = _new_visual_view(ROUTE_104_VIEW)
				new_view.linked_route_104.town = _views[&"route_104"]
			if _views.has(&"rustboro_city"):
				new_view.linked_rustboro = _new_visual_view(RUSTBORO_VIEW)
				new_view.linked_rustboro.town = _views[&"rustboro_city"]
			for id_east: StringName in EASTERN_OUTDOORS:
				var entry: Array = EASTERN_OUTDOORS[id_east]
				var neighbor := _optional_visual_view(entry[0]) if _views.has(id_east) else null
				if neighbor != null:
					neighbor.town = _views[id_east]
					new_view.set(entry[1],neighbor)
			if new_view.linked_rustboro != null and new_view.linked_route_115 != null:
				new_view.linked_rustboro.clip_north = true
			if new_view.linked_mauville != null and new_view.linked_route_118 != null:
				new_view.linked_mauville.clip_east = true
			if new_view.linked_mauville != null and new_view.linked_route_111 != null:
				new_view.linked_mauville.clip_north = true
			if new_view.linked_slateport != null and new_view.linked_route_109 != null:
				new_view.linked_slateport.clip_south = true
			if new_view.linked_route_110 != null:
				# Route 103 borders Route 110 visually but is not a walkable
				# connection here. Trim only its decorative eastern spill.
				if new_view.linked_route_103 != null:
					new_view.linked_route_103.clip_east_apron = true
				if new_view.linked_mauville != null:
					new_view.linked_mauville.clip_south = true
				if new_view.linked_slateport != null:
					new_view.linked_slateport.clip_north = true
			if new_view.linked_rustboro != null and new_view.linked_route_116 != null:
				var offset: Vector2 = (new_view.linked_route_116.town.position - new_view.linked_rustboro.town.position) / DataMap.CELL_SIZE
				var rows: int = new_view.linked_route_116.town.map_size_pixels.y / DataMap.CELL_SIZE
				new_view.linked_rustboro.clip_east_rows = Vector2i(int(offset.y), int(offset.y) + rows)
		elif EASTERN_OUTDOORS.has(id):
			new_view = _optional_visual_view(EASTERN_OUTDOORS[id][0])
		else:
			match id:
				&"market_town": new_view = OldaleView.new()
				&"route_01": new_view = RouteView.new()
				&"route_102", &"route_103": new_view = _new_visual_view(EARLY_ROUTE_VIEW)
				&"petalburg_city": new_view = _new_visual_view(PETALBURG_VIEW)
				&"route_104": new_view = _new_visual_view(ROUTE_104_VIEW)
				&"rustboro_city": new_view = _new_visual_view(RUSTBORO_VIEW)
				_: new_view = TownView.new()
	var hold_image: Image
	if _frame_rendered and is_visible_in_tree() and (is_instance_valid(old_view) or new_view != null):
		# A newly attached SubViewport needs one rendered frame. Hold the last
		# presented frame across the hand-off so the native 2D map never flashes.
		var frame := get_viewport().get_texture().get_image()
		if frame != null and not frame.is_empty():
			hold_image = frame
	if is_instance_valid(old_view):
		if old_view is TownView and old_view.linked_route != null:
			# One dormant outdoor stage per story; interiors are still transient.
			if is_instance_valid(_parked_outdoors) and _parked_outdoors != old_view:
				_parked_outdoors.queue_free()
			old_view.park_outdoors()
			_parked_outdoors = old_view
		else:
			remove_child(old_view)
			old_view.queue_free()
	_town_scene = new_view
	if new_view != null:
		if new_view.get_parent() == self:
			new_view.resume_outdoors()
		else:
			add_child(new_view)
	_sync_tile_presentation()
	if hold_image != null:
		_hold_view_frame(hold_image)


func _sync_tile_presentation() -> void:
	# Native TileMap layers are a debugger and a genuine missing-art fallback.
	var show_tiles := _debug_enabled or (DisplayServer.get_name() != "headless" and not is_instance_valid(_town_scene))
	for view: DataMap in _views.values():
		view.render_tiles = show_tiles


# Load the additional art scripts on demand. The logic-only server never
# needs their shaders/meshes, and avoids cross-preloading sibling renderers.
func _new_visual_view(path: String) -> CanvasLayer:
	var script := load(path) as Script
	return script.new() as CanvasLayer


func _optional_visual_view(path: String) -> CanvasLayer:
	if not ResourceLoader.exists(path):
		return null
	var script := load(path) as Script
	return script.new() as CanvasLayer if script != null and script.can_instantiate() else null


func _process(_delta: float) -> void:
	_frame_rendered = true

func _hold_view_frame(image: Image) -> void:
	_view_hold_generation += 1
	var generation := _view_hold_generation
	if _view_hold_layer == null:
		_view_hold_layer = CanvasLayer.new()
		_view_hold_layer.name = "MapViewHold"
		_view_hold_layer.layer = 5
		add_child(_view_hold_layer)
		_view_hold_rect = TextureRect.new()
		_view_hold_rect.name = "Frame"
		_view_hold_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_view_hold_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_view_hold_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_view_hold_rect.stretch_mode = TextureRect.STRETCH_SCALE
		_view_hold_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_view_hold_layer.add_child(_view_hold_rect)
	_view_hold_rect.texture = ImageTexture.create_from_image(image)
	_view_hold_layer.visible = true
	await get_tree().process_frame
	if generation != _view_hold_generation:
		return
	_view_hold_layer.visible = false
	_view_hold_rect.texture = null

func _ready() -> void:
	map_changed.connect(_sync_town)
	_ensure_map_backdrop()


func configure_story(slot_id: String, save_service: RefCounted, progress: Dictionary = {}) -> void:
	_story_slot_id = slot_id
	_story_service = save_service
	_story_time_base = float(progress.get("game_time", 0.0))
	_story_clock_ms = Time.get_ticks_msec()
	_story_flags = (progress.get("flags", {}) as Dictionary).duplicate(true) if progress.get("flags", {}) is Dictionary else {}
	_return_stack = PlayerSaveService.decode_return_stack(progress)


func has_story_slot() -> bool:
	return not _story_slot_id.is_empty() and _story_service != null


func story_slot_id() -> String:
	return _story_slot_id


func story_total_time() -> float:
	return _story_time_base + float(Time.get_ticks_msec() - _story_clock_ms) / 1000.0


func current_story_progress() -> Dictionary:
	if player == null:
		return {}
	return PlayerSaveService.encode_progress(String(current_map_id), player.cell, player.facing,
		_return_stack, story_total_time(), _story_flags)


func configure_player(player_hero_id: StringName, player_name: String) -> void:
	hero_id = player_hero_id
	trainer_name = player_name
	if _hud != null:
		_hud.queue_free()
		_hud = null
		_build_hud()


func open_map(map_id: StringName, spawn_id: StringName = &"", facing: Vector2i = Vector2i.DOWN,
		stage_start := false) -> bool:
	var map_data := MapCatalog.load_map(map_id)
	if map_data.is_empty():
		return false
	var spawn_cell := _resolve_spawn_cell(map_data, spawn_id)
	if spawn_cell.x < 0:
		push_warning("Map %s has no legal spawn matching %s" % [map_id, spawn_id])
		return false
	return await _open_map_data(map_data, spawn_cell, facing, stage_start)


func open_map_at_cell(map_id: StringName, spawn_cell: Vector2i, facing: Vector2i = Vector2i.DOWN) -> bool:
	var map_data := MapCatalog.load_map(map_id)
	if map_data.is_empty() or not is_legal_spawn(map_data, spawn_cell):
		return false
	return await _open_map_data(map_data, spawn_cell, facing)


func transition_to_warp(warp_event: Dictionary) -> bool:
	if _transitioning or player == null:
		return false
	var target_id := _resolve_map_id(String(warp_event.get("target_map", "")))
	if target_id.is_empty():
		push_error("Warp references unknown map %s" % warp_event.get("target_map", ""))
		return false
	var target_data := MapCatalog.load_map(target_id)
	if target_data.is_empty():
		return false
	var target_warp_id := StringName(warp_event.get("target_warp_id", ""))
	var destination := find_warp_spawn(target_data, target_warp_id)
	var has_reciprocal_warp := not destination.is_empty()
	if not has_reciprocal_warp:
		var spawn := _resolve_spawn_cell(target_data, target_warp_id)
		if spawn.x < 0:
			push_error("Warp destination %s is missing in %s" % [target_warp_id, target_id])
			return false
		destination = {"cell": spawn, "facing": Vector2i.DOWN}
	if not is_legal_spawn(target_data, destination["cell"]):
		return false
	if not has_reciprocal_warp:
		_push_return_point()
	var arrived: bool = await _open_map_data(target_data, destination["cell"], destination["facing"])
	if arrived:
		Sfx.play(self, Sfx.WARP_IN, -12.0)
	return arrived


func return_to_previous_map() -> bool:
	if _transitioning or _return_stack.is_empty():
		return false
	var previous: Dictionary = _return_stack.pop_back()
	return await open_map_at_cell(previous["map_id"], previous["cell"], previous["facing"])


func get_current_cell() -> Vector2i:
	return player.cell if player != null else Vector2i(-1, -1)


func get_map_dimensions() -> Vector2i:
	return Vector2i(int(current_map_data.get("width", 0)), int(current_map_data.get("height", 0)))


func is_transitioning() -> bool:
	return _transitioning


func is_debug_enabled() -> bool:
	return _debug_enabled


func debug_layer_view() -> String:
	if current_map_view == null or _debug_layer_index < 0:
		return "All"
	var layers: PackedStringArray = current_map_view.get_layer_names()
	return String(layers[_debug_layer_index]) if _debug_layer_index < layers.size() else "All"


func toggle_debug_view() -> bool:
	_debug_enabled = not _debug_enabled
	if not _debug_enabled and _debug_layer_index >= 0:
		_debug_layer_index = -1
		_apply_debug_layer_visibility()
	_sync_tile_presentation()
	if _debug_overlay != null and is_instance_valid(_debug_overlay):
		_debug_overlay.call("set_debug_visible", _debug_enabled)
	return _debug_enabled


func cycle_debug_layer() -> String:
	if not _debug_enabled or current_map_view == null:
		return debug_layer_view()
	var layers: PackedStringArray = current_map_view.get_layer_names()
	_debug_layer_index += 1
	if _debug_layer_index >= layers.size():
		_debug_layer_index = -1
	_apply_debug_layer_visibility()
	var view := debug_layer_view()
	if _debug_overlay != null and is_instance_valid(_debug_overlay):
		_debug_overlay.call("set_layer_view", view)
	return view


func _physics_process(_delta: float) -> void:
	if (_hud != null and _hud.expanded) or (_dialogue_layer != null and _dialogue_layer.visible):
		return
	if _transitioning or player == null or player.is_moving:
		return
	var axes := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var direction := _direction_from_axes(axes)
	if is_instance_valid(_town_scene) and _town_scene.has_method("hold_pose") and _town_scene.hold_pose(direction):
		return
	if direction != Vector2i.ZERO:
		player.try_move(direction, Input.is_physical_key_pressed(KEY_SHIFT))


func _unhandled_input(event: InputEvent) -> void:
	if (_hud != null and _hud.expanded) or (_dialogue_layer != null and _dialogue_layer.visible):
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_F3:
		toggle_debug_view()
		get_viewport().set_input_as_handled()
		return
	if _debug_enabled and event.keycode == KEY_F4:
		cycle_debug_layer()
		get_viewport().set_input_as_handled()
		return
	if _debug_enabled and event.keycode == KEY_F5:
		_cycle_debug_map()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("map_interact") and _event_runtime != null:
		if _event_runtime.interact():
			Sfx.play(self, Sfx.SELECT)
		get_viewport().set_input_as_handled()


func _direction_from_axes(axes: Vector2) -> Vector2i:
	if axes.is_zero_approx():
		return Vector2i.ZERO
	if absf(axes.x) >= absf(axes.y):
		return Vector2i(int(signf(axes.x)), 0)
	return Vector2i(0, int(signf(axes.y)))


func _open_map_data(map_data: Dictionary, spawn_cell: Vector2i, facing: Vector2i, stage_start := false) -> bool:
	if _transitioning or not is_legal_spawn(map_data, spawn_cell):
		return false
	_transitioning = true
	var target_id := StringName(map_data.get("id", ""))
	transition_started.emit(current_map_id, target_id)
	var map_view: DataMap = _views.get(target_id)
	if map_view == null:
		map_view = DataMap.new()
		map_view.name = "Map_%s" % target_id
		map_view.build(map_data, true)
		if not map_view.is_built():
			map_view.free()
			_transitioning = false
			return false
		_register_view(map_view)
	var next_player := GridActor.new()
	next_player.name = "Player"
	if not next_player.configure(map_data, spawn_cell, facing, hero_id):
		next_player.free()
		_transitioning = false
		return false
	# Commit only once the new view and spawn are ready. No empty frame on warps.
	_unload_current_map()
	current_map_data = map_data
	current_map_view = map_view
	player = next_player
	player.map_edge_requested.connect(_on_map_edge_requested)
	player.blocked_cell_attempted.connect(_on_player_blocked_cell_attempted)
	if not player.move_started.is_connected(_on_player_move_started):
		player.move_started.connect(_on_player_move_started)
	map_view.entities.add_child(player)
	await _show_connected_region(map_view, stage_start)
	current_map_id = target_id
	_setup_map_events(map_data)
	_configure_camera(player)
	_build_hud()
	_debug_layer_index = -1
	_debug_overlay = MapDebugOverlay.new()
	map_view.add_child(_debug_overlay)
	_debug_overlay.call("configure", map_data, player)
	_debug_overlay.call("set_debug_visible", _debug_enabled)
	_apply_debug_layer_visibility()
	map_changed.emit(current_map_id, current_map_data)
	if stage_start and is_instance_valid(_town_scene):
		# The first draw makes the new SubViewport visible, the next presents
		# its scene. A resized render target needs the same warm-up again.
		var window := get_window()
		var size := window.size
		var draws := 0
		while draws < 2:
			await RenderingServer.frame_post_draw
			if window.mode == Window.MODE_MINIMIZED or size != window.size:
				size = window.size
				draws = 0
			else:
				draws += 1
	_transitioning = false
	transition_finished.emit(current_map_id)
	return true


func _on_map_edge_requested(direction: Vector2i, source_cell: Vector2i) -> void:
	if _transitioning or not DIRECTIONS.has(direction):
		return
	for edge: Dictionary in current_map_data.get("connections", []):
		if edge.direction != DIRECTIONS[direction]:
			continue
		var next: DataMap = _views.get(StringName(edge.map))
		if next == null:
			return
		var size := next.map_size_pixels / DataMap.CELL_SIZE
		var landing := connection_target_cell(edge.direction, source_cell, size, int(edge.offset))
		# A blocked tile across the seam is a wall, never a sideways teleport.
		if not is_legal_spawn(next.map_data, landing):
			return
		for npc in next.entities.get_children():
			if npc is GridActor and npc.occupies_cell(landing):
				return
		_transitioning = true
		transition_started.emit(current_map_id, next.map_id)
		player.move_finished.connect(_finish_edge_step.bind(next, landing), CONNECT_ONE_SHOT)
		player.begin_edge_step()
		return


func _finish_edge_step(_from: Vector2i, _to: Vector2i, next: DataMap, landing: Vector2i) -> void:
	current_map_view = next
	current_map_id = next.map_id
	current_map_data = next.map_data
	player.reparent(next.entities, true)
	player.set_map_data(current_map_data)
	player.snap_to_cell(landing, player.facing)
	_event_runtime.configure(current_map_data, player, self)
	_hud.set("title", String(current_map_data.name))
	_debug_overlay.reparent(next, false)
	_debug_overlay.configure(current_map_data, player)
	var camera := player.get_node("MapCamera") as Camera2D
	camera.make_current()
	camera.force_update_scroll()
	_transitioning = false
	map_changed.emit(current_map_id, current_map_data)
	transition_finished.emit(current_map_id)


func _on_player_cell_entered(map_cell: Vector2i, _terrain: Dictionary) -> void:
	if not _transitioning and _event_runtime != null:
		_event_runtime.handle_cell_entered(map_cell, _terrain)


func _on_player_blocked_cell_attempted(map_cell: Vector2i, _terrain: Dictionary) -> void:
	if _transitioning or _event_runtime == null:
		return
	# 门口触发格也走「阻挡行走」这条路径：走过去是开门，不是撞墙。
	if is_instance_valid(_town_scene) and _town_scene.has_method("try_rest") and _town_scene.try_rest(map_cell):
		return
	if not _event_runtime.try_warp_at_cell(map_cell):
		Sfx.play(self, Sfx.WALL_HIT, -14.0)


## 跳下台阶（GridActor 的 jump 行为）播原作 SE_LEDGE，归档为 field/se_jump。
func _on_player_move_started(_from_cell: Vector2i, _to_cell: Vector2i, is_jump: bool) -> void:
	if is_jump:
		Sfx.play(self, Sfx.JUMP, -10.0)


func _configure_camera(actor: GridActor) -> void:
	var camera := Camera2D.new()
	camera.name = "MapCamera"
	camera.limit_enabled = false
	camera.zoom = Vector2.ONE * CAMERA_ZOOM
	camera.position_smoothing_enabled = false
	actor.add_child(camera)
	camera.make_current()
	camera.force_update_scroll()


func _build_hud() -> void:
	if current_map_view == null or not is_instance_valid(current_map_view):
		return
	if _hud_layer != null:
		_hud_layer.queue_free()
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "MapHudLayer"
	_hud_layer.layer = 10
	add_child(_hud_layer)
	var hud := TownHud.new()
	hud.entry_selected.connect(_open_menu_entry)
	hud.destination_selected.connect(_on_region_map_destination_selected)
	hud.set("title", String(current_map_data.get("name", current_map_id)))
	hud.set("trainer_name", trainer_name)
	hud.connect("home_requested", Callable(self, "_on_home_requested"))
	_hud_layer.add_child(hud)
	_hud = hud


func _open_menu_entry(index: int) -> void:
	if _transitioning or player == null:
		return
	match index:
		0:
			_hud.show_dex()
		1:
			_hud.show_region_map(current_map_id, String(current_map_data.get("name", _hud.title)), _hoenn_region_locations())
		2:
			_hud.show_page(index, "背包是空的" if _items.is_empty() else "、".join(_items))
		3:
			_hud.show_page(index, "%s\n%s" % [trainer_name if trainer_name else "未命名训练家", _hud.title])
		4:
			var page := _hud.show_page(index, "游戏音量")
			var slider := HSlider.new()
			_hud.style_volume(slider)
			slider.value = 100 * db_to_linear(AudioServer.get_bus_volume_db(0))
			slider.value_changed.connect(func(value: float): AudioServer.set_bus_volume_db(0, linear_to_db(value / 100)))
			_hud._place(page, slider, Rect2(18, 88, 306, 28))
		5:
			var page := _hud.show_page(index, "保存当前剧情进度" if has_story_slot() else "保存当前地图位置和朝向")
			_hud._button(page, "Save", "保存进度" if has_story_slot() else "保存位置", Rect2(18, 108, 145, 42), _save_position, &"primary")
			var restore := _hud._button(page, "Load", "读取进度" if has_story_slot() else "读取位置", Rect2(181, 108, 145, 42), _load_position)
			restore.disabled = false if has_story_slot() else not FileAccess.file_exists(CHECKPOINT)


func _hoenn_region_locations() -> Array:
	var locations: Array = []
	for source: Dictionary in HOENN_REGION_TOWNS:
		var destination := source.duplicate(true)
		var map_id := StringName(destination.get("map_id", &""))
		var spawn_cell := Vector2i(-1, -1)
		if not String(map_id).is_empty():
			var map_data := MapCatalog.load_map(map_id)
			spawn_cell = _resolve_spawn_cell(map_data, StringName(destination.get("spawn_id", &"")))
		destination["spawn_cell"] = spawn_cell
		destination["available"] = spawn_cell.x >= 0
		locations.append(destination)
	return locations


func _on_region_map_destination_selected(map_id: StringName, spawn_cell: Vector2i) -> void:
	if _transitioning or player == null:
		return
	var target_data := MapCatalog.load_map(map_id)
	if target_data.is_empty() or not is_legal_spawn(target_data, spawn_cell):
		return
	if _hud != null:
		_hud.close_page(true)
	if map_id == current_map_id:
		return
	var arrived: bool = await open_map_at_cell(map_id, spawn_cell)
	if arrived:
		Sfx.play(self, Sfx.WARP_IN, -12.0)


func _can_save_story() -> bool:
	if _transitioning or player == null or player.is_moving:
		return false
	if _dialogue_layer != null and is_instance_valid(_dialogue_layer) and _dialogue_layer.visible:
		return false
	return true


func _save_position() -> void:
	if has_story_slot():
		_save_story_progress()
		return
	if current_map_data.get("debug_preview", false):
		_hud.show_page(5, "模型预览不会覆盖故事存档。按 F3 再按 F5 可切换地图。")
		return
	var config := ConfigFile.new()
	config.set_value("map", "id", current_map_id)
	config.set_value("map", "cell", player.cell)
	config.set_value("map", "facing", player.facing)
	config.set_value("map", "returns", _return_stack)
	var saved := config.save(CHECKPOINT) == OK
	Sfx.play(self, Sfx.SAVE if saved else Sfx.FAILURE, -10.0)
	_hud.show_page(5, "位置已保存" if saved else "保存失败")


func _save_story_progress() -> bool:
	if not has_story_slot():
		return false
	if current_map_data.get("debug_preview", false):
		_hud.show_page(5, "调试预览地图不会覆盖剧情档。")
		return false
	if not _can_save_story():
		_hud.show_page(5, "对话、移动或过门中暂不可保存，请等待结束。")
		Sfx.play(self, Sfx.FAILURE, -12.0)
		return false
	var result: Dictionary = _story_service.save_story_progress(_story_slot_id, current_story_progress())
	if not bool(result.get("ok", false)):
		Sfx.play(self, Sfx.FAILURE, -12.0)
		_hud.show_page(5, "保存失败，请重试")
		return false
	_story_time_base = story_total_time()
	_story_clock_ms = Time.get_ticks_msec()
	Sfx.play(self, Sfx.SAVE, -10.0)
	_hud.show_page(5, "进度已保存")
	return true


func _load_story_progress() -> void:
	var loaded: Dictionary = _story_service.load_story_slot(_story_slot_id)
	if not bool(loaded.get("ok", false)):
		Sfx.play(self, Sfx.FAILURE, -12.0)
		_hud.show_page(5, "无法读取剧情档  请先恢复备份")
		return
	var progress: Dictionary = loaded.save.progress
	var map_id := StringName(String(progress.get("map_id", "")))
	var cell: Vector2i = PlayerSaveService.decode_pair(progress.get("cell", []), Vector2i(-1, -1))
	var facing: Vector2i = PlayerSaveService.decode_pair(progress.get("facing", []), Vector2i.DOWN)
	var map_data := MapCatalog.load_map(map_id)
	if map_data.is_empty() or not is_legal_spawn(map_data, cell):
		_show_story_load_recovery("读取位置无效  %s。为避免覆盖历史进度，请选择回到安全出生点。" % (String(map_data.get("name", map_id)) if not map_data.is_empty() else map_id))
		return
	if not await open_map_at_cell(map_id, cell, facing):
		_show_story_load_recovery("无法打开该地图。历史进度尚未覆盖，可回到安全出生点。")
		return
	_story_time_base = float(progress.get("game_time", 0.0))
	_story_clock_ms = Time.get_ticks_msec()
	_story_flags = (progress.get("flags", {}) as Dictionary).duplicate(true) if progress.get("flags", {}) is Dictionary else {}
	_return_stack = PlayerSaveService.decode_return_stack(progress)
	Sfx.play(self, Sfx.SUCCESS, -12.0)
	_hud.show_page(5, "已读取剧情档")


func _show_story_load_recovery(message: String) -> void:
	Sfx.play(self, Sfx.FAILURE, -12.0)
	var page := _hud.show_page(5, message)
	_hud._button(page, "StorySafeReturn", "回到安全出生点", Rect2(18, 128, 176, 32), _return_to_safe_spawn)


func _return_to_safe_spawn() -> void:
	if _transitioning:
		return
	if await open_map(&"starter_town", &"town_arrival", Vector2i.DOWN):
		_return_stack.clear()
		_hud.show_page(5, "已回到安全出生点  保存后写入剧情档")


func _load_position() -> void:
	if has_story_slot():
		await _load_story_progress()
		return
	var config := ConfigFile.new()
	if config.load(CHECKPOINT) == OK:
		if await open_map_at_cell(config.get_value("map", "id", &""), config.get_value("map", "cell", Vector2i(-1,-1)),
				config.get_value("map", "facing", Vector2i.DOWN)):
			_return_stack.assign(config.get_value("map", "returns", []))
			Sfx.play(self, Sfx.SUCCESS, -12.0)
			return
	Sfx.play(self, Sfx.FAILURE, -12.0)
	_hud.show_page(5, "无法读取该位置")


func _on_home_requested() -> void:
	if has_story_slot():
		if current_map_data.get("debug_preview", false):
			home_requested.emit()
			return
		if not _can_save_story():
			_hud.show_page(5, "对话、移动或过门中暂不可保存。请等待结束后再返回大厅。")
			return
		var result: Dictionary = _story_service.save_story_progress(_story_slot_id, current_story_progress())
		if not bool(result.get("ok", false)):
			Sfx.play(self, Sfx.FAILURE, -12.0)
			var page := _hud.show_page(5, "保存失败，请重试。未保存时不会离开当前地图。")
			_hud._button(page, "StorySaveRetryLeave", "重试并返回大厅", Rect2(18, 118, 190, 34), _retry_save_and_leave)
			_hud._button(page, "StoryStay", "留在地图", Rect2(216, 118, 100, 34), func(): _hud.close_page(true), &"quiet")
			return
		_story_time_base = story_total_time()
		_story_clock_ms = Time.get_ticks_msec()
		Sfx.play(self, Sfx.SAVE, -10.0)
	home_requested.emit()


func _retry_save_and_leave() -> void:
	if not _can_save_story():
		_hud.show_page(5, "仍无法保存，请等待移动或对话结束后重试。")
		return
	var result: Dictionary = _story_service.save_story_progress(_story_slot_id, current_story_progress())
	if not bool(result.get("ok", false)):
		Sfx.play(self, Sfx.FAILURE, -12.0)
		var page := _hud.show_page(5, "保存失败，请重试。未保存时不会离开当前地图。")
		_hud._button(page, "StorySaveRetryLeave", "重试并返回大厅", Rect2(18, 118, 190, 34), _retry_save_and_leave)
		_hud._button(page, "StoryStay", "留在地图", Rect2(216, 118, 100, 34), func(): _hud.close_page(true), &"quiet")
		return
	Sfx.play(self, Sfx.SAVE, -10.0)
	home_requested.emit()


func _cycle_debug_map() -> void:
	if _transitioning or not _debug_enabled:
		return
	var map_ids := MapCatalog.list_map_ids()
	if map_ids.is_empty():
		return
	# These two source rooms have no story warp before Frontier rules
	# are implemented. F5 exposes geometry without enabling the event.
	var lobby_index := map_ids.find("verdanturf_battle_tent_lobby")
	if lobby_index >= 0 and ResourceLoader.exists(TENT_PREVIEW_VIEW):
		var next_slot := lobby_index + 1
		for id: StringName in TENT_ROOM_PREVIEWS:
			if FileAccess.file_exists(MapCatalog.MAP_ROOT.path_join(String(id) + ".json")):
				map_ids.insert(next_slot, String(id))
				next_slot += 1
	var current_index := map_ids.find(String(current_map_id))
	var next_index := (current_index + 1) % map_ids.size()
	open_map(StringName(map_ids[next_index]), &"", Vector2i.DOWN)


func _apply_debug_layer_visibility() -> void:
	if current_map_view == null:
		return
	var selected := debug_layer_view()
	for child: Node in current_map_view.get_children():
		if child == _debug_overlay or not child is CanvasItem:
			continue
		(child as CanvasItem).visible = selected == "All" or String(child.name) == selected


func _unload_current_map() -> void:
	if _event_runtime != null and is_instance_valid(_event_runtime):
		_event_runtime.queue_free()
	_event_runtime = null
	if _dialogue_layer != null and is_instance_valid(_dialogue_layer):
		_dialogue_layer.queue_free()
	_dialogue_layer = null
	if _hud_layer != null and is_instance_valid(_hud_layer):
		_hud_layer.queue_free()
	_hud_layer = null
	_hud = null
	if player != null:
		player.get_parent().remove_child(player)
		player.queue_free()
	if _debug_overlay != null:
		_debug_overlay.get_parent().remove_child(_debug_overlay)
		_debug_overlay.queue_free()
	_debug_layer_index = -1
	_apply_debug_layer_visibility()
	current_map_view = null
	_debug_overlay = null
	player = null


func _ensure_map_backdrop() -> void:
	if _map_backdrop_layer != null:
		return
	_map_backdrop_layer = CanvasLayer.new()
	_map_backdrop_layer.name = "MapBackdropLayer"
	_map_backdrop_layer.layer = -5
	add_child(_map_backdrop_layer)
	var backdrop := ColorRect.new()
	backdrop.name = "MapBackdrop"
	backdrop.color = Color.BLACK
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_backdrop_layer.add_child(backdrop)


func _register_view(view: DataMap) -> void:
	_views[view.map_id] = view
	view.hide()
	var half_screen := get_viewport_rect().size / (2.0 * CAMERA_ZOOM * DataMap.CELL_SIZE)
	view.extend_border(Vector2i(half_screen.ceil()) + Vector2i.ONE)
	add_child(view)
	_spawn_map_npcs(view.map_data, view)


# Assemble each connected grid once. Doors only switch the visible region.
# Walking never parses maps or constructs TileMap layers.
func _show_connected_region(first: DataMap, stage_start: bool) -> void:
	var slice_start := Time.get_ticks_usec()
	var pending: Array[DataMap] = [first]
	var region := {first.map_id: true}
	while not pending.is_empty():
		var source: DataMap = pending.pop_back()
		for edge: Dictionary in source.map_data.get("connections", []):
			var id := StringName(edge.map)
			if region.has(id) or not source.map_data.get("playable", false):
				continue
			var view: DataMap = _views.get(id)
			if view == null:
				# Only the cold title launch is staged. Keep the window responsive
				# between expensive groups without delaying cached warps or edges.
				if stage_start and Time.get_ticks_usec() - slice_start >= 8000:
					await get_tree().process_frame
					slice_start = Time.get_ticks_usec()
				var data := MapCatalog.load_map(id)
				if data.is_empty():
					continue
				view = DataMap.new()
				view.name = "Map_%s" % id
				view.build(data, true)
				if not view.is_built():
					view.free()
					continue
				var offset := int(edge.get("offset", 0)) * DataMap.CELL_SIZE
				var origin := source.position
				match edge.direction:
					"up": origin += Vector2(offset, -view.map_size_pixels.y)
					"down": origin += Vector2(offset, source.map_size_pixels.y)
					"left": origin += Vector2(-view.map_size_pixels.x, offset)
					"right": origin += Vector2(source.map_size_pixels.x, offset)
				view.position = origin
				_register_view(view)
			region[id] = true
			pending.append(view)
	for view: DataMap in _views.values():
		view.visible = region.has(view.map_id)
		view.set_process(view.visible)


func _push_return_point() -> void:
	if player == null:
		return
	_return_stack.append({"map_id": current_map_id, "cell": player.cell, "facing": player.facing})


func _setup_map_events(map_data: Dictionary) -> void:
	_event_runtime = MapEvents.new()
	_event_runtime.name = "MapEvents"
	_event_runtime.dialogue_requested.connect(_on_dialogue_requested)
	_event_runtime.item_picked_up.connect(_on_item_picked_up)
	_event_runtime.script_triggered.connect(_on_story_triggered)
	_event_runtime.encounter_zone_entered.connect(_on_encounter_zone_entered)
	_event_runtime.warp_requested.connect(_on_warp_requested)
	add_child(_event_runtime)
	_event_runtime.configure(map_data, player, self)


func _spawn_map_npcs(map_data: Dictionary, view: DataMap) -> void:
	if _character_index.is_empty():
		var index_path := "res://assets/maps/emerald/characters/index.json"
		if FileAccess.file_exists(index_path):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(index_path))
			if parsed is Dictionary:
				_character_index = parsed
	var objects: Dictionary = _character_index.get("objects", {})
	for npc: Variant in map_data.get("npc_events", []):
		if not npc is Dictionary:
			continue
		var graphics_id := String(npc.get("graphics_id", ""))
		var graphics: Dictionary = objects.get(graphics_id, {})
		if graphics.is_empty():
			continue
		var idle_path := MapCatalog.resolve_resource_path(String(graphics.get("actor_idle", "")))
		var walk_path := MapCatalog.resolve_resource_path(String(graphics.get("actor_walk", "")))
		var idle_texture := _load_texture(idle_path)
		var walk_texture := _load_texture(walk_path)
		if idle_texture == null or walk_texture == null:
			continue
		var actor := GridActor.new()
		actor.name = String(npc.get("id", graphics_id))
		var cell_data: Dictionary = npc.get("cell", {})
		var npc_cell := Vector2i(int(cell_data.get("x", -1)), int(cell_data.get("y", -1)))
		var facing := _npc_facing(npc)
		if not actor.configure_entity(map_data, npc_cell, facing, idle_texture, walk_texture):
			actor.free()
			continue
		view.entities.add_child(actor)


func _npc_facing(npc: Dictionary) -> Vector2i:
	var movement_type := String(npc.get("movement_type", ""))
	if movement_type.contains("FACE_UP"):
		return Vector2i.UP
	if movement_type.contains("FACE_LEFT"):
		return Vector2i.LEFT
	if movement_type.contains("FACE_RIGHT"):
		return Vector2i.RIGHT
	return Vector2i.DOWN


func _terrain_at(map_data: Dictionary, cell: Vector2i) -> Dictionary:
	var grid: Array = map_data.get("grid", [])
	if cell.y < 0 or cell.y >= grid.size() or cell.x < 0 or cell.x >= grid[cell.y].size():
		return {}
	return grid[cell.y][cell.x] if grid[cell.y][cell.x] is Dictionary else {}


func _on_warp_requested(event: Dictionary) -> void:
	if _transitioning:
		return
	# 门口 / 传送点：出发时播开门音，落地后由 transition_to_warp 播传送落地音。
	Sfx.play(self, Sfx.DOOR, -13.0)
	transition_to_warp(event)


func _on_dialogue_requested(source_id: StringName, text: String) -> void:
	var npc: Node = current_map_view.entities.get_node_or_null(String(source_id)) if current_map_view != null else null
	if npc != null and npc.has_method("set_facing") and player != null:
		var delta: Vector2i = player.cell - npc.get("cell")
		if absi(delta.x) > absi(delta.y):
			npc.call("set_facing", Vector2i(signi(delta.x), 0))
		else:
			npc.call("set_facing", Vector2i(0, signi(delta.y)))
	for event in current_map_data.get("npc_events", []):
		if StringName(event.get("id", "")) == source_id:
			_show_dialogue(text, String(source_id), String(event.get("display_name", "居民")))
			return
	_show_dialogue(text)


func _on_item_picked_up(item_id: StringName, item_data: Dictionary) -> void:
	if item_data.get("graphics_id", "") == "OBJ_EVENT_GFX_ITEM_BALL" and current_map_view != null:
		var item: Node = current_map_view.entities.get_node_or_null(NodePath(String(item_data.id)))
		if item is GridActor:
			if _town_scene is TownView and _town_scene.actors.has(item):
				var proxy: Node3D = _town_scene.actors[item]
				_town_scene.actors.erase(item)
				proxy.hide()
				proxy.queue_free()
			current_map_view.entities.remove_child(item)
			item.queue_free()
	item_acquired.emit(item_id, item_data)
	var item_name := String(item_data.get("display_name", item_id)).strip_edges()
	_items.append(item_name)
	# 原作地上捡道具没有独立音效，这里借用道具通用音 SE_KAIFUKU（item/se_item_use）。
	Sfx.play(self, Sfx.ITEM_USE, -10.0)
	_show_dialogue("获得了 %s。" % item_name)


func _on_story_triggered(trigger_id: StringName, payload: Dictionary) -> void:
	story_triggered.emit(current_map_id, trigger_id, payload)


func _on_encounter_zone_entered(zone_id: StringName, encounter_data: Dictionary) -> void:
	encounter_zone_entered.emit(current_map_id, zone_id, encounter_data)


func _show_dialogue(text: String, source := "", display_name := "") -> void:
	if _dialogue_layer == null:
		_dialogue_layer = MapDialogue.new()
		add_child(_dialogue_layer)
		_dialogue_layer.dismissed.connect(func():
			if _hud_layer != null:
				_hud_layer.show()
		)
	if _hud_layer != null:
		_hud_layer.hide()
	_dialogue_layer.present(text, source, display_name)

func _load_texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	var texture := ResourceLoader.load(path, "Texture2D") as Texture2D if ResourceLoader.exists(path) else null
	if texture != null:
		return texture
	var image := Image.new()
	if image.load(path) == OK:
		return ImageTexture.create_from_image(image)
	return null


func _resolve_spawn_cell(map_data: Dictionary, spawn_id: StringName) -> Vector2i:
	var wanted := String(spawn_id)
	for spawn: Variant in map_data.get("spawn_points", []):
		if spawn is Dictionary and (wanted.is_empty() or String(spawn.get("id", "")) == wanted):
			var cell_data: Dictionary = spawn.get("cell", {})
			var map_cell := Vector2i(int(cell_data.get("x", -1)), int(cell_data.get("y", -1)))
			if is_legal_spawn(map_data, map_cell):
				return map_cell
	if not wanted.is_empty():
		var warp_spawn := find_warp_spawn(map_data, StringName(wanted))
		if not warp_spawn.is_empty() and is_legal_spawn(map_data, warp_spawn["cell"]):
			return warp_spawn["cell"]
		return Vector2i(-1, -1)
	for y in int(map_data.get("height", 0)):
		for x in int(map_data.get("width", 0)):
			var candidate := Vector2i(x, y)
			if is_legal_spawn(map_data, candidate):
				return candidate
	return Vector2i(-1, -1)


func _resolve_map_id(candidate: String) -> StringName:
	# Authored connections already use catalog IDs. Avoid parsing every map per transition.
	if candidate.is_valid_filename() and FileAccess.file_exists(MapCatalog.MAP_ROOT.path_join(candidate + ".json")):
		var direct := MapCatalog.load_map(StringName(candidate))
		if direct.get("playable", false):
			return StringName(candidate)
	for map_id: String in MapCatalog.list_map_ids():
		var map_data := MapCatalog.load_map(StringName(map_id))
		if String(map_data.get("source_id", "")) == candidate:
			return StringName(map_id)
	return &""


func _event_cell(event: Dictionary) -> Vector2i:
	var cell_data: Dictionary = event.get("cell", {})
	return Vector2i(int(cell_data.get("x", -1)), int(cell_data.get("y", -1)))


static func is_legal_spawn(map_data: Dictionary, map_cell: Vector2i) -> bool:
	if map_cell.x < 0 or map_cell.y < 0 or map_cell.x >= int(map_data.get("width", 0)) or map_cell.y >= int(map_data.get("height", 0)):
		return false
	var grid: Array = map_data.get("grid", [])
	if map_cell.y >= grid.size() or map_cell.x >= grid[map_cell.y].size():
		return false
	var cell_data: Dictionary = grid[map_cell.y][map_cell.x]
	return int(cell_data.get("collision", 1)) == 0 \
		and not GridActor.is_water_behavior(String(cell_data.get("behavior_name", ""))) \
		and not GridActor.pedestrian_access_blocked(map_data, cell_data, map_cell)


static func connection_target_cell(direction: String, source_cell: Vector2i, target_size: Vector2i, offset: int) -> Vector2i:
	match direction:
		"up": return Vector2i(source_cell.x - offset, target_size.y - 1)
		"down": return Vector2i(source_cell.x - offset, 0)
		"left": return Vector2i(target_size.x - 1, source_cell.y - offset)
		"right": return Vector2i(0, source_cell.y - offset)
	return Vector2i(-1, -1)


static func find_warp_spawn(map_data: Dictionary, warp_id: StringName) -> Dictionary:
	var wanted := String(warp_id)
	for warp: Variant in map_data.get("warp_events", []):
		if not warp is Dictionary:
			continue
		var event_id := String(warp.get("id", ""))
		var event_index := String(warp.get("event_index", warp.get("event_id", "")))
		if event_id != wanted and event_index != wanted:
			continue
		var cell_data: Dictionary = warp.get("cell", {})
		return {
			"cell": _arrival_cell(warp, cell_data),
			"facing": _facing_from_name(String(warp.get("facing", "down"))),
		}
	return {}


static func _arrival_cell(warp: Dictionary, fallback: Dictionary) -> Vector2i:
	var cell_data: Dictionary = warp.get("arrival_cell", fallback)
	return Vector2i(int(cell_data.get("x", -1)), int(cell_data.get("y", -1)))


static func _facing_from_name(name: String) -> Vector2i:
	match name.to_lower():
		"up", "north": return Vector2i.UP
		"left", "west": return Vector2i.LEFT
		"right", "east": return Vector2i.RIGHT
		_: return Vector2i.DOWN

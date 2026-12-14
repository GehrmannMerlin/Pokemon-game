extends SceneTree
## Builds the playable Emerald region from imported source layouts and metatiles.

const MAP_ROOT := "res://assets/maps/emerald/maps"
const SOURCE_MAP_ROOT := "res://assets/maps/emerald/source_maps"

var _output_root := MAP_ROOT
var _issues: Array[String] = []


# Only connections whose destination is playable are enabled.
const OUTDOORS := {
	"LittlerootTown": ["starter_town", "未白镇"],
	"Route101": ["route_01", "101公路"],
	"OldaleTown": ["market_town", "古玫镇"],
	"Route102": ["route_102", "102公路"],
	"Route103": ["route_103", "103公路"],
	"PetalburgCity": ["petalburg_city", "橙华市"],
	"Route104": ["route_104", "104公路"],
	"PetalburgWoods": ["forest_or_cave", "橙华森林"],
	"RustboroCity": ["rustboro_city", "卡那兹市"],
	"Route116": ["route_116", "116公路"],
	"RusturfTunnel": ["rusturf_tunnel", "卡绿隧道"],
	"VerdanturfTown": ["verdanturf_town", "哈吉镇"],
	"Route117": ["route_117", "117公路"],
	"MauvilleCity": ["mauville_city", "紫堇市"],
}

const INTERIORS := {
	"LittlerootTown_BrendansHouse_1F": ["player_home", "未白镇 · 玩家住宅", "home"],
	"LittlerootTown_BrendansHouse_2F": ["player_home_2f", "未白镇 · 玩家住宅 2F", "home_floor"],
	"LittlerootTown_MaysHouse_1F": ["may_house", "未白镇 · 小遥的家", "home"],
	"LittlerootTown_MaysHouse_2F": ["may_house_2f", "未白镇 · 小遥的家 2F", "home_floor"],
	"LittlerootTown_ProfessorBirchsLab": ["lab", "未白镇 · 小田卷博士研究所", "lab"],
	"OldaleTown_PokemonCenter_1F": ["center", "古玫镇 · 宝可梦中心", "center"],
	"OldaleTown_PokemonCenter_2F": ["oldale_center_2f", "古玫镇 · 宝可梦中心 2F", "center_floor"],
	"OldaleTown_Mart": ["mart", "古玫镇 · 友好商店", "mart"],
	"OldaleTown_House1": ["oldale_house_1", "古玫镇 · 民宅", "home"],
	"OldaleTown_House2": ["oldale_house_2", "古玫镇 · 民宅", "home"],
	"PetalburgCity_Gym": ["petalburg_gym", "橙华市 · 道馆", "facility"],
	"PetalburgCity_House1": ["petalburg_house_1", "橙华市 · 民宅", "home"],
	"PetalburgCity_House2": ["petalburg_house_2", "橙华市 · 民宅", "home"],
	"PetalburgCity_WallysHouse": ["petalburg_wally_house", "橙华市 · 小胜的家", "home"],
	"PetalburgCity_PokemonCenter_1F": ["petalburg_center", "橙华市 · 宝可梦中心", "center"],
	"PetalburgCity_PokemonCenter_2F": ["petalburg_center_2f", "橙华市 · 宝可梦中心 2F", "center_floor"],
	"PetalburgCity_Mart": ["petalburg_mart", "橙华市 · 友好商店", "mart"],
	"Route104_MrBrineysHouse": ["route_104_briney_house", "104公路 · 哈奇老人的家", "home"],
	"Route104_PrettyPetalFlowerShop": ["route_104_flower_shop", "104公路 · 花店", "shop"],
	"RustboroCity_CuttersHouse": ["rustboro_cutters_house", "卡那兹市 · 砍树叔叔的家", "home"],
	"RustboroCity_DevonCorp_1F": ["rustboro_devon_1f", "卡那兹市 · 得文制造股份有限公司 1F", "facility"],
	"RustboroCity_DevonCorp_2F": ["rustboro_devon_2f", "卡那兹市 · 得文制造股份有限公司 2F", "facility"],
	"RustboroCity_DevonCorp_3F": ["rustboro_devon_3f", "卡那兹市 · 得文制造股份有限公司 3F", "facility"],
	"RustboroCity_Flat1_1F": ["rustboro_flat_1_1f", "卡那兹市 · 公寓 A 1F", "home"],
	"RustboroCity_Flat1_2F": ["rustboro_flat_1_2f", "卡那兹市 · 公寓 A 2F", "home"],
	"RustboroCity_Flat2_1F": ["rustboro_flat_2_1f", "卡那兹市 · 公寓 B 1F", "home"],
	"RustboroCity_Flat2_2F": ["rustboro_flat_2_2f", "卡那兹市 · 公寓 B 2F", "home"],
	"RustboroCity_Flat2_3F": ["rustboro_flat_2_3f", "卡那兹市 · 公寓 B 3F", "home"],
	"RustboroCity_Gym": ["rustboro_gym", "卡那兹市 · 道馆", "facility"],
	"RustboroCity_House1": ["rustboro_house_1", "卡那兹市 · 民宅", "home"],
	"RustboroCity_House2": ["rustboro_house_2", "卡那兹市 · 民宅", "home"],
	"RustboroCity_House3": ["rustboro_house_3", "卡那兹市 · 民宅", "home"],
	"RustboroCity_Mart": ["rustboro_mart", "卡那兹市 · 友好商店", "mart"],
	"RustboroCity_PokemonCenter_1F": ["rustboro_center", "卡那兹市 · 宝可梦中心", "center"],
	"RustboroCity_PokemonCenter_2F": ["rustboro_center_2f", "卡那兹市 · 宝可梦中心 2F", "center_floor"],
	"RustboroCity_PokemonSchool": ["rustboro_school", "卡那兹市 · 宝可梦训练家学校", "facility"],
	"Route116_TunnelersRestHouse": ["route_116_rest_house", "116公路 · 隧道工人休息处", "home"],
	"VerdanturfTown_BattleTentLobby": ["verdanturf_battle_tent_lobby", "哈吉镇 · 对战帐篷", "facility"],
	"VerdanturfTown_FriendshipRatersHouse": ["verdanturf_friendship_house", "哈吉镇 · 亲密度评价师之家", "home"],
	"VerdanturfTown_House": ["verdanturf_house", "哈吉镇 · 民宅", "home"],
	"VerdanturfTown_Mart": ["verdanturf_mart", "哈吉镇 · 友好商店", "mart"],
	"VerdanturfTown_PokemonCenter_1F": ["verdanturf_center", "哈吉镇 · 宝可梦中心", "center"],
	"VerdanturfTown_PokemonCenter_2F": ["verdanturf_center_2f", "哈吉镇 · 宝可梦中心 2F", "center_floor"],
	"VerdanturfTown_WandasHouse": ["verdanturf_wanda_house", "哈吉镇 · 小田家", "home"],
	"Route117_PokemonDayCare": ["route_117_daycare", "117公路 · 宝可梦寄放屋", "facility"],
	"MauvilleCity_BikeShop": ["mauville_bike_shop", "紫堇市 · 自行车店", "shop"],
	"MauvilleCity_GameCorner": ["mauville_game_corner", "紫堇市 · 游戏厅", "facility"],
	"MauvilleCity_Gym": ["mauville_gym", "紫堇市 · 道馆", "facility"],
	"MauvilleCity_House1": ["mauville_house_1", "紫堇市 · 民宅", "home"],
	"MauvilleCity_House2": ["mauville_house_2", "紫堇市 · 民宅", "home"],
	"MauvilleCity_Mart": ["mauville_mart", "紫堇市 · 友好商店", "mart"],
	"MauvilleCity_PokemonCenter_1F": ["mauville_center", "紫堇市 · 宝可梦中心", "center"],
	"MauvilleCity_PokemonCenter_2F": ["mauville_center_2f", "紫堇市 · 宝可梦中心 2F", "center_floor"],
}


func _initialize() -> void:
	if not _parse_arguments(OS.get_cmdline_user_args()):
		quit(2)
		return
	var sources := {}
	var runtime_ids_by_source := {}
	for key: String in OUTDOORS:
		var source := _load_template(key)
		if source.is_empty():
			quit(1)
			return
		var id := String(OUTDOORS[key][0])
		sources[key] = source
		runtime_ids_by_source[String(source.source_id)] = id
	for key: String in INTERIORS:
		var source := _load_template(key)
		if source.is_empty():
			quit(1)
			return
		sources[key] = source
		runtime_ids_by_source[String(source.source_id)] = String(INTERIORS[key][0])
	var outdoor := {}
	var playable_maps := {}
	for key: String in OUTDOORS:
		var map: Dictionary = sources[key]
		var id := String(OUTDOORS[key][0])
		map.id = id
		map.name = OUTDOORS[key][1]
		outdoor[id] = map
		playable_maps[id] = map
	var wild_path := "res://third_party/pokeemerald_source/src/data/wild_encounters.json"
	var wild: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(wild_path))
	var group: Dictionary = wild.wild_encounter_groups[0]
	for map: Dictionary in outdoor.values():
		_prepare_outdoor(map, runtime_ids_by_source, group)
	for key: String in INTERIORS:
		var definition: Array = INTERIORS[key]
		var source: Dictionary = sources[key]
		var interior := _build_interior(source, String(definition[0]), String(definition[1]), String(definition[2]), runtime_ids_by_source)
		playable_maps[interior.id] = interior
	_configure_towns(outdoor)
	if _issues.is_empty():
		for map: Dictionary in playable_maps.values():
			_write_map(map, map.id)
	if _issues.is_empty():
		print("Built the connected Emerald region with %d playable maps in %s" % [playable_maps.size(), _output_root])
		quit(0)
	else:
		for issue: String in _issues:
			push_error(issue)
		quit(1)


func _parse_arguments(args: PackedStringArray) -> bool:
	var index := 0
	while index < args.size():
		match args[index]:
			"--output":
				index += 1
				if index >= args.size():
					return false
				_output_root = args[index].simplify_path()
			_:
				return false
		index += 1
	return not _output_root.is_empty()


func _load_template(map_id: String) -> Dictionary:
	var path := SOURCE_MAP_ROOT.path_join(map_id + ".json")
	if not FileAccess.file_exists(path):
		_issues.append("required imported source map does not exist: %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary or int(parsed.get("schema_version", 0)) != 1:
		_issues.append("required imported source map is invalid: %s" % path)
		return {}
	return parsed


func _prepare_outdoor(map: Dictionary, ids: Dictionary, group: Dictionary) -> void:
	map.playable = true
	map.map_role = "overworld"
	map.connections = map.connections.filter(func(edge: Dictionary) -> bool: return ids.has(edge.map))
	for edge: Dictionary in map.connections:
		edge.map = ids[edge.map]
	map.warp_events = _remap_warp_targets(map.get("warp_events", []), ids)
	var coord_events: Array = map.get("coord_events", [])
	for event: Variant in coord_events:
		if event is Dictionary and String(event.get("type", "")) == "coord":
			event["type"] = "trigger"
	map.coord_events = coord_events
	_localize_source_signs(map)
	_add_source_item_pickups(map)
	for npc: Dictionary in map.npc_events:
		if String(npc.get("graphics_id", "")) != "OBJ_EVENT_GFX_ITEM_BALL" and (not npc.has("dialogue") or (npc.dialogue is Array and npc.dialogue.is_empty())):
			npc["dialogue"] = [_default_npc_line(map, npc)]
	map.wild_encounters = []
	map.encounter_zones = []
	for entry: Dictionary in group.encounters:
		if entry.map != map.source_id or not entry.has("land_mons"):
			continue
		var weights: Array = group.fields[0].encounter_rates
		for i in entry.land_mons.mons.size():
			var slot: Dictionary = entry.land_mons.mons[i]
			map.wild_encounters.append({"species_id": String(slot.species).trim_prefix("SPECIES_"),
				"level_min": slot.min_level, "level_max": slot.max_level, "weight": weights[i]})
		map.encounter_source_status = "emerald_land_mons"
		break


func _remap_warp_targets(warps: Array, ids: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for warp: Variant in warps:
		if not warp is Dictionary:
			continue
		var source_target := String(warp.get("target_map", ""))
		if not ids.has(source_target):
			continue
		warp["target_map"] = ids[source_target]
		result.append(warp)
	return result


func _add_source_item_pickups(map: Dictionary) -> void:
	var names := {"GreatBall": "超级球", "XAttack": "力量强化", "Ether": "ＰＰ单项小补剂",
		"ParalyzeHeal": "解麻药", "PPUp": "ＰＰ提升剂", "PokeBall": "精灵球", "XAccuracy": "命中强化",
		"Potion": "伤药", "GuardSpec": "能力防守", "MaxRevive": "活力块"}
	for npc: Dictionary in map.get("npc_events", []):
		if String(npc.get("graphics_id", "")) != "OBJ_EVENT_GFX_ITEM_BALL":
			continue
		var item := String(npc.get("script_ref", "")).get_slice("_Item", 1)
		if names.has(item):
			map.coord_events.append({"id": map.id + "_" + String(npc.get("id", "item")), "type": "pickup", "cell": npc.cell,
				"item_id": item.to_snake_case(), "display_name": names[item]})


func _default_npc_line(map: Dictionary, npc: Dictionary) -> String:
	var graphics_id := String(npc.get("graphics_id", ""))
	if graphics_id.contains("NURSE"):
		return "欢迎来到宝可梦中心。"
	if graphics_id.contains("MART_EMPLOYEE"):
		return "欢迎光临。"
	if graphics_id.contains("PROF_BIRCH"):
		return "我正在研究丰缘地区的宝可梦。"
	return "这里是%s，慢慢探索周围吧。" % String(map.get("name", "丰缘地区"))


func _localize_source_signs(map: Dictionary) -> void:
	for event: Variant in map.get("bg_events", []):
		if not event is Dictionary or String(event.get("background_type", "")) != "sign" or event.has("text"):
			continue
		var script_ref := String(event.get("script_ref", ""))
		var text := String(map.get("name", "丰缘地区"))
		if script_ref.contains("PokemartSign"):
			text = "友好商店"
		elif script_ref.contains("PokemonCenterSign"):
			text = "宝可梦中心"
		elif script_ref.contains("TrainersSchoolSign"):
			text = "宝可梦训练家学校"
		elif script_ref.contains("DayCareSign"):
			text = "宝可梦寄放屋"
		elif script_ref.contains("RusturfTunnelSign"):
			text = "卡绿隧道"
		elif script_ref.contains("TunnelersRestHouseSign"):
			text = "隧道工人休息处"
		elif script_ref.contains("RouteSignRustboro"):
			text = "116公路\n西　卡那兹市　东　卡绿隧道"
		elif script_ref.contains("RouteSignVerdanturf"):
			text = "117公路\n西　哈吉镇　东　紫堇市"
		elif script_ref.contains("RouteSignMauville"):
			text = "117公路\n西　哈吉镇　东　紫堇市"
		elif script_ref.contains("GymSign"):
			text = "道馆"
		elif script_ref.contains("TownSign") or script_ref.contains("RouteSign"):
			text = String(map.get("name", "丰缘地区"))
		elif script_ref.contains("ProductsDisplay"):
			text = "展柜里陈列着得文公司的产品。"
		elif script_ref.contains("RocksMetalDisplay"):
			text = "展柜里陈列着矿石与金属样品。"
		event["text"] = text


func _configure_towns(maps: Dictionary) -> void:
	maps.route_102.spawn_points = [_spawn("from_oldale", Vector2i(49, 10), "left")]
	maps.petalburg_city.spawn_points = [_spawn("from_route", Vector2i(29, 17), "left")]
	var town: Dictionary = maps.starter_town
	# The GBA scroll border continues beyond the layout. Finish the trees inside the playable grid.
	for x in range(2, 16):
		town.grid[18][x] = town.grid[0][x % 2].duplicate(true)
		town.grid[19][x] = town.grid[1][x % 2].duplicate(true)
	town.spawn_points = [_spawn("town_arrival", Vector2i(10, 16), "up")]
	town.npc_events = [
		_npc("town_gardener", Vector2i(16, 10), "OBJ_EVENT_GFX_WOMAN_1", "MOVEMENT_TYPE_FACE_LEFT", ["从镇北的101公路一直往北走，就到古玫镇了。"]),
		_npc("town_resident", Vector2i(12, 13), "OBJ_EVENT_GFX_MAN_1", "MOVEMENT_TYPE_FACE_DOWN", ["小田卷博士常去镇外观察野生宝可梦。"]),
	]
	town.bg_events = [
		_sign("town_sign", Vector2i(15, 13), "未白镇\n北边是101公路。"),
		_sign("lab_sign", Vector2i(6, 17), "小田卷博士研究所"),
		_sign("home_sign", Vector2i(7, 8), "小悠的家"),
		_sign("neighbor_sign", Vector2i(12, 8), "小遥的家"),
	]
	maps.route_01.coord_events.append(_simple_event("route_first_crossing", Vector2i(10, 18), "trigger", {"payload": {"story_key": "route_01_first_visit"}}))
	maps.forest_or_cave.coord_events.append(_simple_event("forest_intro", Vector2i(16, 36), "trigger", {"payload": {"story_key": "forest_first_visit"}}))
	maps.route_01.spawn_points = [_spawn("from_town", Vector2i(10, 18), "up")]
	var oldale: Dictionary = maps.market_town
	oldale.spawn_points = [_spawn("from_route", Vector2i(10, 18), "up")]
	maps.route_103.spawn_points = [_spawn("from_oldale", Vector2i(10, 21), "up")]
	_localize_source_signs(maps.route_104)
	maps.forest_or_cave.spawn_points = [_spawn("forest_arrival", Vector2i(16, 37), "up")]
	maps.route_104.spawn_points = [_spawn("from_woods", Vector2i(10, 39), "down")]


func _build_interior(template: Dictionary, map_id: String, title: String, kind: String, ids: Dictionary) -> Dictionary:
	var map := template.duplicate(true)
	map["id"] = map_id
	map["name"] = title
	map["source_files"]["derived_from_imported_map"] = String(template.get("id", ""))
	map["playable"] = true
	map["map_role"] = "interior"
	map["connections"] = []
	map["warp_events"] = _remap_warp_targets(map.get("warp_events", []), ids)
	var coord_events: Array = map.get("coord_events", [])
	for event: Variant in coord_events:
		if event is Dictionary and String(event.get("type", "")) == "coord":
			event["type"] = "trigger"
	map["coord_events"] = coord_events
	_localize_source_signs(map)
	_add_source_item_pickups(map)
	map["wild_encounters"] = []
	map["encounter_zones"] = []
	map["encounter_source_status"] = "no_wild_encounters_interior"
	for npc: Dictionary in map.get("npc_events", []):
		var graphics_id := String(npc.get("graphics_id", ""))
		var dialogue := _default_npc_line(map, npc)
		match kind:
			"home":
				if graphics_id.contains("WOMAN"):
					dialogue = "欢迎回家。旅途累了就好好休息吧。"
			"lab":
				if graphics_id.contains("PROF_BIRCH"):
					dialogue = "欢迎来到研究所。我们正在调查丰缘地区的宝可梦。"
			"center":
				if graphics_id.contains("NURSE"):
					dialogue = "欢迎来到宝可梦中心。"
			"mart":
				if graphics_id.contains("MART_EMPLOYEE"):
					dialogue = "欢迎光临。"
		if not npc.has("dialogue") or (npc.dialogue is Array and npc.dialogue.is_empty()):
			npc["dialogue"] = [dialogue]
	return map


func _spawn(spawn_id: String, cell: Vector2i, facing: String) -> Dictionary:
	return {"id": spawn_id, "cell": {"x": cell.x, "y": cell.y}, "facing": facing}


func _npc(npc_id: String, cell: Vector2i, graphics_id: String, movement_type: String, dialogue: Array[String]) -> Dictionary:
	return {
		"id": npc_id,
		"type": "npc",
		"cell": {"x": cell.x, "y": cell.y},
		"elevation": 3,
		"graphics_id": graphics_id,
		"movement_type": movement_type,
		"movement_range": {"x": 1, "y": 1},
		"dialogue": dialogue,
	}


func _sign(event_id: String, cell: Vector2i, text: String) -> Dictionary:
	return {
		"id": event_id,
		"type": "background",
		"background_type": "sign",
		"cell": {"x": cell.x, "y": cell.y},
		"text": text,
	}


func _simple_event(event_id: String, cell: Vector2i, event_type: String, payload: Dictionary) -> Dictionary:
	var result := {"id": event_id, "type": event_type, "cell": {"x": cell.x, "y": cell.y}}
	for key: Variant in payload:
		result[String(key)] = payload[key]
	return result


func _write_map(map_data: Dictionary, map_id: String) -> void:
	map_data["id"] = map_id
	map_data["resource_path"] = "maps".path_join(map_id + ".json")
	var path := _output_root.path_join(map_id + ".json")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_issues.append("could not write authored map %s" % path)
		return
	file.store_string(JSON.stringify(map_data, "\t", false, true) + "\n")
	file.close()

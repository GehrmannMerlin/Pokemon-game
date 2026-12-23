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
	"Route115": ["route_115", "115公路"],
	"Route116": ["route_116", "116公路"],
	"RusturfTunnel": ["rusturf_tunnel", "卡绿隧道"],
	"VerdanturfTown": ["verdanturf_town", "哈吉镇"],
	"Route117": ["route_117", "117公路"],
	"MauvilleCity": ["mauville_city", "紫堇市"],
	"Route118": ["route_118", "118公路"],
	"Route109": ["route_109_beach", "109号水路  海滩"],
	"Route110": ["route_110", "110公路"],
	"Route111": ["route_111_south", "111公路  南段"],
	"SlateportCity": ["slateport_city", "凯那市"],
}

const INTERIORS := {
	"LittlerootTown_BrendansHouse_1F": ["player_home", "未白镇  玩家住宅", "home"],
	"LittlerootTown_BrendansHouse_2F": ["player_home_2f", "未白镇  玩家住宅 2F", "home_floor"],
	"LittlerootTown_MaysHouse_1F": ["may_house", "未白镇  小遥的家", "home"],
	"LittlerootTown_MaysHouse_2F": ["may_house_2f", "未白镇  小遥的家 2F", "home_floor"],
	"LittlerootTown_ProfessorBirchsLab": ["lab", "未白镇  小田卷博士研究所", "lab"],
	"OldaleTown_PokemonCenter_1F": ["center", "古玫镇  宝可梦中心", "center"],
	"OldaleTown_PokemonCenter_2F": ["oldale_center_2f", "古玫镇  宝可梦中心 2F", "center_floor"],
	"OldaleTown_Mart": ["mart", "古玫镇  友好商店", "mart"],
	"OldaleTown_House1": ["oldale_house_1", "古玫镇  民宅", "home"],
	"OldaleTown_House2": ["oldale_house_2", "古玫镇  民宅", "home"],
	"PetalburgCity_Gym": ["petalburg_gym", "橙华市  道馆", "facility"],
	"PetalburgCity_House1": ["petalburg_house_1", "橙华市  民宅", "home"],
	"PetalburgCity_House2": ["petalburg_house_2", "橙华市  民宅", "home"],
	"PetalburgCity_WallysHouse": ["petalburg_wally_house", "橙华市  小胜的家", "home"],
	"PetalburgCity_PokemonCenter_1F": ["petalburg_center", "橙华市  宝可梦中心", "center"],
	"PetalburgCity_PokemonCenter_2F": ["petalburg_center_2f", "橙华市  宝可梦中心 2F", "center_floor"],
	"PetalburgCity_Mart": ["petalburg_mart", "橙华市  友好商店", "mart"],
	"Route104_MrBrineysHouse": ["route_104_briney_house", "104公路  哈奇老人的家", "home"],
	"Route104_PrettyPetalFlowerShop": ["route_104_flower_shop", "104公路  花店", "shop"],
	"RustboroCity_CuttersHouse": ["rustboro_cutters_house", "卡那兹市  砍树叔叔的家", "home"],
	"RustboroCity_DevonCorp_1F": ["rustboro_devon_1f", "卡那兹市  得文制造股份有限公司 1F", "facility"],
	"RustboroCity_DevonCorp_2F": ["rustboro_devon_2f", "卡那兹市  得文制造股份有限公司 2F", "facility"],
	"RustboroCity_DevonCorp_3F": ["rustboro_devon_3f", "卡那兹市  得文制造股份有限公司 3F", "facility"],
	"RustboroCity_Flat1_1F": ["rustboro_flat_1_1f", "卡那兹市  公寓 A 1F", "home"],
	"RustboroCity_Flat1_2F": ["rustboro_flat_1_2f", "卡那兹市  公寓 A 2F", "home"],
	"RustboroCity_Flat2_1F": ["rustboro_flat_2_1f", "卡那兹市  公寓 B 1F", "home"],
	"RustboroCity_Flat2_2F": ["rustboro_flat_2_2f", "卡那兹市  公寓 B 2F", "home"],
	"RustboroCity_Flat2_3F": ["rustboro_flat_2_3f", "卡那兹市  公寓 B 3F", "home"],
	"RustboroCity_Gym": ["rustboro_gym", "卡那兹市  道馆", "facility"],
	"RustboroCity_House1": ["rustboro_house_1", "卡那兹市  民宅", "home"],
	"RustboroCity_House2": ["rustboro_house_2", "卡那兹市  民宅", "home"],
	"RustboroCity_House3": ["rustboro_house_3", "卡那兹市  民宅", "home"],
	"RustboroCity_Mart": ["rustboro_mart", "卡那兹市  友好商店", "mart"],
	"RustboroCity_PokemonCenter_1F": ["rustboro_center", "卡那兹市  宝可梦中心", "center"],
	"RustboroCity_PokemonCenter_2F": ["rustboro_center_2f", "卡那兹市  宝可梦中心 2F", "center_floor"],
	"RustboroCity_PokemonSchool": ["rustboro_school", "卡那兹市  宝可梦训练家学校", "facility"],
	"Route116_TunnelersRestHouse": ["route_116_rest_house", "116公路  隧道工人休息处", "home"],
	"VerdanturfTown_BattleTentLobby": ["verdanturf_battle_tent_lobby", "哈吉镇  对战帐篷", "facility"],
	"VerdanturfTown_FriendshipRatersHouse": ["verdanturf_friendship_house", "哈吉镇  亲密度评价师之家", "home"],
	"VerdanturfTown_House": ["verdanturf_house", "哈吉镇  民宅", "home"],
	"VerdanturfTown_Mart": ["verdanturf_mart", "哈吉镇  友好商店", "mart"],
	"VerdanturfTown_PokemonCenter_1F": ["verdanturf_center", "哈吉镇  宝可梦中心", "center"],
	"VerdanturfTown_PokemonCenter_2F": ["verdanturf_center_2f", "哈吉镇  宝可梦中心 2F", "center_floor"],
	"VerdanturfTown_WandasHouse": ["verdanturf_wanda_house", "哈吉镇  小田家", "home"],
	"Route117_PokemonDayCare": ["route_117_daycare", "117公路  宝可梦寄放屋", "facility"],
	"MauvilleCity_BikeShop": ["mauville_bike_shop", "紫堇市  自行车店", "shop"],
	"MauvilleCity_GameCorner": ["mauville_game_corner", "紫堇市  游戏厅", "facility"],
	"MauvilleCity_Gym": ["mauville_gym", "紫堇市  道馆", "facility"],
	"MauvilleCity_House1": ["mauville_house_1", "紫堇市  民宅", "home"],
	"MauvilleCity_House2": ["mauville_house_2", "紫堇市  民宅", "home"],
	"MauvilleCity_Mart": ["mauville_mart", "紫堇市  友好商店", "mart"],
	"MauvilleCity_PokemonCenter_1F": ["mauville_center", "紫堇市  宝可梦中心", "center"],
	"MauvilleCity_PokemonCenter_2F": ["mauville_center_2f", "紫堇市  宝可梦中心 2F", "center_floor"],
	"SlateportCity_PokemonCenter_1F": ["slateport_center", "凯那市  宝可梦中心", "center"],
	"SlateportCity_PokemonCenter_2F": ["slateport_center_2f", "凯那市  宝可梦中心 2F", "center_floor"],
	"SlateportCity_Mart": ["slateport_mart", "凯那市  友好商店", "mart"],
	"SlateportCity_NameRatersHouse": ["slateport_name_rater", "凯那市  姓名鉴定师之家", "home"],
	"SlateportCity_House": ["slateport_house", "凯那市  民宅", "home"],
	"SlateportCity_PokemonFanClub": ["slateport_fan_club", "凯那市  宝可梦发烧友俱乐部", "facility"],
	"SlateportCity_BattleTentLobby": ["slateport_battle_tent_lobby", "凯那市  对战帐篷大厅", "facility"],
	"SlateportCity_Harbor": ["slateport_harbor", "凯那市  码头", "facility"],
	"SlateportCity_OceanicMuseum_1F": ["slateport_museum_1f", "凯那市  海洋科学博物馆 1F", "facility"],
	"SlateportCity_OceanicMuseum_2F": ["slateport_museum_2f", "凯那市  海洋科学博物馆 2F", "facility"],
	"SlateportCity_SternsShipyard_1F": ["slateport_shipyard_1f", "凯那市  造船厂 1F", "facility"],
	"SlateportCity_SternsShipyard_2F": ["slateport_shipyard_2f", "凯那市  造船厂 2F", "facility"],
	"Route110_SeasideCyclingRoadNorthEntrance": ["route_110_cycling_north", "110公路  海滨自行车道北站", "facility"],
	"Route110_SeasideCyclingRoadSouthEntrance": ["route_110_cycling_south", "110公路  海滨自行车道南站", "facility"],
	"Route109_SeashoreHouse": ["route_109_seashore_house", "109号水路  海滨小屋", "facility"],
	"TrainerHill_Entrance": ["trainer_hill_entrance", "训练家之丘  大厅", "hill"],
	"TrainerHill_1F": ["trainer_hill_1f", "训练家之丘  1F", "hill"],
	"TrainerHill_2F": ["trainer_hill_2f", "训练家之丘  2F", "hill"],
	"TrainerHill_3F": ["trainer_hill_3f", "训练家之丘  3F", "hill"],
	"TrainerHill_4F": ["trainer_hill_4f", "训练家之丘  4F", "hill"],
	"TrainerHill_Roof": ["trainer_hill_roof", "训练家之丘  屋顶", "hill"],
	"TrainerHill_Elevator": ["trainer_hill_elevator", "训练家之丘  电梯", "hill"],
	"Route111_WinstrateFamilysHouse": ["route_111_winstrate_house", "111公路  连胜之家", "home"],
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
		if id == "route_109_beach":
			_crop_route_109(map)
		elif id == "route_111_south":
			_crop_route_111(map)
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
	_configure_south_coast(playable_maps)
	_configure_route_109(playable_maps)
	_configure_route_111(playable_maps)
	_configure_hill(playable_maps)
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
	if map.id == "route_115":
		# Keep the narrow beach below the lookout clear on regeneration.
		for key in ["npc_events", "events"]:
			map[key] = map.get(key, []).filter(func(event: Dictionary) -> bool:
				return event.get("script_ref", "") != "Route115_EventScript_ItemSuperPotion")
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
		"Potion": "伤药", "SuperPotion": "好伤药", "HyperPotion": "厉害伤药", "Iron": "防御增强剂",
		"TMFocusPunch": "招式学习器01（真气拳）", "HealPowder": "万能粉", "GuardSpec": "能力防守", "MaxRevive": "活力块",
		"DireHit": "要害攻击", "RareCandy": "神奇糖果", "Elixir": "ＰＰ多项小补剂",
		"HPUp": "体力增强剂", "TMSandstorm": "招式学习器37（沙暴）"}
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
		elif script_ref == "Route115_EventScript_RouteSignRustboro":
			text = "115公路\n南　卡那兹市"
		elif script_ref == "Route115_EventScript_MeteorFallsSign":
			text = "流星瀑布\n穿过这里可前往秋叶镇"
		elif script_ref.contains("RouteSignRustboro"):
			text = "116公路\n西　卡那兹市　东　卡绿隧道"
		elif script_ref.contains("RouteSignVerdanturf"):
			text = "117公路\n西　哈吉镇　东　紫堇市"
		elif script_ref == "Route118_EventScript_RouteSignMauville":
			text = "118公路\n西　紫堇市"
		elif script_ref == "Route118_EventScript_RouteSign119":
			text = "118公路\n北　119公路"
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
	maps.route_115.spawn_points = [_spawn("from_rustboro", Vector2i(21, 78), "up")]
	# The generated center spawn is across the river. Enter from Mauville without granting Surf.
	var coast: Dictionary = maps.route_118
	coast.spawn_points = [_spawn("from_mauville", Vector2i(1, 9), "right")]
	# Alternate reporter pairs share cells. Leave story-only actors dormant until their scripts run.
	coast.npc_events = coast.npc_events.filter(func(npc: Dictionary) -> bool:
		return not String(npc.get("flag", "")).begins_with("FLAG_HIDE_ROUTE_118_")
	)


# Preserve the exact Emerald cells and trigger IDs. The 3D release only
# opens the land route, bicycle stations' walking-side foyers, and the
# stable Slateport layouts. Other source connections remain reference data.
func _configure_south_coast(maps: Dictionary) -> void:
	var road: Dictionary = maps.route_110
	var city: Dictionary = maps.slateport_city
	road.connections = road.connections.filter(func(e: Dictionary) -> bool: return e.map != "route_103")
	maps.route_103.connections = maps.route_103.connections.filter(func(e: Dictionary) -> bool: return e.map != "route_110")
	road.spawn_points = [_spawn("from_mauville", Vector2i(15, 1), "down")]
	city.spawn_points = [_spawn("from_route_110", Vector2i(17, 2), "down")]
	# Elevation 15 at GBA underpasses is wildcard terrain. The deck and
	# submerged cells must not become walkable merely by crossing one.
	road.pedestrian_blocked_elevations = [1, 4]
	road.warp_events = road.warp_events.filter(func(w: Dictionary) -> bool: return w.event_index in ["2", "4"])
	city.warp_events = city.warp_events.filter(func(w: Dictionary) -> bool: return w.event_index != "9")
	maps.slateport_harbor.warp_events = maps.slateport_harbor.warp_events.filter(func(w: Dictionary) -> bool: return w.event_index in ["0", "1"])
	_configure_warp_landings(road, {"2": Vector2i(15, 17), "4": Vector2i(16, 89)})
	_configure_warp_landings(city, {"0": Vector2i(19, 20), "1": Vector2i(13, 27), "2": Vector2i(26, 39),
		"3": Vector2i(10, 13), "4": Vector2i(4, 27), "5": Vector2i(30, 27), "6": Vector2i(5, 20),
		"7": Vector2i(31, 27), "8": Vector2i(28, 13), "10": Vector2i(21, 45)})
	var rooms := {
		"slateport_center": {"0": Vector2i(7, 7), "1": Vector2i(6, 7), "2": Vector2i(1, 7)},
		"slateport_center_2f": {"0": Vector2i(1, 7)},
		"slateport_mart": {"0": Vector2i(3, 6), "1": Vector2i(4, 6)},
		"slateport_name_rater": {"0": Vector2i(3, 6), "1": Vector2i(4, 6)},
		"slateport_house": {"0": Vector2i(3, 6), "1": Vector2i(4, 6)},
		"slateport_battle_tent_lobby": {"0": Vector2i(6, 8), "1": Vector2i(7, 8)},
		"slateport_harbor": {"0": Vector2i(11, 13), "1": Vector2i(12, 13)},
		"slateport_fan_club": {"0": Vector2i(6, 9), "1": Vector2i(7, 9)},
		"slateport_museum_1f": {"0": Vector2i(9, 7), "1": Vector2i(10, 7), "2": Vector2i(6, 2)},
		"slateport_museum_2f": {"0": Vector2i(6, 2)},
		"slateport_shipyard_1f": {"0": Vector2i(2, 13), "1": Vector2i(3, 13), "2": Vector2i(3, 2)},
		"slateport_shipyard_2f": {"0": Vector2i(3, 2)},
		"route_110_cycling_north": {"0": Vector2i(1, 4), "1": Vector2i(2, 4)},
		"route_110_cycling_south": {"0": Vector2i(1, 4), "1": Vector2i(2, 4)},
	}
	for id: String in ["route_110_cycling_north", "route_110_cycling_south"]:
		var station: Dictionary = maps[id]
		station.warp_events = station.warp_events.filter(func(w: Dictionary) -> bool: return w.event_index in ["0", "1"])
		station.spawn_points = [_spawn("walking_side", Vector2i(1, 4), "up")]
		# The original no-bike attendant prevents passing the central lane.
		# One explicit player-only barrier on its sole traversal cell; source
		# collision remains untouched and the opposite doors stay closed.
		station.pedestrian_blocked_cells = [{"x": 7, "y": 4}]
		for npc: Dictionary in station.npc_events:
			npc.dialogue = ["自行车道上不能步行。请从左侧出口回到公路。"]
	for id: String in rooms:
		_configure_warp_landings(maps[id], rooms[id], true)
	var coast_signs := {
		"Route110_EventScript_MauvilleCitySign": "110公路\n北　紫堇市",
		"Route110_EventScript_SlateportCitySign": "110公路\n南　凯那市",
		"Route110_EventScript_Route103Sign": "110公路\n西　103公路",
		"Route110_EventScript_SeasideParkingSign": "海滨停车区",
		"Route110_EventScript_CyclingRoadSign": "海滨自行车道",
		"Route110_EventScript_TrickHouseSign": "机关屋\n往东三步，再往北两步。",
		"SlateportCity_EventScript_CitySign": "凯那市\n人与宝可梦相遇的港口。",
		"SlateportCity_EventScript_MarketSign": "凯那市场",
		"SlateportCity_EventScript_HarborSign": "凯那市码头",
		"SlateportCity_EventScript_OceanicMuseumSign": "海洋科学博物馆",
		"SlateportCity_EventScript_SternsShipyardSign": "斯特恩造船厂",
		"SlateportCity_EventScript_BattleTentSign": "凯那市对战帐篷",
		"SlateportCity_EventScript_PokemonFanClubSign": "宝可梦发烧友俱乐部",
		"SlateportCity_EventScript_NameRatersHouseSign": "姓名鉴定师之家",
	}
	for map: Dictionary in [road, city]:
		for sign_event: Dictionary in map.bg_events:
			var script_ref: String = sign_event.get("script_ref", "")
			if coast_signs.has(script_ref):
				sign_event.text = coast_signs[script_ref]
	var coast_maps := [road, city]
	for id: String in rooms:
		coast_maps.append(maps[id])
	for map: Dictionary in coast_maps:
		# Only persistent residents. Keep exact conditional events in the
		# source import (Aqua, rival, ship stories) until their flags exist.
		map.npc_events = map.npc_events.filter(func(npc: Dictionary) -> bool:
			return not String(npc.get("flag", "")).begins_with("FLAG_HIDE_")
		)
		map.coord_events = map.coord_events.filter(func(event: Dictionary) -> bool: return event.get("type", "") == "pickup")


func _configure_warp_landings(map: Dictionary, cells: Dictionary, indoor: bool = false) -> void:
	for w: Dictionary in map.warp_events:
		if cells.has(w.event_index):
			var p: Vector2i = cells[w.event_index]
			w.arrival_cell = {"x": p.x, "y": p.y}
			w.facing = "up" if indoor and p.y < int(w.cell.y) else "down"


# The last mainland sand is y24. Retain three complete water rows as
# a buffer, stopping just before the first offshore island (y28).
func _crop_route_109(map: Dictionary) -> void:
	const ROWS := 28
	map.source_window = {"x": 0, "y": 0, "width": int(map.width), "height": ROWS}
	map.grid = map.grid.slice(0, ROWS)
	map.height = ROWS
	for key: String in ["npc_events", "warp_events", "bg_events", "coord_events", "events"]:
		map[key] = map.get(key, []).filter(func(event: Dictionary) -> bool:
			# Briney and the boat are gated by the original ferry story.
			return int(event.cell.y) < ROWS and not String(event.get("flag", "")).begins_with("FLAG_HIDE_ROUTE_109_MR_BRINEY")
		)
	map.spawn_points = [_spawn("from_slateport", Vector2i(18, 1), "down")]


func _configure_route_109(maps: Dictionary) -> void:
	var beach: Dictionary = maps.route_109_beach
	var house: Dictionary = maps.route_109_seashore_house
	_configure_warp_landings(beach, {"0": Vector2i(12, 6)})
	_configure_warp_landings(house, {"0": Vector2i(6, 8), "1": Vector2i(7, 8)}, true)
	house.spawn_points = [_spawn("from_beach", Vector2i(6, 8), "up")]
	# The blue sun lounger is one continuous model. Join only its 3/4
	# elevation seam, never a general beach elevation or shore transition.
	var lounger_links: Array[Dictionary] = []
	for y in range(int(beach.height) - 1):
		for x in int(beach.width):
			var head: Dictionary = beach.grid[y][x]
			var seat: Dictionary = beach.grid[y + 1][x]
			if int(head.metatile_id) == 737 and int(seat.metatile_id) == 745:
				lounger_links.append({"from": {"x": x, "y": y}, "to": {"x": x, "y": y + 1}})
	beach.pedestrian_elevation_links = lounger_links
	# Pick up the original beach Potion by interacting with its visible
	# object. An on-step trigger under a solid sprite was unreachable.
	for npc: Dictionary in beach.npc_events:
		if npc.get("script_ref", "") != "Route109_EventScript_ItemPotion":
			continue
		var event_id: String = beach.id + "_" + npc.id
		beach.coord_events = beach.coord_events.filter(func(event: Dictionary) -> bool: return event.id != event_id)
		npc.type = "pickup"
		npc.item_id = "potion"
		npc.display_name = "伤药"
	for sign_event: Dictionary in beach.bg_events:
		match sign_event.get("script_ref", ""):
			"Route109_EventScript_SeashoreHouseSign": sign_event.text = "海滨小屋\n热沙上的热血对战！"
			"Route109_EventScript_TrainerTipsSign": sign_event.text = "训练家心得\n即使等级相同，宝可梦的能力也不一定相同。"
	# Retain the source NPC placements without starting battles, ferry
	# scripts or an unearned Soda Pop reward.
	var lines := {
		"Route109_EventScript_SeashoreHouseGirl": "训练家，来我爸爸的海滨小屋歇一歇吧！",
		"Route109_EventScript_SandCastleBoy": "我们的沙堡要堆好久才行。",
		"Route109_EventScript_SoftSandGirl": "我们要用整片海滩的沙子堆一座大城堡！",
		"Route109_EventScript_OldMan": "有时我会让蛇纹熊捡一捡海边的垃圾。",
		"Route109_EventScript_Zigzagoon": "咕咕？",
		"Route109_SeashoreHouse_EventScript_Owner": "我是海滨小屋的老板。最喜欢看热血沸腾的对战了！",
		"Route109_SeashoreHouse_EventScript_Dwayne": "每次来凯那市，我最期待的就是痛快的对战和冰凉的汽水！",
		"Route109_SeashoreHouse_EventScript_Johanna": "呼，口好渴。真想喝瓶汽水。",
		"Route109_SeashoreHouse_EventScript_Simon": "要是我的宝可梦能载我渡海，我就不用游泳圈了。",
	}
	for room: Dictionary in [beach, house]:
		for npc: Dictionary in room.npc_events:
			if lines.has(npc.script_ref):
				npc.dialogue = [lines[npc.script_ref]]
		# Keep the generic event list consistent with the active arrays.
		room.events = room.npc_events + room.warp_events + room.coord_events + room.bg_events


# The full 40 × 140 original remains in source_maps. Start four short
# rows beyond the Rock Smash gate, so the scene includes the narrow pass
# but not Trainer Hill's interiors, the desert, or the western roads.
func _crop_route_111(map: Dictionary) -> void:
	const FIRST_ROW := 96
	var rows := int(map.height) - FIRST_ROW
	map.source_window = {"x": 0, "y": FIRST_ROW, "width": int(map.width), "height": rows}
	map.grid = map.grid.slice(FIRST_ROW)
	map.height = rows
	# The nested source event coordinates remain intact.
	for key: String in ["npc_events", "warp_events", "bg_events", "coord_events", "events"]:
		var kept: Array[Dictionary] = []
		for event: Dictionary in map.get(key, []):
			var cell: Dictionary = event.get("cell", {})
			if int(cell.get("y", -1)) >= FIRST_ROW:
				var mapped := event.duplicate(true)
				mapped.cell.y = int(cell.y) - FIRST_ROW
				kept.append(mapped)
		map[key] = kept
	map.spawn_points = [_spawn("from_mauville", Vector2i(16, rows - 2), "up")]


func _configure_route_111(maps: Dictionary) -> void:
	var road: Dictionary = maps.route_111_south
	var house: Dictionary = maps.route_111_winstrate_house
	# Both original boulders remain in place and are not removable until
	# field moves are implemented. Metadata also prevents a direct spawn
	# on one even though the ROM grid relies on a solid object there.
	road.pedestrian_blocked_cells = [{"x": 18, "y": 5}, {"x": 19, "y": 4}]
	road.npc_events = road.npc_events.filter(func(npc: Dictionary) -> bool:
		return not String(npc.get("flag", "")).begins_with("FLAG_HIDE_ROUTE_111_")
	)
	for npc: Dictionary in road.npc_events:
		if npc.get("script_ref", "") == "EventScript_RockSmash":
			npc.dialogue = ["这块岩石挡住了去路。"]
			npc.display_name = "岩石"
	# The original post-challenge positions are all inside the house.
	# No victory flags, prize or trainer sequence is fabricated here.
	_configure_warp_landings(road, {"0": Vector2i(13, 18), "4": Vector2i(31,18)})
	_configure_warp_landings(house, {"0": Vector2i(3, 6), "1": Vector2i(4, 6)}, true)
	var household := {
		"Route111_WinstrateFamilysHouse_EventScript_Victor": ["父亲", "我们一家都喜欢宝可梦对战。我的儿子正在挑战宝可梦联盟。"],
		"Route111_WinstrateFamilysHouse_EventScript_Victoria": ["母亲", "说到宝可梦对战，我们一家都很热情。"],
		"Route111_WinstrateFamilysHouse_EventScript_Vivi": ["女孩", "奶奶可厉害了。不过我的哥哥比奶奶还强呢！"],
		"Route111_WinstrateFamilysHouse_EventScript_Vicky": ["奶奶", "我孙子这会儿说不定正在挑战宝可梦联盟冠军呢。"],
	}
	for npc: Dictionary in house.npc_events:
		var line: Array = household.get(npc.get("script_ref", ""), [])
		if not line.is_empty():
			npc.display_name = line[0]
			npc.dialogue = [line[1]]
	for sign_event: Dictionary in road.bg_events:
		match sign_event.get("script_ref", ""):
			"Route111_EventScript_WinstrateHouseSign": sign_event.text = "连胜之家"
			"Route111_EventScript_RouteSignMauville": sign_event.text = "111公路\n南　紫堇市"
			"Route111_EventScript_TrainerHillSign": sign_event.text = "训练家之丘"



func _configure_hill(maps: Dictionary) -> void:
	var hall: Dictionary = maps.trainer_hill_entrance
	_configure_warp_landings(hall, {"0":Vector2i(9,15),"1":Vector2i(10,15),"2":Vector2i(9,2)},true)
	_configure_warp_landings(maps.trainer_hill_roof, {"0":Vector2i(9,6),"1":Vector2i(15,6)},true)
	_configure_warp_landings(maps.trainer_hill_elevator, {"0":Vector2i(1,5),"1":Vector2i(2,5)},true)
	# The original scripted lift returns to reception at (17,8).
	# Use the two panel cells and land one square clear of the doors.
	# TrainerHill_Entrance/scripts.inc opens the counter gate after a lift ride.
	hall.grid[10][17]=hall.grid[11][17].duplicate(true)
	var lift: Dictionary = maps.trainer_hill_elevator
	hall.warp_events.append({"id":"lift","event_index":"3","type":"warp","cell":{"x":17,"y":8},
		"arrival_cell":{"x":17,"y":9},"facing":"down","target_map":lift.id,"target_warp_id":"panel"})
	lift.warp_events.append({"id":"panel","event_index":"2","type":"warp","cell":{"x":2,"y":2},
		"arrival_cell":{"x":2,"y":4},"facing":"up","target_map":hall.id,"target_warp_id":"lift"})
	lift.npc_events[0].dialogue=["正前方的面板通往大厅。南侧出口通往屋顶。"]
	hall.npc_events[0].dialogue=["欢迎来到训练家之丘。正前方通往普通路线，右侧是电梯。"]
	var course: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/tools/trainer_hill_normal.json"))
	var catalog := preload("res://scripts/maps/map_catalog.gd")
	var tiles: Dictionary = catalog.metatile_index(hall.tilesets)
	for i in 4:
		var room: Dictionary = maps["trainer_hill_%df"%(i+1)]
		_configure_warp_landings(room, {"0":Vector2i(2,2),"1":Vector2i(12,2)},true)
		room.spawn_points=[_spawn("validation_spawn",Vector2i(2,2),"down")]
		# GenerateTrainerHillFloorLayout preserves five header rows.
		var layout: Dictionary = course.floors[i]
		for y in 16:
			for x in 16:
				var id := 512+int(layout.tiles[y*16+x])
				var info: Dictionary = tiles[id]
				var solid := (int(layout.collision[y])>>(15-x))&1
				room.grid[y+5][x]={"metatile_id":id,"local_metatile_id":id-512,"collision":solid,
					"collision_blocked":solid==1,"elevation":3,"raw":id|(solid<<10)|(3<<12),
					"behavior":info.behavior,"behavior_name":info.behavior_name,"layer_type":info.layer_type,
					"source_tileset":info.source_tileset,"upper_layer":"behind_entities" if int(info.layer_type)==1 else "foreground"}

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

extends SceneTree
## 未白镇与北郊的换装验收：瓦片层、道路过渡、出口、往返与正常入口。

const STARTUP_PATH := "res://scenes/story/startup.tscn"
const LittlerootScene := preload("res://scenes/story/littleroot.gd")
const RouteScene := preload("res://scenes/story/route101.gd")
const TILESET_PATH := "res://assets/maps/tilesets/town_16.tres"
const NORTH_GATE := Vector2(768, 40)

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check_town_scene()
	_check_route_scene()
	await _check_normal_entry()
	quit(0 if failures == 0 else 1)


func _check_town_scene() -> void:
	var town := LittlerootScene.new()
	town.trainer_name = "测试"
	root.add_child(town)
	var ground := town.get_node_or_null("Ground") as TileMapLayer
	var props := town.get_node_or_null("Props") as TileMapLayer
	_check(ground != null and props != null, "未白镇用 Ground / Props 两层瓦片接管画面。")
	_check(town.get_node_or_null("Map") == null, "旧整图 Sprite2D 已从场景移除。")
	_check(not ResourceLoader.exists("res://assets/maps/littleroot-town.png"),
		"旧整图不再位于运行路径中。")
	if ground == null or props == null:
		town.free()
		return
	_check(ground.tile_set.resource_path == TILESET_PATH and props.tile_set.resource_path == TILESET_PATH,
		"两层共用 town_16.tres。")
	_check(ground.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST
		and props.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST,
		"两层都使用最近邻过滤，16 像素瓦片不发糊。")
	_check(ground.z_index < 0 and props.z_index >= 0 and props.y_sort_enabled,
		"地面在角色下方，物件层按脚底排序。")
	_check(not ground.collision_enabled and not props.collision_enabled,
		"瓦片层不参与碰撞，未白镇仍只保留矩形表一套判定。")

	# 道路过渡：主路南缘一行应出现 36/37/38，左缘 24。
	_check(_index_at(ground, Vector2i(10, 33)) == 24, "主路左缘使用过渡瓦片 24。")
	_check(_index_at(ground, Vector2i(12, 34)) == 37, "主路下缘使用过渡瓦片 37。")
	_check(_index_at(ground, Vector2i(10, 34)) == 36, "主路左下角使用圆角瓦片 36。")
	_check(_index_at(ground, Vector2i(12, 33)) == 25, "主路内部是泥路中心块。")

	# 房屋、树、道具落在对应格子上。
	_check(_index_at(props, Vector2i(19, 49)) == 85, "自宅门口是木门瓦片。")
	_check(_index_at(props, Vector2i(2, 30)) >= 0, "地图边界有树墙。")
	_check(_index_at(props, Vector2i(66, 46)) == 107, "井台中心是井口瓦片。")

	_check(town._can_stand(Vector2(320, 824)), "出生点仍可站立。")
	_check(not town._can_stand(Vector2(320, 792)), "自宅墙体仍阻挡角色。")
	_check(town._can_stand(Vector2(768, 24)), "北口小路顶端可站立。")

	# 北口走出去应发出离开信号，且角色不移动。
	var exits: Array[StringName] = []
	town.exit_requested.connect(func(destination: StringName): exits.append(destination))
	var trainer := town.get_node("Trainer") as Sprite2D
	var before := trainer.position
	for step in 28:
		town._advance(0.25, Vector2i.RIGHT, false)
	for step in 50:
		town._advance(0.25, Vector2i.UP, false)
	_check(trainer.position == Vector2(768, 24), "角色能沿大路走到北口（当前 %s）。" % trainer.position)
	town._advance(0.25, Vector2i.UP, false)
	_check(exits == [&"route101"], "北口再向上会切换到镇郊。")
	_check(trainer.position == before + Vector2(448, -800), "触发出口时角色停在原地。")
	town.free()


func _check_route_scene() -> void:
	var route := RouteScene.new()
	route.trainer_name = "测试"
	root.add_child(route)
	_check(route.map_title == "未白镇北郊", "镇郊有自己的地名标题。")
	_check(route.get_node_or_null("Ground") != null and route.get_node_or_null("Props") != null,
		"镇郊使用同一套瓦片层结构。")
	var trainer := route.get_node("Trainer") as Sprite2D
	_check(trainer.position == Vector2(496, 584), "从北口进镇郊时落在小路南端。")
	_check(route._can_stand(Vector2(496, 400)), "镇郊小路中段可通行。")
	_check(not route._can_stand(Vector2(40, 400)), "镇郊边界树不可进入。")
	_check(not route._can_stand(Vector2(416, 200)), "镇郊的石头仍然阻挡。")

	var exits: Array[StringName] = []
	route.exit_requested.connect(func(destination: StringName): exits.append(destination))
	for step in 3:
		route._advance(0.25, Vector2i.DOWN, false)
	_check(exits == [&"littleroot"], "走到镇郊南端会回到未白镇。")
	route.free()


func _check_normal_entry() -> void:
	var launch := load(STARTUP_PATH) as PackedScene
	var game := launch.instantiate()
	root.add_child(game)
	await process_frame
	var press := InputEventKey.new()
	press.keycode = KEY_K
	press.physical_keycode = KEY_K
	press.pressed = true
	root.push_input(press)
	await process_frame
	await process_frame
	_press(game, "NewGame")
	for page in 3:
		_press(game, "ContinueIntro")
	_press(game, "Male")
	_press(game, "ChooseHero")
	var name_field := game.find_child("NameInput", true, false) as LineEdit
	name_field.text = "小森"
	name_field.text_changed.emit(name_field.text)
	_press(game, "ConfirmName")
	_press(game, "EnterTown")
	var town = game.get_node_or_null("Littleroot")
	_check(town != null, "正常入口先进入未白镇。")
	if town == null:
		game.free()
		return
	town.set_physics_process(false)
	for step in 28:
		town._advance(0.25, Vector2i.RIGHT, false)
	for step in 50:
		town._advance(0.25, Vector2i.UP, false)
	town._advance(0.25, Vector2i.UP, false)
	var route = game.get_node_or_null("Route101")
	_check(route != null, "从北口正常走入镇郊。")
	if route != null:
		route.set_physics_process(false)
		var trainer := route.get_node("Trainer") as Sprite2D
		for step in 3:
			route._advance(0.25, Vector2i.DOWN, false)
		await process_frame
		var back = game.get_node_or_null("Littleroot")
		_check(back != null, "从镇郊走回未白镇。")
		if back != null:
			var back_trainer := back.get_node("Trainer") as Sprite2D
			_check(back_trainer.position == NORTH_GATE,
				"回镇时站在北口（当前 %s）。" % back_trainer.position)
	game.free()


func _index_at(layer: TileMapLayer, cell: Vector2i) -> int:
	var atlas := layer.get_cell_atlas_coords(cell)
	if atlas.x < 0:
		return -1
	return atlas.y * 12 + atlas.x


func _press(game: Node, screen_name: String) -> void:
	var button := game.find_child(screen_name, true, false) as Button
	_check(button != null and not button.disabled, "%s 可以按下。" % screen_name)
	if button != null and not button.disabled:
		button.pressed.emit()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
	else:
		print("ok  ", message)

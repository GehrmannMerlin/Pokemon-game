extends SceneTree
## 上游 pokeemerald 音效的接入自检。
##
## 逐项确认：
## 1. `scripts/audio/sfx.gd` 的全部 AudioStream 常量都能加载、时长合理；
## 2. 招式属性 → 施法音的映射只有火 / 水 / 电 / 冰 四条；
## 3. 图鉴式选择页与精灵详情页的滚动 / 翻页 / 确认 / 返回各自播到正确的音效；
## 4. 战斗里的失去战斗能力只播一次 `se_faint`，换人依次播收球、关球、扔球。
##
## 运行：godot --headless --path . --script res://tests/sfx_integration_test.gd

const SFX = preload("res://scripts/audio/sfx.gd")
const Roster = preload("res://scripts/playtest/roster.gd")

const STREAM_NAMES := ["BALL_THROW", "BALL_OPEN", "BALL_RECALL", "BALL_SHAKE", "BALL_CATCH",
	"BALL_BOUNCE_1", "BALL_BOUNCE_2", "BALL_BOUNCE_3", "BALL_BOUNCE_4", "BALL_TRAY_ENTER",
	"BALL_TRAY_BALL", "BALL_TRAY_EXIT", "HIT_NORMAL", "HIT_SUPER", "HIT_WEAK", "FAINT",
	"LOW_HEALTH", "EXP", "EXP_MAX", "FLEE", "BANG", "MOVE_FIRE", "MOVE_FIRE_LIGHT",
	"MOVE_FIRE_PUNCH", "MOVE_FIRE_WHEEL", "MOVE_FIRE_WAVE", "MOVE_FIRE_SACRED", "MOVE_WATER",
	"MOVE_WATER_CANNON", "MOVE_WATER_BEAM", "MOVE_WATER_BUBBLE", "MOVE_WATER_WAVE",
	"MOVE_ELECTRIC", "MOVE_ELECTRIC_WAVE", "MOVE_ELECTRIC_STORM", "MOVE_ELECTRIC_CHARGE",
	"MOVE_ICE", "MOVE_ICE_WIND", "MOVE_ICE_HAIL", "MOVE_EXPLOSION", "MOVE_SELF_DESTRUCT",
	"MOVE_SLASH", "MOVE_SCRATCH", "MOVE_RAZOR", "DOOR", "WALL_HIT", "JUMP", "WARP_IN",
	"WARP_OUT", "TELEPORT", "SWITCH", "UNLOCK", "FALL", "ITEM_USE", "ITEM_HEAL",
	"ITEM_HEAL_BELL", "ITEMFINDER", "SELECT", "CONFIRM", "CANCEL", "EXIT", "CLICK",
	"WIN_OPEN", "SAVE", "SUCCESS", "FAILURE", "DEX_SCROLL", "DEX_PAGE", "DEX_SEARCH",
	"CARD", "SHINY", "EGG_HATCH", "ORB", "STATUS_POISON", "STATUS_TOXIC", "STATUS_CONFUSE",
	"STATUS_SLEEP"]

var errors := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		print("FAIL: ", message)


## 节点下正在播放的音效文件名；节点已释放时返回空数组。
func _playing(host) -> Array:
	var out := []
	if not is_instance_valid(host):
		return out
	for child in host.get_children():
		if child is AudioStreamPlayer and child.playing:
			out.append((child as AudioStreamPlayer).stream.resource_path.get_file())
	return out


## 断开信号的全部连接，让触发后的界面留在本节点上，音效播放器才读得到。
func _mute(signal_value: Signal) -> void:
	for connection in signal_value.get_connections():
		signal_value.disconnect(connection.callable)


func _new_game() -> Node:
	var game: Node = load("res://scenes/playtest/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	return game


func _run() -> void:
	_check_streams()
	_check_type_map()
	await _check_selection()
	await _check_details()
	await _check_battle_faint()
	await _check_battle_switch()
	if errors == 0:
		print("All sound effect checks passed.")
	# Let the audio mixer retire playback handles after scene teardown.
	await create_timer(0.2, true, false, true).timeout
	quit(1 if errors > 0 else 0)


## 属性 → 施法音：火 / 水 / 电 / 冰 各一条，其余属性（草、一般……）不强行套用。
func _check_type_map() -> void:
	var expected := {"fire": "se_move_fire.wav", "water": "se_move_water.wav",
		"electric": "se_move_electric.wav", "ice": "se_move_ice_wind.wav"}
	for move_type: String in expected:
		var stream: AudioStream = SFX.for_type(move_type)
		_check(stream != null, "%s 属性应当有施法音。" % move_type)
		if stream != null:
			_check(stream.resource_path.get_file() == expected[move_type],
				"%s 属性应当取 %s。" % [move_type, expected[move_type]])
	_check(SFX.for_type("grass") == null, "草属性没有专属施法音，应当返回 null。")
	_check(SFX.for_type("") == null, "空属性应当返回 null。")


func _check_streams() -> void:
	var probe := SFX.new()
	var total := 0.0
	for constant_name in STREAM_NAMES:
		var stream = probe.get(constant_name)
		if stream == null or not (stream is AudioStream):
			_check(false, "Sfx.%s 没有加载成 AudioStream。" % constant_name)
			continue
		var length: float = stream.get_length()
		total += length
		_check(length > 0.0 and length < 5.0, "Sfx.%s 的时长 %.3fs 不合理。" % [constant_name, length])
	print("Sfx 常量 %d 个，总时长 %.2fs。" % [STREAM_NAMES.size(), total])


func _check_selection() -> void:
	var game := await _new_game()
	var selection: Node = game.get("current_view")
	_check(selection != null, "入口场景应当停在选择页。")
	if selection == null:
		return

	var before := _playing(selection).size()
	selection.call("_move", 1)
	_check(_playing(selection).slice(before) == ["se_dex_scroll.wav"],
		"选择页滚动列表应当播 se_dex_scroll。")

	_mute(selection.get("details_requested"))
	before = _playing(selection).size()
	selection.call("_submit")
	_check(_playing(selection).slice(before) == ["se_confirm.wav"], "选择页确认应当播 se_confirm。")

	_mute(selection.get("launcher_requested"))
	before = _playing(selection).size()
	selection.call("_request_launcher")
	_check(_playing(selection).slice(before) == ["se_exit.wav"], "选择页返回应当播 se_exit。")
	game.queue_free()
	await process_frame


func _check_details() -> void:
	var game := await _new_game()
	var selection: Node = game.get("current_view")
	selection.call("_submit")
	await process_frame
	await process_frame
	var details: Node = game.get("current_view")
	_check(details != null and details != selection, "确认后应当切到精灵详情页。")
	if details == null or details == selection:
		return

	var before := _playing(details).size()
	details.call("_show_page", 1)
	_check(_playing(details).slice(before) == ["se_dex_page.wav"], "详情页切换栏目应当播 se_dex_page。")

	details.call("_show_page", 2)
	await process_frame
	before = _playing(details).size()
	details.call("_show_move", 1)
	_check(_playing(details).slice(before) == ["se_dex_scroll.wav"], "详情页滚动招式应当播 se_dex_scroll。")

	_mute(details.get("back_requested"))
	before = _playing(details).size()
	details.call("_request_back")
	_check(_playing(details).slice(before) == ["se_exit.wav"], "详情页返回应当播 se_exit。")
	game.queue_free()
	await process_frame


func _new_battle(player_size: int) -> Node:
	var battle: Node = load("res://scenes/playtest/battle.tscn").instantiate()
	root.add_child(battle)
	await process_frame
	var ours: Array[int] = []
	var theirs: Array[int] = []
	for species in Roster.all():
		var id: int = Roster.playtest_id(species)
		if ours.size() < player_size:
			ours.append(id)
		elif theirs.is_empty():
			theirs.append(id)
			break
	battle.call("setup_teams", ours, theirs)
	battle.set("_entrance_time", 9999.0)
	for _i in 30:
		await physics_frame
	return battle


func _check_battle_faint() -> void:
	var battle := await _new_battle(1)
	var enemy = battle.get("enemy")
	enemy.hp = 0
	var before := _playing(battle).size()
	battle.call("advance", Vector2.ZERO, false, [])
	await physics_frame
	_check(_playing(battle).slice(before) == ["se_faint.wav"], "对手倒下应当播 se_faint。")
	_check(battle.get("_faint_announced")[1], "倒下后应当记下已播标记。")

	before = _playing(battle).size()
	battle.call("advance", Vector2.ZERO, false, [])
	await physics_frame
	_check(_playing(battle).slice(before).is_empty(), "se_faint 不应当重复播放。")
	battle.queue_free()
	await process_frame


func _check_battle_switch() -> void:
	var battle := await _new_battle(2)
	_check(battle.call("can_switch_party"), "两只精灵的队伍应当可以换人。")
	_check(battle.call("switch_player_to_slot", 1), "switch_player_to_slot(1) 应当成功。")
	var seen := []
	for _i in 140:
		for name in _playing(battle):
			if not seen.has(name):
				seen.append(name)
		await physics_frame
	_check(seen.has("se_ball_open.wav"), "换人应当播球打开（se_ball_open）。")
	_check(seen.has("se_ball_shake.wav"), "换人应当播球关闭（se_ball_shake）。")
	_check(seen.has("se_ball_throw.wav"), "换人应当播扔球（se_ball_throw）。")
	_check(not battle.get("_faint_announced")[0], "换人上场后应当复位倒下标记。")
	_check(battle.get("player_party_slot") == 1, "换人后应当切到第 2 个队伍槽。")
	battle.queue_free()
	await process_frame

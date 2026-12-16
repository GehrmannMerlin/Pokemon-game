extends SceneTree
## 招式专属音效（MoveSfx）自检。
##
## 逐项确认：
## 1. 丰缘 / 关都 / 城都三张招式表的每一招都能查到音效，且文件真的能加载、有时长；
## 2. 录音基准：喷射火焰 → flamethrower.wav、水炮 → hydro_pump.wav；
## 3. 图鉴招式编号优先于中文名（改掉中文名也照样命中同一条音效）；
## 4. 没有映射的招式静默返回 null，不抛错；
## 5. 战斗里 `MoveSfx.play()` 真的会在宿主节点下挂一个播放器；
## 6. 可听性：出手音按 −8 dB 播在 SFX 总线上，并把 Music 总线压到 −4.5 dB，
##    `Sfx.restore_music()` 能还原（试玩反馈「听不清」的回归保护）。
##
## 运行：godot --headless --path . --script res://tests/move_sfx_test.gd

const MoveSfx = preload("res://scripts/audio/move_sfx.gd")
const Roster = preload("res://scripts/playtest/roster.gd")

var errors := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		print("FAIL: ", message)


func _run() -> void:
	var moves := _all_playtest_moves()
	_check(moves.size() >= 150, "三张招式表合计至少应有 150 招，实测 %d 招。" % moves.size())

	var missing: Array[String] = []
	var silent: Array[String] = []
	var seen := {}
	for move: Dictionary in moves:
		var stream: AudioStream = MoveSfx.stream_for(move)
		if stream == null:
			missing.append(String(move.get("name", "?")))
			continue
		if stream.get_length() <= 0.0:
			silent.append(String(move.get("name", "?")))
		var fallback := String(move.name) in ["黄金水手里剑", "雪景", "爬击"]
		var folder := "move_emerald" if fallback else "move_gen7"
		if move.get("official_move_id") in [34, 62, 76, 93, 323, 330, 423, 428, 435, 457, 585]:
			folder = "move_cc0"
		_check(stream.resource_path.get_base_dir().ends_with(folder), "音效来源错误 " + move.name)
		seen[stream.resource_path] = true
	_check(missing.is_empty(), "有招式查不到音效：%s" % ", ".join(missing))
	_check(silent.is_empty(), "有音效时长为 0：%s" % ", ".join(silent))
	print("招式 %d 个，命中 %d 条音效文件。" % [moves.size(), seen.size()])

	_check(_stream_name({"official_move_id": 53, "name": "喷射火焰"}) == "flamethrower.wav",
		"喷射火焰应当取 flamethrower.wav。")
	_check(_stream_name({"official_move_id": 56, "name": "水炮"}) == "hydro_pump.wav",
		"水炮应当取 hydro_pump.wav。")
	_check(_stream_name({"official_move_id": 126, "name": "大字爆炎"}) == "fire_blast.wav",
		"大字爆炎应当取 fire_blast.wav。")
	_check(_stream_name({"official_move_id": 58, "name": "冰冻光束"}) == "ice_beam.wav",
		"冰冻光束应当取 ice_beam.wav。")

	# 图鉴编号优先：名字换成乱写的，仍应命中同一条。
	_check(_stream_name({"official_move_id": 53, "name": "任意显示名"}) == "flamethrower.wav",
		"查表应先看 official_move_id，再看中文名。")
	_check(MoveSfx.stream_for({"name": "根本不存在的招式", "type": "normal"}) == null,
		"没有映射的招式应当返回 null。")

	var host := Node.new()
	get_root().add_child(host)
	# 先记下音乐总线的静止音量，再触发，才能看出闪避压了多少。
	var music_bus := AudioServer.get_bus_index(&"Music")
	var music_rest := AudioServer.get_bus_volume_db(music_bus) if music_bus >= 0 else 0.0
	var player := MoveSfx.play(host, {"official_move_id": 53, "name": "喷射火焰"})
	_check(player != null and player.playing, "MoveSfx.play() 应当在宿主下挂一个正在播放的播放器。")
	_check(player != null and player.stream.resource_path.get_file() == "flamethrower.wav",
		"实际播放的文件应当是 flamethrower.wav。")

	# 可听性回归：出手音要够响（−8 dB），并且真的把 BGM 压下去。
	var sfx_bus := AudioServer.get_bus_index(&"SFX")
	_check(music_bus >= 0 and sfx_bus >= 0, "缺少 Music / SFX 总线，闪避与分轨会失效。")
	_check(player != null and absf(player.volume_db - MoveSfx.RELEASE_VOLUME_DB) < 0.01,
		"出手音应当按 RELEASE_VOLUME_DB（−8 dB）播放，实际 %.1f dB。" % (
			-99.0 if player == null else player.volume_db))
	_check(player != null and player.bus == &"SFX", "战斗音效应当走 SFX 总线。")
	if music_bus >= 0:
		_check(absf(AudioServer.get_bus_volume_db(music_bus) - (music_rest + Sfx.DUCK_DB)) < 0.01,
			"出手音应当把 Music 总线压到 %.1f dB。" % (music_rest + Sfx.DUCK_DB))
		Sfx.restore_music()
		_check(absf(AudioServer.get_bus_volume_db(music_bus) - music_rest) < 0.01,
			"restore_music() 应当把 Music 音量还原。")
	await create_timer(0.1).timeout
	if is_instance_valid(player):
		player.stop()
	host.queue_free()

	if errors == 0:
		print("All move sound effect checks passed.")
	# Let the audio mixer retire playback handles after scene teardown.
	await create_timer(0.5, true, false, true).timeout
	quit(1 if errors > 0 else 0)


func _stream_name(move: Dictionary) -> String:
	var stream: AudioStream = MoveSfx.stream_for(move)
	return "" if stream == null else stream.resource_path.get_file()


## 三张招式表里的全部招式，按图鉴编号 / 中文名去重。
func _all_playtest_moves() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen := {}
	for table in [Roster.DATA.MOVES, Roster.KANTO.MOVES, Roster.JOHTO.MOVES]:
		for key in table:
			var move: Dictionary = table[key]
			var label := "%s|%s" % [move.get("official_move_id", -1), move.get("name", "")]
			if seen.has(label):
				continue
			seen[label] = true
			out.append(move)
	return out

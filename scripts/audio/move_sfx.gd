class_name MoveSfx
extends RefCounted
## 未收录的招式沿用绿宝石音效。
const CLASH_DECISIVE = preload("res://assets/audio/sfx/clash/decisive.wav")
const CLASH_TIE = preload("res://assets/audio/sfx/clash/tie.wav")
const Gen7 = preload("res://scripts/audio/gen7_sfx.gd")
const Table = preload("res://scripts/audio/move_sfx_table.gd")

## 出手音峰值统一为 0.82。
const RELEASE_VOLUME_DB := -8.0

## 同一条音效的最小重复间隔，避免多段招式在同一帧里叠出多个播放器。
const RETRIGGER_MS := 40

static var _last_played := {}
static var _warned := {}

# 每场战斗只保留一个出手声部。近战可能出手即命中，留出可辨认的起音。
const ATTACK_SECONDS := 0.085
const MAX_SECONDS := 0.80
const FADE_SECONDS := 0.045
var _voice: AudioStreamPlayer
var _envelope: Tween
var _cast: Dictionary
var _started_ms := 0
var _player_frame := -1
var clash_voices: Array[AudioStreamPlayer] = []


func begin_cast(host: Node, move: Dictionary, cast: Dictionary, frame: int, is_player: bool, windup_frames := 0) -> void:
	if not is_player and _player_frame == frame:
		return
	var next := play(host, move)
	if next == null:
		return
	if is_player:
		_player_frame = frame
	# 新招接管时取消上一条音量曲线，旧声部只做极短的防爆音淡出。
	_fade_after(0.0, 0.025)
	_envelope = null
	_voice = next
	_cast = cast
	_started_ms = Time.get_ticks_msec()
	_fade_after(maxf(MAX_SECONDS, windup_frames / 60.0 + 0.25) - FADE_SECONDS, FADE_SECONDS)


func contact(cast: Variant) -> void:
	# 迟到的弹体和多段攻击只能结束自己的出手音。
	if cast == null or not is_same(cast, _cast):
		return
	_cast = {}
	var elapsed := (Time.get_ticks_msec() - _started_ms) / 1000.0
	_fade_after(maxf(0.0, ATTACK_SECONDS - elapsed), FADE_SECONDS)


func _fade_after(delay: float, duration: float) -> void:
	if not is_instance_valid(_voice) or not _voice.playing:
		return
	if _envelope != null and _envelope.is_valid():
		_envelope.kill()
	_envelope = _voice.create_tween()
	_envelope.tween_property(_voice, "volume_db", -60.0, duration).set_delay(delay)
	_envelope.tween_callback(_voice.stop)
	_envelope.tween_callback(_voice.queue_free)


## 取某个招式对应的音效；没有映射时返回 null。
static func stream_for(move: Dictionary) -> AudioStream:
	if move.is_empty():
		return null
	var move_id := int(move.get("official_move_id", -1))
	if Gen7.BY_ID.has(move_id):
		return Gen7.BY_ID[move_id]
	if move_id >= 0 and Table.BY_MOVE_ID.has(move_id):
		return Table.BY_MOVE_ID[move_id]
	var display_name := String(move.get("name", ""))
	if Gen7.BY_NAME.has(display_name):
		return Gen7.BY_NAME[display_name]
	if Table.BY_NAME.has(display_name):
		return Table.BY_NAME[display_name]
	return null


## 招式起手时播一次专属音效；未映射或宿主不在树中时静默返回 null。
static func play(host: Node, move: Dictionary, volume_db: float = RELEASE_VOLUME_DB) -> AudioStreamPlayer:
	if host == null or move.is_empty() or not host.is_inside_tree():
		return null
	var stream := stream_for(move)
	if stream == null:
		_warn_missing(move)
		return null
	var now := Time.get_ticks_msec()
	var key := stream.resource_path
	if _last_played.has(key) and now - int(_last_played[key]) < RETRIGGER_MS:
		return null
	_last_played[key] = now
	return Sfx.play_battle(host, stream, volume_db)


static func _warn_missing(move: Dictionary) -> void:
	if not OS.is_debug_build():
		return
	var label := "%s（%s）" % [String(move.get("name", "?")), String(move.get("type", "?"))]
	if _warned.has(label):
		return
	_warned[label] = true
	push_warning("招式没有专属音效，已静默跳过：%s" % label)


# 多段弹体同时对撞只混一组。独立声部允许起手后立即对撞，不受重复播放间隔影响。
func begin_clash(host: Node, first: Dictionary, second: Dictionary) -> void:
	_fade_after(0.0, 0.025)
	_cast = {}
	_envelope = null
	_voice = null
	var streams: Array[AudioStream] = []
	for move in [first, second]:
		var stream := stream_for(move)
		if stream != null and not streams.has(stream):
			streams.append(stream)
	for stream in streams:
		var voice := AudioStreamPlayer.new()
		voice.stream = stream
		voice.bus = Sfx.SFX_BUS
		voice.volume_db = -15.0 if streams.size() > 1 else -10.0
		voice.pitch_scale = clampf(stream.get_length() / 2.5, 0.88, 1.08)
		host.add_child(voice)
		clash_voices.append(voice)
		voice.play()


func pulse_clash(pulse: int) -> void:
	for i in clash_voices.size():
		var voice := clash_voices[i]
		if not is_instance_valid(voice):
			continue
		# 随画面震动交替突出两方。短音仅在已经结束后补播。
		voice.volume_db = -10.0 if clash_voices.size() == 1 else (-13.0 if i == pulse % 2 else -18.0)
		if not voice.playing:
			voice.play()


func end_clash() -> void:
	for voice in clash_voices:
		if not is_instance_valid(voice):
			continue
		var fade := voice.create_tween()
		fade.tween_property(voice, "volume_db", -60.0, 0.055)
		fade.tween_callback(voice.stop)
		fade.tween_callback(voice.queue_free)
	clash_voices.clear()


# 只有正常结算才播放爆炸。战斗中断仅清理僵持声部。
func resolve_clash(host: Node, tied: bool) -> void:
	end_clash()
	Sfx.play_battle(host, CLASH_TIE if tied else CLASH_DECISIVE, -8.0)

class_name MoveSfx
extends RefCounted
## 未收录的招式沿用绿宝石音效。
const CLASH_DECISIVE = preload("res://assets/audio/sfx/clash/decisive.wav")
const CLASH_TIE = preload("res://assets/audio/sfx/clash/tie.wav")
# Existing CC0 mixes only; no musical track or original game recording is copied.
# Reuse licensed, already-project-resident CC0 effects (no additional recording).
# Reuse matching action timbres; none of these ten needs a Gen7 recording.
const TEN_CAST={
	231:preload("res://assets/audio/sfx/move_cc0/razor_shell_release.wav"),
	442:preload("res://assets/audio/sfx/move_cc0/meteor_mash_release.wav"),
	282:preload("res://assets/audio/sfx/move_cc0/focus_punch_interrupt.wav"),
	420:preload("res://assets/audio/sfx/move_cc0/ice_fang.wav"),
	359:preload("res://assets/audio/sfx/move_cc0/focus_punch_release.wav"),
	276:preload("res://assets/audio/sfx/move_cc0/dynamic_punch_release.wav"),
	224:preload("res://assets/audio/sfx/move_cc0/starter_signature/spirit_shackle_cast.wav"),
	533:preload("res://assets/audio/sfx/move_cc0/spacial_rend_release.wav"),
	229:preload("res://assets/audio/sfx/move_cc0/starter_signature/darkest_lariat_cast.wav"),
	369:preload("res://assets/audio/sfx/move_cc0/field_moves/vine_whip_cast.wav"),
}
const TEN_ICE_CLASH=preload("res://assets/audio/sfx/move_cc0/aurora_beam_clash.wav")
const TEN_CONTACT={
	231:preload("res://assets/audio/sfx/move_cc0/razor_shell_hit.wav"),
	442:preload("res://assets/audio/sfx/move_cc0/meteor_mash_hit.wav"),
	359:preload("res://assets/audio/sfx/move_cc0/focus_punch_hit.wav"),
	276:preload("res://assets/audio/sfx/move_cc0/dynamic_punch_hit.wav"),
	224:preload("res://assets/audio/sfx/move_cc0/starter_signature/spirit_shackle_hit.wav"),
	533:preload("res://assets/audio/sfx/move_cc0/spacial_rend_impact.wav"),
	229:preload("res://assets/audio/sfx/move_cc0/starter_signature/darkest_lariat_hit.wav"),
	369:preload("res://assets/audio/sfx/move_cc0/field_moves/vine_whip_hit.wav"),
	282:preload("res://assets/audio/sfx/move_cc0/starter_signature/drum_beating_hit.wav"),
	420:preload("res://assets/audio/sfx/move_cc0/ice_fang_impact.wav"),
}
const ULTIMATE_CAST={
	338:preload("res://assets/audio/sfx/move_cc0/field_moves/wood_hammer_cast.wav"),
	307:preload("res://assets/audio/sfx/move_cc0/eruption_release.wav"),
	308:preload("res://assets/audio/sfx/move_cc0/origin_pulse_release.wav")}
const ULTIMATE_HIT={
	338:preload("res://assets/audio/sfx/move_cc0/field_moves/wood_hammer_hit.wav"),
	307:preload("res://assets/audio/sfx/move_cc0/eruption_hit.wav"),
	308:preload("res://assets/audio/sfx/move_cc0/origin_pulse_impact.wav")}
const ULTIMATE_CLASH={
	307:preload("res://assets/audio/sfx/move_cc0/solar_beam_clash.wav"),
	308:preload("res://assets/audio/sfx/move_cc0/origin_pulse_clash.wav")}
const KINETIC_CAST={
	834:preload("res://assets/audio/sfx/move_cc0/water_spout_release.wav"),
	425:preload("res://assets/audio/sfx/move_cc0/starter_signature/spirit_shackle_cast.wav"),
	252:preload("res://assets/audio/sfx/move_cc0/dynamic_punch_release.wav"),
	315:preload("res://assets/audio/sfx/move_cc0/eruption_release.wav"),
	80:preload("res://assets/audio/sfx/move_cc0/field_moves/vine_whip_cast.wav"),
	68:preload("res://assets/audio/sfx/move_cc0/focus_punch_release.wav")}
const KINETIC_HIT={
	834:preload("res://assets/audio/sfx/move_cc0/water_spout_impact.wav"),
	425:preload("res://assets/audio/sfx/move_cc0/starter_signature/spirit_shackle_hit.wav"),
	252:preload("res://assets/audio/sfx/move_cc0/dynamic_punch_hit.wav"),
	315:preload("res://assets/audio/sfx/move_cc0/eruption_hit.wav"),
	80:preload("res://assets/audio/sfx/move_cc0/field_moves/vine_whip_hit.wav"),
	68:preload("res://assets/audio/sfx/move_cc0/focus_punch_hit.wav")}
const KINETIC_CLASH=preload("res://assets/audio/sfx/move_cc0/solar_beam_clash.wav")
const VVS_CAST = {
	574:preload("res://assets/audio/sfx/move_cc0/starter_signature/sparkling_aria_cast.wav"),
	410:preload("res://assets/audio/sfx/move_cc0/starter_signature/spirit_shackle_cast.wav"),
	245:preload("res://assets/audio/sfx/move_cc0/brave_bird_release.wav")}
const VVS_HIT = {
	574:preload("res://assets/audio/sfx/move_cc0/draining_kiss_hit.wav"),
	410:preload("res://assets/audio/sfx/move_cc0/starter_signature/snipe_shot_hit.wav"),
	245:preload("res://assets/audio/sfx/move_cc0/body_slam_impact.wav")}
const VVS_AIR_CLASH = preload("res://assets/audio/sfx/move_cc0/starter_signature/spirit_shackle_clash.wav")
const Gen7 = preload("res://scripts/audio/gen7_sfx.gd")
const Table = preload("res://scripts/audio/move_sfx_table.gd")
const FieldMoves = preload("res://scripts/audio/field_moves_sfx.gd")
const StarterSignature = preload("res://scripts/audio/starter_signature_sfx.gd")
const SixMove = preload("res://scripts/audio/six_move_sfx.gd")
const SevenMove = preload("res://scripts/audio/seven_move_sfx.gd")
const FourAttack = preload("res://scripts/audio/four_attack_sfx.gd")
const Onslaught = preload("res://scripts/audio/five_onslaught_sfx.gd")

## 出手音峰值统一为 0.82。
const RELEASE_VOLUME_DB := -8.0
const BEAM_BLAST = preload("res://assets/audio/sfx/move_gen7/hyper_beam_blast.wav")
const BEAM_CLASH = preload("res://assets/audio/sfx/move_gen7/hyper_beam_clash.wav")
# 开源及合成音效独立于游戏录音归档。起手、释放、命中和反伤由各自的实际事件触发。
const CC0_RELEASE := {
	505: preload("res://assets/audio/sfx/move_cc0/heal_pulse.wav"),
	392: preload("res://assets/audio/sfx/move_cc0/aqua_ring.wav"),
	355: preload("res://assets/audio/sfx/move_cc0/roost.wav"),
	113: preload("res://assets/audio/sfx/move_cc0/light_screen.wav"),
	182: preload("res://assets/audio/sfx/move_cc0/protect.wav"),
	34: preload("res://assets/audio/sfx/move_cc0/body_slam.wav"),
	93: preload("res://assets/audio/sfx/move_cc0/confusion.wav"),
	423: preload("res://assets/audio/sfx/move_cc0/ice_fang.wav"),
	428: preload("res://assets/audio/sfx/move_cc0/zen_headbutt.wav"),
	435: preload("res://assets/audio/sfx/move_cc0/discharge.wav"),
	457: preload("res://assets/audio/sfx/move_cc0/head_smash.wav"),
	62: preload("res://assets/audio/sfx/move_cc0/aurora_beam.wav"),
	76: preload("res://assets/audio/sfx/move_cc0/solar_beam.wav"),
	323: preload("res://assets/audio/sfx/move_cc0/water_spout.wav"),
	330: preload("res://assets/audio/sfx/move_cc0/muddy_water.wav"),
	585: preload("res://assets/audio/sfx/move_cc0/moonblast.wav"),
	449: preload("res://assets/audio/sfx/move_cc0/judgment.wav"),
	618: preload("res://assets/audio/sfx/move_cc0/origin_pulse.wav"),
	459: preload("res://assets/audio/sfx/move_cc0/roar_of_time.wav"),
	460: preload("res://assets/audio/sfx/move_cc0/spacial_rend.wav"),
}
const SOLAR_CHARGE = preload("res://assets/audio/sfx/move_cc0/solar_beam_charge.wav")
const CC0_FLIGHT := {
	62: preload("res://assets/audio/sfx/move_cc0/aurora_beam_release.wav"),
	76: preload("res://assets/audio/sfx/move_cc0/solar_beam_release.wav"),
	323: preload("res://assets/audio/sfx/move_cc0/water_spout_release.wav"),
	330: preload("res://assets/audio/sfx/move_cc0/muddy_water_release.wav"),
	585: preload("res://assets/audio/sfx/move_cc0/moonblast_release.wav"),
	449: preload("res://assets/audio/sfx/move_cc0/judgment_release.wav"),
	618: preload("res://assets/audio/sfx/move_cc0/origin_pulse_release.wav"),
	459: preload("res://assets/audio/sfx/move_cc0/roar_of_time_release.wav"),
	460: preload("res://assets/audio/sfx/move_cc0/spacial_rend_release.wav"),
}
const CC0_CLASH := {
	62: preload("res://assets/audio/sfx/move_cc0/aurora_beam_clash.wav"),
	76: preload("res://assets/audio/sfx/move_cc0/solar_beam_clash.wav"),
	323: preload("res://assets/audio/sfx/move_cc0/water_spout_clash.wav"),
	330: preload("res://assets/audio/sfx/move_cc0/muddy_water_clash.wav"),
	585: preload("res://assets/audio/sfx/move_cc0/moonblast_clash.wav"),
	618: preload("res://assets/audio/sfx/move_cc0/origin_pulse_clash.wav"),
	459: preload("res://assets/audio/sfx/move_cc0/roar_of_time_clash.wav"),
	460: preload("res://assets/audio/sfx/move_cc0/spacial_rend_clash.wav"),
}
const CC0_NAMES := {
	"治愈波动": 505, "水流环": 392, "羽栖": 355, "光墙": 113, "守住": 182,
	"制裁光砾": 449, "根源波动": 618, "时光咆哮": 459, "亚空裂斩": 460,
	"极光束": 62, "日光束": 76, "喷水": 323, "浊流": 330, "月亮之力": 585,
	"泰山压顶": 34, "念力": 93, "冰冻牙": 423, "意念头锤": 428, "放电": 435, "双刃头锤": 457,
}
# 唱完不等于生效，只有实战事件才能触发结算音。
const STATUS_EVENTS := {
	"治愈波动/heal": [preload("res://assets/audio/sfx/move_cc0/heal_pulse_heal.wav"), -13.0],
	"水流环/heal": [preload("res://assets/audio/sfx/move_cc0/aqua_ring_heal.wav"), -17.0],
	"羽栖/heal": [preload("res://assets/audio/sfx/move_cc0/roost_heal.wav"), -12.0],
	"光墙/mitigate": [preload("res://assets/audio/sfx/move_cc0/light_screen_mitigate.wav"), -16.0],
	"光墙/break": [preload("res://assets/audio/sfx/move_cc0/light_screen_break.wav"), -11.0],
	"守住/block": [preload("res://assets/audio/sfx/move_cc0/protect_block.wav"), -9.0],
}
const HEAD_SMASH_RECOIL = preload("res://assets/audio/sfx/move_cc0/head_smash_recoil.wav")
const DISCHARGE_PULSE = preload("res://assets/audio/sfx/move_cc0/discharge_pulse.wav")
const SLAM_LAND = preload("res://assets/audio/sfx/move_cc0/body_slam_land.wav")
const WAVE_CLASH = preload("res://assets/audio/sfx/move_cc0/confusion_clash.wav")
const IMPACTS := {
	62: preload("res://assets/audio/sfx/move_cc0/aurora_beam_impact.wav"),
	76: preload("res://assets/audio/sfx/move_cc0/solar_beam_impact.wav"),
	323: preload("res://assets/audio/sfx/move_cc0/water_spout_impact.wav"),
	330: preload("res://assets/audio/sfx/move_cc0/muddy_water_impact.wav"),
	585: preload("res://assets/audio/sfx/move_cc0/moonblast_impact.wav"),
	34: preload("res://assets/audio/sfx/move_cc0/body_slam_impact.wav"),
	93: preload("res://assets/audio/sfx/move_cc0/confusion_impact.wav"),
	423: preload("res://assets/audio/sfx/move_cc0/ice_fang_impact.wav"),
	428: preload("res://assets/audio/sfx/move_cc0/zen_headbutt_impact.wav"),
	435: preload("res://assets/audio/sfx/move_cc0/discharge_impact.wav"),
	457: preload("res://assets/audio/sfx/move_cc0/head_smash_impact.wav"),
	583: preload("res://assets/audio/sfx/move_gen7/play_rough_impact.wav"),
	449: preload("res://assets/audio/sfx/move_cc0/judgment_impact.wav"),
	618: preload("res://assets/audio/sfx/move_cc0/origin_pulse_impact.wav"),
	459: preload("res://assets/audio/sfx/move_cc0/roar_of_time_impact.wav"),
	460: preload("res://assets/audio/sfx/move_cc0/spacial_rend_impact.wav"),
}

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
var _beam_charging := false
var _preparing_release := -1
var _player_frame := -1
var clash_voices: Array[AudioStreamPlayer] = []


func begin_cast(host: Node, move: Dictionary, cast: Dictionary, frame: int, is_player: bool, windup_frames := 0) -> void:
	if not is_player and _player_frame == frame:
		return
	var move_id := int(move.get("official_move_id", -1))
	if Onslaught.BY_ID.has(move_id):
		if move_id == 192:
			Onslaught.play(host, "zap_cannon", &"cast")
		return # Real launch and contact own the other cues.
	if SixMove.BY_ID.has(move_id) or SevenMove.BY_ID.has(move_id) or FourAttack.BY_ID.has(move_id):
		return # These batches use dedicated combat stage events.
	var charging: bool = move_id == 76 and cast.get("solar_phase") == "charge"
	var next := _play_stream(host, SOLAR_CHARGE, RELEASE_VOLUME_DB) if charging else play(host, move)
	if next == null:
		return
	if is_player:
		_player_frame = frame
	_beam_charging = next.stream == Gen7.BY_ID[63]
	_preparing_release = move_id if CC0_FLIGHT.has(move_id) and not charging else -1
	# 只同步前摇；飞行、对波及命中均原速，非晴天第一次日光束只聚能。
	if (_beam_charging or next.stream == CC0_RELEASE[435] or CC0_FLIGHT.has(move_id)) and windup_frames > 0:
		next.pitch_scale = clampf(next.stream.get_length() * 60.0 / windup_frames, 0.8, 1.3)
	var duration := maxf(MAX_SECONDS, windup_frames / 60.0 + 0.25)
	if move_id == 664:
		# Give the held vowel its natural tail on long shots; contact/cancel still fades it.
		duration = maxf(duration, next.stream.get_length())
	if next.stream == Gen7.BY_ID[583]:
		# 录音 0.4 秒后进入乱打声，长距离追踪时不能提前听到命中。
		duration = 0.39
	_take_voice(next, cast, duration)


func _take_voice(next: AudioStreamPlayer, cast: Dictionary, duration: float) -> void:
	# 新招接管时取消上一条音量曲线，旧声部只做极短的防爆音淡出。
	_fade_after(0.0, 0.025)
	_envelope = null
	_voice = next
	_cast = cast
	_started_ms = Time.get_ticks_msec()
	_fade_after(duration - FADE_SECONDS, FADE_SECONDS)


# 只有本次前摇真正发射后才开炮；换声、撤销或对波后的迟到事件不能再次起音。
func release_beam(host: Node, cast: Dictionary) -> void:
	if not _beam_charging or not is_same(cast, _cast):
		return
	_beam_charging = false
	var next := Sfx.play_battle(host, BEAM_BLAST, RELEASE_VOLUME_DB)
	if next != null:
		_take_voice(next, cast, MAX_SECONDS)
	else:
		contact(cast)


# 前摇、光束／水浪与扣血分离。换招、取消、对波、重复回调都不能引发第二次释放。
func release_five(host: Node, move: Dictionary, cast: Dictionary, hp_ratio := 1.0) -> void:
	_release_prepared(host, move, cast, hp_ratio)


func release_legendary(host: Node, move: Dictionary, cast: Dictionary) -> void:
	_release_prepared(host, move, cast, 1.0)


func _release_prepared(host: Node, move: Dictionary, cast: Dictionary, hp_ratio: float) -> void:
	if _preparing_release < 0 or _preparing_release != move.get("official_move_id") or not is_same(cast, _cast):
		return
	var stream: AudioStream = CC0_FLIGHT[_preparing_release]
	var gain := RELEASE_VOLUME_DB
	if _preparing_release == 323:
		gain -= 6.0 * (1.0 - clampf(hp_ratio, 0.0, 1.0))
	_preparing_release = -1
	var next := Sfx.play_battle(host, stream, gain)
	if next != null:
		_take_voice(next, cast, stream.get_length())
	else:
		contact(cast)


func has_impact(move: Dictionary) -> bool:
	if move.get("ten_move",false):return TEN_CONTACT.has(move.official_move_id)
	if move.get("starter_ultimate",false):return ULTIMATE_HIT.has(move.official_move_id)
	if move.get("kinetic_six",false):return KINETIC_HIT.has(move.official_move_id)
	if move.get("voice_vacuum_speed",false): return VVS_HIT.has(move.official_move_id)
	if FieldMoves.BY_ID.has(FieldMoves.id_for(move)):
		return FieldMoves.stream_for(FieldMoves.id_for(move), &"hit") != null
	return StarterSignature.BY_ID.has(StarterSignature.move_id_for(move)) or IMPACTS.has(move.get("official_move_id")) or SixMove.BY_ID.has(move.get("official_move_id")) \
		or SevenMove.BY_ID.has(move.get("official_move_id")) or FourAttack.BY_ID.has(move.get("official_move_id")) \
		or Onslaught.BY_ID.has(move.get("official_move_id"))


# 闪避、免疫、替身只听到较低的地鸣。提前中断不会走到落地事件。
func slam_land(host: Node, cast: Dictionary) -> void:
	contact(cast)
	Sfx.play_battle(host, SLAM_LAND, -14.0)


# 放电炸开的主脉冲由实际释放触发，不依赖是否命中；命中层另走 rush_impact。
func discharge(host: Node, cast: Dictionary) -> void:
	contact(cast)
	Sfx.play_battle(host, DISCHARGE_PULSE, -10.0)


# 反震与撞击可以在同帧发生；仅实际结算反伤才调此声部。
func head_smash_recoil(host: Node) -> void:
	Sfx.play_battle(host, HEAD_SMASH_RECOIL, -17.0)


# 占用原有单次命中音的位置，沿用克制音量层级，不再叠一声通用打击。
func rush_impact(host: Node, move: Dictionary, type_multiplier: float) -> AudioStreamPlayer:
	var move_id := int(move.get("official_move_id", -1))
	if move.get("ten_move",false) and TEN_CONTACT.has(move_id):
		return Sfx.play_battle(host,TEN_CONTACT[move_id],-11.0 if type_multiplier>1 else (-15.0 if type_multiplier<1 else -13.0))
	if move.get("starter_ultimate",false) and ULTIMATE_HIT.has(move_id):return Sfx.play_battle(host,ULTIMATE_HIT[move_id],-11.0 if type_multiplier>1 else (-15.0 if type_multiplier<1 else -13.0))
	if move.get("kinetic_six",false) and KINETIC_HIT.has(move_id):
		return Sfx.play_battle(host,KINETIC_HIT[move_id],-11.0 if type_multiplier>1 else (-15.0 if type_multiplier<1 else -13.0))
	if move.get("voice_vacuum_speed",false) and VVS_HIT.has(move_id):
		return Sfx.play_battle(host,VVS_HIT[move_id],-11.0 if type_multiplier>1 else (-15.0 if type_multiplier<1 else -13.0))
	var field_hit := FieldMoves.stream_for(FieldMoves.id_for(move), &"hit")
	if field_hit != null:
		var gain := -11.0 if type_multiplier > 1.0 else (-15.0 if type_multiplier < 1.0 else -13.0)
		return Sfx.play_battle(host, field_hit, gain)
	var signature_hit := StarterSignature.stream_for(StarterSignature.move_id_for(move), &"hit")
	if signature_hit != null:
		var gain := -11.0 if type_multiplier > 1.0 else (-15.0 if type_multiplier < 1.0 else -13.0)
		return Sfx.play_battle(host, signature_hit, gain)
	if Onslaught.BY_ID.has(move_id):
		return Onslaught.play(host, Onslaught.BY_ID[move_id], &"impact", type_multiplier)
	if SixMove.BY_ID.has(move_id):
		return SixMove.play(host, move_id, &"hit", type_multiplier)
	if SevenMove.BY_ID.has(move_id):
		return SevenMove.play(host, move_id, &"hit", type_multiplier)
	if FourAttack.BY_ID.has(move_id):
		return FourAttack.play(host, move_id, &"hit", type_multiplier)
	var stream: AudioStream = IMPACTS.get(move.get("official_move_id"))
	if stream == null:
		return null
	var volume := -11.0 if type_multiplier > 1.0 else (-15.0 if type_multiplier < 1.0 else -13.0)
	if move.get("official_move_id") == 585:
		volume -= 3.0  # 月环尾韵比常规命中更长，给光流留空间。
	# 时光咆哮命中时只压背景乐，沿用共用的 180 ms 恢复令牌，不改变其他音效。
	var music_duck := -12.0 if move.get("official_move_id") == 459 else Sfx.DUCK_DB
	return Sfx.play_battle(host, stream, volume, 1.0, music_duck)


func contact(cast: Variant) -> void:
	# 迟到的弹体和多段攻击只能结束自己的出手音。
	if cast == null or not is_same(cast, _cast):
		return
	_cast = {}
	_beam_charging = false
	_preparing_release = -1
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
const FIELD_AUDIO := {
	"青草滑梯": preload("res://assets/audio/sfx/terrain_links/grassy_glide.wav"),
	"精神剑": preload("res://assets/audio/sfx/terrain_links/psyblade.wav"),
	"冰旋": preload("res://assets/audio/sfx/terrain_links/ice_spinner.wav"),
	"铁滚轮": preload("res://assets/audio/sfx/terrain_links/steel_roller.wav"),
	"广域战力": preload("res://assets/audio/sfx/terrain_links/expanding_force.wav"),
	"大地波动": preload("res://assets/audio/sfx/terrain_links/terrain_pulse.wav"),
	"电力上升": preload("res://assets/audio/sfx/terrain_links/rising_voltage.wav"),
	"薄雾炸裂": preload("res://assets/audio/sfx/terrain_links/misty_explosion.wav"),
	"花疗": preload("res://assets/audio/sfx/terrain_links/floral_healing.wav"),
	"清除浓雾": preload("res://assets/audio/sfx/terrain_links/defog.wav"),
	"保护色": preload("res://assets/audio/sfx/terrain_links/camouflage.wav"),
	"自然之力": preload("res://assets/audio/sfx/terrain_links/nature_power.wav"),
	"秘密之力": preload("res://assets/audio/sfx/terrain_links/secret_power.wav"),
	"狼啸石牙飓风暴": preload("res://assets/audio/sfx/terrain_links/splintered_stormshards.wav"),
	"起源超新星大爆炸": preload("res://assets/audio/sfx/terrain_links/genesis_supernova.wav"),
	"超极巨旋风袭卷": preload("res://assets/audio/sfx/terrain_links/wind_rage.wav"),
}

static func stream_for(move: Dictionary) -> AudioStream:
	if move.is_empty():
		return null
	var move_id := int(move.get("official_move_id", -1))
	if move.get("ten_move",false) and TEN_CAST.has(move_id):return TEN_CAST[move_id]
	if move.get("starter_ultimate",false) and ULTIMATE_CAST.has(move_id):return ULTIMATE_CAST[move_id]
	if move.get("kinetic_six",false) and KINETIC_CAST.has(move_id):return KINETIC_CAST[move_id]
	if move.get("voice_vacuum_speed",false) and VVS_CAST.has(move_id):
		return VVS_CAST[move_id]
	var field_cast := FieldMoves.stream_for(FieldMoves.id_for(move), &"cast")
	if field_cast != null:
		return field_cast
	var signature_cast := StarterSignature.stream_for(StarterSignature.move_id_for(move), &"cast")
	if signature_cast != null:
		return signature_cast
	if FIELD_AUDIO.has(move.get("name","")):
		return FIELD_AUDIO[move.name]
	if move_id in [759,767,769,773]:
		return Gen7.BY_ID[{759:604,767:581,769:678,773:580}[move_id]]
	if SixMove.BY_ID.has(move_id):
		return SixMove.stream_for(move_id, &"enter" if move_id == 566 else &"release")
	if SevenMove.BY_ID.has(move_id):
		return SevenMove.stream_for(move_id, &"release")
	if FourAttack.BY_ID.has(move_id):
		return FourAttack.stream_for(move_id, &"release")
	if Onslaught.BY_ID.has(move_id):
		return Onslaught.preview_for_id(move_id)
	var onslaught_preview_id: int = Onslaught.IDS_BY_NAME.get(move.get("name", ""), -1)
	if onslaught_preview_id >= 0:
		return Onslaught.preview_for_id(onslaught_preview_id)
	if CC0_RELEASE.has(move_id):
		return CC0_RELEASE[move_id]
	if Gen7.BY_ID.has(move_id):
		return Gen7.BY_ID[move_id]
	if move_id >= 0 and Table.BY_MOVE_ID.has(move_id):
		return Table.BY_MOVE_ID[move_id]
	var display_name := String(move.get("name", ""))
	if SixMove.IDS_BY_NAME.has(display_name):
		var preview_id: int = SixMove.IDS_BY_NAME[display_name]
		return SixMove.stream_for(preview_id, &"enter" if preview_id == 566 else &"release")
	if SevenMove.IDS_BY_NAME.has(display_name):
		return SevenMove.stream_for(SevenMove.IDS_BY_NAME[display_name], &"release")
	if FourAttack.IDS_BY_NAME.has(display_name):
		return FourAttack.stream_for(FourAttack.IDS_BY_NAME[display_name], &"release")
	if CC0_NAMES.has(display_name):
		return CC0_RELEASE[CC0_NAMES[display_name]]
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
	return _play_stream(host, stream, volume_db)


## 实际回复、减伤、拆幕或格挡才播；沿用总线限流，回复不重新压背景乐。
static func play_field_detail(host: Node, move_id: int, phase: StringName) -> AudioStreamPlayer:
	return FieldMoves.detail(host, move_id, phase)


static func play_status(host: Node, move_name: String, event: String) -> AudioStreamPlayer:
	var cue: Array = STATUS_EVENTS.get(move_name + "/" + event, [])
	if cue.is_empty():
		return null
	if event == "heal":
		return Sfx.play(host, cue[0], cue[1])
	return Sfx.play_battle(host, cue[0], cue[1])


static func _play_stream(host: Node, stream: AudioStream, volume_db: float) -> AudioStreamPlayer:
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
	_beam_charging = false
	_preparing_release = -1
	_envelope = null
	_voice = null
	var streams: Array[AudioStream] = []
	var signature_beds: Array[AudioStream] = []
	for move in [first, second]:
		var stream := stream_for(move)
		var signature_clash := StarterSignature.stream_for(StarterSignature.move_id_for(move), &"clash")
		if signature_clash == null:
			signature_clash = FieldMoves.stream_for(FieldMoves.id_for(move), &"clash")
		if move.get("starter_ultimate",false) and ULTIMATE_CLASH.has(move.official_move_id):signature_clash=ULTIMATE_CLASH[move.official_move_id]
		if move.get("ten_move",false) and move.official_move_id==420:signature_clash=TEN_ICE_CLASH
		if move.get("kinetic_six",false) and move.official_move_id==315:signature_clash=KINETIC_CLASH
		if move.get("voice_vacuum_speed",false) and move.official_move_id==410:
			signature_clash=VVS_AIR_CLASH
		if signature_clash != null:
			stream = signature_clash
			signature_beds.append(stream)
		elif stream == Gen7.BY_ID[63]:
			stream = BEAM_CLASH
		elif stream == CC0_RELEASE[93]:
			stream = WAVE_CLASH
		elif CC0_CLASH.has(move.get("official_move_id")):
			stream = CC0_CLASH[move.official_move_id]
		if stream != null and not streams.has(stream):
			streams.append(stream)
	for stream in streams:
		var voice := AudioStreamPlayer.new()
		voice.stream = stream
		voice.bus = Sfx.SFX_BUS
		voice.volume_db = -15.0 if streams.size() > 1 else -10.0
		if stream not in [BEAM_CLASH, WAVE_CLASH] and stream not in CC0_CLASH.values() and stream not in signature_beds:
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

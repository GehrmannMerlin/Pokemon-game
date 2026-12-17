class_name Sfx
extends RefCounted
## 上游 pokeemerald 音效的统一播放入口。
##
## 资源来源：`third_party/pokeemerald_sound/sound/songs/midi/se_*.mid`（标准 MIDI），
## 由 `scripts/tools/render_pokeemerald_sfx.py` 按 m4a / mid2agb 的规则离线合成为
## 44.1 kHz 立体声 WAV，再由 `scripts/tools/archive_emerald_sfx.py` 按类别归档到
## `assets/audio/sfx/{ball,battle,move,field,item,ui,special}/`。
##
## 事件名、原作触发时机与归档对照见 `docs/pokeemerald_sfx_integration.md`。
##
## 这里只做「按事件播放」的薄封装，不注册 autoload：
## 测试脚本用 `extends SceneTree` 运行，autoload 会破坏它们。
##
## 用法：
##     Sfx.play(self, Sfx.SELECT)
##     Sfx.play(self, Sfx.FAINT, -6.0)
##     Sfx.play_battle(self, Sfx.BATTLE_SURF, -6.0)   # 战斗里用这条，会做音乐闪避

# ── 精灵球（ball/）──
const BALL_THROW := preload("res://assets/audio/sfx/ball/se_ball_throw.wav")
const BALL_OPEN := preload("res://assets/audio/sfx/ball/se_ball_open.wav")
const BALL_RECALL := preload("res://assets/audio/sfx/ball/se_ball_recall.wav")
## 球摇晃 / 球关闭。原作没有单独的「捕捉成功」音效：捕捉靠这条摇晃音 + 锁定，
## 成功提示走的是 BGM（MUS_CAUGHT），所以 BALL_CATCH 与 BALL_SHAKE 指向同一条。
const BALL_SHAKE := preload("res://assets/audio/sfx/ball/se_ball_shake.wav")
const BALL_CATCH := preload("res://assets/audio/sfx/ball/se_ball_shake.wav")
const BALL_BOUNCE_1 := preload("res://assets/audio/sfx/ball/se_ball_bounce_1.wav")
const BALL_BOUNCE_2 := preload("res://assets/audio/sfx/ball/se_ball_bounce_2.wav")
const BALL_BOUNCE_3 := preload("res://assets/audio/sfx/ball/se_ball_bounce_3.wav")
const BALL_BOUNCE_4 := preload("res://assets/audio/sfx/ball/se_ball_bounce_4.wav")
const BALL_TRAY_ENTER := preload("res://assets/audio/sfx/ball/se_ball_tray_enter.wav")
const BALL_TRAY_BALL := preload("res://assets/audio/sfx/ball/se_ball_tray_ball.wav")
const BALL_TRAY_EXIT := preload("res://assets/audio/sfx/ball/se_ball_tray_exit.wav")

# ── 战斗（battle/）──
const HIT_NORMAL := preload("res://assets/audio/sfx/battle/se_hit_normal.wav")
const HIT_SUPER := preload("res://assets/audio/sfx/battle/se_hit_super.wav")
const HIT_WEAK := preload("res://assets/audio/sfx/battle/se_hit_weak.wav")
const FAINT := preload("res://assets/audio/sfx/battle/se_faint.wav")
const LOW_HEALTH := preload("res://assets/audio/sfx/battle/se_low_health.wav")
const EXP := preload("res://assets/audio/sfx/battle/se_exp.wav")
const EXP_MAX := preload("res://assets/audio/sfx/battle/se_exp_max.wav")
const FLEE := preload("res://assets/audio/sfx/battle/se_flee.wav")
const BANG := preload("res://assets/audio/sfx/battle/se_bang.wav")

# ── 技能：按属性（move/）──
const MOVE_FIRE := preload("res://assets/audio/sfx/move/se_move_fire.wav")
const MOVE_FIRE_LIGHT := preload("res://assets/audio/sfx/move/se_move_fire_light.wav")
const MOVE_FIRE_PUNCH := preload("res://assets/audio/sfx/move/se_move_fire_punch.wav")
const MOVE_FIRE_WHEEL := preload("res://assets/audio/sfx/move/se_move_fire_wheel.wav")
const MOVE_FIRE_WAVE := preload("res://assets/audio/sfx/move/se_move_fire_wave.wav")
const MOVE_FIRE_SACRED := preload("res://assets/audio/sfx/move/se_move_fire_sacred.wav")
const MOVE_WATER := preload("res://assets/audio/sfx/move/se_move_water.wav")
const MOVE_WATER_CANNON := preload("res://assets/audio/sfx/move/se_move_water_cannon.wav")
const MOVE_WATER_BEAM := preload("res://assets/audio/sfx/move/se_move_water_beam.wav")
const MOVE_WATER_BUBBLE := preload("res://assets/audio/sfx/move/se_move_water_bubble.wav")
const MOVE_WATER_WAVE := preload("res://assets/audio/sfx/move/se_move_water_wave.wav")
const MOVE_ELECTRIC := preload("res://assets/audio/sfx/move/se_move_electric.wav")
const MOVE_ELECTRIC_WAVE := preload("res://assets/audio/sfx/move/se_move_electric_wave.wav")
const MOVE_ELECTRIC_STORM := preload("res://assets/audio/sfx/move/se_move_electric_storm.wav")
const MOVE_ELECTRIC_CHARGE := preload("res://assets/audio/sfx/move/se_move_electric_charge.wav")
const MOVE_ICE := preload("res://assets/audio/sfx/move/se_move_ice.wav")
const MOVE_ICE_WIND := preload("res://assets/audio/sfx/move/se_move_ice_wind.wav")
const MOVE_ICE_HAIL := preload("res://assets/audio/sfx/move/se_move_ice_hail.wav")
const MOVE_EXPLOSION := preload("res://assets/audio/sfx/move/se_move_explosion.wav")
const MOVE_SELF_DESTRUCT := preload("res://assets/audio/sfx/move/se_move_self_destruct.wav")
const MOVE_SLASH := preload("res://assets/audio/sfx/move/se_move_slash.wav")
const MOVE_SCRATCH := preload("res://assets/audio/sfx/move/se_move_scratch.wav")
const MOVE_RAZOR := preload("res://assets/audio/sfx/move/se_move_razor.wav")

# ── 战斗动作 / 特效（move_emerald/，与招式映射表同源）──
## 除水炮外，战斗里的动作与特效音一率用原作 SE，与 `scripts/audio/move_sfx_table.gd`
## 里同一招的映射保持一致，不再使用项目自制的合成音。
## 编号同样是 songs.h 的十六进制值，例如 SE_M_SURF = 163 = 0xA3。
const BATTLE_SURF := preload("res://assets/audio/sfx/move_emerald/emerald_00A3.wav")
## SE_M_BUBBLE：冲浪起手的水花。用 0.32 s 的短促水泡音接手，
## 避免和后面 1.65 s 的 SE_M_SURF 长音叠成两层。
const BATTLE_BUBBLE := preload("res://assets/audio/sfx/move_emerald/emerald_007D.wav")
## SE_M_RAZOR_WIND：金属爪挥击（与原作金属爪动画一致）。
const BATTLE_CLAW := preload("res://assets/audio/sfx/move_emerald/emerald_0088.wav")
## SE_M_STRENGTH：岩石封锁把岩石抬起来的那一下。
const BATTLE_ROCK := preload("res://assets/audio/sfx/move_emerald/emerald_00D6.wav")
## SE_M_EARTHQUAKE：全场震地。
const BATTLE_QUAKE := preload("res://assets/audio/sfx/move_emerald/emerald_00EA.wav")
## SE_M_MORNING_SUN：魔法闪耀的聚光（招式表里就是这么借的）。
const BATTLE_LIGHT := preload("res://assets/audio/sfx/move_emerald/emerald_00E4.wav")

# ── 地图（field/）──
const DOOR := preload("res://assets/audio/sfx/field/se_door.wav")
const WALL_HIT := preload("res://assets/audio/sfx/field/se_wall_hit.wav")
const JUMP := preload("res://assets/audio/sfx/field/se_jump.wav")
const WARP_IN := preload("res://assets/audio/sfx/field/se_warp_in.wav")
const WARP_OUT := preload("res://assets/audio/sfx/field/se_warp_out.wav")
const TELEPORT := preload("res://assets/audio/sfx/field/se_teleport.wav")
const SWITCH := preload("res://assets/audio/sfx/field/se_switch.wav")
const UNLOCK := preload("res://assets/audio/sfx/field/se_unlock.wav")
const FALL := preload("res://assets/audio/sfx/field/se_fall.wav")

# ── 道具（item/）──
const ITEM_USE := preload("res://assets/audio/sfx/item/se_item_use.wav")
const ITEM_HEAL := preload("res://assets/audio/sfx/item/se_item_heal.wav")
const ITEM_HEAL_BELL := preload("res://assets/audio/sfx/item/se_item_heal_bell.wav")
const ITEMFINDER := preload("res://assets/audio/sfx/item/se_itemfinder.wav")

# ── 界面（ui/）──
const SELECT := preload("res://assets/audio/sfx/ui/se_select.wav")
const CONFIRM := preload("res://assets/audio/sfx/ui/se_confirm.wav")
const CANCEL := preload("res://assets/audio/sfx/ui/se_cancel.wav")
const EXIT := preload("res://assets/audio/sfx/ui/se_exit.wav")
const CLICK := preload("res://assets/audio/sfx/ui/se_click.wav")
const WIN_OPEN := preload("res://assets/audio/sfx/ui/se_win_open.wav")
const SAVE := preload("res://assets/audio/sfx/ui/se_save.wav")
const SUCCESS := preload("res://assets/audio/sfx/ui/se_success.wav")
const FAILURE := preload("res://assets/audio/sfx/ui/se_failure.wav")
const DEX_SCROLL := preload("res://assets/audio/sfx/ui/se_dex_scroll.wav")
const DEX_PAGE := preload("res://assets/audio/sfx/ui/se_dex_page.wav")
const DEX_SEARCH := preload("res://assets/audio/sfx/ui/se_dex_search.wav")
const CARD := preload("res://assets/audio/sfx/ui/se_card.wav")

# ── 特殊（special/）──
const SHINY := preload("res://assets/audio/sfx/special/se_shiny.wav")
const EGG_HATCH := preload("res://assets/audio/sfx/special/se_egg_hatch.wav")
const ORB := preload("res://assets/audio/sfx/special/se_orb.wav")
const STATUS_POISON := preload("res://assets/audio/sfx/special/se_status_poison.wav")
const STATUS_TOXIC := preload("res://assets/audio/sfx/special/se_status_toxic.wav")
const STATUS_CONFUSE := preload("res://assets/audio/sfx/special/se_status_confuse.wav")
const STATUS_SLEEP := preload("res://assets/audio/sfx/special/se_status_sleep.wav")

## 招式属性 → 施法音。**当前战斗不调用**：起手阶段已改成静音，出手音由 `MoveSfx` 负责。
## 映射保留备查，以后要做「按属性出招音」时直接用 `for_type()` / `play_type()` 接回即可。
const TYPE_CAST_SFX := {
	"fire": MOVE_FIRE,
	"water": MOVE_WATER,
	"electric": MOVE_ELECTRIC,
	"ice": MOVE_ICE_WIND,
}

## 界面音效的默认音量。渲染结果已峰值归一到 0.89，再压低一档免得压过 BGM。
const UI_VOLUME_DB := -12.0
## 战斗音效的默认音量。**这是本轮听感修复的关键之一**：
## 原文这一档是 −8 dB，但原作 SE 的源文件峰值只有 0.12–0.38（约 −18 ~ −8 dBFS），
## 叠上负音量后几乎听不见，所以现在源文件也一并归一到 0.82，这一档再抬到 −8 → 见
## `scripts/tools/build_move_sfx_table.py` 的 `TARGET_PEAK`。
const BATTLE_VOLUME_DB := -8.0
## 属性施法音的默认音量。当前未接入战斗，留作备查。
const MOVE_VOLUME_DB := -8.0

## 音效总线：BGM 走 Music、音效走 SFX，闪避只压 Music，不动音效本身。
const SFX_BUS := &"SFX"
const MUSIC_BUS := &"Music"

## 同一条音效两次触发的最小间隔，避免按住方向键 / 多段命中时叠出几十个播放器。
## 界面 45 ms（滚动要跟手），战斗 55 ms（多段招式大约 3–4 帧一发，太快会整段静音）。
const RETRIGGER_MS := 45
const BATTLE_RETRIGGER_MS := 55
## 单个宿主同时存在的音效播放器上限，超了先停最早的一条。
const MAX_VOICES := 14
## 同一条音效最多同时叠几层；再多就会糊成一片噪音。
const MAX_STACK_PER_STREAM := 2

## 原作 SE 里 0.3–0.5 s 的短音，在混战里很容易被音乐的余响盖住。
## 低于这个时长的一次性音效放慢到 86%（约拉长 16%），并补 1.5 dB，
## 只动播放速度与音量，不改波形，听感仍是原作的方波味。
const SHORT_STREAM_SECONDS := 0.55
const SHORT_STREAM_PITCH := 0.86
const SHORT_STREAM_BOOST_DB := 1.5

## 战斗音效起播时把 BGM 压下去一点，让短音能透出来；180 ms 后自行还原。
## 用场景树计时器而不是 Tween：计时器挂在 host 的 SceneTree 上，
## 场景切换时随宿主一起释放，不会留下一条静态引用（那会在退出时报资源泄漏）。
## Godot 的音频服务器本身会对总线音量做短斜坡，直接改值不会有爆音。
const DUCK_DB := -4.5
const DUCK_HOLD_MS := 180

static var _last_played := {}
static var _music_rest_db := NAN
static var _duck_token := 0


## 界面 / 地图音效：不做音乐闪避，也不改变音高。
static func play(host: Node, stream: AudioStream, volume_db: float = UI_VOLUME_DB,
		pitch_scale: float = 1.0) -> AudioStreamPlayer:
	return _spawn(host, stream, volume_db, pitch_scale, false)


## 战斗音效：抬高音量、短音放慢、并把 BGM 短暂压下去一档。
static func play_battle(host: Node, stream: AudioStream, volume_db: float = BATTLE_VOLUME_DB,
		pitch_scale: float = 1.0, music_duck_db := DUCK_DB) -> AudioStreamPlayer:
	return _spawn(host, stream, volume_db, pitch_scale, true, music_duck_db)


# Only for distinct receipts paced and bounded by combat ticks (not an input preview).
static func play_volley_receipt(host: Node, stream: AudioStream, volume_db: float) -> AudioStreamPlayer:
	return _spawn(host, stream, volume_db, 1.0, false, DUCK_DB, 5)


static func _spawn(host: Node, stream: AudioStream, volume_db: float, pitch_scale: float,
		battle: bool, music_duck_db := DUCK_DB, volley_stack := 0) -> AudioStreamPlayer:
	if host == null or stream == null or not host.is_inside_tree():
		return null
	var path := stream.resource_path
	var now := Time.get_ticks_msec()
	var window := BATTLE_RETRIGGER_MS if battle else RETRIGGER_MS
	if volley_stack == 0 and _last_played.has(path) and now - int(_last_played[path]) < window:
		return null

	# 只对原作 SE 做「短音拉长」；水炮的自制音、宝可梦叫声都不动。
	if battle and path.begins_with("res://assets/audio/sfx/") and not (
			path.contains("/clash/") or path.contains("/move_gen7/") or path.contains("/move_cc0/") or
			path.contains("/move_emerald/") or stream in [HIT_NORMAL, HIT_SUPER, HIT_WEAK]):
		var length := stream.get_length()
		if length > 0.0 and length < SHORT_STREAM_SECONDS and is_equal_approx(pitch_scale, 1.0):
			pitch_scale = SHORT_STREAM_PITCH
			volume_db += SHORT_STREAM_BOOST_DB

	var voices := _voices_of(host)
	var stacked := 0
	for voice in voices:
		if voice.stream == stream:
			stacked += 1
	if stacked >= maxi(MAX_STACK_PER_STREAM, volley_stack):
		return null
	while voices.size() >= MAX_VOICES:
		var oldest: AudioStreamPlayer = voices.pop_front()
		if is_instance_valid(oldest):
			oldest.stop()
			oldest.queue_free()

	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch_scale
	player.bus = SFX_BUS if AudioServer.get_bus_index(SFX_BUS) >= 0 else &"Master"
	host.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
	_last_played[path] = now
	if battle:
		_duck_music(host, music_duck_db)
	return player


## 宿主下仍在播放的音效播放器（包括本类新建的、以及战斗脚本自己挂的）。
static func _voices_of(host: Node) -> Array[AudioStreamPlayer]:
	var out: Array[AudioStreamPlayer] = []
	for child in host.get_children():
		var player := child as AudioStreamPlayer
		if player != null and player.playing:
			out.append(player)
	return out


## 短暂压低 BGM，保证战斗音效透得出来；期间再有音效触发就续期（token 递增）。
static func _duck_music(host: Node, music_duck_db: float) -> void:
	var bus := AudioServer.get_bus_index(MUSIC_BUS)
	if bus < 0 or not is_instance_valid(host) or not host.is_inside_tree():
		return
	if is_nan(_music_rest_db):
		_music_rest_db = AudioServer.get_bus_volume_db(bus)
	_duck_token += 1
	var token := _duck_token
	AudioServer.set_bus_volume_db(bus, _music_rest_db + music_duck_db)
	var timer := host.get_tree().create_timer(DUCK_HOLD_MS / 1000.0)
	timer.timeout.connect(func() -> void:
		if token == _duck_token and not is_nan(_music_rest_db):
			AudioServer.set_bus_volume_db(bus, _music_rest_db)
	)


## 场景切换时调用：把音乐音量还原，并作废还没到期的闪避计时器。
static func restore_music() -> void:
	_duck_token += 1
	var bus := AudioServer.get_bus_index(MUSIC_BUS)
	if bus >= 0 and not is_nan(_music_rest_db):
		AudioServer.set_bus_volume_db(bus, _music_rest_db)


## 取某个招式属性对应的施法音；没有对应音效时返回 null。
static func for_type(move_type: String) -> AudioStream:
	return TYPE_CAST_SFX.get(move_type, null)


## 按招式属性播放施法音（fire / water / electric / ice），其他属性静默。
static func play_type(host: Node, move_type: String,
		volume_db: float = MOVE_VOLUME_DB) -> AudioStreamPlayer:
	var stream: AudioStream = for_type(move_type)
	if stream == null:
		return null
	return play_battle(host, stream, volume_db)

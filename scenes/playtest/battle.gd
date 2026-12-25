extends Node2D

signal exit_requested
signal rematch_requested
signal launcher_requested

const Roster = preload("res://scripts/playtest/roster.gd")
const HeldItems = preload("res://scripts/playtest/held_items.gd")
const HeldItemRules = preload("res://scripts/playtest/held_item_rules.gd")
const ItemAbilityRules = preload("res://scripts/playtest/item_ability_rules.gd")
const PokemonWeights = preload("res://scripts/playtest/pokemon_weights.gd")
const StatusMoveArt = preload("res://scenes/playtest/status_move_art.gd")
const FrenzyEnclosure = preload("res://scenes/playtest/frenzy_enclosure_runtime.gd")
const BlastBurnField = preload("res://scenes/playtest/blast_burn_field_runtime.gd")
const Ultimate = preload("res://scenes/playtest/starter_ultimate_runtime.gd")
const TenMoveSecondary=preload("res://scenes/playtest/ten_move_secondary.gd")
const TenMoveRuntime=preload("res://scenes/playtest/ten_move_runtime.gd")
const PacPreviewArt=preload("res://scenes/playtest/pac_preview_art.gd")
const PacBulkArt=preload("res://scenes/playtest/pac_bulk_art.gd")
const KineticSix = preload("res://scenes/playtest/kinetic_six_runtime.gd")
const VoiceVacuumSpeed = preload("res://scenes/playtest/voice_vacuum_speed_runtime.gd")
const Signature = preload("res://scenes/playtest/starter_signature_runtime.gd")
const FieldMoves = preload("res://scenes/playtest/followup_field_runtime.gd")
const BulldozeArea = preload("res://scenes/playtest/bulldoze_area.gd")
const DischargeArt = preload("res://scenes/playtest/discharge_art.gd")
const BodySlamArt = preload("res://scenes/playtest/body_slam_art.gd")
const CloseTechnique = preload("res://scenes/playtest/close_technique_effect.gd")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const FourAttackArt = preload("res://scenes/playtest/four_attack_art.gd")
const FiveOnslaughtSfx = preload("res://scripts/audio/five_onslaught_sfx.gd")
const FourAttackSfx = preload("res://scripts/audio/four_attack_sfx.gd")
const SevenAttackArt = preload("res://scenes/playtest/seven_attack_art.gd")
const SevenMoveSfx = preload("res://scripts/audio/seven_move_sfx.gd")
const SixMoveArt = preload("res://scenes/playtest/six_move_art.gd")
const BraveBirdArt = preload("res://scenes/playtest/brave_bird_art.gd")
const SkyAttackArt = preload("res://scenes/playtest/sky_attack_art.gd")
const SixMoveSfx = preload("res://scripts/audio/six_move_sfx.gd")
const LensBeam = preload("res://scenes/playtest/lens_beam_art.gd")
const Legendary = preload("res://scenes/playtest/legendary_effect.gd")
const FiveRanged = preload("res://scenes/playtest/five_ranged_effect.gd")
const Volley = preload("res://scenes/playtest/volley_effect.gd")
const Blade = preload("res://scenes/playtest/blade_effect.gd")
const Charged = preload("res://scenes/playtest/charged_attack_effect.gd")
const Electric = preload("res://scenes/playtest/electric_effect.gd")
const ImpactBeat = preload("res://scenes/playtest/impact_beat.gd")
const BondCinematic = preload("res://scenes/playtest/bond_cinematic.gd")
const IceBeamEffect = preload("res://scenes/playtest/ice_beam_effect.gd")
const Gleam = preload("res://scenes/playtest/dazzling_gleam_effect.gd")
## 战斗动作 / 特效音统一用原作 SE（水炮除外），常量来源见 scripts/audio/sfx.gd。
const EnergyBallEffect = preload("res://scenes/playtest/energy_ball_effect.gd")
const AuraSphereEffect = preload("res://scenes/playtest/aura_sphere_effect.gd")
const SeedBombEffect = preload("res://scenes/playtest/seed_bomb_effect.gd")
const LeafStormEffect = preload("res://scenes/playtest/leaf_storm_effect.gd")
const BlizzardEffect = preload("res://scenes/playtest/blizzard_effect.gd")
const PowerWhipEffect = preload("res://scenes/playtest/power_whip_effect.gd")
const PsyshockEffect = preload("res://scenes/playtest/psyshock_effect.gd")
const MagicalLeafEffect = preload("res://scenes/playtest/magical_leaf_effect.gd")
const FireBlastEffect = preload("res://scenes/playtest/fire_blast_effect.gd")
const WaterGunEffect = preload("res://scenes/playtest/water_gun_effect.gd")
const RockSlideEffect = preload("res://scenes/playtest/rock_slide_effect.gd")
const AirCutterEffect = preload("res://scenes/playtest/air_cutter_effect.gd")
const XScissorEffect = preload("res://scenes/playtest/x_scissor_effect.gd")
const MetalClawEffect = preload("res://scenes/playtest/metal_claw_effect.gd")
const ProjectilePath = preload("res://scenes/playtest/projectile_path.gd")
const RangedClashEffect = preload("res://scenes/playtest/ranged_clash_effect.gd")
const FlameChargeEffect = preload("res://scenes/playtest/flame_charge_effect.gd")
const LiquidationEffect = preload("res://scenes/playtest/liquidation_effect.gd")
const HorsepowerEffect = preload("res://scenes/playtest/horsepower_effect.gd")
const Martial = preload("res://scenes/playtest/martial_effect.gd")
const Rush = preload("res://scenes/playtest/directional_rush_art.gd")
const Ram = preload("res://scenes/playtest/ram_effect.gd")
const BlazeKickEffect = preload("res://scenes/playtest/blaze_kick_effect.gd")
const HydroPumpEffect = preload("res://scenes/playtest/hydro_pump_effect.gd")
const SurfWave = preload("res://scenes/playtest/surf_wave.gd")
const SurfEffect = preload("res://scenes/playtest/surf_effect.gd")
## 冲浪：起手用短促的泡沫音，出手用 1.65 s 的 SE_M_SURF，两条不会叠在一起。
const GoldenShurikenEffect = preload("res://scenes/playtest/golden_shuriken_effect.gd")
const GoldenShurikenPose = preload("res://scenes/playtest/golden_shuriken_pose.gd")
const EarthquakeEffect = preload("res://scenes/playtest/earthquake_effect.gd")
const GOLD_UNLOCK_USES := 5
const Hud = preload("res://scenes/playtest/battle_hud.gd")
const ArenaArt = preload("res://scenes/playtest/arena_art.gd")
const ArenaPerspective = preload("res://scenes/playtest/arena_perspective.gd")
const TrainingArena = preload("res://scenes/playtest/training_arena_3d.gd")
const ArenaScreen = preload("res://scenes/playtest/arena_screen.gd")
const FLOOR := ArenaArt.FLOOR
const STEP := 1.0 / 60.0
const STATUS_SCREEN_FRAMES := 5 * 10 * 60
const STATUS_WAVE_FRAMES := 27
const STATUS_AQUA_PERIOD := 3 * 60
const STATUS_ROOST_FRAMES := 45
const STATUS_GUARD_WINDUP := 6
const STATUS_GUARD_FRAMES := 27
const STATUS_GUARD_RECOVERY := 15
const STATUS_GUARD_COOLDOWN := 8 * 60
const GUARD_PIERCING_IDS := [364, 467, 566] # Feint, Shadow Force, Phantom Force
## 精灵球音效：上游 pokeemerald 的 se_ball_throw / se_ball_open / se_ball，
## 由 scripts/tools/render_pokeemerald_sfx.py 渲染到 assets/audio/sfx/。
## 原作里战斗换人走同一套球动画（PlayerHandleSwitchInAnim），没有专门的「切换」音效。
const RECALL_SOUND := Sfx.BALL_OPEN
const CLOSE_SOUND := Sfx.BALL_SHAKE
const THROW_SOUND := Sfx.BALL_THROW
const LOB_SOUND := Sfx.BALL_THROW
const OPEN_SOUND := Sfx.BALL_OPEN
## 按键起手不绑任何音效：一局要按几十次，按键提示音只会变成噪音。
## 成功起手时由 MoveSfx 播放招式录音，命中时再补一条克制音
## （见 `_present_hit_contact`）。三段各自负责一个时刻，互不重叠。
const DAMAGE_LEVEL_FACTOR := floorf(2.0 * Roster.PLAYTEST_LEVEL / 5.0) + 2.0
const TrainerEntrance = preload("res://scenes/playtest/trainer_entrance.gd")
const TrainerCatalog = preload("res://scripts/playtest/trainer_catalog.gd")
const FieldTrainerCatalog = preload("res://scripts/playtest/battle_field_trainer_catalog.gd")
const TRAINER_EDGES := [
	Vector2(FLOOR.position.x - 22.0, ArenaArt.SIZE.y * 0.5),
	Vector2(ArenaArt.SIZE.x - FLOOR.position.x + 22.0, ArenaArt.SIZE.y * 0.5),
]
## 正面特写里的可见立绘高度（世界单位）。24 比场边看台第一级台阶（31）小，
## 保持地图小人与场馆的世界比例，再靠窄视场镜头放大到正常立绘占比。
const ENTRANCE_PORTRAIT_WORLD_HEIGHT := 24.0
## 与原大立绘相同的 64% 画高；人物和看台一起被镜头放大，彼此比例不变。
const ENTRANCE_PORTRAIT_SCREEN_FRACTION := 0.64
const RANGED_KINDS := ["projectile", "homing"]
const RANGED_CLASH_FRAMES := 150
const CLASH_PRESSURE_FRAMES := [29, 87, 108]
const SHAKE_LIGHT := 0
const SHAKE_CLASH := 1
const SHAKE_HEAVY := 2
const SHAKE_BREAK := 3
const RANGED_CLASH_HEIGHT := 24.0
const FEEDBACK_FRAMES := 54
const HIT_COUNT_NAMES := ["", "一", "二", "三", "四", "五"]
const JUMP_STRIKE_MAX_BONUS := 0.25
const AI_OPENING_FRAMES := 60
const AI_MIN_ATTACK_PAUSE := 27
const AI_MAX_ATTACK_PAUSE := 45
const AI_MIN_DODGED_CHARGE_PAUSE := 48
const AI_MAX_DODGED_CHARGE_PAUSE := 66
const AI_MIN_MOVE_FRAMES := 15
const AI_MAX_MOVE_FRAMES := 27
const AI_RANGED_RECHARGE_WAIT := 27
const AI_REACTION_FRAMES := 8
const AI_FLIGHT_HOLD_FRAMES := 42
const FLIGHT_DASH_MIN_HEIGHT := 6.0
const FLIGHT_DASH_VERTICAL_SPEED := 360.0
const FLIGHT_DASH_CONTACT_HEIGHT := 12.0
const AI_WHIFF_WINDOW := 26
const AI_STAMINA_LOW := 22.0
const AI_STAMINA_RECOVERED := 34.0
const AI_RANGED_RETREAT_DISTANCE := 190.0
const AI_RANGED_APPROACH_DISTANCE := 410.0
const AI_CLOSE_ENGAGEMENT_DISTANCE := 220.0
enum AiMovement { PRESS, ORBIT, RETREAT }
const SPAWNS := ArenaArt.SPAWNS
const TEAMS := [Color("#8ff9d2"), Color("#ff9c7b")]
const SLASH_FRAME_SIZE := Vector2(160, 160)
const EFFECT_FRAME_COLUMNS := 4
const SLASH_FRAME_COUNT := 12
const SLASH_FRAME_PIVOT := Vector2(60, 80)
const SLASH_HEIGHT := 35.0
const SLASH_FORWARD := 44.0
const SLASH_NEAR_FORWARD := 26.0
const SLASH_CONTACT_INSET := 24.0
const SHURIKEN_SHADER = preload("res://assets/pokemon/vfx/water-shuriken-solid.gdshader")
const SHURIKEN_FRAME_SIZE := Vector2(72, 72)
const SHURIKEN_FRAME_COUNT := 12
const SHURIKEN_SCALE := 1.25
const SHURIKEN_HEIGHT := 28.0
const SPLASH_FRAME_SIZE := Vector2(96, 96)
const SPLASH_FRAME_COUNT := 9
const SWIFT_FRAME_SIZE := Vector2(64, 64)
const SWIFT_FRAME_COUNT := 8
const PROJECTILE_EFFECT_HEIGHT := 27.0
const HOMING_TRAIL_LENGTH := 4
const PULSE_FRAME_SIZE := Vector2(192, 192)
const PULSE_RING_FRAMES := 15
const PULSE_IMPACT_FRAMES := 23
const PULSE_RING_COUNT := 14
const PULSE_RING_SPACING := 55.0
const PULSE_TRAIN_LENGTH := (PULSE_RING_COUNT - 1) * PULSE_RING_SPACING
const PULSE_COLLAPSE_DISTANCE := 165.0
const PULSE_FRAME_SCALE := 1.6
const PULSE_RING_FRONT_PADDING := 39.0
const FLAME_FRAME_SIZE := Vector2(1792, 144)
const FLAME_FRAME_COLUMNS := 2
const FLAME_FRAME_COUNT := 8
const FLAME_TIP_LENGTH := 132.0
const FLAME_FADE_FRAMES := 12
const TRI_LINK_FRAMES := 24
const DASH_DUST_SIZE := Vector2(96, 64)
const DASH_DUST_FRAMES := 10
const IMPACT_FRAME_SIZE := Vector2(128, 128)
const IMPACT_FRAME_COUNT := 10
const DASH_AFTERIMAGE_INTERVAL := 3
const DASH_DUST = preload("res://assets/pokemon/vfx/quick-attack-dust.png")
const DODGE_AFTERIMAGE_FRAMES := 12
const QUICK_ATTACK_TRAIL_FRAMES := 7
const DODGE_DISTANCE := 82.0
const HIT_RETREAT_DISTANCE := maxf(FLOOR.size.x, FLOOR.size.y) / 3.0
const HIT_RETREAT_FRAMES := 24
const DODGE_STAMINA := 12.0
const LOCK_STRIKE_DELAY := 12
const LOCK_DASH_FRAME_SIZE := Vector2(384, 320)
const AMBUSH_SLASH_FRAMES := 20
const AMBUSH_HIT_FRAMES := 24
const AMBUSH_EFFECT_SCALE := 1.48
# Angles of the outward-facing bows in the packed effect frames.
const AMBUSH_CRESCENT_FORWARD := -2.06
const LEAF_CRESCENTS_FORWARD := -PI * 0.5 + 0.025
const AMBUSH_INK := Color("#170d30")
const AMBUSH_VIOLET := Color("#a754fa")
const AMBUSH_GLEAM := Color("#f6d8ff")
const LEAF_SLASH_FRAMES := 22
const LEAF_HIT_FRAMES := 23
const LEAF_GREEN := Color("#63ed68")
const LEAF_LIME := Color("#d7ff76")
const LEAF_SHADOW := Color("#075b3b")
const CLOSE_COMBAT_HIT_FRAMES := 23
const CLOSE_COMBAT_RING_DELAY := 3
const CLOSE_COMBAT_WHITE := Color("#fff9e8")
const CLOSE_COMBAT_GOLD := Color("#ffce89")
const AERIAL_ACE_HIT_FRAMES := 24
const AERIAL_ACE_WHITE := Color("#f6fdff")
const AERIAL_ACE_ICE := Color("#a4e7ff")
const AERIAL_ACE_BLUE := Color("#57addc")
const Abilities = preload("res://scripts/playtest/ability_registry.gd")
const Conditions = preload("res://scripts/playtest/conditional_abilities.gd")
const Gender = preload("res://scripts/pokemon_gender.gd")
const CriticalHitRules = preload("res://scripts/playtest/critical_hit_rules.gd")
const Tempo = preload("res://scripts/playtest/tempo_abilities.gd")
const SwitchTrap = preload("res://scripts/playtest/switch_trap_rules.gd")
const EntryScout = preload("res://scripts/playtest/entry_scout_rules.gd")
const BattleWeather = preload("res://scenes/playtest/battle_weather.gd")
const EnvironmentLayer = preload("res://scenes/playtest/environment_layer.gd")
const STAGE_LABELS := {"attack": "物攻", "defense": "物防", "special_attack": "特攻",
	"special_defense": "特防", "speed": "速度", "accuracy": "命中", "evasion": "闪避"}
const TYPES := {
	"psychic": [Color("#ef81c5"), {"fighting": 2.0, "poison": 2.0, "steel": 0.5, "psychic": 0.5, "dark": 0.0}],
	"fairy": [Color("#ffc4f0"), {"fighting": 2.0, "dragon": 2.0, "dark": 2.0, "poison": 0.5, "steel": 0.5, "fire": 0.5}],
	"steel": [Color("#bccbdc"), {"rock": 2.0, "ice": 2.0, "fairy": 2.0, "fire": 0.5, "water": 0.5, "electric": 0.5, "steel": 0.5}],
	"normal": [Color("#eff4e5"), {"rock": 0.5, "steel": 0.5, "ghost": 0.0}],
	"grass": [Color("#a3ef6b"), {"fire": 0.5, "water": 2.0, "grass": 0.5, "ground": 2.0, "poison": 0.5, "flying": 0.5, "bug": 0.5, "rock": 2.0, "dragon": 0.5, "steel": 0.5}],
	"fire": [Color("#ff9369"), {"fire": 0.5, "water": 0.5, "grass": 2.0, "ice": 2.0, "bug": 2.0, "rock": 0.5, "dragon": 0.5, "steel": 2.0}],
	"water": [Color("#75d9ff"), {"fire": 2.0, "water": 0.5, "grass": 0.5, "ground": 2.0, "rock": 2.0, "dragon": 0.5}],
	"fighting": [Color("#ffc8a5"), {"normal": 2.0, "ice": 2.0, "poison": 0.5, "flying": 0.5, "psychic": 0.5, "bug": 0.5, "rock": 2.0, "ghost": 0.0, "dark": 2.0, "steel": 2.0, "fairy": 0.5}],
	"ground": [Color("#e5b374"), {"fire": 2.0, "electric": 2.0, "grass": 0.5, "poison": 2.0, "flying": 0.0, "bug": 0.5, "rock": 2.0, "steel": 2.0}],
	"bug": [Color("#cbf780"), {"fire": 0.5, "grass": 2.0, "fighting": 0.5, "poison": 0.5, "flying": 0.5, "psychic": 2.0, "ghost": 0.5, "dark": 2.0, "steel": 0.5, "fairy": 0.5}],
	"dragon": [Color("#cdb9ff"), {"dragon": 2.0, "steel": 0.5, "fairy": 0.0}],
	"rock": [Color("#dac689"), {"fire": 2.0, "ice": 2.0, "fighting": 0.5, "ground": 0.5, "flying": 2.0, "bug": 2.0, "steel": 0.5}],
	"ice": [Color("#aff5ff"), {"fire": 0.5, "water": 0.5, "grass": 2.0, "ice": 0.5, "ground": 2.0, "flying": 2.0, "dragon": 2.0, "steel": 0.5}],
	"flying": [Color("#b4d2fb"), {"grass": 2.0, "fighting": 2.0, "bug": 2.0, "electric": 0.5, "rock": 0.5, "steel": 0.5}],
	"dark": [Color("#c0a9df"), {"fighting": 0.5, "psychic": 2.0, "ghost": 2.0, "dark": 0.5, "fairy": 0.5}],
	"electric": [Color("#ffe17b"), {"water": 2.0, "flying": 2.0, "electric": 0.5, "grass": 0.5, "dragon": 0.5, "ground": 0.0}],
	"poison": [Color("#d0a1f0"), {"grass": 2.0, "fairy": 2.0, "poison": 0.5, "ground": 0.5, "rock": 0.5, "ghost": 0.5, "steel": 0.0}],
	"ghost": [Color("#a99ce5"), {"ghost": 2.0, "psychic": 2.0, "dark": 0.5, "normal": 0.0}],
}

var player: Fighter
var enemy: Fighter
var _player_nature := Roster.DEFAULT_NATURE
var result := ""
var fighters: Array[Fighter] = []
var player_party: Array[Fighter] = []
var enemy_party: Array[Fighter] = []
var player_party_slot := 0
var enemy_party_slot := 0
## 无尽挑战车轮战：由 main.gd 在每场开战前设置，只影响结算文案与 HUD 按钮。
var endless_mode := false
var endless_round := 0
var endless_streak := 0
var endless_trainer_name := ""
const SWITCH_COOLDOWN := 180
var switch_left := 0
var _slow_swap_tick := false
var projectiles: Array[Dictionary] = []
var surf_waves: Array[SurfWave] = []
var ranged_clashes: Array[Dictionary] = []
var ice_beams: Array[IceBeamEffect] = []
var flame_charges: Dictionary[Fighter, FlameChargeEffect] = {}
var liquidations: Dictionary[Fighter, LiquidationEffect] = {}
const Rules = preload("res://scripts/playtest/advanced_abilities.gd")
const Training = preload("res://scripts/training_stats.gd")
var _transformed: Dictionary[Fighter, Dictionary] = {}
var _screens := [{},{}]
## Barrier set frame totals, parallel to _screens remaining frames.
var _screen_totals := [{},{}]
const TAILWIND_FRAMES:=2400 # 4 official turns, 600 ticks each
var _tailwind_until: Array[int]=[-1,-1]
var _four_events: Array[Dictionary] = []
var _five_events: Array[Dictionary] = []
var _five_trails: Dictionary = {}
var _stone_spines: Array[Dictionary] = []
var _five_art: Script = preload("res://scenes/playtest/five_onslaught_art.gd")
var _four_trails: Dictionary = {}
var _seven_events: Array[Dictionary] = []
var _seven_streams: Array[Dictionary] = []
var _seven_trails: Dictionary = {}
var _six_events: Array[Dictionary] = []
var _six_trails: Dictionary = {}
var _six_catches: Dictionary[Fighter, Dictionary] = {}
var _six_gunk_streams: Array[Dictionary] = []
const SIX_GUNK_SUSTAIN := 42
const SIX_GUNK_RETRACT := 9
var _six_magma_binds: Dictionary[Fighter, int] = {}
const SIX_PSY_HOLD := 82
const SIX_PSY_FALL := 20
var _signature := Signature.new()
var _frenzy := FrenzyEnclosure.new()
var _blast := BlastBurnField.new()
var _ultimate := Ultimate.new()
var _ten_secondary:=TenMoveSecondary.new()
var _ten:=TenMoveRuntime.new()
var _pac:=PacPreviewArt.new()
var _pac_bulk:=PacBulkArt.new()
var _pac_bulk_overlay:=Node2D.new()
var _pac_overlay:=Node2D.new()
var _kinetic := KineticSix.new()
var _vvs := VoiceVacuumSpeed.new()
var _field_moves := FieldMoves.new()
var _status_overlay := Node2D.new()
var _status_aqua: Dictionary = {}
var _status_guards: Dictionary = {}
var _status_waves: Array[Dictionary] = []
var _status_roost_receipts: Array[Fighter] = []
var _status_visuals: Array[Dictionary] = []
var _status_screen_hit := [-1, -1]
var _status_screen_direction := [Vector2.RIGHT, Vector2.LEFT]
var _damp_notice := 0
var _deferred_entries: Array[Fighter] = []
## Entry scouting (#107/#108/#119): independent RNG, per-presence progress,
## deferred opponent checks and the sequential HUD notice queue.
var scout_rng := RandomNumberGenerator.new()
var scout_events: Array[Dictionary] = []
var scout_notices: Array[Dictionary] = []
var _pending_scouts: Array[Dictionary] = []
var _presence_serial: Dictionary = {}
var _environment_entries: Dictionary = {}
var _scout_done: Dictionary = {}
var _scout_notice_serial := 0
var _base_speeds: Dictionary[Fighter, int] = {}
const Terrain = preload("res://scenes/playtest/battle_terrain.gd")
const TerrainArt = preload("res://scenes/playtest/terrain_art.gd")
var terrain := Terrain.new()
var terrain_trial := false
var legacy_trial := false
var _exploding: Array[Fighter] = []
var _ice_spinners: Array[Fighter] = []
var weather := BattleWeather.new()
var condition_rng := RandomNumberGenerator.new()
## Independent RNG for critical-hit rolls so accuracy/secondary sequences stay intact.
var crit_rng := RandomNumberGenerator.new()
var _stepping_swaps := false
var _pending_fire: Array[Fighter] = []
var _pending_markers: Array[Dictionary] = []
var _pending_mirror_herb: Array[Dictionary] = []
var _mental_herb_frame_clears: Array[Fighter] = []
var _item_swap_requests: Array[Dictionary] = []
var grip_claw_contrast := false
var hit_rng := RandomNumberGenerator.new()
var _held_item_event_serial := 0
var held_item_event_log: Array[Dictionary] = []
## Held-item consumption/transfer/pickup lifecycle and five item abilities
## (#053 Pickup, #060 Sticky Hold, #124 Pickpocket, #139 Harvest, #170 Magician).
var item_ability_rules := ItemAbilityRules.new()
## Independent RNG for Harvest probability and equal-speed boundary ordering;
## never advances hit/condition/crit/AI sequences.
var item_ability_rng := RandomNumberGenerator.new()
var _item_event_window_override := -1
var _item_casts: Dictionary = {}
var _pending_stages: Array[Dictionary] = []
var _pending_weather: Array[Dictionary] = []
var environment_rng := RandomNumberGenerator.new()
var _pending_transforms: Array[Dictionary] = []
var _endure_guard := [-1, -1]
var _mist_until := [0, 0]
var _magic_coat_until := [-1, -1]
var _hazards: Array = [{}, {}]
var _resolving_frame := false
var _frame_weather := ""
var bursts: Array[Dictionary] = []
var _combos: Dictionary = {}
var _outrage_runs: Dictionary = {}
var dash_afterimages: Array[Dictionary] = []
var damage_numbers: Array[Dictionary] = []
var feedback_texts: Array[Dictionary] = []
var frame_number := 0
var ai_attack_pause := 0
var ai_move_mode := AiMovement.ORBIT
var ai_move_direction := Vector2.ZERO
var ai_move_until := -1
var ai_orbit_side := -1.0 if randf() < 0.5 else 1.0
var ai_regaining_stamina := false
var ai_player_whiff_frame := -100
var ai_ground_action_seen := -1
const Status = preload("res://scripts/playtest/battle_status.gd")
var status_lines := [[],[]]
var last_notice := ""
var notice_left := 0
var hud: Control
var ground_effects := Node2D.new()
var foreground_effects := Node2D.new()
var shuriken_effects := Node2D.new()
var electric := Electric.new()
var legend_warp := preload("res://scenes/playtest/legendary_spacetime_warp.gd").new()
var cut_echo := Node2D.new()
var volley_warp := Node2D.new()
var orb_effects := Node2D.new()
var fire_blast_effects := Node2D.new()
var water_gun_effects := Node2D.new()
var seed_bomb_effects := Node2D.new()
var leaf_storm_effects := Node2D.new()
var weather_effects := EnvironmentLayer.new()
var field_effects := EnvironmentLayer.new()
var blizzard_effects := Node2D.new()
var _blizzard_weather := 0.0
var power_whip_effects := Node2D.new()
var rock_slide_effects := Node2D.new()
var air_cutter_effects := Node2D.new()
var x_scissor_effects := Node2D.new()
var metal_claw_effects := MetalClawEffect.new()
var ranged_clash_effects := Node2D.new()
var earthquake_effects := Node2D.new()
var surf_effects := Node2D.new()
var horsepower_effects := Node2D.new()
var blaze_kick_effects := Node2D.new()
var hydro_pump_effects := Node2D.new()
var gold_effects := Node2D.new()
var _gold_camera_weight := 0.0
var _shake_frame := -1
var _shake_duration := 0
var _shake_strength := 0.0
var _shake_direction := Vector2.ZERO
var _shake_priority := 0
var _hit_sound_frame := -1
var _move_audio := MoveSfx.new()
var _last_impact_ms := -100
var impact_beat := ImpactBeat.new()
var _gold_camera_facing := Vector2.DOWN
var world_view := ArenaPerspective.new()
var _bond_cinematic: BondCinematic
var _bond_facing := Vector2.DOWN
var _trainer_sprites: Array[Sprite3D] = []
## 场边普通站立时的侧身游戏小人；登场横幅、特写和换人演出仍用原训练家立绘。
var _field_trainers: Array[Sprite3D] = []
var _clicked_skill_slots := 0
var _buffered_jump := false
var _buffered_dodge := false
var _trainer_entrance: TrainerEntrance
var _entrance_time := -1.0
var _skip_entrance_requested := false
var _entrance_throw_team := -1
var _entrance_cry_team := -1
var _entrance_throw_done := [false, false]
var _entrance_reveal_done := [false, false]
var _entrance_voices: Array[AudioStreamPlayer] = []
var _entrance_lob: AudioStreamPlayer
var _entrance_camera_active := false
var _entrance_field_view := false
## 对手训练家素材 ID；由 main.gd 每局用独立随机源选定后传入。
var opponent_trainer_id := ""
## 无尽挑战可直接传入已解析的对手档案（既有动画素材或静态立绘）。
var opponent_trainer_profile: Dictionary = {}
var _player_trainer_profile: Dictionary = {}
var _opponent_trainer_profile: Dictionary = {}
## 每队当前在场精灵是否已经播过失去战斗能力音效；换人上场后复位。
var _faint_announced := [false, false]

@onready var _entrance_cry: AudioStreamPlayer = $EntranceCry

@onready var arena: TrainingArena = $Arena
@onready var world_camera: Camera3D = $WorldCamera


func _ready() -> void:
	ground_effects.draw.connect(_draw_ground_effects)
	foreground_effects.draw.connect(_draw_foreground_effects)
	_status_overlay.name = "SupportMoveArt"
	_status_overlay.z_index = 1
	_status_overlay.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_status_overlay.draw.connect(_draw_status_overlay)
	$Interface.add_child(_status_overlay)
	_pac_overlay.name="PacPreviewArt"
	_pac_overlay.z_index=1
	_pac_overlay.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	_pac_overlay.draw.connect(func():_pac.draw(self,_pac_overlay))
	$Interface.add_child(_pac_overlay)
	_pac_bulk_overlay.name="PacBulkArt"
	_pac_bulk_overlay.z_index=1
	_pac_bulk_overlay.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	_pac_bulk_overlay.draw.connect(func():_pac_bulk.draw(self,_pac_bulk_overlay))
	$Interface.add_child(_pac_bulk_overlay)
	var shuriken_material := ShaderMaterial.new()
	shuriken_material.shader = SHURIKEN_SHADER
	shuriken_effects.material = shuriken_material
	shuriken_effects.show_behind_parent = true
	shuriken_effects.draw.connect(_draw_shurikens)
	foreground_effects.add_child(shuriken_effects)
	add_child(world_view)
	world_view.setup(world_camera, ground_effects, foreground_effects, arena.framing_points())
	_blast.setup(self)


func setup(player_id: int, enemy_id: int, nature: StringName = Roster.DEFAULT_NATURE,
		player_ability := 0, enemy_ability := 0) -> void:
	setup_teams([player_id], [enemy_id], nature, [player_ability], [enemy_ability])


func setup_teams(player_ids: Array[int], enemy_ids: Array[int],
		nature: StringName = Roster.DEFAULT_NATURE, player_abilities: Array[int] = [],
		enemy_abilities: Array[int] = [], player_items: Dictionary = {}, enemy_items: Dictionary = {},
		player_profiles: Array = [], enemy_level: int = Roster.PLAYTEST_LEVEL) -> void:
	_frenzy.reset()
	_blast.reset()
	_ultimate.reset()
	_ten_secondary=TenMoveSecondary.new()
	_ten.reset()
	_pac.reset()
	_pac_bulk.reset()
	_kinetic.reset()
	_vvs.reset()
	_signature.reset()
	_field_moves.reset()
	_combos.clear()
	_outrage_runs.clear()
	_endure_guard = [-1, -1]
	_mist_until = [0, 0]
	_magic_coat_until = [-1, -1]
	_hazards = [{}, {}]
	_status_aqua.clear()
	_status_guards.clear()
	_status_waves.clear()
	_status_roost_receipts.clear()
	_status_visuals.clear()
	_six_events.clear()
	_four_events.clear()
	_four_trails.clear()
	_five_events.clear()
	_five_trails.clear()
	_stone_spines.clear()
	_seven_events.clear()
	_seven_streams.clear()
	_seven_trails.clear()
	_six_trails.clear()
	_six_catches.clear()
	_six_gunk_streams.clear()
	_six_magma_binds.clear()
	_item_swap_requests.clear()
	_pending_mirror_herb.clear()
	_mental_herb_frame_clears.clear()
	held_item_event_log.clear()
	_item_casts.clear()
	_held_item_event_serial = 0
	item_ability_rules.reset()
	_item_event_window_override = -1
	scout_events.clear()
	scout_notices.clear()
	_pending_scouts.clear()
	_presence_serial.clear()
	_environment_entries.clear()
	_scout_done.clear()
	_scout_notice_serial = 0
	for index in range(feedback_texts.size() - 1, -1, -1):
		if bool(feedback_texts[index].get("scout", false)):
			feedback_texts.remove_at(index)
	grip_claw_contrast = false
	_status_screen_hit = [-1, -1]
	_screens = [{}, {}]
	_screen_totals = [{}, {}]
	_tailwind_until=[-1,-1]
	_player_nature = nature
	player_party = _make_party(player_ids, 0, nature, player_abilities, player_items, player_profiles)
	enemy_party = _make_party(enemy_ids, 1, Roster.DEFAULT_NATURE, enemy_abilities, enemy_items, [], enemy_level)
	player = player_party[0]
	enemy = enemy_party[0]
	fighters.assign([player, enemy])
	_faint_announced = [false, false]
	for team in range(fighters.size()):
		var fighter := fighters[team]
		arena.screens[team].set_fighter(fighter)
	_resolve_trainer_profiles()
	get_viewport().size_changed.connect(_fit_arena_camera)
	_fit_arena_camera()
	$Interface.add_child(legend_warp)
	cut_echo.material = ShaderMaterial.new()
	cut_echo.material.shader = Blade.ECHO
	cut_echo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cut_echo.draw.connect(_draw_cut_echo)
	$Interface.add_child(cut_echo)
	volley_warp.material = ShaderMaterial.new()
	volley_warp.material.shader = Volley.WARP
	volley_warp.draw.connect(_draw_volley_warp)
	$Interface.add_child(volley_warp)
	orb_effects.draw.connect(_draw_orb_effects)
	$Interface.add_child(orb_effects)
	fire_blast_effects.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fire_blast_effects.draw.connect(_draw_fire_blast_effects)
	$Interface.add_child(fire_blast_effects)
	water_gun_effects.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	water_gun_effects.draw.connect(_draw_water_gun_effects)
	$Interface.add_child(water_gun_effects)
	seed_bomb_effects.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	seed_bomb_effects.draw.connect(_draw_seed_bomb_effects)
	$Interface.add_child(seed_bomb_effects)
	leaf_storm_effects.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	leaf_storm_effects.draw.connect(_draw_leaf_storm_effects)
	$Interface.add_child(leaf_storm_effects)
	field_effects.floor_layer = true
	field_effects.show_behind_parent = true
	ground_effects.add_child(field_effects)
	$Interface.add_child(weather_effects)
	blizzard_effects.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	blizzard_effects.draw.connect(_draw_blizzard_effects)
	$Interface.add_child(blizzard_effects)
	power_whip_effects.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	power_whip_effects.draw.connect(_draw_power_whip_effects)
	$Interface.add_child(power_whip_effects)
	rock_slide_effects.draw.connect(_draw_rock_slide_effects)
	$Interface.add_child(rock_slide_effects)
	air_cutter_effects.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	air_cutter_effects.draw.connect(_draw_air_cutter_effects)
	$Interface.add_child(air_cutter_effects)
	x_scissor_effects.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	x_scissor_effects.draw.connect(_draw_x_scissor_effects)
	$Interface.add_child(x_scissor_effects)
	$Interface.add_child(metal_claw_effects)
	surf_effects.draw.connect(_draw_surf_waves)
	$Interface.add_child(surf_effects)
	ranged_clash_effects.draw.connect(_draw_ranged_clash_effects)
	$Interface.add_child(ranged_clash_effects)
	earthquake_effects.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	earthquake_effects.draw.connect(_draw_earthquake_air)
	$Interface.add_child(earthquake_effects)
	horsepower_effects.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	horsepower_effects.draw.connect(_draw_horsepower_debris)
	$Interface.add_child(horsepower_effects)
	blaze_kick_effects.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	blaze_kick_effects.draw.connect(_draw_blaze_kick_effects)
	$Interface.add_child(blaze_kick_effects)
	hydro_pump_effects.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	hydro_pump_effects.draw.connect(_draw_hydro_pump_effects)
	$Interface.add_child(hydro_pump_effects)
	gold_effects.draw.connect(_draw_gold_effects)
	$Interface.add_child(gold_effects)
	_add_trainers()
	_trainer_entrance = TrainerEntrance.new()
	_trainer_entrance.name = "TrainerEntrance"
	_trainer_entrance.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_trainer_entrance.world = world_view
	_trainer_entrance.trainers.assign(TRAINER_EDGES)
	_trainer_entrance.landings.assign(SPAWNS)
	_trainer_entrance.configure(_player_trainer_profile, _opponent_trainer_profile)
	$Interface.add_child(_trainer_entrance)
	_entrance_time = 0.0
	_entrance_field_view = false
	_entrance_cry_team = -1
	_entrance_throw_team = -1
	_entrance_throw_done = [false, false]
	_entrance_reveal_done = [false, false]
	_entrance_voices.clear()
	_entrance_camera_active = false
	_update_entrance_view()
	impact_beat.name = "ImpactBeat"
	impact_beat.world_view = world_view
	for side in 2:
		_begin_field_presence(fighters[side])
	_sync_gas(false)
	for side in 2:
		_on_ability_entry(fighters[side],fighters[1-side])
	hud = Hud.new()
	hud.battle = self
	$Interface.add_child(hud)
	$Interface.add_child(impact_beat)
	hud.exit_requested.connect(func(): exit_requested.emit())
	hud.rematch_requested.connect(func(): rematch_requested.emit())
	hud.launcher_requested.connect(func(): launcher_requested.emit())
	hud.party_switch_requested.connect(switch_player_to_slot)
	_apply_frame_effects()
	hud.skill_requested.connect(func(slot: int): _clicked_skill_slots |= 1 << slot)


func _fit_arena_camera() -> void:
	world_view.fit(Hud.arena_view_rect(get_viewport_rect().size))
	_status_overlay.queue_redraw()
	_pac_overlay.queue_redraw()
	_pac_bulk_overlay.queue_redraw()
	electric.sync(orb_effects, world_view, fighters, frame_number)
	metal_claw_effects.sync(world_view, fighters, bursts, frame_number)
	air_cutter_effects.queue_redraw()
	water_gun_effects.queue_redraw()
	seed_bomb_effects.queue_redraw()
	leaf_storm_effects.queue_redraw()
	if weather_effects.is_inside_tree(): _sync_environment_art()
	blizzard_effects.queue_redraw()
	power_whip_effects.queue_redraw()
	rock_slide_effects.queue_redraw()
	fire_blast_effects.queue_redraw()
	cut_echo.queue_redraw()
	volley_warp.queue_redraw()
	orb_effects.queue_redraw()
	x_scissor_effects.queue_redraw()
	ranged_clash_effects.queue_redraw()
	earthquake_effects.queue_redraw()
	surf_effects.queue_redraw()
	horsepower_effects.queue_redraw()
	blaze_kick_effects.queue_redraw()
	hydro_pump_effects.queue_redraw()
	if is_showing_entrance():
		for fighter in fighters:
			world_view.sync_fighter(fighter)
		_update_entrance_view()
	elif _gold_camera_weight > 0.0:
		world_view.focus_cast(player.position, _gold_camera_facing, smoothstep(0.0, 1.0, _gold_camera_weight))
		for fighter in fighters:
			world_view.sync_fighter(fighter)
		gold_effects.queue_redraw()
	for flame in flame_charges.values():
		flame.sync(frame_number)
	for water in liquidations.values():
		water.sync(frame_number)
	if is_mega_evolving():
		_present_bond_cinematic()


func is_showing_entrance() -> bool:
	return _entrance_time >= 0.0


func finish_entrance() -> void:
	if not is_showing_entrance(): return
	for voice in _entrance_voices:
		if is_instance_valid(voice):
			voice.stop()
			voice.queue_free()
	_entrance_voices.clear()
	_entrance_lob = null
	if is_instance_valid(_entrance_cry):
		_entrance_cry.stop()
	_trainer_entrance.clock = -1
	_trainer_entrance.hide()
	_entrance_time = -1.0
	_entrance_field_view = false
	_skip_entrance_requested = false
	_clicked_skill_slots = 0
	_restore_trainer_sprites()
	_activate_field_trainers()
	for fighter in fighters:
		fighter.show()
	world_view.restore_overview()
	_entrance_camera_active = false
	_apply_frame_effects()
	_sync_environment_art()
	ground_effects.queue_redraw()
	hud.refresh()


func _resolve_trainer_profiles() -> void:
	_player_trainer_profile = TrainerCatalog.player()
	if not TrainerCatalog.is_valid(_player_trainer_profile):
		push_warning("佑树训练家素材无法加载：%s" % String(_player_trainer_profile.get("file", "")))
	var wanted: Dictionary = opponent_trainer_profile
	if wanted.is_empty():
		wanted = TrainerCatalog.by_id(opponent_trainer_id)
	if not TrainerCatalog.is_valid(wanted):
		if not opponent_trainer_id.is_empty():
			push_warning("对手训练家素材无法加载，改从有效池抽取：%s" % opponent_trainer_id)
		var fallback: Dictionary = TrainerCatalog.by_id(TrainerCatalog.FALLBACK_ID)
		if TrainerCatalog.is_valid(fallback):
			wanted = fallback
		else:
			wanted = TrainerCatalog.draw(TrainerCatalog.make_rng(), "", "")
	_opponent_trainer_profile = wanted
	opponent_trainer_id = String(_opponent_trainer_profile.get("id", ""))
	_entrance_throw_done = [false, false]
	_entrance_reveal_done = [false, false]


func _add_trainers() -> void:
	for team in range(2):
		var profile: Dictionary = _player_trainer_profile if team == 0 else _opponent_trainer_profile
		if not TrainerCatalog.is_valid(profile):
			continue
		var trainer := Sprite3D.new()
		trainer.name = "PlayerTrainer" if team == 0 else "OpponentTrainer"
		trainer.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		trainer.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		trainer.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		trainer.centered = false
		world_view.add_child(trainer)
		_trainer_sprites.append(trainer)
		_apply_trainer_sprite_profile(team, trainer, profile, int(profile.get("edge_frame", 0)))
	_add_field_trainers()


func _add_field_trainers() -> void:
	_field_trainers.clear()
	for team in range(2):
		var profile: Dictionary = _player_trainer_profile if team == 0 else _opponent_trainer_profile
		var entry := FieldTrainerCatalog.for_profile(profile)
		if entry.is_empty():
			_field_trainers.append(null)
			continue
		var sprite := Sprite3D.new()
		sprite.name = "PlayerFieldTrainer" if team == 0 else "OpponentFieldTrainer"
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.centered = false
		sprite.texture = entry.texture
		var foot: Vector2 = entry.foot_anchor
		# Sprite3D 的未居中锚点在左下：横向把脚底中点对到原点，纵向扣掉脚下留白。
		sprite.offset = Vector2(-foot.x, foot.y - float(entry.frame_size.y))
		sprite.pixel_size = float(entry.pixel_size)
		# 目录侧帧默认朝左：玩家在左侧翻为朝右，对手在右侧保持朝左。
		sprite.flip_h = team == 0
		sprite.position = ArenaPerspective.world_point(TRAINER_EDGES[team])
		sprite.visible = false
		world_view.add_child(sprite)
		_field_trainers.append(sprite)


func _field_trainer_for(team: int) -> Sprite3D:
	if team < 0 or team >= _field_trainers.size():
		return null
	var sprite := _field_trainers[team]
	return sprite if is_instance_valid(sprite) else null


func _suspend_field_trainer(team: int) -> void:
	var field := _field_trainer_for(team)
	if field != null:
		field.hide()
	if team < _trainer_sprites.size() and is_instance_valid(_trainer_sprites[team]):
		_trainer_sprites[team].show()


func _activate_field_trainer(team: int) -> void:
	var field := _field_trainer_for(team)
	if field == null:
		return
	field.show()
	if team < _trainer_sprites.size() and is_instance_valid(_trainer_sprites[team]):
		_trainer_sprites[team].hide()


func _suspend_field_trainers() -> void:
	for team in 2:
		_suspend_field_trainer(team)


func _activate_field_trainers() -> void:
	for team in 2:
		var field := _field_trainer_for(team)
		if field != null:
			_activate_field_trainer(team)
		elif team < _trainer_sprites.size() and is_instance_valid(_trainer_sprites[team]):
			_trainer_sprites[team].show()


func _apply_trainer_sprite_profile(team: int, trainer: Sprite3D, profile: Dictionary, frame: int) -> void:
	var anchor: Vector2 = profile.get("anchor_in_bbox", Vector2.ZERO)
	var bbox: Rect2i = profile.get("bbox", Rect2i())
	trainer.texture = TrainerCatalog.atlas_for_frame(profile, frame, true)
	trainer.centered = false
	trainer.offset = Vector2(-anchor.x, anchor.y - float(bbox.size.y))
	trainer.pixel_size = float(profile.get("world_scale", 1.0))
	trainer.flip_h = bool(profile.get("flip_h", false))
	trainer.position = ArenaPerspective.world_point(TRAINER_EDGES[team])
	trainer.rotation = Vector3.ZERO
	trainer.visible = true


func _set_trainer_frame(team: int, frame: int) -> void:
	if team < 0 or team >= _trainer_sprites.size():
		return
	var profile: Dictionary = _player_trainer_profile if team == 0 else _opponent_trainer_profile
	if profile.is_empty():
		return
	var trainer := _trainer_sprites[team]
	var next := TrainerCatalog.atlas_for_frame(profile, frame, true)
	var current := trainer.texture as AtlasTexture
	if current == null or current.atlas != next.atlas or current.region != next.region:
		trainer.texture = next


func _restore_trainer_sprites() -> void:
	for team in range(_trainer_sprites.size()):
		var profile: Dictionary = _player_trainer_profile if team == 0 else _opponent_trainer_profile
		_apply_trainer_sprite_profile(team, _trainer_sprites[team], profile, int(profile.get("edge_frame", 0)))


func _play_entrance_sound(stream: AudioStream, volume: float) -> AudioStreamPlayer:
	var player := _play_effect_sound(stream, volume)
	if is_instance_valid(player):
		_entrance_voices.append(player)
	return player


func _entrance_enemy_pose() -> Dictionary:
	var profile := _opponent_trainer_profile
	var scale := float(profile.get("world_scale", 1.0))
	var box: Rect2i = profile.get("bbox", Rect2i())
	var anchor: Vector2 = profile.get("anchor_in_bbox", Vector2.ZERO)
	var full_height := float(box.size.y) * scale
	var portrait_ratio := _entrance_portrait_ratio(profile)
	var shown_height := full_height * portrait_ratio
	var shown_fraction := ENTRANCE_PORTRAIT_SCREEN_FRACTION
	return world_view.entrance_pose(1, TRAINER_EDGES[1], shown_height, 0.50, 0.5 + shown_fraction * 0.5, shown_fraction,
		float(box.size.x) * scale * portrait_ratio, anchor.x * scale * portrait_ratio)


func _entrance_player_pose(height_scale := 1.0) -> Dictionary:
	var profile := _player_trainer_profile
	var scale := float(profile.get("world_scale", 1.0))
	var box: Rect2i = profile.get("bbox", Rect2i())
	var anchor: Vector2 = profile.get("anchor_in_bbox", Vector2.ZERO)
	var full_height := float(box.size.y) * scale
	var portrait_ratio := _entrance_portrait_ratio(profile)
	var shown_height := full_height * portrait_ratio
	var shown_fraction := ENTRANCE_PORTRAIT_SCREEN_FRACTION * height_scale
	return world_view.entrance_pose(0, TRAINER_EDGES[0], shown_height, 0.50, 0.5 + shown_fraction * 0.5,
		shown_fraction, float(box.size.x) * scale * portrait_ratio,
		anchor.x * scale * portrait_ratio)


func _entrance_portrait_ratio(profile: Dictionary) -> float:
	var box: Rect2i = profile.get("bbox", Rect2i())
	var full_height := float(box.size.y) * float(profile.get("world_scale", 1.0))
	if full_height <= 0.0:
		return 1.0
	return ENTRANCE_PORTRAIT_WORLD_HEIGHT / full_height


func _entrance_portrait_pixel_size(profile: Dictionary) -> float:
	return float(profile.get("world_scale", 1.0)) * _entrance_portrait_ratio(profile)


func _update_entrance_camera(phase: String) -> void:
	var duration := _trainer_entrance.action_duration
	var bounds := TrainerEntrance.phase_bounds(duration)
	match phase:
		"banner_in", "banner_hold", "banner_out":
			if _entrance_camera_active:
				world_view.restore_overview()
				_entrance_camera_active = false
		"push_in":
			var span: Array = bounds.push_in
			var t := clampf((_entrance_time - float(span[0])) / (float(span[1]) - float(span[0])), 0.0, 1.0)
			var eased := smoothstep(0.0, 1.0, t)
			world_view.apply_entrance_pose(world_view.entrance_transition_pose(
				world_view.overview_pose(), _entrance_enemy_pose(), eased), 1.0 - eased)
			_entrance_camera_active = true
		"action", "enemy_hold":
			world_view.apply_entrance_pose(_entrance_enemy_pose())
			_entrance_camera_active = true
		"whip":
			var span: Array = bounds.whip
			var t := clampf((_entrance_time - float(span[0])) / (float(span[1]) - float(span[0])), 0.0, 1.0)
			world_view.apply_entrance_pose(world_view.entrance_whip_pose(_entrance_enemy_pose(), _entrance_player_pose(), t))
			_entrance_camera_active = true
		"player_closeup":
			var span: Array = bounds.player_closeup
			var local := clampf(_entrance_time - float(span[0]), 0.0, TrainerEntrance.PLAYER_CLOSEUP)
			var push := smoothstep(0.0, TrainerEntrance.PLAYER_PUSH, local)
			world_view.apply_entrance_pose(_entrance_player_pose(lerpf(0.94, 1.0, push)))
			_entrance_camera_active = true
		"pull_back":
			var span: Array = bounds.pull_back
			var t := clampf((_entrance_time - float(span[0])) / (float(span[1]) - float(span[0])), 0.0, 1.0)
			if t >= 1.0:
				world_view.restore_overview()
				_entrance_camera_active = false
				_enter_entrance_field_view()
			else:
				var eased := smoothstep(0.0, 1.0, t)
				world_view.apply_entrance_pose(world_view.entrance_transition_pose(
					_entrance_player_pose(), world_view.overview_pose(), eased), eased)
				_entrance_camera_active = true
		_:
			if _entrance_camera_active:
				world_view.restore_overview()
				_entrance_camera_active = false
			_enter_entrance_field_view()


func _enter_entrance_field_view() -> void:
	_entrance_field_view = true
	_activate_field_trainers()


func _update_entrance_trainers(phase: String) -> void:
	_set_trainer_frame(0, int(_player_trainer_profile.get("edge_frame", 0)))
	var opponent_frame := int(_opponent_trainer_profile.get("edge_frame", 0))
	match phase:
		"banner_in", "banner_hold", "banner_out", "push_in":
			opponent_frame = int(_opponent_trainer_profile.get("banner_frame", 0))
		"action":
			opponent_frame = _trainer_entrance.enemy_action_frame()
		"enemy_hold":
			opponent_frame = int(_opponent_trainer_profile.get("hold_frame", opponent_frame))
	if _entrance_field_view:
		_activate_field_trainers()
	else:
		for team in range(_trainer_sprites.size()):
			var profile: Dictionary = _player_trainer_profile if team == 0 else _opponent_trainer_profile
			_trainer_sprites[team].pixel_size = _entrance_portrait_pixel_size(profile)
			_trainer_sprites[team].visible = true
			_trainer_sprites[team].rotation.z = 0.0
	_set_trainer_frame(1, opponent_frame)


func _update_entrance_view() -> void:
	_trainer_entrance.show_frame(_entrance_time)
	var phase := _trainer_entrance.phase()
	_update_entrance_camera(phase)
	_update_entrance_trainers(phase)
	var duration := _trainer_entrance.action_duration
	for team in range(fighters.size()):
		var release := TrainerEntrance.release_time(team, duration)
		var revealed := _entrance_time >= release
		var throw_time := release - TrainerEntrance.FLIGHT_TIME
		if not bool(_entrance_throw_done[team]) and _entrance_time >= throw_time:
			_entrance_throw_done[team] = true
			_entrance_throw_team = team
			_entrance_lob = _play_entrance_sound(LOB_SOUND, -9.0)
		var fighter := fighters[team]
		if fighter.visible != revealed:
			fighter.visible = revealed
			world_view.sync_fighter(fighter)
		if revealed and not bool(_entrance_reveal_done[team]):
			_entrance_reveal_done[team] = true
			_entrance_cry_team = team
			_play_entrance_sound(OPEN_SOUND, -9.0)
			ground_effects.queue_redraw()
			var path := "res://assets/audio/cries/%04d.mp3" % int(fighters[team].species.id)
			if ResourceLoader.exists(path, "AudioStream"):
				_entrance_cry.stream = load(path) as AudioStream
				_entrance_cry.play()


func _make_fighter(id: int, team: int, nature: StringName = Roster.DEFAULT_NATURE,
		level: int = Roster.PLAYTEST_LEVEL) -> Fighter:
	var entry := Roster.get_species(id)
	var fighter := Fighter.new()
	fighter.position = SPAWNS[team]
	fighter.facing = Vector2.RIGHT if team == 0 else Vector2.LEFT
	var resolved_level := clampi(level, 1, 100)
	fighter.configure(entry, Roster.stats(entry, resolved_level, nature), Roster.loadout(entry), TEAMS[team])
	fighter.battle_level = resolved_level
	fighter.battle_nature = nature
	add_child(fighter)
	return fighter


func _make_fighter_from_profile(profile: Dictionary, team: int, slot: int) -> Fighter:
	var runtime := int(profile.get("species_id", 0))
	var entry := Roster.get_species(runtime)
	var level := clampi(int(profile.get("level", 50)), 1, 100)
	var nature := StringName(String(profile.get("nature", "hardy")))
	var ivs: Array = profile.get("ivs", [31, 31, 31, 31, 31, 31])
	var evs: Array = profile.get("evs", [0, 0, 0, 0, 0, 0])
	var stats: Array[int] = Training.calculate(entry.get("base_stats", []), level, ivs, evs, nature)
	var loadout: Array[Dictionary] = []
	var moves_raw: Variant = profile.get("moves", {})
	var equipped: Array = []
	if moves_raw is Dictionary:
		equipped = moves_raw.get("equipped", [])
	elif moves_raw is Array:
		equipped = moves_raw
	for move_id: Variant in equipped:
		var move: Dictionary = Roster.get_move(String(move_id))
		if not move.is_empty():
			loadout.append(move)
	if loadout.is_empty():
		push_error("Formal battle profile has no equipped move: %s" % String(profile.get("uid", "")))
	var fighter := Fighter.new()
	fighter.position = SPAWNS[team]
	fighter.facing = Vector2.RIGHT if team == 0 else Vector2.LEFT
	fighter.configure(entry, stats, loadout, TEAMS[team])
	fighter.battle_level = level
	var chosen_ability := int(profile.get("ability_id", 0))
	if chosen_ability > 0 and Abilities.slots_for(entry).values().has(chosen_ability):
		fighter.ability_id = chosen_ability
	fighter.battle_nature = nature
	fighter.held_item = HeldItems.canonical_name(String(profile.get("held_item", "")))
	var profile_gender := Gender.canonical(profile.get("gender", ""))
	if Gender.is_valid_for(runtime, profile_gender):
		fighter.battle_gender = profile_gender
	else:
		fighter.battle_gender = String(Gender.roll(runtime, condition_rng).get("gender", ""))
	add_child(fighter)
	return fighter


func _make_party(ids: Array[int], team: int, nature: StringName, abilities: Array[int],
		items: Dictionary = {}, profiles: Array = [],
		fallback_level: int = Roster.PLAYTEST_LEVEL) -> Array[Fighter]:
	var party: Array[Fighter] = []
	for slot in ids.size():
		if team == 0 and slot < profiles.size() and profiles[slot] is Dictionary:
			var formal := _make_fighter_from_profile(profiles[slot], team, slot)
			_update_effective_speed(formal)
			party.append(formal)
			formal.hide()
			world_view.attach_fighter(formal)
			continue
		var fighter := _make_fighter(ids[slot], team, nature, fallback_level)
		fighter.held_item = HeldItems.canonical_name(items.get(ids[slot], ""))
		fighter.battle_gender = String(Gender.roll(fighter.species.id, condition_rng).get("gender", ""))
		if terrain_trial:
			var example: Array = Terrain.LEGACY.get(ids[slot],Terrain.TRIAL[ids[slot]]) if legacy_trial and team == 0 else Terrain.TRIAL[ids[slot]]
			fighter.ability_id = example[0]
			for i in 4: fighter.moves[i] = Roster.get_move(example[i+1])
			fighter.reset_pp()
			if ids[slot] == 462: fighter.held_item = "驱劲能量"
		elif slot < abilities.size() and abilities[slot] > 0:
			if Abilities.slots_for(fighter.species).values().has(abilities[slot]):
				fighter.ability_id = abilities[slot]
		_update_effective_speed(fighter)
		party.append(fighter)
		fighter.hide()
		world_view.attach_fighter(fighter)
	return party


func switch_player_to_slot(slot: int) -> bool:
	if _ten_secondary.has_choice(self):return _ten_secondary.select_slot(self,slot)
	if player == null or fighters.size() < 2:
		return false
	if slot < 0 or slot >= player_party.size() or slot == player_party_slot or player_party[slot].hp <= 0:
		return false
	var reason := voluntary_switch_block_reason(0)
	if not reason.is_empty():
		if SwitchTrap.REASON_LABELS.has(reason):
			_notify_switch_blocked(0, reason)
		return false
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	_begin_swap(0, slot, direction)
	switch_left = SWITCH_COOLDOWN
	hud.refresh()
	return true


func can_switch_party() -> bool:
	if _ten_secondary.has_choice(self):return true
	return voluntary_switch_block_reason(0).is_empty()


func can_voluntary_switch(side: int) -> bool:
	return voluntary_switch_block_reason(side).is_empty()


## Read-only full restriction query shared by player input, party HUD and
## symmetric rules checks. Base restrictions are reported separately from
## entry trap restrictions so only traps produce the dedicated prompt.
func voluntary_switch_block_reason(side: int) -> String:
	var base := switch_base_block_reason(side)
	if not base.is_empty():
		return base
	return switch_trap_reason(side)


func switch_base_block_reason(side: int) -> String:
	if side < 0 or side > 1 or fighters.size() <= side or fighters[side] == null:
		return "no_fighter"
	if not result.is_empty():
		return "finished"
	if is_showing_entrance():
		return "entrance"
	if is_mega_evolving():
		return "mega"
	var fighter := fighters[side]
	if fighter.phantom_phase != &"" or fighter.phantom_hidden:
		return "phantom"
	if fighter.hp <= 0:
		return "fainted"
	if fighter.break_left > 0:
		return "broken"
	if fighter.recharge_left > 0:
		return "recharge"
	if _status_guard_locked(fighter):
		return "guard"
	if side == 0 and switch_left > 0:
		return "cooldown"
	if not _trainer_entrance.swaps[side].is_empty():
		return "swapping"
	return ""


## Trap state is evaluated from the current live field: a fainted, recalled or
## gas-suppressed opponent no longer applies, and a refused request changes
## nothing. A legal switch already in progress is never evaluated again.
func switch_trap_reason(side: int) -> String:
	if side < 0 or side > 1 or fighters.size() < 2:
		return ""
	var fighter := fighters[side]
	var opponent := fighters[1 - side]
	if fighter == null or opponent == null:
		return ""
	if not result.is_empty() or is_showing_entrance():
		return ""
	if fighter.hp <= 0 or _absent(side) or not _trainer_entrance.swaps[side].is_empty():
		return ""
	if opponent.hp > 0 and not _absent(1 - side):
		var ability_reason := SwitchTrap.ability_trap_reason(opponent, fighter)
		if not ability_reason.is_empty():
			return ability_reason
	if _frenzy.is_closed_for(fighter):return "frenzy_enclosure"
	if _signature.is_bound(self, fighter):
		return "spirit_shackle"
	return SwitchTrap.status_trap_reason(fighter)


func switch_block_text(side: int) -> String:
	return SwitchTrap.label_for_reason(switch_trap_reason(side))


func _notify_switch_blocked(side: int, reason: String) -> void:
	var text := SwitchTrap.label_for_reason(reason)
	if text.is_empty() or side < 0 or side >= fighters.size():
		return
	var fighter := fighters[side]
	for item: Dictionary in feedback_texts:
		if item.get("fighter") == fighter and String(item.get("text", "")) == text \
				and not bool(item.get("scout", false)) and int(item.get("left", 0)) > 0:
			return
	_show_feedback(fighter, text, Color("#ffb3b3"))
	if hud != null:
		hud.queue_redraw()


func _begin_swap(team: int, slot: int, direction := Vector2.ZERO) -> void:
	var fighter := fighters[team]
	_frenzy.withdraw(self,fighter)
	_blast.withdraw(self,fighter)
	_kinetic.withdraw(fighter)
	_status_aqua.erase(fighter)
	_status_guards.erase(fighter)
	if fighter.hp > 0:
		_play_effect_sound(RECALL_SOUND, -9.0)
	_cancel(fighter)
	_clear_focus_energy(fighter)
	fighter.solar_charge.clear()
	fighter.clear_phantom()
	fighter.clear_sky_attack()
	fighter.dodge_clock = -1
	fighter.ace_return_clock = -1
	fighter.lock_dash_pose = Fighter.LockDashPose.NONE
	fighter.moving = false
	_trainer_entrance.swaps[team] = {
		"age": -33 if fighter.hp <= 0 else 0, "slot": slot,
		"origin": fighter.position, "lift": fighter.height + 26 * fighter.sprite_scale,
		"landing": _clamp_position(fighter.position + direction * 125.0)}
	_suspend_field_trainer(team)
	_trainer_entrance.show()
	_trainer_entrance.queue_redraw()


func _absent(team: int) -> bool:
	if team < 0 or team >= fighters.size():
		return true
	if fighters[team].phantom_hidden:
		return true
	var swap := _trainer_entrance.swaps[team]
	return not swap.is_empty() and swap.age >= TrainerEntrance.RECALL and swap.age < TrainerEntrance.SOLID


# Trainer phazing is independent of the target's voluntary swap cooldown, but
# it still needs a standing target and a living legal replacement in that party.
func _dragon_tail_swap_plans(hits: Array) -> Array[Dictionary]:
	var plans: Array[Dictionary] = []
	var planned_sides: Array[bool] = [false, false]
	for raw_hit: Variant in hits:
		var hit: Dictionary = raw_hit
		var target: Fighter = hit.get("target")
		var source: Fighter = hit.get("source")
		if target == null or source == null:
			continue
		var team := fighters.find(target)
		if team < 0 or target.hp <= 0 or _absent(team) or planned_sides[team] or not _trainer_entrance.swaps[team].is_empty():
			continue
		if Rules.defender(source.ability_id, target.ability_id, HeldItems.ability_protected(target)) == 21 or target.effects.has("扎根"):
			continue
		var party := player_party if team == 0 else enemy_party
		var candidates: Array[int] = []
		for slot in party.size():
			if party[slot] != target and party[slot].hp > 0:
				candidates.append(slot)
		if candidates.is_empty():
			continue
		var pick := candidates[condition_rng.randi_range(0, candidates.size() - 1)]
		var away: Vector2 = -Vector2(hit.get("toward_impact", source.position - target.position)).normalized()
		if away.is_zero_approx():
			away = source.attack_direction
		plans.append({"side": team, "pick": pick, "away": away, "target": target})
		planned_sides[team] = true
	return plans


func _execute_dragon_tail_plans(plans: Array[Dictionary]) -> void:
	for plan: Dictionary in plans:
		var team := int(plan.side)
		var target: Fighter = plan.get("target")
		var away: Vector2 = plan.away
		_begin_swap(team, int(plan.pick), away)
		if team == 0:
			switch_left = maxi(SWITCH_COOLDOWN, switch_left)
		_show_feedback(target, "龙尾  被迫退场", Color("#ded9ff"))
		_seven_lunge_event(525, &"switch", target.position, _clamp_position(target.position + away * 125.0), 28, target)


func _dragon_tail_swap(hit: Dictionary) -> void:
	_execute_dragon_tail_plans(_dragon_tail_swap_plans([hit]))


func _step_swaps() -> void:
	_stepping_swaps = true
	switch_left = maxi(0, switch_left - 1)
	for team in 2:
		var swap := _trainer_entrance.swaps[team]
		if swap.is_empty():
			continue
		swap.age += 1
		var age: int = swap.age
		var trainer := _trainer_sprites[team]
		var lean := sin(PI * clampf(float(age) / (TrainerEntrance.RECALL + 6.0), 0, 1))
		trainer.rotation.z = lean * (-0.16 if team == 0 else 0.16)
		if age == 0:
			_play_effect_sound(RECALL_SOUND, -9.0)
		elif age == TrainerEntrance.RECALL:
			_play_effect_sound(CLOSE_SOUND, -9.0)
			fighters[team].hide()
		elif age == TrainerEntrance.RECALL + 2:
			_play_effect_sound(THROW_SOUND, -9.0)
		elif age == TrainerEntrance.OPEN:
			_play_effect_sound(OPEN_SOUND, -9.0)
			_switch_party_member(team, swap.slot, swap.landing)
		elif age == TrainerEntrance.SOLID:
			var incoming := fighters[team]
			var path := "res://assets/audio/cries/%04d.mp3" % int(incoming.species.id)
			if ResourceLoader.exists(path):
				_play_effect_sound(load(path), -5.0)
			_sync_gas()
			_on_ability_entry(incoming, fighters[1 - team])
			_burst(incoming.position, Color("#c4efff"), "ring", Vector2.RIGHT, 12, 32.0)
			_start_camera_shake(Vector2.DOWN, 4, 3.0, SHAKE_LIGHT)
		elif age >= TrainerEntrance.READY:
			swap.clear()
			_activate_field_trainer(team)
	if _trainer_entrance.visible:
		_trainer_entrance.queue_redraw()
		if _trainer_entrance.swaps[0].is_empty() and _trainer_entrance.swaps[1].is_empty():
			_trainer_entrance.hide()
	_flush_pending_scouts()
	_stepping_swaps = false


func _sync_swap_pose(team: int) -> void:
	var swap := _trainer_entrance.swaps[team]
	if swap.is_empty():
		return
	var age: int = swap.age
	var sprite := world_view.sprite_for(fighters[team])
	if age >= 0 and age < TrainerEntrance.RECALL:
		var t := smoothstep(0, TrainerEntrance.RECALL - 2, age)
		sprite.scale *= maxf(0.01, 1.0 - t)
		sprite.modulate = Color(3, 0.5, 0.65, 1 - t)
	elif age >= TrainerEntrance.OPEN and age < TrainerEntrance.SOLID:
		var t := smoothstep(TrainerEntrance.OPEN, TrainerEntrance.SOLID, age)
		sprite.scale *= 0.1 + t * 0.9
		sprite.modulate = Color(3, 4, 5).lerp(Color.WHITE, t)


func _switch_party_member(team: int, slot: int, landing: Vector2) -> void:
	var outgoing := fighters[team]
	_signature.withdraw(outgoing)
	var incoming := player_party[slot] if team == 0 else enemy_party[slot]
	_endure_guard[team] = -1
	_mist_until[team] = 0
	_magic_coat_until[team] = -1
	_cancel(outgoing)
	outgoing.flash_fire_active = false
	outgoing.unburden_active = false
	outgoing.condition_frames = 0
	outgoing.bad_dreams_clock = 0
	outgoing.item_block_reason = ""
	status_lines[team].clear()
	if outgoing.hp > 0:
		if outgoing.ability_id == 30 and outgoing.major != "":
			Status.clear(self,outgoing,outgoing.major,false)
			Status.say(self,outgoing,"通过自然回复解除了异常")
		elif outgoing.ability_id == 144:
			var healed := _ability_heal(outgoing,3)
			if healed > 0: Status.say(self,outgoing,"通过再生力恢复了%d HP" % healed)
	Status.withdraw(self,outgoing,fighters[1 - team])
	outgoing.gas_suppressed = false
	_environment_entries.erase(outgoing)
	_forget_entry_scout(outgoing)
	outgoing.changed_type = ""
	outgoing.quark_stat = ""
	outgoing.mimic_type = ""
	outgoing.booster_active = false
	outgoing.terrain_speed = 1.0
	outgoing.substitute_hp = 0
	_restore_form(outgoing)
	if outgoing.trace_original >= 0:
		outgoing.ability_id = outgoing.trace_original
		outgoing.trace_original = -1
	outgoing.active_passive = false
	outgoing.last_release_frame = -10000
	outgoing.last_release_cast = {}
	for record in _item_casts.values():
		if record.target == outgoing:
			_note_cast_failure(record.cast, "target_lost")
		if record.source == outgoing:
			record.cast["owner_withdrawn"] = true
	outgoing.dodge_clock = -1
	outgoing.ace_return_clock = -1
	outgoing.hit_retreat_pending = false
	outgoing.hit_retreat_left = 0
	outgoing.lock_dash_pose = Fighter.LockDashPose.NONE
	outgoing.gold_release_clock = 0
	outgoing.gold_front_pose = false
	outgoing.moving = false
	outgoing.choice_lock_slot = -1
	outgoing.choice_lock_move = ""
	outgoing.choice_lock_item = ""
	outgoing.metronome_slot = -1
	outgoing.metronome_tier = 0
	outgoing.metronome_move = ""
	outgoing.metronome_cast_open = false
	outgoing.metronome_open_cast_id = 0
	outgoing.micle_ready = false
	outgoing.focus_energy_active = false
	outgoing.focus_energy_bonus = 0
	outgoing.item_swap_request = ""
	outgoing.item_swap_deferred = false
	outgoing.balloon_popped = false
	outgoing.bind_band_active = false
	outgoing.bind_grip_active = false
	outgoing.bound_frames = 0
	_clear_tempo_state(outgoing)
	_discard_item_swap_requests_for(outgoing)
	outgoing.hide()
	world_view.sync_fighter(outgoing)
	incoming.show()
	incoming.position = landing
	incoming.facing = landing.direction_to(fighters[1 - team].position)
	incoming.height = 0.0
	incoming.jump_clock = -1
	incoming.flight_state = Fighter.FlightState.GROUNDED
	incoming.item_swap_deferred = true
	incoming.balloon_popped = false
	incoming.item_swap_request = ""
	_clear_tempo_state(incoming)
	fighters[team] = incoming
	if _tailwind_until[team]>frame_number:_update_effective_speed(outgoing)
	_faint_announced[team] = false
	_begin_field_presence(incoming)
	if team == 0:
		player = incoming
		player_party_slot = slot
		_clicked_skill_slots = 0
		_buffered_jump = false
		_buffered_dodge = false
	else:
		enemy = incoming
		enemy_party_slot = slot
		ai_regaining_stamina = false
		ai_attack_pause = 0
	_sync_gas()
	arena.screens[team].set_fighter(incoming)
	_update_effective_speed(incoming)
	_sync_tempo_after_ability_change(incoming, true)
	incoming.refresh_pose(frame_number)
	_apply_entry_hazards(team, incoming)
	_show_feedback(incoming, "%s 上场" % incoming.species.name, Color.WHITE)


func _heal_self_fraction(fighter: Fighter, fraction: float, label: String) -> int:
	if fighter == null or fighter.hp <= 0 or fraction <= 0.0:
		return 0
	if fighter.effects.has("回复封锁"):
		_show_feedback(fighter, "回复封锁  无法回复", Color("#c9d6e8"))
		return 0
	var amount := maxi(1, floori(float(fighter.panel[0]) * fraction))
	var healed := mini(amount, fighter.panel[0] - fighter.hp)
	if healed <= 0:
		return 0
	fighter.hp += healed
	_status_event("heal_received", fighter, 32)
	_show_damage(fighter, "+%d" % healed, Color("#a8ffd2"))
	return healed


func _add_hazard(side: int, hazard: String) -> void:
	if side < 0 or side > 1 or hazard.is_empty():
		return
	var counts: Dictionary = _hazards[side]
	var cap := 3 if hazard == "spikes" else (2 if hazard == "toxic_spikes" else 1)
	counts[hazard] = mini(cap, int(counts.get(hazard, 0)) + 1)
	_hazards[side] = counts


func _apply_entry_hazards(team: int, incoming: Fighter) -> void:
	if incoming == null or incoming.hp <= 0:
		return
	var counts: Dictionary = _hazards[team] if team >= 0 and team < _hazards.size() else {}
	if counts.is_empty() or incoming.ability_id == 98:
		return
	var total_damage := 0
	if counts.has("stealth_rock"):
		total_damage += maxi(1, floori(float(incoming.panel[0]) / 8.0)) * int(counts.stealth_rock)
	if counts.has("spikes"):
		total_damage += maxi(1, floori(float(incoming.panel[0]) * 0.125 * float(int(counts.spikes))))
	if total_damage > 0:
		incoming.hp = maxi(1, incoming.hp - total_damage)
		_show_damage(incoming, "-%d" % total_damage, Color("#ffd166"))
		_show_feedback(incoming, "场地陷阱  -%d" % total_damage, Color("#d8c08a"))
	if counts.has("toxic_spikes") and incoming.hp > 0:
		var hazard_status := "剧毒" if int(counts.toxic_spikes) >= 2 else "中毒"
		var other: Fighter = fighters[1 - team] if fighters.size() > 1 else null
		if other != null and Status.apply(self, incoming, hazard_status, other):
			_show_feedback(incoming, "毒菱", Color("#c48de0"))


func _first_living_slot(party: Array[Fighter]) -> int:
	for slot in party.size():
		if party[slot].hp > 0:
			return slot
	return -1


func _replace_knocked_out_fighters() -> void:
	for team in range(2):
		if fighters[team].hp > 0:
			continue
		var swap := _trainer_entrance.swaps[team]
		if not swap.is_empty() and swap.age < TrainerEntrance.OPEN and swap.get("forced", false):
			continue
		var slot := _first_living_slot(player_party if team == 0 else enemy_party)
		if slot >= 0:
			_begin_swap(team, slot)
			_trainer_entrance.swaps[team].forced = true


func has_mega_evolution() -> bool:
	return player != null and result.is_empty() and not _transformed.has(player) and Roster.playtest_id(player.species) == 658 and player.ability_id == 210


## Ranged moves that participate in the clash rules: projectiles, homing shots and Surf's wave.
func _is_ranged_move(move: Dictionary) -> bool:
	return move.get("kind", "") in RANGED_KINDS or move.has("wave_speed")


## Ranged releases stay blocked from the first clash frame until the clash resolves and its
## surviving shot has landed. A tie, an expired shot or a defeated target leaves no follow-up,
## so the lock clears on its own.
func _ranged_release_locked() -> bool:
	if not ranged_clashes.is_empty():
		return true
	for shot: Dictionary in projectiles:
		if shot.get("clash_followup", false):
			return true
	for wave in surf_waves:
		if wave.clash_followup:
			return true
	return false


func _clear_clash_followup(shot: Dictionary) -> void:
	shot.erase("clash_followup")
	if shot.has("wave"):
		var wave: SurfWave = shot.wave
		wave.clash_followup = false


func _ranged_cast_pose_direction(fighter: Fighter) -> Vector2:
	var cast := fighter.ranged_pose_cast
	if cast.is_empty():
		return Vector2.ZERO
	for shot in projectiles:
		if is_same(shot.get("cast"), cast) and not (shot.has("pulse_stop_distance")
				or shot.has("flame_until") or shot.has("psyshock_until") or shot.has("hydro_until")):
			return cast.pose_direction
	for clash in ranged_clashes:
		if is_same(clash.first.get("cast"), cast) or is_same(clash.second.get("cast"), cast):
			return cast.pose_direction
	for wave in surf_waves:
		if is_same(wave.cast, cast) and not wave.spent and (wave.holding() or frame_number < wave.end_frame):
			return cast.pose_direction
	# All shots missed, expired or were consumed by a clash.
	fighter.ranged_pose_cast = {}
	return Vector2.ZERO


func is_mega_evolving() -> bool:
	return _bond_cinematic != null


func can_start_mega_evolution() -> bool:
	if not ranged_clashes.is_empty() or _trainer_entrance.visible:
		return false
	return has_mega_evolution() and not is_showing_entrance() and not is_mega_evolving() and player.can_act() and not player.height_action_active() and (
		player.major not in Status.HARD and not player.effects.has("畏缩") and player.fail_left == 0)


func _begin_mega_evolution() -> void:
	if not can_start_mega_evolution(): return
	_bond_cinematic = BondCinematic.new()
	$Interface.add_child(_bond_cinematic)
	_bond_facing = player.facing
	player.moving = false
	_suspend_field_trainers()
	hud.hide()
	_present_bond_cinematic()


func _present_bond_cinematic() -> void:
	var trainer_shot := _bond_cinematic.trainer_shot()
	var center: Vector2 = TRAINER_EDGES[0] if trainer_shot else player.position
	var facing := Vector2.RIGHT if trainer_shot else _bond_facing
	world_view.focus_transformation(center, facing, _bond_cinematic.camera_weight())
	for fighter in fighters:
		world_view.sync_fighter(fighter)
	var show_battle_sprites := _bond_cinematic.stage == BondCinematic.Stage.RETURN and _bond_cinematic.tick >= 12
	if not trainer_shot and not show_battle_sprites:
		world_view.sprite_for(player).hide()
		world_view.sprite_for(enemy).hide()
	_trainer_sprites[0].visible = show_battle_sprites or (trainer_shot and _bond_cinematic.trainer_art_opacity() < 0.65)
	_trainer_sprites[1].visible = show_battle_sprites or trainer_shot
	_bond_cinematic.present(world_view.screen_point(center))


func _step_mega_evolution() -> void:
	if _bond_cinematic.stage == BondCinematic.Stage.DIALOGUE:
		return
	_bond_cinematic.advance()
	if (_bond_cinematic.stage == BondCinematic.Stage.WATER
			and _bond_cinematic.tick == BondCinematic.WaterColumn.SWITCH_FRAME):
		var entry := Roster.get_species(65802)
		player.change_form(entry, Roster.stats(entry, Roster.PLAYTEST_LEVEL, _player_nature), Roster.loadout(entry))
		_base_speeds[player] = player.panel[5]
		_update_effective_speed(player)
		arena.screens[0].set_fighter(player)
		_maybe_unlock_golden_shuriken(player)
		# 原作形态变化 / 进化完成播 SE_REAPOKE（evolution_graphics.c），归档为 special/se_shiny。
		Sfx.play_battle(self, Sfx.SHINY, -6.0)
	if _bond_cinematic.stage != BondCinematic.Stage.FINISHED:
		_present_bond_cinematic()
		return
	_bond_cinematic.hide()
	_bond_cinematic.queue_free()
	_bond_cinematic = null
	_activate_field_trainers()
	player.hit_pose_clock = -1
	player.hit_flash = 0
	player.attack_flash = 0
	player.refresh_pose(frame_number)
	last_notice = "小智版甲贺忍蛙  牵绊变身"
	notice_left = 90
	world_view.restore_overview()
	_gold_camera_weight = 0.0
	hud.show()
	hud.refresh()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	var key := event as InputEventKey
	if key != null and key.pressed and player_party.size() > 1:
		var code := key.physical_keycode if key.physical_keycode != 0 else key.keycode
		if code >= KEY_1 and code <= KEY_6:
			get_viewport().set_input_as_handled()
			switch_player_to_slot(code - KEY_1)
			return
	if event.is_action_pressed("battle_jump") and is_showing_entrance():
		get_viewport().set_input_as_handled()
		_skip_entrance_requested = true
	elif event.is_action_pressed("interact") and is_mega_evolving():
		get_viewport().set_input_as_handled()
		_bond_cinematic.continue_dialogue()
	elif event.is_action_pressed("battle_mega") and can_start_mega_evolution():
		get_viewport().set_input_as_handled()
		_begin_mega_evolution()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		exit_requested.emit()


func _physics_process(delta: float) -> void:
	if fighters.is_empty():
		return
	if is_showing_entrance():
		_clicked_skill_slots = 0
		_entrance_time += delta
		if _skip_entrance_requested or _entrance_time >= _trainer_entrance.total_duration:
			finish_entrance()
		else:
			_update_entrance_view()
		return
	if is_mega_evolving():
		_step_mega_evolution()
		return
	for index in range(4):
		if Input.is_action_just_pressed("battle_skill_%d" % (index + 1)):
			_clicked_skill_slots |= 1 << index
	_buffered_jump = _buffered_jump or Input.is_action_just_pressed("battle_jump")
	_buffered_dodge = _buffered_dodge or Input.is_action_just_pressed("battle_dodge")
	if impact_beat.step():
		return
	var swap := _trainer_entrance.swaps[0]
	if not swap.is_empty() and swap.age >= 0 and swap.age < 4 and result.is_empty():
		_slow_swap_tick = not _slow_swap_tick
		if _slow_swap_tick:
			return
	var slots: Array[int] = []
	for index in range(4):
		if (_clicked_skill_slots & (1 << index)) != 0:
			slots.append(index)
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var computer := _computer_input()
	var enemy_slots := [] if computer.slot < 0 else [computer.slot]
	var jump := _buffered_jump
	var dodge := _buffered_dodge
	_clicked_skill_slots = 0
	_buffered_jump = false
	_buffered_dodge = false
	advance(direction, jump, slots, computer.direction, enemy_slots, computer.jump, dodge)


func advance(direction: Vector2, jump: bool, slots: Array,
		enemy_direction := Vector2.ZERO, enemy_slots: Array = [], enemy_jump := false,
		dodge := false, enemy_dodge := false) -> void:
	_ten_secondary.tick(self)
	if _ten_secondary.has_choice(self):
		hud.refresh()
		return
	if is_mega_evolving():
		_step_mega_evolution()
		return
	if result.is_empty():
		_replace_knocked_out_fighters()
		_step_swaps()
		_sync_gas()
		for side in _screens.size():
			var barriers: Dictionary = _screens[side]
			for key in barriers.keys():
				barriers[key] -= 1
				if barriers[key] <= 0:
					_erase_screen_record(side, key)
	frame_number += 1
	for side in _tailwind_until.size():
		if _tailwind_until[side]>=0 and _tailwind_until[side]<=frame_number:
			_tailwind_until[side]=-1
			if side<fighters.size():
				_update_effective_speed(fighters[side])
				if fighters[side].hp>0:_show_feedback(fighters[side],"顺风  结束",Color("#cfefff"))
	_status_visuals = _status_visuals.filter(func(event: Dictionary) -> bool: return frame_number < event.until)
	for guard in _status_guards.keys():
		if guard.hp <= 0 or int(_status_guards[guard].locked_until) <= frame_number:
			_status_guards.erase(guard)
	notice_left = maxi(0, notice_left - 1)
	for feed: Array in status_lines:
		if not feed.is_empty() and feed.front().until <= frame_number:
			feed.pop_front()
			if not feed.is_empty(): feed.front().until = frame_number + 100
	_age_visuals()
	if not result.is_empty():
		_tick_scout_notices()
		_stone_spines.clear()
		_frenzy.finish(self)
		_blast.finish(self)
		_ultimate.expire(self)
		_ten.expire(self)
		_pac.expire(self)
		_pac_bulk.expire(self)
		_kinetic.finish(self)
		_vvs.finish(self)
		var positions: Array[Vector2] = [player.position, enemy.position]
		var ignored_hits: Array[Dictionary] = []
		_step_ranged_attacks(positions, ignored_hits, false)
		for fighter in fighters:
			fighter.moving = false
			fighter.tick_status()
			if fighter.flight_state == Fighter.FlightState.FLYING:
				fighter.begin_descent(frame_number)
			fighter.update_height(frame_number)
			if fighter.ace_return_clock >= 0:
				_step_ace_return(fighter)
			else:
				_step_hit_retreat(fighter)
			fighter.finish_frame(fighter.break_left > 0, false, frame_number)
		_sync_view()
		hud.refresh()
		return

	_tick_tempo_abilities()
	var old_positions: Array[Vector2] = [player.position, enemy.position]
	var old_heights: Array[float] = [player.height, enemy.height]
	var broken: Array[bool] = [player.break_left > 0, enemy.break_left > 0]
	var previous_weather := _active_weather()
	terrain.step(self)
	var ability_tick := previous_weather != "" and frame_number <= weather.expires and (
		(weather.expires - frame_number) % BattleWeather.PULSE_INTERVAL == 0)
	var weather_pulse := weather.step(frame_number)
	if previous_weather != _active_weather():
		_refresh_weather_speeds()
	_frame_weather = _active_weather()
	_resolving_frame = true
	var retreating: Array[bool] = [player.hit_retreat_left > 0, enemy.hit_retreat_left > 0]
	_ten.expire(self)
	_pac.expire(self)
	_pac_bulk.expire(self)
	_frenzy.begin_frame(self)
	var movement_locked := not ranged_clashes.is_empty()
	var releases: Array[bool] = [false, false]
	var hits: Array[Dictionary] = []
	for fighter in fighters:
		if fighter.phantom_hidden or not _absent(fighters.find(fighter)):
			fighter.tick_status(movement_locked)
			if fighter.sky_slot >= 0 and not fighter.sky_announced and fighter.cooldowns[fighter.sky_slot] == 0:
				fighter.sky_announced = true
				_sky_event(&"ready", fighter, fighters[1 - fighters.find(fighter)].position, 20)
	_step_outrage_runs(movement_locked)
	_take_input(player, enemy, direction, jump, slots, dodge, movement_locked)
	_take_input(enemy, player, enemy_direction, enemy_jump, enemy_slots, enemy_dodge, movement_locked)
	for index in fighters.size():
		var entrant := fighters[index]
		if entrant.phantom_phase == &"exit" and entrant.phantom_anim_start == frame_number:
			# Placement is a discontinuity, not a swept movement across the arena.
			old_positions[index] = entrant.position
	var dodge_protected: Array[bool] = [player.dodge_invulnerable(), enemy.dodge_invulnerable()]

	var directions: Array[Vector2] = [direction, enemy_direction]
	for index in range(2):
		var fighter := fighters[index]
		if not _trainer_entrance.swaps[index].is_empty():
			continue
		if not movement_locked or fighter.flight_active():
			fighter.update_height(frame_number)
		if fighter.pending_cast.has("slam"):
			continue  # Sample both teams after regular movement, before separating bodies.
		# Do not transfer a rush to a replacement when the selected opponent leaves play.
		if fighter.pending_cast.has("rush_target"):
			var target := fighters[1 - index]
			if target != fighter.pending_cast.rush_target or target.hp <= 0 or _absent(1 - index):
				if fighter.pending_cast.has("rush_launch_frame") and not fighter.pending_cast.has("outrage_round"):
					_release(fighter, target, fighter.move_at(fighter.action_slot), false, hits)
				else:
					_cancel(fighter)
				continue
		var input_dir := Vector2.ZERO if _combos.has(fighter) or fighter.pending_cast.has("ten_polygon") or _kinetic.owns_shadow(fighter) else directions[index]
		if _outrage_runs.has(fighter) and fighter.action_slot < 0:
			input_dir = (Vector2(_outrage_runs[fighter].peel_point) - fighter.position).limit_length(6.0) / 6.0
		releases[index] = _move_fighter(fighter, input_dir, old_positions[1 - index], movement_locked)
	# Resolve close-in movement against both fighters' positions after their ordinary movement.
	var positions_after_movement: Array[Vector2] = [player.position, enemy.position]
	for index in range(2):
		var fighter := fighters[index]
		if releases[index] and fighter.action_slot >= 0 and fighter.move_at(fighter.action_slot).get("speed_blink",false):
			if _frenzy.block_blink(self,fighter,fighters[1-index].position):
				old_positions[index]=fighter.position
				positions_after_movement[index]=fighter.position
				continue
			if _vvs.blink(self,fighter,fighters[1-index],positions_after_movement[1-index],fighter.move_at(fighter.action_slot)):
				# Discontinuity: neither contact nor ranged collision sweeps a phantom
				# path between the source and destination, nor adds walked distance.
				old_positions[index]=fighter.position
				positions_after_movement[index]=fighter.position
	for index in range(2):
		var fighter := fighters[index]
		if not movement_locked and fighter.pending_cast.has("slam"):
			releases[index] = _step_body_slam(fighter, 1 - index, positions_after_movement[1 - index])
		if not movement_locked and fighter.lock_dash_pose == Fighter.LockDashPose.CLOSE:
			var move := fighter.move_at(fighter.action_slot)
			_close_on_target(fighter, positions_after_movement[1 - index], move)

	for index in range(2):
		var fighter:=fighters[index]
		if _frenzy.constrain(self,fighter,old_positions[index],true):releases[index]=true
	# Resolve dash contact against the original paths before any body separation.
	if not movement_locked and not fighters.any(func(fighter: Fighter) -> bool:
		return fighter.has_boundary_dash() or fighter.pending_cast.has("slam") or fighter.ace_return_flying() or (
			fighter.dodge_clock >= 0 and fighter.dodge_clock < Fighter.DODGE_MOVE_FRAMES) or (
			fighter.lock_dash_pose in [Fighter.LockDashPose.DASH, Fighter.LockDashPose.CLOSE])):
		if not _absent(0) and not _absent(1):
			_separate_fighters()

	for index in range(2):
		_frenzy.constrain(self,fighters[index],old_positions[index],false)
	if not movement_locked:
		var target_heights: Array[float] = [enemy.height, player.height]
		for index in range(2):
			var fighter := fighters[index]
			if fighter.flight_state == Fighter.FlightState.FLYING and fighter.is_flight_dashing():
				var move := fighter.move_at(fighter.action_slot)
				var gap := fighter.position.distance_to(fighters[1 - index].position)
				var frames_to_contact := 1.0 + maxf(0.0, gap - float(move.reach)) / (float(move.dash_speed) * STEP)
				var goal := maxf(FLIGHT_DASH_MIN_HEIGHT, target_heights[index])
				var step := minf(FLIGHT_DASH_VERTICAL_SPEED * STEP, absf(goal - fighter.height) / frames_to_contact)
				fighter.height = move_toward(fighter.height, goal, step)

	var dash_contacts: Array[float] = [-1.0, -1.0]
	for index in range(2):
		if movement_locked:
			break
		var fighter := fighters[index]
		if fighter.action_slot < 0 or fighter.windup_left > 0:
			continue
		var move := fighter.move_at(fighter.action_slot)
		if move.kind != "dash" or fighter.pending_cast.get("frenzy_wall_blocked",false):
			continue
		var target := fighters[1 - index]
		if move.get("locked_dash", false):
			if fighter.lock_dash_pose == Fighter.LockDashPose.DASH and target.hp > 0:
				var start := old_positions[1 - index] - old_positions[index]
				var end := target.position - fighter.position
				if fighter.is_flight_dashing():
					dash_contacts[index] = _swept_height_contact(start, end, old_heights[1 - index] - old_heights[index],
						target.height - fighter.height, float(move.reach), FLIGHT_DASH_CONTACT_HEIGHT)
				else:
					dash_contacts[index] = _swept_circle_contact(start, end, float(move.reach))
		else:
			dash_contacts[index] = _dash_contact(fighter, target, move, old_positions[index], old_positions[1 - index])
	for index in range(2):
		if dash_contacts[index] >= 0.0:
			var fighter := fighters[index]
			fighter.position = old_positions[index].lerp(fighter.position, dash_contacts[index])
			if fighter.flight_state == Fighter.FlightState.FLYING and fighter.is_flight_dashing():
				fighter.height = lerpf(old_heights[index], fighter.height, dash_contacts[index])

	for index in range(2):
		var fighter := fighters[index]
		var distance := fighter.position.distance_to(old_positions[index])
		fighter.moving = distance > 0.1
		if fighter.moving:
			fighter.walked = fposmod(fighter.walked + distance, 64.0)
			if fighter.dodge_clock >= 0:
				_sample_dodge_trail(fighter, old_positions[index])
		if fighter.action_slot < 0:
			continue
		var move := fighter.move_at(fighter.action_slot)
		if move.get("outrage_fx", false) and fighter.moving and fighter.pending_cast.has("rush_launch_frame"):
			_five_event("outrage", "trail", old_positions[index], fighter.position, 17, fighter,
				{"from_height":old_heights[index],"to_height":fighter.height,"round":fighter.pending_cast.outrage_round,
					"total":fighter.pending_cast.outrage_total})
		if move.get("flail_power", false):
			# Sample each tick, before either side takes that tick's damage. Keep old wakes immutable.
			fighter.pending_cast["power"] = _move_power(fighter, fighters[1 - index], move, fighter.hp)
		if move.get("sky_attack", false):
			var old_sky := fighter.sky_lift
			if not movement_locked:
				var remaining := fighter.position.distance_to(fighters[1-index].position) - float(move.reach)
				fighter.update_sky_attack_flight(frame_number, remaining, int(move.get("strike_delay_frames", LOCK_STRIKE_DELAY)))
			var in_dive := fighter.lock_dash_pose in [Fighter.LockDashPose.DASH, Fighter.LockDashPose.CLOSE]
			if in_dive and frame_number%2 == 0 and (fighter.moving or not is_equal_approx(old_sky,fighter.sky_lift)):
				_sky_event(&"trail",fighter,fighter.position,16,
					{"lift_a":old_heights[index]+old_sky+34.0*fighter.sprite_scale,
					"lift_b":fighter.height+fighter.sky_lift+34.0*fighter.sprite_scale},
					old_positions[index])
		var brave_previous_lift := fighter.brave_bird_lift
		var brave: bool = move.get("six_lunge") == "brave_bird"
		if not movement_locked and brave:
			var distance_left := fighter.position.distance_to(fighters[1 - index].position) - float(move.reach)
			fighter.update_brave_bird_flight(frame_number, distance_left, int(move.get("strike_delay_frames", LOCK_STRIKE_DELAY)))
		var brave_diving: bool = brave and fighter.lock_dash_pose == Fighter.LockDashPose.CLOSE and not is_equal_approx(brave_previous_lift, fighter.brave_bird_lift)
		if move.has("six_lunge") and (fighter.moving or brave_diving) and frame_number % 2 == 0 and fighter.lock_dash_pose in [
				Fighter.LockDashPose.DASH, Fighter.LockDashPose.CLOSE]:
			_lunge_event(int(move.official_move_id), &"trail", old_positions[index], fighter.position, 17, fighter)
		if move.has("seven_lunge") and fighter.moving and frame_number % 2 == 0 and fighter.lock_dash_pose in [
				Fighter.LockDashPose.DASH, Fighter.LockDashPose.CLOSE]:
			_seven_lunge_event(int(move.official_move_id), &"trail", old_positions[index], fighter.position, 17, fighter)
		if ((move.get("starter_signature",false) and move.official_move_id == 663) or (move.get("followup_field",false) or move.get("voice_vacuum_speed",false) or move.get("kinetic_six",false) or move.get("ten_move",false)) and move.kind == "dash") and fighter.moving and fighter.pending_cast.has("rush_launch_frame"):
			_signature.trace(fighter, old_positions[index], fighter.position)
		if move.get("four_ground_lunge", false) and fighter.moving and fighter.lock_dash_pose in [
				Fighter.LockDashPose.DASH, Fighter.LockDashPose.CLOSE]:
			_four_event(int(move.official_move_id), &"trail", old_positions[index], fighter.position, 18, fighter,
				{"lift_a":old_heights[index]+25.0*fighter.sprite_scale,"lift_b":fighter.height+25.0*fighter.sprite_scale})
		var old_lift := fighter.dragon_rush_lift
		if not movement_locked and move.get("directional_rush_fx") == "dragon_rush":
			var remaining := fighter.position.distance_to(fighters[1 - index].position) - float(move.reach)
			fighter.update_dragon_rush_lift(frame_number, remaining, int(move.get("strike_delay_frames", LOCK_STRIKE_DELAY)))
		var diving := not is_equal_approx(old_lift, fighter.dragon_rush_lift)
		if (fighter.moving or diving) and move.has("directional_rush_fx") and fighter.pending_cast.has("rush_launch_frame"):
			# The final plunge can be purely vertical, including point-blank casts.
			var axis := old_positions[index].direction_to(fighter.position) if fighter.moving else fighter.facing
			var style: String = move.directional_rush_fx
			_burst(old_positions[index], Rush.TINT[style], "directional_rush_wake", axis,
				Rush.WAKE_LIFE[style], distance, null, old_heights[index] + old_lift)
			# dash_left measures only the straight leg. Keep the trail continuous through correction.
			bursts.back().merge({"style": style, "end_height": fighter.height + fighter.dragon_rush_lift,
				"phase": fighter.pending_cast.rush_distance})
			if style == "flail":
				bursts.back()["power"] = fighter.pending_cast.power
			fighter.pending_cast.rush_distance += distance
		elif move.get("electric_fx") == "spark" and fighter.windup_left == 0 and fighter.position != old_positions[index]:
			var step := fighter.position - old_positions[index]
			_burst(old_positions[index], Electric.SUN, "spark_wake", step.normalized(), 8, step.length(), null, fighter.height + 33.0)
		elif fighter.moving and fighter.has_boundary_dash():
			var origin := old_positions[index]
			var motion := fighter.position - origin
			_burst(origin - ArenaArt.visual_lift(21.0), Color.WHITE, "quick_attack_trail",
				motion.normalized(), QUICK_ATTACK_TRAIL_FRAMES, motion.length())
		elif fighter.moving and fighter.lock_dash_style == "liquidation" and fighter.lock_dash_pose in [
					Fighter.LockDashPose.DASH, Fighter.LockDashPose.CLOSE]:
			liquidations[fighter].record_motion(old_positions[index], fighter.position, frame_number)
		elif (fighter.lock_dash_style in ["flame_charge", "flare_blitz"]
				and fighter.lock_dash_pose == Fighter.LockDashPose.DASH and (
					fighter.moving or not is_equal_approx(fighter.height, old_heights[index]))):
			flame_charges[fighter].record_motion(old_positions[index], fighter.position, frame_number, old_heights[index])
		elif fighter.moving and fighter.lock_dash_pose == Fighter.LockDashPose.DASH:
			if move.has("martial_fx"):
				var step := fighter.position - old_positions[index]
				var style: String = move.martial_fx
				_burst(old_positions[index], Martial.COLORS[style], "martial_wake", step.normalized(),
					13 if style == "brick_break" else 6, step.length(), null,
					old_heights[index] + 25.0 if style == "brick_break" else fighter.height + (8 if style=="low_sweep" else 32))
				bursts.back()["style"] = style
				if style == "brick_break":
					bursts.back()["end_height"] = fighter.height + 25.0
					bursts.back()["tick"] = frame_number
					if (frame_number - fighter.lock_dash_started) % 3 == 0:
						_sample_dash_afterimage(fighter, old_positions[index], Color("#c47d69"), 8)
				if style == "mach_punch" and (frame_number-fighter.lock_dash_started)%2 == 0:
					_sample_dash_afterimage(fighter, old_positions[index], Color("#91ebff"), 6)
			elif move.has("blade_fx"):
				var step := fighter.position - old_positions[index]
				var style: String = move.blade_fx
				if style == "shadow_claw":
					_sample_ambush_trail(fighter, old_positions[index])
				elif style == "slash":
					_burst(old_positions[index], MetalClawEffect.SILVER, "slash_trail", step.normalized(), 7, step.length(), null, fighter.height)
				elif style == "scratch" and frame_number % 3 == 0:
					_sample_dash_afterimage(fighter, old_positions[index], Color("#c0bbaa"), 4)
				if style != "slash":
					_burst(old_positions[index], Blade.TINT[style], "blade_wake", step.normalized(),
						4 if style == "scratch" else 7, step.length(), null, old_heights[index] + 34.0)
					bursts.back()["style"] = style
			elif move.has("charged_fx"):
				var step := fighter.position - old_positions[index]
				_burst(old_positions[index], Electric.SUN, "charged_wake", step.normalized(), 5 if move.charged_fx == "bite" else 9, step.length(), null, fighter.height + 36.0)
				bursts.back().merge({"style":move.charged_fx, "on_floor":fighter.grounded()})
				if move.charged_fx in ["bite","crunch"]:
					_sample_ambush_trail(fighter, old_positions[index])
			elif fighter.lock_dash_style == "ambush":
				_sample_ambush_trail(fighter, old_positions[index])
			elif fighter.lock_dash_style == "leaf_blade":
				var motion := fighter.position - old_positions[index]
				_burst(old_positions[index], LEAF_GREEN, "leaf_trail", motion.normalized(),
					8, motion.length(), null, fighter.height)
			elif fighter.lock_dash_style == "x_scissor":
				var motion := fighter.position - old_positions[index]
				_burst(old_positions[index], XScissorEffect.CYAN, "x_scissor_trail", motion.normalized(),
					XScissorEffect.TRAIL_FRAMES, motion.length(), null, fighter.height)
			elif fighter.metal_claw_dashing():
				var motion := fighter.position - old_positions[index]
				_burst(old_positions[index], MetalClawEffect.SILVER, "metal_claw_trail", motion.normalized(),
					MetalClawEffect.TRAIL_FRAMES, motion.length(), null, fighter.height)
				bursts.back()["source"] = fighter
			elif fighter.lock_dash_style == "close_combat":
				_sample_close_combat_wake(fighter, old_positions[index])
			elif fighter.lock_dash_style == "aerial_ace":
				_sample_ace_wake(fighter, old_positions[index])
			elif fighter.lock_dash_style == "high_horsepower" and (frame_number - fighter.lock_dash_started) % 2 == 0:
				var motion := fighter.position - old_positions[index]
				_burst(old_positions[index], Color.WHITE, "horsepower_wake", motion.normalized(), 19, motion.length())
			elif fighter.lock_dash_style == "blaze_kick" and (frame_number - fighter.lock_dash_started) % 2 == 0:
				var motion := fighter.position - old_positions[index]
				_burst(old_positions[index], Color.WHITE, "blaze_kick_wake",
					motion.normalized(), BlazeKickEffect.WAKE_FRAMES, 0.0)
		var dash_connected := dash_contacts[index] >= 0.0
		if dash_connected and move.get("locked_dash", false):
			var strike_delay := int(move.get("strike_delay_frames", LOCK_STRIKE_DELAY))
			if strike_delay > 0:
				fighter.lock_dash_pose = Fighter.LockDashPose.CLOSE
				fighter.lock_dash_strike_frame = frame_number + strike_delay
				if fighter.lock_dash_style == "close_combat" and fighter.moving:
					_burst(fighter.position, Color.WHITE, "quick_dust", fighter.facing, DASH_DUST_FRAMES, 0.0, DASH_DUST)
				continue
		if releases[index] or dash_connected:
			_release(fighter, fighters[1 - index], move, dash_connected, hits)

	_step_combos(hits, movement_locked)
	_ultimate.expire(self)
	_kinetic.step(self,hits,old_positions,old_heights)
	_vvs.step(self,hits,old_positions,old_heights)
	_signature.step(self,hits,old_positions)
	_field_moves.step(self)
	_step_stone_spines(hits)
	_step_ranged_attacks(old_positions, hits,true,old_heights)
	_frenzy.settle_due(self,hits)
	_blast.step(self,hits)
	var was_hit := [false, false]
	var health_before_hits := [player.hp, enemy.hp]
	var ace_hits: Array[Dictionary] = []
	var dragon_tail_hits: Array[Dictionary] = []
	var indirect_hits: Array[Dictionary] = []
	var recoil_hp: Dictionary[Fighter, int] = {}
	var smash_recoil_hits: Dictionary[Fighter, Dictionary] = {}
	var wild_recoil_points: Dictionary[Fighter, Vector2] = {}
	var bird_recoil_hits: Dictionary[Fighter, Fighter] = {}
	var seven_kisses: Dictionary[Fighter, Fighter] = {}
	var drained_hp: Dictionary[Fighter, int] = {}
	var field_heals: Dictionary = {}
	var field_recoils: Dictionary = {}
	var drain_punch_hits := {}
	var break_contacts: Array[Dictionary] = [{}, {}]
	for hit in hits:
		var target_index := fighters.find(hit.target)
		if target_index < 0 or _absent(target_index):
			_note_cast_failure(hit.get("cast", {}), "target_lost")
			continue
		var source: Fighter = hit.source
		if _frenzy.block_direct(self,hit):continue
		if hit.has("frenzy_ring") and not _frenzy.valid(self,hit.frenzy_ring):
			_note_cast_failure(hit.cast,"target_lost")
			_frenzy.settle(self,hit)
			continue
		var source_index := fighters.find(source)
		var source_hp: int = health_before_hits[source_index] if source_index >= 0 else source.hp
		var target_hp_before: int = hit.target.hp
		var pac_sub_before: int = hit.target.substitute_hp
		var applied := _apply_hit(hit, broken[target_index], source_hp, dodge_protected[target_index])
		if hit.has("frenzy_ring"):_frenzy.settle(self,hit)
		elif hit.has("blast_field"):_blast.settle(self,hit)
		elif hit.move.get("starter_ultimate",false):_ultimate.settle(self,hit)

		if hit.move.has("pac_bulk_key") and (hit.target.hp<target_hp_before or hit.target.substitute_hp<pac_sub_before):
			_pac_bulk.event(self,String(hit.move.pac_bulk_key),"hit",source,hit.target)
		if hit.move.get("pac_preview",false) and int(hit.move.official_move_id) in [861,491,506,317,517,246,101,484,328]:
			if hit.target.hp<target_hp_before or hit.target.substitute_hp<pac_sub_before:
				_pac.event(self,int(hit.move.official_move_id),hit.target,source)
		if hit.move.get("ten_move",false):
			var landed:bool=hit.target.hp<target_hp_before or hit.get("ten_substitute",false)
			if landed:_ten.event(self,int(hit.move.official_move_id),"hit",source,hit.target,25)
			elif not hit.get("protected",false):_ten.event(self,int(hit.move.official_move_id),"miss",source,hit.target,12)
		if hit.move.get("kinetic_six",false):
			_kinetic.settle(self,hit,applied)

		if hit.move.get("speed_blink",false) and not applied and not hit.get("vvs_substitute",false):
			_combos.erase(source) # A miss, protection or immunity cannot create another body hit.
		if hit.move.get("voice_vacuum_speed",false) and not applied and not hit.get("protected",false) and not hit.get("vvs_substitute",false):
			_vvs.event(self,hit.move,"miss",source.position,hit.target.position,hit.target.height,null,12)
		if hit.move.get("followup_field",false) and not applied and not hit.get("protected",false) and not hit.get("field_status_queued",false):
			_field_moves.event(self,int(hit.move.official_move_id),"miss",source,hit.target,15)
		if hit.move.get("starter_signature",false) and not applied and not hit.get("protected",false):
			_signature.event(self, int(hit.move.official_move_id), "miss", source.position, hit.target.position, hit.target, 12)
		if hit.has("stone_endpoint"):
			_stone_edge_spike(hit.stone_endpoint, -hit.toward_impact, hit.target.hp < target_hp_before, hit.get("critical", false))
		if hit.move.get("outrage_fx", false) and hit.target.hp == target_hp_before and not hit.get("protected", false):
			_five_event("outrage", "miss", source.position, Vector2(hit.target.position), 16, null,
				{"height":source.height,"round":hit.cast.outrage_round,"total":hit.cast.outrage_total})
		if hit.has("gunk_shot"):
			_six_end_gunk_stream(hit.gunk_shot, hit.target if hit.get("gunk_hp_contact", false) else null)
		if applied:
			var move_id := int(hit.move.get("official_move_id",0))
			if move_id == 861:
				_ice_spinners.append(source)
			elif move_id in [798,727]:
				terrain.remove(self)
			elif hit.move.name == "超极巨旋风袭卷":
				terrain.defog(self,hit.target)
			elif Terrain.CREATED.has(move_id):
				terrain.queue(source,Terrain.CREATED[move_id])
			if hit.target.hp < target_hp_before and hit.target.ability_id == 269:
				terrain.queue(hit.target,"grass")
			was_hit[target_index] = true
			if hit.get("broke_stamina", false):
				break_contacts[target_index] = hit
			if hit.has("indirect"):
				indirect_hits.append({"source":source,"amount":hit.indirect,"label":Abilities.label_for(hit.target.ability_id),
					"field_ooze":hit.move.get("followup_field",false) and move_id==202 and hit.get("field_ooze",false),"victim":hit.target})
			if hit.has("recoil_hp"):
				recoil_hp[source] = recoil_hp.get(source, 0) + int(hit.recoil_hp)
				if hit.move.get("followup_field",false) and move_id==452: field_recoils[source] = hit.target
				if hit.move.get("four_ground_lunge", false) and hit.move.official_move_id == 528:
					wild_recoil_points[source] = hit.target.position
				if hit.move.get("close_vfx") == "head_smash":
					smash_recoil_hits[source] = hit
				elif hit.move.get("six_lunge") == "brave_bird":
					bird_recoil_hits[source] = hit.target
				if hit.move.has("ram_fx") and source.hp > 0:
					_burst(source.position, Color.WHITE, "ram_recoil", -source.attack_direction,
						14, hit.move.ram_fx, null, source.height + 24.0 * source.sprite_scale)
			if hit.has("drained_hp"):
				drained_hp[source] = drained_hp.get(source, 0) + int(hit.drained_hp)
				if hit.move.get("followup_field",false) and move_id==202: field_heals[source] = hit.target
				if hit.move.get("martial_fx") == "drain_punch":
					var punch_hits: Array = drain_punch_hits.get(source, [])
					punch_hits.append(hit)
					drain_punch_hits[source] = punch_hits
				if hit.move.get("official_move_id",0) == 577:
					seven_kisses[source] = hit.target
			if hit.move.has("aerial_ace_frames"):
				ace_hits.append(hit)
			if hit.get("seven_dragon_tail", false):
				dragon_tail_hits.append(hit)
			_queue_hit_stages(hit)
		elif hit.get("protected", false):
			# A shield contact is neither a body hit nor a whiff. Keep the held
			# stream's visual tail, but do not trigger hit-only bursts or effects.
			if hit.has("legendary_shot"):
				_finish_legendary(hit.legendary_shot)
			elif hit.has("five_shot"):
				_finish_five_stream(hit.five_shot, false, true)
		elif hit.move.get("sky_attack", false):
			_sky_event(&"whiff", source, hit.target.position, 14)
		elif hit.move.has("seven_lunge"):
			_seven_lunge_event(int(hit.move.official_move_id), &"whiff", source.position, Vector2(hit.target.position), 12, source)
		elif hit.move.has("six_lunge"):
			_lunge_event(int(hit.move.official_move_id), &"whiff", source.position, Vector2(hit.target.position), 12, source)
		elif hit.has("legendary_shot"):
			_finish_legendary(hit.legendary_shot)
		elif hit.has("five_shot"):
			_finish_five_stream(hit.five_shot)
		elif hit.has("onslaught_shot"):
			var shot: Dictionary = hit.onslaught_shot
			if hit.get("zap_accuracy_miss", false):
				# The remaining fraction of the missed shot is presentation only.
				# It cannot collide a second time or re-enter a clash.
				shot["zap_whizz_frame"] = frame_number
				projectiles.append(shot)
			else:
				_onslaught_shot_event(shot, "miss", 11)
		elif hit.move.has("lens_beam_fx") and hit.has("impact_point"):
			_burst(hit.impact_point, Color.WHITE, "lb_miss", -hit.toward_impact, 10, 0.0, null, hit.impact_height)
			bursts.back()["style"] = hit.move.lens_beam_fx
		elif hit.move.get("volley_fx") in Volley.SHOWCASE_KEYS and hit.has("impact_point"):
			_showcase_fade(hit.move.volley_fx, hit.impact_point, hit.impact_height, -hit.toward_impact)
		elif hit.move.has("volley_fx") and hit.has("impact_point"):
			_burst(hit.impact_point,type_color(hit.move.type),"volley_fade",-hit.toward_impact,9,0,null,hit.impact_height)
			if hit.move.volley_fx in Volley.VOLUMES:
				bursts.back()["storm"] = hit.move.volley_fx
	for event in indirect_hits:
		var loss := mini(event.source.hp,event.amount)
		if loss > 0:
			event.source.hp -= loss
			_show_damage(event.source,"%s −%d" % [event.label,loss],Color("#e897fe"))
			if event.field_ooze: _field_moves.transfer(self,202,event.victim,event.source,true)
	for fighter in recoil_hp:
		var recoil := mini(fighter.hp, recoil_hp[fighter])
		if recoil > 0:
			fighter.hp -= recoil
			for record:Dictionary in hits:
				if record.source==fighter and record.move.get("kinetic_six",false) and record.move.official_move_id==834 and record.has("recoil_hp"):
					_kinetic.event(self,834,"recoil",record.target.position,fighter.position,fighter.height,fighter,26)
					break
			if field_recoils.has(fighter):
				_field_moves.event(self,452,"recoil",fighter,fighter,25)
				MoveSfx.play_field_detail(self,452,&"recoil")
			# Only real recoil after simultaneous hits and contact passives gets a return shock.
			if wild_recoil_points.has(fighter):
				_four_event(528, &"recoil", fighter.position, wild_recoil_points[fighter], 21, fighter, {"amount":recoil})
			if bird_recoil_hits.has(fighter):
				_lunge_event(413, &"recoil", fighter.position, bird_recoil_hits[fighter].position, 13, fighter)
			var smash: Dictionary = smash_recoil_hits.get(fighter, {})
			if fighter.lock_dash_style == "flare_blitz" and flame_charges.has(fighter):
				fighter.flare_blitz_recoil_left = 8
				flame_charges[fighter].recoil(frame_number)
			if not smash.is_empty():
				bursts.append(CloseTechnique.event("head_smash", "recoil", fighter, -smash.toward_impact))
				_move_audio.head_smash_recoil(self)
				_show_damage(fighter, "反伤 %d" % recoil, Color("#ff9673"))
				damage_numbers.back()["smash_victim"] = smash.damage_number
			else:
				_show_damage(fighter, "反伤 %d" % recoil, Color("#ff9673"), -fighter.attack_direction * 64.0, 48.0)
	for hit in hits:
		if hit.get("item_damage_confirmed", false):
			_apply_life_orb_cost(hit.source, hit.target, hit, hit.move)
	for hit in hits:
		if hit.has("item_body_loss"):
			_apply_enigma_berry(hit.target, hit.source, hit.move, hit, hit.item_super_effective)
			_apply_shell_bell(hit.source, hit.target, hit, hit.move, hit.item_body_loss)
	for fighter in drained_hp:
		if fighter.hp > 0 and not fighter.effects.has("回复封锁"):
			var before_heal := fighter.hp
			var total_heal := mini(fighter.panel[0] - fighter.hp, drained_hp[fighter])
			fighter.hp += total_heal
			if total_heal > 0 and field_heals.has(fighter):
				_field_moves.transfer(self,202,field_heals[fighter],fighter,false)
				_show_feedback(fighter,"终极吸取 +%d" % total_heal,Color("#b7ffb0"))
			var punch_remaining := total_heal
			for punch_hit: Dictionary in drain_punch_hits.get(fighter, []):
				var punch_heal := mini(punch_remaining, int(punch_hit.get("drained_hp", 0)))
				if punch_heal <= 0:
					continue
				_burst(punch_hit.target.position, Martial.COLORS.drain_punch, "martial_heal", Vector2.RIGHT, 29,
					punch_heal, null, punch_hit.target.height + 32.0)
				bursts.back()["actor"] = fighter
				_show_damage(fighter,"+%d" % punch_heal,Color("#78ffad"),Vector2.LEFT*42,26)
				punch_remaining -= punch_heal
			if seven_kisses.has(fighter) and fighter.hp > before_heal:
				var victim: Fighter = seven_kisses[fighter]
				_seven_event(577,&"drain",victim.position,fighter.position,43,fighter)
				_seven_event(577,&"heal",fighter.position,victim.position,40,fighter,{"amount":fighter.hp-before_heal})
				_show_feedback(fighter,"吸取之吻 +%d" % (fighter.hp-before_heal),Color("#ffb5d6"))
	if ability_tick:
		_weather_abilities(previous_weather)
	if ability_tick and previous_weather == "sun":
		for team in fighters.size():
			var solar := fighters[team]
			if solar.ability_id == 94 and solar.hp > 0 and not _absent(team) \
					and not HeldItems.blocks_utility_weather(solar, "sun"):
				var cost := mini(solar.hp, maxi(1, floori(solar.panel[0] / 8.0)))
				solar.hp -= cost
				_show_damage(solar, "太阳之力 %d" % cost, Color("#ffae69"))
	if not weather_pulse.is_empty() and weather_pulse == previous_weather:
		_apply_weather_pulse(weather_pulse)
	_tick_conditions()
	_tick_support_moves(was_hit)
	for hit in ace_hits:
		var source: Fighter = hit.source
		if fighters.has(source) and source.hp > 0 and source.stamina > 0.0 and source.break_left == 0:
			_begin_ace_return(source, float(hit.move.return_distance))
	for user in _exploding:
		user.hp = 0
	_exploding.clear()
	var holding_clash := not ranged_clashes.is_empty()
	if holding_clash:
		var toward_enemy := player.position.direction_to(enemy.position)
		if not toward_enemy.is_zero_approx():
			player.facing = toward_enemy
			enemy.facing = -toward_enemy
	for index in range(2):
		var fighter := fighters[index]
		if fighter.pending_cast.has("roost") and (
				was_hit[index] or fighter.major in Status.HARD or fighter.effects.has("畏缩")):
			_cancel(fighter)
		# All hits have resolved against the pre-retreat paths. Apply the first step before drawing this frame.
		if (was_hit[index] and not retreating[index] and fighter.hit_retreat_left == 0
				and not movement_locked and not holding_clash and _can_start_hit_retreat(fighter)):
			_step_hit_retreat(fighter)
		_frenzy.constrain(self,fighter,old_positions[index],false)
		fighter.finish_frame(broken[index], was_hit[index], frame_number, holding_clash,
			_ranged_cast_pose_direction(fighter))
		if not broken[index] and fighter.break_left > 0:
			if not fighter.break_impact_direction.is_zero_approx():
				_start_camera_shake(fighter.break_impact_direction, 14, 29.0, SHAKE_BREAK)
				var contact := break_contacts[index]
				var point: Vector2 = contact.get("impact_point", fighter.position)
				var lift: float = contact.get("impact_height", fighter.height + 26.0 * fighter.sprite_scale)
				impact_beat.queue_impact(frame_number, ImpactBeat.Strength.BREAK, point, lift,
					fighter.break_impact_direction, not contact.has("legendary_shot") and not contact.get("move",{}).get("starter_ultimate",false))
			fighter.break_impact_direction = Vector2.ZERO
		if fighter.hp <= 0:
			_frenzy.withdraw(self,fighter)
			_blast.withdraw(self,fighter)
			_kinetic.withdraw(fighter)
			# 原作在倒下动画启动前播 SE_FAINT（battle_controller_player.c / _opponent.c）。
			if not _faint_announced[index]:
				_faint_announced[index] = true
				_play_effect_sound(Sfx.FAINT, -7.0)
			_cancel(fighter)
			_clear_focus_energy(fighter)
		elif not broken[index] and fighter.break_left > 0:
			_cancel(fighter)
	_resolving_frame = false
	_sync_gas()
	_apply_frame_effects()
	var player_defeated := player.hp <= 0 and _first_living_slot(player_party) < 0
	var enemy_defeated := enemy.hp <= 0 and _first_living_slot(enemy_party) < 0
	var battle_finished := player_defeated or enemy_defeated
	var dragon_plans: Array[Dictionary] = []
	var item_swap_plans: Array[Dictionary] = []
	var forced_sides: Array[bool] = [false, false]
	if not battle_finished:
		dragon_plans = _dragon_tail_swap_plans(dragon_tail_hits)
		for plan: Dictionary in dragon_plans:
			forced_sides[int(plan.side)] = true
		# Decide and consume Red Card / Eject items before resolving theft, but
		# execute every forced leave only after Magician/Pickpocket resolved.
		item_swap_plans = _plan_item_swaps(forced_sides)
		for plan: Dictionary in item_swap_plans:
			forced_sides[int(plan.side)] = true
	for spinner in _ice_spinners:
		var forced := false
		for plan in item_swap_plans:
			if plan.get("red_card",false) and fighters[plan.side] == spinner: forced = true
		if spinner.hp > 0 and not forced: terrain.remove(self)
	_ice_spinners.clear()
	_resolve_item_ability_theft(forced_sides, battle_finished)
	if not battle_finished:
		_execute_dragon_tail_plans(dragon_plans)
		_execute_item_swap_plans(item_swap_plans)
	if player_defeated or enemy_defeated:
		for team in 2:
			_trainer_entrance.swaps[team].clear()
			_trainer_sprites[team].rotation.z = 0
			fighters[team].show()
		_trainer_entrance.hide()
		_activate_field_trainers()
		for fighter in fighters:
			fighter.dodge_clock = -1
			fighter.solar_charge.clear()
			fighter.clear_phantom()
			fighter.clear_sky_attack()
			var active: Dictionary = fighter.move_at(fighter.action_slot) if fighter.action_slot >= 0 else {}
			if not active.get("status_vfx", "").is_empty() or active.has("legendary_fx") or active.has("five_style") or active.get("discharge_fx", false) or fighter.charging_gold() or fighter.has_boundary_dash() or fighter.pending_cast.has("slam") or fighter.lock_dash_pose in [
					Fighter.LockDashPose.WINDUP, Fighter.LockDashPose.DASH, Fighter.LockDashPose.CLOSE]:
				_cancel(fighter)
			fighter.refresh_pose(frame_number)
		if player_defeated and enemy_defeated:
			result = "平局"
		else:
			result = "对手获胜" if player_defeated else "你赢了"
		weather.clear()
		terrain.clear()
		ground_effects.queue_redraw()
		weather_effects.queue_redraw()
		for ice in ice_beams:
			ice.stop(frame_number)
		for wave in surf_waves:
			if wave.move.has("five_style"):
				_move_audio.contact(wave.cast)
			if wave.holding():
				wave.finish_clash(frame_number, false)
		_move_audio.end_clash()
		for clash in ranged_clashes:
			_finish_legendary(clash.first)
			_finish_legendary(clash.second)
			_finish_five_stream(clash.first)
			_finish_lens_beam(clash.first)
			_finish_five_stream(clash.second)
			_finish_lens_beam(clash.second)
		ranged_clashes.clear()
		for effect in projectiles:
			_finish_legendary(effect)
			_finish_five_stream(effect)
			_finish_lens_beam(effect)
		# Finish the volley or flame stream without changing the settled result.
		projectiles = projectiles.filter(func(effect: Dictionary) -> bool:
			return (effect.segments > 1 or effect.has("flame_origin") or effect.has("hydro_origin")
				or effect.has("pulse_stop_distance") or effect.has("psyshock_until")))

	_finish_item_casts()
	if not battle_finished:
		_run_item_round_boundary()
	_tick_scout_notices()
	_sync_view()
	hud.refresh()


func _take_input(fighter: Fighter, target: Fighter, direction: Vector2, jump: bool,
		slots: Array, dodge: bool, movement_locked: bool) -> void:
	if fighter.recharge_left > 0 or _status_guard_locked(fighter) or not _trainer_entrance.swaps[fighters.find(fighter)].is_empty():
		return
	if fighter.action_slot >= 0 and fighter.move_at(fighter.action_slot).get("status_vfx", "") == "protect":
		return
	if fighter.phantom_hidden:
		if not movement_locked and slots.has(fighter.phantom_slot) and fighter.can_act():
			_start_move(fighter, target, Vector2.ZERO, fighter.phantom_slot)
		return
	if dodge and fighter.pending_cast.has("roost") and fighter.grounded() and not movement_locked and (
			fighter.stamina > DODGE_STAMINA and fighter.major not in Status.HARD):
		_cancel(fighter)
	if _combos.has(fighter) or _outrage_runs.has(fighter) or _kinetic.owns_shadow(fighter) or fighter.fail_left > 0 or fighter.effects.has("畏缩"): return
	if fighter.major in Status.HARD:
		jump = false
		dodge = false
	if jump and fighter.flight_state == Fighter.FlightState.FLYING:
		fighter.begin_descent(frame_number)
		return
	if dodge and not movement_locked and fighter.pending_cast.get("sky_phase") == &"charge" and (
			not fighter.height_action_active() and fighter.stamina > DODGE_STAMINA):
		_sky_event(&"interrupt", fighter, target.position, 20)
		_cancel(fighter)
	if not fighter.can_act() or fighter.fail_left > 0:
		return
	if not movement_locked and dodge and not fighter.height_action_active() and fighter.stamina > DODGE_STAMINA:
		if fighter.sky_slot >= 0:
			fighter.clear_sky_attack()
			_sky_event(&"interrupt", fighter, target.position, 20)
		var heading := direction.normalized() if not direction.is_zero_approx() else fighter.last_move_direction
		if not heading.is_zero_approx():
			fighter.facing = heading
		fighter.dodge_clock = 0
		fighter.spend(DODGE_STAMINA)
		return
	if not movement_locked and jump and fighter.can_start_height_action():
		fighter.start_height_action(frame_number)
		return
	for slot: int in slots:
		if _needs_struggle_for(fighter) and slot >= 0 and slot < 4:
			slot = 0
		if slot < 0 or slot >= fighter.moves.size():
			continue
		var move := _input_move(fighter, slot)
		if movement_locked and (move.kind == "dash" or move.has("slam_leap") or move.get("speed_blink",false)):
			continue
		# Ranged moves stay locked from the first clash frame until the clash winner lands.
		if _ranged_release_locked() and _is_ranged_move(move):
			continue
		if _start_move(fighter, target, direction, slot):
			return


func _input_move(fighter: Fighter, slot: int) -> Dictionary:
	return Roster.get_move("struggle") if _needs_struggle_for(fighter) else fighter.equipped_move(slot)


func _start_move(fighter: Fighter, target: Fighter, direction: Vector2, slot: int) -> bool:
	if _outrage_runs.has(fighter):
		return false
	var sky_stored := fighter.sky_slot >= 0
	if sky_stored and slot != fighter.sky_slot:
		return false
	var emerging := fighter.phantom_hidden
	if emerging and (slot != fighter.phantom_slot or fighter.cooldowns[slot] > 0):
		return false
	if emerging and (target != fighter.phantom_target or target.hp <= 0
			or not _trainer_entrance.swaps[fighters.find(target)].is_empty() or _absent(fighters.find(target))):
		fighter.clear_phantom()
		fighter.endlag_timer.total = 0
		fighter.recovery_left = 12
		_show_feedback(fighter, "潜灵奇袭  目标已离场", Color("#d7a3ff"))
		_lunge_event(566, &"whiff", fighter.position, target.position, 14, fighter)
		return true
	if not emerging and not sky_stored and not fighter.solar_charge.active() and Tempo.truant_blocks(fighter, frame_number):
		return false
	if fighter.recharge_left > 0 or not fighter.solar_charge.allows(slot):
		return false
	var move := _input_move(fighter, slot)
	if move.is_empty() or fighter.fail_left > 0 or fighter.effects.has("畏缩") or Status.blocked(fighter,move) != "":
		return false
	var status_style: String = move.get("status_vfx", "")
	if status_style == "light_screen" and _screens[fighters.find(fighter)].has("光墙"):
		return false
	if status_style == "aqua_ring" and _status_aqua.has(fighter):
		return false
	var struggle: bool = move.get("struggle", false)
	if struggle and fighter.struggle_cooldown > 0:
		return false
	if not struggle and (not fighter.has_pp(slot) or fighter.cooldowns[slot] > 0):
		return false
	if struggle and not _needs_struggle_for(fighter):
		return false
	if not struggle and _assault_vest_active(fighter) and String(move.get("category", "")) == "status":
		return false
	if not struggle and _choice_lock_active(fighter) and String(move.get("name", "")) != String(fighter.choice_lock_move):
		return false
	# Stored sunlight already paid the normal stamina cost during gathering.
	var stored := fighter.solar_charge.active() or emerging or sky_stored
	if not stored and fighter.stamina <= float(move.stamina):
		return false
	if not fighter.can_start_move_at_height(move) or ((move.get("ultimate_ground",false) or move.get("grounded_only",false)) and not fighter.grounded()):
		return false
	var locked_dash: bool = move.get("locked_dash", false)
	var sky: bool = move.get("sky_attack", false)
	var transform_move: bool = move.get("status_effect") == "transform"
	if transform_move and (_transformed.has(fighter) or _transformed.has(target)):
		return false
	var needs_target: bool = (move.kind in RANGED_KINDS or locked_dash or move.get("sacred_area",false) or move.get("blast_burn_field",false) or move.get("frenzy_enclosure",false) or move.get("shadow_runner",false) or move.get("speed_blink",false) or move.has("wave_speed")
		or move.has("slam_leap") or move.get("stone_edge_fx", false) or transform_move or move.has("target_stages"))
	if move.get("official_move_id",0)==275 and fighter.effects.has("扎根"):
		return false
	if locked_dash and int(move.get("official_move_id",0)) in [861,484] and _absent(fighters.find(target)):
		return false
	if needs_target and target.hp <= 0 and (not sky or sky_stored):
		return false
	if sky_stored and (not sky or _absent(fighters.find(target)) or not _trainer_entrance.swaps[fighters.find(target)].is_empty()):
		return false
	if (move.has("slam_leap") or move.get("outrage_fx", false) or move.get("stone_edge_fx", false)) and (
			_absent(fighters.find(target)) or not _trainer_entrance.swaps[fighters.find(target)].is_empty()):
		return false
	if (move.get("starter_ultimate",false) or move.get("ten_move",false) or move.get("kinetic_six",false) or move.get("voice_vacuum_speed",false) or (move.get("starter_signature",false) and move.official_move_id != 664) or move.get("followup_field",false) or move.has("directional_rush_fx") or move.has("legendary_fx") or move.has("seven_lunge") or move.get("four_ground_lunge", false)) and _absent(fighters.find(target)):
		return false

	if _damp_blocks(fighter,target,move):
		if fighter == player and frame_number >= _damp_notice:
			_show_feedback(fighter,"湿气  无法使用",Color("#a4deff"))
			_damp_notice = frame_number + 60
		return false
	if move.name == "铁滚轮" and terrain.kind == "": return false
	if move.name == "睡觉" and terrain.prevents(fighter,"睡眠"): return false
	if move.name == "睡觉" and fighter.ability_id == 102 and _holder_weather(fighter) == "sun": return false
	if not _kinetic.available(self,fighter,move) or not _frenzy.can_start(self,fighter,move): return false
	if Status.fail_cast(self,fighter,move):
		return false
	_kinetic.entry_spent[fighter]=true
	fighter.action_slot = slot
	fighter.action_move_override = move if struggle else {}
	fighter.action_started = frame_number
	fighter.action_power_multiplier = 1.0
	if move.get("jump_strike", false) and fighter.jump_clock >= 0:
		var jump_fraction := clampf(fighter.height / Fighter.JUMP_PEAK_HEIGHT, 0.0, 1.0)
		fighter.action_power_multiplier += JUMP_STRIKE_MAX_BONUS * jump_fraction
	if fighter == enemy:
		ai_attack_pause = randi_range(AI_MIN_ATTACK_PAUSE, AI_MAX_ATTACK_PAUSE)
		ai_orbit_side = -ai_orbit_side
		ai_move_until = -1
	var preview := terrain.adapt(fighter,target,move)
	var cooldown_power := float(move.get("cooldown_power", _move_power(fighter, target, preview, fighter.hp)))
	fighter.refresh_speed()
	var cooldown_multiplier := float(move.get("cooldown_multiplier", 1.0))
	fighter.action_cooldown_seconds = (
		(1.0 + 0.075 * cooldown_power) * cooldown_multiplier
	)
	if not stored:
		fighter.spend(float(move.stamina))
	# 一次起手分配一个编号，消耗、连击、在途弹及取消共用。
	_held_item_event_serial += 1
	fighter.pending_cast = {"held_item_cast_id":_held_item_event_serial,
		"held_item_cast_owner":fighter, "held_item_cast_slot":slot}
	_item_casts[_held_item_event_serial] = {"cast":fighter.pending_cast, "source":fighter,
		"target":target, "move":move, "item":HeldItems.normalize_id(fighter.held_item)}
	# Freeze this press's purpose. Weather changing during windup cannot fire a stored
	# shot without a deliberate second input or turn a paid release back into a charge.
	var holder_weather := _holder_weather(fighter)
	var gathering := fighter.solar_charge.needs_charge(move, holder_weather)
	var power_herb_skipped := false
	if gathering and holder_weather != "sun" and HeldItems.effect(fighter) == "power_herb":
		if not _consume_held_item(fighter, "power_herb").is_empty():
			gathering = false
			power_herb_skipped = true
			_show_feedback(fighter, "强力香草  跳过储能", Color("#bfe9ff"))
			_log_held_item(fighter, fighter, fighter, move, fighter.pending_cast, "power_herb_skip",
				{"triggered_item_id": "power_herb", "holder_item_id": "powerherb", "committed": true})
	var windup := float(move.charge_windup if gathering else move.windup)
	var priority_value := int(move.get("priority", 0))
	if status_style == "protect":
		priority_value = 0
	if priority_value > 0:
		windup = maxf(0.02, windup * maxf(0.35, 1.0 - 0.18 * float(priority_value)))
	elif priority_value < 0:
		windup += 0.05 * float(-priority_value)
	if move.name == "青草滑梯" and terrain.priority(fighter,move) > 0:
		windup *= 0.5
	if move.name in ["日光束", "日光刃"] and holder_weather == "sun":
		windup = minf(windup, 0.18)
	var minimum := 0
	if move.get("six_lunge") == "brave_bird" or (sky and sky_stored):
		minimum = 24
	elif move.get("seven_lunge") == "focus_punch":
		minimum = 36
	elif move.get("sacred_area",false):
		minimum=52 # Readable target warning and heavy sword swing.
	elif move.get("blast_burn_field",false):
		minimum = 48 # Readable charge; native stat/item timing still applies.
	elif move.get("speed_blink",false):
		minimum = 4 # Actual disappearing frames; still use native priority windup.
	fighter.windup_left = _begin_windup_timing(fighter, windup, minimum, move, status_style, sky, stored)
	if power_herb_skipped:
		fighter.pending_cast["power_herb_skipped"] = true
	if move.get("six_lunge") == "brave_bird":
		fighter.pending_cast["brave_windup"] = fighter.windup_left
	if status_style == "protect":
		fighter.windup_timer.total = 0
		fighter.windup_left = STATUS_GUARD_WINDUP
	elif status_style == "roost":
		fighter.pending_cast["roost"] = true
		fighter.windup_timer.total = 0
		fighter.windup_left = STATUS_ROOST_FRAMES
		if fighter.flight_state == Fighter.FlightState.FLYING:
			fighter.begin_descent(frame_number)
		if fighter.grounded() and not fighter.height_action_active():
			_start_roost_rest(fighter)
	if int(move.get("official_move_id",0)) in [861,484]:
		fighter.pending_cast["rush_target"]=target
	if move.get("seven_ranged",false) or move.get("hyper_voice_fx",false):
		fighter.pending_cast["seven_target_id"] = target.get_instance_id()
	if move.has("legendary_fx"):
		fighter.pending_cast["legend_target_id"] = target.get_instance_id()
	if move.get("official_move_id") in [76, 669]:
		fighter.pending_cast["solar_phase"] = "charge" if gathering else "fire"
	# Rush voices start with the first dash frame, not during target acquisition.
	if move.get("starter_ultimate",false):
		fighter.pending_cast["ultimate_target"]=target
		if move.get("blast_burn_field",false):fighter.pending_cast["blast_targets"]=_blast.opponents(self,fighter)
		fighter.facing=fighter.position.direction_to(target.position)
		_move_audio.begin_cast(self,move,fighter.pending_cast,frame_number,fighter==player,fighter.windup_left)
	elif move.get("ten_move",false):
		_ten.start(self,fighter,target,move)
		_move_audio.begin_cast(self,move,fighter.pending_cast,frame_number,fighter==player,fighter.windup_left)
	elif move.get("kinetic_six",false):
		_kinetic.start(self,fighter,target,move)
		_move_audio.begin_cast(self,move,fighter.pending_cast,frame_number,fighter==player,fighter.windup_left)
	elif move.get("voice_vacuum_speed",false):
		fighter.pending_cast["vvs_target"] = target
		if move.get("speed_blink",false):
			fighter.pending_cast["vvs_hidden"] = true
			_vvs.event(self,move,"warp_out",fighter.position,fighter.position+fighter.facing*40.0,fighter.height,null,8)
		if move.kind == "dash": fighter.pending_cast["rush_target"] = target
		if not fighter.position.is_equal_approx(target.position): fighter.facing = fighter.position.direction_to(target.position)
		_move_audio.begin_cast(self, move, fighter.pending_cast, frame_number, fighter == player, fighter.windup_left)
	elif move.get("followup_field",false):
		fighter.pending_cast["field_target"] = target
		if move.kind == "dash": fighter.pending_cast["rush_target"] = target
		_move_audio.begin_cast(self, move, fighter.pending_cast, frame_number, fighter == player, fighter.windup_left)
	elif move.get("starter_signature",false):
		fighter.pending_cast["signature_target"] = target
		if move.official_move_id == 663:
			fighter.pending_cast["rush_target"] = target
		_move_audio.begin_cast(self, move, fighter.pending_cast, frame_number, fighter == player, fighter.windup_left)
	elif move.get("stone_edge_fx", false):
		var point := _clamp_position(target.position)
		var axis := fighter.position.direction_to(point)
		if axis.is_zero_approx():
			axis = fighter.facing
		fighter.facing = axis
		fighter.pending_cast.merge({"stone_endpoint":point,"stone_aim":axis,"stone_target":target})
		_five_event("stone_edge", "cast", fighter.position, point, fighter.windup_left, null,
			{"source_id":fighter.get_instance_id(),"radius":move.reach})
	elif move.get("outrage_fx", false):
		var total := condition_rng.randi_range(2, 3)
		fighter.pending_cast.merge({"outrage_round":1,"outrage_total":total,"rush_target":target})
		_five_event("outrage", "cast", fighter.position, target.position, fighter.windup_left, fighter,
			{"round":1,"total":total})
	elif move.get("four_ground_lunge", false):
		fighter.pending_cast["rush_target"] = target
	elif sky:
		if sky_stored:
			fighter.clear_sky_attack()
			fighter.pending_cast.merge({"sky_phase":&"dive","sky_windup":fighter.windup_left,"rush_target":target})
		elif HeldItems.effect(fighter) == "power_herb":
			var sky_herb := _consume_held_item(fighter, "power_herb")
			if not sky_herb.is_empty():
				fighter.pending_cast.merge({"sky_phase":&"dive","sky_windup":fighter.windup_left,"rush_target":target})
				_show_feedback(fighter, "强力香草  跳过蓄力", Color("#bfe9ff"))
				_log_held_item(fighter, fighter, fighter, move, fighter.pending_cast, "power_herb_skip",
					{"triggered_item_id": "power_herb", "holder_item_id": "powerherb", "committed": true})
			else:
				fighter.windup_timer.total = 0
				fighter.windup_left = Fighter.SKY_CHARGE_FRAMES
				fighter.pending_cast["sky_phase"] = &"charge"
				_sky_event(&"charge",fighter,target.position,fighter.windup_left,{"windup":fighter.windup_left})
		else:
			fighter.windup_timer.total = 0
			fighter.windup_left = Fighter.SKY_CHARGE_FRAMES
			fighter.pending_cast["sky_phase"] = &"charge"
			_sky_event(&"charge",fighter,target.position,fighter.windup_left,{"windup":fighter.windup_left})
	elif move.has("seven_lunge"):
		fighter.pending_cast["rush_target"] = target
		if move.seven_lunge == "focus_punch":
			fighter.pending_cast["seven_focus"] = true
			_seven_lunge_event(264, &"charge", fighter.position, target.position, fighter.windup_left, fighter,
				{"windup":fighter.windup_left})
	elif move.has("six_lunge"):
		fighter.pending_cast["rush_target"] = target
		if move.six_lunge == "phantom_force":
			fighter.phantom_anim_start = frame_number
			if emerging:
				fighter.phantom_phase = &"exit"
				fighter.phantom_hidden = false
				fighter.phantom_slot = -1
				fighter.phantom_target = null
				fighter.windup_timer.total = 0
				fighter.windup_left = Fighter.PHANTOM_EXIT
				fighter.position = _phantom_exit_point(fighter, target)
				_lunge_event(566, &"exit", fighter.position, target.position, Fighter.PHANTOM_EXIT + 8, fighter)
			elif HeldItems.effect(fighter) == "power_herb":
				var phantom_herb := _consume_held_item(fighter, "power_herb")
				if not phantom_herb.is_empty():
					fighter.phantom_phase = &""
					_show_feedback(fighter, "强力香草  直接攻击", Color("#d7a3ff"))
					_log_held_item(fighter, fighter, fighter, move, fighter.pending_cast, "power_herb_skip",
						{"triggered_item_id": "power_herb", "holder_item_id": "powerherb", "committed": true})
				else:
					fighter.phantom_phase = &"enter"
					fighter.windup_timer.total = 0
					fighter.windup_left = Fighter.PHANTOM_ENTER
					_lunge_event(566, &"enter", fighter.position, target.position, Fighter.PHANTOM_ENTER + 6, fighter)
			else:
				fighter.phantom_phase = &"enter"
				fighter.windup_timer.total = 0
				fighter.windup_left = Fighter.PHANTOM_ENTER
				_lunge_event(566, &"enter", fighter.position, target.position, Fighter.PHANTOM_ENTER + 6, fighter)
	elif move.has("directional_rush_fx"):
		fighter.pending_cast["rush_target"] = target
		if move.directional_rush_fx == "dragon_rush":
			fighter.pending_cast["dragon_windup"] = fighter.windup_left
	elif move.has("slam_leap"):
		var slam: Dictionary = move.slam_leap.duplicate()
		slam.merge({"origin":fighter.position, "target":target, "elapsed":0, "center":target.position,
			"radius":0.0, "committed":false})
		fighter.pending_cast["slam"] = slam
		fighter.windup_timer.total = 0
		fighter.windup_left = slam.landing
		fighter.hit_pose_clock = -1
		if not fighter.position.is_equal_approx(target.position):
			fighter.facing = fighter.position.direction_to(target.position)
	elif move.get("lens_beam_fx") != "confusion" and status_style.is_empty():
		_move_audio.begin_cast(self, move, fighter.pending_cast, frame_number, fighter == player, fighter.windup_left)
	if move.has("wave_speed"):
		fighter.facing = SurfWave.aim(fighter, target)
	if locked_dash:
		fighter.dash_left = 0.0
		fighter.hit_pose_clock = -1
		if not fighter.position.is_equal_approx(target.position):
			fighter.facing = fighter.position.direction_to(target.position)
		fighter.lock_dash_pose = Fighter.LockDashPose.WINDUP
		fighter.lock_dash_style = move.get("dash_style", "")
		fighter.lock_dash_strike_frame = -1
		if fighter.lock_dash_style in ["flame_charge", "flare_blitz"]:
			if not flame_charges.has(fighter):
				var flame := FlameChargeEffect.new(fighter, world_view)
				$Interface.add_child(flame)
				flame_charges[fighter] = flame
			flame_charges[fighter].begin(move.get("flare_blitz_frames") as Texture2D)
		elif fighter.lock_dash_style == "liquidation" and not liquidations.has(fighter):
			var water := LiquidationEffect.new(fighter, world_view)
			$Interface.add_child(water)
			liquidations[fighter] = water
	elif fighter.has_boundary_dash():
		fighter.dash_left = _distance_to_boundary(fighter.position, fighter.facing, FLOOR)
		fighter.hit_pose_clock = -1
	elif move.kind == "dash":
		fighter.dash_left = float(move.get("dash_distance", 57.0))
		if not direction.is_zero_approx():
			fighter.facing = direction.normalized()
	elif move.kind != "ground" and (needs_target or (
			move.kind == "melee" and fighter.position.distance_to(target.position) <= float(move.reach))):
		fighter.facing = fighter.position.direction_to(target.position)
	fighter.attack_direction = fighter.facing
	if move.get("gold_shuriken", false):
		fighter.gold_front_pose = fighter == player
		if fighter == player:
			_gold_camera_facing = fighter.facing
	return true


# No dash contact, armor or normal jump timer. The apex commits a place, not a target;
# the last 18 ticks are escapable and never chase a switch-in.
func _step_body_slam(fighter: Fighter, foe: int, aim: Vector2) -> bool:
	var slam: Dictionary = fighter.pending_cast.slam
	var move := fighter.move_at(fighter.action_slot)
	if frame_number > fighter.action_started:
		slam.elapsed += 1
	var t := int(slam.elapsed)
	fighter.windup_timer.total = 0
	fighter.windup_left = slam.landing - t
	if not slam.committed:
		if fighters[foe] != slam.target or fighters[foe].hp <= 0 or not _trainer_entrance.swaps[foe].is_empty():
			_cancel(fighter)
			return false
		slam.center = _clamp_position(aim)
		if not slam.origin.is_equal_approx(slam.center):
			fighter.facing = slam.origin.direction_to(slam.center)
			fighter.attack_direction = fighter.facing
		if t == slam.apex:
			slam.committed = true
			slam.radius = BulldozeArea.reach(move, slam.center)
			slam.erase("target")
	if t <= slam.takeoff:
		return false
	if t == slam.takeoff + 1:
		_move_audio.begin_cast(self, move, fighter.pending_cast, frame_number, fighter == player)
	var u := float(t - slam.takeoff) / float(slam.landing - slam.takeoff)
	fighter.position = slam.center if t == slam.landing else slam.origin.lerp(slam.center, smoothstep(0.0, 1.0, u))
	fighter.height = 4.0 * slam.peak * u * (1.0 - u)
	return t == slam.landing


func _move_fighter(fighter: Fighter, direction: Vector2, target_position: Vector2, movement_locked: bool) -> bool:
	if fighter.phantom_hidden:
		return false
	# Active input is locked; a hit can still externally move or interrupt the fighter.
	if fighter.recharge_left > 0 or _status_guard_locked(fighter):
		if not movement_locked:
			_step_hit_retreat(fighter)
		return false
	if fighter.fail_left > 0 or fighter.effects.has("畏缩") or fighter.major in Status.HARD:
		direction = Vector2.ZERO
		fighter.moving = false
		if fighter.action_slot < 0:
			_step_hit_retreat(fighter)
			return false
	if fighter.ace_return_clock >= 0:
		if not movement_locked:
			_step_ace_return(fighter)
		return false
	if fighter.dodge_clock >= 0:
		if not movement_locked and fighter.dodge_clock < Fighter.DODGE_MOVE_FRAMES:
			var to_boundary := _distance_to_boundary(fighter.position, fighter.facing, FLOOR)
			var distance := minf(DODGE_DISTANCE / Fighter.DODGE_MOVE_FRAMES, to_boundary)
			fighter.position = _clamp_position(fighter.position + fighter.facing * distance)
		return false
	var active_move: Dictionary = {} if fighter.action_slot < 0 else fighter.move_at(fighter.action_slot)
	if active_move.get("speed_blink",false) and (movement_locked or fighter.effects.has("畏缩") or fighter.major in Status.HARD or fighter.fail_left>0):
		_cancel(fighter) # Do not hide indefinitely during a ranged hold or teleport under hard control.
		return false
	if fighter.pending_cast.has("roost"):
		if not fighter.grounded() or fighter.height_action_active():
			return false
		if not fighter.roost_grounded:
			_start_roost_rest(fighter)
			return false
	var sliding := false
	if not movement_locked and active_move.get("kind") != "dash":
		sliding = _step_hit_retreat(fighter)
	if fighter.break_left > 0 or fighter.hp <= 0:
		return false
	var pace := 1.0
	if fighter.action_slot >= 0 and active_move.kind == "dash":
		if movement_locked:
			if fighter.lock_dash_pose == Fighter.LockDashPose.CLOSE:
				fighter.lock_dash_strike_frame += 1
			if fighter.lock_dash_started >= 0:
				fighter.lock_dash_started += 1
			return false
		if active_move.get("locked_dash", false):
			return _move_locked_dash(fighter, target_position, active_move)
		var step_distance := float(active_move.get("dash_distance", 57.0)) / 9.0
		if fighter.has_boundary_dash():
			step_distance = float(active_move.dash_speed) * STEP
		var distance := minf(fighter.dash_left, step_distance)
		var intended := fighter.position + fighter.facing * distance
		fighter.position = _clamp_position(intended)
		fighter.dash_left -= distance
		return fighter.dash_left <= 0.001 or not intended.is_equal_approx(fighter.position)
	if fighter.action_slot >= 0 and fighter.windup_left > 0:
		pace = 0.40
	elif fighter.recovery_left > 0:
		pace = 0.70
	elif fighter.action_slot < 0 and not movement_locked and not sliding and not direction.is_zero_approx():
		fighter.facing = direction.normalized()
	# Plant the caster during Discharge so steering cannot drag its warning after opponents.
	if movement_locked or sliding or active_move.get("speed_blink",false) or active_move.get("shadow_runner",false) or active_move.get("starter_ultimate",false) or (active_move.get("voice_vacuum_speed",false) and active_move.official_move_id==410) or active_move.get("stone_edge_fx", false) or active_move.get("status_vfx", "") in ["roost", "protect"] or active_move.get("discharge_fx", false) or fighter.charging_gold() or fighter.gold_release_clock > 0:
		pace = 0.0
	var next := _clamp_position(fighter.position + direction.limit_length() * fighter.move_speed * pace * STEP * (0.7 if fighter.bind_slow > 0 else 1.0))
	if fighter.action_slot < 0 and not next.is_equal_approx(fighter.position):
		fighter.last_move_direction = direction.normalized()
	fighter.position = next
	if fighter.action_slot < 0:
		return false
	# A ranged windup that is already running holds its release point until the clash winner lands.
	if _ranged_release_locked() and _is_ranged_move(active_move):
		return false
	if frame_number > fighter.action_started:
		fighter.windup_left = maxi(0, fighter.windup_left - 1)
		if active_move.get("rock_slide_effect", false):
			var age := frame_number - fighter.action_started
			if age == ceili(float(age + fighter.windup_left) * RockSlideEffect.LIFT_PHASE):
				var paw := fighter.position + fighter.facing * 19.0
				_burst(paw, Color.WHITE, "rock_slide_lift", fighter.facing, RockSlideEffect.LIFT_FRAMES, 0.0)
	return fighter.windup_left == 0


func _can_start_hit_retreat(fighter: Fighter) -> bool:
	return fighter.ace_return_clock < 0 and fighter.dodge_clock < 0 and (
		fighter.action_slot < 0 or fighter.move_at(fighter.action_slot).kind != "dash")


func _step_hit_retreat(fighter: Fighter) -> bool:
	if fighter.hit_retreat_left == 0:
		if not fighter.hit_retreat_pending:
			return false
		fighter.begin_hit_retreat()
		fighter.hit_retreat_direction = -fighter.incoming_hit_direction
		fighter.hit_retreat_distance = minf(HIT_RETREAT_DISTANCE,
			_distance_to_boundary(fighter.position, fighter.hit_retreat_direction, FLOOR))
		fighter.hit_retreat_left = HIT_RETREAT_FRAMES
	var remaining := float(fighter.hit_retreat_left) / HIT_RETREAT_FRAMES
	if fighter.hp > 0 and fighter.break_left == 0:
		var elapsed := HIT_RETREAT_FRAMES - fighter.hit_retreat_left
		var hold := fighter.hit_pose_hold_frames
		var pose_progress := float(maxi(0, elapsed - hold)) / (HIT_RETREAT_FRAMES - hold)
		fighter.hit_pose_clock = floori(pose_progress * Fighter.HIT_POSE_END)
	fighter.hit_retreat_left -= 1
	var next_remaining := float(fighter.hit_retreat_left) / HIT_RETREAT_FRAMES
	var distance := fighter.hit_retreat_distance * (remaining * remaining - next_remaining * next_remaining)
	fighter.position = _clamp_position(fighter.position + fighter.hit_retreat_direction * distance)
	return true


func _phantom_exit_point(fighter: Fighter, target: Fighter) -> Vector2:
	var front := target.facing.normalized()
	if front.is_zero_approx():
		front = target.position.direction_to(fighter.position)
	if front.is_zero_approx():
		front = Vector2.RIGHT
	var lateral := front.orthogonal()
	var left := _clamp_position(target.position + front * 63.0 + lateral * 83.0)
	var right := _clamp_position(target.position + front * 63.0 - lateral * 83.0)
	# Always leave enough visible gap for the tell and dash, especially at corners.
	return left if left.distance_squared_to(target.position) >= right.distance_squared_to(target.position) else right


func _lunge_event(move_id: int, phase: StringName, a: Vector2, b: Vector2, life: int, actor: Fighter) -> void:
	if has_method("_six_event"):
		call("_six_event", move_id, phase, a, b, life, actor)


func _seven_lunge_event(id: int, phase: StringName, a: Vector2, b: Vector2, life: int, actor: Fighter, params := {}) -> void:
	if has_method("_seven_event"):
		call("_seven_event", id, phase, a, b, life, actor, params)


func _sky_event(phase: StringName, actor: Fighter, b: Vector2, life: int, params := {}, a := Vector2.INF) -> void:
	if has_method("_four_event"):
		call("_four_event",143,phase,actor.position if not a.is_finite() else a,b,life,actor,params)


func _move_locked_dash(fighter: Fighter, target_position: Vector2, move: Dictionary) -> bool:
	if fighter.lock_dash_pose == Fighter.LockDashPose.CLOSE:
		return frame_number >= fighter.lock_dash_strike_frame
	var offset := target_position - fighter.position
	var tracking: bool = move.get("dash_tracking", false)
	var starting := fighter.lock_dash_pose == Fighter.LockDashPose.WINDUP
	if (starting or tracking or fighter.dash_left <= 0.001) and not offset.is_zero_approx():
		fighter.facing = offset.normalized()
	if fighter.windup_left > 0 and frame_number > fighter.action_started:
		fighter.windup_left -= 1
	if fighter.windup_left > 0:
		return false
	if fighter.pending_cast.get("sky_phase") == &"charge":
		var slot := fighter.action_slot
		var wait := maxi(1, Fighter.SKY_READY_FRAMES - (frame_number - fighter.action_started))
		fighter.sky_slot = slot
		fighter.sky_announced = false
		fighter.cooldown_timers[slot].total = 0
		fighter.cooldowns[slot] = wait
		fighter.cooldown_totals[slot] = wait
		fighter.action_slot = -1
		fighter.lock_dash_pose = Fighter.LockDashPose.NONE
		fighter.pending_cast = {}
		_show_feedback(fighter, "神鸟猛击  蓄力中", Color("#ffe7a8"))
		return false
	if fighter.phantom_phase == &"enter":
		# The first press stores movement but never emits a strike.
		fighter.phantom_hidden = true
		fighter.phantom_slot = fighter.action_slot
		fighter.phantom_target = fighter.pending_cast.rush_target
		fighter.phantom_phase = &""
		fighter.lock_dash_pose = Fighter.LockDashPose.NONE
		fighter.pending_cast = {}
		_start_cooldown(fighter)
		fighter.action_slot = -1
		_show_feedback(fighter, "潜入影中", Color("#d7a3ff"))
		return false
	if starting:
		fighter.lock_dash_started = frame_number
		if move.get("ten_move",false) or move.get("kinetic_six",false) or move.get("voice_vacuum_speed",false) or move.get("starter_signature",false) or move.get("followup_field",false):
			fighter.pending_cast["rush_launch_frame"] = frame_number
		if move.get("outrage_fx", false):
			fighter.pending_cast["rush_launch_frame"] = frame_number
			_five_event("outrage", "release", fighter.position, target_position, 0, fighter,
				{"round":fighter.pending_cast.outrage_round,"total":fighter.pending_cast.outrage_total})
		if int(move.get("official_move_id",0)) in [861,484]:
			fighter.pending_cast["rush_launch_frame"]=frame_number
		if move.get("four_ground_lunge", false):
			fighter.pending_cast["rush_launch_frame"] = frame_number
			_four_event(int(move.official_move_id), &"release", fighter.position, target_position, 18, fighter)
		if move.get("sky_attack", false):
			fighter.pending_cast["rush_launch_frame"] = frame_number
			_sky_event(&"flight", fighter, target_position, 15)
		if move.has("seven_lunge"):
			fighter.pending_cast["rush_launch_frame"] = frame_number
			_seven_lunge_event(int(move.official_move_id), &"release", fighter.position, target_position, 15, fighter)
		if move.has("six_lunge"):
			fighter.pending_cast["rush_launch_frame"] = frame_number
			fighter.phantom_phase = &""
			if move.six_lunge != "phantom_force":
				_lunge_event(int(move.official_move_id), &"release", fighter.position, target_position, 14, fighter)
		if move.has("ram_fx"):
			_burst(fighter.position, Color.WHITE, "ram_wake", fighter.facing, 16, move.ram_fx, null, fighter.height)
			bursts.back()["actor"] = fighter
		if move.has("directional_rush_fx"):
			var style: String = move.directional_rush_fx
			fighter.pending_cast.merge({"rush_launch_frame": frame_number, "rush_distance": 0.0})
			_move_audio.begin_cast(self, move, fighter.pending_cast, frame_number, fighter == player)
			_burst(fighter.position, Rush.TINT[style], "directional_rush_launch", fighter.facing,
				Rush.LAUNCH_LIFE, 0.0, null, fighter.height + fighter.dragon_rush_lift)
			bursts.back()["style"] = style
		if not tracking:
			fighter.dash_left = offset.length()
			if (fighter.lock_dash_style == "close_combat" or ((move.has("charged_fx") or move.has("blade_fx")) and fighter.grounded())) and offset.length() > float(move.reach):
				_burst(fighter.position, Color.WHITE, "quick_dust", fighter.facing, DASH_DUST_FRAMES, 0.0, DASH_DUST)
			elif fighter.lock_dash_style == "high_horsepower":
				var foothold := _clamp_position(fighter.position - fighter.facing * 20.0)
				_burst(foothold, Color.WHITE, "horsepower_launch", fighter.facing, 27, 0.0)
		elif fighter.lock_dash_style == "ambush" and offset.length() > float(move.reach):
			_burst(fighter.position, AMBUSH_VIOLET, "ambush_launch", fighter.facing, 15, 0.0)
	fighter.lock_dash_pose = Fighter.LockDashPose.DASH
	var straight_approach := not tracking and fighter.dash_left > 0.001
	var approach_left := fighter.dash_left if straight_approach else maxf(0.0, offset.length() - 32.0)
	var speed := float(move.dash_speed)
	var acceleration_frames := int(move.get("dash_acceleration_frames", 0))
	if acceleration_frames > 0:
		speed *= minf(1.0, (frame_number - fighter.lock_dash_started + 0.5) / acceleration_frames)
	var distance := minf(approach_left, speed * STEP)
	fighter.position = _clamp_position(fighter.position + fighter.facing * distance)
	if straight_approach:
		fighter.dash_left = maxf(0.0, fighter.dash_left - distance)
	return false


func _close_on_target(fighter: Fighter, target_position: Vector2, move: Dictionary) -> void:
	var offset := target_position - fighter.position
	if offset.is_zero_approx():
		return
	var gap := offset.length()
	fighter.facing = offset / gap
	if gap > float(move.reach) + 0.001:
		var distance := minf(gap - float(move.reach) + 13.0, float(move.dash_speed) * STEP)
		fighter.position = _clamp_position(fighter.position + fighter.facing * distance)


static func _swept_circle_contact(relative_start: Vector2, relative_end: Vector2, reach: float) -> float:
	if relative_start.length_squared() <= reach * reach + 0.1:
		return 0.0
	return Geometry2D.segment_intersects_circle(relative_start, relative_end, Vector2.ZERO, reach)


func _clamp_position(point: Vector2) -> Vector2:
	return point.clamp(FLOOR.position, FLOOR.end)


func _begin_ace_return(fighter: Fighter, max_distance: float) -> void:
	var facing := fighter.attack_direction
	var exit_axis := Vector2.ZERO
	var best_distance := 0.0
	var side := 1.0
	for degrees: float in [150.0, -150.0, 110.0, -110.0, 90.0, -90.0, 70.0, -70.0, 45.0, -45.0]:
		var axis := facing.rotated(deg_to_rad(degrees))
		var distance := minf(max_distance, _distance_to_boundary(fighter.position, axis, FLOOR))
		if distance > best_distance:
			best_distance = distance
			exit_axis = axis
			side = signf(degrees)
		if is_equal_approx(best_distance, max_distance):
			break
	if best_distance <= 0.1:
		return
	fighter.ace_return_start = fighter.position
	fighter.ace_return_end = _clamp_position(fighter.position + exit_axis * best_distance)
	fighter.ace_return_control = _clamp_position(fighter.position.lerp(fighter.ace_return_end, 0.42) +
		exit_axis.orthogonal() * (side * best_distance * 0.18))
	fighter.ace_return_clock = 0


func _step_ace_return(fighter: Fighter) -> void:
	var age := fighter.ace_return_clock - Fighter.ACE_RETURN_DELAY
	if age < 0 or age > Fighter.ACE_RETURN_TRAVEL:
		return
	var progress := smoothstep(0.0, float(Fighter.ACE_RETURN_TRAVEL), float(age))
	var from := fighter.ace_return_start.lerp(fighter.ace_return_control, progress)
	var to := fighter.ace_return_control.lerp(fighter.ace_return_end, progress)
	var origin := fighter.position
	fighter.position = _clamp_position(from.lerp(to, progress))
	var step := fighter.position - origin
	if not step.is_zero_approx():
		fighter.facing = step.normalized()
		_burst(origin - ArenaArt.visual_lift(42.0 + fighter.height), AERIAL_ACE_WHITE, "aerial_ace_wake",
			fighter.facing, 7, step.length())
	if age == Fighter.ACE_RETURN_TRAVEL:
		_burst(fighter.position, AERIAL_ACE_ICE, "aerial_ace_land", fighter.facing, 12, fighter.height)


func _sample_ace_wake(fighter: Fighter, origin: Vector2) -> void:
	var step := fighter.position - origin
	_burst(origin - ArenaArt.visual_lift(24.0 + fighter.height), AERIAL_ACE_WHITE, "aerial_ace_wake",
		step.normalized(), 8, step.length())
	if (frame_number - fighter.lock_dash_started) % DASH_AFTERIMAGE_INTERVAL == 0:
		_sample_dash_afterimage(fighter, origin, AERIAL_ACE_ICE, 8)


func _sample_dodge_trail(fighter: Fighter, origin: Vector2) -> void:
	if fighter.dodge_clock % DASH_AFTERIMAGE_INTERVAL == 0:
		_sample_dash_afterimage(fighter, origin, Color("#748e9d"), DODGE_AFTERIMAGE_FRAMES)
		_burst(origin, Color.WHITE, "quick_dust", fighter.facing, DASH_DUST_FRAMES, 0.0, DASH_DUST)
	if fighter.dodge_invulnerable():
		var step := fighter.position - origin
		var direction := step.normalized()
		var trail_origin := origin - ArenaArt.visual_lift(19.0) + direction.orthogonal() * 18.0
		_burst(trail_origin, Color.WHITE, "dodge_trail", direction, 6, step.length())


func _sample_ambush_trail(fighter: Fighter, origin: Vector2) -> void:
	var motion := fighter.position - origin
	var trail_origin := origin - ArenaArt.visual_lift(19.0 + fighter.height)
	_burst(trail_origin, AMBUSH_VIOLET, "ambush_trail", motion.normalized(), 5, motion.length())
	if frame_number % 2 == 0:
		_sample_dash_afterimage(fighter, origin, Color("#6730b7"), 8)


func _sample_close_combat_wake(fighter: Fighter, origin: Vector2) -> void:
	var step := fighter.position - origin
	var start := origin - ArenaArt.visual_lift(15.0)
	_burst(start, CLOSE_COMBAT_WHITE, "close_combat_wake", step.normalized(), 9, step.length())
	if (frame_number - fighter.lock_dash_started) % DASH_AFTERIMAGE_INTERVAL == 0:
		_sample_dash_afterimage(fighter, origin, Color("#d9b994"), 9)


func _sample_dash_afterimage(fighter: Fighter, origin: Vector2, tint: Color, frames: int) -> void:
	fighter.refresh_pose()
	dash_afterimages.append({"texture": fighter.frame.atlas, "region": fighter.frame.region,
		"position": origin + fighter.visual.position, "size": fighter.frame.region.size * fighter.visual.scale,
		"mirror": fighter.visual.flip_h, "tint": tint, "left": frames, "max": frames})


func _separate_fighters() -> void:
	var difference := enemy.position - player.position
	var length := difference.length()
	const RADIUS_SUM := 31.0
	if length >= RADIUS_SUM:
		return
	var axis := difference / length if length > 0.001 else Vector2.RIGHT
	var overlap := axis * (RADIUS_SUM - length)
	if player.break_left > 0:
		enemy.position = _clamp_position(enemy.position + overlap)
	elif enemy.break_left > 0:
		player.position = _clamp_position(player.position - overlap)
	else:
		player.position = _clamp_position(player.position - overlap * 0.5)
		enemy.position = _clamp_position(enemy.position + overlap * 0.5)


func _dash_contact(fighter: Fighter, target: Fighter, move: Dictionary,
		origin: Vector2, target_origin: Vector2) -> float:
	if not _height_contact(fighter, target):
		return -1.0
	var relative_start := target_origin - origin
	var relative_end := target.position - fighter.position
	var facing := fighter.facing
	var start := Vector2(relative_start.dot(facing), relative_start.cross(facing))
	var finish := Vector2(relative_end.dot(facing), relative_end.cross(facing))
	var delta := finish - start
	var reach := float(move.reach)
	var half_width := float(move.get("width", 60.0)) * 0.5
	var low := Vector2(0.0, -half_width)
	var high := Vector2(reach, half_width)
	# Clip to the forward strip first so a crossing can enter through its side.
	var entry := 0.0
	var exit := 1.0
	for axis in range(2):
		if is_zero_approx(delta[axis]):
			if start[axis] < low[axis] or start[axis] > high[axis]:
				return -1.0
			continue
		var first := (low[axis] - start[axis]) / delta[axis]
		var last := (high[axis] - start[axis]) / delta[axis]
		entry = maxf(entry, minf(first, last))
		exit = minf(exit, maxf(first, last))
		if entry > exit:
			return -1.0
	var contact := _swept_circle_contact(start.lerp(finish, entry), start.lerp(finish, exit), reach)
	return lerpf(entry, exit, contact) if contact >= 0.0 else -1.0


# A sequence shares one cast, one PP cost and one cooldown. Recheck contact at each beat.
func _step_combos(hits: Array[Dictionary], paused: bool) -> void:
	for source: Fighter in _combos.keys():
		var seq: Dictionary = _combos[source]
		var target: Fighter = seq.target
		if not fighters.has(source) or not fighters.has(target) or source.hp <= 0 or target.hp <= 0 or (
				_absent(fighters.find(source)) or _absent(fighters.find(target)) or source.break_left > 0
				or source.effects.has("畏缩") or source.major in Status.HARD):
			_combos.erase(source)
			continue
		if paused: continue
		seq.wait -= 1
		if seq.wait > 0: continue
		var gap := source.position.distance_to(target.position)
		var blink:bool=seq.move.get("speed_blink",false)
		if gap > float(seq.move.reach) + (8.0 if blink else 42.0) or not _height_contact(source,target) or (blink and not _trainer_entrance.swaps[fighters.find(target)].is_empty()):
			_combos.erase(source)
			continue
		var dir := source.position.direction_to(target.position)
		if dir.is_zero_approx(): dir = source.facing
		source.facing = dir
		source.attack_direction = dir
		source.attack_flash = 9
		seq.index += 1
		seq.wait = seq.interval
		var final: bool = seq.index == seq.count
		hits.append({"source":source, "target":target, "move":seq.move, "cast":seq.cast,
			"power_multiplier":seq.power, "toward_impact":-dir, "intermediate":not final, "followup":true})
		if blink: hits.back()["vvs_hit"]=seq.index
		if final: _combos.erase(source)


# A new pass uses the same locked-dash physics and target identity, not another use.
func _step_outrage_runs(paused: bool) -> void:
	for source: Fighter in _outrage_runs.keys():
		var run: Dictionary = _outrage_runs[source]
		var target: Fighter = run.target
		if (not fighters.has(source) or not fighters.has(target) or source.hp <= 0 or target.hp <= 0
				or _absent(fighters.find(source)) or _absent(fighters.find(target))
				or not _trainer_entrance.swaps[fighters.find(target)].is_empty()
				or source.break_left > 0 or source.effects.has("畏缩") or source.major in Status.HARD):
			_cancel(source)
			continue
		if paused or source.action_slot >= 0:
			continue
		run.wait -= 1
		if run.wait > 0 or not source.can_act():
			continue
		source.action_slot = run.slot
		source.action_started = frame_number
		source.windup_timer.total = 0
		source.windup_left = 7
		source.dash_left = 0.0
		source.lock_dash_pose = Fighter.LockDashPose.WINDUP
		source.lock_dash_style = "petal_dance" if run.get("petal",false) else "outrage"
		source.lock_dash_strike_frame = -1
		source.facing = source.position.direction_to(target.position)
		source.pending_cast = run.cast
		source.pending_cast["outrage_round"] = run.next_round
		source.pending_cast.erase("rush_launch_frame")
		source.pending_cast.erase("accuracy_passed")
		if run.get("petal",false):
			source.pending_cast.erase("signature_trace")
			source.pending_cast.erase("rolled_flinch")
			_move_audio.begin_cast(self,source.move_at(source.action_slot),source.pending_cast,frame_number,source==player,source.windup_left)
		else:
			_five_event("outrage", "cast", source.position, target.position, source.windup_left, source,
				{"round":run.next_round,"total":run.total})


func _continue_outrage(source: Fighter, target: Fighter, cast: Dictionary, forward: Vector2) -> void:
	var round_number: int = cast.outrage_round
	var total: int = cast.outrage_total
	if round_number == total:
		_outrage_runs.erase(source)
		_pending_markers.append({"fighter":source,"source":source,"marker":"混乱","outrage_total":total})
		return
	if target != cast.rush_target or target.hp <= 0 or _absent(fighters.find(target)):
		_outrage_runs.erase(source)
		return
	if forward.is_zero_approx():
		forward = Vector2.RIGHT
	var flank := forward.orthogonal() * (1.0 if round_number % 2 == 1 else -1.0)
	var flank_point := _clamp_position(source.position - forward * 62.0 + flank * 110.0)
	var alternate := _clamp_position(source.position - forward * 62.0 - flank * 110.0)
	if source.position.distance_squared_to(flank_point) < 66.0 ** 2:
		flank_point = alternate
	_outrage_runs[source] = {"cast":cast,"target":target,"slot":source.action_slot,"next_round":round_number+1,
		"total":total,"wait":27,"peel_point":flank_point}


static func _stone_edge_contains(move: Dictionary, endpoint: Vector2, axis: Vector2, point: Vector2) -> bool:
	var offset := point - endpoint
	var along := offset.dot(axis) / float(move.reach)
	var across := offset.cross(axis) / (float(move.width) * 0.5)
	return along * along + across * across <= 1.00001


static func _stone_spine_frames(distance: float) -> int:
	return clampi(roundi((distance - minf(32.0, distance * 0.4)) / 45.0), 6, 23)


func _launch_stone_spines(source: Fighter, move: Dictionary, cast: Dictionary) -> void:
	var endpoint: Vector2 = cast.stone_endpoint
	var distance := source.position.distance_to(endpoint)
	var origin := source.position + Vector2(cast.stone_aim) * minf(32.0, distance * 0.4)
	var travel_frames := _stone_spine_frames(distance)
	_stone_spines.append({"source":source,"target":cast.stone_target,"move":move,"cast":cast,
		"arrives":frame_number + travel_frames})
	_five_event("stone_edge", "spines", origin, endpoint, travel_frames + 24, null,
		{"travel_frames":travel_frames,"seed":int(source.position.x + source.position.y),
			"radius":float(move.reach)})


func _step_stone_spines(hits: Array[Dictionary]) -> void:
	# The chain is one ground attack. Intermediate spires show where the pulse travels;
	# the leading terminal spike and its sole collision use this same arrival tick.
	var pending: Array[Dictionary] = []
	for wave in _stone_spines:
		if frame_number < int(wave.arrives):
			pending.append(wave)
			continue
		var source: Fighter = wave.source
		var target: Fighter = wave.target
		var cast: Dictionary = wave.cast
		var point: Vector2 = cast.stone_endpoint
		var axis: Vector2 = cast.stone_aim
		var side := fighters.find(target)
		if (side >= 0 and target.hp > 0 and target.grounded() and not _absent(side)
				and _stone_edge_contains(wave.move, point, axis, target.position)):
			hits.append({"source":source,"target":target,"move":wave.move,"cast":cast,
				"toward_impact":-axis,"stone_endpoint":point})
		else:
			_stone_edge_spike(point, axis, false, false)
	_stone_spines = pending


func _stone_edge_spike(point: Vector2, forward: Vector2, landed: bool, critical: bool) -> void:
	_five_event("stone_edge", "impact" if landed else "miss", point, point + forward * 100.0, 33, null,
		{"critical":landed and critical})


func _release(fighter: Fighter, target: Fighter, move: Dictionary, dash_connected: bool,
		hits: Array[Dictionary]) -> void:
	if move.get("blast_burn_field",false) and not _blast.can_release(self,fighter,fighter.pending_cast):
		_cancel(fighter)
		return
	if move.get("starter_ultimate",false) and not move.get("blast_burn_field",false) and (fighter.pending_cast.get("ultimate_target")!=target or target.hp<=0 or not fighters.has(target) or _absent(fighters.find(target)) or not _trainer_entrance.swaps[fighters.find(target)].is_empty() or (move.get("ultimate_ground",false) and not fighter.grounded())):
		_cancel(fighter)
		return
	if move.get("ten_move",false) and (fighter.pending_cast.get("ten_target")!=target or target.hp<=0 or not fighters.has(target) or _absent(fighters.find(target)) or not _trainer_entrance.swaps[fighters.find(target)].is_empty()):
		_cancel(fighter)
		return
	if move.get("kinetic_six",false) and (fighter.pending_cast.get("kinetic_target")!=target or target.hp<=0 or not fighters.has(target) or _absent(fighters.find(target)) or not _trainer_entrance.swaps[fighters.find(target)].is_empty()):
		_cancel(fighter)
		return
	if move.get("counter_receipt",false):
		move=move.duplicate()
		move["fixed_damage"]=int(fighter.pending_cast.get("counter_value",0))
		if int(move.fixed_damage)<=0:
			_cancel(fighter)
			return
	if move.get("voice_vacuum_speed",false) and (fighter.pending_cast.get("vvs_target") != target or target.hp <= 0
			or not fighters.has(target) or _absent(fighters.find(target)) or not _trainer_entrance.swaps[fighters.find(target)].is_empty()):
		_cancel(fighter)
		return
	if move.get("followup_field",false) and (fighter.pending_cast.get("field_target") != target or target.hp <= 0
			or _absent(fighters.find(target)) or not _trainer_entrance.swaps[fighters.find(target)].is_empty()):
		_cancel(fighter)
		return
	if move.get("starter_signature",false) and move.official_move_id != 664 and (
			fighter.pending_cast.get("signature_target") != target or target.hp <= 0
			or _absent(fighters.find(target)) or not _trainer_entrance.swaps[fighters.find(target)].is_empty()):
		_cancel(fighter)
		return
	if _damp_blocks(fighter,target,move):
		_cancel(fighter)
		return
	if move.has("legendary_fx") and (target.hp <= 0 or _absent(fighters.find(target))
			or fighter.pending_cast.get("legend_target_id") != target.get_instance_id()
			or not fighter.has_pp(fighter.action_slot)):
		_cancel(fighter)
		return
	if move.has("five_style") or move.get("official_move_id") == 669:
		if target.hp <= 0 or _absent(fighters.find(target)) or not fighter.has_pp(fighter.action_slot):
			_cancel(fighter)
			return
		if fighter.pending_cast.get("solar_phase") == "charge":
			# Not an attack yet: no PP, projectile, on-attack ability, or last-release event.
			fighter.solar_charge.store(fighter.action_slot)
			fighter.pending_cast["item_result"] = "stored"
			_move_audio.contact(fighter.pending_cast)
			fighter.pending_cast = {}
			_start_cooldown(fighter)
			fighter.action_slot = -1
			_show_feedback(fighter, "聚能完成", Color("#ffec8d"))
			return
		if move.get("five_style") == "water_spout":
			# The emitted copy alone owns this power. Clash, damage and art must all read
			# the same snapshot even if the user takes damage or heals during flight.
			move = move.duplicate()
			fighter.pending_cast["spout_ratio"] = clampf(float(fighter.hp) / fighter.panel[0], 0.0, 1.0)
			move.power = clampi(floori(float(move.power) * fighter.hp / fighter.panel[0]), 1, int(move.power))
	if move.get("seven_ranged",false) or move.get("hyper_voice_fx",false):
		if target.hp <= 0 or _absent(fighters.find(target)) or not fighter.has_pp(fighter.action_slot) or (
			fighter.pending_cast.get("seven_target_id") != target.get_instance_id()):
			_cancel(fighter)
			return
		if move.official_move_id == 284:
			move = move.duplicate()
			fighter.pending_cast["eruption_ratio"] = clampf(float(fighter.hp) / fighter.panel[0],0.0,1.0)
			# Reuse the exact Flamethrower atlas/path renderer, not its hitbox or move stats.
			move["flame_frames"] = Roster.get_move("flamethrower").flame_frames
			move.power = clampi(floori(float(move.power)*fighter.hp/fighter.panel[0]),1,int(move.power))
	if _frenzy.should_block_attack(fighter,target,move):
		_frenzy.wall_attack(self,fighter,target.position)
	var selected_move := move
	move = terrain.adapt(fighter,target,move)
	move = Rules.converted(fighter.ability_id,move)
	if fighter.ability_id in [168,236] and fighter.changed_type == "" and not move.get("struggle",false):
		fighter.changed_type = move.type
		arena.screens[fighters.find(fighter)].set_fighter(fighter)
		_announce_passive(fighter)
	var hits_before := hits.size()
	fighter.last_move = move.name
	var cast := fighter.pending_cast
	fighter.pending_cast = {}
	if int(cast.get("held_item_cast_id", 0)) <= 0:
		_held_item_event_serial += 1
		cast["held_item_cast_id"] = _held_item_event_serial
	cast["held_item_cast_owner"] = fighter
	cast["held_item_cast_slot"] = fighter.action_slot
	if cast.get("solar_phase") == "fire":
		fighter.solar_charge.clear()
	var outrage_followup: bool = int(cast.get("outrage_round", 0)) > 1
	if not outrage_followup:
		var record: Dictionary = _item_casts.get(cast.held_item_cast_id, {})
		record["move"] = move
		cast["release_effect"] = HeldItems.effect(fighter)
		cast["release_power"] = HeldItems.power_factor(fighter, move)
		cast["release_expert_belt"] = HeldItems.damage_factor(fighter, 2.0)
		cast["release_accuracy"] = HeldItems.accuracy_factor(fighter)
		cast["release_attack"] = _offensive_item_factor(fighter, "attack" if move.category == "physical" else "special_attack")
		_metronome_begin(fighter, move, fighter.action_slot, cast)
		var prior := target.last_release_frame
		if prior == frame_number:
			# 同帧双方出手，撤销先处理一方在本帧暂记的后手奖励。
			target.last_release_cast.erase("analytic")
		elif fighter.ability_id == 148 and prior > fighter.last_release_frame and frame_number - prior <= Conditions.ANALYTIC_WINDOW:
			cast["analytic"] = true
		# Zoom Lens locks its bonus at this release. Later releases by the target
		# (including while a projectile is still in flight) cannot change it.
		if HeldItems.effect(fighter) == "zoom_lens":
			cast["zoom_lens_checked"] = true
			var zoom_gap := frame_number - prior
			var zoom_window := int(HeldItems.params(fighter).get("window", 120))
			if prior >= 0 and zoom_gap >= 1 and zoom_gap <= zoom_window:
				cast["zoom_lens_bonus"] = true
		fighter.last_release_cast = cast
		fighter.last_release_frame = frame_number
	if not move.get("struggle", false) and not outrage_followup:
		fighter.spend_pp(fighter.action_slot, Abilities.pp_cost(target.ability_id, _targets_foe(move)))
		_try_leppa_berry(fighter, fighter.action_slot, move, cast)
	if not move.get("struggle", false):
		_set_choice_lock(fighter, fighter.action_slot, selected_move)
	_note_truant_release(fighter, cast, outrage_followup)
	if HeldItems.effect(fighter) == "loaded_dice" and fighter.ability_id != 92:
		var dice_weights: Dictionary = move.get("hit_weights", {})
		var secondary: Dictionary = move.get("official_secondary", {})
		if (dice_weights.has(2) and dice_weights.has(3) and dice_weights.has(4) and dice_weights.has(5)) or (
				move.kind == "melee" and secondary.get("min_hits") == 2 and secondary.get("max_hits") == 5):
			cast["loaded_dice_count"] = hit_rng.randi_range(4, 5)
			_log_held_item(fighter, fighter, target, move, cast, "loaded_dice_roll",
				{"triggered_item_id": "loadeddice", "holder_item_id": "loadeddice", "count": int(cast["loaded_dice_count"]), "committed": true})
	var direction := fighter.facing
	var color := type_color(move.type)
	if move.name == "薄雾炸裂":
		_exploding.append(fighter)
	var failed_roller: bool = move.name == "铁滚轮" and terrain.kind == ""
	var signature_area: bool = move.get("starter_signature",false) and move.kind == "ground"
	match "frenzy_wall" if cast.get("frenzy_wall_blocked",false) else "sacred_area" if move.get("sacred_area",false) else "blast_burn_field" if move.get("blast_burn_field",false) else "frenzy_enclosure" if move.get("frenzy_enclosure",false) else "shadow_runner" if move.get("shadow_runner",false) else "speed_blink" if move.get("speed_blink",false) else "voice_fan" if (move.get("voice_vacuum_speed",false) and move.official_move_id == 574) else "signature_area" if signature_area else "failed" if failed_roller else ("stone_edge" if move.get("stone_edge_fx", false) else move.kind):
		"frenzy_wall":
			fighter.lock_dash_pose=Fighter.LockDashPose.NONE
			_note_cast_failure(cast,"frenzy_wall")
			_move_audio.contact(cast)
		"sacred_area":
			_ten.sword(self,fighter,target,move,cast,hits)
		"blast_burn_field":
			_blast.launch(self,fighter,move,cast)
			_begin_paid_recharge(fighter,move)
		"frenzy_enclosure":
			_frenzy.launch(self,fighter,target,move,cast)
			_begin_paid_recharge(fighter,move)
		"shadow_runner":
			_kinetic.launch_shadow(self,fighter,target,move,cast)
		"speed_blink":
			if cast.get("vvs_arrived",false) and _height_contact(fighter,target) and fighter.position.distance_to(target.position)<=float(move.reach):
				const COUNT := 5
				const INTERVAL := 5
				direction=fighter.position.direction_to(target.position)
				if move.get("kinetic_six",false):
					hits.append({"source":fighter,"target":target,"move":move,"power_multiplier":fighter.action_power_multiplier,"toward_impact":-direction})
				else:
					_combos[fighter]={"target":target,"move":move,"cast":cast,"power":fighter.action_power_multiplier,
						"count":COUNT,"index":1,"wait":INTERVAL+1,"interval":INTERVAL}
					hits.append({"source":fighter,"target":target,"move":move,"vvs_hit":1,"intermediate":true,
						"power_multiplier":fighter.action_power_multiplier,"toward_impact":-direction})
			else:
				if move.get("kinetic_six",false):_kinetic.event(self,252,"miss",fighter.position,fighter.position,fighter.height,null,10)
				else:_vvs.event(self,move,"miss",fighter.position,fighter.position,fighter.height,null,10)
		"voice_fan":
			_vvs.launch(self,fighter,target,move,cast)
		"signature_area":
			_signature.launch_area(self,fighter,target,move,cast)
		"stone_edge":
			direction = cast.stone_aim
			_launch_stone_spines(fighter, move, cast)
		"melee", "dash":
			var connects := dash_connected if move.kind == "dash" else _direction_contact(
				fighter.position, target.position, direction, move)
			var hits_target := connects and _height_contact(fighter, target)
			if move.get("locked_dash", false):
				# A lock guarantees pursuit, not vertical reach for ground-level strikes.
				hits_target = target.hp > 0 and (
					not move.get("requires_height_contact", false) or _height_contact(fighter, target))
				if move.get("ten_move",false) or move.get("voice_vacuum_speed",false) or move.get("kinetic_six",false) or int(move.get("official_move_id",0)) in [861,484]:
					hits_target = hits_target and fighter.position.distance_to(target.position) <= float(move.reach)+0.25
				if cast.has("rush_target"):
					hits_target = hits_target and cast.rush_target == target and not _absent(fighters.find(target))
				if hits_target and not fighter.position.is_equal_approx(target.position):
					direction = fighter.position.direction_to(target.position)
					fighter.facing = direction
			if hits_target and move.get("requires_target_attack", false):
				var response_slot := target.action_slot if target.action_slot >= 0 else (
					target.released_slot if target.attack_flash == 9 else -1)
				hits_target = response_slot >= 0 and target.moves[response_slot].category != "status"
			if hits_target:
				var strikes := int(move.get("contact_hits", 1))
				if move.get("official_secondary",{}).get("max_hits",0) == 5:
					strikes = 5 if fighter.ability_id == 92 else _projectile_count({"hit_weights":{2:35,3:35,4:15,5:15}}, fighter.ability_id, cast)
				if strikes > 1:
					var interval := 10 if move.get("martial_fx") == "double_kick" else 6
					_combos[fighter] = {"target":target, "move":move, "cast":cast, "power":fighter.action_power_multiplier,
						"count":strikes, "index":1, "wait":interval+1, "interval":interval}
				hits.append({"source": fighter, "target": target, "move": move, "intermediate":strikes > 1,
					"power_multiplier": fighter.action_power_multiplier, "toward_impact": -direction})
			var evaded_offset := target.facing * 34.0 if hits_target and target.dodge_invulnerable() else Vector2.ZERO
			if move.get("outrage_fx", false):
				fighter.lock_dash_pose = Fighter.LockDashPose.STRIKE
				if not hits_target:
					_five_event("outrage", "miss", fighter.position, target.position, 16, null,
						{"height":fighter.height,"round":cast.outrage_round,"total":cast.outrage_total})
				_continue_outrage(fighter, target, cast, direction)
			elif int(move.get("official_move_id",0)) in [861,484]:
				fighter.lock_dash_pose=Fighter.LockDashPose.STRIKE
			elif move.get("ten_move",false):
				fighter.lock_dash_pose=Fighter.LockDashPose.STRIKE
				if not hits_target:_ten.event(self,int(move.official_move_id),"miss",fighter,target,12)
			elif move.get("kinetic_six",false):
				fighter.lock_dash_pose=Fighter.LockDashPose.STRIKE
				if not hits_target: 
					_kinetic.event(self,int(move.official_move_id),"miss",fighter.position,target.position,target.height,null,12)
					if move.get("petal_dance_fx",false):_outrage_runs.erase(fighter)
			elif move.get("voice_vacuum_speed",false):
				fighter.lock_dash_pose = Fighter.LockDashPose.STRIKE
				if not hits_target: _vvs.event(self,move,"miss",fighter.position,target.position,target.height,null,12)
			elif move.get("followup_field",false):
				fighter.lock_dash_pose = Fighter.LockDashPose.STRIKE
				if not hits_target: _field_moves.event(self,int(move.official_move_id),"miss",fighter,target,16)
			elif move.get("four_ground_lunge", false) or move.get("starter_signature",false):
				fighter.lock_dash_pose = Fighter.LockDashPose.STRIKE
			elif move.get("sky_attack", false):
				fighter.lock_dash_pose = Fighter.LockDashPose.STRIKE
				if not hits_target:
					_sky_event(&"whiff", fighter, target.position, 14)
			elif move.has("seven_lunge"):
				fighter.lock_dash_pose = Fighter.LockDashPose.STRIKE
				if not hits_target:
					_seven_lunge_event(int(move.official_move_id), &"whiff", fighter.position, target.position, 12, fighter)
			elif move.has("six_lunge"):
				fighter.lock_dash_pose = Fighter.LockDashPose.STRIKE
				if not hits_target:
					_lunge_event(int(move.official_move_id), &"whiff", fighter.position, target.position, 12, fighter)
			elif move.has("directional_rush_fx"):
				fighter.lock_dash_pose = Fighter.LockDashPose.STRIKE
				if not hits_target:
					_move_audio.contact(cast)
				# Hybrid rushes end with the original close-range swing, not a generic impact.
				if move.has("close_vfx"):
					var phase := "fail" if move.close_vfx == "sucker_punch" and not hits_target else "cast"
					var swing := CloseTechnique.event(move.close_vfx, phase, fighter, direction, float(move.reach))
					if move.get("flail_power", false):
						swing["power"] = _move_power(fighter, target, move, fighter.hp)
					bursts.append(swing)
			elif move.has("martial_fx"):
				fighter.lock_dash_pose = Fighter.LockDashPose.STRIKE
			elif move.has("blade_fx"):
				fighter.lock_dash_pose = Fighter.LockDashPose.STRIKE
				var style: String = move.blade_fx
				_burst(target.position - evaded_offset, Blade.TINT[style], "blade_swing", direction,
					Blade.LIFE[style], 0.0, null, target.height + 32.0 * target.sprite_scale)
				var swing := bursts.back() as Dictionary
				swing.merge({"style":style, "swing_cast":cast, "hit":false})
				if style == "cut":
					fighter.refresh_pose(frame_number)
					swing.merge({"start":fighter.position, "region":fighter.frame.region,
						"size":fighter.frame.region.size*fighter.visual.scale,"mirror":fighter.visual.flip_h})
					swing.texture = fighter.frame.atlas
			elif move.has("charged_fx"):
				fighter.lock_dash_pose = Fighter.LockDashPose.STRIKE
				_burst(target.position - evaded_offset, Electric.SUN, "charged_swing", direction, 10, 0.0, null, target.height + 32.0 * target.sprite_scale)
				bursts.back().merge({"style":move.charged_fx, "swing_cast":cast})
			elif move.has("ambush_frames"):
				fighter.lock_dash_pose = Fighter.LockDashPose.STRIKE
				var pivot := _ambush_target_center(target) - evaded_offset if hits_target else (
					fighter.position + direction * float(move.reach) - ArenaArt.visual_lift(52.0 + fighter.height))
				_burst(pivot, color, "ambush_blade", direction, AMBUSH_SLASH_FRAMES, 0.0, move.ambush_frames)
			elif move.has("leaf_crescent_frames"):
				fighter.lock_dash_pose = Fighter.LockDashPose.STRIKE
				var pivot := _leaf_contact_center(target) - evaded_offset if hits_target else _clamp_position(
					fighter.position + direction * (float(move.reach) * 0.66)) - ArenaArt.visual_lift(57.0)
				_burst(pivot, LEAF_GREEN, "leaf_blade", direction, LEAF_SLASH_FRAMES, 0.0, move.leaf_crescent_frames)
			elif fighter.lock_dash_style == "x_scissor":
				fighter.lock_dash_pose = Fighter.LockDashPose.STRIKE
			elif move.has("close_combat_frames"):
				fighter.lock_dash_pose = Fighter.LockDashPose.STRIKE
				_burst(_close_combat_fist_center(fighter, 37.0), CLOSE_COMBAT_WHITE, "close_combat_punch",
					direction, 6, 0.0)
			elif fighter.lock_dash_style == "high_horsepower":
				fighter.lock_dash_pose = Fighter.LockDashPose.STRIKE
				if not hits_target or target.dodge_invulnerable():
					_burst(fighter.position + direction * 16.0, Color.WHITE, "horsepower_skid", direction, 26, 0.0)
			elif fighter.lock_dash_style == "blaze_kick":
				fighter.lock_dash_pose = Fighter.LockDashPose.STRIKE
				_burst(fighter.position, Color.WHITE, "blaze_kick_sweep", direction,
					BlazeKickEffect.SWEEP_FRAMES, 0.0, null, fighter.height)
			elif fighter.lock_dash_style == "metal_claw":
				fighter.lock_dash_pose = Fighter.LockDashPose.STRIKE
				var claw_point := fighter.position + direction * 28.0
				_burst(claw_point, MetalClawEffect.SILVER, "metal_claw_swing", direction,
					MetalClawEffect.SWING_FRAMES, fighter.sprite_scale / Fighter.ARENA_SPRITE_SCALE,
					null, fighter.height + 35.0 * fighter.sprite_scale)
			elif move.has("flare_blitz_frames"):
				fighter.lock_dash_pose = Fighter.LockDashPose.STRIKE
				flame_charges[fighter].finish_strike(direction, frame_number)
			elif move.has("aerial_ace_frames") or move.has("ram_fx") or fighter.lock_dash_style in ["flame_charge", "liquidation", "spark"]:
				fighter.lock_dash_pose = Fighter.LockDashPose.STRIKE
			elif move.has("slash_frames"):
				var forward := SLASH_FORWARD
				if hits_target:
					var contact := (target.position - fighter.position).dot(direction)
					forward = clampf(contact - SLASH_CONTACT_INSET, SLASH_NEAR_FORWARD, SLASH_FORWARD)
				var pivot := fighter.position + direction * forward - ArenaArt.visual_lift(SLASH_HEIGHT + fighter.height)
				_burst(pivot, color, "slash_frames", direction, SLASH_FRAME_COUNT, 0.0, move.slash_frames)
			elif not move.has("impact_frames") and not move.has("electric_fx") and not move.has("ram_fx"):
				_burst(fighter.position + direction * 19.0, color, "slash", direction, 12, float(move.reach) * 0.75)
		"projectile", "homing":
			if move.get("lens_beam_fx") == "hyper_beam":
				if target.hp > 0:
					_move_audio.release_beam(self, cast)
				else:
					_move_audio.contact(cast)
			if target.hp > 0:
				if move.get("lens_beam_fx") == "confusion":
					_move_audio.begin_cast(self, move, cast, frame_number, fighter == player)
				direction = fighter.position.direction_to(target.position)
				fighter.facing = direction
				var speed := float(move.get("speed", 370.0))
				var shots := _projectile_count(move,fighter.ability_id, cast)
				var interval := int(move.get("shot_interval", 0))
				for shot in range(shots):
					var effect := {"source": fighter, "target": target, "move": move,
						"position": fighter.position + direction * 14.0, "direction": direction, "speed": speed,
						"frame": frame_number + shot * interval,
						"release_frame": frame_number + shot * interval, "source_speed": fighter.panel[5],
						"height": fighter.height, "color": color, "segments": shots, "intermediate": shot+1 < shots, "cast": cast}
					if move.get("starter_ultimate",false):
						_ultimate.prepare(effect,false)
					if move.get("ten_move",false):
						effect["ten_origin"]=fighter.position
						effect.position=fighter.position+direction*minf(14.0,fighter.position.distance_to(target.position)*0.5)
						effect["zap_slope"]=_zap_slope(effect)
					if move.get("kinetic_six",false):
						effect["kinetic_origin"]=fighter.position
						effect.position=fighter.position+direction*minf(14.0,fighter.position.distance_to(target.position)*0.5)
						effect["zap_slope"]=_zap_slope(effect)
					if move.get("voice_vacuum_speed",false):
						effect["vvs_origin"] = fighter.position
						effect.position = fighter.position + direction * minf(14.0, fighter.position.distance_to(target.position) * 0.5)
						effect["zap_slope"] = _zap_slope(effect)
					if move.get("followup_field",false):
						effect["field_origin"] = fighter.position
						effect["field_goal"] = target.position
						effect.position = fighter.position + direction * minf(14.0, fighter.position.distance_to(target.position) * 0.5)
					if move.get("starter_signature",false):
						effect["signature_origin"] = fighter.position
						effect.position = fighter.position + direction * minf(14.0, fighter.position.distance_to(target.position) * 0.5)
						if move.official_move_id == 745:
							effect["zap_slope"] = _zap_slope(effect)
					if move.has("onslaught_ranged"):
						effect["onslaught_ordinal"] = shot
						if move.onslaught_ranged == "zap_cannon":
							effect.position = fighter.position + direction * minf(14.0, fighter.position.distance_to(target.position) * 0.5)
							effect["zap_slope"] = _zap_slope(effect)
					if move.get("gold_shuriken", false):
						effect.position = GoldenShurikenEffect.launch_point(fighter.position, target.position, direction, move.width)
						effect["gold_charge_frames"] = frame_number - fighter.action_started
						fighter.gold_release_clock = GoldenShurikenPose.RELEASE_FRAMES
					_prepare_ranged_visuals(effect)
					projectiles.append(effect)
				if move.get("hyper_voice_fx",false):
					_four_event(304,&"release",fighter.position,target.position,1,fighter)
				if move.get("seven_ranged",false):
					_seven_event(int(move.official_move_id),&"release",fighter.position,target.position,1,fighter,
						{"hp_ratio":cast.get("eruption_ratio",1.0)})
				if move.get("six_ranged", false):
					_six_event(int(move.official_move_id), &"release", fighter.position, target.position, 15, fighter)
				if move.has("legendary_fx"):
					_move_audio.release_legendary(self, move, cast)
				if move.has("five_style"):
					_move_audio.release_five(self, move, cast, float(cast.get("spout_ratio", 1.0)))
				# Start at emission. Hits, misses and clash resolution cannot reset or skip it.
				_begin_paid_recharge(fighter,move)
				if shots > 1:
					_show_feedback(fighter, "%s连击" % HIT_COUNT_NAMES[mini(shots, HIT_COUNT_NAMES.size() - 1)],
						Color("#bfe9ff"))
				if move.has("air_cutter_frames") or move.get("volley_fx") in ["gust","air_slash"]:
					fighter.air_cutter_flap_left = Fighter.AIR_CUTTER_FLAP_TICKS
				if move.get("rock_slide_effect", false):
					fighter.rock_slide_pose_left = 8
				if move.get("hydro_pump", false):
					fighter.hydro_recoil_left = 10
					_burst(fighter.position, color, "hydro_launch", direction, 17, 0.0, null, fighter.height)
				if move.get("counts_for_gold", false):
					fighter.shuriken_uses = mini(GOLD_UNLOCK_USES, fighter.shuriken_uses + 1)
		"ground":
			var slam: Dictionary = cast.get("slam", {})
			var center: Vector2 = fighter.position if slam.is_empty() else slam.center
			var ground_reach := BulldozeArea.reach(move, center) if slam.is_empty() else float(slam.radius)
			var covers_court: bool = move.get("arena_wide", false)
			if not slam.is_empty():
				_move_audio.slam_land(self, cast)
				_burst(center, color, "body_slam_landing", direction, 24, ground_reach)
				bursts.back().merge({"style":"body_slam", "source":fighter, "center":center,
					"radius":ground_reach, "hit":false})
			elif move.has("wave_speed"):
				var wave := SurfWave.new(fighter, target, move, frame_number)
				wave.cast = cast
				surf_waves.append(wave)
				if move.has("five_style"):
					_move_audio.release_five(self, move, cast)
				direction = wave.heading
				fighter.facing = direction
			elif covers_court:
				_burst(fighter.position, color, "earthquake_impact", Vector2.RIGHT, EarthquakeEffect.IMPACT_FRAMES, 0.0)
				bursts.back()["earthquake"] = EarthquakeEffect.prepare(fighter.position)
				fighter.earthquake_pose_left = 9
			elif move.get("discharge_fx", false):
				_move_audio.discharge(self, cast)
				bursts.append(_discharge_event("cast", fighter, ground_reach))
			elif move.get("close_vfx") == "bulldoze":
				bursts.append(CloseTechnique.event("bulldoze", "cast", fighter, direction, ground_reach))
			else:
				_burst(fighter.position, color, "ring", Vector2.RIGHT, 23, float(move.reach))
			# Fractional outlines can exceed their nominal radius by one float32 ULP.
			var boundary := ground_reach
			if not slam.is_empty() or move.get("discharge_fx", false):
				boundary += 0.0001
			if not move.has("wave_speed") and (target.grounded() or move.get("discharge_fx", false) or move.name == "薄雾炸裂") and (
					covers_court or center.distance_to(target.position) <= boundary):
				hits.append({"source": fighter, "target": target, "move": move})
				if not slam.is_empty():
					hits.back()["slam_landing"] = bursts.back()
	for index in range(hits_before, hits.size()):
		hits[index]["cast"] = cast
	if fighter.species.get("asset_stem") == "0658-ash" and _is_ranged_move(move) and not move.get("gold_shuriken", false):
		cast["pose_direction"] = direction if not direction.is_zero_approx() else fighter.attack_direction
		fighter.ranged_pose_cast = cast
	if fighter == player and not move.get("blast_burn_field",false) and hits.size() == hits_before and move.kind != "status" and not _is_ranged_move(move) and (
			fighter.position.distance_squared_to(target.position) <= AI_CLOSE_ENGAGEMENT_DISTANCE ** 2):
		ai_player_whiff_frame = frame_number
	fighter.attack_direction = direction
	fighter.released_slot = fighter.action_slot
	fighter.attack_flash = 0 if cast.get("frenzy_wall_blocked",false) else 9
	if not outrage_followup:
		_start_cooldown(fighter)
	var combo_frames := 0
	if _combos.has(fighter):
		var seq: Dictionary = _combos[fighter]
		combo_frames = int(seq.count - 1) * int(seq.interval)
	fighter.recovery_left = fighter.endlag_timer.start(float(move.recovery) * 60.0, fighter.endlag_multiplier, 0, combo_frames)
	fighter.dash_left = 0.0
	fighter.lock_dash_strike_frame = -1
	fighter.action_slot = -1
	if move.kind == "status":
		_release_status(fighter, target, move, hits)
		if hits.size() == hits_before:
			cast["item_result"] = "status_release"
			_metronome_credit(fighter, cast)
	if move.get("counts_for_gold", false):
		_maybe_unlock_golden_shuriken(fighter)


func _begin_paid_recharge(fighter: Fighter, move: Dictionary) -> void:
	if move.has("recharge_frames"):fighter.recharge_left=int(move.recharge_frames)


func _note_truant_release(fighter: Fighter, cast: Dictionary, followup: bool) -> void:
	if followup or bool(cast.get("truant_registered", false)):
		return
	if fighter.ability_id == Tempo.TRUANT_ABILITY and fighter.hp > 0:
		cast["truant_registered"] = true
		fighter.truant_until = frame_number + Tempo.TRUANT_FRAMES
		_show_feedback(fighter, "懒惰  休息", Color("#ffd38a"))


func _targets_foe(move: Dictionary) -> bool:
	return move.category != "status" or move.name in Status.BY_NAME or move.has("ailment") or _is_ranged_move(move) or move.has("target_stages") or (
		move.get("status_effect", "") == "transform")


## Sets one Barrier and records both remaining and total frames (Light Clay extends the total).
## Returns the recorded total; callers keep the existing repeat/overwrite behaviour.
func _set_screen(fighter: Fighter, wall: String) -> int:
	var side := fighters.find(fighter)
	var frames := HeldItems.screen_frames(fighter)
	_screens[side][wall] = frames
	_screen_totals[side][wall] = frames
	if wall=="反射壁":_pac.event(self,115,fighter)
	return frames


func _clear_screen(side: int, wall: String) -> bool:
	if not _screens[side].has(wall):
		return false
	_screens[side].erase(wall)
	_screen_totals[side].erase(wall)
	return true


func _erase_screen_record(side: int, wall: String) -> void:
	_screens[side].erase(wall)
	_screen_totals[side].erase(wall)


func _release_status(fighter: Fighter, target: Fighter, move: Dictionary, hits: Array[Dictionary]) -> void:
	if move.has("pac_bulk_key"):_pac_bulk.release_status(self,fighter,target,move)
	if move.name == "保护色":
		fighter.changed_type = terrain.kind if terrain.kind != "" else "normal"
		arena.screens[fighters.find(fighter)].set_fighter(fighter)
		return
	if move.has("terrain"):
		terrain.queue(fighter,move.terrain)
		return
	if move.name == "睡觉" and terrain.prevents(fighter,"睡眠"): return
	var status_style: String = move.get("status_vfx", "")
	if not status_style.is_empty() and status_style != "roost":
		MoveSfx.play(self, move)
	var generic_heal_fraction := float(move.get("heal_fraction", 0.0))
	if generic_heal_fraction > 0.0 and status_style.is_empty():
		_heal_self_fraction(fighter, generic_heal_fraction, move.name)
	match status_style:
		"heal_pulse":
			var side := fighters.find(fighter)
			var origin := fighter.position
			var radius := BulldozeArea.quarter_radius(origin)
			_status_waves.append({"origin":origin, "radius":radius, "side":side,
				"caster":fighter, "cast":fighter.last_release_cast, "frame":frame_number + STATUS_WAVE_FRAMES})
			_status_event("heal_wave", fighter, 45, Vector2.RIGHT, radius)
			return
		"aqua_ring":
			_status_aqua[fighter] = {"start":frame_number, "next":frame_number + STATUS_AQUA_PERIOD,
				"end":frame_number + STATUS_AQUA_PERIOD * 4}
			_show_feedback(fighter, "水流环", Color("#a1ebfa"))
			return
		"roost":
			# End-of-tick completion: a hit on the last grounded tick can
			# interrupt the rest and still sees the temporary grounded typing.
			_status_roost_receipts.append(fighter)
			return
		"protect":
			_status_guards[fighter] = {"start":frame_number, "until":frame_number + STATUS_GUARD_FRAMES,
				"locked_until":frame_number + STATUS_GUARD_FRAMES + STATUS_GUARD_RECOVERY, "hit":-1, "direction":fighter.facing}
			var slot := fighter.released_slot
			fighter.cooldown_timers[slot].total = 0
			fighter.cooldowns[slot] = STATUS_GUARD_COOLDOWN
			fighter.cooldown_totals[slot] = STATUS_GUARD_COOLDOWN
			fighter.endlag_timer.total = 0
			fighter.recovery_left = STATUS_GUARD_FRAMES + STATUS_GUARD_RECOVERY
			return
		"light_screen":
			var frames := _set_screen(fighter, "光墙")
			var side := fighters.find(fighter)
			_status_screen_hit[side] = -1
			_status_screen_direction[side] = fighter.position.direction_to(target.position)
			_show_feedback(fighter, "光墙  %d 秒" % roundi(frames / 60.0), Color("#edceff"))
			return
	var self_stages: Dictionary = move.get("self_stages", {})
	if move.get("status_effect", "") == "harden" and self_stages.is_empty():
		self_stages = {"defense": 1}
	if not self_stages.is_empty():
		_pending_stages.append({"fighter": fighter, "changes": self_stages,
			"source":fighter,"cause":"move_self","pac_nasty":int(move.get("official_move_id",0))==417,"pac_bulk":int(move.get("official_move_id",0))==339})
		_burst(fighter.position, Color("#c7ddfa"), "ring", Vector2.RIGHT, 22, 40.0)
	if move.name in ["反射壁","光墙","极光幕"]:
		_set_screen(fighter, move.name)
	elif move.name == "替身":
		var cost := maxi(1,floori(fighter.panel[0]/4.0))
		if fighter.hp > cost and fighter.substitute_hp == 0:
			fighter.hp -= cost
			fighter.substitute_hp = cost
	elif move.name == "睡觉" and fighter.hp < fighter.panel[0] and fighter.ability_id not in [15,72]:
		Status.clear(self,fighter,fighter.major,false)
		fighter.hp = fighter.panel[0]
		Status.apply(self,fighter,"睡眠",fighter,240)
	elif move.name == "灭亡之歌":
		for member in fighters:
			if Rules.defender(fighter.ability_id,member.ability_id, HeldItems.ability_protected(member)) != 43:
				Status.apply(self,member,"灭亡之歌",fighter)
	elif move.name == "封印":
		Status.apply(self,target,"封印",fighter)
	elif move.name == "诅咒" and "ghost" in fighter.battle_types:
		if Status.apply(self,target,"诅咒",fighter): fighter.hp = maxi(0,fighter.hp - maxi(1,floori(fighter.panel[0]/2.0)))
	elif (move.has("target_stages") or move.name in Status.BY_NAME or move.has("ailment")) and target.hp > 0:
		hits.append({"source": fighter, "target": target, "move": move, "cast": fighter.last_release_cast})
	if move.has("weather"):
		_queue_weather(fighter, move.weather)
	match move.get("status_effect", ""):
		"tailwind":
			var wind_side:=fighters.find(fighter)
			if wind_side>=0 and _tailwind_until[wind_side]<=frame_number:
				_tailwind_until[wind_side]=frame_number+TAILWIND_FRAMES
				_pac.event(self,366,fighter)
				_update_effective_speed(fighter)
				_show_feedback(fighter,"顺风  40 秒",Color("#cfefff"))
		"ingrain":
			Status.apply(self,fighter,"扎根",fighter,0,false,"",{"move":move,"cast":fighter.last_release_cast})
		"splash":
			_show_feedback(fighter, "什么也没有发生", Color("#bfe9ff"))
		"transform":
			if target.hp > 0 and not _transformed.has(target):
				_pending_transforms.append({"fighter": fighter, "target": target})
		"screen":
			var screen_name := String(move.get("screen", "光墙"))
			var screen_frames := _set_screen(fighter, screen_name)
			var screen_side := fighters.find(fighter)
			if screen_side >= 0 and screen_name == "光墙":
				_status_screen_hit[screen_side] = -1
				_status_screen_direction[screen_side] = fighter.position.direction_to(target.position)
			_show_feedback(fighter, "%s  %d 秒" % [screen_name, roundi(screen_frames / 60.0)], Color("#edceff"))
		"endure":
			var endure_side := fighters.find(fighter)
			if endure_side >= 0:
				_endure_guard[endure_side] = frame_number + 60
			_show_feedback(fighter, "挺住  撑住攻击", Color("#ffe69a"))
		"focus_energy":
			fighter.focus_energy_active = true
			fighter.focus_energy_bonus = 2
			_show_feedback(fighter, "聚气  要害等级提高", Color("#ffd166"))
		"force_out":
			for stat_key in target.stages:
				target.stages[stat_key] = 0
			_update_effective_speed(target)
			_show_feedback(target, "能力变化被清除", Color("#c7ddfa"))
		"haze":
			for member in fighters:
				if member == null:
					continue
				for stat_key in member.stages:
					member.stages[stat_key] = 0
				_update_effective_speed(member)
			_show_feedback(fighter, "黑雾  能力变化归零", Color("#c7ddfa"))
		"mist":
			var mist_side := fighters.find(fighter)
			if mist_side >= 0:
				_mist_until[mist_side] = frame_number + 300
			_show_feedback(fighter, "白雾  防止能力下降", Color("#cfefff"))
		"random_stage":
			var stage_keys := ["attack", "defense", "special_attack", "special_defense", "speed", "accuracy", "evasion"]
			var picked_stat := String(stage_keys[condition_rng.randi_range(0, stage_keys.size() - 1)])
			var amount := int(move.get("stage_amount", 1))
			_pending_stages.append({"fighter": fighter, "changes": {picked_stat: amount},
				"source": fighter, "cause": "move_self"})
			_burst(fighter.position, Color("#c7ddfa"), "ring", Vector2.RIGHT, 22, 40.0)
		"lock_on":
			_pending_stages.append({"fighter": fighter, "changes": {"accuracy": 1},
				"source": fighter, "cause": "move_self"})
			_show_feedback(fighter, "锁定目标", Color("#ffd166"))
		"mimic":
			var copied: Dictionary = {}
			for candidate in target.moves:
				if String(candidate.get("name", "")) == target.last_move:
					copied = candidate
					break
			if copied.is_empty() and not target.moves.is_empty():
				copied = target.moves[0]
			var copy_slot := fighter.released_slot if fighter.released_slot >= 0 else 0
			if not copied.is_empty() and copy_slot < fighter.moves.size():
				var copied_move: Dictionary = copied.duplicate()
				fighter.moves[copy_slot] = copied_move
				var point_max := int(copied_move.get("pp", 5))
				if copy_slot < fighter.pp_max.size():
					fighter.pp_max[copy_slot] = point_max
					fighter.pp_left[copy_slot] = point_max
					fighter.pp_spent[copy_slot] = 0
				_show_feedback(fighter, "模仿  " + String(copied_move.get("name", "")), Color("#f3ceff"))
		"heal_bell":
			if not fighter.major.is_empty():
				Status.clear(self, fighter, fighter.major, false)
			for volatile_key in ["混乱", "着迷"]:
				if fighter.effects.has(volatile_key):
					Status.clear(self, fighter, volatile_key, false)
			_show_feedback(fighter, "异常状态已恢复", Color("#a8ffd2"))
		"pain_split":
			if target.hp > 0 and fighter.hp > 0:
				var average_hp := floori((float(fighter.hp) + float(target.hp)) * 0.5)
				var before_self := fighter.hp
				var before_target := target.hp
				fighter.hp = clampi(average_hp, 1, fighter.panel[0])
				target.hp = clampi(average_hp, 1, target.panel[0])
				var delta_self := fighter.hp - before_self
				var delta_target := target.hp - before_target
				_show_damage(fighter, ("+%d" % delta_self) if delta_self >= 0 else str(delta_self), Color("#a8ffd2"))
				_show_damage(target, ("+%d" % delta_target) if delta_target >= 0 else str(delta_target), Color("#ffd166"))
				_show_feedback(fighter, "分担痛楚", Color("#f3ceff"))
		"psych_up":
			fighter.stages = target.stages.duplicate()
			_update_effective_speed(fighter)
			_show_feedback(fighter, "复制了目标的能力变化", Color("#ffd166"))
		"trick":
			var mine := fighter.held_item
			fighter.held_item = target.held_item
			target.held_item = mine
			_show_feedback(fighter, "交换了携带物", Color("#ffe2ac"))
		"role_play":
			fighter.ability_id = target.native_ability
			_sync_gas(false)
			_settle_oblivious_infatuation(fighter)
			_show_feedback(fighter, "复制特性  " + Abilities.label_for(fighter.ability_id), Color("#cfefff"))
		"skill_swap":
			var own_ability := fighter.native_ability
			fighter.ability_id = target.native_ability
			target.ability_id = own_ability
			_sync_gas(false)
			_settle_oblivious_infatuation(fighter)
			_settle_oblivious_infatuation(target)
			_show_feedback(fighter, "交换了特性", Color("#cfefff"))
		"magic_coat":
			var coat_side := fighters.find(fighter)
			if coat_side >= 0:
				_magic_coat_until[coat_side] = frame_number + 180
			_show_feedback(fighter, "魔法反射", Color("#d9c6ff"))
		"recycle":
			var restored := false
			if fighter.held_item.is_empty():
				var record: Dictionary = item_ability_rules.event_for(fighter)
				if not record.is_empty() and String(record.get("kind", "")) == ItemAbilityRules.KIND_CONSUME \
						and not bool(record.get("claimed", false)) and not bool(record.get("recycled", false)):
					var restored_id := String(record.get("item_id", ""))
					if not restored_id.is_empty() and HeldItems.is_consumable(restored_id):
						record["recycled"] = true
						_give_held_item(fighter, restored_id)
						_show_feedback(fighter, "回收利用  " + HeldItems.canonical_name(restored_id), Color("#ffe2ac"))
						restored = true
			if not restored:
				_show_feedback(fighter, "没有可回收的道具", Color("#ffe2ac"))
		"gravity":
			_pending_stages.append({"fighter": fighter, "changes": {"accuracy": 1},
				"source": fighter, "cause": "move_self"})
			_show_feedback(fighter, "重力场", Color("#d9c6ff"))
		"psycho_shift":
			if not fighter.major.is_empty() and target.hp > 0 and target.major.is_empty():
				var shifted_status := fighter.major
				Status.clear(self, fighter, shifted_status, false)
				if not Status.apply(self, target, shifted_status, fighter):
					Status.apply(self, fighter, shifted_status, fighter)
				else:
					_show_feedback(fighter, "转移了异常状态", Color("#cfefff"))
			else:
				_show_feedback(fighter, "无法转移异常状态", Color("#ffe2ac"))
		"power_swap":
			for stat_key in ["attack", "special_attack"]:
				var temp_stat: int = int(target.stages.get(stat_key, 0))
				target.stages[stat_key] = int(fighter.stages.get(stat_key, 0))
				fighter.stages[stat_key] = temp_stat
			_update_effective_speed(fighter)
			_update_effective_speed(target)
			_show_feedback(fighter, "交换了攻击与特攻能力变化", Color("#ffd166"))
		"guard_swap":
			for stat_key in ["defense", "special_defense"]:
				var temp_stat: int = int(target.stages.get(stat_key, 0))
				target.stages[stat_key] = int(fighter.stages.get(stat_key, 0))
				fighter.stages[stat_key] = temp_stat
			_update_effective_speed(fighter)
			_update_effective_speed(target)
			_show_feedback(fighter, "交换了防御与特防能力变化", Color("#ffd166"))
		"heart_swap":
			var own_stages: Dictionary = fighter.stages.duplicate()
			fighter.stages = target.stages.duplicate()
			target.stages = own_stages
			_update_effective_speed(fighter)
			_update_effective_speed(target)
			_show_feedback(fighter, "交换了全部能力变化", Color("#ffd166"))
		"power_split":
			for stat_key in ["attack", "special_attack"]:
				var shared_power := floori((float(fighter.stages.get(stat_key, 0)) + float(target.stages.get(stat_key, 0))) * 0.5)
				fighter.stages[stat_key] = shared_power
				target.stages[stat_key] = shared_power
			_update_effective_speed(fighter)
			_show_feedback(fighter, "平分攻击能力变化", Color("#ffd166"))
		"guard_split":
			for stat_key in ["defense", "special_defense"]:
				var shared_guard := floori((float(fighter.stages.get(stat_key, 0)) + float(target.stages.get(stat_key, 0))) * 0.5)
				fighter.stages[stat_key] = shared_guard
				target.stages[stat_key] = shared_guard
			_update_effective_speed(fighter)
			_show_feedback(fighter, "平分防御能力变化", Color("#ffd166"))
		"soak":
			if target.hp > 0:
				target.changed_type = "water"
				arena.screens[fighters.find(target)].set_fighter(target)
				_show_feedback(target, "变成了水属性", Color("#8fd3ff"))
		"reflect_type":
			if target.hp > 0 and not target.battle_types.is_empty():
				fighter.changed_type = String(target.battle_types[0])
				arena.screens[fighters.find(fighter)].set_fighter(fighter)
				_show_feedback(fighter, "属性变为  " + String(Roster.TYPE_NAMES.get(fighter.changed_type, fighter.changed_type)), Color("#cfefff"))
		"conversion":
			if not fighter.moves.is_empty():
				fighter.changed_type = String(fighter.moves[0].get("type", "normal"))
				arena.screens[fighters.find(fighter)].set_fighter(fighter)
				_show_feedback(fighter, "属性变为  " + String(Roster.TYPE_NAMES.get(fighter.changed_type, fighter.changed_type)), Color("#cfefff"))
		"sleep_talk":
			if fighter.major == "睡眠":
				_heal_self_fraction(fighter, 0.25, move.name)
				_show_feedback(fighter, "梦话", Color("#cfefff"))
			else:
				_show_feedback(fighter, "没有睡着", Color("#ffe2ac"))
		"hazard":
			var hazard_kind := String(move.get("hazard", "spikes"))
			var target_side := 1 - fighters.find(fighter)
			_add_hazard(target_side, hazard_kind)
			_show_feedback(fighter, "场地陷阱已布置", Color("#d8c08a"))


func _start_roost_rest(fighter: Fighter) -> void:
	fighter.roost_grounded = true
	fighter.windup_timer.total = 0
	fighter.windup_left = STATUS_ROOST_FRAMES
	MoveSfx.play(self, fighter.move_at(fighter.action_slot))
	_status_event("roost_landing", fighter, 46)
	_show_feedback(fighter, "羽栖  休息", Color("#ffe2ac"))


func _status_event(key: String, actor: Fighter, life: int, direction := Vector2.RIGHT, radius := 0.0) -> void:
	_status_visuals.append({"kind":key, "actor":actor, "start":frame_number, "until":frame_number + life,
		"at":actor.position, "direction":direction, "radius":radius})


func _status_guard_locked(fighter: Fighter) -> bool:
	return frame_number < int(_status_guards.get(fighter, {}).get("locked_until", -1))


func _support_heal(fighter: Fighter, divisor: int, move_name: String, art: String) -> void:
	if fighter.hp <= 0 or fighter.effects.has("回复封锁"):
		return
	var requested := maxi(1, floori(float(fighter.panel[0]) / divisor))
	if move_name == "水流环":
		requested = _drain_heal_amount(fighter, requested)
	var amount := mini(fighter.panel[0] - fighter.hp, requested)
	if amount <= 0:
		return
	fighter.hp += amount
	_status_event(art, fighter, 32)
	_show_damage(fighter, "+%d" % amount, Color("#a8ffd2"))
	_status_audio(move_name, "heal")


# The current 1v1 has one active fighter per side. Use this as the only adapter
# when adding active ally slots; party members on the bench are not candidates.
func _active_support_team(side: int) -> Array[Fighter]:
	var active: Array[Fighter] = []
	if side >= 0 and side < fighters.size() and not _absent(side):
		active.append(fighters[side])
	return active


func _tick_support_moves(was_hit: Array) -> void:
	for fighter in _status_roost_receipts:
		var side := fighters.find(fighter)
		fighter.roost_grounded = false
		if side >= 0 and not _absent(side) and not was_hit[side] and (
				fighter.major not in Status.HARD and not fighter.effects.has("畏缩")):
			_support_heal(fighter, 2, "羽栖", "roost_heal")
	_status_roost_receipts.clear()
	var pending: Array[Dictionary] = []
	for wave in _status_waves:
		if wave.frame > frame_number:
			pending.append(wave)
			continue
		for member in _active_support_team(int(wave.side)):
			if member.position.distance_squared_to(wave.origin) <= float(wave.radius) ** 2 + 0.001:
				_support_heal(member, 4 if member == wave.caster else 2, "治愈波动", "heal_received")
	_status_waves = pending
	for fighter: Fighter in _status_aqua.keys():
		var side := fighters.find(fighter)
		if side < 0 or _absent(side) or fighter.hp <= 0:
			_status_aqua.erase(fighter)
			continue
		var state: Dictionary = _status_aqua[fighter]
		if frame_number == int(state.next):
			_support_heal(fighter, 16, "水流环", "aqua_received")
			state.next += STATUS_AQUA_PERIOD
		if frame_number >= int(state.end):
			_status_aqua.erase(fighter)


func _status_audio(move_name: String, event: String) -> void:
	MoveSfx.play_status(self, move_name, event)


## 迟钝在获得时立刻解除已有着迷；用于特性复制、交换与变身。
func _settle_oblivious_infatuation(fighter: Fighter) -> void:
	if fighter != null and is_instance_valid(fighter) and fighter.hp > 0 \
			and fighter.ability_id == 12 and fighter.effects.has("着迷"):
		Status.clear(self, fighter, "着迷", true)


func _copy_form(fighter: Fighter, target: Fighter) -> void:
	if _transformed.has(fighter) or _transformed.has(target) or target.substitute_hp > 0 or fighter.hp <= 0: return
	_transformed[fighter] = {"species":fighter.species,"moves":fighter.moves,"panel":fighter.panel.duplicate(),
		"speed":_base_speeds.get(fighter,fighter.panel[5]),"ability":fighter.native_ability,
		"gender":fighter.battle_gender,
		"pp":fighter.pp_left.duplicate(),"max":fighter.pp_max.duplicate(),"spent":fighter.pp_spent.duplicate(),
		"stamina":fighter.max_stamina,"cooldowns":fighter.cooldowns.duplicate(),"totals":fighter.cooldown_totals.duplicate(),
		"timers":fighter.cooldown_timers.duplicate()}
	for slot in range(fighter.cooldown_timers.size()):
		fighter.cooldown_timers[slot] = Fighter.SpeedTimer.new()
	var max_hp := fighter.panel[0]
	var current_hp := fighter.hp
	var current_stamina := fighter.stamina
	_clear_choice_lock(fighter)
	fighter.change_form(target.species, Roster.stats(target.species), target.moves.duplicate())
	# 变身是特性护具例外；之后护具保护复制到的特性。
	fighter.ability_id = target.native_ability
	# 第五世代起变身复制目标性别，用于迷人、迷人之躯与斗争心；换下时恢复原性别。
	fighter.battle_gender = target.battle_gender
	fighter.changed_type = target.changed_type
	fighter.flash_fire_active = false
	fighter.condition_frames = 0
	fighter.bad_dreams_clock = 0
	fighter.item_block_reason = ""
	fighter.active_passive = false
	fighter.reset_pp(true)
	fighter.panel.assign(target.panel)
	fighter.panel[0] = max_hp
	fighter.hp = current_hp
	fighter.stamina = minf(current_stamina, fighter.max_stamina)
	fighter.cooldowns.fill(0)
	fighter.cooldown_totals.fill(0)
	fighter.stages = target.stages.duplicate()
	_base_speeds[fighter] = _base_speeds.get(target, target.panel[5])
	_update_effective_speed(fighter)
	_sync_gas(false)
	_settle_oblivious_infatuation(fighter)
	_sync_tempo_after_ability_change(fighter, _stepping_swaps or frame_number <= 0)
	var active_side := fighters.find(fighter)
	if active_side >= 0:
		arena.screens[active_side].set_fighter(fighter)
	fighter.refresh_pose(frame_number)
	_burst(fighter.position, Color("#f3ceff"), "ring", Vector2.RIGHT, 24, 60.0)
	_show_feedback(fighter, "变身为 " + str(target.species.name), Color("#f3ceff"))
	if active_side >= 0:
		_register_entry_scout(fighter, fighters[1 - active_side])
		_flush_pending_scouts()


func _update_effective_speed(fighter: Fighter) -> void:
	var stage: int = fighter.stages.speed
	if not _base_speeds.has(fighter):
		_base_speeds[fighter] = fighter.panel[5]
	var speed := _stat_at_stage(_base_speeds[fighter], stage)
	fighter.panel[5] = Abilities.modify_speed(fighter.ability_id, speed, _holder_weather(fighter))
	if fighter.ability_id == 95 and fighter.major != "":
		fighter.panel[5] = floori(speed * 1.5)
	elif fighter.ability_id == 84 and fighter.unburden_active:
		fighter.panel[5] = speed * 2
	if fighter.slow_start_applied:
		fighter.panel[5] = Tempo.half_stat(fighter.panel[5])
	if fighter.major == "麻痹" and fighter.ability_id != 95:
		fighter.panel[5] = maxi(1,floori(fighter.panel[5] * 0.5))
	var item_speed := HeldItems.speed_multiplier(fighter) * fighter.terrain_speed
	if not is_equal_approx(item_speed, 1.0):
		fighter.panel[5] = maxi(1, floori(float(fighter.panel[5]) * item_speed))
	var wind_side:=fighters.find(fighter)
	if wind_side>=0 and _tailwind_until[wind_side]>frame_number:
		fighter.panel[5]*=2
	fighter.refresh_speed()


func _clear_tempo_state(fighter: Fighter) -> void:
	fighter.truant_until = -1
	_clear_slow_start(fighter)


func _begin_slow_start(fighter: Fighter, start_frame: int) -> void:
	fighter.slow_start_epoch = start_frame
	fighter.slow_start_applied = false
	fighter.slow_start_started_notice = false
	fighter.slow_start_end_notified = false


func _clear_slow_start(fighter: Fighter) -> void:
	var was_applied := fighter.slow_start_applied
	fighter.slow_start_epoch = -1
	fighter.slow_start_applied = false
	fighter.slow_start_started_notice = false
	fighter.slow_start_end_notified = false
	if was_applied:
		_update_effective_speed(fighter)


func _sync_slow_start(fighter: Fighter, announce := true) -> void:
	if fighter.hp <= 0 or fighter.native_ability != Tempo.SLOW_START_ABILITY:
		_clear_slow_start(fighter)
		return
	var epoch := int(fighter.slow_start_epoch)
	if epoch < 0:
		return
	var until := epoch + Tempo.SLOW_START_FRAMES
	var should_apply: bool = frame_number < until and fighter.ability_id == Tempo.SLOW_START_ABILITY
	if should_apply != fighter.slow_start_applied:
		fighter.slow_start_applied = should_apply
		_update_effective_speed(fighter)
	if not announce:
		return
	if should_apply and not fighter.slow_start_started_notice:
		fighter.slow_start_started_notice = true
		_show_feedback(fighter, "慢启动  物攻与速度减半", Color("#ffe091"))
	if frame_number == until and not fighter.slow_start_end_notified:
		fighter.slow_start_end_notified = true
		if fighter.ability_id == Tempo.SLOW_START_ABILITY and fighter.slow_start_started_notice:
			_show_feedback(fighter, "慢启动  效果结束", Color("#bfe9ff"))


func _sync_tempo_after_ability_change(fighter: Fighter, defer_start := false) -> void:
	if fighter.native_ability != Tempo.TRUANT_ABILITY:
		fighter.truant_until = -1
	if fighter.native_ability != Tempo.SLOW_START_ABILITY:
		_clear_slow_start(fighter)
		return
	var side := fighters.find(fighter)
	if fighter.slow_start_epoch < 0 and not defer_start and frame_number > 0 \
			and side >= 0 and not _absent(side):
		_begin_slow_start(fighter, frame_number)
	if fighter.slow_start_epoch >= 0:
		_sync_slow_start(fighter, true)


func _tick_tempo_abilities() -> void:
	for side in fighters.size():
		var fighter := fighters[side]
		if fighter.hp <= 0:
			_clear_tempo_state(fighter)
			continue
		if fighter.native_ability != Tempo.TRUANT_ABILITY:
			fighter.truant_until = -1
		if fighter.native_ability != Tempo.SLOW_START_ABILITY:
			_clear_slow_start(fighter)
			continue
		if fighter.slow_start_epoch < 0:
			if _absent(side):
				continue
			_begin_slow_start(fighter, frame_number)
		_sync_slow_start(fighter, true)


static func _stat_at_stage(base: int, stage: int) -> int:
	return maxi(1, floori(float(base) * (2.0 + stage) / 2.0 if stage >= 0
		else float(base) * 2.0 / (2.0 - stage)))


func _resolve_hit_attack(attack_holder: Fighter, attack_stat: String, move: Dictionary, source: Fighter,
		target: Fighter, defense_id: int, physical: bool, source_hp: int, crit: bool) -> float:
	var attack := float(attack_holder.effective_attack(attack_stat, defense_id == 109, crit))
	if not physical and ((source.ability_id == 94 and _holder_weather(source) == "sun") or (
			source.ability_id in [57,58] and _has_plus_partner(source))):
		attack = floorf(attack * 1.5)
	attack = Abilities.modify_attack(attack_holder.ability_id, move.type, attack,
		attack_holder.hp if attack_holder == target else source_hp,
		attack_holder.panel[0] if attack_holder == target else source.panel[0])
	var halved: bool = not move.get("struggle", false) and (
		(move.type == "fire" and defense_id in [47,85]) or
		(move.type == "ice" and defense_id == 47))
	if halved:
		attack = maxf(1.0, floorf(attack * 0.5))
	return attack * terrain.stat_factor(attack_holder,attack_stat,attack_holder.ability_id)


func _resolve_hit_defense(target: Fighter, defense_stat: String, source: Fighter, defense_id: int,
		reads_physical_defense: bool, crit: bool, ignore_stages := false) -> float:
	var defense := float(target.staged_stat(defense_stat, source.ability_id == 109 or ignore_stages,
		defense_id != target.ability_id, crit))
	if not _active_weather().is_empty():
		defense *= weather.defense_multiplier(target.battle_types, reads_physical_defense)
	return defense * terrain.stat_factor(target,defense_stat,defense_id)


static func _move_power(source: Fighter, target: Fighter, move: Dictionary, source_hp: int) -> float:
	if int(move.get("official_move_id", 0)) == 484 or move.get("weight_ratio_power", false):
		var user_weight := PokemonWeights.effective_weight_units(source)
		var target_weight := PokemonWeights.effective_weight_units(target)
		return _weight_ratio_slam_power(user_weight, target_weight)
	if move.get("low_kick_power", false):
		var units := PokemonWeights.effective_weight_units(target)
		if units <= 100:
			return 20.0
		if units <= 250:
			return 40.0
		if units <= 500:
			return 60.0
		if units <= 1000:
			return 80.0
		if units <= 2000:
			return 100.0
		return 120.0
	if move.get("gyro_ball_power", false):
		var ratio := float(target.panel[5]) / maxf(1.0, float(source.panel[5]))
		return clampf(floorf(25.0 * ratio) + 1.0, 1.0, 150.0)
	if move.get("electro_ball_power", false):
		var user_speed := maxf(1.0, float(source.panel[5]))
		var target_speed := maxf(1.0, float(target.panel[5]))
		if user_speed >= target_speed * 4.0:
			return 150.0
		if user_speed >= target_speed * 3.0:
			return 120.0
		if user_speed >= target_speed * 2.0:
			return 80.0
		if user_speed > target_speed:
			return 60.0
		return 40.0
	if move.get("stored_power", false):
		var boost := 0
		for stat_key: String in ["attack", "defense", "special_attack", "special_defense", "speed", "accuracy", "evasion"]:
			boost += maxi(0, int(source.stages.get(stat_key, 0)))
		return minf(860.0, 20.0 + 20.0 * float(boost))
	if move.get("crush_grip_power", false):
		return maxf(1.0, floorf(120.0 * float(target.hp) / maxf(1.0, float(target.panel[0]))))
	if move.get("flail_power", false):
		var step := floori(48.0 * source_hp / source.panel[0])
		for band: Vector2i in [Vector2i(2, 200), Vector2i(5, 150), Vector2i(10, 100),
				Vector2i(17, 80), Vector2i(33, 40)]:
			if step < band.x:
				return float(band.y)
		return 20.0
	var base := float(move.get("power", 0))
	if move.get("hex_status_power",false) and not target.major.is_empty():
		return base * 2.0
	if move.get("brine_power", false) and target.hp * 2 <= target.panel[0]:
		return base * 2.0
	return base


static func _weight_ratio_slam_power(user_weight_units: int, target_weight_units: int) -> float:
	if user_weight_units <= 0 or target_weight_units <= 0:
		return 0.0
	if user_weight_units >= target_weight_units * 5:
		return 120.0
	if user_weight_units >= target_weight_units * 4:
		return 100.0
	if user_weight_units >= target_weight_units * 3:
		return 80.0
	if user_weight_units >= target_weight_units * 2:
		return 60.0
	return 40.0


func _ensure_held_item_hit_ids(hit: Dictionary) -> void:
	var cast: Dictionary = hit.get("cast", {})
	if int(cast.get("held_item_cast_id", 0)) <= 0:
		_held_item_event_serial += 1
		cast["held_item_cast_id"] = _held_item_event_serial
		hit["cast"] = cast
	_held_item_event_serial += 1
	hit["held_item_hit_id"] = _held_item_event_serial
	cast["latest_hit_id"] = _held_item_event_serial


func _held_item_event(holder: Fighter, source: Fighter, target: Fighter, hit: Dictionary,
		move: Dictionary, effectiveness: float, substitute_hit: bool, hp_before: int,
		hp_loss: int, cause: String, direct := true, is_real_hit := true) -> Dictionary:
	var cast: Dictionary = hit.get("cast", {})
	var holder_side := _party_side_of(holder)
	var opposing_fighter: Fighter = fighters[1 - holder_side] if holder_side >= 0 and fighters.size() > 1 else null
	return {
		"holder": holder, "source": source, "target": target,
		"frame_number": frame_number,
		"holder_side": holder_side, "holder_party_slot": _party_slot_of(holder),
		"source_side": _party_side_of(source),
		"source_party_slot": _party_slot_of(source),
		"target_side": _party_side_of(target),
		"target_party_slot": _party_slot_of(target),
		"opponent_ability_id": opposing_fighter.ability_id if opposing_fighter != null else -1,
		"opponent_hp": opposing_fighter.hp if opposing_fighter != null else 0,
		"opponent_active": opposing_fighter != null and opposing_fighter.hp > 0 and not _absent(1 - holder_side),
		"cast_id": int(cast.get("held_item_cast_id", cast.get("cast_id", 0))),
		"hit_id": int(hit.get("held_item_hit_id", hit.get("hit_id", 0))),
		"move": move, "move_id": int(move.get("official_move_id", 0)),
		"move_name": String(move.get("name", "")),
		"type": String(move.get("type", "")), "category": String(move.get("category", "")),
		"move_type": String(move.get("type", "")), "move_category": String(move.get("category", "")),
		"effectiveness": effectiveness,
		"substitute_hit": substitute_hit,
		"damage_destination": "substitute" if substitute_hit else ("body" if hp_loss > 0 and is_real_hit else "none"),
		"hp_before": hp_before,
		"hp_loss": hp_loss, "hp_after": maxi(0, hp_before - hp_loss),
		"cause": cause, "direct": direct, "is_real_hit": is_real_hit,
		"committed": false,
		"triggered_item_id": "",
		"holder_item_id": HeldItems.normalize_id(holder.held_item) if holder != null else "",
		"holder_effective_item_id": HeldItems.effective_id(holder) if holder != null else "",
		"source_item_id": HeldItems.normalize_id(source.held_item) if source != null else "",
		"source_effective_item_id": HeldItems.effective_id(source) if source != null else "",
	}


func _record_held_item_event(event: Dictionary) -> void:
	var holder: Fighter = event.get("holder")
	var source: Fighter = event.get("source")
	var target: Fighter = event.get("target")
	var holder_item := String(event.get("holder_item_id",
		HeldItems.normalize_id(holder.held_item) if holder != null else ""))
	var source_item := String(event.get("source_item_id",
		HeldItems.normalize_id(source.held_item) if source != null else ""))
	if holder_item.is_empty() and source_item.is_empty() and String(event.get("triggered_item_id", "")).is_empty():
		return
	var copy := event.duplicate()
	if not copy.has("frame_number"):
		copy["frame_number"] = frame_number
	copy["committed"] = true
	if not copy.has("holder_side"):
		copy["holder_side"] = _party_side_of(holder)
	if not copy.has("source_side"):
		copy["source_side"] = _party_side_of(source)
	if not copy.has("target_side"):
		copy["target_side"] = _party_side_of(target)
	if not copy.has("holder_party_slot"):
		copy["holder_party_slot"] = _party_slot_of(holder)
	if not copy.has("source_party_slot"):
		copy["source_party_slot"] = _party_slot_of(source)
	if not copy.has("target_party_slot"):
		copy["target_party_slot"] = _party_slot_of(target)
	if not copy.has("triggered_item_id"):
		copy["triggered_item_id"] = String(copy.get("effect", ""))
	held_item_event_log.append(copy)
	if held_item_event_log.size() > 512:
		held_item_event_log.pop_front()


func _log_held_item(holder: Fighter, source: Fighter, target: Fighter, move: Dictionary,
		cast: Dictionary, cause: String, extra: Dictionary = {}) -> Dictionary:
	var event := _held_item_event(holder, source, target, {"cast": cast, "hit_id":cast.get("latest_hit_id", 0)}, move, 1.0,
		false, holder.hp if holder != null else 0, 0, cause, false, false)
	event.merge(extra, true)
	if holder != null and not extra.has("holder_item_id"):
		event["holder_item_id"] = HeldItems.normalize_id(holder.held_item)
		event["holder_effective_item_id"] = HeldItems.effective_id(holder)
	if source != null:
		event["source_item_id"] = HeldItems.normalize_id(source.held_item)
		event["source_effective_item_id"] = HeldItems.effective_id(source)
	if event.get("holder_item_id", "") == "" and event.get("source_item_id", "") == "":
		var item_id := String(extra.get("triggered_item_id", ""))
		if item_id.is_empty():
			item_id = String(extra.get("item_id", ""))
		event["triggered_item_id"] = item_id
		if item_id.is_empty():
			return event
	_record_held_item_event(event)
	return event


func _party_for_side(side: int) -> Array[Fighter]:
	return player_party if side == 0 else enemy_party


func _party_side_of(fighter: Fighter) -> int:
	if fighter == null:
		return -1
	if player_party.has(fighter):
		return 0
	if enemy_party.has(fighter):
		return 1
	return fighters.find(fighter)


func _party_slot_of(fighter: Fighter) -> int:
	if fighter == null:
		return -1
	var side := fighters.find(fighter)
	if side == 0:
		return player_party_slot
	if side == 1:
		return enemy_party_slot
	var pslot := player_party.find(fighter)
	if pslot >= 0:
		return pslot
	return enemy_party.find(fighter)


func _holder_weather(fighter: Fighter) -> String:
	var current := _active_weather()
	if current in ["sun", "rain"] and HeldItems.blocks_utility_weather(fighter, current):
		return ""
	return current


func _clear_choice_lock(fighter: Fighter) -> void:
	fighter.choice_lock_slot = -1
	fighter.choice_lock_move = ""
	fighter.choice_lock_item = ""


func _choice_lock_active(fighter: Fighter) -> bool:
	if fighter == null or String(fighter.choice_lock_move).is_empty():
		return false
	var raw := HeldItems.normalize_id(fighter.held_item)
	if raw.is_empty() or raw != String(fighter.choice_lock_item):
		_clear_choice_lock(fighter)
		return false
	if HeldItems.effective_id(fighter).is_empty():
		return false
	var still_known := false
	for slot in range(fighter.moves.size()):
		if String(fighter.moves[slot].get("name", "")) == String(fighter.choice_lock_move):
			still_known = true
			break
	if not still_known:
		_clear_choice_lock(fighter)
		return false
	return true


func _assault_vest_active(fighter: Fighter) -> bool:
	return fighter != null and HeldItems.effect(fighter) == "assault_vest"


func _slot_item_usable(fighter: Fighter, slot: int) -> bool:
	if slot < 0 or slot >= fighter.moves.size() or not fighter.has_pp(slot):
		return false
	var move := fighter.equipped_move(slot)
	if not _kinetic.available(self,fighter,move):return false
	if not _frenzy.move_allowed(fighter,move):return false
	if _assault_vest_active(fighter) and String(move.get("category", "")) == "status":
		return false
	if _choice_lock_active(fighter) and String(move.get("name", "")) != String(fighter.choice_lock_move):
		return false
	return true


func _has_legal_item_move(fighter: Fighter) -> bool:
	for slot in range(fighter.moves.size()):
		if _slot_item_usable(fighter, slot) and Status.blocked(fighter, fighter.equipped_move(slot)) == "":
			return true
	return false


func _needs_struggle_for(fighter: Fighter) -> bool:
	if fighter.needs_struggle():
		return true
	if not (_assault_vest_active(fighter) or _choice_lock_active(fighter)):
		return false
	if _has_legal_item_move(fighter):
		return false
	# Only an item restriction may open the Struggle fallback. If no move is
	# usable even without the item (all PP gone under other rules), stay blocked.
	for slot in range(fighter.moves.size()):
		if fighter.has_pp(slot) and _kinetic.available(self,fighter,fighter.equipped_move(slot)) and Status.blocked(fighter, fighter.equipped_move(slot)) == "":
			return true
	return false


func _set_choice_lock(fighter: Fighter, slot: int, move: Dictionary) -> void:
	if move.get("struggle", false):
		return
	if bool(HeldItems.params(fighter).get("locks_move", false)) and not HeldItems.effective_id(fighter).is_empty():
		fighter.choice_lock_slot = slot
		fighter.choice_lock_move = String(move.get("name", ""))
		fighter.choice_lock_item = HeldItems.normalize_id(fighter.held_item)


func _refresh_item_holder(fighter: Fighter) -> void:
	if fighter == null:
		return
	var side := fighters.find(fighter)
	if side >= 0 and side < arena.screens.size():
		arena.screens[side].set_fighter(fighter)
	if hud != null:
		hud.queue_redraw()


func _clear_item_runtime_state(fighter: Fighter, old_item_id := "") -> void:
	if fighter == null:
		return
	var id := HeldItems.normalize_id(old_item_id)
	if id.is_empty():
		id = HeldItems.normalize_id(fighter.held_item)
	var effect := String(HeldItems.entry(id).get("effect", ""))
	if effect in ["choice_band", "choice_scarf", "choice_specs"]:
		_clear_choice_lock(fighter)
	if effect == "metronome_item":
		fighter.metronome_slot = -1
		fighter.metronome_tier = 0
		fighter.metronome_move = ""
		fighter.metronome_cast_open = false
		fighter.metronome_open_cast_id = 0
	fighter.item_clock = 0
	fighter.orb_first_done = false
	fighter.item_block_reason = ""
	fighter.balloon_popped = false


func _give_held_item(fighter: Fighter, id_or_name: Variant, _context: Dictionary = {}) -> void:
	if fighter == null:
		return
	var canonical := HeldItems.canonical_name(id_or_name)
	fighter.held_item = canonical
	fighter.balloon_popped = false
	fighter.item_clock = 0
	fighter.orb_first_done = false
	fighter.item_block_reason = ""
	_clear_choice_lock(fighter)
	fighter.metronome_slot = -1
	fighter.metronome_tier = 0
	fighter.metronome_move = ""
	fighter.metronome_cast_open = false
	fighter.metronome_open_cast_id = 0
	if HeldItems.grounds_holder(fighter) and fighter.flight_active():
		fighter.begin_descent(frame_number)
	if fighter.ability_id == 84 and fighter.unburden_active:
		fighter.unburden_active = false
		_update_effective_speed(fighter)
		_announce_passive(fighter)
	else:
		_update_effective_speed(fighter)
	_refresh_item_holder(fighter)


func _offensive_item_factor(attack_holder: Fighter, attack_stat: String) -> float:
	var factor := _held_stat_multiplier(attack_holder, attack_stat)
	var attack_item := HeldItems.entry(HeldItems.effective_id(attack_holder))
	if String(attack_item.get("effect", "")) == "species_restricted_stats":
		var attack_eligibility: Dictionary = HeldItemRules.species_eligible(attack_holder, attack_item)
		var attack_params: Dictionary = attack_item.get("params", {})
		if attack_eligibility.get("eligible", false) and (
				attack_stat in attack_params.get("stats", ["attack", "special_attack"])):
			factor *= float(attack_params.get("multiplier", 1.0))
	return factor


func _held_stat_multiplier(fighter: Fighter, stat: String) -> float:
	if fighter == null:
		return 1.0
	var info := HeldItems.effective_info(fighter)
	var effect := String(info.get("effect", ""))
	if effect not in ["choice_band", "choice_specs", "assault_vest"]:
		return 1.0
	var p: Dictionary = info.get("params", {})
	if String(p.get("stat", "")) == stat:
		return float(p.get("multiplier", 1.0))
	return 1.0


func _begin_windup_timing(fighter: Fighter, windup: float, minimum: int, move: Dictionary,
		status_style: String, sky: bool, stored: bool) -> int:
	var frames := windup * 60.0
	var eligible: bool = windup > 0.0 and status_style.is_empty() and not sky and not stored \
		and not bool(move.get("locked_dash", false)) and not move.has("slam_leap") and not move.has("seven_lunge")
	var item_effect := HeldItems.effect(fighter)
	if eligible and item_effect == "quick_claw":
		var params := HeldItems.params(fighter)
		var chance := float(params.get("chance", 0.2))
		if hit_rng.randf() < chance:
			var amount := float(params.get("reduction", 0.35))
			var cap := int(params.get("max_frames", 12))
			fighter.windup_item_notice = "先制之爪"
			fighter.windup_item_until = frame_number + 48
			_show_feedback(fighter, "先制之爪  先手", Color("#ffe07a"))
			_log_held_item(fighter, fighter, fighter, move, fighter.pending_cast, "quick_claw_trigger",
				{"triggered_item_id": "quick_claw", "holder_item_id": "quickclaw", "committed": true})
			return fighter.windup_timer.start_timed(frames, fighter.windup_multiplier, minimum, "quick_claw", amount, cap)
		return fighter.windup_timer.start(frames, fighter.windup_multiplier, minimum)
	if eligible and item_effect == "lagging_tail":
		var params := HeldItems.params(fighter)
		return fighter.windup_timer.start_timed(frames, fighter.windup_multiplier, minimum, "lagging",
			float(params.get("increase", 0.25)), int(params.get("max_frames", 12)))
	if eligible and item_effect == "custap_berry":
		var params := HeldItems.params(fighter)
		var threshold := float(params.get("threshold", 0.25))
		if fighter.ability_id == 82:
			threshold = float(params.get("gluttony_threshold", 0.5))
		if float(fighter.hp) / float(fighter.panel[0]) <= threshold + 0.00001:
			var amount := float(params.get("reduction", 0.5))
			var cap := int(params.get("max_frames", 18))
			var original := frames * fighter.windup_multiplier
			var adjusted := maxf(original - minf(original * amount, float(cap)), minf(original, 6.0))
			if maxi(minimum, ceili(adjusted - 1e-9)) < maxi(minimum, ceili(original - 1e-9)):
				var consumed := _consume_held_item(fighter, "custap_berry")
				if not consumed.is_empty():
					fighter.windup_item_notice = "释陀果"
					fighter.windup_item_until = frame_number + 48
					_show_feedback(fighter, "释陀果  先手", Color("#ffd0e0"))
					_log_held_item(fighter, fighter, fighter, move, fighter.pending_cast, "custap_berry_trigger",
						{"triggered_item_id": "custap_berry", "holder_item_id": "custapberry", "committed": true})
					return fighter.windup_timer.start_timed(frames, fighter.windup_multiplier, minimum, "custap", amount, cap)
	return fighter.windup_timer.start(frames, fighter.windup_multiplier, minimum)


func _try_leppa_berry(fighter: Fighter, used_slot: int, move: Dictionary, cast: Dictionary) -> void:
	if fighter == null or HeldItems.effect(fighter) != "leppa_berry":
		return
	var target_slot := -1
	if used_slot >= 0 and used_slot < fighter.pp_left.size() and int(fighter.pp_left[used_slot]) <= 0:
		target_slot = used_slot
	else:
		for slot in range(fighter.pp_left.size()):
			if int(fighter.pp_left[slot]) <= 0:
				target_slot = slot
				break
	if target_slot < 0 or target_slot >= fighter.pp_max.size():
		return
	var before := int(fighter.pp_left[target_slot])
	var restore := mini(10, int(fighter.pp_max[target_slot]) - before)
	if restore <= 0:
		return
	var consumed := _consume_held_item(fighter, "leppa_berry")
	if consumed.is_empty():
		return
	fighter.pp_left[target_slot] = before + restore
	_show_feedback(fighter, "苹野果  PP +%d" % restore, Color("#ffe4a6"))
	_log_held_item(fighter, fighter, fighter, move, cast, "leppa_berry_restore",
		{"triggered_item_id": "leppa_berry", "holder_item_id": "leppaberry", "slot": target_slot,
		"pp_before": before, "pp_after": int(fighter.pp_left[target_slot]), "committed": true})


func _maybe_pop_air_balloon(target: Fighter, source: Fighter, move: Dictionary, hit: Dictionary) -> void:
	if target == null or HeldItems.normalize_id(target.held_item) != "airballoon":
		return
	var consumed := _consume_held_item(target, "air_balloon",
		{"lifecycle_kind": ItemAbilityRules.KIND_BREAK, "cause": "air_balloon_break"})
	if consumed.is_empty():
		return
	target.balloon_popped = true
	_show_feedback(target, "气球破裂", Color("#d9ecff"))
	_log_held_item(target, source, target, move, hit.get("cast", {}), "air_balloon_break",
		{"triggered_item_id": "air_balloon", "holder_item_id": "airballoon",
		"hp_before": target.hp, "hp_after": target.hp, "committed": true})


func _apply_life_orb_cost(source: Fighter, target: Fighter, hit: Dictionary, move: Dictionary) -> void:
	if source == null or source.hp <= 0 or hit.get("cast", {}).get("release_effect", HeldItems.effect(source)) != "life_orb":
		return
	var cast: Dictionary = hit.get("cast", {})
	if bool(cast.get("life_orb_paid", false)):
		return
	cast["life_orb_paid"] = true
	var amount := maxi(1, floori(float(source.panel[0]) / 10.0))
	_damage_held_item(source, amount, move, cast, "life_orb_recoil", "lifeorb")


func _apply_shell_bell(source: Fighter, target: Fighter, hit: Dictionary, move: Dictionary, hp_lost: int) -> void:
	if hp_lost <= 0 or source == null or hit.get("cast", {}).get("release_effect", HeldItems.effect(source)) != "shell_bell":
		return
	var cast: Dictionary = hit.get("cast", {})
	var total := int(cast.get("shellbell_damage", 0)) + hp_lost
	cast["shellbell_damage"] = total
	var entitlement := maxi(1, floori(float(total) / 8.0))
	var paid := int(cast.get("shellbell_paid", 0))
	if entitlement <= paid:
		return
	var diff := entitlement - paid
	cast["shellbell_paid"] = entitlement
	if source.hp <= 0 or source.effects.has("回复封锁"):
		_log_held_item(source, source, target, move, cast, "shell_bell_blocked",
			{"triggered_item_id": "shell_bell", "holder_item_id": "shellbell", "heal": 0,
			"entitlement": entitlement, "paid": paid})
		return
	_heal_held_item(source, diff, move, cast, "shell_bell_heal", "shellbell")


func _apply_enigma_berry(target: Fighter, source: Fighter, move: Dictionary, hit: Dictionary, super_effective: bool) -> void:
	if not super_effective or target == null or target.hp <= 0 or String(move.get("category", "")) == "status":
		return
	if HeldItems.effect(target) != "enigma_berry" or not _held_item_block_reason(target).is_empty():
		return
	var cast: Dictionary = hit.get("cast", {})
	if target.effects.has("回复封锁"):
		_log_held_item(target, source, target, move, cast, "enigma_berry_blocked",
			{"triggered_item_id": "enigma_berry", "holder_item_id": "enigmaberry",
			"blocked_reason": "回复封锁", "committed": true})
		return
	var consumed := _consume_held_item(target, "enigma_berry")
	if consumed.is_empty():
		return
	var amount := maxi(1, floori(float(target.panel[0]) * 0.25))
	_heal_held_item(target, amount, move, cast, "enigma_berry_heal", "enigmaberry")


func _apply_retaliate_berries(target: Fighter, source: Fighter, move: Dictionary, hit: Dictionary) -> void:
	if target == null or source == null:
		return
	var info := HeldItems.effective_info(target)
	if String(info.get("effect", "")) != "retaliate_berry":
		return
	var params: Dictionary = info.get("params", {})
	if String(params.get("category", "")) != String(move.get("category", "")):
		return
	if not _held_item_block_reason(target).is_empty():
		return
	var item_id := String(info.get("id", ""))
	var consumed := _consume_held_item(target, "retaliate_berry")
	if consumed.is_empty():
		return
	var amount := maxi(1, floori(float(source.panel[0]) * float(params.get("fraction", 0.125))))
	var cast: Dictionary = hit.get("cast", {})
	var cause := "jaboca_berry_recoil" if item_id == "jabocaberry" else "rowap_berry_recoil"
	_show_feedback(target, String(consumed.get("name", "反击果")) + "  反击", Color("#ffd0d0"))
	_log_held_item(target, source, target, move, cast, cause + "_trigger",
		{"triggered_item_id": item_id, "holder_item_id": item_id, "recoil_target": source, "committed": true})
	_damage_held_item(source, amount, move, cast, cause, item_id)


func _transfer_held_item(from: Fighter, to: Fighter, context: Dictionary = {}) -> Dictionary:
	var result := {"ok": false, "reason": "", "item_id": "", "event_id": 0}
	if from == null or to == null or not is_instance_valid(from) or not is_instance_valid(to):
		result.reason = "invalid_holder"
		return result
	if from == to:
		result.reason = "same_holder"
		return result
	var item_id := HeldItems.normalize_id(from.held_item)
	result.item_id = item_id
	if item_id.is_empty():
		result.reason = "no_item"
		return result
	var block := ItemAbilityRules.transfer_block_reason(from, to, item_id, context)
	if not block.is_empty():
		result.reason = block
		return result
	var move: Dictionary = context.get("move", {})
	var cast: Dictionary = context.get("cast", {})
	var cause := String(context.get("cause", "item_transfer"))
	var kind := String(context.get("kind", ItemAbilityRules.KIND_TRANSFER))
	# Commit both holder changes before refreshing panels or notifying, so a
	# mid-transfer empty slot can never trigger recursive gift checks.
	from.held_item = ""
	_clear_item_runtime_state(from, item_id)
	if from.ability_id == 84 and not from.unburden_active:
		from.unburden_active = true
		_update_effective_speed(from)
		_announce_passive(from)
	else:
		_update_effective_speed(from)
	_refresh_item_holder(from)
	_give_held_item(to, item_id, context)
	_refresh_item_holder(to)
	var window := _current_item_window()
	var ability_id := int(context.get("ability_id", 0))
	var lifecycle := item_ability_rules.record_transfer(kind, from, to, item_id, frame_number, window,
		cause, ability_id, {"cast_id": int(cast.get("held_item_cast_id", cast.get("cast_id", 0))),
		"move_name": String(move.get("name", ""))})
	result.ok = true
	result.reason = ""
	result.event_id = int(lifecycle.get("event_id", 0))
	_log_held_item(to, from, from, move, cast, cause, {
		"triggered_item_id": item_id, "item_id": item_id, "holder_item_id": item_id,
		"from": from, "to": to, "previous_holder": from, "new_holder": to,
		"before_from_item_id": item_id, "before_to_item_id": "",
		"after_from_item_id": "", "after_to_item_id": item_id,
		"item_event_id": int(lifecycle.get("event_id", 0)), "window": window,
		"ability_id": ability_id, "ability_name": Abilities.label_for(ability_id),
		"result": "success", "reason": cause, "committed": true,
	})
	return result


func _transfer_sticky_barb(old_holder: Fighter, new_holder: Fighter, move: Dictionary, cast: Dictionary) -> void:
	var transferred := _transfer_held_item(old_holder, new_holder, {
		"kind": ItemAbilityRules.KIND_TRANSFER, "cause": "sticky_barb_transfer",
		"bypass_sticky_hold": true, "move": move, "cast": cast,
	})
	if bool(transferred.get("ok", false)):
		_show_feedback(new_holder, "附着针  转移", Color("#f2c7ff"))


func _metronome_begin(fighter: Fighter, move: Dictionary, slot: int, cast: Dictionary) -> void:
	if fighter == null or not HeldItems.has_effect(fighter, "metronome_item"):
		return
	var same := String(fighter.metronome_move) == String(move.get("name", "")) and fighter.metronome_slot == slot
	var tier := 0
	if same and not fighter.metronome_cast_open:
		tier = clampi(fighter.metronome_tier, 0, 5)
	var tiers: Array = HeldItems.params(fighter).get("tiers", [1.0, 1.2, 1.4, 1.6, 1.8, 2.0])
	cast["metronome_tier"] = tier
	cast["metronome_multiplier"] = float(tiers[clampi(tier, 0, tiers.size() - 1)]) if not tiers.is_empty() else 1.0
	cast["metronome_slot"] = slot
	cast["metronome_move"] = String(move.get("name", ""))
	cast["metronome_credited"] = false
	cast["metronome_owner"] = fighter
	var open_id := int(cast.get("held_item_cast_id", 0))
	if open_id <= 0:
		_held_item_event_serial += 1
		open_id = _held_item_event_serial
		cast["held_item_cast_id"] = open_id
	cast["metronome_cast_id"] = open_id
	fighter.metronome_slot = slot
	fighter.metronome_move = String(move.get("name", ""))
	fighter.metronome_tier = tier
	fighter.metronome_cast_open = true
	fighter.metronome_open_cast_id = open_id


func _metronome_cast_failed(fighter: Fighter, cast: Dictionary) -> void:
	if fighter == null or not HeldItems.has_effect(fighter, "metronome_item"):
		return
	if not fighter.metronome_cast_open or int(cast.get("metronome_cast_id", 0)) != int(fighter.metronome_open_cast_id):
		return
	if bool(cast.get("metronome_credited", false)):
		return
	# The whole cast missed / produced no effect: break the chain immediately.
	fighter.metronome_cast_open = false
	fighter.metronome_tier = 0


func _metronome_credit(fighter: Fighter, cast: Dictionary) -> void:
	if fighter == null or cast.is_empty():
		return
	if not HeldItems.has_effect(fighter, "metronome_item"):
		return
	if bool(cast.get("metronome_credited", false)):
		return
	if not is_same(cast.get("metronome_owner"), fighter):
		return
	if not fighter.metronome_cast_open or int(cast.get("metronome_cast_id", 0)) != int(fighter.metronome_open_cast_id):
		return
	cast["metronome_credited"] = true
	fighter.metronome_tier = mini(5, int(cast.get("metronome_tier", 0)) + 1)
	fighter.metronome_cast_open = false


func _metronome_multiplier(fighter: Fighter, cast: Dictionary) -> float:
	if cast.is_empty() or not cast.has("metronome_tier"):
		return 1.0
	if cast.has("metronome_multiplier"):
		return float(cast.get("metronome_multiplier", 1.0))
	if fighter == null or not HeldItems.has_effect(fighter, "metronome_item"):
		return 1.0
	var tiers: Array = HeldItems.params(fighter).get("tiers", [1.0, 1.2, 1.4, 1.6, 1.8, 2.0])
	if tiers.is_empty():
		return 1.0
	return float(tiers[clampi(int(cast.get("metronome_tier", 0)), 0, tiers.size() - 1)])

# 在所有碰撞与帧末效果提交后收尾，无命中也能清掉节拍器的连续成功记录。
func _finish_item_casts() -> void:
	for id in _item_casts.keys():
		var record: Dictionary = _item_casts[id]
		var cast: Dictionary = record.cast
		var source: Fighter = record.source
		var target: Fighter = record.target
		if target.hp <= 0 or _absent(fighters.find(target)):
			_note_cast_failure(cast, "target_lost")
		if result.is_empty() and (is_same(source.pending_cast, cast) or _cast_still_resolving(cast)):
			continue
		_item_casts.erase(id)
		_metronome_cast_failed(source, cast)
		var event := _held_item_event(source, source, record.target, {"cast":cast}, record.move,
			1.0, false, source.hp, 0, "cast_end", false, false)
		event["holder_item_id"] = record.item
		var reasons: Array = cast.get("item_failure_reasons", [])
		var fallback := "cancelled" if not cast.has("release_effect") else "no_effect"
		event["result"] = cast.get("item_result", reasons[0] if not reasons.is_empty() else fallback)
		event["failure_reasons"] = reasons.duplicate()
		_record_held_item_event(event)


# 同招各段可有不同失败原因。成功结果优先，失败列表只记录首次出现的顺序。
func _note_cast_failure(cast: Dictionary, reason: String) -> void:
	if not cast.has("held_item_cast_id") or cast.has("item_result"):
		return
	var reasons: Array = cast.get_or_add("item_failure_reasons", [])
	if reason not in reasons:
		reasons.append(reason)


func _cast_still_resolving(cast: Dictionary) -> bool:
	if cast.is_empty():
		return false
	for run in _outrage_runs.values():
		if is_same(run.get("cast"), cast):
			return true
	for source in _combos.keys():
		if is_same(_combos[source].get("cast"), cast):
			return true
	for shot in projectiles:
		if is_same(shot.get("cast"), cast):
			return true
	for wave in surf_waves:
		if is_same(wave.cast, cast):
			return true
	for clash in ranged_clashes:
		if is_same(clash.first.get("cast"), cast) or is_same(clash.second.get("cast"), cast):
			return true
	for wave in _status_waves:
		if is_same(wave.get("cast"), cast):
			return true
	for ring in _frenzy.rings:
		if is_same(ring.cast,cast):return true
	for field in _blast.fields:
		if is_same(field.cast,cast) and not field.damage_committed and not field.aborted:return true
	for shadow in _kinetic.shadows:
		if is_same(shadow.cast,cast):return true
	for wave in _vvs.waves:
		if is_same(wave.cast,cast) and wave.age < wave.frames and not wave.spent: return true
	for wave in _signature.waves:
		if is_same(wave.cast, cast) and wave.age < wave.frames:
			return true
	for spine in _stone_spines:
		if is_same(spine.get("cast"), cast):
			return true
	var cid := int(cast.get("held_item_cast_id", 0))
	if cid > 0:
		for marker in _pending_markers:
			if int(marker.get("cast_id", -1)) == cid:
				return true
	return false


func _discard_item_swap_requests_for(fighter: Fighter) -> void:
	if fighter == null:
		return
	for index in range(_item_swap_requests.size() - 1, -1, -1):
		var req: Dictionary = _item_swap_requests[index]
		if req.get("holder") == fighter or req.get("source") == fighter:
			_item_swap_requests.remove_at(index)
	fighter.item_swap_request = ""


func _queue_item_swap(kind: String, holder: Fighter, source: Fighter, cast: Dictionary,
		move: Dictionary = {}) -> void:
	if holder == null or holder.hp <= 0:
		return
	for req in _item_swap_requests:
		if String(req.get("kind", "")) == kind and req.get("holder") == holder:
			if kind == "eject_pack" or is_same(req.get("cast"), cast):
				return
	_item_swap_requests.append({"kind": kind, "holder": holder, "source": source,
		"cast": cast, "move": move, "frame": frame_number})
	holder.item_swap_request = kind


func _pending_item_swap_for(side: int) -> bool:
	for req in _item_swap_requests:
		var holder: Fighter = req.get("holder")
		if holder == null:
			continue
		var forced := holder
		if String(req.get("kind", "")) == "red_card":
			forced = req.get("source")
		if forced != null and fighters.find(forced) == side:
			return true
	return false


func _next_living_slot_cyclic(party: Array[Fighter], current_slot: int) -> int:
	if party.is_empty():
		return -1
	for step in range(1, party.size()):
		var slot := (current_slot + step) % party.size()
		if slot != current_slot and party[slot].hp > 0:
			return slot
	return -1


func _item_forced_switch_allowed(fighter: Fighter, swap_blocked := false) -> bool:
	if fighter == null or fighter.hp <= 0:
		return false
	if fighter.break_left > 0 or fighter.recharge_left > 0:
		return false
	if fighter.phantom_hidden or fighter.phantom_phase != &"" or fighter.pending_cast.get("sky_phase", &"") == &"charge":
		return false
	var side := fighters.find(fighter)
	if side < 0 or fighters[side] != fighter or _absent(side) or swap_blocked or not _trainer_entrance.swaps[side].is_empty():
		return false
	if is_showing_entrance():
		return false
	if fighter.effects.has("黑色目光") and HeldItems.effect(fighter) != "shed_shell":
		return false
	return true


func _resolve_item_swaps() -> void:
	var plans := _plan_item_swaps()
	_execute_item_swap_plans(plans)


func _execute_item_swap_plans(plans: Array[Dictionary]) -> void:
	for plan: Dictionary in plans:
		_begin_swap(int(plan.side), int(plan.pick), plan.away)


## Decides and consumes Red Card / Eject Button / Eject Pack and returns the
## forced-switch plans. Execution is separate so theft resolves after these
## items are consumed and before any forced leave actually begins.
func _plan_item_swaps(forced_sides: Array[bool] = [false, false]) -> Array[Dictionary]:
	# Clearing the entry deferral happens only after the swap animation ends.
	for side in 2:
		var f := fighters[side]
		if f.item_swap_deferred and _trainer_entrance.swaps[side].is_empty():
			f.item_swap_deferred = false
	if _item_swap_requests.is_empty():
		return []
	var requests := _item_swap_requests.duplicate()
	_item_swap_requests.clear()
	for side in 2:
		for member in _party_for_side(side):
			member.item_swap_request = ""
	var side_used: Array[bool] = [false, false]
	var swaps: Array[Dictionary] = []
	for kind in ["red_card", "eject_button", "eject_pack"]:
		for req in requests:
			if String(req.get("kind", "")) != kind:
				continue
			var holder: Fighter = req.get("holder")
			var source: Fighter = req.get("source")
			var cast: Dictionary = req.get("cast", {})
			if holder == null or not is_instance_valid(holder):
				continue
			if kind in ["red_card", "eject_button"] and not cast.is_empty() and _cast_still_resolving(cast):
				_item_swap_requests.append(req)
				continue
			if kind == "red_card":
				var holder_side := fighters.find(holder)
				var holder_blocked: bool = holder_side >= 0 and holder_side < forced_sides.size() and bool(forced_sides[holder_side])
				if holder_side < 0 or holder.hp <= 0 or _absent(holder_side) or holder_blocked or not _trainer_entrance.swaps[holder_side].is_empty():
					continue
				if HeldItems.effect(holder) != "red_card" or holder.held_item.is_empty():
					continue
				if source == null or not is_instance_valid(source):
					continue
				var atk_side := fighters.find(source)
				if atk_side < 0 or atk_side == holder_side or side_used[atk_side]:
					continue
				var atk_blocked: bool = atk_side < forced_sides.size() and bool(forced_sides[atk_side])
				if source.hp <= 0 or _absent(atk_side) or atk_blocked or not _trainer_entrance.swaps[atk_side].is_empty():
					continue
				if source.effects.has("扎根") or source.ability_id == 21:
					continue
				var party := _party_for_side(atk_side)
				var current_slot := party.find(source)
				var candidates: Array[int] = []
				for slot in range(party.size()):
					if party[slot] != source and party[slot].hp > 0:
						candidates.append(slot)
				if candidates.is_empty() or current_slot < 0:
					continue
				var pick: int = candidates[condition_rng.randi_range(0, candidates.size() - 1)]
				var consumed := _consume_held_item(holder, "red_card")
				if consumed.is_empty():
					continue
				var away := Vector2.ZERO
				if source.attack_direction.length_squared() > 0.001:
					away = source.attack_direction
				elif not holder.position.is_equal_approx(source.position):
					away = source.position.direction_to(holder.position)
				swaps.append({"side":atk_side, "pick":pick, "away":away,"red_card":true})
				if atk_side == 0:
					switch_left = maxi(SWITCH_COOLDOWN, switch_left)
				side_used[atk_side] = true
				_show_feedback(holder, "红牌  强制退场", Color("#ffb3b3"))
				_discard_item_swap_requests_for(source)
				_log_held_item(holder, source, source, req.get("move", {}), cast,
					"red_card_forced_switch", {"triggered_item_id": "red_card", "item_id": "redcard",
					"holder_item_id": "redcard", "hp_loss": 0, "committed": true})
			elif kind in ["eject_button", "eject_pack"]:
				var side := fighters.find(holder)
				if side < 0 or side_used[side] or fighters[side] != holder:
					continue
				if holder.item_swap_deferred and kind == "eject_pack":
					_item_swap_requests.append(req)
					continue
				var side_blocked: bool = side < forced_sides.size() and bool(forced_sides[side])
				if not _item_forced_switch_allowed(holder, side_blocked):
					continue
				var wanted := "eject_button" if kind == "eject_button" else "eject_pack"
				if HeldItems.effect(holder) != wanted:
					continue
				var party := _party_for_side(side)
				var current_slot := party.find(holder)
				if current_slot < 0:
					continue
				var pick := _next_living_slot_cyclic(party, current_slot)
				if pick < 0:
					continue
				var consumed := _consume_held_item(holder, wanted)
				if consumed.is_empty():
					continue
				var away := Vector2.ZERO
				if holder.facing.length_squared() > 0.001:
					away = -holder.facing
				swaps.append({"side":side, "pick":pick, "away":away})
				if side == 0:
					switch_left = maxi(SWITCH_COOLDOWN, switch_left)
				side_used[side] = true
				var label := "逃脱按键  自动换人" if kind == "eject_button" else "避难背包  自动换人"
				_show_feedback(holder, label, Color("#bfe9ff"))
				_discard_item_swap_requests_for(holder)
				_log_held_item(holder, source, holder, req.get("move", {}), cast,
					"eject_button_switch" if kind == "eject_button" else "eject_pack_switch",
					{"triggered_item_id": "ejectbutton" if kind == "eject_button" else "ejectpack",
					"item_id": "ejectbutton" if kind == "eject_button" else "ejectpack",
					"holder_item_id": "ejectbutton" if kind == "eject_button" else "ejectpack",
					"committed": true, "next_slot": pick})
	# 同帧两张红牌可以各自成立，两侧都选好后再改变在场状态。
	for req in _item_swap_requests:
		var h: Fighter = req.get("holder")
		if h != null and is_instance_valid(h):
			h.item_swap_request = String(req.get("kind", ""))
	# Clear deferred flags for entrants whose swap animation has finished.
	for side in 2:
		var f := fighters[side]
		if f.item_swap_deferred and _trainer_entrance.swaps[side].is_empty():
			f.item_swap_deferred = false
	return swaps


func _held_item_block_reason(fighter: Fighter) -> String:
	if not Abilities.item_effects_enabled(fighter.ability_id):
		return "笨拙"
	var side := fighters.find(fighter)
	if side >= 0:
		var opponent: Fighter = fighters[1 - side]
		if opponent.hp > 0 and not _absent(1 - side) and opponent.ability_id == 127:
			var held_info := HeldItems.entry(HeldItems.normalize_id(fighter.held_item))
			if String(held_info.get("category", "")) == "berry":
				return "紧张感"
	return ""


func _drain_heal_amount(fighter: Fighter, amount: int) -> int:
	if amount <= 0 or fighter.effects.has("回复封锁"):
		return amount
	var info := HeldItems.entry(HeldItems.effective_id(fighter))
	if String(info.get("effect", "")) != "drain_heal":
		return amount
	return maxi(1, floori(float(amount) * float(info.get("params", {}).get("multiplier", 1.3))))


func _item_consumption_context_supported() -> bool:
	return true


func _after_held_item_consumed(fighter: Fighter, item: Dictionary, context: Dictionary = {}) -> void:
	if item.is_empty():
		return
	fighter.item_block_reason = ""
	_show_feedback(fighter, "消耗了%s" % String(item.get("name", "携带道具")), Color("#ffe4a6"))
	_register_item_consumption(fighter, item, context)
	if fighter.ability_id == 84 and not fighter.unburden_active:
		fighter.unburden_active = true
		_update_effective_speed(fighter)
		_announce_passive(fighter)


func _current_item_window() -> int:
	if _item_event_window_override > 0:
		return _item_event_window_override
	return floori(float(maxi(frame_number, 1) - 1) / float(ItemAbilityRules.ROUND_FRAMES)) + 1


func _current_item_event_frame() -> int:
	return frame_number + 1 if _item_event_window_override > 0 else frame_number


func _register_item_consumption(fighter: Fighter, item: Dictionary, context: Dictionary = {}) -> void:
	var item_id := HeldItems.normalize_id(item.get("id", item.get("name", "")))
	if item_id.is_empty() or fighter == null:
		return
	var kind := String(context.get("lifecycle_kind", ItemAbilityRules.KIND_CONSUME))
	var cause := String(context.get("cause", item.get("effect", "consumed")))
	item_ability_rules.register_consumption(fighter, _party_side_of(fighter), _party_slot_of(fighter),
		item_id, _current_item_event_frame(), _current_item_window(), cause, kind)


func _consume_held_item(fighter: Fighter, effect: String, context: Dictionary = {}) -> Dictionary:
	# Unnerve only blocks berries; Klutz is enforced by HeldItems.effective_id.
	if fighter != null and not _held_item_block_reason(fighter).is_empty():
		return {}
	var consumed := HeldItems.consume(fighter, effect)
	if not consumed.is_empty():
		_after_held_item_consumed(fighter, consumed, context)
	return consumed


func _record_item_theft_fact(hit: Dictionary, source: Fighter, target: Fighter,
		move: Dictionary, hp_lost: int, actual_contact: bool) -> void:
	if source == null or target == null or source == target or hp_lost <= 0:
		return
	if String(move.get("category", "")) == "status":
		return
	var cast: Dictionary = hit.get("cast", {})
	var cast_id := int(cast.get("held_item_cast_id", 0))
	if cast_id <= 0:
		return
	var relevant := int(source.ability_id) in [ItemAbilityRules.MAGICIAN] \
		or int(target.ability_id) in [ItemAbilityRules.PICKPOCKET] \
		or int(source.native_ability) == ItemAbilityRules.MAGICIAN \
		or int(target.native_ability) == ItemAbilityRules.PICKPOCKET
	if not relevant:
		return
	item_ability_rules.record_cast_fact(cast_id, cast, source, target, move,
		_party_side_of(source), _party_side_of(target), hp_lost, actual_contact,
		HeldItems.normalize_id(source.held_item), HeldItems.normalize_id(target.held_item))


func _log_item_ability_blocked(owner: Fighter, stealer: Fighter, ability_id: int,
		move: Dictionary, cast: Dictionary, reason: String, item_id: String) -> void:
	var label := "magician_blocked" if ability_id == ItemAbilityRules.MAGICIAN else "pickpocket_blocked"
	var event := _held_item_event(owner, stealer, stealer, {"cast": cast}, move, 1.0,
		false, owner.hp if owner != null else 0, 0, label, true, false)
	event.merge({
		"triggered_item_id": item_id, "item_id": item_id, "holder_item_id": item_id,
		"ability_id": ability_id, "ability_name": Abilities.label_for(ability_id),
		"blocked_reason": reason, "result": "blocked", "window": _current_item_window(),
	}, true)
	_record_held_item_event(event)


func _attempt_item_theft(stealer: Fighter, owner: Fighter, ability_id: int,
		fact: Dictionary, move: Dictionary, cast: Dictionary) -> Dictionary:
	var outcome := {"ok": false, "reason": "", "item_id": ""}
	if stealer == null or owner == null or stealer == owner:
		outcome.reason = "invalid_holder"
		return outcome
	var item_id := HeldItems.normalize_id(owner.held_item)
	outcome.item_id = item_id
	if item_id.is_empty():
		outcome.reason = "no_item"
		return outcome
	if not ItemAbilityRules.is_empty_handed(stealer):
		outcome.reason = "occupied"
		return outcome
	var source: Fighter = fact.get("source") if ability_id == ItemAbilityRules.PICKPOCKET else stealer
	var context := {
		"kind": ItemAbilityRules.KIND_THEFT,
		"cause": "magician_steal" if ability_id == ItemAbilityRules.MAGICIAN else "pickpocket_steal",
		"ability_id": ability_id, "move": move, "cast": cast,
		"move_source": source,
		"move_source_ability": int(source.ability_id) if source != null else 0,
		"allow_mold_breaker": ability_id == ItemAbilityRules.MAGICIAN,
		"bypass_sticky_hold": false,
	}
	var reason := ItemAbilityRules.transfer_block_reason(owner, stealer, item_id, context)
	if not reason.is_empty():
		if reason == "sticky_hold":
			_show_feedback(owner, "黏着  道具未被夺走", Color("#d9c2ff"))
		_log_item_ability_blocked(owner, stealer, ability_id, move, cast, reason, item_id)
		outcome.reason = reason
		return outcome
	var transferred := _transfer_held_item(owner, stealer, context)
	if not bool(transferred.get("ok", false)):
		var failed_reason := String(transferred.get("reason", "transfer_failed"))
		_log_item_ability_blocked(owner, stealer, ability_id, move, cast, failed_reason, item_id)
		outcome.reason = failed_reason
		return outcome
	var label := "魔术师" if ability_id == ItemAbilityRules.MAGICIAN else "顺手牵羊"
	_show_feedback(stealer, "%s  夺得%s" % [label, HeldItems.canonical_name(item_id)], Color("#ffe4a6"))
	outcome.ok = true
	outcome.reason = ""
	return outcome


func _try_item_magician(fact: Dictionary, source: Fighter, target: Fighter,
		move: Dictionary, cast: Dictionary) -> bool:
	if not ItemAbilityRules.has_ability(source, ItemAbilityRules.MAGICIAN):
		return false
	if int(source.hp) <= 0 or not ItemAbilityRules.is_empty_handed(source):
		return false
	if ItemAbilityRules.magician_move_blocked(move, cast):
		return false
	var item_id := HeldItems.normalize_id(target.held_item)
	if item_id.is_empty():
		return false
	# The target's item must still be the item it held after this cast's hit.
	# An item consumed by the attack (or replaced by an unrelated new item)
	# cannot be taken retroactively.
	if String(fact.get("target_item_after", "")) != item_id:
		return false
	var outcome := _attempt_item_theft(source, target, ItemAbilityRules.MAGICIAN, fact, move, cast)
	if bool(outcome.get("ok", false)):
		fact["magician_stolen_item_id"] = item_id
		return true
	return false


func _try_item_pickpocket(fact: Dictionary, source: Fighter, target: Fighter,
		move: Dictionary, cast: Dictionary) -> bool:
	if not bool(fact.get("contact", false)) or int(fact.get("body_damage", 0)) <= 0:
		return false
	if int(target.hp) <= 0:
		return false
	if not ItemAbilityRules.has_ability(target, ItemAbilityRules.PICKPOCKET):
		return false
	if not ItemAbilityRules.is_empty_handed(target):
		return false
	var attacker_item := HeldItems.normalize_id(source.held_item)
	if attacker_item.is_empty():
		return false
	var snapshot := String(fact.get("source_item_after", ""))
	var magician_item := String(fact.get("magician_stolen_item_id", ""))
	if snapshot.is_empty():
		# The attacker was empty after the hit; only the item Magician just
		# took from this target in the same cast may be taken back.
		if magician_item.is_empty() or attacker_item != magician_item:
			return false
	elif attacker_item != snapshot:
		return false
	var outcome := _attempt_item_theft(target, source, ItemAbilityRules.PICKPOCKET, fact, move, cast)
	return bool(outcome.get("ok", false))


func _item_fighter_present(fighter: Fighter, side: int, presence: int) -> bool:
	if fighter == null or not is_instance_valid(fighter):
		return false
	if side < 0 or side >= fighters.size() or fighters[side] != fighter:
		return false
	if _absent(side):
		return false
	return int(fighter.item_presence_serial) == presence


func _item_cast_is_open(cast_id: int) -> bool:
	if not result.is_empty() or not _item_casts.has(cast_id):
		return false
	var record: Dictionary = _item_casts[cast_id]
	var source: Fighter = record.get("source")
	var cast: Dictionary = record.get("cast", {})
	if source == null or not is_instance_valid(source):
		return false
	return is_same(source.pending_cast, cast) or _cast_still_resolving(cast)


func _resolve_item_ability_fact(fact: Dictionary) -> Array[Fighter]:
	var recipients: Array[Fighter] = []
	if bool(fact.get("resolved", false)):
		return recipients
	var source: Fighter = fact.get("source")
	var target: Fighter = fact.get("target")
	var move: Dictionary = fact.get("move", {})
	var cast: Dictionary = fact.get("cast", {})
	if source == null or target == null or not is_instance_valid(source) or not is_instance_valid(target):
		fact["resolved"] = true
		fact["resolved_frame"] = frame_number
		return recipients
	var source_side := int(fact.get("source_side", -1))
	var target_side := int(fact.get("target_side", -1))
	var source_present := _item_fighter_present(source, source_side, int(fact.get("source_presence", 0)))
	var target_present := _item_fighter_present(target, target_side, int(fact.get("target_presence", 0)))
	# Magician resolves first, then Pickpocket reads the updated ownership.
	if not bool(fact.get("magician_done", false)):
		fact["magician_done"] = true
		if source_present and target_present and _try_item_magician(fact, source, target, move, cast):
			recipients.append(source)
	if not bool(fact.get("pickpocket_done", false)):
		fact["pickpocket_done"] = true
		if source_present and target_present and _try_item_pickpocket(fact, source, target, move, cast):
			recipients.append(target)
	fact["resolved"] = true
	fact["resolved_frame"] = frame_number
	return recipients


## Resolves pending theft facts for casts that finished this frame, or for any
## target/attacker already leaving/downed/forced out so replacements are never
## delayed and requests never migrate to a substitute. Returns recipients that
## need the immediate new-item check (done internally after all transfers).
func _resolve_item_ability_theft(forced_sides: Array[bool] = [false, false], force_all := false) -> void:
	var recipients: Array[Fighter] = []
	for fact: Dictionary in item_ability_rules.unresolved_facts():
		var cast_id := int(fact.get("cast_id", 0))
		var cast_open := false if force_all else _item_cast_is_open(cast_id)
		var source: Fighter = fact.get("source")
		var target: Fighter = fact.get("target")
		var source_side := int(fact.get("source_side", -1))
		var target_side := int(fact.get("target_side", -1))
		var source_present := _item_fighter_present(source, source_side, int(fact.get("source_presence", 0)))
		var target_present := _item_fighter_present(target, target_side, int(fact.get("target_presence", 0)))
		var forced := force_all or not source_present or not target_present
		if target != null and int(target.hp) <= 0:
			forced = true
		if source_side >= 0 and source_side < forced_sides.size() and bool(forced_sides[source_side]):
			forced = true
		if target_side >= 0 and target_side < forced_sides.size() and bool(forced_sides[target_side]):
			forced = true
		if cast_open and not forced:
			continue
		recipients.append_array(_resolve_item_ability_fact(fact))
	if not recipients.is_empty():
		_check_immediate_new_items(recipients)


## Gives newly obtained berries one normal condition check without advancing
## their 10s item clocks. Used after a cast's transfers and after boundary claims.
func _check_immediate_new_items(recipients: Array) -> void:
	var seen := {}
	for raw: Variant in recipients:
		var fighter = raw
		if fighter == null or not is_instance_valid(fighter) or seen.has(fighter):
			continue
		seen[fighter] = true
		if int(fighter.hp) <= 0:
			continue
		var item_id := HeldItems.normalize_id(fighter.held_item)
		if item_id.is_empty():
			continue
		if String(HeldItems.entry(item_id).get("category", "")) != "berry":
			continue
		_tick_held_item(fighter, false)


func _log_item_obtain(original_holder: Fighter, claimer: Fighter, item_id: String,
		ability_id: int, consumption_event_id: int, cause: String, window: int) -> void:
	var event := _held_item_event(claimer, original_holder, claimer, {"cast": {}}, {}, 1.0,
		false, claimer.hp, 0, cause, false, false)
	event.merge({
		"triggered_item_id": item_id, "item_id": item_id, "holder_item_id": item_id,
		"ability_id": ability_id, "ability_name": Abilities.label_for(ability_id),
		"consumption_event_id": consumption_event_id, "window": window,
		"from": original_holder, "to": claimer, "previous_holder": original_holder,
		"new_holder": claimer, "before_from_item_id": item_id, "before_to_item_id": "",
		"after_from_item_id": "", "after_to_item_id": item_id,
		"result": "success", "committed": true,
	}, true)
	_record_held_item_event(event)


func _run_item_round_boundary() -> void:
	if not result.is_empty() or frame_number <= 0:
		return
	if frame_number % ItemAbilityRules.ROUND_FRAMES != 0:
		return
	var window := frame_number / ItemAbilityRules.ROUND_FRAMES
	var entries: Array[Dictionary] = []
	for side in 2:
		var fighter := fighters[side]
		if fighter == null or fighter.hp <= 0 or _absent(side):
			continue
		var ability := int(fighter.ability_id)
		if ability != ItemAbilityRules.PICKUP and ability != ItemAbilityRules.HARVEST:
			continue
		if not ItemAbilityRules.is_empty_handed(fighter):
			continue
		var record := {}
		if ability == ItemAbilityRules.HARVEST:
			record = item_ability_rules.harvest_candidate(fighter)
		else:
			var other := fighters[1 - side]
			var other_active := other != null and other.hp > 0 and not _absent(1 - side)
			record = item_ability_rules.pickup_candidate(fighter, other, window, other_active)
		if record.is_empty():
			continue
		entries.append({"fighter": fighter, "side": side, "ability": ability,
			"event_id": int(record.get("event_id", 0)), "speed": int(fighter.panel[5])})
	if entries.is_empty():
		return
	# Snapshot complete: order by current effective speed; equal speeds use the
	# dedicated item RNG so hit/crit/condition/AI sequences stay untouched.
	if entries.size() == 2:
		if entries[0].speed < entries[1].speed:
			entries.reverse()
		elif entries[0].speed == entries[1].speed and item_ability_rng.randi_range(0, 1) == 1:
			entries.reverse()
	elif entries.size() > 2:
		entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return int(a.speed) > int(b.speed))
	var recipients: Array[Fighter] = []
	for entry: Dictionary in entries:
		var fighter: Fighter = entry.fighter
		var side := int(entry.side)
		var ability := int(entry.ability)
		var event_id := int(entry.event_id)
		if fighter == null or not is_instance_valid(fighter) or fighter.hp <= 0 or _absent(side):
			continue
		if int(fighter.ability_id) != ability or not ItemAbilityRules.is_empty_handed(fighter):
			continue
		var record := item_ability_rules.event_by_id(event_id)
		if record.is_empty() or bool(record.get("claimed", false)):
			continue
		var original_holder: Fighter = record.get("holder")
		if ability == ItemAbilityRules.HARVEST:
			if int(fighter.get("last_item_consumption_event_id")) != event_id:
				continue
			if not bool(record.get("is_berry", false)) or not bool(record.get("harvest_eligible", false)):
				continue
			if String(record.get("kind", "")) != ItemAbilityRules.KIND_CONSUME:
				continue
			var sunny := _holder_weather(fighter) == "sun"
			var chance := ItemAbilityRules.harvest_chance_percent("sun" if sunny else "")
			var success := chance >= 100
			if not success:
				success = item_ability_rng.randi_range(1, 100) <= chance
			if not success:
				var fail_event := _held_item_event(fighter, original_holder, fighter, {"cast": {}}, {},
					1.0, false, fighter.hp, 0, "harvest_failed", false, false)
				fail_event.merge({"triggered_item_id": String(record.get("item_id", "")),
					"item_id": String(record.get("item_id", "")),
					"holder_item_id": String(record.get("item_id", "")),
					"ability_id": ability, "ability_name": Abilities.label_for(ability),
					"consumption_event_id": event_id, "window": window,
					"result": "failed", "reason": "probability"}, true)
				_record_held_item_event(fail_event)
				continue
		else:
			var other := fighters[1 - side]
			var other_active := other != null and other.hp > 0 and not _absent(1 - side)
			if record.get("holder") != other:
				continue
			var recheck := item_ability_rules.pickup_candidate(fighter, other, window, other_active)
			if recheck.is_empty() or int(recheck.get("event_id", 0)) != event_id:
				continue
		if bool(record.get("claimed", false)):
			continue
		if not ItemAbilityRules.is_empty_handed(fighter):
			continue
		var claimed := item_ability_rules.claim_consumption(event_id, fighter, side, ability,
			frame_number, window)
		if claimed.is_empty():
			continue
		var item_id := String(claimed.get("item_id", ""))
		_give_held_item(fighter, item_id)
		var cause := "harvest_restore" if ability == ItemAbilityRules.HARVEST else "pickup_obtain"
		var item_name := HeldItems.canonical_name(item_id)
		_show_feedback(fighter, ("收获  恢复" if ability == ItemAbilityRules.HARVEST else "捡拾  获得") + item_name,
			Color("#c5f9d3") if ability == ItemAbilityRules.HARVEST else Color("#ffe4a6"))
		_log_item_obtain(original_holder, fighter, item_id, ability, event_id, cause, window)
		recipients.append(fighter)
	if recipients.is_empty():
		return
	# Any immediate consumption caused by this claim belongs to the next window.
	_item_event_window_override = window + 1
	_check_immediate_new_items(recipients)
	_item_event_window_override = -1


func _stage_change_available(fighter: Fighter, changes: Dictionary) -> bool:
	for stat: String in changes:
		if not fighter.stages.has(stat):
			continue
		var current := int(fighter.stages[stat])
		var delta := int(changes[stat])
		if (delta > 0 and current < Fighter.ATTACK_STAGE_LIMIT) or (
				delta < 0 and current > -Fighter.ATTACK_STAGE_LIMIT):
			return true
	return false


func _queue_consumed_item_stages(fighter: Fighter, item: Dictionary,
		changes: Dictionary, cause: String, context: Dictionary = {}) -> bool:
	if changes.is_empty() or not _stage_change_available(fighter, changes):
		return false
	var effect := String(item.get("effect", ""))
	var consumed := _consume_held_item(fighter, effect)
	if consumed.is_empty():
		return false
	_pending_stages.append({"fighter": fighter, "changes": changes.duplicate(true),
		"source": fighter, "cause": cause, "held_item": String(consumed.get("id", ""))})
	var audit := {
		"holder": fighter, "source": context.get("source", fighter), "target": context.get("target"),
		"cast_id": int(context.get("cast_id", 0)), "hit_id": int(context.get("hit_id", 0)),
		"type": String(context.get("type", "")), "category": String(context.get("category", "")),
		"effectiveness": float(context.get("effectiveness", 1.0)),
		"substitute_hit": bool(context.get("substitute_hit", false)),
		"hp_before": int(context.get("hp_before", fighter.hp)),
		"hp_loss": int(context.get("hp_loss", 0)), "hp_after": int(context.get("hp_after", fighter.hp)),
		"cause": cause, "direct": bool(context.get("direct", false)),
		"is_real_hit": bool(context.get("is_real_hit", false)),
		"holder_item_id": String(consumed.get("id", "")),
		"holder_effective_item_id": String(consumed.get("id", "")),
		"triggered_item_id": String(consumed.get("id", "")),
	}
	_record_held_item_event(audit)
	return true


func _item_result_changes(result: Dictionary) -> Dictionary:
	var raw: Variant = result.get("changes", {})
	if raw is Dictionary:
		return raw.duplicate(true)
	var changes := {}
	if raw is Array:
		for change: Variant in raw:
			if change is Dictionary and change.has("stat") and change.has("amount"):
				changes[String(change.stat)] = int(change.amount)
	return changes


func _trigger_throat_spray(fighter: Fighter, move: Dictionary, successful := true,
		context: Dictionary = {}) -> void:
	if not successful or not Rules.sound(move):
		return
	var event := context.duplicate(true)
	event.merge({"holder": fighter, "move": move, "success": true,
		"blocked": false, "immune": false, "stages": fighter.stages.duplicate(true)}, true)
	var result: Dictionary = HeldItemRules.sound_move_result(event)
	if not result.get("eligible", false) or not result.get("consume", false):
		return
	_queue_consumed_item_stages(fighter, result.get("item", {}), _item_result_changes(result),
		"successful_sound_move", event)


func _maybe_unlock_golden_shuriken(fighter: Fighter) -> void:
	if fighter.shuriken_uses < GOLD_UNLOCK_USES:
		return
	for slot in range(fighter.moves.size()):
		var upgrade: String = fighter.moves[slot].get("shuriken_upgrade", "")
		if not upgrade.is_empty():
			fighter.moves[slot] = Roster.get_move(upgrade)
			if fighter == player:
				last_notice = "飞水手里剑升级  黄金水手里剑"
				notice_left = 96
				_show_feedback(player, "黄金水手里剑", Color("#ffe07a"))
			return


static func _projectile_count(move: Dictionary, id := 0, cast: Dictionary = {}) -> int:
	if cast.has("loaded_dice_count"):
		return int(cast.get("loaded_dice_count", 1))
	var weights: Dictionary = move.get("hit_weights", {})
	if weights.is_empty():
		return 1
	if id == 92: return int(weights.keys().max())
	var roll := randi_range(1, 100)
	for count: int in weights:
		roll -= int(weights[count])
		if roll <= 0:
			return count
	return 1


func _cancel(fighter: Fighter) -> void:
	if fighter.phantom_phase != &"" or fighter.hp <= 0:
		fighter.clear_phantom()
	if fighter.pending_cast.has("roost"):
		fighter.roost_grounded = false
	if fighter.hp <= 0:
		_clear_tempo_state(fighter)
		_status_aqua.erase(fighter)
		_status_guards.erase(fighter)
		fighter.clear_sky_attack()
		fighter.solar_charge.clear()
		fighter.recharge_left = 0
	_combos.erase(fighter)
	_outrage_runs.erase(fighter)
	if fighter.pending_cast.has("stone_endpoint"):
		for i in range(_five_events.size() - 1, -1, -1):
			var e: Dictionary = _five_events[i]
			if e.key == "stone_edge" and e.phase == "cast" and e.params.get("source_id") == fighter.get_instance_id():
				_five_events.remove_at(i)
	if fighter.pending_cast.has("slam"):
		fighter.height = 0.0
		fighter.windup_left = 0
	_move_audio.contact(fighter.pending_cast)
	fighter.pending_cast = {}
	if fighter.action_slot < 0:
		return
	var move := fighter.move_at(fighter.action_slot)
	_start_cooldown(fighter, 1.0 if move.kind == "dash" and fighter.windup_left == 0 else 0.40)
	fighter.action_slot = -1
	fighter.dash_left = 0.0
	if move.get("locked_dash", false):
		fighter.lock_dash_pose = Fighter.LockDashPose.NONE
		fighter.lock_dash_strike_frame = -1


func _start_cooldown(fighter: Fighter, fraction := 1.0) -> void:
	var base := fighter.action_cooldown_seconds * fraction / STEP
	if not fighter.action_move_override.is_empty():
		fighter.struggle_cooldown = fighter.struggle_timer.start(base, fighter.cooldown_multiplier)
		return
	var slot := fighter.action_slot
	var frames := fighter.cooldown_timers[slot].start(base, fighter.cooldown_multiplier)
	fighter.cooldowns[slot] = frames
	fighter.cooldown_totals[slot] = frames


func _direction_contact(origin: Vector2, target: Vector2, direction: Vector2, move: Dictionary) -> bool:
	var offset := target - origin
	return offset.length_squared() <= float(move.reach) ** 2 + 0.1 and offset.dot(direction) >= 0.0 and (
		absf(offset.cross(direction)) <= float(move.get("width", 60.0)) * 0.5)


func _height_contact(source: Fighter, target: Fighter) -> bool:
	return absf(source.height - target.height) < 24.0


static func _distance_to_boundary(point: Vector2, direction: Vector2, bounds: Rect2) -> float:
	var horizontal := INF
	var vertical := INF
	if not is_zero_approx(direction.x):
		var edge_x := bounds.end.x if direction.x > 0.0 else bounds.position.x
		horizontal = (edge_x - point.x) / direction.x
	if not is_zero_approx(direction.y):
		var edge_y := bounds.end.y if direction.y > 0.0 else bounds.position.y
		vertical = (edge_y - point.y) / direction.y
	return maxf(0.0, minf(horizontal, vertical))


func _ice_lift(fighter: Fighter) -> Vector2:
	var muzzle := fighter.visual_socket("ice_muzzle", Vector2(16.0, -27.0))
	return ArenaArt.visual_lift(fighter.height - muzzle.y)


func _ice_muzzle(fighter: Fighter, direction: Vector2) -> Vector2:
	var muzzle := fighter.visual_socket("ice_muzzle", Vector2(16.0, -27.0))
	return fighter.position + direction * muzzle.x - _ice_lift(fighter)


func _prepare_ranged_visuals(effect: Dictionary, resumed := false) -> void:
	var move: Dictionary = effect.move
	var source: Fighter = effect.source
	var target: Fighter = effect.target
	var direction: Vector2 = effect.direction
	if move.get("hyper_voice_fx",false) and not effect.has("voice_origin"):
		# Keep the pre-calibration hit cone independent of the rendered mouth.
		var collision_scale := Fighter.ARENA_SPRITE_SCALE * float(source.species.get("visual_scale",1.0))
		effect["voice_collision_origin"] = source.position + direction*13.0*collision_scale
		effect["voice_origin"] = source.position + direction*13.0*source.sprite_scale
		effect["voice_muzzle_height"] = source.height + 25.0*source.sprite_scale
	if move.has("legendary_fx"):
		Legendary.prepare(effect, resumed)
	if move.has("five_style"):
		if resumed:
			effect.path.add(effect.position, effect.height)
		else:
			effect["path"] = ProjectilePath.new(source.position, direction, source.height)
			effect["five_scale"] = source.sprite_scale
			effect["five_reduced"] = move.five_style == "solar_beam" and _holder_weather(source) in ["rain", "sand", "snow"]
	if move.has("lens_beam_fx"):
		LensBeam.prepare(effect, resumed)
	if not resumed and move.get("volley_fx") == "psybeam":
		effect["psybeam_origin"] = source.position + direction * 15.0 * source.sprite_scale
		effect["psybeam_lift"] = source.height + 32.0 * source.sprite_scale
	if move.get("power_whip_effect", false):
		if resumed:
			effect.path.add(effect.position, effect.height)
		else:
			effect["path"] = ProjectilePath.new(effect.position, direction, float(effect.height))
	if not resumed and (move.has("pulse_frames") or move.get("aura_sphere_effect", false)
			or move.get("psyshock_effect", false)):
		var safe_offset := maxf(0.0, source.position.distance_to(target.position) - _projectile_radius(effect))
		var launch_offset := float(move.get("pulse_launch_offset", 25.0))
		effect.position = source.position + direction * minf(launch_offset, safe_offset)
	if move.has("pulse_frames"):
		effect["pulse_origin"] = effect.position
		effect["pulse_lift_offset"] = 27.0 * source.sprite_scale
		effect["pulse_travel"] = 0.0
		effect["pulse_hit"] = false
	elif move.get("aura_sphere_effect", false) or move.get("energy_ball_effect", false) or move.get("volley_fx") in Volley.Arcane.KEYS:
		effect["orb_launch_offset"] = Vector2.ZERO if resumed else (
			AuraSphereEffect.charge_point(source, target) - Vector2(effect.position))
		effect["path"] = ProjectilePath.new(effect.position, direction, float(effect.height))
	elif move.has("water_gun_frames"):
		var offset := Vector3.ZERO
		if not resumed:
			var mouth := WaterGunEffect.muzzle_offset(source)
			var shift := source.position - Vector2(effect.position) + Vector2(mouth.x, mouth.y)
			offset = Vector3(shift.x, shift.y, mouth.z - WaterGunEffect.FLIGHT_LIFT)
		effect["water_gun_launch_offset"] = offset
		effect["path"] = ProjectilePath.new(effect.position, direction, float(effect.height))
	elif move.has("seed_bomb_frames"):
		effect["seed_bomb_launch_offset"] = Vector3.ZERO if resumed else (
			SeedBombEffect.launch_offset(source, direction, effect.position))
	elif move.get("rock_slide_effect", false):
		effect["rock_launch_offset"] = Vector2.ZERO if resumed else (
			RockSlideEffect.charge_point(source, target) - Vector2(effect.position))
		effect["path"] = ProjectilePath.new(effect.position, direction, float(effect.height))
	elif move.has("fire_blast_frames"):
		if not resumed:
			var mouth := FireBlastEffect.muzzle_offset(source)
			var shift := source.position - Vector2(effect.position) + Vector2(mouth.x, mouth.y)
			effect["fire_blast_launch_offset"] = Vector3(shift.x, shift.y, mouth.z - FireBlastEffect.FLIGHT_LIFT)
	elif move.has("flame_frames"):
		var muzzle: Vector2 = source.visual_socket("flame_muzzle", Vector2(12.0, -20.0))
		effect["flame_origin"] = effect.position
		effect["flame_lift"] = -muzzle.y
		effect["flame_until"] = -1
		var ratio := float(effect.cast.get("eruption_ratio", -1.0))
		effect["flame_scale"] = lerpf(0.66, 1.86, ratio) if ratio >= 0.0 else 1.0
		effect["flame_fade_frames"] = roundi(lerpf(15.0, 30.0, ratio)) if ratio >= 0.0 else FLAME_FADE_FRAMES
		effect["flame_offset"] = Vector2.ZERO if resumed else source.position - effect.position + direction * muzzle.x
	elif move.get("hydro_pump", false):
		var mouth := HydroPumpEffect.muzzle(source, direction)
		var lift := mouth.z - source.height
		effect["hydro_lift"] = lift
		effect["hydro_origin"] = Vector3(effect.position.x, effect.position.y, float(effect.height) + lift) if resumed else mouth
		effect["hydro_until"] = -1
		effect["path"] = ProjectilePath.new(effect.position, direction, float(effect.height))
	elif move.get("ice_trail", false) and resumed and effect.get("frenzy_resumed",false) and effect.has("ice_effect"):
		effect.ice_effect.resume_from_tree_clash(effect.position,effect.height)
	elif move.get("ice_trail", false):
		var muzzle_point := Vector2(effect.position) - _ice_lift(source) if resumed else _ice_muzzle(source, direction)
		var lift_offset := _ice_lift(source) - ArenaArt.visual_lift(source.height)
		if resumed:
			muzzle_point = Vector2(effect.position) - lift_offset - ArenaArt.visual_lift(float(effect.height))
		var ice := IceBeamEffect.new(effect.position, direction, muzzle_point, lift_offset, FLOOR,
			float(effect.height), float(effect.speed) * STEP, frame_number)
		effect["ice_effect"] = ice
		ice_beams.append(ice)
	if move.get("gleam_effect", false) and not resumed:
		effect["gleam_origin"] = source.position
		effect["gleam_radius"] = 0.0
		effect.position = source.position
	if (move.get("volley_fx") in ["bubble_beam","heat_wave","hurricane","gust","twister","icy_wind","air_slash"] or move.get("electric_fx") == "shock_wave" or move.has("pulse_frames") or move.has("flame_frames") or move.has("air_cutter_frames")
			or move.has("leaf_storm_frames") or move.get("magical_leaf_effect", false)):
		effect["path"] = ProjectilePath.new(effect.position, direction, float(effect.height))
	if move.get("psyshock_effect", false):
		if resumed:
			effect.path.add(effect.position, effect.height)
		else:
			effect["path"] = ProjectilePath.new(effect.position, direction, float(effect.height))
	if move.kind == "homing" and not move.get("aura_sphere_effect", false) and not move.get("magical_leaf_effect", false):
		effect["trail"] = PackedVector2Array()


func _zap_slope(shot: Dictionary) -> float:
	var target: Fighter = shot.target
	var range_to_target := Vector2(shot.position).distance_to(target.position)
	return (target.height - float(shot.height)) / maxf(range_to_target, 1.0)


func _tri_beam_actor_active(actor: Fighter) -> bool:
	if actor == null or not is_instance_valid(actor) or actor.hp <= 0 or not actor.visible:
		return false
	var side := fighters.find(actor)
	return side >= 0 and not _absent(side) and _trainer_entrance.swaps[side].is_empty()


func _tri_muzzle(source: Fighter, head: Vector2) -> Vector2:
	return source.position + source.position.direction_to(head) * minf(16.0, source.position.distance_to(head) * 0.5)


func _tri_sustain_geometry(event: Dictionary) -> Dictionary:
	var source: Fighter = event.params.get("source")
	var target: Fighter = event.actor
	# A render-only tether belongs to the two actual fighters, never a team slot.
	if not _tri_beam_actor_active(source) or not _tri_beam_actor_active(target):
		return {}
	var head: Vector2 = target.position + Vector2(event.params.offset)
	return {"head":head, "muzzle":_tri_muzzle(source, head),
		"from_height":source.height + 30.0, "to_height":target.height + float(event.params.lift_offset)}


func _onslaught_shot_event(shot: Dictionary, phase: String, life: int) -> void:
	var point: Vector2 = shot.position
	var params := {"lift":float(shot.height) + 30.0, "variant":int(shot.get("onslaught_ordinal", 0))}
	if shot.move.onslaught_ranged == "tri_attack" and phase == "impact":
		var source: Fighter = shot.source
		params["axis_origin"] = _tri_muzzle(source, point)
		params["axis_lift"] = source.height + 30.0
	_five_event(shot.move.onslaught_ranged, phase, point, point + Vector2(shot.direction) * 42.0, life, null, params)


func _projectile_radius(effect: Dictionary) -> float:
	return float(effect.move.get("tracking_contact_radius", float(effect.move.get("width", 28.0)) * 0.5))


func _projectile_step(effect: Dictionary, previous_target: Vector2, allow_hits: bool, previous_height:=INF) -> Dictionary:
	if effect.move.get("starter_ultimate",false):
		return _ultimate.advance_front(self,effect,previous_target,previous_height,allow_hits)
	var start: Vector2 = effect.position
	var distance := float(effect.speed) * STEP
	var target: Fighter = effect.target
	var next := start + Vector2(effect.direction) * distance
	var height := float(effect.height)
	var hit_time := -1.0
	if effect.has("gleam_radius"):
		var origin: Vector2 = effect.gleam_origin
		var radius: float = effect.gleam_radius
		var radial := origin.direction_to(target.position)
		if allow_hits and target.hp > 0:
			hit_time = Gleam.crossing(previous_target - origin, target.position - origin,
				radius + _projectile_radius(effect), distance)
		return {"next": origin + radial * (radius + distance), "height": height, "hit_time": hit_time,
			"growth": distance, "target_end": target.position, "target_start": previous_target}
	if effect.has("zap_slope"):
		# Snapshot the launch vector and vertical aim. Walking after release never bends the shot.
		var lift_next := height + float(effect.zap_slope) * distance
		if allow_hits and target.hp > 0:
			hit_time = _swept_height_contact(start - previous_target, next - target.position,
				height - target.height, lift_next - target.height, _projectile_radius(effect), RANGED_CLASH_HEIGHT)
		return {"next":next, "height":lift_next, "hit_time":hit_time}
	if allow_hits and target.hp > 0:
		var target_motion := target.position - previous_target
		var gap := start.distance_to(target.position)
		var radius := _projectile_radius(effect)
		var lead := clampf((gap - distance - radius - target_motion.length() * 2.0) / distance * 0.45, 0.0, 8.0)
		var aim := _clamp_position(target.position + target_motion * lead)
		next = start.move_toward(aim, distance)
		height = lerpf(height, target.height, 0.36)
		if effect.move.get("hyper_voice_fx",false):
			var axis := start.direction_to(next)
			var span := _hyper_voice_half_width(Vector2(effect.get("voice_collision_origin",effect.voice_origin)).distance_to(next))
			hit_time = _hyper_voice_crossing(start-previous_target,next-target.position,axis,span)
		elif effect.move.has("pulse_span"):
			hit_time = Legendary.pulse_time(effect, next, previous_target, target.position)
		else:
			hit_time = _swept_circle_contact(start - previous_target, next - target.position, radius)
	return {"next": next, "height": height, "hit_time": hit_time}


func _move_projectile(effect: Dictionary, point: Vector2, height: float) -> void:
	var previous: Vector2 = effect.position
	if effect.move.get("starter_ultimate",false):_ultimate.note_path(effect,point)
	if effect.move.get("volley_fx") in Volley.SHOWCASE_KEYS:
		effect["showcase_travel"] = float(effect.get("showcase_travel", 0.0)) + previous.distance_to(point)
	if effect.has("trail"):
		var trail: PackedVector2Array = effect.trail
		trail.append(previous - ArenaArt.visual_lift(PROJECTILE_EFFECT_HEIGHT + float(effect.height)))
		if trail.size() > HOMING_TRAIL_LENGTH:
			trail.remove_at(0)
		effect.trail = trail
	if not previous.is_equal_approx(point):
		if effect.move.get("volley_fx")=="icy_wind" and height<18 and effect.height<18:
			_burst(previous,Color.WHITE,"wind_frost",previous.direction_to(point),42,previous.distance_to(point))
		effect.direction = previous.direction_to(point)
	effect.position = point
	effect.height = height
	if effect.has("path"):
		effect.path.add(point, height)
		if effect.has("pulse_origin"):
			effect.pulse_travel = effect.path.length
	if effect.has("ice_effect"):
		effect.ice_effect.move_front(point, height)


func _step_ranged_attacks(old_positions: Array[Vector2], hits: Array[Dictionary], allow_hits := true, old_heights:Array[float]=[]) -> void:
	var removed := {}
	var plans: Array[Dictionary] = []
	for index in range(projectiles.size()):
		var effect := projectiles[index]
		if effect.get("frenzy_resumed",false) and (not _frenzy.active(self,effect.source) or not _frenzy.active(self,effect.target)):
			_note_cast_failure(effect.get("cast",{}),"target_lost")
			_frenzy.finish_counter_shot(self,effect,effect.position)
			removed[index]=true
			continue
		if effect.has("zap_whizz_frame"):
			var step_size := float(effect.speed) * STEP
			_move_projectile(effect, Vector2(effect.position) + Vector2(effect.direction) * step_size,
				float(effect.height) + float(effect.zap_slope) * step_size)
			if frame_number - int(effect.zap_whizz_frame) >= 7 or not FLOOR.grow(6.0).has_point(effect.position):
				_onslaught_shot_event(effect, "miss", 9)
				removed[index] = true
			continue
		if effect.move.get("starter_ultimate",false):
			if not _ultimate.valid_shot(self,effect):
				_ultimate.end_shot(self,effect)
				_clear_clash_followup(effect)
				removed[index]=true
				continue
		if effect.move.get("ten_move",false) or effect.move.get("kinetic_six",false) or effect.move.get("voice_vacuum_speed",false) or effect.move.has("onslaught_ranged") or effect.move.get("starter_signature",false) or effect.move.get("followup_field",false):
			var bound_index := fighters.find(effect.target)
			if bound_index < 0 or effect.target.hp <= 0 or _absent(bound_index):
				if effect.get("onslaught_emitted", false):
					_onslaught_shot_event(effect, "miss", 9)
				_clear_clash_followup(effect)
				removed[index] = true
				continue
		if effect.frame >= frame_number:
			if effect.frame == frame_number:
				if effect.segments > 1:
					var source: Fighter = effect.source
					effect.position = source.position + Vector2(effect.direction) * 14.0
					effect.height = source.height
					effect.source_speed = source.panel[5]
				if effect.move.has("onslaught_ranged") and not effect.get("onslaught_emitted", false):
					effect["onslaught_emitted"] = true
					_onslaught_shot_event(effect, "release", 1)
			continue
		if effect.has("pulse_stop_distance"):
			effect.pulse_travel += float(effect.speed) * STEP
			var collapse := PULSE_COLLAPSE_DISTANCE if effect.pulse_hit else 0.0
			if effect.pulse_travel >= effect.pulse_stop_distance + PULSE_TRAIN_LENGTH + collapse:
				removed[index] = true
			continue
		var stream_end := int(effect.get("flame_until", effect.get("psyshock_until", -1)))
		if stream_end >= 0:
			if frame_number >= stream_end:
				removed[index] = true
			continue
		if effect.get("hydro_until", -1) >= 0:
			if frame_number >= effect.hydro_until:
				removed[index] = true
			continue
		var target_index := fighters.find(effect.target)
		var target_active := target_index >= 0 and not _absent(target_index)
		if effect.move.has("legendary_fx") and (not target_active or effect.target.hp <= 0):
			_finish_legendary(effect)
			_clear_clash_followup(effect)
			removed[index] = true
			continue
		if effect.move.has("drop_radius"):
			# No lateral projectile to intercept. The final 23 ticks belong to
			# the marked area, not to the fighter who occupied it at release.
			if frame_number - int(effect.release_frame) >= int(effect.move.fall_frames):
				if allow_hits and Vector2(effect.position).distance_to(effect.target.position) <= float(effect.move.drop_radius) + .0001:
					_finish_projectile_contact(effect, hits)
				else:
					_finish_legendary(effect)
				removed[index] = true
			continue
		var previous_target: Vector2 = old_positions[target_index] if target_active else effect.target.position
		var prev_height:=old_heights[target_index] if target_active and target_index<old_heights.size() else float(effect.target.height)
		var plan := _projectile_step(effect, previous_target, allow_hits and target_active,prev_height)
		plan["shot"] = effect
		plan["index"] = index
		_frenzy.route_plan(self,plan)
		plans.append(plan)

	if allow_hits:
		for wave in surf_waves:
			if wave.cast.get("frenzy_resumed_wave",false) and wave.clash_followup and (not _frenzy.active(self,wave.source) or not _frenzy.active(self,wave.target)):
				wave.spent=true
				wave.clash_followup=false
				_note_cast_failure(wave.cast,"target_lost")
				_move_audio.contact(wave.cast)
				continue
			if not wave.can_sweep(frame_number):
				continue
			var target_index := fighters.find(wave.target)
			var previous := old_positions[target_index] if target_index >= 0 else wave.target.position
			var time := wave.contact_time(frame_number, previous, wave.target.position) if target_index >= 0 and not _absent(target_index) else -1.0
			var shot := {"wave": wave, "source": wave.source, "target": wave.target, "move": wave.move, "cast": wave.cast,
				"position": wave.origin + wave.heading * wave.front_at(frame_number - 1), "direction": wave.heading,
				"release_frame": wave.release_frame, "source_speed": wave.source_speed, "color": type_color(wave.move.type)}
			var wave_plan:Dictionary={"shot": shot, "hit_time": time, "hit_position": previous.lerp(wave.target.position, time)}
			_frenzy.route_plan(self,wave_plan)
			plans.append(wave_plan)
		_intercept_ranged_attacks(plans)
	for plan in plans:
		var effect: Dictionary = plan.shot
		if effect.has("wave"):
			var wave: SurfWave = effect.wave
			if not plan.get("held", false) and float(plan.hit_time) >= 0.0:
				wave.spent = true
				wave.hit_position = plan.hit_position
				wave.clash_followup = false
				if wave.target.grounded():
					hits.append({"source": wave.source, "target": wave.target, "move": wave.move,
							"toward_impact": -wave.heading, "surf_wave": wave, "cast": wave.cast, "frenzy_bypass":effect.get("frenzy_bypass",false),"frenzy_accuracy_passed":wave.cast.get("frenzy_resumed_wave",false)})
				elif wave.move.has("five_style"):
					_move_audio.contact(wave.cast)
			continue
		var index: int = plan.index
		if plan.get("held", false):
			removed[index] = true
			continue
		var time: float = plan.hit_time
		if time >= 0.0:
			var start: Vector2 = effect.position
			var point := start.lerp(plan.next, time)
			if effect.has("gleam_radius"):
				effect.gleam_radius += float(plan.growth) * time
				point = Vector2(plan.target_start).lerp(plan.target_end, time)
				plan.height = effect.target.height
			_move_projectile(effect, point, lerpf(float(effect.height), plan.height, time))
			# The clash winner has reached its target, so ranged releases unlock again.
			_clear_clash_followup(effect)
			if not _finish_projectile_contact(effect, hits):
				removed[index] = true
		else:
			_move_projectile(effect, plan.next, plan.height)
			var target: Fighter = effect.target
			if effect.has("gleam_radius"):
				effect.gleam_radius += float(plan.growth)
			var expired := float(effect.gleam_radius) > FLOOR.size.length() + 40.0 if effect.has("gleam_radius") else not FLOOR.grow(6.0).has_point(effect.position)
			if (target.hp <= 0 and allow_hits) or expired or plan.get("ultimate_terminal",false):
				if effect.move.get("starter_ultimate",false):_ultimate.end_shot(self,effect)
				if effect.move.get("kinetic_six",false):
					_kinetic.event(self,315,"miss",effect.kinetic_origin,effect.position,effect.height,null,12)
				if effect.move.get("voice_vacuum_speed",false):
					_vvs.event(self,effect.move,"miss",effect.vvs_origin,effect.position,effect.height,null,10)
				if effect.move.has("onslaught_ranged"):
					_onslaught_shot_event(effect, "miss", 10)
				if effect.move.get("volley_fx") in Volley.SHOWCASE_KEYS:
					_move_audio.contact(effect.get("cast"))
					_showcase_fade(effect.move.volley_fx, effect.position, float(effect.height) + 34.0, effect.direction)
				_end_psybeam_stream(effect)
				if effect.move.get("six_ranged", false) and effect.move.official_move_id == 441:
					_six_end_gunk_stream(effect)
				_finish_legendary(effect)
				_finish_five_stream(effect)
				_finish_lens_beam(effect)
				if effect.has("ice_effect"):
					effect.ice_effect.stop(frame_number)
				if effect.move.get("power_whip_effect", false):
					_retract_power_whip(effect)
				_clear_clash_followup(effect)
				removed[index] = true

	for index in range(projectiles.size() - 1, -1, -1):
		if removed.has(index):
			projectiles.remove_at(index)
	if allow_hits:
		_resolve_ranged_clashes()


func _showcase_fade(style: String, point: Vector2, height: float, direction: Vector2) -> void:
	_burst(point, Color.WHITE, "volley_showcase_fade", direction, 10, 0.0, null, height)
	bursts.back()["style"] = style


func _showcase_status(fighter: Fighter, style: String) -> void:
	_burst(fighter.position, Color.WHITE, "volley_showcase_status", fighter.facing, 20, 0.0, null,
		fighter.height + 31.0 * fighter.sprite_scale)
	bursts.back().merge({"style": style, "victim": fighter})


func _end_psybeam_stream(effect: Dictionary) -> void:
	if not effect.has("psybeam_origin"): return
	_burst(effect.position, Color.WHITE, "psybeam_stream_end", effect.direction, 10, 0.0, null,
		float(effect.height) + 34.0)
	bursts.back().merge({"style": "psybeam", "psybeam_origin": effect.psybeam_origin, "psybeam_lift": effect.psybeam_lift})


func _finish_legendary(shot: Dictionary, confirmed := false, critical := false) -> void:
	if not shot.move.has("legendary_fx"):
		return
	if not confirmed:
		_move_audio.contact(shot.cast)
	var point: Vector2 = shot.target.position if confirmed else shot.position
	var height: float = shot.target.height + Legendary.LIFT * shot.target.sprite_scale if confirmed else shot.height
	_burst(point, shot.color, "legendary_hit" if confirmed else "legendary_miss",
		shot.direction, 32 if confirmed else 14, 0.0, null, height)
	bursts.back().merge({"style":shot.move.legendary_fx, "shot":shot,
		"critical":confirmed and critical})


func _finish_five_stream(shot: Dictionary, hit := false, guarded := false) -> void:
	if not shot.move.has("five_style"):
		return
	if not hit:
		_move_audio.contact(shot.get("cast"))
	if shot.has("wave"):
		return  # SurfWave handles its own receding crest.
	# This tail is cosmetic only and never goes back into the collision/clash list.
	var duration := 7
	if hit or guarded:
		duration = 24 if shot.move.five_style == "moonblast" else 15
	_burst(shot.position, Color.WHITE, "five_stream_end", shot.direction, duration, 0.0)
	bursts.back().merge({"style":shot.move.five_style, "shot":shot})


func _finish_lens_beam(effect: Dictionary, contact := false) -> void:
	var style: String = effect.move.get("lens_beam_fx", "")
	if style.is_empty(): return
	# Contact audio is settled by _apply_hit. Expiry never produces a hit flash.
	if not contact:
		_move_audio.contact(effect.get("cast"))
		_burst(effect.position, Color.WHITE, "lb_miss", effect.direction, 10, 0.0, null,
			float(effect.height) + LensBeam.LIFT)
		bursts.back()["style"] = style
	if style == "hyper_beam":
		# Retain the completed path for drawing only, never a second live projectile.
		_burst(effect.position, Color.WHITE, "lb_end", effect.direction, 12, 0.0, null,
			float(effect.height) + LensBeam.LIFT)
		bursts.back().merge({"style":style, "shot":effect})


func _finish_projectile_contact(effect: Dictionary, hits: Array[Dictionary]) -> bool:
	_end_psybeam_stream(effect)
	_finish_lens_beam(effect, true)
	var target: Fighter = effect.target
	var hit := {"source": effect.source, "target": target, "move": effect.move,
		"toward_impact": -Vector2(effect.direction), "segments": effect.segments, "intermediate":effect.get("intermediate",false), "cast": effect.get("cast", {})}
	if effect.move.get("starter_ultimate",false):hit["ultimate_shot"]=effect
	if effect.get("frenzy_bypass",false):hit["frenzy_bypass"]=true
	if effect.get("frenzy_accuracy_passed",false):hit["frenzy_accuracy_passed"]=true
	if effect.move.has("onslaught_ranged"):
		hit["onslaught_shot"] = effect
	if effect.move.has("five_style"):
		hit["five_shot"] = effect
	if effect.move.get("six_ranged", false) and effect.move.official_move_id == 441:
		hit["gunk_shot"] = effect
	hit["impact_point"] = effect.position
	hit["impact_height"] = float(effect.height) + 26.0 * target.sprite_scale
	if effect.move.has("legendary_fx"):
		hit["legendary_shot"] = effect
		hit["impact_point"] = target.position
		hit["impact_height"] = target.height + Legendary.LIFT * target.sprite_scale
	var preserve_visual := false
	if effect.has("pulse_origin"):
		effect["pulse_stop_distance"] = effect.path.length
		effect.pulse_hit = not target.dodge_invulnerable()
		hit["pulse_contact"] = effect.position
		hit["pulse_lift"] = float(effect.height) + float(effect.pulse_lift_offset)
		hit["impact_height"] = hit.pulse_lift
		preserve_visual = true
	elif effect.move.get("gleam_effect", false):
		hit["gleam_contact"] = effect.position
		hit["gleam_height"] = effect.height
	elif effect.move.get("aura_sphere_effect", false):
		hit["aura_sphere_contact"] = effect.position
		hit["aura_sphere_height"] = effect.height
	elif effect.has("flame_origin"):
		effect.flame_until = frame_number + int(effect.get("flame_fade_frames", FLAME_FADE_FRAMES))
		preserve_visual = true
	elif effect.has("hydro_origin"):
		effect.hydro_until = frame_number + HydroPumpEffect.FADE_FRAMES
		preserve_visual = true
	elif effect.has("ice_effect"):
		effect.ice_effect.stop(frame_number)
		hit["ice_effect"] = effect.ice_effect
	elif effect.move.has("air_cutter_frames"):
		hit["air_cutter_contact"] = effect.position
	elif effect.move.has("water_gun_frames"):
		hit["water_gun_contact"] = effect.position
	elif effect.move.has("seed_bomb_frames"):
		hit["seed_bomb_contact"] = effect.position
		hit["seed_bomb_height"] = effect.height
	elif effect.move.has("leaf_storm_frames"):
		hit["leaf_storm_contact"] = effect.position
		hit["leaf_storm_height"] = effect.height
		if target.dodge_invulnerable():
			_burst(effect.position, Color.WHITE, "leaf_storm_fade", effect.direction,
				LeafStormEffect.FADE_FRAMES, 0.0, effect.move.leaf_storm_frames, effect.height)
	elif effect.move.get("blizzard_effect", false):
		_burst(effect.position, Color.WHITE, "blizzard_fade", effect.direction,
			BlizzardEffect.FADE_FRAMES, 0.0, null, effect.height)
	elif effect.move.get("power_whip_effect", false):
		hit["power_whip_contact"] = effect.position
		hit["power_whip_height"] = effect.height
		_retract_power_whip(effect)
	elif effect.move.get("psyshock_effect", false):
		hit["psyshock_contact"] = effect.position
		hit["psyshock_height"] = effect.height
		effect["psyshock_until"] = frame_number + PsyshockEffect.STREAM_FADE_FRAMES
		preserve_visual = true
	elif effect.move.get("magical_leaf_effect", false):
		hit["magical_leaf_contact"] = effect.position
		hit["magical_leaf_height"] = effect.height
		if target.dodge_invulnerable():
			_burst(effect.position, Color.WHITE, "magical_leaf_fade", effect.direction,
				MagicalLeafEffect.FADE_FRAMES, 0.0, null, float(effect.height))
	elif effect.move.get("rock_slide_effect", false):
		hit["rock_slide_contact"] = effect.position
		hit["rock_slide_height"] = effect.height
		if target.dodge_invulnerable():
			_burst(effect.position, Color.WHITE, "rock_slide_miss", effect.direction,
				RockSlideEffect.MISS_FRAMES, 0.0, null, effect.height)
			bursts.back()["spin"] = RockSlideEffect.flight_rotation(effect.path.length)
	elif effect.move.get("energy_ball_effect", false):
		hit["energy_ball_contact"] = effect.position
		hit["energy_ball_height"] = effect.height
		if target.dodge_invulnerable():
			_burst(effect.position, Color.WHITE, "energy_ball_fade", effect.direction, EnergyBallEffect.FADE_FRAMES, effect.height)
	hits.append(hit)
	return preserve_visual


func _retract_power_whip(shot: Dictionary) -> void:
	_burst(shot.position, shot.color, "power_whip_retract", shot.direction,
		PowerWhipEffect.RETRACT_FRAMES, 0.0, null, shot.height)
	bursts.back()["whip"] = shot


func _intercept_ranged_attacks(plans: Array[Dictionary]) -> void:
	var contacts: Array[Dictionary] = []
	for index in range(plans.size()):
		var first_plan := plans[index]
		var first: Dictionary = first_plan.shot
		var tree_contact:Dictionary=_frenzy.plan_contact(self,first_plan)
		if not tree_contact.is_empty():
			tree_contact["first"]=first_plan
			tree_contact["order"]=contacts.size()
			contacts.append(tree_contact)
		for next_index in range(index + 1, plans.size()):
			var second_plan := plans[next_index]
			var second: Dictionary = second_plan.shot
			if first.source == second.source:
				continue
			# Underground roots erupt at their victim, not as airborne clash orbs.
			if (first.move.get("starter_ultimate",false) and first.move.official_move_id==338) or (second.move.get("starter_ultimate",false) and second.move.official_move_id==338):continue
			var geometry := _ranged_contact(first_plan, second_plan)
			if geometry.is_empty():
				continue
			var time: float = geometry.time
			if (first_plan.hit_time >= 0.0 and first_plan.hit_time < time) or (
					second_plan.hit_time >= 0.0 and second_plan.hit_time < time):
				continue
			geometry.merge({"first": first_plan, "second": second_plan, "order": contacts.size()})
			contacts.append(geometry)
	contacts.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		return left.order < right.order if left.time == right.time else left.time < right.time)
	for contact in contacts:
		var first_plan: Dictionary = contact.first
		if contact.get("frenzy_tree",false):
			if not first_plan.get("held",false):_frenzy.intercept(self,first_plan,contact)
			continue
		var second_plan: Dictionary = contact.second
		if first_plan.get("held", false) or second_plan.get("held", false):
			continue
		var first: Dictionary = first_plan.shot
		var second: Dictionary = second_plan.shot
		_hold_ranged_attack(first_plan, contact.time)
		_hold_ranged_attack(second_plan, contact.time)
		if ranged_clashes.is_empty():
			_move_audio.begin_clash(self, first.move, second.move)
		ranged_clashes.append({"first": first, "second": second, "position": contact.position,
			"height": contact.height, "axis": contact.axis,
			"start": frame_number, "winner": _clash_winner(first, second)})
		_start_camera_shake(contact.axis, 5, 8.0, SHAKE_CLASH)
		last_notice = "远程对波"
		notice_left = 70


func _ranged_contact(first_plan: Dictionary, second_plan: Dictionary) -> Dictionary:
	var first: Dictionary = first_plan.shot
	var second: Dictionary = second_plan.shot
	if first.has("gleam_radius") or second.has("gleam_radius"):
		var first_is_ring := first.has("gleam_radius")
		var ring := first_plan if first_is_ring else second_plan
		var other := second_plan if first_is_ring else first_plan
		var contact := _gleam_contact(ring, other)
		if not contact.is_empty() and not first_is_ring:
			contact.axis = -Vector2(contact.axis)
		return contact
	if first.has("wave") and second.has("wave"):
		var contact: Dictionary = first.wave.wave_clash(second.wave, frame_number)
		if not contact.is_empty():
			contact["axis"] = first.direction
		return contact
	if first.has("wave") or second.has("wave"):
		var wave_first := first.has("wave")
		var wave: SurfWave = first.wave if wave_first else second.wave
		var plan := second_plan if wave_first else first_plan
		var shot: Dictionary = plan.shot
		var contact := wave.projectile_clash(frame_number, shot.position, plan.next,
			shot.height, plan.height, _projectile_radius(shot), RANGED_CLASH_HEIGHT)
		if not contact.is_empty():
			contact["axis"] = wave.heading if wave_first else -wave.heading
		return contact
	var time := _swept_height_contact(Vector2(first.position) - Vector2(second.position),
		Vector2(first_plan.next) - Vector2(second_plan.next),
		float(first.height) - float(second.height), float(first_plan.height) - float(second_plan.height),
		_projectile_radius(first) + _projectile_radius(second), RANGED_CLASH_HEIGHT)
	if time < 0.0:
		return {}
	var a := Vector2(first.position).lerp(first_plan.next, time)
	var b := Vector2(second.position).lerp(second_plan.next, time)
	var axis := a.direction_to(b)
	if axis.is_zero_approx():
		axis = Vector2(first.position).direction_to(first_plan.next)
		if axis.is_zero_approx():
			axis = first.direction
	return {"time": time, "position": (a + b) * 0.5, "axis": axis,
		"height": (lerpf(first.height, first_plan.height, time) + lerpf(second.height, second_plan.height, time)) * 0.5}


func _gleam_contact(ring: Dictionary, other: Dictionary) -> Dictionary:
	var light: Dictionary = ring.shot
	var shot: Dictionary = other.shot
	var origin: Vector2 = light.gleam_origin
	var radius := float(light.gleam_radius)
	var time := -1.0
	var point: Vector2
	var height := float(light.height)
	if shot.has("wave"):
		var wave: SurfWave = shot.wave
		for index in range(17):
			var t := float(index) / 16.0
			var front := wave.origin + wave.heading * lerpf(wave.front_at(frame_number - 1), wave.front_at(frame_number), t)
			var span := SurfWave.cross_section(front, wave.side, wave.half_width)
			if span.x > span.y:
				continue
			var nearest := Geometry2D.get_closest_point_to_segment(origin, front + wave.side * span.x, front + wave.side * span.y)
			var farthest := maxf(origin.distance_to(front + wave.side * span.x), origin.distance_to(front + wave.side * span.y))
			var reach := radius + float(ring.growth) * t
			if origin.distance_to(nearest) <= reach + 1.0 and farthest >= reach - 1.0:
				var lateral := clampf((origin - front).dot(wave.side), span.x, span.y)
				var offset := sqrt(maxf(0.0, reach * reach - pow((origin - front).dot(wave.heading), 2.0)))
				var middle := (origin - front).dot(wave.side)
				var a := clampf(middle - offset, span.x, span.y)
				var b := clampf(middle + offset, span.x, span.y)
				point = front + wave.side * (a if absf(a - lateral) < absf(b - lateral) else b)
				time = t
				break
	elif shot.has("gleam_radius"):
		var opposite: Vector2 = shot.gleam_origin
		time = Gleam.crossing(opposite - origin, opposite - origin,
			radius + float(shot.gleam_radius), float(ring.growth) + float(other.growth))
		point = origin + origin.direction_to(opposite) * (radius + float(ring.growth) * maxf(0.0, time))
	else:
		var start: Vector2 = shot.position
		var end: Vector2 = other.next
		var padding := _projectile_radius(shot)
		# A shot already behind the advancing edge must cross it from inside to collide.
		if start.distance_to(origin) < radius - padding:
			var reversed := Gleam.crossing(end - origin, start - origin, radius + float(ring.growth) - padding, -float(ring.growth))
			if end.distance_to(origin) >= radius + float(ring.growth) - padding and reversed >= 0.0:
				time = 1.0 - reversed
		else:
			time = Gleam.crossing(start - origin, end - origin, radius + padding, float(ring.growth))
		if time >= 0.0:
			height = lerpf(shot.height, other.height, time)
			if absf(height - float(light.height)) > RANGED_CLASH_HEIGHT:
				return {}
			var heading := origin.direction_to(start.lerp(end, time))
			point = origin + heading * (radius + float(ring.growth) * time)
	if time < 0.0 or not FLOOR.grow(1.0).has_point(point):
		return {}
	var axis := origin.direction_to(point)
	return {"time": time, "position": point, "height": height,
		"axis": light.direction if axis.is_zero_approx() else axis}


static func _swept_height_contact(start: Vector2, end: Vector2, start_gap: float, end_gap: float,
		radius: float, height_tolerance: float) -> float:
	var height_step := end_gap - start_gap
	if is_zero_approx(height_step):
		return _swept_circle_contact(start, end, radius) if absf(start_gap) <= height_tolerance else -1.0
	var first := (-height_tolerance - start_gap) / height_step
	var second := (height_tolerance - start_gap) / height_step
	var begin := maxf(0.0, minf(first, second))
	var finish := minf(1.0, maxf(first, second))
	if begin > finish:
		return -1.0
	var fraction := _swept_circle_contact(start.lerp(end, begin), start.lerp(end, finish), radius)
	return lerpf(begin, finish, fraction) if fraction >= 0.0 else -1.0


func _hold_ranged_attack(plan: Dictionary, time: float) -> void:
	plan["held"] = true
	var effect: Dictionary = plan.shot
	if effect.has("wave"):
		effect.wave.hold(frame_number, time)
		return
	if effect.has("gleam_radius"):
		effect.gleam_radius += float(plan.growth) * time
		return
	if effect.move.has("volley_fx"):
		effect["volley_weather"] = _active_weather()
	var start: Vector2 = effect.position
	_move_projectile(effect, start.lerp(plan.next, time), lerpf(float(effect.height), plan.height, time))
	if effect.has("ice_effect"):
		effect.ice_effect.hold_for_clash()


func _clash_winner(first: Dictionary, second: Dictionary) -> int:
	var first_chart: Dictionary = TYPES[first.move.type][1]
	var second_chart: Dictionary = TYPES[second.move.type][1]
	var first_advantage := float(first_chart.get(second.move.type, 1.0)) > 1.0
	var second_advantage := float(second_chart.get(first.move.type, 1.0)) > 1.0
	if first_advantage != second_advantage:
		return 0 if first_advantage else 1
	if first.move.power != second.move.power:
		return 0 if first.move.power > second.move.power else 1
	if first.release_frame != second.release_frame:
		return 0 if first.release_frame < second.release_frame else 1
	if first.source_speed != second.source_speed:
		return 0 if first.source_speed > second.source_speed else 1
	return -1


## Resume the already-paid winning projectile. The ring path must preserve
## continuous flame/water length from the original muzzle across its contact
## point; ordinary projectile clashes retain their historical restart rendering.
func _resume_ranged_clash_projectile(projectile:Dictionary,clash:Dictionary,keep_stream:=false)->void:
	var target:Fighter=projectile.target
	var retained:Dictionary={}
	if keep_stream and (projectile.has("flame_origin") or projectile.has("hydro_origin")):
		for key in ["flame_origin","flame_offset","flame_lift","hydro_origin","hydro_lift","path"]:
			if projectile.has(key):retained[key]=projectile[key]
	projectile.position=clash.position
	projectile.height=clash.height
	projectile.direction=Vector2(clash.position).direction_to(target.position)
	if projectile.has("zap_slope"):projectile.zap_slope=_zap_slope(projectile)
	if keep_stream and projectile.move.get("volley_fx") in Volley.SHOWCASE_KEYS:projectile["showcase_travel"]=0.0
	projectile.frame=frame_number
	projectile["clash_followup"]=true
	_prepare_ranged_visuals(projectile,true)
	if not retained.is_empty():
		for key in retained:projectile[key]=retained[key]
		if projectile.has("path"):projectile.path.add(projectile.position,projectile.height)
	projectiles.append(projectile)


func _resolve_ranged_clashes() -> void:
	for index in range(ranged_clashes.size() - 1, -1, -1):
		var clash := ranged_clashes[index]
		var age := frame_number - int(clash.start)
		if age < RANGED_CLASH_FRAMES:
			var pulse := CLASH_PRESSURE_FRAMES.find(age)
			if pulse >= 0:
				if index == 0:
					_move_audio.pulse_clash(pulse)
				var axis: Vector2 = clash.axis if pulse == 1 else -clash.axis
				_start_camera_shake(axis, 4, 3.0, SHAKE_CLASH)
			continue
		ranged_clashes.remove_at(index)
		if ranged_clashes.is_empty():
			_move_audio.resolve_clash(self, clash.winner < 0)
		if clash.has("frenzy_ring"):
			_frenzy.resolve_clash(self,clash)
			continue
		var sides: Array = [clash.first, clash.second]
		var extrasensory_endings: Array[Dictionary] = []
		for side in range(sides.size()):
			var shot: Dictionary = sides[side]
			if side != int(clash.winner):
				_note_cast_failure(shot.get("cast", {}), "clash_dissipated")
			if shot.move.get("volley_fx") in Volley.SHOWCASE_KEYS:
				if side != int(clash.winner) or shot.target.hp <= 0:
					_showcase_fade(shot.move.volley_fx, shot.position, float(shot.height) + 34.0, shot.direction)
					_end_psybeam_stream(shot)
				else:
					shot["showcase_travel"] = 0.0
			if side != int(clash.winner) or shot.target.hp <= 0:
				if shot.move.get("starter_ultimate",false):
					_ultimate.end_shot(self,shot,clash.position,clash.height)
				if RangedClashEffect.is_extrasensory(shot.move):
					extrasensory_endings.append({"source": shot.source, "age": frame_number - int(shot.release_frame)})
				_finish_legendary(shot)
				_finish_five_stream(shot)
				_finish_lens_beam(shot)
			if shot.move.get("charged_fx") == "charge_beam" and side != int(clash.winner):
				_burst(clash.position, Electric.ICE, "beam_retract", shot.direction, 7, 0.0, null, clash.height + 32.0)
				bursts.back()["origin"] = shot.source.position
				bursts.back()["origin_lift"] = shot.source.height + 32.0
			if shot.has("ice_effect"):
				shot.ice_effect.stop(frame_number)
			if shot.move.get("power_whip_effect", false) and (side != int(clash.winner) or shot.target.hp <= 0):
				_retract_power_whip(shot)
			if shot.has("wave"):
				var winning := side == int(clash.winner) and int(shot.target.hp) > 0
				shot.wave.finish_clash(frame_number, winning)
				# A winning wave keeps advancing, so it holds the ranged lock until it lands.
				shot.wave.clash_followup = winning
		var color: Color = clash.first.color.lerp(clash.second.color, 0.5)
		if clash.winner < 0:
			_start_camera_shake(clash.axis, 6, 10.0, SHAKE_CLASH)
			_burst(clash.position, color, "ranged_clash_tie", clash.axis, 36, clash.height)
			last_notice = "对波平局"
			_show_feedback_at(clash.position, float(clash.height) + 58.0, "对波平局", Color("#e9eef8"))
		else:
			var projectile: Dictionary = clash.first if clash.winner == 0 else clash.second
			var target: Fighter = projectile.target
			var push_direction: Vector2 = projectile.wave.heading if projectile.has("wave") else (
				Vector2(clash.position).direction_to(target.position))
			_start_camera_shake(push_direction, 8, 12.0, SHAKE_CLASH)
			if target.hp > 0 and not projectile.has("wave") and (not projectile.move.get("starter_ultimate",false) or _ultimate.valid_shot(self,projectile)):
				_resume_ranged_clash_projectile(projectile,clash)
			_burst(clash.position, projectile.color, "ranged_clash_break", clash.axis, 24, clash.height)
			last_notice = "%s  对波胜出" % projectile.move.name
			_show_feedback_at(clash.position, float(clash.height) + 58.0, "对波胜出", Color("#ffe07a"))
		if not extrasensory_endings.is_empty():
			# Preserve only the losing visual on the existing result burst.
			# A winner is already back in projectiles, with no duplicate beam.
			bursts.back()["extrasensory_endings"] = extrasensory_endings
		notice_left = 65


func _passes_accuracy(hit: Dictionary) -> bool:
	if hit.get("frenzy_accuracy_passed",false):
		hit["accuracy_cache_read"]=true
		return true
	var move: Dictionary = hit.move
	if move.get("always_hits", false):
		return true
	var base_accuracy := float(move.get("accuracy", 0))
	var source: Fighter = hit.source
	var target: Fighter = hit.target
	var current_weather := _holder_weather(target)
	if not current_weather.is_empty():
		base_accuracy = weather.accuracy(base_accuracy, move.name)
	if base_accuracy <= 0.0:
		return true
	var cast: Dictionary = hit.get("cast", {})
	var shared: bool = not move.get("multi_accuracy", false) and not hit.get("blast_independent_accuracy",false)
	if shared and cast.has("accuracy_passed"):
		hit["accuracy_cache_read"] = true
		hit["accuracy_roll_failed"] = false
		return cast.accuracy_passed
	var defense := Rules.defender(source.ability_id,target.ability_id, HeldItems.ability_protected(target))
	if source.ability_id == 99 or defense == 99: return true
	if defense == 147 and move.get("category") == "status": base_accuracy = minf(50.0,base_accuracy)
	var stage := Rules.inaccurate_stage(source,target,defense)
	if move.get("sacred_area",false) or (move.get("starter_signature",false) and move.official_move_id == 663):
		stage = 0 if defense == 109 else clampi(int(source.stages.accuracy), -6, 6)
	var factor := (3.0 + stage) / 3.0 if stage >= 0 else 3.0 / (3.0 - stage)
	if source.ability_id == 55 and move.get("category") == "physical": factor *= 0.8
	if defense == 77 and target.effects.has("混乱"):
		factor *= 0.5
	var defender_item := HeldItems.effective_info(target)
	if String(defender_item.get("effect", "")) == "accuracy_evasion":
		factor *= float(defender_item.get("params", {}).get("multiplier", 1.0))
	if cast.get("release_effect", HeldItems.effect(source)) == "zoom_lens":
		var zoom_bonus := false
		var zoom_gap := 0
		if bool(cast.get("zoom_lens_checked", false)):
			zoom_bonus = bool(cast.get("zoom_lens_bonus", false))
		else:
			var prior_release := int(target.last_release_frame)
			var window := int(HeldItems.params(source).get("window", 120))
			zoom_gap = frame_number - prior_release
			zoom_bonus = prior_release >= 0 and zoom_gap >= 1 and zoom_gap <= window
		if zoom_bonus:
			factor *= float(HeldItems.params(source).get("multiplier", 1.2))
			hit["zoom_lens_bonus"] = true
			_log_held_item(source, source, target, move, cast, "zoom_lens_bonus",
				{"triggered_item_id": "zoom_lens", "holder_item_id": "zoomlens",
				"frames_since_release": zoom_gap, "committed": true})
	var base_threshold := base_accuracy * factor * \
		Abilities.accuracy_multiplier(source.ability_id, defense, _holder_weather(target)) * \
		float(cast.get("release_accuracy", HeldItems.accuracy_factor(source)))
	var threshold := floori(clampf(base_threshold, 0.0, 100.0) + 0.00001)
	if bool(cast.get("micle_used", false)):
		threshold = floori(clampf(base_threshold * float(cast["micle_multiplier"]), 0.0, 100.0) + 0.00001)
		hit["micle_berry_bonus"] = true
	elif source.micle_ready and threshold < 100:
		var micle_params: Dictionary = HeldItems.entry("micleberry").get("params", {})
		threshold = floori(clampf(base_threshold * float(micle_params.get("multiplier", 1.2)), 0.0, 100.0) + 0.00001)
		cast["micle_used"] = true
		cast["micle_multiplier"] = float(micle_params.get("multiplier", 1.2))
		source.micle_ready = false
		hit["micle_berry_bonus"] = true
		_log_held_item(source, source, target, move, cast, "micle_berry_accuracy",
			{"triggered_item_id": "micle_berry", "committed": true})
	var passed := true
	if threshold < 100:
		passed = hit_rng.randi_range(1, 100) <= threshold
		if not passed:
			hit["accuracy_roll_failed"] = true
	if shared:
		cast["accuracy_passed"] = passed
	return passed

func _report_attack_accuracy_miss(hit:Dictionary,type_multiplier:float)->void:
	var source:Fighter=hit.source
	var target:Fighter=hit.target
	var move:Dictionary=hit.move
	_note_cast_failure(hit.cast, "accuracy_miss")
	var miss_event := _held_item_event(source, source, target, hit, move, type_multiplier,
		false, target.hp, 0, "accuracy_roll_failed", true, false)
	miss_event["accuracy_roll_failed"] = bool(hit.get("accuracy_roll_failed", false))
	miss_event["accuracy_cache_read"] = bool(hit.get("accuracy_cache_read", false))
	_record_held_item_event(miss_event)
	if not bool(move.get("multi_accuracy", false)):
		_metronome_cast_failed(source, hit.get("cast", {}))
	if bool(hit.get("accuracy_roll_failed", false)):
		var blunder: Dictionary = HeldItemRules.blunder_result({"holder": source,
			"cause": "accuracy_roll_failed", "accuracy_roll_failed": true})
		if blunder.get("eligible", false) and blunder.get("consume", false):
			_queue_consumed_item_stages(source, blunder.get("item", {}),
				_item_result_changes(blunder), "accuracy_roll_failed", miss_event)
	if move.get("onslaught_ranged", "") == "zap_cannon" and hit.has("onslaught_shot"):
		hit["zap_accuracy_miss"] = true
	_show_feedback(target, "未命中", Color("#e9eef8"))


func _apply_hit(hit: Dictionary, target_was_broken: bool, source_hp: int, target_dodge_protected := false) -> bool:
	if terrain.blocks(hit.source,hit.target,hit.move):
		_note_cast_failure(hit.get("cast", {}), "terrain")
		return false
	_move_audio.contact(hit.get("cast"))
	var source: Fighter = hit.source
	var target: Fighter = hit.target
	var move: Dictionary = hit.move
	var locked_dash: bool = move.get("locked_dash", false)
	if target_dodge_protected and (locked_dash or move.has("slam_leap") or move.get("stone_edge_fx", false) or move.get("discharge_fx", false)
			or move.get("ten_move",false) or move.get("blast_burn_field",false) or move.get("frenzy_enclosure",false) or move.get("kinetic_six",false) or move.get("voice_vacuum_speed",false) or move.get("starter_signature",false) or move.get("followup_field",false) or hit.get("followup",false) or move.kind in RANGED_KINDS or move.get("five_style") == "muddy_water"):
		_note_cast_failure(hit.get("cast", {}), "dodged")
		if hit.get("intermediate",false) and locked_dash: _combos.erase(source)
		if locked_dash:
			if source == enemy:
				ai_attack_pause = randi_range(AI_MIN_DODGED_CHARGE_PAUSE, AI_MAX_DODGED_CHARGE_PAUSE)
			elif source.position.distance_squared_to(target.position) <= AI_CLOSE_ENGAGEMENT_DISTANCE ** 2:
				ai_player_whiff_frame = frame_number
		last_notice = "%s  闪避成功" % target.species.name
		notice_left = 66
		_show_feedback(target, "闪避成功", Color("#e9eef8"))
		return false
	if target.hp <= 0: return false
	_ensure_held_item_hit_ids(hit)
	var defense_id := Rules.defender(source.ability_id,target.ability_id, HeldItems.ability_protected(target))
	var type_multiplier := 1.0
	var struggle: bool = move.get("struggle", false)
	if move.category != "status" and not struggle:
		var chart: Dictionary = TYPES[move.type][1]
		var affects_grounded_flying: bool = move.get("affects_grounded_flying", false) and target.grounded()
		for element: String in target.battle_types:
			if element == "ghost" and move.type in ["normal","fighting"] and source.ability_id == 113: continue
			if element == "flying" and move.type == "ground" and HeldItems.grounds_holder(target):
				continue
			if element != "flying" or not affects_grounded_flying:
				var element_factor := float(chart.get(element, 1.0))
				if is_zero_approx(element_factor) and HeldItems.effect(target) == "ring_target":
					element_factor = 1.0
				type_multiplier *= element_factor
	var absorbed := not struggle and Abilities.immune_to(defense_id,move)
	if not struggle and not absorbed and move.category != "status" and move.type == "ground" and HeldItems.levitates_holder(target) and not move.get("bypasses_levitate", false):
		_note_cast_failure(hit.get("cast", {}), "immune")
		_show_feedback(target, "气球  悬浮免疫", Color("#dcefff"))
		_log_held_item(target, source, target, move, hit.get("cast", {}), "air_balloon_immune",
			{"triggered_item_id": "air_balloon", "holder_item_id": "airballoon", "committed": true})
		return false
	if not absorbed and is_zero_approx(type_multiplier):
		_note_cast_failure(hit.get("cast", {}), "immune")
		_show_damage(target, "无效", Color("#e5eadf"))
		return false
	if defense_id == 25 and move.category != "status" and not struggle and type_multiplier <= 1.0:
		_note_cast_failure(hit.get("cast", {}), "immune")
		_show_feedback(target, "神奇守护  无效", Color("#c9d6e8"))
		return false
	# Counter preserves the immunity checks above, but never applies type
	# effectiveness feedback/consumables to its fixed HP amount.
	if move.get("counter_receipt",false):type_multiplier=1.0
	if not _passes_accuracy(hit):
		_report_attack_accuracy_miss(hit,type_multiplier)
		return false
	var guard: Dictionary = _status_guards.get(target, {})
	if frame_number < int(guard.get("until", -1)):
		if move.get("official_move_id", 0) in GUARD_PIERCING_IDS or move.get("breaks_protect", false):
			guard.until = frame_number
		elif not move.get("bypass_protect", false):
			_note_cast_failure(hit.cast, "protected")
			hit["protected"] = true
			if not guard.has("sounded") or frame_number - int(guard.hit) >= 8:
				_show_feedback(target, "守住  格挡", Color("#aeeeff"))
				_status_audio("守住", "block")
			guard.sounded = true
			guard.hit = frame_number
			guard.direction = hit.get("toward_impact", target.position.direction_to(source.position))
			if hit.get("intermediate", false):
				_combos.erase(source)
			return false
	if absorbed:
		_note_cast_failure(hit.get("cast", {}), "immune")
		if defense_id==43 and move.get("hyper_voice_fx",false):
			_four_event(304,&"immune",target.position,source.position,19,target)
		_absorb_hit(target,hit.get("cast",{}))
		return false
	var bypass: bool = source.ability_id == 151 or Rules.sound(move) or move.get("bypass_substitute",false)
	if move.category == "status":
		var status_defend_side := fighters.find(target)
		var magic_coat_active: bool = status_defend_side >= 0 and _magic_coat_until[status_defend_side] >= frame_number
		if (defense_id == 156 or magic_coat_active) and not hit.get("reflected",false) and move.get("reflectable",move.name in Rules.REFLECT):
			if defense_id == 156:
				_announce_passive(target)
			else:
				_show_feedback(target, "魔法反射", Color("#d9c6ff"))
				_magic_coat_until[status_defend_side] = -1
			var reflected := {"source":target,"target":source,"move":move,"reflected":true,"cast":{"accuracy_passed":true}}
			if move.get("followup_field",false) and move.official_move_id == 73:
				hit["field_status_queued"] = true # Reflection owns the resulting receipt.
				_note_cast_failure(hit.cast,"reflected")
				var result := _apply_hit(reflected,false,target.hp)
				if not reflected.get("field_status_queued",false) and not reflected.get("protected",false):
					_field_moves.event(self,73,"miss",target,source,15)
				return result
			return _apply_hit(reflected,false,target.hp)
		if target.substitute_hp > 0 and not bypass: return false
		if move.name == "清除浓雾":
			terrain.defog(self,target)
		elif move.name == "花疗":
			terrain.heal_target(self,target)
		if move.get("followup_field",false) and move.official_move_id == 73:
			if "grass" in target.battle_types or target.effects.has("寄生种子"):
				_note_cast_failure(hit.cast,"immune" if "grass" in target.battle_types else "no_effect")
				return false
			var start:=_pending_markers.size()
			Status.queue_hit(self,source,target,move,hit.get("cast",{}),hit)
			for i in range(start,_pending_markers.size()):
				var marker:Dictionary=_pending_markers[i]
				if marker.marker=="寄生种子":
					marker["field_seed_cast"]=hit.cast
					hit["field_status_queued"]=true
			return false # Credit only when BattleStatus actually installs the seed.
		if move.has("pac_bulk_key"):
			_pac_bulk.event(self,String(move.pac_bulk_key),"target_attempt",source,target)
		hit.cast["item_result"] = "status_hit"
		_metronome_credit(source, hit.cast)
		Status.queue_hit(self,source,target,move,hit.get("cast",{}),hit)
		_queue_hit_stages(hit)
		_trigger_throat_spray(source, move, true, _held_item_event(source, source, target,
			hit, move, type_multiplier, false, target.hp, 0, "successful_sound_move", false, true))
		return false

	var physical: bool = move.category == "physical"
	var hit_cast: Dictionary = hit.get("cast", {})
	var attack_holder := target if int(move.get("official_move_id", 0)) == 492 or move.get("uses_target_attack", false) else source
	var attack_stat := "attack" if physical else "special_attack"
	if move.get("uses_defense_for_attack", false):
		attack_stat = "defense"
	if not struggle and move.category != "status" and move.type == "normal" and HeldItems.effect(source) == "normal_gem" \
			and not HeldItems.is_fixed_damage(move) \
			and not bool(hit_cast.get("normal_gem", false)) and not bool(hit_cast.get("normal_gem_checked", false)):
		hit_cast["normal_gem_checked"] = true
		var gem_item := _consume_held_item(source, "normal_gem")
		if not gem_item.is_empty():
			hit_cast["normal_gem"] = true
			_show_feedback(source, "一般宝石  威力提升", Color("#f4f4e8"))
			_log_held_item(source, source, target, move, hit_cast, "normal_gem_boost",
				{"triggered_item_id": "normal_gem", "holder_item_id": "normalgem", "committed": true})
	var reads_physical_defense: bool = physical or move.get("uses_physical_defense", false)
	var hit_defense_stat := "defense" if reads_physical_defense else "special_defense"
	var segments := float(hit.get("segments", 1))
	var power := _move_power(source, target, move, source_hp) * segments
	if move.get("ten_move",false) and move.official_move_id==282:power*=_ten_secondary.power_factor(target,move,hit)
	if (int(move.get("official_move_id", 0)) == 484 or move.get("weight_ratio_power", false)) and power <= 0.0:
		_show_feedback(source, "体重资料待核", Color("#f0d19b"))
		return false
	var multi_blink:bool=hit.has("vvs_hit") and move.get("speed_blink",false)
	if multi_blink and hit_cast.has("vvs_crit"):
		var cached:Dictionary=hit_cast.vvs_crit.duplicate()
		cached["rolled"]=false
		cached["roll"]=0
		if defense_id in CriticalHitRules.ARMOR_ABILITIES:
			cached["critical"]=false
			cached["crit_blocked"]=true
			cached["crit_multiplier"]=1.0
		hit["critical_result"]=cached
	var crit_result := CriticalHitRules.hit_result(hit, move, source.ability_id, defense_id, crit_rng,
		_critical_extra_rank(source))
	if multi_blink and not hit_cast.has("vvs_crit"):
		hit_cast["vvs_crit"]=crit_result.duplicate()
	var critical: bool = bool(crit_result.get("critical", false))
	var crit_multiplier: float = float(crit_result.get("crit_multiplier", 1.0))
	var attack := _resolve_hit_attack(attack_holder, attack_stat, move, source, target, defense_id,
		physical, source_hp, false)
	var defense := _resolve_hit_defense(target, hit_defense_stat, source, defense_id,
		reads_physical_defense, false, int(move.get("official_move_id", 0)) in [533,663])
	var hit_attack := attack
	var hit_defense := defense
	if critical:
		hit_attack = _resolve_hit_attack(attack_holder, attack_stat, move, source, target, defense_id,
			physical, source_hp, true)
		hit_defense = _resolve_hit_defense(target, hit_defense_stat, source, defense_id,
			reads_physical_defense, true, int(move.get("official_move_id", 0)) in [533,663])
	var halved_by_ability: bool = not struggle and (
		(move.type == "fire" and defense_id in [47,85]) or
		(move.type == "ice" and defense_id == 47))
	var stab := (2.0 if source.ability_id == 91 else 1.5) if not struggle and move.type in source.battle_types else 1.0
	var weight := 1.0 / segments
	var power_multiplier := float(hit.get("power_multiplier", 1.0))
	var current_weather := _holder_weather(source)
	if not struggle:
		var cast: Dictionary = hit.get("cast", {})
		var passive_power := Conditions.power(source.ability_id, move.type, current_weather,
				source.battle_gender, target.battle_gender, cast.get("analytic", false))
		if source.ability_id == 18 and source.flash_fire_active and move.type == "fire":
			passive_power *= 1.5
		if source.ability_id != 181 or HeldItems.attack_is_contact(source, move):
			passive_power *= Rules.power(source.ability_id,move,power / segments)
		power_multiplier *= passive_power
		if not HeldItems.is_fixed_damage(move):
			power_multiplier *= _metronome_multiplier(source, cast)
		if bool(cast.get("normal_gem", false)):
			power_multiplier *= 1.3
		if passive_power != 1.0 and not cast.get("power_announced", false):
			cast["power_announced"] = true
			_show_feedback(source, Abilities.label_for(source.ability_id) + " ×" + str(passive_power), Color("#ffe091"))
	if current_weather in ["rain", "sand", "snow"] and move.name in ["日光束", "日光刃"]:
		power_multiplier *= 0.5
	var item_power_factor := float(hit_cast.get("release_power", HeldItems.power_factor(source, move)))
	var item_attack := hit_attack
	if not struggle and not HeldItems.is_fixed_damage(move):
		if attack_holder == source and hit_cast.has("release_attack"):
			item_attack *= float(hit_cast.release_attack)
		else:
			item_attack *= _offensive_item_factor(attack_holder, attack_stat)
	var item_defense := hit_defense * _held_stat_multiplier(target, "defense" if reads_physical_defense else "special_defense")
	var defense_item := HeldItems.entry(HeldItems.effective_id(target))
	if String(defense_item.get("effect", "")) in ["species_restricted_defense", "species_restricted_stats"]:
		var defense_eligibility: Dictionary = HeldItemRules.species_eligible(target, defense_item)
		var defense_params: Dictionary = defense_item.get("params", {})
		var defense_stat := "defense" if reads_physical_defense else "special_defense"
		if defense_eligibility.get("eligible", false) and (
				defense_stat in defense_params.get("stats", ["defense", "special_defense"])):
			item_defense *= float(defense_params.get("multiplier", 1.0))
	var base_damage := floorf(floorf(DAMAGE_LEVEL_FACTOR * power * power_multiplier * item_power_factor * item_attack / item_defense) / 50.0) + 2.0
	var protection := 1.0 if target_was_broken else 0.60
	var active_weather_now := _active_weather()
	var weather_damage := 1.0
	if not active_weather_now.is_empty() and not struggle \
			and not HeldItems.blocks_utility_weather(target, active_weather_now):
		weather_damage = weather.damage_multiplier(move.type)
	var full_hp := target.hp == target.panel[0]
	var mitigation := Abilities.damage_factor(defense_id,full_hp,type_multiplier)
	var defensive_trigger: bool = mitigation < 1.0 or halved_by_ability
	if defense_id == 87 and move.type == "fire": mitigation *= 1.25
	if source.ability_id == 110 and type_multiplier < 1.0: mitigation *= 2.0
	var defending_side := fighters.find(target)
	var barriers: Dictionary = _screens[defending_side]
	if (move.get("martial_fx") == "brick_break" or move.get("breaks_screens", false)) and not barriers.is_empty():
		if barriers.has("光墙"):
			_status_event("screen_break", target, 36, target.position.direction_to(source.position))
			_status_audio("光墙", "break")
		for wall in ["反射壁", "光墙", "极光幕"]:
			if _clear_screen(defending_side, wall): hit["shattered"] = true
	var raw_damage := base_damage * stab * type_multiplier * 0.65 * protection * weight * weather_damage * mitigation
	if terrain.kind != "" and not struggle and not HeldItems.is_fixed_damage(move):
		raw_damage *= terrain.damage(source,target,move)
	if source.ability_id != 151 and (barriers.has("极光幕") or barriers.has("反射壁" if physical else "光墙")):
		if not critical:
			raw_damage *= 0.5
			if not physical and barriers.has("光墙") and floori(raw_damage * 2.0) > maxi(1, floori(raw_damage)):
				hit["light_screen_mitigated"] = true
				_status_screen_direction[defending_side] = hit.get("toward_impact", target.position.direction_to(source.position))
				if _status_screen_hit[defending_side] < 0 or frame_number - int(_status_screen_hit[defending_side]) >= 8:
					_status_audio("光墙", "mitigate")
				_status_screen_hit[defending_side] = frame_number
	if critical:
		raw_damage *= crit_multiplier
	var item_damage_factor := float(hit_cast.get("release_expert_belt", HeldItems.damage_factor(source, type_multiplier))) if (type_multiplier > 1.0 and
			not struggle and not HeldItems.is_fixed_damage(move)) else 1.0
	raw_damage *= item_damage_factor
	if defensive_trigger:
		_announce_passive(target)
	var substitute_hit := target.substitute_hp > 0 and not bypass
	var hp_before := target.hp
	var predicted_damage := maxi(1, floori(raw_damage))
	if multi_blink and hit_cast.has("vvs_damage_budget"):
		predicted_damage=VoiceVacuumSpeed.share(mini(int(hit_cast.vvs_damage_budget),predicted_damage),int(hit.vvs_hit))
	var item_event := _held_item_event(target, source, target, hit, move, type_multiplier,
		substitute_hit, hp_before, mini(hp_before, predicted_damage), "direct_damage", true, not substitute_hit)
	var held_entry := HeldItems.entry(HeldItems.effective_id(target))
	if not substitute_hit and not HeldItems.is_fixed_damage(move) and String(held_entry.get("category", "")) == "berry":
		var berry_block := _held_item_block_reason(target)
		if berry_block.is_empty():
			var resistance: Dictionary = HeldItemRules.resistance_result(item_event)
			if resistance.get("eligible", false):
				var consumed := _consume_held_item(target, String(resistance.get("effect", "resist_berry")))
				if not consumed.is_empty():
					raw_damage *= float(resistance.get("multiplier", 1.0))
					item_event["resist_berry"] = String(consumed.get("id", ""))
		else:
			if target.item_block_reason != berry_block:
				target.item_block_reason = berry_block
				_show_feedback(target, berry_block + "  无法食用树果", Color("#e8d28f"))
	var damage := maxi(1, floori(raw_damage))
	if physical and attack_holder.major == "灼伤" and attack_holder.ability_id != 62 and move.name != "硬撑":
		damage = maxi(1,floori(damage * 0.5))
	if move.get("ohko", false):
		damage = target.hp
	elif move.get("fixed_level_damage", false):
		damage = maxi(1, int(source.battle_level))
	elif int(move.get("fixed_power", 0)) > 0:
		damage = maxi(1, int(move.fixed_power))
	elif int(move.get("fixed_damage", 0)) > 0:
		damage = maxi(1, int(move.fixed_damage))
	elif move.get("half_current_hp", false):
		damage = maxi(1, floori(float(target.hp) * 0.5))
	if multi_blink:
		# The original single-hit formula (including crit, STAB, ability, weather,
		# items and the +2 rounding constant) defines ONE cast damage budget.
		# Each contact consumes its assigned integer share; later changes may
		# reduce a share, never mint new damage or roll another critical.
		if not hit_cast.has("vvs_damage_budget"):hit_cast["vvs_damage_budget"]=damage
		damage=VoiceVacuumSpeed.share(mini(int(hit_cast.vvs_damage_budget),damage),int(hit.vvs_hit))
	var endure_side := fighters.find(target)
	if damage >= target.hp and target.hp > 1 and endure_side >= 0 and _endure_guard[endure_side] >= frame_number:
		damage = target.hp - 1
		_show_feedback(target, "挺住", Color("#ffe69a"))
	if substitute_hit:
		if move.get("ten_move",false):
			hit["ten_substitute"]=true
			if int(move.official_move_id) in [359,276,229]:_queue_hit_stages(hit)
		if move.get("starter_ultimate",false):hit["ultimate_substitute"]=true
		if move.get("kinetic_six",false):
			hit["kinetic_substitute"]=true
			if move.official_move_id==315:_queue_hit_stages(hit)
		if multi_blink and damage>0:
			hit["vvs_substitute"]=true
			_vvs.event(self,move,"hit_%d"%int(hit.vvs_hit),source.position,target.position,target.height,target,11 if hit.intermediate else 22)
		hit_cast["item_result"] = "substitute_hit"
		target.substitute_hp = maxi(0,target.substitute_hp-damage)
		if critical:
			_show_feedback(target, "击中要害", Color("#ffd166"))
		_show_feedback(target,"替身消失" if target.substitute_hp == 0 else "替身抵挡",Color.WHITE)
		item_event["cause"] = "substitute_hit"
		item_event["hp_loss"] = 0
		item_event["hp_after"] = hp_before
		_record_held_item_event(item_event)
		_maybe_pop_air_balloon(target, source, move, hit)
		if _resolving_frame:
			hit["item_damage_confirmed"] = true
		else:
			_apply_life_orb_cost(source, target, hit, move)
		_metronome_credit(source, hit_cast)
		if damage>0 and move.get("ten_move",false):_ten_contact(hit,true)
		return false
	if defense_id == 5 and full_hp and damage >= target.hp:
		damage = target.hp - 1
		_announce_passive(target)
	else:
		var survival_info := HeldItems.entry(HeldItems.effective_id(target))
		if String(survival_info.get("effect", "")) == "lethal_survival" and damage >= target.hp:
			var survival_params: Dictionary = survival_info.get("params", {})
			var should_survive := false
			if survival_params.get("require_full_hp", false):
				if full_hp:
					var consumed := _consume_held_item(target, "lethal_survival")
					should_survive = not consumed.is_empty()
			else:
				var chance := float(survival_params.get("chance", 0.0))
				should_survive = chance > 0.0 and hit_rng.randf() < chance
				item_event["focus_band_roll"] = true
				item_event["focus_band_saved"] = should_survive
			if should_survive:
				damage = maxi(0, target.hp - int(survival_params.get("survive_hp", 1)))
				if not survival_params.get("require_full_hp", false):
					_show_feedback(target, String(survival_info.get("name", "气势头带")), Color("#ffe49c"))
	var strong_brine: bool = move.get("brine_power", false) and power > float(move.power)
	var hp_lost := mini(target.hp, damage)
	target.hp -= hp_lost
	if hp_lost>0:
		_kinetic.record(self,source,target,hp_lost,move)
	_maybe_pop_air_balloon(target, source, move, hit)
	var actual_contact_now: bool = HeldItems.attack_is_contact(source, move) and not HeldItems.contact_effects_blocked(source)
	item_event["hp_loss"] = hp_lost
	item_event["hp_after"] = target.hp
	if target.hp <= 0:
		item_event["cause"] = "direct_fainting_hit"
	_record_held_item_event(item_event)
	if move.get("four_ground_lunge", false) and move.official_move_id == 534:
		hit["razor_shell_stage_eligible"] = hp_lost > 0 and target.hp > 0
	if hp_lost > 0:
		hit_cast["item_result"] = "body_hit"
		_metronome_credit(source, hit_cast)
		var stage_event := item_event.duplicate()
		stage_event["hp_after"] = target.hp
		stage_event["stages"] = target.stages.duplicate(true)
		stage_event["max_hp"] = target.panel[0]
		var held_stage_result: Dictionary = HeldItemRules.hit_stage_result(stage_event)
		if held_stage_result.get("eligible", false) and held_stage_result.get("consume", false):
			_queue_consumed_item_stages(target, held_stage_result.get("item", {}),
				_item_result_changes(held_stage_result), String(held_stage_result.get("cause", "damage_taken")), stage_event)
		_trigger_throat_spray(source, move, true, stage_event)
		hit["hp_lost"] = hp_lost
		_queue_condition_hit(source, target, move, hit.get("cast",{}), hit)
		if target.hp > 0 and not hit.get("intermediate", false):
			_try_color_change(source, target, move)
		if target.ability_id == 24 and actual_contact_now and source.ability_id != 98:
			hit["indirect"] = maxi(1, floori(source.panel[0] / 8.0))
			_announce_passive(target)
		if actual_contact_now:
			if HeldItems.effect(target) == "rocky_helmet":
				_damage_held_item(source, maxi(1, floori(float(source.panel[0]) / 6.0)), move, hit_cast,
					"rocky_helmet_recoil", "rockyhelmet")
			if HeldItems.effect(target) == "sticky_barb" and not bool(hit_cast.get("sticky_barb_transfer_done", false)):
				if String(source.held_item).is_empty() and source.hp > 0 and target.hp > 0:
					hit_cast["sticky_barb_transfer_done"] = true
					_transfer_sticky_barb(target, source, move, hit_cast)
		_apply_retaliate_berries(target, source, move, hit)
		if _resolving_frame:
			hit["item_damage_confirmed"] = true
		else:
			_apply_life_orb_cost(source, target, hit, move)
		if target.hp > 0 and source != target and fighters.has(source) and not bool(hit_cast.get("owner_withdrawn", false)):
			if HeldItems.effect(target) == "red_card":
				_queue_item_swap("red_card", target, source, hit_cast, move)
		if target.hp > 0 and source != target:
			if HeldItems.effect(target) == "eject_button":
				_queue_item_swap("eject_button", target, target, hit_cast, move)
	if hp_lost > 0:
		if _resolving_frame:
			hit["item_body_loss"] = hp_lost
			hit["item_super_effective"] = type_multiplier > 1.0
		else:
			_apply_enigma_berry(target, source, move, hit, type_multiplier > 1.0)
			_apply_shell_bell(source, target, hit, move, hp_lost)
	if hp_lost > 0 and is_same(hit.get("cast"), source.ranged_pose_cast):
		source.ranged_pose_cast = {}
	if hp_lost > 0 and move.has("sets_hazard"):
		var hazard_side := 1 - fighters.find(source)
		_add_hazard(hazard_side, String(move.sets_hazard))
		_show_feedback(source, "场地陷阱已布置", Color("#d8c08a"))
	var recoil_fraction := float(move.get("recoil_fraction", 0.0))
	if struggle and hp_lost > 0:
		hit["recoil_hp"] = maxi(1, roundi(float(source.panel[0]) / 4.0))
	elif recoil_fraction > 0.0 and hp_lost > 0 and source.ability_id not in [69,98]:
		hit["recoil_hp"] = maxi(1, roundi(float(hp_lost) * recoil_fraction))
	elif float(move.get("self_hp_cost_fraction", 0.0)) > 0.0 and hp_lost > 0 and source.ability_id not in [69,98]:
		hit["recoil_hp"] = maxi(1, floori(float(source.panel[0]) * float(move.get("self_hp_cost_fraction", 0.0))))
	var drain_fraction := float(move.get("drain_fraction", 0.0))
	if drain_fraction > 0.0 and hp_lost > 0:
		var drain := maxi(1,roundi(float(hp_lost)*drain_fraction))
		if defense_id == 64:
			if source.ability_id != 98:
				if move.get("followup_field",false) and move.official_move_id == 202:
					drain = _drain_heal_amount(source,drain)
					hit["field_ooze"] = true
				hit["indirect"] = drain
			_announce_passive(target)
		else:
			hit["drained_hp"] = _drain_heal_amount(source, drain)
	if hp_lost > 0 and target.hp == 0 and defense_id == 106 and actual_contact_now and source.ability_id not in [6,98]:
		hit["indirect"] = maxi(1,floori(source.panel[0]/4.0))
		_announce_passive(target)
	var toward_impact: Vector2 = hit.get("toward_impact", source.position - target.position)
	if toward_impact.is_zero_approx():
		toward_impact = -source.attack_direction
	if not target_was_broken:
		var stamina_before := target.stamina
		var ratio := 2.0 * attack / (attack + defense)
		var stamina_damage:=15.0 * (power / 80.0) * ratio * sqrt(type_multiplier) * float(move.get("stamina_damage_multiplier", 1.0)) * weight
		if multi_blink:
			if not hit_cast.has("vvs_stamina_budget"):hit_cast["vvs_stamina_budget"]=stamina_damage
			stamina_damage=minf(float(hit_cast.vvs_stamina_budget),stamina_damage)*(0.15 if hit.intermediate else 0.4)
		target.spend(stamina_damage)
		if hp_lost > 0 and stamina_before > 0.0 and is_zero_approx(target.stamina):
			target.break_impact_direction = -toward_impact
			hit["broke_stamina"] = true
	var focus_pending := target.pending_cast.has("seven_focus")
	var sky_gather: bool = target.pending_cast.get("sky_phase") == &"charge"
	if sky_gather and source != target and hp_lost > 0:
		_sky_event(&"interrupt", target, source.position, 22)
		_show_feedback(target, "神鸟猛击  蓄力被打断", Color("#ffd7a3"))
		_cancel(target)
	elif focus_pending and source != target and hp_lost > 0:
		_seven_lunge_event(264, &"interrupt", target.position, source.position, 24, target)
		_show_feedback(target, "真气拳  蓄劲被打断", Color("#ffd2a6"))
		_cancel(target)
		target.dodge_clock = -1
		target.ace_return_clock = -1
	elif not focus_pending and not sky_gather and move.get("interrupt", true) and not target.has_locked_dash_armor():
		_cancel(target)
		target.dodge_clock = -1
		target.ace_return_clock = -1
	var splash: Texture2D = move.get("splash_frames")
	var impact: Texture2D = move.get("impact_frames")
	if move.get("stone_edge_fx", false):
		pass # Confirmed/blocked/missed share one fixed ground eruption in the hit resolver.
	elif move.get("outrage_fx", false):
		if hp_lost > 0:
			_five_event("outrage", "impact", target.position, target.position - toward_impact.normalized() * 90.0, 30, null,
				{"height":target.height + 18.0 * target.sprite_scale,"round":hit.cast.outrage_round,"total":hit.cast.outrage_total})
	elif move.has("slam_leap"):
		if hp_lost > 0 and hit.has("slam_landing"):
			hit.slam_landing.hit = true
			hit.slam_landing["hit_point"] = target.position
	elif move.get("discharge_fx", false):
		if hp_lost > 0:
			bursts.append(_discharge_event("hit", source, float(move.reach), target))
	elif move.get("sky_attack", false):
		if hp_lost > 0:
			_sky_event(&"hit", target, source.position, 37, {"critical":hit.get("critical", false)})
	elif move.get("four_ground_lunge", false):
		if hp_lost > 0:
			_four_event(int(move.official_move_id), &"hit", target.position, source.position, 30, target,
				{"direction":-toward_impact,"amount":hp_lost})
	elif move.has("seven_lunge"):
		if hp_lost > 0:
			_seven_lunge_event(int(move.official_move_id), &"hit", target.position, source.position, 29, target)
			if move.seven_lunge == "dragon_tail" and target.hp > 0:
				hit["seven_dragon_tail"] = true
	elif move.has("six_lunge"):
		if hp_lost > 0:
			_lunge_event(int(move.official_move_id), &"hit", target.position, source.position, 36 if move.six_lunge == "brave_bird" else 24, target)
	elif move.has("close_vfx"):
		if hp_lost > 0:
			var contact := CloseTechnique.event(move.close_vfx, "hit", target, -toward_impact)
			contact["critical"] = hit.get("critical", false)
			contact["power"] = power
			bursts.append(contact)
	elif move.has("directional_rush_fx"):
		var style: String = move.directional_rush_fx
		_burst(target.position, Rush.TINT[style], "directional_rush_hit", -toward_impact.normalized(),
			Rush.CONTACT_LIFE, 0.0, null, target.height + 25.0 * target.sprite_scale)
		bursts.back().merge({"style": style, "critical": hit.get("critical", false)})
	elif move.has("martial_fx"):
		var style: String = move.martial_fx
		var lift := 9.0 if style == "low_sweep" else 30.0
		_burst(target.position, Martial.COLORS[style], "martial_hit", -toward_impact.normalized(),
			9 if hit.get("intermediate",false) else 19, 0.0, null, target.height + lift*target.sprite_scale)
		bursts.back().merge({"style":style,"second":hit.get("followup",false),
			"wall":hit.get("shattered",false),"critical":hit.get("critical",false)})
	elif move.has("ram_fx"):
		_burst(target.position, Color.WHITE, "ram_hit", -toward_impact.normalized(),
			Ram.LIFE[move.ram_fx], move.ram_fx, null, target.height + 28.0 * target.sprite_scale)
	elif hit.has("onslaught_shot"):
		if hp_lost > 0:
			var life := 16 if move.onslaught_ranged == "rock_blast" else 27
			var onslaught_shot: Dictionary = hit.onslaught_shot
			_onslaught_shot_event(onslaught_shot, "impact", life)
			if move.onslaught_ranged == "tri_attack" and _tri_beam_actor_active(target) and _tri_beam_actor_active(source):
				var contact: Vector2 = onslaught_shot.position
				_five_event("tri_attack", "sustain", source.position, contact, TRI_LINK_FRAMES, target,
					{"source":source, "offset":contact - target.position,
					 "lift_offset":float(onslaught_shot.height) + 30.0 - target.height})
	elif hit.has("legendary_shot"):
		_finish_legendary(hit.legendary_shot, hp_lost > 0, critical)
	elif hit.has("five_shot"):
		_finish_five_stream(hit.five_shot, hp_lost > 0)
		if hp_lost > 0:
			_burst(target.position, Color.WHITE, "five_hit", -toward_impact.normalized(),
				24, 0.0, null, target.height + 28.0 * target.sprite_scale)
			bursts.back().merge({"style":move.five_style, "spout_ratio":hit.cast.get("spout_ratio", 1.0)})
			hit["five_hit"] = bursts.back()
	elif move.get("starter_ultimate",false):
		pass # Independent terminal art follows the real HP/substitute receipt.
	elif move.get("ten_move",false):
		pass # Presentation is generated from an actual resolved hit below.
	elif move.get("kinetic_six",false):
		pass # Receipt-driven hit/retract/confusion are settled after _apply_hit.
	elif move.get("voice_vacuum_speed",false):
		if hp_lost > 0:
			var phase: String="hit_%d"%int(hit.vvs_hit) if multi_blink else "hit"
			_vvs.event(self,move,phase,source.position,target.position,target.height,target,
				9 if multi_blink and hit.intermediate else 21)
	elif move.get("followup_field",false):
		if hp_lost > 0: _field_moves.event(self,int(move.official_move_id),"hit",source,target,36)
	elif move.get("starter_signature",false):
		if hp_lost > 0:
			_signature.confirm_hit(self,hit,source,target,defense_id)
	elif move.get("hyper_voice_fx",false):
		if hp_lost > 0:
			_four_event(304,&"hit",target.position,source.position,22,target)
	elif move.get("seven_ranged",false):
		if hp_lost > 0:
			var seven_id := int(move.official_move_id)
			_seven_event(seven_id,&"hit",target.position,source.position,33,target,
				{"hp_ratio":hit.get("cast",{}).get("eruption_ratio",1.0)})
			if seven_id in [225,595]:
				_seven_streams.append({"id":seven_id,"source":source,"victim":target,
					"at":hit.get("impact_point",target.position),"height":hit.get("impact_height",0.0),
					"start":frame_number,"life":27 if seven_id == 225 else 31})
	elif move.get("six_ranged", false):
		if hp_lost > 0:
			var six_id := int(move.official_move_id)
			if six_id == 441:
				hit["gunk_hp_contact"] = true
			if six_id == 326 and target.hp > 0:
				_six_catches[target] = {"start":frame_number, "source":source}
			else:
				_six_event(six_id, &"hit", target.position, source.position, 31, target)
	elif move.has("lens_beam_fx"):
		if hp_lost > 0:
			_burst(target.position, Color.WHITE, "lb_hit", -toward_impact.normalized(),
				18, 0.0, null, target.height + LensBeam.LIFT * target.sprite_scale)
			bursts.back().merge({"style":move.lens_beam_fx, "victim":target})
	elif move.has("volley_fx"):
		_burst(target.position, Color.WHITE, "volley_hit", -toward_impact.normalized(),
			Volley.LIFE[move.volley_fx], 0.0, null, target.height+32.0*target.sprite_scale)
		bursts.back().merge({"style":move.volley_fx,"victim":target,"strong":strong_brine,"weather":_active_weather(),
			"critical":hit.get("critical", false)})
	elif move.has("blade_fx"):
		for swing in bursts:
			if swing.kind == "blade_swing" and is_same(swing.swing_cast, hit.get("cast")):
				swing.hit = true
				break
		if move.blade_fx in ["shadow_claw","cut"]:
			var ghost: bool = move.blade_fx == "shadow_claw"
			_burst(target.position, Color.WHITE, "ghost_rift" if ghost else "cut_rift",
				-toward_impact, 16, 0.68 if ghost else 0.92, null, target.height + 32.0 * target.sprite_scale)
	elif move.has("charged_fx"):
		for swing in bursts:
			if swing.kind == "charged_swing" and is_same(swing.swing_cast, hit.get("cast")):
				swing.left = 0
		_burst(target.position, Electric.SUN, "charged_hit", -toward_impact, Charged.Element.LIFE.get(move.charged_fx, 14), 0.0, null, target.height + 32.0 * target.sprite_scale)
		bursts.back().merge({"style":move.charged_fx, "origin":source.position, "origin_lift":source.height + 33.0})
	elif move.has("electric_fx"):
		var key: String = move.electric_fx
		_burst(target.position, Electric.SUN, "electric_hit", -toward_impact, Electric.LIFE[key], 0.0,
			null, target.height + 32.0 * target.sprite_scale)
		bursts.back().merge({"electric_fx":key, "grounded":target.grounded(), "origin":source.position,
			"origin_lift":source.height + 32.0 * source.sprite_scale})
	elif move.has("ambush_frames"):
		_burst(_ambush_target_center(target), AMBUSH_GLEAM, "ambush_hit",
			source.attack_direction, AMBUSH_HIT_FRAMES, 0.0, move.ambush_frames)
		_burst(target.position, AMBUSH_VIOLET, "ambush_ring", Vector2.ZERO, 18, 0.0)
	elif move.has("leaf_crescent_frames"):
		_burst(_leaf_contact_center(target), LEAF_LIME, "leaf_hit", source.attack_direction,
			LEAF_HIT_FRAMES, 0.0, move.leaf_crescent_frames)
	elif move.get("dash_style", "") == "x_scissor":
		_burst(target.position, XScissorEffect.CYAN, "x_scissor_impact", source.attack_direction,
			XScissorEffect.IMPACT_FRAMES, target.height)
	elif move.get("dash_style", "") == "metal_claw":
		var size := clampf(target.sprite_scale / Fighter.ARENA_SPRITE_SCALE, 0.95, 1.26)
		_burst(target.position, MetalClawEffect.SILVER, "metal_claw_impact", -toward_impact,
			MetalClawEffect.IMPACT_FRAMES, size, null, target.height + 34.0 * target.sprite_scale)
	elif move.has("close_combat_frames"):
		var center := target.position - ArenaArt.visual_lift(target.height + target.sprite_scale * 32.0)
		_burst(center, CLOSE_COMBAT_WHITE, "close_combat_impact", source.attack_direction,
			CLOSE_COMBAT_HIT_FRAMES, 0.0, move.close_combat_frames)
		_burst(target.position, CLOSE_COMBAT_GOLD, "close_combat_floor", Vector2.RIGHT,
			CLOSE_COMBAT_HIT_FRAMES, 0.0)
	elif move.has("aerial_ace_frames"):
		var center := target.position - ArenaArt.visual_lift(target.height + target.sprite_scale * 30.0)
		_burst(center, AERIAL_ACE_WHITE, "aerial_ace_hit", source.attack_direction,
			AERIAL_ACE_HIT_FRAMES, 0.0, move.aerial_ace_frames)
		_burst(target.position, AERIAL_ACE_ICE, "aerial_ace_shock", Vector2.RIGHT, AERIAL_ACE_HIT_FRAMES, 0.0)
	elif move.has("flare_blitz_frames"):
		if hp_lost > 0:
			flame_charges[source].ignite_impact(target, frame_number)
	elif move.get("dash_style", "") == "flame_charge":
		flame_charges[source].ignite_impact(target, frame_number)
	elif move.get("dash_style", "") == "liquidation":
		liquidations[source].strike(target, source.attack_direction, frame_number)
	elif move.get("dash_style", "") == "high_horsepower":
		_burst(target.position, Color.WHITE, "horsepower_impact", source.attack_direction,
			HorsepowerEffect.IMPACT_FRAMES, 0.0, null, target.height)
	elif move.get("dash_style", "") == "blaze_kick":
		_burst(target.position, Color.WHITE, "blaze_kick_impact", source.attack_direction,
			BlazeKickEffect.IMPACT_FRAMES, 0.0, null, target.height)
	elif move.get("hydro_pump", false):
		_burst(target.position, type_color("water"), "hydro_impact", -toward_impact,
			HydroPumpEffect.IMPACT_FRAMES, 0.0, null, target.height)
	elif hit.has("surf_wave"):
		hit.surf_wave.hit_frame = frame_number
	elif hit.has("gleam_contact"):
		_burst(hit.gleam_contact, Color.WHITE, "gleam_impact", -toward_impact, Gleam.IMPACT_FRAMES,
			clampf(target.sprite_scale / Fighter.ARENA_SPRITE_SCALE, 0.9, 1.3), null, hit.gleam_height)
	elif hit.has("aura_sphere_contact"):
		_burst(hit.aura_sphere_contact, AuraSphereEffect.PALE, "aura_sphere_impact", -toward_impact,
			AuraSphereEffect.IMPACT_FRAMES, 0.0, null, float(hit.aura_sphere_height))
	elif move.has("pulse_frames"):
		var direction := -toward_impact
		var center: Vector2 = hit.get("pulse_contact", target.position)
		center -= ArenaArt.visual_lift(float(hit.get("pulse_lift", target.height + 27.0 * target.sprite_scale)))
		_burst(center, move.get("pulse_tint", Color.WHITE), "pulse_impact", direction,
			PULSE_IMPACT_FRAMES, 0.0, move.pulse_frames)
		_burst(target.position, move.pulse_color, "pulse_shock", Vector2.RIGHT, PULSE_IMPACT_FRAMES, 0.0)
	elif move.get("gold_shuriken", false):
		_burst(target.position, Color.WHITE, "gold_water_columns", Vector2.ZERO, GoldenShurikenEffect.IMPACT_LIFE, 0.0)
	elif hit.has("ice_effect"):
		hit.ice_effect.impact_frame = frame_number
	elif hit.has("energy_ball_contact"):
		_burst(hit.energy_ball_contact, Color.WHITE, "energy_ball_impact", -toward_impact,
			EnergyBallEffect.IMPACT_FRAMES, hit.energy_ball_height)
	elif hit.has("air_cutter_contact"):
		_burst(hit.air_cutter_contact, Color.WHITE, "air_cutter_impact", -toward_impact,
			AirCutterEffect.IMPACT_FRAMES, 0.0, move.air_cutter_frames, target.height)
	elif hit.has("water_gun_contact"):
		_burst(hit.water_gun_contact, Color.WHITE, "water_gun_impact", -toward_impact,
			WaterGunEffect.IMPACT_FRAMES, 0.0, move.water_gun_frames, target.height)
	elif hit.has("seed_bomb_contact"):
		_burst(hit.seed_bomb_contact, Color.WHITE, "seed_bomb_impact", -toward_impact,
			SeedBombEffect.IMPACT_FRAMES, 0.0, move.seed_bomb_frames, float(hit.seed_bomb_height))
	elif hit.has("leaf_storm_contact"):
		_burst(hit.leaf_storm_contact, Color.WHITE, "leaf_storm_impact", -toward_impact,
			LeafStormEffect.IMPACT_FRAMES, 0.0, move.leaf_storm_frames, float(hit.leaf_storm_height))
	elif hit.has("power_whip_contact"):
		_burst(hit.power_whip_contact, Color.WHITE, "power_whip_impact", -toward_impact,
			PowerWhipEffect.IMPACT_FRAMES, 0.0, null, float(hit.power_whip_height))
	elif hit.has("psyshock_contact"):
		_burst(hit.psyshock_contact, Color.WHITE, "psyshock_impact", -toward_impact,
			PsyshockEffect.IMPACT_FRAMES, 0.0, null, float(hit.psyshock_height))
	elif hit.has("magical_leaf_contact"):
		_burst(hit.magical_leaf_contact, Color.WHITE, "magical_leaf_impact", -toward_impact,
			MagicalLeafEffect.IMPACT_FRAMES, 0.0, null, float(hit.magical_leaf_height))
	elif hit.has("rock_slide_contact"):
		_burst(hit.rock_slide_contact, Color.WHITE, "rock_slide_impact", -toward_impact,
			RockSlideEffect.IMPACT_FRAMES, 0.0, null, float(hit.rock_slide_height))
		bursts.back()["grounded"] = target.grounded()
	elif move.has("fire_blast_frames"):
		_burst(target.position, Color.WHITE, "fire_blast_impact", -toward_impact,
			FireBlastEffect.IMPACT_FRAMES, 0.0, move.fire_blast_frames, target.height)
	elif splash != null:
		var splash_center := target.position - ArenaArt.visual_lift(22.0 * target.sprite_scale + target.height)
		_burst(splash_center, type_color(move.type), "water_splash", Vector2.RIGHT, SPLASH_FRAME_COUNT, 0.0, splash)
	elif impact != null:
		var center := target.position - ArenaArt.visual_lift(24.0 * target.sprite_scale + target.height)
		var scale := target.sprite_scale / Fighter.ARENA_SPRITE_SCALE
		_burst(center, Color.WHITE, "impact_frames", Vector2.RIGHT, IMPACT_FRAME_COUNT, scale, impact)
	else:
		var center := target.position - ArenaArt.visual_lift(23.0 + target.height)
		_burst(center, type_color(move.type), "hit", Vector2.RIGHT, 16, 22.0)
	if hp_lost > 0:
		var phase_cast: Dictionary = hit.get("cast", {})
		var outrage_prefinal: bool = (move.get("outrage_fx", false) or move.get("petal_dance_fx",false)) and (
			int(phase_cast.get("outrage_round", 1)) < int(phase_cast.get("outrage_total", 1)))
		if outrage_prefinal:
			# Keep real hurt/impact feedback without queuing or redirecting any retreat.
			# This is not an intermediate combat hit: type changes and other rules still run.
			target.hit_flash = 11
			if not target.hit_retreat_pending and target.hit_retreat_left == 0 and target.break_left == 0:
				target._face_hit(toward_impact.normalized())
				target.hit_pose_clock = 0
			_present_hit_contact(hit, -toward_impact)
		elif hit.get("intermediate",false) and (target.hp > 0 or multi_blink):
			target.incoming_hit_direction = toward_impact.normalized()
			target.hit_flash = 3
			target.hit_pose_clock = 0
			target.hit_pose_hold_frames = 1
			if hit.get("broke_stamina",false): target.break_impact_direction = Vector2.ZERO
		else:
			target.react_to_hit(toward_impact)
			_present_hit_contact(hit, -toward_impact)
	var number_offset := Vector2.ZERO
	if hit.get("intermediate",false) or hit.get("followup",false):
		number_offset.x = -54.0 if hit.get("intermediate",false) else 54.0
	_show_damage(target, str(damage),
		Color("#ffd166") if critical else (Color("#ffe49c") if type_multiplier > 1.0 else Color.WHITE), number_offset)
	if critical:
		damage_numbers.back()["critical"] = true
		_show_feedback(target, "击中要害", Color("#ffd166"))
	if move.get("close_vfx") == "head_smash" and hit.has("recoil_hp"):
		hit["damage_number"] = damage_numbers.back()
	var aerial_bonus := float(hit.get("power_multiplier", 1.0))
	if aerial_bonus > 1.0:
		_show_feedback(source, "空中强化 +%d%%" % roundi((aerial_bonus - 1.0) * 100.0), Color("#9fe8ff"))
	if type_multiplier > 1.0:
		_show_feedback(target, "效果拔群", Color("#ffe07a"))
	elif type_multiplier < 1.0:
		_show_feedback(target, "效果不佳", Color("#c9d6e8"))
	if hp_lost > 0 and hit.has("onslaught_shot") and move.get("onslaught_ranged", "") == "rock_blast":
		# Every real rock has its own receipt even when a replay advances faster than wall time.
		_move_audio.rush_impact(self, move, type_multiplier)
	elif hp_lost > 0 and _hit_sound_frame != frame_number and Time.get_ticks_msec() - _last_impact_ms >= 100:
		_last_impact_ms = Time.get_ticks_msec()
		# 同帧仅一次命中音；两招的轻、重接触音替代通用克制音，不叠播。
		_hit_sound_frame = frame_number
		if _move_audio.has_impact(move):
			_move_audio.rush_impact(self, move, type_multiplier)
		elif type_multiplier > 1.0:
			_play_effect_sound(Sfx.HIT_SUPER, -11.0)
		elif type_multiplier < 1.0:
			_play_effect_sound(Sfx.HIT_WEAK, -15.0)
		else:
			_play_effect_sound(Sfx.HIT_NORMAL, -13.0)
	last_notice = "%s  %s" % [source.species.name, move.name]
	if power_multiplier > 1.0:
		last_notice += "  空中强化 +%d%%" % roundi((power_multiplier - 1.0) * 100.0)
	if type_multiplier > 1.0:
		last_notice += "  效果绝佳"
	elif type_multiplier < 1.0:
		last_notice += "  效果一般"
	notice_left = 93
	if hp_lost > 0:
		_record_item_theft_fact(hit, source, target, move, hp_lost, actual_contact_now)
		if move.get("ten_move",false):_ten_contact(hit,false)
	return true


func _ten_contact(hit:Dictionary,substitute:bool)->void:
	var id:=int(hit.move.official_move_id)
	if id not in [229,282,369]:return
	var receipt:Dictionary=_ten_secondary.after_contact(self,hit,substitute)
	if not receipt.get("spin_removed",[]).is_empty():
		_ten.event(self,229,"cleanse",hit.source,hit.source,28,{"removed":receipt.spin_removed})
	if not String(receipt.get("knocked_item","")).is_empty():
		_ten.event(self,282,"drop",hit.source,hit.target,30,{"item_texture":HeldItems.icon(receipt.knocked_item),"item_id":receipt.knocked_item})


func _ten_pivot_committed(source,_target)->void:
	_ten.recall(self,source)


func _present_hit_contact(hit: Dictionary, direction: Vector2) -> void:
	var move: Dictionary = hit.move
	var target: Fighter = hit.target
	var dash_style: String = move.get("dash_style", "")
	var heavy: bool = move.has("slam_leap") or move.get("electric_fx") == "thunder" or dash_style in ["head_smash", "cross_chop", "brick_break", "double_kick", "dragon_claw", "crunch", "liquidation", "high_horsepower", "flare_blitz", "close_combat"] or (
		move.get("hydro_pump", false) or (hit.has("rock_slide_contact") and target.grounded()))
	target.hit_pose_hold_frames = 3 if heavy else 2
	var point: Vector2 = hit.get("impact_point", target.position)
	var lift: float = hit.get("impact_height", target.height + 26.0 * target.sprite_scale)
	hit["impact_point"] = point
	hit["impact_height"] = lift
	var strength := ImpactBeat.Strength.HEAVY if heavy else ImpactBeat.Strength.NORMAL
	impact_beat.queue_impact(frame_number, strength, point, lift, direction, not hit.has("legendary_shot") and not move.get("starter_ultimate",false) and not hit.get("frenzy_accuracy_passed",false))
	if move.get("close_vfx") == "bulldoze":
		return  # The compact stomp does not shake the entire camera.
	if heavy:
		_start_camera_shake(direction, 10, 18.0, SHAKE_HEAVY)
	else:
		_start_camera_shake(direction, 6, 3.0 if (move.get("electric_fx") == "thunder_shock" or dash_style == "scratch") else 10.0, SHAKE_LIGHT)


func _computer_input() -> Dictionary:
	var input := {"direction": Vector2.ZERO, "slot": -1, "jump": false}
	if fighters.is_empty() or not result.is_empty() or not _trainer_entrance.swaps[1].is_empty():
		return input
	if _absent(0) and not enemy.phantom_hidden:
		return input
	if enemy.phantom_hidden:
		if enemy.phantom_slot >= 0 and enemy.cooldowns[enemy.phantom_slot] <= 1 and enemy.can_act():
			input.slot = enemy.phantom_slot
		return input
	if enemy.recharge_left > 0:
		return input
	if enemy.sky_slot >= 0:
		var to_player := player.position - enemy.position
		input.direction = _computer_movement(to_player,to_player.length(),false)
		var m := enemy.equipped_move(enemy.sky_slot)
		if enemy.cooldowns[enemy.sky_slot] <= 1 and enemy.can_act() and enemy.can_start_move_at_height(m) and (
				player.hp > 0 and _trainer_entrance.swaps[0].is_empty()):
			input.slot = enemy.sky_slot
		return input
	if enemy.action_slot >= 0 and enemy.move_at(enemy.action_slot).kind == "ground":
		return input
	var offset := player.position - enemy.position
	var distance := offset.length()
	var has_ranged := false
	var ranged_ready := false
	var discharge_ready := false
	for slot in range(enemy.moves.size()):
		if not _slot_item_usable(enemy, slot) or not enemy.solar_charge.allows(slot):
			continue
		var move := enemy.equipped_move(slot)
		if move.kind in RANGED_KINDS:
			has_ranged = true
			if enemy.cooldowns[slot] <= AI_RANGED_RECHARGE_WAIT:
				ranged_ready = true
		elif move.get("discharge_fx", false) and enemy.cooldowns[slot] == 0 and Status.blocked(enemy, move) == "":
			discharge_ready = true
	# Don't orbit beyond the footprint when the only ready attack is radial.
	if discharge_ready and not ranged_ready:
		has_ranged = false
	ai_regaining_stamina = enemy.stamina < (
		AI_STAMINA_RECOVERED if ai_regaining_stamina else AI_STAMINA_LOW)
	input.direction = _computer_movement(offset, distance, has_ranged)
	if enemy.flight_state == Fighter.FlightState.FLYING and (ai_regaining_stamina
			or frame_number - enemy.flight_started >= AI_FLIGHT_HOLD_FRAMES):
		input.jump = true
		return input
	if not enemy.can_act():
		return input
	var waiting := ai_attack_pause > 0
	ai_attack_pause = maxi(0, ai_attack_pause - 1)
	var can_rise := enemy.can_start_height_action()
	if can_rise:
		for stone in _stone_spines:
			if stone.target != enemy:
				continue
			var until_spike := int(stone.arrives) - frame_number
			if (until_spike > Fighter.JUMP_TAKEOFF_FRAMES and until_spike <= 13
					and _stone_edge_contains(stone.move, stone.cast.stone_endpoint, stone.cast.stone_aim, enemy.position)):
				input.jump = true
				return input
		for wave in surf_waves:
			if wave.target == enemy and frame_number - wave.release_frame >= AI_REACTION_FRAMES:
				var until_contact := wave.frames_until_contact(frame_number, enemy.position)
				if until_contact > Fighter.JUMP_TAKEOFF_FRAMES and until_contact <= 13.0:
					input.jump = true
					return input
	if player.action_slot >= 0 and can_rise and (
			player.action_started != ai_ground_action_seen and frame_number - player.action_started >= AI_REACTION_FRAMES):
		var threat: Dictionary = player.move_at(player.action_slot)
		if threat.kind == "ground" and not threat.get("discharge_fx", false):
			var until_contact := float(player.windup_left)
			var in_range := true
			if player.pending_cast.has("stone_endpoint"):
				var endpoint: Vector2 = player.pending_cast.stone_endpoint
				until_contact += _stone_spine_frames(player.position.distance_to(endpoint))
				in_range = _stone_edge_contains(threat, endpoint, player.pending_cast.stone_aim, enemy.position)
			elif player.pending_cast.has("slam"):
				var slam: Dictionary = player.pending_cast.slam
				in_range = slam.committed and enemy.position.distance_to(slam.center) <= slam.radius
			elif threat.has("wave_speed"):
				until_contact += distance * 60.0 / float(threat.wave_speed)
			else:
				in_range = threat.get("arena_wide", false) or distance <= BulldozeArea.reach(threat, player.position)
			if in_range and until_contact > Fighter.JUMP_TAKEOFF_FRAMES and until_contact <= 14.0:
				ai_ground_action_seen = player.action_started
				input.jump = true
				return input
	if waiting or ai_regaining_stamina or frame_number < AI_OPENING_FRAMES:
		return input
	var slot := _computer_attack_slot(distance, offset)
	if slot != -1:
		input.slot = slot
		var move := _input_move(enemy, slot)
		if move.kind == "ground":
			input.direction = Vector2.ZERO
		elif move.kind == "dash" and not move.get("locked_dash", false) and not move.get("dash_to_boundary", false):
			input.direction = offset.normalized()
	return input


func _computer_attack_slot(distance: float, offset: Vector2) -> int:
	if Tempo.truant_blocks(enemy, frame_number):
		return -1
	if _needs_struggle_for(enemy):
		var struggle := Roster.get_move("struggle")
		return 0 if enemy.struggle_cooldown == 0 and _computer_contact_in_range(struggle, distance, offset) else -1
	var best_slot := -1
	var best_score := -INF
	var ranged_recharging := false
	var whiff_age := frame_number - ai_player_whiff_frame
	var can_punish := whiff_age >= AI_REACTION_FRAMES and whiff_age <= AI_WHIFF_WINDOW
	for slot in range(enemy.moves.size()):
		if not _slot_item_usable(enemy, slot) or not enemy.solar_charge.allows(slot):
			continue
		var move := enemy.equipped_move(slot)
		if Status.blocked(enemy,move) != "" or _damp_blocks(enemy,player,move): continue
		if move.name == "铁滚轮" and terrain.kind == "": continue
		if (not enemy.solar_charge.active() and enemy.stamina <= float(move.stamina) + 4.0) or not enemy.can_start_move_at_height(move):
			continue
		var cooldown := enemy.cooldowns[slot]
		var ranged: bool = move.kind in RANGED_KINDS
		if cooldown > 0:
			if ranged and cooldown <= AI_RANGED_RECHARGE_WAIT:
				ranged_recharging = true
			continue
		var locked: bool = move.get("locked_dash", false) or move.get("speed_blink",false) or move.get("shadow_runner",false)
		var score: float
		if move.get("requires_target_attack", false) and (
				player.action_slot < 0 or player.move_at(player.action_slot).category == "status"):
			continue
		if move.kind == "status":
			var effect: String = move.get("status_effect", "")
			if effect == "transform" and not _transformed.has(enemy) and not _transformed.has(player):
				score = 50.0
			elif effect == "harden" and int(enemy.stages.defense) < 2:
				score = 17.0
			elif move.name == "清除浓雾" and terrain.kind != "":
				score = 24.0
			elif move.has("terrain") and move.terrain != terrain.kind:
				score = 24.0
			elif move.has("weather") and move.weather != weather.kind:
				score = 24.0
			elif _useful_stages(enemy, move.get("self_stages", {})) or _useful_stages(player, move.get("target_stages", {})):
				score = 19.0
			else:
				continue
		elif ranged:
			if move.get("followup_field",false) and move.official_move_id == 73 and (player.effects.has("寄生种子") or "grass" in player.battle_types):
				continue
			if move.get("status_effect") == "string_shot" and int(player.stages.speed) <= -4:
				continue
			score = 29.0 if move.get("status_effect") == "string_shot" else (34.0 if move.kind == "projectile" else 30.0)
		elif locked:
			if enemy.stamina <= float(move.stamina) + DODGE_STAMINA:
				continue
			score = 27.0 if distance <= AI_CLOSE_ENGAGEMENT_DISTANCE else 20.0
		elif _computer_contact_in_range(move, distance, offset):
			score = 39.0 if move.has("wave_speed") else 43.0
		else:
			continue
		if can_punish and not ranged and distance <= AI_CLOSE_ENGAGEMENT_DISTANCE and float(move.windup) <= 0.20:
			score += 14.0
		score -= float(move.windup) * 12.0
		if score > best_score:
			best_score = score
			best_slot = slot
	if best_slot >= 0 and distance > AI_CLOSE_ENGAGEMENT_DISTANCE and ranged_recharging and (
			enemy.moves[best_slot].get("locked_dash", false)):
		return -1
	return best_slot


func _computer_movement(offset: Vector2, distance: float, has_ranged: bool) -> Vector2:
	var mode := AiMovement.ORBIT
	if ai_regaining_stamina:
		mode = AiMovement.RETREAT
	elif has_ranged:
		var retreat_distance := AI_RANGED_RETREAT_DISTANCE + (40.0 if ai_move_mode == AiMovement.RETREAT else 0.0)
		var approach_distance := AI_RANGED_APPROACH_DISTANCE - (65.0 if ai_move_mode == AiMovement.PRESS else 0.0)
		if distance < retreat_distance:
			mode = AiMovement.RETREAT
		elif distance > approach_distance and ai_attack_pause == 0:
			mode = AiMovement.PRESS
	else:
		var contact_distance := 0.0
		for move in enemy.moves:
			if move.kind in ["melee", "ground"] and move.has("reach"):
				contact_distance = maxf(contact_distance, BulldozeArea.reach(move, enemy.position) - 6.0)
		if contact_distance == 0.0:
			contact_distance = 75.0
		if ai_attack_pause > 0 and distance < contact_distance + 23.0:
			mode = AiMovement.RETREAT
		elif ai_attack_pause == 0 and distance > contact_distance + (0.0 if ai_move_mode == AiMovement.PRESS else 13.0):
			mode = AiMovement.PRESS
	if mode == ai_move_mode and frame_number < ai_move_until and not ai_move_direction.is_zero_approx() and (
			_distance_to_boundary(enemy.position, ai_move_direction.normalized(), FLOOR) >= 8.0):
		return ai_move_direction

	var toward := offset.normalized() if distance > 0.1 else enemy.facing
	var lateral := toward.orthogonal() * ai_orbit_side
	var side_room := _distance_to_boundary(enemy.position, lateral, FLOOR)
	var other_room := _distance_to_boundary(enemy.position, -lateral, FLOOR)
	if side_room < 48.0 and other_room > side_room:
		ai_orbit_side = -ai_orbit_side
		lateral = -lateral
		side_room = other_room
	var radial := Vector2.ZERO
	if mode == AiMovement.PRESS:
		radial = toward * 0.78
	elif mode == AiMovement.RETREAT and _distance_to_boundary(enemy.position, -toward, FLOOR) >= 18.0:
		radial = -toward * 0.78
	elif mode == AiMovement.ORBIT and not has_ranged and ai_attack_pause == 0:
		radial = toward * 0.24
	ai_move_direction = radial + lateral * 0.60
	if side_room < 18.0 and _distance_to_boundary(enemy.position, ai_move_direction.normalized(), FLOOR) < 8.0:
		ai_move_direction = enemy.position.direction_to(FLOOR.get_center()) * 0.70
	ai_move_mode = mode
	ai_move_until = frame_number + randi_range(AI_MIN_MOVE_FRAMES, AI_MAX_MOVE_FRAMES)
	return ai_move_direction


func _computer_contact_in_range(move: Dictionary, distance: float, offset: Vector2) -> bool:
	if move.get("blast_burn_field",false):return enemy.grounded() and absf(player.height)<BlastBurnField.MAX_CONTACT_HEIGHT
	if move.get("sacred_area",false):
		return _height_contact(enemy,player) and Geometry2D.is_point_in_polygon(player.position,TenMoveRuntime.footprint(enemy.position))
	if move.get("frenzy_enclosure",false):return enemy.grounded() and player.grounded()
	if move.get("speed_blink",false) or move.get("shadow_runner",false): return _height_contact(enemy,player)
	if move.get("voice_vacuum_speed",false) and move.official_move_id==574:
		return distance <= float(move.reach) and _height_contact(enemy,player)
	if move.get("starter_signature",false) and move.kind == "ground":
		return player.grounded() if move.official_move_id == 778 else distance <= BulldozeArea.quarter_radius(enemy.position)
	if move.get("stone_edge_fx", false):
		return player.grounded()
	if move.get("discharge_fx", false):
		return distance <= float(move.reach) + 0.0001
	if move.kind == "ground" and (move.get("arena_wide", false) or move.has("wave_speed") or move.has("slam_leap")):
		return player.grounded()
	if not (player.grounded() if move.kind == "ground" else _height_contact(enemy, player)):
		return false
	if move.get("dash_to_boundary", false):
		var travel := _distance_to_boundary(enemy.position, enemy.facing, FLOOR)
		var approach := clampf(offset.dot(enemy.facing) - float(move.reach) * 0.5, 0.0, travel)
		return _direction_contact(enemy.position + enemy.facing * approach, player.position, enemy.facing, move)
	if move.get("close_vfx") == "bulldoze":
		return distance <= BulldozeArea.reach(move, enemy.position)
	var dash_margin := float(move.get("dash_distance", 57.0)) * 0.80 if move.kind == "dash" else 0.0
	return distance <= (float(move.reach) + dash_margin) * 0.94


static func type_color(type: String) -> Color:
	return TYPES.get(type, TYPES["normal"])[0]


func _burst(point: Vector2, color: Color, kind: String, direction: Vector2, time: int,
		span: float, texture: Texture2D = null, height := 0.0) -> void:
	bursts.append({"position": point, "color": color, "kind": kind, "direction": direction,
		"max": time, "left": time, "span": span, "texture": texture, "height": height})


func _show_damage(fighter: Fighter, amount: String, color: Color,
		offset := Vector2.ZERO, extra_lift := 0.0) -> void:
	damage_numbers.append({"position": fighter.position + offset,
		"lift": 64.0 * fighter.sprite_scale + fighter.height + extra_lift,
		"amount": amount, "color": color, "left": 38})


func _useful_stages(fighter: Fighter, changes: Dictionary) -> bool:
	for stat in changes:
		var stage := int(fighter.stages.get(stat, 0))
		if (int(changes[stat]) > 0 and stage < 2) or (int(changes[stat]) < 0 and stage > -2):
			return true
	return false


func _queue_hit_stages(hit: Dictionary) -> void:
	var move: Dictionary = hit.move
	if move.get("four_ground_lunge", false) and move.official_move_id == 534 and not hit.get("razor_shell_stage_eligible", false):
		return
	if Rules.forced(hit.source.ability_id,move) and not move.get("mandatory_self_cost",false) and not (move.get("kinetic_six",false) and move.official_move_id==315): return
	var self_changes: Dictionary = move.get("self_stages", move.get("self_attack_stages_on_hit", {}))
	var target_changes: Dictionary = move.get("target_stages", move.get("target_attack_stages_on_hit", {}))
	if move.get("status_effect", "") == "string_shot" and target_changes.is_empty():
		target_changes = {"speed": -2}
	var defense_id := Rules.defender(hit.source.ability_id,hit.target.ability_id, HeldItems.ability_protected(hit.target))
	if defense_id == 19 and move.category != "status": target_changes = {}
	if move.category != "status" and hit.source != hit.target and HeldItems.effect(hit.target) == "covert_cloak":
		target_changes = {}
	if self_changes.is_empty() and target_changes.is_empty():
		return
	var cast: Dictionary = hit.get("cast", {})
	var per_hit: bool = move.get("stage_per_hit", false)
	if not per_hit and cast.get("stages_checked", false):
		return
	if not per_hit:
		cast["stages_checked"] = true
	var chance := 100 if move.get("mandatory_self_cost",false) or (move.get("kinetic_six",false) and move.official_move_id==315) else Abilities.secondary_chance(hit.source.ability_id,move,int(move.get("stage_chance", 100)))
	if chance < 100 and hit_rng.randi_range(1, 100) > chance:
		return
	if not self_changes.is_empty():
		_pending_stages.append({"fighter": hit.source, "changes": self_changes, "beam":move.get("charged_fx") == "charge_beam",
			"seven_meteor_boost":move.get("seven_lunge") == "meteor_mash", "kinetic_overheat":move.get("kinetic_six",false) and move.official_move_id==315,"impact":hit.target.position,
			"source":hit.source,"cause":"move_self"})
	if not target_changes.is_empty() and not HeldItemRules.powder_blocked(hit.target, move):
		_pending_stages.append({"fighter": hit.target, "changes": target_changes, "opponent": hit.source != hit.target,"defense_id":defense_id,
			"source":hit.source,"cause":"move_target","pac_bulk_status":String(move.get("pac_bulk_key","")) if move.category=="status" else "","pac_feather":int(move.get("official_move_id",0))==297,"ten_tail":move.get("ten_move",false) and move.official_move_id==231,"signature_drum":move.get("starter_signature",false) and move.official_move_id == 778,
			"icy_wind":move.get("volley_fx")=="icy_wind" or move.get("martial_fx")=="low_sweep","arcane":move.get("volley_fx",""),
			"bubble":move.get("volley_fx")=="bubble_beam","crunch":move.get("charged_fx") == "crunch",
			"five_hit":hit.get("five_hit"), "muddy":move.get("five_style") == "muddy_water",
			"mystical_impact":hit.source if move.get("official_move_id",0) == 595 else null,
			"razor_impact":hit.source.position if hit.get("razor_shell_stage_eligible", false) else null,
			"close_vfx":move.get("close_vfx","")})


func _apply_attack_stage_changes(fighter: Fighter, changes: Dictionary, opponent := false, defense_id := -1,
		source: Fighter = null, cause := "") -> void:
	if defense_id < 0: defense_id = fighter.ability_id
	if source == null:
		var fighter_side := fighters.find(fighter)
		source = fighters[1 - fighter_side] if opponent and fighter_side >= 0 else fighter
	var stages_before: Dictionary = fighter.stages.duplicate(true)
	var requested_changes: Array[Dictionary] = []
	for requested_stat: String in changes:
		requested_changes.append({"stat": requested_stat, "amount": int(changes[requested_stat])})
	var batch := HeldItemRules.stage_batch_result({"holder": fighter, "source": source,
		"cause": cause, "changes": requested_changes, "stages_before": stages_before})
	var filtered_changes := {}
	for change: Dictionary in batch.get("changes", []):
		filtered_changes[String(change.get("stat", ""))] = int(change.get("amount", 0))
	if not batch.get("blocked_changes", []).is_empty():
		_announce_passive(fighter)
	if filtered_changes.is_empty():
		return
	var mist_target_side := fighters.find(fighter)
	if mist_target_side >= 0 and _mist_until[mist_target_side] >= frame_number and source != fighter:
		var allowed_changes := {}
		var blocked_by_mist := false
		for stat_key: String in filtered_changes:
			if int(filtered_changes[stat_key]) < 0:
				blocked_by_mist = true
				continue
			allowed_changes[stat_key] = filtered_changes[stat_key]
		if blocked_by_mist:
			_show_feedback(fighter, "白雾  防止能力下降", Color("#cfefff"))
		filtered_changes = allowed_changes
		if filtered_changes.is_empty():
			return
	var lowered := false
	var batch_had_negative := false
	var gains_positive := {}
	for stat: String in filtered_changes:
		var requested: int = filtered_changes[stat]
		if requested == 0 or not STAGE_LABELS.has(stat):
			continue
		# White Herb is a direct reset to neutral. Contrary and other stage
		# modifiers do not turn its restoration into another stat drop.
		if cause != "white_herb":
			requested = Rules.stage_delta(defense_id,stat,requested,opponent)
		if requested == 0:
			_announce_passive(fighter)
			continue
		var actual := fighter.change_attack_stage(stat, requested)
		lowered = lowered or actual < 0
		batch_had_negative = batch_had_negative or actual < 0
		if actual > 0:
			gains_positive[stat] = int(gains_positive.get(stat, 0)) + actual
		if stat == "speed" and actual != 0:
			_update_effective_speed(fighter)
		var label: String = STAGE_LABELS[stat]
		if actual < 0: Status.say(self,fighter,"的%s下降了%d级" % [label,-actual],true)
		var message: String
		if actual == 0:
			message = label + ("已升至最高" if requested > 0 else "已降至最低")
		else:
			var emphasis: String = ["", "大幅", "巨幅"][mini(absi(actual), 3) - 1]
			message = label + emphasis + ("上升" if actual > 0 else "下降")
		_show_feedback(fighter, message, Color("#ffba90") if requested > 0 else Color("#a5d8ff"))

	if batch_had_negative:
		var restore_result := HeldItemRules.stage_batch_result({"holder": fighter,
			"source": source, "cause": cause, "changes": requested_changes,
			"stages_before": stages_before, "stages_after": fighter.stages.duplicate(true)})
		if restore_result.get("consume", false):
			var consumed := _consume_held_item(fighter, String(restore_result.get("effect", "clear_negative_stages")))
			if not consumed.is_empty():
				_apply_attack_stage_changes(fighter, restore_result.get("restore", {}), false,
					fighter.ability_id, fighter, "white_herb")

	if not gains_positive.is_empty() and cause != "mirror_herb" and cause != "white_herb" and fighter.hp > 0:
		var staged_side := fighters.find(fighter)
		if staged_side >= 0 and not _absent(staged_side):
			var mirror_holder: Fighter = fighters[1 - staged_side]
			if mirror_holder != null and mirror_holder.hp > 0 and not _absent(1 - staged_side) \
					and HeldItems.effect(mirror_holder) == "mirror_herb":
				_pending_mirror_herb.append({"holder": mirror_holder, "source": fighter,
					"gains": gains_positive.duplicate()})
	if batch_had_negative and cause not in ["white_herb", "reset", "stat_reset", "clear_stages"] \
			and HeldItems.effect(fighter) == "eject_pack":
		_queue_item_swap("eject_pack", fighter, source, {}, {})
	if opponent and lowered and fighter.hp > 0 and fighter.ability_id in [128, 172]:
		_announce_passive(fighter)
		_apply_attack_stage_changes(fighter, {"attack": 2} if fighter.ability_id == 128 else {"special_attack": 2},
			false, fighter.ability_id, fighter, "reactive_ability")


func _note_mental_herb_cure(fighter: Fighter) -> void:
	if fighter != null and not _mental_herb_frame_clears.has(fighter):
		_mental_herb_frame_clears.append(fighter)


func _flush_mental_herb_frame_clears() -> void:
	if _mental_herb_frame_clears.is_empty():
		return
	for holder in _mental_herb_frame_clears.duplicate():
		if holder == null or not is_instance_valid(holder) or holder.hp <= 0:
			continue
		for mental_key in ["着迷", "挑衅", "再来一次", "无理取闹", "定身法", "回复封锁"]:
			if holder.effects.has(mental_key):
				Status.clear(self, holder, mental_key, false)
	_mental_herb_frame_clears.clear()


func _process_pending_mirror_herb() -> void:
	if _pending_mirror_herb.is_empty():
		return
	var pending := _pending_mirror_herb.duplicate(true)
	_pending_mirror_herb.clear()
	for req: Dictionary in pending:
		var holder: Fighter = req.get("holder")
		if holder == null or not is_instance_valid(holder) or holder.hp <= 0:
			continue
		if HeldItems.effect(holder) != "mirror_herb":
			continue
		var copy := {}
		var gains: Dictionary = req.get("gains", {})
		for stat: String in gains:
			var delta := int(gains[stat])
			if delta <= 0:
				continue
			var room := Fighter.ATTACK_STAGE_LIMIT - int(holder.stages.get(stat, 0))
			if room > 0:
				copy[stat] = mini(delta, room)
		if copy.is_empty():
			continue
		var consumed := _consume_held_item(holder, "mirror_herb")
		if consumed.is_empty():
			continue
		var mirror_source: Fighter = req.get("source")
		_show_feedback(holder, "模仿香草  复制能力提升", Color("#c9f7ff"))
		_log_held_item(holder, mirror_source, holder, {}, {}, "mirror_herb_copy",
			{"triggered_item_id": "mirror_herb", "holder_item_id": "mirrorherb",
			"copied": copy.duplicate(), "committed": true})
		_apply_attack_stage_changes(holder, copy, false, holder.ability_id, holder, "mirror_herb")


func _active_weather() -> String:
	if _resolving_frame:
		return _frame_weather
	for fighter in fighters:
		if fighter.hp > 0 and Abilities.suppresses_weather(fighter.ability_id):
			return ""
	return weather.kind


# Use the speed captured before either side changes the environment.
func _order_environment_events(events: Array[Dictionary]) -> void:
	if events.size() < 2: return
	for event in events:
		event["tie"] = environment_rng.randi()
	events.sort_custom(func(a,c):
		return a.speed > c.speed if a.speed != c.speed else a.tie > c.tie)


func _queue_weather(fighter: Fighter, kind: String) -> void:
	if not kind.is_empty():
		_pending_weather.append({"fighter": fighter, "kind": kind, "speed": fighter.panel[5]})


func _refresh_weather_speeds() -> void:
	for fighter in fighters:
		_update_effective_speed(fighter)
	weather_effects.queue_redraw()


func _apply_weather_pulse(kind: String) -> void:
	var tint := Color("#e8c68d") if kind == "sand" else Color("#bdeaff")
	for team in fighters.size():
		var fighter := fighters[team]
		if fighter.hp <= 0 or _absent(team):
			continue
		var amount := BattleWeather.pulse_damage(kind, fighter.battle_types, fighter.ability_id, fighter.panel[0])
		if kind == "sand" and HeldItemRules.powder_protected(fighter):
			amount = 0
		var damage := mini(fighter.hp, amount)
		if damage > 0:
			fighter.hp -= damage
			_show_damage(fighter, "%s %d" % [BattleWeather.LABELS[kind], damage], tint)


func _charged_feedback(fighter: Fighter, kind: String, frames: int) -> void:
	_burst(fighter.position, Electric.SUN, kind, Vector2.UP, frames, 0.0)
	bursts.back()["owner_fighter"] = fighter


# OPEN installs the replacement, SOLID makes it present. The lead pair becomes
# present together after the send-out (including a skipped introduction).
func _resolve_environment_entries() -> void:
	if _environment_entries.is_empty(): return
	for side in fighters.size():
		var f := fighters[side]
		if not _environment_entries.has(f) or _absent(side) or f.gas_suppressed:
			continue
		var serial: int = _environment_entries[f]
		_environment_entries.erase(f)
		if f.hp <= 0 or serial != _presence_serial.get(f): continue
		if f.ability_id == 306 and (terrain_trial or (f.species.get("id") == 1024 and int(f.species.get("form",0)) == 2)):
			terrain.stellar_form_entered(self,f)
		terrain.queue(f,Terrain.ENTRY.get(f.ability_id,""))
		_queue_weather(f,Abilities.ENTRY_WEATHER.get(f.ability_id,""))


func _apply_frame_effects() -> void:
	if not is_showing_entrance():
		_resolve_environment_entries()
		terrain.resolve(self)
	# Apply ordinary stage changes first; Anger Point's frame-end result is a
	# single deduplicated set-to-+6 after those changes.
	var ordered_stages: Array[Dictionary] = []
	var anger_stages: Array[Dictionary] = []
	for queued: Dictionary in _pending_stages:
		if String(queued.get("cause", "")) == "anger_point":
			anger_stages.append(queued)
		else:
			ordered_stages.append(queued)
	ordered_stages.append_array(anger_stages)
	for event: Dictionary in ordered_stages:
		if String(event.get("cause", "")) == "anger_point":
			if event.fighter.hp <= 0:
				continue
			event["changes"] = {"attack": 6 - int(event.fighter.stages.attack)}
		if event.get("passive", false):
			if event.fighter.hp <= 0:
				continue
			_announce_passive(event.fighter)
		var previous_accuracy := int(event.fighter.stages.accuracy)
		var previous_evasion := int(event.fighter.stages.evasion)
		var previous_attack := int(event.fighter.stages.attack)
		# A stage roll is not a visible boost if the caster fell or is already capped.
		if event.get("seven_meteor_boost", false) and event.fighter.hp <= 0:
			continue
		var previous_spd := int(event.fighter.stages.special_defense)
		var previous_speed := int(event.fighter.stages.speed)
		var previous_def := int(event.fighter.stages.defense)
		var previous_spa := int(event.fighter.stages.get("special_attack", 0))
		var razor_stage: bool = event.get("razor_impact") != null
		if razor_stage and (event.fighter.hp <= 0 or (
				previous_def <= -Fighter.ATTACK_STAGE_LIMIT and int(event.get("defense_id",-1)) != 126)):
			continue # Already capped or fainted: no lower-stage feedback or overlay.
		_apply_attack_stage_changes(event.fighter, event.changes, event.get("opponent", false),
			event.get("defense_id",-1), event.get("source"), String(event.get("cause", "")))
		var pac_key:=String(event.get("pac_bulk_status",""))
		if not pac_key.is_empty() and (int(event.fighter.stages.accuracy)!=previous_accuracy or int(event.fighter.stages.evasion)!=previous_evasion or int(event.fighter.stages.attack)!=previous_attack or int(event.fighter.stages.defense)!=previous_def or int(event.fighter.stages.special_attack)!=previous_spa or int(event.fighter.stages.special_defense)!=previous_spd or int(event.fighter.stages.speed)!=previous_speed):
			_pac_bulk.event(self,pac_key,"status",event.source,event.fighter)
		if event.get("pac_nasty",false) and int(event.fighter.stages.special_attack)!=previous_spa:
			_pac.event(self,417,event.fighter)
		if event.get("pac_bulk",false) and (int(event.fighter.stages.attack)!=previous_attack or int(event.fighter.stages.defense)!=previous_def):
			_pac.event(self,339,event.fighter)
		if event.get("pac_feather",false) and int(event.fighter.stages.attack)!=previous_attack:
			_pac.event(self,297,event.fighter,event.source)
		if event.get("ten_tail",false) and int(event.fighter.stages.defense)<previous_def:
			_ten.event(self,231,"drop_def",event.source,event.fighter,24)
		if event.get("kinetic_overheat",false) and int(event.fighter.stages.special_attack)<previous_spa:
			_kinetic.event(self,315,"debuff",event.fighter.position,event.fighter.position,event.fighter.height,event.fighter,35)
		if razor_stage and int(event.fighter.stages.defense) < previous_def:
			_four_event(534, &"defense_down", event.fighter.position, event.razor_impact, 28, event.fighter,
				{"delta":int(event.fighter.stages.defense)-previous_def})
		if event.get("signature_drum",false) and int(event.fighter.stages.speed) < previous_speed:
			_signature.event(self, 778, "slow", event.source.position, event.fighter.position, event.fighter, 25)
		if event.get("mystical_impact") != null and int(event.fighter.stages.special_attack) < previous_spa:
			_seven_event(595,&"debuff",event.fighter.position,event.mystical_impact.position,33,event.fighter)
		if event.get("five_hit") != null:
			event.five_hit["stat_down"] = (int(event.fighter.stages.attack) < previous_attack
				or int(event.fighter.stages.special_attack) < previous_spa)
		if event.get("seven_meteor_boost", false) and int(event.fighter.stages.attack) > previous_attack:
			_seven_lunge_event(309, &"boost", event.impact, event.fighter.position, 31, event.fighter)
		if event.get("muddy", false) and int(event.fighter.stages.accuracy) < previous_accuracy:
			_burst(event.fighter.position, Color.WHITE, "muddy_drop", Vector2.DOWN,
				29, 0.0, null, event.fighter.height + 28.0 * event.fighter.sprite_scale)
			bursts.back().merge({"style":"muddy_water", "stat_down":true})
		if event.get("arcane", "") == "bug_buzz" and int(event.fighter.stages.special_defense) < previous_spd:
			_showcase_status(event.fighter, "bug_buzz")
		if event.get("arcane","") in Volley.Arcane.KEYS and event.fighter.stages.special_defense<previous_spd:
			_charged_feedback(event.fighter,"special_guard",29)
			bursts.back()["style"]=event.arcane
		if event.get("close_vfx") == "play_rough" and int(event.fighter.stages.attack) < previous_attack:
			bursts.append(CloseTechnique.event("play_rough", "status", event.fighter, Vector2.DOWN))
		if event.get("close_vfx") == "bulldoze" and int(event.fighter.stages.speed) < previous_speed:
			bursts.append(CloseTechnique.event("bulldoze", "status", event.fighter, Vector2.DOWN))
		if event.get("icy_wind",false) and int(event.fighter.stages.speed)<previous_speed:
			_charged_feedback(event.fighter,"wind_slow",32)
		if event.get("bubble",false) and int(event.fighter.stages.speed)<previous_speed:
			_charged_feedback(event.fighter,"bubble_slow",26)
		if event.get("crunch", false) and int(event.fighter.stages.defense) < previous_def:
			_charged_feedback(event.fighter, "armor_drop", 33)
		if event.get("beam", false) and int(event.fighter.stages.get("special_attack", 0)) > previous_spa:
			_charged_feedback(event.fighter, "charge_boost", 26)
	_pending_stages.clear()
	_process_pending_mirror_herb()
	for holder in _pending_fire:
		if holder.hp > 0 and holder.ability_id == 18: holder.flash_fire_active = true
	_pending_fire.clear()
	for event in _pending_markers:
		var holder: Fighter = event.fighter
		if event.marker == "解冻":
			Status.clear(self,holder,"冰冻")
		else:
			if Status.apply(self,holder,event.marker,event.source,0,false,event.get("disable_name",""),event):
				if event.has("field_seed_cast"):
					event.field_seed_cast["item_result"]="status_hit"
					_metronome_credit(event.source,event.field_seed_cast)
				var marker_move: Dictionary = event.get("move", {})
				if marker_move.get("starter_signature",false) and marker_move.official_move_id == 780 and event.marker == "灼伤" and holder.major == "灼伤":
					_signature.event(self, 780, "burn", event.source.position, holder.position, holder, 28)
				if not marker_move.is_empty():
					_trigger_throat_spray(event.source, marker_move, true, event)
				if event.get("kinetic_petal",false) and event.marker=="混乱" and holder.effects.has("混乱"):
					_kinetic.event(self,80,"confusion",holder.position,holder.position,holder.height,holder,32)
				if event.has("outrage_total") and event.marker == "混乱":
					_five_event("outrage", "status", holder.position, holder.position + holder.facing * 100.0, 35, holder,
						{"status":"混乱","total":event.outrage_total,"round":event.outrage_total})
				if event.get("ten_head",false) and event.marker=="畏缩" and holder.effects.has("畏缩"):
					_ten.event(self,442,"stagger",event.source,holder,22)
				if event.get("sky_flinch",false) and event.marker == "畏缩":
					_sky_event(&"flinch",holder,event.source.position,19)
				var onslaught_id := int(event.get("six_id", 0))
				if onslaught_id in [161, 192] and event.marker in ["麻痹", "灼伤", "冰冻"]:
					var onslaught_key := "tri_attack" if onslaught_id == 161 else "zap_cannon"
					_five_event(onslaught_key, "status", holder.position, holder.position + holder.facing * 34.0,
						32, holder, {"status":event.marker})
				if event.get("six_id", 0) == 225 and event.marker == "麻痹":
					_seven_event(225,&"paralysis",holder.position,event.source.position,34,holder)
				if event.get("six_id", 0) == 463 and event.marker == "束缚":
					_six_magma_binds[holder] = frame_number
					_six_event(463, &"bind", holder.position, event.source.position, 1, holder)
				elif event.get("six_id", 0) == 441 and event.marker == "中毒":
					_six_event(441, &"poison", holder.position, event.source.position, 31, holder)
				var style: String = event.get("close_vfx", "")
				if (event.marker == "中毒" and style in ["poison_jab", "cross_poison"]) or (
						event.marker == "畏缩" and style in ["waterfall", "headbutt", "ice_fang", "zen_headbutt"]) or (
						event.marker == "冰冻" and style == "ice_fang") or (
						event.marker == "麻痹" and style == "body_slam"):
					var technique := CloseTechnique.event(style, "status", holder, holder.facing)
					technique["marker"] = event.marker
					bursts.append(technique)
				if event.marker == "麻痹" and event.has("discharge_radius"):
					bursts.append(_discharge_event("status", holder, event.discharge_radius))
				if event.marker == "混乱" and event.get("six_lunge") == "dynamic_punch":
					_lunge_event(223, &"confusion", holder.position, event.source.position, 26, holder)
				if event.marker == "混乱" and event.get("lens_beam_fx") == "confusion":
					_burst(holder.position, Color.WHITE, "lb_confused", holder.facing, 28, 0.0, null,
						holder.height + LensBeam.LIFT * holder.sprite_scale)
					bursts.back().merge({"style":"confusion", "victim":holder})
				if event.marker == "中毒" and event.get("volley_fx") in ["sludge_bomb", "sludge_wave"]:
					_showcase_status(holder, event.volley_fx)
				if event.has("passive"):
					_announce_passive(event.passive)
				if event.marker == "灼伤" and (event.get("charged_fx") in ["fire_punch", "fire_fang"] or event.get("volley_fx") in ["ember","heat_wave"]):
					_charged_feedback(holder, "burn_flare", 30)
				if event.get("volley_fx") in ["twister","air_slash"] and event.marker=="畏缩":
					_charged_feedback(holder,"fang_flinch",16)
				if event.get("charged_fx") in ["force_palm","thunder_punch", "thunder_fang", "fire_fang", "bite"]:
					if event.marker == "麻痹":
						_charged_feedback(holder, "charged_paralysis", 30)
					elif event.marker == "畏缩":
						_charged_feedback(holder, "fang_flinch", 16)
			elif event.has("field_seed_cast"):
				_note_cast_failure(event.field_seed_cast,"no_effect")
				_field_moves.event(self,73,"miss",event.source,holder,15)
	_pending_markers.clear()
	_flush_mental_herb_frame_clears()
	var previous_weather := _active_weather()
	for event in _pending_transforms:
		if event.target.hp > 0 and not _transformed.has(event.target):
			_copy_form(event.fighter, event.target)
	_pending_transforms.clear()
	_order_environment_events(_pending_weather)
	for event in _pending_weather:
		if weather.start_for(event.kind, frame_number, HeldItems.weather_frames(event.fighter, event.kind)):
			weather_effects.record_start(weather)
			_show_feedback(event.fighter, BattleWeather.LABELS[event.kind], Color("#d0eeff"))
		else:
			_show_feedback(event.fighter, "天气已生效", Color("#d0eeff"))
	_pending_weather.clear()
	if previous_weather != _active_weather():
		_refresh_weather_speeds()


func _sync_environment_art() -> void:
	weather_effects.sync(weather,frame_number)
	field_effects.sync(terrain,frame_number)


## Battle feedback floats beside its fighter instead of sitting in a fixed header.
func _show_feedback(fighter: Fighter, text: String, color: Color,
		offset := Vector2.ZERO, extra_lift := 0.0, duration := FEEDBACK_FRAMES,
		scout := false, scout_id := -1) -> void:
	var stack := 0
	for item: Dictionary in feedback_texts:
		if item.fighter == fighter and not bool(item.get("scout", false)):
			stack += 1
	var entry := {"fighter": fighter, "position": fighter.position + offset,
		"lift": 64.0 * fighter.sprite_scale + fighter.height + extra_lift,
		"text": text, "color": color, "left": duration, "max": duration, "stack": stack}
	if scout:
		entry["scout"] = true
		entry["scout_id"] = scout_id
	feedback_texts.append(entry)


func _show_feedback_at(point: Vector2, lift: float, text: String, color: Color) -> void:
	feedback_texts.append({"fighter": null, "position": point, "lift": lift,
		"text": text, "color": color, "left": FEEDBACK_FRAMES, "max": FEEDBACK_FRAMES, "stack": 0})


func _play_effect_sound(stream: AudioStream, volume: float) -> AudioStreamPlayer:
	# 统一走 Sfx：限制同一条音的叠层数、限制总声部数、短音自动放慢一点，
	# 并在起播时把 BGM 压低 180 ms，保证这一声不会被音乐盖住。
	return Sfx.play_battle(self, stream, volume)


func _age_visuals() -> void:
	for index in range(surf_waves.size() - 1, -1, -1):
		var wave := surf_waves[index]
		if wave.holding():
			continue
		if frame_number >= wave.end_frame:
			if not wave.spent and wave.move.has("five_style"):
				_move_audio.contact(wave.cast)
			# The wave has swept the whole court, so it can no longer land.
			wave.clash_followup = false
		if frame_number >= wave.end_frame + SurfWave.RECEDE_FRAMES:
			surf_waves.remove_at(index)
	for items in [bursts, damage_numbers, feedback_texts, dash_afterimages]:
		for index in range(items.size() - 1, -1, -1):
			items[index].left -= 1
			if items[index].left <= 0:
				items.remove_at(index)
	for index in range(ice_beams.size() - 1, -1, -1):
		if ice_beams[index].expired(frame_number):
			ice_beams.remove_at(index)


func _start_camera_shake(direction: Vector2, duration: int, strength: float, priority: int) -> void:
	if _shake_frame >= 0 and frame_number - _shake_frame < _shake_duration:
		# Rapid light hits share the current pulse so it can finish decaying.
		if _shake_priority > priority or (
				_shake_priority == priority and (priority == SHAKE_LIGHT or (
					_shake_frame == frame_number and _shake_strength >= strength))):
			return
	_shake_frame = frame_number
	_shake_duration = duration
	_shake_strength = strength
	_shake_direction = direction.normalized() if not direction.is_zero_approx() else Vector2.RIGHT
	_shake_priority = priority


func _camera_shake_offset() -> Vector2:
	var age := frame_number - _shake_frame
	if _shake_frame < 0 or age >= _shake_duration:
		return Vector2.ZERO
	var direction := ArenaPerspective.world_point(_shake_direction)
	var axes := world_camera.basis
	var screen_axis := Vector2(axes.x.dot(direction), axes.y.dot(direction)).normalized()
	var decay := 1.0 - smoothstep(0.0, float(_shake_duration), float(age))
	return screen_axis * (_shake_strength * cos(float(age) * 1.45) * decay)


func _sync_view() -> void:
	var quake_age := -1
	for index in range(bursts.size() - 1, -1, -1):
		if bursts[index].kind == "earthquake_impact":
			quake_age = int(bursts[index].max) - int(bursts[index].left)
			break
	var quake_visible := quake_age >= 0 or fighters.any(func(fighter: Fighter) -> bool:
		return fighter.action_slot >= 0 and fighter.move_at(fighter.action_slot).get("arena_wide", false))
	var focusing := not quake_visible and result.is_empty() and ranged_clashes.is_empty() and (
		player.charging_gold() or player.gold_release_clock >= GoldenShurikenPose.CLOSE_UP_HOLD)
	_gold_camera_weight = move_toward(_gold_camera_weight, 1.0 if focusing else 0.0, 0.075)
	if quake_visible:
		_gold_camera_weight = 0.0
	var shake := EarthquakeEffect.camera_offset(quake_age) if quake_age >= 0 else Vector2.ZERO
	if shake.is_zero_approx():
		for index in range(bursts.size() - 1, -1, -1):
			if bursts[index].kind == "horsepower_impact":
				shake = HorsepowerEffect.camera_offset(bursts[index])
				break
			if bursts[index].kind == "hydro_impact":
				shake = HydroPumpEffect.camera_offset(bursts[index])
				break
			if bursts[index].kind == "rock_slide_impact" and bursts[index].grounded:
				shake = RockSlideEffect.camera_offset(bursts[index])
				break
	if shake.is_zero_approx():
		for flame in flame_charges.values():
			shake += flame.camera_offset(frame_number)
	var contact_shake := _camera_shake_offset()
	if not contact_shake.is_zero_approx() and (shake.is_zero_approx() or _shake_priority == SHAKE_BREAK or (
			_shake_priority == SHAKE_HEAVY and quake_age < 0)):
		shake = contact_shake
	arena.set_earthquake(quake_age)
	world_view.focus_cast(player.position, _gold_camera_facing, smoothstep(0.0, 1.0, _gold_camera_weight), shake)
	_blast.update_scene(self)
	_six_update()
	_seven_update()
	_four_update()
	_five_update()
	_status_overlay.queue_redraw()
	_pac_overlay.queue_redraw()
	_pac_bulk_overlay.queue_redraw()
	electric.sync(orb_effects, world_view, fighters, frame_number)
	metal_claw_effects.sync(world_view, fighters, bursts, frame_number)
	air_cutter_effects.queue_redraw()
	water_gun_effects.queue_redraw()
	seed_bomb_effects.queue_redraw()
	leaf_storm_effects.queue_redraw()
	var snowing := result.is_empty() and _blizzard_in_progress()
	_blizzard_weather = move_toward(_blizzard_weather, 1.0 if snowing else 0.0, 0.48 if snowing else 0.046)
	blizzard_effects.queue_redraw()
	_sync_environment_art()
	power_whip_effects.queue_redraw()
	rock_slide_effects.queue_redraw()
	fire_blast_effects.queue_redraw()
	cut_echo.queue_redraw()
	volley_warp.queue_redraw()
	orb_effects.queue_redraw()
	x_scissor_effects.queue_redraw()
	ranged_clash_effects.queue_redraw()
	earthquake_effects.queue_redraw()
	surf_effects.queue_redraw()
	horsepower_effects.queue_redraw()
	blaze_kick_effects.queue_redraw()
	hydro_pump_effects.queue_redraw()
	gold_effects.queue_redraw()
	for fighter in fighters:
		# Update caster-centred warning if real movement (e.g. knockback) shifted the caster.
		if fighter.pending_cast.has("ten_polygon"):_ten.refresh_caster(fighter,fighter.pending_cast)
		_ten.prepare_actor(self,fighter)
		world_view.sync_fighter(fighter, bursts, _six_catch_profile(_six_catches.get(fighter, {})), frame_number * STEP)
		_ten.actor(self,fighter)
	for team in 2:
		_sync_swap_pose(team)
	for flame in flame_charges.values():
		flame.sync(frame_number)
	for water in liquidations.values():
		water.sync(frame_number)
	ground_effects.queue_redraw()
	foreground_effects.queue_redraw()
	shuriken_effects.queue_redraw()


func _draw_effect_frame(canvas: CanvasItem, texture: Texture2D, size: Vector2, frame: int,
		destination: Rect2, tint := Color.WHITE) -> void:
	var coords := Vector2(frame % EFFECT_FRAME_COLUMNS, floori(float(frame) / EFFECT_FRAME_COLUMNS))
	var source := Rect2(coords * size, size)
	canvas.draw_texture_rect_region(texture, destination, source, tint)


func _draw_swift(effect: Dictionary) -> void:
	var texture: Texture2D = effect.move.star_frames
	var head: Vector2 = effect.position - ArenaArt.visual_lift(PROJECTILE_EFFECT_HEIGHT + effect.height)
	var age := frame_number - int(effect.frame)
	var trail: PackedVector2Array = effect.trail
	for index in range(trail.size()):
		var strength := float(index + 1) / HOMING_TRAIL_LENGTH
		var point := trail[index]
		var later := trail[index + 1] if index + 1 < trail.size() else head
		foreground_effects.draw_line(point, later, Color(1.0, 0.73, 0.20, strength * 0.78), 1.0 + strength * 3.5)
		var sample_frame := age - trail.size() + index
		if sample_frame % 3 == 0:
			var flip := 1.0 if sample_frame % 2 == 0 else -1.0
			var offset := (later - point).normalized().orthogonal() * flip * (3.0 + 7.0 * (1.0 - strength))
			var size := Vector2.ONE * lerpf(8.0, 20.0, strength) / ArenaArt.GROUND_PROJECTION
			_draw_effect_frame(foreground_effects, texture, SWIFT_FRAME_SIZE, 0,
				Rect2(point + offset - size * 0.5, size), Color(1.0, 0.95, 0.61, strength))
	var head_size := SWIFT_FRAME_SIZE / ArenaArt.GROUND_PROJECTION
	_draw_effect_frame(foreground_effects, texture, SWIFT_FRAME_SIZE, (age / 2) % SWIFT_FRAME_COUNT,
		Rect2(head - head_size * 0.5, head_size))


func _draw_pulse(effect: Dictionary) -> void:
	var path: ProjectilePath = effect.path
	var stop := float(effect.get("pulse_stop_distance", INF))
	var age := frame_number - int(effect.frame)
	var tint: Color = effect.move.get("pulse_tint", Color.WHITE)
	for ring in range(PULSE_RING_COUNT - 1, -1, -1):
		var traveled := float(effect.pulse_travel) - ring * PULSE_RING_SPACING
		if traveled < 0.0:
			continue
		var growth := smoothstep(0.0, 160.0, traveled)
		var base := lerpf(0.58, 1.0, growth) * PULSE_FRAME_SCALE
		var shape_scale := Vector2(base, base * (1.0 + sin(ring * 0.97) * 0.09))
		var opacity := smoothstep(0.0, 54.0, traveled) * (0.86 if ring % 3 != 0 else 1.0)
		if traveled >= stop:
			if not effect.pulse_hit:
				continue
			var collapse := (traveled - stop) / PULSE_COLLAPSE_DISTANCE
			if collapse >= 1.0:
				continue
			shape_scale.x *= lerpf(0.46, 0.13, collapse)
			shape_scale.y *= lerpf(1.19, 1.43, collapse)
			opacity = (1.0 - collapse) ** 1.6 * (1.0 if ring == 0 else 0.68)
		var tip := path.sample(minf(traveled, stop))
		var direction: Vector2 = tip.direction
		var projected := direction * ArenaArt.GROUND_PROJECTION
		var inset := PULSE_RING_FRONT_PADDING * shape_scale.x / maxf(0.001, projected.length())
		var center: Vector2 = tip.point - direction * inset - ArenaArt.visual_lift(float(tip.height) + float(effect.pulse_lift_offset))
		_draw_pulse_frame(effect.move.pulse_frames, (age + ring * 3) % PULSE_RING_FRAMES,
			center, projected.angle(), shape_scale, opacity, tint)


func _draw_pulse_charge(source: Fighter, move: Dictionary) -> void:
	var age := frame_number - source.action_started
	var progress := smoothstep(0.0, float(age + source.windup_left), float(age + 1))
	var angle := (source.facing * ArenaArt.GROUND_PROJECTION).angle()
	var center := source.position + source.facing * 25.0 - ArenaArt.visual_lift(source.height + 27.0 * source.sprite_scale)
	var shape_scale := Vector2(lerpf(0.26, 0.47, progress), lerpf(0.36, 0.63, progress)) * PULSE_FRAME_SCALE
	_draw_pulse_frame(move.pulse_frames, age % PULSE_RING_FRAMES, center, angle,
		shape_scale, progress * 0.92, move.get("pulse_tint", Color.WHITE))


func _draw_pulse_frame(texture: Texture2D, index: int, center: Vector2, angle: float,
		shape_scale: Vector2, opacity: float, tint: Color) -> void:
	var x_axis := Vector2.RIGHT.rotated(angle) * shape_scale.x / ArenaArt.GROUND_PROJECTION
	var y_axis := Vector2.DOWN.rotated(angle) * shape_scale.y / ArenaArt.GROUND_PROJECTION
	foreground_effects.draw_set_transform_matrix(Transform2D(x_axis, y_axis, center))
	_draw_effect_frame(foreground_effects, texture, PULSE_FRAME_SIZE, index,
		Rect2(-PULSE_FRAME_SIZE * 0.5, PULSE_FRAME_SIZE), Color(tint, opacity))
	foreground_effects.draw_set_transform(Vector2.ZERO)


func _draw_flame(effect: Dictionary) -> void:
	var path: ProjectilePath = effect.path
	var length := path.length
	if length <= 0.0:
		return
	var frame := (frame_number - int(effect.frame)) % FLAME_FRAME_COUNT
	var alpha := 1.0
	if effect.flame_until >= 0:
		var lifetime := float(effect.get("flame_fade_frames", FLAME_FADE_FRAMES))
		alpha = pow(clampf(float(effect.flame_until - frame_number) / lifetime, 0.0, 1.0), 0.8)
	var texture: Texture2D = effect.move.flame_frames
	var tip_length := minf(length * 0.65, FLAME_TIP_LENGTH)
	var body_length := length - tip_length
	var row := floori(float(frame) / FLAME_FRAME_COLUMNS)
	var body_region := Vector2(frame % FLAME_FRAME_COLUMNS, row) * FLAME_FRAME_SIZE
	var count := maxi(1, ceili(length / 14.0))
	var step := length / count
	var texture_scale := minf(1.0, FLAME_FRAME_SIZE.x / length)
	var first_point := _flame_path_point(effect, path, 0.0)
	for index in range(count):
		var begin := float(index) * step
		var last_point := _flame_path_point(effect, path, begin + step)
		var span := first_point.distance_to(last_point)
		var tip := clampf((begin + step * 0.85 - body_length) / tip_length, 0.0, 1.0)
		var height := FLAME_FRAME_SIZE.y * float(effect.get("flame_scale", 1.0)) * sqrt(1.0 - pow(tip, 3.6))
		var opacity := alpha * (1.0 - smoothstep(0.65, 1.0, tip))
		foreground_effects.draw_set_transform(first_point, first_point.angle_to_point(last_point))
		foreground_effects.draw_texture_rect_region(texture,
			Rect2(Vector2(0.0, -height * 0.5), Vector2(span + 1.0, height)),
			Rect2(body_region + Vector2(begin * texture_scale, 0.0), Vector2(step * texture_scale, FLAME_FRAME_SIZE.y)),
			Color(1.0, 1.0, 1.0, opacity))
		first_point = last_point
	foreground_effects.draw_set_transform(Vector2.ZERO)


func _flame_path_point(effect: Dictionary, path: ProjectilePath, distance: float) -> Vector2:
	var sample := path.sample(distance)
	var offset: Vector2 = effect.flame_offset
	return Vector2(sample.point) - ArenaArt.visual_lift(float(sample.height) + float(effect.flame_lift)) + (
		offset * (1.0 - smoothstep(0.0, 72.0, distance)))


func _draw_foreground_effects() -> void:
	for ice in ice_beams:
		ice.draw_beam(foreground_effects, frame_number)
		ice.draw_blocks(foreground_effects, frame_number, true)
	for index in range(fighters.size()):
		var fighter := fighters[index]
		if fighter.action_slot >= 0 and fighter.windup_left > 0:
			var move := fighter.move_at(fighter.action_slot)
			if move.has("pulse_frames"):
				_draw_pulse_charge(fighter, move)
			elif move.get("ice_trail", false):
				var age := frame_number - fighter.action_started
				IceBeamEffect.draw_charge(foreground_effects, _ice_muzzle(fighter, fighter.facing),
					fighter.facing, age, age + fighter.windup_left)
		if fighter.ace_return_flying():
			_draw_ace_return_light(fighter)
		if fighter.lock_dash_style == "aerial_ace":
			_draw_ace_orbit(foreground_effects, fighter, false)
		if fighter.lock_dash_pose not in [
				Fighter.LockDashPose.WINDUP, Fighter.LockDashPose.DASH, Fighter.LockDashPose.CLOSE]:
			continue
		if fighter.lock_dash_style == "slash":
			_draw_blade_lock(fighter, fighters[1-index], MetalClawEffect.SILVER)
		elif fighter.lock_dash_style in ["leaf_blade", "x_scissor"]:
			var color := LEAF_LIME if fighter.lock_dash_style == "leaf_blade" else XScissorEffect.CYAN
			_draw_blade_lock(fighter, fighters[1 - index], color)
		elif fighter.lock_dash_style == "ambush":
			_draw_ambush_lock(fighter, fighters[1 - index])
		elif fighter.lock_dash_style == "close_combat":
			_draw_close_combat_lock(fighter, fighters[1 - index])
		elif fighter.lock_dash_style == "aerial_ace":
			_draw_ace_lock(fighter, fighters[1 - index])
		if fighter.lock_dash_pose == Fighter.LockDashPose.CLOSE:
			if fighter.lock_dash_style == "close_combat":
				_draw_close_combat_cue(fighter)
			elif fighter.lock_dash_style not in ["flare_blitz", "brick_break"] and not Rush.TINT.has(fighter.lock_dash_style) and not fighter.move_at(fighter.action_slot).has("charged_fx") and not fighter.move_at(fighter.action_slot).has("blade_fx"):
				_draw_close_strike_cue(fighter)
	for effect in projectiles:
		if effect.frame > frame_number:
			continue
		if effect.move.has("star_frames"):
			_draw_swift(effect)
		elif effect.has("pulse_origin"):
			_draw_pulse(effect)
		elif effect.has("flame_origin"):
			_draw_flame(effect)
	for burst in bursts:
		var index := int(burst.max) - int(burst.left)
		match burst.kind:
			"quick_attack_trail":
				_draw_quick_attack_trail(burst)
			"dodge_trail":
				var position: Vector2 = burst.position
				var tail: Vector2 = burst.direction * float(burst.span)
				var fade := float(burst.left) / float(burst.max)
				foreground_effects.draw_line(position, position + tail, Color(0.83, 0.96, 1.0, fade * 0.48), 8.0 * fade, true)
				foreground_effects.draw_line(position, position + tail, Color(Color.WHITE, fade), 3.8 * fade, true)
			"ambush_blade", "ambush_hit":
				var offset := AMBUSH_SLASH_FRAMES if burst.kind == "ambush_hit" else 0
				_draw_locked_dash_frame(burst, index + offset, AMBUSH_EFFECT_SCALE, AMBUSH_CRESCENT_FORWARD)
			"leaf_blade", "leaf_hit":
				var offset := LEAF_SLASH_FRAMES if burst.kind == "leaf_hit" else 0
				_draw_locked_dash_frame(burst, index + offset, 1.53, LEAF_CRESCENTS_FORWARD)
			"close_combat_impact":
				_draw_locked_dash_frame(burst, index, 1.48, 0.0)
			"close_combat_punch":
				_draw_close_combat_press(burst.position, burst.direction, float(burst.left) / float(burst.max))
			"aerial_ace_hit":
				_draw_locked_dash_frame(burst, index, 1.46, 0.0)
			"pulse_impact":
				var angle := (Vector2(burst.direction) * ArenaArt.GROUND_PROJECTION).angle()
				_draw_pulse_frame(burst.texture, PULSE_RING_FRAMES + index, burst.position,
					angle, Vector2.ONE * PULSE_FRAME_SCALE, 1.0, burst.color)
			"aerial_ace_land":
				var point: Vector2 = burst.position - ArenaArt.visual_lift(42.0 + float(burst.span))
				var fade := float(burst.left) / float(burst.max)
				_draw_ace_glint(foreground_effects, point, 21.0 * fade, fade * 0.8)
			"slash_frames":
				foreground_effects.draw_set_transform(burst.position, burst.direction.angle())
				_draw_effect_frame(foreground_effects, burst.texture, SLASH_FRAME_SIZE, index,
					Rect2(-SLASH_FRAME_PIVOT, SLASH_FRAME_SIZE))
				foreground_effects.draw_set_transform(Vector2.ZERO)
			"water_splash":
				var pos: Vector2 = burst.position - SPLASH_FRAME_SIZE * 0.5
				_draw_effect_frame(foreground_effects, burst.texture, SPLASH_FRAME_SIZE, index, Rect2(pos, SPLASH_FRAME_SIZE))
			"impact_frames":
				var size := IMPACT_FRAME_SIZE * float(burst.span)
				_draw_effect_frame(foreground_effects, burst.texture, IMPACT_FRAME_SIZE, index,
					Rect2(Vector2(burst.position) - size * 0.5, size))


func _draw_ranged_clash_effects() -> void:
	for clash in ranged_clashes:
		RangedClashEffect.draw_hold(ranged_clash_effects, world_view, clash, frame_number - int(clash.start), RANGED_CLASH_FRAMES)
	for burst in bursts:
		if burst.kind in ["ranged_clash_tie", "ranged_clash_break"]:
			RangedClashEffect.draw_finish(ranged_clash_effects, world_view, burst)


func _draw_earthquake_air() -> void:
	for burst in bursts:
		if burst.kind == "earthquake_impact":
			EarthquakeEffect.draw_air(earthquake_effects, world_view, burst.earthquake, int(burst.max) - int(burst.left))


func _draw_surf_waves() -> void:
	for wave in surf_waves:
		SurfEffect.draw_wave(surf_effects, world_view, wave, frame_number)


func _draw_horsepower_debris() -> void:
	for burst in bursts:
		if burst.kind.begins_with("horsepower_"):
			HorsepowerEffect.draw_air(horsepower_effects, world_view, burst)


func _draw_blaze_kick_effects() -> void:
	for fighter in fighters:
		if fighter.lock_dash_style == "blaze_kick" and fighter.lock_dash_pose == Fighter.LockDashPose.CLOSE:
			BlazeKickEffect.draw_charge(blaze_kick_effects, world_view, fighter, frame_number)
	for burst in bursts:
		if burst.kind.begins_with("blaze_kick_"):
			BlazeKickEffect.draw(blaze_kick_effects, world_view, burst)


func _draw_hydro_pump_effects() -> void:
	for fighter in fighters:
		if fighter.action_slot >= 0 and fighter.windup_left > 0 and fighter.move_at(fighter.action_slot).get("hydro_pump", false):
			HydroPumpEffect.draw_charge(hydro_pump_effects, world_view, fighter, frame_number)
	for effect in projectiles:
		if effect.has("hydro_origin") and effect.frame <= frame_number:
			HydroPumpEffect.draw_projectile(hydro_pump_effects, world_view, effect, frame_number)
	for burst in bursts:
		if burst.kind == "hydro_launch":
			HydroPumpEffect.draw_launch(hydro_pump_effects, world_view, burst)
		elif burst.kind == "hydro_impact":
			HydroPumpEffect.draw_impact(hydro_pump_effects, world_view, burst)


func _draw_x_scissor_effects() -> void:
	for burst in bursts:
		if burst.kind == "x_scissor_trail":
			XScissorEffect.draw_trail(x_scissor_effects, world_view, burst)
		elif burst.kind == "x_scissor_impact":
			XScissorEffect.draw_impact(x_scissor_effects, world_view, burst)


func _draw_air_cutter_effects() -> void:
	for fighter in fighters:
		if fighter.action_slot >= 0 and fighter.move_at(fighter.action_slot).has("air_cutter_frames"):
			AirCutterEffect.draw_charge(air_cutter_effects, world_view, fighter, frame_number - fighter.action_started)
	for effect in projectiles:
		if effect.frame <= frame_number and effect.move.has("air_cutter_frames"):
			AirCutterEffect.draw_flight(air_cutter_effects, world_view, effect, frame_number - int(effect.frame))
	for burst in bursts:
		if burst.kind == "air_cutter_impact":
			AirCutterEffect.draw_impact(air_cutter_effects, world_view, burst)


func _draw_water_gun_effects() -> void:
	for fighter in fighters:
		if fighter.action_slot >= 0 and fighter.move_at(fighter.action_slot).has("water_gun_frames"):
			WaterGunEffect.draw_charge(water_gun_effects, world_view, fighter, frame_number - fighter.action_started)
	for effect in projectiles:
		if effect.frame <= frame_number and effect.move.has("water_gun_frames"):
			WaterGunEffect.draw_flight(water_gun_effects, world_view, effect, frame_number - int(effect.frame))
	for burst in bursts:
		if burst.kind == "water_gun_impact":
			WaterGunEffect.draw_impact(water_gun_effects, world_view, burst)


func _draw_seed_bomb_effects() -> void:
	for fighter in fighters:
		if (fighter.action_slot >= 0 and fighter.windup_left > 0
				and fighter.move_at(fighter.action_slot).has("seed_bomb_frames")):
			SeedBombEffect.draw_charge(seed_bomb_effects, world_view, fighter, frame_number - fighter.action_started)
	for effect in projectiles:
		if effect.frame <= frame_number and effect.move.has("seed_bomb_frames"):
			SeedBombEffect.draw_flight(seed_bomb_effects, world_view, effect, frame_number - int(effect.frame))
	for burst in bursts:
		if burst.kind == "seed_bomb_impact":
			SeedBombEffect.draw_impact(seed_bomb_effects, world_view, burst)


func _draw_leaf_storm_effects() -> void:
	for fighter in fighters:
		if (fighter.action_slot >= 0 and fighter.windup_left > 0
				and fighter.move_at(fighter.action_slot).has("leaf_storm_frames")):
			LeafStormEffect.draw_charge(leaf_storm_effects, world_view, fighter, frame_number - fighter.action_started)
	for effect in projectiles:
		if effect.frame <= frame_number and effect.move.has("leaf_storm_frames"):
			LeafStormEffect.draw_flight(leaf_storm_effects, world_view, effect, frame_number - int(effect.frame))
	for burst in bursts:
		if burst.kind in ["leaf_storm_impact", "leaf_storm_fade"]:
			LeafStormEffect.draw_impact(leaf_storm_effects, world_view, burst)


func _charging_blizzard(fighter: Fighter) -> bool:
	return (fighter.action_slot >= 0 and fighter.windup_left > 0
		and fighter.move_at(fighter.action_slot).get("blizzard_effect", false))


func _blizzard_in_progress() -> bool:
	return (fighters.any(_charging_blizzard)
		or projectiles.any(func(shot: Dictionary) -> bool:
			return shot.frame <= frame_number and shot.move.get("blizzard_effect", false))
		or ranged_clashes.any(func(clash: Dictionary) -> bool:
			return clash.first.move.get("blizzard_effect", false) or clash.second.move.get("blizzard_effect", false)))


func _draw_blizzard_effects() -> void:
	if _blizzard_weather > 0.0:
		BlizzardEffect.draw_weather(blizzard_effects, get_viewport_rect().size, frame_number, _blizzard_weather)
	for fighter in fighters:
		if _charging_blizzard(fighter):
			BlizzardEffect.draw_charge(blizzard_effects, world_view, fighter.position, fighter.facing,
				fighter.height, frame_number - fighter.action_started, fighter.windup_left)
	for shot in projectiles:
		if shot.frame <= frame_number and shot.move.get("blizzard_effect", false):
			BlizzardEffect.draw_flight(blizzard_effects, world_view, shot, frame_number)
	for burst in bursts:
		if burst.kind == "blizzard_fade":
			BlizzardEffect.draw_fade(blizzard_effects, world_view, burst)


func _draw_power_whip_effects() -> void:
	for fighter in fighters:
		if (fighter.action_slot >= 0 and fighter.windup_left > 0
				and fighter.move_at(fighter.action_slot).get("power_whip_effect", false)):
			PowerWhipEffect.draw_charge(power_whip_effects, world_view, fighter, frame_number - fighter.action_started)
	for effect in projectiles:
		if effect.frame <= frame_number and effect.move.get("power_whip_effect", false):
			PowerWhipEffect.draw_flight(power_whip_effects, world_view, effect, frame_number)
	for burst in bursts:
		match burst.kind:
			"power_whip_retract":
				PowerWhipEffect.draw_retract(power_whip_effects, world_view, burst)
			"power_whip_impact":
				PowerWhipEffect.draw_impact(power_whip_effects, world_view, burst)


func _draw_rock_slide_effects() -> void:
	for fighter in fighters:
		if fighter.action_slot < 0 or not fighter.move_at(fighter.action_slot).get("rock_slide_effect", false):
			continue
		var age := frame_number - fighter.action_started
		var progress := float(age) / maxf(1.0, age + fighter.windup_left - 1)
		var target := enemy if fighter == player else player
		RockSlideEffect.draw_charge(rock_slide_effects, world_view, fighter, target, progress)
	for effect in projectiles:
		if effect.frame <= frame_number and effect.move.get("rock_slide_effect", false):
			RockSlideEffect.draw_flight(rock_slide_effects, world_view, effect, frame_number - int(effect.frame))
	for burst in bursts:
		match burst.kind:
			"rock_slide_lift":
				RockSlideEffect.draw_lift(rock_slide_effects, world_view, burst)
			"rock_slide_impact":
				RockSlideEffect.draw_impact(rock_slide_effects, world_view, burst)
			"rock_slide_miss":
				RockSlideEffect.draw_miss(rock_slide_effects, world_view, burst)


func _draw_fire_blast_effects() -> void:
	for fighter in fighters:
		if fighter.action_slot >= 0 and fighter.move_at(fighter.action_slot).has("fire_blast_frames"):
			FireBlastEffect.draw_charge(fire_blast_effects, world_view, fighter, frame_number - fighter.action_started)
	for effect in projectiles:
		if effect.frame <= frame_number and effect.move.has("fire_blast_frames"):
			FireBlastEffect.draw_flight(fire_blast_effects, world_view, effect, frame_number - int(effect.release_frame))
	for burst in bursts:
		if burst.kind == "fire_blast_impact":
			FireBlastEffect.draw_impact(fire_blast_effects, world_view, burst)


func _draw_cut_echo() -> void:
	for burst in bursts:
		if burst.kind == "blade_swing" and burst.style == "cut":
			Blade.echo(cut_echo, world_view, burst)


func _draw_volley_warp() -> void:
	volley_warp.material.set_shader_parameter("clock",frame_number/60.0)
	for f in fighters:
		if f.action_slot<0 or f.windup_left<=0: continue
		var key: String = f.move_at(f.action_slot).get("volley_fx","")
		if key in Volley.VOLUMES:
			var age := frame_number-int(f.action_started)
			Volley.cast(volley_warp,world_view,f,key,age,float(age+1)/(age+f.windup_left),enemy if f==player else player)
	for shot in projectiles:
		if shot.frame<=frame_number and shot.move.get("volley_fx") in Volley.VOLUMES:
			Volley.flight(volley_warp,world_view,shot,frame_number-int(shot.frame),_active_weather())
	for b in bursts:
		if b.kind=="volley_hit" and b.style in Volley.VOLUMES:
			Volley.impact(volley_warp,world_view,b)
		elif b.kind=="volley_fade" and b.has("storm"):
			var t := float(b.left)/float(b.max)
			if b.storm in Volley.Arcane.KEYS:
				Volley.Arcane.fade(volley_warp,world_view,b,t)
				continue
			if b.storm in Volley.Wind.KEYS:
				Volley.Wind.fade(volley_warp,world_view,b,t)
				continue
			var size := Volley.Storm.COLUMN_SIZE*world_view.screen_scale(b.position)
			var foot := world_view.screen_point(b.position,b.height-24)-Vector2.DOWN*size.y*(1-t)*0.32
			Volley.tornado(volley_warp,foot,Volley.axis(world_view,b.position,b.height,b.direction),
				size*Vector2(1.25-0.25*t,t),b.storm,0,"",t*t)
	for clash in ranged_clashes:
		if clash.first.move.get("volley_fx") in Volley.VOLUMES or clash.second.move.get("volley_fx") in Volley.VOLUMES:
			RangedClashEffect.draw_hold(volley_warp,world_view,clash,frame_number-int(clash.start),RANGED_CLASH_FRAMES,true)


# The floor decal and projected arcs read a single world-space footprint. Cast and
# impact are snapshots; only charge and fresh paralysis follow a live fighter.
func _discharge_event(phase: String, fighter: Fighter, radius: float, target: Fighter = null) -> Dictionary:
	var event := {"kind":"discharge", "phase":phase, "ground_point":fighter.position,
		"lift":fighter.height, "sprite_scale":fighter.sprite_scale, "radius":radius}
	if phase == "windup":
		var age := float(frame_number - fighter.action_started)
		event["progress"] = age / maxf(1.0, age + fighter.windup_left)
	else:
		var lifetime: int = DischargeArt.LIFE[phase]
		event.merge({"left":lifetime, "max":lifetime})
	if phase in ["windup", "status"]:
		event["fighter"] = fighter
	if target != null:
		event.merge({"target_point":target.position, "target_height":target.height, "target_scale":target.sprite_scale})
	return event


func _draw_orb_effects() -> void:
	legend_warp.clear_frame()
	for index in fighters.size():
		var fighter := fighters[index]
		if fighter.action_slot < 0 and fighter.solar_charge.active() and fighter.hp > 0 and not _absent(index):
			FiveRanged.windup(orb_effects, world_view, fighter, fighters[1-index], frame_number)
		if _absent(index) or fighter.hp <= 0 or fighter.action_slot < 0 or fighter.windup_left <= 0:
			continue
		if fighter.pending_cast.has("slam"):
			BodySlamArt.draw_flight(orb_effects, world_view, fighter, fighter.pending_cast.slam)
			continue
		var move := fighter.move_at(fighter.action_slot)
		if move.get("discharge_fx", false):
			DischargeArt.draw_event(orb_effects, world_view, _discharge_event("windup", fighter, move.reach))
			continue
		var cue := CloseTechnique.windup(fighter, move, frame_number)
		if not cue.is_empty():
			CloseTechnique.draw_event(orb_effects, world_view, cue)
	for burst in bursts:
		if burst.kind == "body_slam_landing":
			BodySlamArt.draw_landing(orb_effects, world_view, burst)
		elif burst.kind == "discharge":
			DischargeArt.draw_event(orb_effects, world_view, burst)
		elif burst.kind == CloseTechnique.KIND and burst.style != "ice_fang":
			CloseTechnique.draw_event(orb_effects, world_view, burst)
	for f in fighters:
		if f.action_slot >= 0 and f.move_at(f.action_slot).has("directional_rush_fx"):
			Rush.frame_pose(orb_effects, world_view, f, frame_number)
		if f.action_slot >= 0 and f.move_at(f.action_slot).has("martial_fx"):
			Martial.cast(orb_effects, world_view, f, frame_number)
		elif _combos.has(f) and _combos[f].move.get("martial_fx") == "double_kick":
			Martial.follow(orb_effects, world_view, f, _combos[f].wait)
		if f.action_slot >= 0 and f.windup_left > 0 and f.move_at(f.action_slot).has("ram_fx"):
			Ram.charge(orb_effects, world_view, f, frame_number - f.action_started)
	for burst in bursts:
		if String(burst.kind).begins_with("directional_rush_"):
			Rush.draw_event(orb_effects, world_view, burst)
		elif burst.kind in ["martial_wake","martial_hit","martial_heal"]:
			Martial.draw(orb_effects,world_view,burst)
		elif burst.kind in ["ram_wake", "ram_hit", "ram_recoil"]:
			Ram.draw(orb_effects, world_view, burst)
		elif burst.kind=="special_guard":
			Volley.Arcane.barrier(orb_effects,world_view,burst)
		elif burst.kind == "wind_slow":
			Volley.Wind.slow(orb_effects,world_view,burst)
		elif burst.kind == "bubble_slow":
			Volley.slow(orb_effects,world_view,burst)
		elif burst.kind in ["legendary_hit", "legendary_miss"]:
			Legendary.flight(orb_effects, world_view, burst.shot, frame_number, legend_warp, fighters, burst)
		elif burst.kind in ["five_stream_end", "five_hit", "muddy_drop"]:
			FiveRanged.event(orb_effects, world_view, burst, frame_number)
		elif burst.kind in ["lb_hit", "lb_miss", "lb_end", "lb_confused"]:
			LensBeam.event(orb_effects, world_view, burst)
		elif burst.kind == "volley_hit":
			Volley.impact(orb_effects,world_view,burst)
		elif burst.kind in ["volley_showcase_fade", "volley_showcase_status", "psybeam_stream_end"]:
			Volley.paint_showcase(orb_effects, Volley.showcase_event(world_view, burst))
		elif burst.kind == "volley_fade":
			var t := float(burst.left)/float(burst.max)
			var pos := world_view.screen_point(burst.position,burst.height)
			var dir := Volley.axis(world_view,burst.position,burst.height,burst.direction)
			for i in 7:
				var ray := dir.rotated((i-3)*0.18)
				Volley.fleck(orb_effects,pos+ray*38*(1-t),ray,5*t,Color(burst.color,t))
		elif burst.kind == "blade_wake":
			Blade.wake(orb_effects, world_view, burst)
		elif burst.kind == "blade_swing":
			Blade.swing(orb_effects, world_view, burst)
	for fighter in fighters:
		if fighter.visible and fighter.major == "冰冻":
			Charged.Element.frozen(orb_effects, Electric.body(world_view, fighter), world_view.screen_scale(fighter.position) * fighter.sprite_scale)
		if fighter.action_slot >= 0 and fighter.visible:
			var active := fighter.move_at(fighter.action_slot)
			if active.has("blade_fx"):
				Blade.cast(orb_effects, world_view, fighter, active.blade_fx, frame_number, LOCK_STRIKE_DELAY)
			elif active.has("charged_fx"):
				Charged.cast(orb_effects, world_view, fighter, enemy if fighter == player else player,
					active.charged_fx, frame_number, LOCK_STRIKE_DELAY)
			var key: String = active.get("electric_fx", "")
			if not key.is_empty():
				Electric.charge(orb_effects, world_view, fighter, key, frame_number - fighter.action_started)
	for burst in bursts:
		# Fresh freeze shells must not cover the closing teeth or the frost fracture.
		if burst.kind == CloseTechnique.KIND and burst.style == "ice_fang":
			CloseTechnique.draw_event(orb_effects, world_view, burst)
		elif burst.kind == "beam_retract":
			var start := world_view.screen_point(burst.origin, burst.origin_lift)
			var tip := world_view.screen_point(burst.position, burst.height)
			var fade := float(burst.left) / float(burst.max)
			Charged.Beam.beam(orb_effects, start, start.lerp(tip, fade), world_view.screen_scale(burst.origin), frame_number, fade)
		elif burst.kind == "charged_wake":
			Charged.trail(orb_effects, world_view, burst)
		elif burst.kind in ["charged_hit", "charged_swing"] and burst.left > 0:
			Charged.finish(orb_effects, world_view, burst)
		elif burst.kind in ["charge_boost", "charged_paralysis", "fang_flinch", "armor_drop", "burn_flare"]:
			Charged.feedback(orb_effects, world_view, burst)
		elif burst.kind in ["electric_hit", "spark_wake"]:
			Electric.impact(orb_effects, world_view, burst)
	for fighter in fighters:
		if fighter.action_slot < 0 or fighter.windup_left <= 0:
			continue
		var move := fighter.move_at(fighter.action_slot)
		var age := frame_number - fighter.action_started
		var progress := float(age + 1) / float(age + fighter.windup_left)
		var target := enemy if fighter == player else player
		if move.has("legendary_fx"):
			Legendary.windup(orb_effects, world_view, fighter, target, frame_number,
				type_color(move.type), legend_warp, fighters)
		elif move.has("five_style"):
			FiveRanged.windup(orb_effects, world_view, fighter, target, frame_number)
		elif _five_art != null and move.has("onslaught_ranged") and int(move.official_move_id) in [161, 192]:
			var muzzle := _tri_muzzle(fighter,target.position) if move.onslaught_ranged == "tri_attack" else (
				fighter.position + fighter.facing * 14.0)
			_five_art.render(orb_effects, world_view, move.onslaught_ranged, "cast",
				muzzle, target.position, clampf(progress, 0.0, 1.0),
				{"lift":fighter.height + 30.0, "age":float(age)})
		elif move.has("lens_beam_fx"):
			LensBeam.cast(orb_effects, world_view, fighter, target, frame_number)
		elif move.has("volley_fx"):
			Volley.cast(orb_effects,world_view,fighter,move.volley_fx,age,progress,target)
		elif move.get("psyshock_effect", false):
			PsyshockEffect.draw_charge(orb_effects, world_view, fighter, age, progress)
		elif move.get("magical_leaf_effect", false):
			MagicalLeafEffect.draw_charge(orb_effects, world_view, fighter, target, progress)
		elif move.get("energy_ball_effect", false):
			var muzzle := AuraSphereEffect.charge_point(fighter, target)
			EnergyBallEffect.draw_charge(orb_effects, world_view, muzzle, fighter.height, age, progress)
		elif move.get("aura_sphere_effect", false):
			AuraSphereEffect.draw_charge(orb_effects, world_view, fighter, target, age, progress)
		elif move.get("gleam_effect", false):
			var point := fighter.position + fighter.facing * minf(25.0, maxf(0.0, fighter.position.distance_to(target.position) - float(move.width) * 0.5))
			Gleam.draw_charge(orb_effects, world_view, point, fighter.height, progress)

	for effect in projectiles:
		if effect.frame > frame_number:
			continue
		var age := frame_number - int(effect.frame)
		if effect.move.has("legendary_fx"):
			Legendary.flight(orb_effects, world_view, effect, frame_number, legend_warp, fighters)
		elif effect.move.has("five_style"):
			FiveRanged.stream(orb_effects, world_view, effect, frame_number)
		elif _five_art != null and effect.move.has("onslaught_ranged"):
			var tip: Vector2 = effect.position
			if effect.move.onslaught_ranged == "tri_attack":
				var source: Fighter = effect.source
				if _tri_beam_actor_active(source) and _tri_beam_actor_active(effect.target):
					_five_art.render(orb_effects, world_view, "tri_attack", "flight", _tri_muzzle(source, tip),
						tip, 0.0, {"from_height":source.height + 30.0, "to_height":float(effect.height) + 30.0,
							"age":float(age)})
				continue
			var step_size := float(effect.speed) * STEP
			var trail_length := minf(float(age + 1) * step_size, 148.0)
			var direction: Vector2 = effect.direction
			var tail := tip - direction * trail_length
			var lift := float(effect.height) + 30.0
			var converge := 1.0 - smoothstep(12.0, 150.0, tip.distance_to(effect.target.position))
			if effect.has("zap_whizz_frame"):
				var whizz_offset := direction.orthogonal() * 24.0 * (1.0 - exp(-0.55 * float(frame_number - int(effect.zap_whizz_frame) + 1)))
				tip += whizz_offset
				tail += whizz_offset
			_five_art.render(orb_effects, world_view, effect.move.onslaught_ranged, "flight",
				tail, tip, converge, {"from_height":lift-float(effect.get("zap_slope", 0.0))*trail_length,
					"to_height":lift,"age":float(age),"variant":int(effect.get("onslaught_ordinal", 0))})
		elif effect.move.has("lens_beam_fx"):
			LensBeam.flight(orb_effects, world_view, effect, frame_number)
		elif effect.move.has("volley_fx"):
			Volley.flight(orb_effects,world_view,effect,age,_active_weather())
		elif effect.move.has("charged_fx"):
			Charged.Beam.beam(orb_effects, Electric.body(world_view, effect.source),
				world_view.screen_point(effect.position, effect.height + 32.0), world_view.screen_scale(effect.position), frame_number)
		elif effect.move.has("electric_fx"):
			Electric.flight(orb_effects, world_view, effect, age)
		elif effect.move.get("psyshock_effect", false):
			PsyshockEffect.draw_flight(orb_effects, world_view, effect, age)
		elif effect.move.get("magical_leaf_effect", false):
			MagicalLeafEffect.draw_flight(orb_effects, world_view, effect, age)
		elif effect.move.get("energy_ball_effect", false):
			EnergyBallEffect.draw_flight(orb_effects, world_view, effect, age)
		elif effect.move.get("aura_sphere_effect", false):
			AuraSphereEffect.draw_flight(orb_effects, world_view, effect, age)
		elif effect.move.get("gleam_effect", false):
			Gleam.draw_ring(orb_effects, world_view, effect.gleam_origin, effect.gleam_radius, effect.height, age)

	for burst in bursts:
		if burst.kind == "psyshock_impact":
			PsyshockEffect.draw_impact(orb_effects, world_view, burst)
			continue
		if burst.kind in ["magical_leaf_impact", "magical_leaf_fade"]:
			MagicalLeafEffect.draw_impact(orb_effects, world_view, burst)
			continue
		if burst.kind == "gleam_impact":
			Gleam.draw_impact(orb_effects, world_view, burst)
			continue
		if burst.kind == "aura_sphere_impact":
			AuraSphereEffect.draw_impact(orb_effects, world_view, burst)
			continue
		if burst.kind not in ["energy_ball_impact", "energy_ball_fade"]:
			continue
		var position: Vector2 = burst.position
		var lift := EnergyBallEffect.HEIGHT + float(burst.span)
		var center := world_view.screen_point(position, lift)
		var scale := world_view.screen_scale(position)
		var age := int(burst.max) - int(burst.left)
		if burst.kind == "energy_ball_impact":
			var ahead := world_view.screen_point(position + Vector2(burst.direction) * 48.0, lift)
			EnergyBallEffect.draw_impact(orb_effects, center, (ahead - center).angle(), scale, age)
		else:
			EnergyBallEffect.draw_fade(orb_effects, center, scale, age)


func _draw_gold_effects() -> void:
	for index in range(fighters.size()):
		var fighter := fighters[index]
		if not fighter.charging_gold():
			continue
		var target := fighters[1 - index]
		var age := frame_number - fighter.action_started
		var progress := float(age) / maxf(1.0, age + fighter.windup_left)
		var move := fighter.move_at(fighter.action_slot)
		var launch := GoldenShurikenEffect.launch_point(fighter.position, target.position, fighter.facing, move.width)
		var gather := fighter.position.lerp(launch, 0.32)
		var ground := gather.lerp(launch, smoothstep(0.12, 0.94, progress))
		var focus := _gold_camera_weight if fighter == player else 0.0
		GoldenShurikenEffect.draw_charge(gold_effects, world_view, ground, progress, age, focus)
	for effect in projectiles:
		if effect.has("gold_charge_frames"):
			var focus := _gold_camera_weight if effect.source == player else 0.0
			GoldenShurikenEffect.draw_flight(gold_effects, world_view, effect.position,
				effect.direction, frame_number - int(effect.frame), effect.gold_charge_frames, focus)
	for burst in bursts:
		if burst.kind == "gold_water_columns":
			GoldenShurikenEffect.draw_impact(gold_effects, world_view, burst.position, burst.max - burst.left)


func _draw_shurikens() -> void:
	var size := SHURIKEN_FRAME_SIZE * SHURIKEN_SCALE / ArenaArt.GROUND_PROJECTION
	for effect in projectiles:
		if effect.frame > frame_number or not effect.move.has("projectile_frames"):
			continue
		var pos: Vector2 = effect.position - ArenaArt.visual_lift(SHURIKEN_HEIGHT + effect.height)
		var index := (frame_number - int(effect.frame)) % SHURIKEN_FRAME_COUNT
		_draw_effect_frame(shuriken_effects, effect.move.projectile_frames, SHURIKEN_FRAME_SIZE, index,
			Rect2(pos - size * 0.5, size))


func _draw_quick_attack_trail(burst: Dictionary) -> void:
	var start: Vector2 = burst.position
	var axis: Vector2 = burst.direction
	var finish := start + axis * float(burst.span)
	var across := axis.orthogonal()
	var head := float(burst.left) / QUICK_ATTACK_TRAIL_FRAMES
	var tail := maxf(0.0, head - 1.0 / QUICK_ATTACK_TRAIL_FRAMES)
	for core: bool in [false, true]:
		var width := 7.5 if core else 16.0
		var tint := Color.WHITE if core else Color("#d9f2ff")
		var head_side := across * width * head
		var tail_side := across * width * tail
		var head_color := Color(tint, smoothstep(0.0, 0.54, head) if core else head * 0.34)
		var tail_color := Color(tint, smoothstep(0.0, 0.54, tail) if core else tail * 0.34)
		var points := PackedVector2Array([start - tail_side, finish - head_side, finish + head_side])
		var colors := PackedColorArray([tail_color, head_color, head_color])
		if tail > 0.0:
			points.append(start + tail_side)
			colors.append(tail_color)
		foreground_effects.draw_polygon(points, colors)


func _ambush_target_center(target: Fighter) -> Vector2:
	return target.position - ArenaArt.visual_lift(52.0 + target.height)


func _leaf_contact_center(target: Fighter) -> Vector2:
	return target.position - ArenaArt.visual_lift(57.0 + target.height)


func _close_combat_fist_center(source: Fighter, reach: float, height_offset := 0.0) -> Vector2:
	return source.position + source.facing * reach - ArenaArt.visual_lift(
		source.sprite_scale * 40.0 + source.height + height_offset)


func _draw_close_combat_lock(source: Fighter, target: Fighter) -> void:
	var progress := smoothstep(0.0, 8.0, float(frame_number - source.action_started + 1))
	var radius := lerpf(58.0, 42.0, progress)
	foreground_effects.draw_set_transform(target.position, 0.0, Vector2(1.0, 0.35))
	foreground_effects.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28,
		Color(CLOSE_COMBAT_GOLD, progress * 0.61), 2.1, true)
	foreground_effects.draw_colored_polygon(PackedVector2Array([
		Vector2(-7, 48), Vector2(0, 36), Vector2(7, 48), Vector2(0, 60)
	]), Color(CLOSE_COMBAT_GOLD, progress * 0.82))
	foreground_effects.draw_set_transform(Vector2.ZERO)


func _draw_close_combat_cue(source: Fighter) -> void:
	var elapsed := frame_number - (source.lock_dash_strike_frame - LOCK_STRIKE_DELAY)
	if elapsed <= 3:
		var glow := 1.0 - float(elapsed) / 6.0
		var center := _close_combat_fist_center(source, 28.0)
		foreground_effects.draw_set_transform(center, 0.0, Vector2.ONE / ArenaArt.GROUND_PROJECTION)
		foreground_effects.draw_colored_polygon(PackedVector2Array([
			Vector2(-16, 0), Vector2(-3, -3), Vector2(0, -13), Vector2(3, -3),
			Vector2(16, 0), Vector2(3, 3), Vector2(0, 13), Vector2(-3, 3)
		]), Color(CLOSE_COMBAT_WHITE, glow))
		foreground_effects.draw_set_transform(Vector2.ZERO)
	elif elapsed < LOCK_STRIKE_DELAY:
		var beat := 4 if elapsed < 8 else 8
		var strength := 1.0 - float(elapsed - beat) / 4.0
		var level := 5.0 if beat == 4 else -4.0
		_draw_close_combat_press(_close_combat_fist_center(source, 32.0, level), source.facing, strength * 0.63)


func _draw_close_combat_press(center: Vector2, direction: Vector2, strength: float) -> void:
	var angle := (direction * ArenaArt.GROUND_PROJECTION).angle()
	var scale := Vector2.ONE * (0.55 + strength * 0.45) / ArenaArt.GROUND_PROJECTION
	foreground_effects.draw_set_transform_matrix(Transform2D(
		Vector2.RIGHT.rotated(angle) * scale, Vector2.DOWN.rotated(angle) * scale, center))
	foreground_effects.draw_colored_polygon(PackedVector2Array([
		Vector2(-15, -5), Vector2(-2, -8), Vector2(6, -12), Vector2(14, -9), Vector2(19, -4),
		Vector2(19, 5), Vector2(12, 10), Vector2(4, 11), Vector2(-4, 7), Vector2(-15, 5)
	]), Color(CLOSE_COMBAT_GOLD, strength * 0.72))
	foreground_effects.draw_colored_polygon(PackedVector2Array([
		Vector2(-9, -3), Vector2(4, -6), Vector2(11, -7), Vector2(15, -3),
		Vector2(13, 5), Vector2(4, 6), Vector2(-9, 4)
	]), Color(CLOSE_COMBAT_WHITE, strength * 0.86))
	foreground_effects.draw_set_transform(Vector2.ZERO)


func _draw_blade_lock(source: Fighter, target: Fighter, color: Color) -> void:
	var progress := smoothstep(0.0, 6.0, float(frame_number - source.action_started + 1))
	var radius := lerpf(57.0, 42.0, progress)
	foreground_effects.draw_set_transform(target.position, 0.0, Vector2(1.0, 0.38))
	foreground_effects.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color(color, progress * 0.74), 2.7, true)
	var marker := PackedVector2Array([Vector2(-13, 53), Vector2(-6, 30), Vector2(14, 28),
		Vector2(7, 48), Vector2(-4, 55)])
	foreground_effects.draw_colored_polygon(marker, Color(color, progress))
	foreground_effects.draw_set_transform(Vector2.ZERO)
	if source.lock_dash_pose != Fighter.LockDashPose.WINDUP:
		return
	var wrist := source.position + source.facing * 34.0 - ArenaArt.visual_lift(43.0)
	var blade := source.facing * lerpf(5.0, 42.0, progress)
	var width := ArenaArt.visual_lift(6.0 * progress)
	foreground_effects.draw_colored_polygon(PackedVector2Array([
		wrist - width, wrist + blade - width * 0.55, wrist + blade * 0.37 + width * 0.15, wrist + width
	]), Color(color, progress))


func _draw_ambush_lock(source: Fighter, target: Fighter) -> void:
	var progress := smoothstep(0.0, 10.0, float(frame_number - source.action_started))
	var radius := lerpf(97.0, 52.0, progress)
	var marker := _ambush_target_center(target) - ArenaArt.visual_lift(12.0)
	foreground_effects.draw_set_transform(marker, 0.0, Vector2.ONE / ArenaArt.GROUND_PROJECTION)
	for angle: float in [0.0, PI]:
		var axis := Vector2.from_angle(angle)
		foreground_effects.draw_arc(Vector2.ZERO, radius, angle - 0.46, angle + 0.46, 14, AMBUSH_VIOLET, 6.0, true)
		foreground_effects.draw_arc(Vector2.ZERO, radius, angle - 0.28, angle + 0.28, 12, AMBUSH_GLEAM, 2.0, true)
		var tip := axis * (radius - 14.0)
		var base := axis * (radius - 6.0)
		foreground_effects.draw_colored_polygon(PackedVector2Array([
			tip, base + axis.orthogonal() * 5.0, base - axis.orthogonal() * 5.0]), AMBUSH_GLEAM)
	foreground_effects.draw_set_transform(Vector2.ZERO)
	if source.lock_dash_pose == Fighter.LockDashPose.WINDUP:
		var hand := source.position + source.facing * 28.0 - ArenaArt.visual_lift(35.0)
		var angle := (source.facing * ArenaArt.GROUND_PROJECTION).angle() - 0.53
		foreground_effects.draw_set_transform(hand, 0.0, Vector2.ONE / ArenaArt.GROUND_PROJECTION)
		var glint := Vector2.from_angle(angle) * 18.0 * progress
		foreground_effects.draw_line(-glint, glint, Color(AMBUSH_VIOLET, progress), 6.0, true)
		foreground_effects.draw_line(-glint * 0.5, glint * 0.5, Color(AMBUSH_GLEAM, progress), 2.0, true)
		foreground_effects.draw_set_transform(Vector2.ZERO)


func _draw_close_strike_cue(source: Fighter) -> void:
	var elapsed := frame_number - (source.lock_dash_strike_frame - LOCK_STRIKE_DELAY)
	var progress := clampf(float(elapsed) / LOCK_STRIKE_DELAY, 0.0, 1.0)
	var color := LEAF_LIME if source.lock_dash_style == "leaf_blade" else AMBUSH_VIOLET
	if source.lock_dash_style == "x_scissor":
		color = XScissorEffect.CYAN
	elif source.lock_dash_style == "aerial_ace":
		color = AERIAL_ACE_ICE
	var glint := source.position + source.facing * 29.0 - ArenaArt.visual_lift(45.0)
	var angle := (source.facing * ArenaArt.GROUND_PROJECTION).angle() - 0.49
	foreground_effects.draw_set_transform(glint, angle, Vector2.ONE / ArenaArt.GROUND_PROJECTION)
	var width := lerpf(42.0, 21.0, progress)
	var alpha := lerpf(1.0, 0.55, progress)
	var blade := PackedVector2Array([
		Vector2(-width * 0.55, 0), Vector2(0, -6),
		Vector2(width, 0), Vector2(0, 6)])
	foreground_effects.draw_colored_polygon(blade, Color(color, alpha * 0.92))
	foreground_effects.draw_line(Vector2(-width * 0.36, 0), Vector2(width * 0.84, 0), Color.WHITE, 2.8, true)
	foreground_effects.draw_set_transform(Vector2.ZERO)


func _draw_ace_lock(source: Fighter, target: Fighter) -> void:
	var alpha := smoothstep(0.0, 11.0, float(frame_number - source.action_started + 1))
	var radius := lerpf(66.0, 47.0, alpha)
	var center := target.position - ArenaArt.visual_lift(51.0 + target.height)
	foreground_effects.draw_set_transform(center, 0.0, Vector2.ONE / ArenaArt.GROUND_PROJECTION)
	for angle: float in [0.0, PI]:
		foreground_effects.draw_arc(Vector2.ZERO, radius, angle - 0.37, angle + 0.37, 14,
			Color(AERIAL_ACE_ICE, alpha * 0.82), 2.6, true)
	foreground_effects.draw_set_transform(Vector2.ZERO)


func _draw_ace_orbit(canvas: CanvasItem, fighter: Fighter, behind: bool) -> void:
	var alpha := 0.0
	var elapsed := float(frame_number - fighter.action_started)
	match fighter.lock_dash_pose:
		Fighter.LockDashPose.WINDUP:
			alpha = smoothstep(0.0, 10.0, elapsed + 1.0)
		Fighter.LockDashPose.DASH:
			alpha = 1.0 - smoothstep(0.0, 5.0, float(frame_number - fighter.lock_dash_started))
	if alpha <= 0.0:
		return
	var center := fighter.position - ArenaArt.visual_lift(51.0 + fighter.height)
	var horizontal := lerpf(50.0, 106.0, alpha)
	var vertical := lerpf(29.0, 56.0, alpha)
	var edge := PackedVector2Array([Vector2(-35, 9), Vector2(-22, -5), Vector2(-10, -13),
		Vector2(8, -17), Vector2(34, -15), Vector2(17, -9), Vector2(5, -1), Vector2(-13, 3)])
	var core := PackedVector2Array([Vector2(-25, 5), Vector2(-12, -7), Vector2(8, -14),
		Vector2(29, -15), Vector2(11, -8), Vector2(0, -1)])
	for index in range(8):
		var angle := index * TAU / 8.0 + elapsed * 0.21
		var depth := sin(angle)
		if (depth < 0.0) != behind:
			continue
		var point := center + Vector2(cos(angle) * horizontal, depth * vertical) / ArenaArt.GROUND_PROJECTION
		var rotation := angle + PI * 0.48
		var scale := Vector2(lerpf(0.68, 1.0, alpha) + float(index % 3) * 0.1, lerpf(0.63, 1.0, alpha))
		scale /= ArenaArt.GROUND_PROJECTION
		canvas.draw_set_transform_matrix(Transform2D(
			Vector2.RIGHT.rotated(rotation) * scale, Vector2.DOWN.rotated(rotation) * scale, point))
		var visibility := alpha * (0.69 if behind else 1.0)
		canvas.draw_colored_polygon(edge, Color(AERIAL_ACE_BLUE, 0.80 * visibility))
		canvas.draw_colored_polygon(core, Color(AERIAL_ACE_WHITE, visibility))
	canvas.draw_set_transform(Vector2.ZERO)


func _draw_ace_glint(canvas: CanvasItem, position: Vector2, radius: float, opacity: float) -> void:
	var shape := PackedVector2Array([Vector2(-radius, 0), Vector2(-4, -3), Vector2(0, -radius * 0.78),
		Vector2(4, -3), Vector2(radius, 0), Vector2(4, 3), Vector2(0, radius * 0.78), Vector2(-4, 3)])
	canvas.draw_set_transform(position, -0.38, Vector2.ONE / ArenaArt.GROUND_PROJECTION)
	canvas.draw_colored_polygon(shape, Color(AERIAL_ACE_WHITE, opacity))
	canvas.draw_set_transform(Vector2.ZERO)


func _draw_ace_return_light(fighter: Fighter) -> void:
	var elapsed := fighter.ace_return_clock - Fighter.ACE_RETURN_DELAY
	var alpha := 1.0 - smoothstep(float(Fighter.ACE_RETURN_TRAVEL - 3),
		float(Fighter.ACE_RETURN_TRAVEL), float(elapsed))
	var point := fighter.position - ArenaArt.visual_lift(42.0 + fighter.height)
	var angle := (fighter.facing * ArenaArt.GROUND_PROJECTION).angle()
	var scale := Vector2.ONE / ArenaArt.GROUND_PROJECTION
	foreground_effects.draw_set_transform_matrix(Transform2D(
		Vector2.RIGHT.rotated(angle) * scale, Vector2.DOWN.rotated(angle) * scale, point))
	foreground_effects.draw_colored_polygon(PackedVector2Array([
		Vector2(-45, 0), Vector2(-14, -8), Vector2(5, -16), Vector2(27, -8),
		Vector2(34, 0), Vector2(25, 9), Vector2(5, 16), Vector2(-15, 8)
	]), Color(AERIAL_ACE_ICE, alpha * 0.87))
	foreground_effects.draw_colored_polygon(PackedVector2Array([
		Vector2(-36, 0), Vector2(-10, -5), Vector2(9, -10), Vector2(24, -5),
		Vector2(29, 0), Vector2(22, 5), Vector2(9, 10), Vector2(-10, 5)
	]), Color(AERIAL_ACE_WHITE, alpha))
	foreground_effects.draw_set_transform(Vector2.ZERO)
	if elapsed < 4:
		_draw_ace_glint(foreground_effects, point, 35.0 - elapsed * 4.0, alpha * (1.0 - elapsed * 0.20))


func _draw_locked_dash_frame(burst: Dictionary, index: int, effect_scale: float, art_forward: float) -> void:
	var direction: Vector2 = burst.direction * ArenaArt.GROUND_PROJECTION
	if direction.is_zero_approx():
		direction = Vector2.RIGHT
	var angle := direction.angle() - art_forward
	var scale := Vector2.ONE * effect_scale / ArenaArt.GROUND_PROJECTION
	foreground_effects.draw_set_transform_matrix(Transform2D(
		Vector2.RIGHT.rotated(angle) * scale, Vector2.DOWN.rotated(angle) * scale, burst.position))
	_draw_effect_frame(foreground_effects, burst.texture, LOCK_DASH_FRAME_SIZE, index,
		Rect2(-LOCK_DASH_FRAME_SIZE * 0.5, LOCK_DASH_FRAME_SIZE))
	foreground_effects.draw_set_transform(Vector2.ZERO)


func support_badges(fighter: Fighter) -> Dictionary:
	var side := fighters.find(fighter)
	if side < 0:
		return {}
	var badges := {}
	if _screens[side].has("光墙"):
		badges["光墙"] = int(_screens[side]["光墙"])
	if _tailwind_until[side]>frame_number:
		badges["顺风"]=_tailwind_until[side]-frame_number
	if _status_aqua.has(fighter):
		badges["水流环"] = maxi(0, int(_status_aqua[fighter].end) - frame_number)
	if fighter.roost_grounded:
		badges["羽栖"] = 0
	var slow_left := Tempo.slow_start_remaining(fighter, frame_number)
	if slow_left > 0:
		badges["慢启动"] = slow_left
	var truant_left := Tempo.truant_remaining(fighter, frame_number)
	if truant_left > 0:
		badges["懒惰"] = truant_left
	return badges


func _draw_status_overlay() -> void:
	_draw_six_moves()
	_draw_sky_attack_rig()
	_draw_seven_moves()
	_draw_four_moves()
	_draw_five_onslaught()
	_frenzy.draw(self,_status_overlay)
	_blast.draw_air(self,_status_overlay)
	_ultimate.draw(self,_status_overlay)
	_ten.draw(self,_status_overlay)
	_kinetic.draw(self,_status_overlay)
	_vvs.draw(self, _status_overlay)
	_signature.draw(self, _status_overlay)
	_field_moves.draw(self, _status_overlay)
	for side in fighters.size():
		if _absent(side) or not result.is_empty():
			continue
		var f := fighters[side]
		if f.hp <= 0:
			continue
		var point := world_view.screen_point(f.position, f.height)
		var scale_at := world_view.screen_scale(f.position)
		if _status_aqua.has(f):
			StatusMoveArt.draw_aqua(_status_overlay, point, f.sprite_scale,
				(frame_number - int(_status_aqua[f].start)) * STEP, true, scale_at)
		if _screens[side].has("光墙"):
			var total := int(_screen_totals[side].get("光墙", STATUS_SCREEN_FRAMES))
			var age := (total - int(_screens[side]["光墙"])) * STEP
			var hit_age := (frame_number - int(_status_screen_hit[side])) * STEP if _status_screen_hit[side] >= 0 else -1.0
			StatusMoveArt.draw_light_screen_screen(_status_overlay, world_view, f.position, f.height,
				_status_screen_direction[side], age, hit_age, false, float(total) * STEP)
		if _status_guards.has(f):
			var state: Dictionary = _status_guards[f]
			var left := int(state.until) - frame_number
			var shell := clampf(left / 4.0, 0.0, 1.0) if left > 0 else 0.0
			var guard_hit_age := (frame_number - int(state.hit)) * STEP if state.hit >= 0 else -1.0
			StatusMoveArt.draw_protect_screen(_status_overlay, world_view, f.position, f.height,
				shell, guard_hit_age, state.direction)
		elif f.action_slot >= 0 and f.move_at(f.action_slot).get("status_vfx", "") == "protect":
			var opening := .54 * clampf(float(frame_number - f.action_started) / STATUS_GUARD_WINDUP, 0.0, 1.0)
			StatusMoveArt.draw_protect_screen(_status_overlay, world_view, f.position, f.height,
				opening, -1.0, f.facing)
	for event in _status_visuals:
		var age := (frame_number - int(event.start)) * STEP
		var actor: Fighter = event.actor
		var side := fighters.find(actor)
		if event.kind == "screen_break":
			StatusMoveArt.draw_light_screen_screen(_status_overlay, world_view, event.at, 0.0,
				event.direction, 0.0, age, true)
			continue
		if side < 0 or _absent(side) or actor.hp <= 0:
			continue
		var scale_at := world_view.screen_scale(actor.position)
		var point := world_view.screen_point(actor.position, actor.height)
		match event.kind:
			"heal_received":
				StatusMoveArt.draw_heal_received(_status_overlay,
					world_view.screen_point(actor.position, actor.height + 30.0 * actor.sprite_scale), age, scale_at)
			"aqua_received":
				StatusMoveArt.draw_aqua_received(_status_overlay,
					world_view.screen_point(actor.position, actor.height + 20.0 * actor.sprite_scale), age, scale_at)
			"roost_landing", "roost_heal":
				StatusMoveArt.draw_roost(_status_overlay, point, age, event.kind == "roost_heal", scale_at)


# The six-move overlay receives only world data from combat. It never applies damage.
func _six_event(id: int, phase: StringName, a: Vector2, b: Vector2, life: int = 24, actor: Fighter = null) -> void:
	if phase == &"trail":
		var key := Vector2i(id, fighters.find(actor) if actor != null else -1)
		if not _six_trails.has(key) or frame_number - int(_six_trails[key].last) > 6:
			_six_trails[key] = {"last":frame_number, "actor":actor, "tail":[a], "lifts":[_six_trail_height(id, actor)]}
		var trail: Dictionary = _six_trails[key]
		trail.last = frame_number
		trail.tail.append(b)
		trail.lifts.append(_six_trail_height(id, actor))
		if trail.tail.size() > 14:
			trail.tail.pop_front()
			trail.lifts.pop_front()
		return
	if phase not in [&"release", &"bind"]:
		_six_events.append({"id":id, "phase":phase, "a":a, "b":b, "actor":actor, "start":frame_number, "life":life})
	if phase in [&"release", &"enter", &"exit", &"recoil", &"land", &"bind", &"tick"]:
		_six_audio(id, phase)


func _six_audio(id: int, phase: StringName) -> void:
	SixMoveSfx.play(self, id, phase)


func _six_trail_height(id: int, actor: Fighter) -> float:
	if actor == null:
		return 15.0
	var height := actor.height
	if id == 413:
		height += actor.brave_bird_lift + actor.sprite_scale * 35.0
	elif id == 566:
		height += actor.sprite_scale * 17.0
	else:
		height += actor.sprite_scale * 12.0
	return height


func _six_catch_profile(catch_state: Dictionary) -> Vector2:
	if catch_state.is_empty():
		return Vector2.ZERO
	var age := float(frame_number - int(catch_state.start))
	if age < SIX_PSY_HOLD:
		var rise := smoothstep(0.0, 68.0, age)
		return Vector2(150.0 * rise, smoothstep(1.0, 12.0, age))
	var fall := clampf((age - SIX_PSY_HOLD) / float(SIX_PSY_FALL), 0.0, 1.0)
	return Vector2(150.0 * (1.0 - fall * fall), 0.0)


func _six_end_gunk_stream(shot: Dictionary, victim: Fighter = null) -> void:
	# The damaging projectile is already settled. This is a separate visual receipt.
	_six_gunk_streams.append({
		"source":shot.source, "victim":victim, "at":shot.position,
		"lift":float(shot.height) + 33.0 * shot.source.sprite_scale,
		"start":frame_number, "release":int(shot.release_frame),
		"life":SIX_GUNK_SUSTAIN if victim != null else SIX_GUNK_RETRACT
	})


func _six_update() -> void:
	_six_gunk_streams = _six_gunk_streams.filter(func(stream: Dictionary) -> bool:
		return frame_number - int(stream.start) < int(stream.life))
	for f: Fighter in _six_catches.keys():
		var state: Dictionary = _six_catches[f]
		var side := fighters.find(f)
		if side < 0 or _absent(side) or f.hp <= 0:
			_six_catches.erase(f)
		elif frame_number - int(state.start) >= SIX_PSY_HOLD + SIX_PSY_FALL:
			_six_catches.erase(f)
			_six_event(326, &"land", f.position, f.position, 25, f)
	for f: Fighter in _six_magma_binds.keys():
		if not fighters.has(f) or f.hp <= 0 or not f.effects.has("束缚") or not result.is_empty():
			_six_magma_binds.erase(f)
	for key: Vector2i in _six_trails.keys():
		if int(_six_trails[key].last) + 13 <= frame_number:
			_six_trails.erase(key)
	_six_events = _six_events.filter(func(event: Dictionary) -> bool: return frame_number - int(event.start) < int(event.life))


func _six_muzzle(f: Fighter, toward: Vector2) -> Vector2:
	return SixMoveArt.muzzle(world_view, f, toward)


func _draw_sky_attack_rig() -> void:
	for f: Fighter in fighters:
		if f.sky_morph <= 0.002 or f.hp <= 0 or not f.visible:
			continue
		var z := f.height + f.sky_lift + 29.0*f.sprite_scale
		var at := world_view.screen_point(f.position,z)
		var aim := world_view.screen_point(f.position + f.facing*112.0,z - f.sky_lift*f.sky_dive*1.15)
		var scale := world_view.screen_scale(f.position)*(1.16+0.13*f.sky_dive)
		SkyAttackArt.draw(_status_overlay,at,at.direction_to(aim),scale,
			(frame_number-f.action_started)*STEP,f.sky_morph,f.sky_dive)


func _draw_six_moves() -> void:
	for shot in projectiles:
		if not shot.move.get("six_ranged", false) or shot.frame > frame_number:
			continue
		var id := int(shot.move.official_move_id)
		var head := world_view.screen_point(shot.position, float(shot.height) + 33.0 * shot.source.sprite_scale)
		var mouth := _six_muzzle(shot.source, shot.position)
		SixMoveArt.draw_fx(_status_overlay, id, &"flight", mouth, head, (frame_number - int(shot.release_frame)) * STEP,
			0.0, world_view.screen_scale(shot.position))
	for clash in ranged_clashes:
		for shot: Dictionary in [clash.first, clash.second]:
			if not shot.move.get("six_ranged", false) or shot.move.official_move_id != 441:
				continue
			var at: Vector2 = clash.position
			var head := world_view.screen_point(at, float(clash.height) + 33.0 * shot.source.sprite_scale)
			SixMoveArt.draw_fx(_status_overlay, 441, &"flight", _six_muzzle(shot.source, at), head,
				(frame_number - int(shot.release_frame)) * STEP, 0.0, world_view.screen_scale(at))
	for stream in _six_gunk_streams:
		var source: Fighter = stream.source
		var source_side := fighters.find(source)
		if source_side < 0 or _absent(source_side) or not source.visible:
			continue
		var age := frame_number - int(stream.start)
		var at: Vector2 = stream.at
		var height: float = stream.lift
		var victim: Fighter = stream.victim
		if victim != null and victim.hp > 0 and not _absent(fighters.find(victim)):
			var connect := smoothstep(0.0, 5.0, float(age))
			at = at.lerp(victim.position, connect)
			height = lerpf(height, victim.height + 30.0 * victim.sprite_scale, connect)
		var mouth := _six_muzzle(source, at)
		var head := world_view.screen_point(at, height)
		var progress := float(age) / float(stream.life)
		if victim == null:
			progress = lerpf(0.67, 1.0, progress)
		SixMoveArt.draw_fx(_status_overlay, 441, &"sustain", mouth, head,
			(frame_number - int(stream.release)) * STEP, progress, world_view.screen_scale(at))
	for f: Fighter in _six_catches:
		var state: Dictionary = _six_catches[f]
		var age := frame_number - int(state.start)
		var source: Fighter = state.source
		if age < SIX_PSY_HOLD and fighters.has(source) and source.hp > 0 and source.visible:
			var profile := _six_catch_profile(state)
			var center := world_view.screen_point(f.position, f.height + profile.x + 24.0 * f.sprite_scale)
			SixMoveArt.draw_fx(_status_overlay, 326, &"hold", _six_muzzle(source, f.position), center,
				age * STEP, float(age) / SIX_PSY_HOLD, world_view.screen_scale(f.position) * maxf(1.0, f.sprite_scale / 1.5))
	for f: Fighter in _six_magma_binds:
		var age := (frame_number - int(_six_magma_binds[f])) * STEP
		var base := world_view.screen_point(f.position, f.height + 2.0)
		SixMoveArt.draw_fx(_status_overlay, 463, &"bind", base, base, age, 0.0, world_view.screen_scale(f.position))
	for key: Vector2i in _six_trails:
		var state: Dictionary = _six_trails[key]
		var age := frame_number - int(state.last)
		var first := mini(state.tail.size() - 2, floori(float(age) * 0.8))
		var path := PackedVector2Array()
		for i in range(first, state.tail.size()):
			path.append(world_view.screen_point(state.tail[i], state.lifts[i]))
		var a := path[path.size() - 1]
		var heading := path[path.size() - 2].direction_to(a)
		SixMoveArt.draw_fx(_status_overlay, key.x, &"trail", a, a + heading * 16.0, frame_number * STEP,
			float(age) / 13.0, world_view.screen_scale(state.tail.back()), path)
	for f: Fighter in fighters:
		var morph := f.brave_bird_morph
		if morph <= 0.001 or not f.visible or f.hp <= 0:
			continue
		var lift := f.height + f.brave_bird_lift + 27.0 * f.sprite_scale
		var point := world_view.screen_point(f.position, lift)
		var d := f.facing if not f.facing.is_zero_approx() else Vector2.RIGHT
		var nose_aim := world_view.screen_point(f.position + d * 108.0,
			lift - f.brave_bird_lift * f.brave_bird_dive * 0.92)
		var size := world_view.screen_scale(f.position) * (1.05 + 0.12 * f.brave_bird_dive)
		BraveBirdArt.draw_bird(_status_overlay, point, point.direction_to(nose_aim), size,
			(frame_number - f.action_started) * STEP, morph, f.brave_bird_dive)
	for event in _six_events:
		var f: Fighter = event.actor
		var lift := 32.0 if f == null else f.height + 26.0 * f.sprite_scale
		var on_ground: bool = event.phase in [&"enter", &"exit", &"land", &"tick"]
		var point: Vector2 = event.a
		if f != null and event.phase in [&"tick", &"poison"]:
			point = f.position
			if not fighters.has(f) or _absent(fighters.find(f)) or f.hp <= 0:
				continue
		var a := world_view.screen_point(point, 0.0 if on_ground else lift)
		var b := world_view.screen_point(event.b, 0.0 if on_ground else lift)
		var age := frame_number - int(event.start)
		if event.id == 413 and event.phase == &"hit":
			BraveBirdArt.draw_impact(_status_overlay, a, b, world_view.screen_scale(point), float(age) / int(event.life))
		else:
			SixMoveArt.draw_fx(_status_overlay, event.id, event.phase, a, b, age * STEP,
				float(age) / int(event.life), world_view.screen_scale(point))


func _seven_event(id: int, phase: StringName, a: Vector2, b: Vector2, life: int,
		actor: Fighter = null, params: Dictionary = {}) -> void:
	if phase == &"trail":
		var key := Vector2i(id, fighters.find(actor))
		if not _seven_trails.has(key) or frame_number - int(_seven_trails[key].last) > 7:
			_seven_trails[key] = {"tail":[a], "last":frame_number}
		var trace: Dictionary = _seven_trails[key]
		trace.last = frame_number
		trace.tail.append(b)
		if trace.tail.size() > 14:
			trace.tail.pop_front()
		return
	if phase == &"interrupt":
		_seven_events = _seven_events.filter(func(e: Dictionary) -> bool:
			return not (e.id == id and e.phase == &"charge" and e.actor == actor))
	if phase != &"release":
		_seven_events.append({"id":id,"phase":phase,"a":a,"b":b,"life":life,
			"actor":actor,"start":frame_number,"params":params})
	var cue := phase
	if phase == &"boost": cue = &"attack_up"
	if phase == &"debuff": cue = &"sp_attack_down"
	if cue in [&"charge",&"release",&"interrupt",&"switch",&"heal",&"attack_up",&"sp_attack_down"]:
		SevenMoveSfx.play(self,id,cue,1.0,float(params.get("hp_ratio",1.0)))


func _seven_update() -> void:
	_seven_events = _seven_events.filter(func(e: Dictionary) -> bool: return frame_number - int(e.start) < int(e.life))
	_seven_streams = _seven_streams.filter(func(e: Dictionary) -> bool: return frame_number - int(e.start) < int(e.life))
	for key in _seven_trails.keys():
		if frame_number - int(_seven_trails[key].last) > 12:
			_seven_trails.erase(key)


func _seven_draw_live(shot: Dictionary, at: Vector2, lift: float) -> void:
	var id := int(shot.move.official_move_id)
	var source: Fighter = shot.source
	var a := _six_muzzle(source, at)
	var b := world_view.screen_point(at, lift + 31.0 * source.sprite_scale)
	var age := (frame_number - int(shot.release_frame)) * STEP
	SevenAttackArt.draw_fx(_status_overlay,id,&"flight",a,b,age,0.0,world_view.screen_scale(at),
		PackedVector2Array(),{"hp_ratio":shot.cast.get("eruption_ratio",1.0)})


func _draw_seven_moves() -> void:
	for shot in projectiles:
		if not shot.move.get("seven_ranged", false) or shot.frame > frame_number or shot.has("flame_origin"):
			continue
		_seven_draw_live(shot, shot.position, float(shot.height))
	for clash in ranged_clashes:
		for shot: Dictionary in [clash.first,clash.second]:
			if shot.move.get("seven_ranged",false) and shot.move.official_move_id in [225,595]:
				_seven_draw_live(shot,clash.position,float(clash.height))
	for stream in _seven_streams:
		var source: Fighter = stream.source
		var victim: Fighter = stream.victim
		if _absent(fighters.find(source)) or source.hp <= 0:
			continue
		var age := frame_number - int(stream.start)
		var point: Vector2 = stream.at
		var height: float = stream.height
		if victim.hp > 0 and not _absent(fighters.find(victim)):
			var follow := smoothstep(0.0,5.0,float(age))
			point = point.lerp(victim.position,follow)
			height = lerpf(height,victim.height+30.0*victim.sprite_scale,follow)
		SevenAttackArt.draw_fx( _status_overlay, stream.id, &"sustain",_six_muzzle(source,point),
			world_view.screen_point(point,height),age*STEP,float(age)/int(stream.life),world_view.screen_scale(point))
	for key: Vector2i in _seven_trails:
		var state: Dictionary = _seven_trails[key]
		var path := PackedVector2Array()
		var shrink := mini(state.tail.size()-2,frame_number-int(state.last))
		for j in range(shrink,state.tail.size()):
			path.append(world_view.screen_point(state.tail[j],21.0))
		if path.size() > 1:
			var at := path[path.size()-1]
			SevenAttackArt.draw_fx(_status_overlay,key.x,&"trail",at,at+(at-path[path.size()-2]),
				frame_number*STEP,float(frame_number-int(state.last))/12.0,world_view.screen_scale(state.tail.back()),path)
	for e in _seven_events:
		var f: Fighter = e.actor
		var phase: StringName = e.phase
		var pa: Vector2 = e.a
		var pb: Vector2 = e.b
		var lift_a := 30.0 if f == null else f.height+26.0*f.sprite_scale
		var lift_b := lift_a
		if phase == &"switch":
			lift_a = 0.0
			lift_b = lift_a
		elif phase in [&"heal",&"paralysis",&"debuff"] and f != null:
			if _absent(fighters.find(f)) or f.hp <= 0: continue
			pa = f.position
		elif phase == &"charge" and f != null:
			if f.action_slot < 0 or f.windup_left <= 0 or f.move_at(f.action_slot).get("official_move_id",0) != e.id:
				continue
			pa = f.position
		elif phase in [&"drain",&"boost"] and f != null:
			if _absent(fighters.find(f)) or f.hp <= 0: continue
			pb = f.position
		var age := frame_number-int(e.start)
		SevenAttackArt.draw_fx(_status_overlay,e.id,phase,world_view.screen_point(pa,lift_a),
			world_view.screen_point(pb,lift_b),age*STEP,float(age)/int(e.life),world_view.screen_scale(pa),PackedVector2Array(),e.params)
		if e.id == 284 and phase == &"hit" and age < 21 and f != null and f.hp > 0 and not _absent(fighters.find(f)):
			SevenAttackArt.draw_fx(_status_overlay,284,&"impact_follow",world_view.screen_point(f.position,lift_a),
				world_view.screen_point(pa,lift_a),age*STEP,float(age)/21.0,world_view.screen_scale(f.position),PackedVector2Array(),e.params)


static func _hyper_voice_half_width(distance: float) -> float:
	return lerpf(18.0,92.0,smoothstep(0.0,710.0,distance))


static func _hyper_voice_crossing(from: Vector2,to: Vector2,axis: Vector2,width: float) -> float:
	if axis.is_zero_approx():
		axis = Vector2.RIGHT
	var lateral := axis.orthogonal()
	# One pressure front: wider across the voice, shallower along its travel.
	var start := Vector2(from.dot(axis)/33.0,from.dot(lateral)/width)
	var end := Vector2(to.dot(axis)/33.0,to.dot(lateral)/width)
	return _swept_circle_contact(start,end,1.0)


func _four_event(id: int, phase: StringName, a: Vector2, b: Vector2, life: int,
		actor: Fighter = null, params: Dictionary = {}) -> void:
	if phase == &"trail":
		var key := Vector2i(id, fighters.find(actor))
		var lift := float(actor.height)+25.0*actor.sprite_scale if actor != null else 25.0
		if not _four_trails.has(key) or frame_number-int(_four_trails[key].last)>7:
			_four_trails[key] = {"tail":[a],"lift":[float(params.get("lift_a",lift))],"last":frame_number}
		var trace: Dictionary = _four_trails[key]
		trace.last = frame_number
		trace.tail.append(b)
		trace.lift.append(float(params.get("lift_b",lift)))
		if trace.tail.size()>14:
			trace.tail.pop_front()
			trace.lift.pop_front()
		return
	if phase in [&"release",&"interrupt",&"flight"] and id==143:
		_four_events = _four_events.filter(func(evt: Dictionary) -> bool:
			return not(evt.id==id and evt.actor==actor and evt.phase in [&"charge",&"ready"]))
	if phase != &"release":
		_four_events.append({"id":id,"phase":phase,"a":a,"b":b,"life":life,"actor":actor,"start":frame_number,"params":params})
	var cue := &"release" if id == 143 and phase == &"flight" else phase
	if cue in [&"release",&"charge",&"recoil",&"flinch"]:
		FourAttackSfx.play(self,id,cue)


func _four_update() -> void:
	_four_events = _four_events.filter(func(evt:Dictionary) -> bool: return frame_number-int(evt.start)<int(evt.life))
	for key in _four_trails.keys():
		if frame_number-int(_four_trails[key].last)>=13:
			_four_trails.erase(key)


func _draw_hyper_voice(shot:Dictionary, pos:Vector2,lift:float) -> void:
	var origin: Vector2 = shot.get("voice_origin",shot.source.position)
	var mouth := world_view.screen_point(origin,float(shot.get("voice_muzzle_height",shot.source.height+30.0)))
	var head := world_view.screen_point(pos,lift+29.0*shot.source.sprite_scale)
	var screen_axis := head.direction_to(world_view.screen_point(pos+Vector2(shot.direction)*30.0,lift+29.0*shot.source.sprite_scale))
	var params := {"half_width":_hyper_voice_half_width(origin.distance_to(pos)),"axis":screen_axis}
	var age := (frame_number-int(shot.release_frame))*STEP
	var scale_at := world_view.screen_scale(pos)
	FourAttackArt.draw_fx(_status_overlay,304,&"ground",world_view.screen_point(origin),world_view.screen_point(pos),
		age,0.0,scale_at,PackedVector2Array(),params)
	FourAttackArt.draw_fx(_status_overlay,304,&"flight",mouth,head,age,0.0,scale_at,PackedVector2Array(),params)


func _draw_four_moves() -> void:
	for shot in projectiles:
		if shot.move.get("hyper_voice_fx",false) and shot.frame<=frame_number:
			_draw_hyper_voice(shot,shot.position,float(shot.height))
	for clash in ranged_clashes:
		for shot: Dictionary in [clash.first,clash.second]:
			if shot.move.get("hyper_voice_fx",false):
				_draw_hyper_voice(shot,clash.position,float(clash.height))
	for key:Vector2i in _four_trails:
		var trace:Dictionary = _four_trails[key]
		var path := PackedVector2Array()
		var age := frame_number-int(trace.last)
		var remove := mini(trace.tail.size()-2,age)
		for j in range(remove,trace.tail.size()):
			path.append(world_view.screen_point(trace.tail[j],trace.lift[j]))
		if path.size()>1:
			var at := path[path.size()-1]
			var head := at+(at-path[path.size()-2])
			var visual_params := {}
			if key.x == 528:
				var ground := PackedVector2Array()
				for j in range(remove,trace.tail.size()):
					ground.append(world_view.screen_point(trace.tail[j],2.0))
				visual_params["ground_trail"] = ground
			FourAttackArt.draw_fx(_status_overlay,key.x,&"trail",at,head,frame_number*STEP,
				float(age)/13.0,world_view.screen_scale(trace.tail.back()),path,visual_params)
	for evt in _four_events:
		var f:Fighter = evt.actor
		var a:Vector2 = evt.a
		var b:Vector2 = evt.b
		var phase:StringName = evt.phase
		var height := float(f.height)+27.0*f.sprite_scale if f!=null else 27.0
		if phase in [&"charge",&"ready",&"flinch",&"recoil",&"defense_down",&"defense"] and f!=null:
			if _absent(fighters.find(f)) or (f.hp<=0 and phase!=&"recoil"): continue
			a = f.position
		if phase==&"defense_down": phase=&"defense"
		var age := frame_number-int(evt.start)
		FourAttackArt.draw_fx(_status_overlay,evt.id,phase,world_view.screen_point(a,height),
			world_view.screen_point(b,height),age*STEP,float(age)/int(evt.life),world_view.screen_scale(a),
			PackedVector2Array(),evt.params)


# The battle queues art only after its real phase changes. This layer never adjudicates combat.
func _five_event(key: String, phase: String, a: Vector2, b: Vector2, life: int,
		actor: Fighter = null, params: Dictionary = {}) -> void:
	if not a.is_finite() or not b.is_finite():
		return
	if phase in ["trail", "wake"] and actor != null:
		var id := actor.get_instance_id()
		var fallback := float(actor.height) + 14.0 * actor.sprite_scale
		if not _five_trails.has(id) or frame_number - int(_five_trails[id].last) > 5:
			_five_trails[id] = {"positions": [a], "lifts": [params.get("lift_a", fallback)], "last": frame_number}
		var path: Dictionary = _five_trails[id]
		path.positions.append(b)
		path.lifts.append(params.get("lift_b", fallback))
		path.last = frame_number
		path.key = key
		path.params = params.duplicate()
		if path.positions.size() > 16:
			path.positions.pop_front()
			path.lifts.pop_front()
		return
	if phase in ["release", "status"] or (phase == "cast" and key == "stone_edge"):
		FiveOnslaughtSfx.play(self, key, StringName(phase))
	if life <= 0:
		return
	# Stop unusually large overlapping visuals from growing without bound.
	if _five_events.size() >= 96:
		_five_events.pop_front()
	_five_events.append({"key":key,"phase":phase,"a":a,"b":b,"life":life,"actor":actor,
		"start":frame_number,"params":params.duplicate()})


func _five_update() -> void:
	if not _five_events.is_empty():
		_five_events = _five_events.filter(func(event: Dictionary) -> bool:
			return frame_number < int(event.start) + int(event.life))
	for id in _five_trails.keys():
		if frame_number - int(_five_trails[id].last) >= 14:
			_five_trails.erase(id)


func _draw_five_onslaught() -> void:
	if _five_art == null:
		return
	for path: Dictionary in _five_trails.values():
		var points := PackedVector2Array()
		var ground := PackedVector2Array()
		var elapsed := frame_number - int(path.last)
		var first := clampi(elapsed - 1, 0, path.positions.size() - 2)
		for j in range(first, path.positions.size()):
			points.append(world_view.screen_point(path.positions[j], path.lifts[j]))
			ground.append(world_view.screen_point(path.positions[j], 2.0))
		var trail_params: Dictionary = path.params.duplicate()
		trail_params.ground_trail = ground
		trail_params.opacity = 1.0 - smoothstep(0.12, 1.0, elapsed / 14.0)
		_five_art.draw_fx(_status_overlay, path.key, "wake", points[-2], points[-1], float(frame_number),
			elapsed / 14.0, world_view.screen_scale(path.positions[-1]), points, trail_params)
	for event in _five_events:
		var a: Vector2 = event.a
		var b: Vector2 = event.b
		var phase: String = event.phase
		var params: Dictionary = event.params
		var actor: Fighter = event.actor
		var elapsed := frame_number - int(event.start)
		if event.key == "tri_attack" and phase == "sustain":
			var g := _tri_sustain_geometry(event)
			if not g.is_empty():
				_five_art.render(_status_overlay, world_view, event.key, phase, g.muzzle, g.head,
					float(elapsed) / int(event.life), {"from_height":g.from_height, "to_height":g.to_height,
						"age":float(elapsed)})
			continue
		var lift := float(params.get("lift", params.get("height", 28.0)))
		if event.key == "stone_edge":
			lift = 0.0
			if phase == "spines":
				params = params.duplicate()
				params.travel = clampf(elapsed / float(params.travel_frames), 0.0, 1.0)
		elif actor != null and not params.has("lift") and not params.has("height"):
			lift = actor.height + 24.0 * actor.sprite_scale
		if phase == "status" and actor != null:
			var side := fighters.find(actor)
			if side < 0 or _absent(side) or actor.hp <= 0:
				continue
			b = actor.position + (b - a)
			a = actor.position
		var a_screen := world_view.screen_point(a, float(params.get("from_height", lift)))
		var b_screen := world_view.screen_point(b, float(params.get("to_height", lift)))
		if event.key == "tri_attack" and phase == "impact" and params.has("axis_origin"):
			var axis_origin := world_view.screen_point(params.axis_origin, params.axis_lift)
			var axis := axis_origin.direction_to(a_screen)
			if not axis.is_zero_approx():
				b_screen = a_screen + axis*42.0
		_five_art.draw_fx(_status_overlay, event.key, phase, a_screen, b_screen,
			float(elapsed), float(elapsed) / int(event.life), world_view.screen_scale(a), PackedVector2Array(), params)


func _draw_ground_effects() -> void:
	_frenzy.draw_sigils(self,ground_effects)
	_blast.draw_ground(self,ground_effects)
	for event in _status_visuals:
		var age := (frame_number - int(event.start)) * STEP
		if event.kind == "heal_wave":
			StatusMoveArt.draw_heal_wave(ground_effects, event.at, event.radius, age)
		elif event.kind == "roost_landing":
			StatusMoveArt.draw_roost_landing(ground_effects, event.at, age)
	for f: Fighter in _status_aqua:
		if f.hp > 0:
			StatusMoveArt.draw_aqua(ground_effects, f.position - ArenaArt.visual_lift(f.height),
				f.sprite_scale, (frame_number - int(_status_aqua[f].start)) * STEP, false)
	for fighter in fighters:
		if fighter.pending_cast.has("slam"):
			BodySlamArt.draw_footprint(ground_effects, fighter.pending_cast.slam, false, fighter)
	for burst in bursts:
		if burst.kind == "body_slam_landing":
			BodySlamArt.draw_footprint(ground_effects, burst, true)
		elif burst.kind == "discharge" and burst.phase == "cast":
			DischargeArt.draw_ground(ground_effects, burst)
	for ice in ice_beams:
		ice.draw_ground(ground_effects, frame_number)
		ice.draw_blocks(ground_effects, frame_number, false)
	for team in range(fighters.size()):
		if _absent(team):
			continue
		if is_showing_entrance() and _entrance_time < TrainerEntrance.release_time(team):
			continue
		var fighter := fighters[team]
		var opacity := 1.0 - 0.80 * _gold_camera_weight if fighter == player else 1.0
		fighter.draw_ground_shadow(ground_effects, opacity)
	var dim := 0.0
	for fighter in fighters:
		if fighter.lock_dash_style != "ambush":
			continue
		match fighter.lock_dash_pose:
			Fighter.LockDashPose.WINDUP:
				dim = maxf(dim, smoothstep(0.0, 10.0, float(frame_number - fighter.action_started)) * 0.19)
			Fighter.LockDashPose.DASH:
				dim = maxf(dim, 0.19)
			Fighter.LockDashPose.CLOSE:
				dim = maxf(dim, 0.15)
			Fighter.LockDashPose.STRIKE:
				dim = maxf(dim, float(fighter.attack_flash) / 9.0 * 0.19)
	if dim > 0.0:
		ground_effects.draw_rect(Rect2(Vector2.ZERO, ArenaArt.SIZE), Color(AMBUSH_INK, dim))
	for ghost in dash_afterimages:
		var alpha := 0.58 * pow(float(ghost.left) / float(ghost.max), 1.4)
		var pos: Vector2 = ghost.position
		var size: Vector2 = ghost.size
		if ghost.mirror:
			ground_effects.draw_set_transform(pos + Vector2(size.x, 0.0), 0.0, Vector2(-1.0, 1.0))
		else:
			ground_effects.draw_set_transform(pos)
		ground_effects.draw_texture_rect_region(ghost.texture, Rect2(Vector2.ZERO, size), ghost.region,
			Color(ghost.tint, alpha))
	ground_effects.draw_set_transform(Vector2.ZERO)
	for fighter in fighters:
		if fighter.lock_dash_style == "aerial_ace":
			_draw_ace_orbit(ground_effects, fighter, true)
	for fighter in fighters:
		if fighter.action_slot < 0 or fighter.windup_left <= 0:
			continue
		var move: Dictionary = fighter.move_at(fighter.action_slot)
		if move.kind != "ground" or move.get("sacred_area",false) or move.get("stone_edge_fx", false) or move.get("frenzy_enclosure",false) or move.get("blast_burn_field",false):
			continue
		if move.get("discharge_fx", false):
			DischargeArt.draw_ground(ground_effects, _discharge_event("windup", fighter, move.reach))
			continue
		var color := Color(type_color(move.type), 0.72)
		if move.has("wave_speed"):
			var target := enemy if fighter == player else player
			var age := float(frame_number - fighter.action_started)
			var progress := age / maxf(1.0, age + fighter.windup_left)
			SurfEffect.draw_gather(ground_effects, fighter.position, SurfWave.aim(fighter, target),
				float(move.width) * 0.5, progress, move.get("five_style") == "muddy_water")
			continue
		if move.get("arena_wide", false):
			var age := float(frame_number - fighter.action_started)
			var progress := age / maxf(1.0, age + fighter.windup_left)
			EarthquakeEffect.draw_warning(ground_effects, fighter.position, progress)
			continue
		if move.get("voice_vacuum_speed",false) or move.get("starter_signature",false) or move.get("close_vfx") in ["bulldoze", "body_slam"]:
			continue  # The projected perimeter is drawn by the dedicated windup.
		ground_effects.draw_circle(fighter.position, float(move.reach), Color(color, 0.13))
		ground_effects.draw_arc(fighter.position, float(move.reach), 0.0, TAU, 48, color, 2)
	for wave in surf_waves:
		SurfEffect.draw_waterline(ground_effects, wave, frame_number)
	for effect in projectiles:
		if (effect.frame > frame_number or effect.move.kind == "homing" or effect.move.has("volley_fx") or effect.move.has("electric_fx") or effect.move.has("charged_fx")
				or effect.move.has("pac_bulk_key") or effect.move.get("pac_preview",false) or effect.move.get("ten_move",false) or effect.move.get("starter_ultimate",false) or effect.move.get("kinetic_six",false) or effect.move.get("voice_vacuum_speed",false) or effect.move.get("starter_signature",false) or effect.move.get("followup_field",false) or effect.move.has("lens_beam_fx") or effect.move.has("five_style") or effect.move.has("legendary_fx") or effect.move.get("six_ranged", false) or effect.move.get("seven_ranged", false) or effect.move.get("hyper_voice_fx",false)
				or effect.move.has("projectile_frames") or effect.has("pulse_origin") or effect.has("gold_charge_frames")
				or effect.has("flame_origin") or effect.has("hydro_origin") or effect.has("ice_effect")
				or effect.move.get("energy_ball_effect", false) or effect.move.has("fire_blast_frames")
				or effect.move.has("water_gun_frames") or effect.move.has("air_cutter_frames")
				or effect.move.has("seed_bomb_frames")
				or effect.move.has("leaf_storm_frames")
				or effect.move.get("blizzard_effect", false)
				or effect.move.get("power_whip_effect", false)
				or effect.move.get("psyshock_effect", false)
				or effect.move.has("onslaught_ranged")
				or effect.move.get("rock_slide_effect", false) or effect.move.get("gleam_effect", false)):
			continue
		var pos: Vector2 = effect.position - ArenaArt.visual_lift(15.0 + effect.height)
		var color: Color = effect.color
		ground_effects.draw_rect(Rect2(pos - effect.direction * 9.0 - Vector2(5, 5), Vector2(10, 10)), Color(color, 0.36))
		ground_effects.draw_circle(pos, 8.0, color)
		ground_effects.draw_circle(pos, 4.0, Color("#ffffed"))
	for burst in bursts:
		if burst.kind in [CloseTechnique.KIND, "body_slam_landing", "discharge"]:
			continue  # Screen-space techniques are painted by _draw_orb_effects.
		var progress := 1.0 - float(burst.left) / float(burst.max)
		var pos: Vector2 = burst.position
		var color := Color(burst.color, lerpf(1.0, 0.15, progress))
		match burst.kind:
			"wind_frost":
				Volley.Wind.frost(ground_effects,burst,progress)
			"pulse_shock":
				var spread := 1.0 - (1.0 - progress) ** 2.3
				ground_effects.draw_set_transform(pos, 0.0, Vector2(1.0, 0.35))
				ground_effects.draw_arc(Vector2.ZERO, lerpf(19.0, 133.0, spread), 0.0, TAU, 46,
					Color(burst.color, (1.0 - progress) * 0.56), lerpf(4.0, 2.0, spread), true)
				ground_effects.draw_set_transform(Vector2.ZERO)
			"aerial_ace_wake":
				var tail: Vector2 = burst.direction * float(burst.span)
				var fade := 1.0 - progress
				ground_effects.draw_line(pos, pos + tail, Color(AERIAL_ACE_ICE, fade * 0.42), 7.5 * fade, true)
				ground_effects.draw_line(pos, pos + tail, Color(AERIAL_ACE_WHITE, fade * 0.94), 3.0 * fade, true)
			"aerial_ace_shock", "aerial_ace_land":
				var power := 1.0 - (1.0 - progress) ** 2
				var radius := 170.0 if burst.kind == "aerial_ace_shock" else 70.0
				ground_effects.draw_set_transform(pos, 0.0, Vector2(1.0, 0.34))
				ground_effects.draw_arc(Vector2.ZERO, lerpf(22.0, radius, power), 0.0, TAU, 44,
					Color(AERIAL_ACE_ICE, (1.0 - progress) ** 1.35 * 0.8), lerpf(5.0, 2.0, power), true)
				ground_effects.draw_set_transform(Vector2.ZERO)
			"close_combat_wake":
				var tail: Vector2 = burst.direction * float(burst.span)
				var fade := 1.0 - progress
				ground_effects.draw_line(pos, pos + tail, Color(CLOSE_COMBAT_GOLD, fade * 0.38), 13.0 * fade, true)
				ground_effects.draw_line(pos, pos + tail, Color(CLOSE_COMBAT_WHITE, fade * 0.88), 4.0 * fade, true)
				var low := ArenaArt.visual_lift(12.0)
				ground_effects.draw_line(pos + low, pos + low + tail, Color(CLOSE_COMBAT_GOLD, fade * 0.63), 2.0 * fade, true)
			"close_combat_floor":
				var age := int(burst.max) - int(burst.left) - CLOSE_COMBAT_RING_DELAY
				if age >= 0:
					var lifetime := float(burst.max) - CLOSE_COMBAT_RING_DELAY
					var ring_progress := 1.0 - (1.0 - age / lifetime) ** 2
					var fade := 1.0 - age / lifetime
					ground_effects.draw_set_transform(pos, 0.0, Vector2(1.0, 0.35))
					ground_effects.draw_arc(Vector2.ZERO, lerpf(23.0, 178.0, ring_progress), 0.0, TAU, 48,
						Color(CLOSE_COMBAT_GOLD, fade * 0.84), lerpf(5.0, 2.0, ring_progress), true)
					ground_effects.draw_set_transform(Vector2.ZERO)
			"leaf_trail", "slash_trail":
				_draw_leaf_trail(burst, progress)
			"ambush_trail":
				var tail: Vector2 = burst.direction * float(burst.span)
				var fade := 1.0 - progress
				ground_effects.draw_line(pos, pos + tail, Color(AMBUSH_INK, fade * 0.82), 24.0 * fade, true)
				ground_effects.draw_line(pos, pos + tail, Color(AMBUSH_VIOLET, fade * 0.95), 4.0 * fade, true)
				var glint := ArenaArt.visual_lift(13.0)
				ground_effects.draw_line(pos - glint, pos + tail - glint, Color(AMBUSH_GLEAM, fade * 0.60), 2.0, true)
			"ambush_launch", "ambush_ring":
				var spread := 1.0 - (1.0 - progress) ** 2
				ground_effects.draw_set_transform(pos, 0.0, Vector2(1.0, 0.31))
				ground_effects.draw_arc(Vector2.ZERO, 14.0 + 93.0 * spread, 0.0, TAU, 36,
					Color(AMBUSH_VIOLET, (1.0 - progress) * 0.63), 5.0, true)
				ground_effects.draw_set_transform(Vector2.ZERO)
				if burst.kind == "ambush_launch":
					for index in range(10):
						var offset := Vector2.from_angle(index * TAU / 10.0) * Vector2(57.0, 24.0) * spread
						ground_effects.draw_circle(pos + offset - burst.direction * 16.0 * spread,
							(5.0 + index % 3 * 3.0) * (1.0 - progress), Color(AMBUSH_INK, 0.71 * (1.0 - progress)), true)
			"quick_dust":
				var index := int(burst.max) - int(burst.left)
				ground_effects.draw_set_transform(pos, burst.direction.angle())
				_draw_effect_frame(ground_effects, burst.texture, DASH_DUST_SIZE, index,
					Rect2(-DASH_DUST_SIZE * 0.5, DASH_DUST_SIZE))
				ground_effects.draw_set_transform(Vector2.ZERO)
			"slash":
				var angle: float = burst.direction.angle()
				ground_effects.draw_arc(pos, burst.span, angle - 0.75, angle + 0.75, 16, color, 3.0)
			"ring":
				ground_effects.draw_arc(pos, maxf(2.0, burst.span * progress), 0.0, TAU, 40, color, 3.0)
				ground_effects.draw_arc(pos, burst.span, 0.0, TAU, 40, Color(color, color.a * 0.55), 2.0)
			"earthquake_impact":
				EarthquakeEffect.draw_floor(ground_effects, burst.earthquake, int(burst.max) - int(burst.left))
			"horsepower_launch", "horsepower_skid", "horsepower_impact":
				HorsepowerEffect.draw_floor(ground_effects, burst)
			"hit":
				for index in range(6):
					var offset := Vector2.from_angle(index * TAU / 6.0)
					ground_effects.draw_line(pos + offset * 6.0, pos + offset * (10.0 + burst.span * progress), color, 2)


func _draw_leaf_trail(burst: Dictionary, progress: float) -> void:
	var silver: bool = burst.kind == "slash_trail"
	var direction: Vector2 = burst.direction
	var tail := direction * float(burst.span)
	var fade := 1.0 - progress
	var point: Vector2 = burst.position - ArenaArt.visual_lift(13.0 + float(burst.height))
	ground_effects.draw_line(point, point + tail, Color(MetalClawEffect.STEEL if silver else LEAF_SHADOW, fade * 0.62), 16.0 * fade, true)
	ground_effects.draw_line(point, point + tail, Color(burst.color, fade * 0.85), 4.0 * fade, true)
	for side: float in [-1.0, 1.0]:
		var drift := direction.orthogonal() * side
		var leaf := point + tail * (0.32 if side < 0.0 else 0.68) + drift * (10.0 + progress * 28.0)
		ground_effects.draw_colored_polygon(PackedVector2Array([
			leaf - direction * (8.0 * fade), leaf + drift * (4.0 * fade), leaf + direction * (8.0 * fade)
		]), Color(MetalClawEffect.WHITE if silver else LEAF_LIME, fade * 0.75))


func _announce_passive(fighter: Fighter) -> void:
	_show_feedback(fighter, Abilities.label_for(fighter.ability_id), Color("#ffe091"))


func _queue_passive(fighter: Fighter, changes: Dictionary) -> void:
	if not changes.is_empty():
		_pending_stages.append({"fighter": fighter, "changes": changes, "passive": true,
			"source":fighter,"cause":"ability"})


func _has_plus_partner(fighter: Fighter) -> bool:
	var party := player_party if player_party.has(fighter) else enemy_party
	for partner in party:
		if partner != fighter and partner.hp > 0 and partner.ability_id in [57, 58]:
			return true
	return false


func _begin_field_presence(fighter: Fighter) -> void:
	if fighter == null:
		return
	_presence_serial[fighter] = int(_presence_serial.get(fighter, 0)) + 1
	fighter.item_presence_serial = int(_presence_serial[fighter])
	_environment_entries[fighter] = fighter.item_presence_serial
	_scout_done.erase(fighter)
	for index in range(_pending_scouts.size() - 1, -1, -1):
		if _pending_scouts[index].get("fighter") == fighter:
			_pending_scouts.remove_at(index)


func _forget_entry_scout(fighter: Fighter) -> void:
	if fighter == null:
		return
	_scout_done.erase(fighter)
	for index in range(_pending_scouts.size() - 1, -1, -1):
		if _pending_scouts[index].get("fighter") == fighter:
			_pending_scouts.remove_at(index)
	var removed_front := false
	for index in range(scout_notices.size() - 1, -1, -1):
		var notice: Dictionary = scout_notices[index]
		if notice.get("fighter") != fighter:
			continue
		if index == 0:
			_remove_scout_feedback(notice)
			removed_front = true
		scout_notices.remove_at(index)
	if removed_front and not scout_notices.is_empty():
		if _scout_notice_valid(scout_notices[0]):
			_start_scout_notice(scout_notices[0])


func _register_entry_scout(fighter: Fighter, opponent: Fighter) -> void:
	if fighter == null:
		return
	var ability := int(fighter.ability_id)
	if not EntryScout.is_scout_ability(ability):
		_scout_done.erase(fighter)
		for index in range(_pending_scouts.size() - 1, -1, -1):
			if _pending_scouts[index].get("fighter") == fighter:
				_pending_scouts.remove_at(index)
		return
	var side := fighters.find(fighter)
	if side < 0 or fighter.hp <= 0 or _absent(side) or not result.is_empty():
		return
	var serial := int(_presence_serial.get(fighter, 0))
	var done: Dictionary = _scout_done.get(fighter, {})
	if int(done.get("serial", -1)) == serial and int(done.get("ability", -1)) == ability:
		return
	var other_side := 1 - side
	if opponent == null or opponent != fighters[other_side] or opponent.hp <= 0 or _absent(other_side):
		_set_pending_scout(fighter, serial, ability)
		return
	_resolve_scout_for(fighter, opponent, serial, ability)


func _set_pending_scout(fighter: Fighter, serial: int, ability: int) -> void:
	for entry: Dictionary in _pending_scouts:
		if entry.get("fighter") == fighter:
			entry["serial"] = serial
			entry["ability"] = ability
			return
	_pending_scouts.append({"fighter": fighter, "serial": serial, "ability": ability})


func _flush_pending_scouts() -> void:
	if _pending_scouts.is_empty():
		return
	if not result.is_empty():
		_pending_scouts.clear()
		return
	for entry in _pending_scouts.duplicate():
		var fighter: Fighter = entry.get("fighter")
		var side := fighters.find(fighter)
		if side < 0 or not is_instance_valid(fighter) or fighter.hp <= 0 or _absent(side) \
				or fighter.gas_suppressed or int(fighter.ability_id) != int(entry.get("ability", 0)) \
				or int(_presence_serial.get(fighter, 0)) != int(entry.get("serial", 0)):
			_pending_scouts.erase(entry)
			continue
		var other_side := 1 - side
		var opponent := fighters[other_side]
		if opponent.hp <= 0 or _absent(other_side):
			continue
		_pending_scouts.erase(entry)
		_resolve_scout_for(fighter, opponent, int(entry.get("serial", 0)), int(entry.get("ability", 0)))


func _resolve_scout_for(fighter: Fighter, opponent: Fighter, serial: int, ability: int) -> void:
	var side := fighters.find(fighter)
	var other_side := fighters.find(opponent)
	if side < 0 or other_side < 0 or side == other_side or fighter.hp <= 0 or opponent.hp <= 0 \
			or _absent(side) or _absent(other_side) or not result.is_empty() \
			or int(fighter.ability_id) != ability:
		return
	var done: Dictionary = _scout_done.get(fighter, {})
	if int(done.get("serial", -1)) == serial and int(done.get("ability", -1)) == ability:
		return
	# Mark the entry as handled even when nothing can be revealed.
	_scout_done[fighter] = {"serial": serial, "ability": ability}
	var info := EntryScout.resolve(ability, fighter.battle_types, opponent.moves,
		opponent.held_item, TYPES, scout_rng)
	if not bool(info.get("revealed", false)):
		return
	var full_text := EntryScout.reveal_text(info)
	var public_text := EntryScout.public_text(ability)
	var notice_text := full_text if side == 0 else public_text
	var event := {
		"ability_id": ability,
		"kind": String(info.get("kind", "")),
		"side": side,
		"actor": fighter,
		"fighter": fighter,
		"opponent": opponent,
		"revealed": true,
		"text": full_text,
		"notice_text": notice_text,
		"public_text": public_text,
	}
	for key: String in ["move", "move_name", "score", "item_name", "item_id", "danger"]:
		if info.has(key):
			event[key] = info[key]
	scout_events.append(event)
	_enqueue_scout_notice(fighter, side, ability, notice_text)


func _enqueue_scout_notice(fighter: Fighter, side: int, ability: int, text: String) -> void:
	if text.is_empty():
		return
	var notice := {"id": _scout_notice_serial, "text": text, "side": side, "ability_id": ability,
		"fighter": fighter, "remaining": EntryScout.NOTICE_FRAMES, "total": EntryScout.NOTICE_FRAMES,
		"created_frame": frame_number, "started": false}
	_scout_notice_serial += 1
	scout_notices.append(notice)
	if scout_notices.size() == 1:
		_start_scout_notice(notice)


func _start_scout_notice(notice: Dictionary) -> void:
	if notice.is_empty() or bool(notice.get("started", false)):
		return
	notice["started"] = true
	var fighter: Fighter = notice.get("fighter")
	if fighter == null or not is_instance_valid(fighter):
		return
	var color := Color("#ffe7a8") if int(notice.get("side", 0)) == 0 else Color("#ffb8a8")
	_show_feedback(fighter, String(notice.get("text", "")), color, Vector2.ZERO, 0.0,
		int(notice.get("total", EntryScout.NOTICE_FRAMES)), true, int(notice.get("id", -1)))


func _scout_notice_valid(notice: Dictionary) -> bool:
	if notice.is_empty() or not result.is_empty():
		return false
	var fighter: Fighter = notice.get("fighter")
	if fighter == null or not is_instance_valid(fighter):
		return false
	var side := int(notice.get("side", -1))
	if side < 0 or side > 1 or fighters.size() <= side or fighters[side] != fighter:
		return false
	if fighter.hp <= 0 or _absent(side):
		return false
	var ability := int(notice.get("ability_id", 0))
	if not fighter.gas_suppressed and int(fighter.ability_id) != ability:
		return false
	return true


func _remove_scout_feedback(notice: Dictionary) -> void:
	var id := int(notice.get("id", -1))
	for index in range(feedback_texts.size() - 1, -1, -1):
		var item: Dictionary = feedback_texts[index]
		if bool(item.get("scout", false)) and int(item.get("scout_id", -1)) == id:
			feedback_texts.remove_at(index)


func _clear_scout_notice_state() -> void:
	for index in range(feedback_texts.size() - 1, -1, -1):
		if bool(feedback_texts[index].get("scout", false)):
			feedback_texts.remove_at(index)
	scout_notices.clear()


func _tick_scout_notices() -> void:
	if not result.is_empty():
		_clear_scout_notice_state()
		_pending_scouts.clear()
		return
	while not scout_notices.is_empty():
		var notice: Dictionary = scout_notices[0]
		if not _scout_notice_valid(notice):
			_remove_scout_feedback(notice)
			scout_notices.pop_front()
			continue
		break
	if scout_notices.is_empty():
		return
	var front: Dictionary = scout_notices[0]
	if not bool(front.get("started", false)):
		_start_scout_notice(front)
	if frame_number <= int(front.get("created_frame", -1)):
		return
	front["remaining"] = int(front.get("remaining", 0)) - 1
	if int(front.get("remaining", 0)) > 0:
		return
	_remove_scout_feedback(front)
	scout_notices.pop_front()
	while not scout_notices.is_empty() and not _scout_notice_valid(scout_notices[0]):
		scout_notices.pop_front()
	if not scout_notices.is_empty():
		_start_scout_notice(scout_notices[0])


func current_scout_notice() -> Dictionary:
	if scout_notices.is_empty() or not result.is_empty():
		return {}
	var notice: Dictionary = scout_notices[0]
	return notice if _scout_notice_valid(notice) else {}


func current_scout_notice_text() -> String:
	return String(current_scout_notice().get("text", ""))


func _on_ability_entry(fighter: Fighter, opponent: Fighter) -> void:
	if fighter.hp <= 0 or fighter.gas_suppressed: return
	if fighter.ability_id == 36 and not HeldItems.ability_protected(fighter) and opponent.ability_id not in Rules.NO_TRACE:
		fighter.trace_original = 36
		fighter.ability_id = opponent.ability_id
		_settle_oblivious_infatuation(fighter)
		arena.screens[fighters.find(fighter)].set_fighter(fighter)
		_show_feedback(fighter,"复制  "+Abilities.label_for(fighter.ability_id),Color("#ffe091"))
	elif fighter.ability_id == 150 and opponent.ability_id != 150 and opponent.hp > 0 and not _transformed.has(fighter):
		_copy_form(fighter,opponent)
		_sync_tempo_after_ability_change(fighter, true)
	# Opponent-side waiting scouts resolve after this side's final copy/transform
	# state is stable, before this side's own scouting event is logged.
	_flush_pending_scouts()
	_update_effective_speed(fighter)
	fighter.condition_frames = 0
	fighter.bad_dreams_clock = 0
	fighter.item_block_reason = ""
	if fighter.ability_id == 88:
		var defense := float(opponent.staged_stat("defense"))
		var special := float(opponent.staged_stat("special_defense"))
		if not _holder_weather(fighter).is_empty():
			defense *= weather.defense_multiplier(opponent.battle_types, true)
			special *= weather.defense_multiplier(opponent.battle_types, false)
		_queue_passive(fighter, {"attack": 1} if defense < special else {"special_attack": 1})
	if fighter.ability_id == 22 and opponent.hp > 0:
		_announce_passive(fighter)
		var intimidate_blocked := opponent.ability_id in [12,20,39,113]
		var attack_stage_change := 0
		var blocked_by_ability := intimidate_blocked
		if intimidate_blocked:
			_announce_passive(opponent)
		else:
			var current_attack := int(opponent.stages.attack)
			var adjusted_attack_delta := Rules.stage_delta(opponent.ability_id, "attack", -1, true)
			var after_attack := clampi(current_attack + adjusted_attack_delta,
				-Fighter.ATTACK_STAGE_LIMIT, Fighter.ATTACK_STAGE_LIMIT)
			attack_stage_change = after_attack - current_attack
			blocked_by_ability = adjusted_attack_delta == 0
			_pending_stages.append({"fighter":opponent,"changes":{"attack":-1},"opponent":true,
				"source":fighter,"cause":"intimidate"})
			if opponent.ability_id == 155 and attack_stage_change != 0:
				_queue_passive(opponent,{"speed":1})
		var anticipated_speed := int(opponent.stages.speed) + (1 if opponent.ability_id == 155 and attack_stage_change != 0 else 0)
		var orb := HeldItemRules.intimidate_result(opponent, {"intimidate_triggered": true,
			"intimidate_blocked": blocked_by_ability,
			"intimidate_blocked_by_ability": blocked_by_ability,
			"attack_stage_change": attack_stage_change,
			"speed_stage": mini(Fighter.ATTACK_STAGE_LIMIT, anticipated_speed)})
		if orb.get("eligible", false) and orb.get("consume", false):
			_queue_consumed_item_stages(opponent, orb.get("item", {}),
				_item_result_changes(orb), "intimidate", {"source": fighter, "target": opponent,
				"direct": false, "is_real_hit": false})
	_register_entry_scout(fighter, opponent)
	_flush_pending_scouts()


func _queue_condition_hit(source: Fighter, target: Fighter, move: Dictionary, cast := {}, hit_context: Dictionary = {}) -> void:
	if source == target:
		return
	var before := _pending_markers.size()
	Status.queue_hit(self,source,target,move,cast,hit_context)
	if move.get("ten_move", false) and move.official_move_id==442:
		for index in range(before,_pending_markers.size()):
			if _pending_markers[index].marker=="畏缩":_pending_markers[index]["ten_head"]=true
	if move.get("sky_attack", false):
		for index in range(before,_pending_markers.size()):
			if _pending_markers[index].marker == "畏缩":
				_pending_markers[index]["sky_flinch"] = true
	if move.get("six_lunge") == "dynamic_punch":
		for index in range(before, _pending_markers.size()):
			if _pending_markers[index].marker == "混乱":
				_pending_markers[index]["six_lunge"] = "dynamic_punch"
	if target.hp == 0:
		if source.hp <= 0 or not fighters.has(source):
			return
		if source.ability_id == 153:
			_queue_passive(source, {"attack": 1})
		elif source.ability_id == 210 and not source.bond_triggered and not _transformed.has(source):
			source.bond_triggered = true
			_queue_passive(source, {"attack": 1, "special_attack": 1, "speed": 1})
		return
	var changes := Conditions.reactive_stages(target.ability_id, move, condition_rng)
	if target.ability_id == 83 and bool(hit_context.get("critical", false)) \
			and int(hit_context.get("hp_lost", 0)) > 0 and not bool(hit_context.get("substitute_hit", false)):
		_queue_anger_point(target)
	_queue_passive(target, changes)


func _queue_anger_point(fighter: Fighter) -> void:
	if fighter.hp <= 0:
		return
	for queued: Dictionary in _pending_stages:
		if queued.get("fighter") == fighter and String(queued.get("cause", "")) == "anger_point":
			return
	_pending_stages.append({"fighter": fighter, "changes": {"attack": 6 - int(fighter.stages.attack)},
		"passive": true, "source": fighter, "cause": "anger_point"})


func _try_color_change(source: Fighter, target: Fighter, move: Dictionary) -> void:
	if target.ability_id != 16 or target.hp <= 0:
		return
	if move.get("struggle", false) or move.category == "status" or not TYPES.has(move.type):
		return
	if Rules.forced(source.ability_id, move):
		return
	if target.battle_types.has(move.type):
		return
	target.changed_type = move.type
	var side := fighters.find(target)
	if side >= 0:
		arena.screens[side].set_fighter(target)
	_show_feedback(target, "变色  " + str(Roster.TYPE_NAMES.get(move.type, move.type)), type_color(move.type))


func _tick_bad_dreams(fighter: Fighter, other: Fighter, team: int) -> void:
	var active: bool = fighter.ability_id == 123 and other.hp > 0 and not _absent(1 - team) and other.major == "睡眠"
	if not active:
		fighter.bad_dreams_clock = 0
		return
	fighter.bad_dreams_clock += 1
	if fighter.bad_dreams_clock < Conditions.BAD_DREAMS_PERIOD:
		return
	fighter.bad_dreams_clock = 0
	if other.ability_id == 98:
		return
	var loss := mini(other.hp, maxi(1, floori(other.panel[0] * Conditions.BAD_DREAMS_FRACTION)))
	other.hp -= loss
	_show_damage(other, "%s −%d" % [Abilities.label_for(123), loss], Color("#c7a4ff"))


func _nature_lowered_stat(fighter: Fighter) -> String:
	if fighter == null:
		return ""
	var nature: Array = Training.NATURES.get(fighter.battle_nature, Training.NATURES[Training.DEFAULT_NATURE])
	if int(nature[1]) == int(nature[2]):
		return ""
	return ["hp", "attack", "defense", "special_attack", "special_defense", "speed"][clampi(int(nature[2]), 0, 5)]


func _critical_extra_rank(source: Fighter) -> int:
	if source == null:
		return 0
	var rank := HeldItems.critical_rank_bonus(source)
	if source.focus_energy_active:
		rank += source.focus_energy_bonus
	return rank


func _clear_focus_energy(fighter: Fighter) -> void:
	if fighter == null:
		return
	fighter.focus_energy_active = false
	fighter.focus_energy_bonus = 0


func _tick_phase3_low_hp_ready(fighter: Fighter, params: Dictionary) -> bool:
	if fighter.hp <= 0:
		return false
	var threshold := float(params.get("threshold", 0.25))
	if fighter.ability_id == 82:
		threshold = float(params.get("gluttony_threshold", 0.5))
	return float(fighter.hp) / float(fighter.panel[0]) <= threshold


func _heal_held_item(fighter: Fighter, requested: int, move: Dictionary, cast: Dictionary,
		cause: String, item_id: String) -> int:
	if fighter == null or fighter.hp <= 0 or requested <= 0 or fighter.effects.has("回复封锁"):
		return 0
	var before := fighter.hp
	var actual := mini(requested, fighter.panel[0] - fighter.hp)
	if actual <= 0:
		return 0
	fighter.hp += actual
	_show_feedback(fighter, "%s +%d" % [HeldItems.canonical_name(item_id), actual], Color("#c5f9d3"))
	_show_damage(fighter, "+%d" % actual, Color("#a8ffd2"))
	_log_held_item(fighter, fighter, fighter, move, cast, cause,
		{"triggered_item_id": item_id, "holder_item_id": item_id, "heal": actual,
		"hp_before": before, "hp_after": fighter.hp})
	return actual


func _damage_held_item(fighter: Fighter, requested: int, move: Dictionary, cast: Dictionary,
		cause: String, item_id: String) -> int:
	if fighter == null or fighter.hp <= 0 or requested <= 0:
		return 0
	if fighter.ability_id == 98:
		_log_held_item(fighter, fighter, fighter, move, cast, cause + "_immune",
			{"triggered_item_id": item_id, "holder_item_id": item_id, "hp_loss": 0, "hp_after": fighter.hp})
		return 0
	var before := fighter.hp
	var loss := mini(fighter.hp, requested)
	fighter.hp -= loss
	_show_damage(fighter, "%s −%d" % [HeldItems.canonical_name(item_id), loss], Color("#ffae9e"))
	_log_held_item(fighter, fighter, fighter, move, cast, cause,
		{"triggered_item_id": item_id, "holder_item_id": item_id, "hp_loss": loss,
		"hp_before": before, "hp_after": fighter.hp})
	return loss


func _tick_phase3_item(fighter: Fighter, info: Dictionary, advance_clock := true) -> void:
	var effect := String(info.get("effect", ""))
	var params: Dictionary = info.get("params", {})
	var item_id := String(info.get("id", ""))
	var is_berry := String(info.get("category", "")) == "berry"
	var block_reason := _held_item_block_reason(fighter)
	if not block_reason.is_empty():
		if is_berry:
			if fighter.item_block_reason != block_reason:
				fighter.item_block_reason = block_reason
				_show_feedback(fighter, block_reason + "  无法食用树果", Color("#e8d28f"))
				_log_held_item(fighter, fighter, fighter, {}, {}, "berry_blocked",
					{"blocked_reason": block_reason, "item_id": item_id, "holder_item_id": item_id,
					"triggered_item_id": item_id})
		else:
			fighter.item_block_reason = ""
		return
	var had_reason := fighter.item_block_reason
	fighter.item_block_reason = ""
	if not had_reason.is_empty():
		pass
	if advance_clock:
		fighter.item_clock += 1
	match effect:
		"leftovers":
			var interval := int(params.get("interval", 600))
			if fighter.item_clock < interval:
				return
			fighter.item_clock = 0
			if fighter.hp < fighter.panel[0]:
				_heal_held_item(fighter, maxi(1, floori(float(fighter.panel[0]) * float(params.get("fraction", 0.0625)))),
					{}, {}, "leftovers_tick", item_id)
		"blacksludge":
			var interval := int(params.get("interval", 600))
			if fighter.item_clock < interval:
				return
			fighter.item_clock = 0
			if fighter.battle_types.has("poison"):
				if fighter.hp < fighter.panel[0]:
					_heal_held_item(fighter, maxi(1, floori(float(fighter.panel[0]) * float(params.get("heal_fraction", 0.0625)))),
						{}, {}, "blacksludge_heal", item_id)
			else:
				_damage_held_item(fighter, maxi(1, floori(float(fighter.panel[0]) * float(params.get("damage_fraction", 0.125)))),
					{}, {}, "blacksludge_damage", item_id)
		"flame_orb", "toxic_orb":
			var threshold := int(params.get("interval", 600))
			if not fighter.orb_first_done:
				threshold = int(params.get("first", 180))
			if fighter.item_clock < threshold:
				return
			fighter.item_clock = 0
			fighter.orb_first_done = true
			var status_key := String(params.get("status", "灼伤" if effect == "flame_orb" else "剧毒"))
			if Status.apply(self, fighter, status_key, fighter, 0, true):
				_log_held_item(fighter, fighter, fighter, {}, {}, "orb_status",
					{"triggered_item_id": item_id, "holder_item_id": item_id, "status": status_key})
		"sticky_barb":
			var interval := int(params.get("interval", 600))
			if fighter.item_clock < interval:
				return
			fighter.item_clock = 0
			_damage_held_item(fighter, maxi(1, floori(float(fighter.panel[0]) * float(params.get("fraction", 0.125)))),
				{}, {}, "sticky_barb_tick", item_id)
		"micle_berry":
			if not fighter.micle_ready and _tick_phase3_low_hp_ready(fighter, params):
				var consumed := _consume_held_item(fighter, "micle_berry")
				if not consumed.is_empty():
					fighter.micle_ready = true
					_show_feedback(fighter, "奇秘果  命中待用", Color("#ffe7a8"))
					_log_held_item(fighter, fighter, fighter, {}, {}, "micle_berry_ready",
						{"triggered_item_id": item_id, "holder_item_id": item_id})
		"flavor_berry":
			if not _tick_phase3_low_hp_ready(fighter, params):
				return
			if fighter.effects.has("回复封锁"):
				if fighter.item_block_reason != "回复封锁":
					fighter.item_block_reason = "回复封锁"
					_show_feedback(fighter, "回复封锁  无法触发回复树果", Color("#e8d28f"))
				return
			var consumed := _consume_held_item(fighter, "flavor_berry")
			if consumed.is_empty():
				return
			var heal := maxi(1, floori(float(fighter.panel[0]) * float(params.get("heal_fraction", 1.0 / 3.0))))
			var actual := mini(heal, fighter.panel[0] - fighter.hp)
			var before := fighter.hp
			if actual > 0:
				fighter.hp += actual
				_show_feedback(fighter, "%s +%d" % [String(consumed.get("name", "树果")), actual], Color("#c5f9d3"))
				_show_damage(fighter, "+%d" % actual, Color("#a8ffd2"))
			_log_held_item(fighter, fighter, fighter, {}, {}, "flavor_berry_recovery",
				{"triggered_item_id": item_id, "holder_item_id": item_id, "heal": actual,
				"hp_before": before, "hp_after": fighter.hp})
			var lowered := String(params.get("lowered_stat", ""))
			if not lowered.is_empty() and _nature_lowered_stat(fighter) == lowered:
				if Status.apply(self, fighter, "混乱", fighter, 0, true):
					_log_held_item(fighter, fighter, fighter, {}, {}, "flavor_berry_confusion",
						{"triggered_item_id": item_id, "triggered_by": "flavor_dislike", "status": "混乱"})
		"starf_berry":
			if not _tick_phase3_low_hp_ready(fighter, params):
				return
			var candidates: Array[String] = []
			for stat: String in ["attack", "defense", "special_attack", "special_defense", "speed"]:
				if int(fighter.stages.get(stat, 0)) < Fighter.ATTACK_STAGE_LIMIT:
					candidates.append(stat)
			if candidates.is_empty():
				return
			var consumed := _consume_held_item(fighter, "starf_berry")
			if consumed.is_empty():
				return
			var picked: String = candidates[condition_rng.randi_range(0, candidates.size() - 1)]
			var amount := int(params.get("amount", 2))
			_pending_stages.append({"fighter": fighter, "changes": {picked: amount},
				"source": fighter, "cause": "starf_berry"})
			_log_held_item(fighter, fighter, fighter, {}, {}, "starf_berry_boost",
				{"triggered_item_id": item_id, "holder_item_id": item_id, "stat": picked, "amount": amount})
		"focus_energy_berry":
			if not _tick_phase3_low_hp_ready(fighter, params):
				return
			var consumed := _consume_held_item(fighter, "focus_energy_berry")
			if consumed.is_empty():
				return
			var activated := not fighter.focus_energy_active
			if activated:
				fighter.focus_energy_active = true
				fighter.focus_energy_bonus = int(params.get("amount", 2))
				_show_feedback(fighter, "兰萨果  要害等级提高", Color("#ffe7a8"))
			_log_held_item(fighter, fighter, fighter, {}, {}, "focus_energy_berry",
				{"triggered_item_id": item_id, "holder_item_id": item_id, "activated": activated,
				"amount": fighter.focus_energy_bonus})


func _tick_held_item(fighter: Fighter, advance_clock := true) -> void:
	terrain.trigger_seed(self,fighter)
	var info := HeldItems.entry(fighter.held_item)
	var effect := String(info.get("effect", ""))
	if info.is_empty():
		fighter.item_block_reason = ""
		return
	if effect in ["leftovers", "blacksludge", "flame_orb", "toxic_orb", "sticky_barb",
			"flavor_berry", "starf_berry", "micle_berry", "focus_energy_berry"]:
		_tick_phase3_item(fighter, info, advance_clock)
		return
	if String(info.get("category", "")) != "berry":
		fighter.item_block_reason = ""
		return
	var params: Dictionary = info.get("params", {})
	if effect == "status_cure":
		if fighter.major.is_empty() and not fighter.effects.has("混乱"):
			fighter.item_block_reason = ""
			return
		var status_block := _held_item_block_reason(fighter)
		if not status_block.is_empty():
			if fighter.item_block_reason != status_block:
				fighter.item_block_reason = status_block
				_show_feedback(fighter, status_block + "  无法食用树果", Color("#e8d28f"))
			return
		var active_status := fighter.major if not fighter.major.is_empty() else "混乱"
		if HeldItemRules.status_cures(fighter, active_status, fighter.effects.has("混乱")).is_empty():
			fighter.item_block_reason = ""
			return
		Status._try_status_berry(self, fighter, active_status, fighter, {"cause": "status_recheck"})
		fighter.item_block_reason = ""
		return
	var trigger_ready := false
	var heal_blocked := false
	if effect in ["berry_heal", "fixed_heal"]:
		var threshold := float(params.get("threshold_fraction", params.get("threshold", 0.5)))
		if params.has("threshold_numerator") and params.has("threshold_denominator"):
			trigger_ready = fighter.hp > 0 and fighter.hp * int(params.threshold_denominator) <= fighter.panel[0] * int(params.threshold_numerator)
		else:
			trigger_ready = fighter.hp > 0 and float(fighter.hp) / float(fighter.panel[0]) <= threshold
		heal_blocked = trigger_ready and fighter.effects.has("回复封锁")
	elif effect == "low_hp_stage":
		var threshold := float(params.get("threshold_fraction", params.get("threshold", 0.25)))
		if fighter.ability_id == 82:
			threshold = float(params.get("gluttony_threshold_fraction", 0.5))
		trigger_ready = fighter.hp > 0 and float(fighter.hp) / float(fighter.panel[0]) <= threshold
	if not trigger_ready:
		fighter.item_block_reason = ""
		return
	if heal_blocked:
		if fighter.item_block_reason != "回复封锁":
			fighter.item_block_reason = "回复封锁"
			_show_feedback(fighter, "回复封锁  无法触发回复树果", Color("#e8d28f"))
			var blocked_heal_event := _held_item_event(fighter, fighter, fighter, {}, {}, 1.0,
				false, fighter.hp, 0, "berry_healing_blocked", false, false)
			blocked_heal_event["blocked_reason"] = "回复封锁"
			_record_held_item_event(blocked_heal_event)
		return
	var block_reason := _held_item_block_reason(fighter)
	if not block_reason.is_empty():
		if fighter.item_block_reason != block_reason:
			fighter.item_block_reason = block_reason
			_show_feedback(fighter, block_reason + "  无法食用树果", Color("#e8d28f"))
			var blocked_berry_event := _held_item_event(fighter, fighter, fighter, {}, {}, 1.0,
				false, fighter.hp, 0, "berry_blocked", false, false)
			blocked_berry_event["blocked_reason"] = block_reason
			_record_held_item_event(blocked_berry_event)
		return
	if effect == "low_hp_stage":
		var result: Dictionary = HeldItemRules.low_hp_stage_result(
			fighter, fighter.hp, fighter.panel[0], fighter.stages)
		if result.get("eligible", false) and result.get("consume", false):
			_queue_consumed_item_stages(fighter, result.get("item", info),
				_item_result_changes(result), "low_hp_threshold", {"holder":fighter,
				"source":fighter,"hp_before":fighter.hp,"hp_after":fighter.hp,
				"direct":false,"is_real_hit":false})
			fighter.item_block_reason = ""
		return
	var consumed := _consume_held_item(fighter, effect)
	if consumed.is_empty():
		fighter.item_block_reason = ""
		return
	var heal_amount := maxi(1, floori(fighter.panel[0] * float(params.get("heal_fraction", 0.25))))
	if effect == "fixed_heal":
		heal_amount = maxi(0, int(params.get("heal_hp", params.get("amount", 10))))
	var actual_heal := mini(heal_amount, fighter.panel[0] - fighter.hp)
	fighter.hp += actual_heal
	_show_feedback(fighter, "%s +%d" % [String(consumed.get("name", "树果")), actual_heal], Color("#c5f9d3"))
	fighter.item_block_reason = ""
	var event := _held_item_event(fighter, fighter, fighter, {}, {}, 1.0,
		false, fighter.hp - actual_heal, 0, "low_hp_recovery", false, false)
	event["heal"] = actual_heal
	event["holder_item_id"] = String(consumed.get("id", ""))
	event["holder_effective_item_id"] = String(consumed.get("id", ""))
	event["triggered_item_id"] = String(consumed.get("id", ""))
	_record_held_item_event(event)


func _field_status_applied(holder, key:String, source, context:Dictionary) -> void:
	_field_moves.applied(self,holder,key,source,context)
	var id:=int(context.get("move",{}).get("official_move_id",0))
	if key=="扎根" and id==275:_pac.event(self,275,holder,source)
	if key=="睡眠" and id==95:_pac.event(self,95,holder,source)
	if key=="束缚" and id==328:_pac.mark_sand(self,holder)
	var pac_move:Dictionary=context.get("move",{})
	if pac_move.has("pac_bulk_key") and pac_move.get("category","")=="status":
		_pac_bulk.event(self,String(pac_move.pac_bulk_key),"status",source,holder)


func _field_status_cleared(holder, key:String) -> void:
	_field_moves.cleared(self,holder,key)


func _field_status_pulse(holder, other, key:String, loss:int, healed:int, reversed_loss:int) -> void:
	_field_moves.pulse(self,holder,other,key,loss,healed,reversed_loss)


func _tick_conditions() -> void:
	for team in fighters.size():
		var fighter := fighters[team]
		if fighter.hp <= 0 or (_absent(team) and not fighter.phantom_hidden):
			if fighter.hp <= 0:
				_clear_focus_energy(fighter)
			continue
		var opponent := fighters[1 - team]
		var id := fighter.ability_id
		_tick_bad_dreams(fighter, opponent, team)
		Status.tick(self,fighter,opponent)
		if fighter.hp <= 0:
			_clear_focus_energy(fighter)
			continue
		_tick_held_item(fighter)
		if id in [3, 61, 141]:
			fighter.condition_frames += 1
			if fighter.condition_frames >= Conditions.PERIOD:
				fighter.condition_frames = 0
				if id == 61:
					if fighter.major != "" and condition_rng.randi_range(1,3) == 1:
						Status.clear(self,fighter,fighter.major)
						_announce_passive(fighter)
				else:
					_queue_passive(fighter, {"speed": 1} if id == 3 else Conditions.moody(fighter.stages, condition_rng))
		var boosted: bool = (Abilities.LOW_HP_BOOSTS.has(id) and fighter.hp * 3 <= fighter.panel[0]) or (
				id in [57,58] and _has_plus_partner(fighter)) or (id == 94 and _holder_weather(fighter) == "sun") or (
				Abilities.WEATHER_SPEED.has(id) and Abilities.WEATHER_SPEED[id] == _holder_weather(fighter))
		if boosted and not fighter.active_passive:
			_announce_passive(fighter)
		fighter.active_passive = boosted

 
func _ability_heal(fighter: Fighter, divisor: int) -> int:
	if fighter.hp <= 0 or fighter.effects.has("回复封锁"): return 0
	var amount := mini(fighter.panel[0] - fighter.hp, maxi(1,floori(float(fighter.panel[0]) / divisor)))
	if amount > 0:
		fighter.hp += amount
		_show_feedback(fighter,"%s +%d" % [Abilities.label_for(fighter.ability_id),amount],Color("#a4ffc2"))
	return amount


func _weather_abilities(kind: String) -> void:
	for team in fighters.size():
		var f := fighters[team]
		if f.hp <= 0 or _absent(team): continue
		if HeldItems.blocks_utility_weather(f, kind): continue
		if f.ability_id == 87:
			if kind == "rain": _ability_heal(f,8)
			elif kind == "sun":
				var cost := mini(f.hp,maxi(1,floori(f.panel[0]/8.0)))
				f.hp -= cost
				_show_damage(f,"干燥皮肤 −%d" % cost,Color("#ffae69"))
		elif (kind == "rain" and f.ability_id == 44) or (kind == "snow" and f.ability_id == 115):
			_ability_heal(f,16)
		elif kind == "rain" and f.ability_id == 93 and f.major != "":
			Status.clear(self,f,f.major)
			_announce_passive(f)


func _absorb_hit(f: Fighter, cast: Dictionary) -> void:
	# Each segment is immune. Trigger the benefit only once per recipient and cast.
	var key := "absorbed_%d" % f.get_instance_id()
	if f.hp <= 0 or cast.has(key): return
	cast[key] = true
	match f.ability_id:
		10,11,87:
			if _ability_heal(f,4) > 0: return
		18:
			_pending_fire.append(f)
		78:
			_queue_passive(f,{"speed":1})
			return
		31,114:
			_queue_passive(f,{"special_attack":1})
			return
		157:
			_queue_passive(f,{"attack":1})
			return
	_announce_passive(f)

 
func _damp_blocks(source: Fighter,target: Fighter,move: Dictionary) -> bool:
	if not Rules.explosive(move): return false
	return source.ability_id == 6 or Rules.defender(source.ability_id,target.ability_id, HeldItems.ability_protected(target)) == 6


func _sync_gas(resume := true) -> void:
	var gas := false
	for side in 2:
		if fighters[side].hp > 0 and fighters[side].native_ability == 256 and not _absent(side):
			gas = true
	var changed := false
	for side in 2:
		var f := fighters[side]
		var suppress := gas and f.native_ability not in Rules.UNSUPPRESSIBLE and not HeldItems.ability_protected(f)
		if f.gas_suppressed == suppress: continue
		f.gas_suppressed = suppress
		arena.screens[side].set_fighter(f)
		changed = true
		if suppress:
			_environment_entries[f] = _presence_serial.get(f,0)
			f.active_passive = false
			f.condition_frames = 0
			f.bad_dreams_clock = 0
			f.item_block_reason = ""
		elif resume and f.hp > 0 and not _absent(side):
			if not _deferred_entries.has(f): _deferred_entries.append(f)
	if changed:
		for f in fighters:
			_sync_slow_start(f, true)
			_update_effective_speed(f)
	if not resume: return
	for member in _deferred_entries.duplicate():
		var side := fighters.find(member)
		if side < 0 or member.hp <= 0 or member.gas_suppressed or _absent(side):
			_deferred_entries.erase(member)
			continue
		if _absent(1-side) or fighters[1-side].hp <= 0: continue
		_deferred_entries.erase(member)
		_on_ability_entry(member,fighters[1-side])


func _restore_form(f: Fighter) -> void:
	if not _transformed.has(f): return
	var saved: Dictionary = _transformed[f]
	_transformed.erase(f)
	var health := f.hp
	_clear_choice_lock(f)
	f.change_form(saved.species,Roster.stats(saved.species),saved.moves)
	f.panel.assign(saved.panel)
	f.hp = health
	f.battle_gender = String(saved.get("gender", f.battle_gender))
	f.max_stamina = saved.stamina
	f.stamina = minf(f.stamina,f.max_stamina)
	f.ability_id = saved.ability
	f.pp_left.assign(saved.pp)
	f.pp_max.assign(saved.max)
	f.pp_spent.assign(saved.spent)
	f.cooldown_timers.assign(saved.timers)
	f.cooldowns.assign(saved.cooldowns)
	f.cooldown_totals.assign(saved.totals)
	_base_speeds[f] = saved.speed
	f.released_slot = -1
	f.attack_flash = 0
	_update_effective_speed(f)

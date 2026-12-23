extends Node

signal launcher_requested

const Selection = preload("res://scenes/playtest/selection.tscn")
const Details = preload("res://scenes/ui/creature_details.tscn")
const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
const FirstEncounter = preload("res://scripts/first_encounter.gd")
const Abilities = preload("res://scripts/playtest/ability_registry.gd")
const TrainerCatalog = preload("res://scripts/playtest/trainer_catalog.gd")
const EndlessTrainers = preload("res://scripts/playtest/endless_trainer_catalog.gd")
const EndlessRules = preload("res://scripts/playtest/endless_rules.gd")
const BATTLE_MUSIC_PATH := "res://assets/audio/battle-bgm.ogg"

var current_view: Node
var player_id := 252
var player_ability_id := 0
var opponent_id := 0
## 对手训练家素材 ID；旧试玩每局由独立随机源抽取，再战避开上一人物。
var opponent_trainer_id := ""
var forced_opponent_trainer_id := ""
var _last_trainer_person_key := ""
var _trainer_rng: RandomNumberGenerator
var allow_launcher_return := false
var dex_only := false
var player_team_ids: Array[int] = []
var player_items: Dictionary = {}
var team_abilities: Dictionary = {}
## 正式大厅传入的只读入场快照；为空时保持原试玩/开发路径。
var formal_snapshot: Dictionary = {}
## 无尽挑战车轮战。设置后在 _ready 直接开始首场，不经过旧选队页。
var endless_mode := false
var endless_seed := -1
var endless_streak := 0
var endless_best := 0
var endless_round := 0
var endless_trainer_name := ""
var _endless_last_trainer_person := ""
var _endless_rng: RandomNumberGenerator
var _endless_returning := false

@onready var battle_music: AudioStreamPlayer = $BattleMusic


func _ready() -> void:
	if not dex_only and ResourceLoader.exists(BATTLE_MUSIC_PATH, "AudioStreamOggVorbis"):
		var music := load(BATTLE_MUSIC_PATH) as AudioStreamOggVorbis
		if music != null:
			music.loop = true
			battle_music.stream = music
	_trainer_rng = TrainerCatalog.make_rng()
	if endless_mode:
		_start_endless_run()
		return
	if not formal_snapshot.is_empty():
		_show_selection()
		return
	if _apply_command_line_overrides():
		_show_battle()
		return
	_show_selection()


## 仅用于验收/回归的命令行入口：--opponent-trainer=<素材ID> --auto-battle
func _apply_command_line_overrides() -> bool:
	var auto_battle := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--opponent-trainer="):
			forced_opponent_trainer_id = arg.trim_prefix("--opponent-trainer=").strip_edges()
		elif arg.begins_with("--player="):
			player_id = int(arg.trim_prefix("--player="))
		elif arg.begins_with("--opponent="):
			opponent_id = int(arg.trim_prefix("--opponent="))
		elif arg == "--auto-battle":
			auto_battle = true
	if not Roster.selectable(player_id): player_id = 252
	if opponent_id != 0 and not Roster.selectable(opponent_id): opponent_id = 0
	if auto_battle and opponent_id == 0:
		opponent_id = 257
	return auto_battle


# Isolated fixtures, never persisted in team selection or story saves.
func _unhandled_key_input(event: InputEvent) -> void:
	if dex_only or not formal_snapshot.is_empty() or current_view.scene_file_path != Selection.resource_path: return
	if not event.is_pressed() or event.is_echo() or event.keycode not in [KEY_F8,KEY_F9,KEY_F10]: return
	get_viewport().set_input_as_handled()
	_terrain_trial(event.keycode == KEY_F9,event.keycode == KEY_F10)

func _terrain_trial(second: bool, legacy := false) -> void:
	var battle := Battle.instantiate()
	battle.terrain_trial = true
	battle.legacy_trial = legacy
	battle.exit_requested.connect(_show_selection)
	battle.rematch_requested.connect(_terrain_trial.bind(second,legacy))
	battle.launcher_requested.connect(func(): launcher_requested.emit())
	_change_view(battle)
	var first: Array[int] = [405,812,282,475,376,460]
	var other: Array[int] = [252,389,448,358,478,462]
	battle.setup_teams(other if second else first,first if second else other,Roster.DEFAULT_NATURE)
	if battle_music.stream != null: battle_music.play()


func _exit_tree() -> void:
	battle_music.stop()


func _show_selection() -> void:
	battle_music.stop()
	var selection := Selection.instantiate()
	selection.show_launcher_return = allow_launcher_return or dex_only
	selection.dex_only = dex_only
	selection.team_mode = allow_launcher_return and not dex_only
	if not formal_snapshot.is_empty():
		_load_formal_team()
		selection.formal_mode = true
		selection.set_team(player_team_ids, {}, team_abilities)
	else:
		selection.set_team(player_team_ids, player_items, team_abilities)
	selection.details_requested.connect(_show_details)
	selection.team_confirmed.connect(_start_team_match)
	selection.launcher_requested.connect(func(): launcher_requested.emit())
	selection.select_fighter(player_id)
	_change_view(selection)


func _load_formal_team() -> void:
	player_team_ids.clear()
	team_abilities.clear()
	player_items.clear()
	for member: Dictionary in formal_snapshot.members:
		var runtime := int(member.species_id)
		player_team_ids.append(runtime)
		team_abilities[runtime] = int(member.ability_id)
	player_id = player_team_ids[0] if not player_team_ids.is_empty() else 252


func _show_details(id: int, individual: Dictionary = {}) -> void:
	var species := Roster.get_species(id)
	if player_id != id:
		player_ability_id = 0
	player_id = id
	var details := Details.instantiate()
	details.back_requested.connect(_show_selection)
	_change_view(details)
	var moves := Roster.loadout(species)
	var slots := Abilities.slots_for(species)
	if player_ability_id == 0 or not slots.values().has(player_ability_id):
		player_ability_id = slots.default
	var ability_choices: Array[Dictionary] = []
	var included := {}
	for slot: String in slots:
		var ability_id: int = slots[slot]
		if ability_id == 0 or included.has(ability_id):
			continue
		included[ability_id] = true
		ability_choices.append({"id": ability_id, "name": Abilities.label_for(ability_id),
			"detail": Abilities.detail_for(ability_id), "hidden": slot == "hidden"})
	for index in moves.size():
		var move := moves[index].duplicate()
		move["learn"] = species.learn[index]
		move["detail"] = _describe_move(move)
		moves[index] = move
	var profile := {
		"species": species,
		"portrait": Roster.portrait(species),
		"level": Roster.PLAYTEST_LEVEL,
		"stats": Roster.stats(species),
		"ability": Abilities.label_for(player_ability_id),
		"ability_detail": Abilities.detail_for(player_ability_id),
		"ability_id": player_ability_id,
		"ability_choices": ability_choices,
		"select_ability": func(selected_id: int): player_ability_id = selected_id,
		"nature_id": Roster.DEFAULT_NATURE,
		"first_encounter": FirstEncounter.get_record(individual),
		"experience": {"total": Roster.experience_at(Roster.PLAYTEST_LEVEL, species.growth_group), "remaining": 0, "fraction": 1.0},
		"moves": moves,
		"slot_keys": ["U", "I", "O", "P"],
	}
	if dex_only:
		profile.erase("select_ability")
		profile.erase("ability_choices")
		details.present(profile)
	else:
		details.present(profile, "进入试玩对战", _start_match.bind(id))


func ability_detail(ability: String) -> String:
	return Abilities.detail_for(Abilities.id_from_label(ability))


func _describe_move(move: Dictionary) -> String:
	match move.get("name",""):
		"青草滑梯": return "青草场地接地时获得先制，起手时间减半。"
		"薄雾炸裂": return "引爆周围区域，使用后自己倒下。薄雾场地接地时威力提高至150。"
		"广域战力": return "发射追踪弹。精神场地接地时威力提高至120，另享受场地加成。"
		"冰旋": return "近身旋击命中后破坏场地，保留天气。"
		"电气场地": return "接地者电招式增强30%，防止睡眠与瞌睡。持续50秒。"
		"青草场地": return "接地者草招式增强30%，每10秒回复最大HP的1/16，地震等威力减半。持续50秒。"
		"精神场地": return "接地者超能力招式增强30%，免受对手先制攻击。持续50秒。"
		"薄雾场地": return "接地者防止新异常与混乱，受到的龙属性伤害减半。持续50秒。"
		"迷人": return "仅对异性目标有效；同性、无性别或免疫时失败。命中后对手有时无法行动，可穿过替身。"
	match move.get("legendary_fx", ""):
		"judgment": return "属性随携带的石板改变。锁定落点后 %d 帧降下光砾，光圈内结算一次。" % move.fall_frames
		"origin_pulse": return "向前发射扇形扩张的水之脉冲，多束重叠时也只命中一次。"
		"roar_of_time": return "咆哮打出扭曲时间的冲击，发射后回气 %d 秒，不能行动或主动换人。" % ceili(move.recharge_frames / 60.0)
		"spacial_rend": return "挥出远程裂面撕开空间。对「愤怒穴位」的要害判定等级 +1。"
	if move.has("five_style"):
		return move.playtest_note
	if move.get("discharge_fx", false):
		return "原地放电，半径 %d 内地面与空中目标受一次电击，30%% 麻痹。非弹体，不能对波。" % int(move.reach)
	if move.get("close_vfx") in ["ice_fang", "zen_headbutt", "head_smash"]:
		return move.playtest_note
	var recharge := int(move.get("recharge_frames", 0))
	if recharge > 0:
		return "释放远程光束。发射后回气 %d 秒，不能行动或主动换人。" % ceili(recharge / 60.0)
	if move.get("power_whip_effect", false):
		return "伸出两条藤蔓追击软锁目标。藤尖可对波，命中时交叉鞭打一次。"
	if move.kind == "projectile" and move.get("self_attack_stages_on_hit", {}).get("special_attack") == -2:
		return "释放软锁弹体。有效命中后，自身特攻大幅下降。"
	if move.get("uses_physical_defense", false):
		return "释放软锁弹体。伤害与削体使用自身特攻及对手物防。"
	if move.has("hit_weights"):
		var counts: Array = move.hit_weights.keys()
		var burst := "%d 发" % counts.front() if counts.size() == 1 else "%d–%d 发" % [counts.min(), counts.max()]
		return "连续投出 %s手里剑，每发独立命中与结算。" % burst
	if move.get("return_distance", 0) > 0:
		return "锁定后突进斩击，有效命中时折返。"
	if move.get("arena_wide", false):
		return "震荡覆盖全场，命中地面目标。"
	if move.get("flail_power", false):
		return "近身攻击。自身剩余 HP 越少，威力越高。"
	if move.has("status_effect"):
		match move.get("status_effect", ""):
			"transform": return "变成对手的当前形态，复制战斗能力和招式，保留自己的 HP。"
			"harden": return "提高自身的物防。"
			"string_shot": return "吐丝减缓对手的移动。"
			"splash": return "原地跃动，无伤害或削体效果。"
	match move.kind:
		"homing": return "释放强锁弹体，飞行中追踪锁定目标。"
		"projectile": return "释放远程弹体，飞行中追踪软锁目标。"
		"dash":
			if move.get("locked_dash", false):
				return "锁定后突进，在接近目标时发动攻击。"
			return "向前突进并打击路径上的目标。"
		"melee": return "攻击前方近身范围内的目标。"
		"ground": return "在地面形成攻击区域，命中范围内的地面目标。"
	return ""


func _start_match(id: int) -> void:
	player_id = id
	var candidates: Array[int] = []
	for species in Roster.all():
		var candidate_id := Roster.playtest_id(species)
		if candidate_id != id:
			candidates.append(candidate_id)
	opponent_id = candidates.pick_random()
	_show_battle()


func _start_endless_run() -> void:
	if formal_snapshot.is_empty():
		push_error("无尽挑战缺少正式对战快照")
		launcher_requested.emit()
		return
	endless_streak = 0
	endless_best = 0
	endless_round = 0
	_endless_last_trainer_person = ""
	_endless_returning = false
	_endless_rng = RandomNumberGenerator.new()
	if endless_seed >= 0:
		_endless_rng.seed = endless_seed
	else:
		_endless_rng.randomize()
	_load_formal_team()
	_begin_endless_battle()


func _begin_endless_battle() -> void:
	if formal_snapshot.is_empty() or player_team_ids.is_empty() or _endless_rng == null:
		return
	var picked_trainer := EndlessTrainers.draw(_endless_rng, _endless_last_trainer_person)
	if picked_trainer.is_empty():
		push_error("无尽挑战没有可用的 NPC 立绘")
		_return_to_lobby_from_endless()
		return
	var opponents := EndlessRules.draw_team(_endless_rng, EndlessRules.TEAM_SIZE)
	if opponents.size() != EndlessRules.TEAM_SIZE:
		push_error("无尽挑战未能生成六人对手队伍")
		_return_to_lobby_from_endless()
		return
	_endless_last_trainer_person = String(picked_trainer.person_key)
	endless_round += 1
	endless_trainer_name = String(picked_trainer.name)
	var battle := Battle.instantiate()
	battle.endless_mode = true
	battle.endless_round = endless_round
	battle.endless_streak = endless_streak
	battle.endless_trainer_name = endless_trainer_name
	battle.opponent_trainer_id = String(picked_trainer.id)
	battle.opponent_trainer_profile = picked_trainer.duplicate(true)
	battle.get_node("Arena").dusk = _endless_rng.randi_range(0, 1) == 1
	battle.exit_requested.connect(_return_to_lobby_from_endless)
	battle.rematch_requested.connect(_on_endless_rematch.bind(battle))
	battle.launcher_requested.connect(_return_to_lobby_from_endless)
	_change_view(battle)
	var chosen_formal: Array[int] = []
	for member: Dictionary in formal_snapshot.members:
		chosen_formal.append(int(member.ability_id))
	var no_enemy_abilities: Array[int] = []
	var enemy_level := EndlessRules.average_member_level(formal_snapshot)
	battle.setup_teams(player_team_ids, opponents, Roster.DEFAULT_NATURE, chosen_formal,
		no_enemy_abilities, {}, {}, formal_snapshot.members, enemy_level)
	if not battle_music.playing and battle_music.stream != null:
		battle_music.play()


func _on_endless_rematch(battle: Node) -> void:
	if not is_instance_valid(battle) or not battle.endless_mode or current_view != battle:
		return
	if String(battle.result) == "你赢了":
		endless_streak += 1
		endless_best = maxi(endless_best, endless_streak)
	else:
		endless_best = maxi(endless_best, endless_streak)
		endless_streak = 0
		endless_round = 0
	_begin_endless_battle()


func _return_to_lobby_from_endless() -> void:
	if _endless_returning:
		return
	_endless_returning = true
	launcher_requested.emit()


func _show_battle() -> void:
	# 每局重新抽取敌方训练家；独立 RNG，不影响队伍、战斗或 AI 随机流。
	if _trainer_rng == null:
		_trainer_rng = TrainerCatalog.make_rng()
	var picked_trainer := TrainerCatalog.draw(_trainer_rng, _last_trainer_person_key, forced_opponent_trainer_id)
	opponent_trainer_id = String(picked_trainer.get("id", ""))
	_last_trainer_person_key = String(picked_trainer.get("person_key", ""))
	var opponents: Array[int] = []
	if not player_team_ids.is_empty():
		for species in Roster.all():
			var id := Roster.playtest_id(species)
			if not player_team_ids.has(id) and not opponents.has(id):
				opponents.append(id)
		if opponents.size() < 6:
			push_error("Free battle needs six eligible opponents")
			return
		opponents.shuffle()
		opponents.resize(6)
	var battle := Battle.instantiate()
	battle.opponent_trainer_id = opponent_trainer_id
	battle.get_node("Arena").dusk = randi_range(0, 1) == 1
	battle.exit_requested.connect(_show_selection)
	battle.rematch_requested.connect(_show_battle)
	battle.launcher_requested.connect(func(): launcher_requested.emit())
	_change_view(battle)
	if not formal_snapshot.is_empty():
		var chosen_formal: Array[int] = []
		var no_enemy_abilities: Array[int] = []
		for member: Dictionary in formal_snapshot.members:
			chosen_formal.append(int(member.ability_id))
		battle.setup_teams(player_team_ids, opponents, Roster.DEFAULT_NATURE, chosen_formal,
			no_enemy_abilities, {}, {}, formal_snapshot.members)
	elif player_team_ids.is_empty():
		battle.setup(player_id, opponent_id, Roster.DEFAULT_NATURE, player_ability_id)
	else:
		var defaults: Array[int] = []
		var chosen: Array[int] = []
		for id in player_team_ids:
			chosen.append(team_abilities.get(id, 0))
		battle.setup_teams(player_team_ids, opponents, Roster.DEFAULT_NATURE, chosen, defaults, player_items)
	if not battle_music.playing and battle_music.stream != null:
		battle_music.play()


func _start_team_match(ids: Array[int]) -> void:
	if ids.size() != 6:
		return
	if not formal_snapshot.is_empty():
		# 旧选队页只确认已拥有阵容；入场数据仍取正式快照，不能从该页新增、换特性或装备道具。
		var expected: Array[int] = []
		for member: Dictionary in formal_snapshot.members:
			expected.append(int(member.species_id))
		if ids != expected:
			return
		player_id = ids[0]
		_show_battle()
		return
	var unique := {}
	for id in ids:
		if unique.has(id) or not Roster.selectable(id):
			return
		unique[id] = true
	team_abilities = current_view.team_abilities.duplicate()
	player_items = current_view.weather_items.duplicate()
	player_team_ids = ids.duplicate()
	player_id = ids[0]
	_show_battle()


func _change_view(view: Node) -> void:
	# 战斗音效会把 Music 总线短暂压低，切场景时先还原，免得淡出补间被销毁后一直压着。
	Sfx.restore_music()
	if is_instance_valid(current_view):
		remove_child(current_view)
		current_view.queue_free()
	current_view = view
	add_child(view)

extends Node

signal launcher_requested

const Selection = preload("res://scenes/playtest/selection.tscn")
const Details = preload("res://scenes/ui/creature_details.tscn")
const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
const FirstEncounter = preload("res://scripts/first_encounter.gd")
const Abilities = preload("res://scripts/playtest/ability_registry.gd")
const BATTLE_MUSIC_PATH := "res://assets/audio/battle-bgm.ogg"

var current_view: Node
var player_id := 252
var player_ability_id := 0
var opponent_id := 0
var allow_launcher_return := false
var dex_only := false
var player_team_ids: Array[int] = []
var player_items: Dictionary = {}
var team_abilities: Dictionary = {}

@onready var battle_music: AudioStreamPlayer = $BattleMusic


func _ready() -> void:
	if not dex_only and ResourceLoader.exists(BATTLE_MUSIC_PATH, "AudioStreamOggVorbis"):
		var music := load(BATTLE_MUSIC_PATH) as AudioStreamOggVorbis
		if music != null:
			music.loop = true
			battle_music.stream = music
	_show_selection()


func _exit_tree() -> void:
	battle_music.stop()


func _show_selection() -> void:
	battle_music.stop()
	var selection := Selection.instantiate()
	selection.show_launcher_return = allow_launcher_return or dex_only
	selection.dex_only = dex_only
	selection.team_mode = allow_launcher_return and not dex_only
	selection.set_team(player_team_ids, player_items, team_abilities)
	selection.details_requested.connect(_show_details)
	selection.team_confirmed.connect(_start_team_match)
	selection.launcher_requested.connect(func(): launcher_requested.emit())
	selection.select_fighter(player_id)
	_change_view(selection)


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
	for slot: String in ["default", "secondary", "hidden"]:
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


func _show_battle() -> void:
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
	battle.get_node("Arena").dusk = randi_range(0, 1) == 1
	battle.exit_requested.connect(_show_selection)
	battle.rematch_requested.connect(_show_battle)
	battle.launcher_requested.connect(func(): launcher_requested.emit())
	_change_view(battle)
	if player_team_ids.is_empty():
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
	var unique := {}
	for id in ids:
		if unique.has(id) or Roster.get_species(id).is_empty():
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

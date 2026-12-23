extends SceneTree
## 通用招式运行时：检查全部新增招式的字段，逐一执行结算入口并抽查真实 60Hz 战斗接入。

const Scene := preload("res://scenes/playtest/battle.tscn")
const Roster := preload("res://scripts/playtest/roster.gd")
const Catalog := preload("res://scripts/save/initial_catalog.gd")
const MOVES_PATH := "res://assets/pokemon/data/battle_moves.json"
const LearnProbe = preload("res://scripts/save/battle_learnsets.gd")
const HeldItems = preload("res://scripts/playtest/held_items.gd")
const STATUS_EFFECT_KEYS := ["splash", "transform", "screen", "endure", "focus_energy", "force_out",
	"haze", "mist", "random_stage", "lock_on", "mimic", "heal_bell", "pain_split", "psych_up",
	"trick", "role_play", "skill_swap", "magic_coat", "recycle", "gravity", "psycho_shift",
	"power_swap", "guard_swap", "heart_swap", "power_split", "guard_split", "soak",
	"reflect_type", "conversion", "sleep_talk", "hazard"]

var failures := 0
var _generated: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var file := FileAccess.open(MOVES_PATH, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
	file = null
	if parsed is Dictionary:
		_generated = parsed.get("moves", {})
	_check(_generated.size() >= 200, "Generated runtime moves are loaded (%d)." % _generated.size())
	var all_known := {}
	for runtime: int in Catalog.runtime_ids():
		for move_id: String in Catalog.free_moves(runtime):
			all_known[move_id] = true
		for move_id: Variant in (LearnProbe.pool_for(runtime).get("tm_locked", []) as Array):
			all_known[String(move_id)] = true
	for move_id: String in _generated:
		_check(all_known.has(move_id), "Generated move %s belongs to at least one form learnset." % move_id)

	# 静态字段校验：必须有可用的分类、属性、PP 与即时配置。
	var valid_types := ["normal", "fighting", "flying", "poison", "ground", "rock", "bug", "ghost",
		"steel", "fire", "water", "grass", "electric", "psychic", "ice", "dragon", "dark", "fairy"]
	var valid_kinds := ["melee", "dash", "projectile", "homing", "ground", "status"]
	var static_bad: Array[String] = []
	for move_id: String in _generated:
		var move: Dictionary = Roster.get_move(move_id)
		var category := String(move.get("category", ""))
		if move.is_empty() or String(move.get("name", "")).is_empty():
			static_bad.append(move_id + ":missing")
			continue
		if not valid_types.has(String(move.get("type", ""))):
			static_bad.append(move_id + ":type")
		if category not in ["physical", "special", "status"]:
			static_bad.append(move_id + ":category")
		if not valid_kinds.has(String(move.get("kind", ""))):
			static_bad.append(move_id + ":kind")
		if int(move.get("pp", 0)) <= 0:
			static_bad.append(move_id + ":pp")
		if float(move.get("windup", -1.0)) < 0.0 or float(move.get("recovery", -1.0)) < 0.0:
			static_bad.append(move_id + ":timing")
		if float(move.get("stamina", 0.0)) <= 0.0:
			static_bad.append(move_id + ":stamina")
		if String(move.get("effect_text", "")).is_empty():
			static_bad.append(move_id + ":effect_text")
		if category != "status":
			if String(move.get("kind", "")) == "melee" and float(move.get("reach", 0.0)) <= 0.0:
				static_bad.append(move_id + ":reach")
			if String(move.get("kind", "")) in ["projectile", "homing"] and float(move.get("speed", 0.0)) <= 0.0:
				static_bad.append(move_id + ":speed")
	_check(static_bad.is_empty(), "All generated moves carry complete runtime fields: %s" % str(static_bad.slice(0, 6)))

	# 用真实战斗场景逐一执行通用结算入口。
	var b: Node = Scene.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var player_ids: Array[int] = [9]
	var enemy_ids: Array[int] = [151]
	var player_abilities: Array[int] = [0]
	var enemy_abilities: Array[int] = [0]
	b.setup_teams(player_ids, enemy_ids, Roster.DEFAULT_NATURE, player_abilities, enemy_abilities)
	b.finish_entrance()
	var player: Variant = b.player
	var enemy: Variant = b.enemy
	var original_moves: Array = player.moves.duplicate()
	var original_enemy_moves: Array = enemy.moves.duplicate()
	var base_player_ability: int = player.ability_id
	var base_enemy_ability: int = enemy.ability_id
	var attack_checked := 0
	var status_checked := 0
	var attack_no_damage: Array[String] = []
	var status_no_effect: Array[String] = []
	for move_id: String in _generated:
		var move: Dictionary = Roster.get_move(move_id).duplicate(true)
		_reset_duel(b, player, enemy, original_moves, original_enemy_moves, base_player_ability, base_enemy_ability)
		var before_feedback: int = b.feedback_texts.size()
		var is_heal_status: bool = float(move.get("heal_fraction", 0.0)) > 0.0 or String(move.get("name", "")) in ["睡觉", "生蛋", "喝牛奶", "偷懒", "晨光", "月光", "光合作用", "新月舞", "月光", "辅助力量"]
		if is_heal_status:
			player.hp = maxi(1, player.panel[0] / 2)
		var start_player_hp: int = player.hp
		var start_enemy_hp: int = enemy.hp
		if String(move.get("category", "")) == "status":
			# 状态变化类招式必须有可识别的配置。
			var has_effect: bool = not String(move.get("status_effect", "")).is_empty() \
				or not (move.get("self_stages", {}) as Dictionary).is_empty() \
				or not (move.get("target_stages", {}) as Dictionary).is_empty() \
				or move.has("ailment") or float(move.get("heal_fraction", 0.0)) > 0.0 \
				or move.has("weather") or move.get("healing", false) \
				or String(move.get("status_vfx", "")) in ["protect", "light_screen"] \
				or String(move.get("name", "")) in ["替身", "睡觉", "灭亡之歌", "封印"]
			if not has_effect:
				status_no_effect.append(move_id + ":config")
			var no_hits: Array[Dictionary] = []
			b._release_status(player, enemy, move, no_hits)
			if player.hp > 0 and enemy.hp > 0 and (not enemy.effects.is_empty() or player.hp != player.panel[0]):
				pass
			# 目标型变化招式继续经过命中与效果队列。
			var target_kind: bool = move.has("target_stages") or move.has("ailment") \
				or float(move.get("accuracy", 0)) > 0.0 or move.get("status_effect", "") in ["transform"]
			if target_kind and enemy.hp > 0 and player.hp > 0:
				var hit := {"source": player, "target": enemy, "move": move,
					"cast": {"accuracy_passed": true, "held_item_cast_id": 1}}
				b._apply_hit(hit, false, player.hp)
			var changed: bool = player.hp != start_player_hp or enemy.hp != start_enemy_hp \
				or not player.effects.is_empty() or not enemy.effects.is_empty() \
				or not b._pending_markers.is_empty() or not b._pending_stages.is_empty() \
				or not b._pending_transforms.is_empty() or player.substitute_hp > 0 \
				or not (player.stages.get("attack", 0) == 0 and player.stages.get("defense", 0) == 0
					and player.stages.get("special_attack", 0) == 0 and player.stages.get("special_defense", 0) == 0
					and player.stages.get("speed", 0) == 0 and player.stages.get("accuracy", 0) == 0
					and player.stages.get("evasion", 0) == 0) \
				or not (enemy.stages.get("attack", 0) == 0 and enemy.stages.get("defense", 0) == 0
					and enemy.stages.get("special_attack", 0) == 0 and enemy.stages.get("special_defense", 0) == 0
					and enemy.stages.get("speed", 0) == 0 and enemy.stages.get("accuracy", 0) == 0
					and enemy.stages.get("evasion", 0) == 0) \
				or not b._screens[0].is_empty() or not b._screens[1].is_empty() \
				or not b._status_guards.is_empty() or not b._pending_weather.is_empty() \
				or not b._hazards[0].is_empty() or not b._hazards[1].is_empty() \
				or b._endure_guard[0] >= b.frame_number or b._mist_until[0] > b.frame_number \
				or b._magic_coat_until[0] >= b.frame_number or player.changed_type != "" \
				or enemy.changed_type != "" or player.focus_energy_active \
				or not b.weather.kind.is_empty() or b.feedback_texts.size() != before_feedback
			if not changed:
				status_no_effect.append(move_id + ":no_change")
			status_checked += 1
		else:
			var hp_before: int = enemy.hp
			var hit := {"source": player, "target": enemy, "move": move,
				"cast": {"accuracy_passed": true, "held_item_cast_id": 1}, "power_multiplier": 1.0}
			var resolved: bool = b._apply_hit(hit, false, player.hp)
			attack_checked += 1
			var expected_damage: bool = String(move.get("kind", "")) != "" and not move.get("ohko", false) \
				and (bool(move.get("always_hits", false)) or int(move.get("accuracy", 0)) >= 100) \
				and String(move.get("category", "")) != "status"
			if expected_damage and enemy.hp >= hp_before and resolved:
				attack_no_damage.append(move_id)
	_check(attack_checked == _generated.size() - status_checked, "Every generated attack entered hit resolution.")
	_check(attack_no_damage.is_empty(), "Guaranteed-hit attacks apply damage: %s" % str(attack_no_damage.slice(0, 8)))
	_check(status_no_effect.is_empty(), "Generated status moves produce a state change or feedback: %s" % str(status_no_effect.slice(0, 8)))

	# 语义抽查：固定伤害、半血、一击必杀、反伤、天气与能力变化。
	_reset_duel(b, player, enemy, original_moves, original_enemy_moves, base_player_ability, base_enemy_ability)
	enemy.hp = enemy.panel[0]
	var seismic: Dictionary = Roster.get_move("seismic_toss").duplicate(true)
	var h1 := {"source": player, "target": enemy, "move": seismic, "cast": {"accuracy_passed": true}}
	b._apply_hit(h1, false, player.hp)
	_check(enemy.hp == enemy.panel[0] - player.battle_level, "Seismic Toss deals damage equal to user level.")
	_reset_duel(b, player, enemy, original_moves, original_enemy_moves, base_player_ability, base_enemy_ability)
	var fang: Dictionary = Roster.get_move("super_fang").duplicate(true)
	var h2 := {"source": player, "target": enemy, "move": fang, "cast": {"accuracy_passed": true}}
	b._apply_hit(h2, false, player.hp)
	_check(enemy.hp == enemy.panel[0] - maxi(1, floori(float(enemy.panel[0]) * 0.5)), "Super Fang halves current HP.")
	_reset_duel(b, player, enemy, original_moves, original_enemy_moves, base_player_ability, base_enemy_ability)
	var ohko_move: Dictionary = Roster.get_move("fissure").duplicate(true)
	ohko_move["always_hits"] = true
	var h3 := {"source": player, "target": enemy, "move": ohko_move, "cast": {"accuracy_passed": true}}
	b._apply_hit(h3, false, player.hp)
	_check(enemy.hp == 0, "OHKO move knocks out on a successful hit.")
	_reset_duel(b, player, enemy, original_moves, original_enemy_moves, base_player_ability, base_enemy_ability)
	var beam: Dictionary = Roster.get_move("steel_beam").duplicate(true)
	var h4 := {"source": player, "target": enemy, "move": beam, "cast": {"accuracy_passed": true}}
	b._apply_hit(h4, false, player.hp)
	_check(int(h4.get("recoil_hp", 0)) == maxi(1, floori(float(player.panel[0]) * 0.5)),
		"Steel Beam records half max HP recoil.")
	_reset_duel(b, player, enemy, original_moves, original_enemy_moves, base_player_ability, base_enemy_ability)
	var no_hits2: Array[Dictionary] = []
	b._release_status(player, enemy, Roster.get_move("swords_dance"), no_hits2)
	_check(not b._pending_stages.is_empty() and int(b._pending_stages.back().changes.attack) == 2,
		"Swords Dance queues a +2 Attack stage change.")
	_reset_duel(b, player, enemy, original_moves, original_enemy_moves, base_player_ability, base_enemy_ability)
	player.hp = player.panel[0] - 100
	var recover: Dictionary = Roster.get_move("recover")
	var no_hits3: Array[Dictionary] = []
	b._release_status(player, enemy, recover, no_hits3)
	_check(player.hp == mini(player.panel[0], player.panel[0] - 100 + maxi(1, floori(float(player.panel[0]) * 0.5))),
		"Recover heals half of max HP.")
	_reset_duel(b, player, enemy, original_moves, original_enemy_moves, base_player_ability, base_enemy_ability)
	var no_hits4: Array[Dictionary] = []
	b._release_status(player, enemy, Roster.get_move("stealth_rock"), no_hits4)
	_check(int((b._hazards[1] as Dictionary).get("stealth_rock", 0)) == 1,
		"Stealth Rock is placed on the opponent side.")
	_reset_duel(b, player, enemy, original_moves, original_enemy_moves, base_player_ability, base_enemy_ability)
	var no_hits5: Array[Dictionary] = []
	b._release_status(player, enemy, Roster.get_move("chilly_reception"), no_hits5)
	_check(not b._pending_weather.is_empty() and String(b._pending_weather.back().kind) == "snow",
		"Chilly Reception queues snow weather.")
	# 回收利用：先消耗携带物，再使用才恢复；无消耗记录或已回收时失败。
	_reset_duel(b, player, enemy, original_moves, original_enemy_moves, base_player_ability, base_enemy_ability)
	b._give_held_item(player, "sitrusberry")
	var consumed: Dictionary = b._consume_held_item(player, "berry_heal")
	_check(not consumed.is_empty() and player.held_item == "", "Fixture consumed a held berry before recycle.")
	var no_hits6: Array[Dictionary] = []
	b._release_status(player, enemy, Roster.get_move("recycle"), no_hits6)
	_check(not player.held_item.is_empty(), "Recycle restores the last consumed held item.")
	b._release_status(player, enemy, Roster.get_move("recycle"), no_hits6)
	_check(player.held_item == HeldItems.canonical_name("sitrusberry"), "Recycle does not overwrite an occupied hand.")
	var recycled_item: String = String(player.held_item)
	player.held_item = ""
	b._release_status(player, enemy, Roster.get_move("recycle"), no_hits6)
	_check(player.held_item == "" and not recycled_item.is_empty(),
		"Recycle cannot reuse an already recycled consumption.")

	# 真实 60Hz 战斗：通用近战、发射弹道与变化招式各抽一招执行。
	await _exercise_live_move(b, "aqua_cutter", 60, player, enemy, original_moves, original_enemy_moves, base_player_ability, base_enemy_ability)
	await _exercise_live_move(b, "fairy_wind", 120, player, enemy, original_moves, original_enemy_moves, base_player_ability, base_enemy_ability)
	await _exercise_live_move(b, "swords_dance", 70, player, enemy, original_moves, original_enemy_moves, base_player_ability, base_enemy_ability)
	b.queue_free()
	await process_frame
	if failures == 0:
		print("Generic move runtime test passed: %d generated moves, %d attacks, %d status moves, live 60 Hz samples." % [
			_generated.size(), attack_checked, status_checked])
	quit(0 if failures == 0 else 1)


func _reset_duel(b: Node, player: Variant, enemy: Variant, original_moves: Array,
		original_enemy_moves: Array, base_player_ability: int, base_enemy_ability: int) -> void:
	player.moves = original_moves.duplicate()
	enemy.moves = original_enemy_moves.duplicate()
	player.action_slot = -1
	enemy.action_slot = -1
	player.recovery_left = 0.0
	enemy.recovery_left = 0.0
	player.windup_left = 0.0
	enemy.windup_left = 0.0
	player.hit_retreat_left = 0
	enemy.hit_retreat_left = 0
	player.pending_cast = {}
	enemy.pending_cast = {}
	player.held_item = ""
	enemy.held_item = ""
	player.reset_pp()
	enemy.reset_pp()
	player.hp = player.panel[0]
	enemy.hp = enemy.panel[0]
	player.stamina = player.max_stamina
	enemy.stamina = enemy.max_stamina
	for key in ["major", "major_age", "toxic", "claimed", "fail_left", "flinch_guard", "control_guard", "substitute_hp", "changed_type", "focus_energy_active", "focus_energy_bonus", "last_move", "sealed_move", "encore_move", "last_release_frame", "roost_grounded"]:
		if key in ["major", "changed_type", "last_move", "sealed_move", "encore_move"]:
			player.set(key, "")
			enemy.set(key, "")
		elif key in ["focus_energy_active"]:
			player.set(key, false)
			enemy.set(key, false)
		else:
			player.set(key, 0)
			enemy.set(key, 0)
	player.effects.clear()
	enemy.effects.clear()
	player.pulses.clear()
	enemy.pulses.clear()
	for stat in player.stages:
		player.stages[stat] = 0
		enemy.stages[stat] = 0
	player.ability_id = base_player_ability
	enemy.ability_id = base_enemy_ability
	player.last_release_cast = {}
	enemy.last_release_cast = {}
	b._pending_markers.clear()
	b._pending_stages.clear()
	b._pending_transforms.clear()
	b._pending_weather.clear()
	b._pending_fire.clear()
	b._pending_mirror_herb.clear()
	b._transformed.clear()
	b._status_guards.clear()
	b._status_aqua.clear()
	b._screens = [{}, {}]
	b._screen_totals = [{}, {}]
	b._hazards = [{}, {}]
	b._endure_guard = [-1, -1]
	b._mist_until = [0, 0]
	b._magic_coat_until = [-1, -1]
	b._combos.clear()
	b._item_casts.clear()
	b._resolving_frame = false
	b._stepping_swaps = false
	b.feedback_texts.clear()
	b.damage_numbers.clear()
	b.bursts.clear()
	b._status_visuals.clear()
	b.weather.clear()
	b.terrain.clear()
	b.hit_rng.seed = 7
	b.condition_rng.seed = 11
	b.crit_rng.seed = 13
	b.frame_number = 100


func _exercise_live_move(b: Node, move_id: String, frames: int, player: Variant, enemy: Variant,
		original_moves: Array, original_enemy_moves: Array, base_player_ability: int, base_enemy_ability: int) -> void:
	_reset_duel(b, player, enemy, original_moves, original_enemy_moves, base_player_ability, base_enemy_ability)
	var move: Dictionary = Roster.get_move(move_id).duplicate(true)
	_check(not move.is_empty(), "Live sample move %s exists." % move_id)
	var sample_moves: Array[Dictionary] = [move, Roster.get_move("struggle"), Roster.get_move("struggle"), Roster.get_move("struggle")]
	player.moves = sample_moves
	player.reset_pp()
	player.cooldowns.fill(0)
	player.cooldown_totals.fill(0)
	player.hp = player.panel[0]
	enemy.hp = enemy.panel[0]
	player.stamina = player.max_stamina
	player.position = Vector2(360.0, 240.0)
	enemy.position = Vector2(400.0, 240.0)
	player.facing = Vector2.RIGHT
	enemy.facing = Vector2.LEFT
	var hp_before: int = enemy.hp
	var pp_before: int = int(player.pp_left[0])
	b.advance(Vector2.ZERO, false, [0], Vector2.ZERO, [], false, false)
	var released := false
	for i in frames:
		# 固定目标站位，避免电脑自动拉扯走位影响通用招式命中判定样本。
		enemy.position = Vector2(400.0, 240.0)
		b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [], false, false)
		if int(player.pp_left[0]) < pp_before:
			released = true
	if not released:
		push_error("Live %s did not start: slot=%d recovery=%s cooldown=%s pp=%s stamina=%s" % [
			move_id, player.action_slot, str(player.recovery_left), str(player.cooldowns),
			str(player.pp_left), str(player.stamina)])
	_check(released, "Live %s enters real cooldown/PP flow." % move_id)
	if move.get("category", "") == "status":
		_check(player.stages.attack >= 2, "Live Swords Dance raises Attack stage.")
	else:
		_check(enemy.hp < hp_before, "Live %s damages the target in real frames." % move_id)
	# 重置结束状态，避免影响下一个样本。
	player.action_slot = -1
	player.windup_left = 0.0
	player.cooldowns.fill(0)
	player.recovery_left = 0.0
	enemy.hp = enemy.panel[0]
	player.hp = player.panel[0]
	for stat in player.stages:
		player.stages[stat] = 0
		enemy.stages[stat] = 0
	player.effects.clear()
	enemy.effects.clear()
	b._pending_markers.clear()
	b._pending_stages.clear()
	b.projectiles.clear()
	b.bursts.clear()
	b._combos.clear()


func _check(condition: bool, message: String) -> bool:
	if not condition:
		failures += 1
		push_error(message)
	return condition

extends SceneTree
## Entry scouting abilities (#107 Anticipation, #108 Forewarn, #119 Frisk)
## integration tests against the real Battle/Fighter entry flow.

const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
const Abilities = preload("res://scripts/playtest/ability_registry.gd")
const HeldItems = preload("res://scripts/playtest/held_items.gd")
const EntryScout = preload("res://scripts/playtest/entry_scout_rules.gd")

var checks := 0
var failures := 0
var _battles: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func _ints(values: Array) -> Array[int]:
	var out: Array[int] = []
	for value in values:
		out.append(int(value))
	return out


func _real(key: String) -> Dictionary:
	var move: Dictionary = Roster.get_move(key).duplicate(true)
	return move


func _synthetic(name: String, type: String, category: String, power: Variant = 0,
		extra: Dictionary = {}) -> Dictionary:
	var move := {"name": name, "type": type, "category": category, "power": power,
		"accuracy": 100, "pp": 10, "kind": "melee"}
	move.merge(extra, true)
	return move


func _moves(values: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for value in values:
		out.append(value)
	return out


func _raw_battle(ours: Array, foes: Array, own_abilities: Array = [], foe_abilities: Array = [],
		own_items: Dictionary = {}, foe_items: Dictionary = {}, seed_value := -1) -> Node:
	var b = Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	if seed_value >= 0:
		b.scout_rng.seed = seed_value
	b.setup_teams(_ints(ours), _ints(foes), Roster.DEFAULT_NATURE,
		_ints(own_abilities), _ints(foe_abilities), own_items, foe_items)
	_battles.append(b)
	return b


func _battle(ours: Array, foes: Array, own_abilities: Array = [], foe_abilities: Array = [],
		own_items: Dictionary = {}, foe_items: Dictionary = {}, seed_value := -1) -> Node:
	var b = _raw_battle(ours, foes, own_abilities, foe_abilities, own_items, foe_items, seed_value)
	b.finish_entrance()
	b.hit_rng.seed = 51
	b.condition_rng.seed = 52
	b.crit_rng.seed = 1
	return b


func _feedback_texts(b) -> Array[String]:
	var texts: Array[String] = []
	for item: Dictionary in b.feedback_texts:
		texts.append(String(item.get("text", "")))
	return texts


func _feedback_count(b, text: String) -> int:
	var count := 0
	for item: Dictionary in b.feedback_texts:
		if String(item.get("text", "")) == text:
			count += 1
	return count


## Builds a clean battle and triggers one scouting entry for the player.
func _fresh(player_id: int, enemy_moves: Array, ability: int, enemy_item := "",
		scout_seed := -1, enemy_id := 252) -> Dictionary:
	var b = _raw_battle([player_id, 255], [enemy_id, 255])
	b.finish_entrance()
	b.hit_rng.seed = 51
	b.condition_rng.seed = 52
	b.crit_rng.seed = 1
	if scout_seed >= 0:
		b.scout_rng.seed = scout_seed
	var f = b.player
	var t = b.enemy
	var move_list := _moves(enemy_moves)
	t.moves = move_list
	t.reset_pp()
	t.held_item = enemy_item
	b.scout_events.clear()
	b.scout_notices.clear()
	f.ability_id = ability
	b._on_ability_entry(f, t)
	return {"b": b, "f": f, "t": t}


func _run() -> void:
	_details()
	_pure_rules()
	_anticipation()
	_forewarn()
	_frisk()
	_timing_visibility_and_sequence()
	_simultaneous_deferred_and_reentry()
	_gas_and_discard()
	entry_copy_and_transform()
	_rng_read_only_and_cleanup()
	await create_timer(0.3).timeout
	for b in _battles:
		if is_instance_valid(b):
			b.queue_free()
	_battles.clear()
	await process_frame
	await create_timer(0.05).timeout
	print("entry_scout_abilities_test checks=", checks, " failures=", failures)
	quit(1 if failures > 0 else 0)


func _details() -> void:
	for id in [107, 108, 119]:
		var text: String = Abilities.detail_for(id)
		_check(not text.is_empty() and not text.contains("未接入"), "detail present for %d" % id)
	_check(Abilities.detail_for(107).contains("危险"), "Anticipation wording")
	_check(Abilities.detail_for(108).contains("威力最高"), "Forewarn wording")
	_check(Abilities.detail_for(119).contains("携带"), "Frisk wording")
	_check(Abilities.label_for(107) == "危险预知" and Abilities.label_for(108) == "预知梦"
		and Abilities.label_for(119) == "察觉", "Chinese ability labels")


func _pure_rules() -> void:
	_check(EntryScout.score_move(_synthetic("地裂", "ground", "physical", 0, {"official_move_id": 90})) == 150,
		"OHKO official id scores 150")
	_check(EntryScout.score_move(_synthetic("测试一击必杀", "normal", "physical", 0, {"one_hit_ko": true})) == 150,
		"OHKO flag scores 150")
	_check(EntryScout.score_move(_real("counter")) == 120, "Counter scores 120 over data power 70")
	_check(EntryScout.score_move(_real("mirror_coat")) == 120, "Mirror Coat scores 120")
	_check(EntryScout.score_move(_real("metal_burst")) == 120, "Metal Burst scores 120")
	_check(EntryScout.score_move(_real("endeavor")) == 80, "Endeavor scores 80")
	_check(EntryScout.score_move(_real("heavy_slam")) == 80, "Heavy Slam scores 80")
	_check(EntryScout.score_move(_real("night_shade")) == 80, "Night Shade scores 80")
	_check(EntryScout.score_move(_real("flail")) == 80, "Flail scores 80")
	_check(EntryScout.score_move(_real("hyper_beam")) == 150, "Hyper Beam uses displayed 150")
	_check(EntryScout.score_move(_real("flamethrower")) == 90, "Flamethrower uses displayed 90")
	_check(EntryScout.score_move(_real("water_shuriken")) == 15, "multi-hit move uses single displayed power")
	_check(EntryScout.score_move(_real("splash")) == 1, "status move scores 1")
	_check(EntryScout.score_move(_synthetic("空白", "normal", "status", 0)) == 1, "all status score 1")
	# Empty and temporary Struggle are never valid candidates.
	var list := _moves([{}, _synthetic("挣扎", "normal", "physical", 50, {"struggle": true}),
		_real("tackle")])
	var valid := EntryScout.valid_moves(list)
	_check(valid.size() == 1 and valid[0].name == "撞击", "empty slots and Struggle are excluded")
	# Type chart reading reuses the battle TYPES table.
	var b = _battle([252, 255], [252, 255])
	_check(is_equal_approx(EntryScout.type_multiplier("water", ["fire", "ground"], b.TYPES), 4.0),
		"dual-type 4x multiplication")
	_check(is_equal_approx(EntryScout.type_multiplier("grass", ["water", "flying"], b.TYPES), 1.0),
		"dual-type 2x times 0.5 = neutral")
	_check(is_equal_approx(EntryScout.type_multiplier("normal", ["ghost"], b.TYPES), 0.0),
		"immune matchup is 0")
	# Tie selection uses the injected RNG only when tied.
	var tie_moves := _moves([_synthetic("甲", "normal", "status"), _synthetic("乙", "normal", "status"),
		_synthetic("丙", "normal", "status"), _synthetic("丁", "normal", "status")])
	var counts := {"甲": 0, "乙": 0, "丙": 0, "丁": 0}
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	for i in 400:
		var picked := EntryScout.forewarn_choice(tie_moves, rng)
		counts[String(picked.name)] += 1
	for key in counts:
		_check(int(counts[key]) >= 50, "tie distribution near uniform for %s (%d)" % [key, counts[key]])
	var unique_moves := _moves([_real("hyper_beam"), _real("tackle")])
	var before_state := rng.state
	var unique_pick := EntryScout.forewarn_choice(unique_moves, rng)
	_check(unique_pick.name == "破坏光线" and rng.state == before_state,
		"unique maximum does not draw from scout RNG")


func _anticipation() -> void:
	# 4x dual-type weakness.
	var c = _fresh(260, [_real("energy_ball")], 107)
	_check(c.b.scout_events.size() == 1 and c.b.scout_events[0].kind == "anticipation"
		and c.b.scout_events[0].side == 0, "4x grass threat triggers Anticipation")
	_check(c.b.current_scout_notice_text() == "危险预知  感受到了危险！", "Anticipation exact prompt")
	_check(_feedback_count(c.b, "危险预知  感受到了危险！") == 1, "Anticipation feedback shown")
	_check(not String(c.b.scout_events[0].text).contains("能量球"), "Anticipation hides move name")
	# 2x weakness.
	c = _fresh(252, [_real("flamethrower")], 107)
	_check(c.b.scout_events.size() == 1, "2x fire threat triggers Anticipation")
	# 2x * 0.5 = neutral does not trigger.
	c = _fresh(130, [_real("energy_ball")], 107)
	_check(c.b.scout_events.is_empty() and c.b.scout_notices.is_empty(), "neutral dual matchup stays silent")
	# 0.5x and immune.
	c = _fresh(252, [_real("water_gun")], 107)
	_check(c.b.scout_events.is_empty(), "resisted move stays silent")
	c = _fresh(354, [_real("tackle")], 107)
	_check(c.b.scout_events.is_empty(), "immune normal move stays silent")
	# Status only.
	c = _fresh(252, [_real("splash"), _real("growl")], 107)
	_check(c.b.scout_events.is_empty(), "status-only moveset stays silent")
	# OHKO triggers even when its type would not be super effective.
	c = _fresh(227, [_synthetic("地裂", "ground", "physical", 0, {"official_move_id": 90})], 107)
	_check(c.b.scout_events.size() == 1, "OHKO move triggers Anticipation regardless of type")
	c = _fresh(227, [_synthetic("一击必杀测试", "normal", "physical", 0, {"one_hit_ko": true})], 107)
	_check(c.b.scout_events.size() == 1, "OHKO flag triggers Anticipation")
	# Self-destruct / Explosion are Normal type and never super effective.
	c = _fresh(252, [_real("explosion"), _real("self_destruct")], 107)
	_check(c.b.scout_events.is_empty(), "Explosion and Self-Destruct do not trigger extra warning")
	# Move-type data edge cases from the design.
	c = _fresh(258, [_real("freeze_dry")], 107)
	_check(c.b.scout_events.is_empty(), "Freeze-Dry uses its Ice type for Anticipation")
	c = _fresh(258, [_real("weather_ball"), _real("judgment"), _real("hidden_power")], 107)
	_check(c.b.scout_events.is_empty(), "Weather Ball, Judgment and Hidden Power use Normal")
	# Multiple threats still produce one event and one prompt.
	c = _fresh(252, [_real("flamethrower"), _real("energy_ball"), _real("ice_beam"),
		_real("psychic")], 107)
	_check(c.b.scout_events.size() == 1 and c.b.scout_notices.size() == 1
		and _feedback_count(c.b, "危险预知  感受到了危险！") == 1,
		"multiple dangerous moves trigger only one warning")
	# Zero PP, sealed/cooling and empty slots.
	c = _fresh(252, [{}, _real("flamethrower"), {}], 107)
	c.t.pp_left.fill(0)
	c.t.cooldowns[1] = 500
	c.t.sealed_move = "喷射火焰"
	_check(c.b.scout_events.size() == 1, "zero PP / sealed / cooling moves are still scanned")
	# Empty slots only.
	c = _fresh(252, [{}, {}], 107)
	_check(c.b.scout_events.is_empty(), "empty slots do not trigger")
	# Active defender type changes are read live.
	c = _fresh(252, [_real("flamethrower")], 107)
	_check(c.b.scout_events.size() == 1, "grass baseline triggered fire")
	c.f.changed_type = "water"
	c.b.scout_events.clear()
	c.b.scout_notices.clear()
	c.b._begin_field_presence(c.f)
	c.b._on_ability_entry(c.f, c.t)
	_check(c.b.scout_events.is_empty(), "changed defender type rechecks matchup on new presence")
	# Bench members' moves are not read.
	var bench_b = _raw_battle([252, 255], [252, 255])
	bench_b.finish_entrance()
	bench_b.player.ability_id = 107
	bench_b.enemy.moves = _moves([_real("tackle")])
	bench_b.enemy.reset_pp()
	bench_b.enemy_party[1].moves = _moves([_real("flamethrower")])
	bench_b._on_ability_entry(bench_b.player, bench_b.enemy)
	_check(bench_b.scout_events.is_empty(), "Anticipation ignores bench moves")


func _forewarn() -> void:
	# Highest displayed power wins and shows the Chinese move name.
	var c = _fresh(252, [_real("tackle"), _real("hyper_beam"), _real("flamethrower")], 108)
	_check(c.b.scout_events.size() == 1 and c.b.scout_events[0].move_name == "破坏光线"
		and int(c.b.scout_events[0].score) == 150, "Forewarn reveals highest displayed power")
	_check(c.b.current_scout_notice_text() == "预知梦  对方掌握了破坏光线", "Forewarn exact prompt")
	_check(_feedback_count(c.b, "预知梦  对方掌握了破坏光线") == 1, "Forewarn feedback shown")
	# OHKO outranks regular moves.
	c = _fresh(252, [_real("tackle"), _synthetic("地裂", "ground", "physical", 0,
		{"official_move_id": 90})], 108)
	_check(c.b.scout_events.size() == 1 and c.b.scout_events[0].move_name == "地裂"
		and int(c.b.scout_events[0].score) == 150, "OHKO scores 150 for Forewarn")
	# Counter family scores 120 despite data power 70.
	c = _fresh(252, [_real("counter"), _real("flamethrower")], 108)
	_check(c.b.scout_events[0].move_name == "双倍奉还" and int(c.b.scout_events[0].score) == 120,
		"Counter scores 120 over 70")
	c = _fresh(252, [_real("mirror_coat"), _real("tackle")], 108)
	_check(c.b.scout_events[0].move_name == "镜面反射" and int(c.b.scout_events[0].score) == 120,
		"Mirror Coat scores 120")
	c = _fresh(252, [_real("metal_burst"), _real("tackle")], 108)
	_check(c.b.scout_events[0].move_name == "金属爆炸" and int(c.b.scout_events[0].score) == 120,
		"Metal Burst scores 120")
	# No-display damage moves score 80.
	c = _fresh(252, [_real("endeavor"), _real("tackle")], 108)
	_check(c.b.scout_events[0].move_name == "蛮干" and int(c.b.scout_events[0].score) == 80,
		"Endeavor scores 80 above 40 power move")
	c = _fresh(252, [_real("endeavor"), _real("flamethrower")], 108)
	_check(c.b.scout_events[0].move_name == "喷射火焰",
		"Endeavor 80 is below a 90 power displayed move")
	c = _fresh(252, [_real("heavy_slam"), _real("tackle")], 108)
	_check(c.b.scout_events[0].move_name == "重磅冲撞" and int(c.b.scout_events[0].score) == 80,
		"Heavy Slam scores 80")
	# All status moves still reveal one move with score 1.
	c = _fresh(252, [_real("splash"), _real("growl")], 108, "", 9)
	_check(c.b.scout_events.size() == 1 and int(c.b.scout_events[0].score) == 1,
		"all-status moveset reveals one status move")
	var picked_status := String(c.b.scout_events[0].move_name)
	_check(picked_status in ["跃起", "叫声"], "status pick uses actual Chinese move name")
	# Dynamic power, current HP, stages and multi-hit counts are ignored.
	c = _fresh(252, [_real("eruption"), _real("flamethrower")], 108)
	_check(c.b.scout_events[0].move_name == "喷火" and int(c.b.scout_events[0].score) == 150,
		"Eruption uses displayed 150 at full HP")
	c.t.hp = 1
	c.t.stages.special_attack = 6
	c.t.stages.attack = 6
	c.b.scout_events.clear()
	c.b.scout_notices.clear()
	c.b._begin_field_presence(c.f)
	c.b._on_ability_entry(c.f, c.t)
	_check(c.b.scout_events[0].move_name == "喷火" and int(c.b.scout_events[0].score) == 150,
		"low HP and stages do not alter Forewarn score")
	c = _fresh(252, [_real("water_shuriken"), _real("tackle")], 108)
	_check(c.b.scout_events[0].move_name == "撞击", "multi-hit count does not multiply power")
	# Empty slots, zero PP and Struggle are ignored for candidate scanning.
	c = _fresh(252, [{}, _real("hyper_beam"), _synthetic("挣扎", "normal", "physical", 50,
		{"struggle": true})], 108)
	c.t.pp_left.fill(0)
	_check(c.b.scout_events[0].move_name == "破坏光线", "zero PP and Struggle handling")
	# No valid moves: silent, marked processed; new presence can trigger again.
	c = _fresh(252, [{}, {}], 108)
	_check(c.b.scout_events.is_empty() and c.b.scout_notices.is_empty(), "no moves produces no Forewarn event")
	c.t.moves = _moves([_real("hyper_beam")])
	c.t.reset_pp()
	c.b._on_ability_entry(c.f, c.t)
	_check(c.b.scout_events.is_empty(), "completed silent scouting is not replayed")
	c.b._begin_field_presence(c.f)
	c.b._on_ability_entry(c.f, c.t)
	_check(c.b.scout_events.size() == 1 and c.b.scout_events[0].move_name == "破坏光线",
		"new presence after silent result can scout again")
	# Tie uses the injectable scout RNG; identical seeds give identical picks.
	var tie_moves := [_synthetic("甲", "normal", "special", 60), _synthetic("乙", "normal", "special", 60),
		_synthetic("丙", "normal", "special", 60)]
	for seed_value in [101, 202, 303]:
		var c1 = _fresh(252, tie_moves, 108, "", seed_value)
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var expected := EntryScout.forewarn_choice(_moves(tie_moves), rng)
		_check(c1.b.scout_events.size() == 1
			and c1.b.scout_events[0].move_name == expected.name,
			"battle tie pick follows injected scout RNG seed %d" % seed_value)
	# Unique maximum does not touch scout RNG state in battle.
	c = _fresh(252, [_real("hyper_beam"), _real("tackle")], 108, "", 4242)
	# _fresh already triggered; gather state through a manual second presence.
	c.b.scout_events.clear()
	c.b.scout_notices.clear()
	c.t.moves = _moves([_real("hyper_beam"), _real("tackle")])
	c.t.reset_pp()
	var seed_before := int(c.b.scout_rng.seed)
	var state_before := int(c.b.scout_rng.state)
	c.b._begin_field_presence(c.f)
	c.b._on_ability_entry(c.f, c.t)
	_check(c.b.scout_events.size() == 1 and int(c.b.scout_rng.state) == state_before,
		"unique maximum does not advance scout RNG in battle")
	# Bench high-power move is not read.
	var bench_b = _raw_battle([252, 255], [252, 255])
	bench_b.finish_entrance()
	bench_b.player.ability_id = 108
	bench_b.enemy.moves = _moves([_real("tackle")])
	bench_b.enemy.reset_pp()
	bench_b.enemy_party[1].moves = _moves([_real("hyper_beam")])
	bench_b._on_ability_entry(bench_b.player, bench_b.enemy)
	_check(bench_b.scout_events.size() == 1 and bench_b.scout_events[0].move_name == "撞击",
		"Forewarn only reads the active opponent's moves")


func _frisk() -> void:
	var c = _fresh(252, [], 119, "leftovers")
	_check(c.b.scout_events.size() == 1 and c.b.scout_events[0].kind == "frisk"
		and c.b.scout_events[0].item_name == "吃剩的东西", "Frisk reveals canonical Chinese item")
	_check(c.b.current_scout_notice_text() == "察觉  对方携带吃剩的东西", "Frisk exact prompt")
	_check(_feedback_count(c.b, "察觉  对方携带吃剩的东西") == 1, "Frisk feedback shown")
	# Friendly alias / English display names normalize to Chinese.
	c = _fresh(252, [], 119, "Life Orb")
	_check(c.b.scout_events.size() == 1 and c.b.scout_events[0].item_name == "生命宝珠"
		and c.b.scout_events[0].item_id == "lifeorb", "Frisk normalizes alias to Chinese name")
	_check(c.b.current_scout_notice_text() == "察觉  对方携带生命宝珠", "Frisk Life Orb prompt")
	c = _fresh(252, [], 119, "shedshell")
	_check(c.b.scout_events[0].item_name == "美丽空壳", "Frisk Shed Shell name")
	# No item: silent and marked processed.
	c = _fresh(252, [], 119, "")
	_check(c.b.scout_events.is_empty() and c.b.scout_notices.is_empty(), "empty item stays silent")
	c.t.held_item = "吃剩的东西"
	c.b._on_ability_entry(c.f, c.t)
	_check(c.b.scout_events.is_empty(), "silent Frisk is not replayed on the same presence")
	# Consumed item is not revealed (does not look back at team configuration).
	var consumed_b = _raw_battle([252, 255], [252, 255], [], [], {}, {252: "sitrusberry"})
	consumed_b.finish_entrance()
	_check(consumed_b.enemy.held_item == "文柚果", "team item applied at setup")
	consumed_b.enemy.held_item = ""
	consumed_b.player.ability_id = 119
	consumed_b._on_ability_entry(consumed_b.player, consumed_b.enemy)
	_check(consumed_b.scout_events.is_empty(), "consumed item is not re-read from initial team")
	var ground = _raw_battle([252, 255], [252, 255], [], [], {}, {252: "sitrusberry"})
	ground.finish_entrance()
	var consumed := HeldItems.consume(ground.enemy)
	_check(not consumed.is_empty() and ground.enemy.held_item == "", "item consumed through registry")
	ground.player.ability_id = 119
	ground._on_ability_entry(ground.player, ground.enemy)
	_check(ground.scout_events.is_empty(), "consumed berry yields no Frisk prompt")
	# Held but disabled by Klutz is still identifiable.
	c = _fresh(252, [], 119, "leftovers")
	c.t.ability_id = 103
	c.b.scout_events.clear()
	c.b.scout_notices.clear()
	_check(HeldItems.effective_id(c.t) == "" and HeldItems.canonical_name(c.t.held_item) == "吃剩的东西",
		"Klutz disables the held item effect but item remains held")
	c.b._begin_field_presence(c.f)
	c.b._on_ability_entry(c.f, c.t)
	_check(c.b.scout_events.size() == 1 and c.b.scout_events[0].item_name == "吃剩的东西",
		"Klutz-disabled held item is still scouted")
	# Bench item is not read.
	var bench_b = _raw_battle([252, 255], [252, 255], [], [], {}, {255: "leftovers"})
	bench_b.finish_entrance()
	bench_b.enemy.held_item = ""
	bench_b.player.ability_id = 119
	bench_b._on_ability_entry(bench_b.player, bench_b.enemy)
	_check(bench_b.scout_events.is_empty(), "Frisk does not read bench item")


func _timing_visibility_and_sequence() -> void:
	# First-entry scout during setup survives the entrance and starts ticking
	# only after battle frames advance.
	var b = _raw_battle([354, 255], [252, 255], [119, 0], [], {}, {252: "leftovers"}, 5)
	_check(b.is_showing_entrance(), "battle is still showing entrance")
	_check(b.scout_events.size() == 1 and b.scout_notices.size() == 1, "initial entry scouted during setup")
	_check(b.current_scout_notice_text() == "察觉  对方携带吃剩的东西", "initial prompt queued")
	_check(int(b.scout_notices[0].remaining) == 120, "notice starts at 120 frames")
	b.finish_entrance()
	_check(not b.is_showing_entrance() and b.current_scout_notice_text() != "", "prompt survives entrance")
	# Pause: without advance the notice is frozen and HUD refresh reads only.
	for i in 5:
		b.hud.refresh()
	_check(int(b.scout_notices[0].remaining) == 120, "HUD refresh does not tick notices")
	await create_timer(0.03).timeout
	_check(int(b.scout_notices[0].remaining) == 120, "paused timer does not change notice")
	b.advance(Vector2.ZERO, false, [])
	_check(int(b.scout_notices[0].remaining) == 119, "active battle frame advances notice")
	# Enemy triggering only shows public notice while event log keeps full detail.
	var e = _fresh(252, [_real("tackle")], 0)
	e.f.held_item = "leftovers"
	e.t.ability_id = 119
	e.b._on_ability_entry(e.t, e.f)
	_check(e.b.scout_events.size() == 1 and e.b.scout_events[0].side == 1
		and e.b.scout_events[0].item_name == "吃剩的东西", "enemy Frisk event stores full detail")
	_check(e.b.current_scout_notice_text() == "对方发动了察觉", "enemy prompt is public only")
	_check(not e.b.current_scout_notice_text().contains("吃剩的东西"), "enemy prompt hides item name")
	var found_public := false
	for text in _feedback_texts(e.b):
		_check(not text.contains("吃剩的东西"), "enemy feedback does not leak item")
		if text == "对方发动了察觉":
			found_public = true
	_check(found_public, "enemy public feedback exists")
	# Player prompt is full Chinese result.
	var p = _fresh(252, [_real("tackle")], 0)
	p.t.held_item = "lifeorb"
	p.f.ability_id = 119
	p.b._on_ability_entry(p.f, p.t)
	_check(p.b.current_scout_notice_text() == "察觉  对方携带生命宝珠", "player prompt reveals full result")
	# Multiple notices display sequentially for 120 frames each.
	var q = _battle([252, 255], [252, 255])
	q.enemy.held_item = "lifeorb"
	q.player.held_item = "leftovers"
	q.scout_events.clear()
	q.scout_notices.clear()
	q.player.ability_id = 119
	q._on_ability_entry(q.player, q.enemy)
	q.enemy.ability_id = 119
	q._on_ability_entry(q.enemy, q.player)
	_check(q.scout_events.size() == 2 and q.scout_notices.size() == 2, "two scout notices queued")
	var first_text: String = q.current_scout_notice_text()
	var second_text: String = String(q.scout_notices[1].text)
	_check(first_text == "察觉  对方携带生命宝珠" and second_text == "对方发动了察觉",
		"queue order and public/private texts")
	for i in 119:
		q.advance(Vector2.ZERO, false, [])
	_check(q.current_scout_notice_text() == first_text
		and int(q.scout_notices[0].remaining) == 1, "first notice holds for 120 frames")
	q.advance(Vector2.ZERO, false, [])
	_check(q.current_scout_notice_text() == second_text and q.scout_notices.size() == 1,
		"second notice starts after first expires")
	for i in 119:
		q.advance(Vector2.ZERO, false, [])
	_check(q.current_scout_notice_text() == second_text, "second notice also holds 120 frames")
	q.advance(Vector2.ZERO, false, [])
	_check(q.current_scout_notice_text() == "" and q.scout_notices.is_empty(),
		"notice queue clears after both messages")


func _simultaneous_deferred_and_reentry() -> void:
	# Both sides switch simultaneously into scouting abilities. The first side
	# entering at SOLID waits for the other side's final active opponent.
	var b = _battle([252, 354], [252, 40], [65, 119], [0, 119], {354: "leftovers"}, {40: "lifeorb"})
	_check(b.scout_events.is_empty(), "no initial scout events before switching")
	b.switch_left = 0
	b.player_party[1].hp = b.player_party[1].panel[0]
	b._begin_swap(0, 1)
	b._begin_swap(1, 1)
	for i in 58:
		b._step_swaps()
	_check(b.player == b.player_party[1] and b.enemy == b.enemy_party[1],
		"both incoming fighters are solid")
	_check(b.scout_events.size() == 2, "both sides scouted once after simultaneous switch")
	var player_event: Dictionary = {}
	var enemy_event: Dictionary = {}
	for ev: Dictionary in b.scout_events:
		if int(ev.get("side", -1)) == 0:
			player_event = ev
		elif int(ev.get("side", -1)) == 1:
			enemy_event = ev
	_check(not player_event.is_empty() and player_event.get("opponent") == b.enemy
		and player_event.get("item_name") == "生命宝珠", "player scouted new enemy after both settled")
	_check(not enemy_event.is_empty() and enemy_event.get("opponent") == b.player
		and enemy_event.get("item_name") == "吃剩的东西", "enemy scouted new player after both settled")
	_check(b.current_scout_notice_text() != "", "notice exists after simultaneous switch")
	# Voluntary switch re-entry triggers again.
	for i in 10:
		b._step_swaps()
	var count_before: int = b.scout_events.size()
	b.scout_notices.clear()
	b.switch_left = 0
	_check(b.switch_player_to_slot(0), "switch back to the Frisk member")
	for i in 70:
		b._step_swaps()
	_check(b.player == b.player_party[0], "Frisk member returned")
	# Player party 0 is 252 (not Frisk); switch back from 252 to 354 requires another step.
	b.switch_left = 0
	_check(b.switch_player_to_slot(1), "switch Frisk member in again")
	for i in 70:
		b._step_swaps()
	_check(b.player == b.player_party[1] and b.scout_events.size() == count_before + 1,
		"re-entry triggers one new scout event")
	# Opponent-only switch does not rescan the already completed player scout.
	var c = _battle([354, 354], [252, 252], [119, 119], [], {}, {252: "leftovers"})
	_check(c.scout_events.size() == 1, "initial Frisk event present")
	var notice_count: int = c.scout_notices.size()
	var events_before: int = c.scout_events.size()
	c._begin_swap(1, 1)
	for i in 70:
		c._step_swaps()
	_check(c.enemy == c.enemy_party[1], "opponent switched")
	_check(c.scout_events.size() == events_before and c.scout_notices.size() <= notice_count + 1,
		"opponent-only switch does not rescan from the player")
	# HUD refresh alone must not enqueue or recount.
	var before_events: int = c.scout_events.size()
	var before_notices: int = c.scout_notices.size()
	var before_feedback: int = c.feedback_texts.size()
	for i in 8:
		c.hud.refresh()
		c.hud.queue_redraw()
	_check(c.scout_events.size() == before_events and c.scout_notices.size() == before_notices
		and c.feedback_texts.size() == before_feedback, "HUD refresh has no scout side effects")
	# Dragon Tail forced switch-in triggers Frisk.
	var forced = _battle([252, 354], [252, 255], [65, 119], [], {}, {252: "lifeorb"})
	_check(forced.scout_events.is_empty(), "forced test starts clean")
	forced._dragon_tail_swap({"target": forced.player, "source": forced.enemy})
	for i in 70:
		forced._step_swaps()
	_check(forced.player == forced.player_party[1] and forced.scout_events.size() == 1
		and forced.scout_events[0].kind == "frisk" and forced.scout_events[0].item_name == "生命宝珠",
		"forced switch-in triggers entry scouting")
	# Knockout replacement triggers Forewarn.
	var ko = _battle([252, 96], [252, 255], [65, 108], [], {}, {})
	_check(ko.scout_events.is_empty(), "KO replacement test starts clean")
	ko.enemy.moves = _moves([_real("hyper_beam"), _real("tackle")])
	ko.enemy.reset_pp()
	ko.player.hp = 0
	ko._replace_knocked_out_fighters()
	for i in 115:
		ko._step_swaps()
	_check(ko.player == ko.player_party[1] and ko.scout_events.size() == 1
		and ko.scout_events[0].kind == "forewarn" and ko.scout_events[0].move_name == "破坏光线",
		"knockout replacement triggers entry scouting")


func _gas_and_discard() -> void:
	# Completed scouting is not replayed when gas suppresses and restores the ability.
	var c = _raw_battle([252, 255], [252, 255])
	c.finish_entrance()
	c.enemy.held_item = "leftovers"
	c.player.ability_id = 119
	c._on_ability_entry(c.player, c.enemy)
	_check(c.scout_events.size() == 1, "baseline Frisk event")
	c.enemy.ability_id = 256
	c._sync_gas()
	_check(c.player.gas_suppressed, "gas suppresses the scout holder")
	c.enemy.ability_id = 0
	c._sync_gas()
	_check(not c.player.gas_suppressed, "gas recovery restores the scout holder")
	_check(c.scout_events.size() == 1 and c.scout_notices.size() == 1,
		"gas toggle does not replay a completed scout")
	# Entering while gas is already active defers until gas leaves, once.
	var g = _raw_battle([252, 255], [252, 255])
	g.finish_entrance()
	g.enemy.held_item = "lifeorb"
	g.enemy.ability_id = 256
	g._sync_gas()
	g.player.ability_id = 119
	g._sync_gas()
	_check(g.player.gas_suppressed, "entry while gas is active is suppressed")
	g._on_ability_entry(g.player, g.enemy)
	_check(g.scout_events.is_empty(), "gas-suppressed entry does not scout yet")
	g.enemy.ability_id = 0
	g._sync_gas()
	_check(g.scout_events.size() == 1 and g.scout_events[0].item_name == "生命宝珠",
		"gas recovery performs the deferred scout once")
	g.enemy.ability_id = 256
	g._sync_gas()
	g.enemy.ability_id = 0
	g._sync_gas()
	_check(g.scout_events.size() == 1, "subsequent gas cycles do not repeat it")
	# Triggerer fainting before gas recovers discards the deferred scout.
	var f = _raw_battle([252, 255], [252, 255])
	f.finish_entrance()
	f.enemy.held_item = "lifeorb"
	f.enemy.ability_id = 256
	f._sync_gas()
	f.player.ability_id = 119
	f._sync_gas()
	f._on_ability_entry(f.player, f.enemy)
	f.player.hp = 0
	f.enemy.ability_id = 0
	f._sync_gas()
	_check(f.scout_events.is_empty(), "fainted triggerer discards the deferred scout")
	# Losing the scout ability before recovery also discards it.
	var lost = _raw_battle([252, 255], [252, 255])
	lost.finish_entrance()
	lost.enemy.held_item = "lifeorb"
	lost.enemy.ability_id = 256
	lost._sync_gas()
	lost.player.ability_id = 119
	lost._sync_gas()
	lost._on_ability_entry(lost.player, lost.enemy)
	lost.player.ability_id = 0
	lost.enemy.ability_id = 0
	lost._sync_gas()
	_check(lost.scout_events.is_empty(), "lost scout ability discards the deferred scout")
	# Active notice is discarded when the triggerer faints or loses the ability.
	var d = _fresh(252, [], 119, "leftovers")
	_check(d.b.current_scout_notice_text() != "", "active notice exists")
	d.f.hp = 0
	d.b.advance(Vector2.ZERO, false, [])
	_check(d.b.current_scout_notice_text() == "" and d.b.scout_notices.is_empty(),
		"fainted triggerer notice is discarded")
	for item: Dictionary in d.b.feedback_texts:
		_check(not bool(item.get("scout", false)), "discarded notice removes its feedback entry")
	var lost_notice = _fresh(252, [], 119, "leftovers")
	lost_notice.f.ability_id = 0
	lost_notice.b.advance(Vector2.ZERO, false, [])
	_check(lost_notice.b.current_scout_notice_text() == "" and lost_notice.b.scout_notices.is_empty(),
		"lost ability discards the queued notice")


func entry_copy_and_transform() -> void:
	# Trace copies Forewarn on entry and scouting uses the copied ability.
	var b = _battle([137, 255], [96, 255], [36, 0], [108, 0])
	_check(b.player.ability_id == 108, "Trace copied Forewarn")
	var player_event := false
	var enemy_event := false
	for ev: Dictionary in b.scout_events:
		if int(ev.get("side", -1)) == 0 and ev.get("kind") == "forewarn" and int(ev.get("ability_id", 0)) == 108:
			player_event = true
		if int(ev.get("side", -1)) == 1 and ev.get("kind") == "forewarn":
			enemy_event = true
	_check(player_event, "Trace-copied Forewarn triggers a scouting event")
	_check(enemy_event, "natural Forewarn on the opposing side also triggers")
	_check(b.current_scout_notice_text() != "", "copied scout produces a prompt")
	# Imposter (Transform on entry) copies Forewarn and its moves, then scouts.
	var imp = _battle([132, 255], [96, 255], [150, 0], [108, 0])
	_check(imp.player.ability_id == 108, "Imposter copied Forewarn")
	var imp_event := false
	for ev: Dictionary in imp.scout_events:
		if int(ev.get("side", -1)) == 0 and ev.get("kind") == "forewarn":
			imp_event = true
	_check(imp_event, "Imposter copied ability performs entry scouting")


func _rng_read_only_and_cleanup() -> void:
	# Scouting never touches the battle combat RNGs.
	var c = _battle([252, 255], [252, 255])
	c.player.ability_id = 107
	c.enemy.moves = _moves([_real("flamethrower")])
	c.enemy.reset_pp()
	var hit_state := int(c.hit_rng.state)
	var cond_state := int(c.condition_rng.state)
	var crit_state := int(c.crit_rng.state)
	c._on_ability_entry(c.player, c.enemy)
	_check(c.hit_rng.state == hit_state and c.condition_rng.state == cond_state
		and c.crit_rng.state == crit_state, "Anticipation leaves combat RNG states unchanged")
	# Forewarn tie uses only scout RNG.
	c.player.ability_id = 108
	c.enemy.moves = _moves([_real("tackle"), _real("tackle")])
	c.enemy.reset_pp()
	hit_state = int(c.hit_rng.state)
	cond_state = int(c.condition_rng.state)
	crit_state = int(c.crit_rng.state)
	c._begin_field_presence(c.player)
	c._on_ability_entry(c.player, c.enemy)
	_check(c.hit_rng.state == hit_state and c.condition_rng.state == cond_state
		and c.crit_rng.state == crit_state, "Forewarn tie leaves combat RNG states unchanged")
	# Frisk leaves all combat RNGs unchanged too.
	c.player.ability_id = 119
	c.enemy.held_item = "leftovers"
	hit_state = int(c.hit_rng.state)
	cond_state = int(c.condition_rng.state)
	crit_state = int(c.crit_rng.state)
	c._begin_field_presence(c.player)
	c._on_ability_entry(c.player, c.enemy)
	_check(c.hit_rng.state == hit_state and c.condition_rng.state == cond_state
		and c.crit_rng.state == crit_state, "Frisk leaves combat RNG states unchanged")
	# Read-only: scouting does not modify moves, PP, items or stages.
	var r = _fresh(252, [_real("hyper_beam"), _real("tackle")], 108, "leftovers")
	var enemy_moves_before: Array = r.t.moves.duplicate(true)
	var enemy_pp_before: Array = r.t.pp_left.duplicate()
	var player_pp_before: Array = r.f.pp_left.duplicate()
	var player_moves_before: Array = r.f.moves.duplicate(true)
	var enemy_item_before: String = r.t.held_item
	var enemy_hp_before: int = r.t.hp
	var enemy_stages_before: Dictionary = r.t.stages.duplicate(true)
	var scout_hp_before: int = r.f.hp
	# Trigger a fresh presence to run all three rules on the same fixture.
	for id: int in [107, 108, 119]:
		r.f.ability_id = id
		r.b._begin_field_presence(r.f)
		r.b._on_ability_entry(r.f, r.t)
	_check(r.t.moves == enemy_moves_before and r.t.pp_left == enemy_pp_before
		and r.f.pp_left == player_pp_before and r.f.moves == player_moves_before,
		"scouting does not modify moves or PP")
	_check(r.t.held_item == enemy_item_before and r.t.hp == enemy_hp_before
		and r.f.hp == scout_hp_before and r.t.stages == enemy_stages_before,
		"scouting does not modify items, HP or stages")
	_check(r.b.scout_events.size() == 3, "three fresh presences produce three scouting events")
	# New battle/rematch starts with clean scouting state.
	var rematch = _raw_battle([252, 255], [252, 255])
	rematch.finish_entrance()
	_check(rematch.scout_events.is_empty() and rematch.scout_notices.is_empty()
		and rematch.current_scout_notice_text() == "" and rematch._pending_scouts.is_empty(),
		"rematch/new battle clears scouting state")
	for item: Dictionary in rematch.feedback_texts:
		_check(not bool(item.get("scout", false)), "new battle has no stale scout feedback")
	# A fresh battle with scouting still works after cleanup.
	var fresh = _raw_battle([354, 255], [252, 255], [119, 0], [], {}, {252: "leftovers"}, 12)
	fresh.finish_entrance()
	_check(fresh.scout_events.size() == 1 and fresh.current_scout_notice_text()
		== "察觉  对方携带吃剩的东西", "scouting works on a fresh battle")

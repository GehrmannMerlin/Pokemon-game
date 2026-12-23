extends SceneTree
## 自由对战携带物一期：真实战斗结算与逐项覆盖。
## 覆盖 18 件属性增威、17 块石板（普通持有者 + 阿尔宙斯制裁光砾）、
## 力量头带 / 博识眼镜 / 达人带 / 文柚果 / 四块天气岩石。
## 广角镜与光之黏土在 tests/held_item_accuracy_screen_test.gd 中覆盖。
## 期望值按已知攻防面板与伤害公式手算，不把空手最终伤害直接乘 1.2。

const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
const HeldItems = preload("res://scripts/playtest/held_items.gd")
const Abilities = preload("res://scripts/playtest/ability_registry.gd")
const Status = preload("res://scripts/playtest/battle_status.gd")
const Weather = preload("res://scenes/playtest/battle_weather.gd")

const ATK_ID := 252
const DEF_ID := 255
const ARCEUS_ID := 493
const KLUTZ := 103

## [id, 中文名, 属性, 分类, 招式物理/特殊, 分组]
const ATTRIBUTE_ITEMS := [
	["silkscarf", "丝绸围巾", "normal", "physical"],
	["charcoal", "木炭", "fire", "special"],
	["mysticwater", "神秘水滴", "water", "physical"],
	["magnet", "磁铁", "electric", "special"],
	["miracleseed", "奇迹种子", "grass", "physical"],
	["nevermeltice", "不融冰", "ice", "special"],
	["blackbelt", "黑带", "fighting", "physical"],
	["poisonbarb", "毒针", "poison", "special"],
	["softsand", "柔软沙子", "ground", "physical"],
	["sharpbeak", "锐利鸟嘴", "flying", "special"],
	["twistedspoon", "弯曲的汤匙", "psychic", "physical"],
	["silverpowder", "银粉", "bug", "special"],
	["hardstone", "硬石头", "rock", "physical"],
	["spelltag", "咒术之符", "ghost", "special"],
	["dragonfang", "龙之牙", "dragon", "physical"],
	["blackglasses", "黑色眼镜", "dark", "special"],
	["metalcoat", "金属膜", "steel", "physical"],
	["fairyfeather", "妖精之羽", "fairy", "special"],
	["flameplate", "火球石板", "fire", "special"],
	["splashplate", "水滴石板", "water", "physical"],
	["zapplate", "雷电石板", "electric", "special"],
	["meadowplate", "碧绿石板", "grass", "physical"],
	["icicleplate", "冰柱石板", "ice", "special"],
	["fistplate", "拳头石板", "fighting", "physical"],
	["toxicplate", "剧毒石板", "poison", "special"],
	["earthplate", "大地石板", "ground", "physical"],
	["skyplate", "蓝天石板", "flying", "special"],
	["mindplate", "神奇石板", "psychic", "physical"],
	["insectplate", "玉虫石板", "bug", "special"],
	["stoneplate", "岩石石板", "rock", "physical"],
	["spookyplate", "妖怪石板", "ghost", "special"],
	["dracoplate", "龙之石板", "dragon", "physical"],
	["dreadplate", "恶颜石板", "dark", "special"],
	["ironplate", "钢铁石板", "steel", "physical"],
	["pixieplate", "妖精石板", "fairy", "special"],
]

const ROCK_ITEMS := [
	["heatrock", "炽热岩石", "sun"],
	["damprock", "潮湿岩石", "rain"],
	["smoothrock", "沙沙岩石", "sand"],
	["icyrock", "冰冷岩石", "snow"],
]

const ORDER_IDS := [
	"silkscarf", "charcoal", "mysticwater", "magnet", "miracleseed", "nevermeltice",
	"blackbelt", "poisonbarb", "softsand", "sharpbeak", "twistedspoon", "silverpowder",
	"hardstone", "spelltag", "dragonfang", "blackglasses", "metalcoat", "fairyfeather",
	"flameplate", "splashplate", "zapplate", "meadowplate", "icicleplate", "fistplate",
	"toxicplate", "earthplate", "skyplate", "mindplate", "insectplate", "stoneplate",
	"spookyplate", "dracoplate", "dreadplate", "ironplate", "pixieplate",
	"muscleband", "wiseglasses", "expertbelt", "widelens", "lightclay",
	"heatrock", "damprock", "smoothrock", "icyrock", "sitrusberry",
]

var b
var f
var t
var ab
var ar
var en
var checks := 0
var fails := 0
var failures: Array[String] = []
var item_status := {}
var last_hit := {}
var last_return := false
var cast_probe_original_move: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		fails += 1
		failures.append(label)
		printerr("FAIL: ", label)
	return ok


func _ensure_item(id: String) -> void:
	if item_status.has(id):
		return
	var info := HeldItems.entry(id)
	var category: String = String(info.get("category", ""))
	var group := "新增23"
	if category == "plate":
		group = "补全17"
	elif category in ["weather", "berry"]:
		group = "保留5"
	item_status[id] = {
		"id": id, "name": String(info.get("name", id)), "group": group,
		"checks": 0, "fails": 0, "ok": true, "skipped": false,
	}


func _item_check(id: String, ok: bool, label: String) -> bool:
	_ensure_item(id)
	var state: Dictionary = item_status[id]
	state.checks = int(state.checks) + 1
	if not ok:
		state.ok = false
		state.fails = int(state.fails) + 1
	_check(ok, "[%s] %s" % [id, label])
	return ok


func _skip_item(id: String, reason: String) -> void:
	_ensure_item(id)
	var state: Dictionary = item_status[id]
	state.skipped = true
	state["skip_reason"] = reason


func _run() -> void:
	b = Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var us: Array[int] = [ATK_ID]
	var them: Array[int] = [DEF_ID]
	b.setup_teams(us, them)
	b.finish_entrance()
	f = b.player
	t = b.enemy
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	cast_probe_original_move = f.moves[0]

	check_fixture_sanity()
	run_attribute_items()
	run_type_item_dual_category()
	run_muscleband()
	run_wiseglasses()
	run_psyshock()
	run_expert_belt()
	run_fixed_damage_and_struggle()
	run_flail_dynamic()
	run_substitute_sturdy_multihit()
	run_recoil_and_residual()
	run_aerial_prompt()
	run_stamina_and_clash()
	run_cooldown_unchanged()
	run_rocks()
	run_berry()
	run_switch_source_and_rematch()
	run_arceus_judgment()

	f.moves[0] = cast_probe_original_move
	_report()

	b.queue_free()
	if ab != null:
		ab.queue_free()
	await create_timer(0.3).timeout
	if not failures.is_empty():
		push_error("held item battle failures: %d" % failures.size())
	quit(0 if failures.is_empty() else 1)


# ---------------------------------------------------------------- fixtures

func fixture(element: String, category: String, power: float, extra := {}) -> Dictionary:
	var move := {
		"name": "测试%s%s" % [element, category], "type": element, "category": category,
		"kind": "melee", "power": power, "accuracy": 0, "always_hits": true, "interrupt": false,
	}
	move.merge(extra, true)
	return move


func real_move(key: String) -> Dictionary:
	var move := Roster.get_move(key).duplicate()
	move["accuracy"] = 0
	move["always_hits"] = true
	return move


## 按项目当前伤害公式手算期望：42 * 威力 * 倍率 * 道具增威 * 攻 / 防 / 50 + 2，
## 再乘本系、克制、0.65、0.6（未破防）、多段权重、道具增伤，最后向下取整。
func calc(move_type: String, category: String, power: float, src, tgt, ipf := 1.0, idf := 1.0,
		pmul := 1.0, segments := 1, reads_physical_defense := false,
		stab_override := -1.0, eff_override := -1.0, screen_half := false) -> int:
	var physical := category == "physical"
	var atk := float(src.panel[1] if physical else src.panel[3])
	var reads_phys := physical or reads_physical_defense
	var def := float(tgt.panel[2] if reads_phys else tgt.panel[4])
	var stab := stab_override if stab_override >= 0.0 else (1.5 if move_type in src.battle_types else 1.0)
	var eff := eff_override if eff_override >= 0.0 else effectiveness(move_type, tgt.battle_types)
	var total_power := power * segments
	var base := floorf(floorf(42.0 * total_power * pmul * ipf * atk / def) / 50.0) + 2.0
	var raw := base * stab * eff * 0.65 * 0.6 * (1.0 / segments)
	if screen_half:
		raw *= 0.5
	raw *= idf
	return maxi(1, floori(raw))


func effectiveness(move_type: String, target_types: Array) -> float:
	var chart: Dictionary = b.TYPES[move_type][1]
	var mult := 1.0
	for element: String in target_types:
		mult *= float(chart.get(element, 1.0))
	return mult


func reset(own_ability := 0, foe_ability := 0) -> void:
	reset_on(b, f, t, own_ability, foe_ability)


func reset_on(battle, src, tgt, own_ability := 0, foe_ability := 0) -> void:
	for who in [src, tgt]:
		for key in who.effects.keys():
			Status.clear(battle, who, key, false)
		who.effects.clear()
		who.pulses.clear()
		who.major = ""
		who.major_age = 0
		who.toxic = 1
		who.control_guard = 0
		who.flinch_guard = 0
		who.fail_left = 0
		who.bind_slow = 0
		who.hp = who.panel[0]
		who.stamina = who.max_stamina
		who.substitute_hp = 0
		who.changed_type = ""
		who.roost_grounded = false
		who.held_item = ""
		who.flash_fire_active = false
		who.unburden_active = false
		who.bond_triggered = false
		who.condition_frames = 0
		who.bad_dreams_clock = 0
		who.item_block_reason = ""
		who.action_move_override = {}
		who.action_slot = -1
		who.pending_cast = {}
		who.windup_left = 0
		who.recovery_left = 0
		who.cooldowns.fill(0)
		who.cooldown_totals.fill(0)
		who.pp_spent.fill(0)
		for stat: String in who.stages:
			who.stages[stat] = 0
	src.ability_id = own_ability
	tgt.ability_id = foe_ability
	battle.weather.clear()
	battle._screens = [{}, {}]
	battle._screen_totals = [{}, {}]
	battle._status_screen_hit = [-1, -1]
	battle._status_screen_direction = [Vector2.RIGHT, Vector2.LEFT]
	battle._pending_stages.clear()
	battle._pending_markers.clear()
	battle._pending_weather.clear()
	battle._pending_transforms.clear()
	battle._pending_fire.clear()
	battle.feedback_texts.clear()
	battle.damage_numbers.clear()
	battle._combos.clear()
	battle._outrage_runs.clear()
	battle.last_notice = ""
	battle.notice_left = 0
	battle.frame_number = 0
	battle.switch_left = 0
	battle._update_effective_speed(src)
	battle._update_effective_speed(tgt)
	last_hit = {}
	last_return = false


func hit_damage(src, tgt, move: Dictionary, opts := {}) -> int:
	var hp_before: int = tgt.hp
	var sub_before: int = tgt.substitute_hp
	var hit := {"source": src, "target": tgt, "move": move, "cast": opts.get("cast", {}), "critical_result": _no_crit()}
	if opts.has("power_multiplier"):
		hit["power_multiplier"] = opts.power_multiplier
	if opts.has("segments"):
		hit["segments"] = opts.segments
	last_hit = hit
	last_return = b._apply_hit(hit, bool(opts.get("target_was_broken", false)), src.hp, bool(opts.get("dodged", false)))
	if sub_before > 0 and tgt.substitute_hp != sub_before:
		return sub_before - tgt.substitute_hp
	return hp_before - tgt.hp


func has_feedback(text_part: String) -> bool:
	for item: Dictionary in b.feedback_texts:
		if String(item.get("text", "")).contains(text_part):
			return true
	return false


# ---------------------------------------------------------------- sanity

func check_fixture_sanity() -> void:
	var ok := _check(f != null and t != null and f.species.id == ATK_ID and t.species.id == DEF_ID,
		"fixture species 252 vs 255 loaded")
	ok = _check(f.panel[1] > 0 and f.panel[2] > 0 and f.panel[3] > 0 and f.panel[4] > 0,
		"fixture panels populated") and ok
	ok = _check(t.panel[2] != t.panel[4], "target physical/special defense differ for psyshock") and ok
	ok = _check("grass" in f.battle_types and t.battle_types == ["fire"], "fixture types") and ok
	if not ok:
		push_error("fixture sanity failed")


# ---------------------------------------------------------------- attribute items

func run_attribute_items() -> void:
	for row: Array in ATTRIBUTE_ITEMS:
		var id: String = row[0]
		var name: String = row[1]
		var element: String = row[2]
		var category: String = row[3]
		var mismatch: String = "normal" if element != "normal" else "fire"
		var move := fixture(element, category, 80.0)
		var other_move := fixture(mismatch, category, 80.0)
		var exp_matched := calc(element, category, 80.0, f, t, 1.2)
		var exp_plain := calc(element, category, 80.0, f, t, 1.0)
		reset()
		var base := hit_damage(f, t, move)
		reset()
		f.held_item = name
		var matched := hit_damage(f, t, move)
		var types_stayed: bool = f.battle_types == ["grass"]
		reset()
		f.held_item = name
		var mismatch_damage := hit_damage(f, t, other_move)
		var exp_mismatch := calc(mismatch, category, 80.0, f, t, 1.0)
		reset(KLUTZ, 0)
		f.held_item = name
		var klutz := hit_damage(f, t, move)
		var ok := true
		ok = _item_check(id, exp_matched != exp_plain, "%s own-type ×1.2 distinguishable from plain (80 power %s)" % [name, category]) and ok
		ok = _item_check(id, base == exp_plain, "%s without item matches hand formula %d (got %d)" % [name, exp_plain, base]) and ok
		ok = _item_check(id, matched == exp_matched, "%s matched %s move applies ×1.20 before floor: expected %d got %d" % [name, element, exp_matched, matched]) and ok
		ok = _item_check(id, mismatch_damage == exp_mismatch, "%s mismatched %s move stays neutral: expected %d got %d" % [name, mismatch, exp_mismatch, mismatch_damage]) and ok
		ok = _item_check(id, klutz == exp_plain, "%s Klutz suppresses boost: expected %d got %d" % [name, exp_plain, klutz]) and ok
		if String(HeldItems.entry(id).get("category", "")) == "plate":
			ok = _item_check(id, types_stayed and f.species.id != ARCEUS_ID, "%s ordinary holder keeps own battle types" % name) and ok
	if failures.is_empty():
		print("attribute matrix: %d items, checks=%d" % [ATTRIBUTE_ITEMS.size(), checks])


func run_type_item_dual_category() -> void:
	# 单件属性道具与石板都应按招式属性、而非物理/特殊分类判定。
	for pair in [["charcoal", "木炭", "fire"], ["flameplate", "火球石板", "fire"]]:
		var id: String = pair[0]
		var name: String = pair[1]
		var element: String = pair[2]
		for category in ["physical", "special"]:
			var move := fixture(element, category, 80.0)
			reset()
			f.held_item = name
			var dmg := hit_damage(f, t, move)
			var exp := calc(element, category, 80.0, f, t, 1.2)
			_item_check(id, dmg == exp, "%s boosts %s move equally: expected %d got %d" % [name, category, exp, dmg])


func run_muscleband() -> void:
	var id := "muscleband"
	var physical := fixture("water", "physical", 80.0)
	var special := fixture("water", "special", 80.0)
	var exp_phys := calc("water", "physical", 80.0, f, t, 1.1)
	var exp_spec := calc("water", "special", 80.0, f, t, 1.1)
	var exp_plain := calc("water", "physical", 80.0, f, t, 1.0)
	var ok := true
	ok = _item_check(id, exp_phys != exp_plain, "×1.1 distinguishable from plain") and ok
	reset()
	f.held_item = "力量头带"
	var dmg := hit_damage(f, t, physical)
	ok = _item_check(id, dmg == exp_phys, "physical move boosted ×1.10 in base damage: expected %d got %d" % [exp_phys, dmg]) and ok
	reset()
	f.held_item = "力量头带"
	var dmg_special := hit_damage(f, t, special)
	ok = _item_check(id, dmg_special == calc("water", "special", 80.0, f, t, 1.0),
		"special move not boosted: expected %d got %d" % [calc("water", "special", 80.0, f, t, 1.0), dmg_special]) and ok
	ok = _item_check(id, exp_spec != exp_plain, "special ×1.1 distinguishable from plain") and ok
	reset(KLUTZ, 0)
	f.held_item = "力量头带"
	var dmg_klutz := hit_damage(f, t, physical)
	ok = _item_check(id, dmg_klutz == exp_plain, "Klutz suppresses Muscle Band: expected %d got %d" % [exp_plain, dmg_klutz]) and ok


func run_wiseglasses() -> void:
	var id := "wiseglasses"
	var physical := fixture("water", "physical", 80.0)
	var special := fixture("water", "special", 80.0)
	var exp_spec := calc("water", "special", 80.0, f, t, 1.1)
	var exp_spec_plain := calc("water", "special", 80.0, f, t, 1.0)
	var exp_phys_plain := calc("water", "physical", 80.0, f, t, 1.0)
	var ok := true
	ok = _item_check(id, exp_spec != exp_spec_plain, "×1.1 distinguishable from plain") and ok
	reset()
	f.held_item = "博识眼镜"
	var dmg := hit_damage(f, t, special)
	ok = _item_check(id, dmg == exp_spec, "special move boosted ×1.10 in base damage: expected %d got %d" % [exp_spec, dmg]) and ok
	reset()
	f.held_item = "博识眼镜"
	var dmg_phys := hit_damage(f, t, physical)
	ok = _item_check(id, dmg_phys == exp_phys_plain, "physical move not boosted: expected %d got %d" % [exp_phys_plain, dmg_phys]) and ok
	reset(KLUTZ, 0)
	f.held_item = "博识眼镜"
	var dmg_klutz := hit_damage(f, t, special)
	ok = _item_check(id, dmg_klutz == exp_spec_plain, "Klutz suppresses Wise Glasses: expected %d got %d" % [exp_spec_plain, dmg_klutz]) and ok


func run_psyshock() -> void:
	var id := "wiseglasses"
	var move := real_move("psyshock")
	var exp_plain := calc("psychic", "special", float(move.power), f, t, 1.0, 1.0, 1.0, 1, true)
	var exp_boosted := calc("psychic", "special", float(move.power), f, t, 1.1, 1.0, 1.0, 1, true)
	var exp_wrong_def := calc("psychic", "special", float(move.power), f, t, 1.1, 1.0, 1.0, 1, false)
	var ok := true
	ok = _item_check(id, "uses_physical_defense" in move and move.uses_physical_defense == true, "real psyshock uses physical defense") and ok
	ok = _item_check(id, exp_boosted != exp_plain, "psyshock ×1.1 distinguishable") and ok
	reset()
	f.held_item = "博识眼镜"
	var dmg := hit_damage(f, t, move)
	ok = _item_check(id, dmg == exp_boosted and dmg != exp_wrong_def,
		"special psyshock with physical defense still gets Wise Glasses: expected %d got %d (special-defense variant %d)" % [exp_boosted, dmg, exp_wrong_def]) and ok
	reset()
	f.held_item = "力量头带"
	var dmg_band := hit_damage(f, t, move)
	ok = _item_check("muscleband", dmg_band == exp_plain,
		"special psyshock not boosted by Muscle Band: expected %d got %d" % [exp_plain, dmg_band]) and ok
	reset(KLUTZ, 0)
	f.held_item = "博识眼镜"
	var dmg_klutz := hit_damage(f, t, move)
	ok = _item_check(id, dmg_klutz == exp_plain, "Klutz suppresses psyshock boost") and ok


func run_expert_belt() -> void:
	var id := "expertbelt"
	var move := fixture("water", "special", 80.0)  # 对火属性 2 倍
	var ok := true
	# 二倍弱点：只一次 ×1.2，位于取整前
	var exp_2x := calc("water", "special", 80.0, f, t, 1.0, 1.2)
	var exp_2x_plain := calc("water", "special", 80.0, f, t, 1.0, 1.0)
	ok = _item_check(id, exp_2x != exp_2x_plain and effectiveness("water", t.battle_types) == 2.0,
		"2x water vs fire distinguishable %d vs %d" % [exp_2x, exp_2x_plain]) and ok
	reset()
	f.held_item = "达人带"
	var dmg := hit_damage(f, t, move)
	ok = _item_check(id, dmg == exp_2x, "2x super effective ×1.20: expected %d got %d" % [exp_2x, dmg]) and ok

	# 四倍弱点：仍只 ×1.2 一次
	var four_x_move := fixture("ice", "special", 80.0)
	var old_types: Array = t.species.types
	t.species = t.species.duplicate(true)
	t.species.types = ["grass", "ground"]
	var eff4 := effectiveness("ice", t.battle_types)
	var exp_4x := calc("ice", "special", 80.0, f, t, 1.0, 1.2)
	var exp_4x_double := calc("ice", "special", 80.0, f, t, 1.0, 1.44)
	ok = _item_check(id, eff4 == 4.0 and exp_4x != exp_4x_double,
		"4x distinguishable %d vs double-boost %d" % [exp_4x, exp_4x_double]) and ok
	reset()
	f.held_item = "达人带"
	var dmg4 := hit_damage(f, t, four_x_move)
	ok = _item_check(id, dmg4 == exp_4x, "4x weakness boosted once only: expected %d got %d" % [exp_4x, dmg4]) and ok
	t.species.types = old_types

	# 中性 1 倍：不增伤
	var neutral_move := fixture("water", "special", 80.0)
	var old_types2: Array = t.species.types
	t.species = t.species.duplicate(true)
	t.species.types = ["water"]
	reset()
	f.held_item = "达人带"
	var dmg_neutral := hit_damage(f, t, neutral_move)
	ok = _item_check(id, dmg_neutral == calc("water", "special", 80.0, f, t, 1.0, 1.0),
		"neutral hit not boosted: expected %d got %d" % [calc("water", "special", 80.0, f, t, 1.0, 1.0), dmg_neutral]) and ok
	t.species.types = old_types2

	# 抵抗 0.5 倍：不增伤
	var resist_move := fixture("fire", "special", 80.0)
	reset()
	f.held_item = "达人带"
	var dmg_resist := hit_damage(f, t, resist_move)
	ok = _item_check(id, effectiveness("fire", t.battle_types) == 0.5 and dmg_resist == calc("fire", "special", 80.0, f, t, 1.0, 1.0),
		"resisted hit not boosted: expected %d got %d" % [calc("fire", "special", 80.0, f, t, 1.0, 1.0), dmg_resist]) and ok

	# 无效：0 伤害且不触发增伤
	var immune_move := fixture("normal", "physical", 80.0)
	reset()
	t.changed_type = "ghost"
	f.held_item = "达人带"
	var immune_damage := hit_damage(f, t, immune_move)
	var immune_label: String = String(b.damage_numbers.back().get("amount", "")) if not b.damage_numbers.is_empty() else ""
	ok = _item_check(id, immune_damage == 0 and last_return == false and immune_label == "无效",
		"immune target takes 0 and does not consume Expert Belt boost (label=%s)" % immune_label) and ok

	# 变化招式：不造成伤害也不套用通用增伤
	var status_move := {"name": "测试变化", "type": "water", "category": "status", "kind": "status",
		"power": 0, "accuracy": 0, "always_hits": true, "ailment": "麻痹", "effect_chance": 100}
	reset()
	f.held_item = "达人带"
	var before: int = t.hp
	b._apply_hit({"source": f, "target": t, "move": status_move, "cast": {}}, false, f.hp)
	ok = _item_check(id, t.hp == before and b._pending_markers.size() == 1,
		"status move deals no damage with Expert Belt and still applies status") and ok

	# Klutz：失效
	reset(KLUTZ, 0)
	f.held_item = "达人带"
	var dmg_klutz := hit_damage(f, t, move)
	ok = _item_check(id, dmg_klutz == exp_2x_plain, "Klutz suppresses Expert Belt: expected %d got %d" % [exp_2x_plain, dmg_klutz]) and ok


func run_fixed_damage_and_struggle() -> void:
	# 固定伤害：镜面反射（超能力特殊，固定）不吃属性/眼镜/达人带增伤
	var mirror := real_move("mirror_coat")
	var ok := true
	var exp_mirror := calc("psychic", "special", float(mirror.power), f, t, 1.0, 1.0)
	reset()
	f.held_item = "弯曲的汤匙"
	var mirror_spoon := hit_damage(f, t, mirror)
	ok = _item_check("twistedspoon", mirror_spoon == exp_mirror,
		"fixed mirror_coat ignores Twisted Spoon: expected %d got %d" % [exp_mirror, mirror_spoon]) and ok
	reset()
	f.held_item = "博识眼镜"
	var mirror_wise := hit_damage(f, t, mirror)
	ok = _item_check("wiseglasses", mirror_wise == exp_mirror, "fixed mirror_coat ignores Wise Glasses") and ok
	reset()
	t.changed_type = "fighting"  # 超能力对格斗 2 倍
	f.held_item = "达人带"
	var mirror_belt := hit_damage(f, t, mirror)
	ok = _item_check("expertbelt", mirror_belt == calc("psychic", "special", float(mirror.power), f, t, 1.0, 1.0)
		and mirror_belt != calc("psychic", "special", float(mirror.power), f, t, 1.0, 1.2),
		"fixed mirror_coat ignores Expert Belt even at 2x: got %d" % mirror_belt) and ok

	# 固定伤害：双倍奉还（格斗物理，固定）不吃黑带 / 达人带
	var counter := real_move("counter")
	reset()
	t.changed_type = "normal"  # 格斗对一般 2 倍
	var exp_counter := calc("fighting", "physical", float(counter.power), f, t, 1.0, 1.0)
	reset()
	t.changed_type = "normal"
	f.held_item = "黑带"
	var counter_belt := hit_damage(f, t, counter)
	ok = _item_check("blackbelt", counter_belt == exp_counter,
		"fixed counter ignores Black Belt: expected %d got %d" % [exp_counter, counter_belt]) and ok
	reset()
	t.changed_type = "normal"
	f.held_item = "达人带"
	var counter_expert := hit_damage(f, t, counter)
	ok = _item_check("expertbelt", counter_expert == exp_counter,
		"fixed counter ignores Expert Belt: expected %d got %d" % [exp_counter, counter_expert]) and ok

	# 固定伤害：黑夜魔影 power 0 不因属性道具改变
	var night := real_move("night_shade")
	reset()
	f.held_item = "咒术之符"
	var night_dmg := hit_damage(f, t, night)
	ok = _item_check("spelltag", night_dmg >= 1 and night_dmg == calc("ghost", "special", 0.0, f, t, 1.0),
		"fixed night_shade power 0 unchanged by Spell Tag: got %d" % night_dmg) and ok

	# 挣扎：不吃属性、物理、特殊、达人带增伤；反伤为最大 HP/4
	var struggle := real_move("struggle")
	var plain_struggle := calc("normal", "physical", float(struggle.power), f, t, 1.0, 1.0, 1.0, 1, false, 1.0, 1.0)
	reset()
	f.held_item = "丝绸围巾"
	var struggle_scarf := hit_damage(f, t, struggle)
	ok = _item_check("silkscarf", struggle_scarf == plain_struggle,
		"Struggle ignores Silk Scarf: expected %d got %d" % [plain_struggle, struggle_scarf]) and ok
	reset()
	f.held_item = "力量头带"
	var struggle_band := hit_damage(f, t, struggle)
	ok = _item_check("muscleband", struggle_band == plain_struggle,
		"Struggle ignores Muscle Band: expected %d got %d" % [plain_struggle, struggle_band]) and ok
	ok = _item_check("expertbelt", int(last_hit.get("recoil_hp", 0)) == maxi(1, roundi(float(f.panel[0]) / 4.0)),
		"Struggle recoil equals max HP/4 (%d)" % int(last_hit.get("recoil_hp", 0))) and ok
	# 合成水属性挣扎对火 2 倍：即使克制也不吃达人带
	var water_struggle := fixture("water", "physical", 50.0, {"struggle": true})
	var exp_ws := calc("water", "physical", 50.0, f, t, 1.0, 1.0, 1.0, 1, false, 1.0, 1.0)
	reset()
	f.held_item = "达人带"
	var ws_dmg := hit_damage(f, t, water_struggle)
	ok = _item_check("expertbelt", ws_dmg == exp_ws,
		"Struggle ignores Expert Belt even when super effective: expected %d got %d" % [exp_ws, ws_dmg]) and ok
	# 黑带对格斗挣扎无效
	var fighting_struggle := fixture("fighting", "physical", 50.0, {"struggle": true})
	var exp_fs := calc("fighting", "physical", 50.0, f, t, 1.0, 1.0, 1.0, 1, false, 1.0, 1.0)
	reset()
	f.held_item = "黑带"
	var fs_dmg := hit_damage(f, t, fighting_struggle)
	ok = _item_check("blackbelt", fs_dmg == exp_fs,
		"Struggle ignores Black Belt: expected %d got %d" % [exp_fs, fs_dmg]) and ok


func run_flail_dynamic() -> void:
	# 动态威力：抓狂按当前 HP 查表得 200 威力，再套属性增威
	var flail := real_move("flail")
	var ok := true
	reset()
	f.held_item = ""
	f.hp = 1
	var base := hit_damage(f, t, flail)
	var exp_base := calc("normal", "physical", 200.0, f, t, 1.0)
	ok = _item_check("silkscarf", base == exp_base,
		"Flail dynamic power 200 at 1 HP matches hand formula %d (got %d)" % [exp_base, base]) and ok
	reset()
	f.held_item = "丝绸围巾"
	f.hp = 1
	var dmg := hit_damage(f, t, flail)
	var exp_boost := calc("normal", "physical", 200.0, f, t, 1.2)
	ok = _item_check("silkscarf", dmg == exp_boost and exp_boost != exp_base,
		"Flail dynamic power receives Silk Scarf ×1.20: expected %d got %d" % [exp_boost, dmg]) and ok
	reset()
	f.held_item = "丝绸围巾"
	f.hp = f.panel[0]
	var full_hp_dmg := hit_damage(f, t, flail)
	ok = _item_check("silkscarf", full_hp_dmg == calc("normal", "physical", 20.0, f, t, 1.2) and calc("normal", "physical", 20.0, f, t, 1.2) != calc("normal", "physical", 0.0, f, t, 1.2),
		"Flail full HP band uses dynamic 20 power, not move.power 0: expected %d got %d" % [calc("normal", "physical", 20.0, f, t, 1.2), full_hp_dmg]) and ok


func run_substitute_sturdy_multihit() -> void:
	# 替身：道具增威作用在替身扣血，本体 HP 不变
	var move := fixture("fire", "special", 80.0)
	var exp_sub := calc("fire", "special", 80.0, f, t, 1.2)
	reset()
	f.held_item = "木炭"
	t.substitute_hp = 5000
	var sub_dmg := hit_damage(f, t, move)
	_check(sub_dmg == exp_sub and t.hp == t.panel[0] and t.substitute_hp == 5000 - exp_sub and last_return == false,
		"substitute absorbs boosted damage %d (expected %d), hp untouched" % [sub_dmg, exp_sub])

	# 结实：满 HP 下被增伤后的致命攻击仍保留 1 HP
	var big := fixture("water", "special", 2000.0)
	reset(0, 5)
	f.held_item = "木炭"
	t.hp = t.panel[0]
	var hp_before: int = t.hp
	var big_dmg := hit_damage(f, t, big)
	_check(t.hp == 1 and hp_before > 1 and last_return, "Sturdy survives boosted lethal hit %d at 1 HP (got %d)" % [big_dmg, t.hp])
	reset(0, 0)
	f.held_item = "木炭"
	hit_damage(f, t, big)
	_check(t.hp == 0, "same lethal hit knocks out without Sturdy")

	# 多段：segments 与权重 1/segments 在道具增威前后按公式结算
	var seg_move := fixture("fire", "special", 80.0)
	var exp_seg := calc("fire", "special", 80.0, f, t, 1.2, 1.0, 1.0, 3)
	var exp_seg_plain := calc("fire", "special", 80.0, f, t, 1.0, 1.0, 1.0, 3)
	reset()
	f.held_item = "木炭"
	var seg_dmg := hit_damage(f, t, seg_move, {"segments": 3})
	_check(seg_dmg == exp_seg and exp_seg != exp_seg_plain,
		"segmented hit with item matches hand formula %d (got %d)" % [exp_seg, seg_dmg])
	# 多段 + 达人带 2 倍
	var water_seg := fixture("water", "special", 80.0)
	reset()
	f.held_item = "达人带"
	var seg_belt := hit_damage(f, t, water_seg, {"segments": 3})
	var exp_water_seg := calc("water", "special", 80.0, f, t, 1.0, 1.2, 1.0, 3)
	_check(seg_belt == exp_water_seg and exp_water_seg != calc("water", "special", 80.0, f, t, 1.0, 1.0, 1.0, 3),
		"segmented 2x hit with Expert Belt matches hand formula %d (got %d)" % [exp_water_seg, seg_belt])


func run_recoil_and_residual() -> void:
	# 反伤：按道具增威后的实际 HP 损失比例结算，不再额外乘增伤
	var recoil_move := fixture("fire", "physical", 80.0, {"recoil_fraction": 0.25})
	var exp_hp_lost := calc("fire", "physical", 80.0, f, t, 1.2)
	var exp_recoil := maxi(1, roundi(float(exp_hp_lost) * 0.25))
	reset()
	f.held_item = "木炭"
	var dmg := hit_damage(f, t, recoil_move)
	var recoil := int(last_hit.get("recoil_hp", 0))
	_check(dmg == exp_hp_lost and recoil == exp_recoil,
		"recoil = 25%% of boosted hp_lost %d -> %d (got %d), no second boost" % [dmg, exp_recoil, recoil])

	# 天气扣血不吃道具增伤：沙暴脉冲与木炭无关
	reset()
	f.held_item = ""
	var sand_plain := Weather.pulse_damage("sand", t.battle_types, t.ability_id, t.panel[0])
	f.held_item = "木炭"
	var sand_item := Weather.pulse_damage("sand", t.battle_types, t.ability_id, t.panel[0])
	_check(sand_plain == sand_item and sand_plain > 0, "sandstorm pulse unaffected by held item")

	# 灼伤持续伤害不吃道具增伤
	reset()
	f.held_item = ""
	b._tick_conditions()  # 清空状态
	t.hp = t.panel[0]
	Status.apply(b, t, "灼伤", f, 600)
	t.hp = t.panel[0] - 1
	var burn_hp: int = t.hp
	Status.pulse(b, t, f, "灼伤")
	var burn_plain: int = burn_hp - t.hp
	Status.clear(b, t, "灼伤", false)
	reset()
	f.held_item = "木炭"
	t.hp = t.panel[0] - 1
	burn_hp = t.hp
	Status.pulse(b, t, f, "灼伤")
	var burn_item: int = burn_hp - t.hp
	_check(burn_plain > 0 and burn_item == burn_plain, "burn residual damage unaffected by held item")


func run_aerial_prompt() -> void:
	var move := fixture("fire", "special", 80.0)
	var ok := true
	reset()
	f.held_item = ""
	hit_damage(f, t, move, {"power_multiplier": 1.5})
	ok = _check(b.last_notice.contains("空中强化 +50%") and not b.last_notice.contains("+80%")
		and has_feedback("空中强化 +50%") and not has_feedback("+80%"),
		"plain aerial bonus prompt shows +50%% only: %s" % b.last_notice) and ok

	reset()
	f.held_item = "木炭"
	var dmg := hit_damage(f, t, move, {"power_multiplier": 1.5})
	var exp := calc("fire", "special", 80.0, f, t, 1.2, 1.0, 1.5)
	ok = _check(dmg == exp, "aerial power × item boost compose in base damage: expected %d got %d" % [exp, dmg]) and ok
	ok = _check(b.last_notice.contains("空中强化 +50%") and not b.last_notice.contains("+80%")
		and has_feedback("空中强化 +50%") and not has_feedback("+80%"),
		"item boost does not inflate aerial prompt: %s" % b.last_notice) and ok

	reset()
	f.held_item = "木炭"
	hit_damage(f, t, move, {})
	ok = _check(not b.last_notice.contains("空中强化") and not has_feedback("空中强化"),
		"held item alone never shows aerial prompt: %s" % b.last_notice) and ok

	# 物理招式同样不出现虚假空中提示
	reset()
	f.held_item = "力量头带"
	hit_damage(f, t, fixture("water", "physical", 80.0), {})
	ok = _check(not b.last_notice.contains("空中强化"), "physical item hit has no aerial prompt") and ok


func run_stamina_and_clash() -> void:
	# 削体：按未乘道具的威力与攻防计算，与道具无关
	var move := fixture("water", "physical", 80.0)  # 对火 2 倍，无本系
	reset()
	f.held_item = ""
	t.stamina = t.max_stamina
	var sta0: float = t.stamina
	hit_damage(f, t, move)
	var spent_plain: float = sta0 - t.stamina
	reset()
	f.held_item = "神秘水滴"
	t.stamina = t.max_stamina
	sta0 = t.stamina
	hit_damage(f, t, move)
	var spent_item: float = sta0 - t.stamina
	var atk := float(f.panel[1])
	var def := float(t.panel[2])
	var expected_spend := 15.0 * (80.0 / 80.0) * (2.0 * atk / (atk + def)) * sqrt(effectiveness("water", t.battle_types))
	_check(spent_plain > 0.0 and is_equal_approx(spent_plain, spent_item)
		and is_equal_approx(spent_plain, expected_spend),
		"stamina break cost unchanged by item: plain=%f item=%f expected=%f" % [spent_plain, spent_item, expected_spend])

	# 对波：_clash_winner 仅读取招式属性/威力/出手帧/速度，道具不改变结果
	var fire_entry := {"move": {"name": "测试火", "type": "fire", "power": 80}, "release_frame": 10, "source_speed": 100}
	var water_entry := {"move": {"name": "测试水", "type": "water", "power": 80}, "release_frame": 12, "source_speed": 90}
	reset()
	f.held_item = ""
	var plain_winner: int = b._clash_winner(fire_entry, water_entry)
	reset()
	f.held_item = "木炭"
	var item_winner: int = b._clash_winner(fire_entry, water_entry)
	_check(plain_winner == 1 and item_winner == plain_winner, "clash winner unchanged by held item (%d vs %d)" % [plain_winner, item_winner])
	# _move_power 结果不被道具改写
	reset()
	f.held_item = "木炭"
	var raw_power: float = b._move_power(f, t, {"name": "测试火", "type": "fire", "power": 80}, f.hp)
	_check(is_equal_approx(raw_power, 80.0), "_move_power stays raw 80 with item (got %f)" % raw_power)


func run_cooldown_unchanged() -> void:
	var plain := _cast_probe("")
	var itemized := _cast_probe("木炭")
	var ok := _check(int(plain.cooldown) > 0 and int(itemized.cooldown) > 0, "cast probe released both runs: %s vs %s" % [str(plain), str(itemized)])
	ok = _check(int(plain.cooldown) == int(itemized.cooldown) and int(plain.recovery) == int(itemized.recovery),
		"cooldown/recovery frames unchanged by Charcoal: %s vs %s" % [str(plain), str(itemized)]) and ok
	ok = _check(bool(plain.projectile) or bool(itemized.projectile), "cast probe observed projectile") and ok


func _cast_probe(item: String) -> Dictionary:
	reset()
	b.hit_rng.seed = 777
	f.moves[0] = Roster.get_move("flamethrower").duplicate()
	f.moves[0].always_hits = true
	f.held_item = item
	f.position = Vector2(160, 480)
	t.position = Vector2(420, 480)
	f.facing = Vector2.RIGHT
	f.cooldowns.fill(0)
	f.cooldown_totals.fill(0)
	f.pp_left[0] = 10
	f.stamina = f.max_stamina
	var cooldown := -1
	var recovery := -1
	var saw_projectile := false
	for i in 240:
		b.advance(Vector2.ZERO, false, [0] if i == 3 else [], Vector2.ZERO)
		if not b.projectiles.is_empty():
			saw_projectile = true
		if cooldown < 0 and f.cooldown_totals[0] > 0:
			cooldown = f.cooldown_totals[0]
			recovery = f.recovery_left
		if cooldown >= 0 and b.projectiles.is_empty() and i > 80:
			break
		if i > 100 and cooldown >= 0:
			break
	return {"cooldown": cooldown, "recovery": recovery, "projectile": saw_projectile}


func run_rocks() -> void:
	for row: Array in ROCK_ITEMS:
		var id: String = row[0]
		var name: String = row[1]
		var kind: String = row[2]
		var other_kind: String = "rain" if kind != "rain" else "sun"
		var ok := true
		# 匹配天气并携带对应岩石：80 秒
		reset()
		f.held_item = name
		b._queue_weather(f, kind)
		b._apply_frame_effects()
		ok = _item_check(id, b.weather.kind == kind and b.weather.expires == 4800,
			"%s extends %s to 80s (expires=%d)" % [name, kind, b.weather.expires]) and ok
		# 天气不匹配：不延长
		reset()
		f.held_item = name
		b._queue_weather(f, other_kind)
		b._apply_frame_effects()
		ok = _item_check(id, b.weather.kind == other_kind and b.weather.expires == 3000,
			"%s does not extend %s (expires=%d)" % [name, other_kind, b.weather.expires]) and ok
		# 笨拙：不延长
		reset(KLUTZ, 0)
		f.held_item = name
		b._queue_weather(f, kind)
		b._apply_frame_effects()
		ok = _item_check(id, b.weather.expires == 3000, "%s suppressed by Klutz (expires=%d)" % [name, b.weather.expires]) and ok


func run_berry() -> void:
	var id := "sitrusberry"
	var ok := true
	var max_hp: int = f.panel[0]
	var heal := maxi(1, floori(max_hp * 0.25))
	# 阈值：HP 恰为一半时消耗并回复最大 HP 的 1/4
	reset()
	f.held_item = "文柚果"
	f.hp = floori(max_hp / 2.0)
	b._tick_conditions()
	ok = _item_check(id, f.held_item == "" and f.hp == mini(max_hp, floori(max_hp / 2.0) + heal),
		"consumed at half HP and heals %d (hp=%d)" % [heal, f.hp]) and ok
	ok = _item_check(id, has_feedback("文柚果 +%d" % heal), "berry feedback shows name and heal amount") and ok
	b._tick_conditions()
	ok = _item_check(id, f.hp == mini(max_hp, floori(max_hp / 2.0) + heal), "berry does not trigger twice") and ok
	# 一半以上不触发
	reset()
	f.held_item = "文柚果"
	f.hp = floori(max_hp / 2.0) + 1
	b._tick_conditions()
	ok = _item_check(id, f.held_item == "文柚果" and f.hp == floori(max_hp / 2.0) + 1,
		"not consumed above half HP") and ok
	# 回复封顶
	reset()
	f.held_item = "文柚果"
	f.hp = 1
	b._tick_conditions()
	ok = _item_check(id, f.held_item == "" and f.hp == 1 + heal and f.hp <= max_hp, "heal capped at max HP") and ok
	reset()
	f.held_item = "文柚果"
	f.hp = 1
	b._tick_conditions()
	ok = _item_check(id, f.hp == 1 + heal, "heal amount fixed by max HP floor from 1 HP") and ok
	# 笨拙：不消耗并标注原因；解除后可用
	reset(KLUTZ, 0)
	f.held_item = "文柚果"
	f.hp = floori(max_hp / 2.0)
	var before_hp: int = f.hp
	b._tick_conditions()
	ok = _item_check(id, f.held_item == "文柚果" and f.hp == before_hp and f.item_block_reason == "笨拙"
		and has_feedback("笨拙  无法食用树果"), "Klutz blocks berry with reason") and ok
	f.ability_id = 0
	b._tick_conditions()
	ok = _item_check(id, f.held_item == "" and f.hp > before_hp and f.item_block_reason == "",
		"berry usable after Klutz ends") and ok
	# 紧张感对手在场：不消耗；对手倒下后可用
	reset(0, 127)
	f.held_item = "文柚果"
	f.hp = floori(max_hp / 2.0)
	before_hp = f.hp
	b._tick_conditions()
	ok = _item_check(id, f.held_item == "文柚果" and f.hp == before_hp and f.item_block_reason == "紧张感"
		and has_feedback("紧张感  无法食用树果"), "Unnerve opponent blocks berry") and ok
	t.hp = 0
	b._tick_conditions()
	ok = _item_check(id, f.held_item == "" and f.hp > before_hp, "berry works when Unnerve opponent fainted") and ok
	# 紧张感持有者自己：可食用
	reset(127, 0)
	f.held_item = "文柚果"
	f.hp = floori(max_hp / 2.0)
	b._tick_conditions()
	ok = _item_check(id, f.held_item == "" and f.hp > floori(max_hp / 2.0), "Unnerve does not block own berry") and ok
	# 回复封锁：不消耗
	reset()
	f.held_item = "文柚果"
	f.hp = floori(max_hp / 2.0)
	f.effects["回复封锁"] = 600
	before_hp = f.hp
	b._tick_conditions()
	ok = _item_check(id, f.held_item == "文柚果" and f.hp == before_hp, "Heal Block prevents berry consumption") and ok
	f.effects.erase("回复封锁")
	b._tick_conditions()
	ok = _item_check(id, f.held_item == "" and f.hp > before_hp, "berry consumed after Heal Block ends") and ok
	# 轻装：消耗后速度翻倍；换人再上场不恢复道具且轻装失效
	reset(84, 0)
	var speed_before: int = f.panel[5]
	f.held_item = "文柚果"
	f.hp = floori(max_hp / 2.0)
	b._tick_conditions()
	ok = _item_check("sitrusberry", f.held_item == "" and f.unburden_active and f.panel[5] == speed_before * 2,
		"Unburden doubles speed after berry (%d -> %d)" % [speed_before, f.panel[5]]) and ok
	ok = _item_check("sitrusberry", f.ability_id == 84, "Unburden fixture ability kept") and ok
	# 重赛/新一场：新战斗实例保留配置菜果，不继承已消耗状态
	reset()
	var nb = Battle.instantiate()
	root.add_child(nb)
	nb.set_physics_process(false)
	var nus: Array[int] = [ATK_ID]
	var nfoes: Array[int] = [DEF_ID]
	var nnone: Array[int] = []
	nb.setup_teams(nus, nfoes, Roster.DEFAULT_NATURE, nnone, nnone, {ATK_ID: "文柚果"})
	nb.finish_entrance()
	var nf = nb.player
	ok = _item_check(id, nf.held_item == "文柚果" and not nf.unburden_active and nf.hp == nf.panel[0],
		"fresh match keeps configured berry without consumed state") and ok
	nf.hp = floori(nf.panel[0] / 2.0)
	nf.ability_id = 84
	nb._tick_conditions()
	ok = _item_check(id, nf.held_item == "" and nf.unburden_active, "berry still consumable in fresh match") and ok
	nb.queue_free()
	reset()


func run_switch_source_and_rematch() -> void:
	# 换人：原弹体按原施法者读取道具；换上的新成员不代替原施法者
	var sb = Battle.instantiate()
	root.add_child(sb)
	sb.set_physics_process(false)
	var us: Array[int] = [ATK_ID, ARCEUS_ID]
	var them: Array[int] = [DEF_ID]
	var sbnone: Array[int] = []
	sb.setup_teams(us, them, Roster.DEFAULT_NATURE, sbnone, sbnone, {ATK_ID: "木炭", ARCEUS_ID: "文柚果"})
	sb.finish_entrance()
	var original = sb.player
	var incoming = sb.player_party[1]
	var foe = sb.enemy
	original.ability_id = 0
	foe.ability_id = 0
	original.held_item = "木炭"
	incoming.held_item = "文柚果"
	original.hp = original.panel[0]
	foe.hp = foe.panel[0]
	# 真正换人：252 下场，493 上场
	sb._switch_party_member(0, 1, Vector2(200, 400))
	var active = sb.player
	_check(active == incoming and active.held_item == "文柚果" and original.held_item == "木炭",
		"switch makes incoming active, original keeps Charcoal")
	# 原施法者的弹体命中：按原持有者（木炭）增威
	var move := fixture("fire", "special", 80.0)
	var dmg_original := 0
	var foe_hp: int = foe.hp
	sb._apply_hit({"source": original, "target": foe, "move": move, "cast": {}, "critical_result": _no_crit()}, false, original.hp)
	dmg_original = foe_hp - foe.hp
	var exp_original := 0
	var atk := float(original.panel[3])
	var def := float(foe.panel[4])
	var base := floorf(floorf(42.0 * 80.0 * 1.2 * atk / def) / 50.0) + 2.0
	var raw := base * (1.5 if "fire" in original.battle_types else 1.0) * effectiveness("fire", foe.battle_types) * 0.65 * 0.6
	exp_original = maxi(1, floori(raw))
	_check(dmg_original == exp_original,
		"projectile from switched-out attacker still uses its own Charcoal: expected %d got %d" % [exp_original, dmg_original])
	_check(dmg_original == exp_original, "switched-out attacker retains its own item for projectile damage")
	# 若误把新上场成员（文柚果、另一只精灵能力值）当作施法者，倍率与攻击值都会不同
	var incoming_atk := float(incoming.panel[3])
	var incoming_base := floorf(floorf(42.0 * 80.0 * incoming_atk / def) / 50.0) + 2.0
	var incoming_expected := maxi(1, floori(incoming_base * (1.5 if "fire" in incoming.battle_types else 1.0) * effectiveness("fire", foe.battle_types) * 0.65 * 0.6))
	_check(dmg_original != incoming_expected, "incoming member is not treated as the original caster")
	sb.queue_free()


func run_arceus_judgment() -> void:
	ab = Battle.instantiate()
	root.add_child(ab)
	ab.set_physics_process(false)
	var us: Array[int] = [ARCEUS_ID]
	var them: Array[int] = [DEF_ID]
	ab.setup_teams(us, them)
	ab.finish_entrance()
	ar = ab.player
	en = ab.enemy
	ab.hit_rng.seed = 99
	var judgment_global := Roster.get_move("judgment")
	var judgment_slot := -1
	for slot in ar.moves.size():
		if ar.moves[slot].get("official_move_id", 0) == 449:
			judgment_slot = slot
			break
	_check(judgment_slot >= 0 and judgment_global.type == "normal", "Arceus fixture has Judgment slot and global template stays Normal")
	if judgment_slot < 0:
		return
	var global_before: String = judgment_global.type
	for row: Array in ATTRIBUTE_ITEMS:
		if String(row[3]) == "null":
			continue
		if not String(row[0]).ends_with("plate"):
			continue
		var id: String = row[0]
		var name: String = row[1]
		var element: String = row[2]
		var ok := true
		# 阿尔宙斯带石板：多属性与制裁光砾属性同步，伤害按属性增威手算
		_arceus_reset(ab, ar, en, 121, 0)
		ar.held_item = name
		var move: Dictionary = ar.equipped_move(judgment_slot)
		var exp := _arceus_expected(ar, en, element, 1.2)
		ok = _item_check(id, move.type == element and ar.battle_types == [element],
			"Arceus + %s: Judgment type %s, battle types %s" % [name, move.type, str(ar.battle_types)]) and ok
		var dmg := _hit_on(ab, ar, en, move)
		ok = _item_check(id, dmg == exp, "Arceus Judgment with %s: expected %d got %d" % [name, exp, dmg]) and ok
		ok = _item_check(id, Roster.get_move("judgment").type == "normal" and global_before == "normal",
			"global Judgment template not mutated by %s" % name) and ok
	# 卸下石板回到一般属性，制裁光砾为一般且无增威
	_arceus_reset(ab, ar, en, 121, 0)
	ar.held_item = ""
	_check(ar.battle_types == ["normal"] and ar.equipped_move(judgment_slot).type == "normal",
		"Arceus without plate returns to Normal Judgment")
	var plain_expected := _arceus_expected(ar, en, "normal", 1.0)
	var plain_dmg := _hit_on(ab, ar, en, ar.equipped_move(judgment_slot))
	_check(plain_dmg == plain_expected, "plate-less Arceus Judgment matches hand formula %d (got %d)" % [plain_expected, plain_dmg])
	# 阿尔宙斯被笨拙压制（测试夹具）：石板失效，仍为一般属性
	_arceus_reset(ab, ar, en, KLUTZ, 0)
	ar.held_item = "火球石板"
	_check(ar.battle_types == ["normal"] and ar.equipped_move(judgment_slot).type == "normal",
		"Klutz suppresses Arceus plate typing")
	var klutz_expected := _arceus_expected(ar, en, "normal", 1.0)
	var klutz_dmg := _hit_on(ab, ar, en, ar.equipped_move(judgment_slot))
	_check(klutz_dmg == klutz_expected, "Klutz Arceus Judgment matches plain formula %d (got %d)" % [klutz_expected, klutz_dmg])


func _arceus_reset(battle, src, tgt, own_ability: int, foe_ability: int) -> void:
	reset_on(battle, src, tgt, own_ability, foe_ability)


func _arceus_expected(src, tgt, element: String, ipf: float) -> int:
	var move_type := element
	var stab := 1.5 if move_type in src.battle_types else 1.0
	var eff := effectiveness(move_type, tgt.battle_types)
	var atk := float(src.panel[3])
	var def := float(tgt.panel[4])
	var base := floorf(floorf(42.0 * 100.0 * ipf * atk / def) / 50.0) + 2.0
	var raw := base * stab * eff * 0.65 * 0.6
	return maxi(1, floori(raw))


func _hit_on(battle, src, tgt, move: Dictionary) -> int:
	var before: int = tgt.hp
	battle._apply_hit({"source": src, "target": tgt, "move": move, "cast": {}, "critical_result": _no_crit()}, false, src.hp)
	return before - tgt.hp


# ---------------------------------------------------------------- report

func _report() -> void:
	print("HELD ITEM BATTLE: checks=%d failures=%d" % [checks, fails])
	var passed := 0
	var failed := 0
	var skipped := 0
	for id: String in ORDER_IDS:
		if not item_status.has(id):
			_skip_item(id, "not exercised in this file")
		var state: Dictionary = item_status[id]
		var label := "SKIP"
		if not bool(state.skipped):
			if bool(state.ok):
				label = "PASS"
				passed += 1
			else:
				label = "FAIL"
				failed += 1
		else:
			skipped += 1
		print("[ITEM][%s] %-12s %-6s %-4s checks=%d fails=%d %s" % [
			label, id, state.name, state.group, int(state.checks), int(state.fails),
			String(state.get("skip_reason", ""))])
	print("HELD ITEM BATTLE ITEMS: pass=%d fail=%d skip=%d total=%d" % [passed, failed, skipped, ORDER_IDS.size()])
	if not failures.is_empty():
		print("FAILURES:")
		for line: String in failures:
			print("  - ", line)


func _no_crit() -> Dictionary:
	return {"eligible": true, "critical": false, "crit_rank": 0, "crit_multiplier": 1.0,
		"crit_blocked": false, "rolled": false, "roll": 0}

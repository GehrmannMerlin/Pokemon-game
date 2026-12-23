extends "res://tests/held_item_phase3_base.gd"
## 批次 A（18）：周期 5、PP 与单次强化 3、其余树果 9、红线 1。

const IDS := [
	"leftovers", "blacksludge", "flameorb", "toxicorb", "stickybarb",
	"leppaberry", "normalgem", "micleberry",
	"figyberry", "wikiberry", "magoberry", "aguavberry", "iapapaberry", "starfberry",
	"enigmaberry", "jabocaberry", "rowapberry", "destinyknot",
]


func _batch_title() -> String:
	return "三期批次A"


func batch_ids() -> Array:
	return IDS


func run_batch() -> void:
	for id: String in IDS:
		visited[id] = true
		var info := HeldItems.entry(id)
		_item_check(id, not info.is_empty() and String(info.get("id", "")) == id, "registered in HeldItems catalog")
		if info.is_empty():
			continue
		match id:
			"leftovers": test_leftovers()
			"blacksludge": test_blacksludge()
			"flameorb": test_orb("flameorb", "flame_orb", "灼伤")
			"toxicorb": test_orb("toxicorb", "toxic_orb", "剧毒")
			"stickybarb": test_stickybarb()
			"leppaberry": test_leppaberry()
			"normalgem": test_normalgem()
			"micleberry": test_micleberry()
			"figyberry", "wikiberry", "magoberry", "aguavberry", "iapapaberry": test_flavor(id, info)
			"starfberry": test_starfberry()
			"enigmaberry": test_enigmaberry()
			"jabocaberry": test_retaliate("jabocaberry", true)
			"rowapberry": test_retaliate("rowapberry", false)
			"destinyknot": test_destinyknot()
		_lifecycle_probe(id, info)


func _tick_n(who, count: int) -> void:
	for i in count:
		b._tick_held_item(who)


func test_leftovers() -> void:
	var id := "leftovers"
	_reset()
	f.held_item = id
	f.panel[0] = 855
	f.hp = 755
	_tick_n(f, 599)
	_item_check(id, f.hp == 755, "no heal at frame 599")
	b._tick_held_item(f)
	_item_check(id, f.hp == 755 + 53, "heals floor(855/16)=53 at frame 600 (hp=%d)" % f.hp)
	_item_check(id, f.held_item == id, "not consumed by periodic heal")
	# 满血跳过，不积攒次数
	_reset()
	f.held_item = id
	f.panel[0] = 855
	f.hp = 855
	_tick_n(f, 600)
	_item_check(id, f.hp == 855 and f.item_clock == 0, "full HP skips heal and keeps no stored charges")
	# 换下续算：420 帧换下，再上 180 帧结算一次
	_reset()
	f.held_item = id
	f.panel[0] = 855
	f.hp = 755
	_tick_n(f, 420)
	b._switch_party_member(0, 1, Vector2(160, 480))
	b._switch_party_member(0, 0, Vector2(160, 480))
	_item_check(id, f.item_clock == 420, "item clock continues on same holder after switching out and back")
	_tick_n(f, 180)
	_item_check(id, f.hp == 755 + 53, "second stint settles at frame 600 total (hp=%d)" % f.hp)


func test_blacksludge() -> void:
	var id := "blacksludge"
	_reset()
	_set_species_id_with_types(f, DEF_ID, ["poison"])
	f.held_item = id
	f.panel[0] = 855
	f.hp = 755
	_tick_n(f, 600)
	_item_check(id, f.hp == 755 + 53, "poison holder heals floor(855/16)=53")
	_reset()
	f.held_item = id
	f.panel[0] = 855
	f.hp = 755
	_tick_n(f, 600)
	_item_check(id, f.hp == 755 - 106, "non-poison holder loses floor(855/8)=106 (hp=%d)" % f.hp)
	# 周期前变更属性按新属性结算
	_reset()
	f.held_item = id
	f.panel[0] = 855
	f.hp = 755
	_tick_n(f, 300)
	f.species.types = ["poison"]
	f.changed_type = ""
	_tick_n(f, 300)
	_item_check(id, f.hp == 755 + 53, "type change before the tick uses the new actual type")


func test_orb(id: String, effect: String, status_key: String) -> void:
	_reset()
	f.held_item = id
	_tick_n(f, 179)
	_item_check(id, f.major == "", "no status attempt at frame 179")
	b._tick_held_item(f)
	_item_check(id, f.major == status_key and f.held_item == id, "first in-battle attempt at frame 180 applies %s" % status_key)
	# 已有主要异常不覆盖
	_reset()
	f.held_item = id
	f.major = "麻痹"
	f.effects["麻痹"] = 600
	_tick_n(f, 180)
	_item_check(id, f.major == "麻痹" and f.held_item == id, "does not overwrite an existing major status")
	# 免疫时不覆盖，解除免疫后 600 帧重试
	_reset()
	_set_species_id_with_types(f, DEF_ID, ["fire" if id == "flameorb" else "steel"])
	f.held_item = id
	_tick_n(f, 180)
	_item_check(id, f.major == "" and f.held_item == id, "type immunity blocks the status without consuming")
	f.species.types = ["normal"]
	_tick_n(f, 599)
	_item_check(id, f.major == "", "retry only after the full 600 frame interval")
	b._tick_held_item(f)
	_item_check(id, f.major == status_key, "retry at +600 frames applies %s" % status_key)
	if id == "toxicorb":
		# 下一周期不重置毒伤层数
		_reset()
		f.held_item = id
		_tick_n(f, 180)
		f.toxic = 3
		_tick_n(f, 600)
		_item_check(id, f.toxic == 3 and f.major == "剧毒", "periodic retry does not reset toxic escalation")
		var hp_before: int = f.hp
		Status.clear(b, f, "剧毒", false)
		Status.apply(b, f, "剧毒", t)
		_item_check(id, f.toxic == 1 and f.major == "剧毒", "fresh application resets toxic counter (hp %d -> %d)" % [hp_before, f.hp])
	else:
		# 灼伤对火属性免疫；已有异常时不覆盖已测
		_reset()
		f.held_item = id
		f.major = "灼伤"
		f.effects["灼伤"] = 600
		_tick_n(f, 180)
		_item_check(id, f.major == "灼伤", "keeps existing burn")


func test_stickybarb() -> void:
	var id := "stickybarb"
	_reset()
	f.held_item = id
	f.panel[0] = 855
	f.hp = 755
	_tick_n(f, 600)
	_item_check(id, f.hp == 755 - 106 and f.held_item == id, "tick loses floor(855/8)=106")
	# 空手接触者转入，原持有者失去并刷新轻装；转移后新持有者 600 帧再扣
	_reset()
	t.held_item = id
	f.held_item = ""
	t.ability_id = 84
	var contact_move := _move("normal", "physical", 40, {"contact": true})
	var hit := _hit(f, t, contact_move)
	_item_check(id, t.held_item == "" and f.held_item == "附着针" and not hit.is_empty(),
		"bare-handed real contact transfers the Sticky Barb")
	_item_check(id, t.unburden_active, "original holder gets Unburden after losing the item")
	f.panel[0] = 855
	f.hp = 755
	_tick_n(f, 600)
	_item_check(id, f.hp == 755 - 106, "new holder settles after 600 frames from zero")
	# 有道具、远程、部位护具均不转移
	_reset()
	t.held_item = id
	f.held_item = "leftovers"
	_hit(f, t, contact_move)
	_item_check(id, t.held_item == id and f.held_item == "leftovers", "attacker holding any item does not take it")
	_reset()
	t.held_item = id
	f.held_item = ""
	var ranged_move := _move("normal", "physical", 40, {"contact": false, "kind": "projectile"})
	_hit(f, t, ranged_move)
	_item_check(id, t.held_item == id and f.held_item == "", "non-contact move does not transfer")
	_reset()
	t.held_item = id
	f.held_item = "protectivepads"
	_hit(f, t, contact_move)
	_item_check(id, t.held_item == id and f.held_item == "protectivepads", "Protective Pads prevents contact transfer")
	# 每次施放最多一次
	_reset()
	t.held_item = id
	f.held_item = ""
	var cast := {}
	_hit_with_cast(f, t, contact_move, cast)
	var took_first: bool = f.held_item != ""
	f.held_item = ""
	t.held_item = id
	_hit_with_cast(f, t, contact_move, cast)
	_item_check(id, took_first and f.held_item == "" and t.held_item == id, "at most one transfer per cast")


func test_leppaberry() -> void:
	var id := "leppaberry"
	_reset()
	f.held_item = id
	_equip(f, "agility", 0)
	f.pp_left[0] = 1
	for slot in range(1, f.pp_left.size()):
		f.pp_left[slot] = 0
	f.cooldowns[0] = 0
	var result := _drive_cast(0, 160)
	_item_check(id, bool(result.released) and f.held_item == "" and f.pp_left[0] == 10,
		"last PP depleted then Leppa restores 10 up to max (pp=%d, held=%s)" % [f.pp_left[0], f.held_item])
	_item_check(id, int(result.cooldown) > 0 and int(f.cooldown_totals[0]) > 0, "PP restore does not refresh the cooldown")
	_item_check(id, not f.needs_struggle(), "restored PP is checked before Struggle")
	# 不超上限
	_reset()
	f.held_item = id
	_equip(f, "agility", 0)
	f.pp_max[0] = 5
	f.pp_left[0] = 1
	var r2 := _drive_cast(0, 160)
	_item_check(id, bool(r2.released) and f.held_item == "" and f.pp_left[0] == 5, "restore is capped at move max PP")
	# 未归零不消耗；多槽归零按槽序，优先本次槽
	_reset()
	f.held_item = id
	_equip(f, "agility", 0)
	f.pp_left[0] = 3
	var r3 := _drive_cast(0, 160)
	_item_check(id, bool(r3.released) and f.pp_left[0] == 2 and f.held_item == id, "does not consume when no slot reaches zero")
	_reset()
	f.held_item = id
	_equip(f, "agility", 0)
	f.pp_left[0] = 1
	f.pp_left[1] = 0
	var r4 := _drive_cast(0, 160)
	_item_check(id, bool(r4.released) and f.held_item == "" and f.pp_left[0] == 10 and f.pp_left[1] == 0,
		"prefers the slot that just reached zero over an earlier empty slot")


func test_normalgem() -> void:
	var id := "normalgem"
	_reset()
	t.panel[0] = 2000
	t.hp = 2000
	var move := _move("normal", "physical", 80)
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var baseline: int = int(_hit(f, t, move)["hp_loss"])
	_reset()
	f.held_item = id
	t.panel[0] = 2000
	t.hp = 2000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var boosted := _hit(f, t, move)
	_item_check(id, f.held_item == "" and int(boosted.hp_loss) > baseline and bool(boosted.cast.get("normal_gem", false)),
		"first qualifying Normal hit consumes and boosts (%d -> %d)" % [baseline, boosted.hp_loss])
	var event_found := false
	for ev: Dictionary in b.held_item_event_log:
		if ev.get("cause", "") == "normal_gem_boost":
			event_found = true
	_item_check(id, event_found, "normal gem boost event is recorded")
	# 同次施放后续段继承
	_reset()
	f.held_item = id
	t.panel[0] = 5000
	t.hp = 5000
	var cast := {}
	var h1 := _hit_with_cast(f, t, move, cast)
	var h2 := _hit_with_cast(f, t, move, cast)
	_item_check(id, f.held_item == "" and int(h2.hp_loss) == int(h1.hp_loss) and int(h2.hp_loss) > baseline,
		"later hits in the same cast keep the gem multiplier")
	# 属性免疫不消耗
	_reset()
	_set_species_id_with_types(t, DEF_ID, ["ghost"])
	f.held_item = id
	var immune := _hit(f, t, move)
	_item_check(id, f.held_item == id and int(immune.hp_loss) == 0, "type immunity does not consume")
	# 闪避不消耗
	_reset()
	f.held_item = id
	var shaky := _move("normal", "physical", 80, {"always_hits": false, "accuracy": 50})
	b.hit_rng.seed = _seed_for_accuracy_roll(100)
	var miss := _hit(f, t, shaky)
	_item_check(id, f.held_item == id and int(miss.hp_loss) == 0, "miss does not consume")
	# 变化技不消耗
	_reset()
	f.held_item = id
	var status_hit := {"source": f, "target": t, "move": _move("normal", "status", 0), "cast": {}, "critical_result": _no_crit()}
	b._apply_hit(status_hit, false, f.hp)
	_item_check(id, f.held_item == id, "status move does not consume")


func test_micleberry() -> void:
	var id := "micleberry"
	_reset()
	f.held_item = id
	f.hp = floori(float(f.panel[0]) * 0.25) + 1
	_tick_n(f, 1)
	_item_check(id, f.held_item == id and not f.micle_ready, "above quarter HP does not ready Micle")
	f.hp = floori(float(f.panel[0]) * 0.25)
	_tick_n(f, 1)
	_item_check(id, f.held_item == "" and f.micle_ready, "quarter HP consumes and grants one pending use")
	# 70% -> 84%：种子固定掷出 75，无奇秘果失败，有则命中
	_reset()
	f.micle_ready = true
	var move := _move("normal", "special", 80, {"always_hits": false, "accuracy": 70})
	var hit := {"source": f, "target": t, "move": move, "cast": {}}
	b.hit_rng.seed = _seed_for_accuracy_roll(75)
	var ok: bool = bool(b._passes_accuracy(hit))
	_item_check(id, ok and bool(hit.cast.get("micle_used", false)) and not f.micle_ready,
		"roll 75 passes 84% boosted threshold and consumes the pending effect")
	# 失败也用掉
	_reset()
	f.micle_ready = true
	hit = {"source": f, "target": t, "move": move, "cast": {}}
	b.hit_rng.seed = _seed_for_accuracy_roll(100)
	var failed: bool = bool(b._passes_accuracy(hit))
	_item_check(id, not failed and bool(hit.cast.get("micle_used", false)) and not f.micle_ready,
		"failed boosted roll still consumes the effect")
	# 必中与纯强化保留
	_reset()
	f.micle_ready = true
	var sure := _move("normal", "special", 80, {"always_hits": true})
	hit = {"source": f, "target": t, "move": sure, "cast": {}}
	var sure_ok: bool = bool(b._passes_accuracy(hit))
	_item_check(id, sure_ok and f.micle_ready and not hit.cast.has("micle_used"), "always-hit move keeps Micle pending")
	var buff := _move("normal", "status", 0, {"always_hits": true})
	hit = {"source": f, "target": t, "move": buff, "cast": {}}
	b._passes_accuracy(hit)
	_item_check(id, f.micle_ready, "status/self move keeps Micle pending")
	# 整次施放共用：同一 cast 第二段不再触发、不二次加成
	_reset()
	f.micle_ready = true
	cast_reset_shared()


func cast_reset_shared() -> void:
	var move := _move("normal", "special", 80, {"always_hits": false, "accuracy": 70})
	var cast := {}
	var shared := _move("normal", "special", 80, {"always_hits": false, "accuracy": 70, "multi_accuracy": false})
	var h1 := {"source": f, "target": t, "move": shared, "cast": cast}
	b.hit_rng.seed = _seed_for_accuracy_roll(75)
	var first: bool = bool(b._passes_accuracy(h1))
	var h2 := {"source": f, "target": t, "move": shared, "cast": cast}
	var second: bool = bool(b._passes_accuracy(h2))
	_item_check("micleberry", first and second and cast.get("micle_used", false) and not f.micle_ready and bool(h2.get("accuracy_cache_read", false)),
		"one cast shares a single Micle boost and cached accuracy")
	# 换下清除
	_reset()
	f.micle_ready = true
	f.held_item = ""
	b._switch_party_member(0, 1, Vector2(160, 480))
	_item_check("micleberry", not b.player_party[0].micle_ready, "switching out clears pending Micle")


func test_flavor(id: String, info: Dictionary) -> void:
	var params: Dictionary = info.get("params", {})
	var lowered := String({"figyberry":"attack", "wikiberry":"special_attack", "magoberry":"speed",
		"aguavberry":"special_defense", "iapapaberry":"defense"}[id])
	_item_check(id, params.get("lowered_stat") == lowered, "flavor matches original nature penalty " + lowered)
	var stat_order := ["attack", "defense", "special_attack", "special_defense", "speed"]
	var idx := stat_order.find(lowered)
	var matching_nature: StringName = &""
	var other_nature: StringName = &""
	for key: StringName in Training.NATURES:
		var nature: Array = Training.NATURES[key]
		if int(nature[1]) == int(nature[2]):
			continue
		if int(nature[2]) == idx + 1:
			matching_nature = key
		else:
			other_nature = key
	var neutral_nature := Training.DEFAULT_NATURE
	_item_check(id, not String(matching_nature).is_empty() and not String(other_nature).is_empty(),
		"nature tables provide disagreeing and neutral flavours for %s" % lowered)
	# 中性性格：只回复
	_reset()
	f.battle_nature = neutral_nature
	f.held_item = id
	f.hp = floori(float(f.panel[0]) * 0.25)
	var max_hp: int = f.panel[0]
	_tick_n(f, 1)
	var expected_heal := maxi(1, floori(float(max_hp) / 3.0))
	_item_check(id, f.held_item == "" and f.hp == mini(max_hp, floori(max_hp * 0.25) + expected_heal) and not f.effects.has("混乱"),
		"neutral nature heals 1/3 max HP without confusion")
	_reset()
	f.battle_nature = neutral_nature
	f.held_item = id
	f.panel[0] = 600
	f.hp = 150
	_tick_n(f, 2)
	_item_check(id, f.hp == 350 and f.held_item == "", "600 HP: 150 + 200 once, actual=%d" % f.hp)
	# 匹配厌味性格：先回复后混乱
	_reset()
	f.battle_nature = matching_nature
	f.held_item = id
	f.hp = floori(float(f.panel[0]) * 0.25)
	_tick_n(f, 1)
	_item_check(id, f.held_item == "" and f.hp > floori(float(max_hp) * 0.25) and f.effects.has("混乱"),
		"matching lowered-stat nature confuses after healing (%s)" % String(matching_nature))
	# 不相符性格不混乱
	_reset()
	f.battle_nature = other_nature
	f.held_item = id
	f.hp = floori(float(f.panel[0]) * 0.25)
	_tick_n(f, 1)
	_item_check(id, f.held_item == "" and not f.effects.has("混乱"), "other nature heals without confusion")
	# 阈值上方不触发；恰为 1/4 触发
	_reset()
	f.battle_nature = neutral_nature
	f.held_item = id
	f.hp = floori(float(f.panel[0]) * 0.25) + 1
	_tick_n(f, 1)
	_item_check(id, f.held_item == id, "does not trigger above quarter HP")
	# 贪吃鬼半血
	_reset(GLUTTONY)
	f.battle_nature = neutral_nature
	f.held_item = id
	f.hp = floori(float(f.panel[0]) * 0.5)
	_tick_n(f, 1)
	_item_check(id, f.held_item == "" and f.hp > floori(float(f.panel[0]) * 0.5), "Gluttony triggers at half HP")
	# 回复封锁
	_reset()
	f.held_item = id
	f.hp = floori(float(f.panel[0]) * 0.25)
	f.effects["回复封锁"] = 600
	_tick_n(f, 1)
	_item_check(id, f.held_item == id and f.item_block_reason == "回复封锁", "Heal Block prevents consumption")
	f.effects.erase("回复封锁")
	_tick_n(f, 1)
	_item_check(id, f.held_item == "", "consumes after Heal Block ends")
	# 混乱免疫
	_reset(20)
	f.ability_id = 20
	f.battle_nature = matching_nature
	f.held_item = id
	f.hp = floori(float(f.panel[0]) * 0.25)
	_tick_n(f, 1)
	_item_check(id, f.held_item == "" and not f.effects.has("混乱") and f.hp > floori(float(f.panel[0]) * 0.25),
		"Own Tempo immunity blocks the confusion after healing")


func test_starfberry() -> void:
	var id := "starfberry"
	_reset()
	f.held_item = id
	for stat: String in f.stages:
		f.stages[stat] = Fighter_STAGE_LIMIT()
	f.stages["speed"] = 4
	f.hp = floori(float(f.panel[0]) * 0.25)
	_tick_n(f, 1)
	b._apply_frame_effects()
	_item_check(id, f.held_item == "" and int(f.stages["speed"]) == Fighter_STAGE_LIMIT(),
		"only speed below cap gets picked and is clamped to +6")
	# 全满不消耗
	_reset()
	f.held_item = id
	for stat: String in f.stages:
		f.stages[stat] = Fighter_STAGE_LIMIT()
	f.hp = floori(float(f.panel[0]) * 0.25)
	_tick_n(f, 1)
	_item_check(id, f.held_item == id and f.hp == floori(float(f.panel[0]) * 0.25), "all stats capped does not consume")
	# +5 只升到 +6
	_reset()
	f.held_item = id
	for stat: String in f.stages:
		f.stages[stat] = Fighter_STAGE_LIMIT()
	f.stages["defense"] = 5
	f.stages["attack"] = 4
	f.hp = floori(float(f.panel[0]) * 0.25)
	b.condition_rng.seed = 7
	_tick_n(f, 1)
	b._apply_frame_effects()
	_item_check(id, (int(f.stages["attack"]) == 6 and int(f.stages["defense"]) == 5)
		or (int(f.stages["attack"]) == 4 and int(f.stages["defense"]) == 6),
		"random pick among uncapped stats applies up to +2 with stage clamp (%d,%d)" % [int(f.stages["attack"]), int(f.stages["defense"])])
	# 速度变化即时联动
	_reset()
	f.held_item = id
	b._update_effective_speed(f)
	var before_speed: int = f.panel[5]
	for stat: String in f.stages:
		f.stages[stat] = Fighter_STAGE_LIMIT()
	f.stages["speed"] = 0
	f.hp = floori(float(f.panel[0]) * 0.25)
	# 只留速度可升：把其它项从候选排除（先满），速度 0 会被随机到 -> 直接设四项满+速度 0 检查上升后 panel[5]
	for stat: String in ["attack", "defense", "special_attack", "special_defense"]:
		f.stages[stat] = Fighter_STAGE_LIMIT()
	b.condition_rng.seed = 99
	_tick_n(f, 1)
	b._apply_frame_effects()
	_item_check(id, int(f.stages["speed"]) == 2 and f.panel[5] > before_speed,
		"speed boost is applied and refreshes effective speed (%d -> %d)" % [before_speed, f.panel[5]])
	# 不足 1/4
	_reset()
	f.held_item = id
	f.hp = floori(float(f.panel[0]) * 0.25) + 1
	_tick_n(f, 1)
	_item_check(id, f.held_item == id, "above quarter HP does not consume")


func Fighter_STAGE_LIMIT() -> int:
	return 6


func test_enigmaberry() -> void:
	var id := "enigmaberry"
	_reset()
	_set_species_id_with_types(t, DEF_ID, ["fire"])
	t.panel[0] = 800
	t.hp = 300
	f.panel[0] = 1200
	f.hp = 1200
	var probe_move := _move("water", "special", 80)
	b.condition_rng.seed = 2024
	b.hit_rng.seed = 2024
	var probe := _hit(f, t, probe_move)
	var expected_loss: int = int(probe.hp_loss)
	_reset()
	_set_species_id_with_types(t, DEF_ID, ["fire"])
	t.panel[0] = 800
	t.hp = 300
	f.panel[0] = 1200
	f.hp = 1200
	t.held_item = id
	b.condition_rng.seed = 2024
	b.hit_rng.seed = 2024
	var hit := _hit(f, t, probe_move)
	var heal := floori(800.0 * 0.25)
	_item_check(id, expected_loss > 0 and expected_loss < 300 and t.held_item == "" and t.hp == 300 - expected_loss + heal,
		"super-effective body hit survives and heals 1/4 max HP (hp=%d loss=%d heal=%d)" % [t.hp, expected_loss, heal])
	# 非效果绝佳不触发
	_reset()
	_set_species_id_with_types(t, DEF_ID, ["fire"])
	t.held_item = id
	_hit(f, t, _move("normal", "physical", 60))
	_item_check(id, t.held_item == id, "neutral hit does not consume")
	# 替身承受不触发
	_reset()
	_set_species_id_with_types(t, DEF_ID, ["fire"])
	t.held_item = id
	t.substitute_hp = 400
	_hit(f, t, _move("water", "special", 80))
	_item_check(id, t.held_item == id and t.substitute_hp < 400, "substitute hit consumes neither berry nor holder")
	# 倒下不能救回
	_reset()
	_set_species_id_with_types(t, DEF_ID, ["fire"])
	t.held_item = id
	t.hp = 1
	_hit(f, t, _move("water", "special", 200))
	_item_check(id, t.held_item == id and t.hp <= 0, "fainted holder does not heal or consume")
	# 回复封锁不消耗
	_reset()
	_set_species_id_with_types(t, DEF_ID, ["fire"])
	t.held_item = id
	t.hp = 300
	t.effects["回复封锁"] = 600
	_hit(f, t, _move("water", "special", 80))
	_item_check(id, t.held_item == id and t.hp < 300, "Heal Block leaves berry unconsumed")


func test_retaliate(id: String, physical: bool) -> void:
	_reset()
	t.held_item = id
	f.panel[0] = 600
	f.hp = 600
	var element := "water"
	var move := _move(element, "physical" if physical else "special", 60, {"kind": "projectile", "contact": false})
	if not physical:
		move["uses_physical_defense"] = true
	t.hp = 2000
	f.hp = 600
	var hit := _hit(f, t, move)
	_item_check(id, t.held_item == "" and f.hp == 600 - 75,
		"qualifying hit consumes berry and deals floor(600/8)=75 (attacker hp=%d)" % f.hp)
	# 错误分类不触发
	_reset()
	t.held_item = id
	var wrong := _move("water", "special" if physical else "physical", 60)
	_hit(f, t, wrong)
	_item_check(id, t.held_item == id, "other damage category does not trigger")
	# 多段仅一次
	_reset()
	t.held_item = id
	t.hp = 3000
	f.panel[0] = 600
	f.hp = 600
	var cast := {}
	_hit_with_cast(f, t, move, cast)
	_hit_with_cast(f, t, move, cast)
	_item_check(id, f.hp == 600 - 75, "multi-hit cast triggers only once")
	# 魔法防守免反伤
	_reset(MAGIC_GUARD)
	t.held_item = id
	f.panel[0] = 600
	f.hp = 600
	_hit(f, t, move)
	_item_check(id, t.held_item == "" and f.hp == 600, "Magic Guard prevents retaliate recoil")


func test_destinyknot() -> void:
	var id := "destinyknot"
	_reset()
	f.battle_gender = "female"
	t.battle_gender = "male"
	f.held_item = id
	var applied := Status.apply(b, f, "着迷", t)
	_item_check(id, applied and f.effects.has("着迷") and t.effects.has("着迷") and f.held_item == id,
		"infatuated holder reflects infatuation to the source and keeps its own")
	var reflects := 0
	for ev: Dictionary in b.held_item_event_log:
		if ev.get("cause", "") == "destiny_knot_reflect":
			reflects += 1
	_item_check(id, reflects == 1, "single reflection event recorded")
	# 双方均持有时最多反射一次
	_reset()
	f.battle_gender = "female"
	t.battle_gender = "male"
	f.held_item = id
	t.held_item = id
	Status.apply(b, f, "着迷", t)
	var reflect_count := 0
	for ev: Dictionary in b.held_item_event_log:
		if ev.get("cause", "") == "destiny_knot_reflect":
			reflect_count += 1
	_item_check(id, reflect_count == 1 and t.effects.has("着迷"), "both holding Destiny Knot reflects at most once")
	# 同性不反射
	_reset()
	f.battle_gender = "male"
	t.battle_gender = "male"
	f.held_item = id
	var same := Status.apply(b, f, "着迷", t)
	_item_check(id, not same and not f.effects.has("着迷") and not t.effects.has("着迷"), "same gender does not infatuate or reflect")
	# 无性别不反射
	_reset()
	f.battle_gender = ""
	t.battle_gender = "male"
	f.held_item = id
	Status.apply(b, f, "着迷", t)
	_item_check(id, not t.effects.has("着迷"), "genderless holder does not reflect")
	# 特性免疫着迷
	_reset(12)
	f.battle_gender = "female"
	t.battle_gender = "male"
	f.held_item = id
	var immune := Status.apply(b, f, "着迷", t)
	_item_check(id, not immune and not t.effects.has("着迷"), "Oblivious blocks infatuation and reflection")
	# 笨拙压制
	_reset(KLUTZ)
	f.battle_gender = "female"
	t.battle_gender = "male"
	f.held_item = id
	Status.apply(b, f, "着迷", t)
	_item_check(id, f.effects.has("着迷") and not t.effects.has("着迷"), "Klutz suppresses Destiny Knot reflection")
	# 任一离场解除；原着迷保留直到离场
	_reset()
	f.battle_gender = "female"
	t.battle_gender = "male"
	f.held_item = id
	Status.apply(b, f, "着迷", t)
	Status.apply(b, f, "着迷", t)
	_item_check(id, f.effects.has("着迷") and t.effects.has("着迷") and not Status.apply(b, f, "着迷", t),
		"cannot stack the same infatuation twice")
	b._switch_party_member(0, 1, Vector2(160, 480))
	_item_check(id, not t.effects.has("着迷") and not b.player_party[0].effects.has("着迷"),
		"switch out clears the reflected infatuation from the opponent")

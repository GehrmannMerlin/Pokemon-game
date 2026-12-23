extends SceneTree
## 自由对战携带物一期：广角镜（命中）与光之黏土（三种屏障）。
## 命中阈值用固定随机种子逐值验证，屏障走真实 _release_status / advance / 劈瓦 / 换人 / 重赛路径。

const Battle = preload("res://scenes/playtest/battle.tscn")
const Main = preload("res://scenes/playtest/main.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
const HeldItems = preload("res://scripts/playtest/held_items.gd")
const Abilities = preload("res://scripts/playtest/ability_registry.gd")
const Status = preload("res://scripts/playtest/battle_status.gd")

const ATK_ID := 252
const DEF_ID := 255
const ARCEUS_ID := 493
const KLUTZ := 103
const WALLS := ["反射壁", "光墙", "极光幕"]

var b
var f
var t
var checks := 0
var fails := 0
var failures: Array[String] = []
var seed_cache := {}
var item_status := {}


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		fails += 1
		failures.append(label)
		printerr("FAIL: ", label)
	return ok


func _item_check(id: String, ok: bool, label: String) -> bool:
	if not item_status.has(id):
		var info := HeldItems.entry(id)
		item_status[id] = {"name": String(info.get("name", id)), "checks": 0, "fails": 0, "ok": true}
	var state: Dictionary = item_status[id]
	state.checks = int(state.checks) + 1
	if not ok:
		state.ok = false
		state.fails = int(state.fails) + 1
	_check(ok, "[%s] %s" % [id, label])
	return ok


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
	run_accuracy()
	run_dodge()
	run_screens()
	run_screen_switch()
	run_rematch_totals()
	b.queue_free()
	await process_frame
	await run_main_rematch()
	_report()
	await create_timer(0.3).timeout
	if not failures.is_empty():
		push_error("held item accuracy/screen failures: %d" % failures.size())
	quit(0 if failures.is_empty() else 1)


# ---------------------------------------------------------------- helpers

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
	battle.ai_attack_pause = 9999
	battle._update_effective_speed(src)
	battle._update_effective_speed(tgt)


func reset(own_ability := 0, foe_ability := 0) -> void:
	reset_on(b, f, t, own_ability, foe_ability)


func acc_move(accuracy: int, extra := {}) -> Dictionary:
	var move := {"name": "测试命中", "type": "normal", "category": "physical",
		"kind": "melee", "power": 40, "accuracy": accuracy}
	move.merge(extra, true)
	return move


## 固定种子下第一颗 1..100 骰子等于 target。
func seed_for_roll(target: int) -> int:
	if seed_cache.has(target):
		return int(seed_cache[target])
	for s in range(1, 6000):
		b.hit_rng.seed = s
		if b.hit_rng.randi_range(1, 100) == target:
			seed_cache[target] = s
			return s
	return -1


func roll_passes(move: Dictionary, roll: int, cast := {}) -> bool:
	var s := seed_for_roll(roll)
	if s < 0:
		return false
	b.hit_rng.seed = s
	return b._passes_accuracy({"source": f, "target": t, "move": move, "cast": cast})


func expect_threshold(label: String, move: Dictionary, threshold: int) -> bool:
	var ok := _check(roll_passes(move, threshold), "%s: roll %d hits at threshold %d" % [label, threshold, threshold])
	if threshold < 100:
		ok = _check(not roll_passes(move, threshold + 1),
			"%s: roll %d misses (threshold is exactly %d)" % [label, threshold + 1, threshold]) and ok
	return ok


func effectiveness(move_type: String, target_types: Array) -> float:
	var chart: Dictionary = b.TYPES[move_type][1]
	var mult := 1.0
	for element: String in target_types:
		mult *= float(chart.get(element, 1.0))
	return mult


func calc(move_type: String, category: String, power: float, src, tgt, screen_half := false) -> int:
	var physical := category == "physical"
	var atk := float(src.panel[1] if physical else src.panel[3])
	var def := float(tgt.panel[2] if physical else tgt.panel[4])
	var stab := 1.5 if move_type in src.battle_types else 1.0
	var eff := effectiveness(move_type, tgt.battle_types)
	var base := floorf(floorf(42.0 * power * atk / def) / 50.0) + 2.0
	var raw := base * stab * eff * 0.65 * 0.6
	if screen_half:
		raw *= 0.5
	return maxi(1, floori(raw))


func fixture_damage(category: String) -> Dictionary:
	return {"name": "测试屏障伤害", "type": "water", "category": category,
		"kind": "melee", "power": 80, "accuracy": 0, "always_hits": true, "interrupt": false}


func hit_damage(src, tgt, move: Dictionary) -> int:
	var before: int = tgt.hp
	b._apply_hit({"source": src, "target": tgt, "move": move, "cast": {}, "critical_result": _no_crit()}, false, src.hp)
	return before - tgt.hp


func screen_move(wall: String) -> Dictionary:
	if wall == "光墙":
		return Roster.get_move("light_screen").duplicate()
	return {"name": wall, "type": "psychic", "category": "status", "kind": "status",
		"power": 0, "accuracy": 0, "always_hits": true}


func release_wall(wall: String, caster, target, item: String, ability := 0) -> void:
	caster.ability_id = ability
	caster.held_item = item
	var hits: Array[Dictionary] = []
	b._release_status(caster, target, screen_move(wall), hits)


func has_feedback(text_part: String) -> bool:
	for item: Dictionary in b.feedback_texts:
		if String(item.get("text", "")).contains(text_part):
			return true
	return false


# ---------------------------------------------------------------- accuracy

func run_accuracy() -> void:
	var id := "widelens"
	var ok := true
	# 空手基准：70 / 90 / 95
	reset()
	ok = _item_check(id, expect_threshold("70 plain", acc_move(70), 70), "70% baseline") and ok
	reset()
	ok = _item_check(id, expect_threshold("90 plain", acc_move(90), 90), "90% baseline") and ok
	reset()
	ok = _item_check(id, expect_threshold("95 plain", acc_move(95), 95), "95% baseline") and ok
	# 广角镜 ×1.10：70→77、90→99、95→100（封顶）
	reset()
	f.held_item = "广角镜"
	ok = _item_check(id, expect_threshold("70 + Wide Lens", acc_move(70), 77), "70 → 77 threshold") and ok
	reset()
	f.held_item = "广角镜"
	ok = _item_check(id, expect_threshold("90 + Wide Lens", acc_move(90), 99), "90 → 99 threshold") and ok
	reset()
	f.held_item = "广角镜"
	ok = _item_check(id, expect_threshold("95 + Wide Lens", acc_move(95), 100), "95 → 100 capped threshold") and ok
	# 其他道具不改命中
	reset()
	f.held_item = "木炭"
	ok = _item_check(id, expect_threshold("70 + Charcoal", acc_move(70), 70), "non-lens item leaves accuracy") and ok

	# 特性修正在前：复眼 14 ×1.3，再乘广角镜 1.1 并封顶
	reset(14, 0)
	ok = _item_check(id, expect_threshold("70 + Compound Eyes", acc_move(70), 91), "ability 14 applied before clamp") and ok
	reset(14, 0)
	f.held_item = "广角镜"
	ok = _item_check(id, expect_threshold("70 + Compound Eyes + Wide Lens", acc_move(70), 100),
		"ability ×1.3 then lens ×1.1 clamps to 100") and ok

	# 天气修正在前：晴天打雷 50%，广角镜 55%
	reset()
	b.weather.start_for("sun", 0, 3000)
	var thunder := acc_move(100, {"name": "打雷", "type": "electric", "category": "special", "kind": "projectile", "power": 110})
	ok = _item_check(id, expect_threshold("Thunder in sun", thunder, 50), "sun Thunder 50% baseline") and ok
	reset()
	b.weather.start_for("sun", 0, 3000)
	f.held_item = "广角镜"
	ok = _item_check(id, expect_threshold("Thunder in sun + Wide Lens", thunder, 55), "sun Thunder 50 ×1.1 = 55") and ok
	# 雨天打雷必定命中（weather.accuracy 返回 -1 → 直接命中），广角镜不改变
	reset()
	b.weather.start_for("rain", 0, 3000)
	var rain_hit := roll_passes(thunder, 100)
	ok = _item_check(id, rain_hit, "rain Thunder bypasses roll") and ok
	reset()
	b.weather.start_for("rain", 0, 3000)
	f.held_item = "广角镜"
	ok = _item_check(id, roll_passes(thunder, 100), "rain Thunder + lens still auto-hits") and ok

	# 命中阶级修正：+1 为 ×4/3，再乘广角镜
	reset()
	f.stages.accuracy = 1
	ok = _item_check(id, expect_threshold("60 + accuracy stage +1", acc_move(60), 80), "stage +1 ×4/3 = 80") and ok
	reset()
	f.stages.accuracy = 1
	f.held_item = "广角镜"
	ok = _item_check(id, expect_threshold("60 + stage +1 + Wide Lens", acc_move(60), 88), "stage then lens = 88") and ok

	# 必中招式：不看骰子
	reset()
	var always := acc_move(1, {"always_hits": true})
	ok = _item_check(id, roll_passes(always, 100) and roll_passes(always, 1), "always-hit move ignores roll") and ok
	reset()
	f.held_item = "广角镜"
	ok = _item_check(id, roll_passes(always, 100), "always-hit move with lens") and ok

	# 无防守（特性 99）：直接命中
	reset(99, 0)
	ok = _item_check(id, roll_passes(acc_move(5), 100), "No Guard auto-hits") and ok
	reset(99, 0)
	f.held_item = "广角镜"
	ok = _item_check(id, roll_passes(acc_move(5), 100), "No Guard with lens") and ok

	# 目标特性 147：变化招式命中率封顶 50 后再乘广角镜
	reset(0, 147)
	var status_move := acc_move(90, {"category": "status", "kind": "status", "power": 0})
	ok = _item_check(id, expect_threshold("status vs ability 147", status_move, 50), "ability 147 caps status at 50") and ok
	reset(0, 147)
	f.held_item = "广角镜"
	ok = _item_check(id, expect_threshold("status vs ability 147 + Wide Lens", status_move, 55),
		"cap 50 then lens = 55") and ok

	# 共享缓存：同一 cast 只掷一次；multi_accuracy 逐击重掷
	reset()
	f.held_item = "广角镜"
	var cast := {}
	b.hit_rng.seed = seed_for_roll(78)
	var first: bool = b._passes_accuracy({"source": f, "target": t, "move": acc_move(70), "cast": cast})
	ok = _item_check(id, not first and cast.get("accuracy_passed", true) == false, "miss stored in cast cache") and ok
	b.hit_rng.seed = seed_for_roll(77)
	var cached: bool = b._passes_accuracy({"source": f, "target": t, "move": acc_move(70), "cast": cast})
	ok = _item_check(id, not cached, "cached miss is not re-rolled on shared cast") and ok
	var cast2 := {}
	b.hit_rng.seed = seed_for_roll(77)
	var passed: bool = b._passes_accuracy({"source": f, "target": t, "move": acc_move(70), "cast": cast2})
	ok = _item_check(id, passed and cast2.get("accuracy_passed", false) == true, "hit cached on new cast") and ok
	b.hit_rng.seed = seed_for_roll(78)
	var cached_hit: bool = b._passes_accuracy({"source": f, "target": t, "move": acc_move(70), "cast": cast2})
	ok = _item_check(id, cached_hit, "cached hit stays hit") and ok
	# multi_accuracy 每击单独掷骰
	reset()
	f.held_item = "广角镜"
	var multi_cast := {}
	var multi_move := acc_move(70, {"multi_accuracy": true})
	b.hit_rng.seed = seed_for_roll(78)
	var m1: bool = b._passes_accuracy({"source": f, "target": t, "move": multi_move, "cast": multi_cast})
	b.hit_rng.seed = seed_for_roll(77)
	var m2: bool = b._passes_accuracy({"source": f, "target": t, "move": multi_move, "cast": multi_cast})
	ok = _item_check(id, not m1 and m2 and not multi_cast.has("accuracy_passed"),
		"multi_accuracy re-rolls per strike without caching") and ok


func run_dodge() -> void:
	var id := "widelens"
	var ok := true
	# Shift / 无敌窗口：被闪避的命中不因广角镜或必中而改判
	var dash_move := {"name": "测试突进", "type": "normal", "category": "physical", "kind": "melee",
		"power": 40, "accuracy": 100, "always_hits": true, "locked_dash": true}
	reset()
	f.held_item = "广角镜"
	var before: int = t.hp
	b.hit_rng.seed = seed_for_roll(1)
	var dodged: bool = b._apply_hit({"source": f, "target": t, "move": dash_move, "cast": {}, "critical_result": _no_crit()}, false, f.hp, true)
	ok = _item_check(id, not dodged and t.hp == before and b.last_notice.contains("闪避成功")
		and has_feedback("闪避成功"), "dodged dash hit deals 0 even with lens + always hit") and ok
	# 不在闪避窗口则命中
	var after: bool = b._apply_hit({"source": f, "target": t, "move": dash_move, "cast": {}, "critical_result": _no_crit()}, false, f.hp, false)
	ok = _item_check(id, after and t.hp < before, "same dash hit connects outside dodge window") and ok
	# 远程弹体同理
	var shot_move := {"name": "测试弹体", "type": "water", "category": "special", "kind": "projectile",
		"power": 40, "accuracy": 100, "always_hits": true}
	reset()
	f.held_item = "广角镜"
	before = t.hp
	var dodged_shot: bool = b._apply_hit({"source": f, "target": t, "move": shot_move, "cast": {}, "critical_result": _no_crit()}, false, f.hp, true)
	ok = _item_check(id, not dodged_shot and t.hp == before, "dodged projectile deals 0") and ok
	reset()
	f.held_item = "广角镜"
	before = t.hp
	var landed: bool = b._apply_hit({"source": f, "target": t, "move": shot_move, "cast": {}, "critical_result": _no_crit()}, false, f.hp, false)
	ok = _item_check(id, landed and t.hp < before, "projectile connects without dodge") and ok


# ---------------------------------------------------------------- screens

func run_screens() -> void:
	var id := "lightclay"
	# 三屏障基本记录：空手 3000、黏土 4800、笨拙与无关道具 3000
	for wall: String in WALLS:
		var ok := true
		reset()
		release_wall(wall, f, t, "")
		ok = _item_check(id, int(b._screens[0].get(wall, -1)) == 3000 and int(b._screen_totals[0].get(wall, -1)) == 3000,
			"%s plain records 3000 remaining and total (got %s/%s)" % [wall, str(b._screens[0]), str(b._screen_totals[0])]) and ok
		if wall == "光墙":
			ok = _item_check(id, has_feedback("光墙  50 秒"), "Light Screen feedback says 50 seconds") and ok
		reset()
		release_wall(wall, f, t, "光之黏土")
		ok = _item_check(id, int(b._screens[0].get(wall, -1)) == 4800 and int(b._screen_totals[0].get(wall, -1)) == 4800,
			"%s + Light Clay records 4800 remaining and total (got %s/%s)" % [wall, str(b._screens[0]), str(b._screen_totals[0])]) and ok
		if wall == "光墙":
			ok = _item_check(id, has_feedback("光墙  80 秒"), "Light Screen feedback says 80 seconds with clay") and ok
		reset(KLUTZ, 0)
		release_wall(wall, f, t, "光之黏土", KLUTZ)
		ok = _item_check(id, int(b._screens[0].get(wall, -1)) == 3000 and int(b._screen_totals[0].get(wall, -1)) == 3000,
			"%s Klutz blocks Light Clay" % wall) and ok
		reset()
		release_wall(wall, f, t, "木炭")
		ok = _item_check(id, int(b._screens[0].get(wall, -1)) == 3000, "%s unrelated item stays 3000" % wall) and ok

		# 重复设置：有效期间再次设置重置为 4800 并同步总帧
		reset()
		release_wall(wall, f, t, "光之黏土")
		b.advance(Vector2.ZERO, false, [], Vector2.ZERO)
		b.advance(Vector2.ZERO, false, [], Vector2.ZERO)
		var reduced := int(b._screens[0].get(wall, -1))
		release_wall(wall, f, t, "光之黏土")
		ok = _item_check(id, reduced == 4798 and int(b._screens[0].get(wall, -1)) == 4800
			and int(b._screen_totals[0].get(wall, -1)) == 4800,
			"%s repeated setup refreshes remaining and total (%d -> %d)" % [wall, reduced, int(b._screens[0].get(wall, -1))]) and ok

		# 设置当帧减伤：反射壁挡物理、光墙挡特殊、极光幕都挡；另一侧不挡
		for category in ["physical", "special"]:
			var halves: bool = wall != "反射壁" if category == "special" else wall != "光墙"
			if wall == "极光幕":
				halves = true
			var move := fixture_damage(category)
			reset()
			release_wall(wall, t, f, "光之黏土", 0)
			t.hp = t.panel[0]
			var dmg_same_frame: int = hit_damage(f, t, move)
			var exp_half := calc("water", category, 80.0, f, t, true)
			var exp_full := calc("water", category, 80.0, f, t, false)
			ok = _item_check(id, int(b._screens[1].get(wall, -1)) == 4800
				and dmg_same_frame == (exp_half if halves else exp_full)
				and exp_half != exp_full,
				"%s on set frame %s: expected %d got %d" % [wall, category, exp_half if halves else exp_full, dmg_same_frame]) and ok

		# 到期前一帧仍生效，到期后记录与减伤同时消失
		reset()
		release_wall(wall, t, f, "光之黏土", 0)
		b._screens[1][wall] = 2
		b._screen_totals[1][wall] = 4800
		b.frame_number = 100
		b.ai_attack_pause = 9999
		b.advance(Vector2.ZERO, false, [], Vector2.ZERO)
		ok = _item_check(id, int(b._screens[1].get(wall, -1)) == 1 and int(b._screen_totals[1].get(wall, -1)) == 4800,
			"%s remains active one frame before expiry with total kept" % wall) and ok
		t.hp = t.panel[0]
		var special_move := fixture_damage("special")
		var dmg_before_expiry: int = hit_damage(f, t, special_move)
		var exp_before := calc("water", "special", 80.0, f, t, wall != "反射壁")
		ok = _item_check(id, dmg_before_expiry == exp_before,
			"%s still mitigates one frame before expiry: expected %d got %d" % [wall, exp_before, dmg_before_expiry]) and ok
		b.ai_attack_pause = 9999
		b.advance(Vector2.ZERO, false, [], Vector2.ZERO)
		ok = _item_check(id, not b._screens[1].has(wall) and not b._screen_totals[1].has(wall),
			"%s expiry clears remaining and total records" % wall) and ok
		t.hp = t.panel[0]
		var dmg_after: int = hit_damage(f, t, special_move)
		ok = _item_check(id, dmg_after == calc("water", "special", 80.0, f, t, false),
			"%s no longer mitigates after expiry" % wall) and ok

		# 劈瓦
		reset()
		release_wall(wall, t, f, "光之黏土", 0)
		var brick := Roster.get_move("brick_break").duplicate()
		brick["always_hits"] = true
		brick["accuracy"] = 0
		ok = _item_check(id, String(brick.get("martial_fx", "")) == "brick_break", "real brick_break carries martial_fx") and ok
		t.hp = t.panel[0]
		f.ability_id = 0
		t.ability_id = 0
		var hit := {"source": f, "target": t, "move": brick, "cast": {}, "critical_result": _no_crit()}
		b._apply_hit(hit, false, f.hp)
		ok = _item_check(id, bool(hit.get("shattered", false)) and not b._screens[1].has(wall)
			and not b._screen_totals[1].has(wall),
			"%s shattered by Brick Break clears remaining and total" % wall) and ok
		b.bursts.clear()
		b._status_visuals.clear()


func run_screen_switch() -> void:
	var id := "lightclay"
	reset()
	var sb = Battle.instantiate()
	root.add_child(sb)
	sb.set_physics_process(false)
	var us: Array[int] = [ATK_ID, ARCEUS_ID]
	var them: Array[int] = [DEF_ID]
	sb.setup_teams(us, them)
	sb.finish_entrance()
	var s_active = sb.player
	var s_foe = sb.enemy
	s_active.ability_id = 0
	s_foe.ability_id = 0
	s_active.position = Vector2(200, 400)
	s_foe.position = Vector2(500, 400)
	for wall: String in WALLS:
		reset_on(sb, s_active, s_foe, 0, 0)
		s_active.held_item = "光之黏土"
		var hits: Array[Dictionary] = []
		sb._release_status(s_active, s_foe, screen_move(wall), hits)
		var ok := _item_check(id, int(sb._screens[0].get(wall, -1)) == 4800 and int(sb._screen_totals[0].get(wall, -1)) == 4800,
			"switch fixture %s starts at 4800" % wall)
		for i in 5:
			sb.ai_attack_pause = 99999
			sb.advance(Vector2.ZERO, false, [], Vector2.ZERO)
		var before_switch: int = int(sb._screens[0].get(wall, -1))
		ok = _item_check(id, before_switch == 4795 and int(sb._screen_totals[0].get(wall, -1)) == 4800,
			"%s countdown after 5 frames (%d/4800)" % [wall, before_switch]) and ok
		sb._switch_party_member(0, 1, Vector2(200, 400))
		var after_switch = sb.player
		ok = _item_check(id, sb._screens[0].get(wall, -1) == before_switch and int(sb._screen_totals[0].get(wall, -1)) == 4800,
			"%s keeps remaining and total after switching member out" % wall) and ok
		if wall == "光墙":
			var badges: Dictionary = sb.support_badges(after_switch)
			ok = _item_check(id, int(badges.get("光墙", -1)) == before_switch, "HUD badge shows remaining frames for new active member") and ok
		sb._switch_party_member(0, 0, Vector2(200, 400))
		ok = _item_check(id, sb._screens[0].get(wall, -1) == before_switch and int(sb._screen_totals[0].get(wall, -1)) == 4800,
			"%s keeps remaining and total after switching back" % wall) and ok
	sb.queue_free()


func run_rematch_totals() -> void:
	# setup_teams（重赛入口重建）开始时清空屏障剩余与总帧记录
	var nb = Battle.instantiate()
	nb.set_physics_process(false)
	nb._screens = [{"光墙": 1234}, {"反射壁": 99}]
	nb._screen_totals = [{"光墙": 4800}, {"反射壁": 3000}]
	root.add_child(nb)
	var us: Array[int] = [ATK_ID]
	var them: Array[int] = [DEF_ID]
	nb.setup_teams(us, them)
	nb.finish_entrance()
	var ok := _check(nb._screens == [{}, {}] and nb._screen_totals == [{}, {}],
		"setup_teams clears both _screens and _screen_totals on match (re)start")
	_check(ok, "rematch totals reset")
	nb.queue_free()


func run_main_rematch() -> void:
	# 真实组队面板选光之黏土 → 战斗设置屏障 → 重赛：新战斗保留道具且无旧屏障/总帧记录
	var main := Main.instantiate()
	main.allow_launcher_return = true
	root.add_child(main)
	await process_frame
	var menu = main.current_view
	var ids: Array[int] = [493, 252, 255, 258, 25, 427]
	menu.set_team(ids)
	menu._open_held_picker(0)
	await process_frame
	var picker = menu._held_picker
	var ok := _check(picker.is_active(), "picker opens for Arceus slot")
	ok = _check(picker._grid_buttons.has("lightclay"), "lightclay cell exists") and ok
	picker._grid_buttons["lightclay"].pressed.emit()
	await process_frame
	picker._confirm()
	await process_frame
	ok = _check(menu.weather_items.get(493) == "光之黏土", "confirm writes Light Clay into team config") and ok
	menu._confirm_team()
	await process_frame
	var battle = main.current_view
	battle.set_physics_process(false)
	ok = _check(battle.player.held_item == "光之黏土" and battle.player.species.id == ARCEUS_ID,
		"battle carries Light Clay for Arceus") and ok
	var hits: Array[Dictionary] = []
	battle._release_status(battle.player, battle.enemy, Roster.get_move("light_screen").duplicate(), hits)
	ok = _check(int(battle._screens[0].get("光墙", -1)) == 4800 and int(battle._screen_totals[0].get("光墙", -1)) == 4800,
		"battle Light Screen extended to 4800 with selected clay") and ok
	battle.rematch_requested.emit()
	await process_frame
	var next_battle = main.current_view
	next_battle.set_physics_process(false)
	ok = _check(next_battle != battle and next_battle._screens == [{}, {}] and next_battle._screen_totals == [{}, {}],
		"rematch creates fresh battle without stale screens or totals") and ok
	ok = _check(next_battle.player.held_item == "光之黏土", "rematch keeps configured held item") and ok
	var hits2: Array[Dictionary] = []
	next_battle._release_status(next_battle.player, next_battle.enemy, Roster.get_move("light_screen").duplicate(), hits2)
	ok = _check(int(next_battle._screens[0].get("光墙", -1)) == 4800 and int(next_battle._screen_totals[0].get("光墙", -1)) == 4800,
		"Light Clay still extends screens in rematch") and ok
	main.queue_free()
	await process_frame


# ---------------------------------------------------------------- report

func _report() -> void:
	print("HELD ITEM ACCURACY/SCREEN: checks=%d failures=%d" % [checks, fails])
	var passed := 0
	var failed := 0
	for id: String in ["widelens", "lightclay"]:
		var state: Dictionary = item_status.get(id, {"name": HeldItems.canonical_name(id), "checks": 0, "fails": 0, "ok": false})
		var label := "PASS" if bool(state.ok) and int(state.checks) > 0 else "FAIL"
		if label == "PASS":
			passed += 1
		else:
			failed += 1
		print("[ITEM][%s] %-10s %-4s 新增23 checks=%d fails=%d" % [label, id, state.name, int(state.checks), int(state.fails)])
	print("HELD ITEM ACCURACY/SCREEN ITEMS: pass=%d fail=%d (widelens, lightclay; other 43 covered by held_item_battle_test.gd)" % [passed, failed])
	if not failures.is_empty():
		print("FAILURES:")
		for line: String in failures:
			print("  - ", line)


func _no_crit() -> Dictionary:
	return {"eligible": true, "critical": false, "crit_rank": 0, "crit_multiplier": 1.0,
		"crit_blocked": false, "rolled": false, "roll": 0}

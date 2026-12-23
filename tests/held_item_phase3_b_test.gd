extends "res://tests/held_item_phase3_base.gd"
## 批次 B（11）：出招代价 2、接触 3、畏缩 2、模仿香草/密探斗篷/特性护具/机变骰子 4。

const IDS := [
	"lifeorb", "shellbell", "rockyhelmet", "protectivepads", "punchingglove",
	"kingsrock", "razorfang", "mirrorherb", "covertcloak", "abilityshield", "loadeddice",
]


func _batch_title() -> String:
	return "三期批次B"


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
			"lifeorb": test_lifeorb()
			"shellbell": test_shellbell()
			"rockyhelmet": test_rockyhelmet()
			"protectivepads": test_protectivepads()
			"punchingglove": test_punchingglove()
			"kingsrock", "razorfang": test_flinch_item(id)
			"mirrorherb": test_mirrorherb()
			"covertcloak": test_covertcloak()
			"abilityshield": test_abilityshield()
			"loadeddice": test_loadeddice()
		_lifecycle_probe(id, info)


func _plain_move(element := "normal", kind := "physical", power := 80.0, extra := {}) -> Dictionary:
	var move := _move(element, kind, power, extra)
	move["name"] = "三期普通攻击"
	return move


func _contact_move(element := "normal", power := 80.0, extra := {}) -> Dictionary:
	var move := _plain_move(element, "physical", power, extra)
	move["contact"] = true
	return move


func test_lifeorb() -> void:
	var id := "lifeorb"
	# 伤害增威与代价一次
	_reset()
	t.panel[0] = 4000
	t.hp = 4000
	var move := _plain_move("normal", "physical", 80.0)
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var baseline: int = int(_hit(f, t, move)["hp_loss"])
	_reset()
	f.held_item = id
	f.panel[0] = 855
	f.hp = 855
	t.panel[0] = 4000
	t.hp = 4000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var boosted := _hit(f, t, move)
	_item_check(id, int(boosted.hp_loss) > baseline and f.hp == 855 - 85 and f.held_item == id,
		"boosts damage (%d -> %d) and costs floor(max HP/10)=85 once, item kept" % [baseline, int(boosted.hp_loss)])
	# 同次施放五连只扣一次
	_reset()
	f.held_item = id
	f.panel[0] = 855
	f.hp = 855
	t.panel[0] = 6000
	t.hp = 6000
	var cast := {}
	var total_loss := 0
	for i in 5:
		total_loss += int(_hit_with_cast(f, t, move, cast).hp_loss)
	var recoil_events: Array = b.held_item_event_log.filter(func(e: Dictionary) -> bool: return String(e.get("cause", "")) == "life_orb_recoil")
	_item_check(id, f.hp == 855 - 85 and recoil_events.size() == 1 and total_loss > 0,
		"five hits in one cast pay the recoil once (events=%d, hp=%d)" % [recoil_events.size(), f.hp])
	# 替身受伤也付一次
	_reset()
	f.held_item = id
	f.panel[0] = 855
	f.hp = 855
	t.substitute_hp = 1000
	var sub_cast := {}
	var sub_hit := _hit_with_cast(f, t, move, sub_cast)
	var sub_hit2 := _hit_with_cast(f, t, move, sub_cast)
	_item_check(id, int(sub_hit.hp_loss) == 0 and int(sub_hit2.hp_loss) == 0 and f.hp == 855 - 85 and t.substitute_hp < 1000,
		"hitting a substitute also pays once per cast")
	# 挥空 / 闪避 / 免疫 / 纯对波不扣
	_reset()
	f.held_item = id
	f.panel[0] = 855
	f.hp = 855
	t.panel[0] = 4000
	t.hp = 4000
	var shaky := _move("normal", "physical", 70.0, {"accuracy": 50})
	shaky.erase("always_hits")
	b.hit_rng.seed = _seed_for_accuracy_roll(100)
	var miss_hit := _hit(f, t, shaky)
	_item_check(id, int(miss_hit.hp_loss) == 0 and t.hp == 4000 and f.hp == 855, "a missed move pays no Life Orb recoil")
	_reset()
	f.held_item = id
	f.panel[0] = 855
	f.hp = 855
	t.panel[0] = 4000
	t.hp = 4000
	_set_species_id_with_types(t, DEF_ID, ["ghost"])
	var immune_hit := _hit(f, t, move)
	_item_check(id, int(immune_hit.hp_loss) == 0 and f.hp == 855, "type immunity pays no recoil")
	_reset()
	f.held_item = id
	f.panel[0] = 855
	f.hp = 855
	t.panel[0] = 4000
	t.hp = 4000
	var ranged := _move("normal", "special", 70.0, {"kind": "projectile"})
	var dodge_cast := {}
	var dodge_hit := {"source": f, "target": t, "move": ranged, "cast": dodge_cast, "critical_result": _no_crit()}
	var dodge_applied: bool = bool(b._apply_hit(dodge_hit, false, 855, true))
	_item_check(id, not dodge_applied and f.hp == 855, "Shift dodge pays no recoil")
	# 魔法防守免疫代价但保留增威
	_reset(MAGIC_GUARD)
	f.held_item = id
	f.panel[0] = 855
	f.hp = 855
	t.panel[0] = 4000
	t.hp = 4000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var guard_hit := _hit(f, t, move)
	_item_check(id, int(guard_hit.hp_loss) > baseline and f.hp == 855,
		"Magic Guard keeps the boost but ignores the recoil")


func test_shellbell() -> void:
	var id := "shellbell"
	# 11 + 9 + 15 + 12 + 13 = 60 -> 7 HP across the cast
	_reset()
	f.held_item = id
	f.panel[0] = 855
	f.hp = 100
	t.panel[0] = 2000
	t.hp = 2000
	var move := _plain_move()
	var cast := {}
	var hit := {"cast": cast}
	for loss in [11, 9, 15, 12, 13]:
		b._apply_shell_bell(f, t, hit, move, int(loss))
	_item_check(id, f.hp == 107, "11+9+15+12+13 cumulative restores 7 HP (hp=%d)" % f.hp)
	# 实际命中也会回复
	_reset()
	f.held_item = id
	f.panel[0] = 855
	f.hp = 300
	t.panel[0] = 3000
	t.hp = 3000
	var real_hit := _hit(f, t, move)
	var first_loss := int(real_hit.hp_loss)
	var expected_heal := maxi(1, floori(float(first_loss) / 8.0))
	_item_check(id, first_loss > 0 and f.hp == 300 + expected_heal,
		"real hit heals floor(damage/8) at least 1 (loss=%d heal=%d)" % [first_loss, expected_heal])
	# 满血溢出不留到以后
	_reset()
	f.held_item = id
	f.panel[0] = 300
	f.hp = 300
	var overflow_cast := {}
	var overflow_hit := {"cast": overflow_cast}
	b._apply_shell_bell(f, t, overflow_hit, move, 40)
	_item_check(id, f.hp == 300, "full HP stores no overdue heal")
	f.hp = 100
	b._apply_shell_bell(f, t, overflow_hit, move, 4)
	_item_check(id, f.hp == 100, "total 44 only pays the new 1/8 increment (hp=%d)" % f.hp)
	# 回复封锁不追补
	_reset()
	f.held_item = id
	f.panel[0] = 300
	f.hp = 100
	f.effects["回复封锁"] = 600
	var block_cast := {}
	var block_hit := {"cast": block_cast}
	b._apply_shell_bell(f, t, block_hit, move, 40)
	_item_check(id, f.hp == 100, "heal block stops the healing")
	Status.clear(b, f, "回复封锁", false)
	b._apply_shell_bell(f, t, block_hit, move, 4)
	_item_check(id, f.hp == 100, "blocked shares are not paid later (hp=%d)" % f.hp)
	# 替身伤害不累计
	_reset()
	f.held_item = id
	f.panel[0] = 855
	f.hp = 100
	t.substitute_hp = 500
	t.panel[0] = 2000
	t.hp = 2000
	b.hit_rng.seed = 2024
	var sub_cast := {}
	var sub_hit := _hit_with_cast(f, t, move, sub_cast)
	_item_check(id, int(sub_hit.hp_loss) == 0 and f.hp == 100 and int(sub_cast.get("shellbell_damage", 0)) == 0,
		"substitute HP does not count toward Shell Bell")


func test_rockyhelmet() -> void:
	var id := "rockyhelmet"
	# 600 HP attacker, three real contact hits -> 300 total
	_reset()
	t.held_item = id
	t.panel[0] = 5000
	t.hp = 5000
	f.panel[0] = 600
	f.hp = 600
	var move := _contact_move()
	var cast := {}
	for i in 3:
		_hit_with_cast(f, t, move, cast)
	_item_check(id, f.hp == 300, "three contact hits on 600 HP attacker cost 300 total (hp=%d)" % f.hp)
	# 单次命中只扣一次（不会按帧重复）
	_reset()
	t.held_item = id
	t.panel[0] = 5000
	t.hp = 5000
	f.panel[0] = 600
	f.hp = 600
	_hit_with_cast(f, t, move, {})
	_item_check(id, f.hp == 600 - 100, "one hit deducts exactly once (hp=%d)" % f.hp)
	# 最后一击击倒持有者仍结算
	_reset()
	t.held_item = id
	t.panel[0] = 500
	t.hp = 40
	f.panel[0] = 600
	f.hp = 600
	var ko_move := _plain_move("normal", "physical", 200.0)
	ko_move["contact"] = true
	var ko_hit := _hit_with_cast(f, t, ko_move, {})
	_item_check(id, t.hp == 0 and f.hp == 500, "the hit that knocks out the holder still reflects helmet damage (f.hp=%d)" % f.hp)
	# 远程 / 非接触不触发
	_reset()
	t.held_item = id
	t.panel[0] = 5000
	t.hp = 5000
	f.panel[0] = 600
	f.hp = 600
	var ranged := _plain_move("normal", "special", 80.0, {"kind": "projectile"})
	_hit_with_cast(f, t, ranged, {})
	_item_check(id, f.hp == 600, "ranged non-contact hit does not trigger the helmet")
	# 替身不触发
	_reset()
	t.held_item = id
	t.substitute_hp = 500
	t.panel[0] = 5000
	t.hp = 5000
	f.panel[0] = 600
	f.hp = 600
	_hit_with_cast(f, t, move, {})
	_item_check(id, f.hp == 600 and t.substitute_hp < 500, "hitting a substitute does not trigger the helmet")
	# 魔法防守攻击者免伤
	_reset(MAGIC_GUARD)
	t.held_item = id
	t.panel[0] = 5000
	t.hp = 5000
	f.panel[0] = 600
	f.hp = 600
	_hit_with_cast(f, t, move, {})
	_item_check(id, f.hp == 600, "Magic Guard blocks helmet recoil")


func test_protectivepads() -> void:
	var id := "protectivepads"
	# 挡头盔
	_reset()
	f.held_item = id
	t.held_item = "rockyhelmet"
	t.panel[0] = 5000
	t.hp = 5000
	f.panel[0] = 600
	f.hp = 600
	var move := _contact_move()
	var hit := _hit_with_cast(f, t, move, {})
	_item_check(id, int(hit.hp_loss) > 0 and f.hp == 600, "pads block Rocky Helmet while the hit still lands")
	# 挡静电（接触被动）
	_reset()
	f.held_item = id
	t.ability_id = 9
	t.panel[0] = 5000
	t.hp = 5000
	var cast := {"held_item_cast_id": 9}
	b.condition_rng.seed = _seed_for_chance(true, 30)
	Status.queue_hit(b, f, t, move, cast, {})
	var muffle_with: int = b._pending_markers.size()
	_reset()
	t.ability_id = 9
	t.panel[0] = 5000
	t.hp = 5000
	var cast2 := {"held_item_cast_id": 10}
	b.condition_rng.seed = _seed_for_chance(true, 30)
	Status.queue_hit(b, f, t, move, cast2, {})
	var muffle_without: int = b._pending_markers.size()
	b._pending_markers.clear()
	_item_check(id, muffle_with == 0 and muffle_without >= 1, "pads block contact passives (with=%d without=%d markers)" % [muffle_with, muffle_without])
	# 挡附着针转移
	_reset()
	f.held_item = id
	t.held_item = "stickybarb"
	t.panel[0] = 5000
	t.hp = 5000
	_hit_with_cast(f, t, move, {})
	_item_check(id, f.held_item == id and t.held_item == "stickybarb", "pads block Sticky Barb transfer")
	# 自身招式反伤照常
	_reset()
	f.held_item = id
	t.panel[0] = 5000
	t.hp = 5000
	var recoil_move := _plain_move("normal", "physical", 80.0, {"contact": true, "recoil_fraction": 0.25})
	recoil_move["name"] = "三期反伤招"
	var recoil_hit := _hit_with_cast(f, t, recoil_move, {})
	_item_check(id, int(recoil_hit.get("recoil_hp", 0)) > 0, "pads do not stop the move's own recoil")


func test_punchingglove() -> void:
	var id := "punchingglove"
	var punch_move := {"name": "雷电拳", "type": "electric", "category": "physical", "power": 75.0,
		"always_hits": true, "contact": true, "punch": true}
	var kick_move := _contact_move("normal", 75.0)
	_reset()
	f.held_item = id
	_item_check(id, is_equal_approx(HeldItems.power_factor(f, punch_move), 1.1)
		and is_equal_approx(HeldItems.power_factor(f, kick_move), 1.0)
		and not HeldItems.attack_is_contact(f, punch_move)
		and HeldItems.attack_is_contact(f, kick_move),
		"punch moves get x1.1 and lose contact; non-punch moves are unchanged")
	# 伤害比较（含铁拳叠加）
	_reset()
	t.panel[0] = 4000
	t.hp = 4000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var baseline: int = int(_hit(f, t, punch_move)["hp_loss"])
	_reset()
	f.held_item = id
	t.panel[0] = 4000
	t.hp = 4000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var boosted: int = int(_hit(f, t, punch_move)["hp_loss"])
	_reset()
	f.ability_id = IRON_FIST
	t.panel[0] = 4000
	t.hp = 4000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var fist_only: int = int(_hit(f, t, punch_move)["hp_loss"])
	_reset()
	f.ability_id = IRON_FIST
	f.held_item = id
	t.panel[0] = 4000
	t.hp = 4000
	b.hit_rng.seed = 2024
	b.condition_rng.seed = 2024
	var both: int = int(_hit(f, t, punch_move)["hp_loss"])
	_item_check(id, baseline > 0 and boosted > baseline and fist_only > baseline and both > fist_only,
		"damage stacks with Iron Fist (%d -> %d -> %d -> %d)" % [baseline, boosted, fist_only, both])
	for held in [id, "protectivepads"]:
		_reset()
		f.ability_id = 181
		f.held_item = held
		t.panel[0] = 4000
		t.hp = 4000
		b.hit_rng.seed = 2024
		b.condition_rng.seed = 2024
		var claws_loss := int(_hit(f, t, punch_move)["hp_loss"])
		_item_check(id, claws_loss == boosted if held == id else claws_loss > baseline,
			"Tough Claws uses actual contact with %s (base=%d glove=%d observed=%d)" % [held, baseline, boosted, claws_loss])
	# 不触发头盔；非拳接触仍触发
	_reset()
	f.held_item = id
	t.held_item = "rockyhelmet"
	t.panel[0] = 5000
	t.hp = 5000
	f.panel[0] = 600
	f.hp = 600
	_hit_with_cast(f, t, punch_move, {})
	_item_check(id, f.hp == 600, "punch move with glove does not trigger Rocky Helmet")
	_reset()
	f.held_item = id
	t.held_item = "rockyhelmet"
	t.panel[0] = 5000
	t.hp = 5000
	f.panel[0] = 600
	f.hp = 600
	_hit_with_cast(f, t, kick_move, {})
	_item_check(id, f.hp == 500, "non-punch contact still triggers Rocky Helmet (hp=%d)" % f.hp)


func _flinch_move() -> Dictionary:
	return {"name": "三期伤害招", "type": "normal", "category": "physical", "power": 80.0,
		"always_hits": true, "contact": false}


func test_flinch_item(id: String) -> void:
	var move := _flinch_move()
	# 成功分支
	_reset()
	f.held_item = id
	b.condition_rng.seed = _seed_for_chance(true, 10)
	var cast := {"held_item_cast_id": 11}
	for i in 5:
		Status.queue_hit(b, f, t, move, cast, {})
	var rock_markers: Array = b._pending_markers.filter(func(e: Dictionary) -> bool: return bool(e.get("kings_rock", false)))
	b._apply_frame_effects()
	_item_check(id, rock_markers.size() == 1 and t.effects.has("畏缩") and int(t.effects.get("畏缩", 0)) == 30,
		"multi-hit cast rolls once and applies 30-frame flinch (markers=%d dur=%s)" % [rock_markers.size(), str(t.effects.get("畏缩", 0))])
	Status.clear(b, t, "畏缩", false)
	_item_check(id, t.flinch_guard == 90, "flinch protection lasts 90 frames")
	# 失败分支后同施放不再重掷（即便换成成功种子）
	_reset()
	f.held_item = id
	b.condition_rng.seed = _seed_for_chance(false, 10)
	var cast2 := {"held_item_cast_id": 12}
	Status.queue_hit(b, f, t, move, cast2, {})
	_item_check(id, b._pending_markers.is_empty(), "failed 10% roll adds nothing")
	b.condition_rng.seed = _seed_for_chance(true, 10)
	Status.queue_hit(b, f, t, move, cast2, {})
	_item_check(id, b._pending_markers.is_empty(), "the same cast never rolls a second time for the same target")
	# 自带畏缩的招式不另叠骰
	_reset()
	f.held_item = id
	var flinch_move := _flinch_move()
	flinch_move["name"] = "咬住"
	flinch_move["official_secondary"] = {"flinch_chance": 100}
	b.condition_rng.seed = _seed_for_chance(true, 10)
	Status.queue_hit(b, f, t, flinch_move, {"held_item_cast_id": 13}, {})
	var own_rock: Array = b._pending_markers.filter(func(e: Dictionary) -> bool: return bool(e.get("kings_rock", false)))
	_item_check(id, own_rock.is_empty(), "a move that already flinches does not get an extra item roll")
	b._pending_markers.clear()
	# 精神力 / 密探斗篷 / 睡眠 / 已畏缩 / 保护期
	for case_name in ["inner_focus", "cloak", "sleep", "frozen", "stench", "already_flinched", "guard"]:
		_reset()
		f.held_item = id
		if case_name == "inner_focus":
			t.ability_id = 39
		elif case_name == "cloak":
			t.held_item = "covertcloak"
		elif case_name == "sleep":
			t.major = "睡眠"
			t.effects["睡眠"] = 240
		elif case_name == "frozen":
			t.major = "冰冻"
			t.effects["冰冻"] = 240
		elif case_name == "stench":
			f.ability_id = 1
		elif case_name == "already_flinched":
			t.effects["畏缩"] = 20
		elif case_name == "guard":
			t.flinch_guard = 90
		b.condition_rng.seed = _seed_for_chance(true, 10)
		Status.queue_hit(b, f, t, move, {"held_item_cast_id": 14}, {})
		var blocked_rock: Array = b._pending_markers.filter(func(e: Dictionary) -> bool: return bool(e.get("kings_rock", false)))
		_item_check(id, blocked_rock.is_empty(), "%s blocks the extra flinch check" % case_name)
		b._pending_markers.clear()


func test_mirrorherb() -> void:
	var id := "mirrorherb"
	# 破壳：只复制正项
	_reset()
	t.held_item = id
	f.stages.attack = 0
	var shell := {"name": "破壳", "type": "normal", "category": "status",
		"self_stages": {"attack": 2, "defense": -1, "special_attack": 2, "special_defense": -1, "speed": 2}}
	b._queue_hit_stages({"source": f, "target": t, "move": shell, "cast": {}})
	b._apply_frame_effects()
	_item_check(id, int(f.stages.attack) == 2 and int(f.stages.speed) == 2 and int(f.stages.defense) == -1
		and int(t.stages.attack) == 2 and int(t.stages.special_attack) == 2 and int(t.stages.speed) == 2
		and int(t.stages.defense) == 0 and int(t.stages.special_defense) == 0 and t.held_item == "",
		"copies only the actual positive gains from Shell Smash and consumes (t stages=%s)" % str(t.stages))
	# 速度 +5 的高速移动只复制实际 +1，双方持有不递归
	_reset()
	f.held_item = id
	t.held_item = id
	f.stages.speed = 0
	t.stages.speed = 5
	var agility := {"name": "高速移动", "type": "psychic", "category": "status", "self_stages": {"speed": 2}}
	b._queue_hit_stages({"source": f, "target": f, "move": agility, "cast": {}})
	b._apply_frame_effects()
	_item_check(id, int(f.stages.speed) == 2 and int(t.stages.speed) == 6 and t.held_item == "" and f.held_item == id,
		"at +5 speed Agility only copies the actual +1; both holders do not recurse (f=%d t=%d f_item=%s)" % [
			int(f.stages.speed), int(t.stages.speed), f.held_item])
	# 全部满阶不消耗
	_reset()
	t.held_item = id
	t.stages.speed = 6
	var agility2 := {"name": "高速移动", "type": "psychic", "category": "status", "self_stages": {"speed": 2}}
	b._queue_hit_stages({"source": f, "target": f, "move": agility2, "cast": {}})
	b._apply_frame_effects()
	_item_check(id, t.held_item == id and t.stages.speed == 6, "no room to copy means the herb is not consumed")
	# 对手总阶级不等于该批增长量
	_reset()
	t.held_item = id
	t.stages.attack = 4
	var growl := {"name": "剑舞", "type": "normal", "category": "status", "self_stages": {"attack": 2}}
	b._queue_hit_stages({"source": f, "target": f, "move": growl, "cast": {}})
	b._apply_frame_effects()
	_item_check(id, int(t.stages.attack) == 6 and t.held_item == "", "copies the +2 gained, not the target's total stage")


func test_covertcloak() -> void:
	var id := "covertcloak"
	var damage_move := _plain_move("ground", "physical", 80.0)
	# 挡重踏降速（仍造成伤害）
	_reset()
	t.held_item = id
	t.panel[0] = 4000
	t.hp = 4000
	var hit := _hit(f, t, damage_move)
	var cast: Dictionary = hit.cast if hit.has("cast") else {}
	var bulldoze := {"name": "重踏", "type": "ground", "category": "physical", "power": 60.0,
		"always_hits": true, "target_stages": {"speed": -1}}
	Status.queue_hit(b, f, t, bulldoze, {"held_item_cast_id": 21}, {})
	b._queue_hit_stages({"source": f, "target": t, "move": bulldoze, "cast": {"held_item_cast_id": 21}})
	b._apply_frame_effects()
	_item_check(id, int(hit.hp_loss) > 0 and int(t.stages.speed) == 0,
		"blocks Bulldoze speed drop while damage still applies (dmg=%d speed=%d)" % [int(hit.hp_loss), int(t.stages.speed)])
	# 挡雷电拳麻痹（追加效果）
	var thunder := {"name": "雷电拳", "type": "electric", "category": "physical", "power": 75.0,
		"always_hits": true, "contact": true, "punch": true,
		"official_secondary": {"ailment_chance": 100, "meta_ailment_id": 1}}
	_reset()
	t.held_item = id
	t.panel[0] = 4000
	t.hp = 4000
	b.condition_rng.seed = _seed_for_chance(true, 100)
	Status.queue_hit(b, f, t, thunder, {"held_item_cast_id": 22}, {})
	b._apply_frame_effects()
	_item_check(id, t.major == "", "blocks Thunder Punch's paralysis secondary")
	# 对照：无斗篷会麻痹
	_reset()
	t.panel[0] = 4000
	t.hp = 4000
	b.condition_rng.seed = _seed_for_chance(true, 100)
	Status.queue_hit(b, f, t, thunder, {"held_item_cast_id": 22}, {})
	b._apply_frame_effects()
	_item_check(id, t.major == "麻痹", "control without the cloak applies paralysis")
	# 挡咬住畏缩
	var bite := {"name": "咬住", "type": "dark", "category": "physical", "power": 60.0,
		"always_hits": true, "contact": true, "official_secondary": {"flinch_chance": 100}}
	_reset()
	t.held_item = id
	b.condition_rng.seed = _seed_for_chance(true, 100)
	Status.queue_hit(b, f, t, bite, {"held_item_cast_id": 23}, {})
	b._apply_frame_effects()
	_item_check(id, not t.effects.has("畏缩"), "blocks Bite's flinch secondary")
	# 不挡纯变化招式（吐丝降速 / 电磁波麻痹）
	_reset()
	t.held_item = id
	var string_shot := {"name": "吐丝", "type": "bug", "category": "status", "target_stages": {"speed": -2}}
	b._queue_hit_stages({"source": f, "target": t, "move": string_shot, "cast": {"held_item_cast_id": 24}})
	b._apply_frame_effects()
	var thunder_wave := {"name": "电磁波", "type": "electric", "category": "status",
		"official_secondary": {"ailment_chance": 100, "meta_ailment_id": 1}}
	b.condition_rng.seed = _seed_for_chance(true, 100)
	Status.queue_hit(b, f, t, thunder_wave, {"held_item_cast_id": 25}, {})
	b._apply_frame_effects()
	_item_check(id, int(t.stages.speed) == -2 and t.major == "麻痹",
		"status moves String Shot and Thunder Wave are not blocked (speed=%d major=%s)" % [int(t.stages.speed), t.major])
	_reset()
	t.held_item = id
	f.held_item = "gripclaw"
	Status.queue_hit(b,f,t,{"name":"火焰旋涡","category":"special","type":"fire"}, {}, {})
	b._apply_frame_effects()
	_item_check(id, t.effects.get("束缚") == 4200, "primary trapping survives Cloak and keeps Grip Claw duration")
	# 保留伤害、削体、破防与攻击者自身代价
	_reset()
	t.held_item = id
	t.panel[0] = 4000
	t.hp = 4000
	t.stamina = 5.0
	f.held_item = "lifeorb"
	f.panel[0] = 855
	f.hp = 855
	var body_cast := {}
	var body_hit := _hit_with_cast(f, t, _contact_move("normal", 100.0), body_cast)
	_item_check(id, int(body_hit.hp_loss) > 0 and t.stamina < 5.0 and t.stamina <= 0.0 and f.hp < 855,
		"damage, stamina break and attacker's Life Orb cost remain (dmg=%d stamina=%.1f atk_hp=%d)" % [int(body_hit.hp_loss), t.stamina, f.hp])
	# 不屏蔽防守方特性被动（粗糙皮肤）
	_reset()
	t.held_item = id
	t.ability_id = 24
	t.panel[0] = 5000
	t.hp = 5000
	f.panel[0] = 600
	f.hp = 600
	var rough_hit := _hit_with_cast(f, t, _contact_move(), {})
	_item_check(id, rough_hit.has("indirect") and int(rough_hit.indirect) == 75, "does not suppress Rough Skin passive (indirect=%s)" % str(rough_hit.get("indirect", 0)))


func test_abilityshield() -> void:
	var id := "abilityshield"
	# 破格类无视：地面招式对飘浮（26）
	var ground_move := _plain_move("ground", "physical", 80.0)
	_reset()
	f.ability_id = 104
	t.ability_id = 26
	t.panel[0] = 4000
	t.hp = 4000
	var exposed: int = int(_hit(f, t, ground_move)["hp_loss"])
	_reset()
	f.ability_id = 104
	t.ability_id = 26
	t.held_item = id
	t.panel[0] = 4000
	t.hp = 4000
	var shielded: int = int(_hit(f, t, ground_move)["hp_loss"])
	_item_check(id, exposed > 0 and shielded == 0, "Mold Breaker bypasses Levitate only without the shield (with=%d without=%d)" % [shielded, exposed])
	# 化学变化气体压制
	_reset()
	t.native_ability = 256
	t.ability_id = 256
	f.ability_id = 26
	f.held_item = id
	b._sync_gas()
	_item_check(id, not f.gas_suppressed and f.ability_id == 26, "Ability Shield prevents Neutralizing Gas suppression")
	_reset()
	t.native_ability = 256
	t.ability_id = 256
	f.ability_id = 26
	b._sync_gas()
	_item_check(id, f.gas_suppressed and f.ability_id == 0, "control: gas suppresses an unprotected ability")
	# 复制特性（36）被护具阻止
	_reset()
	t.native_ability = 26
	t.ability_id = 26
	f.native_ability = 36
	f.ability_id = 36
	f.held_item = id
	b._on_ability_entry(f, t)
	_item_check(id, f.ability_id == 36 and f.trace_original == -1, "Trace cannot copy while the shield is held")
	# 变身是例外，复制的新特性受保护
	_reset()
	t.native_ability = 26
	t.ability_id = 26
	f.ability_id = 22
	f.held_item = id
	b._copy_form(f, t)
	_item_check(id, f.ability_id == 26, "Transform copies Levitate even while shielded")
	t.ability_id = 104
	_item_check(id, int(_hit(t, f, ground_move).hp_loss) == 0, "copied Levitate remains shielded against Mold Breaker")
	b._restore_form(f)
	_item_check(id, f.ability_id == 22, "restore non-default shielded ability after Transform")
	_reset(22, 26)
	b._copy_form(f, t)
	_item_check(id, f.ability_id == 26, "control: Transform takes the opponent's ability")
	b._restore_form(f)
	_reset(36, 26)
	b._on_ability_entry(f, t)
	_item_check(id, f.ability_id == 26, "control: Trace copies Levitate")
	for shielded_target in [false, true]:
		var item := id if shielded_target else ""
		_reset(104, 21)
		t.held_item = item
		b._dragon_tail_swap({"source":f, "target":t})
		_item_check(id, b._trainer_entrance.swaps[1].is_empty() == shielded_target, "Dragon Tail vs Suction Cups shield=%s" % shielded_target)
		_reset(104, 43)
		t.held_item = item
		var hits: Array[Dictionary] = []
		b._release_status(f,t,{"name":"灭亡之歌","category":"status"},hits)
		_item_check(id, t.effects.has("灭亡之歌") != shielded_target, "Perish Song vs Soundproof shield=%s" % shielded_target)
		_reset(104, 6)
		t.held_item = item
		_item_check(id, b._damp_blocks(f,t,{"name":"大爆炸"}) == shielded_target, "Explosion vs Damp shield=%s" % shielded_target)
		_reset(104, 147)
		t.held_item = item
		b.hit_rng.seed = _seed_for_accuracy_roll(60)
		var status_move := {"name":"吐丝","category":"status","accuracy":100}
		var passed: bool = b._passes_accuracy({"source":f,"target":t,"move":status_move,"cast":{}})
		_item_check(id, passed != shielded_target, "roll 60 vs Wonder Skin shield=%s" % shielded_target)
		_reset(104, 29)
		t.held_item = item
		status_move.target_stages = {"speed":-2}
		b._queue_hit_stages({"source":f,"target":t,"move":status_move,"cast":{}})
		b._apply_frame_effects()
		_item_check(id, t.stages.speed == (0 if shielded_target else -2), "String Shot vs Clear Body shield=%s" % shielded_target)
		_reset(104, 20)
		t.held_item = item
		_item_check(id, Status.apply(b,t,"混乱",f) != shielded_target, "confusion vs Own Tempo shield=%s" % shielded_target)
		_reset(104, 19)
		t.held_item = item
		Status.queue_hit(b,f,t,{"name":"咬住","category":"physical","official_secondary":{"flinch_chance":100}}, {}, {})
		b._apply_frame_effects()
		_item_check(id, t.effects.has("畏缩") != shielded_target, "flinch vs Shield Dust shield=%s" % shielded_target)
	# 不保护能力阶级（威吓仍降攻）
	_reset()
	f.held_item = id
	f.stages.attack = 0
	b._queue_passive(f, {"attack": -1})
	var before: int = int(f.stages.attack)
	b._apply_frame_effects()
	_item_check(id, int(f.stages.attack) == -1, "stage drops still apply (attack %d -> %d)" % [before, int(f.stages.attack)])


func _seed_for_range(lo: int, hi: int, wanted: int) -> int:
	var probe := RandomNumberGenerator.new()
	for s in range(1, 50000):
		probe.seed = s
		if probe.randi_range(lo, hi) == wanted:
			return s
	return -1


func test_loadeddice() -> void:
	var id := "loadeddice"
	var weights := {2: 35, 3: 35, 4: 15, 5: 15}
	_item_check(id, b._projectile_count({"hit_weights": weights}, 0, {"loaded_dice_count": 4}) == 4
		and b._projectile_count({"hit_weights": weights}, 0, {"loaded_dice_count": 5}) == 5
		and b._projectile_count({"hit_weights": {3: 100}}, 0, {}) == 3
		and b._projectile_count({"hit_weights": weights}, 92, {}) == 5,
		"Loaded Dice count helper: 4/5 override, fixed 3-hit stays 3, Skill Link stays 5")
	var observed := {}
	for wanted in [4, 5]:
		var seed_value := _seed_for_range(4, 5, wanted)
		_reset()
		f.held_item = id
		var move := _equip(f, "water_shuriken", 0)
		b.hit_rng.seed = seed_value
		var result := _drive_cast(0, 80)
		var rolls: Array = b.held_item_event_log.filter(func(e: Dictionary) -> bool: return String(e.get("cause", "")) == "loaded_dice_roll")
		var rolled := int(rolls[0].get("count", 0)) if not rolls.is_empty() else 0
		observed[wanted] = rolled
		_item_check(id, bool(result.released) and rolled == wanted and f.held_item == id,
			"Water Shuriken roll branch %d produced %d and keeps the dice" % [wanted, rolled])
	_item_check(id, observed.get(4, 0) == 4 and observed.get(5, 0) == 5, "both 4-hit and 5-hit branches reachable")
	# 固定三发招式不被改写
	_reset()
	f.held_item = id
	var fixed := _equip(f, "water_shuriken_ash", 0)
	b.hit_rng.seed = 7
	var fixed_result := _drive_cast(0, 80)
	var fixed_rolls: Array = b.held_item_event_log.filter(func(e: Dictionary) -> bool: return String(e.get("cause", "")) == "loaded_dice_roll")
	_item_check(id, bool(fixed_result.released) and fixed_rolls.is_empty()
		and b._projectile_count(fixed, 0, {}) == 3,
		"fixed 3-hit multi-hit move is unchanged by Loaded Dice")

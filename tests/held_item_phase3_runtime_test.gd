extends "res://tests/held_item_phase3_base.gd"

const Arena = preload("res://scenes/playtest/arena_art.gd")

func _report() -> void:
	print("RUNTIME checks=%d failures=%d" % [checks, fails])


func run_batch() -> void:
	for power: int in [40, 80, 120]:
		_choice_wait(power)
	for key: String in ["water_gun", "swift"]:
		for computer: bool in [false, true]:
			_diagonal(key, computer)
	_clash()
	_boundaries()
	_combinations()


func _choice_wait(power: int) -> void:
	_reset()
	b._base_speeds[f] = 100
	f.held_item = "讲究头带"
	b._update_effective_speed(f)
	var move := _equip(f, "pound")
	move.power = power
	move.erase("cooldown_power")
	move.erase("cooldown_multiplier")
	var expected: int = {40: 240, 80: 420, 120: 600}[power]
	b.advance(Vector2.ZERO, false, [0])
	for i in 60:
		if f.cooldowns[0] > 0:
			break
		b.advance(Vector2.ZERO, false, [])
	var started: int = b.frame_number
	var origin: Vector2 = f.position
	var total: int = f.cooldown_totals[0]
	var ready_to_swap := false
	var illegal := false
	for i in expected + 2:
		if f.cooldowns[0] == 0:
			break
		illegal = illegal or b._needs_struggle_for(f) or b._slot_item_usable(f, 1)
		ready_to_swap = ready_to_swap or b.can_switch_party()
		b.advance(Vector2.DOWN if i < 45 else Vector2.ZERO, false, [1])
	var elapsed: int = b.frame_number - started
	var distance := origin.distance_to(f.position)
	print("CHOICE power=%d total=%d waited=%d movement=%.2f switch=%s bypass=%s" %
		[power, total, elapsed, distance, ready_to_swap, illegal])
	_check(total == expected and elapsed == expected and distance > 10 and ready_to_swap
		and not illegal and f.choice_lock_move == move.name, "Choice wait %d" % power)


func _corners() -> void:
	_reset()
	f.position = Arena.FLOOR.position
	t.position = Arena.FLOOR.end
	for who in [f, t]:
		who.hit_retreat_left = 0
		who.hit_retreat_pending = false
		b._base_speeds[who] = 100
		b._update_effective_speed(who)


func _diagonal(key: String, computer: bool) -> void:
	_corners()
	var source = t if computer else f
	var target = f if computer else t
	source.held_item = "生命宝珠"
	var move := _equip(source, key)
	var delta: Vector2 = target.position - source.position
	for slot in range(1, source.moves.size()):
		source.pp_left[slot] = 0
	var hp: int = target.hp
	var cost: int = source.hp
	var slot: int = b._computer_attack_slot(delta.length(), delta) if computer else 0
	b.advance(Vector2.ZERO, false, [] if computer else [slot], Vector2.ZERO, [slot] if computer else [])
	_check(slot == 0 and source.action_slot == 0, key + " corner start")
	for i in 300:
		b.advance(Vector2.ZERO, false, [])
	print("DIAGONAL %s AI=%s range=%.2f loss=%d orb=%d" %
		[move.name, computer, delta.length(), hp-target.hp, cost-source.hp])
	_check(hp > target.hp and cost-source.hp == floori(cost / 10.0)
		and b.projectiles.is_empty(), key + " hit and charge once")


func _clash() -> void:
	_corners()
	f.held_item = "生命宝珠"
	t.held_item = "吃剩的东西"
	t.hp -= 100
	for who in [f, t]:
		_equip(who, "water_gun")
	var hp: int = t.hp
	b.advance(Vector2.ZERO, false, [0], Vector2.ZERO, [0])
	for i in 180:
		if not b.ranged_clashes.is_empty():
			break
		b.advance(Vector2.ZERO, false, [])
	_check(not b.ranged_clashes.is_empty(), "equal shots enter clash")
	var at: Vector2 = f.position
	t.item_clock = 599
	var duration := 0
	while not b.ranged_clashes.is_empty() and duration < 170:
		b.advance(Vector2.RIGHT, false, [])
		duration += 1
	print("CLASH duration=%d orb=%d heal=%d" % [duration, f.panel[0]-f.hp, t.hp-hp])
	_check(duration == 150 and f.position == at and f.hp == f.panel[0]
		and t.hp-hp == floori(t.panel[0]/16.0) and b.projectiles.is_empty(), "tie and active clock")
	b.advance(Vector2.RIGHT, false, [])
	_check(f.position != at, "movement resumes")


func _combinations() -> void:
	for reverse in [false, true]:
		_reset()
		var attacker = t if reverse else f
		var defender = f if reverse else t
		attacker.held_item = "ejectpack"
		defender.held_item = "redcard"
		_hit(attacker, defender, _move("normal"))
		b._apply_attack_stage_changes(attacker, {"defense":-1, "special_defense":-1},
			false, 0, attacker, "close_combat")
		_check(b._item_swap_requests.size() == 2, "both Red Card and Pack eligible")
		b._resolve_item_swaps()
		print("SWAP reverse=%s card=%s pack=%s" % [reverse, defender.held_item, attacker.held_item])
		_check(defender.held_item == "" and attacker.held_item == "ejectpack"
			and not b._trainer_entrance.swaps[int(reverse)].is_empty(), "Red Card supersedes Pack")

	_reset(0, 46)
	f.held_item = "leppaberry"
	_equip(f, "water_gun", 1)
	f.pp_left[0] = 0
	f.pp_left[1] = 2
	var result := _drive_cast(1)
	print("PRESSURE last 2 PP -> %d CD=%d" % [f.pp_left[1], f.cooldowns[1]])
	_check(result.released and f.held_item == "" and f.pp_left[0] == 0
		and f.pp_left[1] == 10 and f.cooldowns[1] > 0, "Pressure before Leppa")
	for i in 100:
		b.advance(Vector2.ZERO, false, [])

	for item in ["leftovers", "blacksludge"]:
		_reset()
		_set_species_id_with_types(f, ATK_ID, ["poison"])
		f.held_item = item
		f.hp -= 1
		f.effects["回复封锁"] = 30
		f.item_clock = 599
		b._tick_held_item(f)
		_check(f.hp == f.panel[0]-1 and f.item_clock == 0, item + " blocked cycle")
		f.effects.erase("回复封锁")
		f.item_clock = 599
		b._tick_held_item(f)
		_check(f.hp == f.panel[0], item + " capped heal")

	_reset()
	f.held_item = "normalgem"
	var cast := {}
	var losses := []
	for i in 5:
		losses.append(_hit_with_cast(f, t, _move("normal"), cast).hp_loss)
	print("GEM losses=", losses)
	_check(losses == [21, 21, 21, 21, 21] and f.held_item == "", "five gem hits one charge")
	_reset(182)
	t.hit_retreat_left = 0
	t.hit_retreat_pending = false
	f.hit_retreat_left = 0
	f.hit_retreat_pending = false
	f.held_item = "normalgem"
	t.position = f.position + Vector2(24, 0)
	_equip(f, "pound")
	var converted := _drive_cast(0)
	print("PIXILATE released=%s loss=%d item=%s" % [converted.released, t.panel[0]-t.hp, f.held_item])
	_check(converted.released and t.hp < t.panel[0] and f.held_item == "normalgem",
		"Pixilate converted hit keeps gem")

	for ability in [62, 95, 90]:
		_reset(ability)
		f.panel[0] = 800
		f.hp = 500
		f.held_item = "toxicorb" if ability == 90 else "flameorb"
		b._base_speeds[f] = 100
		b._update_effective_speed(f)
		var base_damage: int = _hit(f, t, _move("normal")).hp_loss
		for i in 180:
			b.advance(Vector2.ZERO, false, [])
		if ability == 90:
			for i in 600:
				b.advance(Vector2.ZERO, false, [])
			_check(f.major == "剧毒" and f.hp == 600 and f.toxic == 2, "Poison Heal first toxic tick")
		elif ability == 95:
			_check(f.major == "灼伤" and f.panel[5] == 150, "Quick Feet speed")
		else:
			var damage: int = _hit(f, t, _move("normal")).hp_loss
			_check(f.major == "灼伤" and damage > base_damage, "Guts without burn penalty")
			print("GUTS physical=%d -> %d" % [base_damage, damage])
		print("ORB ability=%d status=%s hp=%d speed=%d toxic=%d" % [
			ability, f.major, f.hp, f.panel[5], f.toxic])

	_reset()
	for member in b.player_party + b.enemy_party:
		member.hp = 0
	f.hp = 1
	t.hp = 1
	f.held_item = "lifeorb"
	t.position = f.position + Vector2(24, 0)
	_equip(f, "pound")
	for i in 40:
		b.advance(Vector2.ZERO, false, [0] if i == 0 else [])
		if not b.result.is_empty():
			break
	print("DRAW result=%s hp=%d/%d" % [b.result, f.hp, t.hp])
	_check(f.hp == 0 and t.hp == 0 and b.result == "平局", "last pair simultaneous knockout")


func _boundaries() -> void:
	_corners()
	for who in [f, t]:
		who.held_item = "normalgem"
		_equip(who, "swift")
	b.advance(Vector2.ZERO, false, [0], Vector2.ZERO, [0])
	var clashed := false
	for i in 320:
		b.advance(Vector2.ZERO, false, [])
		clashed = clashed or not b.ranged_clashes.is_empty()
	print("GEM CLASH met=%s items=%s/%s" % [clashed, f.held_item, t.held_item])
	_check(clashed and b.ranged_clashes.is_empty() and f.held_item == "normalgem"
		and t.held_item == "normalgem", "normal gems survive pure clash")

	_reset()
	f.held_item = "normalgem"
	t.dodge_clock = 4
	var shot := _move("normal", "special", 60, {"kind":"projectile"})
	b._apply_hit({"source":f, "target":t, "move":shot, "cast":{}, "critical_result":_no_crit()}, false, f.hp, true)
	_check(f.held_item == "normalgem" and t.hp == t.panel[0], "Shift before gem")

	_reset()
	_set_species_id_with_types(t, DEF_ID, ["ghost", "rock"])
	t.held_item = "ringtarget"
	var reduced: int = _hit(f, t, _move("normal")).hp_loss
	_set_species_id_with_types(t, DEF_ID, ["rock"])
	t.held_item = ""
	var rock: int = _hit(f, t, _move("normal")).hp_loss
	print("RING Ghost/Rock=%d Rock=%d" % [reduced, rock])
	_check(reduced == rock and rock > 0 and rock < 17, "Ring Target keeps Rock resistance")
	_reset(0, 11)
	t.held_item = "ringtarget"
	t.panel[0] = 800
	t.hp = 100
	_hit(f, t, _move("water", "special"))
	_check(t.hp == 300, "Water Absorb unaffected by Ring Target")

	for item in ["figyberry", "wikiberry", "magoberry", "aguavberry", "iapapaberry", "starfberry", "micleberry"]:
		_reset(0, UNNERVE)
		f.held_item = item
		f.hp = 1
		b._tick_held_item(f)
		_check(f.held_item == item, item + " actual Unnerve block")
		t.ability_id = 0
		b._tick_held_item(f)
		_check(f.held_item == "", item + " rechecked after Unnerve ends")
	print("UNNERVE rechecked five flavor berries, Starf and Micle")

extends SceneTree
## End-to-end coverage for the two new Leaf Blade-style contact moves.
const BattleScene = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
const Fighter = preload("res://scenes/playtest/fighter.gd")
var failures := 0
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func _fixture(attacker: int, defender: int = 143):
	var b = BattleScene.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var ours: Array[int] = [attacker]
	var theirs: Array[int] = [defender, 258]
	b.setup_teams(ours, theirs)
	b.finish_entrance()
	b.player.position = Vector2(230, 560)
	b.enemy.position = Vector2(1510, 560)
	b.player.ability_id = 0
	b.enemy.ability_id = 0
	b.hit_rng.seed = 0
	return b

func _drive(b, slot: int, mode: String = "") -> Dictionary:
	var contact := -1
	var launched := false
	var pursued := false
	var moved := 0.0
	var direction_changed := false
	var damage_frames := 0
	var events := {"hit":0,"defense_down":0,"recoil":0, "recoil_amount":0}
	var trail_exact := true
	var old_trace := false
	var move_id: int = b.player.moves[slot].official_move_id
	var initial_hp: int = b.enemy.hp
	var original_target: Fighter = b.enemy
	for i in 116:
		var prior: Vector2 = b.player.position
		var hp: int = original_target.hp
		var defense: int = original_target.stages.defense
		var caster_hp: int = b.player.hp
		# Keep the target visible but airborne on the contact tick.
		if mode == "air" and contact >= 0: b.enemy.height = 90.0
		if mode == "swap" and launched and i > 4 and b._trainer_entrance.swaps[1].is_empty() and b.enemy == original_target:
			b._begin_swap(1, 1)
		b.advance(Vector2.LEFT if i == 0 else Vector2.ZERO, false, [slot] if i == 0 else [],
			Vector2.DOWN if mode == "turn" and launched else Vector2.ZERO, [0] if mode == "protect" and i == 17 else [],
			false, false, mode == "dodge" and contact >= 0 and i == contact + 8)
		if i == 0:
			_check(b.player.pending_cast.get("rush_target") == original_target, "windup remembers exact opposing fighter")
		launched = launched or b.player.pending_cast.has("rush_launch_frame")
		if b.player.lock_dash_pose in [Fighter.LockDashPose.DASH, Fighter.LockDashPose.CLOSE]:
			var step: Vector2 = b.player.position - prior
			moved += step.length()
			direction_changed = direction_changed or absf(step.y) > 1.0
		pursued = pursued or b.player.lock_dash_pose == Fighter.LockDashPose.CLOSE
		if contact < 0 and b.player.lock_dash_pose == Fighter.LockDashPose.CLOSE: contact = i
		if original_target.hp < hp: damage_frames += 1
		for event: Dictionary in b._four_events:
			if event.id != move_id or event.start != b.frame_number: continue
			match event.phase:
				&"hit":
					events.hit += 1
					_check(original_target.hp < hp, "VFX hit occurs only on paid HP contact")
				&"defense_down":
					events.defense_down += 1
					_check(original_target.stages.defense < defense and int(event.params.delta) == int(original_target.stages.defense) - defense,
						"Armor flakes are tied to the actual confirmed defense delta")
				&"recoil":
					events.recoil += 1
					events.recoil_amount += int(event.params.amount)
					_check(caster_hp - b.player.hp == int(event.params.amount), "Electric recoil VFX reports exactly the paid fraction")
		var trace: Dictionary = b._four_trails.get(Vector2i(move_id,0), {})
		if not trace.is_empty() and trace.last == b.frame_number:
			old_trace = true
			trail_exact = trail_exact and trace.tail.back().is_equal_approx(b.player.position) and trace.tail[-2].is_equal_approx(prior)
		while b.impact_beat.step(): pass
	return {"damage":initial_hp-original_target.hp,"steps_with_damage":damage_frames,
		"approach":moved,"turned":direction_changed,"close":pursued,"events":events,"trail_exact":trail_exact and old_trace}

func _run() -> void:
	var specs := {"razor_shell":[341, 534, 75, 95, 10], "wild_charge":[309, 528, 90, 100, 15]}
	var configured := true
	for key: String in specs:
		var move := Roster.get_move(key)
		var spec: Array = specs[key]
		var ok: bool = move.kind == "dash" and move.get("locked_dash",false) and move.get("requires_height_contact",false)
		_check(ok, key + ": dedicated full-field height-aware locked dash")
		configured = configured and ok
		_check(move.official_move_id == spec[1] and move.power == spec[2] and move.accuracy == spec[3] and move.pp == spec[4], key + ": source values kept")
	_check(Roster.get_move("razor_shell").get("stage_chance",0) == 50, "Razor Shell has 50% defense down")
	_check(Roster.get_move("wild_charge").get("recoil_fraction",0.0) == 0.25, "Wild Charge has 25% recoil")
	if not configured:
		_finish()
		return

	for key: String in specs:
		var entry: Array = specs[key]
		for mode: String in ["turn","dodge","air","swap"]:
			var b = _fixture(entry[0])
			var slot: int = b.player.species.moves.find(key)
			var hp0: int = b.player.hp
			var pp: int = b.player.pp_left[slot]
			# Isolate evasion/height/swap validation from Razor Shell's natural accuracy roll.
			b.player.moves[slot] = b.player.moves[slot].duplicate()
			b.player.moves[slot].accuracy = 0
			var end := _drive(b,slot,mode)
			_check(b.player.pp_left[slot] == pp-1, key + "/" + mode + ": exactly one PP")
			if mode == "turn":
				_check(end.damage > 0 and end.steps_with_damage == 1 and end.approach > 1050.0 and end.turned, key + ": pursues changing target over a full court, single impact")
				_check(end.trail_exact and end.events.hit == 1, key + ": trail samples real positions and the hit overlay appears once")
				if key == "wild_charge":
					_check(hp0-b.player.hp == maxi(1,roundi(end.damage * 0.25)), "Wild Charge pays only real HP loss")
					_check(not b.enemy.major == "麻痹", "Wild Charge adds no paralysis")
			else:
				_check(end.damage == 0 and hp0 == b.player.hp and b.enemy.hp == b.enemy.panel[0], key + "/" + mode + ": no damage, retarget, or recoil")
				_check(end.events.hit == 0 and end.events.defense_down == 0 and end.events.recoil == 0, key + "/" + mode + ": no false hit visuals")
			b.free()

	# Commit at launch without turning lock-on into always-hit. A deterministic
	# evasion-heavy real 95%-accuracy cast can still miss by the common rules.
	var accuracy_misses := 0
	for seed in 9:
		var b = _fixture(341)
		var slot: int = b.player.species.moves.find("razor_shell")
		b.player.stages.accuracy = -Fighter.ATTACK_STAGE_LIMIT
		b.hit_rng.seed = seed
		var pp: int = b.player.pp_left[slot]
		var outcome := _drive(b,slot)
		if outcome.damage == 0:
			accuracy_misses += 1
			_check(outcome.approach > 1000.0 and outcome.events.hit == 0 and outcome.events.defense_down == 0 and b.player.pp_left[slot] == pp-1,
				"Accuracy miss still spends PP, with full pursuit but no false contact art")
		b.free()
	_check(accuracy_misses > 0 and accuracy_misses < 9, "Razor Shell still uses the normal accuracy roll")

	# Real HP loss is clipped to remaining HP, and common recoil exemptions still apply.
	for mode: String in ["overkill","fatal_recoil","rock_head","magic_guard","substitute","immune","protect"]:
		var b = _fixture(309, 260 if mode == "immune" else 143)
		var slot: int = b.player.species.moves.find("wild_charge")
		b.player.ability_id = 69 if mode == "rock_head" else (98 if mode == "magic_guard" else 0)
		if mode == "overkill": b.enemy.hp = 11
		if mode == "fatal_recoil": b.player.hp = 2
		if mode == "substitute": b.enemy.substitute_hp = 300
		if mode == "protect":
			b.enemy.position = b.player.position + Vector2.RIGHT * 47.0
			b.enemy.moves[0] = Roster.get_move("protect")
		var hp0: int = b.player.hp
		var hp1: int = b.enemy.hp
		var outcome := _drive(b,slot,mode)
		if mode == "overkill":
			_check(b.enemy.hp == 0 and hp0-b.player.hp == 3 and outcome.events.recoil_amount == 3, "overkill recoil uses 11 actual HP")
		elif mode == "fatal_recoil":
			_check(b.player.hp == 0 and outcome.events.recoil == 1 and outcome.events.recoil_amount == 2, "fatal recoil draws one event for the actual final 2 HP")
		elif mode in ["rock_head","magic_guard"]:
			_check(b.enemy.hp < hp1 and hp0 == b.player.hp and outcome.events.recoil == 0, mode + " prevents recoil and its VFX, not damage")
		else:
			_check(b.enemy.hp == hp1 and hp0 == b.player.hp and outcome.events.recoil == 0 and outcome.events.hit == 0, mode + " pays no recoil and spawns no confirmed hit")
		b.free()

	# Deterministic randomized roll sweep on the real stage queue; stage changes
	# wait for successful HP contact and respect Clear Body and the lower bound.
	var dropped := 0
	for seed in 20:
		var b = _fixture(341)
		var slot: int = b.player.species.moves.find("razor_shell")
		b.player.moves[slot] = b.player.moves[slot].duplicate()
		b.player.moves[slot].accuracy = 0
		b.hit_rng.seed = seed
		var out := _drive(b, slot)
		_check(out.damage > 0 and b.enemy.stages.defense in [-1,0], "Razor Shell only lowers by one stage")
		_check(out.events.defense_down == int(b.enemy.stages.defense == -1), "Razor Shell proc graphics must match actual defense drops")
		dropped += int(b.enemy.stages.defense == -1)
		b.free()
	_check(dropped > 2 and dropped < 18, "Razor Shell hits both sides of 50% chance")
	for mode: String in ["clear_body","stage_floor","substitute","contrary","sheer_force"]:
		var b = _fixture(341)
		var slot: int = b.player.species.moves.find("razor_shell")
		b.player.moves[slot] = b.player.moves[slot].duplicate()
		b.player.moves[slot].accuracy = 0
		b.player.moves[slot].stage_chance = 100
		if mode == "clear_body": b.enemy.ability_id = 29
		if mode == "contrary": b.enemy.ability_id = 126
		if mode == "sheer_force": b.player.ability_id = 125
		if mode == "stage_floor": b.enemy.stages.defense = -Fighter.ATTACK_STAGE_LIMIT
		if mode == "substitute": b.enemy.substitute_hp = 300
		var before: int = b.enemy.stages.defense
		var outcome := _drive(b,slot)
		var expected := before+1 if mode == "contrary" else before
		_check(b.enemy.stages.defense == expected and outcome.events.defense_down == 0, mode + " creates no false Defense-drop overlay")
		b.free()
	_finish()

func _finish() -> void:
	print("RAZOR SHELL / WILD CHARGE runtime: ",checks," checks; ",failures," failed")
	await create_timer(0.2,true,false,true).timeout
	quit(int(failures != 0))

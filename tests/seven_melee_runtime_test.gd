extends SceneTree

const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
var checks := 0
var failures := 0
var seen: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func _fixture(move: String, reserve := true):
	seen.clear()
	var b = Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var attackers: Array[int] = [286, 330]
	var defenders: Array[int] = [252]
	if reserve: defenders.append(255)
	b.setup_teams(attackers, defenders)
	b.finish_entrance()
	b.player.position = Vector2(450, 600)
	b.enemy.position = Vector2(1250, 600)
	b.player.moves = b.player.moves.duplicate()
	b.player.moves[0] = Roster.get_move(move)
	b.player.reset_pp(true)
	return b



func _observe(b) -> void:
	for event in b._seven_events:
		seen["%d:%s" % [event.id, str(event.phase)]] = true


func _steps(b, frames: int, direction := Vector2.ZERO) -> void:
	for f in frames:
		b.advance(Vector2.ZERO, false, [], direction)
		_observe(b)


func _cast(b) -> void:
	b.advance(Vector2.ZERO, false, [0])
	_observe(b)


func _run() -> void:
	for id in ["focus_punch","dragon_tail","meteor_mash"]:
		_check(Roster.get_move(id).get("locked_dash",false), id+" configured as real chase")
	var b = _fixture("focus_punch")
	var hp: int = b.enemy.hp
	var pp: int = b.player.pp_left[0]
	var source_hp: int = b.player.hp
	b.enemy.position = Vector2(472,600)
	b.enemy.moves = b.enemy.moves.duplicate()
	b.enemy.moves[0] = Roster.get_move("tackle")
	b.enemy.reset_pp(true)
	_cast(b)
	_steps(b,6)
	b.advance(Vector2.ZERO,false,[],Vector2.ZERO,[0])
	_steps(b,29)
	_check(b.player.hp < source_hp and b.player.action_slot == -1 and b.player.pp_left[0] == pp and b.enemy.hp == hp
		and seen.has("264:charge") and seen.has("264:interrupt") and not seen.has("264:hit"),
		"Focus Punch interrupted by direct HP attack, no PP spent")
	b.free()

	b = _fixture("focus_punch")
	hp = b.enemy.hp
	pp = b.player.pp_left[0]
	b.player.ability_id = 1
	source_hp = b.player.hp
	_cast(b)
	b.player.effects["中毒"] = -1
	b.player.major = "中毒"
	b.player.pulses["中毒"] = 1
	_steps(b,101,Vector2.DOWN)
	_check(b.player.hp < source_hp and b.enemy.hp < hp and b.player.pp_left[0] == pp-1
		and seen.has("264:hit") and not seen.has("264:interrupt"),
		"direct tracking strike after poison tick, with one PP")
	b.free()

	b = _fixture("dragon_tail")
	b.player.ability_id = 99
	var original = b.enemy
	var replacement = b.enemy_party[1]
	hp = original.hp
	source_hp = replacement.hp
	pp = b.player.pp_left[0]
	_cast(b)
	_steps(b,150,Vector2.DOWN)
	_check(b.enemy == replacement and b.enemy_party_slot == 1 and original.hp < hp and original.hp > 0
		and replacement.hp == source_hp and b.player.pp_left[0] == pp-1 and seen.has("525:switch"),
		"Dragon Tail switches a damaged surviving opponent, without damaging its replacement")
	b.free()

	b = _fixture("dragon_tail",false)
	b.player.ability_id = 99
	hp = b.enemy.hp
	_cast(b)
	_steps(b,100)
	_check(b.enemy.hp < hp and b.enemy_party_slot == 0 and b.result.is_empty() and not seen.has("525:switch"),
		"solo target takes damage with no automatic ending")
	b.free()

	b = _fixture("dragon_tail")
	b.player.ability_id = 99
	b.enemy.ability_id = 21
	hp = b.enemy.hp
	_cast(b)
	_steps(b,100)
	_check(b.enemy.hp < hp and b.enemy_party_slot == 0, "Suction Cups allows damage, but prevents the forced switch")
	b.free()

	b = _fixture("dragon_tail")
	b.player.ability_id = 99
	b.enemy.substitute_hp = 1
	hp = b.enemy.hp
	_cast(b)
	_steps(b,100)
	_check(b.enemy.hp == hp and b.enemy_party_slot == 0 and b.enemy.substitute_hp == 0,
		"broken substitute is not real Dragon Tail contact")
	b.free()

	b = _fixture("meteor_mash")
	b.player.ability_id = 99
	var rng := RandomNumberGenerator.new()
	for candidate in 1000:
		rng.seed = candidate
		if rng.randi_range(1,100) <= 20:
			b.hit_rng.seed = candidate
			break
	hp = b.enemy.hp
	_cast(b)
	_steps(b,100,Vector2.DOWN)
	_check(b.enemy.hp < hp and b.player.stages.attack == 1 and seen.has("309:boost"),"Meteor Mash buff appears only on configured 20% roll")
	b.free()

	b = _fixture("focus_punch")
	b.enemy.position = Vector2(472,600)
	b.enemy.moves = b.enemy.moves.duplicate()
	b.enemy.moves[0] = Roster.get_move("tackle")
	b.enemy.reset_pp(true)
	b.player.substitute_hp = 1
	source_hp = b.player.hp
	hp = b.enemy.hp
	_cast(b)
	_steps(b,6)
	b.advance(Vector2.ZERO,false,[],Vector2.ZERO,[0])
	_steps(b,100)
	_check(b.player.substitute_hp == 0 and b.player.hp == source_hp and b.enemy.hp < hp
		and seen.has("264:hit") and not seen.has("264:interrupt"),"substitute took damage but Focus Punch was not interrupted")
	b.free()

	b = _fixture("dragon_tail")
	b.player.ability_id = 99
	b.enemy.effects["扎根"] = -1
	hp = b.enemy.hp
	_cast(b)
	_steps(b,100)
	_check(b.enemy.hp < hp and b.enemy_party_slot == 0 and not seen.has("525:switch"),
		"active Ingrain immunity blocks only the switch")
	b.free()

	b = _fixture("dragon_tail")
	b.player.ability_id = 99
	original = b.enemy
	original.hp = 1
	_cast(b)
	_steps(b,150)
	_check(original.hp == 0 and b.enemy_party_slot == 1 and not seen.has("525:switch"),
		"KO uses standing battle faint replacement, not Dragon Tail art/switch")
	b.free()

	b = _fixture("dragon_tail")
	b.player.ability_id = 99
	hp = b.enemy.hp
	_cast(b)
	for iteration in 100:
		if b.player.lock_dash_strike_frame >= 0: break
		_steps(b,1)
	for iteration in 24:
		var dodge: bool = b.player.lock_dash_strike_frame-b.frame_number == 5
		b.advance(Vector2.ZERO,false,[],Vector2.RIGHT,[],false,false,dodge)
		_observe(b)
	_check(b.enemy.hp == hp and b.enemy_party_slot == 0 and not seen.has("525:hit") and not seen.has("525:switch"),
		"real Shift avoids both the damage and the forced switch")
	b.free()

	b = _fixture("meteor_mash")
	b.player.ability_id = 99
	b.player.stages.attack = 6
	for candidate in 1000:
		rng.seed = candidate
		if rng.randi_range(1,100) <= 20:
			b.hit_rng.seed = candidate
			break
	hp = b.enemy.hp
	_cast(b)
	_steps(b,100)
	_check(b.enemy.hp < hp and b.player.stages.attack == 6 and not seen.has("309:boost"),
		"attack cap suppresses meteor power-convergence cue")
	b.free()
	await create_timer(0.4).timeout
	print("Seven melee runtime: %d checks, %d failures" % [checks, failures])
	quit(failures)

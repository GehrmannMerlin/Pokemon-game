extends SceneTree

const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _fixture():
	var b = Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var ours: Array[int] = [334,252]
	var foes: Array[int] = [258,255]
	b.setup_teams(ours,foes)
	b.finish_entrance()
	b.player.position = Vector2(450,600)
	b.enemy.position = Vector2(1200,600)
	b.player.moves = b.player.moves.duplicate()
	b.player.moves[0] = Roster.get_move("sky_attack")
	b.player.reset_pp(true)
	b.player.ability_id = 99
	return b

func _step(b, frames: int, d := Vector2.ZERO, enemy_d := Vector2.ZERO) -> void:
	for i in frames:
		b.advance(d,false,[],enemy_d)

func _press(b) -> void:
	b.advance(Vector2.ZERO,false,[0])

func _stored(b) -> bool:
	return b.player.get("sky_slot") == 0

func _run() -> void:
	var b = _fixture()
	var hp: int = b.enemy.hp
	var pp: int = b.player.pp_left[0]
	var start: int = b.frame_number
	_press(b)
	_step(b,25)
	_check(_stored(b) and b.player.pp_left[0] == pp and b.enemy.hp == hp and b.player.visual.visible,
		"first press stores while visible and does not hit or spend PP")
	var started: Vector2 = b.player.position
	b.advance(Vector2.RIGHT,false,[1])
	_step(b,14,Vector2.RIGHT)
	_check(b.player.position.x > started.x and b.player.action_slot < 0,
		"movement still works in storage but other skills are not accepted")
	_press(b)
	_check(_stored(b) and b.player.action_slot < 0,"early second press ignored")
	while b.player.cooldowns[0] > 0 and b.frame_number < start+150:
		_step(b,1)
	_check(_stored(b) and b.frame_number-start >= 75 and b.frame_number-start <= 82,"second press is ready after ~1.3 seconds")
	_step(b,35)
	_check(_stored(b) and b.enemy.hp == hp and b.player.pp_left[0] == pp,"does not auto-fire after ready")
	var roll := RandomNumberGenerator.new()
	for trial in 1000:
		roll.seed = trial
		if roll.randi_range(1,100) <= 30:
			b.condition_rng.seed = trial
			break
	for trial in 1000:
		roll.seed = trial
		if roll.randi_range(1,8) == 1:
			b.crit_rng.seed = trial
			break
	b.enemy.ability_id = 83
	_press(b)
	var max_lift := 0.0
	var full_morph := false
	var real_height_preserved := true
	var direct_hits := 0
	var previous := hp
	var saw_flinch := false
	for frame in 120:
		b.advance(Vector2.ZERO,false,[],Vector2.DOWN if frame in range(26,45) else Vector2.ZERO)
		var lift: Variant = b.player.get("sky_lift")
		var morph: Variant = b.player.get("sky_morph")
		max_lift = maxf(max_lift,float(lift) if lift != null else 0.0)
		full_morph = full_morph or (morph != null and float(morph) == 1.0 and not b.world_view.sprite_for(b.player).visible)
		real_height_preserved = real_height_preserved and b.player.height == 0.0
		direct_hits += 1 if b.enemy.hp < previous else 0
		previous = b.enemy.hp
		saw_flinch = saw_flinch or b.enemy.effects.has("畏缩")
	_check(max_lift >= 205.0 and full_morph and real_height_preserved and b.world_view.sprite_for(b.player).visible,
		"second press gives a high cosmetic dive/morph then restores the original sprite")
	_check(not _stored(b) and direct_hits == 1 and b.enemy.hp < hp and b.player.pp_left[0] == pp-1,
		"second press chases, strikes once and spends PP once")
	_check(saw_flinch and b.enemy.stages.attack == 6,"actual registered flinch and a real scoped high-crit roll")
	b.free()

	b = _fixture()
	b.enemy.position = Vector2(474,600)
	b.enemy.moves = b.enemy.moves.duplicate()
	b.enemy.moves[0] = Roster.get_move("tackle")
	b.enemy.reset_pp(true)
	hp = b.player.hp
	pp = b.player.pp_left[0]
	_press(b)
	b.advance(Vector2.ZERO,false,[],Vector2.ZERO,[0])
	_step(b,31)
	_check(b.player.hp < hp and not _stored(b) and b.player.action_slot == -1 and b.player.pp_left[0] == pp,
		"first startup vulnerable, failed charge still consumes no PP")
	b.free()

	b = _fixture()
	pp = b.player.pp_left[0]
	hp = b.enemy.hp
	_press(b)
	_step(b,31)
	b.advance(Vector2.RIGHT,false,[],Vector2.ZERO,[],false,true)
	_step(b,110)
	_check(not _stored(b) and b.enemy.hp == hp and b.player.pp_left[0] == pp,"normal Shift cancels a stored charge without firing")
	b.free()

	b = _fixture()
	_press(b)
	_step(b,83)
	var old_target = b.enemy
	b._begin_swap(1,1,Vector2.ZERO)
	_press(b)
	_check(_stored(b) and b.player.action_slot < 0, "cannot spend charge on an enemy who is withdrawing")
	_step(b,105)
	hp = b.enemy.hp
	_press(b)
	_step(b,95)
	_check(b.enemy != old_target and b.enemy.hp < hp and not _stored(b),
		"stage two locks whoever is actually on the arena when pressed, not first-press target")
	b.free()

	b = _fixture()
	_press(b)
	_step(b,83)
	_press(b)
	_step(b,30)
	b._begin_swap(1,1,Vector2.ZERO)
	var replacement_hp: int = b.enemy_party[1].hp
	_step(b,110)
	_check(b.enemy_party_slot == 1 and b.enemy.hp == replacement_hp,
		"committed stage two never retargets a replacement")
	b.free()

	b = _fixture()
	_press(b)
	_step(b,83)
	hp = b.enemy.hp
	_press(b)
	for i in 85:
		if b.player.lock_dash_strike_frame >= 0: break
		_step(b,1)
	for i in 22:
		var dodge: bool = b.player.lock_dash_strike_frame - b.frame_number == 5
		b.advance(Vector2.ZERO,false,[],Vector2.RIGHT,[],false,false,dodge)
	_check(b.enemy.hp == hp and b.last_notice.contains("闪避成功"),
		"real opponent Shift is not bypassed by the cinematic")
	b.free()

	b = _fixture()
	b.enemy.moves = b.enemy.moves.duplicate()
	b.enemy.moves[0] = Roster.get_move("sky_attack")
	b.enemy.reset_pp(true)
	b.enemy.ability_id = 99
	var enemy_pp: int = b.enemy.pp_left[0]
	b.advance(Vector2.ZERO,false,[],Vector2.ZERO,[0])
	_step(b,83)
	var ai: Dictionary = b._computer_input()
	_check(ai.slot == 0,"CPU chooses the second press after valid charge")
	hp = b.player.hp
	b.advance(Vector2.ZERO,false,[],ai.direction,[ai.slot])
	_step(b,115)
	_check(b.player.hp < hp and b.enemy.pp_left[0] == enemy_pp-1,
		"CPU second strike applies real damage once and consumes one PP")
	b.free()
	await create_timer(0.45).timeout
	print("Sky Attack runtime: %d checks, %d failures" % [checks,failures])
	quit(failures)

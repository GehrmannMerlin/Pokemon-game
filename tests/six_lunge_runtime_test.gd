extends SceneTree
const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
var failures := 0
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL ",label)

func _fixture(move: String):
	var battle = Battle.instantiate()
	root.add_child(battle)
	battle.set_physics_process(false)
	var ours: Array[int] = [353, 286]
	var foes: Array[int] = [252, 255]
	battle.setup_teams(ours, foes)
	battle.finish_entrance()
	battle.player.position = Vector2(450,600)
	battle.enemy.position = Vector2(1200,600)
	battle.player.moves = battle.player.moves.duplicate()
	battle.player.moves[0] = Roster.get_move(move)
	battle.player.reset_pp(true)
	return battle

func _frames(b, n: int, direction := Vector2.ZERO) -> void:
	for i in n:
		b.advance(Vector2.ZERO, false, [], direction)

func _cast(b) -> void:
	b.advance(Vector2.ZERO,false,[0])

func _run() -> void:
	var b = _fixture("phantom_force")
	var hp: int = b.enemy.hp
	var pp: int = b.player.pp_left[0]
	_cast(b)
	_frames(b,23)
	_check(b.player.get("phantom_hidden") == true and not b.player.visual.visible, "first cast hides the caster")
	_check(b.enemy.hp == hp and b.player.pp_left[0] == pp, "no first-stage attack or PP")
	_check(b._absent(0) and not b.can_switch_party(), "untargetable and switch locked")
	_cast(b)
	_check(b.player.get("phantom_hidden") == true, "early second press ignored")
	_frames(b,b.player.cooldowns[0]+2)
	_check(b.player.get("phantom_hidden") == true and b.enemy.hp == hp, "no automatic release on cooldown expiry")
	_cast(b)
	_frames(b,70,Vector2.DOWN)
	_check(b.player.get("phantom_hidden") == false and b.enemy.hp < hp and b.player.pp_left[0] == pp-1, "second press pursues original target and spends PP once")
	b.free()

	b = _fixture("phantom_force")
	_cast(b)
	_frames(b,23)
	_frames(b,b.player.cooldowns[0]+1)
	var previous = b.enemy
	b._begin_swap(1,1,Vector2.ZERO)
	_frames(b,100)
	hp = b.enemy.hp
	_cast(b)
	_frames(b,65)
	_check(b.enemy != previous and b.enemy.hp == hp and b.player.get("phantom_hidden") == false, "replacement not targeted and caster recovers")
	b.free()

	b = _fixture("phantom_force")
	_cast(b)
	_frames(b,23)
	var original_pos: Vector2 = b.player.position
	var hidden_hp: int = b.player.hp
	var ordinary := Roster.get_move("tackle").duplicate()
	ordinary.accuracy = 0
	b.enemy.moves = b.enemy.moves.duplicate()
	b.enemy.moves[0] = ordinary
	b.enemy.position = b.player.position + Vector2(30.0,0)
	b.enemy.reset_pp(true)
	b.advance(Vector2.RIGHT,true,[1],Vector2.ZERO,[0],false,true)
	_frames(b,40)
	_check(b.player.hp == hidden_hp and b.player.position == original_pos and b.player.get("phantom_hidden"), "hidden caster cannot move, jump, dodge or be hit by ordinary attack")
	_frames(b,b.player.cooldowns[0]+2)
	b.enemy.position = Vector2(1200,600)
	b.enemy.moves[0] = Roster.get_move("protect")
	b.enemy.cooldowns[0] = 0
	b.enemy.reset_pp(true)
	_cast(b)
	for i in 70:
		if b.player.lock_dash_strike_frame >= 0: break
		_frames(b,1)
	hp = b.enemy.hp
	b.advance(Vector2.ZERO,false,[],Vector2.ZERO,[0])
	var guard_seen := false
	for i in 29:
		guard_seen = guard_seen or int(b._status_guards.get(b.enemy,{}).get("until",-1)) > b.frame_number
		_frames(b,1)
	_check(guard_seen and b.enemy.hp < hp and int(b._status_guards.get(b.enemy,{}).get("until",-1)) <= b.frame_number, "real Protect was active and pierced by Phantom Force")
	b.free()

	b = _fixture("phantom_force")
	_cast(b)
	_frames(b,25)
	_frames(b,b.player.cooldowns[0]+2)
	_cast(b)
	for i in 70:
		if b.player.lock_dash_strike_frame >= 0: break
		_frames(b,1)
	hp = b.enemy.hp
	for i in 22:
		var dodge: bool = b.player.lock_dash_strike_frame - b.frame_number == 5
		b.advance(Vector2.ZERO,false,[],Vector2.RIGHT,[],false,false,dodge)
	_check(b.enemy.hp == hp and b.last_notice.contains("闪避成功"), "second strike still respects Shift")
	b.free()

	b = _fixture("brave_bird")
	hp = b.enemy.hp
	var self_hp: int = b.player.hp
	_cast(b)
	_frames(b,70,Vector2.DOWN)
	_check(b.enemy.hp < hp and b.player.hp == self_hp - maxi(1,roundi((hp-b.enemy.hp)/3.0)), "Brave Bird tracking and actual one-third recoil")
	b.free()

	b = _fixture("brave_bird")
	b.player.ability_id = 69
	hp = b.enemy.hp
	self_hp = b.player.hp
	_cast(b)
	_frames(b,70)
	_check(b.enemy.hp < hp and b.player.hp == self_hp,"Rock Head prevents recoil")
	b.free()

	b = _fixture("dynamic_punch")
	# No Guard removes RNG for this scenario; default 50% remains in registry.
	b.player.ability_id = 99
	hp = b.enemy.hp
	_cast(b)
	_frames(b,70,Vector2.DOWN)
	_check(Roster.get_move("dynamic_punch").accuracy == 50 and b.enemy.hp < hp and b.enemy.effects.has("混乱"), "Dynamic Punch tracks and lands real confusion")
	b.free()
	b = _fixture("dynamic_punch")
	b.player.ability_id = 99
	b.enemy.ability_id = 20
	hp = b.enemy.hp
	_cast(b)
	_frames(b,70)
	_check(b.enemy.hp < hp and not b.enemy.effects.has("混乱"), "Own Tempo prevents Dynamic Punch confusion but not damage")
	b.free()

	b = _fixture("dynamic_punch")
	# Choose a seed that rolls >50 once, then let real combat consume the roll.
	var preview := RandomNumberGenerator.new()
	for seed in 100:
		preview.seed = seed
		if preview.randi_range(1,100) > 50:
			b.hit_rng.seed = seed
			break
	hp = b.enemy.hp
	_cast(b)
	_frames(b,70)
	_check(b.enemy.hp == hp and not b.enemy.effects.has("混乱"), "ordinary 50% miss creates neither HP loss nor confusion")
	b.free()
	print("six_lunge: %d checks, %d failures" % [checks, failures])
	quit(failures)

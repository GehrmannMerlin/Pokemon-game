extends SceneTree
## Real battle inputs, damage, shared dodge, hit confirmation, and release locks.
const Legendary = preload("res://scenes/playtest/legendary_effect.gd")
const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
const USERS := {"judgment":493, "origin_pulse":382, "roar_of_time":483, "spacial_rend":484}
const STATS := {"judgment":[100,100,10], "origin_pulse":[110,85,10],
	"roar_of_time":[150,90,5], "spacial_rend":[100,95,5]}
var checks := 0
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL ",msg)


func _run() -> void:
	_check_pulse_geometry()
	for key: String in USERS:
		var move := Roster.get_move(key)
		var registered: bool = move.get("legendary_fx") == key
		_check(registered and [move.power,move.accuracy,move.pp] == STATS[key] and move.aerial,key + " registry")
		if not registered: continue
		for scenario in ["normal","diagonal","cancel","dodge","substitute","cpu","close","swap","break"]:
			await _play(key, scenario)
		if key == "judgment":
			var normal := await _play(key, "edge")
			var fire := await _play(key, "fire")
			_check(fire > normal and normal > 0,"real plate/STAB damage")
			await _play(key, "escape")
			await _play(key, "air")
		else:
			await _play(key,"miss")
			await _play(key,"clash")
		if key == "spacial_rend":
			await _play(key,"critical")
			await _play(key,"noncritical")
	print("LEGENDARY runtime ",checks," checks; failures=",failed)
	await create_timer(.3,true,false,true).timeout
	quit(int(failed > 0))


func _noncrit_seed(move: Dictionary) -> int:
	var rank := int(move.get("official_secondary", {}).get("crit_rate", 0))
	if rank >= 3:
		return 0
	var sides: int = [24, 8, 2][clampi(rank, 0, 2)]
	for trial in 500:
		var rng := RandomNumberGenerator.new()
		rng.seed = trial
		if rng.randi_range(1, sides) != 1:
			return trial
	return 0


func _seed(chance: int, want_miss: bool) -> int:
	var rng := RandomNumberGenerator.new()
	for n in 128:
		rng.seed = n
		if (rng.randi_range(1,100) > chance) == want_miss: return n
	return 0


func _play(key: String, mode: String) -> int:
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var cpu := mode in ["cpu","swap"]
	var opposing: Array[int] = [USERS[key] if mode == "clash" else 252,255]
	var ours: Array[int] = [USERS[key],258]
	var held := {493:"火球石板"} if mode == "fire" else {}
	var empty: Array[int] = []
	if cpu: b.setup_teams(opposing,ours)
	else: b.setup_teams(ours,opposing,Roster.DEFAULT_NATURE,empty,empty,held)
	b.finish_entrance()
	var f = b.enemy if cpu else b.player
	var e = b.player if cpu else b.enemy
	var slot: int = f.species.moves.find(key)
	var m: Dictionary = f.move_at(slot)
	b.crit_rng.seed = _noncrit_seed(m)
	var label := key + "/" + mode
	f.position = Vector2(300,550)
	e.position = Vector2(1400,550)
	if mode == "diagonal":
		f.position = b.FLOOR.position + Vector2.ONE
		e.position = b.FLOOR.end - Vector2.ONE
	if mode == "close": e.position = f.position + Vector2.RIGHT * 39.0
	if mode == "substitute": e.substitute_hp = 999
	if mode in ["critical","noncritical"]:
		e.ability_id = 83
		var temp := RandomNumberGenerator.new()
		for i in 100:
			temp.seed = i
			if (temp.randi_range(1,8) == 1) == (mode == "critical"):
				b.crit_rng.seed = i
				break
	if mode == "cpu":
		for i in f.moves.size():
			if i != slot: f.cooldowns[i] = 999
		_check(b._computer_attack_slot(1100,Vector2.LEFT*1100) == slot,label+" AI")
	b.hit_rng.seed = _seed(m.accuracy,mode == "miss")
	var hp: int = e.hp
	var pp: int = f.pp_left[slot]
	var launch := -1
	var launched := 0
	var hits := 0
	var damage_ticks := 0
	var fades := 0
	var impact_age := 0
	var held_frames := 0
	var dodge_notice := false
	var full_lock := true
	var locked_position := Vector2.ZERO
	var until := 670 if mode == "normal" and key == "roar_of_time" else (240 if mode == "clash" else 148)
	for tick in until:
		if mode == "cancel" and tick == 8: b._cancel(f)
		var press := [slot] if tick == 3 else []
		var age := tick - launch if launch >= 0 else -1
		if mode == "swap" and age == 1: _check(b.switch_player_to_slot(1),label+" target swap")
		var jump := mode == "air" and age == 12
		var dodge := false
		if mode == "dodge" and age > 0:
			if key == "judgment": dodge = age == 19
			elif not b.projectiles.is_empty():
				var head: Vector2 = b.projectiles[0].position
				dodge = head.distance_to(e.position) <= float(m.speed)/60.0*6.0 and e.dodge_clock < 0
		var input := Vector2.LEFT if dodge else Vector2.ZERO
		if age == 2 and mode in ["escape","edge"]:
			e.position = locked_position + Vector2.DOWN * (122.0 if mode == "edge" else 123.0)
		if mode == "break": e.stamina = 1.0
		var hp_before: int = e.hp
		var against := [slot] if tick == 3 and mode == "clash" else []
		var locking := key == "roar_of_time" and mode == "normal" and age > 70
		if cpu or mode == "swap": b.advance(Vector2.ZERO,false,[],Vector2.ZERO,press)
		else: b.advance(Vector2.DOWN if locking else Vector2.ZERO,locking and age == 85,
			[1] if locking and age == 95 else press,input,against,jump,locking and age == 105,dodge)
		if e.hp < hp_before: damage_ticks += 1
		if not b.ranged_clashes.is_empty(): held_frames += 1
		if b.last_notice.contains("闪避成功"): dodge_notice = true
		for shot in b.projectiles:
			if shot.release_frame != b.frame_number or shot.source != f: continue
			launch = tick
			launched += 1
			locked_position = shot.position
			_check(shot.segments == 1 and shot.move.legendary_fx == key,label+" one gameplay attack")
			if key == "judgment":
				_check(shot.position == e.position and shot.move.type == ("fire" if mode == "fire" else "normal"),label+" fixed drop/type")
				_check(shot.color == b.type_color(shot.move.type),label+" emitted tint")
			if key == "roar_of_time":
				_check(f.recharge_left == 600,label+" recharge on launch")
				if mode == "normal":
					_check(not b.can_switch_party() and b.hud.skill_buttons[0].disabled and b.hud._badge_text(f,"回气") == "回气 10秒",label+" HUD")
		if key == "roar_of_time":
			var remaining := maxi(0,600 - (tick-launch)) if launch >= 0 else 0
			full_lock = full_lock and f.recharge_left == remaining
			if locking and age < 600:
				full_lock = full_lock and f.position.y == 550 and f.action_slot == -1 and not f.can_act() and not b.can_switch_party()
			if locking and age == 600:
				_check(f.can_act() and b.can_switch_party() and f.position.y > 550 and not b.hud.skill_buttons[0].disabled,label+" release at 600")
		for z in b.bursts:
			if z.get("style") != key or z.left != z.max: continue
			if z.kind == "legendary_hit":
				hits += 1
				impact_age = tick - launch
				_check(not b.impact_beat._flash_pending and b.impact_beat._stop_left == (6 if mode == "break" else 2),
					label+" no blackout, original hit stop "+str(b.impact_beat._stop_left))
				_check(z.critical == (mode == "critical"),label+" critical branch")
				if mode == "air": _check(e.height > 0,label+" vertical column hits air")
			if z.kind == "legendary_miss": fades += 1
		while b.impact_beat.step(): pass
	var expected := int(mode not in ["cancel","miss","clash","escape","swap","dodge","substitute"])
	_check(launched == int(mode != "cancel"),label+" releases %d" % launched)
	_check(pp - f.pp_left[slot] == (0 if mode == "cancel" else (2 if mode == "clash" and e.ability_id == 46 else 1)),label+" PP")
	_check(damage_ticks == expected and hits == expected,label+" damage=%d hits=%d" % [damage_ticks,hits])
	if key == "judgment" and expected:
		_check(impact_age == 23,label+" committed 23-frame window")
	if mode in ["miss","dodge","escape","substitute","swap"]:
		_check(fades == 1,label+" exactly one fade")
	if mode == "dodge": _check(dodge_notice,label+" true invulnerability")
	if mode == "clash": _check(held_frames == b.RANGED_CLASH_FRAMES and not b._ranged_release_locked(),label+" real tie")
	if mode == "critical": _check(e.stages.attack == 6,label+" actual Anger Point")
	if mode == "noncritical": _check(e.stages.attack == 0,label+" no Anger Point")
	_check(full_lock,label+" exact action lock")
	var loss := hp - int(e.hp)
	print(label, " launch=", launch, " impact=",impact_age, " damage=",loss)
	b.free()
	await process_frame
	return loss

func _check_pulse_geometry() -> void:
	var move := Roster.get_move("origin_pulse")
	var span := Legendary.pulse_span(move,600)
	_check(is_equal_approx(span,168.0) and Legendary.pulse_span(move,1800) == 260.0,"fan spread and cap")
	for i in 8:
		var axis := Vector2.from_angle(i*TAU/8)
		var shot := {"move":move, "position":Vector2.ZERO, "direction":axis, "path":{"length":600.0}}
		var inside := axis*20.0 + axis.orthogonal()*(span-1.0)
		var outside := axis*20.0 + axis.orthogonal()*(span+12.0)
		var end := axis * 30.0
		_check(Legendary.pulse_time(shot,end,inside,inside) >= 0.0,"side beam hits inside")
		_check(Legendary.pulse_time(shot,end,outside,outside) < 0.0,"outside fan")
		_check(Legendary.pulse_time(shot,end,outside,-outside) >= 0,"fast crossing")
		_check(Legendary.pulse_time(shot,end,-axis*24.0,-axis*24.0) < 0,"no damage behind front")

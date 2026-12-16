extends SceneTree
## Real slots, input clock, HP/PP, lock identity and actual presentation events.
const Battle = preload("res://scenes/playtest/battle.tscn")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const Roster = preload("res://scripts/playtest/roster.gd")
const Rules = preload("res://scripts/playtest/advanced_abilities.gd")
const IDS := {"ice_fang":319, "zen_headbutt":408, "head_smash":408, "discharge":462}
const STATS := {"ice_fang":[65,95,15], "zen_headbutt":[80,90,15], "head_smash":[150,80,5], "discharge":[80,100,15]}
const CAST := 3
var failures := 0
var total := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(label: String, ok: bool) -> void:
	total += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", label)


func _run() -> void:
	for id: String in IDS:
		var m := Roster.get_move(id)
		var radial := id == "discharge"
		var configured: bool = [m.power,m.accuracy,m.pp] == STATS[id] and Rules.contact(0,m) != radial
		if radial:
			configured = configured and m.kind == "ground" and m.category == "special" and m.get("discharge_fx",false) and m.get("reach") == 300.0 and not m.has("speed") and m.official_secondary.ailment_chance == 30
		else:
			configured = configured and m.kind == "dash" and m.category == "physical" and m.get("locked_dash",false) and not m.get("dash_tracking",false) and m.get("requires_height_contact",false) and m.get("close_vfx") == id and m.get("directional_rush_fx") == id and m.dash_speed == Roster.get_move("leaf_blade").dash_speed and not Rules.contact(203,m)
			if id == "ice_fang": configured = configured and m.get("bite",false) and m.official_secondary.flinch_chance == 10 and m.official_secondary.ailment_chance == 10
			if id == "zen_headbutt": configured = configured and m.official_secondary.flinch_chance == 20
			if id == "head_smash": configured = configured and m.get("recoil_fraction") == .5
		_check(id + "/metadata", configured)
		if not configured: continue
		var modes := ["dodge","substitute","cancel","cpu","contact"]
		if radial: modes.append_array(["edge","oblique","outside","air","ground","absorb","paralysis","immune","empty","leave"])
		else: modes.append_array(["chase","jump","swap","miss","diagonal"])
		match id:
			"ice_fang": modes.append_array(["freeze","flinch","immune","sheer_force","both"])
			"zen_headbutt": modes.append_array(["flinch","immune","dark"])
			"head_smash": modes.append_array(["rock_head","magic_guard","overkill","indirect_ko","recoil_ko"])
		for mode: String in modes:
			await _case(id, mode)
	await _discharge_edges()
	_check("bite tag", Rules.power(173, Roster.get_move("ice_fang"), 65) == 1.5 and Rules.power(173, Roster.get_move("head_smash"), 150) == 1.0)
	_check("existing hyper beam unchanged", Roster.get_move("hyper_beam").get("recharge_frames") == 600)
	print("APPROVED FOUR RUNTIME ",total," checks, failures=",failures)
	await create_timer(.45, true, false, true).timeout
	quit(int(failures > 0))


func _discharge_edges() -> void:
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	b.setup(252,462)
	b.finish_entrance()
	b.player.position = Vector2(800,600)
	b.enemy.position = Vector2(1170,600)
	var f: Fighter = b.enemy
	var slot: int = f.species.moves.find("discharge")
	for i in f.moves.size():
		if i != slot: f.cooldowns[i] = 999
	var input: Dictionary = b._computer_input()
	_check("discharge/approach on ranged cooldown", input.direction.x < -.25 and input.slot == -1)
	b.advance(Vector2.ZERO,false,[],Vector2.ZERO,[slot])
	var pp := int(f.pp_left[slot])
	b.player.hp = 0
	b.advance(Vector2.ZERO,false,[],Vector2.ZERO,[])
	_check("discharge/battle ends while charging", not b.result.is_empty() and f.action_slot < 0 and f.pending_cast.is_empty() and int(f.pp_left[slot]) == pp)
	b.free()
	await process_frame


# Select genuine independent rolls without altering the move or the RNG implementation.
func _seed(first: bool, second := false) -> int:
	var rng := RandomNumberGenerator.new()
	for i in 10000:
		rng.seed = i
		var a := rng.randi_range(1,100)
		var b := rng.randi_range(1,100)
		if (a <= 10 if first else a > 30) and (b <= 10 if second else b > 30):
			return i
	return -1


func _case(id: String, mode: String) -> void:
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var radial := id == "discharge"
	var cpu := mode == "cpu"
	if cpu: b.setup(252, IDS[id])
	elif mode in ["swap","recoil_ko"]:
		var team: Array[int] = [IDS[id], 257]
		var opponents: Array[int] = [252, 258]
		b.setup_teams(team, opponents)
	else: b.setup(IDS[id], 252)
	b.finish_entrance()
	var f: Fighter = b.enemy if cpu else b.player
	var e: Fighter = b.player if cpu else b.enemy
	f.ability_id = {"rock_head":69, "magic_guard":98, "sheer_force":125}.get(mode,0)
	e.ability_id = {"absorb":10, "contact":24, "indirect_ko":24}.get(mode,0)
	if mode == "immune": e.ability_id = {"ice_fang":40, "zen_headbutt":39, "discharge":7}[id]
	if mode in ["ground","dark"]: e.changed_type = mode
	if mode == "substitute": e.substitute_hp = 99
	if mode == "overkill": e.hp = 7
	if mode in ["indirect_ko","recoil_ko"]: f.hp = 1
	var slot: int = f.species.moves.find(id)
	var pp := int(f.pp_left[slot])
	var initial_hp := f.hp
	var target_hp := e.hp
	var origin: Vector2 = Vector2(300,365) if mode not in ["edge","outside","diagonal"] else b.FLOOR.position
	f.position = origin
	e.position = origin + Vector2.RIGHT * (155.0 if radial else 1180.0)
	if mode in ["edge","outside","empty"]:
		e.position = origin + Vector2.RIGHT * {"edge":300.0,"outside":300.125,"empty":600.0}[mode]
	if mode == "diagonal": e.position = b.FLOOR.end
	if mode == "oblique":
		origin = Vector2(900,600)
		f.position = origin
		e.position = origin + Vector2.from_angle(TAU*5.0/96.0)*300.0
	b.hit_rng.seed = _seed(true)
	if mode == "miss":
		var rng := RandomNumberGenerator.new()
		for i in 5000:
			rng.seed = i
			if rng.randi_range(1,100) > 95:
				b.hit_rng.seed = i
				break
	var first := mode in ["freeze","immune","paralysis","both","sheer_force"] or (mode == "flinch" and id == "zen_headbutt")
	b.condition_rng.seed = _seed(first,mode == "both" or (id == "ice_fang" and mode == "flinch"))
	var ok := true
	var launch := -1
	var close := -1
	var strike := -1
	var turned := false
	var traveled := 0.0
	var events := {"cast":0,"hit":0,"status":0,"recoil":0,"damage":0}
	var marker := ""
	for tick in 180 if mode == "recoil_ko" else 120:
		var before := f.position
		var hp := e.hp
		if tick == CAST + 1 and mode == "cancel": b._cancel(f)
		if mode == "swap" and launch >= 0 and tick == launch + 2: b._begin_swap(1,1)
		if mode == "leave" and f.windup_left == 1: e.position = origin + Vector2.RIGHT * 310.0
		if mode == "empty" and strike >= 0: e.position = origin + Vector2.RIGHT * 130.0
		var jump := (mode == "air" and tick == CAST) or (mode == "jump" and launch >= 0 and close < 0 and e.jump_clock < 0 and f.position.distance_to(e.position) < 420.0)
		var dodge := mode == "dodge" and (f.windup_left == 3 if radial else close >= 0 and tick == close + 8)
		var cast := [slot] if tick == CAST else []
		if cpu:
			if tick == CAST:
				for i in f.moves.size():
					if i != slot: f.cooldowns[i] = 999
				if radial:
					ok = ok and b._computer_attack_slot(303.0, Vector2.LEFT * 303) == -1
					ok = ok and b._computer_attack_slot(300.0, Vector2.LEFT * 300) == slot
				ok = ok and b._computer_attack_slot(f.position.distance_to(e.position),e.position-f.position) == slot
			b.advance(Vector2.ZERO,false,[],Vector2.ZERO,cast)
		else:
			var dir := Vector2.LEFT if tick == CAST or (radial and f.windup_left > 0) else Vector2.ZERO
			b.advance(dir,false,cast,Vector2.DOWN if dodge or (mode == "chase" and launch >= 0) else Vector2.ZERO,[],jump,false,dodge)
		if tick == CAST:
			ok = ok and f.action_slot == slot and f.pending_cast.get("rush_target") == (null if radial else e)
		if radial and f.action_slot >= 0:
			ok = ok and f.position == origin
		if f.lock_dash_pose == Fighter.LockDashPose.CLOSE and close < 0: close = tick
		if e.hp < hp: events.damage += 1
		ok = ok and b.projectiles.is_empty() and b.surf_waves.is_empty()
		for z in b.bursts:
			if z.left != z.max or z.get("style",z.kind) != id: continue
			if z.kind == "directional_rush_launch": launch = tick
			elif z.kind == "directional_rush_wake":
				var delta := f.position - before
				ok = ok and absf(z.phase - traveled) < .05 and z.position.is_equal_approx(before) and delta.distance_to(z.direction*z.span) < .05
				turned = turned or absf(delta.normalized().y) > .25
				traveled += delta.length()
			elif z.kind in ["close_technique","discharge"]:
				events[z.phase] += 1
				if z.phase == "cast": strike = tick
				if z.phase == "status": marker = z.get("marker","麻痹" if radial else "")
				if radial and z.phase != "status":
					ok = ok and z.radius == 300.0 and z.ground_point == origin
					if mode == "air" and z.phase == "hit": ok = ok and z.target_height > 0
				if z.phase == "hit": ok = ok and tick == strike and e.hp < hp
				if z.phase == "recoil":
					ok = ok and z.ground_point == f.position and f.hp < initial_hp
					var red: Dictionary = b.damage_numbers.back()
					ok = ok and red.has("smash_victim")
					if red.has("smash_victim"):
						var white: Dictionary = red.smash_victim
						var separation: Vector2 = (b.hud._damage_point(red)-b.hud._damage_point(white)).abs()
						ok = ok and (separation.x > 80 or separation.y > 30)
		if (mode == "jump" or mode == "air") and tick == strike: ok = ok and e.height >= 24.0
		while b.impact_beat.step(): pass
	var hit := mode not in ["dodge","substitute","cancel","outside","ground","absorb","empty","leave","jump","swap","miss","dark"]
	var expected: String = {"freeze":"冰冻","flinch":"畏缩","both":"冰冻","paralysis":"麻痹"}.get(mode,"")
	var spent := int(mode != "cancel")
	ok = ok and events.cast == spent and events.hit == int(hit) and events.damage == int(hit) and int(f.pp_left[slot]) == pp - spent
	ok = ok and marker == expected and events.status == int(not expected.is_empty())
	if mode == "substitute": ok = ok and e.substitute_hp < 99
	if mode == "chase": ok = ok and turned and traveled > 1000
	if mode == "swap": ok = ok and b.enemy != e and b.enemy.hp == b.enemy.panel[0] and close < 0
	if mode == "recoil_ko": ok = ok and b.player != f and b.player.can_act() and b.player.hp == b.player.panel[0]
	if not radial and mode not in ["swap","cancel"]: ok = ok and close >= 0 and strike == close + 12
	var recoil := id == "head_smash" and hit and mode not in ["magic_guard","rock_head","indirect_ko"]
	var expected_cost := roundi((target_hp-e.hp)*.5) if recoil else 0
	if not radial and mode == "contact": expected_cost += floori(f.panel[0]/8.0)
	if mode in ["indirect_ko","recoil_ko"]: expected_cost = 1
	ok = ok and events.recoil == int(recoil) and initial_hp - f.hp == expected_cost
	print(id,"/",mode," ",ok," ",events," marker=",marker," cost=",initial_hp-f.hp,"/",expected_cost," timing=",[launch,close,strike])
	_check(id+"/"+mode,ok)
	b.free()
	await process_frame

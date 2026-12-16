extends SceneTree
## Exercise real loadouts, lock-on, release, damage, stat changes and clashes.
const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
const IDS := {"water_spout":320, "muddy_water":259, "aurora_beam":87, "moonblast":282, "solar_beam":357}
const BASE := {"water_spout":[150,100,5], "muddy_water":[90,85,10], "aurora_beam":[65,100,20],
	"moonblast":[95,100,15], "solar_beam":[120,100,10]}
const STATS := {"muddy_water":"accuracy", "moonblast":"special_attack", "aurora_beam":"attack"}
var checks := 0
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(label: String, success: bool) -> void:
	checks += 1
	if not success:
		failed += 1
		printerr("FAIL: ", label)


func _run() -> void:
	for key: String in IDS:
		var move := Roster.get_move(key)
		var mud := key == "muddy_water"
		var ok: bool = move.get("five_style") == key and move.category == "special" and [move.power,move.accuracy,move.pp] == BASE[key]
		if mud:
			var surf := Roster.get_move("surf")
			ok = ok and move.kind == "ground" and move.get("wave_speed") == surf.wave_speed and move.width == surf.width and not move.has("speed")
		else:
			ok = ok and move.kind == "projectile" and move.aerial
		if STATS.has(key):
			ok = ok and move.get("stage_chance") == (10 if key == "aurora_beam" else 30) and move.get("target_stages",{}).get(STATS[key]) == -1
		_check(key + " / roster",ok)
		if not ok: continue
		for mode in ["normal","cancel","substitute","dodge","cpu"]:
			await _case(key,mode)
		if STATS.has(key):
			for mode in ["guard","floor","no_proc","sheer_force"]:
				await _case(key,mode)
		if mud:
			for mode in ["air","miss","absorb"]:
				await _case(key,mode)
		await _clash(key,key)
		if key == "water_spout":
			var full: Dictionary = await _case(key,"full")
			var half: Dictionary = await _case(key,"half")
			var weak: Dictionary = await _case(key,"weak")
			_check("Spout / HP snapshot damage",full.damage > half.damage and half.damage > weak.damage and weak.damage > 0)
			_check("Spout / fixed cooldown",full.cooldown == half.cooldown and half.cooldown == weak.cooldown)
	for pair in [["solar_beam","water_spout"],["aurora_beam","solar_beam"],["moonblast","aurora_beam"],["water_spout","muddy_water"]]:
		await _clash(pair[0],pair[1])
	await _clash("water_spout", "moonblast", true)
	await _moon(false)
	await _moon(true)
	print("FIVE RANGED RUNTIME: ",checks," checks, failures=",failed)
	await create_timer(.4,true,false,true).timeout
	quit(int(failed > 0))


func _seed(mud: bool, mode: String) -> int:
	var rng := RandomNumberGenerator.new()
	for seed_value in 2048:
		rng.seed = seed_value
		if mud and (rng.randi_range(1,100) > 85) != (mode == "miss"): continue
		var roll := rng.randi_range(1,100)
		if (roll > 30 if mode == "no_proc" else roll <= 10): return seed_value
	return -1


func _case(key: String, mode: String) -> Dictionary:
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var cpu := mode == "cpu"
	var mud := key == "muddy_water"
	if cpu: b.setup(252,IDS[key])
	else: b.setup(IDS[key],252)
	b.finish_entrance()
	var f = b.enemy if cpu else b.player
	var e = b.player if cpu else b.enemy
	f.position = Vector2(300,510)
	e.position = Vector2(1360,510)
	f.ability_id = 125 if mode == "sheer_force" else 0
	e.ability_id = {"absorb":11,"guard":19}.get(mode,0)
	if mode == "substitute": e.substitute_hp = 999
	if mode == "floor": e.stages[STATS[key]] = -6
	if key == "solar_beam": b.weather.start("sun",b.frame_number,"")
	var slot: int = f.species.moves.find(key)
	var initial_pp := int(f.pp_left[slot])
	var initial_hp := int(e.hp)
	var label := key + " / " + mode
	var shots := 0
	var downs := 0
	var hit_fx := 0
	var damage_ticks := 0
	var tails := 0
	var cooldown := 0
	var expected := 0
	var dodged := false
	var snapshot := 0.0
	var launch := -1
	b.hit_rng.seed = _seed(mud,mode)
	for tick in 115:
		var prior_hp := int(e.hp)
		if tick == 4 and mode == "cancel": b._cancel(f)
		if f.windup_left == 1 and key == "water_spout":
			if mode == "half": f.hp = floori(float(f.panel[0])/2)
			if mode == "weak": f.hp = 1
			snapshot = float(f.hp) / f.panel[0]
			expected = maxi(1, floori(float(f.hp) * 150.0 / f.panel[0]))
		var press := [slot] if tick == 3 else []
		var dodge := false
		var jump := false
		if launch >= 0:
			var distance := int(tick-launch)
			# Roll directly into the oncoming attack, not out of range.
			dodge = mode == "dodge" and distance == (34 if mud else 20)
			jump = mode == "air" and distance == 27
			if mode in ["weak","half","full"]: f.hp = 1 if mode == "full" else f.panel[0]
		if cpu:
			if tick == 3:
				for i in f.moves.size():
					if i != slot: f.cooldowns[i] = 999
				_check(label + "/decision", b._computer_attack_slot(1060.0,Vector2.RIGHT*1060) == slot)
			b.advance(Vector2.ZERO,false,[],Vector2.ZERO,press)
		else:
			b.advance(Vector2.ZERO,false,press,Vector2.LEFT if dodge else Vector2.ZERO,[],jump,false,dodge)
		if prior_hp > e.hp: damage_ticks += 1
		dodged = dodged or b.last_notice.contains("闪避成功")
		for shot in b.projectiles:
			if shot.release_frame != b.frame_number: continue
			shots += 1
			launch = tick
			cooldown = f.cooldown_totals[slot]
			_check(label+"/single",shot.segments == 1)
			if key == "water_spout":
				_check(label+"/power",shot.move.power == expected and is_equal_approx(float(shot.cast.get("spout_ratio",-1)),snapshot) and f.moves[slot].power == 150)
		for wave in b.surf_waves:
			if wave.release_frame == b.frame_number:
				launch = tick
				shots += 1
				_check(label+"/wave",mud and wave.half_width == 190 and b.projectiles.is_empty())
			if wave.hit_frame == b.frame_number: hit_fx += 1
		for z in b.bursts:
			if z.get("style","") != key: continue
			if z.kind == "five_stream_end": tails += 1
			if z.left != z.max: continue
			if z.kind == "five_hit": hit_fx += 1
			if z.get("stat_down", false): downs += 1
	var emits := int(mode != "cancel")
	var lands := int(mode not in ["cancel","substitute","dodge","air","miss","absorb"])
	var lowers := STATS.has(key) and lands == 1 and mode in ["normal","cpu"]
	_check(label+"/launch-PP",shots == emits and initial_pp-f.pp_left[slot] == emits)
	_check(label+"/once",damage_ticks == lands and hit_fx == lands)
	if mode == "dodge": _check(label+"/dodge event",dodged)
	if STATS.has(key):
		_check(label+"/secondary",e.stages[STATS[key]] == (-6 if mode == "floor" else -int(lowers)) and downs == int(lowers))
	if not mud and lands == 1: _check(label+"/visible tail",tails >= 10 and b.projectiles.is_empty())
	var summary := {"damage":initial_hp - int(e.hp),"cooldown":cooldown}
	b.free()
	await process_frame
	return summary


func _clash(left: String, right: String, weakened := false) -> void:
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	b.setup(IDS[left], IDS[right])
	b.finish_entrance()
	var f = b.player
	var e = b.enemy
	f.ability_id = 0
	e.ability_id = 0
	f.position = Vector2(260,550)
	e.position = Vector2(1590,550)
	if left == "solar_beam" or right == "solar_beam": b.weather.start("sun",b.frame_number,"")
	b.hit_rng.seed = _seed(true,"normal")
	if weakened: f.hp = 1
	var sa: int = f.species.moves.find(left)
	var sb: int = e.species.moves.find(right)
	var checked := false
	var damage := [0,0]
	var expected := -2
	for tick in 290:
		var health := [f.hp,e.hp]
		b.advance(Vector2.ZERO,false,[sa] if tick == 3 else [],Vector2.ZERO,[sb] if tick == 3 else [])
		if not b.ranged_clashes.is_empty():
			checked = true
			# A faster startup can reverse the order of the two real projectiles.
			var clash: Dictionary = b.ranged_clashes[0]
			expected = -1
			if clash.winner >= 0:
				var winner: Dictionary = clash.first if clash.winner == 0 else clash.second
				expected = b.fighters.find(winner.source)
			if weakened: f.hp = f.panel[0]
		for i in 2:
			if b.fighters[i].hp < health[i]:
				damage[i] += 1
	var label := "clash / "+left+" : "+right
	_check(label+"/clash",checked and not b._ranged_release_locked())
	if weakened: _check(label+"/spout clash snapshot",expected == 1)
	_check(label+"/damage",damage == [int(expected==1),int(expected==0)] and (left != right or expected == -1))
	b.free()
	await process_frame


func _moon(tracking: bool) -> void:
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	b.setup(282,252)
	b.finish_entrance()
	var f = b.player
	var e = b.enemy
	f.position = Vector2(285,405)
	e.position = Vector2(1510 if tracking else 369,405)
	var slot: int = f.species.moves.find("moonblast")
	var flight := 0
	var solid := 0
	var frames := 0
	var drops := 0
	var curved := false
	var anchored := true
	var prev := int(e.hp)
	var last_launch := -1
	var previous_head := Vector2.ZERO
	for tick in 90:
		b.advance(Vector2.ZERO,false,[slot] if tick == 3 else [],Vector2.DOWN if tracking and flight > 0 else Vector2.ZERO)
		if prev > e.hp: drops += 1
		prev = e.hp
		for shot in b.projectiles:
			flight += 1
			last_launch = shot.release_frame
			anchored = anchored and Vector2(shot.path.points[0]).is_equal_approx(f.position)
			if flight > 2:
				curved = curved or absf(shot.position.y - f.position.y) > 28.0
		for z in b.bursts:
			if z.kind != "five_stream_end": continue
			if frames == 0: previous_head = z.shot.position
			anchored = anchored and z.shot.release_frame == last_launch and b.projectiles.is_empty() and previous_head == z.shot.position
			frames += 1
			if z.left >= 10: solid += 1
	var label := "Moonblast / tracking" if tracking else "Moonblast / close"
	_check(label+"/single visual contact",anchored and drops == 1 and solid >= 14 and frames == 24)
	_check(label+"/path",curved and flight > 20 if tracking else flight in [1,2,3])
	b.free()
	await process_frame

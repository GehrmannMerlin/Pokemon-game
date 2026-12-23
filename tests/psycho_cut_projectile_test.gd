extends SceneTree
## Exercise the live move, not a synthetic hit or a hand-authored animation.
const Battle = preload("res://scenes/playtest/battle.tscn")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const Volley = preload("res://scenes/playtest/volley_effect.gd")
const KEY := "psycho_cut"
const CAST := 8
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if KEY not in Volley.SHOWCASE_KEYS or not Volley.LIFE.has(KEY):
		printerr("Missing dedicated Psycho Cut cast, projectile or impact route.")
		quit(1)
		return
	for mode in ["far", "chase", "critical", "normal", "shift", "swap", "miss", "tie", "win", "loss"]:
		await _case(mode)
	# Let the last battle's queued audio players and duck timer drain on exit.
	await create_timer(.20, true, false, true).timeout
	quit(int(failed))


# No continuous ray, invisible/malformed polygons or line reaching back to the caster.
func _valid(ops: Array, center: Vector2, radius: float) -> bool:
	if ops.is_empty(): return false
	for op in ops:
		var pts: PackedVector2Array
		if op.kind == "line":
			if not op.width > 0.0: return false
			pts = PackedVector2Array([op.a, op.b])
		elif op.kind == "poly":
			pts = op.points
			if Geometry2D.triangulate_polygon(pts).is_empty(): return false
		else: return false
		for p in pts:
			if not p.is_finite() or p.distance_to(center) > radius: return false
	return true


func _crit_seed(proc: bool) -> int:
	var rng := RandomNumberGenerator.new()
	for i in 200:
		rng.seed = i
		if (rng.randi_range(1, 8) == 1) == proc: return i
	return -1


func _case(mode: String) -> void:
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var clash := mode in ["tie", "win", "loss"]
	if mode == "swap":
		var allies: Array[int] = [150]
		var foes: Array[int] = [252, 258]
		b.setup_teams(allies, foes)
	else:
		b.setup(150, {"tie":150, "win":7, "loss":6}.get(mode, 252))
	b.finish_entrance()
	var f: Fighter = b.player
	var e: Fighter = b.enemy
	f.ability_id = 0
	e.ability_id = 83 if mode in ["critical", "normal"] else 0
	b.hit_rng.seed = 0
	if mode == "miss":
		f.stages.accuracy = -6
		var rng := RandomNumberGenerator.new()
		for i in 200:
			rng.seed = i
			if rng.randi_range(1, 100) > 55:
				b.hit_rng.seed = i
				break
	b.crit_rng.seed = _crit_seed(mode == "critical")
	f.position = b.FLOOR.position if mode == "far" else Vector2(260, 390)
	e.position = b.FLOOR.end if mode == "far" else Vector2(1490, 390)
	var origin := f.position
	var slot: int = f.species.moves.find(KEY)
	var move := f.move_at(slot)
	var ok: bool = move.kind == "projectile" and move.get("volley_fx") == KEY and not move.has("reach")
	ok = ok and move.type == "psychic" and move.category == "physical" and move.official_move_id == 427
	ok = ok and [move.power, move.accuracy, move.pp, move.windup, move.recovery, move.stamina] == [70, 100, 20, 0.26, 0.23, 15.0]
	ok = ok and move.official_secondary == {"crit_rate":1} and move.aerial and move.speed == 2500.0 and move.width == 25.0
	var stream := MoveSfx.stream_for(move)
	if stream != null:
		# Separate battles share both wall-clock guards (move and battle bus).
		# Isolate this clip once per case; live retriggers remain guarded.
		MoveSfx._last_played.erase(stream.resource_path)
		Sfx._last_played.erase(stream.resource_path)
	ok = ok and stream != null and stream.resource_path == "res://assets/audio/sfx/move_gen7/psycho_cut.wav"
	var pp := f.pp_left[slot]
	var initial_hp := e.hp
	var caster_hp := f.hp
	var shots := 0
	var hits := 0
	var holds := 0
	var impacts := 0
	var fades := 0
	var aimed := false
	var shifted := false
	var swapped := false
	var voice := false
	var charge := false
	var flight := false
	var crit := false
	for tick in (260 if clash else 130):
		var shift := false
		if mode == "shift" and not shifted and not b.projectiles.is_empty():
			shift = b.projectiles[0].position.distance_to(e.position) < 188.0
			shifted = shift
		if mode == "swap" and not swapped and shots == 1:
			b._begin_swap(1, 1)
			swapped = true
		var hp := e.hp
		var moving := shift or (mode == "chase" and shots > 0 and hits == 0)
		var reply := [slot if mode == "tie" else 0] if clash and tick == CAST else []
		b.advance(Vector2.ZERO, false, [slot] if tick == CAST else [],
			Vector2.DOWN if moving else Vector2.ZERO, reply, false, false, shift)
		if tick == CAST:
			var player: AudioStreamPlayer = b._move_audio._voice
			voice = is_instance_valid(player) and player.stream == stream and player.playing
		if f.windup_left > 0:
			var age: int = b.frame_number - f.action_started
			var t := float(age + 1) / float(age + f.windup_left)
			var ops := Volley.showcase_cast(b.world_view, f, KEY, age, t, e)
			var center: Vector2 = b.world_view.screen_point(f.position, f.height + 32.0 * f.sprite_scale)
			charge = _valid(ops, center, 95.0 * b.world_view.screen_scale(f.position))
			ok = ok and charge
		if e.hp < hp: hits += 1
		if not b.ranged_clashes.is_empty(): holds += 1
		# The opposing winner can push the caster back *after* a lost clash.
		if mode != "loss" or f.hp == caster_hp:
			ok = ok and f.position.is_equal_approx(origin)
		for shot in b.projectiles:
			if shot.source != f: continue
			var age: int = b.frame_number - shot.frame
			ok = ok and shot.segments == 1 and not shot.has("psybeam_origin")
			if age == 0 and not shot.get("clash_followup", false): shots += 1
			if shot.position.y > 440.0 and shot.direction.y > 0.0: aimed = true
			var ops := Volley.showcase_flight(b.world_view, shot, age)
			var head: Vector2 = b.world_view.screen_point(shot.position, shot.height + 34.0)
			flight = _valid(ops, head, 170.0 * b.world_view.screen_scale(shot.position))
			ok = ok and flight
		for fx in b.bursts:
			if fx.get("style") != KEY: continue
			var ops := Volley.showcase_event(b.world_view, fx)
			var center: Vector2 = b.world_view.screen_point(fx.position, fx.height)
			ok = ok and _valid(ops, center, 180.0 * b.world_view.screen_scale(fx.position))
			if fx.left != fx.max: continue
			if fx.kind == "volley_hit":
				impacts += 1
				crit = fx.get("critical", false)
				ok = ok and e.hp < hp and fx.victim == e
				var regular: Dictionary = fx.duplicate()
				regular.critical = false
				ok = ok and (ops != Volley.showcase_event(b.world_view, regular)) == crit
			elif fx.kind == "volley_showcase_fade":
				fades += 1
				ok = ok and not fx.get("critical", false)
			else: ok = false
		while b.impact_beat.step(): pass
	var expected := int(mode in ["far", "chase", "normal", "critical", "win"])
	ok = ok and voice and charge and flight and shots == 1 and hits == expected and impacts == expected
	ok = ok and f.pp_left[slot] == pp - 1 and b.projectiles.is_empty() and b.ranged_clashes.is_empty()
	ok = ok and holds == (b.RANGED_CLASH_FRAMES if clash else 0) and fades == (2 if mode == "tie" else 1 - expected)
	ok = ok and crit == (mode == "critical") and not (mode == "critical" and e.stages.attack != 6)
	if mode == "chase": ok = ok and aimed
	if mode == "shift": ok = ok and shifted
	if mode == "miss": ok = ok and f.last_release_cast.get("accuracy_passed") == false
	if mode == "loss": ok = ok and f.hp < caster_hp
	if mode == "swap": ok = ok and swapped and b.enemy != e and b.enemy.hp == b.enemy.panel[0]
	print("psycho_cut ", mode, " ok=", ok, " cast/flight/audio=", [charge, flight, voice],
		" shots=", shots, " hits=", hits, " damage=", initial_hp - e.hp, " impacts=", impacts,
		" critical=", crit, " fade=", fades, " clash=", holds, " caster_hp_loss=", caster_hp - f.hp, " target_attack=", e.stages.attack)
	failed = failed or not ok
	b.queue_free()
	await process_frame

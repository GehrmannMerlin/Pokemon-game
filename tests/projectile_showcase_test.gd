extends SceneTree

const Battle = preload("res://scenes/playtest/battle.tscn")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const Volley = preload("res://scenes/playtest/volley_effect.gd")
const USERS := {"sludge_bomb":[88,2], "sludge_wave":[88,3], "bug_buzz":[12,1], "psybeam":[64,2]}
const ORIGINAL := {
	"sludge_bomb":[188,"poison",90,10,0.30,0.27,18.0,{"ailment_chance":30,"meta_ailment_id":5}],
	"sludge_wave":[482,"poison",95,10,0.32,0.29,19.0,{"ailment_chance":10,"meta_ailment_id":5}],
	"bug_buzz":[405,"bug",90,10,0.30,0.27,18.0,{"stat_chance":10}],
	"psybeam":[60,"psychic",65,20,0.24,0.22,14.0,{"ailment_chance":10,"meta_ailment_id":6}],
}
const CAST := 8
# Damage against the same ability-neutral target before the art pass.
const BASE_DAMAGE := {"sludge_bomb":42, "sludge_wave":44, "bug_buzz":77, "psybeam":35}
const MODES := ["clean", "chase", "proc", "blocked", "shift", "miss", "expire", "lost", "tie", "win"]
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for mode: String in MODES:
		for key: String in USERS:
			await _case(key, mode)
	await create_timer(0.2, true, false, true).timeout
	quit(int(failed))


func _original(move: Dictionary, key: String) -> bool:
	var values := [move.official_move_id,move.type,move.power,move.pp,move.windup,move.recovery,
		move.stamina,move.official_secondary]
	return values == ORIGINAL[key] and move.kind == "projectile" and move.category == "special" and (
		move.speed == 2500.0 and move.width == 25.0 and move.accuracy == 100 and move.aerial and
		(key != "bug_buzz" or (move.target_stages == {"special_defense":-1} and move.stage_chance == 10)))


# Pick real RNG rolls instead of patching the moves or mocking status application.
func _seed_for(proc: bool) -> int:
	var rng := RandomNumberGenerator.new()
	for i in 200:
		rng.seed = i
		var roll := rng.randi_range(1, 100)
		if (roll <= 10 if proc else roll > 55): return i
	return -1


func _geometry(ops: Array) -> bool:
	var visible := false
	for op in ops:
		visible = visible or op.color.a > 0.01
		if op.kind == "line":
			if not op.a.is_finite() or not op.b.is_finite() or not op.width > 0.0: return false
		elif op.kind == "poly":
			if op.points.size() < 3: return false
			for p: Vector2 in op.points:
				if not p.is_finite(): return false
		else:
			return false
	return visible


func _case(key: String, mode: String) -> void:
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var actor: int = USERS[key][0]
	var slot: int = USERS[key][1]
	var clash := mode in ["lost", "tie", "win"]
	if mode == "expire":
		var allies: Array[int] = [actor]
		var foes: Array[int] = [252, 258]
		b.setup_teams(allies, foes)
	else:
		# Stronger incoming fire, mirrored cast or weaker water projectile.
		b.setup(actor, {"lost":6, "tie":actor, "win":7}.get(mode, 252))
	b.finish_entrance()
	var f: Fighter = b.player
	var e: Fighter = b.enemy
	f.ability_id = 0
	e.ability_id = 0
	if mode == "blocked":
		match key:
			"bug_buzz": e.stages.special_defense = -6
			"psybeam": e.ability_id = 20
			_: e.ability_id = 17
	if mode == "miss": f.stages.accuracy = -6
	f.position = b.FLOOR.position if mode == "clean" else Vector2(260,390)
	e.position = b.FLOOR.end if mode == "clean" else Vector2(1490,390)
	b.hit_rng.seed = _seed_for(mode in ["proc", "blocked"])
	b.condition_rng.seed = b.hit_rng.seed
	var move := f.move_at(slot)
	var stream := MoveSfx.stream_for(move)
	# The audio guard uses wall-clock time, not simulated battle frames.
	if stream != null:
		var last := int(MoveSfx._last_played.get(stream.resource_path, -MoveSfx.RETRIGGER_MS))
		while Time.get_ticks_msec() - last < MoveSfx.RETRIGGER_MS: await process_frame
	var ok: bool = _original(move, key) and move.get("volley_fx") == key
	ok = ok and stream != null and stream.resource_path == "res://assets/audio/sfx/move_gen7/%s.wav" % key
	var initial_hp := e.hp
	var initial_pp := f.pp_left[slot]
	var initial_defense := int(e.stages.special_defense)
	var shots := 0
	var hits := 0
	var impacts := 0
	var fades := 0
	var statuses := 0
	var held := 0
	var dodged := false
	var swapped := false
	var aimed := false
	var voice := false
	var cast_art := false
	var flight_art := false
	var event_art := 0
	var travel := 0.0
	var applied := false
	for tick in (260 if clash else 130):
		var shift := false
		if mode == "shift" and not dodged and not b.projectiles.is_empty():
			shift = b.projectiles[0].position.distance_to(e.position) < 188.0
			dodged = shift
		if mode == "expire" and not swapped and shots == 1:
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
		if f.windup_left > 0 and tick == CAST + 6:
			var age: int = b.frame_number - f.action_started
			var t := float(age + 1) / float(age + f.windup_left)
			cast_art = _geometry(Volley.showcase_cast(b.world_view, f, key, age, t, e))
		if e.hp < hp:
			hits += 1
			match key:
				"bug_buzz": applied = e.stages.special_defense == initial_defense - 1
				"psybeam": applied = e.effects.has("混乱")
				_: applied = e.major == "中毒"
		if not b.ranged_clashes.is_empty(): held += 1
		var active := 0
		for shot in b.projectiles:
			if shot.source != f: continue
			active += 1
			var age: int = b.frame_number - shot.frame
			var distance := float(shot.get("showcase_travel", 0.0))
			ok = ok and shot.segments == 1 and shot.move.get("volley_fx") == key
			if age == 0:
				if not shot.get("clash_followup", false): shots += 1
				ok = ok and distance == 0.0
			else:
				ok = ok and distance > travel
				if age == 3: flight_art = _geometry(Volley.showcase_flight(b.world_view, shot, age))
			travel = distance
			if shot.position.y > 440.0 and shot.direction.y > 0.0: aimed = true
		ok = ok and active <= 1
		for fx in b.bursts:
			if fx.kind not in ["volley_hit", "volley_showcase_fade", "volley_showcase_status"]: continue
			ok = ok and fx.style == key
			if fx.left == fx.max - 3 and _geometry(Volley.showcase_event(b.world_view, fx)): event_art += 1
			if fx.left != fx.max: continue
			match fx.kind:
				"volley_hit":
					impacts += 1
					ok = ok and e.hp < hp and fx.victim == e
				"volley_showcase_fade":
					fades += 1
					ok = ok and e.hp == hp
				"volley_showcase_status":
					statuses += 1
					ok = ok and e.hp < hp and applied and fx.victim == e
		while b.impact_beat.step(): pass
	var expected := int(mode in ["clean", "chase", "proc", "blocked", "win"])
	var fx_count := impacts + fades + statuses
	ok = ok and voice and cast_art and flight_art and event_art == fx_count
	ok = ok and shots == 1 and hits == expected and impacts == expected and b.projectiles.is_empty()
	ok = ok and f.pp_left[slot] == initial_pp - 1 and b.ranged_clashes.is_empty()
	ok = ok and held == (b.RANGED_CLASH_FRAMES if clash else 0)
	ok = ok and fades == (2 if mode == "tie" else 1 - expected)
	ok = ok and applied == (mode == "proc") and statuses == int(applied and key != "psybeam")
	match mode:
		"clean": ok = ok and initial_hp - e.hp == BASE_DAMAGE[key]
		"chase": ok = ok and aimed
		"shift": ok = ok and dodged
		"miss": ok = ok and f.last_release_cast.get("accuracy_passed") == false
		"expire": ok = ok and swapped and b.enemy != e and b.enemy.hp == b.enemy.panel[0]
	print(key, " ", mode, " ok=", ok, " shots=", shots, " damage=", initial_hp - e.hp, " impacts=", impacts,
		" fades=", fades, " applied=", applied, " statuses=", statuses, " clash=", held, " sound=", voice,
		" art=", [cast_art, flight_art, event_art])
	failed = failed or not ok
	b.queue_free()
	await process_frame

extends SceneTree
const Battle = preload("res://scenes/playtest/battle.tscn")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const Roster = preload("res://scripts/playtest/roster.gd")

var checks := 0
var failed := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL: ", label)

func run() -> void:
	for key in ["tri_attack", "zap_cannon", "rock_blast"]:
		check(Roster.get_move(key).get("onslaught_ranged", "") == key, key + " uses dedicated profile")
	if Roster.get_move("zap_cannon").has("onslaught_ranged"):
		for mode in ["hit", "move", "accuracy", "immune", "air"]:
			await fight(462, "zap_cannon", mode)
		for mode in ["hit", "status", "suppressed", "substitute", "protect", "dodge"]:
			await fight(137, "tri_attack", mode)
		for mode in ["hit", "skill_link", "knockout", "swap", "swap_after_hit"]:
			await fight(111, "rock_blast", mode)
	print("FIVE ONSLAUGHT RANGED: ", checks, " checks; failures=", failed)
	await create_timer(0.2).timeout
	quit(int(failed > 0))

func fight(species: int, key: String, mode: String) -> void:
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var defender := 76 if mode == "immune" else (6 if mode == "air" else (412 if mode == "protect" else 143))
	if mode in ["swap", "swap_after_hit"]:
		var ours: Array[int] = [species]
		var theirs: Array[int] = [defender, 258]
		b.setup_teams(ours, theirs)
	else:
		b.setup(species, defender)
	b.finish_entrance()
	var f = b.player
	var e = b.enemy
	var slot: int = f.species.moves.find(key)
	check(slot >= 0, key + " available on demo species")
	if slot < 0:
		b.free()
		return
	f.ability_id = 92 if mode in ["skill_link", "knockout", "swap_after_hit"] else 0
	e.ability_id = 19 if mode == "suppressed" else 0
	f.position = Vector2(270, 520)
	e.position = Vector2(1300, 520)
	if mode == "air":
		e.flight_state = Fighter.FlightState.FLYING
		e.height = Fighter.FLIGHT_HEIGHT
	var protect_slot: int = e.species.moves.find("protect")
	var swap_started := false
	if mode == "substitute":
		e.substitute_hp = 999
	if mode == "knockout":
		e.hp = 1
	var threshold := 50 if key == "zap_cannon" else 90
	for n in 256:
		b.hit_rng.seed = n
		if (b.hit_rng.randi_range(1, 100) <= threshold) != (mode == "accuracy"):
			b.hit_rng.seed = n
			break
	for n in 256:
		b.condition_rng.seed = n
		b.condition_rng.randi_range(0, 2)
		if (b.condition_rng.randi_range(1, 100) <= 20) == (mode in ["status", "suppressed"]):
			b.condition_rng.seed = n
			break
	var pp: int = f.pp_left[slot]
	var launch_frames: Array[int] = []
	var impact_ticks := {}
	var condition_ticks := {}
	var hit_ticks := 0
	var rock_voice := 0
	var rock_impact_path: String = preload("res://scripts/audio/five_onslaught_sfx.gd").stream_for("rock_blast", &"impact").resource_path
	var maximum_y_deviation := 0.0
	var maximum_shot_height := 0.0
	var saw_whizz := false
	for tick in 160:
		var before: int = e.hp
		var elapsed: int = 0 if launch_frames.is_empty() else b.frame_number - launch_frames[0]
		var moved: bool = mode == "move" and not launch_frames.is_empty()
		var dodged: bool = mode == "dodge" and elapsed == 21
		if not swap_started and ((mode == "swap" and elapsed >= 4) or (mode == "swap_after_hit" and hit_ticks >= 1)):
			b._begin_swap(1, 1)
			swap_started = true
		if key == "rock_blast":
			# A previous unrelated hit (or a fast replay) must not silence a true shard's cue.
			b._last_impact_ms = Time.get_ticks_msec()
			Sfx._last_played.erase(rock_impact_path)
		b.advance(Vector2.ZERO, false, [slot] if tick == 2 else [],
			Vector2.DOWN if moved else (Vector2.LEFT if dodged else Vector2.ZERO),
			[protect_slot] if mode == "protect" and elapsed == 12 else [], false, false, dodged)
		hit_ticks += int(e.hp < before)
		rock_voice += int(key == "rock_blast" and Sfx._last_played.has(rock_impact_path))
		for shot in b.projectiles:
			if shot.move.get("onslaught_ranged", "") != key:
				continue
			if int(shot.release_frame) == b.frame_number:
				launch_frames.append(b.frame_number)
			maximum_shot_height = maxf(maximum_shot_height, float(shot.height))
			saw_whizz = saw_whizz or shot.has("zap_whizz_frame")
			if mode == "move" and int(shot.release_frame) <= b.frame_number:
				maximum_y_deviation = maxf(maximum_y_deviation, absf(Vector2(shot.position).y - 520.0))
		for event in b._five_events:
			if event.key != key:
				continue
			if event.phase == "impact":
				impact_ticks[event.start] = true
			elif event.phase == "status":
				condition_ticks[event.start] = event.params.status
	var landed := mode not in ["move", "accuracy", "immune", "substitute", "protect", "dodge", "swap"]
	check(f.pp_left[slot] == pp - 1, key + " " + mode + ": one PP")
	check(not launch_frames.is_empty(), key + " " + mode + ": launched")
	check(hit_ticks == impact_ticks.size(), key + " " + mode + ": HP events match visual contacts")
	if key == "rock_blast":
		check(rock_voice == hit_ticks, mode + ": per-contact audio bypasses generic impact rate gate")
		var hit_count_ok: bool = hit_ticks >= 2 and hit_ticks <= 5 if mode == "hit" else (
			hit_ticks > 0 and hit_ticks < 5 if mode == "swap_after_hit" else hit_ticks == (
				1 if mode == "knockout" else (0 if mode == "swap" else 5)))
		check(hit_count_ok, key + " " + mode + ": actual multi-hit count")
		if mode not in ["knockout", "swap", "swap_after_hit"]:
			check(hit_ticks == launch_frames.size(), key + " " + mode + ": every spaced rock connects")
		for i in range(1, launch_frames.size()):
			check(launch_frames[i] - launch_frames[i-1] == 7, key + " " + mode + ": seven combat ticks between stones")
	else:
		check(hit_ticks == int(landed) and launch_frames.size() == 1, key + " " + mode + ": single logical shot/contact")
	if mode == "move":
		check(maximum_y_deviation < 0.01, "Zap Cannon flies straight even when the target moves")
	if mode == "air":
		check(maximum_shot_height > float(Fighter.FLIGHT_HEIGHT) * 0.70, "Zap Cannon interpolates to its original airborne aim")
	if mode in ["swap", "swap_after_hit"]:
		check(b.enemy != e and b.enemy.hp == b.enemy.panel[0], "remaining rocks do not hit the arriving reserve")
	if key == "zap_cannon":
		check(saw_whizz == (mode == "accuracy"), "only an accuracy miss carries the harmless whizz")
	var status_expected := (key == "zap_cannon" and mode in ["hit", "air"]) or mode == "status"
	check((not e.major.is_empty()) == status_expected and condition_ticks.size() == int(status_expected), key + " " + mode + ": only applied status gets a cue")
	if key == "zap_cannon" and status_expected:
		check(e.major == "麻痹", "successful Zap Cannon inflicts paralysis")
	b.free()
	await process_frame

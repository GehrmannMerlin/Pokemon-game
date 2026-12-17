extends SceneTree
const Battle = preload("res://scenes/playtest/battle.tscn")
var failures := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func run() -> void:
	for mode in ["hit", "substitute", "accuracy"]:
		await shoot(mode)
	print("GUNK STREAM: ",checks," checks, failures=",failures)
	await create_timer(0.35).timeout
	quit(int(failures > 0))

func shoot(mode: String) -> void:
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	b.setup(316, 143)
	b.finish_entrance()
	var f = b.player
	var e = b.enemy
	f.ability_id = 0
	e.ability_id = 0
	f.position = Vector2(300, 520)
	e.position = Vector2(1260, 520)
	if mode == "substitute":
		e.substitute_hp = 999
	for seed_value in 300:
		b.hit_rng.seed = seed_value
		var roll: int = b.hit_rng.randi_range(1,100)
		if (roll > 85 if mode == "accuracy" else roll < 65):
			b.hit_rng.seed = seed_value
			break
	var slot: int = f.species.moves.find("gunk_shot")
	var pp: int = f.pp_left[slot]
	var hp: int = e.hp
	var count := 0
	var long_stream := 0
	var short_stream := 0
	for frame in 120:
		var old: int = e.hp
		b.advance(Vector2.ZERO, false, [slot] if frame == 1 else [], Vector2.ZERO, [])
		count += int(old > e.hp)
		for effect in b.get("_six_gunk_streams") if b.get("_six_gunk_streams") != null else []:
			if effect.get("victim") == e:
				long_stream += 1
			else:
				short_stream += 1
	check(f.pp_left[slot] == pp - 1, mode + " one PP")
	check((e.hp < hp) == (mode == "hit") and count == int(mode == "hit"), mode + " correct damage count")
	check(long_stream >= 38 if mode == "hit" else long_stream == 0, mode + " long visual sustain requires body contact")
	check(short_stream >= 3 and short_stream < 13 if mode != "hit" else short_stream == 0, mode + " false hit only retracts")
	var remaining: Variant = b.get("_six_gunk_streams")
	check(remaining is Array and remaining.is_empty() and b.projectiles.is_empty(), mode + " includes clean end")
	b.free()
	await process_frame

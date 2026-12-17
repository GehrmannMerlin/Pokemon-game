extends SceneTree
const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")

var failures := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", label)

func run() -> void:
	for row in [[481, "extrasensory", 326], [316, "gunk_shot", 441], [485, "magma_storm", 463]]:
		var key: String = row[1]
		var move := Roster.get_move(key)
		check(move.kind == "projectile" and move.get("six_ranged", false), key + ": dedicated projectile")
		if not move.get("six_ranged", false):
			continue
		for mode in ["hit", "substitute", "dodge"]:
			await fight(int(row[0]), key, int(row[2]), mode)
		if row[2] != 326:
			await fight(int(row[0]), key, int(row[2]), "miss")
		if row[2] == 463:
			await fight(int(row[0]), key, int(row[2]), "suppressed")
	print("SIX RANGED RUNTIME: ", checks, " checks, failures=", failures)
	quit(int(failures > 0))

func fight(species: int, key: String, id: int, mode: String) -> void:
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	b.setup(species, 150)
	b.finish_entrance()
	var f = b.player
	var e = b.enemy
	f.ability_id = 0
	e.ability_id = 19 if mode == "suppressed" else 0
	f.position = Vector2(300, 510)
	e.position = Vector2(1290, 510)
	if mode == "substitute":
		e.substitute_hp = 999
	var slot: int = f.species.moves.find(key)
	check(slot >= 0, key + " default roster")
	if slot < 0:
		b.free()
		return
	for seed_value in range(300):
		b.hit_rng.seed = seed_value
		var roll: int = b.hit_rng.randi_range(1, 100)
		if (roll > 85 if mode == "miss" else roll < 65):
			b.hit_rng.seed = seed_value
			break
	var initial: int = e.hp
	var pp: int = f.pp_left[slot]
	var damage_ticks := 0
	var saw_lift := false
	var saw_fall := false
	var saw_hold := false
	var saw_bind := false
	var launch := -1
	for i in range(175):
		var before: int = e.hp
		var dodge := mode == "dodge" and launch >= 0 and i == launch + 20
		b.advance(Vector2.ZERO, false, [slot] if i == 2 else [], Vector2.LEFT if dodge else Vector2.ZERO, [], false, false, dodge)
		if not b.projectiles.is_empty() and launch < 0:
			launch = i
		damage_ticks += int(e.hp < before)
		saw_bind = saw_bind or b._six_magma_binds.has(e)
		if b._six_catches.has(e):
			saw_hold = true
			var lift: Vector2 = b._six_catch_profile(b._six_catches[e])
			saw_fall = saw_fall or saw_lift and lift.x < 20.0
			saw_lift = saw_lift or lift.x > 40.0
	var landed := mode in ["hit", "suppressed"]
	check(launch >= 0 and f.pp_left[slot] == pp - 1, key + " " + mode + ": one release")
	check(damage_ticks == int(landed) and (e.hp < initial) == landed, key + " " + mode + ": one or no hit")
	check(saw_hold == (id == 326 and landed) and saw_lift == saw_hold and saw_fall == saw_hold and b._six_catches.is_empty(),
		key + " " + mode + ": sphere timeline and cleanup")
	check(saw_bind == (id == 463 and mode == "hit"), key + " " + mode + ": actual bind drives vortex")
	if saw_bind:
		b._six_magma_binds.erase(e)
		b.free()
		await process_frame
		return
	b.free()
	await process_frame

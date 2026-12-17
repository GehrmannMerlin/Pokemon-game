extends SceneTree
const Battle := preload("res://scenes/playtest/battle.tscn")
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
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	b.setup(377,143)
	b.finish_entrance()
	b.player.position = Vector2(302,524)
	b.enemy.position = Vector2(1270,485)
	var source_start: Vector2 = b.player.position
	var destination: Vector2 = b.enemy.position
	b.player.ability_id = 99  # No Guard makes the visual timing deterministic without touching the move.
	b.enemy.ability_id = 0
	var before: int = b.enemy.hp
	var slot: int = b.player.species.moves.find("stone_edge")
	var pp: int = b.player.pp_left[slot]
	var first_wave := -1
	var expected_arrival := -1
	var hit_frame := -1
	var impact_count := 0
	var stayed := true
	var record := {}
	for i in range(92):
		var hp: int = b.enemy.hp
		b.advance(Vector2.ZERO,false,[slot] if i==3 else [],Vector2.ZERO)
		if b.enemy.hp < hp:
			hit_frame = b.frame_number
			impact_count += 1
		for evt in b._five_events:
			if evt.key != "stone_edge" or evt.phase != "spines":
				continue
			if first_wave < 0:
				first_wave = int(evt.start)
				expected_arrival = first_wave + int(evt.params.travel_frames)
				record = evt
			if b.frame_number < expected_arrival:
				stayed = stayed and b.enemy.hp == before
	check(first_wave >= 0 and not record.is_empty(), "full arena casts launch sequential grounded spines")
	if not record.is_empty():
		check(Vector2(record.a).distance_to(source_start) <= 55.0, "spines originate in front of caster")
		check(Vector2(record.b).is_equal_approx(destination), "endpoint stays at real locked ground position")
		check(expected_arrival - first_wave >= 12, "long waves have readable travel")
	check(stayed and hit_frame == expected_arrival and impact_count == 1, "only arriving spine can deal one HP event")
	check(b.player.pp_left[slot] == pp - 1 and b.player.position == source_start, "one PP and caster stays rooted during cast")
	b.queue_free()
	await create_timer(.65).timeout
	print("STONE EDGE SPINES V2: ", checks, " checks, failures=", failures)
	quit(int(failures > 0))

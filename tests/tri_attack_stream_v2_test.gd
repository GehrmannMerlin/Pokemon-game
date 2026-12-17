extends SceneTree
const Battle = preload("res://scenes/playtest/battle.tscn")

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
	for mode in ["hold", "protect", "substitute", "immune", "swap_after_contact", "caster_recalled"]:
		await fight(mode)
	print("TRI STREAM V2: ", checks, " checks; failures=", failed)
	await create_timer(.5).timeout
	quit(int(failed > 0))

func fight(mode: String) -> void:
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var ours: Array[int] = [137, 25]
	var theirs: Array[int] = [412 if mode == "protect" else (94 if mode == "immune" else 143), 258]
	b.setup_teams(ours, theirs)
	b.finish_entrance()
	var supported := b.has_method("_tri_sustain_geometry")
	if mode == "hold":
		check(supported, "Tri Attack links live endpoints after impact")
	if not supported:
		b.free()
		await process_frame
		return
	var source = b.player
	var target = b.enemy
	source.ability_id = 0
	target.ability_id = 0
	source.position = Vector2(240, 530)
	target.position = Vector2(1400, 530)
	if mode == "substitute":
		target.substitute_hp = 999
	var slot: int = source.species.moves.find("tri_attack")
	var guard: int = target.species.moves.find("protect")
	var initial_pp: int = source.pp_left[slot]
	var initial_hp: int = target.hp
	var damage_events := 0
	var spawn_frame := -1
	var first_link := -1
	var last_link := -1
	var flight_seen := false
	var linked_ages := {}
	var identity_checked := false
	var swap_started := false
	var recounted_status := {}
	b.condition_rng.seed = 56
	for i in 160:
		var before: int = target.hp
		var enemy_slots := [guard] if mode == "protect" and spawn_frame >= 0 and b.frame_number - spawn_frame == 16 else []
		if not swap_started and first_link >= 0 and mode in ["swap_after_contact", "caster_recalled"]:
			swap_started = true
			b._begin_swap(1 if mode == "swap_after_contact" else 0, 1)
		b.advance(Vector2.ZERO, false, [slot] if i == 2 else [], Vector2.ZERO, enemy_slots)
		damage_events += int(target.hp < before)
		for shot in b.projectiles:
			if shot.move.name == "三重攻击":
				flight_seen = true
				if spawn_frame < 0:
					spawn_frame = b.frame_number
		for event in b._five_events:
			if event.key != "tri_attack":
				continue
			if event.phase == "status":
				recounted_status[event.start] = true
			if event.phase != "sustain":
				continue
			var g: Dictionary = b._tri_sustain_geometry(event)
			if g.is_empty():
				continue
			if first_link < 0:
				first_link = b.frame_number
			last_link = b.frame_number
			linked_ages[b.frame_number - int(event.start)] = true
			if not identity_checked:
				var saved: Vector2 = target.position
				target.position += Vector2(16.0, -11.0)
				var shifted: Dictionary = b._tri_sustain_geometry(event)
				target.position = saved
				check(Vector2(shifted.head).is_equal_approx(Vector2(g.head) + Vector2(16.0, -11.0)),
					mode + ": target endpoint follows the actual target")
				check(Vector2(g.muzzle).distance_to(source.position) <= 20.0, mode + ": continuous source endpoint")
				identity_checked = true
	var hit := mode in ["hold", "swap_after_contact", "caster_recalled"]
	check(flight_seen and source.pp_left[slot] == initial_pp - 1, mode + ": only one cast and PP")
	check(damage_events == int(hit) and (target.hp < initial_hp) == hit, mode + ": one real hit only")
	check(recounted_status.size() <= 1, mode + ": no further status rolls")
	if mode == "hold":
		check(linked_ages.size() == 24 and last_link - first_link == 23, "full contiguous 24-frame post-contact beam")
	elif hit:
		check(linked_ages.size() == 1 and swap_started, mode + ": recall cuts link without tracking replacement")
	else:
		check(linked_ages.is_empty(), mode + ": no linked target effect on unconfirmed contact")
	b.free()
	await process_frame

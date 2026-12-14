extends SceneTree
const Battle = preload("res://scenes/playtest/battle.tscn")
const Volley = preload("res://scenes/playtest/volley_effect.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var battle := Battle.instantiate()
	root.add_child(battle)
	battle.set_physics_process(false)
	battle.setup(64, 252)
	battle.finish_entrance()
	battle.player.position = Vector2(405, 625)
	battle.enemy.position = Vector2(1285, 575)
	battle.hit_rng.seed = 0
	battle.condition_rng.seed = 0
	var hp: int = battle.enemy.hp
	var anchors := 0
	var held := 0
	var hits := 0
	var shots := 0
	for tick in 112:
		battle.advance(Vector2.ZERO, false, [2] if tick == 14 else [])
		for shot in battle.projectiles:
			if shot.move.get("volley_fx") != "psybeam": continue
			var age: int = battle.frame_number - int(shot.frame)
			if age == 0: shots += 1
			if age < 15: continue
			if shot.has("psybeam_origin"):
				var start: Vector2 = battle.world_view.screen_point(shot.psybeam_origin, shot.psybeam_lift)
				var tip: Vector2 = battle.world_view.screen_point(shot.position, float(shot.height) + 34.0)
				var span := start.distance_to(tip)
				for op in Volley.showcase_flight(battle.world_view, shot, age):
					if op.kind == "line" and op.a.distance_to(start) < 0.01 and op.b.distance_to(tip) < 0.01 and op.a.distance_to(op.b) > span - 0.02:
						anchors += 1
						break
		for burst in battle.bursts:
			if burst.left != burst.max: continue
			if burst.kind == "volley_hit" and burst.style == "psybeam": hits += 1
			if burst.kind == "psybeam_stream_end":
				if not Volley.showcase_event(battle.world_view, burst).is_empty(): held += 1
		while battle.impact_beat.step(): pass
	var ok: bool = shots == 1 and hits == 1 and anchors >= 4 and held == 1 and hp - battle.enemy.hp == 35
	print("psybeam_continuous ok=", ok, " shots=", shots, " actual_hits=", hits, " damage=", hp - battle.enemy.hp,
		" full_span_frames=", anchors, " visual_only_contact=", held)
	quit(0 if ok else 1)

extends SceneTree

const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
const Martial = preload("res://scenes/playtest/martial_effect.gd")

func _initialize() -> void:
	trial.call_deferred()

func trial() -> void:
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	b.setup(57,252)
	b.finish_entrance()
	var f = b.player
	var e = b.enemy
	f.position = Vector2(355,600)
	e.position = Vector2(1030,600)
	b._screens[1] = {"反射壁":500}
	b.hit_rng.seed = 42
	f.ability_id = 0
	e.ability_id = 0
	var slot := -1
	for i in f.moves.size():
		if f.move_at(i).get("martial_fx") == "brick_break": slot = i
	if slot < 0:
		printerr("Fixture cannot use Brick Break")
		quit(1)
		return
	var atlas := FileAccess.file_exists("res://assets/pokemon/vfx/brick_break_v3_impact.png")
	var audio := MoveSfx.stream_for(f.move_at(slot))
	var original_audio := audio != null and audio.resource_path.ends_with("/move_gen7/brick_break.wav")
	var wake_life := 0
	var hits := 0
	var shatters := 0
	for tick in 96:
		var hp: int = e.hp
		b.advance(Vector2.ZERO,false,[slot] if tick==12 else [],Vector2.ZERO,[],false,false,false)
		for fx in b.bursts:
			if fx.get("style") != "brick_break": continue
			if fx.kind == "martial_wake": wake_life = maxi(wake_life,int(fx.max))
			if fx.kind == "martial_hit" and fx.left == fx.max:
				if e.hp >= hp:
					printerr("Chop FX emitted without damage")
					quit(1)
					return
				hits += 1
				shatters += int(fx.wall)
		while b.impact_beat.step(): pass
	print("Brick V3 atlas=",atlas," wake life=",wake_life," hit=",hits," shatter=",shatters," source_audio=",original_audio)
	b.queue_free()
	await process_frame
	quit(int(not (atlas and wake_life >= 12 and hits == 1 and shatters == 1 and original_audio)))

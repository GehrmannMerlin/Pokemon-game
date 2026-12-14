extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1

func _run() -> void:
	var host := Node.new()
	root.add_child(host)
	var audio := MoveSfx.new()
	var first := {}
	var second := {}
	audio.begin_cast(host, {"name":"水炮"}, first, 1, true)
	var old := audio._voice
	_check(is_instance_valid(old), "release")
	audio.begin_cast(host, {"name":"冲浪"}, {}, 1, false)
	_check(audio._voice == old, "simultaneous priority")
	await create_timer(0.10).timeout
	audio.begin_cast(host, {"name":"喷射火焰"}, second, 7, true)
	var current := audio._voice
	audio.contact(first)
	await create_timer(0.12).timeout
	_check(not is_instance_valid(old), "previous voice freed")
	_check(is_instance_valid(current) and current.playing, "late hit preserves current voice")
	audio.contact(second)
	audio.contact(second)
	await create_timer(0.10).timeout
	_check(not is_instance_valid(current), "hit ends voice")
	var instant := {}
	audio.begin_cast(host, {"name":"地震"}, instant, 22, true)
	audio.contact(instant)
	_check(is_instance_valid(audio._voice) and audio._voice.playing, "instant attack onset")
	await create_timer(0.20).timeout
	_check(not is_instance_valid(audio._voice), "instant attack ends")
	audio.begin_cast(host, {"name":"冲浪"}, {}, 40, true)
	await create_timer(0.95).timeout
	_check(not is_instance_valid(audio._voice), "miss duration limit")
	audio.begin_clash(host, {"name":"水炮"}, {"name":"喷射火焰"})
	audio.end_clash()
	for child in host.get_children():
		if child is AudioStreamPlayer:
			_check(not child.stream.resource_path.contains("/clash/"), "no explosion on interruption")
	var battle := preload("res://scenes/playtest/battle.tscn").instantiate()
	root.add_child(battle)
	battle.set_physics_process(false)
	battle.setup(258, 252)
	battle.finish_entrance()
	var fighter = battle.player
	fighter.moves[0] = preload("res://scripts/playtest/roster.gd").get_move("water_gun")
	_check(battle._start_move(fighter, battle.enemy, Vector2.RIGHT, 0), "start cast")
	var windup_voice = battle._move_audio._voice
	_check(fighter.windup_left > 0 and is_instance_valid(windup_voice), "sound during windup")
	battle._cancel(fighter)
	await create_timer(0.2).timeout
	_check(not is_instance_valid(windup_voice), "cancel ends windup voice")
	battle.queue_free()
	host.queue_free()
	await process_frame
	print("Move voice failures: ", failures)
	# Let the audio mixer retire playback handles after scene teardown.
	await create_timer(0.2, true, false, true).timeout
	quit(1 if failures else 0)

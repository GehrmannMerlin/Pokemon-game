extends SceneTree
## Exercises the actual equipped moves, not a synthetic hit callback.
const Roster = preload("res://scripts/playtest/roster.gd")
const Battle = preload("res://scenes/playtest/battle.tscn")
const USERS := {"judgment":493, "origin_pulse":382, "roar_of_time":483, "spacial_rend":484}
const CC0 := "res://assets/audio/sfx/move_cc0/"
var failures := 0
var scenarios := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _run() -> void:
	var audio := MoveSfx.new()
	for key: String in USERS:
		var m := Roster.get_move(key)
		var stream := MoveSfx.stream_for(m)
		check(stream != null and stream.resource_path == CC0 + key + ".wav" and
			stream == MoveSfx.stream_for({"official_move_id":m.official_move_id}) and
			stream == MoveSfx.stream_for({"name":m.name}), key + ": ID / name must resolve to open mix")
		check(audio.has_impact(m), key + ": dedicated damage cue")
	check(audio.has_method("release_legendary"), "missing emission hook")
	if failures:
		quit(1)
		return
	var opts := OS.get_cmdline_user_args()
	if not "--mix-only" in opts:
		for key: String in USERS:
			var contact := await exercise(key, "hit")
			for mode in ["cancel", "dodge", "immune", "substitute"]:
				await exercise(key, mode, contact)
			if key != "judgment":
				await exercise(key, "clash")
	if "--mix" in opts or "--mix-only" in opts:
		await mix_check()
	await create_timer(.23).timeout
	print("Legendary audio: %d scenarios, %d failures" % [scenarios, failures])
	quit(int(failures > 0))


func exercise(key: String, mode: String, contact := -1) -> int:
	scenarios += 1
	var label := key + "/" + mode
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	b.setup(USERS[key], USERS[key] if mode == "clash" else 252)
	b.finish_entrance()
	b.player.ability_id = 0
	b.enemy.ability_id = 0
	b.player.position = Vector2(300, 510)
	b.enemy.position = Vector2(1360, 510)
	b.hit_rng.seed = 6
	if mode == "substitute":
		b.enemy.substitute_hp = 999
	if mode == "immune":
		if key == "origin_pulse":
			b.enemy.ability_id = 11
		else:
			b.enemy.changed_type = "ghost" if key == "judgment" else "fairy"
	var slot: int = b.player.species.moves.find(key)
	check(slot >= 0, label + ": equipped")
	var events := {}
	b.child_entered_tree.connect(func(node: Node):
		if not node is AudioStreamPlayer or node.stream == null: return
		var path: String = node.stream.resource_path
		var file := path.get_file().get_basename()
		if path.begins_with(CC0):
			var loop := AudioStreamWAV.LOOP_FORWARD if file.ends_with("_clash") else AudioStreamWAV.LOOP_DISABLED
			check(node.bus == &"SFX" and node.stream.loop_mode == loop, label + ": bus/loop " + file)
		if not events.has(file): events[file] = []
		events[file].append(b.frame_number))
	var start := -1
	var launch := -1
	var clash := -1
	var hit := -1
	var hit_tick := -1
	for tick in (305 if mode == "clash" else 137):
		if tick == 4 and mode == "cancel": b._cancel(b.player)
		var press := [slot] if tick == 3 else []
		var dodge := mode == "dodge" and tick == contact - 4
		var hp := int(b.enemy.hp)
		var winding: bool = b.player.action_slot == slot
		b.advance(Vector2.ZERO, false, press, Vector2.UP if dodge else Vector2.ZERO,
			press if mode == "clash" else [], false, false, dodge)
		if tick == 3:
			start = b.frame_number
			var v: AudioStreamPlayer = b._move_audio._voice
			check(is_instance_valid(v) and v.playing and
				absf(v.stream.get_length()/v.pitch_scale - b.player.windup_left/60.0) < .030,
				label + ": audible preparation synchronized to windup")
		if winding and b.player.action_slot < 0 and launch < 0: launch = b.frame_number
		if clash < 0 and not b.ranged_clashes.is_empty(): clash = b.frame_number
		if b.enemy.hp < hp:
			hit = b.frame_number
			hit_tick = tick
		while b.impact_beat.step(): pass
	check((launch >= 0) == (mode != "cancel"), label + ": actual launch")
	check((hit >= 0) == (mode == "hit"), label + ": damage outcome")
	check((clash >= 0) == (mode == "clash"), label + ": clash outcome")
	check(events.get(key,[]) == [start], label + ": one charge cue")
	check(events.get(key + "_release",[]) == ([launch] if launch >= 0 else []), label + ": shot timing")
	check(events.get(key + "_impact",[]) == ([hit] if hit >= 0 else []), label + ": HP loss only")
	check(events.get(key + "_clash",[]) == ([clash] if clash >= 0 else []), label + ": one clash loop")
	check(b._move_audio._cast.is_empty() and b._move_audio.clash_voices.is_empty(), label + ": voices released")
	for generic in ["se_hit_normal", "se_hit_weak", "se_hit_super"]:
		check(not events.has(generic), label + ": no additional generic impact")
	print(label, " launch=", launch, " HP loss=", hit, " events=", events)
	b.free()
	# Battle and audio throttles use real time, not simulated ticks.
	var resume := Time.get_ticks_msec() + maxi(MoveSfx.RETRIGGER_MS, Sfx.BATTLE_RETRIGGER_MS) + 10
	while Time.get_ticks_msec() < resume:
		await process_frame
	return hit_tick


func mix_check() -> void:
	var host := Node.new()
	root.add_child(host)
	var audio := MoveSfx.new()
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 2.0
	var master := AudioServer.get_bus_index(&"Master")
	var music := AudioServer.get_bus_index(&"Music")
	Sfx.restore_music()
	var rest := AudioServer.get_bus_volume_db(music)
	var effect := AudioServer.get_bus_effect_count(master)
	AudioServer.add_bus_effect(master, capture)
	await create_timer(.17).timeout
	for key: String in USERS:
		var m := Roster.get_move(key)
		var token := {}
		audio.begin_cast(host, m, token, 1, true, roundi(m.windup * 60.0))
		await sample(capture, m.windup, key + ": focus")
		audio.call("release_legendary", host, m, token)
		var release := audio._voice
		check(is_instance_valid(release) and release.stream.resource_path == CC0 + key + "_release.wav", key + ": emission")
		await sample(capture, .28, key + ": release")
		audio.call("release_legendary", host, m, token)
		check(is_instance_valid(release) and release == audio._voice, key + ": single onset")
		audio.contact(token)
		audio.rush_impact(host, m, 2.0)
		var dip := -12.0 if key == "roar_of_time" else Sfx.DUCK_DB
		check(is_equal_approx(AudioServer.get_bus_volume_db(music), rest + dip), key + ": music dip")
		await sample(capture, .68, key + ": HP loss")
		check(is_equal_approx(AudioServer.get_bus_volume_db(music), rest), key + ": music restored")
		check(host.get_child_count() == 0, key + ": retired hit")
		if key == "judgment": continue
		audio.begin_clash(host, m, m)
		await sample(capture, 1.29, key + ": clash")
		check(audio.clash_voices.size() == 1 and audio.clash_voices[0].playing, key + ": loop held")
		audio.end_clash()
		await create_timer(.16).timeout
		check(host.get_child_count() == 0, key + ": retired clash")
	AudioServer.remove_bus_effect(master, effect)
	host.free()


func sample(capture: AudioEffectCapture, seconds: float, label: String) -> void:
	capture.clear_buffer()
	await create_timer(seconds).timeout
	var peak := 0.0
	for pair in capture.get_buffer(capture.get_frames_available()):
		peak = maxf(peak, maxf(absf(pair.x), absf(pair.y)))
	check(peak > .01 and peak < .99, label + ": silent/clipped")
	print(label, " peak ", "%.2f dBFS" % linear_to_db(peak))

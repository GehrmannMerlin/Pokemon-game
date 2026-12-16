extends SceneTree
## Check real battle event timing as well as audible output through Godot's mixer.
const Roster = preload("res://scripts/playtest/roster.gd")
const Battle = preload("res://scenes/playtest/battle.tscn")
const CC0 := "res://assets/audio/sfx/move_cc0/"
const USERS := {"solar_beam":357, "aurora_beam":87, "water_spout":320, "muddy_water":259, "moonblast":282}
var errors := 0
var cases := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, description: String) -> void:
	if not ok:
		errors += 1
		push_error(description)


func _run() -> void:
	var audio := MoveSfx.new()
	for key: String in USERS:
		var move := Roster.get_move(key)
		var stream := MoveSfx.stream_for(move)
		check(stream != null and stream.resource_path == CC0 + key + ".wav" and
			stream == MoveSfx.stream_for({"name":move.name}) and
			stream == MoveSfx.stream_for({"official_move_id":move.official_move_id}),
			key + ": ID and localized name must resolve to CC0")
		check(audio.has_impact(move), key + ": dedicated HP loss cue")
	check(audio.has_method("release_five"), "missing real emission hook")
	if errors:
		quit(1)
		return
	for key: String in USERS:
		for mode in ["hit", "cancel", "dodge", "substitute", "clash"]:
			await exercise(key, mode)
	for key in ["water_spout", "muddy_water"]:
		await exercise(key, "absorb")
	await exercise("water_spout", "weak")
	await exercise("muddy_water", "jump")
	await exercise("solar_beam", "store")
	await exercise("solar_beam", "interrupted_charge")
	if "--mix" in OS.get_cmdline_user_args():
		await mix_check()
	await create_timer(.30).timeout
	print("Celestial/water audio: %d scenarios, %d errors" % [cases, errors])
	quit(int(errors > 0))


func exercise(key: String, mode: String) -> void:
	cases += 1
	var label := key + "/" + mode
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	b.setup(USERS[key], USERS[key] if mode == "clash" else 252)
	b.finish_entrance()
	b.player.ability_id = 0
	b.enemy.ability_id = 11 if mode == "absorb" else 0
	b.player.position = Vector2(300, 510)
	b.enemy.position = Vector2(1360, 510)
	b.hit_rng.seed = 6
	if mode == "substitute":
		b.enemy.substitute_hp = 999
	var charge := mode in ["store","interrupted_charge"]
	if key == "solar_beam" and not charge:
		b.weather.start("sun", b.frame_number, "")
	var slot: int = b.player.species.moves.find(key)
	check(slot >= 0, label + ": equipped")
	var events := {}
	var gain := {}
	b.child_entered_tree.connect(func(node: Node):
		if not node is AudioStreamPlayer or node.stream == null: return
		var path: String = node.stream.resource_path
		var file := path.get_file().get_basename()
		if path.begins_with(CC0):
			var loop := AudioStreamWAV.LOOP_FORWARD if file.ends_with("_clash") else AudioStreamWAV.LOOP_DISABLED
			check(node.bus == &"SFX" and node.stream.loop_mode == loop, label + ": invalid bus/loop " + file)
			gain[file] = node.volume_db
		if not events.has(file): events[file] = []
		events[file].append(b.frame_number))
	var start := -1
	var ready := -1
	var launch := -1
	var clash := -1
	var hit := -1
	var release_gain := MoveSfx.RELEASE_VOLUME_DB
	var canceled := mode in ["cancel", "interrupted_charge"]
	var mud := key == "muddy_water"
	for tick in (950 if mode == "store" else (290 if mode == "clash" else 115)):
		if tick == 4 and canceled: b._cancel(b.player)
		if mode == "weak" and b.player.windup_left == 1:
			b.player.hp = 1
			release_gain -= 6.0 * (1.0 - 1.0 / b.player.panel[0])
		if mode == "weak" and launch >= 0: b.player.hp = b.player.panel[0]
		var press := [slot] if tick == 3 or tick == ready else []
		var age := int(b.frame_number) - launch
		var evade := launch >= 0 and mode == "dodge" and age == (33 if mud else 19)
		var jump := launch >= 0 and mode == "jump" and age == 26
		var hp := int(b.enemy.hp)
		b.advance(Vector2.ZERO,false,press,Vector2.LEFT if evade else Vector2.ZERO,
			press if mode == "clash" else [],jump,false,evade)
		if tick == 3:
			start = b.frame_number
			var v: AudioStreamPlayer = b._move_audio._voice
			check(is_instance_valid(v) and v.playing and
				absf(v.stream.get_length()/v.pitch_scale - b.player.windup_left/60.0) < .023,
				label + ": matched preparation")
		if mode == "store" and ready == -1 and b.player.solar_charge.active():
			check(b._move_audio._cast.is_empty(), label + ": silent while stored")
			ready = tick + int(b.player.cooldowns[slot]) + 10
		if launch < 0 and (not b.projectiles.is_empty() or not b.surf_waves.is_empty()): launch = b.frame_number
		if clash < 0 and not b.ranged_clashes.is_empty(): clash = b.frame_number
		if b.enemy.hp < hp: hit = b.frame_number
		while b.impact_beat.step(): pass
	var emitted := not canceled
	check((launch >= 0) == emitted, label + ": release outcome")
	check((hit >= 0) == (mode in ["hit", "weak", "store"]), label + ": damage outcome")
	check((clash >= 0) == (mode == "clash"), label + ": clash outcome")
	check(events.get("solar_beam_charge",[]) == ([start] if charge else []), label + ": solar first press")
	var onset := ready + start - 3 if charge else start
	check(events.get(key,[]) == ([] if mode == "interrupted_charge" else [onset]), label + ": one windup")
	check(events.get(key+"_release",[]) == ([launch] if emitted else []), label + ": release timing")
	if emitted:
		check(is_equal_approx(gain.get(key+"_release",99.0), release_gain), label + ": snapshot gain")
	check(events.get(key+"_impact",[]) == ([hit] if hit >= 0 else []), label + ": HP loss only")
	if key == "moonblast" and hit >= 0:
		check(gain.get(key+"_impact") == -16.0, label + ": quiet neutral contact")
	check(events.get(key+"_clash",[]) == ([clash] if clash >= 0 else []), label + ": one hold loop")
	for generic in ["se_hit_normal", "se_hit_weak", "se_hit_super"]:
		check(not events.has(generic), label + ": extra generic hit")
	check(b._move_audio._cast.is_empty() and b._move_audio.clash_voices.is_empty(), label + ": released ownership")
	print(label, " released=", launch, " HP loss=", hit, " events=", events)
	b.free()
	# Production debounce uses wall time, not simulation frames.
	var resume := Time.get_ticks_msec() + maxi(MoveSfx.RETRIGGER_MS, Sfx.BATTLE_RETRIGGER_MS) + 10
	while Time.get_ticks_msec() < resume:
		await process_frame


func mix_check() -> void:
	var host := Node.new()
	root.add_child(host)
	var audio := MoveSfx.new()
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 2.0
	var master := AudioServer.get_bus_index(&"Master")
	var effect := AudioServer.get_bus_effect_count(master)
	AudioServer.add_bus_effect(master, capture)
	await create_timer(.15).timeout
	for key: String in USERS:
		var move := Roster.get_move(key)
		if key == "solar_beam":
			var charge := {"solar_phase":"charge"}
			audio.begin_cast(host, move, charge, 1, true, 28)
			await sampled(capture, .47, key + ": absorption")
			audio.release_five(host, move, charge)
			check(audio._voice == null or audio._voice.stream == MoveSfx.SOLAR_CHARGE, "charge cannot fire")
			audio.contact(charge)
			await create_timer(.17).timeout
			check(host.get_child_count() == 0, "silent storage")
		var token := {"solar_phase":"fire"} if key == "solar_beam" else {}
		audio.begin_cast(host, move, token, 37, true, 21 if key == "muddy_water" else 13)
		await sampled(capture, .35 if key == "muddy_water" else .22, key + ": focus")
		audio.release_five(host, move, token)
		var launch := audio._voice
		await sampled(capture, .30, key + ": flight")
		audio.release_five(host, move, token)
		check(is_instance_valid(launch) and launch.playing and launch == audio._voice, key + ": no retrigger")
		audio.contact(token)
		audio.rush_impact(host, move, 2.0)
		await sampled(capture, .41, key + ": contact")
		check(host.get_child_count() == 0, key + ": attack and impact retired")
		audio.begin_clash(host, move, move)
		await sampled(capture, 1.08, key + ": sustained clash")
		check(audio.clash_voices.size() == 1 and audio.clash_voices[0].playing, key + ": sustained past loop end")
		audio.end_clash()
		await create_timer(.16).timeout
		check(host.get_child_count() == 0, key + ": clash retired")
	AudioServer.remove_bus_effect(master, effect)
	host.free()


func sampled(capture: AudioEffectCapture, duration: float, label: String) -> void:
	capture.clear_buffer()
	await create_timer(duration).timeout
	var peak := 0.0
	for sample in capture.get_buffer(capture.get_frames_available()):
		peak = maxf(peak,maxf(absf(sample.x),absf(sample.y)))
	check(peak > .01 and peak < .99, label + ": silent or clipped mixer")
	print(label, " peak ", "%.2f dBFS" % linear_to_db(peak))

extends SceneTree
## Verify the actual move lookup and the timeline of the sound nodes in battle.
const Roster = preload("res://scripts/playtest/roster.gd")
const Battle = preload("res://scenes/playtest/battle.tscn")
const SAMPLE_DIR := "res://assets/audio/sfx/move_cc0/"
const USERS := {"ice_fang":319, "zen_headbutt":408, "head_smash":408, "discharge":462}
var errors := 0
var cases := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func _run() -> void:
	var audio := MoveSfx.new()
	for key: String in USERS:
		var move := Roster.get_move(key)
		var stream := MoveSfx.stream_for(move)
		check(stream != null and stream.resource_path == SAMPLE_DIR + key + ".wav" and
			MoveSfx.stream_for({"name":move.name}) == stream and
			MoveSfx.stream_for({"official_move_id":move.official_move_id}) == stream,
			key + " cast source, by name and ID")
		check(audio.has_impact(move), key + " independent impact source")
	check(audio.has_method("discharge") and audio.has_method("head_smash_recoil"), "missing event hooks")
	if errors:
		quit(1)
		return
	for key: String in USERS:
		for mode in ["hit", "cancel", "substitute", "dodge"]:
			await exercise(key, mode)
	for key in ["zen_headbutt", "discharge"]:
		await exercise(key, "immune")
	await exercise("head_smash", "miss")
	await exercise("head_smash", "rock_head")
	await exercise("head_smash", "magic_guard")
	await exercise("discharge", "outside")
	if "--mix" in OS.get_cmdline_user_args():
		await _check_mix()
	print("Four move sound events: %d cases, %d failures" % [cases, errors])
	quit(int(errors != 0))


func exercise(key: String, mode: String) -> void:
	cases += 1
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var label := key + "/" + mode
	var area := key == "discharge"
	var allies: Array[int] = [USERS[key]]
	var opponents: Array[int] = [(340 if area else 302) if mode == "immune" else 252]
	b.setup_teams(allies, opponents)
	b.finish_entrance()
	# With this caster, seed 0 misses the 80%-accurate Head Smash; 6 hits.
	b.hit_rng.seed = 0 if mode == "miss" else 6
	b.player.ability_id = {"rock_head":69, "magic_guard":98}.get(mode, 0)
	b.enemy.ability_id = 0
	if mode == "substitute":
		b.enemy.substitute_hp = 999
	b.player.position = Vector2(225, 370)
	b.enemy.position = Vector2(425 if area and mode != "outside" else 1500, 370)
	var slot: int = b.player.species.moves.find(key)
	check(slot >= 0, label + ": missing equipped move")
	var cues := {}
	b.child_entered_tree.connect(func(node: Node):
		if not node is AudioStreamPlayer or node.stream == null:
			return
		var path: String = node.stream.resource_path
		var file := path.get_file()
		if path.begins_with(SAMPLE_DIR):
			check(node.bus == &"SFX" and node.stream.loop_mode == AudioStreamWAV.LOOP_DISABLED,
				label + ": non-looping SFX, " + file)
			check(0.0 < node.stream.get_length() and node.stream.get_length() <= .8,
				label + ": invalid duration, " + file)
			if file != "discharge.wav":
				check(node.pitch_scale == 1.0, label + ": no automatic stretching, " + file)
		if not cues.has(file):
			cues[file] = []
		cues[file].append(b.frame_number))
	var cast := -1
	var launch := -1
	var contact := -1
	var release := -1
	var hit := -1
	var rebound := -1
	for tick in 110:
		if mode == "cancel" and tick == 4:
			b._cancel(b.player)
		var evade: bool = mode == "dodge" and (
			b.player.windup_left == 4 if area else contact >= 0 and tick == contact + 8)
		var before: int = b.enemy.hp
		var own: int = b.player.hp
		b.advance(Vector2.ZERO, false, [slot] if tick == 3 else [],
			Vector2.DOWN if evade else Vector2.ZERO, [], false, false, evade)
		if tick == 3:
			cast = b.frame_number
			if area:
				var voice = b._move_audio._voice
				check(is_instance_valid(voice) and
					absf(voice.stream.get_length() / voice.pitch_scale - b.player.windup_left / 60.0) < .02,
					label + ": rising charge follows actual windup")
		if launch < 0 and b.player.pending_cast.has("rush_launch_frame"):
			launch = b.frame_number
		if contact < 0 and b.player.lock_dash_strike_frame >= 0:
			contact = tick
		if release < 0 and b.player.released_slot == slot and b.player.attack_flash == 9:
			release = b.frame_number
		if b.enemy.hp < before:
			hit = b.frame_number
		if b.player.hp < own:
			rebound = b.frame_number
		while b.impact_beat.step(): pass
	var onset := cast if area else launch
	check((hit >= 0) == (mode in ["hit", "rock_head", "magic_guard"]), label + ": scenario result")
	check((release >= 0) == (mode != "cancel"), label + ": release")
	check((rebound >= 0) == (key == "head_smash" and mode == "hit"), label + ": recoil")
	check(cues.get(key + ".wav", []) == ([onset] if onset >= 0 else []), label + ": charge/dash timing")
	check(cues.get(key + "_impact.wav", []) == ([hit] if hit >= 0 else []), label + ": actual HP loss")
	check(cues.get("head_smash_recoil.wav", []) == ([rebound] if rebound >= 0 else []), label + ": actual recoil")
	check(cues.get("discharge_pulse.wav", []) == ([release] if release >= 0 and area else []), label + ": one pulse")
	for generic in ["se_hit_normal.wav", "se_hit_weak.wav", "se_hit_super.wav"]:
		check(not cues.has(generic), label + ": extra generic hit")
	check(b._move_audio._cast.is_empty(), label + ": no hanging charge")
	print(label, " hit=", hit, " recoil=", rebound, " cues=", cues)
	b.free()
	# The stock Mix debounces identical samples across scene boundaries using wall time.
	await create_timer(.12).timeout


# Optional real-time smoke test: use the project bus layout without any test gain.
# Requires an active mixer (including Godot's normal headless Dummy driver).
func _check_mix() -> void:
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
		var token := {}
		var move := Roster.get_move(key)
		capture.clear_buffer()
		audio.begin_cast(host, move, token, 4, true, 15)
		await create_timer(.25).timeout
		if key == "discharge":
			audio.discharge(host, token)
		else:
			audio.contact(token)
		audio.rush_impact(host, move, 2.0)
		if key == "head_smash":
			audio.head_smash_recoil(host)
		await create_timer(.52).timeout
		var peak := 0.0
		for sample in capture.get_buffer(capture.get_frames_available()):
			peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
		check(peak > .01 and peak < .99, key + ": silent or clipped output")
		check(host.get_child_count() == 0, key + ": voices did not retire")
		print("%s Master peak %.2f dBFS" % [key, linear_to_db(peak)])
	AudioServer.remove_bus_effect(master, effect)
	host.free()
	await process_frame

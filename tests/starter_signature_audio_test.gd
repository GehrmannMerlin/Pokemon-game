extends SceneTree
## Run after importing the project: godot --headless --path . --script res://tests/starter_signature_audio_test.gd -- --mix
const Signature = preload("res://scripts/audio/starter_signature_sfx.gd")
var checks := 0
var failures := 0
var host := Node.new()
var tap := AudioEffectCapture.new()
var mixer := false

func _initialize() -> void:
	_run.call_deferred()

func _check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(label)

func _audible(label: String, wait_time: float) -> void:
	await create_timer(wait_time).timeout
	var count := tap.get_frames_available()
	var peak := 0.0
	if count > 0:
		for frame in tap.get_buffer(count):
			peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
	_check(peak > .01 and peak < .98, label + " mixed transient with safe peak")
	print("%s: %.2f dBFS" % [label, linear_to_db(peak)])

func _run() -> void:
	root.add_child(host)
	var dispatcher := MoveSfx.new()
	mixer = "--mix" in OS.get_cmdline_user_args()
	var master := AudioServer.get_bus_index(&"Master")
	var effect_index := AudioServer.get_bus_effect_count(master)
	tap.buffer_length = 2.0
	AudioServer.add_bus_effect(master, tap)
	await create_timer(.1).timeout
	var unique := {}
	for display_name in Signature.IDS_BY_NAME:
		var move_id: int = Signature.IDS_BY_NAME[display_name]
		var move := {"official_move_id": move_id, "name": display_name}
		var label := "%d %s " % [move_id, display_name]
		var spell := {}
		_check(MoveSfx.stream_for({"name":display_name}) == Signature.stream_for(move_id, &"cast"), label+"preview by name")
		_check(MoveSfx.stream_for(move) == Signature.stream_for(move_id, &"cast"), label+"preview by ID")
		_check(dispatcher.has_impact(move), label+"registered true-hit route")
		for phase in [&"cast", &"hit", &"clash"]:
			var stream := Signature.stream_for(move_id, phase) as AudioStreamWAV
			if phase == &"clash" and move_id == 663:
				_check(stream == null, "Melee lariat does not enter projectile clashes")
				continue
			_check(stream != null, label+phase+" imported")
			if not stream: continue
			_check(not unique.has(stream.resource_path), label+phase+" unique recording")
			unique[stream.resource_path] = true
			_check(stream.mix_rate == 44100 and not stream.stereo, label+phase+" native mono 44.1 kHz")
			tap.clear_buffer()
			var voice: AudioStreamPlayer
			match phase:
				&"cast":
					dispatcher.begin_cast(host, move, spell, move_id, true, 14)
					if host.get_child_count() > 0:
						voice = host.get_child(-1) as AudioStreamPlayer
				&"hit":
					voice = dispatcher.rush_impact(host, move, 1.0)
				&"clash":
					dispatcher.begin_clash(host, move, move)
					_check(dispatcher.clash_voices.size() == 1, label+"same-type clash dedup")
					if not dispatcher.clash_voices.is_empty():
						voice = dispatcher.clash_voices[0]
			_check(voice != null and voice.stream == stream, label+phase+" correct runtime cue")
			if not voice: continue
			_check(voice.bus == Sfx.SFX_BUS and is_equal_approx(voice.pitch_scale,1.0), label+phase+" original pitch on SFX bus")
			_check(stream.loop_mode == (AudioStreamWAV.LOOP_FORWARD if phase == &"clash" else AudioStreamWAV.LOOP_DISABLED),label+phase+" correct loop mode")
			if mixer:
				await _audible(label+phase, (stream.get_length()+.12) if phase != &"clash" else .82)
			if phase == &"clash":
				_check(voice.playing, label+" clashing through loop boundary")
				dispatcher.pulse_clash(1)
				dispatcher.end_clash()
				await create_timer(.09).timeout
				_check(dispatcher.clash_voices.is_empty(),label+" clash channels teardown")
			elif mixer:
				_check(not is_instance_valid(voice) or not voice.playing,label+phase+" stops after one shot")
			else:
				voice.stop()
				voice.queue_free()
				await process_frame
		_check(Signature.stream_for(move_id,&"miss") == null, label+" no false miss impact")
	_check(unique.size() == 17, "17 distinct sounds")
	AudioServer.remove_bus_effect(master,effect_index)
	host.free()
	print("Starter signature audio: %d checks, %d failures" % [checks,failures])
	quit(int(failures > 0))

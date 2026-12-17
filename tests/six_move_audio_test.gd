extends SceneTree

const CUE_LABELS := {
	326: [&"release", &"hit", &"land"],
	566: [&"enter", &"exit", &"hit"],
	413: [&"release", &"hit", &"recoil"],
	223: [&"release", &"hit"],
	441: [&"release", &"hit"],
	463: [&"release", &"hit", &"bind", &"tick"],
}
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _run() -> void:
	var path := "res://scripts/audio/six_move_sfx.gd"
	_check(ResourceLoader.exists(path), "Missing six-move dedicated sound table")
	if failures > 0:
		quit(1)
		return
	var library = load(path)
	var host := Node.new()
	root.add_child(host)
	var bus := AudioServer.get_bus_index(&"Master")
	var index := AudioServer.get_bus_effect_count(bus)
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 2.0
	AudioServer.add_bus_effect(bus, capture)
	await create_timer(.09).timeout
	var mixer := "--mix" in OS.get_cmdline_user_args()
	var used := {}
	var voice_helper := MoveSfx.new()
	for id: int in CUE_LABELS:
		voice_helper.begin_cast(host, {"official_move_id":id}, {}, id, true)
		_check(host.get_child_count() == 0, "No duplicate generic startup: %d" % id)
		_check(voice_helper.has_impact({"official_move_id":id}), "Route actual damage cue: %d" % id)
		var expected_phase: StringName = &"enter" if id == 566 else &"release"
		_check(MoveSfx.stream_for({"official_move_id":id}) == library.stream_for(id, expected_phase), "Dedicated preview: %d" % id)
		for phase: StringName in CUE_LABELS[id]:
			var label := "%d/%s" % [id, phase]
			capture.clear_buffer()
			var voice: AudioStreamPlayer = voice_helper.rush_impact(host, {"official_move_id":id}, 1.0) if phase == &"hit" else library.play(host, id, phase)
			_check(voice != null, label + " voice started")
			if voice == null:
				continue
			var stream := voice.stream as AudioStreamWAV
			var unique := stream != null and not used.has(stream.resource_path)
			_check(unique and voice.bus == Sfx.SFX_BUS and stream.mix_rate == 44100 and not stream.stereo, label + " dedicated mono 44.1kHz SFX")
			used[stream.resource_path] = true
			if mixer:
				await create_timer(stream.get_length() + .12).timeout
				var peak := 0.0
				for sample in capture.get_buffer(capture.get_frames_available()):
					peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
				_check(peak > .01 and peak < .98, label + " audible without clipping")
				_check(not is_instance_valid(voice), label + " voice automatically freed")
				print(label, ": %.2f dBFS" % linear_to_db(peak))
			else:
				voice.free()
	_check(library.play(host, 566, &"release") == null, "Phantom Force must not play an undifferentiated release")
	_check(library.play(host, 326, &"confusion") == null, "Unknown phase silent")
	_check(library.play(null, 463, &"bind") == null, "Detached sound host silent")
	AudioServer.remove_bus_effect(bus, index)
	host.free()
	print("Six move audio: %d checks, %d failures" % [checks, failures])
	quit(int(failures > 0))

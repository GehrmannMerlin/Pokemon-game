extends SceneTree
## Verify all dedicated cue assets and their audible envelopes in Godot.
const CUES := {
	"stone_edge": ["cast", "impact"],
	"tri_attack": ["release", "impact"],
	"zap_cannon": ["cast", "release", "impact", "status"],
	"outrage": ["release", "impact", "status"],
	"rock_blast": ["release", "impact"],
}
var tests := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(value: bool, message: String) -> void:
	tests += 1
	if not value:
		failures += 1
		push_error(message)

func run() -> void:
	var cue_path := "res://scripts/audio/five_onslaught_sfx.gd"
	check(ResourceLoader.exists(cue_path), "Missing dedicated five-move cue registry")
	if failures:
		quit(1)
		return
	var library = load(cue_path)
	var host := Node.new()
	root.add_child(host)
	var mix := "--mix" in OS.get_cmdline_user_args()
	var tap := AudioEffectCapture.new()
	tap.buffer_length = 1.5
	var master := AudioServer.get_bus_index(&"Master")
	var index := AudioServer.get_bus_effect_count(master)
	AudioServer.add_bus_effect(master, tap)
	await create_timer(0.1).timeout
	var seen: Dictionary = {}
	for key: String in CUES:
		for phase: String in CUES[key]:
			var label := key + "/" + phase
			tap.clear_buffer()
			var stream = library.stream_for(key, StringName(phase))
			check(stream is AudioStreamWAV, label + " WAV present")
			if not stream is AudioStreamWAV:
				continue
			check(not stream.stereo and stream.mix_rate == 44100 and stream.loop_mode == AudioStreamWAV.LOOP_DISABLED, label + " mono, non-looping, 44.1 kHz")
			check(not seen.has(stream.resource_path), label + " distinct clip")
			seen[stream.resource_path] = true
			var player: AudioStreamPlayer = library.play(host, key, StringName(phase))
			check(player != null and is_equal_approx(player.pitch_scale, 1.0), label + " starts without changing pitch")
			if player == null:
				continue
			if mix:
				await create_timer(stream.get_length() + .09).timeout
				var peak: float = 0.0
				for sample: Vector2 in tap.get_buffer(tap.get_frames_available()):
					peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
				check(peak >= 0.025 and peak <= 0.91, label + " audible without clipping")
				check(not is_instance_valid(player), label + " finished and cleaned")
				print(label, ": %.2f dBFS" % linear_to_db(peak))
			else:
				player.stop()
				player.queue_free()
	if mix:
		# Five real release/contact pairs at the normal 7-tick cadence must not
		# be eaten by the SFX retrigger/stack protection or clip in the mix.
		tap.clear_buffer()
		for i in range(5):
			check(library.play(host,"rock_blast",&"release") != null, "Rock %d release audible" % (i + 1))
			await create_timer(.043).timeout
			check(library.play(host,"rock_blast",&"impact") != null, "Rock %d has own contact voice" % (i + 1))
			await create_timer(7.0 / 60.0 - .043).timeout
		await create_timer(.16).timeout
		var volley_peak := 0.0
		for sample: Vector2 in tap.get_buffer(tap.get_frames_available()):
			volley_peak = maxf(volley_peak, maxf(absf(sample.x), absf(sample.y)))
		check(volley_peak >= .025 and volley_peak <= .91, "Five-rock mix audible without clipping")
		print("rock_blast/volley: %.2f dBFS" % linear_to_db(volley_peak))
	check(library.play(host,"stone_edge",&"wake") == null, "Seam trails silent")
	check(library.play(host,"zap_cannon",&"miss") == null, "Misses do not fake impacts")
	check(library.play(host,"outrage",&"blocked") == null, "A blocked roll has no dedicated hit")
	check(library.play(null,"rock_blast",&"impact") == null, "Detached audio host silent")
	check(library.preview_for_id(444) == library.stream_for("stone_edge",&"cast"), "Move preview uses Stone Edge windup")
	check(library.preview_for_id(350) == library.stream_for("rock_blast",&"release"), "Move preview uses single rock shot")
	AudioServer.remove_bus_effect(master,index)
	host.free()
	print("Five onslaught audio: %d checks, %d failures" % [tests, failures])
	quit(int(failures > 0))

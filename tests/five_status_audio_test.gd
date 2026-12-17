extends SceneTree
## Prove the five real roster moves resolve to distinct, open-source event cues.
const Roster = preload("res://scripts/playtest/roster.gd")
const CC0 := "res://assets/audio/sfx/move_cc0/"
const CUES := {
	"heal_pulse": {"heal":"heal"},
	"aqua_ring": {"heal":"heal"},
	"roost": {"heal":"heal"},
	"light_screen": {"mitigate":"mitigate", "break":"break"},
	"protect": {"block":"block"},
}
var count := 0
var errors := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	count += 1
	if not ok:
		push_error(label)
		errors += 1


func _run() -> void:
	var event_player := MoveSfx.new()
	var host := Node.new()
	root.add_child(host)
	for key: String in CUES:
		var move := Roster.get_move(key)
		var release := MoveSfx.stream_for(move)
		_check(release != null and release.resource_path == CC0 + key + ".wav",
				key + ": requires a dedicated, CC0 release")
		_check(release != null and MoveSfx.stream_for({"name": move.name}) == release,
				key + ": localized fallback must match by ID")
		for event: String in CUES[key]:
			var voice: AudioStreamPlayer
			if event_player.has_method("play_status"):
				voice = event_player.call("play_status", host, move.name, event)
			_check(voice != null and voice.stream.resource_path == CC0 + key + "_" + CUES[key][event] + ".wav",
					key + "/" + event + ": actual event playback expected")
			if voice != null:
				_check(voice.stream != release and voice.bus == Sfx.SFX_BUS,
						key + "/" + event + ": independent cue on the SFX bus")
	if event_player.has_method("play_status"):
		_check(event_player.call("play_status", host, "治愈波动", "block") == null, "unrelated event is silent")
		_check(event_player.call("play_status", null, "守住", "block") == null, "detached host is silent")
	await create_timer(0.9).timeout
	_check(host.get_child_count() == 0, "all short event players clean up")
	if "--mix" in OS.get_cmdline_user_args() and not errors:
		await _mix(host)
	host.free()
	print("Five status move audio: %d checks, %d failures" % [count, errors])
	quit(int(errors > 0))

func _mix(host: Node) -> void:
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 1.0
	var bus := AudioServer.get_bus_index(&"Master")
	var index := AudioServer.get_bus_effect_count(bus)
	AudioServer.add_bus_effect(bus, capture)
	await create_timer(.1).timeout
	for key: String in CUES:
		var move := Roster.get_move(key)
		capture.clear_buffer()
		var release := MoveSfx.play(host, move)
		await _sample(capture, release, key + "/release")
		for event: String in CUES[key]:
			capture.clear_buffer()
			var voice := MoveSfx.play_status(host, move.name, event)
			await _sample(capture, voice, key + "/" + event)
	AudioServer.remove_bus_effect(bus, index)


func _sample(capture: AudioEffectCapture, voice: AudioStreamPlayer, label: String) -> void:
	if voice == null:
		_check(false, label + " did not start")
		return
	await create_timer(voice.stream.get_length() + .08).timeout
	var peak := 0.0
	for sample in capture.get_buffer(capture.get_frames_available()):
		peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
	_check(peak > .01 and peak < .98, label + " silent or clipped")
	_check(not is_instance_valid(voice), label + " voice must be collected")
	print(label, ": %.2f dBFS" % linear_to_db(peak))

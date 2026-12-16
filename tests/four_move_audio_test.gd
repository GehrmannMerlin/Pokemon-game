extends SceneTree
## Godot headless: --script res://tests/four_move_audio_test.gd
const Roster = preload("res://scripts/playtest/roster.gd")
const Battle = preload("res://scenes/playtest/battle.tscn")
const IDS := {"play_rough":184, "body_slam":143, "confusion":64, "hyper_beam":384}
const GEN7 := "res://assets/audio/sfx/move_gen7/"
const CC0 := "res://assets/audio/sfx/move_cc0/"
const REVISED := ["body_slam", "confusion"]
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		push_error(label)


func _run() -> void:
	for key in IDS:
		var move := Roster.get_move(key)
		var stream := MoveSfx.stream_for(move)
		var folder := CC0 if key in REVISED else GEN7
		_check(stream != null and stream.resource_path == folder + key + ".wav", key + " release source")
		_check(stream != null and MoveSfx.stream_for({"name":move.name}) == stream and
			MoveSfx.stream_for({"official_move_id":move.official_move_id}) == stream, key + " audio lookup")
	var host := Node.new()
	root.add_child(host)
	var audio := MoveSfx.new()
	var beam := Roster.get_move("hyper_beam")
	var token := {}
	audio.begin_cast(host, beam, token, 1, true, 13)
	var charge := audio._voice
	_check(is_instance_valid(charge) and charge.playing and
		absf(charge.stream.get_length() / charge.pitch_scale - 13.0 / 60.0) < 0.02, "speed-linked charge")
	if failed:
		quit(1)
		return
	audio.release_beam(host, token)
	var released := audio._voice
	_check(released != charge and released.playing and released.stream.resource_path == GEN7 + "hyper_beam_blast.wav"
		and released.stream.get_length() <= .805, "beam blast only at release")
	audio.release_beam(host, token)
	_check(audio._voice == released, "no double release")
	audio.contact(token)
	await create_timer(.20).timeout
	_check(not is_instance_valid(released) and not is_instance_valid(charge), "release and charge retire")
	audio.begin_clash(host, beam, beam)
	_check(audio.clash_voices.size() == 1 and audio.clash_voices[0].stream.resource_path == GEN7 + "hyper_beam_clash.wav"
		and audio.clash_voices[0].stream.loop_mode == AudioStreamWAV.LOOP_FORWARD,
		"beam clash takes one sustain, not a second charge")
	audio.end_clash()
	for key in ["play_rough","body_slam","confusion"]:
		var folder := CC0 if key in REVISED else GEN7
		var touch: AudioStreamPlayer = audio.rush_impact(host, Roster.get_move(key), 1.0)
		_check(is_instance_valid(touch) and touch.playing and touch.stream.resource_path == folder + key + "_impact.wav"
			and touch.stream.get_length() < .25, key + " short contact")
	await create_timer(.4).timeout
	_check(host.get_child_count() == 0, "no held or leaking voices")
	host.queue_free()
	for key in IDS:
		await _battle(key, "hit")
		await _battle(key, "dodge")
	for key in REVISED:
		for mode in ["cancel", "swap", "substitute", "immune"]:
			await _battle(key, mode)
	await _battle("body_slam", "late_swap")
	await _battle("body_slam", "interrupt")
	await _battle("confusion", "tie")
	await _battle("hyper_beam", "cancel")
	await _battle("hyper_beam", "tie")
	await create_timer(.20).timeout
	print("Four move audio failures: ", failed)
	quit(int(failed > 0))


# Observe actual players created in battle, including muted outcomes; never inject a hit.
func _battle(key: String, mode: String) -> void:
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var ally: Array[int] = [IDS[key]]
	# Sableye is immune to both moves; use its real typing, not a fabricated hit result.
	var rival: Array[int] = [IDS[key] if mode == "tie" else (302 if mode == "immune" else 252), 258]
	b.setup_teams(ally, rival)
	b.finish_entrance()
	b.hit_rng.seed = 0
	b.player.ability_id = 0
	b.enemy.ability_id = 0
	if mode == "substitute": b.enemy.substitute_hp = 999
	b.player.position = Vector2(225, 370)
	b.enemy.position = Vector2(1500, 370)
	var slot: int = b.player.species.moves.find(key)
	var events := {}
	var gain := {}
	b.child_entered_tree.connect(func(player: Node):
		if player is AudioStreamPlayer and player.stream != null:
			var file: String = player.stream.resource_path.get_file()
			if player.stream.resource_path.begins_with(CC0):
				_check(player.bus == &"SFX" and player.pitch_scale == 1.0, file + " SFX bus; no time stretching")
				gain[file] = player.volume_db
				if file == "confusion_clash.wav":
					_check(player.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, "wave sustain loops")
			if not events.has(file):
				events[file] = []
			events[file].append(b.frame_number))
	var cast := -1
	var start := -1
	var close := -1
	var hit := -1
	var slam := key == "body_slam"
	var landing := -1
	var rush := key == "play_rough"
	var clash := -1
	for tick in (240 if mode == "tie" else 115):
		if mode == "cancel" and tick == 4:
			b._cancel(b.player)
		if mode == "interrupt" and tick == 18:
			b._cancel(b.player)
		if (mode == "swap" and start >= 0 and b.frame_number == start + 1) or (mode == "late_swap" and tick == 28):
			b._begin_swap(1, 1)
		var dodge: bool = mode == "dodge" and (
			(tick == 41) if slam else ((close >= 0 and tick == close + 8) if rush
			else (start >= 0 and b.frame_number == start + 25)))
		var hp: int = b.enemy.hp
		var buttons := [slot] if tick == 3 else []
		b.advance(Vector2.ZERO, false, buttons, Vector2.DOWN if dodge else Vector2.ZERO,
			buttons if mode == "tie" else [], false, false, dodge)
		if tick == 3:
			cast = b.frame_number
		if start < 0 and (b.player.pending_cast.has("rush_launch_frame") or not b.projectiles.is_empty() or
				(slam and b.player.height > 0.0)):
			start = b.frame_number
		if clash < 0 and not b.ranged_clashes.is_empty(): clash = b.frame_number
		if slam and landing < 0:
			for burst in b.bursts:
				if burst.kind == "body_slam_landing": landing = b.frame_number
		if close < 0 and b.player.lock_dash_strike_frame >= 0:
			close = tick
		if b.enemy == b.enemy_party[0] and b.enemy.hp < hp:
			hit = b.frame_number
		while b.impact_beat.step(): pass
	var label := key + "/" + mode
	var impacts: Array = events.get(key + "_impact.wav", [])
	var generic: Array = []
	for file in ["se_hit_normal.wav", "se_hit_weak.wav", "se_hit_super.wav"]:
		generic.append_array(events.get(file, []))
	# A recall initiated after apex is still solid for 21 frames; the outgoing
	# target can take a real hit 18 frames later. Never count the incoming ally.
	_check((hit >= 0) == (mode in ["hit", "late_swap"]), label + " expected outcome")
	if mode in ["swap", "late_swap"]:
		_check(b.enemy_party_slot == 1 and b.enemy.hp == b.enemy.panel[0], label + " no transferred damage")
	var onset := cast if key == "hyper_beam" else start
	_check(events.get(key + ".wav", []) == ([onset] if onset >= 0 else []), label + " one timed cast")
	_check(impacts == ([hit] if hit >= 0 and key != "hyper_beam" else []), label + " contact iff damaged")
	_check(generic == ([hit] if hit >= 0 and key == "hyper_beam" else []), label + " no additional impact")
	if slam:
		var reaches_ground := mode not in ["cancel", "swap", "interrupt"]
		_check(start == (-1 if mode == "cancel" else cast + 7), label + " first airborne frame")
		_check(landing == (cast + 42 if reaches_ground else -1), label + " real landing")
		_check(events.get("body_slam_land.wav", []) == ([landing] if reaches_ground else []), label + " one ground sound")
		if reaches_ground:
			_check(gain.get("body_slam_land.wav") == -14.0, label + " lower ground layer")
	if key == "confusion":
		_check((start >= 0) == (mode != "cancel"), label + " projectile released")
		_check((clash >= 0) == (mode == "tie"), label + " clash occurred")
		_check(events.get("confusion_clash.wav", []) == ([clash] if clash >= 0 else []), label + " one wave sustain")
	if key == "hyper_beam":
		_check(events.get("hyper_beam_blast.wav", []) == ([] if mode == "cancel" else [start]), label + " blast")
		_check(events.get("hyper_beam_clash.wav", []).size() == int(mode == "tie"), label + " sustain")
	_check(b._move_audio._cast.is_empty() and b._move_audio.clash_voices.is_empty(), label + " voice ownership")
	print(label, " hit=", hit, " audio=", events)
	b.free()
	# Production has two real-time anti-retrigger windows shared between battle scenes.
	await create_timer(.12).timeout

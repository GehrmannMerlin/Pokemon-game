extends SceneTree
const Art = preload("res://scripts/audio/field_moves_sfx.gd")
const LABELS := {
	22:[&"cast",&"hit"], 202:[&"cast",&"hit",&"clash",&"heal",&"ooze"],
	73:[&"cast",&"plant",&"clash",&"tick",&"heal",&"ooze"],
	452:[&"cast",&"hit",&"recoil"], 83:[&"cast",&"hit",&"clash",&"tick"],
	250:[&"cast",&"hit",&"clash",&"tick"],
}
var errors := 0
var checks := 0
var tap := AudioEffectCapture.new()
var host := Node.new()

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool,label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		push_error(label)

func _run() -> void:
	root.add_child(host)
	var dispatcher := MoveSfx.new()
	var mix := "--mix" in OS.get_cmdline_user_args()
	var master := AudioServer.get_bus_index(&"Master")
	var idx := AudioServer.get_bus_effect_count(master)
	tap.buffer_length = 1.8
	AudioServer.add_bus_effect(master,tap)
	await create_timer(.1).timeout
	var paths := {}
	for cn in Art.IDS_BY_NAME:
		var id := int(Art.IDS_BY_NAME[cn])
		var move := {"official_move_id":id,"name":cn}
		_check(MoveSfx.stream_for(move) == Art.stream_for(id,&"cast") and MoveSfx.stream_for({"name":cn}) == Art.stream_for(id,&"cast"), "Mapped ID and name of "+cn)
		_check(dispatcher.has_impact(move) == (id != 73), "Only the damaging moves have a primary impact")
		_check(Art.stream_for(id,&"miss") == null and MoveSfx.play_field_detail(host,id,&"miss") == null,"No receipt for misses")
		for phase: StringName in LABELS[id]:
			var label := "%s/%s" % [cn,phase]
			var stream := Art.stream_for(id,phase) as AudioStreamWAV
			_check(stream != null and stream.mix_rate == 44100 and not stream.stereo,label+" PCM source imported")
			if stream == null: continue
			paths[stream.resource_path]=true
			_check(stream.loop_mode == (AudioStreamWAV.LOOP_FORWARD if phase==&"clash" else AudioStreamWAV.LOOP_DISABLED),label+" loop mode")
			tap.clear_buffer()
			var voice: AudioStreamPlayer
			if phase == &"cast":
				dispatcher.begin_cast(host,move,{},id,true,15)
				if host.get_child_count()>0: voice=host.get_child(-1) as AudioStreamPlayer
			elif phase == &"hit":
				voice=dispatcher.rush_impact(host,move,1.0)
			elif phase == &"clash":
				dispatcher.begin_clash(host,move,move)
				_check(dispatcher.clash_voices.size()==1,label+" deduplicated repeated projectile audio")
				if not dispatcher.clash_voices.is_empty(): voice=dispatcher.clash_voices[0]
			else:
				voice=MoveSfx.play_field_detail(host,id,phase)
			_check(voice!=null and voice.stream==stream and voice.playing and voice.bus==Sfx.SFX_BUS,label+" actual SFX route")
			if not voice: continue
			_check(is_equal_approx(voice.pitch_scale,1.0),label+" original pitch")
			if mix:
				await create_timer(stream.get_length()+.12).timeout
				var peak := 0.
				for sample: Vector2 in tap.get_buffer(tap.get_frames_available()):
					peak=maxf(peak,maxf(absf(sample.x),absf(sample.y)))
				_check(peak>.009 and peak<.94,label+" audible, no clipping")
				print("%s: %.2f dBFS" % [label,linear_to_db(peak)])
			if phase == &"clash":
				_check(is_instance_valid(voice) and voice.playing,label+" sustain")
				dispatcher.pulse_clash(1)
				dispatcher.end_clash()
				await create_timer(.1).timeout
				_check(dispatcher.clash_voices.is_empty(),label+" teardown")
			elif mix:
				_check(not is_instance_valid(voice) or not voice.playing,label+" one shot finishes")
			else:
				voice.stop()
				voice.queue_free()
				await process_frame
	_check(Art.stream_for(73,&"heal")==Art.stream_for(202,&"heal"),"Same real heal return voice")
	_check(Art.stream_for(73,&"ooze")==Art.stream_for(202,&"ooze") and Art.stream_for(73,&"heal")!=Art.stream_for(73,&"ooze"),"Ooze is sour return, never a heal chime")
	_check(MoveSfx.play_field_detail(host,73,&"hit")==null,"Seed is not a direct-damage attack")
	_check(Art.stream_for(22,&"clash")==null and Art.stream_for(452,&"clash")==null,"Melee is not a projectile clash")
	_check(paths.size()==22,"22 distinct scores, with exactly two shared return cues")
	_check(MoveSfx.play_field_detail(host,83,&"heal")==null,"No heal cue for fire trapping")
	AudioServer.remove_bus_effect(master,idx)
	host.free()
	print("Field moves audio: %d checks, %d failures" % [checks,errors])
	quit(int(errors>0))

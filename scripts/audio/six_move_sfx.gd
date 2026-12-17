extends RefCounted
## Only confirmed combat events select these CC0/synthesized cues.
const BY_ID := {
	326: {
		&"release": preload("res://assets/audio/sfx/move_cc0/extrasensory_release.wav"),
		&"hit": preload("res://assets/audio/sfx/move_cc0/extrasensory_hit.wav"),
		&"land": preload("res://assets/audio/sfx/move_cc0/extrasensory_land.wav"),
	},
	566: {
		&"enter": preload("res://assets/audio/sfx/move_cc0/phantom_force_enter.wav"),
		&"exit": preload("res://assets/audio/sfx/move_cc0/phantom_force_exit.wav"),
		&"hit": preload("res://assets/audio/sfx/move_cc0/phantom_force_hit.wav"),
	},
	413: {
		&"release": preload("res://assets/audio/sfx/move_cc0/brave_bird_release.wav"),
		&"hit": preload("res://assets/audio/sfx/move_cc0/brave_bird_hit.wav"),
		&"recoil": preload("res://assets/audio/sfx/move_cc0/brave_bird_recoil.wav"),
	},
	223: {
		&"release": preload("res://assets/audio/sfx/move_cc0/dynamic_punch_release.wav"),
		&"hit": preload("res://assets/audio/sfx/move_cc0/dynamic_punch_hit.wav"),
	},
	441: {
		&"release": preload("res://assets/audio/sfx/move_cc0/gunk_shot_release.wav"),
		&"hit": preload("res://assets/audio/sfx/move_cc0/gunk_shot_hit.wav"),
	},
	463: {
		&"release": preload("res://assets/audio/sfx/move_cc0/magma_storm_release.wav"),
		&"hit": preload("res://assets/audio/sfx/move_cc0/magma_storm_hit.wav"),
		&"bind": preload("res://assets/audio/sfx/move_cc0/magma_storm_bind.wav"),
		&"tick": preload("res://assets/audio/sfx/move_cc0/magma_storm_tick.wav"),
	},
}
const IDS_BY_NAME := {
	"神通力": 326, "潜灵奇袭": 566, "勇鸟猛攻": 413, "爆裂拳": 223, "垃圾射击": 441, "熔岩风暴": 463,
}
const VOLUME := {&"release": -11.0, &"enter": -12.0, &"exit": -11.0,
	&"land": -16.0, &"recoil": -17.0, &"bind": -16.0, &"tick": -16.0}
const QUIET_FOLLOWUP := [&"tick", &"bind", &"recoil", &"land"]


static func stream_for(move_id: int, phase: StringName) -> AudioStream:
	var phases: Dictionary = BY_ID.get(move_id, {})
	return phases.get(phase)


static func play(host: Node, move_id: int, phase: StringName, type_multiplier := 1.0) -> AudioStreamPlayer:
	var stream := stream_for(move_id, phase)
	if stream == null:
		return null
	if phase == &"hit":
		var hit_gain := -11.0 if type_multiplier > 1.0 else (-15.0 if type_multiplier < 1.0 else -13.0)
		return Sfx.play_battle(host, stream, hit_gain)
	if phase in QUIET_FOLLOWUP:
		return Sfx.play(host, stream, VOLUME[phase])
	return Sfx.play_battle(host, stream, VOLUME[phase])

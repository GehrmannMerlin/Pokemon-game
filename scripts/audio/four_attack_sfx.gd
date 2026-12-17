extends RefCounted
## Four attack event cues derived from vetted CC0 recordings and original synthesis.
const BY_ID := {
	304: {
		&"release": preload("res://assets/audio/sfx/move_cc0/hyper_voice_release.wav"),
		&"hit": preload("res://assets/audio/sfx/move_cc0/hyper_voice_hit.wav"),
	},
	534: {
		&"release": preload("res://assets/audio/sfx/move_cc0/razor_shell_release.wav"),
		&"hit": preload("res://assets/audio/sfx/move_cc0/razor_shell_hit.wav"),
	},
	143: {
		&"charge": preload("res://assets/audio/sfx/move_cc0/sky_attack_charge.wav"),
		&"release": preload("res://assets/audio/sfx/move_cc0/sky_attack_release.wav"),
		&"hit": preload("res://assets/audio/sfx/move_cc0/sky_attack_hit.wav"),
		&"flinch": preload("res://assets/audio/sfx/move_cc0/sky_attack_flinch.wav"),
	},
	528: {
		&"release": preload("res://assets/audio/sfx/move_cc0/wild_charge_release.wav"),
		&"hit": preload("res://assets/audio/sfx/move_cc0/wild_charge_hit.wav"),
		&"recoil": preload("res://assets/audio/sfx/move_cc0/wild_charge_recoil.wav"),
	},
}
const IDS_BY_NAME := {"巨声": 304, "贝壳刃": 534, "神鸟猛击": 143, "疯狂伏特": 528}
const BATTLE_GAINS := {&"charge": -15.0, &"release": -11.0}
const DETAIL_GAINS := {&"flinch": -19.0, &"recoil": -17.0}


static func stream_for(move_id: int, phase: StringName) -> AudioStream:
	var events: Dictionary = BY_ID.get(move_id, {})
	return events.get(phase)


static func play(host: Node, move_id: int, phase: StringName, type_multiplier := 1.0) -> AudioStreamPlayer:
	var stream := stream_for(move_id, phase)
	if stream == null:
		return null
	if phase == &"hit":
		var gain := -11.0 if type_multiplier > 1.0 else (-15.0 if type_multiplier < 1.0 else -13.0)
		return Sfx.play_battle(host, stream, gain)
	if DETAIL_GAINS.has(phase):
		return Sfx.play(host, stream, DETAIL_GAINS[phase])
	return Sfx.play_battle(host, stream, BATTLE_GAINS[phase])

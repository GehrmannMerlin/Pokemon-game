extends RefCounted
## Confirmed battle-event cues, authored from audited CC0 source layers.
const BY_ID := {
	225: {
		&"release": preload("res://assets/audio/sfx/move_cc0/dragon_breath_release.wav"),
		&"hit": preload("res://assets/audio/sfx/move_cc0/dragon_breath_hit.wav"),
	},
	284: {
		&"release": preload("res://assets/audio/sfx/move_cc0/eruption_release.wav"),
		&"hit": preload("res://assets/audio/sfx/move_cc0/eruption_hit.wav"),
	},
	264: {
		&"charge": preload("res://assets/audio/sfx/move_cc0/focus_punch_charge.wav"),
		&"release": preload("res://assets/audio/sfx/move_cc0/focus_punch_release.wav"),
		&"hit": preload("res://assets/audio/sfx/move_cc0/focus_punch_hit.wav"),
		&"interrupt": preload("res://assets/audio/sfx/move_cc0/focus_punch_interrupt.wav"),
	},
	525: {
		&"release": preload("res://assets/audio/sfx/move_cc0/dragon_tail_release.wav"),
		&"hit": preload("res://assets/audio/sfx/move_cc0/dragon_tail_hit.wav"),
		&"switch": preload("res://assets/audio/sfx/move_cc0/dragon_tail_switch.wav"),
	},
	577: {
		&"release": preload("res://assets/audio/sfx/move_cc0/draining_kiss_release.wav"),
		&"hit": preload("res://assets/audio/sfx/move_cc0/draining_kiss_hit.wav"),
		&"heal": preload("res://assets/audio/sfx/move_cc0/draining_kiss_heal.wav"),
	},
	309: {
		&"release": preload("res://assets/audio/sfx/move_cc0/meteor_mash_release.wav"),
		&"hit": preload("res://assets/audio/sfx/move_cc0/meteor_mash_hit.wav"),
		&"attack_up": preload("res://assets/audio/sfx/move_cc0/meteor_mash_attack_up.wav"),
	},
	595: {
		&"release": preload("res://assets/audio/sfx/move_cc0/mystical_fire_release.wav"),
		&"hit": preload("res://assets/audio/sfx/move_cc0/mystical_fire_hit.wav"),
		&"sp_attack_down": preload("res://assets/audio/sfx/move_cc0/mystical_fire_sp_attack_down.wav"),
	},
}
const IDS_BY_NAME := {
	"龙息": 225,
	"喷火": 284,
	"真气拳": 264,
	"龙尾": 525,
	"吸取之吻": 577,
	"彗星拳": 309,
	"魔法火焰": 595,
}
const BATTLE_GAINS := {&"release": -11.0, &"charge": -15.0, &"interrupt": -16.0}
const DETAIL_GAINS := {&"switch": -14.0, &"heal": -16.0, &"attack_up": -18.0, &"sp_attack_down": -18.0}


static func stream_for(move_id: int, phase: StringName) -> AudioStream:
	var events: Dictionary = BY_ID.get(move_id, {})
	return events.get(phase)


static func play(host: Node, move_id: int, phase: StringName, type_multiplier := 1.0,
		strength := 1.0) -> AudioStreamPlayer:
	var stream := stream_for(move_id, phase)
	if stream == null:
		return null
	if phase == &"hit":
		var volume := -11.0 if type_multiplier > 1.0 else (-15.0 if type_multiplier < 1.0 else -13.0)
		return Sfx.play_battle(host, stream, volume)
	if DETAIL_GAINS.has(phase):
		return Sfx.play(host, stream, DETAIL_GAINS[phase])
	var gain: float = BATTLE_GAINS[phase]
	if move_id == 284 and phase == &"release":
		gain -= 8.0 * (1.0 - clampf(strength, 0.0, 1.0))
	return Sfx.play_battle(host, stream, gain)

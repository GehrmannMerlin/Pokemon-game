extends RefCounted
## Original synthesis and hash-verified CC0 project masters. Cast, true hit and
## projectile clash are separate cues; no hit sounds are embedded in flight.
const BY_ID := {
	662: {
		&"cast": preload("res://assets/audio/sfx/move_cc0/starter_signature/spirit_shackle_cast.wav"),
		&"hit": preload("res://assets/audio/sfx/move_cc0/starter_signature/spirit_shackle_hit.wav"),
		&"clash": preload("res://assets/audio/sfx/move_cc0/starter_signature/spirit_shackle_clash.wav"),
	},
	663: {
		&"cast": preload("res://assets/audio/sfx/move_cc0/starter_signature/darkest_lariat_cast.wav"),
		&"hit": preload("res://assets/audio/sfx/move_cc0/starter_signature/darkest_lariat_hit.wav"),
	},
	664: {
		&"cast": preload("res://assets/audio/sfx/move_cc0/starter_signature/sparkling_aria_cast.wav"),
		&"hit": preload("res://assets/audio/sfx/move_cc0/starter_signature/sparkling_aria_hit.wav"),
		&"clash": preload("res://assets/audio/sfx/move_cc0/starter_signature/sparkling_aria_clash.wav"),
	},
	778: {
		&"cast": preload("res://assets/audio/sfx/move_cc0/starter_signature/drum_beating_cast.wav"),
		&"hit": preload("res://assets/audio/sfx/move_cc0/starter_signature/drum_beating_hit.wav"),
		&"clash": preload("res://assets/audio/sfx/move_cc0/starter_signature/drum_beating_clash.wav"),
	},
	780: {
		&"cast": preload("res://assets/audio/sfx/move_cc0/starter_signature/pyro_ball_cast.wav"),
		&"hit": preload("res://assets/audio/sfx/move_cc0/starter_signature/pyro_ball_hit.wav"),
		&"clash": preload("res://assets/audio/sfx/move_cc0/starter_signature/pyro_ball_clash.wav"),
	},
	745: {
		&"cast": preload("res://assets/audio/sfx/move_cc0/starter_signature/snipe_shot_cast.wav"),
		&"hit": preload("res://assets/audio/sfx/move_cc0/starter_signature/snipe_shot_hit.wav"),
		&"clash": preload("res://assets/audio/sfx/move_cc0/starter_signature/snipe_shot_clash.wav"),
	},
}
const IDS_BY_NAME := {
	"缝影": 662,
	"DD金勾臂": 663,
	"泡影的咏叹调": 664,
	"鼓击": 778,
	"火焰球": 780,
	"狙击": 745,
}


static func stream_for(move_id: int, phase: StringName) -> AudioStream:
	var phases: Dictionary = BY_ID.get(move_id, {})
	return phases.get(phase)


static func move_id_for(move: Dictionary) -> int:
	var id := int(move.get("official_move_id", -1))
	return id if id >= 0 else int(IDS_BY_NAME.get(move.get("name", ""), -1))

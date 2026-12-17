extends RefCounted
## Dedicated event-driven cues for the five onslaught moves.
## All waves are original synthesis; see docs/five_onslaught_audio.md.
const BY_ID := {444: "stone_edge", 161: "tri_attack", 192: "zap_cannon", 200: "outrage", 350: "rock_blast"}
const IDS_BY_NAME := {"尖石攻击": 444, "三重攻击": 161, "电磁炮": 192, "逆鳞": 200, "岩石爆击": 350}
const CUES := {
	"stone_edge": {
		&"cast": preload("res://assets/audio/sfx/move_cc0/stone_edge_cast.wav"),
		&"impact": preload("res://assets/audio/sfx/move_cc0/stone_edge_impact.wav"),
	},
	"tri_attack": {
		&"release": preload("res://assets/audio/sfx/move_cc0/tri_attack_release.wav"),
		&"impact": preload("res://assets/audio/sfx/move_cc0/tri_attack_impact.wav"),
	},
	"zap_cannon": {
		&"cast": preload("res://assets/audio/sfx/move_cc0/zap_cannon_cast.wav"),
		&"release": preload("res://assets/audio/sfx/move_cc0/zap_cannon_release.wav"),
		&"impact": preload("res://assets/audio/sfx/move_cc0/zap_cannon_impact.wav"),
		&"status": preload("res://assets/audio/sfx/move_cc0/zap_cannon_status.wav"),
	},
	"outrage": {
		&"release": preload("res://assets/audio/sfx/move_cc0/outrage_release.wav"),
		&"impact": preload("res://assets/audio/sfx/move_cc0/outrage_impact.wav"),
		&"status": preload("res://assets/audio/sfx/move_cc0/outrage_status.wav"),
	},
	"rock_blast": {
		&"release": preload("res://assets/audio/sfx/move_cc0/rock_blast_release.wav"),
		&"impact": preload("res://assets/audio/sfx/move_cc0/rock_blast_impact.wav"),
	},
}


static func stream_for(key: String, phase: StringName) -> AudioStream:
	var phases: Dictionary = CUES.get(key, {})
	return phases.get(phase)


static func stream_for_id(id: int, phase: StringName) -> AudioStream:
	return stream_for(BY_ID.get(id, ""), phase)


static func preview_for_id(id: int) -> AudioStream:
	return stream_for_id(id, &"cast" if id == 444 else &"release")


static func play(host: Node, key: String, phase: StringName, type_multiplier := 1.0) -> AudioStreamPlayer:
	var stream := stream_for(key, phase)
	if stream == null:
		return null
	match phase:
		&"status":
			# Short aftereffect should not extend music duck on the actual hit.
			return Sfx.play(host, stream, -17.0)
		&"cast":
			return Sfx.play(host, stream, -15.0)
		&"release":
			if key == "rock_blast":
				return Sfx.play_volley_receipt(host, stream, -16.0)
			return Sfx.play_battle(host, stream, -10.0 if key == "zap_cannon" else -12.0)
		&"impact":
			var gain := -11.0 if type_multiplier > 1.0 else (-16.0 if type_multiplier < 1.0 else -13.0)
			if key == "rock_blast":
				return Sfx.play_volley_receipt(host, stream, gain - 1.5)
			return Sfx.play_battle(host, stream, gain)
	return null

extends RefCounted
## Cast, actual damage, successful status and non-damaging projectile clash are separate.
const BY_ID := {
	22: {
		&"cast": preload("res://assets/audio/sfx/move_cc0/field_moves/vine_whip_cast.wav"),
		&"hit": preload("res://assets/audio/sfx/move_cc0/field_moves/vine_whip_hit.wav"),
	},
	202: {
		&"cast": preload("res://assets/audio/sfx/move_cc0/field_moves/giga_drain_cast.wav"),
		&"hit": preload("res://assets/audio/sfx/move_cc0/field_moves/giga_drain_hit.wav"),
		&"clash": preload("res://assets/audio/sfx/move_cc0/field_moves/giga_drain_clash.wav"),
		&"heal": preload("res://assets/audio/sfx/move_cc0/field_moves/life_return.wav"),
		&"ooze": preload("res://assets/audio/sfx/move_cc0/field_moves/liquid_ooze_return.wav"),
	},
	73: {
		&"cast": preload("res://assets/audio/sfx/move_cc0/field_moves/leech_seed_cast.wav"),
		&"plant": preload("res://assets/audio/sfx/move_cc0/field_moves/leech_seed_plant.wav"),
		&"clash": preload("res://assets/audio/sfx/move_cc0/field_moves/leech_seed_clash.wav"),
		&"tick": preload("res://assets/audio/sfx/move_cc0/field_moves/leech_seed_tick.wav"),
		&"heal": preload("res://assets/audio/sfx/move_cc0/field_moves/life_return.wav"),
		&"ooze": preload("res://assets/audio/sfx/move_cc0/field_moves/liquid_ooze_return.wav"),
	},
	452: {
		&"cast": preload("res://assets/audio/sfx/move_cc0/field_moves/wood_hammer_cast.wav"),
		&"hit": preload("res://assets/audio/sfx/move_cc0/field_moves/wood_hammer_hit.wav"),
		&"recoil": preload("res://assets/audio/sfx/move_cc0/field_moves/wood_hammer_recoil.wav"),
	},
	83: {
		&"cast": preload("res://assets/audio/sfx/move_cc0/field_moves/fire_spin_cast.wav"),
		&"hit": preload("res://assets/audio/sfx/move_cc0/field_moves/fire_spin_hit.wav"),
		&"tick": preload("res://assets/audio/sfx/move_cc0/field_moves/fire_spin_tick.wav"),
		&"clash": preload("res://assets/audio/sfx/move_cc0/field_moves/fire_spin_clash.wav"),
	},
	250: {
		&"cast": preload("res://assets/audio/sfx/move_cc0/field_moves/whirlpool_cast.wav"),
		&"hit": preload("res://assets/audio/sfx/move_cc0/field_moves/whirlpool_hit.wav"),
		&"tick": preload("res://assets/audio/sfx/move_cc0/field_moves/whirlpool_tick.wav"),
		&"clash": preload("res://assets/audio/sfx/move_cc0/field_moves/whirlpool_clash.wav"),
	},
}
const IDS_BY_NAME := {
	"藤鞭": 22,
	"终极吸取": 202,
	"寄生种子": 73,
	"木槌": 452,
	"火焰旋涡": 83,
	"潮旋": 250,
}
const DETAIL_DB := {&"plant": -13.0, &"heal": -15.5, &"tick": -17.0, &"recoil": -16.0, &"ooze": -16.0}


static func id_for(move: Dictionary) -> int:
	var id := int(move.get("official_move_id", -1))
	return id if id >= 0 else int(IDS_BY_NAME.get(move.get("name", ""), -1))


static func stream_for(id: int, phase: StringName) -> AudioStream:
	var phases: Dictionary = BY_ID.get(id, {})
	return phases.get(phase)


static func detail(host: Node, id: int, phase: StringName) -> AudioStreamPlayer:
	if not DETAIL_DB.has(phase):
		return null
	var stream := stream_for(id, phase)
	return Sfx.play(host, stream, float(DETAIL_DB[phase])) if stream != null else null

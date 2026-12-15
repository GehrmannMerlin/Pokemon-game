extends RefCounted
## Directional SpriteCollab clips aligned to the shared battle anchor.

const Data = preload("res://assets/pokemon/data/starter_animations.gd")
const KantoData = preload("res://assets/pokemon/data/kanto_animations.gd")
const EvolutionData = preload("res://assets/pokemon/data/evolution_animations.gd")
const JohtoData = preload("res://assets/pokemon/data/johto_animations.gd")
const HoennData = preload("res://assets/pokemon/data/hoenn_animations.gd")
const SinnohData = preload("res://assets/pokemon/data/sinnoh_animations.gd")
const TEXTURE_PATH := "res://assets/pokemon/sprites/%s/%s/%s.png"

class Clip:
	var texture: Texture2D
	var end_ticks := PackedInt32Array()
	var hit := 0

	func _init(atlas: Texture2D, hit_frame: int, durations: Array) -> void:
		texture = atlas
		hit = hit_frame
		var elapsed := 0
		for duration: int in durations:
			elapsed += duration
			end_ticks.append(elapsed)

	func frame_at(progress: float) -> int:
		var tick := clampi(floori(progress * end_ticks[-1]), 0, end_ticks[-1] - 1)
		return end_ticks.bsearch(tick, false)

	func windup_at(progress: float) -> int:
		if hit == 0:
			return 0
		var tick := clampi(floori(progress * end_ticks[hit - 1]), 0, end_ticks[hit - 1] - 1)
		return end_ticks.bsearch(tick, false)

	func release_at(progress: float) -> int:
		var contact := end_ticks[hit - 1] if hit > 0 else 0
		var tick := clampi(contact + floori(progress * (end_ticks[-1] - contact)), contact, end_ticks[-1] - 1)
		return end_ticks.bsearch(tick, false)


var clips: Dictionary[String, Clip] = {}


static func from_stem(stem: String) -> RefCounted:
	if Data.CLIPS.has(stem):
		return new("starters", stem, Data.CLIPS[stem])
	if KantoData.CLIPS.has(stem):
		return new("kanto", stem, KantoData.CLIPS[stem])
	if EvolutionData.CLIPS.has(stem):
		return new("evolutions", stem, EvolutionData.CLIPS[stem])
	if JohtoData.CLIPS.has(stem):
		return new("johto", stem, JohtoData.CLIPS[stem])
	if HoennData.CLIPS.has(stem):
		return new("hoenn", stem, HoennData.CLIPS[stem])
	if SinnohData.CLIPS.has(stem):
		return new("sinnoh", stem, SinnohData.CLIPS[stem])
	return null


func _init(group: String, stem: String, definitions: Dictionary) -> void:
	for role: String in definitions:
		var spec: Array = definitions[role]
		var atlas := load(TEXTURE_PATH % [group, stem, spec[0]]) as Texture2D
		clips[role] = Clip.new(atlas, spec[1], spec[2])

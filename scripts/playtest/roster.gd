extends RefCounted

const TenMoves=preload("res://scripts/playtest/ten_move_defs.gd")
const PacMoves=preload("res://scripts/playtest/pac_move_defs.gd")
const PacBulkDefs=preload("res://scripts/playtest/pac_bulk_defs.gd")
const TerrainMoves = preload("res://scripts/playtest/terrain_moves.gd")
const DATA = preload("res://assets/pokemon/data/hoenn_sv.gd")
const STARTERS = preload("res://assets/pokemon/data/starters_sv.gd")
const KANTO = preload("res://assets/pokemon/data/kanto.gd")
const EVOLUTION_DESCENDANTS = preload("res://assets/pokemon/data/evolution_descendants.gd")
const JOHTO = preload("res://assets/pokemon/data/johto.gd")
const GEN34 = preload("res://assets/pokemon/data/gen34.gd")
const Training = preload("res://scripts/training_stats.gd")
const PRESET_IV := 31
const PRESET_IVS := [PRESET_IV, PRESET_IV, PRESET_IV, PRESET_IV, PRESET_IV, PRESET_IV]
const PRESET_EVS := [0, 0, 0, 0, 0, 0]
const DEFAULT_NATURE := Training.DEFAULT_NATURE
const PLAYTEST_LEVEL := 100
const TYPE_NAMES := {
	"grass": "草", "fire": "火", "water": "水", "fighting": "格斗",
	"dragon": "龙", "ground": "地面", "normal": "一般", "rock": "岩石",
	"flying": "飞行", "dark": "恶", "steel": "钢", "electric": "电",
	"ice": "冰", "poison": "毒", "bug": "虫", "psychic": "超能力",
	"ghost": "幽灵", "fairy": "妖精",
}


const BATTLE_MOVES_PATH := "res://assets/pokemon/data/battle_moves.json"

static var _species: Array[Dictionary] = []
static var _internal_forms: Dictionary = {}
static var _species_ready := false
static var _battle_moves: Dictionary = {}
static var _battle_moves_ready := false


static func all() -> Array[Dictionary]:
	if not _species_ready:
		var seen_gen34: Dictionary = {}
		var sources: Array = [GEN34.SPECIES, DATA.SPECIES, STARTERS.SPECIES, KANTO.SPECIES, EVOLUTION_DESCENDANTS.SPECIES, JOHTO.SPECIES]
		for source: Array in sources:
			for species: Dictionary in source:
				if not species.get("catalog_visible",true):
					_internal_forms[playtest_id(species)] = species
					continue
				var dex := int(species.get("id", 0))
				if dex < 252 or dex > 493 or int(species.get("form", 0)) != 0:
					_species.append(species)
					continue
				if seen_gen34.has(dex):
					continue
				seen_gen34[dex] = true
				_species.append(species)
		_species_ready = true
	return _species


static func playtest_id(species: Dictionary) -> int:
	return int(species.get("playtest_id", species.id))


static func get_species(id: int) -> Dictionary:
	for species in all():
		if playtest_id(species) == id:
			return species
	return _internal_forms.get(id,{})


static func selectable(id: int) -> bool:
	var species := get_species(id)
	return not species.is_empty() and species.get("catalog_visible",true)


static func portrait(species: Dictionary) -> Texture2D:
	var stem: String = species.get("asset_stem", "%04d" % species.id)
	return load("res://assets/pokemon/portraits/%s.png" % stem) as Texture2D


static func stats(species: Dictionary, level: int = PLAYTEST_LEVEL,
		nature: StringName = DEFAULT_NATURE) -> Array[int]:
	return Training.calculate(species.get("base_stats", []), level, PRESET_IVS, PRESET_EVS, nature)


static func _ensure_battle_moves() -> void:
	if _battle_moves_ready:
		return
	_battle_moves_ready = true
	if not FileAccess.file_exists(BATTLE_MOVES_PATH):
		return
	var file := FileAccess.open(BATTLE_MOVES_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		var raw: Variant = parsed.get("moves", {})
		if raw is Dictionary:
			_battle_moves = raw


static func get_move(id: String) -> Dictionary:
	return PacBulkDefs.adapt(id,PacMoves.adapt(id,_get_base_move(id)))


static func _get_base_move(id: String) -> Dictionary:
	if TenMoves.MOVES.has(id): return TenMoves.MOVES[id]
	if TerrainMoves.MOVES.has(id): return TerrainMoves.MOVES[id]
	if DATA.MOVES.has(id): return DATA.MOVES[id]
	if KANTO.MOVES.has(id): return KANTO.MOVES[id]
	if JOHTO.MOVES.has(id): return JOHTO.MOVES[id]
	if GEN34.MOVES.has(id): return GEN34.MOVES[id]
	_ensure_battle_moves()
	return _battle_moves.get(id, {})


static func loadout(species: Dictionary) -> Array[Dictionary]:
	var moves: Array[Dictionary] = []
	for move_id: String in species.moves:
		moves.append(get_move(move_id))
	return moves


static func experience_at(level: int, growth_group: String = "medium_slow") -> int:
	var n := clampi(level, 1, 100)
	if n == 1:
		return 0
	match growth_group:
		"fast":
			return floori(4 * n * n * n / 5.0)
		"erratic":
			if n <= 50:
				return floori(n * n * n * (100 - n) / 50.0)
			if n <= 68:
				return floori(n * n * n * (150 - n) / 100.0)
			if n <= 98:
				return floori(n * n * n * floori((1911 - 10 * n) / 3.0) / 500.0)
			return floori(n * n * n * (160 - n) / 100.0)
		"fluctuating":
			if n <= 15:
				return floori(n * n * n * (floori((n + 1) / 3.0) + 24) / 50.0)
			if n <= 36:
				return floori(n * n * n * (n + 14) / 50.0)
			return floori(n * n * n * (floori(n / 2.0) + 32) / 50.0)
		"medium":
			return n * n * n
		"slow":
			return floori(5 * n * n * n / 4.0)
		_:
			return floori(6 * n * n * n / 5.0) - 15 * n * n + 100 * n - 140

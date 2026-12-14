extends SceneTree

const Roster = preload("res://scripts/playtest/roster.gd")
const StarterArt = preload("res://scenes/playtest/starter_art.gd")
const EXPECTED_IDS: Array[int] = [
	169, 182, 186, 196, 197, 199, 208, 212, 230, 233, 242,
	462, 463, 464, 465, 466, 467, 470, 471, 474, 700, 863,
	865, 900, 979,
]

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var playtest_ids: Dictionary = {}
	var descendants: Dictionary = {}
	for dex: int in EXPECTED_IDS:
		var species: Dictionary = Roster.get_species(dex)
		if species.is_empty():
			_fail("National Pokédex #%04d is missing from the playable roster." % dex)
			continue
		if int(species.id) != dex:
			_fail("National Pokédex #%04d resolves to #%04d." % [dex, int(species.id)])
		var playtest_id: int = Roster.playtest_id(species)
		if playtest_ids.has(playtest_id):
			_fail("National Pokédex #%04d shares playtest ID %d." % [dex, playtest_id])
		playtest_ids[playtest_id] = dex
		descendants[dex] = species
		if species.get("base_stats", []).size() != 6:
			_fail("National Pokédex #%04d does not have six base stats." % dex)
		if species.get("moves", []).size() != 4 or species.get("learn", []).size() != 4:
			_fail("National Pokédex #%04d does not have four move/source pairs." % dex)
		for move_id: String in species.get("moves", []):
			if Roster.get_move(move_id).is_empty():
				_fail("National Pokédex #%04d uses unknown move '%s'." % [dex, move_id])
		var parent_id := int(species.get("evolves_from", 0))
		var parent: Dictionary = Roster.get_species(parent_id)
		if parent.is_empty():
			_fail("National Pokédex #%04d has no selectable evolution parent #%04d." % [dex, parent_id])
		else:
			var matching_edge: Dictionary = {}
			for edge: Dictionary in parent.get("evolutions", []):
				if int(edge.get("id", 0)) == dex:
					matching_edge = edge
					break
			if matching_edge.is_empty():
				_fail("National Pokédex #%04d is missing its recorded edge on parent #%04d." % [dex, parent_id])
			if dex in [863, 865, 900] and species.get("evolution_parent_form", "").is_empty():
				_fail("National Pokédex #%04d is missing its required regional parent form." % dex)
			if dex == 865 and int(matching_edge.get("critical_hits_in_battle", 0)) != 3:
				_fail("Sirfetch'd requires three critical hits in one battle.")
			if dex == 900 and matching_edge.get("item", "") != "黑奇石":
				_fail("Kleavor requires Black Augurite in its evolution edge.")
			if dex == 900 and species.get("evolution_version", "") != "Legends: Arceus":
				_fail("Kleavor's evolution condition must identify Legends: Arceus.")
			if dex == 208 and not str(species.get("evolution_condition", "")).contains("使用金属膜"):
				_fail("Legends: Arceus Steelix evolution uses Metal Coat directly.")
			if dex == 979 and (matching_edge.get("known_move", "") != "rage_fist"
					or int(matching_edge.get("move_uses", 0)) != 20):
				_fail("Annihilape requires Rage Fist to be used 20 times.")
			for move_id: String in species.get("moves", []):
				if move_id in parent.get("moves", []):
					_fail("National Pokédex #%04d repeats parent #%04d's configured move '%s'." % [dex, parent_id, move_id])
		if species.get("version", "").is_empty() or species.get("evolution_condition", "").is_empty():
			_fail("National Pokédex #%04d is missing its source version or evolution condition." % dex)

		if Roster.portrait(species) == null:
			_fail("National Pokédex #%04d is missing its portrait." % dex)
		var stem: String = species.get("asset_stem", "%04d" % species.id)
		var art := StarterArt.from_stem(stem) as StarterArt
		if art == null:
			_fail("National Pokédex #%04d is missing its action index." % dex)
		else:
			for role: String in ["idle", "walk", "hop", "hurt", "down", "dash", "dodge",
					"clash", "melee", "swing", "kick", "ranged", "special", "ground"]:
				if not art.clips.has(role) or art.clips[role].texture == null:
					_fail("National Pokédex #%04d has no loaded '%s' action." % [dex, role])
			if species.get("can_fly", false) and not art.clips.has("flight"):
				_fail("National Pokédex #%04d can fly but has no flight action." % dex)
		var cry_path := "res://assets/audio/cries/%04d.mp3" % dex
		if not ResourceLoader.exists(cry_path) or load(cry_path) == null:
			_fail("National Pokédex #%04d is missing its loadable cry." % dex)

	for family: Array in [[196, 197, 470, 471, 700], [212, 900], [233, 474]]:
		for first_index in range(family.size()):
			for second_index in range(first_index + 1, family.size()):
				var first: Dictionary = descendants[family[first_index]]
				var second: Dictionary = descendants[family[second_index]]
				for move_id: String in first.moves:
					if move_id in second.moves:
						_fail("Related descendants #%04d and #%04d share configured move '%s'." % [
							int(first.id), int(second.id), move_id])
	if failures > 0:
		push_error("Evolution-descendant roster test failed with %d error(s)." % failures)
		quit(1)
		return
	print("Evolution-descendant roster test passed: %d entries." % EXPECTED_IDS.size())
	quit(0)


func _fail(message: String) -> void:
	failures += 1
	push_error(message)

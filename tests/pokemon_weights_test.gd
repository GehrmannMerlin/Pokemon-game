extends SceneTree
## Weight source coverage, modifiers and evolution-form qualification checks.

const Weights = preload("res://scripts/playtest/pokemon_weights.gd")
const Roster = preload("res://scripts/playtest/roster.gd")

var checks := 0
var fails := 0

class FakeFighter extends RefCounted:
	var species: Dictionary = {}
	var held_item := ""
	var ability_id := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		fails += 1
		printerr("FAIL: ", label)


func _run() -> void:
	var species_rows := Roster.all()
	_check(species_rows.size() == 534, "current selectable roster row count")
	var unknown_weights := 0
	var unknown_evolution_data := 0
	var eligible_evolution_data := 0
	var ineligible_evolution_data := 0
	for species: Dictionary in species_rows:
		var units := Weights.weight_units(species)
		if units <= 0:
			unknown_weights += 1
		_check(units > 0, "known source weight %s:%s %s" % [species.get("id", 0), species.get("form", 0), species.get("name", "")])
		var qualification := Weights.evolution_qualification(species)
		if qualification.status == "unknown":
			unknown_evolution_data += 1
		elif qualification.status == "eligible":
			eligible_evolution_data += 1
		else:
			ineligible_evolution_data += 1
	_check(unknown_weights == 0, "all currently selectable forms have source weights")
	_check(eligible_evolution_data == 258 and ineligible_evolution_data == 276 and unknown_evolution_data == 0,
		"pinned evolution qualification counts")
	print("EVOLUTION DATA: eligible=", _evolution_count(species_rows), " ineligible=", ineligible_evolution_data, " unknown=", unknown_evolution_data)

	_check(Weights.weight_units({"id": 321, "form": 0, "name": "吼鲸王"}) == 3980, "Wailord 398.0kg base weight")
	_check(Weights.weight_units({"id": 306, "form": 0, "name": "波士可多拉"}) == 3600, "Aggron 360.0kg base weight")
	_check(Weights.weight_units({"id": 411, "form": 0, "name": "护城龙"}) == 1495, "Bastiodon 149.5kg base weight")
	_check(Weights.weight_units({"id": 658, "form": 2, "name": "小智版甲贺忍蛙"}) == 400, "Ash Greninja form weight")
	_check(Weights.weight_units({"id": 497, "form": 1, "name": "异色君主蛇"}) == 630, "shiny Serperior uses its species weight")
	_check(Weights.weight_units({"id": 658, "form": 9, "name": "unknown Greninja form"}) == 0, "unknown form weight returns zero")
	_check(Weights.weight_units({"id": 658, "form": 2, "name": "unknown Greninja form"}) == 0, "mismatched form name returns zero")
	_check(Weights.weight_units({"id": 9999, "form": 0, "name": "unknown species"}) == 0, "unknown species weight returns zero")

	# All weight values use 0.1 kg integer units and modifiers floor at 0.1 kg.
	_check(Weights.adjust_weight_units(4000, 0, false) == 4000, "baseline 400.0kg units")
	_check(Weights.adjust_weight_units(4000, 0, true) == 2000, "Float Stone halves 400.0kg")
	_check(Weights.adjust_weight_units(4000, Weights.HEAVY_METAL_ABILITY_ID, true) == 4000, "Heavy Metal then Float Stone")
	_check(Weights.adjust_weight_units(4000, Weights.LIGHT_METAL_ABILITY_ID, true) == 1000, "Light Metal and Float Stone stack")
	_check(Weights.adjust_weight_units(1, Weights.LIGHT_METAL_ABILITY_ID, true) == 1, "minimum effective weight is 0.1kg")

	var fighter := FakeFighter.new()
	fighter.species = {"id": 321, "form": 0, "name": "吼鲸王"}
	_check(Weights.effective_weight_units(fighter) == 3980, "fighter base weight")
	fighter.held_item = "floatstone"
	_check(Weights.effective_weight_units(fighter) == 1990, "active Float Stone halves weight")
	fighter.ability_id = 103
	_check(Weights.effective_weight_units(fighter) == 3980, "Clumsy suppresses Float Stone")
	fighter.ability_id = Weights.HEAVY_METAL_ABILITY_ID
	_check(Weights.effective_weight_units(fighter) == 3980, "Heavy Metal and Float Stone cancel")
	fighter.ability_id = Weights.LIGHT_METAL_ABILITY_ID
	_check(Weights.effective_weight_units(fighter) == 995, "Light Metal and Float Stone stack")
	fighter.species = {"id": 658, "form": 2, "name": "小智版甲贺忍蛙"}
	fighter.ability_id = 0
	_check(Weights.effective_weight_units(fighter) == 200, "current transformed species form is used")
	fighter.species = {"id": 658, "form": 9, "name": "unknown Greninja form"}
	_check(Weights.effective_weight_units(fighter) == 0, "unknown fighter form stays unresolved")

	var treecko := Roster.get_species(252)
	var sceptile := Roster.get_species(254)
	var slowpoke := Roster.get_species(79)
	var farfetchd := Roster.get_species(83)
	var scyther := Roster.get_species(123)
	var porygon2 := Roster.get_species(233)
	var poliwhirl := Roster.get_species(61)
	_check(Weights.can_evolve(treecko), "explicit Treecko evolution qualifies")
	_check(not Weights.can_evolve(sceptile), "final Sceptile does not qualify")
	_check(Weights.can_evolve(slowpoke), "Kantonian Slowpoke may evolve into Slowking")
	_check(not Weights.can_evolve(farfetchd), "Kanto Farfetch'd does not inherit Sirfetch'd eligibility")
	_check(Weights.can_evolve(scyther), "Scyther qualifies through Scizor, not Kleavor")
	_check(Weights.can_evolve(porygon2), "Evolution Descendants data gives Porygon2 a target")
	var poliwhirl_targets := Weights.evolution_candidates(poliwhirl)
	var has_politoed := false
	for target: Dictionary in poliwhirl_targets:
		if int(target.get("id", 0)) == 186:
			has_politoed = true
	_check(has_politoed, "EVOLUTION_DESCENDANTS contributes form-valid Poliwhirl target")
	_check(Weights.evolution_qualification({"id": 9999, "form": 0, "name": "unknown", "stage": 1}).status == "unknown",
		"missing evolution data remains unknown")

	print("POKEMON WEIGHTS: ", checks, " checks, failures=", fails)
	quit(int(fails > 0))


func _evolution_count(species_rows: Array[Dictionary]) -> int:
	var count := 0
	for species: Dictionary in species_rows:
		if Weights.can_evolve(species):
			count += 1
	return count

extends SceneTree
## 完整习得表：分类断言、形态隔离、顺序无关、覆盖与运行时定义。

const Learn = preload("res://scripts/save/battle_learnsets.gd")
const Catalog = preload("res://scripts/save/initial_catalog.gd")
const Roster = preload("res://scripts/playtest/roster.gd")

var failures := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	_check(Learn.classify([{"method": "level", "level": 100}]) == "free", "Lv.100 level move is free.")
	_check(Learn.classify([{"method": "level", "level": 101}]) == "unverified", "Lv.101 is unverified.")
	_check(Learn.classify([{"method": "tm"}]) == "tm_locked", "TM-only move is tm_locked.")
	for method in ["evolution", "reminder", "egg", "tutor"]:
		_check(Learn.classify([{"method": "tm"}, {"method": method}]) == "free",
			"%s overrides TM-only restriction." % method)
		_check(Learn.classify([{"method": method}, {"method": "tm"}]) == "free",
			"%s classification is order independent." % method)
	_check(Learn.classify([{"method": "tm"}, {"method": "level", "level": 54}]) == "free",
		"TM plus verified level move is free.")
	_check(Learn.classify([]) == "unverified", "Empty route list is unverified.")
	_check(Learn.classify([{"method": "level", "level": -1}]) == "unverified", "Negative level is unverified.")
	_check(Learn.classify([{"method": "unknown"}]) == "unverified", "Unknown method is unverified.")
	_check(Learn.classify([{"method": "tm"}, {"method": "unknown"}]) == "unverified",
		"Unknown route is not treated as TM-only.")
	var dup_routes := [
		{"method": "tm"}, {"method": "level", "level": 54},
		{"method": "tm"}, {"method": "level", "level": 54},
	]
	_check(Learn.classify(dup_routes) == "free", "Duplicate routes do not change classification.")
	_check(Learn.classify(dup_routes.duplicate(true)) == Learn.classify(dup_routes.duplicate(true)),
		"Repeated classification is stable.")

	var ids := Catalog.runtime_ids()
	_check(ids.size() == 534, "Catalog still enumerates 534 visible forms.")
	var missing_runtime: Array[String] = []
	var missing_version: Array[String] = []
	var covered := 0
	var total_free := 0
	for runtime: int in ids:
		var pool := Learn.pool_for(runtime)
		if not Learn.has_species(runtime) or (pool.free as Array).is_empty():
			_check(false, "Form %d has no verified free move pool." % runtime)
			continue
		covered += 1
		total_free += (pool.free as Array).size()
		_check(String(pool.version) != "" and int(pool.version_group_id) > 0,
			"Form %d records its checked version." % runtime)
		var routes: Dictionary = pool.routes
		for move_id: String in pool.free:
			var move: Dictionary = Roster.get_move(move_id)
			if move.is_empty() or String(move.get("name", "")).is_empty():
				missing_runtime.append("%d:%s" % [runtime, move_id])
			if not routes.has(move_id) or (routes[move_id] as Array).is_empty():
				_check(false, "Free move %s on %d lacks source routes." % [move_id, runtime])
			for route: Dictionary in routes[move_id]:
				if String(route.get("version", "")).is_empty() or String(route.get("source", "")).is_empty():
					missing_version.append("%d:%s" % [runtime, move_id])
		for move_id: String in pool.tm_locked:
			_check(not pool.free.has(move_id), "TM-only move %s is not also free on %d." % [move_id, runtime])
	_check(covered == 534, "All 534 forms are covered by the complete learnset table.")
	_check(missing_runtime.is_empty(), "Every free move has a runtime definition: %s" % str(missing_runtime.slice(0, 8)))
	_check(missing_version.is_empty(), "Every route carries version and source metadata.")
	_check(total_free > 0, "Free move pools are populated.")
	_check(Learn.data_revision() != "" and not Learn.source_info().is_empty(), "Data revision and sources are recorded.")

	# 火恐龙 Lv.54 回归、水箭龟旧预设全 TM 回归。
	var charmeleon := Learn.pool_for(5)
	var lv54_found := false
	for route: Dictionary in (charmeleon.routes as Dictionary).get("flare_blitz", []):
		if String(route.method) == "level" and int(route.get("level", 0)) == 54:
			lv54_found = true
	_check(lv54_found and (charmeleon.free as Array).has("flare_blitz"), "Charmeleon keeps its Lv.54 flare_blitz.")
	var blastoise := Learn.pool_for(9)
	_check((blastoise.free as Array).has("water_pulse") and (blastoise.free as Array).has("wave_crash")
		and not (blastoise.free as Array).has("surf"),
		"Blastoise free pool includes freely learned moves while TM-only surf stays locked.")
	_check(Catalog.starting_moves(Catalog.species_for(5)).has("flare_blitz"),
		"Charmeleon default recommendation can include the Lv.54 move.")

	# 形态隔离：内部形态或其他形态的免费途径不得跨形态解锁。
	var internal := Learn.pool_for(49701)
	_check((internal.free as Array).is_empty() and String(internal.reason) != "",
		"Internal form 49701 is not unlocked by another form's data.")
	var unknown := Learn.pool_for(999999)
	_check((unknown.free as Array).is_empty() and not Learn.has_species(999999),
		"Unknown runtime id returns an explicit empty pool.")
	var pool_five_before := JSON.stringify(Learn.pool_for(5))
	Learn.clear_cache()
	_check(JSON.stringify(Learn.pool_for(5)) == pool_five_before, "Cached and rebuilt pools are identical.")
	if failures == 0:
		print("Battle learnsets test passed: %d forms, %d unique free moves, classification and runtime coverage." % [
			covered, _unique_free_count(ids)])
	quit(0 if failures == 0 else 1)


func _unique_free_count(ids: Array[int]) -> int:
	var seen := {}
	for runtime in ids:
		for move_id: String in Learn.free_moves(runtime):
			seen[move_id] = true
	return seen.size()


func _check(condition: bool, message: String) -> bool:
	if not condition:
		failures += 1
		push_error(message)
	return condition

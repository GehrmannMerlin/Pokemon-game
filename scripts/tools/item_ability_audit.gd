extends SceneTree
## Runtime roster audit for the five held-item abilities and all ability slots.
## Outputs TSV/JSON evidence under the given directory (default: acceptance logs).

const Roster = preload("res://scripts/playtest/roster.gd")
const Abilities = preload("res://scripts/playtest/ability_registry.gd")
const AbilityIds = preload("res://assets/pokemon/data/ability_ids.gd")

## Abilities still without main battle logic (all 171 slots minus implemented).
const UNIMPLEMENTED: Array[int] = [50, 59, 100, 118, 122, 131, 132, 140, 158, 229, 274]

func _initialize() -> void:
	var out_dir := "docs/携带物回收与夺取五种特性验收/日志"
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	var species_list: Array[Dictionary] = Roster.all()
	var by_id := {}
	var holders := {}        # ability id -> Array[String]
	var slot_holders := {}   # "id:slot" -> Array[String]
	var holder_set := {}     # ability id -> Dictionary
	var default_count := {}
	var entry_count := 0
	var relation_count := 0
	var unique_relation_count := 0
	var unique_dex := {}
	var roster_rows: Array[String] = ["playtest_id\tdex\tname\tdefault_id\tsecondary_id\thidden_id\tdefault\thidden"]
	var unimplemented := {}
	for id in UNIMPLEMENTED:
		unimplemented[id] = true
	var entries_with_unimplemented := 0
	var relations_with_unimplemented := 0
	var entries_default_unimplemented := 0
	var entries_only_bad_default_with_replacement := 0
	var entries_only_bad_default_no_replacement := 0
	var entries_with_any_implemented := 0
	for species: Dictionary in species_list:
		entry_count += 1
		var dex := int(species.get("id", 0))
		unique_dex[dex] = true
		var pid := Roster.playtest_id(species)
		var name := String(species.get("name", ""))
		var slots := Abilities.slots_for(species)
		var ids := [int(slots.default), int(slots.secondary), int(slots.hidden)]
		var labels := [species.get("ability", ""), species.get("secondary_ability", species.get("alternate_ability", "")), species.get("hidden_ability", "")]
		var row_has_bad := false
		var row_has_good := false
		var unique_in_entry := {}
		for idx in range(3):
			var aid: int = ids[idx]
			if aid <= 0:
				continue
			relation_count += 1
			if not unique_in_entry.has(aid):
				unique_in_entry[aid] = true
			if unimplemented.has(aid):
				relations_with_unimplemented += 1
				row_has_bad = true
			else:
				row_has_good = true
		unique_relation_count += unique_in_entry.size()
		if row_has_bad:
			entries_with_unimplemented += 1
		if row_has_good:
			entries_with_any_implemented += 1
		if ids[0] > 0 and unimplemented.has(ids[0]):
			entries_default_unimplemented += 1
			var alt_ok := false
			for idx in [1, 2]:
				if ids[idx] > 0 and not unimplemented.has(ids[idx]):
					alt_ok = true
			if alt_ok:
				entries_only_bad_default_with_replacement += 1
			else:
				entries_only_bad_default_no_replacement += 1
		# dedupe per entry for holders (same ability in multiple slots counts once per entry
		# in holder list but default_count counts normal-1 occurrences)
		if ids[0] > 0:
			default_count[ids[0]] = int(default_count.get(ids[0], 0)) + 1
		for aid in unique_in_entry:
			if not holder_set.has(aid):
				holder_set[aid] = {}
				holders[aid] = []
			if not holder_set[aid].has(pid):
				holder_set[aid][pid] = true
				holders[aid].append(name)
		for idx in range(3):
			var aid: int = ids[idx]
			if aid <= 0:
				continue
			var key := "%d:%s" % [aid, ["default", "secondary", "hidden"][idx]]
			if not slot_holders.has(key):
				slot_holders[key] = []
			slot_holders[key].append(name)
		roster_rows.append("%d\t%d\t%s\t%d\t%d\t%d\t%s\t%s" % [pid, dex, name, ids[0], ids[1], ids[2], labels[0], labels[2]])
	var ability_rows: Array[String] = ["id\tlabel\tdefault_count\tholder_count\tholders"]
	var ids_sorted: Array[int] = []
	for aid: int in AbilityIds.NAMES:
		if AbilityIds.NAMES[aid] != "":
			ids_sorted.append(aid)
	ids_sorted.sort()
	for aid in ids_sorted:
		var label := String(AbilityIds.NAMES.get(aid, ""))
		ability_rows.append("%d\t%s\t%d\t%d\t%s" % [aid, label, int(default_count.get(aid, 0)),
			holders.get(aid, []).size(), "、".join(holders.get(aid, []))])
	var file := FileAccess.open(out_dir.path_join("ability_audit.tsv"), FileAccess.WRITE)
	file.store_string("\n".join(ability_rows) + "\n")
	file.close()
	file = FileAccess.open(out_dir.path_join("roster_slots.tsv"), FileAccess.WRITE)
	file.store_string("\n".join(roster_rows) + "\n")
	file.close()
	var unimplemented_list: Array = []
	for aid in UNIMPLEMENTED:
		unimplemented_list.append({"id": aid, "label": AbilityIds.NAMES.get(aid, ""),
			"default_count": int(default_count.get(aid, 0)),
			"holder_count": holders.get(aid, []).size(),
			"holders": holders.get(aid, [])})
	var live_holders := {}
	for aid in [53, 60, 124, 139, 170]:
		var slot_map := {}
		for slot in ["default", "secondary", "hidden"]:
			slot_map[slot] = slot_holders.get("%d:%s" % [aid, slot], [])
		live_holders[str(aid)] = {"id": aid, "label": AbilityIds.NAMES.get(aid, ""),
			"holder_count": holders.get(aid, []).size(),
			"default_count": int(default_count.get(aid, 0)),
			"holders": holders.get(aid, []), "slots": slot_map}
	var summary := {
		"entries": entry_count, "unique_dex": unique_dex.size(),
		"abilities": ids_sorted.size(), "slot_relations": relation_count,
		"unique_relations": unique_relation_count,
		"implemented": ids_sorted.size() - UNIMPLEMENTED.size(),
		"unimplemented": UNIMPLEMENTED.size(),
		"entries_with_unimplemented": entries_with_unimplemented,
		"relations_with_unimplemented": relations_with_unimplemented,
		"entries_default_unimplemented": entries_default_unimplemented,
		"entries_bad_default_with_replacement": entries_only_bad_default_with_replacement,
		"entries_bad_default_no_replacement": entries_only_bad_default_no_replacement,
		"entries_with_any_implemented": entries_with_any_implemented,
		"unimplemented_list": unimplemented_list,
		"five_abilities": live_holders,
	}
	file = FileAccess.open(out_dir.path_join("roster_audit_summary.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(summary, "  "))
	file.close()
	print("AUDIT_DONE ", JSON.stringify({
		"entries": entry_count, "unique_dex": unique_dex.size(), "abilities": ids_sorted.size(),
		"relations": relation_count, "entries_with_unimplemented": entries_with_unimplemented,
		"relations_with_unimplemented": relations_with_unimplemented,
		"default_bad": entries_default_unimplemented,
		"bad_with_replacement": entries_only_bad_default_with_replacement,
		"bad_no_replacement": entries_only_bad_default_no_replacement}))
	quit(0)

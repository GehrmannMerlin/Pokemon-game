extends SceneTree

const Roster = preload("res://scripts/playtest/roster.gd")

func _initialize() -> void:
	var total := 0
	for species: Dictionary in Roster.all():
		var panel: Array[int] = Roster.stats(species)
		for index in range(6):
			var expected := 2 * int(species.base_stats[index]) + (141 if index == 0 else 36)
			if panel[index] != expected:
				print("MISMATCH id=%d form=%d name=%s stat=%d base=%d actual=%d expected=%d nature=%s" % [
					Roster.playtest_id(species), int(species.get("form", 0)), String(species.get("name", "")),
					index, int(species.base_stats[index]), panel[index], expected, String(Roster.DEFAULT_NATURE)])
				total += 1
				if total >= 20:
					break
		if total >= 20:
			break
	print("MISMATCH_TOTAL_REPORTED=%d" % total)
	quit(0)

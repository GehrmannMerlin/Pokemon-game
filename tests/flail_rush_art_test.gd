extends SceneTree
## Verify all six settled Flail powers, independently of attacker species.

const ART := "res://scenes/playtest/flail_rush_art.gd"


func _initialize() -> void:
	if not ResourceLoader.exists(ART):
		printerr("Missing Flail renderer.")
		quit(1)
		return
	var art := load(ART) as Script
	if not art or not art.can_instantiate() or not art.has_method("geometry") or not art.has_method("wake"):
		printerr("Missing Flail art API.")
		quit(1)
		return
	var result := _check(art)
	print("FLAIL RUSH ART: ", result)
	quit(int(result != "PASS"))


func _valid(ops: Array, center: Vector2, limit: float) -> bool:
	for op in ops:
		if op.color.a <= 0 or op.color.a > 1: return false
		var points: PackedVector2Array
		match op.kind:
			"poly":
				points = op.points
				if Geometry2D.triangulate_polygon(points).is_empty(): return false
			"line":
				points = PackedVector2Array([op.a, op.b])
				if op.a == op.b or op.width <= 0: return false
			_: return false
		for p in points:
			if not p.is_finite() or p.distance_to(center) > limit: return false
	return true


func _check(art: Script) -> String:
	var source := Vector2(300, 215)
	for k: float in [0.42, 1.0, 1.83]:
		for index in 8:
			var d := Vector2.from_angle(index * PI / 4)
			var target := source + d * 600
			var end := source + d * k * 29
			for phase: String in ["windup", "rush", "cast", "hit", "wake"]:
				var count := 0
				for power: float in [20, 40, 80, 100, 150, 200]:
					for frame in 21:
						var t := frame / 20.0
						var fx := {"phase":phase, "style":"flail", "forward":d, "progress":t, "scale":k,
							"origin":source, "target":target, "run":t * 300, "close":t, "power":power, "critical":index % 2 == 0}
						var ops: Array = art.wake("flail", source, end, k, t, 31.0, 29.0, power) if phase == "wake" else art.geometry(fx)
						var center := target if phase == "hit" else source
						if not _valid(ops, center, k * 96): return "invalid or misplaced " + phase + " at " + str(fx)
						if frame == 20 and phase not in ["windup", "rush"] and ops: return phase + " did not fade"
						if frame != 4: continue
						if ops.is_empty(): return phase + " not visible"
						if power in [20, 80, 150]:
							if ops.size() <= count: return "missing distinct " + phase + " choreography: " + str(power)
							count = ops.size()
						if phase == "wake": continue
						if phase == "hit": fx.origin -= d * 60
						else: fx.target += d * 125
						if art.geometry(fx) != ops: return phase + " incorrectly uses the opposite anchor"
	if art.wake("flail", source, source, 1.0, 0.0, 0.0, 0.0): return "stationary trail"
	return "PASS"

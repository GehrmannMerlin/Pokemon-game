extends SceneTree
## Poison Jab is a short contact accent, never a tracer to a distant enemy.

const ART := "res://scenes/playtest/poison_jab_art.gd"

func _initialize() -> void:
	if not ResourceLoader.exists(ART):
		printerr("Poison Jab renderer not implemented.")
		quit(1)
		return
	var renderer := load(ART) as Script
	if not renderer.can_instantiate() or not renderer.has_method("geometry") or not renderer.has_method("draw"):
		printerr("Missing Poison Jab art API.")
		quit(1)
		return
	var result := _check(renderer)
	print("POISON JAB GEOMETRY: ", result)
	quit(int(result != "PASS"))

func _check(art: Script) -> String:
	for scale: float in [0.42, 1.0, 1.83]:
		for index in 8:
			var d := Vector2.from_angle(index * PI / 4.0)
			var origin := Vector2(301, 218)
			var target := origin + d * 440
			for phase: String in ["windup", "cast", "hit", "status"]:
				var anchored := phase in ["hit", "status"]
				var anchor := target if anchored else origin
				var limit: float = {"windup":32, "cast":56, "hit":55, "status":48}[phase]
				for j in 25:
					var fx := {"phase":phase, "forward":d, "progress":j / 24.0,
						"origin":origin, "target":target, "scale":scale}
					var ops: Array = art.geometry(fx)
					if j == 7 and ops.is_empty(): return phase+" has no visible cels"
					if j == 24 and phase != "windup" and not ops.is_empty(): return phase+" outlives burst"
					for op in ops:
						if op.kind != "poly" or Geometry2D.triangulate_polygon(op.points).is_empty():
							return phase+" invalid polygon "+str(op.points)
						for p: Vector2 in op.points:
							if not p.is_finite() or p.distance_to(anchor)>limit*scale+.01:
								return phase+" outside its anchor "+str(p.distance_to(anchor)/scale)
					if j == 7:
						if anchored: fx.origin += Vector2(60,50)
						else: fx.target += d * 50
						if art.geometry(fx) != ops: return phase+" follows an unrelated position"
	return "PASS"

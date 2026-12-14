extends SceneTree
## Headless geometry regression for the release cels, independent of battle RNG.

const ART := "res://scenes/playtest/aqua_tail_art.gd"


func _initialize() -> void:
	if not ResourceLoader.exists(ART):
		push_error("Aqua Tail release art is missing")
		quit(1)
		return
	var art := load(ART) as GDScript
	if not art or not art.can_instantiate() or not _verify(art):
		push_error("Invalid Aqua Tail geometry")
		quit(1)
		return
	print("Aqua Tail: 8 directions, 4 scales, release / contact cels OK")
	quit()


func _verify(art: GDScript) -> bool:
	for i in 8:
		var d := Vector2.from_angle(i * TAU / 8)
		for k: float in [.28, .52, 1.0, 1.85]:
			var origin := Vector2(305,220) - d * 22 * k
			var target := origin + d * 78 * k
			var fx := {"origin":origin,"target":target,"forward":d,"scale":k,"ground":Vector2(305,236)}
			for phase in ["cast", "hit"]:
				fx.phase = phase
				for frame in 21:
					fx.progress = frame / 20.0
					var ops: Array = art.geometry(fx)
					if frame == 20:
						if not ops.is_empty(): return false
						continue
					if frame < 15 and ops.is_empty(): return false
					var rear := false
					var front := false
					for op in ops:
						if op.kind != "poly" or op.color.a <= 0 or op.color.a > 1: return false
						if Geometry2D.triangulate_polygon(op.points).is_empty(): return false
						for p: Vector2 in op.points:
							if not p.is_finite(): return false
							if p.distance_to(target) > (119 if phase == "cast" else 65) * k: return false
							if p.distance_to(origin) < 6 * k: rear = true
							if p.distance_to(target) < 12 * k: front = true
					# No time-of-flight delay: the starting arc bridges tail to contact.
					if frame == 0 and (not front or (phase == "cast" and not rear)): return false
	return true

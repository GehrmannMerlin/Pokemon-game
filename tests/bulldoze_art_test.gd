extends SceneTree

const ART := "res://scenes/playtest/bulldoze_art.gd"
const CENTER := Vector2(473, 261)
const PHASES := ["windup", "cast", "hit", "status"]


func _initialize() -> void:
	if not ResourceLoader.exists(ART):
		printerr("Missing dedicated Bulldoze geometry")
		quit(1)
		return
	var art := load(ART)
	var polygons := 0
	for k: float in [0.28, 0.43, 1.0, 2.25]:
		var rim := PackedVector2Array()
		for i in 48:
			var v := Vector2.from_angle(TAU * i / 48.0)
			rim.append(CENTER + Vector2(88 * v.x + 10 * v.y, 59 * v.y) * k / (1.0 - v.y * 0.045))
		var fx := {"ground": CENTER, "origin": CENTER + Vector2(7, 4) * k,
			"target": CENTER + Vector2(62, -4) * k, "scale": k, "rim": rim,
			"radius": 88 * k, "radius_y": 59 * k}
		for phase in PHASES:
			fx.phase = phase
			for frame in 31:
				fx.progress = float(frame) / 30.0
				var ops: Array = art.geometry(fx)
				if frame == 10 and (ops.is_empty() or (phase == "cast" and ops.size() < 100)):
					return _fail(phase, frame, "missing action")
				if phase == "windup" and ops[0].points != rim:
					return _fail(phase, frame, "warning does not use projected rim")
				if frame == 30 and phase != "windup" and not ops.is_empty():
					return _fail(phase, frame, "orphaned geometry")
				if frame == 10 and ops != art.geometry(fx):
					return _fail(phase, frame, "non-deterministic")
				for op in ops:
					if op.kind != "poly":
						continue
					polygons += 1
					if Geometry2D.triangulate_polygon(op.points).is_empty():
						return _fail(phase, frame, "degenerate polygon")
					for point: Vector2 in op.points:
						if phase in ["hit", "status"]:
							if point.distance_to(fx.target) > 54.0 * k:
								return _fail(phase, frame, "detached contact")
						else:
							# Allow a one-pixel edge tolerance for the projected floor.
							var inward := point.move_toward(CENTER, 0.5)
							if not Geometry2D.is_point_in_polygon(inward, rim):
								return _fail(phase, frame, "outside warning: " + str(point))
		fx.erase("rim")
		fx.phase = "windup"
		var telegraph: Array = art.geometry(fx)
		if telegraph.is_empty() or not telegraph[0].points[0].is_equal_approx(CENTER + Vector2.RIGHT * fx.radius):
			return _fail("windup", 0, "missing elliptical fallback")
	print("BULLDOZE shapes: 4 phases, 4 projected scales, ", polygons, " valid polygons")
	quit(0)


func _fail(phase: String, frame: int, reason: String) -> void:
	printerr(phase, " frame ", frame, ": ", reason)
	quit(1)

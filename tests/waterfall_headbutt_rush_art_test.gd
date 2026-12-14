extends SceneTree
## Test the presentation contract separately from contact and flinch rolls.
const ART := "res://scenes/playtest/waterfall_headbutt_rush_art.gd"


func _initialize() -> void:
	if not ResourceLoader.exists(ART):
		push_error("Missing Waterfall / Headbutt art")
		quit(1)
		return
	var art := load(ART) as GDScript
	if not art or not art.can_instantiate() or not _verify(art):
		push_error("Invalid Waterfall / Headbutt art")
		quit(1)
		return
	print("Waterfall / Headbutt: 8 directions x 4 scales, rush and contact geometry OK")
	quit()


func _valid(ops: Array, center: Vector2, radius: float) -> bool:
	for op in ops:
		if not op.color.a > 0 or op.color.a > 1: return false
		var pts: PackedVector2Array
		if op.kind == "line":
			if op.width <= 0 or op.a == op.b: return false
			pts = PackedVector2Array([op.a, op.b])
		elif op.kind == "poly":
			pts = op.points
			if Geometry2D.triangulate_polygon(pts).is_empty(): return false
		else:
			return false
		for p in pts:
			if not p.is_finite() or p.distance_to(center) > radius: return false
	return true


func _verify(art: GDScript) -> bool:
	var origin := Vector2(361, 244)
	for style in ["waterfall", "headbutt"]:
		if not art.wake(style, origin, origin, 1, 0, 0, 0).is_empty(): return false
		if not art.wake(style, origin, origin + Vector2.RIGHT, 1, 0, 0, 0).is_empty(): return false
		for i in 8:
			var d := Vector2.from_angle(i * TAU / 8)
			for k: float in [.28, .52, 1, 1.85]:
				# A faraway target must not see a splash or a strike during a whiff.
				var target := origin + d * 450 * k
				var fx := {"style":style,"origin":origin,"target":target,"forward":d,
					"scale":k,"ground":origin + Vector2.DOWN * 24 * k}
				for frame in 25:
					var t := frame / 24.0
					var wake_ops: Array = art.wake(style, origin, origin + d * 32 * k, k, t, 76, 32)
					if wake_ops.is_empty() != (frame == 24) or not _valid(wake_ops, origin, 90 * k):
						push_error("Wake: %s %s %s %s" % [style, d, k, t])
						return false
					fx.progress = t
					fx.critical = frame % 2 == 0
					for phase in ["windup", "rush", "cast", "hit", "status"]:
						fx.phase = phase
						var center := target if phase in ["hit", "status"] else origin
						var ops: Array = art.geometry(fx)
						# The last held windup frame remains visible until dash onset.
						var held: bool = phase == "windup"
						if (frame == 24 and held == ops.is_empty()) or (frame < 18 and ops.is_empty()) \
								or not _valid(ops, center, (60 if phase == "status" else 160) * k):
							push_error("Cel: %s %s %s %s %s" % [style, phase, d, k, t])
							return false
						if phase != "hit" or frame != 6: continue
						# The waterfall peaks above the target even when diving downward;
						# the forehead contact compresses across the travel direction.
						var bounds := Rect2(Vector2.ZERO, Vector2.ZERO)
						for op in ops:
							if op.kind == "poly":
								for p: Vector2 in op.points:
									var offset := (p - center) / k
									bounds = bounds.expand(offset if style == "waterfall" else offset.rotated(-d.angle()))
						if style == "waterfall" and bounds.position.y > -70: return false
						if style == "headbutt" and bounds.size.y <= bounds.size.x: return false
	return true
